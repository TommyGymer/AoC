const std = @import("std");
const Io = std.Io;

const Button = struct {
    const Type = enum { Number, Multiplier, Divisor, Map, Octal, Backspace };
    type: Type = undefined,
    value: u64 = undefined,
    to: u64 = undefined,

    fn init(buffer: []const u8) ?Button {
        var t: Type = undefined;
        std.log.info("parsing {s}", .{buffer});

        if (buffer[0] != '[') {
            return null;
        }

        switch (buffer[1]) {
            '*' => {
                t = Type.Multiplier;
            },
            '/' => {
                t = Type.Divisor;
            },
            'o' => {
                t = Type.Octal;
            },
            'b' => {
                t = Type.Backspace;
            },
            '0'...'9' => {
                t = Type.Number; // or Type.Map
            },
            else => {
                return null;
            },
        }

        switch (t) {
            Type.Octal, Type.Backspace => {
                return .{ .type = t, .value = 0, .to = 0 };
            },
            else => {},
        }

        var v: u64 = undefined;

        switch (t) {
            Type.Multiplier, Type.Divisor => {
                v = buffer[2] & 0xf;
                return .{ .type = t, .value = v, .to = 0 };
            },
            else => {},
        }

        switch (buffer[2]) {
            ']' => {
                t = Type.Number;
                v = buffer[1] & 0xf;
                return .{ .type = t, .value = v, .to = 0 };
            },
            '-' => {
                t = Type.Map;
                v = buffer[1] & 0xf;
                const to = buffer[4] & 0xf;
                return .{ .type = t, .value = v, .to = to };
            },
            else => {
                return null;
            },
        }
    }

    fn apply(self: *const Button, acc: u64) u64 {
        switch (self.type) {
            Type.Number => {
                return acc * 10 + self.value;
            },
            Type.Multiplier => {
                return acc * self.value;
            },
            Type.Divisor => {
                return acc / self.value;
            },
            Type.Backspace => {
                return acc / 10;
            },
            Type.Map => {
                if (acc == self.value) {
                    return self.to;
                }
                if (acc == 0) return acc;
                const size = std.math.log10_int(acc);
                var new = acc;
                for (0..size + 1) |i| {
                    const digit = (acc / std.math.pow(u64, 10, i)) % 10;
                    if (digit == self.value) {
                        new = new - digit * std.math.pow(u64, 10, i) + self.to * std.math.pow(u64, 10, i);
                    }
                }
                return new;
            },
            Type.Octal => {
                if (acc == 0) return acc;
                const size = std.math.log(u64, 8, acc);
                var new: u64 = 0;
                for (0..size + 1) |i| {
                    const digit = (acc / std.math.pow(u64, 8, size - i)) % 8;
                    new = new * 10 + digit;
                }
                return new;
            },
        }
    }
};

fn parseButtons(buffer: []const u8) ![]Button {
    var opCount: u64 = 0;
    for (buffer) |b| {
        if (b == '[') {
            opCount += 1;
        }
    }

    const ops = try std.heap.smp_allocator.alloc(Button, opCount);
    var n: usize = 0;

    var last: usize = 0;
    for (buffer, 0..) |_, i| {
        if (buffer[i] == ']') {
            if (Button.init(buffer[last .. i + 1])) |button| {
                ops[n] = button;
                n += 1;
            }
            last = i + 2;
        }
    }

    return ops;
}

fn part1(buffer: []const u8) !u64 {
    const ops = try parseButtons(buffer);
    defer std.heap.smp_allocator.free(ops);

    std.log.info("{any}", .{ops});

    var sum: u64 = 0;
    var set: std.bit_set.Static(1024) = .empty;

    for (ops) |op0| {
        for (ops) |op1| {
            for (ops) |op2| {
                const value = op2.apply(op1.apply(op0.apply(0)));
                if (!set.isSet(value)) {
                    sum += value;
                    set.set(value);
                }
            }
        }
    }

    return sum;
}

fn recurse(ops: *const []Button, set: *std.bit_set.Static(10000), acc: u64) u64 {
    var sum: u64 = 0;
    for (ops.*) |op| {
        const value = op.apply(acc);
        if (value < 10000) {
            if (!set.isSet(value)) {
                sum += value;
                set.set(value);
                sum += recurse(ops, set, value);
            }
        }
    }
    return sum;
}

