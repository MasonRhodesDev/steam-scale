typedef struct { int x, y, w, h; } rect_t;

float SDL_GetDisplayContentScale(unsigned display)
{
    return display == 1 ? CONTENT_SCALE : 0.0f;
}

int SDL_GetDisplayBounds(unsigned display, rect_t *out)
{
    *out = (rect_t){0, 0, 1920, 1080};
    return display == 1;
}

int gdk_monitor_get_scale_factor(void *monitor)
{
    (void)monitor;
    return 2;
}

void gdk_monitor_get_geometry(void *monitor, rect_t *out)
{
    (void)monitor;
    *out = (rect_t){10, 20, 1920, 1080};
}

double gdk_screen_get_resolution(void *screen)
{
    (void)screen;
    return 110.0;
}
