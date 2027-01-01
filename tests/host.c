#define _GNU_SOURCE
#include <dlfcn.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <ucontext.h>
#include <unistd.h>

typedef struct { int x, y, w, h; } rect_t;

static const char *test;

static void on_segv(int sig, siginfo_t *info, void *context)
{
    (void)sig; (void)info;
    char line[256];
    int n = snprintf(line, sizeof line, "FAIL %s: SIGSEGV with ip %#llx\n", test,
                     (unsigned long long)((ucontext_t *)context)->uc_mcontext.gregs[REG_RIP]);
    if (write(STDOUT_FILENO, line, n) < 0) {}
    _exit(1);
}

static void expect(const char *what, double got, double want)
{
    if (got == want) return;
    printf("FAIL %s: %s is %g, expected %g\n", test, what, got, want);
    exit(1);
}

static void *need(void *found)
{
    if (found) return found;
    printf("FAIL %s: %s\n", test, dlerror());
    exit(1);
}

static void expect_client(const char *path, double want)
{
    void *client = need(dlopen(path, RTLD_NOW | RTLD_LOCAL));
    float (*scale)(void) = need(dlsym(client, "client_scale"));
    expect("content scale", scale(), want);
    dlclose(client);
}

static void sdl_dlopened(const char *dir)
{
    char path[4096];
    snprintf(path, sizeof path, "%s/a/libclient.so", dir);
    expect_client(path, 1.25);
}

static void sdl_reloaded(const char *dir)
{
    char path[4096];
    sdl_dlopened(dir);
    snprintf(path, sizeof path, "%s/b/libclient.so", dir);
    expect_client(path, 1.75);
}

static void sdl_linked(const char *dir)
{
    (void)dir;
    float (*scale)(unsigned) = need(dlsym(RTLD_DEFAULT, "SDL_GetDisplayContentScale"));
    expect("content scale", scale(1), 1.25);
}

static void sdl_absent(const char *dir)
{
    (void)dir;
    float (*scale)(unsigned) = need(dlsym(RTLD_DEFAULT, "SDL_GetDisplayContentScale"));
    expect("content scale", scale(1), 0);
}

static void next_absent(const char *dir)
{
    (void)dir;
    expect("lookup found a function", dlsym(RTLD_NEXT, "steam_scale_no_such_function") != NULL, 0);
}

static void gdk_without_display(const char *dir)
{
    char path[4096];
    snprintf(path, sizeof path, "%s/a/libSDL3.so.0", dir);
    void *gdk = need(dlopen(path, RTLD_NOW | RTLD_LOCAL));
    int (*factor)(void *) = need(dlsym(gdk, "gdk_monitor_get_scale_factor"));
    void (*geometry)(void *, rect_t *) = need(dlsym(gdk, "gdk_monitor_get_geometry"));
    double (*resolution)(void *) = need(dlsym(gdk, "gdk_screen_get_resolution"));
    rect_t r = {0, 0, 0, 0};
    geometry(NULL, &r);
    expect("scale factor", factor(NULL), 2);
    expect("geometry x", r.x, 10);
    expect("geometry width", r.w, 1920);
    expect("resolution", resolution(NULL), 110);
}

static const struct { const char *name; void (*run)(const char *dir); } tests[] = {
    {"sdl_dlopened", sdl_dlopened},
    {"sdl_reloaded", sdl_reloaded},
    {"sdl_linked", sdl_linked},
    {"sdl_absent", sdl_absent},
    {"next_absent", next_absent},
    {"gdk_without_display", gdk_without_display},
};

int main(int argc, char **argv)
{
    struct sigaction sa = {.sa_sigaction = on_segv, .sa_flags = SA_SIGINFO};
    sigaction(SIGSEGV, &sa, NULL);
    for (size_t i = 0; argc == 3 && i < sizeof tests / sizeof *tests; i++) {
        if (strcmp(argv[1], tests[i].name)) continue;
        test = tests[i].name;
        tests[i].run(argv[2]);
        printf("ok   %s\n", test);
        return 0;
    }
    fprintf(stderr, "usage: %s TEST DIR\n", argv[0]);
    return 2;
}
