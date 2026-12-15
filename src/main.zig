const std = @import("std");
const Io = std.Io;
const LoggerMod = @import("logger.zig");
const Logger = LoggerMod.Logger;
const cli = @import("cli.zig");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    // --- Memori -----------------------------------------------------------
    // gpa  : umur panjang / alokasi yang dibebaskan satu per satu.
    // arena: satu arena per run, dilepas sekaligus saat program selesai.
    const gpa = init.gpa;
    var run_arena: std.heap.ArenaAllocator = .init(gpa);
    defer run_arena.deinit();
    const arena = run_arena.allocator();

    // IO

    var out_buf: [4096]u8 = undefined;
    var out_w = Io.File.stdout().writer(io, &out_buf);
    const out = &out_w.interface;
    defer out.flush() catch {};

    var log_buf: [1024]u8 = undefined;
    var log_w = Io.File.stderr().writer(io, &log_buf);
    var log = Logger.init(io, &log_w.interface, .debug);
    const err_out = &log_w.interface;

    defer log.flush();

    // --- Argumen ----------------------------------------------------------
    const args = try init.minimal.args.toSlice(arena);
    const rest = if (args.len > 0) args[1..] else args;

    const cfg = cli.parse(rest) catch |e| switch (e) {
        error.HelpRequested => {
            try out.writeAll(cli.usage);
            return;
        },
        else => {
            log.err(.Main, "{s}", .{cli.describe(e)});
            err_out.writeAll(cli.usage) catch {};
            // exit() melewati `defer`, jadi flush manual dulu.
            out.flush() catch {};
            log.flush();
            std.process.exit(2);
        },
    };

    if (cfg.verbose) log.min_level = .debug;

    log.info(.Main, "Starting Sentinel...", .{});
    log.info(.Main, "mode={s} target={s}", .{ @tagName(cfg.mode), cfg.root });
    log.info(.Arbiter, "Sentinel Found Out Issue(s)", .{});
}
