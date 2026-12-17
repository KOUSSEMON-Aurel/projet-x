#!/usr/bin/env python3
"""
Audio sec, minimaliste et tactile pour Labo_Slice02 — Esprit Animation vs. Math (.ogg 48 kHz).
- Exploration : quasi-silence habillé uniquement d'un souffle sub-grave très bas (< 85 Hz, zéro orgue/piano).
- Combat : tension basse minimaliste et espacée (pulsation grave toutes les 4 s, zéro « toc-toc » répétitif).
- SFX tactiles ultra-nets : craie sèche, dérapage sur l'axe (skid), pincement physique de corde grave
  quand l'axe du sol vibre, double-saut vectoriel '^', déclic optique [ − ], claquement sec et parade nette.
"""
import math
import os
import subprocess
import tempfile
import wave
import numpy as np

SR = 48000
CC0_DIR = "/home/aurel/GAME/godot-projet-x/assets/audio"
OUT_DIR = "/home/aurel/GAME/godot-projet-x/labo/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)


def load_ogg(rel_path: str) -> np.ndarray:
    full_path = os.path.join(CC0_DIR, rel_path)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", full_path, "-ar", str(SR), "-ac", "2", "-f", "wav", wav_path],
            check=True,
        )
        with wave.open(wav_path, "rb") as wf:
            raw = wf.readframes(wf.getnframes())
        data = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
        return data.reshape(-1, 2)
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)


def save_ogg(stereo: np.ndarray, filename: str, peak_db: float = -2.5) -> None:
    arr = np.asarray(stereo, dtype=np.float64)
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
    arr = arr - np.mean(arr, axis=0, keepdims=True)
    max_abs = float(np.max(np.abs(arr))) + 1e-12
    target_peak = 10.0 ** (peak_db / 20.0)
    arr = arr * (target_peak / max_abs)
    pcm = np.clip(arr * 32767.0, -32767.0, 32767.0).astype(np.int16)

    out_path = os.path.join(OUT_DIR, filename)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    try:
        with wave.open(wav_path, "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(2)
            wf.setframerate(SR)
            wf.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "6", out_path],
            check=True,
        )
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)


def fft_filter(stereo: np.ndarray, low_cut: float = 20.0, high_cut: float = 18000.0, order: float = 3.0) -> np.ndarray:
    if stereo.ndim == 1:
        stereo = np.stack([stereo, stereo], axis=1)
    n = stereo.shape[0]
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = np.ones_like(freqs)
    if low_cut > 1.0:
        mask *= 1.0 / np.sqrt(1.0 + (low_cut / np.maximum(freqs, 1e-3)) ** (2.0 * order))
    if high_cut < SR * 0.49:
        mask *= 1.0 / np.sqrt(1.0 + (freqs / high_cut) ** (2.0 * order))
    out = np.empty_like(stereo)
    for ch in range(2):
        spec = np.fft.rfft(stereo[:, ch])
        out[:, ch] = np.fft.irfft(spec * mask, n=n)
    return out


