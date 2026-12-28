#!/usr/bin/env python3
"""audio_mixer.py — Mixeur audio 48 kHz frame-exact + normalisation -16 LUFS.

Mappe les cues sémantiques des plans (foot, jump, land, dash, strike_1..3, parry,
impact_frame, formula_snap, annihilation_zero, complex_rot, rival_appear,
chapter_chime, portal_whoosh, chirp) sur les .ogg 48 kHz validés de
godot-projet-x/game/audio/assets/, superpose le lit musical avec ducking doux,
et normalise en deux passes FFmpeg loudnorm (-16 LUFS, TP -1.5 dBTP).
"""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path
from typing import Any

import numpy as np
import soundfile as sf

SR = 48000
ROOT = Path("/home/aurel/GAME")
ASSETS_DIR = ROOT / "godot-projet-x" / "game" / "audio" / "assets"

SFX_MAP: dict[str, str] = {
    "foot": "sfx_foot_axis.ogg",
    "foot_curve": "sfx_foot_curve.ogg",
    "jump": "sfx_jump_v1.ogg",
    "land": "sfx_foot_axis.ogg",
    "dash": "sfx_dodge_v1.ogg",
    "strike_1": "sfx_strike_1.ogg",
    "strike_2": "sfx_strike_2.ogg",
    "strike_3": "sfx_strike_3.ogg",
    "parry": "sfx_parry_v1.ogg",
    "impact_frame": "sfx_impact_frame.ogg",
    "formula_snap": "sfx_formula_snap.ogg",
    "annihilation_zero": "sfx_annihilation_zero.ogg",
    "complex_rot": "sfx_complex_rot.ogg",
    "rival_appear": "sfx_rival_appear.ogg",
    "chapter_chime": "sfx_chapter_chime.ogg",
    "portal_whoosh": "sfx_portal_whoosh.ogg",
    "chirp": "sfx_note_2.ogg",
    "chirp_hi": "sfx_note_4.ogg",
    "chirp_lo": "sfx_note_0.ogg",
}


def _load_stereo_48k(ogg_path: Path, cache: dict[str, np.ndarray]) -> np.ndarray:
    k = str(ogg_path)
    if k in cache:
        return cache[k]
    data, sr = sf.read(str(ogg_path), dtype="float32", always_2d=True)
    if data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    elif data.shape[1] > 2:
        data = data[:, :2]
    if sr != SR:
        # Ré-échantillonnage propre linéaire
        n_out = max(1, int(round(data.shape[0] * SR / sr)))
        xs = np.linspace(0, data.shape[0] - 1, n_out)
        data = np.stack([
            np.interp(xs, np.arange(data.shape[0]), data[:, 0]),
            np.interp(xs, np.arange(data.shape[0]), data[:, 1]),
        ], axis=1).astype(np.float32)
    cache[k] = data
    return data


def _add_at(buf: np.ndarray, clip: np.ndarray, start_sample: int, gain: float) -> None:
    if start_sample >= buf.shape[0]:
        return
    if start_sample < 0:
        clip = clip[-start_sample:]
        start_sample = 0
    end_s = min(buf.shape[0], start_sample + clip.shape[0])
    n = end_s - start_sample
    if n > 0:
        buf[start_sample:end_s] += clip[:n] * gain


