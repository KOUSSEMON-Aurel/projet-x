#!/usr/bin/env python3
"""
Générateur d'assets atmosphériques & halos pré-rendus pour Labo_Slice02.
- Zéro règle d'écolier répétitive, zéro sprite humain, zéro scie orange.
- Produit des halos pré-rendus additifs (blanc + doré chaud #F2D29B + ambre-rouge anomalie)
  et une brume sombre subtile optimisée pour le grand dézoom 0.44x.
"""
import math
import os
import numpy as np
from PIL import Image, ImageFilter

OUT_DIR = "/home/aurel/GAME/godot-projet-x/labo/assets"
os.makedirs(OUT_DIR, exist_ok=True)


def make_radial_halo(size: int, rgb: tuple[int, int, int], power: float = 2.4) -> Image.Image:
    yy, xx = np.mgrid[0:size, 0:size]
    c = (size - 1) * 0.5
    r = np.hypot((xx - c) / c, (yy - c) / c)
    a = np.clip(1.0 - r, 0.0, 1.0) ** power
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[:, :, 0] = rgb[0]
    arr[:, :, 1] = rgb[1]
    arr[:, :, 2] = rgb[2]
    arr[:, :, 3] = (a * 255.0).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def make_tileable_mist(w: int, h: int, seed: int, tint: tuple[int, int, int], max_alpha: float) -> Image.Image:
    rng = np.random.default_rng(seed)
    field = np.zeros((h, w), dtype=np.float32)
    u = np.linspace(0.0, 2.0 * math.pi, w, endpoint=False)[None, :]
    v = np.linspace(0.0, 1.0, h)[:, None]
    for freq_x, freq_y, amp in [(1, 1.2, 0.50), (2, 2.0, 0.30), (4, 3.1, 0.20)]:
        phx = rng.uniform(0.0, 2.0 * math.pi)
        phy = rng.uniform(0.0, 2.0 * math.pi)
        field += amp * np.sin(freq_x * u + phx) * np.cos(freq_y * v * math.pi + phy)
    field = (field - field.min()) / (field.max() - field.min() + 1e-6)
    vert_env = np.sin(np.clip(v, 0.0, 1.0) * math.pi) ** 1.15
    alpha = np.clip(field * vert_env * max_alpha, 0.0, 1.0)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = tint
    rgba[:, :, 3] = (alpha * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def make_monolith_grain(w: int = 512, h: int = 256) -> Image.Image:
    """Texture obsidienne quasi-noire mat #06080E sans aucune graduation répétitive."""
    rng = np.random.default_rng(19)
    n = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    n_img = Image.fromarray(np.clip(128.0 + n * 24.0, 0, 255).astype(np.uint8), mode="L").filter(
        ImageFilter.GaussianBlur(1.6)
    )
    tex = (np.array(n_img).astype(np.float32) - 128.0) / 128.0
    yy, _ = np.mgrid[0:h, 0:w]
    depth = np.clip(yy / float(h), 0.0, 1.0)
    arr = np.zeros((h, w, 4), dtype=np.float32)
    # Matière quasi-noire mate #06080E avec discret dégradé sous-surface en haut (y=0..22)
    sub_glow = np.exp(-yy / 8.5) * 14.0
    arr[:, :, 0] = np.clip(6.0 + tex * 2.2 - depth * 2.0 + sub_glow * 0.55, 3, 28)
    arr[:, :, 1] = np.clip(8.0 + tex * 2.8 - depth * 3.0 + sub_glow * 0.72, 4, 34)
    arr[:, :, 2] = np.clip(14.0 + tex * 4.2 - depth * 5.0 + sub_glow * 1.10, 6, 48)
    arr[:, :, 3] = 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def main() -> None:
    make_radial_halo(128, (255, 255, 255), power=2.3).save(os.path.join(OUT_DIR, "soft_halo.png"))
    make_radial_halo(128, (242, 210, 155), power=2.5).save(os.path.join(OUT_DIR, "gold_halo.png"))
    make_radial_halo(128, (255, 98, 52), power=2.3).save(os.path.join(OUT_DIR, "amber_halo.png"))
    make_tileable_mist(1024, 512, 13, (22, 34, 58), 0.34).save(os.path.join(OUT_DIR, "void_mist_far.png"))
    make_tileable_mist(1024, 512, 53, (34, 50, 82), 0.20).save(os.path.join(OUT_DIR, "void_mist_near.png"))
    make_monolith_grain(512, 256).save(os.path.join(OUT_DIR, "monolith_obsidian_grain.png"))
    print("Generated Slice 02 visual assets cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
