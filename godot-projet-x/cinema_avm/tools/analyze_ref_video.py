#!/usr/bin/env python3
"""Analyse technique rapide de /home/aurel/GAME/ref/Animation_vs_Math.mp4."""
import json
import subprocess
import sys

for mod in ["cv2", "numpy", "scipy", "PIL", "skimage", "torch", "mediapipe"]:
    try:
        m = __import__(mod)
        print(f"MOD OK: {mod} ({getattr(m, '__version__', '?')})")
    except Exception as e:
        print(f"MOD NO: {mod}")

REF = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
res = subprocess.run(
    ["ffprobe", "-v", "quiet", "-print_format", "json", "-show_format", "-show_streams", REF],
    capture_output=True, text=True
)
if res.returncode == 0:
    info = json.loads(res.stdout)
    print("FORMAT:", info["format"].get("duration"), "sec,", info["format"].get("size"), "bytes")
    for s in info["streams"]:
        print("STREAM:", s.get("codec_type"), s.get("codec_name"), s.get("width"), "x", s.get("height"),
              "fps=", s.get("r_frame_rate"), "avg_fps=", s.get("avg_frame_rate"), "nb_frames=", s.get("nb_frames"))
else:
    print("ffprobe failed:", res.stderr)
