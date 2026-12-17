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

    inline fn printSquare(x0: u64, y0: u64, x1: u64, y1: u64, x2: u64, y2: u64, x3: u64, y3: u64) void {
        const xMin: u64 = @min(x0, x1, x2, x3);
        const xMax: u64 = @max(x0, x1, x2, x3);

        const yMin: u64 = @min(y0, y1, y2, y3);
        const yMax: u64 = @max(y0, y1, y2, y3);

        var sb = std.testing.allocator.alloc(u8, (yMax + 1 - yMin) * (xMax + 1 - xMin + 1)) catch unreachable;
        var csb: usize = 0;

        for (yMin..yMax + 1) |y| {
            for (xMin..xMax + 1) |x| {
                if (x == x0 and y == y0) {
                    sb[csb] = '0';
                    csb += 1;
                } else if (x == x1 and y == y1) {
                    sb[csb] = '1';
                    csb += 1;
                } else if (x == x2 and y == y2) {
                    sb[csb] = '2';
                    csb += 1;
                } else if (x == x3 and y == y3) {
                    sb[csb] = '3';
                    csb += 1;
                } else {
                    sb[csb] = '.';
                    csb += 1;
                }
            }
            sb[csb] = '\n';
            csb += 1;
        }

        std.log.warn("top at ({d}, {d})\n{s}", .{ x0, y0, sb });
        std.testing.allocator.free(sb);
    }

    inline fn findRotatedSquares(self: *const Map, x: usize, y: usize) u64 {
        if (self.isTree(x, y)) {
            // std.log.warn("checking tree at {d}, {d}", .{ x, y });
            var count: u64 = 0;

            for (0..x + 1) |X| {
                for (1..self.n - y) |Y| {
                    if (x >= X and x + Y < self.n and y + X + Y < self.n) {
                        // std.log.warn("top left {d}, {d} was {any}", .{ x - X, y + Y, self.isTree(x - X, y + Y) });
                        // std.log.warn("bottom left {d}, {d} was {any}", .{ x + Y, y + X, self.isTree(x + Y, y + X) });
                        // std.log.warn("bottom right {d}, {d} was {any}", .{ x + X, y + X + Y, self.isTree(x + Y - X, y + X + Y) });
                        if (self.isTree(x - X, y + Y) and self.isTree(x + Y, y + X) and self.isTree(x + Y - X, y + X + Y)) {
                            // std.log.warn("found square ({d}, {d})({d}, {d})({d}, {d})({d}, {d})", .{ x, y, x - X, y + Y, x + Y, y + X, x + Y - X, y + X + Y });
                            // printSquare(x, y, x - X, y + Y, x + Y, y + X, x + Y - X, y + X + Y);
                            count += 1;
                        }
                    }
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

    fn totalRotatedSquares(self: *const Map) u64 {
        var count: u64 = 0;
        for (0..self.n) |y| {
            for (0..self.n) |x| {
                count += self.findRotatedSquares(x, y);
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

    std.log.info("found {d} rotated squares", .{map.totalRotatedSquares()});
}

// test "example0" {
//     const data = "#...#\n.....\n.....\n.....\n#...#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalSquares());
// }
// test "example1" {
//     const data = ".#..#\n.....\n.....\n.#..#\n.....\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalSquares());
// }
// test "example2" {
//     const data = ".....\n.....\n.##..\n.##..\n.....\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalSquares());
// }
// test "example3" {
//     const data = "#.###\n.##.#\n##.##\n.#.#.\n.##.#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalSquares());
// }
// test "example4" {
//     const data = "#..#\n.##.\n.##.\n#..#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(2, map.totalSquares());
// }
// test "example5" {
//     const data = "#...#..\n.......\n..#...#\n.......\n#...#..\n.......\n..#...#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(2, map.totalSquares());
// }
// test "example6" {
//     const data = ".##..\n.##.#\n.....\n#.##.\n..##.\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(2, map.totalSquares());
// }
// test "example7" {
//     const data = "#.#.#\n.....\n#.#.#\n.....\n#.#.#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(5, map.totalSquares());
// }
// test "example8" {
//     const data = "#####\n#####\n#####\n#####\n#####\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(30, map.totalSquares());
// }
//
// test "example9" {
//     const data = "#...#\n.....\n.....\n.....\n#...#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalRotatedSquares());
// }
// test "example10" {
//     const data = ".#...\n....#\n.....\n#....\n...#.\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalRotatedSquares());
// }
// test "example11" {
//     const data = "..#..\n.....\n#...#\n.....\n..#..\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalRotatedSquares());
// }
// test "example12" {
//     const data = "....#..\n.......\n#......\n.......\n......#\n.......\n..#....\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalRotatedSquares());
// }
// test "example13" {
//     const data = "#..#..#\n.......\n.......\n#..#..#\n.......\n.......\n#..#..#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(6, map.totalRotatedSquares());
// }
// test "example14" {
//     const data = "..#....\n....#..\n.#....#\n...#...\n#....#.\n..#....\n....#..\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(6, map.totalRotatedSquares());
// }
// test "example15" {
//     const data = "#.###\n.##.#\n##.##\n.#.#.\n.##.#\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(5, map.totalRotatedSquares());
// }
test "example16" {
    const data = "#######\n#######\n#######\n#######\n#######\n#######\n#######\n";
    const map = Map.init(data);
    try std.testing.expectEqual(196, map.totalRotatedSquares());
}
// test "example17" {
//     const data = "##\n##\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(1, map.totalRotatedSquares());
// }
// test "example18" {
//     const data = "###\n###\n###\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(6, map.totalRotatedSquares());
// }
// test "example19" {
//     const data = "...\n...\n...\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
// test "example20" {
//     const data = "...\n.#.\n...\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
// test "example21" {
//     const data = ".#.\n.#.\n.#.\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
// test "example22" {
//     const data = "...\n###\n...\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
// test "example23" {
//     const data = "...\n.##\n##.\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
// test "example24" {
//     const data = "....\n.##.\n##..\n....\n";
//     const map = Map.init(data);
//     try std.testing.expectEqual(0, map.totalRotatedSquares());
// }
