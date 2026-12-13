# System Architecture

This document details the hardware architecture and design evolution from the **Stage 1 (64-element)** sparse dot-product core to the **Stage 2 (128 × 128 STVP-128)** Sparse Tensor and Vision Processor on the **Xilinx Zynq-7020 SoC (`xc7z020clg484-1`)**.

---

## 1. Design Progression Overview

| Feature | Stage 1a (Baseline) | Stage 1b (Optimized) | Stage 2 (STVP-128) |
| :--- | :--- | :--- | :--- |
| **Input Size** | 64 elements ($8 \times 8$) | 64 elements ($8 \times 8$) | 16,384 elements ($128 \times 128$, 16 KB) |
| **Data Types** | INT8 activation $\times$ INT4 weight | INT8 activation $\times$ INT4 weight | INT8 activation $\times$ INT8 weight |
| **Compute Engine** | 1 MAC/cycle | 1 MAC/cycle (pipelined input) | 16-PE SIMD array + 4-level adder tree |
| **Accumulator Width** | 32-bit signed (18-bit min) | 32-bit signed (18-bit min) | 32-bit signed (30-bit min) |
| **Data Path** | AXI4-Lite register writes | AXI4-Lite register writes | Bi-directional AXI4 DMA (`MM2S` + `S2MM`) |
| **2D Vision Mode** | None | None | Streaming $3 \times 3$ Sobel with two 128B line buffers |
| **Zero Gating** | Scalar MAC (`Ai == 0`) | Scalar MAC (`act_r == 0`) | Per-lane gating on all 16 PEs |
| **Fabric Clock** | 50 MHz | 100 MHz | 100 MHz |
| **Peak Throughput ($2Pf_{\text{clk}}$)** | 0.1 GOPS | 0.2 GOPS | 3.2 GOPS (0.4 GOPS sustained on 32-bit stream) |

---

## 2. Stage 1: 64-Element ($8 \times 8$) Sparse Dot-Product Core

### 2.1 Stage 1a (50 MHz Baseline)
- **Storage**: 64 operand pairs stored in 768 individual flip-flops selected by a 64:1 multiplexer tree (~17 logic levels with `MUXF7`/`MUXF8`).
- **FSM**: 3 states (`IDLE` $\rightarrow$ `COMPUTE` $\rightarrow$ `DONE`), 64 cycles per dot product ($1.28\ \mu\text{s}$ at 50 MHz).
- **Timing Limit**: Raising the clock to 100 MHz on this unpipelined register-bank architecture failed timing (`WNS = -0.788 ns`, 40 failing endpoints).

### 2.2 Stage 1b (100 MHz Re-Engineered Core)
Two architectural changes enabled timing closure at 100 MHz while cutting resource usage roughly in half:

1. **Distributed Dual-Port LUTRAM (`64 × 12`)**:
   - Replaced the 768-bit flip-flop bank and 64:1 multiplexer tree with a single `(* ram_style = "distributed" *) reg [11:0] vec_mem [0:63];`.
   - Each 12-bit word packs `{W_i[3:0], A_i[7:0]}`. One port is written synchronously by the AXI4-Lite slave; the other port is read asynchronously by the accelerator using the 6-bit `vector_index`.
   - Maps onto 48 SLICEM LUTs as distributed RAM, eliminating `MUXF7`/`MUXF8` wide multiplexers.

2. **Single-Stage Input Pipeline (`act_r`, `wt_r`, `pipe_valid`)**:
   - Registers the LUTRAM outputs before the signed $8 \times 4$ multiplier and 32-bit accumulator.
   - Adds one drain state (`DRAIN_DONE`) to the FSM (`IDLE` $\rightarrow$ `COMPUTE` $\rightarrow$ `DRAIN_DONE` $\rightarrow$ `DONE`), giving 65 cycles ($0.65\ \mu\text{s}$ at 100 MHz).
   - **Zero-Operand Gating**: Conditional update (`if (pipe_valid && act_r != 8'd0)`) holds the multiplier inputs, accumulator register, and 7-bit non-zero counter $C_{\text{nz}}$ whenever $A_i = 0$.