def measure_lufs(audio_path: Path) -> float:
    cmd = [
        "ffmpeg", "-hide_banner", "-i", str(audio_path),
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json",
        "-f", "null", "-",
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    m = re.search(r'"input_i"\s*:\s*"([-0-9.]+)"', res.stderr)
    return float(m.group(1)) if m else -99.0


def mix_episode_audio(episode_dir: Path, out_wav: Path) -> dict[str, Any]:
    ep = json.loads((episode_dir / "episode.json").read_text(encoding="utf-8"))
    fps = float(ep.get("fps", 24.0))
    shots = [json.loads((episode_dir / s).read_text(encoding="utf-8")) for s in ep.get("shots", [])]
    total_s = sum(float(sh.get("duration_s", 0.0)) for sh in shots)
    total_samples = max(SR, int(round(total_s * SR)))

    cache: dict[str, np.ndarray] = {}
    music_buf = np.zeros((total_samples, 2), dtype=np.float32)
    sfx_buf = np.zeros((total_samples, 2), dtype=np.float32)
    duck_env = np.ones(total_samples, dtype=np.float32)

    # Lit musical principal (ou piste par plan)
    global_music = ep.get("music_bed", "amb_origin_void.ogg")
    if global_music and (ASSETS_DIR / global_music).exists():
        bed = _load_stereo_48k(ASSETS_DIR / global_music, cache)
        pos = 0
        while pos < total_samples:
            _add_at(music_buf, bed, pos, 0.26)
            pos += bed.shape[0]

    cue_count = 0
    cursor_s = 0.0
    max_quant_err_ms = 0.0
    for sh in shots:
        dur_s = float(sh.get("duration_s", 0.0))
        # Crossfade lit musical spécifique au plan
        if sh.get("music_bed"):
            mp = ASSETS_DIR / str(sh["music_bed"])
            if mp.exists():
                mclip = _load_stereo_48k(mp, cache)
                s0 = int(round(cursor_s * SR))
                n = min(int(round(dur_s * SR)), total_samples - s0)
                if n > 0:
                    tiled = np.tile(mclip, (n // mclip.shape[0] + 2, 1))[:n]
                    fade = min(int(0.45 * SR), n // 4)
                    env = np.ones(n, dtype=np.float32)
                    if fade > 0:
                        env[:fade] = np.linspace(0.0, 1.0, fade)
                        env[-fade:] = np.linspace(1.0, 0.0, fade)
                    music_buf[s0:s0 + n] = music_buf[s0:s0 + n] * (1.0 - env[:, None]) + tiled * (0.30 * env[:, None])

        for cue in sh.get("audio_cues", []):
            cname = str(cue.get("sfx", ""))
            fname = SFX_MAP.get(cname, cname)
            sp = ASSETS_DIR / fname
            if not sp.exists():
                continue
            t_local = float(cue.get("t", 0.0))
            if "frame" in cue:
                t_local = float(cue["frame"]) / fps
            t_abs = cursor_s + t_local
            idx = int(round(t_abs * SR))
            err_ms = abs(idx / SR - t_abs) * 1000.0
            max_quant_err_ms = max(max_quant_err_ms, err_ms)
            gain = float(cue.get("gain", 0.72))
            clip = _load_stereo_48k(sp, cache)
            _add_at(sfx_buf, clip, idx, gain)
            cue_count += 1
            # Ducking doux sur impact majeur
            if cname in ("impact_frame", "annihilation_zero"):
                d_end = min(total_samples, idx + int(0.40 * SR))
                if idx >= 0 and d_end > idx:
                    duck_env[idx:d_end] = np.minimum(duck_env[idx:d_end], 0.35)

        cursor_s += dur_s

    # Lissage ducking + fondu final 0.8s
    mix = music_buf * duck_env[:, None] + sfx_buf
    fade_out = min(int(0.8 * SR), total_samples // 6)
    if fade_out > 0:
        mix[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)[:, None]
    peak = float(np.max(np.abs(mix)))
    if peak > 0.96:
        mix *= 0.96 / peak

    raw_wav = out_wav.with_name(out_wav.stem + "_raw.wav")
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    sf.write(str(raw_wav), mix, SR, subtype="PCM_16")

    # Normalisation deux passes FFmpeg loudnorm (-16 LUFS, TP -1.5 dBTP)
    p1 = subprocess.run([
        "ffmpeg", "-hide_banner", "-y", "-i", str(raw_wav),
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json",
        "-f", "null", "-",
    ], capture_output=True, text=True, check=True)
    m_block = re.search(r"\{[^{}]*input_i[^{}]*\}", p1.stderr, re.S)
    if m_block:
        stats = json.loads(m_block.group(0))
        af_str = (
            f"loudnorm=I=-16:TP=-1.5:LRA=11:"
            f"measured_I={stats['input_i']}:measured_TP={stats['input_tp']}:"
            f"measured_LRA={stats['input_lra']}:measured_thresh={stats['input_thresh']}:"
            f"offset={stats['target_offset']}:linear=true"
        )
    else:
        af_str = "loudnorm=I=-16:TP=-1.5:LRA=11"
    subprocess.run([
        "ffmpeg", "-hide_banner", "-y", "-i", str(raw_wav),
        "-af", af_str, "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s16le",
        str(out_wav),
    ], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    raw_wav.unlink(missing_ok=True)

    lufs = measure_lufs(out_wav)
    return {
        "ok": (-17.2 <= lufs <= -14.8 and max_quant_err_ms <= 1.0),
        "out_wav": str(out_wav),
        "duration_s": round(total_s, 3),
        "cue_count": cue_count,
        "max_sync_err_ms": round(max_quant_err_ms, 4),
        "measured_lufs": round(lufs, 2),
    }


def main() -> int:
    if len(sys.argv) < 3:
        print("Usage: audio_mixer.py <episode_dir> <out.wav>", file=sys.stderr)
        return 2
    res = mix_episode_audio(Path(sys.argv[1]), Path(sys.argv[2]))
    print(json.dumps(res, indent=2))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
