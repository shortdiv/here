const std = @import("std");

const Error = error{ LsofFailed, LsofTerminated, LsofUnknownExit };

pub fn run(allocator: std.mem.Allocator, io: std.Io, stdout: anytype, stderr: anytype, args: anytype) !void {
    const raw_flag: []const u8 = args.next() orelse "help";
    var port_num: ?u16 = null;

    if (std.mem.eql(u8, raw_flag, "--port")) {
        const raw_port = args.next() orelse {
            try stderr.print("missing port value\n", .{});
            return;
        };
        port_num = std.fmt.parseInt(u16, raw_port, 10) catch {
            try stderr.print("invalid port: {s}\n", .{raw_port});
            return;
        };
    }
    const port_arg =
        if (port_num) |port|
            try std.fmt.allocPrint(allocator, "-iTCP:{d}", .{port})
        else
            "-iTCP";

    const argv = [_][]const u8{ "lsof", port_arg, "-sTCP:LISTEN" };

    const result = try std.process.run(allocator, io, .{ .argv = &argv });

    switch (result.term) {
        .exited => |code| {
            if (code != 0) {
                if (result.stdout.len == 0 and result.stderr.len == 0) {
                    try stdout.print("no listener found\n", .{});
                    return;
                }
                if (result.stderr.len == 0) {
                    try stderr.print("lsof exited with status {}\n", .{code});
                } else {
                    try stderr.print("{s}", .{result.stderr});
                }
                return Error.LsofFailed;
            }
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

    try stdout.print("{s}", .{result.stdout});
}
