/* Compare four binary64 accumulation orders against exact rational arithmetic. */
#include <fenv.h>
#include <float.h>
#include <gmp.h>
#include <inttypes.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { LIMIT = 64 };
_Static_assert(FLT_RADIX == 2 && DBL_MANT_DIG == 53 && DBL_MAX_EXP == 1024
               && DBL_MIN_EXP == -1021 && FLT_EVAL_METHOD == 0
               && sizeof(double) == sizeof(uint64_t), "binary64 operations required");

typedef struct {
    char name[49];
    size_t n;
    double x[LIMIT], y[LIMIT];
} Case;

static void fail(const char *message) {
    fprintf(stderr, "%s\n", message);
    exit(EXIT_FAILURE);
}

static uint64_t bits(double value) {
    uint64_t raw;
    memcpy(&raw, &value, sizeof raw);
    return raw;
}

static double read_bits(const char *field) {
    if (strlen(field) != 16 || strspn(field, "0123456789abcdef") != 16)
        fail("expected 16 lowercase hexadecimal digits");
    uint64_t raw = (uint64_t)strtoull(field, NULL, 16);
    double value;
    memcpy(&value, &raw, sizeof value);
    if (!isfinite(value))
        fail("nonfinite input");
    return value;
}

static double linear(const double *p, size_t n, int reverse) {
    double total = 0.0;
    for (size_t i = 0; i < n; ++i)
        total += p[reverse ? n - 1 - i : i];
    return total;
}

static double pairwise(const double *p, size_t n) {
    if (n == 1)
        return p[0];
    size_t middle = n / 2;
    return pairwise(p, middle) + pairwise(p + middle, n - middle);
}

static double neumaier(const double *p, size_t n) {
    double total = 0.0, correction = 0.0;
    for (size_t i = 0; i < n; ++i) {
        double x = p[i], next = total + x;
        correction += fabs(total) >= fabs(x) ? (total - next) + x : (x - next) + total;
        total = next;
    }
    return total + correction;
}

static void evaluate(const Case *record) {
    mpq_t exact, products_exact, term, operand, error;
    mpq_inits(exact, products_exact, term, operand, error, NULL);
    double p[LIMIT];
    for (size_t i = 0; i < record->n; ++i) {
        double x = record->x[i], y = record->y[i];
        p[i] = x * y;
        if (!isfinite(p[i]))
            fail("product overflow");
        mpq_set_d(term, x);
        mpq_set_d(operand, y);
        mpq_mul(term, term, operand);
        mpq_add(exact, exact, term);
        mpq_set_d(term, p[i]);
        mpq_add(products_exact, products_exact, term);
    }
    double results[] = {linear(p, record->n, 0), linear(p, record->n, 1),
                        pairwise(p, record->n), neumaier(p, record->n)};
    const char *methods[] = {"forward", "reverse", "pairwise", "neumaier"};
    for (size_t i = 0; i < 4; ++i) {
        if (!isfinite(results[i]))
            fail("accumulation overflow or invalid result");
        mpq_set_d(term, results[i]);
        mpq_sub(error, term, exact);
        mpq_abs(error, error);
        gmp_printf("%s,%s,%016" PRIx64 ",%Qd,%Qd,%Qd\n",
                   record->name, methods[i], bits(results[i]), exact, products_exact, error);
    }
    mpq_clears(exact, products_exact, term, operand, error, NULL);
}

int main(int argc, char **argv) {
    if (argc == 2 && strcmp(argv[1], "--version") == 0) {
        printf("GCC %s; runtime GMP %s; FLT_EVAL_METHOD=%d\n", __VERSION__, gmp_version,
               FLT_EVAL_METHOD);
        return EXIT_SUCCESS;
    }
    if (argc != 2)
        fail("usage: dot INPUT");
    if (fesetround(FE_TONEAREST) != 0 || fegetround() != FE_TONEAREST)
        fail("round to nearest mode unavailable");
    volatile double subnormal = nextafter(0.0, 1.0);
    volatile double one = 1.0;
    if (bits(one) != UINT64_C(0x3ff0000000000000)
        || bits(subnormal * one) != 1 || bits(subnormal + subnormal) != 2)
        fail("unsupported binary64 encoding or subnormal mode");
    FILE *input = fopen(argv[1], "r");
    if (!input)
        fail("cannot open input file");
    puts("case,method,result_bits,exact_dot,exact_sum_of_rounded_products,absolute_error");
    Case record = {0};
    char line[256];
    const char *space = " \t\r\n\v\f";
    while (fgets(line, sizeof line, input)) {
        if (strlen(line) >= sizeof line - 1)
            fail("input line too long");
        const char *name = strtok(line, space);
        const char *a = strtok(NULL, space);
        const char *b = strtok(NULL, space);
        if (!name || !a || !b || strtok(NULL, space) || strlen(name) > 48
            || strspn(name, "abcdefghijklmnopqrstuvwxyz0123456789-") != strlen(name))
            fail("expected a lowercase case name and two word encodings");
        if (strcmp(record.name, name) != 0) {
            if (record.n)
                evaluate(&record);
            strcpy(record.name, name);
            record.n = 0;
        }
        if (record.n == LIMIT)
            fail("case exceeds 64 terms");
        record.x[record.n] = read_bits(a);
        record.y[record.n] = read_bits(b);
        ++record.n;
    }
    if (ferror(input) || !record.n)
        fail("empty or unreadable input");
    fclose(input);
    evaluate(&record);
    return EXIT_SUCCESS;
}
