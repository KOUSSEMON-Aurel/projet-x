#!/usr/bin/env python3
"""Analyse complète (1 FPS) de Animation_vs_Math.mp4 : masques orange, fond blanc, scènes clés."""
import subprocess
import numpy as np

REF = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
W, H = 640, 360

cmd = [
    "ffmpeg", "-v", "error", "-i", REF,
    "-vf", f"fps=1,scale={W}:{H}",
    "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
]
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE)
frame_bytes = W * H * 3

orange_frames = 0
other_color_frames = []
whiteout_secs = []
black_secs = []
hero_missing_secs = []

sec = 0
while True:
    raw = proc.stdout.read(frame_bytes)
    if len(raw) < frame_bytes:
        break
    img = np.frombuffer(raw, dtype=np.uint8).reshape((H, W, 3)).astype(np.int16)
    r, g, b = img[:, :, 0], img[:, :, 1], img[:, :, 2]
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    chroma = mx - mn

    # Orange mask: high R, R > G > B, strong chroma
    orange = (chroma > 45) & (r > 100) & (r > g + 18) & (g >= b) & (r > b + 45)
    other_col = (chroma > 55) & (~orange)

    oc = int(orange.sum())
    otc = int(other_col.sum())
    mean_luma = float(mx.mean())

    if oc > 15:
        orange_frames += 1
    else:
        hero_missing_secs.append(sec)
    if otc > 25:
        other_color_frames.append((sec, otc))
    if mean_luma > 160:
        whiteout_secs.append(sec)
    elif mean_luma < 3.0 and oc < 10:
        black_secs.append(sec)
    sec += 1

proc.wait()
print(f"Total seconds scanned: {sec}")
print(f"Hero (orange) visible in: {orange_frames}/{sec} seconds")
print(f"Other colored pixels (>25px) in {len(other_color_frames)} seconds:", other_color_frames[:30])
print(f"Whiteout seconds ({len(whiteout_secs)}):", whiteout_secs[:5], "...", whiteout_secs[-5:] if whiteout_secs else [])
print(f"Pure black seconds ({len(black_secs)}):", black_secs[:20])
print(f"Hero missing ranges (count={len(hero_missing_secs)}):", hero_missing_secs[:40], "...", hero_missing_secs[-20:])
