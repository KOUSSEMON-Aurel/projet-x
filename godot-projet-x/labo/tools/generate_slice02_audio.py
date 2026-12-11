#!/usr/bin/env python3
"""
Générateur hors-ligne (pré-rendu une seule fois -> 0 % CPU en jeu) de la bande-son
mathématique sèche et des bruitages optiques de Labo_Slice02 (.ogg 48 kHz stéréo).

Identité sonore :
- Zéro piano mou, zéro synthé sinus brut, zéro grognement guttural.
- Intonation juste autour de Ré (D2=73.416 Hz, D3=146.832 Hz, D4=293.665 Hz, D5=587.330 Hz)
  avec rapports purs 2:1 (octave), 3:2 (quinte juste) et 10:12:15 (triade mineure juste D-F-A).
- Impulsions sèches façon horlogerie optique, résonateurs verre/céramique amortis et
  chambre sombre courte (boucles parfaitement sans couture).
"""
import math
import os
import subprocess
import tempfile
import wave
import numpy as np

SR = 48000
OUT_DIR = "/home/aurel/GAME/godot-projet-x/labo/assets/audio"
os.makedirs(OUT_DIR, exist_ok=True)

D2 = 73.41619
D3 = D2 * 2.0        # 146.832 Hz (2:1)
F3 = D3 * (12.0 / 10.0)  # 176.199 Hz (12:10)
A3 = D3 * (15.0 / 10.0)  # 220.249 Hz (3:2 / 15:10)
D4 = D3 * 2.0        # 293.665 Hz
F4 = D4 * (12.0 / 10.0)  # 352.398 Hz
A4 = D4 * (15.0 / 10.0)  # 440.497 Hz
D5 = D4 * 2.0        # 587.330 Hz
F5 = D5 * (12.0 / 10.0)  # 704.795 Hz
A5 = D5 * (15.0 / 10.0)  # 880.994 Hz
D6 = D5 * 2.0        # 1174.660 Hz


def save_ogg(stereo: np.ndarray, filename: str, peak_db: float = -2.0) -> None:
    """Normalise proprement et encode en Vorbis .ogg 48 kHz stéréo."""
    arr = np.asarray(stereo, dtype=np.float64)
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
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


def add_wrapped(buf: np.ndarray, sig: np.ndarray, start_idx: int, pan: float = 0.0, gain: float = 1.0, wrap: bool = True) -> None:
    """Mixe un son mono/stéréo dans un buffer stéréo, avec rebouclage propre pour loops."""
    n_buf = buf.shape[0]
    n_sig = sig.shape[0]
    if sig.ndim == 1:
        g_l = gain * math.cos((pan + 1.0) * math.pi * 0.25)
        g_r = gain * math.sin((pan + 1.0) * math.pi * 0.25)
        st = np.stack([sig * g_l, sig * g_r], axis=1)
    else:
        st = sig * gain

    if wrap:
        idx = (np.arange(n_sig) + start_idx) % n_buf
        np.add.at(buf, idx, st)
    else:
        s0 = max(0, start_idx)
        e0 = min(n_buf, start_idx + n_sig)
        if e0 > s0:
            buf[s0:e0] += st[(s0 - start_idx):(e0 - start_idx)]


def optical_pluck(freq: float, dur: float, decay: float, brightness: float = 0.65, seed: int = 1) -> np.ndarray:
    """Résonateur mathématique sec (impulsion filtrée + partiels harmoniques amortis rapidement)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)

    # Attaque sèche micro-transitoire (4 ms)
    click_env = np.exp(-t / 0.0022)
    click = rng.normal(0.0, 1.0, n) * click_env * 0.22 * brightness
    # Lissage léger du transitoire
    click = np.convolve(click, np.array([0.2, 0.3, 0.3, 0.2]), mode="same")

    # Partiels purs amortis (fondamentale + 2:1 + 3:1 + léger 4.02 optique)
    sig = (
        1.00 * np.sin(2.0 * math.pi * freq * t) * np.exp(-t / decay)
        + 0.36 * brightness * np.sin(2.0 * math.pi * freq * 2.0 * t + 0.3) * np.exp(-t / (decay * 0.48))
        + 0.16 * brightness * np.sin(2.0 * math.pi * freq * 3.0 * t + 0.7) * np.exp(-t / (decay * 0.25))
        + 0.08 * brightness * np.sin(2.0 * math.pi * freq * 4.015 * t) * np.exp(-t / (decay * 0.14))
    )
    attack = np.clip(t / 0.0025, 0.0, 1.0)
    fade_out = np.clip((dur - t) / 0.015, 0.0, 1.0)
    return (sig * attack + click) * fade_out


def optical_tick(freq: float = 2400.0, dur: float = 0.055, seed: int = 7) -> np.ndarray:
    """Tic d'astrolabe sec (céramique / métal optique précis)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)
    noise = rng.normal(0.0, 1.0, n) * np.exp(-t / 0.0018) * 0.35
    body = (
        0.85 * np.sin(2.0 * math.pi * freq * t) * np.exp(-t / 0.007)
        + 0.45 * np.sin(2.0 * math.pi * freq * 1.5 * t) * np.exp(-t / 0.0045)
        + 0.25 * np.sin(2.0 * math.pi * freq * 2.74 * t) * np.exp(-t / 0.003)
    )
    return (body + noise) * np.clip(t / 0.0006, 0.0, 1.0)


