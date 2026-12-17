const std = @import("std");
const Io = std.Io;

inline fn convert(c: u8) ?u8 {
    switch (c) {
        'r' => return 0,
        'o' => return 1,
        'y' => return 2,
        'g' => return 3,
        'b' => return 4,
        'v' => return 5,
        else => return null,
    }
}

inline fn map(from: u8, to: u8) u8 {
    const a = ((6 + to) - from) % 6;
    if (a == 0) {
        return 6;
    } else {
        return a;
    }
}

fn runProg(bytes: []const u8) u64 {
    var total: u64 = 0;
    var current: u8 = 0;
    for (bytes) |byte| {
        const n = convert(byte);
        if (n) |i| {
            total += map(current, i);
            current = i;
        }
    }
    return total;
}

inline fn takeNext(counts: *[6]u16, current: u8) ?struct { u8, u16 } {
    for (counts, 1..) |_, i| {
        const j = (current + 6 - i) % 6;
        const count = counts[j];
        if (count != 0) {
            const value = counts[j];
            counts[j] = 0;
            return .{ @intCast(j), value };
        }
    }
    return null;
}

fn optimalProg(bytes: []const u8) u64 {
    var counts = [_]u16{ 0, 0, 0, 0, 0, 0 };
    for (bytes) |byte| {
        if (convert(byte)) |n| {
            counts[n] += 1;
        }
    }

    // handle r
    var total = counts[0] * 6;
    counts[0] = 0;

    var current: u8 = 0;

    while (true) {
        const maybe = takeNext(&counts, current);
        if (maybe) |next| {
            total += map(current, next.@"0");
            current = next.@"0";
            total += (next.@"1" - 1) * 6;
        } else {
            return total;
        }
    }
}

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

    const total = runProg(memmap.memory);

    std.log.info("{d}", .{total});

    const optimal = optimalProg(memmap.memory);

    std.log.info("{d}", .{optimal});
}

test "example0" {
    const prog = "roygbv";

    try std.testing.expectEqual(11, runProg(prog));
}

test "example1" {
    const prog = "vbgyor";

    try std.testing.expectEqual(30, runProg(prog));
}
test "example2" {
    const prog = "vvvvvv";

    try std.testing.expectEqual(35, runProg(prog));
}

test "part2example0" {
    const prog = "rybryb";

    try std.testing.expectEqual(32, optimalProg(prog));
}

test "part2example1" {
    const prog = "vrvbvg";

    try std.testing.expectEqual(33, optimalProg(prog));
}

test "part2example2" {
    const prog = "groovyyoyo";

    try std.testing.expectEqual(55, optimalProg(prog));
}
test "part2example3" {
    const prog = "roygbvroygbvroygbv";

    try std.testing.expectEqual(103, optimalProg(prog));
}
