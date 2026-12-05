"""
Projet X V1.2b — Pipeline Automatisé de Post-Traitement Visuel (Piste B 2D + Correctifs Décor V1.2b).
  - INTERDICTION ABSOLUE d'ajouter un contour blanc artificiel uniforme (1.5 px supprimé définitivement).
  - Les spritesheets 2D Piste B du héros (Idle 4f / Run 6f) sont extraites par tools/slice_2b_piste_b.py
    en conservant les fines arêtes blanches naturelles et le noir mat pur.
  - Relève la visibilité/luminosité du fond bg_algebra_1b_master.jpg au niveau équilibré d'OriginCore.
  - Sculpt un vrai socle obsidienne biseauté visible sous le héros sur bg_title_monument.png.
  - Harmonise les arches sobres & le monolithe affiné V1.2b et met à jour tools/audit_sheet_v1_2.jpg/.png.
"""

import glob
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = "/home/aurel/GAME/godot-projet-x"
INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet")
ARCH_DIR = os.path.join(ROOT, "assets/sprites/arch")
BG_DIR = os.path.join(ROOT, "assets/sprites/bg")
AUDIT_OUT_PNG = os.path.join(ROOT, "tools/audit_sheet_v1_2.png")
AUDIT_OUT_JPG = os.path.join(ROOT, "tools/audit_sheet_v1_2.jpg")


def apply_projet_x_lut_rgb(arr_f: np.ndarray, domain: str = "origin") -> np.ndarray:
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)
    x = np.clip(arr_f, 0.0, 1.0)
    lum = 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]

    if domain == "origin":
        tint = np.array([0.94, 0.97, 1.05], dtype=np.float32)
        out = x * tint
    elif domain == "algebra":
        warm_mask = np.clip((x[..., 0] - x[..., 2]) * 2.2, 0.0, 1.0)[..., None]
        champagne = np.array([0.92, 0.80, 0.52], dtype=np.float32)
        silver = np.array([0.88, 0.92, 0.98], dtype=np.float32)
        target_col = silver * (1.0 - warm_mask) + champagne * warm_mask
        out = x * 0.74 + (lum[..., None] * target_col) * 0.26
    else:
        out = x

    out = obs + out * (1.0 - obs)
    return np.clip(out, 0.0, 1.0)


