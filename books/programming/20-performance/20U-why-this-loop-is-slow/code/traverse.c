#define _POSIX_C_SOURCE 200809L
#include <errno.h>
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

#ifndef TILE
#define TILE 32
#endif
enum { REPETITIONS = 9, MAX_DIM = 4096 };
_Static_assert(TILE > 0 && TILE <= MAX_DIM, "invalid tile width");
typedef uint64_t (*Traversal)(const uint32_t *, size_t, size_t);

static uint64_t row_first(const uint32_t *data, size_t rows, size_t cols) {
    uint64_t sum = 0;
    for (size_t i = 0; i < rows; ++i)
        for (size_t j = 0; j < cols; ++j)
            sum += data[i * cols + j];
    return sum;
}

static uint64_t column_first(const uint32_t *data, size_t rows, size_t cols) {
    uint64_t sum = 0;
    for (size_t j = 0; j < cols; ++j)
        for (size_t i = 0; i < rows; ++i)
            sum += data[i * cols + j];
    return sum;
}

static size_t end_of_tile(size_t begin, size_t limit) {
    const size_t remaining = limit - begin;
    return begin + (remaining < TILE ? remaining : TILE);
}

static uint64_t blocked(const uint32_t *data, size_t rows, size_t cols) {
    uint64_t sum = 0;
    for (size_t i0 = 0; i0 < rows; i0 += TILE) {
        const size_t iend = end_of_tile(i0, rows);
        for (size_t j0 = 0; j0 < cols; j0 += TILE) {
            const size_t jend = end_of_tile(j0, cols);
            for (size_t i = i0; i < iend; ++i)
                for (size_t j = j0; j < jend; ++j)
                    sum += data[i * cols + j];
        }
    }
    return sum;
}

static int parse_size(const char *text, size_t *size) {
    if (!*text) return 0;
    for (const char *p = text; *p; ++p)
        if (*p < '0' || *p > '9') return 0;
    errno = 0;
    char *end = NULL;
    const unsigned long value = strtoul(text, &end, 10);
    if (errno != 0 || *end || value == 0 || value > MAX_DIM) return 0;
    *size = (size_t)value;
    return 1;
}

static uint64_t timestamp(void) {
    struct timespec time;
    if (clock_gettime(CLOCK_MONOTONIC, &time) != 0) {
        perror("clock_gettime");
        exit(1);
    }
    return (uint64_t)time.tv_sec * UINT64_C(1000000000) + (uint64_t)time.tv_nsec;
}

int main(int argc, char **argv) {
    size_t rows, cols;
    if (argc != 3 || !parse_size(argv[1], &rows) || !parse_size(argv[2], &cols)) {
        fprintf(stderr, "expected rows and columns in 1..%d\n", MAX_DIM);
        return 2;
    }

    const size_t count = rows * cols;
    uint32_t *data = malloc(count * sizeof(*data));
    if (!data) {
        perror("malloc");
        return 1;
    }
    for (size_t pos = 0; pos < count; ++pos) data[pos] = (uint32_t)(pos % 97);
    const size_t residual = count % 97;
    const uint64_t tail_sum = residual == 0 ? 0 : residual * (residual - 1) / 2;
    const uint64_t checksum = (count / 97) * UINT64_C(4656) + tail_sum;

    static const Traversal kernels[] = {row_first, column_first, blocked};
    static const char *const names[] = {"row", "column", "blocked"};
    for (size_t k = 0; k < 3; ++k) {
        if (kernels[k](data, rows, cols) != checksum) {
            fprintf(stderr, "incorrect warm-up result: %s\n", names[k]);
            free(data);
            return 1;
        }
    }

    printf("rows,cols,bytes,trial,method,elapsed_ns,checksum\n");
    for (size_t rep = 0; rep < REPETITIONS; ++rep) {
        for (size_t phase = 0; phase < 3; ++phase) {
            const size_t k = (rep + phase) % 3;
            const uint64_t begin = timestamp();
            __asm__ __volatile__("" : : "g"(data) : "memory");
            const uint64_t actual = kernels[k](data, rows, cols);
            __asm__ __volatile__("" : : "g"(actual) : "memory");
            const uint64_t end = timestamp();
            if (actual != checksum || end <= begin) {
                fprintf(stderr, "invalid sample: %s\n", names[k]);
                free(data);
                return 1;
            }
            printf("%zu,%zu,%zu,%zu,%s,%" PRIu64 ",%" PRIu64 "\n", rows, cols,
                   count * sizeof(*data), rep + 1, names[k], end - begin, actual);
        }
    }
    free(data);
    return 0;
}
