/* LD_PRELOAD helper for a phone without gdb: on SIGSEGV, SIGBUS, SIGILL, SIGFPE or SIGABRT it writes the registers, the memory map and the
 * raw stack of the failing thread to $CRASHTRACE (default /home/user/crashtrace.txt), then lets the signal kill the process as usual.
 * resolve.py turns the file into function names. Only async-signal-safe calls in the handler. */
#include <fcntl.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <ucontext.h>
#include <unistd.h>

static char path[256] = "/home/user/crashtrace.txt";
static char maps[96 * 1024];

static void hex(int fd, const char *label, unsigned long v) {
    char buf[64];
    int n = 0, i;
    while (*label && n < 40) buf[n++] = *label++;
    for (i = 28; i >= 0; i -= 4) buf[n++] = "0123456789abcdef"[(v >> i) & 15];
    buf[n++] = '\n';
    if (write(fd, buf, n) < 0) return;
}

static unsigned long number(const char **p) {
    unsigned long v = 0;
    for (;; (*p)++) {
        char c = **p;
        if (c >= '0' && c <= '9') v = v * 16 + c - '0';
        else if (c >= 'a' && c <= 'f') v = v * 16 + c - 'a' + 10;
        else return v;
    }
}

/* the end of the mapping that holds addr, 0 if none */
static unsigned long mapping_end(unsigned long addr) {
    const char *p = maps;
    while (*p) {
        unsigned long a = number(&p), b;
        if (*p == '-') p++;
        b = number(&p);
        if (addr >= a && addr < b) return b;
        while (*p && *p++ != '\n') {}
    }
    return 0;
}

static void handler(int sig, siginfo_t *info, void *context) {
    struct sigcontext *r = &((ucontext_t *)context)->uc_mcontext;
    int fd = open(path, O_WRONLY | O_CREAT | O_TRUNC, 0644), in, n, len = 0;
    unsigned long sp = r->arm_sp, end, a;

    if (fd >= 0) {
        hex(fd, "signal ", sig);
        hex(fd, "fault ", (unsigned long)info->si_addr);
        hex(fd, "pc ", r->arm_pc);
        hex(fd, "lr ", r->arm_lr);
        hex(fd, "sp ", sp);
        if ((in = open("/proc/self/maps", O_RDONLY)) >= 0) {
            while (len < (int)sizeof(maps) - 1 && (n = read(in, maps + len, sizeof(maps) - 1 - len)) > 0) len += n;
            close(in);
        }
        maps[len] = 0;
        if (write(fd, "maps\n", 5) == 5 && write(fd, maps, len) == len) {
            end = mapping_end(sp);
            if (end > sp + 32 * 1024) end = sp + 32 * 1024;
            for (a = sp & ~3UL; a + 4 <= end; a += 4) hex(fd, "stack ", *(unsigned long *)a);
        }
        close(fd);
    }
    signal(sig, SIG_DFL);
    raise(sig);
}

__attribute__((constructor)) static void install(void) {
    static const int signals[] = { SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGABRT };
    struct sigaction action;
    const char *env = getenv("CRASHTRACE");
    unsigned i;

    if (env && strlen(env) < sizeof(path)) strcpy(path, env);
    memset(&action, 0, sizeof(action));
    action.sa_sigaction = handler;
    action.sa_flags = SA_SIGINFO;
    for (i = 0; i < sizeof(signals) / sizeof(signals[0]); i++) sigaction(signals[i], &action, NULL);
}
