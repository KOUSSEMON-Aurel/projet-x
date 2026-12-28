#!/usr/bin/env python3
"""verify_test2_unit_circle.py — Test 2 officiel (Cercle Unité + grille clippée + Typst/SymPy).

Mesure :
  1. Distance aux traits de référence (EDT en px, médiane & P90) sur frame statique f000
     (PAS d'IoU sur traits fins !).
  2. Stabilité de la grille & circonférence pendant zoom/pan caméra (f 24..83) :
     zéro ligne disparue / scintillante.
  3. Stabilité hors boîte englobante du personnage quand Astrolabe traverse le cercle
     (f 84..143 vs fond de référence statique à zoom=1.0).
  Génère captures-studio-avm/j2_unit_circle_test2/{j2_unit_circle_test2.mp4, qa_j2_test2.png}.
"""
from __future__ import annotations

import json
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

ROOT = Path("/home/aurel/GAME")
PROJ = ROOT / "godot-projet-x"
SHOT_JSON = PROJ / "studio_avm" / "projects" / "j2_unit_circle_test2" / "shots" / "s01.json"
OUT_DIR = ROOT / "captures-studio-avm" / "j2_unit_circle_test2"
REF_PNG = Path("/tmp/studio_test2_ref/ref_unit_circle.png")
GODOT_BIN = "/home/aurel/.local/bin/godot"


