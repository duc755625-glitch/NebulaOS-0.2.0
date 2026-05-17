#include <fcntl.h>
#include <linux/fb.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/mman.h>
#include <unistd.h>

void putpixel(
    unsigned char *fb,
    int x,
    int y,
    int width,
    int bpp,
    unsigned int color
) {
    long location =
        (x + y * width) * (bpp / 8);

    *((unsigned int*)(fb + location)) = color;
}

void fillrect(
    unsigned char *fb,
    int x,
    int y,
    int w,
    int h,
    int width,
    int bpp,
    unsigned int color
) {
    for (int yy = y; yy < y + h; yy++) {
        for (int xx = x; xx < x + w; xx++) {
            putpixel(
                fb,
                xx,
                yy,
                width,
                bpp,
                color
            );
        }
    }
}

void drawchar(
    unsigned char *fb,
    int x,
    int y,
    int width,
    int bpp,
    unsigned int color,
    char c
) {
    if (c == ' ')
        return;

    fillrect(fb, x, y, 8, 2, width, bpp, color);
    fillrect(fb, x, y, 2, 16, width, bpp, color);
    fillrect(fb, x + 6, y, 2, 16, width, bpp, color);
    fillrect(fb, x, y + 7, 8, 2, width, bpp, color);
    fillrect(fb, x, y + 14, 8, 2, width, bpp, color);
}

void drawstring(
    unsigned char *fb,
    int x,
    int y,
    int width,
    int bpp,
    unsigned int color,
    const char *str
) {
    int len = strlen(str);

    for (int i = 0; i < len; i++) {
        drawchar(
            fb,
            x + (i * 12),
            y,
            width,
            bpp,
            color,
            str[i]
        );
    }
}

int main() {
    int fbfd = open("/dev/fb0", O_RDWR);

    if (fbfd < 0) {
        perror("fb0");
        return 1;
    }

    struct fb_var_screeninfo vinfo;

    ioctl(fbfd, FBIOGET_VSCREENINFO, &vinfo);

    int screensize =
        vinfo.xres *
        vinfo.yres *
        vinfo.bits_per_pixel / 8;

    unsigned char *fbp =
        mmap(0, screensize,
             PROT_READ | PROT_WRITE,
             MAP_SHARED, fbfd, 0);

    if ((long)fbp == -1) {
        perror("mmap");
        return 1;
    }

    fillrect(
        fbp,
        0,
        0,
        vinfo.xres,
        vinfo.yres,
        vinfo.xres,
        vinfo.bits_per_pixel,
        0x00101010
    );

    fillrect(
        fbp,
        80,
        80,
        600,
        350,
        vinfo.xres,
        vinfo.bits_per_pixel,
        0x00CCCCCC
    );

    fillrect(
        fbp,
        80,
        80,
        600,
        30,
        vinfo.xres,
        vinfo.bits_per_pixel,
        0x000066CC
    );

    drawstring(
        fbp,
        120,
        140,
        vinfo.xres,
        vinfo.bits_per_pixel,
        0x00000000,
        "NEBULA OS"
    );

    drawstring(
        fbp,
        120,
        200,
        vinfo.xres,
        vinfo.bits_per_pixel,
        0x00000000,
        "FRAMEBUFFER GUI"
    );

    munmap(fbp, screensize);

    close(fbfd);

    return 0;
}
