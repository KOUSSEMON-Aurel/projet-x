"""
Projet X (Godot 4 · Voie A · Sprint 1.5) — Strict Python Post-Processor & Soft Monumental Parallax.
1. Cleans alpha channels strictly across all Blender HD assets (zero halo, strict champagne palette).
2. Replaces wireframe rectangular background pillars with soft monumental Algebra silhouettes
   (cathedral arches in smooth vertical obsidian gradient + serene celestial balance & compass arcs at 10-14%).
3. Generates Sprint 1.5 asset audit contact sheet for visual verification before Godot assembly.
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


def clean_alpha(png_path: str) -> tuple[int, int, float]:
    img = Image.open(png_path).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    arr[arr[:, :, 3] < 3.0, :] = 0.0
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(png_path, "PNG", optimize=True)
    cov = float(np.count_nonzero(arr[:, :, 3] > 10.0)) / (arr.shape[0] * arr.shape[1])
    return img.width, img.height, cov


def add_silky_hero_contour(png_path: str, stroke_px: int = 5):
    """
    Adds a continuous anti-aliased crisp chalk-white outer silhouette contour around Hero body parts
    (at 512x512 / 384x384 before 4x downscale -> ~1.3px razor-clean continuous line in-game, ZERO dotted legs!)
    and subtly lifts the obsidian body core to rich midnight-indigo so the anatomy reads at 60 FPS!
    """
    img = Image.open(png_path).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    alpha = arr[:, :, 3]

    # Slightly lift deep body shadow so the calligraphic mass separates from #07090F void
    body_mask = alpha > 40.0
    arr[body_mask, 0] = np.clip(arr[body_mask, 0] * 1.15 + 10.0, 0, 255)
    arr[body_mask, 1] = np.clip(arr[body_mask, 1] * 1.18 + 14.0, 0, 255)
    arr[body_mask, 2] = np.clip(arr[body_mask, 2] * 1.25 + 24.0, 0, 255)
    lifted = Image.fromarray(arr.astype(np.uint8), "RGBA")

    # Build smooth anti-aliased dilated alpha ring for continuous chalk outer contour
    alpha_img = Image.fromarray(alpha.astype(np.uint8), "L")
    dilated = alpha_img.filter(ImageFilter.MaxFilter(size=stroke_px * 2 + 1))
    dilated = dilated.filter(ImageFilter.GaussianBlur(radius=1.1))
    dil_arr = np.array(dilated, dtype=np.float32)

    contour = np.zeros_like(arr)
    contour[:, :, 0] = 236.0
    contour[:, :, 1] = 241.0
    contour[:, :, 2] = 250.0
    contour[:, :, 3] = np.clip(dil_arr * 0.94, 0, 255)
    contour_img = Image.fromarray(contour.astype(np.uint8), "RGBA")

    # Composite lifted obsidian body cleanly OVER the continuous chalk contour!
    final = Image.alpha_composite(contour_img, lifted)
    final.save(png_path, "PNG", optimize=True)


def generate_vfx_sprites():
    # Soft radial glow (smooth exponential falloff)
    size = 256
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    cx = (size - 1) * 0.5
    dist = np.sqrt((xx - cx) ** 2 + (yy - cx) ** 2) / cx
    falloff = np.clip(1.0 - dist, 0.0, 1.0) ** 2.8
    arr = np.zeros((size, size, 4), dtype=np.uint8)
    arr[:, :, 0] = 242
    arr[:, :, 1] = 245
    arr[:, :, 2] = 250
    arr[:, :, 3] = np.clip(falloff * 255.0, 0, 255).astype(np.uint8)
    Image.fromarray(arr, "RGBA").save(os.path.join(OUT_VFX, "soft_glow.png"))

    # Crisp chalk shard
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(32, 6), (42, 30), (32, 58), (22, 30)], fill=(242, 245, 250, 255))
    img.save(os.path.join(OUT_VFX, "particle_chalk_shard.png"))

    # Organic ink drop
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    pts = []
    for i in range(48):
        t = (i / 48.0) * 2.0 * math.pi
        x = 32.0 + 13.0 * math.sin(t) * (0.68 + 0.32 * math.cos(t))
        y = 38.0 - 25.0 * math.cos(t) if math.cos(t) > 0 else 38.0 - 15.0 * math.cos(t)
        pts.append((x, y))
    d.polygon(pts, fill=(14, 18, 30, 245), outline=(228, 234, 246, 235))
    img.save(os.path.join(OUT_VFX, "particle_ink_drop.png"))

    # Noble champagne pale-gold star spark (#E6C67A — ZERO neon yellow!)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    star = [(32, 5), (36, 28), (59, 32), (36, 36), (32, 59), (28, 36), (5, 32), (28, 28)]
    d.polygon(star, fill=(224, 194, 126, 255))
    d.ellipse((26, 26, 38, 38), fill=(246, 238, 218, 255))
    img.save(os.path.join(OUT_VFX, "particle_spark_gold.png"))


def generate_soft_monumental_parallax():
    """
    P3: Replaces rigid wireframe rectangle pillars with soft monumental Algebra silhouettes
    (cathedral-math arches in vertical gradient + serene celestial balance & compass arcs at 10-14% opacity).
    """
    W, H = 1600, 760

    # --- Layer 1 (Far): Celestial Balance & Concentric Astrolabe Arcs (clear 16-20% 1B depth!) ---
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(far)
    cx, cy = W // 2, 238
    # Monumental vertical meridian shaft + subtle cross-axis
    d.rectangle([cx - 3, 16, cx + 3, H - 70], fill=(224, 232, 245, 42))
    # Concentric celestial astrolabe rings
    d.ellipse([cx - 115, cy - 115, cx + 115, cy + 115], outline=(230, 198, 122, 54), width=3)
    d.ellipse([cx - 230, cy - 230, cx + 230, cy + 230], outline=(220, 228, 244, 34), width=2)
    d.ellipse([cx - 355, cy - 355, cx + 355, cy + 355], outline=(230, 198, 122, 28), width=2)
    # Monumental tilted celestial balance beam + suspended parabolic arcs
    d.line([(160, cy + 48), (W - 160, cy - 48)], fill=(230, 198, 122, 48), width=4)
    for bx, by in [(310, cy + 34), (W - 310, cy - 34)]:
        d.line([(bx, by), (bx, by + 195)], fill=(220, 228, 244, 36), width=2)
        d.arc([bx - 135, by + 120, bx + 135, by + 275], start=14, end=166, fill=(230, 198, 122, 48), width=3)
    far = far.filter(ImageFilter.GaussianBlur(radius=0.9))
    far.save(os.path.join(OUT_BG, "bg_algebra_far.png"))

    # --- Layer 2 (Mid): Monumental Soft-Silhouette Cathedral Arches (distinct 1B architectural depth!) ---
    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(mid)

    arch_specs = [
        (260, 165, 300),   # left grand arch
        (800, 105, 460),   # center monumental arch framing the Sovereign arena
        (1340, 165, 300),  # right grand arch
    ]
    for ax, top_y, span in arch_specs:
        half = span // 2
        pillar_w = 56
        # Rich smoky blue-obsidian cathedral stone mass (readable against #07090F void!)
        d2.rectangle([ax - half - pillar_w, top_y + half, ax - half, H], fill=(28, 36, 56, 138))
        d2.rectangle([ax + half, top_y + half, ax + half + pillar_w, H], fill=(28, 36, 56, 138))
        d2.arc([ax - half - pillar_w // 2, top_y, ax + half + pillar_w // 2, top_y + span + pillar_w // 2],
               start=180, end=360, fill=(30, 38, 60, 146), width=pillar_w)
        # Delicate atmospheric inner arch highlight rim in muted chalk & champagne
        d2.arc([ax - half, top_y + pillar_w // 2, ax + half, top_y + span],
               start=184, end=356, fill=(230, 198, 122, 54), width=3)
        d2.line([(ax - half, top_y + half), (ax - half, H)], fill=(210, 220, 238, 34), width=2)
        d2.line([(ax + half, top_y + half), (ax + half, H)], fill=(210, 220, 238, 34), width=2)

    mid = mid.filter(ImageFilter.GaussianBlur(radius=1.8))
    arr = np.array(mid, dtype=np.float32)
    yy = np.linspace(0.0, 1.0, H, dtype=np.float32)[:, None]
    fade = np.clip((yy - 0.04) * 1.55, 0.0, 1.0) * np.clip((1.02 - yy) * 4.2, 0.0, 1.0)
    arr[:, :, 3] *= fade
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT_BG, "bg_algebra_mid.png"))


def build_contact_sheet():
    items = [
        ("mob+ core", os.path.join(SPRITES_DIR, "mobs/mob_plus_core.png")),
        ("mob+ wing", os.path.join(SPRITES_DIR, "mobs/mob_plus_wing.png")),
        ("mob- blade", os.path.join(SPRITES_DIR, "mobs/mob_minus_blade.png")),
        ("mob- ring", os.path.join(SPRITES_DIR, "mobs/mob_minus_ring.png")),
        ("boss = blade", os.path.join(SPRITES_DIR, "boss/boss_eq_blade.png")),
        ("boss astro", os.path.join(SPRITES_DIR, "boss/boss_eq_astrolabe.png")),
        ("boss needle", os.path.join(SPRITES_DIR, "boss/boss_eq_needle.png")),
        ("guard +x", os.path.join(SPRITES_DIR, "boss/boss_guardian_left.png")),
        ("guard -a", os.path.join(SPRITES_DIR, "boss/boss_guardian_right.png")),
        ("crown 2", os.path.join(SPRITES_DIR, "boss/boss_crown_dagger_2.png")),
        ("thin 0", os.path.join(SPRITES_DIR, "glyphs/glyph_0.png")),
        ("hero head", os.path.join(SPRITES_DIR, "hero/hero_head_diamond.png")),
        ("hero torso", os.path.join(SPRITES_DIR, "hero/hero_torso.png")),
        ("slash 3", os.path.join(SPRITES_DIR, "hero/hero_slash_smear_3.png")),
        ("epure 2C", os.path.join(SPRITES_DIR, "epures/epure_algebra_action.png")),
        ("tileset 1.5", os.path.join(SPRITES_DIR, "tileset/tileset_obsidian_chalk.png")),
    ]
    cols = 4
    cell = 200
    rows = math.ceil(len(items) / cols)
    sheet = Image.new("RGBA", (cols * cell, rows * cell), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    for idx, (label, path) in enumerate(items):
        r, c = divmod(idx, cols)
        x0, y0 = c * cell, r * cell
        draw.rectangle([x0 + 2, y0 + 2, x0 + cell - 2, y0 + cell - 2], outline=(32, 40, 58, 255), width=1)
        if os.path.exists(path):
            im = Image.open(path).convert("RGBA")
            im.thumbnail((cell - 22, cell - 34), Image.Resampling.LANCZOS)
            sheet.alpha_composite(im, (x0 + (cell - im.width) // 2, y0 + (cell - 20 - im.height) // 2))
        draw.text((x0 + 8, y0 + cell - 18), label, fill=(215, 222, 234, 255))
    out_sheet = "/home/aurel/.gemini/antigravity/brain/76ec93aa-cdec-443c-a5b0-28f35fdc1466/scratch/asset_audit_s15.png"
    sheet.save(out_sheet)
    print(f"[POST 1.5] Contact sheet -> {out_sheet}")


def main():
    print("=== SPRINT 1.5 PYTHON POST-PROCESSING ===")
    for root, _, files in os.walk(SPRITES_DIR):
        for fn in sorted(files):
            if fn.endswith(".png"):
                clean_alpha(os.path.join(root, fn))
    # Add continuous crisp silky chalk contour around Hero body parts so silhouette pops 100% in combat!
    hero_body_parts = [
        ("hero/hero_torso.png", 6),
        ("hero/hero_arm_upper.png", 5),
        ("hero/hero_arm_lower.png", 5),
        ("hero/hero_leg_upper.png", 5),
        ("hero/hero_leg_lower.png", 5),
    ]
    for rel, px in hero_body_parts:
        p = os.path.join(SPRITES_DIR, rel)
        if os.path.exists(p):
            add_silky_hero_contour(p, stroke_px=px)
    generate_vfx_sprites()
    generate_soft_monumental_parallax()
    build_contact_sheet()
    print("=== SPRINT 1.5 POST-PROCESSING COMPLETE ===")


if __name__ == "__main__":
    main()
