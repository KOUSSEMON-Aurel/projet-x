"""audio_sync.py — Sample-Accurate 48 kHz Audio Mixer for avm_cairo_studio.

Reads pre-rendered 48 kHz .ogg SFX & beds from godot-projet-x/game/audio/assets/
(strictly read-only!), places cues at exact physical event timestamps (0.0 ms drift),
and normalizes via 2-pass FFmpeg loudnorm to -16.0 LUFS (-1.5 dBTP).
"""
from __future__ import annotations

import json
import re
import subprocess
from pathlib import Path
from typing import Any

import numpy as np
import soundfile as sf

SR = 48000
ASSETS_DIR = Path("/home/aurel/GAME/godot-projet-x/game/audio/assets")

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


def _load_48k(path: Path, cache: dict[str, np.ndarray]) -> np.ndarray:
    k = str(path)
    if k in cache:
        return cache[k]
    data, sr = sf.read(k, dtype="float32", always_2d=True)
    if data.shape[1] == 1:
        data = np.repeat(data, 2, axis=1)
    elif data.shape[1] > 2:
        data = data[:, :2]
    if sr != SR:
        n_out = max(1, int(round(data.shape[0] * SR / sr)))
        xs = np.linspace(0, data.shape[0] - 1, n_out)
        data = np.stack([
            np.interp(xs, np.arange(data.shape[0]), data[:, 0]),
            np.interp(xs, np.arange(data.shape[0]), data[:, 1]),
        ], axis=1).astype(np.float32)
    cache[k] = data
    return data


def _add_at(buf: np.ndarray, clip: np.ndarray, start_s: int, gain: float) -> None:
    if start_s >= buf.shape[0]:
        return
    if start_s < 0:
        clip = clip[-start_s:]
        start_s = 0
    end_s = min(buf.shape[0], start_s + clip.shape[0])
    n = end_s - start_s
    if n > 0:
        buf[start_s:end_s] += clip[:n] * gain


def measure_lufs(audio_path: Path) -> float:
    res = subprocess.run([
        "ffmpeg", "-hide_banner", "-i", str(audio_path),
        "-af", "loudnorm=I=-16:TP=-1.5:LRA=11:print_format=json",
        "-f", "null", "-",
    ], capture_output=True, text=True)
    m = re.search(r'"input_i"\s*:\s*"([-0-9.]+)"', res.stderr)
    return float(m.group(1)) if m else -99.0


def mix_timeline_audio(
    total_frames: int,
    fps: float,
    audio_cues: list[dict[str, Any]],
    music_segments: list[tuple[float, float, str, float]],
    out_wav: Path,
) -> dict[str, Any]:
    """Mix music beds + sample-accurate SFX cues -> 2-pass loudnorm -16 LUFS WAV."""
    total_s = total_frames / fps
    total_samples = max(SR, int(round(total_s * SR)))
    cache: dict[str, np.ndarray] = {}
    music_buf = np.zeros((total_samples, 2), dtype=np.float32)
    sfx_buf = np.zeros((total_samples, 2), dtype=np.float32)
    duck_env = np.ones(total_samples, dtype=np.float32)

    for t0, t1, fname, gain in music_segments:
        mp = ASSETS_DIR / fname
        if not mp.exists():
            continue
        mclip = _load_48k(mp, cache)
        s0 = max(0, int(round(t0 * SR)))
        s1 = min(total_samples, int(round(t1 * SR)))
        n = s1 - s0
        if n <= 0:
            continue
        tiled = np.tile(mclip, (n // mclip.shape[0] + 2, 1))[:n]
        fade = min(int(0.45 * SR), n // 4)
        env = np.ones(n, dtype=np.float32)
        if fade > 0:
            env[:fade] = np.linspace(0.0, 1.0, fade)
            env[-fade:] = np.linspace(1.0, 0.0, fade)
        music_buf[s0:s1] += tiled * (gain * env[:, None])

    placed = 0
    for cue in audio_cues:
        cname = str(cue.get("sfx", ""))
        fname = SFX_MAP.get(cname, cname)
        sp = ASSETS_DIR / fname
        if not sp.exists():
            continue
        t_abs = float(cue["frame"]) / fps if "frame" in cue else float(cue.get("t", 0.0))
        idx = int(round(t_abs * SR))
        gain = float(cue.get("gain", 0.72))
        _add_at(sfx_buf, _load_48k(sp, cache), idx, gain)
        placed += 1
        if cname in ("impact_frame", "annihilation_zero"):
            d_end = min(total_samples, idx + int(0.38 * SR))
            if idx >= 0 and d_end > idx:
                duck_env[idx:d_end] = np.minimum(duck_env[idx:d_end], 0.36)

    mix = music_buf * duck_env[:, None] + sfx_buf
    fade_out = min(int(0.65 * SR), total_samples // 6)
    if fade_out > 0:
        mix[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)[:, None]
    peak = float(np.max(np.abs(mix)))
    if peak > 0.95:
        mix *= 0.95 / peak

    raw_wav = out_wav.with_name(out_wav.stem + "_raw.wav")
    out_wav.parent.mkdir(parents=True, exist_ok=True)
    sf.write(str(raw_wav), mix, SR, subtype="PCM_16")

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
        "ok": (-17.2 <= lufs <= -14.8),
        "out_wav": str(out_wav),
        "duration_s": round(total_s, 3),
        "cue_count": placed,
        "measured_lufs": round(lufs, 2),
    }
