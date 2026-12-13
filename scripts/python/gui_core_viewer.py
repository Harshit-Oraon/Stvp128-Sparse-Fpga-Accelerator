"""
GUI Viewer: STVP-128 Core Architecture & Silicon Verification
Target: Avnet ZedBoard (XC7Z020CLG484-1 @ 100 MHz)
"""
import os
import sys

# Isolate from Vitis/Vivado Tcl 8.5 environment variables
py_base = r"C:\Users\HARSHIT ORAON\AppData\Local\Programs\Python\Python312"
os.environ['TCL_LIBRARY'] = os.path.join(py_base, 'tcl', 'tcl8.6')
os.environ['TK_LIBRARY']  = os.path.join(py_base, 'tcl', 'tk8.6')

import matplotlib.pyplot as plt
import numpy as np

fig = plt.figure(figsize=(14, 8), facecolor='#1e1e24')
fig.canvas.manager.set_window_title('Project 2: STVP-128 Hardware Core Architecture & Silicon Dashboard')

plt.suptitle("STVP-128: 16-PE PARALLEL SIMD CORE ARCHITECTURE & SILICON DASHBOARD\nTarget: Avnet ZedBoard (Zynq-7020 SoC) | Timing Closure: WNS = +1.830 ns @ 100 MHz",
             fontsize=13, fontweight='bold', color='#ffffff', y=0.98)

# Subplot 1: 16-PE Parallel SIMD & Adder Tree Architecture
ax1 = plt.subplot(2, 2, 1)
ax1.set_facecolor('#2b2b36')
ax1.axis('off')
ax1.set_title("16-PE SIMD Array & 4-Level Adder Reduction Tree", fontsize=11, fontweight='bold', color='#64b5f6', pad=10)

# Draw conceptual block diagram
pe_colors = ['#00e676' if i % 2 == 0 else '#00b0ff' for i in range(16)]
for i in range(16):
    y = 0.90 - i * 0.05
    ax1.add_patch(plt.Rectangle((0.05, y), 0.16, 0.038, facecolor=pe_colors[i], edgecolor='#ffffff', alpha=0.9))
    ax1.text(0.13, y + 0.019, f"PE_{i}", color='#000000', fontsize=7, fontweight='bold', ha='center', va='center')

# Level 1 Adders (8 adders)
for j in range(8):
    y = 0.875 - j * 0.10
    ax1.add_patch(plt.Rectangle((0.30, y), 0.14, 0.055, facecolor='#ab47bc', edgecolor='#ffffff'))
    ax1.text(0.37, y + 0.027, f"L1_Add{j}", color='#ffffff', fontsize=7, fontweight='bold', ha='center', va='center')
    ax1.annotate("", xy=(0.30, y + 0.027), xytext=(0.21, y + 0.04), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=0.8))
    ax1.annotate("", xy=(0.30, y + 0.027), xytext=(0.21, y + 0.01), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=0.8))

# Level 2 Adders (4 adders + Pipeline Regs)
for k in range(4):
    y = 0.825 - k * 0.20
    ax1.add_patch(plt.Rectangle((0.52, y), 0.14, 0.075, facecolor='#f57c00', edgecolor='#ffffff'))
    ax1.text(0.59, y + 0.037, f"L2_Reg{k}", color='#ffffff', fontsize=7, fontweight='bold', ha='center', va='center')
    ax1.annotate("", xy=(0.52, y + 0.037), xytext=(0.44, y + 0.06), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=0.8))
    ax1.annotate("", xy=(0.52, y + 0.037), xytext=(0.44, y + 0.01), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=0.8))

# Level 3 & 4 (Final Reduction & Accumulator)
ax1.add_patch(plt.Rectangle((0.73, 0.52), 0.12, 0.10, facecolor='#d32f2f', edgecolor='#ffffff'))
ax1.text(0.79, 0.57, "L3/L4 Add\n+ Accum", color='#ffffff', fontsize=7, fontweight='bold', ha='center', va='center')
ax1.annotate("", xy=(0.73, 0.57), xytext=(0.66, 0.72), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=1))
ax1.annotate("", xy=(0.73, 0.57), xytext=(0.66, 0.42), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=1))

ax1.add_patch(plt.Rectangle((0.89, 0.52), 0.10, 0.10, facecolor='#388e3c', edgecolor='#ffffff'))
ax1.text(0.94, 0.57, "32-bit\nResult", color='#ffffff', fontsize=7, fontweight='bold', ha='center', va='center')
ax1.annotate("", xy=(0.89, 0.57), xytext=(0.85, 0.57), arrowprops=dict(arrowstyle="->", color='#b0bec5', lw=1.2))

