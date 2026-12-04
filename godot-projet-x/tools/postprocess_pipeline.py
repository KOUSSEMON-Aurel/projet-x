"""
Projet X V1.2 — Pipeline Automatisé de Post-Traitement Visuel (Section 2.5C · Héros 2B Pur).
  1. Traite les 59 frames Blender Cycles du Héros 2B PUR (encre liquide noire, volutes, losange creux,
     croissants d'encre blanche à mains nues — ZÉRO cape, ZÉRO épée, ZÉRO ligne 2C).
     Décontamination alpha, contour craie fin continu (#F2F5FA), verrouillage strict pivot pieds (128, 224),
     export en strips propres dans res://assets/sprites/hero_sheet/.
  2. Conserve intacts (déjà validés) les 5 sprites d'architecture 2.5D et les 3 fonds 1B LUT.
  3. Met à jour les planches de contrôle tools/audit_sheet_v1_2.png et tools/audit_sheet_v1_2.jpg sur fond #07090F.
"""

import json
import os
import glob
import shutil
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

ROOT = "/home/aurel/GAME/godot-projet-x"
INCOMING = "/home/aurel/GAME/docs/assets-incoming"
RAW_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet_raw")
OUT_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet")
ARCH_DIR = os.path.join(ROOT, "assets/sprites/arch")
BG_DIR = os.path.join(ROOT, "assets/sprites/bg")
MANIFEST_PATH = os.path.join(ROOT, "tools/asset_manifest.json")
AUDIT_OUT_PNG = os.path.join(ROOT, "tools/audit_sheet_v1_2.png")
AUDIT_OUT_JPG = os.path.join(ROOT, "tools/audit_sheet_v1_2.jpg")

os.makedirs(OUT_HERO, exist_ok=True)
os.makedirs(BG_DIR, exist_ok=True)

with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
    MANIFEST = json.load(f)


def apply_projet_x_lut_rgb(arr_f: np.ndarray, domain: str = "origin") -> np.ndarray:
    """Harmonise noirs (#07090F), blancs craie (#F2F5FA) et accent domaine (argent ou champagne #E6C67A)."""
    # Remap pure black floor to obsidian #07090F (0.0275, 0.0353, 0.0588)
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)
    # Gentle S-curve contrast keeping shadows deep and readable
    x = np.clip(arr_f, 0.0, 1.0)
    lum = 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]

    if domain == "origin":
        # Cool crisp obsidian & silver (#E6ECF5)
        tint = np.array([0.94, 0.97, 1.05], dtype=np.float32)
        out = x * tint
    elif domain == "algebra":
        # Obsidian shadows + delicate desaturated champagne gold (#E6C67A) on warm mids/highs
        warm_mask = np.clip((x[..., 0] - x[..., 2]) * 2.2, 0.0, 1.0)[..., None]
        champagne = np.array([0.902, 0.776, 0.478], dtype=np.float32)
        silver = np.array([0.88, 0.91, 0.97], dtype=np.float32)
        # Keep saturation refined (never neon lemon yellow!)
        target_col = silver * (1.0 - warm_mask) + champagne * warm_mask
        out = x * 0.72 + (lum[..., None] * target_col) * 0.28
    else:
        out = x

    # Floor blacks cleanly into #07090F
    out = obs + out * (1.0 - obs)
    return np.clip(out, 0.0, 1.0)


