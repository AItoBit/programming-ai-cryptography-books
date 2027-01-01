#define _POSIX_C_SOURCE 200809L
#include "gc.h"
#include <assert.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

typedef struct { Heap heap; int root; } VM;
typedef enum { NEW, LINK, ROOT, DROP, COLLECT } Instruction;
typedef struct { Instruction op; int a, b, c; } Word;

static bool allocated(const VM *vm, int key) {
    return key >= 0 && key < slots && vm->heap.nodes[key].active;
}

static int step(VM *vm, Word w) {
    Node *const n = vm->heap.nodes;
    switch (w.op) {
    case NEW:
        if (w.a < 0 || w.a >= slots || allocated(vm,w.a)) return -1;
        n[w.a] = (Node){1,{no_edge,no_edge}};
        return 0;
    case LINK:
        if (!allocated(vm,w.a) || !allocated(vm,w.b) || w.c < 0 || w.c > 1) return -1;
        n[w.a].edge[w.c] = w.b;
        return 0;
    case ROOT:
        if (!allocated(vm,w.a)) return -1;
        vm->root = w.a;
        return 0;
    case DROP:
        vm->root = no_edge;
        return 0;
    case COLLECT:
        return collect(&vm->heap,vm->root);
    }
    return -1;
}

/* Independent closure by scanning the whole occupied graph to a fixed point. */
static void oracle(const VM *vm, bool keep[slots]) {
    if (vm->root != no_edge) keep[vm->root] = true;
    bool changed;
    do {
        changed = false;
        for (int i = 0; i < slots; ++i) {
            if (!keep[i]) continue;
            for (int k = 0; k < 2; ++k) {
                const int child = vm->heap.nodes[i].edge[k];
                if (child != no_edge && !keep[child]) {
                    keep[child] = true;
                    changed = true;
                }
            }
        }
    } while (changed);
}

static int checked_collection(VM *vm) {
    bool expected[slots] = {0};
    oracle(vm, expected);
    int requested = 0;
    for (int i = 0; i < slots; ++i) requested += vm->heap.nodes[i].active && !expected[i];
    int removed = step(vm,(Word){COLLECT,0,0,0});
    assert(removed == requested);
    for (int i = 0; i < slots; ++i) assert(!!vm->heap.nodes[i].active == expected[i]);
    return removed;
}

static VM make_case(int occupied) {
    VM vm = {.root = no_edge};
    int mid = occupied/2;
    for (int i=0; i<occupied; ++i) assert(step(&vm,(Word){NEW,i,0,0}) == 0);
    for (int i=0; i<occupied; ++i) {
        int next = i+1;
        if (next == mid) next = 0;
        if (next == occupied) next = mid;
        assert(step(&vm,(Word){LINK,i,next,0}) == 0);
        assert(step(&vm,(Word){LINK,i,next,1}) == 0);
    }
    assert(step(&vm,(Word){ROOT,0,0,0}) == 0);
    return vm;
}

static uint64_t ns(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t) != 0) abort();
    return (uint64_t)t.tv_sec*UINT64_C(1000000000)+(uint64_t)t.tv_nsec;
}

int run(void) {
    const int loads[] = {64,128,192,256};
    if (!getenv("MEASURE")) {
        VM vm = make_case(4);
        assert(checked_collection(&vm) == 2);
        assert(checked_collection(&vm) == 0);
        assert(step(&vm,(Word){LINK,0,2,1}) == -1);
        assert(step(&vm,(Word){DROP,0,0,0}) == 0);
        assert(checked_collection(&vm) == 2);
        assert(checked_collection(&vm) == 0);
        assert(step(&vm,(Word){NEW,1,0,0}) == 0);
        vm.heap.nodes[1].edge[1] = slots;
        assert(step(&vm,(Word){COLLECT,0,0,0}) == -1);
        assert(vm.heap.nodes[1].active);
        for (int i=0;i<4;++i) {
            VM sample = make_case(loads[i]);
            assert(checked_collection(&sample) == loads[i]/2);
        }
        puts("cycles, duplicate edges, empty heap, invalid edges and four heap levels verified");
        return 0;
    }
    puts("occupied,live,trial,ns");
    for (int trial=-12;trial<48;++trial) {
        for (int k=0;k<4;++k) {
            const int level = loads[(k+trial+12)%4];
            VM vm = make_case(level);
            uint64_t start = ns();
            int removed = step(&vm,(Word){COLLECT,0,0,0});
            uint64_t elapsed = ns()-start;
            assert(removed == level/2);
            if (trial >= 0) printf("%d,%d,%d,%" PRIu64 "\n",level,level/2,trial,elapsed);
        }
    }
    return 0;
}

#ifndef ZIG_DRIVER
int main(void) { return run(); }
#endif
