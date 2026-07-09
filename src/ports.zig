const std = @import("std");

pub fn run(allocator: std.mem.Allocator, io: std.Io, stdout: anytype) !void {
    const argv = [_][]const u8{ "lsof", "-iTCP", "-sTCP:LISTEN" };

    const result = try std.process.run(allocator, io, .{ .argv = &argv });
    defer {
        allocator.free(result.stdout);
        allocator.free(result.stderr);
    }

    try stdout.print("stdout: {s}", .{result.stdout});
    // std.log.info("stderr: {s}", .{result.stderr});
}
