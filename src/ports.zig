const std = @import("std");

pub fn run(allocator: std.mem.Allocator, io: std.Io, stdout: anytype) !void {
    const argv = [_][]const u8{ "lsof", "-iTCP", "-sTCP:LISTEN" };

    const result = try std.process.run(allocator, io, .{ .argv = &argv });

    try stdout.print("{s}", .{result.stdout});
}
