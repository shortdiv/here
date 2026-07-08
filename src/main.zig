const std = @import("std");
const Io = std.Io;

//define a cli
pub fn main(init: std.process.Init) !void {
    const io = init.io;
    try std.Io.File.stdout().writeStreamingAll(io, "Hello World\n");
}
