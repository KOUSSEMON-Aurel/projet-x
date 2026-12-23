#!/usr/bin/env python3
"""
Bande-son Studio v2.0 hors-ligne (.ogg 48 kHz stéréo) pour « Projet X : L'Atlas Vivant ».
- Vraie réverbération stéréo algorithmique Schroeder / Freeverb (4 peignes passe-bas parallèles
  + 2 passe-tout en série, décalage stéréo G/D) par convolution FFT circulaire (0 clic de boucle).
- Enrichissement harmonique organique (chorus ±2.5 cents) + filtres passe-bas doux (< 780 Hz en exploration).
- ZÉRO percussion dans les 7 nappes de domaines d'exploration ; cordes graves & taiko feutrés en Boss uniquement.
- Normalisation RMS homogène entre les 7 domaines (-14.0 dBFS RMS) & plafond strict <= -2.0 dBFS (0 écrêtage).
- 10 boucles : 7 domaines (dont amb_polar_harmonic panoramique circulaire, amb_algebra_pulse basse organique,
  amb_fractal_golden Sol dorien + harpe Karplus-Strong Fibonacci 1-1-2-3, amb_topology_ether Si mineur + souffles inversés)
  + duel + boss P1 + boss P2.
- 40 SFX multicouches : combo 3 frappes musicales, 4 pas par surface, 5 notes doriennes,
  3 variations jump/dodge/parry, shard_collect, portal_whoosh (Doppler stéréo),
  stochastic_lock, boss_phase, heal_channel (montée douce), et 14 SFX signature v1 réhaussés.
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


def save_ogg(
    stereo: np.ndarray,
    filename: str,
    peak_db: float = -3.0,
    target_rms_db: float | None = None,
    max_peak_db: float = -2.0,
) -> None:
    arr = np.asarray(stereo, dtype=np.float64)
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
    if not np.all(np.isfinite(arr)):
        raise ValueError(f"Non-finite audio generated for {filename}")
    # Suppression DC offset
    arr = arr - np.mean(arr, axis=0, keepdims=True)
    if target_rms_db is not None:
        cur_rms = float(np.sqrt(np.mean(arr ** 2))) + 1e-12
        arr = arr * ((10.0 ** (target_rms_db / 20.0)) / cur_rms)
        ceil_lin = 10.0 ** (max_peak_db / 20.0)
        peak = float(np.max(np.abs(arr))) + 1e-12
        if peak > ceil_lin:
            # Limiteur doux transparent à genou progressif puis clamp de sécurité
            knee = ceil_lin * 0.82
            mag = np.abs(arr)
            over = np.maximum(0.0, mag - knee)
            headroom = ceil_lin - knee
            shaped = np.where(mag > knee, knee + headroom * np.tanh(over / max(headroom, 1e-9)), mag)
            arr = np.sign(arr) * shaped
            peak2 = float(np.max(np.abs(arr))) + 1e-12
            if peak2 > ceil_lin:
                arr = arr * (ceil_lin / peak2)
    else:
        peak = float(np.max(np.abs(arr))) + 1e-12
        arr = arr * ((10.0 ** (peak_db / 20.0)) / peak)

    # PCM 24-bit propre -> Vorbis q=6 (48 kHz stéréo transparent)
    scaled = np.clip(arr * 8388607.0, -8388607.0, 8388607.0).astype(np.int32)
    raw_u8 = scaled.view(np.uint8).reshape(-1, 4)[:, :3]
    out_path = os.path.join(OUT_DIR, filename)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    try:
        with wave.open(wav_path, "wb") as wf:
            wf.setnchannels(2)
            wf.setsampwidth(3)
            wf.setframerate(SR)
            wf.writeframes(raw_u8.tobytes())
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
        out[:, ch] = np.fft.irfft(np.fft.rfft(stereo[:, ch]) * mask, n=n)
    return out


def _schroeder_transfer(
    freqs: np.ndarray,
    rt60: float,
    ch: int,
    damp_hz: float = 2400.0,
    seed: int = 77,
    fft_n: int = 0,
) -> np.ndarray:
    """
    Réponse fréquentielle exacte Schroeder / Freeverb :
    - 4 filtres en peigne passe-bas en parallèle (délais premiers décalés G/D pour vraie largeur cathédrale)
    - 2 filtres passe-tout en série (diffusion sans coloration métallique)
    - 1 couche légère de réflexions précoces + queue diffuse veloutée.
    """
    # Temps de retard en secondes (Freeverb spread +1.35 ms sur le canal droit)
    comb_ms_l = (29.7, 37.1, 41.1, 43.7)
    comb_ms_r = (31.05, 38.45, 42.55, 45.15)
    ap_ms_l = (5.0, 1.7)
    ap_ms_r = (5.55, 2.08)
    comb_ms = comb_ms_l if ch == 0 else comb_ms_r
    ap_ms = ap_ms_l if ch == 0 else ap_ms_r

    w = TAU * freqs
    # Amortissement passe-bas 1-pôle dans la boucle des peignes (chaleur organique)
    h_lp = 1.0 / (1.0 + 1j * (freqs / max(300.0, damp_hz)))
    h_combs = np.zeros_like(freqs, dtype=np.complex128)
    for ms in comb_ms:
        tau = ms * 0.001
        g0 = min(0.955, 10.0 ** (-3.0 * tau / max(0.25, rt60)))
        z_d = np.exp(-1j * w * tau)
        h_combs += 0.25 / (1.0 - (g0 * h_lp) * z_d)

    # 2 filtres passe-tout en série (module unitaire, diffusion dense)
    a_ap = 0.68
    h_ap = np.ones_like(freqs, dtype=np.complex128)
    for ms in ap_ms:
        tau = ms * 0.001
        z_a = np.exp(-1j * w * tau)
        h_ap *= (-a_ap + z_a) / (1.0 - a_ap * z_a)

    h_schroeder = h_combs * h_ap

    # Premières réflexions discrètes stéréo + léger voile diffus pour densité modale soyeuse
    er_taps = [(0.017, 0.34), (0.029, 0.27), (0.043, 0.21), (0.061, 0.15)] if ch == 0 else [
        (0.021, 0.34), (0.035, 0.27), (0.051, 0.21), (0.071, 0.15)
    ]
    h_er = np.zeros_like(freqs, dtype=np.complex128)
    for tau, gain in er_taps:
        h_er += gain * np.exp(-1j * w * tau)

    # Micro-queue diffuse stochastique pour lisser les modes sur les attaques pincées
    ir_len = min(fft_n if fft_n > 0 else SR * 4, int(SR * min(3.2, rt60 * 1.15)))
    rng = np.random.default_rng(seed + ch * 997)
    t_ir = np.arange(ir_len, dtype=np.float64) / SR
    velvet = rng.normal(0.0, 1.0, ir_len) * np.exp(-t_ir / max(0.12, rt60 * 0.34)) * np.clip(t_ir / 0.018, 0.0, 1.0)
    h_diff = np.fft.rfft(velvet, n=fft_n if fft_n > 0 else len(freqs) * 2 - 2)
    h_diff /= (np.sqrt(np.mean(np.abs(h_diff) ** 2)) + 1e-12)

    h_schroeder /= (np.sqrt(np.mean(np.abs(h_schroeder) ** 2)) + 1e-12)
    h_tot = h_schroeder * 0.68 + h_diff * 0.32 + h_er * 0.18

    # Façonnage passe-bande de la réverbe (pas de boue sub-grave ni de sifflement aigu)
    bp = (1.0 / np.sqrt(1.0 + (105.0 / np.maximum(freqs, 1e-3)) ** 4.0)) * (
        1.0 / np.sqrt(1.0 + (freqs / max(900.0, damp_hz * 1.35)) ** 4.0)
    )
    h_tot *= bp
    passband = (freqs >= 120.0) & (freqs <= min(2200.0, damp_hz))
    rms_norm = float(np.sqrt(np.mean(np.abs(h_tot[passband]) ** 2))) + 1e-12
    return h_tot / rms_norm


def apply_reverb_circular(
    stereo: np.ndarray,
    wet: float = 0.36,
    rt60: float = 2.6,
    damp_hz: float = 2200.0,
    seed: int = 77,
) -> np.ndarray:
    """Convolution FFT circulaire Schroeder / Freeverb : raccord de boucle mathématiquement exact (0 clic)."""
    n = stereo.shape[0]
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    out = np.empty_like(stereo)
    dry_g = math.sqrt(max(0.0, 1.0 - wet * 0.55))
    wet_g = wet
    for ch in range(2):
        h = _schroeder_transfer(freqs, rt60, ch, damp_hz=damp_hz, seed=seed, fft_n=n)
        rev = np.fft.irfft(np.fft.rfft(stereo[:, ch]) * h, n=n)
        out[:, ch] = stereo[:, ch] * dry_g + rev * wet_g
    return out


def apply_reverb_linear(
    stereo: np.ndarray,
    wet: float = 0.28,
    rt60: float = 1.2,
    damp_hz: float = 2800.0,
    seed: int = 88,
) -> np.ndarray:
    """Réverbe linéaire Schroeder / Freeverb zero-padded pour SFX one-shot."""
    n = stereo.shape[0]
    pad = int(SR * min(2.6, rt60 * 1.35))
    fft_n = 1 << int(math.ceil(math.log2(max(2, n + pad))))
    freqs = np.fft.rfftfreq(fft_n, 1.0 / SR)
    out = np.zeros((n, 2), dtype=np.float64)
    dry_g = math.sqrt(max(0.0, 1.0 - wet * 0.40))
    for ch in range(2):
        h = _schroeder_transfer(freqs, rt60, ch, damp_hz=damp_hz, seed=seed, fft_n=fft_n)
        rev = np.fft.irfft(np.fft.rfft(stereo[:, ch], n=fft_n) * h, n=fft_n)[:n]
        out[:, ch] = stereo[:, ch] * dry_g + rev * wet
    return out


def loopable_noise(n: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    xf = min(n // 2, SR * 3)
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
    # Courbe cosinus lissée pour zéro discontinuité de pente
    out[:fi] *= (0.5 - 0.5 * np.cos(math.pi * np.linspace(0.0, 1.0, fi)))[:, None]
    out[-fo:] *= (0.5 + 0.5 * np.cos(math.pi * np.linspace(0.0, 1.0, fo)))[:, None]
    return out


def qfreq(f: float, dur: float) -> float:
    return max(1.0 / dur, round(f * dur) / dur)


def make_warm_pad(
    dur: float,
    chord_hz: list[tuple[float, float]],
    cutoff_lo: float,
    cutoff_hi: float,
    lfo_cycles: int,
    shimmer_hz: list[float],
    seed: int,
    wet: float = 0.36,
    rt60: float = 2.8,
    max_cut: float = 740.0,
) -> np.ndarray:
    """Nappe additive chaude stéréo ±2.5 cents chorus + filtre passe-bas modulé + réverbe Schroeder circulaire."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    raw = np.zeros((n, 2), dtype=np.float64)
    rng = np.random.default_rng(seed)

    for idx, (f_base, amp) in enumerate(chord_hz):
        f0 = qfreq(f_base, dur)
        # Désaccordage ~±2.5 cents quantifié sur cycles entiers -> raccord 100 % sans clic
        det = f0 * (2.0 ** (2.5 / 1200.0) - 1.0)
        df = max(1.0 / dur, round(det * dur) / dur)
        ph_l = rng.uniform(0.0, TAU)
        ph_r = ph_l + 0.85 + idx * 0.47
        env_l = 0.64 + 0.36 * np.sin(TAU * (max(1, (idx % 2) + 1) / dur) * t + idx * 1.3)
        env_r = 0.64 + 0.36 * np.sin(TAU * (max(1, ((idx + 1) % 2) + 1) / dur) * t + idx * 1.3 + 1.4)
        for h, h_w in [(1, 1.0), (2, 0.34), (3, 0.14), (4, 0.05)]:
            if f0 * h > cutoff_hi * 1.45:
                continue
            raw[:, 0] += (
                np.sin(TAU * (f0 * h) * t + ph_l)
                + 0.54 * np.sin(TAU * ((f0 + df) * h) * t + ph_l * 0.5)
                + 0.28 * np.sin(TAU * ((f0 - df) * h) * t + ph_l * 1.2)
            ) * (amp * h_w) * env_l
            raw[:, 1] += (
                np.sin(TAU * (f0 * h) * t + ph_r)
                + 0.54 * np.sin(TAU * ((f0 - df) * h) * t + ph_r * 0.5)
                + 0.28 * np.sin(TAU * ((f0 + df) * h) * t + ph_r * 1.2)
            ) * (amp * h_w) * env_r

    air = fft_filter(loopable_noise(n, seed + 100), 32.0, 210.0, 3.2) * 0.065
    dark = fft_filter(raw, 28.0, cutoff_lo, 3.2)
    bright = fft_filter(raw, 28.0, cutoff_hi, 3.0)
    lfo = (0.5 - 0.5 * np.cos(TAU * (lfo_cycles / dur) * t))[:, None]
    out = dark * (1.0 - lfo) + bright * lfo + air

    if shimmer_hz:
        sh = np.zeros((n, 2), dtype=np.float64)
        step_s = dur / max(1, len(shimmer_hz))
        for i, sf in enumerate(shimmer_hz):
            center_s = (i + 0.38) * step_s
            note_dur = 5.0
            dt_wrap = np.abs(((t - center_s + dur * 0.5) % dur) - dur * 0.5)
            win = np.where(
                dt_wrap < note_dur * 0.5,
                0.5 + 0.5 * np.cos(math.pi * dt_wrap / (note_dur * 0.5)),
                0.0,
            ) ** 2.0
            fq = qfreq(sf, dur)
            pan = 0.24 + 0.52 * (i % 2)
            sig = (np.sin(TAU * fq * t) * 0.85 + np.sin(TAU * fq * 2.0 * t) * 0.15) * win * 0.075
            sh[:, 0] += sig * math.sqrt(1.0 - pan)
            sh[:, 1] += sig * math.sqrt(pan)
        out += fft_filter(sh, 180.0, min(max_cut, 740.0), 3.0)

    out = apply_reverb_circular(out, wet=wet, rt60=rt60, damp_hz=min(1800.0, max_cut * 2.2), seed=seed + 333)
    return fft_filter(out, 26.0, max_cut, 3.8)


