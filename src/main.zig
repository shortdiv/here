const std = @import("std");
const ports = @import("ports.zig");

const Command = enum { detect, ports };

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    var args = try init.minimal.args.iterateAllocator(allocator);
    defer args.deinit();
    _ = args.next();

    var stdout_buffer: [256]u8 = undefined;
    var stdout_writer = std.Io.File.stdout().writer(init.io, &stdout_buffer);
    const stdout = &stdout_writer.interface;
    defer stdout.flush() catch {};

    var stderr_buffer: [256]u8 = undefined;
    var stderr_writer = std.Io.File.stderr().writer(init.io, &stderr_buffer);
    const stderr = &stderr_writer.interface;
    defer stderr.flush() catch {};

    const raw_command = args.next() orelse {
        try stderr.print("missing command\n", .{});
        return;
    };

    const command = std.meta.stringToEnum(Command, raw_command) orelse {
        try stderr.print("unknown command: {s}\n", .{raw_command});
        return;
    };

    switch (command) {
        .detect => try stdout.print("detect\n", .{}),
        .ports => try ports.run(allocator, init.io, stdout, stderr, &args),
    }
}
