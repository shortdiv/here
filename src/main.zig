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

    const raw_command = args.next() orelse {
        std.debug.print("missing command\n", .{});
        return;
    };

    const command = std.meta.stringToEnum(Command, raw_command) orelse {
        std.debug.print("unknown command: {s}\n", .{raw_command});
        return;
    };

    switch (command) {
        .detect => try stdout.print("detect\n", .{}),
        .ports => try ports.run(allocator, init.io, stdout),
    }

    try stdout.flush();
}
