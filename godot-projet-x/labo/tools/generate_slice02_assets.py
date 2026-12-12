#!/usr/bin/env python3
"""
Générateur d'assets architecturaux & optiques pré-rendus pour Labo_Slice02 (passe qualité finale).
Produit une vraie salle monumentale minimaliste (Hollow Knight × Control × Portal) à coût GPU quasi nul :
- void_rosette_bg.png       : Grande rosace astrolabe monumentale très effacée dans la brume lointaine (plan 1).
- void_columns_far.png      : Colonnes/monolithes verticaux massifs disparaissant dans la brume haut/bas (plan 2).
- void_columns_mid.png      : Contreforts sombres + fins fils à plomb architecturaux & contrepoids or pâle (plan 3).
- ground_mist_strip.png     : Brume basse douce au ras du sol (plan 4).
- soft_halo / gold_halo / amber_halo / gold_dot / wave_glow_band / void_vignette / monolith_obsidian_grain.
"""
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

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
    """Point focal doré chaud (#F2D29B + cœur ivoire) anti-aliasé haute netteté."""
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


def make_tileable_mist(w: int, h: int, seed: int, tint: tuple[int, int, int], max_alpha: float, vert_pow: float = 1.2) -> Image.Image:
    rng = np.random.default_rng(seed)
    field = np.zeros((h, w), dtype=np.float32)
    u = np.linspace(0.0, 2.0 * math.pi, w, endpoint=False)[None, :]
    v = np.linspace(0.0, 1.0, h)[:, None]
    for freq_x, freq_y, amp in [(1, 1.1, 0.48), (2, 2.0, 0.30), (3, 2.8, 0.14), (5, 3.6, 0.08)]:
        phx = rng.uniform(0.0, 2.0 * math.pi)
        phy = rng.uniform(0.0, 2.0 * math.pi)
        field += amp * np.sin(freq_x * u + phx) * np.cos(freq_y * v * math.pi + phy)
    field = (field - field.min()) / (field.max() - field.min() + 1e-6)
    vert_env = np.sin(np.clip(v, 0.0, 1.0) * math.pi) ** vert_pow
    alpha = np.clip(field * vert_env * max_alpha, 0.0, 1.0)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, :3] = tint
    rgba[:, :, 3] = (alpha * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


def make_monolith_grain(w: int = 512, h: int = 256) -> Image.Image:
    rng = np.random.default_rng(19)
    n = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    n_img = Image.fromarray(np.clip(128.0 + n * 24.0, 0, 255).astype(np.uint8), mode="L").filter(
        ImageFilter.GaussianBlur(1.6)
    )
    tex = (np.array(n_img).astype(np.float32) - 128.0) / 128.0
    yy, _ = np.mgrid[0:h, 0:w]
    depth = np.clip(yy / float(h), 0.0, 1.0)
    arr = np.zeros((h, w, 4), dtype=np.float32)
    sub_glow = np.exp(-yy / 8.5) * 14.0
    arr[:, :, 0] = np.clip(6.0 + tex * 2.2 - depth * 2.0 + sub_glow * 0.55, 3, 28)
    arr[:, :, 1] = np.clip(8.0 + tex * 2.8 - depth * 3.0 + sub_glow * 0.72, 4, 34)
    arr[:, :, 2] = np.clip(14.0 + tex * 4.2 - depth * 5.0 + sub_glow * 1.10, 6, 48)
    arr[:, :, 3] = 255.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def make_monumental_rosette(size: int = 1024) -> Image.Image:
    """Plan 1 : Grande rosace astrolabe monumentale très effacée dans la brume lointaine."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cy = size // 2

    # Douce aura bleutée derrière le centre de la rosace
    yy, xx = np.mgrid[0:size, 0:size]
    rr = np.hypot((xx - cx) / (size * 0.5), (yy - cy) / (size * 0.5))
    glow = np.clip(1.0 - rr, 0.0, 1.0) ** 2.6 * 34.0
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[:, :, 0] = 36
    arr[:, :, 1] = 56
    arr[:, :, 2] = 94
    arr[:, :, 3] = glow.astype(np.uint8)
    img = Image.fromarray(arr, mode="RGBA")
    d = ImageDraw.Draw(img)

    # Grands anneaux concentriques brisés (ardoise pâle et or très discret)
    ring_specs = [
        (468, (118, 146, 192, 46), 2, [(12, 138), (156, 294), (312, 354)]),
        (410, (226, 196, 136, 36), 1, [(0, 92), (112, 232), (255, 344)]),
        (332, (132, 158, 204, 52), 2, [(24, 178), (206, 336)]),
        (235, (230, 198, 140, 42), 1, [(45, 205), (230, 355)]),
        (142, (150, 176, 218, 44), 1, [(0, 150), (185, 325)]),
    ]
    for rad, col, w, spans in ring_specs:
        bbox = [cx - rad, cy - rad, cx + rad, cy + rad]
        for a0, a1 in spans:
            d.arc(bbox, start=a0, end=a1, fill=col, width=w)

    # Grands méridiens excentrés (style astrolabe astronomique)
    for ox, oy, rad in [(-90, 30, 380), (95, -40, 360), (0, 110, 310)]:
        bbox = [cx + ox - rad, cy + oy - rad, cx + ox + rad, cy + oy + rad]
        d.arc(bbox, start=18, end=162, fill=(104, 132, 176, 26), width=1)
        d.arc(bbox, start=198, end=342, fill=(104, 132, 176, 24), width=1)

    # Graduations cardinales fines et espacées (zéro bruit)
    for k in range(24):
        ang = k * (2.0 * math.pi / 24.0)
        r0 = 446 if (k % 3 == 0) else 456
        r1 = 486 if (k % 6 == 0) else 474
        col = (232, 200, 140, 56 if k % 6 == 0 else 28)
        d.line(
            [(cx + math.cos(ang) * r0, cy + math.sin(ang) * r0), (cx + math.cos(ang) * r1, cy + math.sin(ang) * r1)],
            fill=col,
            width=2 if k % 6 == 0 else 1,
        )

    # Axes fins orthogonaux fondus
    d.line([(cx - 500, cy), (cx + 500, cy)], fill=(120, 146, 192, 24), width=1)
    d.line([(cx, cy - 500), (cx, cy + 500)], fill=(120, 146, 192, 24), width=1)

    # Masque radial doux + léger filtre anti-crénelage pour fondre les bords sans coupure
    res = np.array(img).astype(np.float32)
    mask = np.clip((1.0 - rr) / 0.22, 0.0, 1.0)
    res[:, :, 3] *= mask
    out_img = Image.fromarray(np.clip(res, 0, 255).astype(np.uint8), mode="RGBA")
    return out_img.filter(ImageFilter.GaussianBlur(0.65))


def make_monolith_columns(w: int, h: int, far_layer: bool) -> Image.Image:
    """Plan 2 (colonnes massives lointaines) & Plan 3 (contreforts sombres + fils à plomb or pâle)."""
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if far_layer:
        # Colonnes monumentales massives s'élevant du gouffre vers la brume haute
        pillars = [
            (70, 145, (9, 14, 26, 220), (88, 114, 158, 38)),
            (310, 92, (11, 17, 31, 185), (100, 126, 172, 30)),
            (540, 184, (8, 12, 22, 235), (92, 118, 162, 42)),
            (860, 112, (10, 15, 28, 200), (96, 122, 168, 34)),
            (1135, 162, (8, 13, 24, 228), (88, 114, 158, 40)),
            (1395, 86, (11, 16, 30, 180), (100, 126, 172, 28)),
        ]
        # Grande poutre horizontale très haute en fond de salle (architecture Control / Portal)
        d.rectangle([0, 148, w, 212], fill=(7, 11, 20, 165))
        d.line([(0, 212), (w, 212)], fill=(120, 146, 188, 34), width=1)
        for px, pw, fill_col, rim_col in pillars:
            d.rectangle([px, 0, px + pw, h], fill=fill_col)
            # Chanfrein interne subtil pour le volume architectural
            d.rectangle([px + 10, 0, px + pw - 10, h], fill=(fill_col[0] - 2, fill_col[1] - 3, fill_col[2] - 4, fill_col[3]))
            # Fines arêtes lumineuses verticales très douces
            d.line([(px, 0), (px, h)], fill=rim_col, width=1)
            d.line([(px + pw, 0), (px + pw, h)], fill=rim_col, width=1)
            # Rare bandeau d'ancrage horizontal sombre sur le fût
            band_y = 330 + (px % 190)
            d.line([(px + 6, band_y), (px + pw - 6, band_y)], fill=(215, 188, 136, 36), width=1)
    else:
        # Plan 3 : Piliers sombres plus espacés + fins fils à plomb & contrepoids losanges or pâle
        piers = [
            (160, 86, (5, 7, 13, 232), (110, 136, 180, 44)),
            (725, 118, (5, 8, 14, 240), (118, 144, 188, 48)),
            (1265, 74, (5, 7, 13, 228), (110, 136, 180, 40)),
        ]
        for px, pw, fill_col, rim_col in piers:
            d.rectangle([px, 0, px + pw, h], fill=fill_col)
            d.line([(px, 0), (px, h)], fill=rim_col, width=1)
            d.line([(px + pw, 0), (px + pw, h)], fill=rim_col, width=1)
            # Linteau/console biseauté discret en partie supérieure
            d.polygon(
                [(px - 18, 220), (px + pw + 18, 220), (px + pw, 252), (px, 252)],
                fill=(7, 10, 18, 220),
            )
            d.line([(px - 18, 220), (px + pw + 18, 220)], fill=(175, 194, 224, 52), width=1)

        # Fins fils à plomb verticaux suspendus avec petits contrepoids or pâle
        plumbs = [(420, 495), (565, 360), (1010, 540), (1140, 415), (1460, 470)]
        for lx, ly in plumbs:
            d.line([(lx, 60), (lx, ly)], fill=(158, 178, 212, 42), width=1)
            # Petit losange contrepoids or pâle
            d.polygon([(lx, ly - 9), (lx + 5, ly), (lx, ly + 9), (lx - 5, ly)], fill=(238, 206, 146, 130))
            d.line([(lx, ly + 9), (lx, ly + 28)], fill=(238, 206, 146, 48), width=1)

    # Fondu vertical progressif haut/bas dans la brume (zéro bord dur au grand dézoom 0.44×)
    arr = np.array(img).astype(np.float32)
    v = np.linspace(0.0, 1.0, h)[:, None]
    top_fade = np.clip(v / 0.24, 0.0, 1.0) ** 1.35
    bot_fade = np.clip((1.0 - v) / 0.16, 0.0, 1.0) ** 1.25
    arr[:, :, 3] *= top_fade * bot_fade
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")


def main() -> None:
    make_radial_halo(128, (255, 255, 255), power=2.3).save(os.path.join(OUT_DIR, "soft_halo.png"))
    make_radial_halo(128, (242, 210, 155), power=2.5).save(os.path.join(OUT_DIR, "gold_halo.png"))
    make_radial_halo(128, (255, 98, 52), power=2.3).save(os.path.join(OUT_DIR, "amber_halo.png"))
    make_gold_dot(32).save(os.path.join(OUT_DIR, "gold_dot.png"))
    make_tileable_mist(1024, 512, 13, (22, 34, 58), 0.34).save(os.path.join(OUT_DIR, "void_mist_far.png"))
    make_tileable_mist(1024, 512, 53, (34, 50, 82), 0.22).save(os.path.join(OUT_DIR, "void_mist_near.png"))
    make_tileable_mist(1024, 160, 89, (34, 52, 86), 0.28, vert_pow=1.5).save(os.path.join(OUT_DIR, "ground_mist_strip.png"))
    make_monolith_grain(512, 256).save(os.path.join(OUT_DIR, "monolith_obsidian_grain.png"))
    make_monumental_rosette(1024).save(os.path.join(OUT_DIR, "void_rosette_bg.png"))
    make_monolith_columns(1536, 1024, far_layer=True).save(os.path.join(OUT_DIR, "void_columns_far.png"))
    make_monolith_columns(1536, 1024, far_layer=False).save(os.path.join(OUT_DIR, "void_columns_mid.png"))
    print("Generated all Slice 02 monumental hall & optical textures cleanly in", OUT_DIR)


if __name__ == "__main__":
    main()