# Subplot 2: Timing Closure at 100 MHz
ax2 = plt.subplot(2, 2, 2)
ax2.set_facecolor('#2b2b36')
timing_metrics = ['WNS (Setup)', 'WHS (Hold)', 'WPWS (Pulse)']
slacks = [1.830, 0.029, 3.750]
colors = ['#66bb6a', '#42a5f5', '#ffa726']
bars = ax2.barh(timing_metrics, slacks, color=colors, edgecolor='#ffffff', height=0.45)
ax2.set_title("Timing Slack Margins @ 100 MHz (0 Failing Endpoints)", fontsize=11, fontweight='bold', color='#66bb6a', pad=10)
ax2.set_xlabel("Slack (nanoseconds) - Positive Value = Timing Met", color='#b0bec5', fontsize=9)
ax2.tick_params(colors='#b0bec5')
for bar in bars:
    w = bar.get_width()
    ax2.text(w + 0.1, bar.get_y() + bar.get_height()/2, f"+{w:.3f} ns (MET)", color='#ffffff', fontweight='bold', va='center', fontsize=9)
ax2.set_xlim(0, 5.0)
ax2.grid(True, linestyle='--', alpha=0.2, color='#ffffff')
for spine in ax2.spines.values():
    spine.set_color('#66bb6a')

# Subplot 3: FPGA Resource Utilization
ax3 = plt.subplot(2, 2, 3)
ax3.set_facecolor('#2b2b36')
resources = ['Slice LUTs\n(5,683 / 53.2k)', 'Slice FFs\n(6,613 / 106.4k)', 'Block RAM\n(1.5 / 140 Tiles)', 'DSP48\n(0 / 220)']
util_pct = [10.68, 6.22, 1.07, 0.0]
bar_colors = ['#ab47bc', '#26c6da', '#ffca28', '#78909c']
b3 = ax3.bar(resources, util_pct, color=bar_colors, edgecolor='#ffffff', width=0.5)
ax3.set_title("FPGA Resource Utilization (Xilinx XC7Z020 Silicon)", fontsize=11, fontweight='bold', color='#26c6da', pad=10)
ax3.set_ylabel("Utilization Percentage (%)", color='#b0bec5', fontsize=9)
ax3.set_ylim(0, 20)
ax3.tick_params(colors='#b0bec5')
ax3.grid(True, linestyle='--', alpha=0.2, axis='y', color='#ffffff')
for bar in b3:
    h = bar.get_height()
    ax3.text(bar.get_x() + bar.get_width()/2, h + 0.5, f"{h:.2f}%", color='#ffffff', fontweight='bold', ha='center', fontsize=9)
for spine in ax3.spines.values():
    spine.set_color('#26c6da')

# Subplot 4: Project 1 vs Project 2 Comprehensive Evolution Table
ax4 = plt.subplot(2, 2, 4)
ax4.set_facecolor('#2b2b36')
ax4.axis('off')

comp_data = [
    ["Architectural Metric", "Project 1 (Baseline)", "Project 2 (Upgraded STVP-128)"],
    ["Processing Dimension", "8x8 Elements (64 values)", "128x128 Elements (16,384 values)"],
    ["Parallel Multiply Units", "4 Processing Elements", "16 Parallel SIMD Multipliers"],
    ["Adder Reduction Tree", "2-Level Combinational", "4-Level Pipelined Binary Tree"],
    ["Memory Interconnect", "AXI-Lite Slave Registers", "Bi-Directional AXI4 DMA (HP0)"],
    ["2D Spatial Vision Filter", "None (1D Dot-Product)", "Dual Line Buffers + 3x3 Sobel"],
    ["Zero-Skipping Engine", "Multiplier Clock Freeze", "Dynamic Activation Zero-Gating"],
    ["Peak Compute Power", "0.40 GOPS @ 100 MHz", "3.20 GOPS (8.0x Higher!)"],
    ["Timing Closure (WNS)", "+0.349 ns (Setup Met)", "+1.830 ns (Extremely Robust)"]
]

tbl = ax4.table(cellText=comp_data, loc='center', cellLoc='center')
tbl.auto_set_font_size(False)
tbl.set_fontsize(8.5)
tbl.scale(1.05, 1.35)

for (row, col), cell in tbl.get_celld().items():
    if row == 0:
        cell.set_facecolor('#00695c')
        cell.set_text_props(color='#ffffff', fontweight='bold')
    else:
        cell.set_facecolor('#1c2833' if row % 2 == 0 else '#273746')
        if col == 2:
            cell.set_text_props(color='#81c784', fontweight='bold')
        else:
            cell.set_text_props(color='#e0e0e0')
    cell.set_edgecolor('#546e7a')

plt.tight_layout(rect=[0, 0.02, 1, 0.94])
plt.show()