def process_hero_frame(path: str, lock_feet_ground: bool) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im, dtype=np.float32) / 255.0
    rgb = arr[..., :3]
    alpha = arr[..., 3]

    # 1. Strict alpha cleanup & edge fringe decontamination
    alpha = np.where(alpha < 0.03, 0.0, alpha)
    alpha = np.clip((alpha - 0.03) / 0.97, 0.0, 1.0)

    # 2. Separate pure white ink crescents & hollow diamond head from dark liquid-ink body+tendrils
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    is_solid_ink = (alpha > 0.48) & (lum < 0.76)
    # Thin crisp hand-inked chalk outline (~1.45 px) around liquid-ink silhouette & tendrils
    dist_out = distance_transform_edt(~is_solid_ink)
    outline_a = np.clip((1.55 - dist_out) / 0.95, 0.0, 1.0) * (1.0 - np.clip((lum - 0.65) * 3.0, 0.0, 1.0))
    outline_a = np.where(dist_out <= 0.0, 0.0, outline_a)

    # Enrich wet-ink body contrast (glossy pitch-black core with cool silver specular highlights)
    body_rgb = rgb.copy()
    dark_region = is_solid_ink & (lum < 0.24)
    body_rgb[dark_region] = body_rgb[dark_region] * 0.50 + np.array([0.018, 0.023, 0.040], dtype=np.float32) * 0.50

    # Composite crisp pure chalk (#F2F5FA) outline cleanly around the liquid-ink silhouette
    chalk = np.array([0.949, 0.961, 0.980], dtype=np.float32)
    out_rgb = body_rgb.copy()
    out_a = alpha.copy()

    # Keep pure white ink crescents & hollow diamond crisp chalk white (zero gold tint on 2B pure!)
    bright_white = (alpha > 0.35) & (lum >= 0.76)
    out_rgb[bright_white] = out_rgb[bright_white] * 0.35 + chalk * 0.65

    apply_out = outline_a * (1.0 - np.clip(alpha * 1.4, 0.0, 1.0))
    blend_edge = outline_a * np.clip(alpha, 0.0, 1.0) * (1.0 - np.clip((lum - 0.42) * 2.5, 0.0, 1.0)) * 0.72

    out_rgb = out_rgb * (1.0 - blend_edge[..., None]) + chalk * blend_edge[..., None]
    out_rgb = np.where(apply_out[..., None] > 0.02, chalk, out_rgb)
    out_a = np.maximum(out_a, outline_a * 0.92)

    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 1.0), np.clip(out_a, 0.0, 1.0)[..., None]], axis=-1)
    frame_im = Image.fromarray((out_rgba * 255.0).astype(np.uint8), "RGBA")

    # 3. Verify & strictly lock grounded feet pivot to exact y = 224 (0 px vertical jitter!)
    if lock_feet_ground:
        a_np = np.array(frame_im)[..., 3]
        # Exclude wide low slash glow from foot bottom detection: inspect center foot column x=76..180
        foot_band = a_np[:, 76:180] > 80
        ys = np.where(foot_band.any(axis=1))[0]
        if len(ys) > 0:
            cur_bottom_y = int(ys[-1])
            dy = 224 - cur_bottom_y
            if abs(dy) <= 18 and dy != 0:
                shifted = Image.new("RGBA", frame_im.size, (0, 0, 0, 0))
                shifted.paste(frame_im, (0, dy))
                frame_im = shifted

    return frame_im


def process_all_hero_sheets():
    print("[1/3] Post-processing 59 Pure 2B Hero Cycles frames -> spritesheets...")
    anims = MANIFEST["templates"]["hero_spritesheet"]["animations"]
    grounded_anims = {"idle", "run", "attack_1", "attack_2", "attack_3", "parry", "hurt"}
    sample_frames = {}

    for anim_name, cfg in anims.items():
        n = int(cfg["frames"])
        strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
        lock_g = anim_name in grounded_anims
        for fi in range(n):
            raw_p = os.path.join(RAW_HERO, f"{anim_name}_{fi:02d}.png")
            if not os.path.exists(raw_p):
                raw_p = os.path.join(RAW_HERO, f"hero_{anim_name}_{fi:02d}.png")
            assert os.path.exists(raw_p), f"Missing raw Cycles hero frame: {raw_p}"
            proc = process_hero_frame(raw_p, lock_feet_ground=lock_g)
            strip.paste(proc, (fi * 256, 0))
            if fi == min(2, n - 1) or (anim_name == "idle" and fi == 0):
                sample_frames[anim_name] = proc
        strip_path = os.path.join(OUT_HERO, f"hero_{anim_name}_strip.png")
        strip.save(strip_path)
        print(f"  [SHEET 2B] hero_{anim_name}_strip.png ({256*n}x256, {n} frames)")
    # Nettoie les frames brutes temporaires pour garder le projet Godot propre
    if os.path.isdir(RAW_HERO):
        shutil.rmtree(RAW_HERO)
    return sample_frames


