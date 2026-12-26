#!/usr/bin/env python3
"""Générateur studio hors-ligne de la bande-son stéréo 48 kHz (14m02s = 842.0 s)
pour Animation vs. Math — Édition Entité Astrolabe.

100 % autonome (zéro dépendance externe manquante), 100 % synchronisé sur les timestamps
exacts des 15 Actes de godot-projet-x/cinema_avm/acts/ :
  - Instruments riches : piano feutré chaud, nappes cordes/synthé stéréo filtrées,
    basse analogique, percussions taiko/kick/snare cinématiques
  - Voix expressives ('chirps' mélodiques) de e^(iπ), φ, δ, ζ
  - Foley & impacts calés à la frame : pops mathématiques, arrachage '=', sirène infinie '6 ÷ 0',
    parade 90° explosive, chocs d'épées, tirs Taylor & bouclier, pew-pew '= f(•)',
    super-rayons Titan, sub-drop Whiteout, fissures cristallines √(-n), arpège Hypersphère,
    pas colossaux de ℵ (Aleph) & cloche cristalline finale 'The + End'.
Exporte :
  - /tmp/avm_master_14m02.wav (16-bit 48 kHz pour muxing FFmpeg)
  - godot-projet-x/cinema_avm/audio/avm_master_14m02.ogg (pour lecture temps réel Godot)
"""
import math
import os
import subprocess
import sys
import wave
import numpy as np

SR = 48000
DURATION = 842.0
OUT_WAV = "/tmp/avm_master_14m02.wav"
OUT_OGG = "/home/aurel/GAME/godot-projet-x/cinema_avm/audio/avm_master_14m02.ogg"

CHAIN_LANDS = [
    (24.8, 1), (26.2, 1), (27.6, 1), (29.1, 1), (30.6, 1), (32.1, 1), (33.6, 1), (35.2, 1),
    (38.8, 1), (40.4, 1), (42.6, 2), (44.3, 2), (46.0, 2), (47.7, 2),
    (50.4, 20), (52.3, 20), (54.2, 20), (56.1, 20),
]


def add_stereo(bl: np.ndarray, br: np.ndarray, t_sec: float, sl: np.ndarray, sr: np.ndarray, gain: float = 1.0) -> None:
    i0 = int(round(t_sec * SR))
    if i0 >= len(bl):
        return
    if i0 < 0:
        sl = sl[-i0:]
        sr = sr[-i0:]
        i0 = 0
    i1 = min(len(bl), i0 + len(sl))
    m = i1 - i0
    if m <= 0:
        return
    bl[i0:i1] += sl[:m] * gain
    br[i0:i1] += sr[:m] * gain


def add_mono(bl: np.ndarray, br: np.ndarray, t_sec: float, sig: np.ndarray, gain: float = 1.0, pan: float = 0.0) -> None:
    p = max(-1.0, min(1.0, pan))
    gl = gain * math.sqrt(0.5 * (1.0 - p))
    gr = gain * math.sqrt(0.5 * (1.0 + p))
    add_stereo(bl, br, t_sec, sig * gl, sig * gr, 1.0)


def synth_felt_piano(freq: float, dur: float = 1.8, vel: float = 0.7) -> np.ndarray:
    """Piano feutré doux et chaleureux (harmoniques amorties + léger marteau)."""
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    att = np.minimum(1.0, t / 0.009)
    sig = (
        1.00 * np.sin(2.0 * np.pi * freq * t) * np.exp(-t * (1.8 / max(0.2, dur)))
        + 0.36 * vel * np.sin(2.0 * np.pi * freq * 2.001 * t) * np.exp(-t * (4.2 / max(0.2, dur)))
        + 0.14 * vel * np.sin(2.0 * np.pi * freq * 3.003 * t) * np.exp(-t * (8.5 / max(0.2, dur)))
        + 0.05 * vel * np.sin(2.0 * np.pi * freq * 4.006 * t) * np.exp(-t * 16.0)
    )
    # Soft felt hammer thump
    rng = np.random.default_rng(int(freq * 13))
    hammer = rng.standard_normal(min(n, int(0.015 * SR))).astype(np.float32) * np.exp(-np.arange(min(n, int(0.015 * SR))) / (0.004 * SR)) * 0.06
    sig[:len(hammer)] += hammer
    return (sig * att).astype(np.float32)


