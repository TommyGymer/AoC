const std = @import("std");
const Io = std.Io;

const Tree = struct {
    root: ?*Node = null,
    allocator: std.mem.Allocator,

    const Node = struct { key: u8, value: u32, left: *Node, right: *Node };

    fn init(allocator: std.mem.Allocator) Tree {
        return .{ .allocator = allocator };
    }

    fn deinit(self: *Tree) void {
        self.freeSubtree(self.root);
        self.root = null;
    }

    fn freeSubtree(self: *Tree, maybe: ?*Node) void {
        const node = maybe orelse return;
        freeSubtree(self, node.left);
        freeSubtree(self, node.right);
        self.allocator.destroy(node);
    }

    fn insert(self: *Tree, key: []const u8) void {
        // only want to branch the tree on bits that distinguish the number utf-8 codes: 0x30..=0x39
        for (key) |char| {
            const digit = char & 0xf;
        }
        self.deinit();
    }
};

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    const file = Io.Dir.cwd().openFile(io, "./input.txt", .{}) catch |err| {
        std.log.err("Failed to open file: {s}", .{@errorName(err)});
        return;
    };
    defer file.close(io);

    const stat = try file.stat(io);

    const memmap = try file.createMemoryMap(io, .{ .len = stat.size });
    defer memmap.destroy(io);

    const allocator = std.heap.PageAllocator;

    const tree = Tree.init(std.heap.MemoryPool(Tree.Node).initCapacity(allocator, std.heap.pageSize() / @sizeOf(Tree.Node)));
    defer tree.deinit();

    for (0..memmap.memory.len) |i| {
        const b = memmap.memory[i];

        tree.insert(b);
    }
}
