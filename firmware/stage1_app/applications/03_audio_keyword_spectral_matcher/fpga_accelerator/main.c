/**
 * ============================================================================
 * Application 3: Audio Keyword Spectral Matcher - FPGA Accelerator Implementation
 * ============================================================================
 * Offloads 64-band acoustic spectral matching to the Sparse Dot Product IP.
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "sparse_dot_product_app.h"
#include "../audio_data.h"

#define SDP_BASE_ADDR  0x43C00000

int main()
{
    XTime t_start, t_end;
    s32 match_scores[NUM_KEYWORDS];
    u32 hw_nonzero[NUM_KEYWORDS];
    int k, i;
    int best_match = -1;
    s32 best_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 3: AUDIO KEYWORD SPECTRAL MATCHER [FPGA ACCELERATED]\r\n");
    xil_printf(" Target: Sparse Dot Product IP @ 0x43C00000 (50 MHz PL)\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    for (k = 0; k < NUM_KEYWORDS; k++) {
        for (i = 0; i < AUDIO_BANDS_LEN; i++) {
            sdp_write_vector(SDP_BASE_ADDR, i,
                             audio_features_yes[i],
                             keyword_templates[k][i]);
        }
        sdp_start(SDP_BASE_ADDR);
        sdp_wait_done(SDP_BASE_ADDR);
        match_scores[k] = sdp_read_result(SDP_BASE_ADDR);
        hw_nonzero[k]   = sdp_read_nonzero_count(SDP_BASE_ADDR);

        if (match_scores[k] > best_score) {
            best_score = match_scores[k];
            best_match = k;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- FPGA Hardware Acoustic Matching Results ---\r\n");
    for (k = 0; k < NUM_KEYWORDS; k++) {
        xil_printf("  Keyword [\"%s\"]: Similarity Score = %6d | HW Nonzero = %u/64 (%u%% zeros skipped)\r\n",
                   keyword_names[k], (int)match_scores[k], (unsigned)hw_nonzero[k],
                   (unsigned)((64 - hw_nonzero[k]) * 100 / 64));
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> DETECTED KEYWORD: \"%s\"  (Confidence Score: %d)\r\n",
               keyword_names[best_match], (int)best_score);
    xil_printf(" >> FPGA Match Time:  %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf(" >> Energy Efficiency: Sub-band gating skipped %u%% inactive frequencies!\r\n",
               (unsigned)((64 - hw_nonzero[best_match]) * 100 / 64));
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