3. **Vivado Implementation Directives**:
   - Synthesis: `Flow_AreaOptimized_high`
   - Implementation: `Performance_ExplorePostRoutePhysOpt`

---

## 3. Stage 2: STVP-128 ($128 \times 128$ Sparse Tensor and Vision Processor)

![STVP-128 System & Micro-Architecture Block Diagram](images/stvp128_block_diagram.png)

> Editable Dia source: [`diagrams/stvp128_block_diagram.dia`](diagrams/stvp128_block_diagram.dia)

### 3.1 Zynq-7020 System Integration
The ARM Cortex-A9 Processing System (PS7) connects to the Programmable Logic (PL) over three AXI paths:
- **Control Path (`M_AXI_GP0`)**: 32-bit AXI4-Lite master driving STVP-128 control/status registers (`0x40000000`) and AXI DMA 7.1 register interface.
- **DMA Streaming Path (`AXI DMA 7.1` in direct register mode)**:
  - `MM2S` reads operands or image pixels from DDR3 and streams them into STVP-128 via AXI4-Stream.
  - `S2MM` receives filtered Sobel output words from STVP-128 and writes them back to DDR3.
- **High-Performance Memory Port (`S_AXI_HP0`)**: `AXI SmartConnect` (`axi_smc_hp0`) arbitrates the `MM2S` and `S2MM` masters onto `S_AXI_HP0` at 100 MHz.
- **Interrupts**: `xlconcat_0` combines STVP-128 `DONE` and DMA interrupts into `IRQ_F2P`.

### 3.2 Mode 0: 16-PE SIMD Array & Pipelined Reduction Tree
- **SIMD Array**: 16 parallel processing elements ($\text{PE}_0 \dots \text{PE}_{15}$), each performing INT8 $\times$ INT8 signed multiplication with independent zero-gating ($a_j = 0 \implies$ multiplier inputs held, `REG_ZEROSKIP` incremented; else `REG_NONZERO` incremented).
- **4-Level Pipelined Adder Tree**:
  - Level 1: 8 adders (16-bit $\rightarrow$ 17-bit)
  - Level 2: 4 adders (17-bit $\rightarrow$ 18-bit) + **pipeline registers**
  - Levels 3 & 4: $2 + 1$ adders (18-bit $\rightarrow$ 20-bit)
  - Accumulator: 32-bit signed running sum $Y$
- **Latency & Throughput**: $\lceil 16,384 / 16 \rceil = 1,024$ compute cycles + pipeline fill (~$10.3\ \mu\text{s}$ at 100 MHz). Peak architectural throughput is $2 \times 16 \times 100\ \text{MHz} = 3.2\ \text{GOPS}$. Because the configured AXI4-Stream is 32 bits (4 bytes/cycle) and each MAC consumes 2 bytes ($a_j, w_j$), sustained stream-limited throughput is $\min(16, 4/2) = 2\ \text{MAC/cycle} = 0.4\ \text{GOPS}$.

### 3.3 Mode 1: Streaming $3 \times 3$ Sobel Convolution
- **Line Buffers**: Two 128-byte on-chip line buffers ($L_0, L_1$) delay the raster-ordered pixel stream by one and two image rows.
- **Sliding Window**: A $3 \times 3$ shift-register window $w_{rc}$ presents all 9 neighborhood pixels every clock cycle without re-reading DDR3.
- **Gradient & Saturation**:
  $$G_x = (w_{02} - w_{00}) + 2(w_{12} - w_{10}) + (w_{22} - w_{20})$$
  $$G_y = (w_{20} - w_{00}) + 2(w_{21} - w_{01}) + (w_{22} - w_{02})$$
  $$|G| \approx \min(|G_x| + |G_y|, 255)$$
- **Write-Back**: Output magnitudes are packed into 32-bit AXI4-Stream words and written to DDR3 via `S2MM` without CPU intervention.
