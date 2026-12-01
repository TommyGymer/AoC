const std = @import("std");
const Io = std.Io;

const Tree = struct {
    root: *Node,
    pool: std.heap.memory_pool.Extra(Node, .{ .alignment = null, .growable = true }),

    const Node = struct {
        key: u8,
        value: u32,
        subtrees: [10]*Node,

        pub fn format(self: *Node, writer: *std.Io.Writer) std.Io.Writer.Error!void {
            try writer.print("{d}", .{self.subtrees.len});
        }
    };

    fn init() !Tree {
        var pool = try std.heap.MemoryPool(Tree.Node).initCapacity(std.heap.page_allocator, std.heap.pageSize() / @sizeOf(Tree.Node));

        return .{ .root = try pool.create(std.heap.page_allocator), .pool = pool };
    }

    fn deinit(self: *Tree) void {
        self.freeSubtree(self.root);
        self.pool.destroy(self.root);
    }

    fn freeSubtree(self: *Tree, maybe: ?*Node) void {
        const node = maybe orelse return;
        for (node.subtrees) |subtree| {
            freeSubtree(self, subtree);
        }
        self.pool.destroy(node);
    }

    fn insert(self: *Tree, key: []const u8) !void {
        // only want to branch the tree on bits that distinguish the number utf-8 codes: 0x30..=0x39
        var node = self.root;

        for (key) |char| {
            const digit = char & 0xf;
            const maybe = node.subtrees[digit];
            if (maybe) |next| {
                node.value += 1;
                node = next;
            } else {
                const new_node = try self.pool.create(std.heap.page_allocator);
                node.subtrees[digit] = new_node;
                node = new_node;
            }
        }
    }

    pub fn format(self: *const Tree, writer: *std.Io.Writer) std.Io.Writer.Error!void {
        try writer.print("{f}", .{self.root});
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

    var tree = try Tree.init();
    defer tree.deinit();

    for (0..(memmap.memory.len / 4)) |i| {
        const b = memmap.memory[i * 4 .. i * 4 + 3];

        try tree.insert(b);
    }

    std.log.defaultLog(std.log.Level.info, std.log.default_log_scope, "{f}", .{tree});
}