def trim_and_fade(stereo: np.ndarray, max_dur: float, fade_in_s: float = 0.002, fade_out_s: float = 0.020) -> np.ndarray:
    if stereo.ndim == 1:
        stereo = np.stack([stereo, stereo], axis=1)
    n = min(stereo.shape[0], int(SR * max_dur))
    out = stereo[:n].copy()
    fi = min(n, max(1, int(SR * fade_in_s)))
    fo = min(n, max(1, int(SR * fade_out_s)))
    out[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    out[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    return out


def karplus_taut_string(freq: float, dur: float, damping: float = 0.992, seed: int = 1) -> np.ndarray:
    """Modèle physique Karplus-Strong d'une vraie corde tendue pincée sèchement."""
    n = int(SR * dur)
    delay = max(4, int(round(SR / freq)))
    rng = np.random.default_rng(seed)
    burst = rng.uniform(-1.0, 1.0, delay)
    # Lissage initial pour un timbre de corde grave mate et tendue
    burst = np.convolve(burst, np.array([0.25, 0.5, 0.25]), mode="same")
    out = np.zeros(n, dtype=np.float64)
    buf = burst.copy()
    for i in range(n):
        idx = i % delay
        nxt = (idx + 1) % delay
        out[i] = buf[idx]
        buf[idx] = damping * (0.52 * buf[idx] + 0.48 * buf[nxt])
    return out


def build_explore_ambience() -> None:
    """16.0 s : silence presque pur, uniquement un souffle d'air sub-grave très bas (< 82 Hz, zéro orgue)."""
    dur = 16.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(42)

    # Bruit d'air brun sub-grave périodique sur la boucle (fondu croisé)
    raw = np.stack([rng.normal(0.0, 1.0, n + SR * 2), rng.normal(0.0, 1.0, n + SR * 2)], axis=1)
    xf = SR * 2
    bed = raw[:n].copy()
    w = np.linspace(0.0, 1.0, xf)[:, None]
    bed[:xf] = bed[:xf] * w + raw[n : n + xf] * (1.0 - w)
    bed = fft_filter(bed, low_cut=26.0, high_cut=78.0, order=3.5)

    # Très légère houle respirante lente (aucune note mélodique)
    swell = (0.55 + 0.45 * np.sin(2.0 * math.pi * (1.0 / dur) * t))[:, None]
    save_ogg(bed * swell, "explore_void_ambience.ogg", peak_db=-16.5)


def build_duel_math_loop() -> None:
    """16.0 s : tension basse minimaliste et très aérée (impacts graves espacés toutes les 4 s, zéro toc-toc)."""
    dur = 16.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(108)

    # Souffle grave sombre filtré < 105 Hz
    raw = np.stack([rng.normal(0.0, 1.0, n + SR * 2), rng.normal(0.0, 1.0, n + SR * 2)], axis=1)
    xf = SR * 2
    bed = raw[:n].copy()
    w = np.linspace(0.0, 1.0, xf)[:, None]
    bed[:xf] = bed[:xf] * w + raw[n : n + xf] * (1.0 - w)
    bed = fft_filter(bed, low_cut=28.0, high_cut=96.0, order=3.2) * 0.42

    # Fondamentale sub-basse très contenue (49 Hz G1, pure pression cinématographique)
    f_low = round(49.0 * dur) / dur
    sub_l = np.sin(2.0 * math.pi * f_low * t) * (0.45 + 0.35 * np.sin(2.0 * math.pi * (2.0 / dur) * t))
    sub_r = np.sin(2.0 * math.pi * f_low * t + 0.14) * (0.45 + 0.35 * np.sin(2.0 * math.pi * (2.0 / dur) * t + 0.5))
    buf = bed + np.stack([sub_l, sub_r], axis=1) * 0.26

    # Seulement 4 impacts sismiques profonds et espacés (t = 0.0, 4.0, 8.0, 12.0 s) pour laisser respirer les SFX !
    slam_cc0 = fft_filter(trim_and_fade(load_ogg("sfx/boss_slam.ogg"), 0.85, 0.005, 0.45), low_cut=28.0, high_cut=175.0, order=3.0)
    string_low = karplus_taut_string(49.0, 1.2, damping=0.986, seed=7)
    string_st = fft_filter(string_low, low_cut=32.0, high_cut=190.0, order=2.5)
    for idx, beat_t in enumerate([0.0, 4.0, 8.0, 12.0]):
        s0 = int(beat_t * SR)
        gain = 0.78 if (idx % 2 == 0) else 0.56
        e_sl = min(n, s0 + slam_cc0.shape[0])
        buf[s0:e_sl] += slam_cc0[: e_sl - s0] * gain
        e_st = min(n, s0 + string_st.shape[0])
        buf[s0:e_st] += string_st[: e_st - s0] * (gain * 0.40)

    save_ogg(buf, "duel_math_loop.ogg", peak_db=-5.5)


def build_tactile_sfx_bank() -> None:
    hit_l = load_ogg("sfx/hit_light.ogg")
    hit_h = load_ogg("sfx/hit_heavy.ogg")
    dash = load_ogg("sfx/dash.ogg")
    slash1 = load_ogg("sfx/slash_1.ogg")
    slash2 = load_ogg("sfx/slash_2.ogg")
    parry = load_ogg("sfx/parry_clang.ogg")
    mech = load_ogg("sfx/mechanism_shift.ogg")
    imp = load_ogg("sfx/impulse_cast.ogg")
    pol = load_ogg("sfx/polarity_flip.ogg")
    annih = load_ogg("sfx/annihilation_zero.ogg")
    rng = np.random.default_rng(99)

    # 1. Pas sur l'axe : contact très doux, feutré et subtil (34 ms, zéro métronome en bois)
    n_ft = int(SR * 0.034)
    t_ft = np.arange(n_ft) / SR
    velvet_tap = rng.normal(0.0, 1.0, n_ft) * np.clip(t_ft / 0.0025, 0.0, 1.0) * np.exp(-t_ft / 0.0050)
    s_foot = fft_filter(velvet_tap, low_cut=180.0, high_cut=1150.0, order=2.8) * 0.45
    s_foot += fft_filter(trim_and_fade(hit_l, 0.034, 0.002, 0.016), low_cut=75.0, high_cut=720.0, order=3.0) * 0.85
    save_ogg(trim_and_fade(s_foot, 0.034, 0.002, 0.015), "sfx_foot_point.ogg", peak_db=-14.5)

    # 2. Freinage / demi-tour sur l'axe (skid) : frottement sec de craie + micro-corde grave
    n_sk = int(SR * 0.145)
    t_sk = np.arange(n_sk) / SR
    grain_mod = 0.65 + 0.35 * np.sin(2.0 * math.pi * 135.0 * t_sk)
    scrape = rng.normal(0.0, 1.0, n_sk) * grain_mod * np.exp(-t_sk / 0.055) * np.clip(t_sk / 0.005, 0.0, 1.0)
    s_skid = fft_filter(scrape, low_cut=850.0, high_cut=4400.0, order=2.5) * 0.78
    s_skid += fft_filter(karplus_taut_string(110.0, 0.145, damping=0.960, seed=12), low_cut=70.0, high_cut=900.0) * 0.34
    save_ogg(trim_and_fade(s_skid, 0.145, 0.002, 0.035), "sfx_skid_scrape.ogg", peak_db=-4.2)

    # 3. Saut : impulsion d'air sèche + pincement de corde ultra-bref et grave (88 ms, zéro boing/zip)
    n_jp = int(SR * 0.088)
    t_jp = np.arange(n_jp) / SR
    air_jp = rng.normal(0.0, 1.0, n_jp) * np.clip(t_jp / 0.006, 0.0, 1.0) * np.exp(-t_jp / 0.024)
    s_jump = fft_filter(air_jp, low_cut=180.0, high_cut=1850.0, order=2.5) * 0.80
    s_jump += fft_filter(karplus_taut_string(65.41, 0.088, damping=0.955, seed=21), low_cut=42.0, high_cut=360.0, order=3.0) * 0.95
    s_jump += fft_filter(trim_and_fade(dash, 0.088, 0.002, 0.036), low_cut=140.0, high_cut=1450.0, order=2.8) * 0.36
    save_ogg(trim_and_fade(s_jump, 0.088, 0.001, 0.028), "sfx_jump_launch.ogg", peak_db=-3.8)

    # 4. Double-saut vectoriel '^' : claquement d'air sec + corde grave ultra-courte (105 ms, zéro boing/zip)
    n_dj = int(SR * 0.105)
    t_dj = np.arange(n_dj) / SR
    air_dj = rng.normal(0.0, 1.0, n_dj) * np.clip(t_dj / 0.004, 0.0, 1.0) * np.exp(-t_dj / 0.026)
    snap_dj = rng.normal(0.0, 1.0, n_dj) * np.exp(-t_dj / 0.0035)
    s_dj = fft_filter(air_dj, low_cut=260.0, high_cut=2500.0, order=2.5) * 0.85
    s_dj += fft_filter(snap_dj, low_cut=600.0, high_cut=2600.0, order=2.5) * 0.38
    s_dj += fft_filter(karplus_taut_string(82.41, 0.105, damping=0.952, seed=22), low_cut=50.0, high_cut=460.0, order=3.0) * 0.92
    save_ogg(trim_and_fade(s_dj, 0.105, 0.001, 0.032), "sfx_double_jump_vec.ogg", peak_db=-3.2)

    # 5. Atterrissage & vibration de la corde du sol : vrai pincement de corde grave + craie sèche (220 ms)
    n_ld = int(SR * 0.22)
    s_land = (
        fft_filter(karplus_taut_string(73.42, 0.22, damping=0.990, seed=31), low_cut=45.0, high_cut=950.0) * 0.90
        + fft_filter(karplus_taut_string(110.12, 0.22, damping=0.984, seed=32), low_cut=70.0, high_cut=1200.0) * 0.42
    )
    tap_ld = fft_filter(trim_and_fade(hit_l, 0.045, 0.001, 0.018), low_cut=300.0, high_cut=2800.0)
    s_land[: tap_ld.shape[0]] += tap_ld * 0.65
    save_ogg(trim_and_fade(s_land, 0.22, 0.001, 0.055), "sfx_land_wave.ogg", peak_db=-2.5)

    # 6. Esquive sèche : fouet d'air mat et ultra-court (125 ms)
    s_dodge = fft_filter(trim_and_fade(dash, 0.125, 0.001, 0.040), low_cut=180.0, high_cut=3400.0, order=2.2)
    save_ogg(s_dodge, "sfx_dodge_whoosh.ogg", peak_db=-3.0)

    # 7. Frappe sèche : claquement géométrique net (125 ms)
    s_str = fft_filter(trim_and_fade(slash1, 0.125, 0.001, 0.038), low_cut=160.0, high_cut=5000.0, order=2.0)
    save_ogg(s_str, "sfx_strike_dry.ogg", peak_db=-2.0)

    # 8. Parade nette, grave et noble (transitoires métalliques adoucies, 240 ms)
    s_parry = fft_filter(trim_and_fade(parry, 0.24, 0.003, 0.105), low_cut=180.0, high_cut=2650.0, order=2.8)
    s_parry += fft_filter(karplus_taut_string(110.0, 0.24, damping=0.980, seed=41), low_cut=65.0, high_cut=620.0) * 0.42
    save_ogg(trim_and_fade(s_parry, 0.24, 0.003, 0.10), "sfx_parry_fifth.ogg", peak_db=-3.0)

    # 9. Saisie [ − ] : déclic optique sec (85 ms)
    s_grab = fft_filter(trim_and_fade(mech, 0.085, 0.001, 0.028), low_cut=320.0, high_cut=4200.0, order=2.2)
    save_ogg(s_grab, "sfx_piece_grab.ogg", peak_db=-3.0)

    # 10. Lancer [ − ] : détente sèche de flèche vectorielle (140 ms)
    s_throw = fft_filter(trim_and_fade(imp, 0.14, 0.001, 0.045), low_cut=200.0, high_cut=4600.0, order=2.0)
    save_ogg(s_throw, "sfx_piece_throw.ogg", peak_db=-2.4)

    # 11. Inversion '−' : claquement de phase sec, grave et noble (transitoires adoucies, 350 ms)
    p_cut = fft_filter(trim_and_fade(pol, 0.35, 0.003, 0.12), low_cut=65.0, high_cut=2350.0, order=2.8)
    st_inv = fft_filter(karplus_taut_string(55.0, 0.35, damping=0.989, seed=44), low_cut=36.0, high_cut=540.0)
    save_ogg(trim_and_fade(p_cut * 0.72 + st_inv * 0.78, 0.35, 0.003, 0.11), "sfx_minus_invert.ogg", peak_db=-2.8)

    # 12. Télégraphe Cercle-Faucheur : déclic de compas sec (120 ms)
    s_tel = fft_filter(trim_and_fade(mech, 0.12, 0.001, 0.04), low_cut=480.0, high_cut=3400.0, order=2.4)
    save_ogg(s_tel, "sfx_reaper_telegraph.ogg", peak_db=-4.2)

    # 13. Tir tangent sec (145 ms)
    s_fire = fft_filter(trim_and_fade(slash2, 0.145, 0.001, 0.045), low_cut=240.0, high_cut=4600.0, order=2.0)
    save_ogg(s_fire, "sfx_reaper_fire.ogg", peak_db=-2.6)

    # 14. Fracture Cercle-Faucheur (440 ms)
    s_shat = fft_filter(trim_and_fade(annih, 0.44, 0.002, 0.15), low_cut=40.0, high_cut=4000.0, order=2.2)
    save_ogg(s_shat, "sfx_reaper_shatter.ogg", peak_db=-1.8)

    # 15. Impact reçu : claquement de corde grave (170 ms)
    s_hurt = fft_filter(trim_and_fade(hit_h, 0.17, 0.001, 0.055), low_cut=45.0, high_cut=1800.0, order=2.5)
    save_ogg(s_hurt, "sfx_hero_hurt.ogg", peak_db=-2.2)


def main() -> None:
    build_explore_ambience()
    build_duel_math_loop()
    build_tactile_sfx_bank()
    print("Generated tactile dry Animation-vs-Math audio bank cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
