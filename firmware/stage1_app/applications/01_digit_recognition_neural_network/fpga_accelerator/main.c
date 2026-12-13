/**
 * ============================================================================
 * Application 1: Handwritten Digit Classifier - FPGA Accelerator Implementation
 * ============================================================================
 * Uses the custom 64-element Sparse Dot Product IP (0x43C00000) on PL.
 * Measures execution cycles using ARM Global Timer (xtime_l.h).
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "sparse_dot_product_app.h"
#include "../digit_data.h"

#define SDP_BASE_ADDR  0x43C00000

static void render_ascii(const s8 *img)
{
    int r, c;
    xil_printf("  +----------------+\r\n");
    for (r = 0; r < 8; r++) {
        xil_printf("  |");
        for (c = 0; c < 8; c++) {
            s8 val = img[r * 8 + c];
            if (val == 0)        xil_printf(" .");
            else if (val < 50)   xil_printf(" :");
            else if (val < 90)   xil_printf(" *");
            else                 xil_printf(" #");
        }
        xil_printf("|\r\n");
    }
    xil_printf("  +----------------+\r\n");
}

int main()
{
    XTime t_start, t_end;
    s32 scores[NUM_DIGIT_CLASSES];
    u32 hw_nonzero[NUM_DIGIT_CLASSES];
    int c, i;
    int best_digit = -1;
    s32 best_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 1: DIGIT RECOGNITION NEURAL NETWORK [FPGA ACCELERATED]\r\n");
    xil_printf(" Target: Sparse Dot Product IP @ 0x43C00000 (50 MHz PL)\r\n");
    xil_printf("============================================================\r\n\r\n");

    xil_printf("Input Handwritten Image (Digit '7'):\r\n");
    render_ascii(test_digit_7);
    xil_printf("\r\nClassifying against 10 classes in FPGA Silicon...\r\n");

    XTime_GetTime(&t_start);

    for (c = 0; c < NUM_DIGIT_CLASSES; c++) {
        /* 1. Stream 64 activation and weight pairs over AXI */
        for (i = 0; i < DIGIT_VECTOR_LEN; i++) {
            sdp_write_vector(SDP_BASE_ADDR, i,
                             test_digit_7[i],
                             digit_model_weights[c][i]);
        }
        /* 2. Pulse Start */
        sdp_start(SDP_BASE_ADDR);

        /* 3. Wait for hardware DONE */
        sdp_wait_done(SDP_BASE_ADDR);

        /* 4. Read back 32-bit accumulated sum and nonzero count */
        scores[c]     = sdp_read_result(SDP_BASE_ADDR);
        hw_nonzero[c] = sdp_read_nonzero_count(SDP_BASE_ADDR);

        if (scores[c] > best_score) {
            best_score = scores[c];
            best_digit = c;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("\r\n--- FPGA Accelerated Results ---\r\n");
    for (c = 0; c < NUM_DIGIT_CLASSES; c++) {
        xil_printf("  Class %d: Score = %6d | HW Nonzero = %u/64 (%u%% zeros skipped)\r\n",
                   c, (int)scores[c], (unsigned)hw_nonzero[c],
                   (unsigned)((64 - hw_nonzero[c]) * 100 / 64));
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> PREDICTED DIGIT: %d  (Confidence Score: %d)\r\n", best_digit, (int)best_score);
    xil_printf(" >> FPGA Exec Time:  %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf(" >> Dynamic Sparsity: Hardware gated multipliers for %u%% of inputs!\r\n",
               (unsigned)((64 - hw_nonzero[best_digit]) * 100 / 64));
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

