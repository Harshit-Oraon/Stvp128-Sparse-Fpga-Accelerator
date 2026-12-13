#ifndef AUDIO_DATA_H
#define AUDIO_DATA_H

#include "xil_types.h"

#define NUM_KEYWORDS       3
#define AUDIO_BANDS_LEN    64

/* 64-band Log-Mel Spectral Energy Vector of spoken keyword "YES" (vowel formant peaks + high frequency unvoiced 's') */
static const s8 audio_features_yes[64] = {
      0,   0,   0,   0,  15,  40,  85, 110,
    115,  90,  45,  10,   0,   0,   0,   0,
      0,   0,   0,   0,  20,  60, 105, 120,
    100,  50,  15,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0,
      0,   0,   0,   0,   0,  25,  75, 110,
    120, 115,  80,  40,  10,   0,   0,   0,
      0,   0,   0,   0,   0,   0,   0,   0
};

/* Acoustic Keyword Reference Models (Signed 4-bit weights: -8 to +7) */
/* Template 0: "YES" model (matches low formant + high-frequency sibilant) */
/* Template 1: "NO" model (concentrated purely in low-frequency nasal & vowel) */
/* Template 2: "STOP" model (initial burst, silence gap, alveolar stop) */
static const s8 keyword_templates[NUM_KEYWORDS][64] = {
    /* Template 0: "YES" */
    {
       -2, -2, -1,  1,  4,  6,  7,  6,
        6,  4,  1, -1, -2, -2, -2, -2,
       -2, -2, -1,  1,  4,  6,  7,  7,
        6,  3,  1, -1, -2, -2, -2, -2,
       -2, -2, -2, -2, -2, -2, -2, -2,
       -2, -2, -2, -1,  2,  5,  7,  7,
        7,  7,  5,  2, -1, -2, -2, -2,
       -2, -2, -2, -2, -2, -2, -2, -2
    },
    /* Template 1: "NO" */
    {
        3,  6,  7,  7,  6,  4,  1, -2,
       -3, -4, -4, -4, -4, -4, -4, -4,
        2,  5,  7,  7,  5,  3, -1, -3,
       -4, -4, -4, -4, -4, -4, -4, -4,
       -4, -4, -4, -4, -4, -4, -4, -4,
       -4, -4, -4, -4, -4, -4, -4, -4,
       -4, -4, -4, -4, -4, -4, -4, -4,
       -4, -4, -4, -4, -4, -4, -4, -4
    },
    /* Template 2: "STOP" */
    {
       -3, -3,  2,  5,  7,  5,  2, -2,
       -3, -3, -3, -3, -3, -3, -3, -3,
       -3, -3, -3, -3, -3, -3, -3, -3,
       -3, -3, -3, -3, -3, -3, -3, -3,
        4,  7,  6,  2, -2, -3, -3, -3,
       -3, -3, -3, -3, -3,  2,  6,  6,
        5,  2, -2, -3, -3, -3, -3, -3,
       -3, -3, -3, -3, -3, -3, -3, -3
    }
};

static const char *keyword_names[NUM_KEYWORDS] = {
    "YES", "NO", "STOP"
};

#endif /* AUDIO_DATA_H */

