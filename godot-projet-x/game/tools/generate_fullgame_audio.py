#!/usr/bin/env python3
"""
Générateur audio hors-ligne .ogg 48 kHz pour « Projet X : L'Atlas de l'Astrolabe ».
- 0 % coût CPU de synthèse en jeu (100 % .ogg pré-rendus + réutilisation banque Labo_Slice02).
- Couches d'ambiance filtrées < 420 Hz (zéro piano mou, zéro blip aigu, zéro fatigue).
- 10 nouveaux SFX tactiles secs accordés aux pouvoirs de repère et au monde ouvert.
"""
import math
import os
import subprocess
import tempfile
import wave
import numpy as np

SR = 48000
CC0_DIR = "/home/aurel/GAME/godot-projet-x/assets/audio"
OUT_DIR = "/home/aurel/GAME/godot-projet-x/game/audio/assets"
os.makedirs(OUT_DIR, exist_ok=True)


def load_ogg(rel_path: str) -> np.ndarray:
    full_path = os.path.join(CC0_DIR, rel_path)
    if not os.path.exists(full_path):
        return np.zeros((SR, 2), dtype=np.float64)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    try:
        subprocess.run(
            ["ffmpeg", "-y", "-v", "error", "-i", full_path, "-ar", str(SR), "-ac", "2", "-f", "wav", wav_path],
            check=True,
        )
        with wave.open(wav_path, "rb") as wf:
            raw = wf.readframes(wf.getnframes())
        return np.frombuffer(raw, dtype=np.int16).astype(np.float64).reshape(-1, 2) / 32768.0
    finally:
        if os.path.exists(wav_path):
            os.remove(wav_path)


def save_ogg(stereo: np.ndarray, filename: str, peak_db: float = -3.0) -> None:
    arr = np.asarray(stereo, dtype=np.float64)
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
    arr = arr - np.mean(arr, axis=0, keepdims=True)
    peak = float(np.max(np.abs(arr))) + 1e-12
    arr = arr * ((10.0 ** (peak_db / 20.0)) / peak)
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
            ["ffmpeg", "-y", "-v", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "5", out_path],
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
        out[:, ch] = np.fft.irfft(np.fft.rfft(stereo[:, ch]) * mask, n=n)
    return out


