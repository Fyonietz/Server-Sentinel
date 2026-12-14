const std = @import("std");

const io = std.Io;

pub const LevelEnum = enum {
    debug,
    info,
    warn,
    err,

};

pub const Level = struct {
    level : LevelEnum,

    pub fn label(self:@This()) []const u8{
        return switch (self.level) {
            .debug => "DEBUG",
            .info => "INFO",
            .warn => "WARNING",
            .err => "ERROR"
        };
    }
};


