#!/usr/bin/env python3
"""
Refonte Audio Labo_Slice02 — Habillage sombre, tendu, sec et cinématographique (.ogg 48 kHz).
- ZÉRO blip/bloop rétro, ZÉRO xylophone/bulle, ZÉRO bip sinusoïdal répétitif, ZÉRO piano mou V1.
- S'appuie sur les textures organiques/acoustiques CC0 propres du dépôt + filtrage passe-bas/passe-bande
  chirurgical, nappes sub-graves respirantes et percussions mates sèches pré-rendues une seule fois.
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
    """Décode un fichier .ogg CC0 du dépôt en float64 stéréo 48 kHz."""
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
    # Anti-DC + normalisation douce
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
    """Filtre passe-bande/passe-bas doux à pente propre dans le domaine fréquentiel."""
    n = stereo.shape[0]
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    mask = np.ones_like(freqs)
    if low_cut > 1.0:
        mask *= 1.0 / np.sqrt(1.0 + (low_cut / np.maximum(freqs, 1e-3)) ** (2.0 * order))
    if high_cut < SR * 0.49:
        mask *= 1.0 / np.sqrt(1.0 + (freqs / high_cut) ** (2.0 * order))
    out = np.empty_like(stereo)
    for ch in range(stereo.shape[1]):
        spec = np.fft.rfft(stereo[:, ch])
        out[:, ch] = np.fft.irfft(spec * mask, n=n)
    return out


def resample_pitch(stereo: np.ndarray, rate_mult: float) -> np.ndarray:
    n_in = stereo.shape[0]
    n_out = max(8, int(round(n_in / rate_mult)))
    x_old = np.linspace(0.0, 1.0, n_in, endpoint=False)
    x_new = np.linspace(0.0, 1.0, n_out, endpoint=False)
    out = np.zeros((n_out, 2), dtype=np.float64)
    out[:, 0] = np.interp(x_new, x_old, stereo[:, 0])
    out[:, 1] = np.interp(x_new, x_old, stereo[:, 1])
    return out


def trim_and_fade(stereo: np.ndarray, max_dur: float, fade_in_s: float = 0.003, fade_out_s: float = 0.025) -> np.ndarray:
    n = min(stereo.shape[0], int(SR * max_dur))
    out = stereo[:n].copy()
    fi = min(n, max(1, int(SR * fade_in_s)))
    fo = min(n, max(1, int(SR * fade_out_s)))
    out[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    out[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    return out


def seamless_bed_from_cc0(src: np.ndarray, target_dur: float) -> np.ndarray:
    """Crée un lit atmosphérique 100 % sans couture de target_dur secondes par fondu croisé."""
    n = int(SR * target_dur)
    # Répète la source si nécessaire
    reps = int(math.ceil((n + SR * 2) / float(src.shape[0]))) + 1
    tiled = np.tile(src, (reps, 1))
    xf = int(SR * 1.8)
    main = tiled[:n].copy()
    tail = tiled[n : n + xf].copy()
    w = np.linspace(0.0, 1.0, xf)[:, None]
    main[:xf] = main[:xf] * w + tail * (1.0 - w)
    return main


def add_wrapped(buf: np.ndarray, sig: np.ndarray, start_idx: int, pan: float = 0.0, gain: float = 1.0) -> None:
    n_buf = buf.shape[0]
    n_sig = sig.shape[0]
    g_l = gain * math.cos((pan + 1.0) * math.pi * 0.25)
    g_r = gain * math.sin((pan + 1.0) * math.pi * 0.25)
    st = np.stack([sig[:, 0] * g_l, sig[:, 1] * g_r], axis=1)
    idx = (np.arange(n_sig) + start_idx) % n_buf
    np.add.at(buf, idx, st)


def muted_sub_thud(freq: float = 52.0, dur: float = 0.24) -> np.ndarray:
    """Frappe sub-grave sourde et tendue (aucun timbre aigu ni synthé)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    inst_f = freq * (1.0 + 1.15 * np.exp(-t / 0.016))
    phase = 2.0 * math.pi * np.cumsum(inst_f) / SR
    env = np.exp(-t / 0.068) * np.clip(t / 0.003, 0.0, 1.0) * np.clip((dur - t) / 0.015, 0.0, 1.0)
    mono = np.tanh(np.sin(phase) * 1.45) * env
    st = np.stack([mono, mono], axis=1)
    return fft_filter(st, low_cut=24.0, high_cut=210.0, order=2.5)


