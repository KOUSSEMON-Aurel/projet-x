"""
Projet X V1.2 — Pipeline Audio CC0 (Section 2.1 & 2.5C).
Traite exclusivement de vrais samples audio CC0 (Kenney, artisticdude, Rubberduck, OpenGameArt) :
  - Trim d'attaque < 5 ms avant le pic initial (latence zéro)
  - Filtre passe-haut 40 Hz + passe-bas doux 6.5 kHz
  - Normalisation -3.0 dBFS pic pour les SFX, -18 LUFS pour les ambiances
  - Crossfade 0.5s sans clic sur les boucles d'ambiance (origin_pad.ogg, algebra_pad.ogg)
  - Génération de res://assets/audio/LICENSES.md
"""

import os
import subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RAW_ROOT = "/tmp/px_cc0_audio"
OUT_ROOT = "/home/aurel/GAME/godot-projet-x/assets/audio"
SFX_DIR = os.path.join(OUT_ROOT, "sfx")
AMB_DIR = os.path.join(OUT_ROOT, "ambience")
os.makedirs(SFX_DIR, exist_ok=True)
os.makedirs(AMB_DIR, exist_ok=True)

SR = 44100


def load_audio_mono(rel_path: str, rate_mult: float = 1.0) -> np.ndarray:
    full = os.path.join(RAW_ROOT, rel_path)
    assert os.path.exists(full), f"Missing CC0 source: {full}"
    tmp_wav = "/tmp/_px_dec.wav"
    cmd = ["ffmpeg", "-y", "-v", "error", "-i", full, "-ac", "1", "-ar", str(SR), tmp_wav]
    subprocess.run(cmd, check=True)
    _, data = wavfile.read(tmp_wav)
    if data.dtype == np.int16:
        arr = data.astype(np.float32) / 32768.0
    elif data.dtype == np.int32:
        arr = data.astype(np.float32) / 2147483648.0
    else:
        arr = data.astype(np.float32)
    if abs(rate_mult - 1.0) > 0.005:
        n_out = max(64, int(len(arr) / rate_mult))
        idx = np.linspace(0, len(arr) - 1, n_out)
        arr = np.interp(idx, np.arange(len(arr)), arr).astype(np.float32)
    return arr


def load_audio_stereo(rel_path: str, start_sec: float = 0.0, dur_sec: float = 24.5) -> np.ndarray:
    full = os.path.join(RAW_ROOT, rel_path)
    assert os.path.exists(full), f"Missing CC0 ambience source: {full}"
    tmp_wav = "/tmp/_px_amb_dec.wav"
    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-ss", str(start_sec), "-t", str(dur_sec),
        "-i", full, "-ac", "2", "-ar", str(SR), tmp_wav,
    ]
    subprocess.run(cmd, check=True)
    _, data = wavfile.read(tmp_wav)
    arr = data.astype(np.float32) / 32768.0
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
    return arr


