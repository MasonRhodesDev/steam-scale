float SDL_GetDisplayContentScale(unsigned display);

float client_scale(void)
{
    return SDL_GetDisplayContentScale(1);
}
