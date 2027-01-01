#include <assert.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

enum { capacity = 32 };
typedef struct { unsigned char bytes[capacity]; size_t used; uint64_t epoch; } Arena;
typedef struct { size_t start, length; uint64_t epoch; } Span;

static bool store(Arena *arena, const unsigned char *source, size_t n, Span *out) {
    if (n == 0 || n > capacity - arena->used) return false;
    const size_t start = arena->used;
    memmove(arena->bytes + start, source, n);
    *out = (Span){start, n, arena->epoch};
    arena->used += n;
    return true;
}

static const unsigned char *resolve(const Arena *arena, Span span) {
    if (span.epoch != arena->epoch || span.length == 0 ||
        span.start > arena->used || span.length > arena->used - span.start) return NULL;
    return arena->bytes + span.start;
}

static bool reset(Arena *arena) {
    if (arena->epoch == UINT64_MAX) return false;
    ++arena->epoch;
    arena->used = 0;
    return true;
}

static void map(const Arena *arena) {
    for (size_t i = 0; i < capacity; ++i) putchar(i < arena->used ? '#' : '.');
    putchar('\n');
}

int main(void) {
    Arena arena = {0};
    Span a, b, full;
    const unsigned char hello[] = "hello", punctuation[] = "!";
    const unsigned char chunk[capacity] = {0};
    assert(store(&arena, hello, 5, &a));
    assert(store(&arena, punctuation, 1, &b));
    assert(a.start == 0 && b.start == 5 &&
           memcmp(resolve(&arena, a), hello, 5) == 0 &&
           memcmp(resolve(&arena, b), punctuation, 1) == 0);
    printf("used=%zu free=%zu\n", arena.used, capacity - arena.used);
    map(&arena);

    assert(!store(&arena, chunk, 27, &full));
    assert(!store(&arena, chunk, 0, &full));
    assert(!resolve(&arena, (Span){SIZE_MAX,1,arena.epoch}));
    assert(!resolve(&arena, (Span){5,2,arena.epoch}));
    assert(arena.used == 6 && memcmp(resolve(&arena, a), hello, 5) == 0);
    assert(reset(&arena));
    assert(arena.used == 0 && !resolve(&arena, a));
    printf("reset used=%zu free=%zu\n", arena.used, capacity - arena.used);
    map(&arena);
    assert(store(&arena, chunk, capacity, &full));
    assert(resolve(&arena, full) && !resolve(&arena, a));
    assert(!store(&arena, punctuation, 1, &b));
    printf("full used=%zu free=%zu\n", arena.used, capacity - arena.used);
    map(&arena);
    arena.epoch = UINT64_MAX;
    assert(!reset(&arena) && arena.used == capacity);

    for (size_t n = 0; n <= capacity; ++n) {
        for (size_t k = 0; k <= capacity; ++k) {
            Arena trial = {0};
            Span left, right;
            if (n > 0) assert(store(&trial, chunk, n, &left));
            const bool accepted = store(&trial, chunk, k, &right);
            assert(accepted == (k > 0 && n + k <= capacity));
            if (accepted) assert(right.start == n && resolve(&trial, right));
            assert(trial.used == n + (accepted ? k : 0));
            assert(reset(&trial));
            assert(trial.used == 0);
        }
    }
    puts("1089 bounded request pairs verified");
}