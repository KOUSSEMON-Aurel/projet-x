#!/usr/bin/env python3
"""Generates coordinate-gridded reference storyboard sheets (with 1280x720 pixel axes) for exact Godot staging."""
import os
import subprocess
from PIL import Image, ImageDraw

REF = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
OUT_DIR = "/tmp/avm_grid_sheets"
os.makedirs(OUT_DIR, exist_ok=True)

# 8 sheets covering the entire 14m02 film densely (~1 frame every 5s + all 36 QA timestamps!)
SHEETS = [
    ("grid_01_acts1_2.png", [2, 5, 9, 12, 16, 20, 24, 30, 37, 45, 52, 62, 68, 72, 76, 80]),
    ("grid_02_acts3_4.png", [84, 90, 96, 100, 104, 108, 112, 118, 124, 132, 140, 150, 156, 162, 168, 174]),
    ("grid_03_acts5_6a.png", [180, 184, 187, 192, 198, 204, 212, 220, 225, 232, 238, 244, 250, 256, 264, 272]),
    ("grid_04_acts6b_7.png", [280, 288, 295, 302, 310, 316, 322, 325, 330, 336, 340, 346, 352, 358, 365, 372]),
    ("grid_05_acts8_9a.png", [375, 382, 390, 396, 400, 408, 416, 425, 432, 438, 444, 450, 455, 462, 468, 474]),
    ("grid_06_acts9b_10.png", [480, 487, 494, 500, 506, 512, 520, 528, 536, 544, 550, 558, 566, 574, 582, 590]),
    ("grid_07_acts11_12.png", [596, 600, 608, 618, 628, 637, 648, 656, 662, 669, 675, 682, 687, 694, 700, 708]),
    ("grid_08_acts12b_15.png", [712, 718, 725, 732, 740, 750, 756, 762, 769, 775, 782, 787, 795, 804, 812, 828]),
]

cw, ch = 384, 216
for name, secs in SHEETS:
    canvas = Image.new("RGB", (cw * 4, ch * 4), (10, 10, 14))
    draw = ImageDraw.Draw(canvas)
    for idx, sec in enumerate(secs):
        raw = subprocess.check_output([
            "ffmpeg", "-v", "error", "-ss", str(sec), "-i", REF,
            "-frames:v", "1", "-vf", f"scale={cw}:{ch}",
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
        ])
        im = Image.frombytes("RGB", (cw, ch), raw)
        r, c = divmod(idx, 4)
        ox, oy = c * cw, r * ch
        canvas.paste(im, (ox, oy))
        # Subtle 320px/180px grid lines for instant pixel coordinate reading
        for gx in (320, 640, 960):
            x = ox + int(gx * cw / 1280)
            draw.line([(x, oy), (x, oy + ch)], fill=(60, 140, 180), width=1)
        for gy in (180, 360, 540):
            y = oy + int(gy * ch / 720)
            draw.line([(ox, y), (ox + cw, y)], fill=(60, 140, 180), width=1)
        draw.rectangle([ox + 2, oy + 2, ox + 108, oy + 18], fill=(0, 0, 0))
        draw.text((ox + 5, oy + 4), f"{sec//60:02d}:{sec%60:02d} ({sec}s)", fill=(255, 225, 120))
    out_p = os.path.join(OUT_DIR, name)
    canvas.save(out_p, optimize=True)
    print("Saved:", out_p, flush=True)