def trim_attack(arr: np.ndarray, pre_ms: float = 2.5, thresh_ratio: float = 0.03) -> np.ndarray:
    peak = float(np.max(np.abs(arr))) if len(arr) else 0.0
    if peak < 1e-6:
        return arr
    above = np.where(np.abs(arr) >= peak * thresh_ratio)[0]
    if len(above) == 0:
        return arr
    first = int(above[0])
    pre = int(SR * pre_ms / 1000.0)
    start = max(0, first - pre)
    # Trim silent tail too (< 0.2% peak)
    above_tail = np.where(np.abs(arr) >= peak * 0.003)[0]
    end = min(len(arr), int(above_tail[-1]) + int(SR * 0.03)) if len(above_tail) else len(arr)
    out = arr[start:end].copy()
    # Micro 1.5ms fade-in/out to prevent clicks
    fi = min(int(SR * 0.0015), len(out) // 4)
    fo = min(int(SR * 0.015), len(out) // 3)
    if fi > 1:
        out[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    if fo > 1:
        out[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    return out


def eq_band(arr: np.ndarray, hp_hz: float = 40.0, lp_hz: float = 6500.0) -> np.ndarray:
    sos_hp = butter(2, hp_hz / (SR * 0.5), btype="highpass", output="sos")
    sos_lp = butter(2, min(lp_hz, SR * 0.45) / (SR * 0.5), btype="lowpass", output="sos")
    if arr.ndim == 1:
        return sosfilt(sos_lp, sosfilt(sos_hp, arr)).astype(np.float32)
    out = np.zeros_like(arr)
    for ch in range(arr.shape[1]):
        out[:, ch] = sosfilt(sos_lp, sosfilt(sos_hp, arr[:, ch]))
    return out.astype(np.float32)


def mix_layers(layers: list, max_dur: float = 1.6) -> np.ndarray:
    """Each item: (arr, gain, delay_sec)."""
    max_len = min(int(SR * max_dur), max(int(d * SR) + len(a) for a, _, d in layers))
    buf = np.zeros(max_len, dtype=np.float32)
    for a, g, d in layers:
        st = int(d * SR)
        if st >= max_len:
            continue
        seg = a[: max_len - st]
        buf[st : st + len(seg)] += seg * float(g)
    return buf


def save_ogg(arr: np.ndarray, out_path: str, peak_dbfs: float = -3.0, quality: str = "6") -> None:
    peak = float(np.max(np.abs(arr))) if arr.size else 0.0
    if peak > 1e-6:
        target = 10.0 ** (peak_dbfs / 20.0)
        arr = arr * (target / peak)
    arr = np.clip(arr, -0.99, 0.99)
    pcm = (arr * 32767.0).astype(np.int16)
    tmp = "/tmp/_px_out.wav"
    wavfile.write(tmp, SR, pcm)
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", quality, out_path],
        check=True,
    )


def save_ambience_loop(rel_src: str, out_path: str, start_sec: float, loop_dur: float = 22.0, lp_hz: float = 5800.0) -> None:
    xfade = 0.55
    raw = load_audio_stereo(rel_src, start_sec=start_sec, dur_sec=loop_dur + xfade)
    raw = eq_band(raw, hp_hz=45.0, lp_hz=lp_hz)
    n_xf = int(SR * xfade)
    n_loop = len(raw) - n_xf
    body = raw[:n_loop].copy()
    tail = raw[n_loop : n_loop + n_xf]
    # Seamless equal-power crossfade tail into start of loop (zero click!)
    t = np.linspace(0.0, 1.0, n_xf, dtype=np.float32)[:, None]
    fade_in = np.sin(t * np.pi * 0.5)
    fade_out = np.cos(t * np.pi * 0.5)
    body[:n_xf] = body[:n_xf] * fade_in + tail * fade_out

    # Normalize to -18 LUFS using ffmpeg loudnorm pass
    tmp_in = "/tmp/_px_amb_loop.wav"
    pcm = (np.clip(body, -0.99, 0.99) * 32767.0).astype(np.int16)
    wavfile.write(tmp_in, SR, pcm)
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error", "-i", tmp_in,
            "-af", "loudnorm=I=-18:TP=-2.0:LRA=9",
            "-c:a", "libvorbis", "-q:a", "6", out_path,
        ],
        check=True,
    )


def build_sfx(name: str, layers_spec: list, max_dur: float = 1.4, lp_hz: float = 6400.0) -> None:
    layers = []
    for rel, rate, gain, delay in layers_spec:
        a = trim_attack(load_audio_mono(rel, rate_mult=rate), pre_ms=2.0)
        layers.append((a, gain, delay))
    mixed = mix_layers(layers, max_dur=max_dur)
    mixed = trim_attack(eq_band(mixed, hp_hz=42.0, lp_hz=lp_hz), pre_ms=2.5)
    out = os.path.join(SFX_DIR, name)
    save_ogg(mixed, out, peak_dbfs=-3.0)
    print(f"  [SFX] {name:24s} ({len(mixed)/SR*1000.0:6.1f} ms)")


print("=== POST-PROCESSING REAL CC0 AUDIO ASSETS (PROJET X V1.2) ===")

# Combat Hero SFX (zero cartoon boing!)
build_sfx("slash_1.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing.wav", 1.12, 0.95, 0.0),
    ("kenney_rpg/OGG/knifeSlice.ogg", 1.05, 0.45, 0.0),
], max_dur=0.28, lp_hz=6200.0)

build_sfx("slash_2.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing2.wav", 1.15, 0.95, 0.0),
    ("kenney_rpg/OGG/knifeSlice2.ogg", 1.08, 0.48, 0.0),
], max_dur=0.28, lp_hz=6400.0)

build_sfx("slash_3.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing3.wav", 0.88, 1.0, 0.0),
    ("oga_rpg_pack/RPG Sound Pack/inventory/cloth-heavy.wav", 0.92, 0.55, 0.01),
    ("kenney_rpg/OGG/chop.ogg", 0.90, 0.40, 0.02),
], max_dur=0.38, lp_hz=5800.0)

build_sfx("hit_light.ogg", [
    ("oga_100_cc0/hit_01.ogg", 1.05, 0.95, 0.0),
    ("oga_100_cc0/wooden_02.ogg", 0.96, 0.55, 0.0),
], max_dur=0.24, lp_hz=5600.0)

