#!/usr/bin/env python3
"""
Bande-son 1.0 hors-ligne (.ogg 48 kHz) pour « Projet X : L'Atlas de l'Astrolabe ».
- ZÉRO percussion / ZÉRO « toc-clac » dans TOUTES les ambiances d'exploration.
- Vraies nappes atmosphériques musicales, lentes, profondes et chaudes (esprit Hollow Knight / GRIS) :
  accords ouverts en quintes/neuvièmes, synthèse additive douce, filtre passe-bas modulé (< 750 Hz, LFO 0.08–0.15 Hz),
  et rares harmoniques cristallines lointaines espacées de plusieurs secondes.
- Identités harmoniques cohérentes lors des crossfades MathField :
  Origine (Ré dorien), Algèbre (La mineur chaud), Analyse (Fa lydien aérien),
  Polaire (Mi suspendu), 3D/4D (Do# grave profond très filtré).
- Combat duel : basse profonde pulsée douce sans claquement.
- Boss : cordes synthétiques graves filtrées + basse tendue + timbales/taiko feutrés espacés (+ couche Phase 2/3).
- Nouveaux SFX nobles : sfx_altar_awake, sfx_beacon_lit, sfx_gate_open, sfx_boss_intro.
"""
import math
import os
import subprocess
import tempfile
import wave
import numpy as np

SR = 48000
TAU = 2.0 * math.pi
OUT_DIR = "/home/aurel/GAME/godot-projet-x/game/audio/assets"
os.makedirs(OUT_DIR, exist_ok=True)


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
    xf = SR * 3
    raw = rng.normal(0.0, 1.0, (n + xf, 2))
    bed = raw[:n].copy()
    w = 0.5 - 0.5 * np.cos(math.pi * np.linspace(0.0, 1.0, xf))[:, None]
    bed[:xf] = bed[:xf] * w + raw[n : n + xf] * (1.0 - w)
    return bed


