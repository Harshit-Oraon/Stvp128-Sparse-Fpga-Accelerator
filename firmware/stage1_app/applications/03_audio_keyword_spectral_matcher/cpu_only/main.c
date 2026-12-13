/**
 * ============================================================================
 * Application 3: Audio Keyword Spectral Matcher - CPU-Only Implementation
 * ============================================================================
 * Matches 64-band log-spectral features against acoustic models in software.
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "../audio_data.h"

int main()
{
    XTime t_start, t_end;
    s32 match_scores[NUM_KEYWORDS];
    int nonzero_bands[NUM_KEYWORDS];
    int k, i;
    int best_match = -1;
    s32 best_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 3: AUDIO KEYWORD SPECTRAL MATCHER [CPU ONLY]\r\n");
    xil_printf(" Matching 64-band Speech Feature Frames in Software Baseline\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    for (k = 0; k < NUM_KEYWORDS; k++) {
        s32 sum = 0;
        int nz = 0;
        for (i = 0; i < AUDIO_BANDS_LEN; i++) {
            sum += (s32)audio_features_yes[i] * (s32)keyword_templates[k][i];
            if (audio_features_yes[i] != 0) nz++;
        }
        match_scores[k] = sum;
        nonzero_bands[k] = nz;
        if (sum > best_score) {
            best_score = sum;
            best_match = k;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- Acoustic Keyword Matching Scores ---\r\n");
    for (k = 0; k < NUM_KEYWORDS; k++) {
        xil_printf("  Keyword [\"%s\"]: Similarity Score = %6d | Nonzero Bands = %d/64 (%d%% silent/sparse)\r\n",
                   keyword_names[k], (int)match_scores[k], nonzero_bands[k], (64 - nonzero_bands[k]) * 100 / 64);
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> DETECTED KEYWORD: \"%s\"  (Confidence Score: %d)\r\n",
               keyword_names[best_match], (int)best_score);
    xil_printf(" >> CPU Match Time:   %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