def sub_pulse(freq: float = D2, dur: float = 0.24) -> np.ndarray:
    """Impulsion grave sèche à chute rapide (punch mathématique sans bave)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    # Pitch drop subtil 1.85x -> 1.0x en 18 ms
    inst_f = freq * (1.0 + 0.85 * np.exp(-t / 0.014))
    phase = 2.0 * math.pi * np.cumsum(inst_f) / SR
    env = np.exp(-t / 0.068) * np.clip(t / 0.002, 0.0, 1.0)
    sub = np.sin(phase) * env + 0.18 * np.sin(phase * 2.0) * np.exp(-t / 0.025)
    return sub * np.clip((dur - t) / 0.012, 0.0, 1.0)


def dark_chamber_reverb(stereo: np.ndarray, wrap: bool = False, wet: float = 0.24) -> np.ndarray:
    """Courte réverbération de chambre obsidienne stéréo multi-taps, zéro boue."""
    out = stereo.copy()
    taps = [
        (0.041, 0.24, 0.16),
        (0.079, 0.15, 0.21),
        (0.137, 0.14, 0.11),
        (0.211, 0.09, 0.12),
        (0.313, 0.06, 0.05),
    ]
    n = stereo.shape[0]
    wet_buf = np.zeros_like(stereo)
    for delay_s, gl, gr in taps:
        d = int(delay_s * SR)
        if wrap:
            wet_buf[:, 0] += np.roll(stereo[:, 0], d) * gl
            wet_buf[:, 1] += np.roll(stereo[:, 1], d) * gr
        elif d < n:
            wet_buf[d:, 0] += stereo[:-d, 0] * gl
            wet_buf[d:, 1] += stereo[:-d, 1] * gr
    # Passe-bas doux sur la queue de chambre pour garder l'aigu sec et propre
    kernel = np.array([0.12, 0.24, 0.28, 0.24, 0.12])
    wet_buf[:, 0] = np.convolve(wet_buf[:, 0], kernel, mode="same")
    wet_buf[:, 1] = np.convolve(wet_buf[:, 1], kernel, mode="same")
    return out * (1.0 - wet * 0.25) + wet_buf * wet


def build_explore_ambience() -> None:
    """12.0 s boucle d'exploration sombre et minimaliste (grave discret + pulsations 2:1 & 3:2)."""
    dur = 12.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    buf = np.zeros((n, 2), dtype=np.float64)

    # Drone grave profond parfaitement périodique sur 12.0 s (zéro clic de boucle)
    # On arrondit les fréquences au multiple exact de 1/12 Hz pour continuité de phase parfaite !
    def snap(f: float) -> float:
        return round(f * dur) / dur

    lfo_l = 0.72 + 0.28 * np.sin(2.0 * math.pi * (1.0 / dur) * t)
    lfo_r = 0.72 + 0.28 * np.sin(2.0 * math.pi * (1.0 / dur) * t + math.pi * 0.45)

    f_d1 = snap(D2 * 0.5)
    f_d2 = snap(D2)
    f_a2 = snap(D2 * 1.5)
    f_d3 = snap(D3)

    drone_l = (
        0.34 * np.sin(2.0 * math.pi * f_d1 * t)
        + 0.28 * np.sin(2.0 * math.pi * f_d2 * t) * lfo_l
        + 0.11 * np.sin(2.0 * math.pi * f_a2 * t + 0.4) * lfo_r
        + 0.04 * np.sin(2.0 * math.pi * f_d3 * t + 0.9) * lfo_l
    )
    drone_r = (
        0.34 * np.sin(2.0 * math.pi * f_d1 * t + 0.08)
        + 0.28 * np.sin(2.0 * math.pi * f_d2 * t + 0.15) * lfo_r
        + 0.11 * np.sin(2.0 * math.pi * f_a2 * t + 0.65) * lfo_l
        + 0.04 * np.sin(2.0 * math.pi * f_d3 * t + 1.2) * lfo_r
    )
    buf[:, 0] += drone_l * 0.48
    buf[:, 1] += drone_r * 0.48

    # Pulsations espacées en rapport 3:2 (toutes les 2.0 s et 3.0 s dans 12.0 s)
    notes_2s = [D4, A4, F4, D5, A4, F4]
    for i, f in enumerate(notes_2s):
        p = optical_pluck(f, dur=1.4, decay=0.45, brightness=0.38, seed=10 + i)
        add_wrapped(buf, p, int(i * 2.0 * SR), pan=-0.35 if i % 2 == 0 else 0.35, gain=0.22, wrap=True)

    for j in range(4):
        tk = optical_tick(freq=1760.0 if j % 2 == 0 else 2349.3, dur=0.06, seed=30 + j)
        add_wrapped(buf, tk, int((j * 3.0 + 0.5) * SR), pan=0.28 if j % 2 == 0 else -0.28, gain=0.14, wrap=True)

    buf = dark_chamber_reverb(buf, wrap=True, wet=0.34)
    save_ogg(buf, "explore_void_ambience.ogg", peak_db=-6.5)


