const slots = 256;
const none: c_int = -1;
const Node = extern struct { active: c_int, edge: [2]c_int };
const Heap = extern struct { nodes: [slots]Node };
extern fn run() c_int;
extern "c" fn exit(status: c_int) noreturn;

pub fn main() void {
    const status = run();
    if (status != 0) exit(status);
}

fn targetOk(h: *const Heap, key: c_int) bool {
    return key == none or (key >= 0 and key < slots and h.nodes[@intCast(key)].active != 0);
}

export fn collect(h: *Heap, root: c_int) c_int {
    if (!targetOk(h, root)) return -1;
    for (&h.nodes) |*node| {
        if (node.active != 0 and (!targetOk(h, node.edge[0]) or !targetOk(h, node.edge[1]))) return -1;
    }

    var marked = [_]bool{false} ** slots;
    var work: [slots]usize = undefined;
    var depth: usize = 0;
    if (root != none) {
        const idx: usize = @intCast(root);
        marked[idx] = true;
        work[depth] = idx;
        depth += 1;
    }
    while (depth != 0) {
        depth -= 1;
        for (h.nodes[work[depth]].edge) |key| {
            if (key == none) continue;
            const child: usize = @intCast(key);
            if (!marked[child]) {
                marked[child] = true;
                work[depth] = child;
                depth += 1;
            }
        }
    }
    var reclaimed: c_int = 0;
    for (&h.nodes, marked) |*node, reachable| {
        if (node.active != 0 and !reachable) {
            node.active = 0;
            reclaimed += 1;
        }
    }
    return reclaimed;
}
