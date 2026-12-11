//! What the owner asked a pane's agent, and how it answered, for the pin
//! above the terminal: one JSON line each in
//! `~/Library/Application Support/Lostty/turn-view/asks/<pane>.jsonl`. The
//! app reads it when a hook's message says `ask`, as a prompt can outgrow
//! what a message holds, and when it first shows the pane after a launch.
//! Only the owner can read it. Once the agent leaves, it waits as `.gone`,
//! in case the same conversation is opened again.
//! See docs/superpowers/specs/2026-12-11-lostty-turn-view-design.md.

const std = @import("std");
const Allocator = std.mem.Allocator;
const Value = std.json.Value;
const Kind = @import("protocol.zig").Kind;
const speak = @import("speak.zig");

pub const By = enum { you, agent };

/// Under $HOME.
pub const folder = "Library/Application Support/Lostty/turn-view/asks";

/// A longer text keeps its start and its end.
const text_max = 8000;
/// Past this the file keeps only its last lines.
const file_max = 256 << 10;
const kept_lines = 40;
/// `PaneTurns` (macOS) gives it the same one when a shell takes the pane back.
const gone_suffix = ".gone";

/// The words of the prompt a hook's input names, unless another agent or a
/// finished task sent them: `raw` is as the agent sent it, as only Claude's
/// and Codex's say `prompt`.
pub fn prompt(kind: Kind, raw: Value) ?[]const u8 {
    if (speak.isSubagent(raw)) return null;
    const text = field(raw, if (kind == .agy) "lastUserInput" else "prompt") orelse return null;
    for ([_][]const u8{ "<task-notification>", "<cross-session-message", "<teammate-message", "Another Claude session sent a message", "[SYSTEM NOTIFICATION" }) |mark| {
        if (std.mem.startsWith(u8, text, mark)) return null;
    }
    return text;
}

/// How the agent ended its turn, when its Stop hook says.
pub fn reply(raw: Value) ?[]const u8 {
    if (speak.isSubagent(raw)) return null;
    return field(raw, "last_assistant_message");
}

/// The session a hook's input names.
pub fn session(raw: Value) []const u8 {
    return field(raw, "session_id") orelse field(raw, "conversationId") orelse "";
}

fn field(raw: Value, name: []const u8) ?[]const u8 {
    if (raw != .object) return null;
    const v = raw.object.get(name) orelse return null;
    if (v != .string) return null;
    const text = std.mem.trim(u8, v.string, " \t\r\n");
    return if (text.len == 0) null else text;
}

pub fn path(alloc: Allocator, home: []const u8, pane: []const u8) ?[]const u8 {
    if (!speak.isPaneId(pane)) return null;
    return std.fmt.allocPrint(alloc, "{s}/{s}/{s}.jsonl", .{ home, folder, pane }) catch null;
}

/// Adds `text` to `file`; false when it couldn't.
pub fn keep(alloc: Allocator, file: []const u8, by: By, text: []const u8, id: []const u8, at_ms: i64) bool {
    const line = entry(alloc, by, text, id, at_ms) catch return false;
    append(alloc, file, line) catch return false;
    return true;
}

/// The agent left the pane.
pub fn ended(alloc: Allocator, file: []const u8) void {
    const gone = std.mem.concat(alloc, u8, &.{ file, gone_suffix }) catch return;
    std.fs.renameAbsolute(file, gone) catch {};
}

/// A session started in the pane: what was asked stays only when it is the
/// same conversation, opened again.
pub fn started(alloc: Allocator, file: []const u8, source: []const u8, id: []const u8) void {
    if (std.mem.eql(u8, source, "compact")) return;
    const gone = std.mem.concat(alloc, u8, &.{ file, gone_suffix }) catch return;
    std.fs.renameAbsolute(gone, file) catch {};
    if (std.mem.eql(u8, source, "resume")) {
        const text = std.fs.cwd().readFileAlloc(alloc, file, 4 << 20) catch return;
        const trimmed = std.mem.trimRight(u8, text, "\n");
        const last = trimmed[if (std.mem.lastIndexOfScalar(u8, trimmed, '\n')) |i| i + 1 else 0..];
        const value = std.json.parseFromSliceLeaky(Value, alloc, last, .{}) catch return;
        if (std.mem.eql(u8, field(value, "session") orelse "", id)) return;
    }
    std.fs.deleteFileAbsolute(file) catch {};
}

fn entry(alloc: Allocator, by: By, text: []const u8, id: []const u8, at_ms: i64) ![]u8 {
    const json = try std.json.Stringify.valueAlloc(alloc, .{
        .at = at_ms,
        .by = by,
        .session = id,
        .text = try clip(alloc, text),
    }, .{});
    return std.mem.concat(alloc, u8, &.{ json, "\n" });
}

