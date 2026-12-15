//! CLI argument parsing. Pure function: accepts a list of strings and returns a `Config`.
//! Does not perform IO, making it easy to test with `zig test src/cli.zig`.
//!
//! Command format:
//!   server-sentinel scan --mode <git|deploy> [--verbose] <directory>

const std = @import("std");

pub const Mode = enum { git, deploy };

pub const Config = struct {
    mode: Mode,
    root: []const u8,
    verbose: bool = false,
};

pub const ParseError = error{
    HelpRequested,
    MissingCommand,
    UnknownCommand,
    MissingMode,
    DuplicateMode,
    InvalidMode,
    MissingValue,
    UnknownOption,
    MissingRoot,
    ExtraArgument,
};

pub const usage =
    \\Usage:
    \\  server-sentinel scan --mode <git|deploy> [--verbose] <directory>
    \\
    \\Options:
    \\  --mode <git|deploy>   Required. Project discovery method:
    \\                          git     search for a .git entry
    \\                          deploy  search for Dockerfile / docker-compose.yml
    \\  -v, --verbose         Show debug logs
    \\  -h, --help            Display this help message
    \\
;

/// Returns a short, user-friendly error message.
pub fn describe(err: ParseError) []const u8 {
    return switch (err) {
        error.HelpRequested => "Help requested",
        error.MissingCommand => "Command is missing (use: scan)",
        error.UnknownCommand => "Unknown command (use: scan)",
        error.MissingMode => "--mode is required (git or deploy)",
        error.DuplicateMode => "--mode specified more than once",
        error.InvalidMode => "Invalid --mode value (choose: git or deploy)",
        error.MissingValue => "Option requires a value",
        error.UnknownOption => "Unknown option",
        error.MissingRoot => "Target directory is missing",
        error.ExtraArgument => "Too many arguments; only one directory is accepted",
    };
}

/// `args` WITHOUT the program name (starts with the command).
pub fn parse(args: []const [:0]const u8) ParseError!Config {
    // -h/--help takes precedence over all other errors, regardless of position.
    for (args) |a| {
        if (std.mem.eql(u8, a, "-h") or std.mem.eql(u8, a, "--help")) return error.HelpRequested;
    }

    if (args.len == 0) return error.MissingCommand;
    if (!std.mem.eql(u8, args[0], "scan")) return error.UnknownCommand;

    var mode: ?Mode = null;
    var root: ?[]const u8 = null;
    var verbose = false;

    var i: usize = 1;
    while (i < args.len) : (i += 1) {
        const a: []const u8 = args[i];

        if (std.mem.eql(u8, a, "-v") or std.mem.eql(u8, a, "--verbose")) {
            verbose = true;
        } else if (std.mem.eql(u8, a, "--mode")) {
            i += 1;
            if (i >= args.len) return error.MissingValue;
            try setMode(&mode, args[i]);
        } else if (std.mem.startsWith(u8, a, "--mode=")) {
            try setMode(&mode, a["--mode=".len..]);
        } else if (a.len > 0 and a[0] == '-') {
            return error.UnknownOption;
        } else {
            if (root != null) return error.ExtraArgument;
            root = a;
        }
    }

    return .{
        .mode = mode orelse return error.MissingMode,
        .root = root orelse return error.MissingRoot,
        .verbose = verbose,
    };
}

fn setMode(slot: *?Mode, value: []const u8) ParseError!void {
    if (slot.* != null) return error.DuplicateMode;
    slot.* = std.meta.stringToEnum(Mode, value) orelse return error.InvalidMode;
}

// --- Tests ----------------------------------------------------------------

const testing = std.testing;

test "scan git with root" {
    const cfg = try parse(&.{ "scan", "--mode", "git", "/srv" });
    try testing.expectEqual(Mode.git, cfg.mode);
    try testing.expectEqualStrings("/srv", cfg.root);
    try testing.expect(!cfg.verbose);
}

test "--mode=deploy syntax and options in any order" {
    const cfg = try parse(&.{ "scan", "/opt", "-v", "--mode=deploy" });
    try testing.expectEqual(Mode.deploy, cfg.mode);
    try testing.expectEqualStrings("/opt", cfg.root);
    try testing.expect(cfg.verbose);
}

test "--mode is required" {
    try testing.expectError(error.MissingMode, parse(&.{ "scan", "/srv" }));
}

test "invalid and duplicate modes" {
    try testing.expectError(error.InvalidMode, parse(&.{ "scan", "--mode", "x", "/srv" }));
    try testing.expectError(error.DuplicateMode, parse(&.{ "scan", "--mode", "git", "--mode=deploy", "/srv" }));
}

test "missing --mode value" {
    try testing.expectError(error.MissingValue, parse(&.{ "scan", "/srv", "--mode" }));
}

test "missing and extra root arguments" {
    try testing.expectError(error.MissingRoot, parse(&.{ "scan", "--mode", "git" }));
    try testing.expectError(error.ExtraArgument, parse(&.{ "scan", "--mode", "git", "/a", "/b" }));
}

test "unknown command and option" {
    try testing.expectError(error.MissingCommand, parse(&.{}));
    try testing.expectError(error.UnknownCommand, parse(&.{"hapus"}));
    try testing.expectError(error.UnknownOption, parse(&.{ "scan", "--mode", "git", "--x", "/srv" }));
}

test "help takes precedence over other errors" {
    try testing.expectError(error.HelpRequested, parse(&.{ "scan", "-h" }));
    try testing.expectError(error.HelpRequested, parse(&.{"--help"}));
}
