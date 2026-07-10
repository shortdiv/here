const std = @import("std");

const Error = error{ LsofFailed, LsofTerminated, LsofUnknownExit };

const Options = struct {
    port: ?u16 = null,
};

const ParseError = union(enum) {
    missing_port,
    invalid_port: []const u8,
    unknown_flag: []const u8,
};

const ParseResult = union(enum) { run: Options, err: ParseError };

pub fn run(allocator: std.mem.Allocator, io: std.Io, stdout: anytype, stderr: anytype, args: anytype) !void {
    const parsed = parseArgs(args);
    switch (parsed) {
        .err => |error_type| {
            switch (error_type) {
                .missing_port => try stderr.print("missing port value\n", .{}),
                .invalid_port => |raw_port| try stderr.print("invalid port: {s}\n", .{raw_port}),
                .unknown_flag => |flag| try stderr.print("unknown flag: {s}\n", .{flag}),
            }
            return;
        },
        .run => |options| {
            const argv = try buildArgv(allocator, options);
            const result = try std.process.run(allocator, io, .{ .argv = argv });
            try printResult(result, stdout, stderr);
        },
    }
}

fn parseArgs(args: anytype) ParseResult {
    const raw_flag = args.next() orelse return ParseResult{ .run = Options{} };
    var port_num: ?u16 = null;

    if (std.mem.eql(u8, raw_flag, "--port")) {
        const raw_port = args.next() orelse {
            return ParseResult{ .err = .missing_port };
        };
        port_num = std.fmt.parseInt(u16, raw_port, 10) catch {
            return ParseResult{ .err = .{ .invalid_port = raw_port } };
        };
        return ParseResult{ .run = Options{ .port = port_num } };
    }

    return ParseResult{ .err = .{ .unknown_flag = raw_flag } };
}

fn buildArgv(allocator: std.mem.Allocator, options: Options) ![]const []const u8 {
    const port_arg =
        if (options.port) |port|
            try std.fmt.allocPrint(allocator, "-iTCP:{d}", .{port})
        else
            "-iTCP";

    return try allocator.dupe([]const u8, &.{ "lsof", port_arg, "-sTCP:LISTEN" });
}

fn printResult(result: std.process.RunResult, stdout: anytype, stderr: anytype) !void {
    switch (result.term) {
        .exited => |code| {
            if (code == 0) {
                try stdout.print("{s}", .{result.stdout});
                return;
            }

            if (result.stdout.len == 0 and result.stderr.len == 0) {
                try stdout.print("no listener found\n", .{});
                return;
            }

            if (result.stderr.len != 0) {
                try stderr.print("{s}", .{result.stderr});
                return Error.LsofFailed;
            }

            try stderr.print("lsof exited with status {}\n", .{code});
            return Error.LsofFailed;
        },
        .stopped => |code| {
            try stderr.print("lsof stopped prematurely with status {}\n", .{code});
            return Error.LsofTerminated;
        },
        else => {
            try stderr.print("lsof did not exit normally\n", .{});
            return Error.LsofUnknownExit;
        },
    }
}