def synth_warm_pad(freqs: list[float], dur: float, attack: float = 1.2, release: float = 1.8, bright: float = 0.45) -> tuple[np.ndarray, np.ndarray]:
    """Ensemble cordes/pad stéréo doux et riche (détune analogique + modulation lente)."""
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    env = np.ones(n, dtype=np.float32)
    na = min(n // 2, int(attack * SR))
    nr = min(n // 2, int(release * SR))
    if na > 0:
        env[:na] = np.maximum(0.0, np.sin(np.linspace(0.0, np.pi * 0.5, na, dtype=np.float32))) ** 1.3
    if nr > 0:
        env[-nr:] = np.maximum(0.0, np.cos(np.linspace(0.0, np.pi * 0.5, nr, dtype=np.float32))) ** 1.3
    l = np.zeros(n, dtype=np.float32)
    r = np.zeros(n, dtype=np.float32)
    sc = 1.0 / max(1.0, math.sqrt(len(freqs)))
    for idx, f in enumerate(freqs):
        det = 1.0 + (0.0032 if idx % 2 == 0 else -0.0029)
        vib = 0.0035 * np.sin(2.0 * np.pi * (0.28 + idx * 0.07) * t)
        w1 = 2.0 * np.pi * f * t + vib
        w2 = 2.0 * np.pi * (f * det) * t - vib
        # Band-limited warm string-like stack
        s1 = np.sin(w1) + bright * 0.40 * np.sin(2.0 * w1) + bright * 0.18 * np.sin(3.0 * w1) + bright * 0.08 * np.sin(4.0 * w1)
        s2 = np.sin(w2) + bright * 0.38 * np.sin(2.0 * w2) + bright * 0.16 * np.sin(3.0 * w2) + bright * 0.07 * np.sin(4.0 * w2)
        l += s1 * sc
        r += s2 * sc
    return (l * env).astype(np.float32), (r * env).astype(np.float32)


def synth_chirp(f0: float, f1: float, dur: float = 0.14, bend: float = 1.0, dbl: bool = False) -> np.ndarray:
    """Voix expressive iconique de e^(iπ), φ, δ, ζ (gazouillis synthé mélodique !)."""
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    u = t / max(0.01, dur)
    if dbl:
        f_inst = f0 + (f1 - f0) * (np.maximum(0.0, np.sin(np.pi * u)) ** 1.2)
    else:
        f_inst = f0 + (f1 - f0) * (np.maximum(0.0, u) ** bend)
    ph = 2.0 * np.pi * np.cumsum(f_inst) / SR
    env = (np.maximum(0.0, np.sin(np.pi * u)) ** 0.75) * np.exp(-u * 1.4)
    sig = (np.sin(ph) + 0.28 * np.sin(2.0 * ph) + 0.08 * np.sin(3.0 * ph)) * env
    return sig.astype(np.float32)


def synth_math_pop(freq: float = 680.0, dur: float = 0.11) -> np.ndarray:
    """Pop mathématique sec et cristallin (apparition d'un nombre / opérateur)."""
    n = max(16, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f_inst = freq * (1.0 + 0.62 * np.exp(-t * 72.0))
    ph = 2.0 * np.pi * np.cumsum(f_inst) / SR
    env = np.exp(-t * 34.0) * np.minimum(1.0, t / 0.0018)
    return ((np.sin(ph) + 0.22 * np.sin(2.0 * ph)) * env).astype(np.float32)


def synth_pluck(freq: float, dur: float, bright: float = 0.5) -> np.ndarray:
    n = max(16, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    env = np.exp(-t * (5.5 / max(0.08, dur))) * np.minimum(1.0, t / 0.003)
    w = 2.0 * np.pi * freq * t
    sig = np.sin(w) + bright * 0.48 * np.sin(2.0 * w) * np.exp(-t * 10.0) + bright * 0.20 * np.sin(3.0 * w) * np.exp(-t * 18.0)
    return (sig * env).astype(np.float32)


def synth_kick(f0: float = 58.0, dur: float = 0.34, punch: float = 1.0) -> np.ndarray:
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    rng = np.random.default_rng(int(f0 * 97))
    f_inst = f0 * (1.0 + 2.4 * np.exp(-t * 36.0))
    ph = 2.0 * np.pi * np.cumsum(f_inst) / SR
    body = np.sin(ph) * np.exp(-t * 8.0)
    click = rng.standard_normal(n).astype(np.float32) * np.exp(-t * 110.0) * 0.32 * punch
    return (body + click).astype(np.float32)


def synth_snare(dur: float = 0.16, seed: int = 11) -> np.ndarray:
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(n).astype(np.float32)
    tone = np.sin(2.0 * np.pi * 195.0 * t * (1.0 + 0.3 * np.exp(-t * 45.0))) * np.exp(-t * 28.0)
    return (noise * np.exp(-t * 24.0) * 0.65 + tone * 0.55).astype(np.float32)


def synth_clash(dur: float = 0.24, pitch: float = 1.0, seed: int = 19) -> np.ndarray:
    """Choc métallique/électrique d'épée mathématique (parade, duel Acte 6)."""
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(n).astype(np.float32) * np.exp(-t * 42.0) * 0.55
    freqs = [1420.0 * pitch, 2180.0 * pitch, 3390.0 * pitch, 4820.0 * pitch]
    ring = np.zeros(n, dtype=np.float32)
    for k, f in enumerate(freqs):
        ring += np.sin(2.0 * np.pi * f * t) * np.exp(-t * (14.0 + k * 5.0)) * (0.34 / (k + 1))
    return (noise + ring).astype(np.float32)


def synth_pew(f0: float = 1550.0, f1: float = 340.0, dur: float = 0.14) -> np.ndarray:
    """Tir laser '= f(•)' ou rafale Taylor Σ !"""
    n = max(24, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    u = t / max(0.01, dur)
    f_inst = f0 * ((f1 / f0) ** (u ** 0.7))
    ph = 2.0 * np.pi * np.cumsum(f_inst) / SR
    env = np.minimum(1.0, t / 0.002) * np.exp(-u * 3.8)
    return ((np.sin(ph) + 0.35 * np.sin(2.0 * ph)) * env).astype(np.float32)


def synth_whoosh(dur: float = 0.30, f0: float = 280.0, f1: float = 1350.0, seed: int = 1) -> np.ndarray:
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(n).astype(np.float32)
    sm = np.convolve(noise, np.ones(13, dtype=np.float32) / 13.0, mode="same")
    f_sw = np.linspace(f0, f1, n, dtype=np.float32)
    ph = 2.0 * np.pi * np.cumsum(f_sw) / SR
    env = np.maximum(0.0, np.sin(np.pi * t / dur)) ** 1.4
    return ((np.sin(ph) * 0.36 + sm * 0.64) * env).astype(np.float32)


def synth_crack(dur: float = 0.22, seed: int = 7) -> np.ndarray:
    """Craquement sec et cristallin (fissures √(-n) sur le vide blanc !)."""
    n = max(32, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    rng = np.random.default_rng(seed)
    noise = rng.standard_normal(n).astype(np.float32)
    env = np.exp(-t * 26.0) * np.minimum(1.0, t / 0.001)
    glass = np.sin(2.0 * np.pi * 2780.0 * t) * 0.28 + np.sin(2.0 * np.pi * 4120.0 * t) * 0.18
    return ((noise * 0.78 + glass) * env).astype(np.float32)


def synth_beam_hum(dur: float, f_base: float = 220.0) -> tuple[np.ndarray, np.ndarray]:
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    env = np.minimum(1.0, t / 0.14) * np.minimum(1.0, (dur - t) / 0.20)
    lfo = 1.0 + 0.09 * np.sin(2.0 * np.pi * 7.2 * t)
    sl = (np.sin(2.0 * np.pi * f_base * t) + 0.45 * np.sin(2.0 * np.pi * f_base * 1.5 * t) + 0.22 * np.sin(2.0 * np.pi * f_base * 3.01 * t)) * lfo * env
    sr = (np.sin(2.0 * np.pi * f_base * 1.004 * t) + 0.45 * np.sin(2.0 * np.pi * f_base * 1.498 * t) + 0.22 * np.sin(2.0 * np.pi * f_base * 2.99 * t)) * lfo * env
    return (sl * 0.42).astype(np.float32), (sr * 0.42).astype(np.float32)


def synth_bell(freq: float, dur: float = 4.2) -> np.ndarray:
    """Cloche cristalline pure (√(-1)=i, Hypersphère, The + End)."""
    n = max(64, int(dur * SR))
    t = np.arange(n, dtype=np.float32) / SR
    att = np.minimum(1.0, t / 0.006)
    sig = (
        1.00 * np.sin(2.0 * np.pi * freq * t) * np.exp(-t * 0.95)
        + 0.42 * np.sin(2.0 * np.pi * freq * 2.0 * t) * np.exp(-t * 1.6)
        + 0.18 * np.sin(2.0 * np.pi * freq * 2.997 * t) * np.exp(-t * 2.8)
        + 0.09 * np.sin(2.0 * np.pi * freq * 4.21 * t) * np.exp(-t * 4.5)
    )
    return (sig * att).astype(np.float32)


def apply_hall_reverb(l: np.ndarray, r: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Réverbe stéréo hall multi-taps vectorisée (zéro métallique)."""
    ol = l.copy()
    or_ = r.copy()
    taps = [
        (0.029, 0.15, 0.10), (0.051, 0.12, 0.14), (0.087, 0.095, 0.115),
        (0.139, 0.072, 0.082), (0.213, 0.052, 0.062), (0.317, 0.036, 0.042),
    ]
    n = len(l)
    for delay_s, gl, gr in taps:
        d = int(delay_s * SR)
        if d < n:
            ol[d:] += l[:-d] * gl + r[:-d] * (gr * 0.45)
            or_[d:] += r[:-d] * gr + l[:-d] * (gl * 0.45)
    return ol, or_


def main() -> int:
    n_samples = int(round(DURATION * SR))
    print(f"Synthesizing studio 48kHz soundtrack ({DURATION:.1f}s, {n_samples:,} samples)...")
    bl = np.zeros(n_samples, dtype=np.float32)
    br = np.zeros(n_samples, dtype=np.float32)

    # =========================================================================
    # ACTES 1-5 (00:00 -> 03:55 = 0..235s) : Éveil, Découverte, e^(iπ), 6÷0 & √(-1)=i
    # =========================================================================
    # Ambiance calme au réveil (0..25s)
    pl, pr = synth_warm_pad([146.83, 220.0, 293.66], 25.5, attack=2.5, release=3.2, bright=0.25)
    add_stereo(bl, br, 0.2, pl, pr, 0.10)

    # Chute de '1' (6.8..10.2s), contact '1 = 1' (12.6s), '1 + 1 = 2' (19.6s)
    add_mono(bl, br, 6.8, synth_whoosh(1.4, 820.0, 260.0, 1), 0.14, 0.0)
    add_mono(bl, br, 10.2, synth_math_pop(587.33, 0.14), 0.36, 0.0)
    add_mono(bl, br, 12.6, synth_math_pop(784.0, 0.14), 0.38, 0.08)
    add_mono(bl, br, 12.78, synth_math_pop(880.0, 0.16), 0.38, 0.16)
    add_mono(bl, br, 19.6, synth_math_pop(1046.5, 0.18), 0.42, 0.12)
    add_mono(bl, br, 19.62, synth_felt_piano(587.33, 1.4, 0.6), 0.22, 0.0)

    # Chaîne continue d'additions (24.8..56.1s) — chaque pop calé sur CHAIN_LANDS + accents Acte 2 !
    scale_d = [293.66, 329.63, 369.99, 440.00, 493.88, 587.33, 659.25, 739.99, 880.00]
    for idx, (tl, val) in enumerate(CHAIN_LANDS):
        f_p = scale_d[idx % len(scale_d)] * (1.0 if val == 1 else (1.25 if val == 2 else 1.5))
        add_mono(bl, br, tl - 0.35, synth_whoosh(0.24, 340.0, 880.0, 10 + idx), 0.14 if val < 20 else 0.26, -0.2)
        add_mono(bl, br, tl, synth_math_pop(f_p, 0.12), 0.30 if val < 20 else 0.42, math.sin(idx * 0.6) * 0.3)
        add_mono(bl, br, tl, synth_pluck(f_p * 0.5, 0.45, 0.55), 0.18, 0.0)
        if val == 20:
            add_mono(bl, br, tl, synth_kick(74.0, 0.26, 0.9), 0.28, 0.0)
    add_mono(bl, br, 36.2, synth_math_pop(739.99, 0.12), 0.32, 0.1)
    add_mono(bl, br, 48.0, synth_math_pop(880.0, 0.14), 0.34, 0.0)

    # Grand dézoom 100 (57.5..72.5s) : souffle émerveillé + contraction (66.0s) & '0 + 40 = 100' (71.0s)
    pl, pr = synth_warm_pad([146.83, 220.0, 369.99, 440.0], 15.0, 1.2, 2.5, 0.35)
    add_stereo(bl, br, 57.5, pl, pr, 0.16)
    add_mono(bl, br, 66.0, synth_whoosh(1.2, 240.0, 620.0, 31), 0.24, 0.0)
    add_mono(bl, br, 66.0, synth_kick(72.0, 0.28, 0.9), 0.32, 0.0)
    add_mono(bl, br, 71.0, synth_kick(68.0, 0.35, 1.1), 0.42, 0.0)
    add_mono(bl, br, 71.0, synth_clash(0.18, 0.8, 32), 0.26, 0.0)

    # Acte 3 (72..122s) : Arrachage '=' (79.6s), soustractions, naissance e^(iπ) (98.5s) & fuite
    p3l, p3r = synth_warm_pad([110.0, 146.83, 220.0], 27.6, attack=1.2, release=1.8, bright=0.22)
    add_stereo(bl, br, 71.4, p3l, p3r, 0.11)
    add_mono(bl, br, 76.5, synth_whoosh(0.8, 180.0, 520.0, 33), 0.20, -0.1)
    add_mono(bl, br, 79.6, synth_clash(0.18, 1.25, 34), 0.38, 0.0)
    for k, ts in enumerate([83.0, 86.2, 89.4, 93.8]):
        add_mono(bl, br, ts, synth_math_pop(440.0 - k * 55.0, 0.12), 0.28, 0.0)

    # NAISSANCE DE e^(iπ) (98.5s) + gazouillis iconiques (99.5s / 103.5s) + course & solitude (112s) !
    add_mono(bl, br, 98.5, synth_bell(880.0, 1.4), 0.34, 0.15)
    add_mono(bl, br, 98.5, synth_kick(86.0, 0.28, 0.7), 0.32, 0.0)
    add_mono(bl, br, 99.5, synth_chirp(520.0, 960.0, 0.18, 0.8), 0.42, 0.22)
    add_mono(bl, br, 100.2, synth_chirp(860.0, 620.0, 0.14, 1.0, True), 0.34, 0.22)
    add_mono(bl, br, 103.5, synth_chirp(580.0, 920.0, 0.16, 0.9), 0.34, 0.25)
    for hi in range(6):
        add_mono(bl, br, 102.2 + hi * 0.82, synth_chirp(480.0 + hi * 42.0, 760.0 + hi * 55.0, 0.12, 0.9), 0.24, min(0.85, 0.1 + hi * 0.12))
    add_mono(bl, br, 107.2, synth_kick(62.0, 0.32, 0.8), 0.32, 0.1) # Chute Astrolabe
    pl, pr = synth_warm_pad([110.0, 164.81, 220.0, 261.63], 14.0, 1.8, 2.8, 0.26)
    add_stereo(bl, br, 108.5, pl, pr, 0.16)

    # Acte 4 (122..180s) : Multiplication ×, Division 3 = 6 ÷ 2 & CATASTROPHE '6 ÷ 0' (169.5..176.2s) !
    t = 123.0
    ni = 0
    while t < 166.0:
        f = scale_d[(ni * 3) % len(scale_d)]
        add_mono(bl, br, t, synth_felt_piano(f, 0.85, 0.55), 0.15, math.sin(ni * 0.6) * 0.3)
        if ni % 4 == 0:
            add_mono(bl, br, t, synth_pluck(f * 0.5, 0.65, 0.35), 0.14, 0.0)
        t += 0.52
        ni += 1
    add_mono(bl, br, 138.0, synth_math_pop(659.25, 0.14), 0.30, 0.0) # '+' -> '×'
    add_mono(bl, br, 158.0, synth_math_pop(587.33, 0.14), 0.30, 0.0) # '×' -> '÷'
    p4_br_l, p4_br_r = synth_warm_pad([110.0, 146.83, 220.0], 5.8, attack=0.8, release=1.2, bright=0.28)
    add_stereo(bl, br, 165.0, p4_br_l, p4_br_r, 0.11)

    # SIRÈNE INFINIE '6 ÷ 0' (169.5..176.2s) : tour de '−0' accélérant vers l'infini !
    t_z = 169.5
    zi = 0
    while t_z < 176.1:
        prog = (t_z - 169.5) / 6.6
        dt = max(0.055, 0.28 * (1.0 - prog * 0.78))
        add_mono(bl, br, t_z, synth_math_pop(320.0 + prog * 1850.0, 0.07), 0.24 + prog * 0.16, math.sin(zi * 1.4) * 0.4)
        t_z += dt
        zi += 1
    blz, brz = synth_beam_hum(6.8, 72.0)
    add_stereo(bl, br, 169.5, blz, brz, 0.38)
    add_mono(bl, br, 176.2, synth_clash(0.24, 1.35, 44), 0.44, 0.0) # Impact burst '6 ÷ 0' !
    p45l, p45r = synth_warm_pad([110.0, 164.81, 220.0], 7.5, attack=0.8, release=1.6, bright=0.24)
    add_stereo(bl, br, 175.8, p45l, p45r, 0.12)

    # Acte 5 (180..235s) : (6)²=36 (186.5s), Hypercube 4D (195..202s), 4^5=1024 (202s), 4^-1=1/4 (209s), √4=2 (217.5s), √2 (222.8..225s), √(-1)=i (231.0s) !
    pl, pr = synth_warm_pad([146.83, 220.0, 329.63, 440.0], 48.0, 1.6, 2.5, 0.40)
    add_stereo(bl, br, 182.0, pl, pr, 0.17)
    add_mono(bl, br, 186.5, synth_bell(739.99, 1.6), 0.32, 0.1)
    # Arpèges cristallins de l'Hypercube 4D (195..202s)
    for k in range(22):
        f = scale_d[(k * 2) % len(scale_d)] * (1.5 if k > 11 else 1.0)
        add_mono(bl, br, 195.0 + k * 0.32, synth_felt_piano(f, 0.9, 0.65), 0.18, math.sin(k * 0.7) * 0.45)
    # Impacts 4^5 = 1024 (202.0s), 4^(-1) = 1/4 (209.0s), √4 = 2 (217.5s)
    add_mono(bl, br, 202.0, synth_math_pop(784.0, 0.14), 0.30, 0.08)
    add_mono(bl, br, 202.0, synth_bell(587.33, 1.8), 0.20, 0.08)
    add_mono(bl, br, 209.0, synth_math_pop(659.25, 0.14), 0.28, -0.08)
    add_mono(bl, br, 209.0, synth_felt_piano(440.0, 1.6, 0.55), 0.20, 0.0)
    add_mono(bl, br, 217.5, synth_math_pop(880.0, 0.14), 0.30, 0.08)
    add_mono(bl, br, 217.5, synth_bell(739.99, 1.6), 0.22, 0.0)
    # Ticker décimal √2 = 1.414213... (222.8..225.0s) + pont piano (226.2s)
    for k in range(16):
        add_mono(bl, br, 222.8 + k * 0.135, synth_math_pop(880.0 + (k % 7) * 90.0, 0.05), 0.20, -0.3 + k * 0.04)
    add_mono(bl, br, 226.2, synth_felt_piano(440.0, 2.0, 0.48), 0.16, 0.0)
    # NAISSANCE IMAGINAIRE √(-1) = i (229.5..235s, impact 231.0s)
    pl, pr = synth_warm_pad([220.0, 311.13, 415.30, 622.25], 8.0, 0.6, 1.8, 0.55)
    add_stereo(bl, br, 229.5, pl, pr, 0.24)
    add_mono(bl, br, 231.0, synth_bell(1244.5, 3.0), 0.36, 0.12)
    add_mono(bl, br, 231.0, synth_math_pop(1244.5, 0.14), 0.30, 0.12)

    # =========================================================================
    # ACTE 6 (03:55 -> 05:10 = 235..310s) : PREMIER DUEL (Lance i, Parade 90°, Épées, Arc 2/3)
    # =========================================================================
    add_mono(bl, br, 238.2, synth_chirp(580.0, 1080.0, 0.18, 0.8), 0.40, -0.2)
    t = 240.0
    bi = 0
    bass_a6 = [110.0, 110.0, 130.81, 146.83, 110.0, 110.0, 164.81, 146.83]
    while t < 302.5:
        fb = bass_a6[bi % len(bass_a6)]
        add_mono(bl, br, t, synth_pluck(fb, 0.22, 0.78), 0.25, -0.15)
        if bi % 2 == 0:
            add_mono(bl, br, t, synth_kick(66.0, 0.24, 1.0), 0.28, 0.0)
        if bi % 4 == 2:
            add_mono(bl, br, t, synth_snare(0.14, 100 + bi), 0.18, 0.08)
        t += 0.22
        bi += 1
    # Lancer lance 'i' (249.0s), cri e^(iπ) (249.8s), impact (250.3s) + EXPLOSIVE PARADE 90° (251.4s) !
    add_mono(bl, br, 249.0, synth_whoosh(0.35, 420.0, 1680.0, 50), 0.34, 0.1)
    add_mono(bl, br, 249.8, synth_chirp(640.0, 1180.0, 0.16, 0.8), 0.36, -0.2)
    add_mono(bl, br, 250.3, synth_clash(0.24, 1.30, 52), 0.44, -0.1)
    add_mono(bl, br, 251.4, synth_kick(44.0, 0.65, 1.5), 0.62, 0.0)
    add_mono(bl, br, 251.4, synth_clash(0.38, 1.15, 51), 0.56, 0.0)
    # 6 chocs d'épées '+1' vs '−1' calés sur fposmod(t - 270.0, 3.8) ≈ 1.5 (271.5..290.5s)
    for k in range(6):
        tc = 271.5 + k * 3.8
        add_mono(bl, br, tc - 0.18, synth_whoosh(0.22, 360.0, 1450.0, 60 + k), 0.26, -0.2)
        add_mono(bl, br, tc, synth_clash(0.26, 0.95 + (k % 3) * 0.14, 70 + k), 0.46, math.sin(k) * 0.3)
        add_mono(bl, br, tc, synth_kick(58.0, 0.25, 1.1), 0.34, 0.0)
    # Arc '2/5' + flèches (299..308s) + fuite e^(iπ) (306.5s)
    for k in range(4):
        ts = 299.2 + k * 2.1
        add_mono(bl, br, ts, synth_whoosh(0.26, 380.0, 1720.0, 80 + k), 0.28, -0.25)
        add_mono(bl, br, ts + 0.14, synth_math_pop(980.0, 0.08), 0.24, 0.3)
    add_mono(bl, br, 306.5, synth_chirp(780.0, 1180.0, 0.16, 0.8), 0.36, 0.35)
    p67l, p67r = synth_warm_pad([146.83, 220.0, 293.66], 6.8, attack=1.0, release=1.8, bright=0.30)
    add_stereo(bl, br, 305.5, p67l, p67r, 0.12)

    # =========================================================================
    # ACTES 7-8 (05:10 -> 07:18 = 310..438s) : ÉMERVEILLEMENT LYDIEN (Cercle Unité, cos/sin & Hélice 3D)
    # =========================================================================
    lyd_chords = [
        (310.0, 22.0, [146.83, 220.0, 293.66, 369.99], 0.18),
        (332.0, 30.0, [146.83, 220.0, 293.66, 369.99, 415.30], 0.23),  # D Lydian
        (362.0, 36.0, [164.81, 246.94, 329.63, 415.30, 493.88], 0.24),
        (398.0, 40.0, [146.83, 220.0, 369.99, 440.0, 587.33, 739.99], 0.27),
    ]
    for st, dur, ch, g in lyd_chords:
        pl, pr = synth_warm_pad(ch, dur, 1.8, 2.5, 0.46)
        add_stereo(bl, br, st, pl, pr, g)
    lyd_notes = [293.66, 369.99, 415.30, 440.00, 587.33, 659.25, 739.99, 830.61, 880.00]
    t = 330.0
    ni = 0
    while t < 434.0:
        f = lyd_notes[ni % len(lyd_notes)] * (1.0 if t < 408.0 else 1.5)
        add_mono(bl, br, t, synth_felt_piano(f, 0.95, 0.6), 0.16, math.sin(ni * 0.55) * 0.45)
        t += 0.34 if t < 408.0 else 0.22
        ni += 1
    # Ticks compas 1_rad..6_rad (338.0..340.0s, exactement sur la révélation des 6 secteurs)
    for rk in range(6):
        add_mono(bl, br, 338.0 + rk * 0.33, synth_math_pop(780.0 + rk * 92.0, 0.10), 0.32, 0.0)
    # Entaille θ/r = π (398.5s) & tirs/ondes cos & sin (406..428s) + retour soudain de e^(iπ) (443.5s)
    add_mono(bl, br, 398.5, synth_whoosh(0.24, 420.0, 1520.0, 89), 0.30, 0.0)
    for gi in range(18):
        add_mono(bl, br, 406.0 + gi * 1.15, synth_pew(1320.0 if gi % 2 == 0 else 980.0, 460.0, 0.12), 0.22, -0.25 if gi % 2 == 0 else 0.25)
    add_mono(bl, br, 443.5, synth_chirp(520.0, 1140.0, 0.22, 0.7), 0.42, 0.3)

    # =========================================================================
    # ACTES 9-11 (07:18 -> 11:08 = 438..668s) : GUERRE DE TAYLOR, '= f(•)', TITAN D'EULER & SUPER-RAYONS
    # =========================================================================
    war_chords = [
        (438.0, 36.0, [110.0, 164.81, 220.0, 261.63], 0.24),
        (474.0, 36.0, [98.0, 146.83, 196.0, 246.94], 0.26),
        (510.0, 38.0, [87.31, 130.81, 174.61, 220.0], 0.28),
        (548.0, 37.0, [82.41, 123.47, 164.81, 246.94], 0.30),
        (585.0, 42.0, [73.42, 110.0, 146.83, 220.0, 293.66], 0.36),
        (627.0, 41.0, [65.41, 98.0, 130.81, 196.0, 261.63, 329.63], 0.40),
    ]
    for st, dur, ch, g in war_chords:
        pl, pr = synth_warm_pad(ch, dur, 1.0, 1.4, 0.72)
        add_stereo(bl, br, st, pl, pr, g)

    t = 438.0
    wi = 0
    ost = [110.0, 130.81, 146.83, 164.81, 146.83, 130.81, 110.0, 98.0]
    while t < 667.4:
        inten = min(1.0, (t - 438.0) / 220.0)
        dt = 0.22 if t < 585.0 else 0.18
        f = ost[wi % len(ost)]
        add_mono(bl, br, t, synth_pluck(f * (1.0 if wi % 2 == 0 else 2.0), 0.18, 0.82), 0.17 + 0.10 * inten, math.sin(wi) * 0.4)
        if wi % 4 == 0:
            add_mono(bl, br, t, synth_kick(56.0 if t >= 585.0 else 72.0, 0.34, 1.0 + 0.4 * inten), 0.28 + 0.18 * inten, 0.0)
        elif wi % 4 == 2:
            add_mono(bl, br, t, synth_snare(0.15, 200 + wi), 0.16 + 0.10 * inten, 0.12 if wi % 8 == 2 else -0.12)
        t += dt
        wi += 1

    # Mitraillette Taylor Σ + bouclier (460..471s) + smash 'sin' (491.0s)
    for ti in range(28):
        add_mono(bl, br, 460.0 + ti * 0.38, synth_pew(1480.0, 420.0, 0.10), 0.24, 0.35 - (ti % 3) * 0.15)
        if ti % 2 == 0 and 464.0 <= 460.0 + ti * 0.38 <= 471.0:
            add_mono(bl, br, 460.12 + ti * 0.38, synth_clash(0.11, 1.4, 300 + ti), 0.20, -0.3)
    add_mono(bl, br, 491.0, synth_kick(46.0, 0.6, 1.4), 0.56, 0.0)
    add_mono(bl, br, 491.0, synth_clash(0.32, 1.0, 333), 0.44, 0.0)

    # Tirs '= f(•)' (524..564s) + faisceau horizontal '= f(∞)' sur asymptotes (566.8..575.5s, pic 570s)
    for si in range(59):
        ts = 524.5 + si * 0.66
        add_mono(bl, br, ts, synth_pew(1680.0, 380.0, 0.11), 0.26, 0.25)
        add_mono(bl, br, ts + 0.24, synth_math_pop(520.0, 0.08), 0.20, -0.35)
    add_mono(bl, br, 566.8, synth_pew(2200.0, 260.0, 0.24), 0.42, 0.0)
    bl1, br1 = synth_beam_hum(8.7, 246.94)
    add_stereo(bl, br, 566.8, bl1, br1, 0.38)
    add_mono(bl, br, 568.0, synth_kick(52.0, 0.45, 1.2), 0.42, 0.0)

    # Assemblage Titan (585..594s), coup faux ∫ (604..611s), super-rayons hélicoïdaux (644..657s) & Climax (658..672s)
    for k in range(8):
        add_mono(bl, br, 585.5 + k * 1.15, synth_kick(48.0, 0.48, 1.3), 0.42, -0.15)
    add_mono(bl, br, 606.5, synth_whoosh(1.4, 180.0, 740.0, 400), 0.40, 0.0)
    bl2, br2 = synth_beam_hum(13.0, 261.63)
    add_stereo(bl, br, 644.0, bl2, br2, 0.36)
    for bi2 in range(6):
        add_mono(bl, br, 644.2 + bi2 * 2.1, synth_clash(0.22, 1.25, 420 + bi2), 0.26, math.sin(bi2) * 0.4)
    # Climax cockpit 658s -> gros plan Titan 662s -> tirs cos / i·sin 664..667s -> Whiteout Blast 667.5s -> traînée Titan 668.6..672s
    add_mono(bl, br, 657.2, synth_pew(1480.0, 420.0, 0.14), 0.32, -0.2)
    add_mono(bl, br, 660.2, synth_kick(42.0, 0.75, 1.3), 0.48, 0.0)
    bl3, br3 = synth_beam_hum(4.0, 329.63)
    add_stereo(bl, br, 663.5, bl3, br3, 0.42)
    for ci2 in range(5):
        add_mono(bl, br, 663.8 + ci2 * 0.68, synth_pew(1760.0 + ci2 * 120.0, 360.0, 0.12), 0.34, 0.0)
    add_mono(bl, br, 667.5, synth_kick(36.0, 1.6, 1.6), 0.78, 0.0)
    add_mono(bl, br, 667.5, synth_crack(0.65, 488), 0.50, 0.0)
    add_mono(bl, br, 668.6, synth_whoosh(2.2, 680.0, 120.0, 492), 0.44, 0.15)

    # =========================================================================
    # ACTE 12 (11:08 -> 11:55 = 668..715s) : WHITEOUT SINGULARITY, SILENCE BLANC & FISSURES √(-n)
    # =========================================================================
    # Tension grille inclinée + roue (672.2..679.2s) puis SUB-DROP COLOSSAL WHITEOUT à 679.2 s / blast encre 680.0s !
    for wi2 in range(14):
        add_mono(bl, br, 672.4 + wi2 * 0.48, synth_pluck(130.81 + wi2 * 8.0, 0.16, 0.85), 0.24 + wi2 * 0.015, math.sin(wi2) * 0.35)
    add_mono(bl, br, 679.2, synth_kick(34.0, 2.4, 1.6), 0.85, 0.0)
    add_mono(bl, br, 680.0, synth_crack(0.80, 500), 0.54, 0.0)
    # Silence blanc cristallin très doux (680.5..703.5s)
    n_wh = int(23.0 * SR)
    tw = np.arange(n_wh, dtype=np.float32) / SR
    env_wh = np.minimum(1.0, tw / 1.5) * np.minimum(1.0, (23.0 - tw) / 2.2)
    ring_w = (np.sin(2.0 * np.pi * 2349.3 * tw) * 0.015 + np.sin(2.0 * np.pi * 3520.0 * tw) * 0.007) * env_wh
    add_stereo(bl, br, 680.5, ring_w, ring_w, 1.0)
    # Craquements secs cristallins des racines √(-n) (703.5..709.5s) + brèche sphère (712.0s) + chute !
    for k, ct in enumerate([703.5, 704.5, 705.5, 706.5, 707.5, 708.5, 709.5, 710.8, 712.0, 713.2]):
        is_chasm = ct >= 711.5
        add_mono(bl, br, ct, synth_crack(0.32 if is_chasm else 0.22, 520 + k), 0.44 if is_chasm else 0.36, math.sin(k * 1.9) * 0.65)
        add_mono(bl, br, ct, synth_kick(46.0 if is_chasm else 54.0, 0.35 if is_chasm else 0.24, 0.65 if is_chasm else 0.45), 0.28 if is_chasm else 0.16, 0.0)
    add_mono(bl, br, 714.4, synth_whoosh(1.2, 720.0, 140.0, 550), 0.36, 0.0)
    p12l, p12r = synth_warm_pad([146.83, 220.0, 293.66], 7.5, attack=1.0, release=2.0, bright=0.25)
    add_stereo(bl, br, 714.6, p12l, p12r, 0.12)

    # =========================================================================
    # ACTES 13-15 (11:55 -> 14:02 = 715..842s) : TRÊVE, 'e x i t', HYPERSPHÈRE, CONSTANTES, ℵ ALEPH & THE + END
    # =========================================================================
    final_chords = [
        (720.0, 32.0, [146.83, 220.0, 293.66], 0.18),                       # D5 calme (Trêve & exit)
        (752.0, 24.0, [146.83, 220.0, 293.66, 369.99, 440.0], 0.23),        # D maj (Empathie & Descente Cercle)
        (776.0, 32.0, [146.83, 220.0, 293.66, 369.99, 587.33, 739.99], 0.30), # Hypersphère rayonnante !
        (808.0, 24.0, [146.83, 220.0, 293.66, 440.0], 0.18),                # Constantes φ δ ζ
        (828.0, 12.0, [146.83, 293.66], 0.11),                              # The + End
    ]
    for st, dur, ch, g in final_chords:
        pl, pr = synth_warm_pad(ch, dur, 2.2, 3.6, 0.42)
        add_stereo(bl, br, st, pl, pr, g)

    # Piano feutré doux sur Trêve & Réconciliation (724..812s)
    p_seq = [587.33, 440.0, 587.33, 739.99, 880.0, 739.99, 587.33, 440.0]
    t = 724.0
    pi = 0
    while t < 810.0:
        add_mono(bl, br, t, synth_felt_piano(p_seq[pi % len(p_seq)], 2.2, 0.52), 0.18, math.sin(pi * 0.7) * 0.3)
        t += 1.85 if t < 782.0 else 1.25
        pi += 1

    # Gazouillis tendres de e^(iπ) : réveil (724.5), trêve (731.8), 'e^(xiπ)' (746.5/750.8), porte L (755.5), empathie (762.5), '=f(π)' (769.5) !
    add_mono(bl, br, 724.5, synth_chirp(480.0, 620.0, 0.18, 1.0), 0.28, -0.15)
    add_mono(bl, br, 731.8, synth_chirp(520.0, 780.0, 0.20, 0.9, True), 0.30, -0.12)
    add_mono(bl, br, 744.5, synth_math_pop(680.0, 0.09), 0.22, 0.05) # présente 'x'
    add_mono(bl, br, 746.5, synth_math_pop(840.0, 0.12), 0.26, 0.05) # insère 'x' -> e^(xiπ)
    add_mono(bl, br, 750.8, synth_chirp(580.0, 1120.0, 0.22, 0.7), 0.38, -0.15) # Eureka !
    add_mono(bl, br, 755.5, synth_chirp(660.0, 460.0, 0.18, 1.1), 0.32, 0.15)  # Porte L lumineuse
    add_mono(bl, br, 762.5, synth_chirp(540.0, 700.0, 0.20, 0.9, True), 0.32, 0.20) # Empathie
    add_mono(bl, br, 769.5, synth_math_pop(987.77, 0.18), 0.32, 0.0) # '= f(π)' rétrécit le cercle

    # Arpège ascendant cristallin de l'Hypersphère (2n = 0 -> 2 -> 4 -> 14 -> 70 -> ∞ : 785.5..805.0s) !
    hs_freqs = [440.0, 493.88, 587.33, 659.25, 739.99, 880.0, 987.77, 1174.66, 1318.51, 1479.98]
    for k in range(30):
        f = hs_freqs[k % len(hs_freqs)] * (1.0 + (k // 10) * 0.25)
        add_mono(bl, br, 785.5 + k * 0.44, synth_bell(f, 1.8), 0.18, math.sin(k * 0.6) * 0.4)
    for t_step, f_step in [(788.6, 587.33), (789.8, 739.99), (791.0, 880.0), (794.0, 1174.66), (798.8, 1479.98)]:
        add_mono(bl, br, t_step, synth_bell(f_step, 2.2), 0.24, 0.0)
    add_mono(bl, br, 798.8, synth_whoosh(2.0, 280.0, 1120.0, 601), 0.24, 0.15)
    add_mono(bl, br, 802.5, synth_bell(880.0, 3.4), 0.34, 0.12) # Départ d'Astrolabe dans l'orbe blanc !

    # Retrouvailles joyeuses φ, δ, ζ + e^(iπ) (814..830s) !
    const_chirps = [
        (815.0, 560.0, 880.0, 0.0), (816.5, 420.0, 680.0, -0.35),
        (817.6, 360.0, 540.0, 0.35), (818.7, 820.0, 1320.0, -0.05),
        (820.2, 620.0, 980.0, -0.1), (822.0, 740.0, 1180.0, -0.2),
        (824.5, 580.0, 920.0, -0.3), (825.8, 860.0, 1380.0, -0.45),
        (827.2, 480.0, 760.0, -0.6), (828.6, 680.0, 1080.0, -0.75),
    ]
    for tc, f0, f1, pan in const_chirps:
        add_mono(bl, br, tc, synth_chirp(f0, f1, 0.15, 0.85, True), 0.32, pan)

    # PAS COLOSSAUX & LOINTAINS DU GEANT ℵ (ALEPH) (818.8..836.5s) !
    for k in range(7):
        add_mono(bl, br, 818.8 + k * 2.85, synth_kick(36.0, 0.95, 0.7), 0.46 * (1.0 - k * 0.07), -0.35)

    # CLOCHE CRISTALLINE FINALE 'The + End' (833.2s -> extinction pure à 14:02.0) !
    add_mono(bl, br, 833.2, synth_bell(587.33, 5.2), 0.34, 0.0)
    add_mono(bl, br, 833.22, synth_bell(880.0, 5.0), 0.24, 0.12)
    add_mono(bl, br, 837.2, synth_bell(1174.66, 4.4), 0.16, -0.10)

    # =========================================================================
    # RÉVERBE HALL & MASTERING STUDIO (-18 dB RMS, Peak <= -1.4 dB, 0 clipping)
    # =========================================================================
    print("Applying hall stereo reverb & studio mastering...")
    bl, br = apply_hall_reverb(bl, br)

    fn_in = int(0.8 * SR)
    bl[:fn_in] *= np.linspace(0.0, 1.0, fn_in, dtype=np.float32)
    br[:fn_in] *= np.linspace(0.0, 1.0, fn_in, dtype=np.float32)
    fn_out = int(2.6 * SR)
    bl[-fn_out:] *= np.linspace(1.0, 0.0, fn_out, dtype=np.float32)
    br[-fn_out:] *= np.linspace(1.0, 0.0, fn_out, dtype=np.float32)

    rms = float(np.sqrt(0.5 * (np.mean(bl ** 2) + np.mean(br ** 2)) + 1e-12))
    target_rms = 10.0 ** (-18.0 / 20.0)
    gain = target_rms / rms
    bl = np.tanh(bl * gain * 1.15) * 0.84
    br = np.tanh(br * gain * 1.15) * 0.84

    peak = float(max(np.max(np.abs(bl)), np.max(np.abs(br))))
    if peak > 0.85:
        sc = 0.85 / peak
        bl *= sc
        br *= sc
        peak = 0.85

    final_rms = float(np.sqrt(0.5 * (np.mean(bl ** 2) + np.mean(br ** 2)) + 1e-12))
    peak_db = 20.0 * math.log10(peak)
    assert math.isfinite(final_rms) and final_rms > 0.02, f"Invalid RMS: {final_rms}"
    assert math.isfinite(peak) and 0.1 < peak <= 0.90 and peak_db <= -1.4, f"Invalid peak: {peak_db:.2f} dB"

    # Vérification anti-coupure : aucune fenêtre de 3.0s entre 5.0s et 838.0s ne doit tomber sous -55 dB RMS
    win_n = int(3.0 * SR)
    step_n = SR // 4
    i_start = int(5.0 * SR)
    i_end = int(838.0 * SR) - win_n
    min_win_db = 0.0
    min_win_t = 0.0
    bad_windows = []
    for wi in range(i_start, i_end + 1, step_n):
        w_rms = float(np.sqrt(0.5 * (np.mean(bl[wi:wi + win_n] ** 2) + np.mean(br[wi:wi + win_n] ** 2)) + 1e-12))
        w_db = 20.0 * math.log10(w_rms)
        if w_db < min_win_db:
            min_win_db = w_db
            min_win_t = wi / SR
        if w_db < -55.0:
            bad_windows.append((wi / SR, w_db))
    print(f"Master stats: RMS={20 * math.log10(final_rms):.2f} dB, Peak={peak_db:.2f} dB, Min3s(5..838s)={min_win_db:.2f} dB @ {min_win_t:.2f}s")
    if bad_windows:
        sample_bad = ", ".join(f"{wt:.2f}s ({wd:.1f}dB)" for wt, wd in bad_windows[:10])
        raise AssertionError(f"Silent dropout detected ({len(bad_windows)} windows < -55 dB): {sample_bad}")

    interleaved = np.empty(n_samples * 2, dtype=np.int16)
    interleaved[0::2] = np.clip(bl * 32767.0, -32767.0, 32767.0).astype(np.int16)
    interleaved[1::2] = np.clip(br * 32767.0, -32767.0, 32767.0).astype(np.int16)
    with wave.open(OUT_WAV, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(interleaved.tobytes())
    print("Wrote WAV:", OUT_WAV)

    os.makedirs(os.path.dirname(OUT_OGG), exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-y", "-i", OUT_WAV, "-c:a", "libvorbis", "-q:a", "4", "-ar", "48000", OUT_OGG],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=True,
    )
    print("Wrote OGG:", OUT_OGG, f"({os.path.getsize(OUT_OGG) / 1024 / 1024:.2f} MB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
