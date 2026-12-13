/**
 * ============================================================================
 * Application 2: Image Patch Edge Detector - CPU-Only Implementation
 * ============================================================================
 * Computes 8x8 spatial convolution (inner product) with Laplacian/Sobel kernels
 * on the ARM Cortex-A9 in pure C software.
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "../image_data.h"

int main()
{
    XTime t_start, t_end;
    s32 edge_response_laplacian = 0;
    s32 edge_response_sobel = 0;
    s32 flat_response_laplacian = 0;
    int nz_edge = 0, nz_flat = 0;
    int i;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 2: IMAGE PATCH EDGE DETECTOR [CPU ONLY]\r\n");
    xil_printf(" Running 8x8 Spatial Kernel Convolutions in Software Baseline\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    /* 1. Convolve Edge Patch with Laplacian */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        edge_response_laplacian += (s32)image_patch_edge[i] * (s32)laplacian_kernel_64[i];
        if (image_patch_edge[i] != 0) nz_edge++;
    }

    /* 2. Convolve Edge Patch with Sobel */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        edge_response_sobel += (s32)image_patch_edge[i] * (s32)horizontal_sobel_64[i];
    }

    /* 3. Convolve Flat Background Patch with Laplacian */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        flat_response_laplacian += (s32)image_patch_flat[i] * (s32)laplacian_kernel_64[i];
        if (image_patch_flat[i] != 0) nz_flat++;
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- 2D Spatial Convolution Responses ---\r\n");
    xil_printf("  Patch 1 (Diagonal Edge) + Laplacian: Response = %6d (Edge Detected!)\r\n", (int)edge_response_laplacian);
    xil_printf("  Patch 1 (Diagonal Edge) + Sobel:     Response = %6d (Strong Gradient)\r\n", (int)edge_response_sobel);
    xil_printf("  Patch 2 (Flat Background) + Laplacian: Response = %6d (Near Zero / Flat)\r\n", (int)flat_response_laplacian);
    xil_printf("\r\n  Edge Patch Non-zero Pixels: %d/64 (%d%% sparsity)\r\n", nz_edge, (64 - nz_edge) * 100 / 64);
    xil_printf("  Flat Patch Non-zero Pixels: %d/64 (%d%% sparsity)\r\n", nz_flat, (64 - nz_flat) * 100 / 64);

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> CPU Execution Time: %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

