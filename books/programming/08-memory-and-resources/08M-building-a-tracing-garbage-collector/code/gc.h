#ifndef LAB_GC_H
#define LAB_GC_H
enum { slots = 256, no_edge = -1 };
typedef struct { int active; int edge[2]; } Node;
typedef struct { Node nodes[slots]; } Heap;
/* Returns the reclaimed count or -1 for an invalid root or live edge. */
int collect(Heap *h, int root);
#endif