def build_explore_ambience() -> None:
    """16.0 s : bourdonnement sub-grave profond respirant + rares résonances organiques lointaines (zéro bip)."""
    dur = 16.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR

    # Base organique CC0 ultra-sombre filtrée passe-bas (< 320 Hz)
    origin_src = load_ogg("ambience/origin_pad.ogg")
    bed = seamless_bed_from_cc0(origin_src, dur)
    bed = fft_filter(bed, low_cut=28.0, high_cut=310.0, order=2.5)

    # Respiration lente sur 16 s + sub-grave organique chaud (A1 ~ 55 Hz calé sur période exacte)
    f_sub = round(55.0 * dur) / dur
    f_fifth = round(82.5 * dur) / dur
    breath_l = 0.65 + 0.35 * np.sin(2.0 * math.pi * (1.0 / dur) * t)
    breath_r = 0.65 + 0.35 * np.sin(2.0 * math.pi * (1.0 / dur) * t + 0.9)
    sub = np.zeros((n, 2), dtype=np.float64)
    sub[:, 0] = (0.55 * np.sin(2.0 * math.pi * f_sub * t) + 0.16 * np.sin(2.0 * math.pi * f_fifth * t)) * breath_l
    sub[:, 1] = (0.55 * np.sin(2.0 * math.pi * f_sub * t + 0.12) + 0.16 * np.sin(2.0 * math.pi * f_fifth * t + 0.3)) * breath_r

    # 2 rares résonances caverneuses lointaines issues d'impacts CC0 très amortis
    slam_raw = load_ogg("sfx/boss_slam.ogg")
    distant_res = fft_filter(resample_pitch(slam_raw, 0.55), low_cut=45.0, high_cut=240.0, order=2.0)
    distant_res = trim_and_fade(distant_res, 2.2, 0.08, 0.9)

    buf = bed * 0.72 + sub * 0.36
    add_wrapped(buf, distant_res, int(3.0 * SR), pan=-0.35, gain=0.18)
    add_wrapped(buf, distant_res, int(11.0 * SR), pan=0.35, gain=0.14)

    save_ogg(buf, "explore_void_ambience.ogg", peak_db=-6.0)