def make_karplus_pluck(freq: float, dur: float, seed: int) -> np.ndarray:
    """Pincement doux Karplus-Strong normalisé (harpe / Fibonacci doré, zéro transitoire sec)."""
    rng = np.random.default_rng(seed)
    n = int(SR * dur)
    period = max(4, int(round(SR / freq)))
    buf = fft_filter(rng.normal(0.0, 1.0, period), 90.0, 1300.0, 2.2)[:, 0]
    buf /= (float(np.max(np.abs(buf))) + 1e-12)
    out = np.zeros(n, dtype=np.float64)
    p = 0
    for i in range(n):
        v = buf[p]
        out[i] = v
        nxt = buf[(p + 1) % period]
        buf[p] = 0.4965 * (v + nxt)
        p = (p + 1) % period
    # Attaque veloutée (24 ms cosinus) + extinction douce -> zéro clic percussif
    t = np.arange(n, dtype=np.float64) / SR
    att = np.where(t < 0.024, 0.5 - 0.5 * np.cos(math.pi * t / 0.024), 1.0)
    rel = np.where(t > dur - 0.18, 0.5 + 0.5 * np.cos(math.pi * np.clip((t - (dur - 0.18)) / 0.18, 0.0, 1.0)), 1.0)
    out *= att * np.exp(-t / 1.45) * rel
    out /= (float(np.max(np.abs(out))) + 1e-12)
    return out


