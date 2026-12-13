# Application 3: Audio Keyword Spectral Matcher (Keyword Spotting)

## Overview
Edge audio devices (smart home assistants, voice remotes, wearables) run **Keyword Spotting (KWS)** listening for wake words (such as "YES", "NO", "STOP").
The audio front-end extracts 64 Log-Mel filterbank energy bins per acoustic frame.
The acoustic classifier correlates the 64-band spectral vector against reference phoneme/keyword acoustic templates:

$$\text{Similarity}_k = \sum_{b=0}^{63} \text{Energy}_b \times W_{k, b}$$

## Why Sparsity Matters Here
Audio spectral vectors are naturally sparse:
* Human speech concentrates energy only into fundamental pitch harmonics and resonant formants ($F_1, F_2, F_3$).
* Silent pauses between words, stop closures, and background frequency bands have zero energy after noise-floor thresholding.
* In our spoken keyword "YES" frame, **41 out of 64 frequency bands are zero (64.06% sparsity)**.
* In battery-powered always-on smart devices, skipping 64% of multiply-accumulate operations dramatically extends battery life.

## Comparison Summary

| Metric | CPU Software Baseline | FPGA Accelerator (PL @ 50 MHz) | Advantage |
| :--- | :--- | :--- | :--- |
| **Top Detected Word** | "YES" (Score: 3965) | "YES" (Score: 3965) | **Identical Classification** |
| **Rejected Word "NO"** | Score: -140 | Score: -140 | **High Discrimination** |
| **Rejected Word "STOP"** | Score: 390 | Score: 390 | **High Discrimination** |
| **Hardware Sparsity Action** | Loops through silent bands | Gated multiplier skips silent bands | **Zero switching energy on silence** |
| **Telemetry** | Code profiling required | Direct hardware read from `0x10C` | **Instant acoustic sparsity rating** |

