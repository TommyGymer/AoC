const std = @import("std");
const Io = std.Io;

const Map = struct {
    buffer: []const u8,
    n: usize,

    fn init(buffer: []const u8) Map {
        var n: usize = undefined;
        for (buffer, 0..) |byte, i| {
            if (byte == '\n') {
                n = i;
                break;
            }
        }
        return .{ .buffer = buffer, .n = n };
    }

    inline fn isTree(self: *const Map, x: usize, y: usize) bool {
        // add an extra to the length of each row to account for \n
        return self.buffer[x + y * (self.n + 1)] == '#';
    }

    inline fn findSquares(self: *const Map, x: usize, y: usize) u64 {
        if (self.isTree(x, y)) {
            // std.log.warn("checking tree at {d}, {d} for squares", .{ x, y });
            var count: u64 = 0;

            const smallestToWall: usize = @min(self.n - x, self.n - y);

            for (1..smallestToWall) |i| {
                // std.log.warn("checking square of size {d}", .{i});
                // std.log.warn("top right {d}, {d} was {any}", .{ x + i, y, self.isTree(x + i, y) });
                // std.log.warn("bottom left {d}, {d} was {any}", .{ x, y + i, self.isTree(x, y + i) });
                // std.log.warn("bottom right {d}, {d} was {any}", .{ x + i, y + i, self.isTree(x + i, y + i) });
                if (self.isTree(x + i, y) and self.isTree(x, y + i) and self.isTree(x + i, y + i)) {
                    // std.log.warn("found square at {d}, {d}", .{ x, y });
                    count += 1;
                }
            }

            return count;
        } else {
            return 0;
        }
    }

    fn totalSquares(self: *const Map) u64 {
        var count: u64 = 0;
        for (0..self.n) |y| {
            for (0..self.n) |x| {
                count += self.findSquares(x, y);
            }
        }
        return count;
    }
};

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

    const map = Map.init(memmap.memory);

    std.log.info("found {d} squares", .{map.totalSquares()});
}

test "example0" {
    const data = "#...#\n.....\n.....\n.....\n#...#\n";
    const map = Map.init(data);
    try std.testing.expectEqual(1, map.totalSquares());
}
test "example1" {
    const data = ".#..#\n.....\n.....\n.#..#\n.....\n";
    const map = Map.init(data);
    try std.testing.expectEqual(1, map.totalSquares());
}
test "example2" {
    const data = ".....\n.....\n.##..\n.##..\n.....\n";
    const map = Map.init(data);
    try std.testing.expectEqual(1, map.totalSquares());
}
test "example3" {
    const data = "#.###\n.##.#\n##.##\n.#.#.\n.##.#\n";
    const map = Map.init(data);
    try std.testing.expectEqual(1, map.totalSquares());
}
test "example4" {
    const data = "#..#\n.##.\n.##.\n#..#\n";
    const map = Map.init(data);
    try std.testing.expectEqual(2, map.totalSquares());
}
test "example5" {
    const data = "#...#..\n.......\n..#...#\n.......\n#...#..\n.......\n..#...#\n";
    const map = Map.init(data);
    try std.testing.expectEqual(2, map.totalSquares());
}
test "example6" {
    const data = ".##..\n.##.#\n.....\n#.##.\n..##.\n";
    const map = Map.init(data);
    try std.testing.expectEqual(2, map.totalSquares());
}
test "example7" {
    const data = "#.#.#\n.....\n#.#.#\n.....\n#.#.#\n";
    const map = Map.init(data);
    try std.testing.expectEqual(5, map.totalSquares());
}
test "example8" {
    const data = "#####\n#####\n#####\n#####\n#####\n";
    const map = Map.init(data);
    try std.testing.expectEqual(30, map.totalSquares());
}
