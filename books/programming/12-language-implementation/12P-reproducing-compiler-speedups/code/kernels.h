#include <stddef.h>
#include <stdint.h>
void affine(uint32_t *restrict out, const uint32_t *restrict in, size_t n);
void prefix(uint32_t *restrict out, const uint32_t *restrict in, size_t n);
void gather(uint32_t *restrict out, const uint32_t *restrict in,
            const uint32_t *restrict indices, size_t n);