def loopable_noise(n: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    xf = SR * 2
    raw = rng.normal(0.0, 1.0, (n + xf, 2))
    bed = raw[:n].copy()
    w = np.linspace(0.0, 1.0, xf)[:, None]
    bed[:xf] = bed[:xf] * w + raw[n : n + xf] * (1.0 - w)
    return bed


def trim_fade(stereo: np.ndarray, max_dur: float, fi_s: float = 0.002, fo_s: float = 0.025) -> np.ndarray:
    if stereo.ndim == 1:
        stereo = np.stack([stereo, stereo], axis=1)
    n = min(stereo.shape[0], int(SR * max_dur))
    out = stereo[:n].copy()
    fi = min(n, max(1, int(SR * fi_s)))
    fo = min(n, max(1, int(SR * fo_s)))
    out[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    out[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    return out


def karplus(freq: float, dur: float, damping: float = 0.990, seed: int = 1) -> np.ndarray:
    n = int(SR * dur)
    delay = max(4, int(round(SR / freq)))
    rng = np.random.default_rng(seed)
    buf = np.convolve(rng.uniform(-1.0, 1.0, delay), np.array([0.25, 0.5, 0.25]), mode="same")
    out = np.empty(n, dtype=np.float64)
    for i in range(n):
        idx = i % delay
        out[i] = buf[idx]
        buf[idx] = damping * (0.52 * buf[idx] + 0.48 * buf[(idx + 1) % delay])
    return out


def qfreq(f: float, dur: float) -> float:
    return round(f * dur) / dur


def build_ambience_loops() -> None:
    dur = 12.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. amb_origin_void.ogg : souffle sub-grave < 80 Hz + quinte très effacée
    bed = fft_filter(loopable_noise(n, 11), 24.0, 78.0, 4.0)
    f0 = qfreq(55.0, dur)
    f5 = qfreq(82.5, dur)
    drone = np.stack([
        np.sin(TAU * f0 * t) * 0.22 + np.sin(TAU * f5 * t) * 0.09,
        np.sin(TAU * f0 * t + 0.2) * 0.22 + np.sin(TAU * f5 * t + 0.35) * 0.09,
    ], axis=1)
    swell = (0.60 + 0.40 * np.sin(TAU * (1.0 / dur) * t))[:, None]
    save_ogg(fft_filter((bed * 0.72 + drone) * swell, 22.0, 220.0, 3.0), "amb_origin_void.ogg", peak_db=-14.5)

    # 2. amb_algebra_pulse.ogg : pulsation feutrée 3:2 grave bois/corde mate
    bed = fft_filter(loopable_noise(n, 22), 28.0, 140.0, 3.2) * 0.30
    buf = bed.copy()
    st_lo = fft_filter(karplus(73.42, 0.9, 0.985, 23), 38.0, 290.0, 2.8)
    st_hi = fft_filter(karplus(110.13, 0.75, 0.980, 24), 55.0, 340.0, 2.8)
    for k in range(6):
        s0 = int(k * 2.0 * SR)
        e = min(n, s0 + st_lo.shape[0])
        buf[s0:e] += st_lo[: e - s0] * 0.55
    for k in range(9):
        s0 = int(k * (dur / 9.0) * SR)
        e = min(n, s0 + st_hi.shape[0])
        buf[s0:e] += st_hi[: e - s0] * 0.30
    save_ogg(fft_filter(buf, 26.0, 380.0, 3.5), "amb_algebra_pulse.ogg", peak_db=-13.5)

    # 3. amb_analysis_wave.ogg : nappe dorienne douce ondulante < 400 Hz
    notes = [73.42, 87.31, 110.0, 130.81, 146.83]  # D dorian low
    pad = np.zeros((n, 2), dtype=np.float64)
    for idx, nf in enumerate(notes):
        fq = qfreq(nf, dur)
        lfo_l = 0.52 + 0.48 * np.sin(TAU * ((idx + 1) / dur) * t + idx * 0.9)
        lfo_r = 0.52 + 0.48 * np.sin(TAU * ((idx + 1) / dur) * t + idx * 0.9 + 1.1)
        amp = 0.28 / (1.0 + idx * 0.35)
        pad[:, 0] += np.sin(TAU * fq * t) * lfo_l * amp
        pad[:, 1] += np.sin(TAU * fq * t + 0.12 * idx) * lfo_r * amp
    air = fft_filter(loopable_noise(n, 33), 60.0, 240.0, 3.0) * 0.22
    save_ogg(fft_filter(pad + air, 30.0, 400.0, 3.5), "amb_analysis_wave.ogg", peak_db=-13.5)

    # 4. amb_polar_harmonic.ogg : résonance cristalline douce très filtrée, rotation lente
    pad = np.zeros((n, 2), dtype=np.float64)
    for idx, ratio in enumerate([1.0, 1.5, 2.0, 2.25, 3.0]):
        fq = qfreq(82.41 * ratio, dur)
        pan = 0.5 + 0.42 * np.sin(TAU * (1.0 / dur) * t + idx * (TAU / 5.0))
        sig = np.sin(TAU * fq * t) * (0.24 / (1.0 + idx * 0.4))
        pad[:, 0] += sig * np.sqrt(1.0 - pan)
        pad[:, 1] += sig * np.sqrt(pan)
    air = fft_filter(loopable_noise(n, 44), 90.0, 320.0, 3.5) * 0.18
    save_ogg(fft_filter(pad + air, 40.0, 410.0, 4.0), "amb_polar_harmonic.ogg", peak_db=-14.0)

    # 5. amb_dimension_deep.ogg : texture grave spatialisée, battement lent
    f_a = qfreq(46.25, dur)
    f_b = qfreq(69.30, dur)
    f_c = qfreq(92.50, dur)
    beat_l = 0.55 + 0.45 * np.sin(TAU * (2.0 / dur) * t)
    beat_r = 0.55 + 0.45 * np.sin(TAU * (3.0 / dur) * t + 0.7)
    sub = np.stack([
        (np.sin(TAU * f_a * t) * 0.55 + np.sin(TAU * f_b * t) * 0.28 + np.sin(TAU * f_c * t) * 0.12) * beat_l,
        (np.sin(TAU * f_a * t + 0.3) * 0.55 + np.sin(TAU * f_b * t + 0.5) * 0.28 + np.sin(TAU * f_c * t + 0.2) * 0.12) * beat_r,
    ], axis=1)
    rumble = fft_filter(loopable_noise(n, 55), 24.0, 120.0, 3.5) * 0.45
    save_ogg(fft_filter(sub + rumble, 22.0, 260.0, 3.5), "amb_dimension_deep.ogg", peak_db=-13.0)

    # 6. music_boss_tension.ogg : boucle 8 s tendue sèche, percussion mate grave + basse pulsée + quintes
    bdur = 8.0
    bn = int(SR * bdur)
    bt = np.arange(bn, dtype=np.float64) / SR
    bbuf = fft_filter(loopable_noise(bn, 66), 28.0, 150.0, 3.2) * 0.22
    f_root = qfreq(55.0, bdur)
    f_fifth = qfreq(82.5, bdur)
    pulse = 0.45 + 0.55 * (np.sin(TAU * 2.0 * bt) * 0.5 + 0.5) ** 2.2
    bass = (np.sin(TAU * f_root * bt) * 0.65 + np.sin(TAU * f_root * 2.0 * bt) * 0.22 + np.sin(TAU * f_fifth * bt) * 0.25) * pulse
    bbuf += np.stack([bass, bass], axis=1) * 0.42
    slam = fft_filter(trim_fade(load_ogg("sfx/boss_slam.ogg"), 0.55, 0.003, 0.28), 28.0, 210.0, 3.0)
    hit_h = fft_filter(trim_fade(load_ogg("sfx/hit_heavy.ogg"), 0.14, 0.002, 0.05), 55.0, 420.0, 2.8)
    for beat in range(8):
        s0 = int(beat * 1.0 * SR)
        if beat % 2 == 0:
            e = min(bn, s0 + slam.shape[0])
            bbuf[s0:e] += slam[: e - s0] * 0.72
        else:
            e = min(bn, s0 + hit_h.shape[0])
            bbuf[s0:e] += hit_h[: e - s0] * 0.42
        # Syncope feutrée
        s_off = int((beat + 0.75) * SR)
        if s_off < bn and (beat in (1, 3, 5, 7)):
            e2 = min(bn, s_off + hit_h.shape[0])
            bbuf[s_off:e2] += hit_h[: e2 - s_off] * 0.26
    # Quinte grave ouverte cinématographique
    chord = (
        np.sin(TAU * qfreq(110.0, bdur) * bt) * 0.18
        + np.sin(TAU * qfreq(165.0, bdur) * bt) * 0.12
        + np.sin(TAU * qfreq(220.0, bdur) * bt) * 0.06
    ) * (0.5 + 0.5 * np.sin(TAU * (2.0 / bdur) * bt))
    bbuf[:, 0] += chord
    bbuf[:, 1] += np.roll(chord, 220)
    save_ogg(fft_filter(bbuf, 26.0, 620.0, 3.0), "music_boss_tension.ogg", peak_db=-5.0)


def build_new_sfx() -> None:
    rng = np.random.default_rng(777)
    mech = load_ogg("sfx/mechanism_shift.ogg")
    dash = load_ogg("sfx/dash.ogg")
    pol = load_ogg("sfx/polarity_flip.ogg")
    pogo = load_ogg("sfx/pogo.ogg")
    imp = load_ogg("sfx/impulse_cast.ogg")
    victory = load_ogg("sfx/victory_chord.ogg")

    # 1. sfx_vector_aim.ogg : léger crépitement optique de visée v (75 ms)
    n = int(SR * 0.075)
    t = np.arange(n) / SR
    click = rng.normal(0.0, 1.0, n) * np.exp(-t / 0.012)
    s = fft_filter(click, 700.0, 2800.0, 2.6) * 0.55
    s += fft_filter(trim_fade(mech, 0.075, 0.002, 0.025), 320.0, 2400.0, 2.4) * 0.65
    save_ogg(trim_fade(s, 0.075, 0.001, 0.022), "sfx_vector_aim.ogg", peak_db=-6.0)

    # 2. sfx_vector_tp.ogg : déplacement éclair sec + corde pincée (180 ms)
    s = fft_filter(trim_fade(dash, 0.14, 0.001, 0.045), 220.0, 3800.0, 2.2) * 0.72
    st = fft_filter(karplus(146.83, 0.18, 0.986, 101), 90.0, 1600.0, 2.4)
    out = np.zeros_like(st)
    out[: s.shape[0]] += s
    out += st * 0.68
    save_ogg(trim_fade(out, 0.18, 0.001, 0.048), "sfx_vector_tp.ogg", peak_db=-2.8)

    # 3. sfx_gravity_flip.ogg : bascule grave inversée j -> -j (280 ms)
    s = fft_filter(trim_fade(pol, 0.28, 0.003, 0.09), 50.0, 1400.0, 2.8) * 0.75
    st = fft_filter(karplus(61.74, 0.28, 0.988, 102), 34.0, 520.0, 2.6)
    save_ogg(trim_fade(s + st * 0.70, 0.28, 0.002, 0.085), "sfx_gravity_flip.ogg", peak_db=-3.0)

    # 4. sfx_k_shift.ogg : déphasage spatial sec sur k (160 ms)
    n = int(SR * 0.16)
    t = np.arange(n) / SR
    whoosh = rng.normal(0.0, 1.0, (n, 2)) * np.sin(math.pi * t / 0.16)[:, None]
    whoosh[:, 1] = np.roll(whoosh[:, 1], 19)  # léger déphasage stéréo propre
    s = fft_filter(whoosh, 180.0, 1900.0, 2.8) * 0.70
    m = fft_filter(trim_fade(mech, 0.12, 0.002, 0.04), 260.0, 1800.0, 2.5)
    s[: m.shape[0]] += m * 0.55
    save_ogg(trim_fade(s, 0.16, 0.002, 0.045), "sfx_k_shift.ogg", peak_db=-3.2)

    # 5. sfx_complex_rot.ogg : déclic sec de rotation ×i 90° (145 ms)
    st1 = fft_filter(karplus(220.0, 0.145, 0.982, 103), 140.0, 2200.0, 2.5)
    st2 = fft_filter(karplus(330.0, 0.145, 0.976, 104), 200.0, 2600.0, 2.5)
    m = fft_filter(trim_fade(imp, 0.11, 0.001, 0.04), 320.0, 2800.0, 2.4)
    s = st1 * 0.65 + st2 * 0.35
    s[: m.shape[0]] += m * 0.45
    save_ogg(trim_fade(s, 0.145, 0.001, 0.042), "sfx_complex_rot.ogg", peak_db=-3.0)

    # 6. sfx_w_slice.ogg : glissement cristallin grave du curseur 4D w (130 ms)
    n = int(SR * 0.13)
    t = np.arange(n) / SR
    env = np.sin(math.pi * t / 0.13) ** 1.3
    tone = (np.sin(TAU * 196.0 * t) * 0.45 + np.sin(TAU * 293.66 * t) * 0.25 + np.sin(TAU * 392.0 * t) * 0.10) * env
    air = fft_filter(rng.normal(0.0, 1.0, (n, 2)) * env[:, None], 240.0, 1200.0, 3.0) * 0.35
    s = np.stack([tone, np.roll(tone, 14)], axis=1) + air
    save_ogg(trim_fade(fft_filter(s, 110.0, 1600.0, 2.8), 0.13, 0.005, 0.04), "sfx_w_slice.ogg", peak_db=-5.5)

    # 7. sfx_asymptote_return.ogg : courbe de rappel élastique dans le vide (380 ms)
    n = int(SR * 0.38)
    t = np.arange(n) / SR
    freq_sweep = 73.42 * (1.0 + 1.0 * (1.0 - np.exp(-t * 5.0)))
    phase = np.cumsum(TAU * freq_sweep / SR)
    env = np.clip(t / 0.03, 0.0, 1.0) * np.exp(-t / 0.16)
    glide = np.sin(phase) * env * 0.65
    st = fft_filter(karplus(110.0, 0.38, 0.991, 105), 60.0, 900.0, 2.8) * 0.55
    s = np.stack([glide, glide], axis=1) + st
    save_ogg(trim_fade(fft_filter(s, 45.0, 1400.0, 2.8), 0.38, 0.008, 0.11), "sfx_asymptote_return.ogg", peak_db=-3.8)

    # 8. sfx_axiom_wave.ogg : grand accord pur à la défaite d'un Boss / Onde d'Axiome (2.4 s)
    n = int(SR * 2.4)
    t = np.arange(n) / SR
    env = np.clip(t / 0.045, 0.0, 1.0) * np.exp(-t / 0.95)
    chord = np.zeros((n, 2), dtype=np.float64)
    for idx, f in enumerate([73.42, 110.0, 146.83, 220.0, 293.66, 369.99]):  # D5/maj9 noble grave
        w = 0.42 / (1.0 + idx * 0.42)
        chord[:, 0] += np.sin(TAU * f * t + idx * 0.1) * w
        chord[:, 1] += np.sin(TAU * (f * 1.0012) * t + idx * 0.3) * w
    chord *= env[:, None]
    vc = fft_filter(trim_fade(victory, 1.8, 0.01, 0.6), 50.0, 1800.0, 2.8)
    chord[: vc.shape[0]] += vc * 0.45
    save_ogg(trim_fade(fft_filter(chord, 36.0, 2200.0, 2.8), 2.4, 0.01, 0.55), "sfx_axiom_wave.ogg", peak_db=-2.0)

    # 9. sfx_pogo_bounce.ogg : rebond sec et net (110 ms)
    s = fft_filter(trim_fade(pogo, 0.11, 0.001, 0.032), 180.0, 2800.0, 2.4) * 0.72
    st = fft_filter(karplus(164.81, 0.11, 0.975, 106), 90.0, 1400.0, 2.6)
    out = np.zeros_like(st)
    out[: s.shape[0]] += s
    out += st * 0.58
    save_ogg(trim_fade(out, 0.11, 0.001, 0.03), "sfx_pogo_bounce.ogg", peak_db=-2.8)

    # 10. sfx_heal_resonance.ogg : harmonique dorée calme (450 ms)
    n = int(SR * 0.45)
    t = np.arange(n) / SR
    env = np.clip(t / 0.04, 0.0, 1.0) * np.exp(-t / 0.19)
    h = (np.sin(TAU * 220.0 * t) * 0.42 + np.sin(TAU * 330.0 * t) * 0.30 + np.sin(TAU * 440.0 * t) * 0.14) * env
    s = np.stack([h, np.roll(h, 24)], axis=1)
    save_ogg(trim_fade(fft_filter(s, 120.0, 1800.0, 2.8), 0.45, 0.01, 0.14), "sfx_heal_resonance.ogg", peak_db=-4.2)


TAU = 2.0 * math.pi


def main() -> None:
    build_ambience_loops()
    build_new_sfx()
    print("Generated fullgame offline audio bank in", OUT_DIR)


if __name__ == "__main__":
    main()