def build_duel_math_loop() -> None:
    """12.0 s boucle de duel tendue à 120 BPM (rapports rythmiques 2:1, 3:2, 10:12:15)."""
    dur = 12.0  # 24 temps exacts à 120 BPM (0.5 s / temps)
    n = int(SR * dur)
    buf = np.zeros((n, 2), dtype=np.float64)

    # 1. Socle 2:1 (impulsion grave tous les 0.5 s + contre-impulsion sèche à 0.25 s)
    sp_strong = sub_pulse(D2, dur=0.22)
    sp_soft = sub_pulse(D2 * 1.5, dur=0.15)
    tk_half = optical_tick(freq=2936.6, dur=0.045, seed=101)
    for beat in range(24):
        t0 = beat * 0.5
        accent = 0.62 if (beat % 4 == 0) else (0.48 if (beat % 2 == 0) else 0.34)
        add_wrapped(buf, sp_strong if beat % 2 == 0 else sp_soft, int(t0 * SR), pan=0.0, gain=accent, wrap=True)
        # Subdivision 2:1
        add_wrapped(buf, tk_half, int((t0 + 0.25) * SR), pan=-0.22 if beat % 2 == 0 else 0.22, gain=0.19, wrap=True)

    # 2. Polyrythmie 3:2 (3 impulsions optiques sèches pour 2 temps = toutes les 1/3 s)
    tk_tri_a = optical_tick(freq=2202.5, dur=0.04, seed=201)
    tk_tri_b = optical_tick(freq=3303.7, dur=0.035, seed=202)
    for k in range(36):
        t_tri = k * (1.0 / 3.0)
        is_accent = (k % 3 == 0)
        # Entre en intensité sur la seconde moitié pour créer la montée de tension
        dyn = 0.24 if k >= 18 else 0.16
        add_wrapped(
            buf,
            tk_tri_a if is_accent else tk_tri_b,
            int(round(t_tri * SR)),
            pan=0.42 if (k % 2 == 0) else -0.42,
            gain=dyn * (1.2 if is_accent else 0.72),
            wrap=True,
        )

    # 3. Motif harmonique sec 10:12:15 (D - F - A en intonation juste)
    motif_a = [D3, F3, A3, D4, A3, F3, D4, F4]
    motif_b = [D3, A3, F4, D5, A4, F4, D4, A3]
    for step in range(48):  # croches (0.25 s)
        t_st = step * 0.25
        bar = step // 8
        seq = motif_b if bar >= 3 else motif_a
        freq = seq[step % len(seq)]
        # Laisse respirer certains pas pour garder une pulsation chirurgicale
        if step % 8 in (3, 7) and bar < 3:
            continue
        pl = optical_pluck(freq, dur=0.22, decay=0.085, brightness=0.72 if bar >= 3 else 0.56, seed=300 + step)
        g = 0.34 if (step % 4 == 0) else 0.23
        add_wrapped(buf, pl, int(t_st * SR), pan=-0.28 if (step % 2 == 0) else 0.28, gain=g, wrap=True)

    # 4. Accords 10:12:15 courts sur les temps forts des mesures 3 et 6
    for hit_t, oct_mult in [(4.0, 1.0), (10.0, 1.0), (11.5, 2.0)]:
        for idx, f in enumerate([D4 * oct_mult, F4 * oct_mult, A4 * oct_mult]):
            ch = optical_pluck(f, dur=0.55, decay=0.19, brightness=0.68, seed=500 + idx)
            add_wrapped(buf, ch, int(hit_t * SR), pan=(idx - 1) * 0.35, gain=0.18, wrap=True)

    buf = dark_chamber_reverb(buf, wrap=True, wet=0.18)
    save_ogg(buf, "duel_math_loop.ogg", peak_db=-3.5)


