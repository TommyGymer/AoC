const std = @import("std");
const Io = std.Io;

inline fn isValid(barcode: []const u8, length: usize) bool {
    var buf: [4096 * 8]u8 = std.mem.zeroes([4096 * 8]u8);
    for (barcode, 0..) |c, i| {
        if (buf[i % length] == 0) {
            buf[i % length] = c;
        } else if (buf[i % length] == '?') {
            buf[i % length] = c;
        } else if (c == '?') {
            continue;
        } else if (buf[i % length] != c) {
            return false;
        }
    }
    return true;
}

inline fn findShortestInstructions(barcode: []const u8) u64 {
    for (1..barcode.len + 1) |i| {
        std.log.warn("checking length {d}", .{i});
        if (isValid(barcode, i)) {
            return i;
        }
    }
    return 0;
}

inline fn totalLengths(buffer: []const u8) u64 {
    var total: u64 = 0;
    var prev: usize = 0;
    for (buffer, 0..) |_, i| {
        if (buffer[i] == '\n') {
            // std.log.info("{s}", .{buffer[prev..i]});
            total += findShortestInstructions(buffer[prev..i]);
            prev = i + 1;
        }
    }
    return total;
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

    const total = totalLengths(memmap.memory);

    std.log.info("{d}", .{total});

    var buffer = try std.heap.smp_allocator.alloc(u8, memmap.memory.len);
    defer std.heap.smp_allocator.free(buffer);

    var i: usize = 0;
    for (memmap.memory) |b| {
        if (b != '\n') {
            buffer[i] = b;
            i += 1;
        }
    }

    std.log.info("{d}", .{findShortestInstructions(buffer[0..i])});
}

test "isValid0length1" {
    const barcode = "rgbrgbrgbrgb";
    try std.testing.expect(!isValid(barcode, 1));
}
test "isValid0length2" {
    const barcode = "rgbrgbrgbrgb";
    try std.testing.expect(!isValid(barcode, 2));
}
test "isValid0length3" {
    const barcode = "rgbrgbrgbrgb";
    try std.testing.expect(isValid(barcode, 3));
}
test "isValid0length4" {
    const barcode = "rgbrgbrgbrgb";
    try std.testing.expect(!isValid(barcode, 4));
}

test "isValid1length1" {
    const barcode = "?rv";
    try std.testing.expect(!isValid(barcode, 1));
}
test "isValid1length2" {
    const barcode = "?rv";
    try std.testing.expect(isValid(barcode, 2));
}

test "isValid2length1" {
    const barcode = "o??v???y";
    try std.testing.expect(!isValid(barcode, 1));
}
test "isValid2length2" {
    const barcode = "o??v???y";
    try std.testing.expect(!isValid(barcode, 2));
}
test "isValid2length3" {
    const barcode = "o??v???y";
    try std.testing.expect(!isValid(barcode, 3));
}
test "isValid2length4" {
    const barcode = "o??v???y";
    try std.testing.expect(!isValid(barcode, 4));
}
test "isValid2length5" {
    const barcode = "o??v???y";
    try std.testing.expect(isValid(barcode, 5));
}

test "example0" {
    try std.testing.expectEqual(3, findShortestInstructions("rgbrgbrgbrgb"));
}
test "example1" {
    try std.testing.expectEqual(2, findShortestInstructions("?rv"));
}
test "example2" {
    try std.testing.expectEqual(5, findShortestInstructions("o??v???y"));
}
test "example3" {
    try std.testing.expectEqual(4, findShortestInstructions("??bg?v??"));
}
test "example4" {
    try std.testing.expectEqual(1, findShortestInstructions("??b?????"));
}
test "example5" {
    try std.testing.expectEqual(1, findShortestInstructions("???"));
}

test "edge0" {
    try std.testing.expectEqual(1, findShortestInstructions("??"));
}
test "edge1" {
    try std.testing.expectEqual(1, findShortestInstructions("?"));
}
test "edge2" {
    try std.testing.expectEqual(2, findShortestInstructions("ab"));
}

test "exampleAll" {
    try std.testing.expectEqual(16, totalLengths("rgbrgbrgbr\n?rv\no??v???y\n??bg?v??\n??b?????\n???\n"));
}
test "exampleAllPart2" {
    const input = "rro??\n?g\n?g???\n??r?????\n??g?\n??\nyy?v?o\n???v\nb?g??\n?y??v?or\n????r?o\n??\n?????\n?r??v?r";

    var buffer = try std.heap.smp_allocator.alloc(u8, input.len);
    defer std.heap.smp_allocator.free(buffer);

    var i: usize = 0;
    for (input) |b| {
        std.log.warn("{d} {c}", .{ i, b });
        if (b != '\n') {
            buffer[i] = b;
            i += 1;
        }
    }

    std.log.warn("{s}", .{buffer[0..i]});

    try std.testing.expectEqual(16, findShortestInstructions(buffer[0..i]));
}