def make_taiko(freq: float, dur: float, seed: int) -> np.ndarray:
    """Taiko / timbale grave feutrée pour musique de Boss (maillet doux, zéro clic sec aigu)."""
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR
    rng = np.random.default_rng(seed)
    f_env = freq * (1.0 + 0.48 * np.exp(-t / 0.052))
    phase = np.cumsum(TAU * f_env / SR)
    att = np.where(t < 0.016, 0.5 - 0.5 * np.cos(math.pi * t / 0.016), 1.0)
    body = (np.sin(phase) * 0.88 + np.sin(phase * 1.5) * 0.16) * att * np.exp(-t / 0.28)
    skin = rng.normal(0.0, 1.0, (n, 2)) * (att * np.exp(-t / 0.085))[:, None]
    s = np.stack([body, body], axis=1) * 0.88 + fft_filter(skin, 42.0, 210.0, 3.2) * 0.30
    return fft_filter(s, 28.0, 240.0, 3.6)


def build_ambiences() -> None:
    dur = 16.0
    n = int(SR * dur)
    t = np.arange(n, dtype=np.float64) / SR

    # 1. L'Origine — Ré dorien profond, chaud et méditatif, réverbe vaste (< 780 Hz, 0 percussion)
    origin = make_warm_pad(
        dur,
        [(73.42, 0.42), (110.00, 0.30), (146.83, 0.24), (174.61, 0.15), (261.63, 0.10), (329.63, 0.08)],
        260.0, 600.0, 2, [587.33, 440.00, 659.25], 101, wet=0.38, rt60=3.1, max_cut=735.0,
    )
    save_ogg(origin, "amb_origin_void.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 2. Algèbre — La mineur chaud + très douce pulsation grave organique (0 percussion sèche)
    alg_pad = make_warm_pad(
        dur,
        [(55.00, 0.42), (82.41, 0.32), (110.00, 0.24), (130.81, 0.18), (196.00, 0.12), (246.94, 0.08)],
        270.0, 640.0, 2, [440.00, 523.25, 392.00], 202, wet=0.34, rt60=2.6, max_cut=735.0,
    )
    # Pulsation sub-grave organique (respiration 0.5 Hz, 8 cycles exacts sur 16 s)
    f_a1 = qfreq(55.00, dur)
    f_e2 = qfreq(82.41, dur)
    org_env = (0.30 + 0.70 * (0.5 - 0.5 * np.cos(TAU * (8.0 / dur) * t)) ** 1.8)
    org_sub = (np.sin(TAU * f_a1 * t) * 0.72 + np.sin(TAU * f_e2 * t) * 0.28) * org_env * 0.26
    alg_out = fft_filter(alg_pad + np.stack([org_sub, org_sub], axis=1), 26.0, 735.0, 3.8)
    save_ogg(alg_out, "amb_algebra_pulse.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 3. Analyse — Fa lydien aérien, filtre en vague lente comme une respiration de courbe
    ana = make_warm_pad(
        dur,
        [(87.31, 0.38), (130.81, 0.30), (174.61, 0.22), (220.00, 0.16), (246.94, 0.11), (329.63, 0.10)],
        260.0, 700.0, 2, [659.25, 523.25, 587.33, 440.00], 303, wet=0.38, rt60=2.9, max_cut=740.0,
    )
    save_ogg(ana, "amb_analysis_wave.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 4. Polaire — Mi suspendu circulaire avec panoramique rotatif doux sur les harmoniques
    pol_base = make_warm_pad(
        dur,
        [(82.41, 0.40), (110.00, 0.28), (123.47, 0.24), (146.83, 0.16), (196.00, 0.13), (293.66, 0.09)],
        280.0, 680.0, 2, [587.33, 493.88, 659.25], 404, wet=0.38, rt60=2.8, max_cut=735.0,
    )
    # Séparation basse centrée + médiums/harmoniques en orbite circulaire douce (2 tours / 16 s)
    pol_lo = fft_filter(pol_base, 26.0, 155.0, 3.0)
    pol_hi = pol_base - pol_lo
    orbit_ang = TAU * (2.0 / dur) * t
    pan_l = np.cos(0.25 * math.pi + 0.28 * np.sin(orbit_ang))
    pan_r = np.sin(0.25 * math.pi + 0.28 * np.sin(orbit_ang))
    pol_rot = np.empty_like(pol_base)
    pol_rot[:, 0] = pol_lo[:, 0] + (pol_hi[:, 0] * pan_l + pol_hi[:, 1] * (1.0 - pan_l) * 0.35) * 1.15
    pol_rot[:, 1] = pol_lo[:, 1] + (pol_hi[:, 1] * pan_r + pol_hi[:, 0] * (1.0 - pan_r) * 0.35) * 1.15
    save_ogg(fft_filter(pol_rot, 26.0, 735.0, 3.8), "amb_polar_harmonic.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 5. Dimensions 3D/4D — Do# grave profond et mystérieux, résonances sub-graves filtrées
    dim = make_warm_pad(
        dur,
        [(69.30, 0.48), (103.83, 0.34), (138.59, 0.22), (164.81, 0.13), (246.94, 0.08)],
        165.0, 400.0, 2, [415.30, 329.63], 505, wet=0.42, rt60=3.4, max_cut=680.0,
    )
    save_ogg(dim, "amb_dimension_deep.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 6. Suites & Fractales (Sud-Ouest) — Sol dorien chaleureux + harpe Karplus-Strong rythme Fibonacci (1, 1, 2, 3)
    fr_pad = make_warm_pad(
        dur,
        [(98.00, 0.40), (146.83, 0.30), (196.00, 0.22), (233.08, 0.15), (261.63, 0.11), (349.23, 0.08)],
        245.0, 640.0, 2, [], 606, wet=0.38, rt60=2.8, max_cut=735.0,
    )
    harp = np.zeros((n, 2), dtype=np.float64)
    # 2 phrases exactes au rythme de Fibonacci espacé (1, 1, 2, 3) + respiration 1 unité = 8 s × 2 = 16 s
    fib_times = [0.5, 1.5, 2.5, 4.5, 7.5, 8.5, 9.5, 11.5]
    # Gamme de Sol dorien (G3, Bb3, C4, D4, F4, D4, C4, G3)
    fib_freqs = [196.00, 233.08, 261.63, 293.66, 349.23, 293.66, 261.63, 196.00]
    for i, (ts, ff) in enumerate(zip(fib_times, fib_freqs)):
        pk = make_karplus_pluck(qfreq(ff, dur), 2.8, 610 + i)
        s0 = int(ts * SR)
        pan = 0.28 + 0.44 * (i % 2)
        idxs = (s0 + np.arange(pk.shape[0])) % n
        harp[idxs, 0] += pk * 0.22 * math.sqrt(1.0 - pan)
        harp[idxs, 1] += pk * 0.22 * math.sqrt(pan)
    harp = apply_reverb_circular(fft_filter(harp, 120.0, 710.0, 3.4), wet=0.44, rt60=2.8, damp_hz=1500.0, seed=650)
    save_ogg(fft_filter(fr_pad + harp * 0.95, 26.0, 735.0, 3.8), "amb_fractal_golden.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 7. Topologie & Chaos (Nord-Est) — Si mineur éthéré & cristallin, réverbe longue + souffles harmoniques inversés
    tp_pad = make_warm_pad(
        dur,
        [(61.74, 0.38), (92.50, 0.30), (123.47, 0.26), (146.83, 0.18), (185.00, 0.14), (220.00, 0.10), (293.66, 0.09)],
        235.0, 660.0, 3, [], 707, wet=0.44, rt60=3.5, max_cut=735.0,
    )
    # Souffles harmoniques inversés (crescendo exponentiel inversé qui s'évanouit dans la réverbe circulaire)
    rev_swells = np.zeros((n, 2), dtype=np.float64)
    swell_spec = [(2.2, 369.99, 0.26), (6.0, 440.00, 0.74), (10.2, 493.88, 0.30), (13.8, 587.33, 0.70)]
    for i, (t_peak, sf, pan) in enumerate(swell_spec):
        sw_dur = 2.6
        sw_n = int(SR * sw_dur)
        lt = np.arange(sw_n, dtype=np.float64) / SR
        # Enveloppe inversée : montée exponentielle lente, coupure douce sur les 160 dernières ms
        rise = (np.exp(3.4 * (lt / sw_dur)) - 1.0) / (math.exp(3.4) - 1.0)
        tail_cut = np.where(lt > sw_dur - 0.18, 0.5 + 0.5 * np.cos(math.pi * np.clip((lt - (sw_dur - 0.18)) / 0.18, 0.0, 1.0)), 1.0)
        env = rise * tail_cut * np.clip(lt / 0.20, 0.0, 1.0)
        fq = qfreq(sf, dur)
        s0 = int(((t_peak - sw_dur) % dur) * SR)
        idxs = (s0 + np.arange(sw_n)) % n
        t_seg = idxs / SR
        sig = (np.sin(TAU * fq * t_seg) * 0.80 + np.sin(TAU * fq * 1.5 * t_seg) * 0.20) * env * 0.22
        rev_swells[idxs, 0] += sig * math.sqrt(1.0 - pan)
        rev_swells[idxs, 1] += sig * math.sqrt(pan)
    rev_swells = apply_reverb_circular(fft_filter(rev_swells, 180.0, 720.0, 3.4), wet=0.48, rt60=3.4, damp_hz=1550.0, seed=740)
    save_ogg(fft_filter(tp_pad + rev_swells * 0.85, 26.0, 735.0, 3.8), "amb_topology_ether.ogg", target_rms_db=-14.0, max_peak_db=-3.5)

    # 8. Duel (couche grave de tension proximité ennemis)
    ddur = 12.0
    dn = int(SR * ddur)
    dt = np.arange(dn, dtype=np.float64) / SR
    f_d = qfreq(55.0, ddur)
    f_a = qfreq(73.42, ddur)
    pulse = 0.42 + 0.58 * (0.5 - 0.5 * np.cos(TAU * (8.0 / ddur) * dt)) ** 1.6
    bass = (np.sin(TAU * f_d * dt) * 0.65 + np.sin(TAU * f_d * 2.0 * dt) * 0.18 + np.sin(TAU * f_a * dt) * 0.24) * pulse
    pad_d = apply_reverb_circular(np.stack([bass, np.roll(bass, 45)], axis=1), wet=0.28, rt60=1.8, damp_hz=900.0, seed=808)
    save_ogg(fft_filter(pad_d, 28.0, 260.0, 3.5), "amb_duel_pulse.ogg", target_rms_db=-13.5, max_peak_db=-3.5)

    # 9. Boss Phase 1 — Cordes graves amples + taiko feutrés baignés en réverbe salle circulaire (0 clic)
    bdur = 12.0
    bn = int(SR * bdur)
    bt = np.arange(bn, dtype=np.float64) / SR
    strings = make_warm_pad(
        bdur,
        [(73.42, 0.42), (110.00, 0.34), (146.83, 0.28), (174.61, 0.22), (220.00, 0.18), (293.66, 0.14)],
        380.0, 960.0, 2, [], 909, wet=0.30, rt60=2.2, max_cut=1050.0,
    )
    b_pulse = 0.48 + 0.52 * (0.5 - 0.5 * np.cos(TAU * (12.0 / bdur) * bt)) ** 2.0
    bbass = (np.sin(TAU * qfreq(55.0, bdur) * bt) * 0.55 + np.sin(TAU * qfreq(73.42, bdur) * bt) * 0.35) * b_pulse
    tk_lo = make_taiko(58.0, 0.78, 61)
    tk_md = make_taiko(82.0, 0.58, 62)
    drums = np.zeros((bn, 2), dtype=np.float64)
    for k in range(8):
        s0 = int(k * 1.5 * SR)
        tk = tk_lo if (k % 2 == 0) else tk_md
        g = 0.56 if (k % 2 == 0) else 0.36
        idxs = (s0 + np.arange(tk.shape[0])) % bn
        drums[idxs] += tk * g
    # Vraie réverbe salle circulaire sur les timbales/taiko pour une boucle sans couture
    drums_wet = apply_reverb_circular(drums, wet=0.34, rt60=1.9, damp_hz=1100.0, seed=915)
    buf = strings * 0.74 + np.stack([bbass, bbass], axis=1) * 0.36 + drums_wet
    save_ogg(fft_filter(buf, 26.0, 980.0, 3.2), "music_boss_tension.ogg", target_rms_db=-12.5, max_peak_db=-2.5)

    # 10. Boss Phase 2/3 — Couche d'urgence harmonique + taiko syncopé en réverbe circulaire
    hi_str = make_warm_pad(
        bdur,
        [(146.83, 0.30), (220.00, 0.30), (261.63, 0.22), (329.63, 0.20), (349.23, 0.14)],
        500.0, 1300.0, 3, [587.33, 659.25], 1010, wet=0.34, rt60=2.3, max_cut=1350.0,
    )
    drums2 = np.zeros((bn, 2), dtype=np.float64)
    for k in range(16):
        s0 = int(k * 0.75 * SR)
        g = 0.40 if (k % 4 == 0) else (0.24 if (k % 2 == 0) else 0.16)
        idxs = (s0 + np.arange(tk_lo.shape[0])) % bn
        drums2[idxs] += tk_lo * g
    drums2_wet = apply_reverb_circular(drums2, wet=0.34, rt60=1.8, damp_hz=1200.0, seed=1025)
    buf2 = hi_str * 0.68 + drums2_wet
    save_ogg(fft_filter(buf2, 36.0, 1280.0, 3.0), "music_boss_phase2.ogg", target_rms_db=-13.0, max_peak_db=-2.8)


def build_sfx() -> None:
    rng = np.random.default_rng(2026)

    def tone_chord(
        freqs: list[float],
        dur: float,
        stagger: float = 0.0,
        hi_cut: float = 2200.0,
        rev_wet: float = 0.30,
        rt60: float = 1.2,
    ) -> np.ndarray:
        n = int(SR * dur)
        t = np.arange(n, dtype=np.float64) / SR
        out = np.zeros((n, 2), dtype=np.float64)
        for i, f in enumerate(freqs):
            delay = i * stagger
            lt = np.maximum(0.0, t - delay)
            active = t >= delay
            att = np.where(lt < 0.018, 0.5 - 0.5 * np.cos(math.pi * np.clip(lt / 0.018, 0.0, 1.0)), 1.0)
            env = np.where(active, att * np.exp(-lt / (dur * 0.44)), 0.0)
            w = 0.46 / (1.0 + i * 0.24)
            # Enrichissement doux ±2.5 cents entre G et D
            out[:, 0] += (np.sin(TAU * f * t) + 0.22 * np.sin(TAU * f * 2.0 * t) + 0.06 * np.sin(TAU * f * 3.0 * t)) * env * w
            out[:, 1] += (
                np.sin(TAU * (f * 1.0016) * t + 0.35)
                + 0.22 * np.sin(TAU * (f * 2.0012) * t + 0.55)
                + 0.06 * np.sin(TAU * f * 3.0 * t + 0.9)
            ) * env * w
        out = fft_filter(out, 45.0, hi_cut, 2.8)
        return apply_reverb_linear(out, wet=rev_wet, rt60=min(1.8, max(0.55, rt60)), damp_hz=hi_cut, seed=int(freqs[0]) & 0xFFFF)

    def air_whoosh(
        dur: float,
        lo: float,
        hi: float,
        pitch_start: float,
        pitch_end: float,
        seed: int,
        noise_mix: float = 0.55,
        tone_mix: float = 0.45,
        rev_wet: float = 0.20,
    ) -> np.ndarray:
        r2 = np.random.default_rng(seed)
        n = int(SR * dur)
        t = np.arange(n, dtype=np.float64) / SR
        u = np.clip(t / max(dur, 1e-6), 0.0, 1.0)
        env = np.sin(math.pi * u) ** 1.45
        noise = fft_filter(r2.normal(0.0, 1.0, (n, 2)) * env[:, None], lo, hi, 2.6)
        noise /= (float(np.max(np.abs(noise))) + 1e-12)
        f_inst = pitch_start + (pitch_end - pitch_start) * u
        ph = np.cumsum(TAU * f_inst / SR)
        tone_l = (np.sin(ph) * 0.8 + np.sin(ph * 2.0) * 0.2) * env
        tone_r = (np.sin(ph * 1.002 + 0.25) * 0.8 + np.sin(ph * 2.002 + 0.4) * 0.2) * env
        mix = noise * noise_mix + np.stack([tone_l, tone_r], axis=1) * tone_mix
        return apply_reverb_linear(mix, wet=rev_wet, rt60=0.65, damp_hz=hi, seed=seed + 11)

    # --- 14 SFX signature v1.0 réhaussés (réverbe Schroeder stéréo) ---
    save_ogg(trim_fade(tone_chord([146.83, 220.00, 293.66, 329.63, 440.00, 587.33], 2.15, stagger=0.065, hi_cut=2400.0, rev_wet=0.38, rt60=1.7), 2.15, 0.010, 0.55), "sfx_altar_awake.ogg", peak_db=-2.8)
    save_ogg(trim_fade(tone_chord([220.00, 329.63, 440.00, 523.25], 1.55, stagger=0.042, hi_cut=2100.0, rev_wet=0.36, rt60=1.4), 1.55, 0.010, 0.45), "sfx_beacon_lit.ogg", peak_db=-3.6)
    save_ogg(trim_fade(tone_chord([196.00, 293.66, 392.00, 493.88, 587.33], 1.40, stagger=0.036, hi_cut=2500.0, rev_wet=0.36, rt60=1.4), 1.40, 0.008, 0.38), "sfx_gate_open.ogg", peak_db=-3.2)

    # Boss intro : souffle sub-grave + quinte grave en cathédrale
    n = int(SR * 1.85)
    t = np.arange(n, dtype=np.float64) / SR
    env = np.clip(t / 0.14, 0.0, 1.0) * np.exp(-t / 0.76)
    f_sw = 62.0 * (1.0 - 0.16 * (t / 1.85))
    ph = np.cumsum(TAU * f_sw / SR)
    sub = (np.sin(ph) * 0.76 + np.sin(ph * 1.5) * 0.28 + np.sin(ph * 2.0) * 0.14) * env
    air = fft_filter(rng.normal(0.0, 1.0, (n, 2)) * env[:, None], 35.0, 320.0, 3.0) * 0.32
    save_ogg(trim_fade(apply_reverb_linear(fft_filter(np.stack([sub, np.roll(sub, 36)], axis=1) + air, 28.0, 440.0, 3.2), wet=0.34, rt60=1.5, damp_hz=1200.0, seed=515), 1.85, 0.015, 0.45), "sfx_boss_intro.ogg", peak_db=-2.6)

    save_ogg(trim_fade(tone_chord([440.0, 659.25], 0.15, 0.010, 1850.0, 0.26, 0.6), 0.15, 0.004, 0.05), "sfx_vector_aim.ogg", peak_db=-7.5)
    save_ogg(trim_fade(air_whoosh(0.24, 240.0, 2100.0, 293.66, 440.0, 188, 0.36, 0.32, 0.20) * 0.55 + tone_chord([146.83, 293.66, 440.0], 0.24, 0.012, 2100.0, 0.28, 0.75) * 0.75, 0.24, 0.003, 0.08), "sfx_vector_tp.ogg", peak_db=-3.8)
    save_ogg(trim_fade(tone_chord([110.0, 82.41, 73.42], 0.35, 0.025, 1100.0, 0.30, 0.9), 0.35, 0.005, 0.12), "sfx_gravity_flip.ogg", peak_db=-3.8)
    save_ogg(trim_fade(tone_chord([164.81, 246.94, 329.63], 0.25, 0.014, 1500.0, 0.30, 0.8), 0.25, 0.005, 0.08), "sfx_k_shift.ogg", peak_db=-4.5)
    save_ogg(trim_fade(tone_chord([220.0, 329.63, 493.88], 0.24, 0.010, 2200.0, 0.30, 0.8), 0.24, 0.003, 0.08), "sfx_complex_rot.ogg", peak_db=-4.0)
    save_ogg(trim_fade(tone_chord([261.63, 392.0], 0.18, 0.014, 1550.0, 0.26, 0.65), 0.18, 0.006, 0.06), "sfx_w_slice.ogg", peak_db=-6.8)
    save_ogg(trim_fade(tone_chord([110.0, 146.83, 220.0, 293.66], 0.56, 0.030, 1450.0, 0.34, 1.1), 0.56, 0.010, 0.18), "sfx_asymptote_return.ogg", peak_db=-4.5)
    save_ogg(trim_fade(tone_chord([73.42, 110.0, 146.83, 220.0, 293.66, 369.99, 440.0], 2.85, 0.045, 2200.0, 0.42, 1.8), 2.85, 0.015, 0.78), "sfx_axiom_wave.ogg", peak_db=-2.2)
    save_ogg(trim_fade(tone_chord([196.0, 293.66], 0.15, 0.007, 1850.0, 0.26, 0.6), 0.15, 0.002, 0.05), "sfx_pogo_bounce.ogg", peak_db=-4.0)
    save_ogg(trim_fade(tone_chord([220.0, 329.63, 440.0, 659.25], 0.78, 0.038, 2100.0, 0.38, 1.3), 0.78, 0.012, 0.26), "sfx_heal_resonance.ogg", peak_db=-3.8)

    # --- 26 SFX STUDIO v2.0 ---
    # 1. Combo 3 coups musicaux (1 : sec géométrique, 2 : quinte ouverte, 3 : estoc doré octave + sub)
    s1 = air_whoosh(0.14, 340.0, 1800.0, 293.66, 220.0, 310, noise_mix=0.44, tone_mix=0.52, rev_wet=0.18)
    s1 += tone_chord([293.66], 0.14, 0.0, 1900.0, 0.22, 0.5) * 0.42
    save_ogg(trim_fade(s1, 0.14, 0.002, 0.048), "sfx_strike_1.ogg", peak_db=-3.4)

    s2 = air_whoosh(0.17, 360.0, 2250.0, 329.63, 440.0, 311, noise_mix=0.38, tone_mix=0.48, rev_wet=0.22)
    s2 += tone_chord([293.66, 440.00], 0.17, 0.005, 2200.0, 0.26, 0.6) * 0.56
    save_ogg(trim_fade(s2, 0.17, 0.002, 0.055), "sfx_strike_2.ogg", peak_db=-3.2)

    s3_sub_t = np.arange(int(SR * 0.24), dtype=np.float64) / SR
    s3_sub = np.sin(TAU * 110.0 * s3_sub_t) * np.exp(-s3_sub_t / 0.065) * 0.38
    s3 = (
        air_whoosh(0.24, 200.0, 2650.0, 293.66, 587.33, 312, noise_mix=0.38, tone_mix=0.40, rev_wet=0.28) * 0.72
        + tone_chord([293.66, 440.00, 587.33], 0.24, 0.006, 2650.0, 0.34, 0.95) * 0.78
        + np.stack([s3_sub, s3_sub], axis=1)
    )
    save_ogg(trim_fade(s3, 0.24, 0.002, 0.08), "sfx_strike_3.ogg", peak_db=-2.6)

    # 2. Pas différenciés par surface (normalisés -4.0 dB peak car game_hero applique -24..-18.5 dB)
    # axis : contact feutré sur corde tendue
    na = int(SR * 0.072)
    ta = np.arange(na, dtype=np.float64) / SR
    f_ax = np.sin(TAU * 145.0 * (1.0 + 0.18 * np.exp(-ta / 0.015)) * ta) * np.exp(-ta / 0.022) * 0.72
    f_ax_st = np.stack([f_ax, np.roll(f_ax, 5)], axis=1) + air_whoosh(0.072, 180.0, 640.0, 150.0, 120.0, 401, 0.45, 0.25, 0.16) * 0.42
    save_ogg(trim_fade(f_ax_st, 0.072, 0.003, 0.026), "sfx_foot_axis.ogg", peak_db=-4.0)

    # curve : léger frottement glissé sur courbe d'Analyse
    f_cv = air_whoosh(0.082, 260.0, 980.0, 210.0, 265.0, 402, noise_mix=0.58, tone_mix=0.35, rev_wet=0.22)
    save_ogg(trim_fade(f_cv, 0.082, 0.004, 0.032), "sfx_foot_curve.ogg", peak_db=-4.2)

    # polar : micro-résonance cristalline douce sur anneau polaire
    f_po = tone_chord([329.63, 493.88], 0.092, 0.003, 1550.0, 0.28, 0.65)
    save_ogg(trim_fade(f_po, 0.092, 0.003, 0.038), "sfx_foot_polar.ogg", peak_db=-4.5)

    # 4d : micro-déclic vitreux grave sur tranche 4D
    f_4d = tone_chord([185.00, 277.18], 0.096, 0.004, 1150.0, 0.30, 0.70)
    save_ogg(trim_fade(f_4d, 0.096, 0.003, 0.042), "sfx_foot_4d.ogg", peak_db=-4.5)

    # 3. 5 notes harmoniques de la gamme dorienne (chaînes Pogo + marches Fibonacci)
    dorian = [293.66, 329.63, 349.23, 440.00, 523.25]
    for i, f in enumerate(dorian):
        save_ogg(trim_fade(tone_chord([f, f * 1.5], 0.38, 0.004, 1950.0, 0.36, 1.0), 0.38, 0.004, 0.18), f"sfx_note_{i}.ogg", peak_db=-4.2)

    # 4. 3 variations distinctes pour jump / dodge / parry
    for v in range(1, 4):
        save_ogg(
            trim_fade(
                air_whoosh(0.145, 220.0 + v * 28, 1120.0 + v * 95, 175.0 + v * 15, 285.0 + v * 20, 500 + v, 0.45, 0.45, 0.20),
                0.145, 0.003, 0.055,
            ),
            f"sfx_jump_v{v}.ogg",
            peak_db=-4.8,
        )
        save_ogg(
            trim_fade(
                air_whoosh(0.185, 210.0 + v * 25, 1480.0 + v * 110, 240.0 + v * 12, 135.0 + v * 8, 510 + v, 0.52, 0.38, 0.24),
                0.185, 0.004, 0.065,
            ),
            f"sfx_dodge_v{v}.ogg",
            peak_db=-4.2,
        )
        # Parade : cloche cristalline résonante avec légère variation d'harmonique supérieure
        top_f = [587.33, 659.25, 739.99][v - 1]
        save_ogg(
            trim_fade(
                tone_chord([293.66, 440.00, top_f], 0.46, 0.004, 2600.0, 0.38, 1.25),
                0.46, 0.002, 0.20,
            ),
            f"sfx_parry_v{v}.ogg",
            peak_db=-2.6,
        )

    # 5. 5 nouveaux SFX signatures v2.0
    # shard_collect : arpège cristallin rayonnant (Ré dorien/lydien) + grande réverbe
    save_ogg(
        trim_fade(tone_chord([293.66, 369.99, 440.00, 587.33, 659.25], 1.28, 0.046, 2550.0, 0.42, 1.55), 1.28, 0.006, 0.46),
        "sfx_shard_collect.ogg",
        peak_db=-2.8,
    )

    # portal_whoosh : traversée de portail de Möbius avec vrai effet Doppler doux + panoramique stéréo G->D
    pdur = 0.36
    pn = int(SR * pdur)
    pt = np.arange(pn, dtype=np.float64) / SR
    pu = pt / pdur
    penv = np.sin(math.pi * pu) ** 1.35
    # Courbe Doppler en cloche (monte en approchant du col, redescend en sortant)
    f_dop = 185.0 + 235.0 * np.exp(-((pu - 0.42) / 0.24) ** 2.0)
    ph_dop = np.cumsum(TAU * f_dop / SR)
    dop_sig = (np.sin(ph_dop) * 0.65 + np.sin(ph_dop * 1.5) * 0.25 + np.sin(ph_dop * 2.0) * 0.12) * penv
    # Panoramique fluide G -> D
    pan_u = 0.18 + 0.64 * pu
    dop_st = np.stack([dop_sig * np.sqrt(1.0 - pan_u), dop_sig * np.sqrt(pan_u)], axis=1)
    p_air = air_whoosh(pdur, 160.0, 1900.0, 220.0, 340.0, 620, noise_mix=0.58, tone_mix=0.18, rev_wet=0.22) * 0.58
    portal_mix = apply_reverb_linear(dop_st * 0.85 + p_air, wet=0.36, rt60=1.05, damp_hz=2100.0, seed=625)
    save_ogg(trim_fade(portal_mix, pdur, 0.006, 0.13), "sfx_portal_whoosh.ogg", peak_db=-3.0)

    # stochastic_lock : cristallisation quantique nette en deux temps harmoniques
    save_ogg(
        trim_fade(tone_chord([349.23, 523.25, 698.46, 523.25], 0.30, 0.009, 2200.0, 0.32, 0.9), 0.30, 0.003, 0.12),
        "sfx_stochastic_lock.ogg",
        peak_db=-3.8,
    )

    # boss_phase : changement de phase solennel (accord grave profond + souffle taiko + cathédrale)
    bp_chord = tone_chord([73.42, 146.83, 220.00, 293.66, 349.23], 1.45, 0.032, 1750.0, 0.40, 1.65)
    bp_tk = make_taiko(60.0, 0.85, 677)
    bp_mix = bp_chord.copy()
    bp_mix[: bp_tk.shape[0]] += bp_tk * 0.35
    save_ogg(trim_fade(bp_mix, 1.45, 0.008, 0.50), "sfx_boss_phase.ogg", peak_db=-2.4)

    # heal_channel : vraie montée harmonique douce (crescendo pendant les 0.45 s de canalisation)
    hdur = 0.48
    hn = int(SR * hdur)
    ht = np.arange(hn, dtype=np.float64) / SR
    hu = ht / hdur
    # Montée progressive douce jusqu'à 0.42 s puis fondu velouté sur les 60 dernières ms
    h_rise = (np.sin(0.5 * math.pi * np.clip(hu / 0.86, 0.0, 1.0)) ** 1.7)
    h_rel = np.where(hu > 0.86, 0.5 + 0.5 * np.cos(math.pi * np.clip((hu - 0.86) / 0.14, 0.0, 1.0)), 1.0)
    henv = h_rise * h_rel
    hc = np.zeros((hn, 2), dtype=np.float64)
    for i, f in enumerate([196.00, 293.66, 392.00, 440.00]):
        # Glissando ascendant très subtil (+1.5 %) pour sensation d'aspiration/convergence
        f_inst = f * (1.0 + 0.015 * hu)
        ph = np.cumsum(TAU * f_inst / SR)
        w = 0.42 / (1.0 + i * 0.22)
        hc[:, 0] += np.sin(ph) * henv * w
        hc[:, 1] += np.sin(ph * 1.0018 + 0.4 * i) * henv * w
    hc = apply_reverb_linear(fft_filter(hc, 80.0, 1650.0, 2.8), wet=0.34, rt60=0.95, damp_hz=1700.0, seed=790)
    save_ogg(trim_fade(hc, hdur, 0.018, 0.065), "sfx_heal_channel.ogg", peak_db=-4.2)

    build_v3_sfx()


def build_v3_sfx() -> None:
    """5 nouveaux SFX Studio v3.0 — Animation vs. Math (48 kHz stéréo, peaks <= -1.5 dB, 0 écrêtage)."""
    def v3_chord(
        freqs: list[float],
        dur: float,
        stagger: float = 0.0,
        hi_cut: float = 2800.0,
        rev_wet: float = 0.36,
        rt60: float = 1.4,
        decay_mult: float = 0.44,
        seed: int = 9001,
    ) -> np.ndarray:
        n = int(SR * dur)
        t = np.arange(n, dtype=np.float64) / SR
        out = np.zeros((n, 2), dtype=np.float64)
        for i, f in enumerate(freqs):
            delay = i * stagger
            lt = np.maximum(0.0, t - delay)
            active = t >= delay
            att = np.where(lt < 0.014, 0.5 - 0.5 * np.cos(math.pi * np.clip(lt / 0.014, 0.0, 1.0)), 1.0)
            env = np.where(active, att * np.exp(-lt / max(0.05, dur * decay_mult)), 0.0)
            w = 0.46 / (1.0 + i * 0.22)
            out[:, 0] += (np.sin(TAU * f * t) + 0.24 * np.sin(TAU * f * 2.0 * t) + 0.08 * np.sin(TAU * f * 3.0 * t)) * env * w
            out[:, 1] += (
                np.sin(TAU * (f * 1.0018) * t + 0.32)
                + 0.24 * np.sin(TAU * (f * 2.0014) * t + 0.58)
                + 0.08 * np.sin(TAU * f * 3.0 * t + 0.92)
            ) * env * w
        out = fft_filter(out, 36.0, hi_cut, 2.8)
        return apply_reverb_linear(out, wet=rev_wet, rt60=min(2.0, max(0.55, rt60)), damp_hz=hi_cut, seed=seed)

    # 1. sfx_annihilation_zero.ogg : accord cristallin + sub-boom profond et chaleureux (a - a = 0!)
    az_dur = 1.32
    az_n = int(SR * az_dur)
    az_t = np.arange(az_n, dtype=np.float64) / SR
    rng_az = np.random.default_rng(3001)
    # Brève implosion d'aspiration (0..48 ms) -> impact zéro à 48 ms
    t_imp = 0.048
    suck_mask = az_t < t_imp
    suck_u = np.clip(az_t / t_imp, 0.0, 1.0)
    suck_env = np.where(suck_mask, (suck_u ** 2.2) * (1.0 - 0.15 * suck_u), 0.0)
    suck_air = fft_filter(rng_az.normal(0.0, 1.0, (az_n, 2)) * suck_env[:, None], 280.0, 2600.0, 2.6) * 0.38
    # Sub-boom organique chaud (78 Hz -> 42 Hz)
    lt_az = np.maximum(0.0, az_t - t_imp)
    post = az_t >= t_imp
    sub_f = 42.0 + 46.0 * np.exp(-lt_az / 0.068)
    sub_ph = np.cumsum(TAU * sub_f / SR)
    sub_att = np.where(lt_az < 0.008, 0.5 - 0.5 * np.cos(math.pi * np.clip(lt_az / 0.008, 0.0, 1.0)), 1.0)
    sub_env = np.where(post, sub_att * np.exp(-lt_az / 0.36), 0.0)
    sub_sig = (np.sin(sub_ph) * 0.86 + np.sin(sub_ph * 2.0) * 0.16) * sub_env
    # Accord cristallin pur d'équilibre (Ré majeur / quinte + octave chatoyante)
    az_chord = v3_chord(
        [146.83, 293.66, 440.00, 587.33, 880.00, 1174.66],
        az_dur,
        stagger=0.012,
        hi_cut=3600.0,
        rev_wet=0.44,
        rt60=1.75,
        decay_mult=0.42,
        seed=3011,
    )
    # Décale l'accord à l'instant d'impact t_imp
    shift_imp = int(t_imp * SR)
    az_chord_s = np.zeros_like(az_chord)
    az_chord_s[shift_imp:] = az_chord[: az_n - shift_imp]
    # Étincelle de verre aiguë à l'impact
    ping_env = np.where(post, np.exp(-lt_az / 0.14), 0.0)
    ping_l = (np.sin(TAU * 1760.0 * lt_az) * 0.55 + np.sin(TAU * 2349.32 * lt_az) * 0.35) * ping_env * 0.22
    ping_r = (np.sin(TAU * 1764.0 * lt_az + 0.4) * 0.55 + np.sin(TAU * 2344.0 * lt_az + 0.7) * 0.35) * ping_env * 0.22
    ping_rev = apply_reverb_linear(np.stack([ping_l, ping_r], axis=1), wet=0.42, rt60=1.4, damp_hz=3200.0, seed=3019)
    az_mix = np.stack([sub_sig, sub_sig], axis=1) * 0.72 + az_chord_s * 0.92 + ping_rev * 0.55 + suck_air
    az_mix = fft_filter(az_mix, 28.0, 4200.0, 3.0)
    save_ogg(trim_fade(az_mix, az_dur, 0.003, 0.32), "sfx_annihilation_zero.ogg", peak_db=-2.4)

    # 2. sfx_impact_frame.ogg : coup d'arrêt métallique tranchant (parade / bris de phase / impact frame)
    if_dur = 0.40
    if_n = int(SR * if_dur)
    if_t = np.arange(if_n, dtype=np.float64) / SR
    rng_if = np.random.default_rng(3002)
    # Attaque sub sèche (135 Hz -> 46 Hz)
    if_sub_f = 46.0 + 95.0 * np.exp(-if_t / 0.026)
    if_sub_ph = np.cumsum(TAU * if_sub_f / SR)
    if_sub = np.sin(if_sub_ph) * np.exp(-if_t / 0.075) * 0.78
    # Partiels métalliques nets (diapason/lame d'astrolabe)
    metal_l = np.zeros(if_n, dtype=np.float64)
    metal_r = np.zeros(if_n, dtype=np.float64)
    for mf, mw, mdec in [(587.33, 0.42, 0.14), (1244.5, 0.34, 0.10), (1920.0, 0.24, 0.07), (2860.0, 0.16, 0.045)]:
        env_m = np.exp(-if_t / mdec)
        metal_l += np.sin(TAU * mf * if_t) * env_m * mw
        metal_r += np.sin(TAU * (mf * 1.004) * if_t + 0.35) * env_m * mw
    # Transitoire claqué court (16 ms)
    crack = fft_filter(rng_if.normal(0.0, 1.0, (if_n, 2)) * np.exp(-if_t / 0.014)[:, None], 900.0, 4600.0, 2.4) * 0.42
    if_core = np.stack([if_sub + metal_l, if_sub + metal_r], axis=1) + crack
    if_mix = apply_reverb_linear(fft_filter(if_core, 32.0, 4800.0, 2.8), wet=0.28, rt60=0.72, damp_hz=3200.0, seed=3022)
    save_ogg(trim_fade(if_mix, if_dur, 0.0015, 0.12), "sfx_impact_frame.ogg", peak_db=-2.4)

    # 3. sfx_formula_snap.ogg : clic verre / craie tactile quand [ - ] verrouille une cible
    fs_dur = 0.19
    fs_n = int(SR * fs_dur)
    fs_t = np.arange(fs_n, dtype=np.float64) / SR
    rng_fs = np.random.default_rng(3003)
    # Micro-clic craie/verre très court (8 ms)
    chalk = fft_filter(rng_fs.normal(0.0, 1.0, (fs_n, 2)) * np.exp(-fs_t / 0.007)[:, None], 1400.0, 4200.0, 2.6) * 0.34
    # Double tintement cristallin net (Ré5 -> La5)
    t2 = np.maximum(0.0, fs_t - 0.012)
    b1 = np.sin(TAU * 587.33 * fs_t) * np.exp(-fs_t / 0.045) * 0.55
    b2 = np.where(fs_t >= 0.012, np.sin(TAU * 880.00 * t2) * np.exp(-t2 / 0.068), 0.0) * 0.62
    b3 = np.where(fs_t >= 0.012, np.sin(TAU * 1760.00 * t2) * np.exp(-t2 / 0.036), 0.0) * 0.20
    fs_tone = np.stack([b1 + b2 + b3, b1 * 0.94 + b2 * 1.04 + b3 * 0.92], axis=1)
    fs_mix = apply_reverb_linear(fft_filter(fs_tone + chalk, 180.0, 4200.0, 2.8), wet=0.26, rt60=0.58, damp_hz=2800.0, seed=3033)
    save_ogg(trim_fade(fs_mix, fs_dur, 0.0015, 0.055), "sfx_formula_snap.ogg", peak_db=-3.6)

    # 4. sfx_chapter_chime.ogg : carillon de cloche résonant et serein pour murmures & chapitres
    cc_dur = 2.20
    cc_base = v3_chord(
        [146.83, 220.00, 293.66, 329.63, 440.00, 659.25],
        cc_dur,
        stagger=0.058,
        hi_cut=2650.0,
        rev_wet=0.46,
        rt60=1.85,
        decay_mult=0.46,
        seed=3044,
    )
    # Cloche d'harmonique céleste douce (octave + neuvième)
    cc_t = np.arange(int(SR * cc_dur), dtype=np.float64) / SR
    bell_lt = np.maximum(0.0, cc_t - 0.16)
    bell_att = np.where(bell_lt < 0.025, 0.5 - 0.5 * np.cos(math.pi * np.clip(bell_lt / 0.025, 0.0, 1.0)), 1.0)
    bell_env = np.where(cc_t >= 0.16, bell_att * np.exp(-bell_lt / 0.85), 0.0)
    bell_l = (np.sin(TAU * 587.33 * bell_lt) * 0.50 + np.sin(TAU * 1318.51 * bell_lt) * 0.18) * bell_env * 0.24
    bell_r = (np.sin(TAU * 588.10 * bell_lt + 0.5) * 0.50 + np.sin(TAU * 1316.0 * bell_lt + 0.8) * 0.18) * bell_env * 0.24
    bell_wet = apply_reverb_linear(np.stack([bell_l, bell_r], axis=1), wet=0.48, rt60=1.75, damp_hz=2400.0, seed=3049)
    cc_mix = fft_filter(cc_base * 0.88 + bell_wet * 0.65, 42.0, 2900.0, 3.0)
    save_ogg(trim_fade(cc_mix, cc_dur, 0.012, 0.58), "sfx_chapter_chime.ogg", peak_db=-2.8)

    # 5. sfx_rival_appear.ogg : enflure harmonique grave dramatique à l'apparition du Rival e (L'Ombre d'Euler)
    ra_dur = 1.72
    ra_n = int(SR * ra_dur)
    ra_t = np.arange(ra_n, dtype=np.float64) / SR
    ra_u = ra_t / ra_dur
    rng_ra = np.random.default_rng(3005)
    # Montée exponentielle inversée (0..0.72 s) puis tenue vibrante & longue queue cathédrale
    swell_peak = 0.44
    ra_rise = np.where(
        ra_u < swell_peak,
        (np.exp(3.2 * (ra_u / swell_peak)) - 1.0) / (math.exp(3.2) - 1.0),
        np.exp(-((ra_u - swell_peak) / 0.38)),
    )
    ra_sig = np.zeros((ra_n, 2), dtype=np.float64)
    # Accord sombre mystérieux en Si mineur / quinte + neuvième mineure qui se résout légèrement
    rival_notes = [(61.74, 0.52), (92.50, 0.36), (123.47, 0.28), (185.00, 0.22), (246.94, 0.16), (293.66, 0.12)]
    for idx, (rf, rw) in enumerate(rival_notes):
        # Léger glissando ascendant sinistre (+2.2 % vers le pic)
        f_inst = rf * (1.0 - 0.022 * np.exp(-ra_t / 0.35))
        ph = np.cumsum(TAU * f_inst / SR)
        ra_sig[:, 0] += (np.sin(ph) * 0.80 + np.sin(ph * 2.0) * 0.20) * ra_rise * rw
        ra_sig[:, 1] += (np.sin(ph * 1.0024 + 0.42 * idx) * 0.80 + np.sin(ph * 2.002 + 0.7 * idx) * 0.20) * ra_rise * rw
    # Souffle grave d'archet / vide
    ra_air = fft_filter(rng_ra.normal(0.0, 1.0, (ra_n, 2)) * (ra_rise ** 1.3)[:, None], 95.0, 720.0, 3.0) * 0.30
    ra_mix = apply_reverb_linear(fft_filter(ra_sig + ra_air, 30.0, 1650.0, 3.2), wet=0.44, rt60=1.75, damp_hz=1850.0, seed=3055)
    save_ogg(trim_fade(ra_mix, ra_dur, 0.015, 0.45), "sfx_rival_appear.ogg", peak_db=-2.6)


def main() -> None:
    import sys

    if "--v3-only" in sys.argv:
        build_v3_sfx()
        print("Generated 5 Studio v3.0 SFX cleanly in", OUT_DIR)
        return
    build_ambiences()
    build_sfx()
    print("Generated Studio v3.0 audio bank cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
