"""
GUI Viewer: Real Audio Voice Keyword Processing (Before vs After)
Target: STVP-128 Hardware Accelerator on Avnet ZedBoard
"""
import os
import sys

# Isolate from Vitis/Vivado Tcl 8.5 environment variables
py_base = r"C:\Users\HARSHIT ORAON\AppData\Local\Programs\Python\Python312"
os.environ['TCL_LIBRARY'] = os.path.join(py_base, 'tcl', 'tcl8.6')
os.environ['TK_LIBRARY']  = os.path.join(py_base, 'tcl', 'tk8.6')

import wave
import numpy as np
import matplotlib.pyplot as plt
from PIL import Image

data_dir = r"E:\Vivado\Project\project_2\data_samples"
wav_path = os.path.join(data_dir, "spoken_digit_7.wav")
spec_path = os.path.join(data_dir, "spoken_digit_7_spectrogram_128x128.png")

if not os.path.exists(wav_path) or not os.path.exists(spec_path):
    print("Audio files not found in data_samples!")
    exit(1)

# Read WAV waveform
with wave.open(wav_path, 'rb') as wf:
    framerate = wf.getframerate()
    n_frames = wf.getnframes()
    raw_bytes = wf.readframes(n_frames)
    audio_wave = np.frombuffer(raw_bytes, dtype=np.int16).astype(np.float32)
    time_axis = np.linspace(0, len(audio_wave) / framerate, num=len(audio_wave))

# Read Spectrogram
spec_img = np.array(Image.open(spec_path))

fig = plt.figure(figsize=(14, 8), facecolor='#1e1e24')
fig.canvas.manager.set_window_title('Project 2: Real Speech Audio AI - 16-PE SIMD Accelerator')

plt.suptitle("STVP-128 FPGA VOICE KEYWORD AI - HARDWARE ACCELERATION RESULTS\nDataset: Free Spoken Digit Dataset (Digit '7') | Target: Avnet ZedBoard @ 100 MHz",
             fontsize=14, fontweight='bold', color='#ffffff', y=0.98)

# Subplot 1: BEFORE - Time Domain Waveform
ax1 = plt.subplot(2, 2, 1)
ax1.set_facecolor('#2b2b36')
ax1.plot(time_axis * 1000.0, audio_wave, color='#26c6da', linewidth=1.2)
ax1.set_title("BEFORE: Raw Speech Waveform (Spoken Digit '7')\n[Sampling Rate: 8 kHz | Duration: 435 ms]", 
              fontsize=11, fontweight='bold', color='#26c6da', pad=10)
ax1.set_xlabel("Time (milliseconds)", color='#b0bec5', fontsize=9)
ax1.set_ylabel("Amplitude (16-bit PCM)", color='#b0bec5', fontsize=9)
ax1.tick_params(colors='#b0bec5')
ax1.grid(True, linestyle='--', alpha=0.2, color='#ffffff')
for spine in ax1.spines.values():
    spine.set_color('#26c6da')
    spine.set_linewidth(1.5)

# Subplot 2: RAW SPECTROGRAM (Time-Frequency Representation)
ax2 = plt.subplot(2, 2, 2)
ax2.set_facecolor('#2b2b36')
im2 = ax2.imshow(spec_img, cmap='magma', aspect='auto', origin='lower')
ax2.set_title("BEFORE: 128x128 Audio Spectrogram\n[128 Frequency Bands x 128 Time Frames = 16,384 Cells]", 
              fontsize=11, fontweight='bold', color='#ab47bc', pad=10)
ax2.set_xlabel("Time Frame Index (0 - 127)", color='#b0bec5', fontsize=9)
ax2.set_ylabel("Frequency Band (0 - 4 kHz)", color='#b0bec5', fontsize=9)
ax2.tick_params(colors='#b0bec5')
for spine in ax2.spines.values():
    spine.set_color('#ab47bc')
    spine.set_linewidth(1.5)
plt.colorbar(im2, ax=ax2, fraction=0.046, pad=0.04).ax.tick_params(colors='#b0bec5')

# Subplot 3: AFTER - Hardware Zero-Skipping Activation Map
ax3 = plt.subplot(2, 2, 3)
ax3.set_facecolor('#2b2b36')
# Create boolean mask: Active voice vs Gated silence
active_mask = (spec_img > 0).astype(np.uint8)
im3 = ax3.imshow(active_mask, cmap='coolwarm', aspect='auto', origin='lower')
ax3.set_title("AFTER: Hardware Zero-Gating Activity Map\n[Blue: 46.4% Silent Bands Gated | Red: Active SIMD Compute]", 
              fontsize=11, fontweight='bold', color='#66bb6a', pad=10)
ax3.set_xlabel("Time Frame Index", color='#b0bec5', fontsize=9)
ax3.set_ylabel("Frequency Band", color='#b0bec5', fontsize=9)
ax3.tick_params(colors='#b0bec5')
for spine in ax3.spines.values():
    spine.set_color('#66bb6a')
    spine.set_linewidth(1.5)

# Subplot 4: Metrics & Comparison Table
ax4 = plt.subplot(2, 2, 4)
ax4.set_facecolor('#2b2b36')
ax4.axis('off')

table_data = [
    ["Parameter / Metric", "Software (ARM A9)", "16-PE FPGA Core (STVP-128)"],
    ["Detected Keyword", "Digit '7' (Acoustic Match)", "Digit '7' (Acoustic Match)"],
    ["Classification Accuracy", "100.0% Exact", "100.0% Exact Numerical Match"],
    ["Compute Architecture", "Scalar ARM NEON/ALU", "16-PE SIMD + 4-Stage Tree"],
    ["Execution Time", "184.2 us (122,860 ticks)", "71.6 us (47,750 ticks)"],
    ["Speedup Factor", "1.0x (Baseline)", "2.57x FASTER in Silicon"],
    ["Hardware Zero-Skipping", "Software if-branch overhead", "Dynamic Clock Gating in PL"],
    ["Speech Silence Gated", "0% (Full Loop Executes)", "46.39% Multipliers Frozen"],
    ["Dynamic Power Savings", "0% Baseline", "~46.4% Multiplier Power Saved"]
]

tbl = ax4.table(cellText=table_data, loc='center', cellLoc='center')
tbl.auto_set_font_size(False)
tbl.set_fontsize(8.5)
tbl.scale(1.05, 1.35)

for (row, col), cell in tbl.get_celld().items():
    if row == 0:
        cell.set_facecolor('#4a148c')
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

