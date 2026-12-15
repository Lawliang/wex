const std = @import("std");
const Allocator = std.mem.Allocator;
const Action = @import("../../ghostty.zig").Action;
const protocol = @import("../../claude/protocol.zig");
const wex = @import("../../wex.zig");
const claude_state = @import("../../claude_state.zig");

pub const user_var_name = "LOSTTY_VISUAL";

pub const Options = struct {
    pub fn deinit(self: Options) void {
        _ = self;
    }

    /// Enables "-h" and "--help" to work.
    pub fn help(self: Options) !void {
        _ = self;
        return Action.help_error;
    }
};

const usage = "usage: wex +visual [--category Brainstorm|Verify|Planning|Research|Investigate|Marketing] <page.html>\n";

/// The kinds of page the side menu groups them by.
const categories = [_][]const u8{ "Brainstorm", "Verify", "Planning", "Research", "Investigate", "Marketing" };

/// The `visual` command lists an HTML page an agent wrote under its
/// terminal in Wex's side menu, which opens it over the window (the Orca
/// edition's take on Orca's `::orca-visual`): `wex +visual chart.html`.
/// The page runs offline, reads only its own folder, and can't talk to
/// Wex. Running it again on the same page marks it new and reloads it. `--category` says what kind of
/// page it is, for the side menu's groups. The path reaches the app as the
/// LOSTTY_VISUAL user var, made absolute, then a tab and the category when there is one. A path that
/// isn't an existing
/// .html or .htm file prints usage and exits 2; outside a Wex terminal
/// it says so and exits 1.
pub fn run(gpa: Allocator) !u8 {
    var arena_state = std.heap.ArenaAllocator.init(gpa);
    defer arena_state.deinit();
    const alloc = arena_state.allocator();

    const stderr = std.fs.File.stderr();
    const argv = try std.process.argsAlloc(alloc);
    const args = parse(argv) orelse {
        try stderr.writeAll(usage);
        return 2;
    };
    const absolute = std.fs.cwd().realpathAlloc(alloc, args.path) catch {
        try stderr.writeAll("visual: no such file\n");
        return 2;
    };
    const value = if (args.category) |category| try std.fmt.allocPrint(alloc, "{s}\t{s}", .{ absolute, category }) else absolute;
    const seq = try protocol.encodeUserVar(alloc, user_var_name, value, claude_state.inTmux());
    if (wex.env("SURFACE") == null or !claude_state.send(alloc, seq)) {
        try stderr.writeAll("Not in a Wex terminal\n");
        return 1;
    }
    var out_buf: [1024]u8 = undefined;
    var out = std.fs.File.stdout().writer(&out_buf);
    try out.interface.print("listed {s} under this terminal in Wex's side menu\n", .{absolute});
    try out.interface.flush();
    return 0;
}

const Args = struct { path: []const u8, category: ?[]const u8 = null };

/// The one page path after `+visual`, when it names an .html or .htm file, and its category, spelled
/// as one of `categories` (any case), when `--category` gives one.
fn parse(argv: []const []const u8) ?Args {
    var path: ?[]const u8 = null;
    var category: ?[]const u8 = null;
    var i: usize = 1;
    while (i < argv.len) : (i += 1) {
        const arg = argv[i];
        if (std.mem.eql(u8, arg, "+visual")) continue;
        const named = if (std.mem.startsWith(u8, arg, "--category=")) arg["--category=".len..] else if (std.mem.eql(u8, arg, "--category")) blk: {
            i += 1;
            if (i == argv.len) return null;
            break :blk argv[i];
        } else null;
        if (named) |name| {
            category = for (categories) |known| {
                if (std.ascii.eqlIgnoreCase(known, name)) break known;
            } else return null;
            continue;
        }
        if (path != null) return null;
        path = arg;
    }
    const page = path orelse return null;
    const ext = std.fs.path.extension(page);
    if (!std.ascii.eqlIgnoreCase(ext, ".html") and !std.ascii.eqlIgnoreCase(ext, ".htm")) return null;
    return .{ .path = page, .category = category };
}

test "visual: parse" {
    const t = std.testing;
    try t.expectEqualStrings("chart.html", parse(&.{ "lostty", "+visual", "chart.html" }).?.path);
    try t.expectEqualStrings("/tmp/a/B.HTM", parse(&.{ "lostty", "+visual", "/tmp/a/B.HTM" }).?.path);
    try t.expect(parse(&.{ "lostty", "+visual", "chart.html" }).?.category == null);
    try t.expectEqualStrings("Verify", parse(&.{ "lostty", "+visual", "--category", "verify", "a.html" }).?.category.?);
    try t.expectEqualStrings("Research", parse(&.{ "lostty", "+visual", "a.html", "--category=Research" }).?.category.?);
    try t.expect(parse(&.{ "lostty", "+visual", "--category", "Misc", "a.html" }) == null);
    try t.expect(parse(&.{ "lostty", "+visual", "a.html", "--category" }) == null);
    try t.expect(parse(&.{ "lostty", "+visual" }) == null);
    try t.expect(parse(&.{ "lostty", "+visual", "notes.md" }) == null);
    try t.expect(parse(&.{ "lostty", "+visual", "a.html", "b.html" }) == null);
}

test "visual: the page reaches the app as LOSTTY_VISUAL" {
    const t = std.testing;
    const seq = try protocol.encodeUserVar(t.allocator, user_var_name, "/tmp/chart.html", false);
    defer t.allocator.free(seq);
    try t.expectEqualStrings("\x1b]1337;SetUserVar=LOSTTY_VISUAL=L3RtcC9jaGFydC5odG1s\x07", seq);
}
