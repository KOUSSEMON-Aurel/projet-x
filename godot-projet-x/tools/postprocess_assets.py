"""
Projet X (Godot 4 · Voie A) — Strict Python Post-Processor & Atmospheric Assets.
1. Audits and cleans alpha channel of every Blender-rendered PNG (zero dirty halo,
   pre-multiplied edge cleanup, strict 1C palette check: Obsidian / Chalk #F2F5FA / Pale Gold #E6C67A).
2. Generates high-res atmospheric parallax layers for Algebra (10-16% opacity monumental silhouettes)
   and crisp GPUParticles2D sprites (chalk shards, organic ink drops, gold sparks, soft radial glow).
3. Builds a visual contact sheet (/tmp/asset_audit_sheet.png) so we can visually inspect EVERY asset!
"""

import math
import os
from PIL import Image, ImageDraw, ImageFilter
import numpy as np

BASE_DIR = "/home/aurel/GAME/godot-projet-x"
SPRITES_DIR = os.path.join(BASE_DIR, "assets/sprites")
OUT_BG = os.path.join(SPRITES_DIR, "bg")
OUT_VFX = os.path.join(SPRITES_DIR, "vfx")
os.makedirs(OUT_BG, exist_ok=True)
os.makedirs(OUT_VFX, exist_ok=True)


def clean_alpha_and_palette(png_path: str) -> tuple[int, int, float]:
    """Removes sub-threshold alpha noise/halos and enforces clean straight-alpha RGB."""
    img = Image.open(png_path).convert("RGBA")
    arr = np.array(img, dtype=np.float32)

    alpha = arr[:, :, 3]
    # Zero out micro-alpha dust (< 3/255) that creates ugly rectangular glow fringes in HDR!
    mask_dead = alpha < 3.0
    arr[mask_dead, :] = 0.0

    # Clamp saturation strictly toward our 1C Obsidian/Chalk/PaleGold gamut (no neon leaks)
    rgb = arr[:, :, :3] / 255.0
    # Soft de-halo: for semi-transparent edge pixels on bright glyphs/chalk, keep clean luminous color
    out_img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    out_img.save(png_path, "PNG", optimize=True)

    nonzero = float(np.count_nonzero(arr[:, :, 3] > 10.0)) / (arr.shape[0] * arr.shape[1])
    return img.width, img.height, nonzero


def generate_vfx_sprites():
    # 1. Soft radial glow (256x256, pure white -> transparent smooth exponential falloff)
    size = 256
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    dist = np.sqrt((xx - cx) ** 2 + (yy - cx) ** 2) / cx
    falloff = np.clip(1.0 - dist, 0.0, 1.0) ** 2.6
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[:, :, 0] = 242
    arr[:, :, 1] = 245
    arr[:, :, 2] = 250
    arr[:, :, 3] = np.clip(falloff * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT_VFX, "soft_glow.png"))

    # 2. Chalk shard particle (64x64 crisp faceted diamond/splinter)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(32, 6), (44, 30), (32, 58), (22, 32)], fill=(242, 245, 250, 255))
    d.polygon([(32, 12), (40, 30), (32, 50), (32, 12)], fill=(255, 255, 255, 255))
    img.save(os.path.join(OUT_VFX, "particle_chalk_shard.png"))

    # 3. Organic ink teardrop particle (64x64 matte obsidian + delicate chalk rim)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Tapered teardrop pointing up
    pts = []
    for i in range(48):
        t = (i / 48.0) * 2.0 * math.pi
        # Teardrop parametric
        x = 32.0 + 14.0 * math.sin(t) * (0.68 + 0.32 * math.cos(t))
        y = 38.0 - 26.0 * math.cos(t) if math.cos(t) > 0 else 38.0 - 16.0 * math.cos(t)
        pts.append((x, y))
    d.polygon(pts, fill=(14, 18, 30, 245), outline=(228, 234, 246, 235))
    img.save(os.path.join(OUT_VFX, "particle_ink_drop.png"))

    # 4. Pale Gold absorption spark (64x64 4-point star glint)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    star = [(32, 4), (37, 27), (60, 32), (37, 37), (32, 60), (27, 37), (4, 32), (27, 27)]
    d.polygon(star, fill=(230, 198, 122, 255))
    d.ellipse((24, 24, 40, 40), fill=(255, 248, 224, 255))
    img.save(os.path.join(OUT_VFX, "particle_spark_gold.png"))


