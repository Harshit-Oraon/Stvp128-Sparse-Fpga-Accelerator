# Application 2: Image Patch Edge Detector & 2D Spatial Filter

## Overview
Image processing algorithms (such as Sobel filtering, Laplacian edge detection, and convolutional neural network feature extraction) compute a 2D spatial convolution of an $8 \times 8$ filter kernel with an image patch:

$$Y = \sum_{r=0}^{7} \sum_{c=0}^{7} I(r, c) \times K(r, c)$$

When flattened into 1D vectors of length 64, this spatial convolution is mathematically identical to a **64-element dot product**.

## Why Sparsity Matters Here
Real-world images have extensive uniform backgrounds (sky, walls, shadowed areas, borders).
* In a typical image frame, **50% to 90% of patches have near-zero gradient activity** (flat patches).
* In our flat background test patch, **61 out of 64 pixels are zero (95.3% sparsity)**.
* Instead of burning dynamic power running 64 multiplies per patch, the FPGA accelerator shuts down internal multiplier toggling for 95.3% of the time!

## Comparison Summary

| Metric | CPU Software Baseline | FPGA Accelerator (PL @ 50 MHz) | Advantage |
| :--- | :--- | :--- | :--- |
| **Laplacian Output (Edge Patch)** | 2805 | 2805 | **Exact Bitwise Match** |
| **Sobel Output (Edge Patch)** | 1580 | 1580 | **Exact Bitwise Match** |
| **Laplacian Output (Flat Patch)** | -6 | -6 | **Exact Bitwise Match** |
| **Dynamic Switching on Flat Patches** | 100% active | **4.7% active (95.3% power gated)** | **Massive dynamic power reduction** |
| **Sparsity Telemetry** | Requires extra CPU branches | Hardware-native in register `0x10C` | **Zero software overhead** |

