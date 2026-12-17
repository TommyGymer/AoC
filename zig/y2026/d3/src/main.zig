const std = @import("std");
const Io = std.Io;

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const file = Io.Dir.cwd().openFile(io, "input.txt", .{}) catch |err| {
        std.log.err("Failed to open file: {s}", .{@errorName(err)});
        return;
    };
    defer file.close(io);

    const stat = try file.stat(io);

    const memmap = try file.createMemoryMap(io, .{ .len = stat.size, .protection = .{ .read = true } });
    std.log.defaultLog(std.log.Level.info, std.log.default_log_scope, "{d}", .{stat.size});

    std.log.info("{d}", .{memmap.memory.len});

    for (memmap.memory, 0..) |byte, i| {
        if (byte == '\n') {
            std.log.info("{d}", .{i});
            break;
        }
    }
}

test "example0" {
    try std.testing.expectEqual(1, 1);
}
