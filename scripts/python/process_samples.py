import os
import wave
import numpy as np
from PIL import Image

data_dir = r"E:\Vivado\Project\project_2\data_samples"
img_path = os.path.join(data_dir, "real_cameraman.png")
wav_path = os.path.join(data_dir, "spoken_digit_7.wav")

# ==============================================================================
# 1. PROCESS REAL IMAGE: Cameraman -> 128x128 Grayscale + C Header
# ==============================================================================
print(">>> Processing Real Image: Cameraman...")
img = Image.open(img_path).convert('L')
img_128 = img.resize((128, 128), Image.Resampling.LANCZOS)
img_128_path = os.path.join(data_dir, "real_cameraman_128x128.png")
img_128.save(img_128_path)

img_array = np.array(img_128, dtype=np.uint8)

# Compute Software Sobel 2D Edge Reference
sobel_x = np.array([[-1, 0, 1], [-2, 0, 2], [-1, 0, 1]], dtype=np.float32)
sobel_y = np.array([[-1, -2, -1], [0, 0, 0], [1, 2, 1]], dtype=np.float32)

gx = np.zeros((128, 128), dtype=np.float32)
gy = np.zeros((128, 128), dtype=np.float32)
pad_img = np.pad(img_array.astype(np.float32), 1, mode='edge')

for r in range(128):
    for c in range(128):
        window = pad_img[r:r+3, c:c+3]
        gx[r, c] = np.sum(window * sobel_x)
        gy[r, c] = np.sum(window * sobel_y)

edge_mag = np.abs(gx) + np.abs(gy)
edge_mag_clipped = np.clip(edge_mag, 0, 255).astype(np.uint8)
# Zero out boundary like hardware line buffer
edge_mag_clipped[0, :] = 0
edge_mag_clipped[127, :] = 0
edge_mag_clipped[:, 0] = 0
edge_mag_clipped[:, 127] = 0

sobel_golden_path = os.path.join(data_dir, "cameraman_sobel_golden.png")
Image.fromarray(edge_mag_clipped).save(sobel_golden_path)

# Export real_image_128x128.h
header_img_path = os.path.join(data_dir, "real_image_128x128.h")
with open(header_img_path, "w") as f:
    f.write("/* Auto-generated Real 128x128 Grayscale Cameraman Image */\n")
    f.write("#ifndef REAL_IMAGE_128X128_H\n#define REAL_IMAGE_128X128_H\n\n")
    f.write("#include <stdint.h>\n\n")
    f.write("static const uint8_t real_cameraman_img[16384] = {\n")
    flat = img_array.flatten()
    for i in range(0, len(flat), 16):
        chunk = flat[i:i+16]
        f.write("    " + ", ".join(f"0x{b:02X}" for b in chunk) + ",\n")
    f.write("};\n\n#endif // REAL_IMAGE_128X128_H\n")

print(f" Saved resized image: {img_128_path}")
print(f" Saved golden sobel:  {sobel_golden_path}")
print(f" Generated C Header:  {header_img_path}")

# ==============================================================================
# 2. PROCESS REAL AUDIO: Spoken Digit '7' -> 128x128 Spectrogram + C Header
# ==============================================================================
print("\n>>> Processing Real Audio: Spoken Digit '7'...")
with wave.open(wav_path, 'rb') as wf:
    n_channels = wf.getnchannels()
    sampwidth = wf.getsampwidth()
    framerate = wf.getframerate()
    n_frames = wf.getnframes()
    raw_bytes = wf.readframes(n_frames)

if sampwidth == 2:
    audio_data = np.frombuffer(raw_bytes, dtype=np.int16).astype(np.float32)
else:
    audio_data = np.frombuffer(raw_bytes, dtype=np.uint8).astype(np.float32) - 128.0

if n_channels > 1:
    audio_data = audio_data[::n_channels]

# Normalize
audio_data /= (np.max(np.abs(audio_data)) + 1e-6)

# Generate a 128x128 Spectrogram using STFT
window_size = 256
hop_size = max(1, (len(audio_data) - window_size) // 128)
num_hops = 128

spectrogram = np.zeros((128, 128), dtype=np.float32)
hann = np.hanning(window_size)

for t in range(num_hops):
    start = t * hop_size
    end = start + window_size
    if end <= len(audio_data):
        frame = audio_data[start:end] * hann
        fft_mag = np.abs(np.fft.rfft(frame))[:128] # 128 frequency bins
        spectrogram[:, t] = fft_mag

# Log-scale power spectrogram (standard for voice AI / MFCC)
log_spec = np.log1p(spectrogram * 10.0)
log_spec /= (np.max(log_spec) + 1e-6)

# Convert to uint8 (0 to 255)
spec_uint8 = (log_spec * 255).astype(np.uint8)

# Natural silence thresholding (< 25 out of 255 is silence/background noise -> 0)
spec_uint8[spec_uint8 < 25] = 0

sparsity = np.sum(spec_uint8 == 0) / spec_uint8.size * 100.0

spec_img_path = os.path.join(data_dir, "spoken_digit_7_spectrogram_128x128.png")
Image.fromarray(spec_uint8).save(spec_img_path)

header_audio_path = os.path.join(data_dir, "real_audio_128x128.h")
with open(header_audio_path, "w") as f:
    f.write("/* Auto-generated Real 128x128 Audio Spectrogram (Spoken Digit '7') */\n")
    f.write("#ifndef REAL_AUDIO_128X128_H\n#define REAL_AUDIO_128X128_H\n\n")
    f.write("#include <stdint.h>\n\n")
    f.write(f"// Natural Speech Sparsity: {sparsity:.1f}% zeros\n")
    f.write("static const uint8_t real_speech_spectrogram[16384] = {\n")
    flat_audio = spec_uint8.flatten()
    for i in range(0, len(flat_audio), 16):
        chunk = flat_audio[i:i+16]
        f.write("    " + ", ".join(f"0x{b:02X}" for b in chunk) + ",\n")
    f.write("};\n\n#endif // REAL_AUDIO_128X128_H\n")

print(f" Sample Rate:         {framerate} Hz, Length: {len(audio_data)/framerate:.2f} s")
print(f" Spectrogram Matrix:  128 frequency bands x 128 time frames (16,384 elements)")
print(f" Measured Sparsity:   {sparsity:.2f}% of entries are ZERO (Silent frames)")
print(f" Saved Spectrogram:   {spec_img_path}")
print(f" Generated C Header:  {header_audio_path}")

