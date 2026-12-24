// Counts heap allocations of one thread, the first to ask for the count, from then on (spec 019, "The proof gate"). Built and injected by
// scripts/alloc-count.sh. The program reads the count with gethostid(), which this library stands in for: no program of
// ours uses it otherwise, and nothing has to be linked. macOS only.
#include <pthread.h>
#include <stdint.h>
#include <unistd.h>

typedef void (logger_t)(uint32_t, uintptr_t, uintptr_t, uintptr_t, uintptr_t, uint32_t);
extern logger_t *malloc_logger;

// Plain globals: a thread-local of a library is itself allocated on first use, inside the logger.
static pthread_t watched;
static long made;

// Bit 2 of `type` is an allocation; a realloc sets it too and counts as one.
static void note(uint32_t type, uintptr_t a, uintptr_t b, uintptr_t c, uintptr_t result, uint32_t skip) {
    if ((type & 2) && watched == pthread_self()) made++;
}

static long count(void) {
    if (!watched) watched = pthread_self();
    return made;
}

__attribute__((constructor)) static void start(void) { malloc_logger = note; }

__attribute__((used, section("__DATA,__interpose"))) static struct { const void *with, *of; } swap = {
    (const void *)count, (const void *)gethostid };