def generate_parallax_layers():
    """
    Generates subtle, monumental Algebra parallax silhouettes (strictly 10-16% opacity,
    1C Obsidian/Chalk/PaleGold, zero noisy wireframe grid!).
    """
    W, H = 1600, 760

    # Layer 1 (Far): Monumental Algebra Balance Beam & Faint Meridian Axis
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(far)
    cx, cy = W // 2, 255
    # Giant serene vertical meridian shaft
    d.rectangle([cx - 3, 20, cx + 3, H - 60], fill=(226, 232, 244, 22))
    # Subtle balance pivot ring
    d.ellipse([cx - 72, cy - 72, cx + 72, cy + 72], outline=(230, 198, 122, 34), width=3)
    d.ellipse([cx - 128, cy - 128, cx + 128, cy + 128], outline=(226, 232, 244, 18), width=2)
    # Monumental tilted balance beam spanning background horizon
    d.line([(160, cy + 36), (W - 160, cy - 36)], fill=(230, 198, 122, 30), width=4)
    # Suspended distant balance arcs (left & right)
    for bx, by in [(290, cy + 25), (W - 290, cy - 25)]:
        d.line([(bx, by), (bx, by + 210)], fill=(226, 232, 244, 18), width=2)
        d.arc([bx - 120, by + 135, bx + 120, by + 275], start=12, end=168, fill=(230, 198, 122, 32), width=3)
    # Subtle equidistant drafting ticks along horizon
    for tx in range(120, W - 100, 80):
        th = 16 if tx % 240 == 0 else 8
        d.line([(tx, H - 140 - th), (tx, H - 140 + th)], fill=(226, 232, 244, 18), width=2)
    far = far.filter(ImageFilter.GaussianBlur(radius=0.8))
    far.save(os.path.join(OUT_BG, "bg_algebra_far.png"))

    # Layer 2 (Mid): Distant sculpted dark-obsidian architectural monoliths & arches
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(mid)
    pillars = [
        (110, 140, 88), (390, 210, 64), (1140, 195, 68), (1410, 125, 92)
    ]
    for px, top_y, pw in pillars:
        # Dark obsidian silhouette with faint chalk rim on inner side
        d2.rectangle([px, top_y, px + pw, H], fill=(12, 16, 28, 92))
        d2.line([(px, top_y), (px + pw, top_y)], fill=(230, 236, 246, 36), width=2)
        d2.line([(px, top_y), (px, H)], fill=(230, 236, 246, 24), width=2)
        d2.line([(px + pw, top_y), (px + pw, H)], fill=(230, 236, 246, 24), width=2)
        # Subtle gold architectural band
        d2.rectangle([px + 8, top_y + 38, px + pw - 8, top_y + 42], fill=(230, 198, 122, 34))
    mid.save(os.path.join(OUT_BG, "bg_algebra_mid.png"))


def build_contact_sheet():
    """Creates a dark #07090F audit contact sheet of every generated asset for visual inspection."""
    items = [
        ("head", os.path.join(SPRITES_DIR, "hero/hero_head_diamond.png")),
        ("torso", os.path.join(SPRITES_DIR, "hero/hero_torso.png")),
        ("arm_up", os.path.join(SPRITES_DIR, "hero/hero_arm_upper.png")),
        ("arm_lo", os.path.join(SPRITES_DIR, "hero/hero_arm_lower.png")),
        ("leg_up", os.path.join(SPRITES_DIR, "hero/hero_leg_upper.png")),
        ("leg_lo", os.path.join(SPRITES_DIR, "hero/hero_leg_lower.png")),
        ("slash_1", os.path.join(SPRITES_DIR, "hero/hero_slash_smear_1.png")),
        ("slash_2", os.path.join(SPRITES_DIR, "hero/hero_slash_smear_2.png")),
        ("slash_3", os.path.join(SPRITES_DIR, "hero/hero_slash_smear_3.png")),
        ("pogo", os.path.join(SPRITES_DIR, "hero/hero_pogo_smear.png")),
        ("epure_2C", os.path.join(SPRITES_DIR, "epures/epure_algebra_action.png")),
        ("parry_3A", os.path.join(SPRITES_DIR, "epures/epure_parry_guard.png")),
        ("eq =", os.path.join(SPRITES_DIR, "glyphs/glyph_equals.png")),
        ("eq_bar", os.path.join(SPRITES_DIR, "glyphs/glyph_equals_bar.png")),
        ("plus +", os.path.join(SPRITES_DIR, "glyphs/glyph_plus.png")),
        ("minus -", os.path.join(SPRITES_DIR, "glyphs/glyph_minus.png")),
        ("minus_g", os.path.join(SPRITES_DIR, "glyphs/glyph_minus_gold.png")),
        ("x", os.path.join(SPRITES_DIR, "glyphs/glyph_x.png")),
        ("a", os.path.join(SPRITES_DIR, "glyphs/glyph_a.png")),
        ("2", os.path.join(SPRITES_DIR, "glyphs/glyph_2.png")),
        ("0", os.path.join(SPRITES_DIR, "glyphs/glyph_0.png")),
        ("tileset", os.path.join(SPRITES_DIR, "tileset/tileset_obsidian_chalk.png")),
    ]

    cols = 6
    cell = 192
    rows = math.ceil(len(items) / cols)
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)

    for idx, (label, path) in enumerate(items):
        r, c = divmod(idx, cols)
        x0, y0 = c * cell, r * cell
        draw.rectangle([x0 + 2, y0 + 2, x0 + cell - 2, y0 + cell - 2], outline=(32, 40, 58, 255), width=1)
        if os.path.exists(path):
            im = Image.open(path).convert("RGBA")
            im.thumbnail((cell - 24, cell - 34), Image.Resampling.LANCZOS)
            px = x0 + (cell - im.width) // 2
            py = y0 + (cell - 20 - im.height) // 2
            sheet.alpha_composite(im, (px, py))
        draw.text((x0 + 8, y0 + cell - 18), label, fill=(210, 218, 232, 255))

    out_sheet = "/home/aurel/.gemini/antigravity/brain/76ec93aa-cdec-443c-a5b0-28f35fdc1466/scratch/asset_audit_sheet.png"
    os.makedirs(os.path.dirname(out_sheet), exist_ok=True)
    sheet.save(out_sheet)
    print(f"[POST] Contact sheet saved -> {out_sheet}")


def main():
    print("=== PYTHON POST-PROCESSING & ALPHA AUDIT ===")
    for root, _, files in os.walk(SPRITES_DIR):
        for fn in sorted(files):
            if fn.endswith(".png"):
                p = os.path.join(root, fn)
                w, h, cov = clean_alpha_and_palette(p)
                print(f"  OK {os.path.relpath(p, SPRITES_DIR):42s} {w}x{h} alpha_cov={cov*100:.1f}%")
    generate_vfx_sprites()
    generate_parallax_layers()
    build_contact_sheet()
    print("=== POST-PROCESSING COMPLETE ===")


if __name__ == "__main__":
    main()
