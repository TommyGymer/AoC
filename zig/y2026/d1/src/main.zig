const std = @import("std");
const Io = std.Io;

const Cache = struct {
    cache: [3]?*Tree.Node = [_]?*Tree.Node{
        null,
        null,
        null,
    },

    fn update_v2(self: *Cache, node: *Tree.Node) void {
        var inCache = false;

        for (self.cache) |maybe| {
            if (maybe) |item| {
                if (item == node) {
                    inCache = true;
                }
            }
        }

        if (inCache) {
            std.mem.sort(?*Tree.Node, &self.cache, {}, Tree.Node.comp);
        } else {
            var arr: [4]?*Tree.Node = undefined;
            @memset(&arr, null);

            for (0..3) |i| {
                arr[i] = self.cache[i];
            }
            arr[3] = node;
            std.mem.sort(?*Tree.Node, &arr, {}, Tree.Node.comp);
            for (0..3) |i| {
                self.cache[i] = arr[i];
            }
        }
    }
};

const Tree = struct {
    root: *Node,
    pool: std.heap.memory_pool.Extra(Node, .{ .alignment = null, .growable = true }),
    cache: Cache,

    const Node = struct {
        key: u8 = 0,
        value: u32 = 0,
        subtrees: [10]?*Node = [_]?*Node{ null, null, null, null, null, null, null, null, null, null },
        parent: ?*Node = null,

        pub fn format(self: *Node, writer: *std.Io.Writer) std.Io.Writer.Error!void {
            if (self.parent) |node| {
                try writer.print("{f}{c}", .{ node, self.key });
            } else {
                try writer.print("{c}", .{self.key});
            }
        }

        pub fn number(self: *Node) u64 {
            if (self.parent) |node| {
                // std.log.info("self.key = {c}", .{self.key});
                return (self.key & 0xf) + (@as(u64, node.number()) * 10);
            } else {
                return 0;
            }
        }

        pub fn comp(_: void, a: ?*Node, b: ?*Node) bool {
            if (a) |A| {
                if (b) |B| {
                    return A.value < B.value;
                } else {
                    return true;
                }
            } else {
                return false;
            }
        }

        fn findSmallest(self: *Node) [3]?*Node {
            var hasSubnodes = false;

            var arr: [30]?*Node = undefined;
            @memset(&arr, null);

            for (self.subtrees, 0..) |maybe, i| {
                if (maybe) |subnode| {
                    hasSubnodes = true;
                    const smallestFromSubnode = subnode.findSmallest();
                    for (0..3) |j| {
                        arr[i + j] = smallestFromSubnode[j];
                    }
                }
            }

            if (hasSubnodes) {
                std.mem.sort(?*Node, &arr, {}, comp);
                std.log.warn("{any}", .{arr});
                return arr[0..3].*;
            } else {
                return [_]?*Node{ self, null, null };
            }
        }
    };

    fn init() !Tree {
        var pool = try std.heap.MemoryPool(Tree.Node).initCapacity(std.heap.page_allocator, std.heap.pageSize() / @sizeOf(Tree.Node));

        const root = try pool.create(std.heap.page_allocator);
        root.* = .{};

        return .{ .root = root, .pool = pool, .cache = .{} };
    }

    fn deinit(self: *Tree) void {
        self.freeSubtree(self.root);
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
            // std.log.info("{*}", .{node});
            const digit = char & 0xf;
            std.debug.assert(digit < node.subtrees.len);
            const maybe = node.subtrees[digit];
            if (maybe) |next| {
                // std.log.info("{d}", .{node.value});
                node = next;
                node.value += 1;
            } else {
                const new_node = try self.pool.create(std.heap.page_allocator);
                new_node.* = .{ .value = 1, .key = char, .parent = node };
                node.subtrees[digit] = new_node;
                node = new_node;
            }
        }

        self.cache.update_v2(node);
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
        // std.log.info("{s}", .{b});

        try tree.insert(b);
    }

    std.log.info("{f}, {f}, {f}", .{ tree.cache.cache[0].?, tree.cache.cache[1].?, tree.cache.cache[2].? });
    std.log.info("{d}, {d}, {d}", .{ tree.cache.cache[0].?.value, tree.cache.cache[1].?.value, tree.cache.cache[2].?.value });
    std.log.info("{d}", .{tree.cache.cache[0].?.number() * tree.cache.cache[1].?.number() * tree.cache.cache[2].?.number()});

    const smallest = tree.root.findSmallest();
    std.log.info("{f} {f} {f}", .{ smallest[0].?, smallest[1].?, smallest[2].? });
}

test "example" {
    var tree = try Tree.init();
    defer tree.deinit();

    const data = "57\n57\n55\n57\n76\n78\n57\n45\n43\n78\n43\n76\n43\n78\n57\n45\n57\n76\n43\n43\n76\n";

    for (0..(data.len / 3)) |i| {
        const b = data[i * 3 .. i * 3 + 2];
        std.log.warn("{s}", .{b});

        try tree.insert(b);
    }

    const smallest = tree.root.findSmallest();
    try std.testing.expectEqualSlices(u64, &[3]u64{ 45, 78, 55 }, &[3]u64{ smallest[0].?.number(), smallest[1].?.number(), smallest[2].?.number() });
}