def build_duel_math_loop() -> None:
    """12.0 s à 120 BPM : tension sombre et sèche (percussion mate + basse sourde 2:1 / 3:2, zéro blip)."""
    dur = 12.0  # 24 temps exacts à 120 BPM (0.5 s / temps)
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. Nappe sombre tendue issue de boss_phase3_layer.ogg très filtrée (< 380 Hz)
    p3_src = load_ogg("ambience/boss_phase3_layer.ogg")
    dark_bed = seamless_bed_from_cc0(p3_src, dur)
    dark_bed = fft_filter(dark_bed, low_cut=35.0, high_cut=360.0, order=2.5)
    buf = dark_bed * 0.42

    # 2. Percussions mates acoustiques extraites des CC0 (zéro son de bulle/xylophone)
    wall_raw = load_ogg("sfx/wall_slam.ogg")
    mech_raw = load_ogg("sfx/mechanism_shift.ogg")
    hit_l_raw = load_ogg("sfx/hit_light.ogg")

    matte_kick = fft_filter(trim_and_fade(wall_raw, 0.16, 0.002, 0.05), low_cut=30.0, high_cut=260.0, order=2.5)
    sub_thud_hi = muted_sub_thud(55.0, 0.22)
    sub_thud_lo = muted_sub_thud(49.0, 0.22)
    # Clic mécanique mat sec (band-pass 450..1650 Hz, très court 45 ms)
    dry_click_a = fft_filter(trim_and_fade(mech_raw, 0.055, 0.001, 0.025), low_cut=420.0, high_cut=1650.0, order=2.5)
    dry_click_b = fft_filter(trim_and_fade(hit_l_raw, 0.045, 0.001, 0.020), low_cut=520.0, high_cut=1900.0, order=2.5)

    # 3. Pulsation 2:1 (temps forts sourds tous les 0.5 s + contre-temps sec à 0.25 s)
    for beat in range(24):
        t0 = beat * 0.5
        bar = beat // 4
        is_down = (beat % 4 == 0)
        is_alt = (beat % 2 == 0)
        thud = sub_thud_lo if (bar == 2 or bar == 5) else sub_thud_hi
        add_wrapped(buf, thud, int(t0 * SR), pan=0.0, gain=0.72 if is_down else (0.50 if is_alt else 0.32))
        if is_alt:
            add_wrapped(buf, matte_kick, int(t0 * SR), pan=0.0, gain=0.42 if is_down else 0.26)
        # Contre-temps mat sec 2:1
        add_wrapped(buf, dry_click_b, int((t0 + 0.25) * SR), pan=-0.20 if is_alt else 0.20, gain=0.22)

    # 4. Tension rythmique 3:2 sèche (clics mécaniques mats sans hauteur mélodique rétro)
    for k in range(36):
        t_tri = k * (1.0 / 3.0)
        dyn = 0.24 if k >= 18 else 0.14
        if k % 3 == 0:
            add_wrapped(buf, dry_click_a, int(round(t_tri * SR)), pan=0.32 if (k % 2 == 0) else -0.32, gain=dyn * 1.15)
        elif k >= 12:
            add_wrapped(buf, dry_click_b, int(round(t_tri * SR)), pan=-0.28 if (k % 2 == 0) else 0.28, gain=dyn * 0.65)

    # 5. Basse grave pulsée sombre (55 Hz -> 65.4 Hz -> 55 Hz -> 49 Hz, passe-bas strict 185 Hz)
    bass_freqs = [55.0, 55.0, 65.41, 55.0, 49.0, 55.0]
    bass = np.zeros((n, 2), dtype=np.float64)
    for step in range(48):  # croches 0.25 s
        if step % 4 == 3:
            continue
        t_st = step * 0.25
        bar = step // 8
        bf = bass_freqs[bar % len(bass_freqs)]
        ns = int(SR * 0.22)
        ts = np.arange(ns) / SR
        env = np.exp(-ts / 0.085) * np.clip(ts / 0.004, 0.0, 1.0) * np.clip((0.22 - ts) / 0.015, 0.0, 1.0)
        wave_b = (0.78 * np.sin(2.0 * math.pi * bf * ts) + 0.28 * np.sin(2.0 * math.pi * bf * 2.0 * ts)) * env
        st_b = np.stack([wave_b, wave_b], axis=1)
        add_wrapped(bass, st_b, int(t_st * SR), pan=0.0, gain=0.45 if (step % 4 == 0) else 0.28)
    bass = fft_filter(bass, low_cut=28.0, high_cut=185.0, order=3.0)
    buf += bass * 0.65

    save_ogg(buf, "duel_math_loop.ogg", peak_db=-3.0)