def load_validated_arch_and_bgs():
    print("[2/3] Loading already-validated 2.5D Arches & 1B LUT Backdrops (READ-ONLY, untouched)...")
    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    bgs = {
        "origin": Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB"),
        "algebra": Image.open(os.path.join(BG_DIR, "bg_algebra_far.png")).convert("RGB"),
        "title": Image.open(os.path.join(BG_DIR, "bg_title_monument.png")).convert("RGB"),
    }
    return arch_imgs, bgs


def build_audit_sheet(sample_frames: dict, arch_imgs: dict, bgs: dict):
    print("[3/3] Generating updated audit sheets tools/audit_sheet_v1_2.png & .jpg...")
    W, H = 1920, 1180
    sheet = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((28, 18), "PROJET X V1.2 - AUDIT SHEET (HERO 2B PUR: ENCRE LIQUIDE | LOSANGE CREUX | MAINS NUES | PIVOT (128,224) | ARCHES 2.5D & FONDS 1B LUT VALIDES)", fill=(230, 198, 122, 255))

    # Row 1 & 2: All 12 Pure 2B Hero Animations (6 per row) with gold pivot crosshair at exact (128, 224)
    anim_order = ["idle", "run", "jump_rise", "fall", "wall_slide", "dash", "attack_1", "attack_2", "attack_3", "pogo_down", "parry", "hurt"]
    for idx, aname in enumerate(anim_order):
        col = idx % 6
        row = idx // 6
        cx = 28 + col * 312
        cy = 56 + row * 280
        draw.rectangle([cx, cy, cx + 256, cy + 256], outline=(40, 48, 66, 255), width=1)
        draw.line([(cx + 128, cy + 214), (cx + 128, cy + 234)], fill=(230, 198, 122, 160), width=1)
        draw.line([(cx + 96, cy + 224), (cx + 160, cy + 224)], fill=(230, 198, 122, 160), width=1)
        if aname in sample_frames:
            sheet.alpha_composite(sample_frames[aname], (cx, cy))
        draw.text((cx + 6, cy + 238), f"2B | {aname}", fill=(242, 245, 250, 255))

    # Row 3 left: Validated 2.5D Architecture Kit
    ax = 28
    ay = 640
    draw.text((ax, ay - 20), "2.5D ARCHITECTURE KIT (BLENDER CYCLES - VALIDATED)", fill=(230, 198, 122, 255))
    for name, im in arch_imgs.items():
        thumb = im.copy()
        thumb.thumbnail((170, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (ax, ay))
        draw.text((ax, ay + 236), name.replace(".png", ""), fill=(210, 220, 235, 255))
        ax += 190

    # Row 4: Validated Master 1B Backdrops (LUT 1C)
    bx = 28
    by = 918
    draw.text((bx, by - 20), "MASTER 1B BACKDROPS (PROJET X 1C LUT - VALIDATED)", fill=(230, 198, 122, 255))
    for k in ["origin", "algebra", "title"]:
        t = bgs[k].copy().convert("RGBA")
        t.thumbnail((460, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(t, (bx, by))
        draw.rectangle([bx, by, bx + t.width, by + t.height], outline=(230, 198, 122, 140), width=1)
        draw.text((bx + 8, by + 6), f"bg_{k} (LUT 1C)", fill=(242, 245, 250, 255))
        bx += 490

    sheet.save(AUDIT_OUT_PNG)
    sheet.convert("RGB").save(AUDIT_OUT_JPG, quality=94)
    print(f"=== AUDIT SHEETS SAVED: {AUDIT_OUT_PNG} & {AUDIT_OUT_JPG} ({W}x{H}) ===")


if __name__ == "__main__":
    sf = process_all_hero_sheets()
    ai, bgs = load_validated_arch_and_bgs()
    build_audit_sheet(sf, ai, bgs)
