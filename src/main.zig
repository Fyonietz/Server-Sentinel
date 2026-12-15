const std = @import("std");
const Io = std.Io;
const LoggerMod = @import("logger.zig");
const Logger = LoggerMod.Logger;

pub fn main(init:std.process.Init) !void {
    const io = init.io;
    // var out_buf : [4096]u6 = undefined;
    // var out_w = Io.File.stdout().writer(io, &out_buf);
    // const out = &out_w.interface;
    // defer out.flush() catch {};
    var log_buf: [1024]u8 = undefined;
    var log_w = Io.File.stderr().writer(io, &log_buf);
    var log = Logger.init(io, &log_w.interface, .debug);
    defer log.flush();
    log.info(.Main, "Starting Sentinel...", .{});
}

