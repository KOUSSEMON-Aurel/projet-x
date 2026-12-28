#!/usr/bin/env python3
"""render_episode.py — Pipeline d'assemblage incrémental par plan (Texte -> JSON -> MP4).

Usage :
  render_episode.py <episode_dir> [--shot s02] [--force] [--qa-only]
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path("/home/aurel/GAME")
PROJ = ROOT / "godot-projet-x"
GODOT_BIN = "/home/aurel/.local/bin/godot"
TOOLS_DIR = Path(__file__).resolve().parent


def _file_hash(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()[:16]


def _make_contact_sheet(mp4_path: Path, qa_png: Path, title: str, total_frames: int, fps: float) -> None:
    tmp = Path(f"/tmp/studio_qa_{qa_png.stem}")
    tmp.mkdir(parents=True, exist_ok=True)
    for old in tmp.glob("*.png"):
        old.unlink()
    subprocess.run(["ffmpeg", "-y", "-i", str(mp4_path), str(tmp / "f_%04d.png")],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    cols, rows = 4, 3
    count = cols * rows
    picks = [min(total_frames - 1, int(round(i * (total_frames - 1) / max(1, count - 1)))) for i in range(count)]
    tw, th = 480, 270
    sheet = Image.new("RGB", (tw * cols, th * rows), (8, 10, 14))
    dr = ImageDraw.Draw(sheet)
    for i, fi in enumerate(picks):
        fp = tmp / f"f_{fi + 1:04d}.png"
        if not fp.exists():
            continue
        im = Image.open(fp).resize((tw, th), Image.Resampling.LANCZOS)
        x, y = (i % cols) * tw, (i // cols) * th
        sheet.paste(im, (x, y))
        dr.rectangle([x + 6, y + 6, x + 210, y + 26], fill=(0, 0, 0))
        dr.text((x + 10, y + 10), f"{title} | f{fi:03d} ({fi / fps:.2f}s)", fill=(255, 222, 140))
    sheet.save(qa_png)
    for old in tmp.glob("*.png"):
        old.unlink()
    tmp.rmdir()


def _render_single_shot(shot_abs: Path, out_mp4: Path, qa_png: Path) -> None:
    shot_data = json.loads(shot_abs.read_text(encoding="utf-8"))
    fps = float(shot_data.get("fps", 24.0))
    total_frames = int(round(float(shot_data.get("duration_s", 5.0)) * fps))
    shot_rel = "res://" + str(shot_abs.resolve().relative_to(PROJ.resolve()))
    avi = f"/tmp/studio_shot_{shot_abs.stem}.avi"
    if os.path.exists(avi):
        os.remove(avi)
    env = os.environ.copy()
    env["DISPLAY"] = env.get("DISPLAY", ":0")
    cmd = [
        GODOT_BIN, "--path", str(PROJ), "res://studio_avm/engine/ShotPlayer.tscn",
        "--audio-driver", "Dummy", "--write-movie", avi, "--fixed-fps", str(int(fps)),
        "--", "--render-movie", f"--shot={shot_rel}",
    ]
    res = subprocess.run(cmd, env=env, capture_output=True, text=True)
    if res.returncode != 0 or "STUDIO_SHOT_RENDER_DONE" not in res.stdout or not os.path.exists(avi):
        print(f"ERROR rendering {shot_abs.name}:\n{res.stdout[-1500:]}\n{res.stderr[-1500:]}", file=sys.stderr)
        raise RuntimeError(f"Shot render failed: {shot_abs}")
    bad = [ln for ln in (res.stdout + "\n" + res.stderr).splitlines() if ("ERROR:" in ln or "SCRIPT ERROR" in ln)]
    if bad:
        print(f"GODOT ERRORS in {shot_abs.name}:\n" + "\n".join(bad), file=sys.stderr)
        raise RuntimeError(f"Godot errors in {shot_abs}")

    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run([
        "ffmpeg", "-y", "-i", avi, "-an", "-frames:v", str(total_frames),
        "-c:v", "libx264", "-preset", "medium", "-crf", "18",
        "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
        str(out_mp4),
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    os.remove(avi)
    _make_contact_sheet(out_mp4, qa_png, shot_abs.stem, total_frames, fps)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("episode_dir")
    ap.add_argument("--shot", default="", help="Re-render ONLY this shot stem (e.g. s02)")
    ap.add_argument("--force", action="store_true")
    ap.add_argument("--qa-only", action="store_true")
    args = ap.parse_args()

    ep_dir = Path(args.episode_dir).resolve()
    ep = json.loads((ep_dir / "episode.json").read_text(encoding="utf-8"))
    ep_id = str(ep["id"])
    out_dir = ROOT / "captures-studio-avm" / ep_id
    cache_dir = out_dir / "cache"
    cache_dir.mkdir(parents=True, exist_ok=True)
    manifest_p = cache_dir / "hashes.json"
    hashes = json.loads(manifest_p.read_text(encoding="utf-8")) if manifest_p.exists() else {}

    shot_rels: list[str] = ep["shots"]
    rendered_any: list[str] = []
    seg_mp4s: list[Path] = []

    for rel in shot_rels:
        sp = ep_dir / rel
        stem = sp.stem
        target_only = bool(args.shot)
        need_render = False
        h = _file_hash(sp)
        seg_mp4 = cache_dir / f"{stem}.mp4"
        qa_png = out_dir / f"qa_{stem}.png"
        seg_mp4s.append(seg_mp4)

        if target_only:
            if stem == args.shot:
                need_render = True
        else:
            need_render = args.force or (not seg_mp4.exists()) or (hashes.get(stem) != h)

        if need_render:
            print(f"[LINT] {stem}...", flush=True)
            lres = subprocess.run([sys.executable, str(TOOLS_DIR / "lint_shot.py"), str(sp)], capture_output=True, text=True)
            if lres.returncode != 0:
                print(f"LINT FAILED for {stem}:\n{lres.stdout}", file=sys.stderr)
                return 1
            subprocess.run([sys.executable, str(TOOLS_DIR / "math_svg_cache.py"), "--warm-shot", str(sp)], check=True)
            print(f"[RENDER] {stem} -> {seg_mp4.name} + {qa_png.name}...", flush=True)
            _render_single_shot(sp, seg_mp4, qa_png)
            hashes[stem] = h
            rendered_any.append(stem)
        else:
            print(f"[CACHE HIT] {stem} unchanged.", flush=True)

    manifest_p.write_text(json.dumps(hashes, indent=2), encoding="utf-8")

    if args.qa_only:
        print(f"QA_ONLY_DONE rendered={rendered_any}")
        return 0

    if not all(p.exists() for p in seg_mp4s):
        missing = [p.name for p in seg_mp4s if not p.exists()]
        print(f"Missing segments: {missing}", file=sys.stderr)
        return 1

    # Mixage audio 48 kHz + normalisation -16 LUFS
    audio_wav = cache_dir / f"{ep_id}_master.wav"
    print(f"[AUDIO] Mixing {ep_id} -> -16 LUFS 48kHz...", flush=True)
    ares = subprocess.run([sys.executable, str(TOOLS_DIR / "audio_mixer.py"), str(ep_dir), str(audio_wav)],
                          capture_output=True, text=True)
    print(ares.stdout.strip(), flush=True)
    if ares.returncode != 0:
        print("AUDIO MIX ERROR:\n", ares.stderr, file=sys.stderr)
        return 1

    concat_txt = cache_dir / "concat.txt"
    concat_txt.write_text("\n".join(f"file '{p.resolve()}'" for p in seg_mp4s) + "\n", encoding="utf-8")
    final_mp4 = out_dir / f"{ep_id}.mp4"
    subprocess.run([
        "ffmpeg", "-y",
        "-f", "concat", "-safe", "0", "-i", str(concat_txt),
        "-i", str(audio_wav),
        "-map", "0:v:0", "-map", "1:a:0",
        "-c:v", "copy",
        "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-ac", "2",
        "-shortest", "-movflags", "+faststart",
        str(final_mp4),
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    print(f"EPISODE_RENDER_DONE video={final_mp4} rendered={rendered_any}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