fn part2(buffer: []const u8) !u64 {
    const ops = try parseButtons(buffer);
    defer std.heap.smp_allocator.free(ops);

    var set: std.bit_set.Static(10000) = .empty;

    return recurse(&ops, &set, 0);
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

    const sum = try part1(memmap.memory);
    std.log.info("sum: {d}", .{sum});

    const total = try part2(memmap.memory);
    std.log.info("total {d}", .{total});
}

test "[5]" {
    const b = Button.init("[5]").?;
    try std.testing.expectEqual(5, b.value);
    try std.testing.expectEqual(Button.Type.Number, b.type);
}
test "[0]" {
    const b = Button.init("[0]").?;
    try std.testing.expectEqual(0, b.value);
    try std.testing.expectEqual(Button.Type.Number, b.type);
}
test "[9]" {
    const b = Button.init("[9]").?;
    try std.testing.expectEqual(9, b.value);
    try std.testing.expectEqual(Button.Type.Number, b.type);
}

test "[*5]" {
    const b = Button.init("[*5]").?;
    try std.testing.expectEqual(5, b.value);
    try std.testing.expectEqual(Button.Type.Multiplier, b.type);
}
test "[*0]" {
    const b = Button.init("[*0]").?;
    try std.testing.expectEqual(0, b.value);
    try std.testing.expectEqual(Button.Type.Multiplier, b.type);
}
test "[*9]" {
    const b = Button.init("[*9]").?;
    try std.testing.expectEqual(9, b.value);
    try std.testing.expectEqual(Button.Type.Multiplier, b.type);
}

test "[/5]" {
    const b = Button.init("[/5]").?;
    try std.testing.expectEqual(5, b.value);
    try std.testing.expectEqual(Button.Type.Divisor, b.type);
}
test "[/0]" {
    const b = Button.init("[/0]").?;
    try std.testing.expectEqual(0, b.value);
    try std.testing.expectEqual(Button.Type.Divisor, b.type);
}
test "[/9]" {
    const b = Button.init("[/9]").?;
    try std.testing.expectEqual(9, b.value);
    try std.testing.expectEqual(Button.Type.Divisor, b.type);
}

test "[oct]" {
    const b = Button.init("[oct]").?;
    try std.testing.expectEqual(Button.Type.Octal, b.type);
}
test "[bksp]" {
    const b = Button.init("[bksp]").?;
    try std.testing.expectEqual(Button.Type.Backspace, b.type);
}

test "[0->9]" {
    const b = Button.init("[0->9]").?;
    try std.testing.expectEqual(0, b.value);
    try std.testing.expectEqual(9, b.to);
    try std.testing.expectEqual(Button.Type.Map, b.type);
}

test "example0" {
    const a = Button.init("[9]").?;
    const b = Button.init("[oct]").?;

    var acc: u64 = 0;

    acc = a.apply(acc);
    acc = b.apply(acc);

    try std.testing.expectEqual(11, acc);
}
test "example1" {
    const a = Button.init("[9]").?;

    var acc: u64 = 0;

    acc = a.apply(acc);
    acc = a.apply(acc);
    acc = a.apply(acc);

    try std.testing.expectEqual(999, acc);
}
test "example2" {
    const a = Button.init("[9]").?;
    const b = Button.init("[oct]").?;

    var acc: u64 = 0;

    acc = a.apply(acc);
    acc = a.apply(acc);
    acc = b.apply(acc);

    try std.testing.expectEqual(143, acc);
}
test "example3" {
    const a = Button.init("[9]").?;
    const b = Button.init("[8]").?;
    const c = Button.init("[bksp]").?;

    var acc: u64 = 0;

    acc = a.apply(acc);
    acc = b.apply(acc);
    acc = c.apply(acc);

    try std.testing.expectEqual(9, acc);
}
test "example4" {
    const a = Button.init("[9]").?;
    const b = Button.init("[8]").?;
    const c = Button.init("[9->3]").?;

    var acc: u64 = 0;

    acc = a.apply(acc);
    acc = b.apply(acc);
    acc = a.apply(acc);
    acc = c.apply(acc);

    try std.testing.expectEqual(383, acc);
}
