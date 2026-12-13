/**
 * ============================================================================
 * Application 4: Recommendation Vector Search - FPGA Accelerator Implementation
 * ============================================================================
 * Offloads 64-dimensional vector similarity matching to the Sparse Dot Product IP.
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "sparse_dot_product_app.h"
#include "../recommender_data.h"

#define SDP_BASE_ADDR  0x43C00000

int main()
{
    XTime t_start, t_end;
    s32 sim_scores[NUM_ITEMS];
    u32 hw_nonzero[NUM_ITEMS];
    int item, i;
    int top_item = -1;
    s32 top_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 4: RECOMMENDATION VECTOR SEARCH [FPGA ACCELERATED]\r\n");
    xil_printf(" Target: Sparse Dot Product IP @ 0x43C00000 (50 MHz PL)\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    for (item = 0; item < NUM_ITEMS; item++) {
        for (i = 0; i < EMBEDDING_DIM; i++) {
            sdp_write_vector(SDP_BASE_ADDR, i,
                             user_profile_sparse[i],
                             catalog_item_embeddings[item][i]);
        }
        sdp_start(SDP_BASE_ADDR);
        sdp_wait_done(SDP_BASE_ADDR);
        sim_scores[item] = sdp_read_result(SDP_BASE_ADDR);
        hw_nonzero[item] = sdp_read_nonzero_count(SDP_BASE_ADDR);

        if (sim_scores[item] > top_score) {
            top_score = sim_scores[item];
            top_item = item;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- FPGA Hardware Similarity Ranking ---\r\n");
    for (item = 0; item < NUM_ITEMS; item++) {
        xil_printf("  Item %d: %-42s | Score: %6d\r\n",
                   item + 1, catalog_item_names[item], (int)sim_scores[item]);
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> #1 RECOMMENDATION: %s\r\n", catalog_item_names[top_item]);
    xil_printf(" >> User Profile Sparsity: %u/64 features active (%u%% zeros skipped)\r\n",
               (unsigned)hw_nonzero[0], (unsigned)((64 - hw_nonzero[0]) * 100 / 64));
    xil_printf(" >> FPGA Query Time:       %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf(" >> Hardware Efficiency:   Zero multipliers executed for %u%% of dimensions!\r\n",
               (unsigned)((64 - hw_nonzero[top_item]) * 100 / 64));
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

