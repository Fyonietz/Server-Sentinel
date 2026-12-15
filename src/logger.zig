const std = @import("std");

const Io = std.Io;

pub const LevelEnum = enum {
    debug,
    info,
    warn,
    err,
};

pub const Level = struct {
    level: LevelEnum,

    pub fn label(self: @This()) []const u8 {
        return switch (self.level) {
            .debug => "DEBUG",
            .info => "INFO",
            .warn => "WARNING",
            .err => "ERROR",
        };
    }
};

pub const Stage = enum { Main, Walker, Checker, Arbiter, Reporter, Informer, Logger };

pub const Logger = struct {
    io: Io,
    out: *Io.Writer,
    min_level: LevelEnum = .info,

    pub fn init(io: Io, out: *Io.Writer, min_level: LevelEnum) @This() {
        return .{ .io = io, .out = out, .min_level = min_level };
    }

    pub fn log(self: *@This(), level: Level, stage: Stage, comptime fmt: []const u8, args: anytype) void {
        if (@backingInt(level.level) < @backingInt(self.min_level)) return;
        self.write(level, stage, fmt, args) catch {};
    }

    pub fn debug(self: *@This(), stage: Stage, comptime fmt: []const u8, args: anytype) void {
        self.log(.{ .level = .debug }, stage, fmt, args);
    }
    pub fn info(self: *@This(), stage: Stage, comptime fmt: []const u8, args: anytype) void {
        self.log(.{ .level = .info }, stage, fmt, args);
    }
    pub fn warn(self: *@This(), stage: Stage, comptime fmt: []const u8, args: anytype) void {
        self.log(.{ .level = .warn }, stage, fmt, args);
    }
    pub fn err(self: *@This(), stage: Stage, comptime fmt: []const u8, args: anytype) void {
        self.log(.{ .level = .err }, stage, fmt, args);
    }

    pub fn flush(self: *@This()) void {
        self.out.flush() catch {};
    }

    pub fn write(
        self: *@This(),
        level: Level,
        stage: Stage,
        comptime fmt: []const u8,
        args: anytype,
    ) !void {
        const now = Io.Timestamp.now(self.io, .real);
        const secs: u64 = @intCast(@max(now.toSeconds(), 0));

        const es = std.time.epoch.EpochSeconds{ .secs = secs };
        const day = es.getEpochDay().calculateYearDay();
        const md = day.calculateMonthDay();
        const ds = es.getDaySeconds();

        try self.out.print(
            "{s} [{s}] {d:0>4}-{d:0>2}-{d:0>2}T{d:0>2}:{d:0>2}:{d:0>2}Z\n",
            .{
                level.label(),
                @tagName(stage),
                day.year,
                md.month.numeric(),
                md.day_index + 1,
                ds.getHoursIntoDay(),
                ds.getMinutesIntoHour(),
                ds.getSecondsIntoMinute(),
            },
        );

        var buffer: [4096]u8 = undefined;
        const message = try std.fmt.bufPrint(&buffer, fmt, args);

        var lines = std.mem.splitScalar(u8, message, '\n');
        var first = true;

        while (lines.next()) |line| {
            if (first) {
                try self.out.print("  └─ {s}\n", .{line});
                first = false;
            } else {
                try self.out.print("     {s}\n", .{line});
            }
        }
    }
}; //Logger
