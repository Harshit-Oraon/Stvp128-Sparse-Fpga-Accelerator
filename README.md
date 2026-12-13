# STVP-128: Sparse Dot-Product & Vision Accelerator on Zynq-7020 FPGA

[![Platform](https://img.shields.io/badge/Target-ZedBoard%20Zynq--7020-blue.svg)](#hardware--software-requirements)
[![Toolchain](https://img.shields.io/badge/Vivado%20%26%20Vitis-2023.2-orange.svg)](#hardware--software-requirements)
[![Clock](https://img.shields.io/badge/Fabric%20Clock-100%20MHz%20Closed-brightgreen.svg)](#verification--performance-results)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

> **Design and silicon verification of a sparse dot-product accelerator on Xilinx Zynq-7020 SoC (ZedBoard)** — evolving from a resource-optimized **64-element ($8 \times 8$) AXI4-Lite core** to the **128 × 128 STVP-128 Sparse Tensor and Vision Processor** with a 16-PE zero-gated SIMD array, bi-directional AXI DMA, and a streaming $3 \times 3$ Sobel filter.

📄 **[Full Project Report (PDF)](docs/FPGA_Project_Report.pdf)** | 🏗️ **[Architecture Deep Dive](docs/architecture.md)** | 🗺️ **[Register Maps](docs/register_map.md)** | 📊 **[Verification & Benchmarks](docs/verification_results.md)**

---

## Table of Contents
1. [Project Overview & Objectives](#project-overview--objectives)
2. [Key Technical Contributions](#key-technical-contributions)
3. [System Architecture & Workflow](#system-architecture--workflow)
4. [Real-World Applications & Project Importance](#real-world-applications--project-importance)
5. [Hardware & Software Requirements](#hardware--software-requirements)
6. [Repository Structure](#repository-structure)
7. [Setup & Execution Instructions](#setup--execution-instructions)
8. [Verification & Performance Results](#verification--performance-results)
9. [Screenshots & Visuals](#screenshots--visuals)
10. [Limitations & Future Improvements](#limitations--future-improvements)
11. [Authors, Acknowledgements & References](#authors-acknowledgements--references)

---

## Project Overview & Objectives

Matrix–vector products, 2D convolutions, and template matching all reduce to **multiply–accumulate (MAC)** dot products. In edge-AI workloads (ReLU activations, image backgrounds, silent speech frames, and sparse user embeddings), a large fraction of activations are zero. Multiplying by zero wastes dynamic switching energy without affecting the numerical result.

This project designs, implements, and verifies on physical silicon (**Avnet/Digilent ZedBoard**) a staged sparse accelerator:
1. **Stage 1a (50 MHz Baseline)**: 64-element INT8 $\times$ INT4 dot-product core with zero-operand gating, a 7-bit non-zero counter, and an AXI4-Lite slave interface (`0x43C00000`).
2. **Stage 1b (100 MHz Re-Engineered)**: Doubled fabric clock to 100 MHz while cutting LUTs by **45.9%** and flip-flops by **53.4%** using distributed dual-port LUTRAM and a 1-stage input pipeline.
3. **Stage 2 (`STVP-128` @ 100 MHz)**: Scaled 256× to **$128 \times 128$ (16,384 elements, INT8 $\times$ INT8)** with a **16-PE SIMD array**, **4-level pipelined adder tree**, **bi-directional AXI DMA (`MM2S` + `S2MM`)**, and a **streaming $3 \times 3$ Sobel engine** (`0x40000000`).

---

## Key Technical Contributions

- **Zero-Operand Gating & Activity Tracking**: Combinational zero-detection (`act_r == 0` in Stage 1; per-lane `a_j == 0` in Stage 2) holds multiplier inputs and accumulator updates, gating **46.4%–93.8%** of multiplications across real vision, audio, and recommendation workloads.
- **100 MHz Area/Timing Co-Optimization (Stage 1b)**: Replaced 768 individual flip-flops and a 17-level 64:1 `MUXF7`/`MUXF8` tree with a `64 × 12` distributed dual-port LUTRAM (`vec_mem`) and a 1-stage input pipeline (`DRAIN_DONE` FSM state), achieving **609 LUTs (1.14%)**, **657 FFs (0.62%)**, **0 DSPs**, and **0 BRAMs** at 100 MHz (`WNS = +0.349 ns`).
- **16-PE SIMD & Pipelined Reduction Tree (Stage 2)**: 16 parallel INT8 $\times$ INT8 PEs feeding a balanced 4-level binary adder tree (pipelined after Level 2) and 32-bit accumulator, closing timing at 100 MHz with **`WNS = +1.830 ns`** ($f_{\max} \approx 122\ \text{MHz}$) and **0 DSP48E1 slices**.
- **Single-Pass Streaming $3 \times 3$ Sobel Engine**: Two 128-byte on-chip line buffers ($L_0, L_1$) and a $3 \times 3$ shift-register window compute $|G_x| + |G_y|$ (saturated to 255) at one pixel per cycle over AXI4-Stream (`MM2S` $\rightarrow$ Sobel $\rightarrow$ `S2MM` DDR3 write-back).
- **Bottleneck & Bandwidth Analysis**: Identified and quantified memory-bandwidth starvation in Stage 2 (32-bit AXI4-Stream caps sustained throughput at **0.4 GOPS** vs. **3.2 GOPS** architectural peak) and DMA/firmware overhead in prototype runs.

---

## System Architecture & Workflow

![STVP-128 System & Micro-Architecture Block Diagram](docs/images/stvp128_block_diagram.png)

> Editable Dia source: [`docs/diagrams/stvp128_block_diagram.dia`](docs/diagrams/stvp128_block_diagram.dia)

```text
Stage 1a (50 MHz Baseline) ──[LUTRAM + 1-Stage Pipeline]──▶ Stage 1b (100 MHz, 609 LUTs)
                                                                       │
                                              [16-PE SIMD + AXI DMA + Sobel Line Buffers]
                                                                       ▼
                                                        Stage 2: STVP-128 (100 MHz, 5,683 LUTs)
```

- **Stage 1 Datapath**: ARM Cortex-A9 writes 64 packed `{W_i[3:0], A_i[7:0]}` words over `M_AXI_GP0` (AXI4-Lite) into `64 × 12` LUTRAM, pulses `START`, polls `DONE`, and reads the 32-bit `RESULT` and 7-bit `NONZERO_COUNT`.
- **Stage 2 (`STVP-128`) Datapath**:
  - `M_AXI_GP0` configures `STVP-128` (`0x40000000`) and `AXI DMA 7.1` (direct register mode).
  - `MM2S` streams DDR3 data via `AXI SmartConnect` (`S_AXI_HP0`) into either **Mode 0** (16-PE sparse dot product) or **Mode 1** ($3 \times 3$ Sobel filter).
  - `S2MM` writes Sobel edge-map words back to DDR3; `xlconcat_0` routes `DONE` and DMA interrupts to `IRQ_F2P`.

See [docs/architecture.md](docs/architecture.md) and [docs/register_map.md](docs/register_map.md) for complete block diagrams, equations, and register tables.

---

## Real-World Applications & Project Importance

### Why This Project Matters
Modern edge-AI devices (drones, smart cameras, wearables, and IoT voice nodes) run on tight power and silicon budgets. Across neural layers, spatial image filters, and acoustic template matchers, **46% to 94% of runtime activations are zero**. Standard processors and dense hardware accelerators still fetch, multiply, and switch transistors on those zeros.

`STVP-128` demonstrates on physical Zynq-7020 silicon how **hardware zero-operand gating** and **streaming DMA co-design** solve this:
- **Energy-Proportional Switching**: Combinational zero-gating freezes multiplier inputs and accumulator updates whenever an activation is zero, eliminating **46.4%–93.8%** of unnecessary multiplier activity.
- **Zero DSP48E1 Footprint**: All 16 parallel INT8 $\times$ INT8 multipliers and accumulators close timing at **100 MHz (`WNS = +1.830 ns`)** using just **10.68% of LUTs (5,683 / 53,200)** and **0 DSP48E1 slices**, leaving all **220 DSP slices** available for heavier downstream layers.
- **Unified Tensor + Vision SoC Engine**: A single compact IP core switches dynamically between **Mode 0** (16-PE sparse tensor dot products for AI/audio) and **Mode 1** (single-pass line-buffered 2D Sobel vision filtering) over bi-directional AXI4 DMA.

---

### Application 1 (Final Project — 2D Computer Vision): Real-Time 128×128 Sobel Edge Detection via Bi-Directional AXI4 DMA

- **What It Does**: Streams the classic 128 $\times$ 128 grayscale *Cameraman* frame (16,384 bytes) from DDR3 over `AXI DMA MM2S` into two on-chip 128-byte BRAM line buffers ($L_0, L_1$) and a $3 \times 3$ sliding window, computes $|G_x| + |G_y|$ (saturated to 255) at **one pixel per clock cycle**, packs 4 edge pixels per 32-bit word, and streams the filtered edge map back to DDR3 via `AXI DMA S2MM` with **zero CPU pixel-loop load**.
- **Silicon Outcome**: 100% functional match against the Python/ARM golden Sobel edge map over the full bi-directional DMA path.

| Input Frame (`128×128` Cameraman) | Golden Sobel Reference |
| :---: | :---: |
| ![Cameraman Input](docs/images/real_cameraman_128x128.png) | ![Cameraman Golden Sobel](docs/images/cameraman_sobel_golden.png) |

| Demo 2 GUI Dashboard (MM2S -> Sobel -> S2MM) | Demo 2 Silicon UART Output (PuTTY + XSCT) |
| :---: | :---: |
| ![Demo 2 Image Viewer](docs/images/demo2_gui_image.jpg) | ![Demo 2 Silicon Terminal](docs/images/demo2_silicon_terminal.jpg) |

- **Real-World Uses**:
  - **Autonomous Robotics & Drones**: Low-latency obstacle boundary extraction and lane/contour tracking before SLAM or path planning.
  - **Industrial Visual Inspection**: High-speed surface crack, PCB trace, and defect detection on factory conveyor lines.
  - **Smart Edge Cameras**: On-sensor feature extraction and bandwidth compression prior to wireless transmission.
  - **Medical Imaging Preprocessing**: Real-time anatomical boundary enhancement for portable ultrasound and X-ray scanners.

---

### Application 2 (Final Project — Edge Voice AI): Spoken Digit Keyword Recognition (`"7"`, FSDD) with Dynamic Silence Zero-Gating

- **What It Does**: Converts a real 8 kHz, 16-bit PCM speech recording of the spoken digit `"7"` (435 ms) from the **Free Spoken Digit Dataset (FSDD)** into a 128 $\times$ 128 quantised time–frequency spectrogram (16,384 cells) and streams it alongside the acoustic template through the **16-PE SIMD Mode 0 engine**. Silent frames and inactive frequency bands trigger per-lane hardware zero-gating automatically.
- **Silicon Outcome**: Correctly classified **`"Digit 7"`** (`16,699` hardware acoustic match score) while dynamically gating **7,601 / 16,384 (46.4%)** silent spectral cells.

| Input 128×128 Speech Spectrogram | Demo 3 Voice AI GUI & Zero-Gating Activity Map |
| :---: | :---: |
| ![Spoken Digit 7 Spectrogram](docs/images/spoken_digit_7_spectrogram_128x128.png) | ![Demo 3 Audio Viewer](docs/images/demo3_gui_audio.jpg) |

| Demo 3 Silicon UART Output (PuTTY + XSCT) |
| :---: |
| ![Demo 3 Silicon Terminal](docs/images/demo3_silicon_terminal.jpg) |

- **Real-World Uses**:
  - **Always-On Wake-Word & Keyword Spotting**: Ultra-low-power voice command detection (`"Yes"`, `"No"`, `"Stop"`, digits) in smart home hubs.
  - **Battery-Powered IoT & Wearables**: Extends battery life in smartwatches, hearables, and hearing aids by freezing multiplier switching during natural speech pauses.
  - **Hands-Free Automotive & Industrial Control**: Deterministic, offline voice command execution without cloud latency or privacy exposure.

---

### Core Hardware Benchmark (Demo 1) & Stage 1 Applications

- **Stage 2 Demo 1 (128×128 Sparse Tensor Dot Product)**: Verified 16,384 INT8 $\times$ INT8 elements on ZedBoard with **bit-exact match ($Y = 21$)**, **76.7% multipliers zero-gated (`12,561 / 16,384`)**, and hardware ID `0x53545650` (`"STVP"`).

| Demo 1 16-PE Architecture & Timing Dashboard | Demo 1 Silicon UART Output (PuTTY + XSCT) |
| :---: | :---: |
| ![Demo 1 Core Dashboard](docs/images/demo1_gui_dashboard.jpg) | ![Demo 1 Silicon Terminal](docs/images/demo1_silicon_terminal.jpg) |

- **Stage 1 (64-Element Core, 100 MHz)**: Verified four additional edge workloads in [`firmware/stage1_app/applications/`](firmware/stage1_app/applications/) with **100% bit-exact match** and **1.7×–1.8× end-to-end speed-up** over the ARM Cortex-A9 reference:

| Stage 1 Application | Workload (`N = 64`) | Multiplier Zero-Gating | End-to-End Speed-Up |
| :--- | :--- | :---: | :---: |
| 1. Handwritten Digit Recognition | $8 \times 8$ neural layer (10 classes, digit `"7"`) | **68.8%** | **1.7×** |
| 2. Image-Patch Edge Detection | $8 \times 8$ spatial filter (diagonal & flat patches) | **93.8%** | **1.8×** |
| 3. Audio Keyword Spectral Matcher | 64-band spectral frame (`"YES"`, `"NO"`, `"STOP"`) | **64.1%** | **1.7×** |
| 4. Recommendation Vector Search | 64-dim user–item embedding similarity (5 items) | **84.4%** | **1.7×** |

---

## Hardware & Software Requirements

| Component | Specification |
| :--- | :--- |
| **FPGA Board** | Avnet / Digilent ZedBoard — Xilinx Zynq-7020 SoC (`xc7z020clg484-1`) |
| **Processing System** | Dual-core ARM Cortex-A9 @ 667 MHz, DDR3, UART1 @ 115,200 baud |
| **Programmable Logic** | 53,200 LUTs, 106,400 FFs, 140 BRAM tiles, 220 DSP48E1 slices |
| **Hardware EDA** | AMD/Xilinx Vivado Design Suite 2023.2 |
| **Embedded Software** | Vitis Unified IDE 2023.2 (bare-metal C, GNU ARM toolchain, `Xil_In32`/`Xil_Out32`) |
| **Board Bring-Up** | Xilinx Software Command-line Tool (`xsct`) over JTAG, PuTTY serial terminal |
| **Host Reference & GUI** | Python 3, NumPy, Matplotlib, PySerial, SciPy, Pillow (`scripts/python/requirements.txt`) |

---

## Repository Structure

```text
stvp128-sparse-fpga-accelerator/
├── README.md
├── LICENSE
├── .gitignore
├── docs/
│   ├── FPGA_Project_Report.pdf        # Complete 30-page technical report
│   ├── architecture.md                # Stage 1 & Stage 2 micro-architecture details
│   ├── register_map.md                # AXI4-Lite register maps (0x43C00000 & 0x40000000)
│   ├── verification_results.md        # Resource, timing, power, and silicon tables
│   ├── diagrams/
│   │   └── stvp128_block_diagram.dia  # Editable Dia system & micro-architecture diagram
│   └── images/                        # Block diagram, Vivado, GUI & PuTTY captures
├── rtl/                               # SystemVerilog/Verilog RTL sources
│   ├── stage1_core/
│   └── stage2_stvp128/
├── vivado/                            # Vivado BD Tcl scripts & XDC constraints
│   ├── stage1/
│   └── stage2/
├── firmware/                          # Vitis bare-metal C applications
│   ├── stage1_app/
│   └── stage2_app/
└── scripts/
    ├── xsct/                          # JTAG programming & ELF launch scripts
    └── python/                        # Golden models, dashboards & requirements.txt
```

---

## Setup & Execution Instructions

1. **Vivado Hardware Build**:
   - Open Vivado 2023.2, target `xc7z020clg484-1` (ZedBoard preset).
   - Source the block design script for the stage you are building:
     - **Stage 1**: `source vivado/stage1/build_project.tcl` (50 MHz) or `source vivado/stage1/build_100mhz.tcl` (100 MHz with `Flow_AreaOptimized_high` and `Performance_ExplorePostRoutePhysOpt`).
     - **Stage 2 (`STVP-128`)**: `source vivado/stage2/create_project.tcl` (or `vivado/stage2/rebuild_impl.tcl`).
   - Generate Bitstream and Export Hardware (`.xsa`, including bitstream).
2. **Vitis Bare-Metal Firmware**:
   - Create a platform project from the exported `.xsa` in Vitis 2023.2.
   - Build the bare-metal C application (`firmware/stage1_app/main.c` or `firmware/stage2_app/main.c`) targeting `ps7_cortexa9_0`.
3. **JTAG Deployment & UART Observation**:
   - Set ZedBoard jumpers to **JTAG boot mode** and connect UART1 (115,200 baud, 8N1) in PuTTY.
   - Run the XSCT script to program the FPGA bitstream, execute `ps7_init`, download the `.elf`, and start Cortex-A9 core 0:
     ```powershell
     # Stage 1 (64-element core)
     xsct scripts/xsct/program_stage1_zedboard.tcl

     # Stage 2 (STVP-128): Demo 1 (Core), Demo 2 (Sobel Image), or Demo 3 (Voice AI)
     xsct scripts/xsct/run_core.tcl
     xsct scripts/xsct/run_image.tcl
     xsct scripts/xsct/run_audio.tcl
     ```
4. **Python Reference & Dashboards**:
   ```bash
   pip install -r scripts/python/requirements.txt
   ```

---

## Verification & Performance Results

### Implementation Summary (Zynq-7020 @ 50–100 MHz)

| Metric | Stage 1a (50 MHz) | Stage 1b (100 MHz) | Stage 2 STVP-128 (100 MHz) |
| :--- | :---: | :---: | :---: |
| **Slice LUTs** | 1,126 (2.12%) | **609 (1.14%)** | 5,683 (10.68%) |
| **Slice Flip-Flops** | 1,411 (1.33%) | **657 (0.62%)** | 6,613 (6.22%) |
| **BRAM Tiles / DSP48E1** | 0 / 0 | 0 / 0 | 2.5 / 0 |
| **WNS (Setup Slack)** | +5.480 ns | +0.349 ns | +1.830 ns |
| **Total On-Chip Power** | 1.675 W | 1.678 W | 1.710 W (PS7: 1.530 W) |

### Silicon Verification Highlights
- **Stage 1 (ZedBoard)**: Passed all 4 corner-case tests (mixed, 100% sparse, max positive `56,896`, alternating signs `1,920`) and 4 real-world applications with **100% bit-exact match**, **64.1%–93.8% multiplier gating**, and **1.7×–1.8× end-to-end speed-up** over the ARM Cortex-A9 reference.
- **Stage 2 (`STVP-128` on ZedBoard)**:
  - **Demo 1 ($128 \times 128$ Dot Product)**: Bit-exact match ($Y = 21$), **76.7%** multiplications gated (`12,561 / 16,384`), `REG_MAGIC_ID = 0x53545650`.
  - **Demo 2 ($128 \times 128$ Sobel DMA)**: Exact functional edge-map match on the *Cameraman* image via `MM2S` + `S2MM` DMA.
  - **Demo 3 (Voice Keyword `"7"` — FSDD)**: Correctly classified `"Digit 7"` (`16,699` HW score) with **46.4%** spectrogram silence gated (`7,601 / 16,384`).
  - *Note*: Prototype Stage 2 dot-product wall-clock times (13.3 ms / 6.25 ms) are dominated by DMA/firmware setup overhead; Demo 2 timer base and Demo 3 SW reference score (`-7,109` vs `16,699`) are flagged in [docs/verification_results.md](docs/verification_results.md) for reconciliation.

---

## Screenshots & Visuals

| Vivado Project Summary | Vivado Block Design |
| :---: | :---: |
| ![Vivado Project Summary](docs/images/vivado_project_summary.png) | ![Vivado Block Design](docs/images/vivado_block_design.png) |

| Timing Summary | Power Analysis |
| :---: | :---: |
| ![Timing Summary](docs/images/timing_summary.png) | ![Power Analysis](docs/images/power_analysis.png) |

| PuTTY Silicon Verification Dashboard |
| :---: |
| ![PuTTY Terminal Dashboard](docs/images/putty_terminal_dashboard.png) |

---

## Limitations & Future Improvements

1. **Widen AXI4-Stream Data Path**: Upgrade from 32-bit (`0.4 GOPS` bound) to 64-bit+ or pack 4 INT8 operands per word to feed all 16 PEs at `3.2 GOPS`.
2. **On-Chip Weight Buffering & Double-Buffered DMA**: Store weights in BRAM (halving stream traffic) and overlap DMA transfers with compute.
3. **Per-Phase Cycle Counters & Counter Audit**: Separate DMA setup, streaming, compute, and read-back cycles in hardware registers, and reconcile Demo 2/3 timer bases and reference arithmetic.
4. **Switching-Activity Power Analysis**: Run SAIF/VCD-annotated power analysis in Vivado to quantify dynamic power savings from zero-operand gating (invisible to vectorless estimation).
5. **2D Systolic Array & DSP48 Packing**: Extend to a 2D systolic architecture for multi-channel convolution/attention and pack two INT4 operations per DSP48E1 slice above 100 MHz.

---

## Authors, Acknowledgements & References

### Authors 
- **Harshit Oraon** (`123EC0027`)
- **Mridul S Kumar** (`123EC0006`)
- **Ashish Prajapati** (`123EC0011`)

### Acknowledgements
Carried out for the **FPGA Design Course** at the **Department of Electronics and Communication Engineering, Indian Institute of Information Technology, Design and Manufacturing (IIITDM), Kurnool** (November 2026).

### References
1. V. Sze et al., *"Efficient processing of deep neural networks: A tutorial and survey,"* Proc. IEEE, 2017.
2. Y.-H. Chen et al., *"Eyeriss: An energy-efficient reconfigurable accelerator for deep convolutional neural networks,"* IEEE JSSC, 2017.
3. AMD/Xilinx, *Zynq-7000 SoC Technical Reference Manual (UG585)*, *AXI DMA LogiCORE IP Product Guide (PG021)*, *7 Series CLB User Guide (UG474)*, *Vivado Design Analysis and Closure Techniques (UG906)*.
4. Z. Jackson et al., *Free Spoken Digit Dataset (FSDD)*, Zenodo, 2018.
