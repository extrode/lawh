// what: headless cost of a buffer word index for completion (docs/architecture/017): unique words with counts in one
//       byte arena plus an open-addressing table, built over a whole file, then updated per edit (the edited line's
//       words removed, the new line's words added), then queried (all words with a prefix, as VS Code's
//       word-based suggestions scan). C, built -O2: the layout a Bayān port would use (no per-word strings, since
//       Bayān 0.5.6 does not free a string made at run time).
// use:  word-index <file> [edits]   prints one tab-separated row (see the header line below).
// Word: a run of bytes that are not ASCII space or VS Code's separators ~!@#$%^&*()-=+[{]}\|;:'",.<>/? and `
// (DEFAULT_WORD_REGEXP, src/vs/editor/common/core/wordHelper.ts). Bytes >= 0x80 are word bytes (letters of any script).
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/resource.h>
#include <mach/mach.h>

static uint8_t sep[256];
static void initSep(void) {
    const char *s = "`~!@#$%^&*()-=+[{]}\\|;:'\",.<>/? \t\r\n\v\f";
    for (const char *p = s; *p; p++) sep[(uint8_t)*p] = 1;
}

typedef struct { uint32_t off, count; uint32_t hash; uint16_t len; } Slot; // 16 bytes with padding
typedef struct { Slot *slots; uint64_t cap, used, live; uint8_t *arena; uint64_t alen, acap; } Index;

static uint32_t fnv(const uint8_t *p, size_t n) {
    uint32_t h = 2166136261u;
    for (size_t i = 0; i < n; i++) { h ^= p[i]; h *= 16777619u; }
    return h | 1; // 0 marks an empty slot
}

static void grow(Index *x);
static void put(Index *x, const uint8_t *w, size_t n, int delta) {
    if (n > 0xffff) n = 0xffff;
    uint32_t h = fnv(w, n);
    uint64_t m = x->cap - 1, i = h & m;
    for (;;) {
        Slot *s = &x->slots[i];
        if (s->hash == 0) {
            if (delta < 0) return;
            if (x->alen + n > x->acap) { x->acap = x->acap * 2 + n; x->arena = realloc(x->arena, x->acap); }
            memcpy(x->arena + x->alen, w, n);
            s->hash = h; s->off = (uint32_t)x->alen; s->len = (uint16_t)n; s->count = 1;
            x->alen += n; x->used++; x->live++;
            if (x->used * 4 > x->cap * 3) grow(x);
            return;
        }
        if (s->hash == h && s->len == n && memcmp(x->arena + s->off, w, n) == 0) {
            if (delta > 0) { if (s->count++ == 0) x->live++; }
            else if (s->count > 0 && --s->count == 0) x->live--; // kept as a zero-count entry: no tombstones
            return;
        }
        i = (i + 1) & m;
    }
}

static void grow(Index *x) {
    Slot *old = x->slots; uint64_t oc = x->cap;
    x->cap *= 2; x->slots = calloc(x->cap, sizeof(Slot));
    for (uint64_t k = 0; k < oc; k++) if (old[k].hash) {
        uint64_t i = old[k].hash & (x->cap - 1);
        while (x->slots[i].hash) i = (i + 1) & (x->cap - 1);
        x->slots[i] = old[k];
    }
    free(old);
}

static void words(Index *x, const uint8_t *p, size_t n, int delta) {
    size_t i = 0;
    while (i < n) {
        while (i < n && sep[p[i]]) i++;
        size_t a = i;
        while (i < n && !sep[p[i]]) i++;
        if (i > a) put(x, p + a, i - a, delta);
    }
}

static double now(void) { struct timespec t; clock_gettime(CLOCK_UPTIME_RAW, &t); return t.tv_sec * 1e3 + t.tv_nsec / 1e6; }
static double footprintMb(void) {
    task_vm_info_data_t v; mach_msg_type_number_t c = TASK_VM_INFO_COUNT;
    task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&v, &c);
    return v.phys_footprint / 1048576.0;
}
static int cmpd(const void *a, const void *b) { double d = *(double *)a - *(double *)b; return d < 0 ? -1 : d > 0; }

int main(int argc, char **argv) {
    if (argc < 2) { fprintf(stderr, "use: word-index <file> [edits]\n"); return 2; }
    int edits = argc > 2 ? atoi(argv[2]) : 10000;
    initSep();
    FILE *f = fopen(argv[1], "rb"); if (!f) { perror(argv[1]); return 1; }
    fseek(f, 0, SEEK_END); size_t n = ftell(f); fseek(f, 0, SEEK_SET);
    uint8_t *text = malloc(n); if (fread(text, 1, n, f) != n) return 1; fclose(f);
    // Line starts, for picking an edited line.
    size_t lines = 1; for (size_t i = 0; i < n; i++) if (text[i] == '\n') lines++;
    uint64_t *ls = malloc(lines * 8); size_t k = 0; ls[k++] = 0;
    for (size_t i = 0; i < n; i++) if (text[i] == '\n') ls[k++] = i + 1;
    double before = footprintMb();

    Index x = { .cap = 1024, .acap = 1 << 16 };
    x.slots = calloc(x.cap, sizeof(Slot)); x.arena = malloc(x.acap);
    double t0 = now();
    words(&x, text, n, +1);
    double buildMs = now() - t0;
    double after = footprintMb();
    uint64_t structBytes = x.cap * sizeof(Slot) + x.alen;

    // Edits: type one letter into a random line. Remove the old line's words, add the new line's (timed), then undo
    // it the same way (untimed) so the index stays the file's.
    srand(7);
    uint8_t *scratch = malloc(1 << 20);
    double *us = malloc(edits * sizeof(double));
    for (int e = 0; e < edits; e++) {
        size_t l = (size_t)rand() % lines;
        size_t a = ls[l], b = l + 1 < lines ? ls[l + 1] : n;
        size_t len = b - a; if (len > (1 << 20) - 2) len = (1 << 20) - 2;
        size_t at = len ? (size_t)rand() % len : 0;
        memcpy(scratch, text + a, at); scratch[at] = 'q'; memcpy(scratch + at + 1, text + a + at, len - at);
        double s = now();
        words(&x, text + a, len, -1);
        words(&x, scratch, len + 1, +1);
        us[e] = (now() - s) * 1000.0;
        words(&x, scratch, len + 1, -1);
        words(&x, text + a, len, +1);
    }
    qsort(us, edits, sizeof(double), cmpd);

    // Query: every live word starting with a two-byte prefix, as a per-request scan of the whole index.
    const char *pfx[] = { "re", "st", "pa", "ex", "co", "in", "wo", "it" };
    double q0 = now(); uint64_t hits = 0;
    for (int r = 0; r < 8; r++) for (uint64_t i = 0; i < x.cap; i++) {
        Slot *s = &x.slots[i];
        if (s->hash && s->count && s->len >= 2 && memcmp(x.arena + s->off, pfx[r], 2) == 0) hits++;
    }
    double queryMs = (now() - q0) / 8;

    printf("%s\t%zu\t%zu\t%llu\t%.1f\t%.1f\t%.2f\t%.2f\t%.2f\t%.3f\t%.3f\t%.3f\t%llu\n",
        strrchr(argv[1], '/') ? strrchr(argv[1], '/') + 1 : argv[1], n, lines, (unsigned long long)x.live,
        buildMs, after - before, structBytes / 1048576.0, x.alen / 1048576.0, (double)n / 1048576.0,
        us[edits / 2], us[edits * 95 / 100], queryMs, (unsigned long long)(hits / 8));
    return 0;
}
