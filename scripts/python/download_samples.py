import os
import urllib.request

output_dir = r"E:\Vivado\Project\project_2\data_samples"
os.makedirs(output_dir, exist_ok=True)

# 1. Real Test Image (Classic Cameraman 256x256 / 512x512 standard benchmark)
img_url = "https://raw.githubusercontent.com/antimatter15/cameraman/master/cameraman.png"
img_dest = os.path.join(output_dir, "real_cameraman.png")

# 2. Real Audio (Spoken digit '7' WAV from Free Spoken Digit Dataset)
audio_url = "https://raw.githubusercontent.com/Jakobovski/free-spoken-digit-dataset/master/recordings/7_jackson_0.wav"
audio_dest = os.path.join(output_dir, "spoken_digit_7.wav")

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'}

print(f"Downloading real image from: {img_url}")
req = urllib.request.Request(img_url, headers=headers)
with urllib.request.urlopen(req) as resp, open(img_dest, 'wb') as f:
    f.write(resp.read())
print(f"Saved real image to: {img_dest} ({os.path.getsize(img_dest)} bytes)")

print(f"Downloading real audio from: {audio_url}")
req = urllib.request.Request(audio_url, headers=headers)
with urllib.request.urlopen(req) as resp, open(audio_dest, 'wb') as f:
    f.write(resp.read())
print(f"Saved real audio to: {audio_dest} ({os.path.getsize(audio_dest)} bytes)")
