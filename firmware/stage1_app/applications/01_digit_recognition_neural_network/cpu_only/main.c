/**
 * ============================================================================
 * Application 1: Handwritten Digit Classifier - CPU-Only Implementation
 * ============================================================================
 * Runs inference on ARM Cortex-A9 in pure C software.
 * Measures execution cycles using ARM Global Timer (xtime_l.h).
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "../digit_data.h"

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
    int nonzero_counts[NUM_DIGIT_CLASSES];
    int c, i;
    int best_digit = -1;
    s32 best_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 1: DIGIT RECOGNITION NEURAL NETWORK [CPU ONLY]\r\n");
    xil_printf(" Running on ARM Cortex-A9 @ 667 MHz (Software Baseline)\r\n");
    xil_printf("============================================================\r\n\r\n");

    xil_printf("Input Handwritten Image (Digit '7'):\r\n");
    render_ascii(test_digit_7);
    xil_printf("\r\nClassifying against 10 classes in CPU software...\r\n");

    XTime_GetTime(&t_start);

    for (c = 0; c < NUM_DIGIT_CLASSES; c++) {
        s32 sum = 0;
        int nz = 0;
        for (i = 0; i < DIGIT_VECTOR_LEN; i++) {
            sum += (s32)test_digit_7[i] * (s32)digit_model_weights[c][i];
            if (test_digit_7[i] != 0) {
                nz++;
            }
        }
        scores[c] = sum;
        nonzero_counts[c] = nz;
        if (sum > best_score) {
            best_score = sum;
            best_digit = c;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("\r\n--- Classification Scores (Logits) ---\r\n");
    for (c = 0; c < NUM_DIGIT_CLASSES; c++) {
        xil_printf("  Class %d: Score = %6d | Nonzero Pixels = %d/64 (%d%% zeros)\r\n",
                   c, (int)scores[c], nonzero_counts[c], (64 - nonzero_counts[c]) * 100 / 64);
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> PREDICTED DIGIT: %d  (Confidence Score: %d)\r\n", best_digit, (int)best_score);
    xil_printf(" >> CPU Time:        %u timer counts (~%d us)\r\n", 
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

