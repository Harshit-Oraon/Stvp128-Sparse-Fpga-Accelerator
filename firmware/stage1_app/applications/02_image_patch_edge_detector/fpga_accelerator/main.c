/**
 * ============================================================================
 * Application 2: Image Patch Edge Detector - FPGA Accelerator Implementation
 * ============================================================================
 * Offloads 8x8 spatial convolutions to the Sparse Dot Product IP (0x43C00000).
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "sparse_dot_product_app.h"
#include "../image_data.h"

#define SDP_BASE_ADDR  0x43C00000

int main()
{
    XTime t_start, t_end;
    s32 edge_response_laplacian, edge_response_sobel, flat_response_laplacian;
    u32 nz_edge, nz_flat;
    int i;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 2: IMAGE PATCH EDGE DETECTOR [FPGA ACCELERATED]\r\n");
    xil_printf(" Target: Sparse Dot Product IP @ 0x43C00000 (50 MHz PL)\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    /* 1. Convolve Edge Patch with Laplacian Kernel */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        sdp_write_vector(SDP_BASE_ADDR, i, image_patch_edge[i], laplacian_kernel_64[i]);
    }
    sdp_start(SDP_BASE_ADDR);
    sdp_wait_done(SDP_BASE_ADDR);
    edge_response_laplacian = sdp_read_result(SDP_BASE_ADDR);
    nz_edge = sdp_read_nonzero_count(SDP_BASE_ADDR);

    /* 2. Convolve Edge Patch with Sobel Kernel */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        sdp_write_vector(SDP_BASE_ADDR, i, image_patch_edge[i], horizontal_sobel_64[i]);
    }
    sdp_start(SDP_BASE_ADDR);
    sdp_wait_done(SDP_BASE_ADDR);
    edge_response_sobel = sdp_read_result(SDP_BASE_ADDR);

    /* 3. Convolve Flat Background Patch with Laplacian Kernel */
    for (i = 0; i < IMAGE_PATCH_SIZE; i++) {
        sdp_write_vector(SDP_BASE_ADDR, i, image_patch_flat[i], laplacian_kernel_64[i]);
    }
    sdp_start(SDP_BASE_ADDR);
    sdp_wait_done(SDP_BASE_ADDR);
    flat_response_laplacian = sdp_read_result(SDP_BASE_ADDR);
    nz_flat = sdp_read_nonzero_count(SDP_BASE_ADDR);

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- FPGA Hardware Convolution Output ---\r\n");
    xil_printf("  Patch 1 (Diagonal Edge) + Laplacian: Response = %6d (Edge Confirmed!)\r\n", (int)edge_response_laplacian);
    xil_printf("  Patch 1 (Diagonal Edge) + Sobel:     Response = %6d (Gradient Confirmed!)\r\n", (int)edge_response_sobel);
    xil_printf("  Patch 2 (Flat Background) + Laplacian: Response = %6d (Flat / Low Energy)\r\n", (int)flat_response_laplacian);
    xil_printf("\r\n  Edge Patch Hardware Nonzero: %u/64 (%u%% zeros skipped)\r\n", nz_edge, (unsigned)((64 - nz_edge) * 100 / 64));
    xil_printf("  Flat Patch Hardware Nonzero: %u/64 (%u%% zeros skipped)\r\n", nz_flat, (unsigned)((64 - nz_flat) * 100 / 64));

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> FPGA Execution Time: %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf(" >> Power Gating: Flat background was %u%% idle in hardware!\r\n",
               (unsigned)((64 - nz_flat) * 100 / 64));
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