fn clip(alloc: Allocator, text: []const u8) ![]const u8 {
    if (text.len <= text_max) return text;
    var head: usize = text_max / 2;
    while (head > 0 and text[head] & 0xC0 == 0x80) head -= 1;
    var tail: usize = text.len - text_max / 2;
    while (tail < text.len and text[tail] & 0xC0 == 0x80) tail += 1;
    return std.mem.concat(alloc, u8, &.{ text[0..head], "\n…\n", text[tail..] });
}

/// Holds the file's lock throughout, as hooks run side by side.
fn append(alloc: Allocator, file: []const u8, line: []const u8) !void {
    if (std.fs.path.dirname(file)) |dir| try std.fs.cwd().makePath(dir);
    const f = try std.fs.createFileAbsolute(file, .{ .truncate = false, .read = true, .mode = 0o600 });
    defer f.close();
    std.posix.flock(f.handle, std.posix.LOCK.EX) catch {};
    if (try f.getEndPos() > file_max) {
        const text = try f.readToEndAlloc(alloc, 4 << 20);
        const last = lastLines(text, kept_lines);
        try f.setEndPos(0);
        try f.seekTo(0);
        try f.writeAll(last);
    }
    try f.seekFromEnd(0);
    try f.writeAll(line);
}

fn lastLines(text: []const u8, count: usize) []const u8 {
    var start = text.len;
    var left = count + 1;
    while (start > 0) {
        if (text[start - 1] == '\n') {
            left -= 1;
            if (left == 0) return text[start..];
        }
        start -= 1;
    }
    return text;
}

const testing = std.testing;
const protocol = @import("protocol.zig");

test "asks: each agent's prompt, and only the owner's" {
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    try testing.expectEqualStrings("fix the bar", prompt(.claude, protocol.parseInput(a, "{\"prompt\":\" fix the bar\\n\"}")).?);
    try testing.expectEqualStrings("fix it", prompt(.codex, protocol.parseInput(a, "{\"prompt\":\"fix it\"}")).?);
    try testing.expectEqualStrings("fix it", prompt(.agy, protocol.parseInput(a, "{\"lastUserInput\":\"fix it\",\"invocationNum\":0}")).?);
    for ([_][]const u8{
        "{}",
        "{\"prompt\":\"  \"}",
        "{\"prompt\":\"<task-notification>\\n<task-id>b</task-id>\"}",
        "{\"prompt\":\"<cross-session-message from=\\\"x\\\">hi\"}",
        "{\"prompt\":\"hi\",\"agent_id\":\"a1\"}",
    }) |text| try testing.expect(prompt(.claude, protocol.parseInput(a, text)) == null);
    try testing.expectEqualStrings("Done. Install it?", reply(protocol.parseInput(a, "{\"last_assistant_message\":\"Done. Install it?\"}")).?);
}

test "asks: kept a line each, only for the owner to read, and cut when long" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const root = try tmp.dir.realpathAlloc(a, ".");
    const file = try std.fs.path.join(a, &.{ root, "asks", "p.jsonl" });
    try testing.expect(keep(a, file, .you, "line one\nline \"two\"", "s1", 1700));
    try testing.expect(keep(a, file, .agent, "é" ** 5000, "s1", 1800));
    const text = try tmp.dir.readFileAlloc(a, "asks/p.jsonl", 1 << 20);
    try testing.expectEqual(@as(usize, 2), std.mem.count(u8, text, "\n"));
    try testing.expect(std.mem.startsWith(u8, text, "{\"at\":1700,\"by\":\"you\",\"session\":\"s1\",\"text\":\"line one\\nline \\\"two\\\"\"}\n"));
    try testing.expect(std.unicode.utf8ValidateSlice(text) and text.len < text_max + 200);
    const stat = try tmp.dir.statFile("asks/p.jsonl");
    try testing.expectEqual(@as(std.fs.File.Mode, 0o600), stat.mode & 0o777);
}

test "asks: the same conversation opened again keeps them, a new one doesn't" {
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const a = arena.allocator();
    const root = try tmp.dir.realpathAlloc(a, ".");
    const file = try std.fs.path.join(a, &.{ root, "p.jsonl" });
    try testing.expect(keep(a, file, .you, "fix it", "s1", 1));
    started(a, file, "compact", "s1");
    started(a, file, "resume", "s1");
    try tmp.dir.access("p.jsonl", .{});
    ended(a, file);
    try testing.expectError(error.FileNotFound, tmp.dir.access("p.jsonl", .{}));
    started(a, file, "resume", "s1");
    try tmp.dir.access("p.jsonl", .{});
    started(a, file, "resume", "s2");
    try testing.expectError(error.FileNotFound, tmp.dir.access("p.jsonl", .{}));
    try testing.expect(keep(a, file, .you, "fix it", "s1", 1));
    started(a, file, "clear", "s1");
    try testing.expectError(error.FileNotFound, tmp.dir.access("p.jsonl", .{}));
}

test "asks: a full file keeps its last lines" {
    try testing.expectEqualStrings("b\nc\n", lastLines("a\nb\nc\n", 2));
    try testing.expectEqualStrings("a\n", lastLines("a\n", 2));
    try testing.expectEqualStrings("", lastLines("", 2));
}
