"""
Projet X V1.3b — 3 Declinaisons Atmospheriques LUT (Domaine Algebre 10 Salles).
Genere a partir de docs/assets-incoming/bg_algebra_1b_master.jpg :
  1. bg_algebra_threshold.png (Seuil / Parvis : arches lumineuses et balance celeste lisible)
  2. bg_algebra_depths.png    (Puits / Fosse 2x / Secrete : brume dense, obsidienne plus froide)
  3. bg_algebra_viaduct.png   (Galerie / Viaduc / Tribunal / Antichambre / Arene : hauteurs monumentales a rehauts or champagne)
"""

import os
import numpy as np
from PIL import Image

ROOT = "/home/aurel/GAME/godot-projet-x"
INCOMING = "/home/aurel/GAME/docs/assets-incoming"
BG_DIR = os.path.join(ROOT, "assets/sprites/bg")
OBS = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)  # #07090F


def fit_cover_cropped(src_name: str, target_size: tuple, vertical_bias: float = -0.04, zoom: float = 1.0) -> np.ndarray:
    src_path = os.path.join(INCOMING, src_name)
    assert os.path.exists(src_path), f"Missing master backdrop: {src_path}"
    im = Image.open(src_path).convert("RGB")
    tw, th = target_size
    scale = max(tw / im.width, th / im.height) * zoom
    nw, nh = int(round(im.width * scale)), int(round(im.height * scale))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left = max(0, (nw - tw) // 2)
    top = int(round((nh - th) * 0.5 + th * vertical_bias))
    top = max(0, min(nh - th, top))
    im = im.crop((left, top, left + tw, top + th))
    return np.array(im, dtype=np.float32) / 255.0


def apply_algebra_lut(arr: np.ndarray, silver_col, gold_col, gold_strength: float, tint) -> np.ndarray:
    x = np.clip(arr, 0.0, 1.0)
    lum = 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]
    warm_mask = np.clip((x[..., 0] - x[..., 2]) * 2.4, 0.0, 1.0)[..., None]
    target = silver_col * (1.0 - warm_mask) + gold_col * warm_mask
    out = x * (1.0 - gold_strength) + (lum[..., None] * target) * gold_strength
    out = out * tint
    out = OBS + out * (1.0 - OBS)
    return np.clip(out, 0.0, 1.0)