def fit_cover(src_name: str, target_size: tuple) -> np.ndarray:
    src_path = os.path.join(INCOMING, src_name)
    assert os.path.exists(src_path), f"Missing master backdrop: {src_path}"
    im = Image.open(src_path).convert("RGB")
    tw, th = target_size
    scale = max(tw / im.width, th / im.height)
    nw, nh = int(round(im.width * scale)), int(round(im.height * scale))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left = (nw - tw) // 2
    top = max(0, (nh - th) // 2 - int(th * 0.04))
    im = im.crop((left, top, left + tw, top + th))
    return np.array(im, dtype=np.float32) / 255.0


def update_algebra_and_title_backdrops():
    print("[1/3] Lifting bg_algebra_far.png visibility & sculpting real obsidian Title plinth...")
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)

    # 1. Mesure la luminance cible d'OriginCore (déjà validé)
    orig_im = Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB")
    orig_arr = np.array(orig_im, dtype=np.float32) / 255.0
    orig_upper_mean = float(orig_arr[:620, :, :].mean())

    # 2. Relève bg_algebra_1b_master.jpg au MÊME niveau équilibré et lisible qu'OriginCore !
    alg_raw = fit_cover("bg_algebra_1b_master.jpg", (1920, 960))
    # Courbe douce gamma 0.76 + gain pour révéler la balance céleste, les formules dorées et les arches gothiques !
    alg_lifted = np.power(np.clip(alg_raw, 0.0, 1.0), 0.76) * 0.92
    alg_lut = apply_projet_x_lut_rgb(alg_lifted, domain="algebra")
    # Calibration automatique sur la luminance moyenne supérieure d'OriginCore
    alg_upper_mean = float(alg_lut[:620, :, :].mean())
    if alg_upper_mean > 0.01:
        gain = np.clip(orig_upper_mean / alg_upper_mean, 0.85, 1.35)
        alg_lut = np.clip(obs + (alg_lut - obs) * gain, 0.0, 1.0)
    # Tiers inférieur sobre et calme (mais pas noir écrasé : 0.62) pour lisibilité combat
    yy = np.linspace(0.0, 1.0, 960, dtype=np.float32)[:, None, None]
    bot_fade = np.clip((yy - 0.68) / 0.32, 0.0, 1.0) ** 1.4
    alg_final = alg_lut * (1.0 - bot_fade * 0.62) + obs * (bot_fade * 0.62)
    alg_im = Image.fromarray((np.clip(alg_final, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")
    alg_im.save(os.path.join(BG_DIR, "bg_algebra_far.png"))
    print(f"  [BG-ALG] bg_algebra_far.png lifted (upper_mean={float(alg_final[:620].mean()):.3f} vs origin={orig_upper_mean:.3f})")

    # 3. Écran Titre : vrai socle obsidienne massif sculpté & visible sous la ligne blanche !
    orig_raw_t = fit_cover("bg_origin_1b_master.jpg", (1920, 1080))
    arr_t = apply_projet_x_lut_rgb(orig_raw_t * 0.60, domain="origin")
    h, w, _ = arr_t.shape
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :, None]
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    # Fondu velouté côté droit pour la typo PROJET X
    right_mask = np.clip((xx - 0.42) / 0.34, 0.0, 1.0) ** 1.35
    arr_t = arr_t * (1.0 - right_mask * 0.88) + obs * (right_mask * 0.88)

    # Socle monolithique obsidienne en 3 étages biseautés (top exactement à y = 76% -> 547 px à 720p !)
    ped_top = 0.76
    ped_x0, ped_x1 = 0.135, 0.425
    ped_cx = 0.5 * (ped_x0 + ped_x1)

    # Bandeau supérieur biseauté (cap slab: y = 0.760..0.792) + corps central légèrement retraité (y = 0.792..1.0)
    in_cap = (yy >= ped_top) & (yy < 0.792) & (xx >= ped_x0) & (xx <= ped_x1)
    in_shaft = (yy >= 0.792) & (xx >= ped_x0 + 0.016) & (xx <= ped_x1 - 0.016)
    in_side_bevel_l = (yy >= 0.792) & (xx >= ped_x0 + 0.016) & (xx < ped_x0 + 0.036)
    in_side_bevel_r = (yy >= 0.792) & (xx > ped_x1 - 0.036) & (xx <= ped_x1 - 0.016)

    # Éclairage architectural crédible (lumière froide venant du haut-centre de la rotule)
    v_grad = np.clip(1.0 - (yy - ped_top) / 0.24, 0.0, 1.0)
    h_light = np.exp(-((xx - ped_cx) / 0.14) ** 2)
    stone_cap = np.array([0.085, 0.105, 0.155], dtype=np.float32) * (0.78 + 0.35 * h_light)
    stone_shaft = np.array([0.052, 0.066, 0.102], dtype=np.float32) * (0.52 + 0.55 * v_grad) * (0.76 + 0.32 * h_light)
    stone_bevel_l = np.array([0.095, 0.118, 0.172], dtype=np.float32) * (0.55 + 0.45 * v_grad)
    stone_bevel_r = np.array([0.032, 0.040, 0.065], dtype=np.float32) * (0.55 + 0.45 * v_grad)

    arr_t = np.where(in_shaft, stone_shaft, arr_t)
    arr_t = np.where(in_side_bevel_l, stone_bevel_l, arr_t)
    arr_t = np.where(in_side_bevel_r, stone_bevel_r, arr_t)
    arr_t = np.where(in_cap, stone_cap, arr_t)

    # Fine ombre portée sous la corniche du chapiteau (y = 0.792..0.806)
    under_shadow = (yy >= 0.792) & (yy < 0.808) & (xx >= ped_x0 + 0.016) & (xx <= ped_x1 - 0.016)
    arr_t = np.where(under_shadow, arr_t * 0.52, arr_t)

    # Arêtes sculptées fines : ligne de marche craie en haut + liseré champagne discret + gravure verticale centrale
    chalk = np.array([0.92, 0.95, 0.99], dtype=np.float32)
    gold = np.array([0.82, 0.71, 0.46], dtype=np.float32)
    top_edge = (np.abs(yy - ped_top) < 0.0022) & (xx >= ped_x0) & (xx <= ped_x1)
    cap_gold = (np.abs(yy - 0.788) < 0.0014) & (xx >= ped_x0 + 0.012) & (xx <= ped_x1 - 0.012)
    shaft_l_edge = (np.abs(xx - (ped_x0 + 0.016)) < 0.0011) & (yy >= 0.792)
    shaft_r_edge = (np.abs(xx - (ped_x1 - 0.016)) < 0.0011) & (yy >= 0.792)
    center_vein = (np.abs(xx - ped_cx) < 0.0010) & (yy >= 0.818) & (yy <= 0.96)
    edge_glow = np.exp(-((yy - ped_top) / 0.012) ** 2) * ((xx >= ped_x0) & (xx <= ped_x1)).astype(np.float32)

    arr_t = arr_t + edge_glow * np.array([0.14, 0.17, 0.24], dtype=np.float32)
    arr_t = np.where(cap_gold, gold * 0.65 + arr_t * 0.35, arr_t)
    arr_t = np.where(shaft_l_edge, chalk * 0.48 + arr_t * 0.52, arr_t)
    arr_t = np.where(shaft_r_edge, chalk * 0.25 + arr_t * 0.75, arr_t)
    arr_t = np.where(center_vein, gold * 0.50 + arr_t * 0.50, arr_t)
    arr_t = np.where(top_edge, chalk, arr_t)

    title_im = Image.fromarray((np.clip(arr_t, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")
    title_im.save(os.path.join(BG_DIR, "bg_title_monument.png"))
    print("  [BG-TITLE] bg_title_monument.png sculpted with visible beveled obsidian pedestal")
    return {"origin": orig_im, "algebra": alg_im, "title": title_im}


def polish_refined_arches():
    print("[2/3] Harmonizing V1.2b refined arches & Alg01 monolith on 1C LUT...")
    for fn in ["arch_transition_left.png", "arch_transition_right.png", "monolith_wall_alg01.png"]:
        p = os.path.join(ARCH_DIR, fn)
        im = Image.open(p).convert("RGBA")
        arr = np.array(im, dtype=np.float32) / 255.0
        a = np.where(arr[..., 3] < 0.03, 0.0, arr[..., 3])
        rgb = apply_projet_x_lut_rgb(arr[..., :3], domain="algebra")
        out = np.concatenate([rgb, a[..., None]], axis=-1)
        Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0).astype(np.uint8), "RGBA").save(p)
        print(f"  [ARCH] {fn}")

    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    return arch_imgs


def rebuild_audit_sheet(arch_imgs: dict, bgs: dict):
    print("[3/3] Updating tools/audit_sheet_v1_2.png & .jpg (100% Piste B 2D Kit 12 etats + Arches + Fonds 1B)...")
    W, H = 1920, 1280
    sheet = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text(
        (28, 16),
        "PROJET X V1.2c - AUDIT SHEET (100% PISTE B 2D 12 ETATS SANS OUTLINE ARTIFICIEL | TOUCHE A PARTICULES/RUBANS | ARCHES SOBRES | BG ALGEBRE RELEVE)",
        fill=(230, 198, 122, 255),
    )

    # Row 1 & Row 2: Aperçu complet des 12 états Piste B 2D (cellules 142x142)
    kit_specs = [
        ("idle", "hero_idle_strip.png", 0),
        ("idle_2", "hero_idle_strip.png", 2),
        ("run_0", "hero_run_strip.png", 0),
        ("run_3", "hero_run_strip.png", 3),
        ("jump_0", "hero_jump_rise_strip.png", 0),
        ("jump_1", "hero_jump_rise_strip.png", 1),
        ("fall_0", "hero_fall_strip.png", 0),
        ("fall_1", "hero_fall_strip.png", 1),
        ("dash", "hero_dash_strip.png", 0),
        ("wall_slide", "hero_wall_slide_strip.png", 0),
        ("parry", "hero_parry_strip.png", 0),
        ("hurt", "hero_hurt_strip.png", 0),
        ("atk1_0", "hero_attack1_strip.png", 0),
        ("atk1_1", "hero_attack1_strip.png", 1),
        ("atk2_0", "hero_attack2_strip.png", 0),
        ("atk2_1", "hero_attack2_strip.png", 1),
        ("atk3_0", "hero_attack3_strip.png", 0),
        ("atk3_1", "hero_attack3_strip.png", 1),
        ("pogo_0", "hero_pogo_strip.png", 0),
        ("pogo_1", "hero_pogo_strip.png", 1),
    ]
    loaded_strips = {}
    cell = 166
    for idx, (lbl, fname, fi) in enumerate(kit_specs):
        if fname not in loaded_strips:
            loaded_strips[fname] = Image.open(os.path.join(OUT_HERO, fname)).convert("RGBA")
        fr = loaded_strips[fname].crop((fi * 256, 0, (fi + 1) * 256, 256))
        r = idx // 10
        c = idx % 10
        cx = 28 + c * (cell + 20)
        cy = 50 + r * (cell + 34)
        draw.rectangle([cx, cy, cx + cell, cy + cell], outline=(40, 48, 66, 255), width=1)
        gy = cy + int(round(224 * cell / 256.0))
        draw.line([(cx + 26, gy), (cx + cell - 26, gy)], fill=(230, 198, 122, 130), width=1)
        sheet.alpha_composite(fr.resize((cell, cell), Image.Resampling.LANCZOS), (cx, cy))
        draw.text((cx + 4, cy + cell + 4), f"2B-2D | {lbl}", fill=(242, 245, 250, 255))

    # Row 3: Refined 2.5D Architecture Kit
    ax, ay = 28, 488
    draw.text((ax, ay - 20), "REFINED 2.5D ARCHITECTURE KIT (V1.2c SOBER GOTHIC ARCHES & MONOLITH)", fill=(230, 198, 122, 255))
    for name, im in arch_imgs.items():
        thumb = im.copy()
        thumb.thumbnail((170, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (ax, ay))
        draw.text((ax, ay + 236), name.replace(".png", ""), fill=(210, 220, 235, 255))
        ax += 190

    # Row 4: Master 1B Backdrops
    bx, by = 28, 790
    draw.text((bx, by - 20), "MASTER 1B BACKDROPS (ORIGIN | LIFTED ALGEBRA | TITLE WITH BEVELED OBSIDIAN PLINTH)", fill=(230, 198, 122, 255))
    for k in ["origin", "algebra", "title"]:
        t = bgs[k].copy().convert("RGBA")
        t.thumbnail((580, 320), Image.Resampling.LANCZOS)
        sheet.alpha_composite(t, (bx, by))
        draw.rectangle([bx, by, bx + t.width, by + t.height], outline=(230, 198, 122, 140), width=1)
        draw.text((bx + 8, by + 6), f"bg_{k} (V1.2c)", fill=(242, 245, 250, 255))
        bx += 616

    sheet.save(AUDIT_OUT_PNG)
    sheet.convert("RGB").save(AUDIT_OUT_JPG, quality=94)
    print(f"=== AUDIT SHEETS SAVED: {AUDIT_OUT_PNG} & {AUDIT_OUT_JPG} ===")


def load_existing_arches_and_bgs():
    bgs = {
        "origin": Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB"),
        "algebra": Image.open(os.path.join(BG_DIR, "bg_algebra_far.png")).convert("RGB"),
        "title": Image.open(os.path.join(BG_DIR, "bg_title_monument.png")).convert("RGB"),
    }
    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    return arch_imgs, bgs


if __name__ == "__main__":
    import sys
    if "--audit-only" in sys.argv:
        arches, bgs = load_existing_arches_and_bgs()
        rebuild_audit_sheet(arches, bgs)
    else:
        bgs = update_algebra_and_title_backdrops()
        arches = polish_refined_arches()
        rebuild_audit_sheet(arches, bgs)
