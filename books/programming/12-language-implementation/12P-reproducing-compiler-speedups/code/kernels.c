#include "kernels.h"
void affine(uint32_t *restrict out, const uint32_t *restrict in, size_t n) {
    for (size_t i = 0; i < n; ++i) out[i] = 5u * in[i] + 9u;
}
void prefix(uint32_t *restrict out, const uint32_t *restrict in, size_t n) {
    uint32_t carry = 0;
    for (size_t i = 0; i < n; ++i) {
        carry += in[i];
        out[i] = carry;
    }
}
void gather(uint32_t *restrict out, const uint32_t *restrict in,
            const uint32_t *restrict indices, size_t n) {
    for (size_t i = 0; i < n; ++i) out[i] = in[indices[i]];
}
