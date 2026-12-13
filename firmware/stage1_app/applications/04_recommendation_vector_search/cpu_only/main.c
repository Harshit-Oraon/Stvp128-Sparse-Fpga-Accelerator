/**
 * ============================================================================
 * Application 4: Recommendation Vector Search - CPU-Only Implementation
 * ============================================================================
 * Calculates cosine similarity / inner dot products between 64-dim user profile
 * and candidate catalog embeddings in software.
 * ============================================================================
 */

#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xtime_l.h"
#include "../recommender_data.h"

int main()
{
    XTime t_start, t_end;
    s32 sim_scores[NUM_ITEMS];
    int nonzero_dims[NUM_ITEMS];
    int item, i;
    int top_item = -1;
    s32 top_score = -2000000000;
    double elapsed_us;

    init_platform();

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" APP 4: RECOMMENDATION VECTOR SEARCH [CPU ONLY]\r\n");
    xil_printf(" 64-Dimensional Sparse Embedding Search in Software Baseline\r\n");
    xil_printf("============================================================\r\n\r\n");

    XTime_GetTime(&t_start);

    for (item = 0; item < NUM_ITEMS; item++) {
        s32 sum = 0;
        int nz = 0;
        for (i = 0; i < EMBEDDING_DIM; i++) {
            sum += (s32)user_profile_sparse[i] * (s32)catalog_item_embeddings[item][i];
            if (user_profile_sparse[i] != 0) nz++;
        }
        sim_scores[item] = sum;
        nonzero_dims[item] = nz;
        if (sum > top_score) {
            top_score = sum;
            top_item = item;
        }
    }

    XTime_GetTime(&t_end);

    elapsed_us = 1.0 * (t_end - t_start) / (COUNTS_PER_SECOND / 1000000);

    xil_printf("--- Recommendation Similarity Ranking ---\r\n");
    for (item = 0; item < NUM_ITEMS; item++) {
        xil_printf("  Item %d: %-42s | Score: %6d\r\n",
                   item + 1, catalog_item_names[item], (int)sim_scores[item]);
    }

    xil_printf("\r\n============================================================\r\n");
    xil_printf(" >> #1 RECOMMENDATION: %s\r\n", catalog_item_names[top_item]);
    xil_printf(" >> User Sparsity:      %d/64 active features (%d%% sparse)\r\n",
               nonzero_dims[0], (64 - nonzero_dims[0]) * 100 / 64);
    xil_printf(" >> CPU Query Time:     %u timer counts (~%d us)\r\n",
               (unsigned)(t_end - t_start), (int)elapsed_us);
    xil_printf("============================================================\r\n");

    cleanup_platform();
    return 0;
}

