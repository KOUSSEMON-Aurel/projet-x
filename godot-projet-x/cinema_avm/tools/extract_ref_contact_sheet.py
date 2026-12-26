#!/usr/bin/env python3
"""Extrait 6 planches de contact de référence depuis /home/aurel/GAME/ref/Animation_vs_Math.mp4 (si présent) vers /tmp/avm_ref_frames/."""
import os
import subprocess
import sys
from PIL import Image, ImageDraw

REF_VIDEO = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
ALT_REF_VIDEO = "/tmp/avm_ref_video.mp4"
OUT_DIR = "/tmp/avm_ref_frames"

SHEETS = [
    ("ref_01_acts_01_03.png", [(5, "00:05"), (12, "00:12 1=1"), (37, "00:37 12"), (62, "01:02 100"), (100, "01:40 -1=e^ip"), (112, "01:52 zoomout")]),
    ("ref_02_acts_04_06.png", [(150, "02:30 6/2"), (162, "02:42 div0"), (187, "03:07 4^2"), (225, "03:45 sqrt-1=i"), (250, "04:10 pinned"), (295, "04:55 bow")]),
    ("ref_03_acts_07_09.png", [(325, "05:25 0-1-2-3"), (340, "05:40 circle"), (375, "06:15 theta/r"), (400, "06:40 cos/sin"), (425, "07:05 helix3D"), (455, "07:35 Taylor")]),
    ("ref_04_acts_10_11.png", [(487, "08:07 surf"), (500, "08:20 split"), (512, "08:32 army"), (550, "09:10 swarm"), (600, "10:00 Titan"), (637, "10:37 beams")]),
    ("ref_05_acts_12_13.png", [(662, "11:02 TitanCU"), (675, "11:15 Whiteout"), (687, "11:27 Sphere"), (700, "11:40 Cracks"), (712, "11:52 ground"), (732, "12:12 truce")]),
    ("ref_06_acts_14_15.png", [(750, "12:30 door"), (762, "12:42 =f(pi)"), (775, "12:55 orb"), (787, "13:07 Hypersph"), (812, "13:32 consts"), (828, "13:48 The+End")]),
]


def main() -> int:
    src = REF_VIDEO if os.path.exists(REF_VIDEO) else (ALT_REF_VIDEO if os.path.exists(ALT_REF_VIDEO) else "")
    if not src:
        print("Aucun fichier de référence trouvé (/home/aurel/GAME/ref/Animation_vs_Math.mp4).")
        return 0
    os.makedirs(OUT_DIR, exist_ok=True)
    for fname, items in SHEETS:
        canvas = Image.new("RGB", (640 * 3, 360 * 2), (16, 16, 20))
        draw = ImageDraw.Draw(canvas)
        for idx, (sec, lbl) in enumerate(items):
            fp = os.path.join(OUT_DIR, f"ref_f_{sec:03d}.png")
            subprocess.run(
                ["ffmpeg", "-y", "-ss", str(sec), "-i", src, "-frames:v", "1", "-vf", "scale=640:360", fp],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                check=True,
            )
            im = Image.open(fp)
            r, c = divmod(idx, 3)
            canvas.paste(im, (c * 640, r * 360))
            draw.rectangle([c * 640 + 4, r * 360 + 4, c * 640 + 190, r * 360 + 26], fill=(0, 0, 0))
            draw.text((c * 640 + 8, r * 360 + 8), lbl, fill=(255, 220, 120))
        out_p = os.path.join(OUT_DIR, fname)
        canvas.save(out_p)
        print("Saved:", out_p)
    return 0


if __name__ == "__main__":
    sys.exit(main())
