# Implementation & Silicon Verification Results

All measurements below are from Vivado 2023.2 post-implementation reports and on-board runs on the **Avnet/Digilent ZedBoard (`xc7z020clg484-1`)**.

---

## 1. Resource Utilization, Timing & Power Summary

### 1.1 Resource Utilization (Zynq-7020 Available: 53,200 LUTs, 106,400 FFs, 140 BRAM, 220 DSP48E1)

| Resource | Stage 1a (50 MHz) | Stage 1b (100 MHz) | Stage 2 STVP-128 (100 MHz) |
| :--- | :--- | :--- | :--- |
| **Slice LUTs** | 1,126 (2.12%) | **609 (1.14%)** *(−45.9%)* | 5,683 (10.68%) |
| — *LUT as logic* | 1,066 (2.00%) | 501 (0.94%) | 5,030 (9.45%) |
| — *LUT as memory (LUTRAM)* | 60 (0.34%) | 108 (0.62%) | 653 (3.75%) |
| **Slice Registers (FF)** | 1,411 (1.33%) | **657 (0.62%)** *(−53.4%)* | 6,613 (6.22%) |
| **F7 / F8 Multiplexers** | — | 0 / 0 | 40 / 0 (0.15% / 0%) |
| **Block RAM Tiles** | 0 (0%) | 0 (0%) | 2.5 (1.79%) |
| **DSP48E1 Slices** | 0 (0%) | 0 (0%) | 0 (0%) |
| **BUFG** | 1 (3.13%) | 1 (3.13%) | 1 (3.13%) |

### 1.2 Timing Closure & On-Chip Power (Vivado Vectorless Estimate)

| Metric | Stage 1a (50 MHz) | Stage 1b (100 MHz) | Stage 2 STVP-128 (100 MHz) |
| :--- | :--- | :--- | :--- |
| **WNS (Setup)** | +5.480 ns (0/3,825 fail) | +0.349 ns (0/1,933 fail) | +1.830 ns (0/22,830 fail) |
| **WHS (Hold)** | +0.061 ns | +0.055 ns | +0.029 ns |
| **WPWS (Pulse Width)** | +9.020 ns | +3.750 ns | +3.750 ns |
| **Est. $f_{\max}$** | — | ~104 MHz | ~122 MHz |
| **PS7 Dynamic Power** | 1.528 W | 1.529 W | 1.530 W |
| **PL Dynamic Power** | 0.007 W | 0.007 W | 0.042 W |
| **Device Static Power** | 0.141 W | 0.141 W | 0.137 W |
| **Total On-Chip Power** | **1.675 W** (44.3 °C) | **1.678 W** (44.3 °C) | **1.710 W** (44.7 °C) |

---

## 2. Stage 1 Silicon Verification & Benchmarks

### 2.1 Corner-Case Functional Tests
1. **Mixed positive/negative with 17 zeros**: HW = `36`, Non-zero = `47` (exact match).
2. **All-zero activations (100% sparsity)**: HW = `0`, Non-zero = `0` (exact match, all MACs gated).
3. **All-max positive ($A_i = +127, W_i = +7$)**: HW = `56,896`, Non-zero = `64` (exact match).
4. **Alternating sign pattern**: HW = `1,920`, Non-zero = `64` (exact match).

### 2.2 Four Real-World Applications (ZedBoard Bare-Metal C vs ARM Cortex-A9 Reference)

| Application | ARM Time (ticks / µs) | FPGA 50 MHz | FPGA 100 MHz | Speed-up | Sparsity (Gated) | Match |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1. Digit Recognition ($8 \times 8$, 10 classes)** | 21,156 (~31 µs) | 11,989 (~17 µs) | 11,960 (~17 µs) | **1.7×** | 68.8% (44/64) | PASS |
| **2. Edge Filter ($8 \times 8$, 3 patches)** | 6,489 (~9 µs) | 3,561 (~5 µs) | 3,573 (~5 µs) | **1.8×** | 93.8% (60/64) | PASS |
| **3. Keyword Spotting (64-band, 3 words)** | 6,346 (~9 µs) | 3,561 (~5 µs) | 3,585 (~5 µs) | **1.7×** | 64.1% (41/64) | PASS |
| **4. Recommender Search (64-dim, 5 items)** | 10,679 (~16 µs) | 5,939 (~8 µs) | 5,939 (~8 µs) | **1.7×** | 84.4% (54/64) | PASS |

---

## 3. Stage 2 (STVP-128) Silicon Verification

| Demonstration | Workload | Key Verified Outcome | Sparsity / Gating | Notes & Caveats |
| :--- | :--- | :--- | :--- | :--- |
| **Demo 1: $128 \times 128$ Dot Product** | 16,384 INT8×INT8 pairs | HW $Y = 21$ vs SW $Y = 21$ (bit-exact); `REG_MAGIC_ID = 0x53545650` | **76.7%** gated (12,561 / 16,384) | Prototype wall-clock (1,327,662 PL cycles / 13.3 ms) is DMA/firmware-overhead bound, slower than ARM (14.61 µs). |
| **Demo 2: $128 \times 128$ Sobel DMA** | Classic Cameraman ($128 \times 128$ grayscale) | Exact functional edge-map match via `MM2S` + `S2MM` DMA | N/A (streaming 2D filter) | Firmware printed 54,950 ticks; timer base (667 MHz CPU vs 100 MHz PL) requires UART confirmation before quoting speed-up. |
| **Demo 3: Voice Keyword ("7")** | FSDD 8 kHz PCM $\rightarrow$ $128 \times 128$ spectrogram | Classified `"Digit 7"`, HW match score = `16,699` | **46.4%** silence gated (7,601 / 16,384) | SW reference score (`-7,109`) differs from HW (`16,699`) and requires arithmetic reconciliation; wall-clock (6.25 ms) is overhead-bound. |
