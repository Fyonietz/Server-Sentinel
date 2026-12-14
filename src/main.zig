const std = @import("std");
const log = @import("logger.zig");

pub fn main() void {
    const level : log.Level = .{ .level = .err };
    const tests = level.label();
    std.debug.print("[{s}] Hello World",.{tests});
}