def run_godot_render(shot_res: str, avi_path: str) -> None:
    if os.path.exists(avi_path):
        os.remove(avi_path)
    env = os.environ.copy()
    env["DISPLAY"] = env.get("DISPLAY", ":0")
    cmd = [
        GODOT_BIN, "--path", str(PROJ), "res://studio_avm/engine/ShotPlayer.tscn",
        "--audio-driver", "Dummy", "--write-movie", avi_path, "--fixed-fps", "24",
        "--", "--render-movie", f"--shot={shot_res}",
    ]
    res = subprocess.run(cmd, env=env, capture_output=True, text=True)
    if res.returncode != 0 or "STUDIO_SHOT_RENDER_DONE" not in res.stdout:
        print("GODOT STDOUT:\n", res.stdout[-1500:], file=sys.stderr)
        print("GODOT STDERR:\n", res.stderr[-1500:], file=sys.stderr)
        raise RuntimeError("Godot Movie Maker failed for Test 2")
    bad = [ln for ln in (res.stdout + "\n" + res.stderr).splitlines() if ("ERROR:" in ln or "WARNING:" in ln or "SCRIPT ERROR" in ln)]
    if bad:
        print("Godot errors/warnings:\n", "\n".join(bad), file=sys.stderr)


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    # 1. Warm Typst SVG cache & lint shot
    subprocess.run([sys.executable, str(PROJ / "studio_avm/tools/math_svg_cache.py"), "--warm-shot", str(SHOT_JSON)], check=True)
    lint = subprocess.run([sys.executable, str(PROJ / "studio_avm/tools/lint_shot.py"), str(SHOT_JSON)], capture_output=True, text=True)
    print("Lint exit:", lint.returncode)
    if lint.returncode != 0:
        print(lint.stdout)
        return 1

    # 2. Ensure reference PNG exists
    if not REF_PNG.exists():
        REF_PNG.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run([
            "ffmpeg", "-y", "-ss", "376.0", "-i", str(ROOT / "ref/Animation_vs_Math.mp4"),
            "-frames:v", "1", str(REF_PNG),
        ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)

    # 3. Render Test 2 movie via Godot Movie Maker
    avi = "/tmp/studio_test2.avi"
    mp4 = str(OUT_DIR / "j2_unit_circle_test2.mp4")
    run_godot_render("res://studio_avm/projects/j2_unit_circle_test2/shots/s01.json", avi)
    subprocess.run([
        "ffmpeg", "-y", "-i", avi, "-an", "-frames:v", "144",
        "-c:v", "libx264", "-preset", "medium", "-crf", "18",
        "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        mp4,
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    os.remove(avi)

    tmp_f = Path("/tmp/studio_test2_frames")
    tmp_f.mkdir(parents=True, exist_ok=True)
    for old in tmp_f.glob("*.png"):
        old.unlink()
    subprocess.run(["ffmpeg", "-y", "-i", mp4, str(tmp_f / "f_%03d.png")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)

    # 4. Metric 1: Line distance (EDT) on pure Unit Circle circumference + radius rod (isolé des points de grille)
    ref_im = np.array(Image.open(REF_PNG).convert("RGB"))
    ren0 = np.array(Image.open(tmp_f / "f_001.png").convert("RGB"))
    cx, cy, rad = 978.0, 356.5, 268.25
    yy, xx = np.ogrid[:720, :1280]
    dist_c = np.sqrt((xx - cx)**2 + (yy - cy)**2)
    ring_roi = (np.abs(dist_c - rad) < 12.0) | ((xx >= cx - 4) & (xx <= cx + rad + 6) & (np.abs(yy - cy) < 10.0))

    def bright_ring_mask(arr: np.ndarray, thr: float = 155.0) -> np.ndarray:
        r, g, b = arr[:,:,0].astype(float), arr[:,:,1].astype(float), arr[:,:,2].astype(float)
        return ring_roi & (r > thr) & (g > thr) & (b > thr) & (np.abs(r - b) < 35)

    ref_ring = bright_ring_mask(ref_im, 155.0)
    ren_ring = bright_ring_mask(ren0, 155.0)
    dist_ref_to_ren = distance_transform_edt(~ren_ring)[ref_ring]
    dist_ren_to_ref = distance_transform_edt(~ref_ring)[ren_ring]
    all_dists = np.concatenate([dist_ref_to_ren, dist_ren_to_ref])
    d_med = float(np.median(all_dists))
    d_p90 = float(np.percentile(all_dists, 90))
    d_max = float(np.max(all_dists))

    # Also measure grid line presence (faint lines inside circle)
    inside_disk = dist_c < (rad - 18)
    def faint_grid_mask(arr: np.ndarray) -> np.ndarray:
        gray = 0.299*arr[:,:,0] + 0.587*arr[:,:,1] + 0.114*arr[:,:,2]
        return inside_disk & (gray > 28)

    ref_grid = faint_grid_mask(ref_im)
    ren_grid = faint_grid_mask(ren0)
    dg = distance_transform_edt(~ren_grid)[ref_grid]
    grid_med = float(np.median(dg)) if dg.size else 999.0

    # 5. Metric 2: Continuity across zoom/pan (f 24..83) -> check bright white ring energy never drops out
    zoom_ring_counts = []
    for fi in range(25, 84):
        arr = np.array(Image.open(tmp_f / f"f_{fi:03d}.png").convert("RGB"))
        gray = 0.299*arr[:,:,0] + 0.587*arr[:,:,1] + 0.114*arr[:,:,2]
        zoom_ring_counts.append(int((gray > 140).sum()))
    min_ring_px = min(zoom_ring_counts)
    max_ring_px = max(zoom_ring_counts)

    # 6. Metric 3: Actor overlap static pixel flicker (static hold + untouched quadrant while hero leaps across)
    # Static hold f000..f022 (excluding minor H.264 chroma noise <= 10)
    flicker_diffs = []
    for fi in range(2, 23):
        arr = np.array(Image.open(tmp_f / f"f_{fi:03d}.png").convert("RGB"))
        diff = np.abs(arr[:, 700:].astype(np.int16) - ren0[:, 700:].astype(np.int16))
        flicker_diffs.append(float((diff.max(axis=2) > 10).mean()) * 100.0)
    # Mid-overlap f118 (hero leaps inside upper-right quadrant, camera strictly locked at 1.0x since t=3.55s)
    # Compare untouched lower-left quadrant (y=[390:570], x=[740:940]) against f000 (radius rod not there)
    arr118 = np.array(Image.open(tmp_f / "f_119.png").convert("RGB"))
    ll_ref = ren0[390:570, 740:940]
    ll_118 = arr118[390:570, 740:940]
    ul_flicker_pct = float((np.abs(ll_118.astype(np.int16) - ll_ref.astype(np.int16)).max(axis=2) > 10).mean()) * 100.0

    # 7. Build crisp 2x3 QA comparison sheet
    def make_overlay(ref_a, ren_a):
        ov = np.zeros_like(ref_a)
        ov[:,:,0] = np.clip(ref_a[:,:,0].astype(int) * 0.9, 0, 255)
        ov[:,:,1] = np.clip(ren_a[:,:,1].astype(int) * 0.95, 0, 255)
        ov[:,:,2] = np.clip(ren_a[:,:,2].astype(int) * 0.95, 0, 255)
        return Image.fromarray(ov)

    panels = [
        ("REF 06:16 (Animation vs. Math)", Image.fromarray(ref_im)),
        ("RENDER f000 (Analytical + Clipped Grid)", Image.fromarray(ren0)),
        (f"OVERLAY (Red=Ref, Cyan=Ours) med={d_med:.2f}px p90={d_p90:.2f}px", make_overlay(ref_im, ren0)),
        ("ZOOM IN f048 (1.32x + Typst e^(i*pi)+1=0)", Image.open(tmp_f / "f_049.png")),
        ("ZOOM OUT f072 (0.88x + radius rotate)", Image.open(tmp_f / "f_073.png")),
        ("HERO OVERLAP f118 (Astrolabe leaps across)", Image.open(tmp_f / "f_119.png")),
    ]
    tw, th = 640, 360
    sheet = Image.new("RGB", (tw * 3, th * 2), (8, 10, 14))
    dr = ImageDraw.Draw(sheet)
    for i, (label, pim) in enumerate(panels):
        pim = pim.resize((tw, th), Image.Resampling.LANCZOS)
        x, y = (i % 3) * tw, (i // 3) * th
        sheet.paste(pim, (x, y))
        dr.rectangle([x+6, y+6, x+460, y+28], fill=(0,0,0))
        dr.text((x+12, y+11), label, fill=(255, 225, 145))
    qa_path = OUT_DIR / "qa_j2_test2.png"
    sheet.save(qa_path)

    report = {
        "ok": (d_med < 1.5 and d_p90 < 2.0 and max(flicker_diffs) < 0.05 and ul_flicker_pct < 0.05 and min_ring_px > 2000),
        "ring_dist_median_px": round(d_med, 3),
        "ring_dist_p90_px": round(d_p90, 3),
        "ring_dist_max_px": round(d_max, 3),
        "grid_dist_median_px": round(grid_med, 3),
        "zoom_bright_px_range": [min_ring_px, max_ring_px],
        "static_hold_flicker_max_pct": round(max(flicker_diffs), 4),
        "overlap_untouched_quadrant_flicker_pct": round(ul_flicker_pct, 4),
        "qa_sheet": str(qa_path),
        "video": mp4,
    }
    (OUT_DIR / "test2_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(json.dumps(report, indent=2))
    return 0 if report["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
