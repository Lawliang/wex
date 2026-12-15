//! The helper terminals an agent opened with `+open-terminal`, and which of
//! them are idle. A helper stays open while its feature is being worked on,
//! so follow-ups reach an agent that remembers it, and is closed when the
//! feature is done, so it doesn't pile up and hold memory. Wex lists them at three checkpoints: when the
//! agent opens another helper, with the owner's next prompt, and in
//! `+peers` before an install or merge. `+close-terminal` closes one.

const std = @import("std");
const Allocator = std.mem.Allocator;
const session = @import("../../tmux/session.zig");
const launch = @import("../../tmux_launch.zig");
const wex = @import("../../wex.zig");

/// How long a helper's agent has been idle, and its screen still, before
/// it counts as finished rather than between two steps.
pub const settle_s: i64 = 60;

pub const Helper = struct {
    /// Its tmux session ("$97"), which `+close-terminal` takes.
    id: []const u8,
    name: []const u8,
    /// The title it was opened with, where Wex kept one.
    title: []const u8,
    /// `@lostty_claude`: working, waiting, or empty when its agent is idle.
    state: []const u8,
    /// Seconds since its screen last changed.
    still_s: i64,

    /// Not working and still a while: done with its turn, or waiting on
    /// whoever reads it. Its feature may still be going.
    pub fn isFinished(self: Helper) bool {
        return !std.mem.eql(u8, self.state, "working") and self.still_s >= settle_s;
    }
};

pub const format = "#{session_id}\t#{session_name}\t#{@lostty_surface}\t#{@lostty_claude}\t#{session_activity}";

/// The helpers `opener` (a Wex pane id) opened, from `spawned` (helper pane
/// → opener pane), `titles` (Orca's rows.json) and `listed` (list-sessions
/// -F format), at `now`.
pub fn of(alloc: Allocator, opener: []const u8, spawned: []const u8, titles: []const u8, listed: []const u8, now: i64) ![]Helper {
    const parents = std.json.parseFromSliceLeaky(std.json.Value, alloc, spawned, .{}) catch return &.{};
    if (parents != .object) return &.{};
    const rows = std.json.parseFromSliceLeaky(std.json.Value, alloc, titles, .{}) catch std.json.Value{ .null = {} };
    var list: std.ArrayList(Helper) = .empty;
    var lines = std.mem.tokenizeAny(u8, listed, "\r\n");
    while (lines.next()) |line| {
        var fields = std.mem.splitScalar(u8, line, '\t');
        const id = fields.next() orelse continue;
        const name = fields.next() orelse continue;
        const surface = fields.next() orelse continue;
        const state = fields.next() orelse continue;
        const activity = std.fmt.parseInt(i64, fields.next() orelse "", 10) catch now;
        const parent = parents.object.get(surface) orelse continue;
        if (parent != .string or !std.mem.eql(u8, parent.string, opener)) continue;
        try list.append(alloc, .{
            .id = id,
            .name = name,
            .title = title(rows, surface),
            .state = state,
            .still_s = @max(now - activity, 0),
        });
    }
    return list.items;
}

fn title(rows: std.json.Value, surface: []const u8) []const u8 {
    if (rows != .object) return "";
    const row = rows.object.get(surface) orelse return "";
    if (row != .object) return "";
    const value = row.object.get("title") orelse return "";
    return if (value == .string) value.string else "";
}

/// When to close a helper, said wherever Wex names one.
pub const keep_open = "Keep it open while you're still working on its feature, and send follow-ups to the same terminal. Close it only when the feature is done, with `wex +close-terminal '";

/// What to tell the opener about its finished helpers; null with none.
pub fn finishedNote(alloc: Allocator, helpers: []const Helper, skip: ?[]const u8) !?[]const u8 {
    var out: std.Io.Writer.Allocating = .init(alloc);
    var count: usize = 0;
    for (helpers) |helper| {
        if (!helper.isFinished()) continue;
        if (skip) |id| if (std.mem.eql(u8, id, helper.id)) continue;
        if (count == 0) try out.writer.writeAll("Idle helpers you opened (their agent finished its turn). " ++ keep_open ++ "<id>'`:\n");
        count += 1;
        try out.writer.print("- {s} {s}", .{ helper.id, helper.name });
        if (helper.title.len > 0) try out.writer.print(" · {s}", .{helper.title});
        const how = if (helper.state.len == 0) "idle" else helper.state;
        try out.writer.print(" · {s} {d}m\n", .{ how, @divFloor(helper.still_s, 60) });
    }
    if (count == 0) return null;
    return try out.toOwnedSlice();
}

