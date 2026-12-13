#ifndef RECOMMENDER_DATA_H
#define RECOMMENDER_DATA_H

#include "xil_types.h"

#define NUM_ITEMS          5
#define EMBEDDING_DIM      64

/* User Profile Sparse Feature Vector (64 dimensions) */
/* Represents interest in specific genres/tags: Sci-Fi, Action, Space, CGI, Cyberpunk */
/* 50 out of 64 dimensions are 0 (78.1% sparsity) */
static const s8 user_profile_sparse[64] = {
    100,  85,   0,   0,   0,   0, 110,   0,
      0,   0,   0,  95,   0,   0,   0,   0,
      0,   0,   0,   0, 120,   0,   0,   0,
      0,  70,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0, 105,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
     80,   0,   0,   0,   0,  90,   0,   0,
      0,   0, 115,   0,   0,   0,   0,   0
};

/* Catalog Items: 64-dimensional feature embeddings (signed 4-bit weights: -8 to +7) */
static const s8 catalog_item_embeddings[NUM_ITEMS][64] = {
    /* Item 0: "Interstellar Odyssey" (Sci-Fi / Space / CGI / Cyberpunk) -> High match */
    {
      6,   5,  -2,  -1,  -3,  -2,   7,  -1,
     -2,  -1,  -2,   6,  -3,  -2,  -2,  -1,
     -3,  -2,  -1,  -1,   7,  -2,  -2,  -1,
     -1,   4,  -2,  -3,  -2,  -1,  -2,  -3,
     -2,  -1,  -3,  -2,  -1,  -2,   6,  -1,
     -2,  -3,  -2,  -1,  -3,  -2,  -2,  -1,
      5,  -2,  -3,  -1,  -2,   6,  -1,  -2,
     -1,  -2,   7,  -3,  -2,  -1,  -2,  -1
    },
    /* Item 1: "Romantic Paris Melody" (Romance / Drama / Acoustic) -> Negative match */
    {
     -4,  -3,   6,   7,   5,   4,  -5,   5,
      6,   4,   3,  -4,   5,   6,   4,   3,
      4,   5,   6,   4,  -6,   5,   4,   3,
      4,  -3,   5,   6,   4,   5,   6,   4,
      5,   6,   4,   5,   4,   3,  -5,   4,
      5,   4,   6,   5,   4,   5,   6,   4,
     -4,   5,   4,   6,   5,  -4,   5,   4,
      5,   4,  -5,   4,   5,   6,   4,   3
    },
    /* Item 2: "Cybernetic Warfare 2099" (Action / Cyberpunk / Mecha) -> High match */
    {
      7,   6,  -3,  -2,  -2,  -1,   6,  -2,
     -1,  -2,  -1,   5,  -2,  -3,  -1,  -2,
     -2,  -1,  -2,  -2,   6,  -1,  -2,  -2,
     -1,   5,  -1,  -2,  -3,  -1,  -2,  -2,
     -1,  -2,  -2,  -1,  -2,  -1,   7,  -2,
     -3,  -2,  -1,  -2,  -1,  -2,  -2,  -1,
      6,  -1,  -2,  -3,  -1,   5,  -2,  -1,
     -2,  -1,   6,  -2,  -1,  -3,  -2,  -1
    },
    /* Item 3: "Historical Renaissance Art" (Documentary / History) -> Low match */
    {
     -2,  -1,   3,   2,   6,   5,  -3,   4,
      3,   5,   4,  -2,   5,   4,   3,   4,
      2,   4,   3,   5,  -4,   3,   2,   5,
      3,  -1,   4,   3,   5,   2,   4,   3,
      2,   4,   3,   4,   5,   3,  -3,   2,
      4,   3,   5,   2,   3,   4,   5,   3,
     -2,   3,   4,   5,   3,  -2,   4,   3,
      4,   3,  -3,   5,   2,   4,   3,   2
    },
    /* Item 4: "Animated Pet Adventures" (Animation / Kids / Family) -> Low match */
    {
     -1,   1,   5,   6,   4,   5,  -2,   6,
      5,   4,   5,  -1,   4,   5,   6,   4,
      5,   6,   4,   5,  -3,   4,   5,   6,
      4,   1,   5,   4,   6,   5,   4,   5,
      5,   4,   6,   5,   4,   5,  -2,   6,
      4,   5,   6,   4,   5,   6,   4,   5,
     -1,   5,   4,   6,   5,  -1,   4,   5,
      6,   4,  -2,   5,   4,   6,   5,   4
    }
};

static const char *catalog_item_names[NUM_ITEMS] = {
    "Interstellar Odyssey [Sci-Fi/Space]",
    "Romantic Paris Melody [Romance/Drama]",
    "Cybernetic Warfare 2099 [Action/Cyberpunk]",
    "Historical Renaissance Art [Documentary]",
    "Animated Pet Adventures [Animation/Family]"
};

#endif /* RECOMMENDER_DATA_H */