def trim_fade(stereo: np.ndarray, max_dur: float, fi_s: float = 0.005, fo_s: float = 0.06) -> np.ndarray:
    if stereo.ndim == 1:
        stereo = np.stack([stereo, stereo], axis=1)
    n = min(stereo.shape[0], int(SR * max_dur))
    out = stereo[:n].copy()
    fi = min(n, max(1, int(SR * fi_s)))
    fo = min(n, max(1, int(SR * fo_s)))
    out[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    out[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    return out


def qfreq(f: float, dur: float) -> float:
    return max(1.0 / dur, round(f * dur) / dur)


def make_warm_pad(dur: float, chord_hz: list[tuple[float, float]], cutoff_lo: float, cutoff_hi: float, lfo_cycles: int, shimmer_hz: list[float], seed: int) -> np.ndarray:
    """Nappe additive chaude stéréo à morphing passe-bas (crossfade dual-filter 100 % bouclable sans clic)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    raw = np.zeros((n, 2), dtype=np.float64)
    rng = np.random.default_rng(seed)

    for idx, (f_base, amp) in enumerate(chord_hz):
        # 2 voix légèrement désaccordées en cycles entiers sur dur pour un chorus organique bouclable
        f0 = qfreq(f_base, dur)
        df = 1.0 / dur  # 0.0625 Hz pour 16 s -> battement soyeux sans cassure de boucle
        ph_l = rng.uniform(0.0, TAU)
        ph_r = ph_l + 0.7 + idx * 0.4
        env_l = 0.62 + 0.38 * np.sin(TAU * (max(1, (idx % 2) + 1) / dur) * t + idx * 1.3)
        env_r = 0.62 + 0.38 * np.sin(TAU * (max(1, ((idx + 1) % 2) + 1) / dur) * t + idx * 1.3 + 1.4)
        for h, h_w in [(1, 1.0), (2, 0.34), (3, 0.14), (4, 0.05)]:
            if f0 * h > cutoff_hi * 1.45:
                continue
            raw[:, 0] += (np.sin(TAU * (f0 * h) * t + ph_l) + 0.55 * np.sin(TAU * ((f0 + df) * h) * t + ph_l * 0.5)) * (amp * h_w) * env_l
            raw[:, 1] += (np.sin(TAU * (f0 * h) * t + ph_r) + 0.55 * np.sin(TAU * ((f0 - df) * h) * t + ph_r * 0.5)) * (amp * h_w) * env_r

    # Air de velours très discret sous 220 Hz
    air = fft_filter(loopable_noise(n, seed + 100), 28.0, 210.0, 3.2) * 0.08
    # Morphing filtre passe-bas via LFO lent (0.08–0.15 Hz)
    dark = fft_filter(raw, 28.0, cutoff_lo, 3.2)
    bright = fft_filter(raw, 28.0, cutoff_hi, 3.0)
    lfo = (0.5 - 0.5 * np.cos(TAU * (lfo_cycles / dur) * t))[:, None]
    out = dark * (1.0 - lfo) + bright * lfo + air

    # Rares harmoniques cristallines lointaines espacées de plusieurs secondes (attaque lente = 0 percussion !)
    if shimmer_hz:
        sh = np.zeros((n, 2), dtype=np.float64)
        step_s = dur / max(1, len(shimmer_hz))
        for i, sf in enumerate(shimmer_hz):
            center_s = (i + 0.35) * step_s
            note_dur = 4.6
            # Enveloppe en cloche circulaire douce (wrap sans couture)
            dt_wrap = np.abs(((t - center_s + dur * 0.5) % dur) - dur * 0.5)
            win = np.where(dt_wrap < note_dur * 0.5, 0.5 + 0.5 * np.cos(math.pi * dt_wrap / (note_dur * 0.5)), 0.0) ** 2.1
            fq = qfreq(sf, dur)
            pan = 0.28 + 0.44 * ((i % 2))
            sig = (np.sin(TAU * fq * t) * 0.8 + np.sin(TAU * fq * 2.0 * t) * 0.2) * win * 0.065
            sh[:, 0] += sig * math.sqrt(1.0 - pan)
            sh[:, 1] += sig * math.sqrt(pan)
        out += fft_filter(sh, 180.0, 1450.0, 2.6)

    return out


def make_taiko(freq: float, dur: float, seed: int) -> np.ndarray:
    """Timbale / taiko grave feutré (zéro clic aigu, zéro clap)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)
    f_env = freq * (1.0 + 0.55 * np.exp(-t / 0.045))
    phase = np.cumsum(TAU * f_env / SR)
    body = np.sin(phase) * np.clip(t / 0.012, 0.0, 1.0) * np.exp(-t / 0.24)
    skin = rng.normal(0.0, 1.0, (n, 2)) * (np.clip(t / 0.010, 0.0, 1.0) * np.exp(-t / 0.08))[:, None]
    s = np.stack([body, body], axis=1) * 0.85 + fft_filter(skin, 40.0, 240.0, 3.0) * 0.35
    return fft_filter(s, 28.0, 260.0, 3.5)


def build_ambiences() -> None:
    dur = 16.0  # LFO 2 cycles = 0.125 Hz, 1 cycle = 0.0625 Hz

    # 1. Origine : Ré dorien ouvert (D2, A2, F3, A3, E4, C4)
    s_orig = make_warm_pad(
        dur,
        [(73.42, 0.42), (110.00, 0.30), (146.83, 0.22), (174.61, 0.14), (261.63, 0.10), (329.63, 0.08)],
        cutoff_lo=260.0, cutoff_hi=620.0, lfo_cycles=2,
        shimmer_hz=[587.33, 440.00, 659.25], seed=101,
    )
    save_ogg(s_orig, "amb_origin_void.ogg", peak_db=-12.5)

    # 2. Algèbre : La mineur chaud (A1, E2, A2, C3, G3, B3) — zéro percussion !
    s_alg = make_warm_pad(
        dur,
        [(55.00, 0.44), (82.41, 0.32), (110.00, 0.24), (130.81, 0.18), (196.00, 0.12), (246.94, 0.08)],
        cutoff_lo=280.0, cutoff_hi=680.0, lfo_cycles=2,
        shimmer_hz=[440.00, 523.25, 392.00], seed=202,
    )
    save_ogg(s_alg, "amb_algebra_pulse.ogg", peak_db=-12.5)

    # 3. Analyse : Fa lydien aérien (F2, C3, A3, E4, G3, B3)
    s_ana = make_warm_pad(
        dur,
        [(87.31, 0.38), (130.81, 0.30), (174.61, 0.20), (220.00, 0.16), (246.94, 0.10), (329.63, 0.10)],
        cutoff_lo=310.0, cutoff_hi=740.0, lfo_cycles=2,
        shimmer_hz=[659.25, 523.25, 783.99, 440.00], seed=303,
    )
    save_ogg(s_ana, "amb_analysis_wave.ogg", peak_db=-12.0)

    # 4. Polaire : Mi suspendu circulaire (E2, B2, A2, D3, G3)
    s_pol = make_warm_pad(
        dur,
        [(82.41, 0.40), (110.00, 0.28), (123.47, 0.24), (146.83, 0.16), (196.00, 0.12), (293.66, 0.08)],
        cutoff_lo=300.0, cutoff_hi=710.0, lfo_cycles=2,
        shimmer_hz=[587.33, 493.88, 659.25], seed=404,
    )
    save_ogg(s_pol, "amb_polar_harmonic.ogg", peak_db=-12.0)

    # 5. 3D/4D : Do# grave profond (C#2, G#2, E3, B3) très filtré passe-bas
    s_dim = make_warm_pad(
        dur,
        [(69.30, 0.48), (103.83, 0.32), (138.59, 0.20), (164.81, 0.12), (246.94, 0.08)],
        cutoff_lo=170.0, cutoff_hi=390.0, lfo_cycles=2,
        shimmer_hz=[415.30, 329.63], seed=505,
    )
    save_ogg(s_dim, "amb_dimension_deep.ogg", peak_db=-12.0)

    # 6. Duel : basse profonde pulsée douce (zéro claquement, zéro percussion sèche !)
    ddur = 12.0
    dn = int(SR * ddur)
    dt = np.arange(dn, dtype=np.float64) / SR
    f_d = qfreq(55.0, ddur)
    f_a = qfreq(73.42, ddur)
    pulse = 0.42 + 0.58 * (0.5 - 0.5 * np.cos(TAU * (8.0 / ddur) * dt)) ** 1.6  # houle douce lente
    bass = (np.sin(TAU * f_d * dt) * 0.65 + np.sin(TAU * f_d * 2.0 * dt) * 0.18 + np.sin(TAU * f_a * dt) * 0.24) * pulse
    pad_d = np.stack([bass, np.roll(bass, 45)], axis=1)
    save_ogg(fft_filter(pad_d, 28.0, 240.0, 3.5), "amb_duel_pulse.ogg", peak_db=-10.0)

    # 7. Boss Phase 1 : cordes synthétiques graves filtrées + basse tendue + timbales/taiko feutrés espacés
    bdur = 12.0
    bn = int(SR * bdur)
    bt = np.arange(bn, dtype=np.float64) / SR
    strings = make_warm_pad(
        bdur,
        [(73.42, 0.40), (110.00, 0.34), (146.83, 0.28), (174.61, 0.22), (220.00, 0.18), (293.66, 0.14)],
        cutoff_lo=380.0, cutoff_hi=980.0, lfo_cycles=2, shimmer_hz=[], seed=606,
    )
    b_pulse = 0.48 + 0.52 * (0.5 - 0.5 * np.cos(TAU * (12.0 / bdur) * bt)) ** 2.0
    bbass = (np.sin(TAU * qfreq(55.0, bdur) * bt) * 0.55 + np.sin(TAU * qfreq(73.42, bdur) * bt) * 0.35) * b_pulse
    buf = strings * 0.72 + np.stack([bbass, bbass], axis=1) * 0.36
    tk_lo = make_taiko(58.0, 0.75, 61)
    tk_md = make_taiko(82.0, 0.55, 62)
    # Timbales sourdes espacées (tous les 1.5 s et 3.0 s) — jamais de clap ni toc aigu
    for k in range(8):
        s0 = int(k * 1.5 * SR)
        tk = tk_lo if (k % 2 == 0) else tk_md
        g = 0.52 if (k % 2 == 0) else 0.34
        e = min(bn, s0 + tk.shape[0])
        buf[s0:e] += tk[: e - s0] * g
    save_ogg(fft_filter(buf, 26.0, 960.0, 3.0), "music_boss_tension.ogg", peak_db=-6.5)

    # 8. Boss Phase 2/3 : couche d'intensité dramatique (cordes hautes douces + taiko doublé feutré)
    hi_str = make_warm_pad(
        bdur,
        [(146.83, 0.28), (220.00, 0.30), (261.63, 0.22), (329.63, 0.20), (349.23, 0.14)],
        cutoff_lo=520.0, cutoff_hi=1350.0, lfo_cycles=3, shimmer_hz=[587.33, 659.25], seed=707,
    )
    buf2 = hi_str * 0.62
    for k in range(16):
        s0 = int(k * 0.75 * SR)
        g = 0.36 if (k % 4 == 0) else 0.18
        e = min(bn, s0 + tk_lo.shape[0])
        buf2[s0:e] += tk_lo[: e - s0] * g
    save_ogg(fft_filter(buf2, 40.0, 1250.0, 2.8), "music_boss_phase2.ogg", peak_db=-7.5)


def build_sfx() -> None:
    rng = np.random.default_rng(909)

    def tone_chord(freqs: list[float], dur: float, stagger: float = 0.0, hi_cut: float = 2200.0) -> np.ndarray:
        n = int(SR * dur)
        t = np.arange(n, dtype=np.float64) / SR
        out = np.zeros((n, 2), dtype=np.float64)
        for i, f in enumerate(freqs):
            delay = i * stagger
            lt = np.maximum(0.0, t - delay)
            active = t >= delay
            env = np.where(active, np.clip(lt / 0.035, 0.0, 1.0) * np.exp(-lt / (dur * 0.42)), 0.0)
            w = 0.45 / (1.0 + i * 0.28)
            out[:, 0] += (np.sin(TAU * f * t) + 0.22 * np.sin(TAU * f * 2.0 * t)) * env * w
            out[:, 1] += (np.sin(TAU * (f * 1.0018) * t + 0.3) + 0.22 * np.sin(TAU * f * 2.0 * t + 0.5)) * env * w
        return fft_filter(out, 45.0, hi_cut, 2.8)

    # 1. sfx_altar_awake.ogg : bel accord ascendant pur (Ré dorien)
    save_ogg(trim_fade(tone_chord([146.83, 220.00, 293.66, 329.63, 440.00, 587.33], 2.1, stagger=0.065, hi_cut=2400.0), 2.1, 0.01, 0.55), "sfx_altar_awake.ogg", peak_db=-3.0)

    # 2. sfx_beacon_lit.ogg : résonance douce de sanctuaire
    save_ogg(trim_fade(tone_chord([220.00, 329.63, 440.00, 523.25], 1.5, stagger=0.04, hi_cut=2000.0), 1.5, 0.01, 0.45), "sfx_beacon_lit.ogg", peak_db=-4.0)

    # 3. sfx_gate_open.ogg : ouverture cristalline de Barrière d'Axiome
    save_ogg(trim_fade(tone_chord([196.00, 293.66, 392.00, 493.88, 587.33], 1.35, stagger=0.035, hi_cut=2600.0), 1.35, 0.008, 0.38), "sfx_gate_open.ogg", peak_db=-3.5)

    # 4. sfx_boss_intro.ogg : souffle grave dramatique à l'entrée d'un Boss
    n = int(SR * 1.8)
    t = np.arange(n) / SR
    env = np.clip(t / 0.14, 0.0, 1.0) * np.exp(-t / 0.72)
    f_sw = 62.0 * (1.0 - 0.16 * (t / 1.8))
    ph = np.cumsum(TAU * f_sw / SR)
    sub = (np.sin(ph) * 0.75 + np.sin(ph * 1.5) * 0.28 + np.sin(ph * 2.0) * 0.14) * env
    air = fft_filter(rng.normal(0.0, 1.0, (n, 2)) * env[:, None], 35.0, 320.0, 3.0) * 0.35
    s_bi = np.stack([sub, np.roll(sub, 32)], axis=1) + air
    save_ogg(trim_fade(fft_filter(s_bi, 28.0, 420.0, 3.2), 1.8, 0.015, 0.45), "sfx_boss_intro.ogg", peak_db=-2.8)

    # SFX existants conservés & adoucis (sans dépendance aux vieux samples V1)
    save_ogg(trim_fade(tone_chord([440.0, 659.25], 0.14, 0.01, 1800.0), 0.14, 0.004, 0.05), "sfx_vector_aim.ogg", peak_db=-8.5)
    save_ogg(trim_fade(tone_chord([146.83, 293.66, 440.0], 0.24, 0.012, 2000.0), 0.24, 0.003, 0.08), "sfx_vector_tp.ogg", peak_db=-4.2)
    save_ogg(trim_fade(tone_chord([110.0, 82.41, 73.42], 0.34, 0.025, 1100.0), 0.34, 0.005, 0.12), "sfx_gravity_flip.ogg", peak_db=-4.2)
    save_ogg(trim_fade(tone_chord([164.81, 246.94, 329.63], 0.24, 0.015, 1400.0), 0.24, 0.005, 0.08), "sfx_k_shift.ogg", peak_db=-5.0)
    save_ogg(trim_fade(tone_chord([220.0, 329.63, 493.88], 0.22, 0.012, 2200.0), 0.22, 0.003, 0.07), "sfx_complex_rot.ogg", peak_db=-4.5)
    save_ogg(trim_fade(tone_chord([261.63, 392.0], 0.18, 0.015, 1500.0), 0.18, 0.008, 0.06), "sfx_w_slice.ogg", peak_db=-7.5)
    save_ogg(trim_fade(tone_chord([110.0, 146.83, 220.0, 293.66], 0.55, 0.03, 1400.0), 0.55, 0.01, 0.18), "sfx_asymptote_return.ogg", peak_db=-5.0)
    save_ogg(trim_fade(tone_chord([73.42, 110.0, 146.83, 220.0, 293.66, 369.99, 440.0], 2.8, 0.045, 2100.0), 2.8, 0.015, 0.75), "sfx_axiom_wave.ogg", peak_db=-2.2)
    save_ogg(trim_fade(tone_chord([196.0, 293.66], 0.14, 0.008, 1800.0), 0.14, 0.002, 0.05), "sfx_pogo_bounce.ogg", peak_db=-4.5)
    save_ogg(trim_fade(tone_chord([220.0, 329.63, 440.0, 659.25], 0.72, 0.04, 1900.0), 0.72, 0.012, 0.24), "sfx_heal_resonance.ogg", peak_db=-4.5)


def main() -> None:
    build_ambiences()
    build_sfx()
    print("Generated 1.0 atmospheric audio bank cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