def build_sfx_bank() -> None:
    # 1. Pas / contact point doré
    s_foot = optical_tick(freq=1950.0, dur=0.05, seed=11) * 0.75 + sub_pulse(D3, dur=0.05) * 0.35
    save_ogg(s_foot, "sfx_foot_point.ogg", peak_db=-5.0)

    # 2. Saut (impulsion 2:1 montante rapide)
    n = int(SR * 0.13)
    t = np.arange(n) / SR
    f_sw = D4 * (1.0 + 1.0 * (1.0 - np.exp(-t / 0.032)))
    s_jump = np.sin(2.0 * math.pi * np.cumsum(f_sw) / SR) * np.exp(-t / 0.042) * np.clip(t / 0.002, 0.0, 1.0)
    s_jump += optical_tick(freq=2640.0, dur=0.13, seed=12) * 0.35
    save_ogg(s_jump, "sfx_jump_launch.ogg", peak_db=-3.0)

    # 3. Atterrissage double onde concentrique
    s_land = np.zeros(int(SR * 0.22))
    s_land[: int(SR * 0.20)] += sub_pulse(D2 * 1.2, dur=0.20) * 0.85
    s_land[: int(SR * 0.22)] += optical_pluck(A4, dur=0.22, decay=0.06, brightness=0.55, seed=13) * 0.32
    save_ogg(s_land, "sfx_land_wave.ogg", peak_db=-2.5)

    # 4. Esquive sèche (lame d'air filtrée + harmonique courte)
    n = int(SR * 0.16)
    t = np.arange(n) / SR
    rng = np.random.default_rng(14)
    wh = rng.normal(0.0, 1.0, n)
    # Passe-bande doux par différence de moyennes mobiles
    k1 = np.ones(5) / 5.0
    k2 = np.ones(23) / 23.0
    air = (np.convolve(wh, k1, mode="same") - np.convolve(wh, k2, mode="same")) * np.sin(math.pi * t / 0.16) ** 1.4
    edge = np.sin(2.0 * math.pi * np.cumsum(A4 * (1.6 - 0.7 * t / 0.16)) / SR) * np.exp(-t / 0.045) * 0.28
    save_ogg(air * 0.9 + edge, "sfx_dodge_whoosh.ogg", peak_db=-3.0)

    # 5. Frappe sèche géométrique
    n = int(SR * 0.15)
    t = np.arange(n) / SR
    s_str = (
        optical_tick(freq=3150.0, dur=0.15, seed=15) * 0.75
        + optical_pluck(D4, dur=0.15, decay=0.038, brightness=0.85, seed=16) * 0.72
        + sub_pulse(D2 * 1.5, dur=0.15) * 0.42
    )
    save_ogg(s_str, "sfx_strike_dry.ogg", peak_db=-2.0)

    # 6. Parade cristalline en quinte juste (3:2 = D5 + A5 + D6)
    n = int(SR * 0.42)
    buf = np.zeros((n, 2))
    add_wrapped(buf, optical_tick(freq=4200.0, dur=0.06, seed=17), 0, pan=0.0, gain=0.65, wrap=False)
    add_wrapped(buf, optical_pluck(D5, dur=0.40, decay=0.15, brightness=0.90, seed=18), 0, pan=-0.22, gain=0.72, wrap=False)
    add_wrapped(buf, optical_pluck(A5, dur=0.40, decay=0.17, brightness=0.92, seed=19), int(0.012 * SR), pan=0.22, gain=0.68, wrap=False)
    add_wrapped(buf, optical_pluck(D6, dur=0.35, decay=0.11, brightness=0.75, seed=20), int(0.022 * SR), pan=0.0, gain=0.36, wrap=False)
    buf = dark_chamber_reverb(buf, wrap=False, wet=0.22)
    save_ogg(buf, "sfx_parry_fifth.ogg", peak_db=-1.5)

    # 7. Saisie pièce '−' (verrouillage optique 3:2)
    n = int(SR * 0.16)
    buf = np.zeros((n, 2))
    add_wrapped(buf, optical_pluck(D5, dur=0.10, decay=0.032, brightness=0.75, seed=21), 0, pan=-0.15, gain=0.7, wrap=False)
    add_wrapped(buf, optical_pluck(A5, dur=0.12, decay=0.045, brightness=0.80, seed=22), int(0.035 * SR), pan=0.15, gain=0.65, wrap=False)
    save_ogg(buf, "sfx_piece_grab.ogg", peak_db=-3.0)

    # 8. Lancer pièce '−'
    n = int(SR * 0.20)
    t = np.arange(n) / SR
    f_l = A4 * (0.85 + 1.35 * (1.0 - np.exp(-t / 0.04)))
    s_th = np.sin(2.0 * math.pi * np.cumsum(f_l) / SR) * np.exp(-t / 0.065) * 0.55
    s_th += optical_pluck(D5, dur=0.20, decay=0.06, brightness=0.85, seed=23) * 0.65
    save_ogg(s_th, "sfx_piece_throw.ogg", peak_db=-2.5)

    # 9. Inversion '−' (court-circuit mathématique spectaculaire)
    n = int(SR * 0.48)
    buf = np.zeros((n, 2))
    add_wrapped(buf, sub_pulse(D2, dur=0.26), 0, pan=0.0, gain=0.85, wrap=False)
    for i, f in enumerate([A5, F5, D5, A4, D5]):
        add_wrapped(buf, optical_pluck(f, dur=0.32, decay=0.12, brightness=0.92, seed=30 + i), int(i * 0.032 * SR), pan=(i - 2) * 0.25, gain=0.48, wrap=False)
    buf = dark_chamber_reverb(buf, wrap=False, wet=0.25)
    save_ogg(buf, "sfx_minus_invert.ogg", peak_db=-1.5)

    # 10. Télégraphe Cercle-Faucheur (3 micro-tics optiques montants en verrouillage)
    n = int(SR * 0.28)
    buf = np.zeros((n, 2))
    for i, (ts, fq) in enumerate([(0.0, A4 * 2.0), (0.085, D5 * 2.0), (0.155, F5 * 2.0)]):
        add_wrapped(buf, optical_tick(freq=fq, dur=0.06, seed=40 + i), int(ts * SR), pan=0.0, gain=0.5 + i * 0.2, wrap=False)
    save_ogg(buf, "sfx_reaper_telegraph.ogg", peak_db=-3.5)

    # 11. Tir tangent Cercle-Faucheur
    n = int(SR * 0.18)
    t = np.arange(n) / SR
    f_rf = D5 * (1.8 * np.exp(-t / 0.025) + 0.55)
    s_rf = np.sin(2.0 * math.pi * np.cumsum(f_rf) / SR) * np.exp(-t / 0.055) * 0.62
    s_rf += optical_tick(freq=3600.0, dur=0.18, seed=45) * 0.58
    save_ogg(s_rf, "sfx_reaper_fire.ogg", peak_db=-2.5)

    # 12. Fracture / destruction Cercle-Faucheur (cristallin, zéro râle vocal)
    n = int(SR * 0.62)
    buf = np.zeros((n, 2))
    add_wrapped(buf, sub_pulse(D2 * 0.85, dur=0.32), 0, pan=0.0, gain=0.82, wrap=False)
    for i, f in enumerate([D5, A5, F5, D6, A4, F4]):
        add_wrapped(buf, optical_pluck(f, dur=0.45, decay=0.16, brightness=0.88, seed=60 + i), int(i * 0.028 * SR), pan=((i % 2) * 2 - 1) * 0.45, gain=0.38, wrap=False)
    buf = dark_chamber_reverb(buf, wrap=False, wet=0.30)
    save_ogg(buf, "sfx_reaper_shatter.ogg", peak_db=-1.8)

    # 13. Impact reçu par le héros
    n = int(SR * 0.22)
    s_hu = sub_pulse(D2 * 0.92, dur=0.20) * 0.85
    s_hu += optical_pluck(F3 * 1.06, dur=0.20, decay=0.06, brightness=0.75, seed=70) * 0.45
    save_ogg(s_hu, "sfx_hero_hurt.ogg", peak_db=-2.5)


def main() -> None:
    build_explore_ambience()
    build_duel_math_loop()
    build_sfx_bank()
    print("Generated all 15 mathematical audio files cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
