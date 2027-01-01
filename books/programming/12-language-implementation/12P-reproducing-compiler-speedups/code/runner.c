#define _POSIX_C_SOURCE 200809L
#include "kernels.h"
#include <assert.h>
#include <errno.h>
#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum kernel { affine_loop, prefix_loop, gather_loop };
static const uint64_t modulus = UINT64_C(4294967296);

static int parse_positive(const char *s, unsigned maximum, unsigned *out) {
    char *end = NULL;
    errno = 0;
    unsigned long value = strtoul(s, &end, 10);
    if (s[0] < '0' || s[0] > '9' || end == s || *end || errno || value == 0 || value > maximum) return 0;
    *out = (unsigned)value;
    return 1;
}

static uint64_t nanoseconds(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) exit(3);
    return (uint64_t)t.tv_sec * UINT64_C(1000000000) + (uint64_t)t.tv_nsec;
}

static void invoke(enum kernel which, uint32_t *out, const uint32_t *in,
                   const uint32_t *indices, size_t n) {
    switch (which) {
    case affine_loop: affine(out, in, n); break;
    case prefix_loop: prefix(out, in, n); break;
    case gather_loop: gather(out, in, indices, n); break;
    }
}

int main(int argc, char **argv) {
    unsigned n, reps;
    if (argc != 4 || !parse_positive(argv[2], 1u << 22, &n) ||
        !parse_positive(argv[3], 10000, &reps)) return 2;
    enum kernel which;
    if (!strcmp(argv[1], "affine")) which = affine_loop;
    else if (!strcmp(argv[1], "prefix")) which = prefix_loop;
    else if (!strcmp(argv[1], "gather")) which = gather_loop;
    else return 2;
    uint32_t *out = calloc(n, sizeof(*out));
    uint32_t *in = calloc(n, sizeof(*in));
    uint32_t *indices = calloc(n, sizeof(*indices));
    if (!out || !in || !indices) {
        free(out);
        free(in);
        free(indices);
        return 3;
    }
    for (unsigned i = 0; i < n; ++i) {
        in[i] = (uint32_t)((UINT64_C(2654435761) * i + 7) % modulus);
        indices[i] = (uint32_t)((UINT64_C(31337) * i + 19) % n);
    }
    invoke(which, out, in, indices, n);
    invoke(which, out, in, indices, n);
    const uint64_t start = nanoseconds();
    for (unsigned r = 0; r < reps; ++r) invoke(which, out, in, indices, n);
    const uint64_t elapsed = nanoseconds() - start;
    uint64_t rolling = 0, digest = 0;
    for (unsigned i = 0; i < n; ++i) {
        uint32_t want;
        if (which == affine_loop) {
            want = (uint32_t)(((uint64_t)in[i] * 5 + 9) % modulus);
        } else if (which == prefix_loop) {
            rolling = (rolling + in[i]) % modulus;
            want = (uint32_t)rolling;
        } else {
            assert(indices[i] < n);
            want = in[indices[i]];
        }
        if (out[i] != want) {
            fprintf(stderr, "first mismatch at %u (%" PRIu32 " vs %" PRIu32 ")\n", i, out[i], want);
            return 4;
        }
        digest = digest * 65599 + out[i];
    }
    printf("%" PRIu64 ",%" PRIu64 "\n", elapsed, digest);
    free(out);
    free(in);
    free(indices);
    return 0;
}
