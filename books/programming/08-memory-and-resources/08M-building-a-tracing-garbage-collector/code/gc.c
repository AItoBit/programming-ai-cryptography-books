#include "gc.h"
#include <stdbool.h>

static bool target_ok(const Heap *h, int target) {
    return target == no_edge ||
        (target >= 0 && target < slots && h->nodes[target].active);
}

int collect(Heap *h, int root) {
    if (!target_ok(h, root)) return -1;
    for (int i = 0; i < slots; ++i) {
        const Node *n = &h->nodes[i];
        if (n->active && (!target_ok(h, n->edge[0]) || !target_ok(h, n->edge[1]))) {
            return -1;
        }
    }

    bool marked[slots] = {0};
    int work[slots];
    int depth = 0;
    if (root != no_edge) {
        marked[root] = true;
        work[depth++] = root;
    }
    while (depth) {
        const Node *node = &h->nodes[work[--depth]];
        for (int k = 0; k < 2; ++k) {
            const int child = node->edge[k];
            if (child != no_edge && !marked[child]) {
                marked[child] = true;
                work[depth++] = child;
            }
        }
    }
    int reclaimed = 0;
    for (int i = 0; i < slots; ++i) {
        if (h->nodes[i].active && !marked[i]) {
            h->nodes[i].active = 0;
            ++reclaimed;
        }
    }
    return reclaimed;
}
