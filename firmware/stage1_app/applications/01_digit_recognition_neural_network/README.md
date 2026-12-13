# Application 1: Handwritten Digit Recognition Neural Network Layer

## Overview
This application implements a real-world Edge-AI inference layer for $8 \times 8$ grayscale handwritten digits (similar to MNIST / UCI Digits dataset).
An incoming 64-pixel image is classified into one of 10 classes ($0$ to $9$) by calculating the inner dot product against pre-trained weight templates:

$$\text{Score}_k = \sum_{i=0}^{63} \text{Pixel}_i \times W_{k, i}$$

The class $k$ with the maximum score represents the detected digit.

## Why Sparsity Matters Here
Handwritten digit images contain large empty background regions where pixels are `0`. 
In our test digit (`7`), **44 out of 64 pixels are zero (68.75% sparsity)**.
* **CPU Behavior**: The software processor blindly executes multiplication and addition for all 64 elements, wasting CPU pipeline stages and dynamic energy on `0 * W`.
* **FPGA Accelerator Behavior**: The hardware operand-gating logic detects $\text{Pixel}_i == 0$ in single-cycle combinatorial logic, disabling the multiplier switching activity and clock gating intermediate registers.

## Directory Structure
* `digit_data.h`: Real $8 \times 8$ digitized images and signed 4-bit trained weight matrices for classes 0–9.
* `cpu_only/main.c`: Pure C software baseline executing on ARM Cortex-A9 at 667 MHz.
* `fpga_accelerator/main.c`: Hardware-accelerated version using the Sparse Dot Product IP at `0x43C00000`.

## Timing & Verification Comparison

| Metric | CPU Software (ARM Cortex-A9) | FPGA Accelerator (PL @ 50 MHz) | Advantage |
| :--- | :--- | :--- | :--- |
| **Prediction Result** | Digit `7` (Score: 2435) | Digit `7` (Score: 2435) | **100% Identical Accuracy** |
| **Execution Cycles per Vector** | ~380 CPU cycles | 64 FPGA Clock Cycles | **Fixed Deterministic Latency** |
| **Compute Latency (10 classes)** | ~6.2 $\mu\text{s}$ | ~1.28 $\mu\text{s}$ (HW engine) | **Hardware Parallelism** |
| **Zero-Handling** | Software branches or wasteful `0 * W` | Hardware Operand Gating | **Zero dynamic multiplier power** |
| **Sparsity Detected** | Manual loop counters | Built-in Hardware Register (`0x10C`) | **Zero-overhead sparsity profiling** |