def build_sfx_bank() -> None:
    hit_l = load_ogg("sfx/hit_light.ogg")
    hit_h = load_ogg("sfx/hit_heavy.ogg")
    dash = load_ogg("sfx/dash.ogg")
    slash1 = load_ogg("sfx/slash_1.ogg")
    slash2 = load_ogg("sfx/slash_2.ogg")
    parry = load_ogg("sfx/parry_clang.ogg")
    mech = load_ogg("sfx/mechanism_shift.ogg")
    imp = load_ogg("sfx/impulse_cast.ogg")
    pol = load_ogg("sfx/polarity_flip.ogg")
    wall = load_ogg("sfx/wall_slam.ogg")
    slam = load_ogg("sfx/boss_slam.ogg")
    annih = load_ogg("sfx/annihilation_zero.ogg")

    # 1. Pas sec discret (pierre/obsidienne mate)
    s_foot = fft_filter(trim_and_fade(hit_l, 0.055, 0.001, 0.025), low_cut=260.0, high_cut=1800.0, order=2.5)
    save_ogg(s_foot, "sfx_foot_point.ogg", peak_db=-7.5)

    # 2. Saut soufflé discret
    s_jump = fft_filter(trim_and_fade(resample_pitch(dash, 1.25), 0.11, 0.002, 0.04), low_cut=160.0, high_cut=3200.0, order=2.0)
    save_ogg(s_jump, "sfx_jump_launch.ogg", peak_db=-4.5)

    # 3. Atterrissage mat sourd
    s_land = fft_filter(trim_and_fade(wall, 0.16, 0.002, 0.06), low_cut=35.0, high_cut=680.0, order=2.2)
    save_ogg(s_land, "sfx_land_wave.ogg", peak_db=-3.5)

    # 4. Esquive soufflée mate (sans sifflement aigu)
    s_dodge = fft_filter(trim_and_fade(dash, 0.16, 0.002, 0.05), low_cut=120.0, high_cut=2600.0, order=2.2)
    save_ogg(s_dodge, "sfx_dodge_whoosh.ogg", peak_db=-3.0)

    # 5. Frappe sèche tendue
    s_str = fft_filter(trim_and_fade(slash1, 0.16, 0.001, 0.045), low_cut=110.0, high_cut=4800.0, order=2.0)
    save_ogg(s_str, "sfx_strike_dry.ogg", peak_db=-2.2)

    # 6. Parade cristalline brève, propre, NON agressive (parry_clang adouci sur les aigus durs)
    s_parry = fft_filter(trim_and_fade(parry, 0.30, 0.001, 0.12), low_cut=220.0, high_cut=4200.0, order=2.5)
    save_ogg(s_parry, "sfx_parry_fifth.ogg", peak_db=-2.0)

    # 7. Saisie pièce '−' (verrouillage mécanique sec)
    s_grab = fft_filter(trim_and_fade(mech, 0.13, 0.001, 0.04), low_cut=180.0, high_cut=3200.0, order=2.0)
    save_ogg(s_grab, "sfx_piece_grab.ogg", peak_db=-3.2)

    # 8. Lancer pièce '−'
    s_throw = fft_filter(trim_and_fade(imp, 0.18, 0.002, 0.05), low_cut=140.0, high_cut=4200.0, order=2.0)
    save_ogg(s_throw, "sfx_piece_throw.ogg", peak_db=-2.5)

    # 9. Inversion '−' (bascule grave + résonance sombre)
    p_cut = fft_filter(trim_and_fade(pol, 0.42, 0.002, 0.14), low_cut=60.0, high_cut=3400.0, order=2.2)
    sl_cut = fft_filter(trim_and_fade(slam, 0.30, 0.002, 0.10), low_cut=30.0, high_cut=260.0, order=2.5)
    n_inv = max(p_cut.shape[0], sl_cut.shape[0])
    s_inv = np.zeros((n_inv, 2), dtype=np.float64)
    s_inv[: p_cut.shape[0]] += p_cut * 0.85
    s_inv[: sl_cut.shape[0]] += sl_cut * 0.65
    save_ogg(s_inv, "sfx_minus_invert.ogg", peak_db=-1.8)

    # 10. Télégraphe Cercle-Faucheur (verrouillage optique sourd/sec, zéro bip d'alarme)
    s_tel = fft_filter(trim_and_fade(resample_pitch(mech, 1.32), 0.18, 0.002, 0.06), low_cut=320.0, high_cut=2600.0, order=2.2)
    save_ogg(s_tel, "sfx_reaper_telegraph.ogg", peak_db=-4.2)

    # 11. Tir tangent sec
    s_fire = fft_filter(trim_and_fade(slash2, 0.18, 0.001, 0.055), low_cut=180.0, high_cut=4400.0, order=2.0)
    save_ogg(s_fire, "sfx_reaper_fire.ogg", peak_db=-2.6)

    # 12. Fracture finale Cercle-Faucheur (lourd, sombre, cristallin)
    s_shat = fft_filter(trim_and_fade(annih, 0.54, 0.002, 0.18), low_cut=35.0, high_cut=3800.0, order=2.2)
    save_ogg(s_shat, "sfx_reaper_shatter.ogg", peak_db=-1.8)

    # 13. Impact lourd reçu
    s_hurt = fft_filter(trim_and_fade(hit_h, 0.22, 0.001, 0.07), low_cut=40.0, high_cut=1600.0, order=2.5)
    save_ogg(s_hurt, "sfx_hero_hurt.ogg", peak_db=-2.2)


def main() -> None:
    build_explore_ambience()
    build_duel_math_loop()
    build_sfx_bank()
    print("Regenerated dark cinematic organic-acoustic audio bank cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