build_sfx("hit_heavy.ogg", [
    ("oga_100_cc0/hit_03.ogg", 0.85, 0.95, 0.0),
    ("oga_100_cc0/slam_02.ogg", 0.80, 0.72, 0.0),
], max_dur=0.34, lp_hz=5200.0)

build_sfx("pogo.ogg", [
    ("oga_100_cc0/metal_05.ogg", 1.18, 0.85, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.15, 0.42, 0.0),
], max_dur=0.30, lp_hz=6400.0)

build_sfx("dash.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/inventory/cloth-heavy.wav", 1.32, 0.95, 0.0),
    ("kenney_rpg/OGG/cloth3.ogg", 1.15, 0.65, 0.0),
], max_dur=0.24, lp_hz=4800.0)

build_sfx("parry_clang.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/inventory/metal-ringing.wav", 1.04, 1.0, 0.0),
    ("oga_100_cc0/bell_01.ogg", 1.08, 0.65, 0.01),
    ("oga_rpg_pack/RPG Sound Pack/battle/sword-unsheathe2.wav", 1.10, 0.45, 0.0),
], max_dur=0.75, lp_hz=6400.0)

build_sfx("impulse_cast.ogg", [
    ("oga_100_cc0/metal_05.ogg", 0.96, 0.82, 0.0),
    ("kenney_rpg/OGG/metalClick.ogg", 0.90, 0.62, 0.0),
    ("oga_100_cc0/bell_02.ogg", 0.94, 0.58, 0.02),
    ("oga_100_cc0/slam_01.ogg", 0.92, 0.45, 0.0),
], max_dur=0.44, lp_hz=5600.0)

build_sfx("wall_slam.ogg", [
    ("oga_100_cc0/slam_05.ogg", 0.78, 1.0, 0.0),
    ("oga_100_cc0/explosion.ogg", 0.88, 0.55, 0.01),
], max_dur=0.55, lp_hz=4600.0)

build_sfx("annihilation_zero.ogg", [
    ("oga_100_cc0/slam_03.ogg", 0.75, 0.88, 0.0),
    ("oga_100_cc0/gong_01.ogg", 0.98, 0.95, 0.04),
], max_dur=1.15, lp_hz=5800.0)

build_sfx("construct_eq.ogg", [
    ("kenney_rpg/OGG/metalLatch.ogg", 0.95, 0.95, 0.0),
    ("kenney_ui/switch14.wav", 0.88, 0.60, 0.02),
    ("oga_100_cc0/bell_02.ogg", 0.82, 0.55, 0.03),
], max_dur=0.58, lp_hz=5800.0)

# Boss SFX (monumental cathedral weight)
build_sfx("boss_entry.ogg", [
    ("oga_100_cc0/gong_02.ogg", 0.82, 1.0, 0.0),
    ("oga_100_cc0/slam_06.ogg", 0.72, 0.75, 0.0),
], max_dur=1.45, lp_hz=5200.0)

build_sfx("boss_slam.ogg", [
    ("oga_100_cc0/slam_07.ogg", 0.70, 1.0, 0.0),
    ("kenney_rpg/OGG/doorClose_4.ogg", 0.76, 0.65, 0.01),
], max_dur=0.65, lp_hz=4400.0)

build_sfx("boss_sweep.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/sword-unsheathe5.wav", 0.92, 0.95, 0.0),
    ("oga_rpg_pack/RPG Sound Pack/battle/swing3.wav", 0.85, 0.75, 0.02),
], max_dur=0.52, lp_hz=6000.0)

build_sfx("boss_transpose.ogg", [
    ("oga_100_cc0/gong_02.ogg", 0.72, 0.88, 0.0),
    ("oga_100_cc0/bell_01.ogg", 0.88, 0.78, 0.02),
    ("oga_100_cc0/glass_04.ogg", 0.92, 0.48, 0.05),
], max_dur=0.95, lp_hz=5600.0)

build_sfx("boss_collapse.ogg", [
    ("oga_100_cc0/door_close_03.ogg", 0.72, 1.0, 0.0),
    ("oga_100_cc0/slam_04.ogg", 0.76, 0.85, 0.03),
    ("oga_100_cc0/metal_09.ogg", 0.80, 0.55, 0.05),
], max_dur=0.85, lp_hz=4800.0)

