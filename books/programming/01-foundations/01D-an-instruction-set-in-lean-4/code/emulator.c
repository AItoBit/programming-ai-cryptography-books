/* Independent C interpreter for the eight-instruction 01U teaching ISA. */
#include <ctype.h>
#include <errno.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

enum { MAX_WORDS = 1024, MAX_FUEL = 2000, ADDRESS_SPACE = 65536 };

typedef struct {
    unsigned pc;
    uint16_t r[4], memory[ADDRESS_SPACE];
    unsigned halted;
} Machine;

static void invalid(const char *message) {
    fprintf(stderr, "%s\n", message);
    exit(EXIT_FAILURE);
}

static unsigned number(const char *src, unsigned limit) {
    char *end;
    if (!*src || strspn(src, "0123456789") != strlen(src))
        invalid("expected a decimal natural");
    errno = 0;
    unsigned long value = strtoul(src, &end, 10);
    if (*end || errno || value > limit)
        invalid("number exceeds fixture range");
    return (unsigned)value;
}

static char *cut(char *s, char delimiter) {
    char *p = strchr(s, delimiter);
    if (p)
        *p++ = '\0';
    return p;
}

static void observe(const char *id, unsigned k, const char *status,
                    const Machine *s, const char *event) {
    printf("%s,%u,%s,%u,%u,%u,%u,%u,%u,%s\n",
           id, k, status, s->pc, (unsigned)s->r[0], (unsigned)s->r[1],
           (unsigned)s->r[2], (unsigned)s->r[3], s->halted, event);
}

static void run(const char *id, const uint16_t *image, unsigned count,
                unsigned fuel, Machine *s) {
    observe(id, 0, "start", s, "-");
    for (unsigned i = 0; i < fuel; ++i) {
        if (s->pc >= count) {
            observe(id, i, "fetch", s, "-");
            return;
        }
        unsigned bits = image[s->pc], op = bits >> 12, r = (bits >> 10) & 3u;
        unsigned arg = bits & 1023u, other = arg >> 8;
        if (op >= 8 || ((op == 1 || op == 2 || op == 6) && (arg & 255u))
            || (op == 4 && arg) || (op == 7 && (bits & 4095u))) {
            observe(id, i, "opcode", s, "-");
            return;
        }
        char event[32] = "-";
        unsigned next = s->pc + 1;
        switch (op) {
        case 0:
            s->r[r] = (uint16_t)arg;
            break;
        case 1:
            s->r[r] = s->memory[s->r[other]];
            break;
        case 2:
            s->r[r] = (uint16_t)((uint32_t)s->r[r] + s->r[other]);
            break;
        case 3: {
            int delta = arg < 512 ? (int)arg : (int)arg - 1024;
            s->r[r] = (uint16_t)((int32_t)s->r[r] + delta);
            break;
        }
        case 4:
            s->r[r] = (uint16_t)((uint32_t)s->r[r] - 1u);
            break;
        case 5:
            if (s->r[r] != 0)
                next = arg;
            break;
        case 6: {
            unsigned address = s->r[other];
            s->memory[address] = s->r[r];
            snprintf(event, sizeof event, "%u=%u", address, (unsigned)s->memory[address]);
            break;
        }
        case 7:
            s->halted = 1;
            break;
        }
        s->pc = next;
        observe(id, i + 1, s->halted ? "halt" : "step", s, event);
        if (s->halted)
            return;
    }
    observe(id, fuel, "fuel", s, "-");
}

static void consume(char *line) {
    char *limit = cut(line, ',');
    char *image = limit ? cut(limit, ',') : NULL;
    char *cells = image ? cut(image, ',') : NULL;
    if (!*line || !cells || strspn(line, "abcdefghijklmnopqrstuvwxyz0123456789-") != strlen(line))
        invalid("invalid fixture header");
    unsigned fuel = number(limit, MAX_FUEL), count = 0;
    uint16_t words[MAX_WORDS];
    while (*image) {
        if (count == MAX_WORDS)
            invalid("too many words");
        char *rest = cut(image, ':');
        words[count++] = (uint16_t)number(image, UINT16_MAX);
        if (!rest)
            break;
        if (!*rest)
            invalid("trailing word delimiter");
        image = rest;
    }
    Machine m = {0};
    unsigned char initialized[ADDRESS_SPACE] = {0};
    while (*cells) {
        char *rest = cut(cells, ':');
        char *value = cut(cells, '=');
        if (!value || (rest && !*rest))
            invalid("invalid fixture cell");
        unsigned a = number(cells, UINT16_MAX);
        if (initialized[a])
            invalid("duplicate memory address");
        initialized[a] = 1;
        m.memory[a] = (uint16_t)number(value, UINT16_MAX);
        if (!rest)
            break;
        cells = rest;
    }
    run(line, words, count, fuel, &m);
}

int main(int argc, char **argv) {
    if (argc != 2)
        invalid("usage: emulator CORPUS");
    FILE *input = fopen(argv[1], "r");
    if (!input)
        invalid("cannot read corpus");
    char line[16384];
    while (fgets(line, sizeof line, input)) {
        size_t end = strcspn(line, "\n");
        if (!line[end] && !feof(input))
            invalid("fixture line too long");
        line[end] = '\0';
        if (end)
            consume(line);
    }
    if (ferror(input))
        invalid("fixture read error");
    fclose(input);
    return EXIT_SUCCESS;
}