def generate_backdrops():
    os.makedirs(BG_DIR, exist_ok=True)
    orig_im = Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB")
    orig_arr = np.array(orig_im, dtype=np.float32) / 255.0
    orig_upper_mean = float(orig_arr[:620, :, :].mean())

    H, W = 960, 1920
    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None, None]
    xx = np.linspace(0.0, 1.0, W, dtype=np.float32)[None, :, None]

    # 1. THRESHOLD (Alg01, Alg02): luminous celestial balance & clear gothic arches
    raw_th = fit_cover_cropped("bg_algebra_1b_master.jpg", (W, H), vertical_bias=-0.05, zoom=1.0)
    lifted_th = np.power(np.clip(raw_th, 0.0, 1.0), 0.72) * 0.96
    lut_th = apply_algebra_lut(
        lifted_th,
        silver_col=np.array([0.92, 0.95, 1.00], dtype=np.float32),
        gold_col=np.array([0.93, 0.82, 0.54], dtype=np.float32),
        gold_strength=0.28,
        tint=np.array([0.99, 1.00, 1.03], dtype=np.float32),
    )
    th_mean = float(lut_th[:620].mean())
    if th_mean > 0.01:
        gain = float(np.clip((orig_upper_mean * 1.08) / th_mean, 0.90, 1.40))
        lut_th = np.clip(OBS + (lut_th - OBS) * gain, 0.0, 1.0)
    # Soft central celestial glow around the balance
    center_glow = np.exp(-(((xx - 0.50) / 0.28) ** 2 + ((yy - 0.34) / 0.28) ** 2))
    lut_th = np.clip(lut_th + center_glow * np.array([0.045, 0.048, 0.058], dtype=np.float32), 0.0, 1.0)
    bot_fade_th = np.clip((yy - 0.68) / 0.32, 0.0, 1.0) ** 1.4
    final_th = lut_th * (1.0 - bot_fade_th * 0.65) + OBS * (bot_fade_th * 0.65)
    Image.fromarray((np.clip(final_th, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB").save(
        os.path.join(BG_DIR, "bg_algebra_threshold.png")
    )
    print(f"  [BG] bg_algebra_threshold.png (upper_mean={float(final_th[:620].mean()):.3f})")

    # 2. DEPTHS (Alg03 Puits, Alg05 Fosse 2x, Alg06 Chambre Secrete): cooler slate obsidian + denser mist
    raw_dp = fit_cover_cropped("bg_algebra_1b_master.jpg", (W, H), vertical_bias=0.06, zoom=1.08)
    lifted_dp = np.power(np.clip(raw_dp, 0.0, 1.0), 0.88) * 0.72
    lut_dp = apply_algebra_lut(
        lifted_dp,
        silver_col=np.array([0.74, 0.84, 0.98], dtype=np.float32),
        gold_col=np.array([0.72, 0.74, 0.78], dtype=np.float32),  # subdued cold stone
        gold_strength=0.45,
        tint=np.array([0.82, 0.90, 1.08], dtype=np.float32),
    )
    # Dense cool mist bank + subtle vertical depth shafts for vertical shaft readability
    mist_band = np.exp(-((yy - 0.56) / 0.30) ** 2) * 0.26 + np.clip((yy - 0.48) / 0.52, 0.0, 1.0) * 0.16
    mist_col = np.array([0.058, 0.078, 0.125], dtype=np.float32)
    lut_dp = lut_dp * (1.0 - mist_band) + mist_col * mist_band
    shaft_light = (
        0.55 * np.exp(-((xx - 0.50) / 0.11) ** 2)
        + 0.30 * np.exp(-((xx - 0.24) / 0.08) ** 2)
        + 0.30 * np.exp(-((xx - 0.76) / 0.08) ** 2)
    ) * np.clip(1.0 - yy * 0.85, 0.0, 1.0)
    lut_dp = np.clip(lut_dp + shaft_light * np.array([0.032, 0.044, 0.072], dtype=np.float32), 0.0, 1.0)
    bot_fade_dp = np.clip((yy - 0.66) / 0.34, 0.0, 1.0) ** 1.35
    final_dp = lut_dp * (1.0 - bot_fade_dp * 0.76) + OBS * (bot_fade_dp * 0.76)
    Image.fromarray((np.clip(final_dp, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB").save(
        os.path.join(BG_DIR, "bg_algebra_depths.png")
    )
    print(f"  [BG] bg_algebra_depths.png    (upper_mean={float(final_dp[:620].mean()):.3f})")

    # 3. VIADUCT (Alg04, Alg07, Alg08, Alg09, Alg10): monumental soaring arches with champagne-gold highlights
    raw_vd = fit_cover_cropped("bg_algebra_1b_master.jpg", (W, H), vertical_bias=-0.11, zoom=1.12)
    lifted_vd = np.power(np.clip(raw_vd, 0.0, 1.0), 0.78) * 0.90
    lut_vd = apply_algebra_lut(
        lifted_vd,
        silver_col=np.array([0.86, 0.89, 0.95], dtype=np.float32),
        gold_col=np.array([0.98, 0.84, 0.50], dtype=np.float32),
        gold_strength=0.42,
        tint=np.array([1.05, 0.98, 0.90], dtype=np.float32),
    )
    # Champagne highlight veil along upper monumental vaults + crisp dark lower battleground
    lum_vd = 0.2126 * lut_vd[..., 0] + 0.7152 * lut_vd[..., 1] + 0.0722 * lut_vd[..., 2]
    hi_mask = np.clip((lum_vd - 0.18) / 0.32, 0.0, 1.0)[..., None] * np.clip(1.0 - yy * 1.15, 0.0, 1.0)
    champagne = np.array([0.902, 0.776, 0.478], dtype=np.float32)  # #E6C67A
    lut_vd = np.clip(lut_vd + hi_mask * champagne * 0.20, 0.0, 1.0)
    # Subtle royal vignette on far edges for Arena focus
    edge_vig = np.clip((np.abs(xx - 0.5) - 0.30) / 0.20, 0.0, 1.0) ** 1.6 * 0.28
    lut_vd = lut_vd * (1.0 - edge_vig) + OBS * edge_vig
    bot_fade_vd = np.clip((yy - 0.64) / 0.36, 0.0, 1.0) ** 1.35
    final_vd = lut_vd * (1.0 - bot_fade_vd * 0.74) + OBS * (bot_fade_vd * 0.74)
    Image.fromarray((np.clip(final_vd, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB").save(
        os.path.join(BG_DIR, "bg_algebra_viaduct.png")
    )
    print(f"  [BG] bg_algebra_viaduct.png   (upper_mean={float(final_vd[:620].mean()):.3f})")


if __name__ == "__main__":
    generate_backdrops()
