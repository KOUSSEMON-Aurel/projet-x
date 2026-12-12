#!/usr/bin/env python3
"""
Générateur minimaliste de primitives optiques pré-rendues pour Labo_Slice02 (Vide Mathématique).
Zéro décor PNG (zéro colonne, zéro brume, zéro rosace, zéro texture de pierre).
"""
import os
import numpy as np
from PIL import Image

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


def make_gold_dot(size: int = 32) -> Image.Image:
    yy, xx = np.mgrid[0:size, 0:size]
    c = (size - 1) * 0.5
    r = np.hypot(xx - c, yy - c) / c
    arr = np.zeros((size, size, 4), dtype=np.float32)
    outer = np.clip((0.72 - r) / 0.34, 0.0, 1.0) ** 1.4
    core = np.clip((0.40 - r) / 0.24, 0.0, 1.0) ** 1.3
    glow = np.clip(1.0 - r, 0.0, 1.0) ** 3.2 * 0.45
    alpha = np.clip(np.maximum(outer, glow), 0.0, 1.0)
    arr[:, :, 0] = 242.0 * (1.0 - core) + 255.0 * core
    arr[:, :, 1] = 210.0 * (1.0 - core) + 247.0 * core
    arr[:, :, 2] = 155.0 * (1.0 - core) + 225.0 * core
    arr[:, :, 3] = alpha * 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def main() -> None:
    make_radial_halo(128, (255, 255, 255), power=2.3).save(os.path.join(OUT_DIR, "soft_halo.png"))
    make_radial_halo(128, (242, 210, 155), power=2.5).save(os.path.join(OUT_DIR, "gold_halo.png"))
    make_radial_halo(128, (255, 98, 52), power=2.3).save(os.path.join(OUT_DIR, "amber_halo.png"))
    make_gold_dot(32).save(os.path.join(OUT_DIR, "gold_dot.png"))
    print("Generated clean optical primitives in", OUT_DIR)


if __name__ == "__main__":
    main()
