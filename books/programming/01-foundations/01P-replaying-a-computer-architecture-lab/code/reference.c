/* Reference for workload results and counts, independent of the instruction decoder. */
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>

int main(void) {
    puts("case,sum,prefix,remaining,last,structural_count");
    for (unsigned c = 0; c < 3; ++c) {
        uint64_t values[] = {3,1,4,1,5}, sum = c == 2 ? 9 : 0;
        if (c == 1) {
            sum = UINT64_MAX;
            for (unsigned i = 0; i < 5; ++i)
                values[i] = i == 0;
        }
        if (c == 2)
            values[0] = sum;
        for (unsigned i = 0; i < 5; ++i)
            sum += values[i];
        printf("%u,%" PRIu64 ",%" PRIu64 ",0,%" PRIu64 ",%u\n",
               c, sum, sum-values[4], values[4], 5*5+1+(c==2));
    }
    return 0;
}