/// The helpers the pane `opener` opened, as they are now; empty when Wex
/// or its files aren't there.
pub fn read(alloc: Allocator, opener: []const u8) []Helper {
    const home = std.posix.getenv("HOME") orelse return &.{};
    const dir = std.fs.path.join(alloc, &.{ home, wex.support(home), "editions/orca" }) catch return &.{};
    var folder = std.fs.cwd().openDir(dir, .{}) catch return &.{};
    defer folder.close();
    const spawned = folder.readFileAlloc(alloc, "spawned.json", 1 << 20) catch return &.{};
    const titles = folder.readFileAlloc(alloc, "rows.json", 4 << 20) catch "";
    const tmux = session.findTmux(alloc, std.posix.getenv("PATH"), launch.isExecutable) orelse return &.{};
    const listed = launch.runTmux(alloc, &.{ tmux, "-L", session.socket, "list-sessions", "-F", format }) orelse return &.{};
    return of(alloc, opener, spawned, titles, listed, std.time.timestamp()) catch &.{};
}

/// The note for this terminal's finished helpers, or null.
pub fn note(alloc: Allocator, skip: ?[]const u8) ?[]const u8 {
    const opener = wex.env("SURFACE") orelse return null;
    return finishedNote(alloc, read(alloc, opener), skip) catch null;
}

pub const close_usage = "usage: wex +close-terminal '<id>'   (a helper you opened, as `+open-terminal` printed it, such as '$97')\n";

/// Runs `+close-terminal <id>`: 0 closed, 1 refused, 2 a bad call.
pub fn close(alloc: Allocator, argv: []const []const u8, out: *std.Io.Writer, err: *std.Io.Writer) !u8 {
    const id = for (argv, 0..) |arg, i| {
        if (std.mem.eql(u8, arg, "+close-terminal") and i + 1 < argv.len) break argv[i + 1];
    } else {
        try err.writeAll(close_usage);
        return 2;
    };
    const opener = wex.env("SURFACE") orelse {
        try err.writeAll("close-terminal: run it from the Wex terminal that opened the helper\n");
        return 1;
    };
    const helpers = read(alloc, opener);
    const helper = for (helpers) |h| {
        if (std.mem.eql(u8, h.id, id) or std.mem.eql(u8, h.name, id)) break h;
    } else {
        try err.print("close-terminal: {s} isn't a helper this terminal opened\n", .{id});
        return 1;
    };
    if (std.mem.eql(u8, helper.state, "working")) {
        try err.print("close-terminal: {s} is still working; wait until it's done\n", .{helper.id});
        return 1;
    }
    const tmux = session.findTmux(alloc, std.posix.getenv("PATH"), launch.isExecutable) orelse {
        try err.writeAll("close-terminal: no tmux\n");
        return 1;
    };
    // Its tab closes with its session.
    if (launch.runTmux(alloc, &.{ tmux, "-L", session.socket, "kill-session", "-t", helper.id }) == null) {
        try err.print("close-terminal: tmux couldn't close {s}\n", .{helper.id});
        return 1;
    }
    try out.print("closed {s} {s}\n", .{ helper.id, helper.name });
    return 0;
}

const testing = std.testing;

test "helpers: the ones a pane opened, and which are finished" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const spawned =
        \\{"H1":"ME","H2":"ME","H3":"ME","H4":"ME","X1":"OTHER"}
    ;
    const titles =
        \\{"H1":{"title":"Gemini: probe","job":"Research"}}
    ;
    const listed = "$1\thelp-1\tH1\t\t1000\n$2\thelp-2\tH2\tworking\t1000\n$3\thelp-3\tH3\twaiting\t1990\n$4\tx\tX1\t\t1000\n$5\tme\tME\tworking\t1990\n$6\thelp-4\tH4\twaiting\t1000\n";
    const helpers = try of(a, "ME", spawned, titles, listed, 2000);
    try testing.expectEqual(@as(usize, 4), helpers.len);
    try testing.expect(helpers[0].isFinished());
    try testing.expectEqualStrings("Gemini: probe", helpers[0].title);
    // Working, or idle only a moment: not finished.
    try testing.expect(!helpers[1].isFinished());
    try testing.expect(!helpers[2].isFinished());
    // Waiting a while: its turn is over.
    try testing.expect(helpers[3].isFinished());

    const text = (try finishedNote(a, helpers, null)).?;
    try testing.expect(std.mem.indexOf(u8, text, "- $1 help-1 · Gemini: probe · idle 16m\n") != null);
    try testing.expect(std.mem.indexOf(u8, text, "- $6 help-4 · waiting 16m\n") != null);
    try testing.expect(std.mem.indexOf(u8, text, "$2") == null);
    try testing.expect(std.mem.indexOf(u8, text, "Close it only when the feature is done, with `wex +close-terminal '<id>'`:\n") != null);
    try testing.expect(std.mem.indexOf(u8, (try finishedNote(a, helpers, "$1")).?, "$1") == null);
}

test "helpers: no map, no helpers" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    try testing.expectEqual(@as(usize, 0), (try of(arena.allocator(), "ME", "", "", "$1\th\tH1\t\t1\n", 9)).len);
}
