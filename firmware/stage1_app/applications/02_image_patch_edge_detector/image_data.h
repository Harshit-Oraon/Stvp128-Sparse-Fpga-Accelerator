#ifndef IMAGE_DATA_H
#define IMAGE_DATA_H

#include "xil_types.h"

#define IMAGE_PATCH_SIZE 64

/* 8x8 Image Patch with a diagonal edge crossing through it (0 = background, 100-127 = foreground object) */
static const s8 image_patch_edge[64] = {
      0,   0,   0,   0,   0,  85, 115, 120,
      0,   0,   0,   0,  90, 120, 120, 120,
      0,   0,   0,  80, 115, 120, 120, 120,
      0,   0,  75, 120, 120, 120, 120, 120,
      0,  85, 120, 120, 120, 120, 120, 120,
     80, 115, 120, 120, 120, 120, 120, 120,
    110, 120, 120, 120, 120, 120, 120, 120,
    120, 120, 120, 120, 120, 120, 120, 120
};

/* 8x8 Uniform/Flat Background Patch (Sparse, almost all zeros after mean removal / thresholding) */
static const s8 image_patch_flat[64] = {
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   2,   0,   0,  -1,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   1,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,  -2,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0
};

/* 8x8 2D Laplacian / High-Pass Edge Detection Kernel (signed 4-bit, -8 to +7) */
/* Center has high positive weight (+7), surrounded by negative weights (-1, -2) */
static const s8 laplacian_kernel_64[64] = {
      0,  -1,  -1,  -1,  -1,  -1,  -1,   0,
     -1,  -1,  -2,  -2,  -2,  -2,  -1,  -1,
     -1,  -2,   2,   4,   4,   2,  -2,  -1,
     -1,  -2,   4,   7,   7,   4,  -2,  -1,
     -1,  -2,   4,   7,   7,   4,  -2,  -1,
     -1,  -2,   2,   4,   4,   2,  -2,  -1,
     -1,  -1,  -2,  -2,  -2,  -2,  -1,  -1,
      0,  -1,  -1,  -1,  -1,  -1,  -1,   0
};

/* 8x8 Horizontal Gradient Filter Kernel (Sobel-like) */
static const s8 horizontal_sobel_64[64] = {
     -1,  -2,  -3,  -4,  -4,  -3,  -2,  -1,
     -2,  -3,  -5,  -6,  -6,  -5,  -3,  -2,
     -1,  -2,  -3,  -4,  -4,  -3,  -2,  -1,
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
      1,   2,   3,   4,   4,   3,   2,   1,
      2,   3,   5,   6,   6,   5,   3,   2,
      1,   2,   3,   4,   4,   3,   2,   1
};

#endif /* IMAGE_DATA_H */