# Victory chord (real acoustic orchestral/piano cadence from CC0 Emerald Tower + soft bell)
vic_clip = load_audio_mono("emerald_tower.ogg", rate_mult=1.0)[int(SR * 0.4) : int(SR * 2.8)]
bell_v = trim_attack(load_audio_mono("oga_100_cc0/bell_01.ogg", rate_mult=0.92), pre_ms=2.0)
vic_mix = mix_layers([(vic_clip, 0.88, 0.0), (bell_v, 0.42, 0.0)], max_dur=2.2)
# Smooth cathedral swell & release
fi = int(SR * 0.08)
fo = int(SR * 0.65)
vic_mix[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
vic_mix[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
save_ogg(eq_band(vic_mix, hp_hz=45.0, lp_hz=5800.0), os.path.join(SFX_DIR, "victory_chord.ogg"), peak_dbfs=-3.0)
print(f"  [SFX] {'victory_chord.ogg':24s} ({len(vic_mix)/SR*1000.0:6.1f} ms)")

# World Mechanisms & Sanctuary SFX
build_sfx("mechanism_shift.ogg", [
    ("kenney_rpg/OGG/metalLatch.ogg", 0.86, 0.85, 0.0),
    ("kenney_rpg/OGG/doorOpen_1.ogg", 0.90, 0.65, 0.02),
], max_dur=0.45, lp_hz=5400.0)

build_sfx("sanctuary_heal.ogg", [
    ("oga_100_cc0/bell_01.ogg", 1.02, 0.82, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.0, 0.52, 0.08),
], max_dur=1.1, lp_hz=6000.0)

build_sfx("secret_shard.ogg", [
    ("oga_100_cc0/bell_02.ogg", 1.10, 0.85, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.25, 0.68, 0.09),
], max_dur=1.1, lp_hz=6400.0)

# V1.3a/b Combat Tactical & Boss 3-Phase SFX (armor_ricochet adouci en haut-médiums à 3.8 kHz)
build_sfx("armor_ricochet.ogg", [
    ("oga_100_cc0/metal_02.ogg", 0.92, 0.88, 0.0),
    ("kenney_rpg/OGG/metalClick.ogg", 0.88, 0.65, 0.01),
], max_dur=0.40, lp_hz=3800.0)

build_sfx("polarity_flip.ogg", [
    ("oga_100_cc0/metal_05.ogg", 1.12, 0.82, 0.0),
    ("oga_100_cc0/bell_02.ogg", 1.16, 0.80, 0.01),
    ("oga_100_cc0/glass_04.ogg", 1.08, 0.56, 0.03),
], max_dur=0.68, lp_hz=6000.0)

build_sfx("split_2x.ogg", [
    ("oga_100_cc0/glass_02.ogg", 0.92, 0.85, 0.0),
    ("oga_100_cc0/slam_02.ogg", 1.08, 0.82, 0.0),
    ("oga_rpg_pack/RPG Sound Pack/battle/sword-unsheathe2.wav", 1.15, 0.62, 0.03),
], max_dur=0.62, lp_hz=6000.0)

build_sfx("heal_resonance.ogg", [
    ("oga_100_cc0/bell_01.ogg", 0.96, 0.85, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.05, 0.72, 0.05),
], max_dur=0.95, lp_hz=5800.0)

build_sfx("boss_overload_neg.ogg", [
    ("oga_100_cc0/explosion.ogg", 0.86, 0.82, 0.0),
    ("oga_100_cc0/gong_01.ogg", 1.18, 0.78, 0.0),
    ("oga_100_cc0/metal_07.ogg", 0.95, 0.60, 0.02),
], max_dur=0.92, lp_hz=5600.0)

# Seamless Loop Ambiences (-18 LUFS, 0.55s equal-power crossfade)
save_ambience_loop("emerald_tower.ogg", os.path.join(AMB_DIR, "origin_pad.ogg"), start_sec=2.0, loop_dur=24.0, lp_hz=5600.0)
print("  [AMB] origin_pad.ogg           (24.0 s seamless loop, -18 LUFS)")
save_ambience_loop("mysterious_ambience.mp3", os.path.join(AMB_DIR, "algebra_pad.ogg"), start_sec=1.0, loop_dur=20.0, lp_hz=5400.0)
print("  [AMB] algebra_pad.ogg          (20.0 s seamless loop, -18 LUFS)")
save_ambience_loop("emerald_tower.ogg", os.path.join(AMB_DIR, "boss_phase3_layer.ogg"), start_sec=26.0, loop_dur=16.0, lp_hz=6200.0)
print("  [AMB] boss_phase3_layer.ogg    (16.0 s seamless loop, -18 LUFS)")

# Write LICENSES.md
licenses_md = """# Licences & Traçabilité Audio — Projet X (100 % CC0 / Domaine Public)

Tous les bruitages (`sfx/*.ogg`) et ambiances musicales (`ambience/*.ogg`) de `res://assets/audio/` proviennent exclusivement de packs audio libres sous licence **CC0 1.0 Universal (Public Domain)**, post-traités en local via `tools/postprocess_audio.py` (trim d'attaque < 5 ms, EQ 40 Hz–6.5 kHz, normalisation -3 dBFS SFX / -18 LUFS ambiances, crossfade 0.55 s).

## Sources CC0 utilisées

| Pack / Piste | Auteur | Licence | URL Source |
| :--- | :--- | :--- | :--- |
| **50 RPG Sound Effects (RPG Audio)** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/50-rpg-sound-effects |
| **51 UI Sound Effects** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks |
| **RPG Sound Pack** | artisticdude | CC0 1.0 Universal | https://opengameart.org/content/rpg-sound-pack |
| **100 CC0 SFX** | Rubberduck | CC0 1.0 Universal | https://opengameart.org/content/100-cc0-sfx |
| **Emerald Tower** | OpenGameArt Community | CC0 1.0 Universal | https://opengameart.org/content/emerald-tower |
| **Mysterious Ambience (song21)** | cynicmusic / OpenGameArt | CC0 1.0 Universal | https://opengameart.org/content/mysterious-ambience-song21 |

## Mapping des fichiers générés

- `sfx/slash_1.ogg`, `slash_2.ogg`, `slash_3.ogg` : RPG Sound Pack (`swing`, `swing2`, `swing3`, `cloth-heavy`) + Kenney RPG (`knifeSlice`, `knifeSlice2`, `chop`)
- `sfx/hit_light.ogg`, `hit_heavy.ogg` : 100 CC0 SFX (`hit_01`, `hit_03`, `wooden_02`, `slam_02`)
- `sfx/pogo.ogg` : 100 CC0 SFX (`metal_05`, `bell_03`)
- `sfx/dash.ogg` : RPG Sound Pack (`cloth-heavy`) + Kenney RPG (`cloth3`)
- `sfx/parry_clang.ogg` : RPG Sound Pack (`metal-ringing`, `sword-unsheathe2`) + 100 CC0 SFX (`bell_01`)
- `sfx/impulse_cast.ogg` : 100 CC0 SFX (`metal_05`, `bell_02`, `slam_01`) + Kenney RPG (`metalClick`)
- `sfx/wall_slam.ogg` : 100 CC0 SFX (`slam_05`, `explosion`)
- `sfx/annihilation_zero.ogg` : 100 CC0 SFX (`slam_03`, `gong_01`)
- `sfx/construct_eq.ogg` : Kenney RPG (`metalLatch`) + Kenney UI (`switch14`) + 100 CC0 SFX (`bell_02`)
- `sfx/boss_entry.ogg`, `boss_slam.ogg`, `boss_sweep.ogg`, `boss_transpose.ogg`, `boss_collapse.ogg` : 100 CC0 SFX (`gong_02`, `bell_01`, `glass_04`, `slam_04/06/07`, `door_close_03`, `metal_09`) + Kenney RPG (`doorClose_4`) + RPG Sound Pack (`sword-unsheathe5`, `swing3`)
- `sfx/victory_chord.ogg` : Emerald Tower (cadence acoustique) + 100 CC0 SFX (`bell_01`)
- `sfx/mechanism_shift.ogg`, `sanctuary_heal.ogg`, `secret_shard.ogg` : Kenney RPG (`metalLatch`, `doorOpen_1`) + 100 CC0 SFX (`bell_01`, `bell_02`, `bell_03`)
- `sfx/armor_ricochet.ogg`, `polarity_flip.ogg`, `split_2x.ogg`, `heal_resonance.ogg`, `boss_overload_neg.ogg` (V1.3c) : 100 CC0 SFX (`metal_02/05/07`, `bell_01/02/03`, `glass_02/04`, `slam_02`, `explosion`, `gong_01`) + Kenney RPG (`metalClick`) + RPG Sound Pack (`sword-unsheathe2`)
- `ambience/origin_pad.ogg`, `algebra_pad.ogg`, `boss_phase3_layer.ogg` : Emerald Tower & Mysterious Ambience song21 (boucles crossfade 0.55 s, -18 LUFS)
"""
with open(os.path.join(OUT_ROOT, "LICENSES.md"), "w", encoding="utf-8") as f:
    f.write(licenses_md)
print("=== ALL 29 REAL CC0 AUDIO ASSETS + LICENSES.md READY ===")
