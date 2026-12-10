#!/usr/bin/env python3
"""
Générateur d'assets 2D HD dédié à Labo_Slice01 (branche labo-validation).
- Copie la référence Gemini_Generated_Image_f50zi5f50zi5f50z.jpeg -> labo/assets/ref_hero_blueprint.jpg
- Extrait les 3 poses signature Blueprint (parry, aim, dash) recalées à l'échelle 256x256 (pieds 128, 224)
- Convertit les 10 strips animés Piste B en rendu Blueprint Blanc Lumineux cohérent avec la référence
- Génère les textures atmosphériques du Vide Noir, dalles d'obsidienne, pièce blanche '-' et Cercle-Faucheur.
"""

import os
import math
import shutil
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "/home/aurel/GAME/godot-projet-x"
REF_SRC = "/home/aurel/Téléchargements/Gemini_Generated_Image_f50zi5f50zi5f50z.jpeg"
P_B_DIR = os.path.join(ROOT, "assets", "sprites", "hero_sheet")
OUT_DIR = os.path.join(ROOT, "labo", "assets")
HERO_OUT = os.path.join(OUT_DIR, "hero_blueprint")

os.makedirs(HERO_OUT, exist_ok=True)
shutil.copy2(REF_SRC, os.path.join(OUT_DIR, "ref_hero_blueprint.jpg"))


# -----------------------------------------------------------------------------
# 1. EXTRACTION DES 3 POSES SIGNATURE DE LA RÉFÉRENCE BLUEPRINT
# -----------------------------------------------------------------------------
def extract_blueprint_pose(ref_rgb: np.ndarray, x0: int, x1: int, out_path: str, target_foot_y: int = 224, target_h: float = 194.0) -> Image.Image:
    sub = ref_rgb[:, x0:x1, :].astype(np.float32)
    # Estime la couleur de fond locale (#0C0F17)
    bg = np.median(ref_rgb[:30, :30, :].astype(np.float32), axis=(0, 1))
    delta = sub - bg[None, None, :]
    dist = np.sqrt((delta ** 2).sum(axis=2))

    # Alpha basé sur la distance au fond sombre -> conserve parfaitement traits blancs, cyan & or
    alpha = np.clip((dist - 10.0) / 30.0, 0.0, 1.0)
    alpha[dist < 11.5] = 0.0

    ys, xs = np.where(alpha > 0.25)
    if len(ys) == 0:
        raise RuntimeError(f"Empty pose crop {x0}..{x1}")

    # Utilise des percentiles serrés pour ignorer les flèches/arcs hors silhouette et aligner la hauteur réelle du corps
    y_min = int(np.percentile(ys, 3.0))
    y_max = int(np.percentile(ys, 98.5))
    x_min = int(xs.min())
    x_max = int(xs.max())

    px0 = max(0, x_min - 8)
    px1 = min(sub.shape[1], x_max + 8)
    py0 = max(0, int(ys.min()) - 8)
    py1 = min(sub.shape[0], int(ys.max()) + 8)

    rgba = np.zeros((sub.shape[0], sub.shape[1], 4), dtype=np.uint8)
    boosted = np.clip((sub - bg[None, None, :]) * 1.42 + 10.0, 0, 255)
    rgba[:, :, :3] = boosted.astype(np.uint8)
    rgba[:, :, 3] = np.clip(np.power(alpha, 0.78) * 255.0, 0, 255).astype(np.uint8)

    crop = Image.fromarray(rgba[py0:py1, px0:px1], mode="RGBA")
    body_h = max(120.0, float(y_max - y_min))
    scale = target_h / body_h
    # Plafonne pour que même avec grands arcs / flèches ça tienne confortablement en 256x256
    max_dim_scale = min(236.0 / crop.width, 232.0 / crop.height)
    scale = min(scale, max_dim_scale)

    nw = max(16, int(round(crop.width * scale)))
    nh = max(16, int(round(crop.height * scale)))
    resized = crop.resize((nw, nh), Image.Resampling.LANCZOS)

    canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    # Caler le bas des pieds (y_max relatif) sur target_foot_y (224), centré sur le corps
    rel_foot_y = int(round((y_max - py0) * scale))
    paste_y = target_foot_y - rel_foot_y
    paste_y = max(4, min(252 - nh, paste_y))
    body_cx = np.median(xs) - px0
    paste_x = int(round(128.0 - body_cx * scale))
    paste_x = max(4, min(252 - nw, paste_x))

    canvas.paste(resized, (paste_x, paste_y), resized)
    canvas.save(out_path)
    return canvas


ref_rgb = np.array(Image.open(REF_SRC).convert("RGB"))
print("=== Building Blueprint Hero Assets ===")
bp_parry = extract_blueprint_pose(ref_rgb, 40, 760, os.path.join(HERO_OUT, "hero_bp_parry.png"), target_h=186.0)
bp_dash = extract_blueprint_pose(ref_rgb, 795, 1380, os.path.join(HERO_OUT, "hero_bp_dash.png"), target_h=188.0)
bp_aim = extract_blueprint_pose(ref_rgb, 1385, 2135, os.path.join(HERO_OUT, "hero_bp_aim.png"), target_h=192.0)


# -----------------------------------------------------------------------------
# 2. CONVERSION BLUEPRINT HD DES STRIPS PISTE B (26 FRAMES ANIMÉES)
# -----------------------------------------------------------------------------
def convert_frame_to_blueprint(frame_img: Image.Image) -> Image.Image:
    arr = np.array(frame_img.convert("RGBA")).astype(np.float32)
    a = arr[:, :, 3] / 255.0
    if a.max() < 0.05:
        return frame_img

    rgb = arr[:, :, :3]
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Distance du bord par érosion Pillow sur le masque alpha
    mask_u8 = (a > 0.30).astype(np.uint8) * 255
    mask_img = Image.fromarray(mask_u8, mode="L")
    erode1 = np.array(mask_img.filter(ImageFilter.MinFilter(3))).astype(np.float32) / 255.0
    erode2 = np.array(mask_img.filter(ImageFilter.MinFilter(5))).astype(np.float32) / 255.0
    rim_outer = np.clip(a - erode1, 0.0, 1.0)
    rim_inner = np.clip(erode1 - erode2, 0.0, 1.0)

    # Gradients internes (lignes anatomiques + croissants blancs déjà présents dans Piste B)
    gx = np.abs(np.gradient(lum * a, axis=1))
    gy = np.abs(np.gradient(lum * a, axis=0))
    grad = np.hypot(gx, gy)
    anatomy_lines = np.clip((grad - 10.0) / 48.0, 0.0, 1.0) * erode1

    # Zones déjà lumineuses dans Piste B (tête losange, arêtes naturelles, grands croissants d'attaque)
    bright_orig = np.clip((lum - 85.0) / 115.0, 0.0, 1.0) * a

    # Base corporelle blueprint : ardoise profonde nuancée (transparente/sombre comme sur ref_hero_blueprint)
    base_col = np.zeros((256, 256, 3), dtype=np.float32)
    base_col[:, :, 0] = 16.0
    base_col[:, :, 1] = 24.0
    base_col[:, :, 2] = 40.0

    # Liseré interne bleu-glace (#90BFE8)
    cyan_col = np.array([152.0, 206.0, 246.0], dtype=np.float32)
    # Trait blanc craie pur (#F7FAFF)
    white_col = np.array([247.0, 250.0, 255.0], dtype=np.float32)
    # Accent or champagne (#E6C67A) au niveau de la tête losange et du cœur
    gold_col = np.array([230.0, 198.0, 122.0], dtype=np.float32)

    out_rgb = base_col.copy()
    # Ajoute traits anatomiques internes en cyan/blanc
    anat_w = np.clip(anatomy_lines * 0.85, 0.0, 1.0)[:, :, None]
    out_rgb = out_rgb * (1.0 - anat_w) + cyan_col[None, None, :] * anat_w

    # Ajoute liseré bleu-glace puis contour blanc extérieur net
    ri_w = np.clip(rim_inner * 0.72, 0.0, 1.0)[:, :, None]
    out_rgb = out_rgb * (1.0 - ri_w) + cyan_col[None, None, :] * ri_w

    ro_w = np.clip(rim_outer * 1.15, 0.0, 1.0)[:, :, None]
    out_rgb = out_rgb * (1.0 - ro_w) + white_col[None, None, :] * ro_w

    # Préserve & rehausse la tête losange et les grands croissants d'attaque en blanc éclatant
    br_w = np.clip(bright_orig * 1.12, 0.0, 1.0)[:, :, None]
    out_rgb = out_rgb * (1.0 - br_w) + white_col[None, None, :] * br_w

    # Alpha propre : corps solide à ~0.82 pour rester bien découpé même sur brume claire, traits à 1.0
    out_a = np.where(a > 0.08, np.maximum(a * 0.86, np.maximum(rim_outer, bright_orig)), 0.0)
    out_a = np.clip(out_a, 0.0, 1.0)

    # Léger accent or champagne très discret sur l'axe vertical central du torse (hauteur torse ~ 72..145)
    yy, xx = np.mgrid[0:256, 0:256]
    # Repère l'anneau intérieur de la tête losange via gradient dans la zone haute
    head_band = (yy >= 20) & (yy <= 80) & (erode1 > 0.3) & (anatomy_lines > 0.35) & (bright_orig < 0.7)
    out_rgb[head_band] = gold_col

    res = np.zeros((256, 256, 4), dtype=np.uint8)
    res[:, :, :3] = np.clip(out_rgb, 0, 255).astype(np.uint8)
    res[:, :, 3] = np.clip(out_a * 255.0, 0, 255).astype(np.uint8)
    return Image.fromarray(res, mode="RGBA")


strip_names = [
    ("idle", "hero_idle_strip.png"),
    ("run", "hero_run_strip.png"),
    ("jump_rise", "hero_jump_rise_strip.png"),
    ("fall", "hero_fall_strip.png"),
    ("wall_slide", "hero_wall_slide_strip.png"),
    ("hurt", "hero_hurt_strip.png"),
    ("attack1", "hero_attack1_strip.png"),
    ("attack2", "hero_attack2_strip.png"),
    ("attack3", "hero_attack3_strip.png"),
    ("pogo", "hero_pogo_strip.png"),
]

preview_samples = {}
for key, fname in strip_names:
    src = Image.open(os.path.join(P_B_DIR, fname)).convert("RGBA")
    n_frames = max(1, src.width // 256)
    out_strip = Image.new("RGBA", (n_frames * 256, 256), (0, 0, 0, 0))
    for i in range(n_frames):
        sub = src.crop((i * 256, 0, (i + 1) * 256, 256))
        conv = convert_frame_to_blueprint(sub)
        out_strip.paste(conv, (i * 256, 0))
        if i == 0 or (key == "run" and i == 3) or (key == "attack1" and i == 1):
            preview_samples[f"{key}_{i}"] = conv
    out_strip.save(os.path.join(HERO_OUT, f"hero_bp_{key}_strip.png"))
    print(f"  [HERO BP] hero_bp_{key}_strip.png ({n_frames}f)")

# Planche de contrôle /tmp/check_hero_blueprint.png sur fond sombre #07090F
sheet_items = [
    ("Idle 0", preview_samples["idle_0"]),
    ("Run 0", preview_samples["run_0"]),
    ("Run 3", preview_samples["run_3"]),
    ("Jump", preview_samples["jump_rise_0"]),
    ("Attack1", preview_samples["attack1_1"]),
    ("Parry (Ref)", bp_parry),
    ("Dash (Ref)", bp_dash),
    ("Aim Hold (Ref)", bp_aim),
]
chk = Image.new("RGBA", (len(sheet_items) * 256, 280), (7, 9, 15, 255))
cdraw = ImageDraw.Draw(chk)
for idx, (lbl, im) in enumerate(sheet_items):
    x = idx * 256
    cdraw.line([(x, 224), (x + 255, 224)], fill=(230, 198, 122, 120), width=1)
    chk.alpha_composite(im, (x, 0))
    cdraw.text((x + 12, 246), lbl, fill=(230, 198, 122, 230))
chk.convert("RGB").save("/tmp/check_hero_blueprint.png")


# -----------------------------------------------------------------------------
# 3. BRUMES ATMOSPHÉRIQUES TUILABLES, VIGNETTAGE & HALOS (ZÉRO COÛT GPU)
# -----------------------------------------------------------------------------
def make_tileable_mist(w: int, h: int, seed: int, tint: tuple, max_alpha: float, octaves: int = 3) -> Image.Image:
    rng = np.random.default_rng(seed)
    field = np.zeros((h, w), dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    u = xx / float(w)
    v = yy / float(h)
    # Harmoniques 2D périodiques en X -> tuilage horizontal 100 % sans couture !
    for o in range(octaves):
        freq_x = 1 + o
        amp = 0.55 ** o
        for _ in range(5):
            kx = int(rng.integers(1, 3 + o * 2))
            ky = float(rng.uniform(0.6, 2.5 + o))
            phx = float(rng.uniform(0, math.tau))
            phy = float(rng.uniform(0, math.tau))
            field += amp * np.sin(u * math.tau * kx + phx) * np.cos(v * math.pi * ky + phy)
    field = (field - field.min()) / max(1e-5, field.max() - field.min())
    field = np.power(field, 1.55)
    # Fondu vertical doux haut/bas
    vert_env = np.sin(np.clip(v, 0.0, 1.0) * math.pi) ** 0.75
    alpha = np.clip(field * vert_env * max_alpha, 0.0, 1.0)
    rgba = np.zeros((h, w, 4), dtype=np.uint8)
    rgba[:, :, 0] = tint[0]
    rgba[:, :, 1] = tint[1]
    rgba[:, :, 2] = tint[2]
    rgba[:, :, 3] = (alpha * 255.0).astype(np.uint8)
    return Image.fromarray(rgba, mode="RGBA")


make_tileable_mist(1024, 512, 11, (26, 40, 68), 0.42, octaves=3).save(os.path.join(OUT_DIR, "void_mist_far.png"))
make_tileable_mist(1024, 512, 47, (44, 64, 102), 0.24, octaves=4).save(os.path.join(OUT_DIR, "void_mist_near.png"))

# Vignettage cinématographique doux
vw, vh = 640, 360
vy, vx = np.mgrid[0:vh, 0:vw]
nx = (vx / float(vw) - 0.5) * 2.0
ny = (vy / float(vh) - 0.5) * 2.0
vr = np.sqrt((nx * 0.92) ** 2 + (ny * 1.05) ** 2)
va = np.clip((vr - 0.45) / 0.88, 0.0, 1.0) ** 1.7 * 0.62
v_arr = np.zeros((vh, vw, 4), dtype=np.uint8)
v_arr[:, :, :3] = (3, 4, 8)
v_arr[:, :, 3] = (va * 255.0).astype(np.uint8)
Image.fromarray(v_arr, mode="RGBA").save(os.path.join(OUT_DIR, "void_vignette.png"))

# Halo radial doux & bande d'onde lumineuse additive
hw = 128
hy, hx = np.mgrid[0:hw, 0:hw]
hr = np.hypot((hx + 0.5 - 64.0) / 64.0, (hy + 0.5 - 64.0) / 64.0)
ha = np.clip(1.0 - hr, 0.0, 1.0) ** 2.3
h_arr = np.full((hw, hw, 4), 255, dtype=np.uint8)
h_arr[:, :, 3] = (ha * 255.0).astype(np.uint8)
Image.fromarray(h_arr, mode="RGBA").save(os.path.join(OUT_DIR, "soft_halo.png"))

wy, wx = np.mgrid[0:64, 0:256]
wu = (wx / 255.0 - 0.5) * 2.0
wv = (wy / 63.0 - 0.5) * 2.0
wa = (np.clip(1.0 - np.abs(wu), 0.0, 1.0) ** 1.6) * (np.clip(1.0 - np.abs(wv), 0.0, 1.0) ** 2.1)
w_arr = np.zeros((64, 256, 4), dtype=np.uint8)
w_arr[:, :, :3] = (242, 232, 200)
w_arr[:, :, 3] = (wa * 255.0).astype(np.uint8)
Image.fromarray(w_arr, mode="RGBA").save(os.path.join(OUT_DIR, "wave_glow_band.png"))


# -----------------------------------------------------------------------------
# 4. DALLES D'OBSIDIENNE À MATIÈRE & VOLUME (SOL, PLATEFORMES, PILIER MURAL)
# -----------------------------------------------------------------------------
def make_obsidian_floor_tile() -> Image.Image:
    w, h = 512, 256
    # Arête lumineuse haut y=16 (les 16 px du haut accueillent le halo doux pré-rendu!)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    arr = np.zeros((h, w, 4), dtype=np.float32)
    rng = np.random.default_rng(7)
    noise = rng.normal(0.0, 1.0, (h, w)).astype(np.float32)
    # Lissage pierre minérale
    n_img = Image.fromarray(np.clip(128 + noise * 28, 0, 255).astype(np.uint8), mode="L").filter(ImageFilter.GaussianBlur(1.4))
    tex = (np.array(n_img).astype(np.float32) - 128.0) / 128.0

    yy, xx = np.mgrid[0:h, 0:w]
    # Halo pré-rendu au-dessus de l'arête y=0..16
    top_halo = np.where(yy < 16, np.exp(-((16.0 - yy) / 5.5) ** 2) * 0.24, 0.0)
    arr[yy < 16, 0] = 225.0
    arr[yy < 16, 1] = 236.0
    arr[yy < 16, 2] = 252.0
    arr[yy < 16, 3] = top_halo[yy < 16] * 255.0

    # Masse obsidienne y=16..255
    body = yy >= 16
    depth = np.clip((yy - 16.0) / 220.0, 0.0, 1.0)
    arr[body, 0] = np.clip((14.0 - depth[body] * 8.0) + tex[body] * 3.5, 4, 34)
    arr[body, 1] = np.clip((18.0 - depth[body] * 10.0) + tex[body] * 4.5, 5, 44)
    arr[body, 2] = np.clip((30.0 - depth[body] * 16.0) + tex[body] * 6.5, 8, 66)
    arr[body, 3] = 255.0

    # Reflet doux bleuté juste sous la surface (y=17..32)
    sub_glow = np.where((yy >= 17) & (yy <= 34), np.exp(-(yy - 16.0) / 6.5) * 26.0, 0.0)
    arr[:, :, 0] = np.clip(arr[:, :, 0] + sub_glow * 0.65, 0, 255)
    arr[:, :, 1] = np.clip(arr[:, :, 1] + sub_glow * 0.85, 0, 255)
    arr[:, :, 2] = np.clip(arr[:, :, 2] + sub_glow * 1.25, 0, 255)

    # Arête supérieure blanc craie vive (y=16..18)
    arr[16:18, :, :3] = (242.0, 246.0, 255.0)
    arr[18:20, :, :3] = (176.0, 198.0, 228.0)

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(img)
    # Joints géométriques discrets + graduations champagne
    for jx in [0, 256]:
        d.line([(jx, 21), (jx, 240)], fill=(4, 6, 12, 220), width=2)
        d.line([(jx + 2, 22), (jx + 2, 210)], fill=(120, 145, 190, 28), width=1)
    for gx in range(32, w, 64):
        tick_h = 18 if (gx % 128 == 0) else 10
        col = (230, 198, 122, 165 if (gx % 128 == 0) else 85)
        d.line([(gx, 22), (gx, 22 + tick_h)], fill=col, width=2 if (gx % 128 == 0) else 1)
    return img


def make_obsidian_slab_tile() -> Image.Image:
    w, h = 512, 96
    arr = np.zeros((h, w, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    # Halo haut y=0..14 et ombre/reflet bas y=54..80
    arr[yy < 14, :3] = (225.0, 236.0, 255.0)
    arr[yy < 14, 3] = np.exp(-((14.0 - yy[yy < 14]) / 4.5) ** 2) * 58.0

    # Corps dalle y=14..52 (épaisseur 38 px!)
    body = (yy >= 14) & (yy <= 52)
    grad_y = (yy - 14.0) / 38.0
    arr[body, 0] = 22.0 - grad_y[body] * 11.0
    arr[body, 1] = 28.0 - grad_y[body] * 14.0
    arr[body, 2] = 46.0 - grad_y[body] * 22.0
    arr[body, 3] = 250.0

    # Arête craie vive dessus (y=14..16) et filet champagne dessous (y=51..52)
    arr[14:16, :, :3] = (244.0, 248.0, 255.0)
    arr[14:16, :, 3] = 255.0
    arr[51:53, :, :3] = (176.0, 162.0, 120.0)
    arr[51:53, :, 3] = 175.0

    # Doux reflet sous la dalle
    bot_halo = (yy > 52) & (yy < 72)
    arr[bot_halo, :3] = (140.0, 175.0, 235.0)
    arr[bot_halo, 3] = np.exp(-((yy[bot_halo] - 52.0) / 6.0) ** 2) * 32.0

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(img)
    for gx in range(32, w, 64):
        d.line([(gx, 18), (gx, 28)], fill=(230, 198, 122, 130), width=1)
    d.line([(0, 32), (w, 32)], fill=(90, 115, 160, 42), width=1)
    return img


def make_obsidian_wall_tile() -> Image.Image:
    w, h = 128, 512
    arr = np.zeros((h, w, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:h, 0:w]
    # Halo gauche & droit dans marges 0..14 et 114..128
    in_body = (xx >= 14) & (xx <= 113)
    cx = (xx - 64.0) / 50.0
    arr[in_body, 0] = 18.0 - np.abs(cx[in_body]) * 6.0
    arr[in_body, 1] = 24.0 - np.abs(cx[in_body]) * 8.0
    arr[in_body, 2] = 40.0 - np.abs(cx[in_body]) * 12.0
    arr[in_body, 3] = 255.0
    arr[:, 14:16, :3] = (238.0, 244.0, 255.0)
    arr[:, 14:16, 3] = 255.0
    arr[:, 112:114, :3] = (238.0, 244.0, 255.0)
    arr[:, 112:114, 3] = 255.0

    lh = xx < 14
    arr[lh, :3] = (210.0, 228.0, 255.0)
    arr[lh, 3] = np.exp(-((14.0 - xx[lh]) / 4.5) ** 2) * 52.0
    rh = xx > 113
    arr[rh, :3] = (210.0, 228.0, 255.0)
    arr[rh, 3] = np.exp(-((xx[rh] - 113.0) / 4.5) ** 2) * 52.0

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(img)
    for gy in range(32, h, 64):
        d.line([(20, gy), (30, gy)], fill=(230, 198, 122, 130), width=1)
        d.line([(98, gy), (108, gy)], fill=(230, 198, 122, 130), width=1)
    return img


obsidian_floor = make_obsidian_floor_tile()
obsidian_slab = make_obsidian_slab_tile()
obsidian_wall = make_obsidian_wall_tile()
obsidian_floor.save(os.path.join(OUT_DIR, "obsidian_floor_tile.png"))
obsidian_slab.save(os.path.join(OUT_DIR, "obsidian_slab_tile.png"))
obsidian_wall.save(os.path.join(OUT_DIR, "obsidian_wall_tile.png"))


# -----------------------------------------------------------------------------
# 5. PIÈCE BLANCHE CALME '−' & MOB ACTIF 'CERCLE-FAUCHEUR' (HD RENDU 2D)
# -----------------------------------------------------------------------------
def make_piece_minus_white() -> Image.Image:
    sz = 128
    # Oversample 2x puis LANCZOS pour anti-aliasing parfait
    s2 = 256
    im = Image.new("RGBA", (s2, s2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = 128
    # Halo doux blanc-bleu
    yy, xx = np.mgrid[0:s2, 0:s2]
    rr = np.hypot(xx - c, yy - c) / 118.0
    halo = np.clip(1.0 - rr, 0.0, 1.0) ** 2.4 * 0.40
    h_arr = np.zeros((s2, s2, 4), dtype=np.uint8)
    h_arr[:, :, :3] = (225, 238, 255)
    h_arr[:, :, 3] = (halo * 255.0).astype(np.uint8)
    im = Image.alpha_composite(im, Image.fromarray(h_arr, mode="RGBA"))
    d = ImageDraw.Draw(im)

    # Losange / tablette sculptée en albâtre calme blanc ivoire (#F4F8FF) + biseau sombre net + barre '−' épaisse
    pts_outer = [(c, c - 76), (c + 56, c), (c, c + 76), (c - 56, c)]
    pts_mid = [(c, c - 64), (c + 46, c), (c, c + 64), (c - 46, c)]
    d.polygon(pts_outer, fill=(244, 248, 255, 255), outline=(185, 206, 232, 255))
    d.polygon(pts_mid, fill=(20, 28, 44, 245), outline=(230, 198, 122, 200))
    # Barre '−' blanc lumineux calme au cœur
    d.rounded_rectangle([c - 28, c - 7, c + 28, c + 7], radius=3, fill=(246, 250, 255, 255))
    return im.resize((sz, sz), Image.Resampling.LANCZOS)


def make_reaper_ring() -> Image.Image:
    sz = 256
    s2 = 512
    c = 256.0
    yy, xx = np.mgrid[0:s2, 0:s2]
    dx = xx + 0.5 - c
    dy = yy + 0.5 - c
    r = np.hypot(dx, dy)
    ang = np.arctan2(dy, dx)

    arr = np.zeros((s2, s2, 4), dtype=np.float32)
    # Anneau principal r = 136..178 en obsidienne sombre biseautée
    in_ring = (r >= 134.0) & (r <= 178.0)
    bevel = 1.0 - np.abs((r - 156.0) / 22.0)
    arr[in_ring, 0] = 24.0 + bevel[in_ring] * 22.0
    arr[in_ring, 1] = 16.0 + bevel[in_ring] * 14.0
    arr[in_ring, 2] = 22.0 + bevel[in_ring] * 18.0
    arr[in_ring, 3] = 255.0

    # Bords lumineux ambre/rouge agressifs (r=134..138 et r=174..178)
    edge_hi = ((r >= 134.0) & (r <= 139.0)) | ((r >= 173.0) & (r <= 178.0))
    arr[edge_hi, 0] = 255.0
    arr[edge_hi, 1] = 108.0
    arr[edge_hi, 2] = 56.0
    arr[edge_hi, 3] = 255.0

    # Incrustations d'arcs ambre doré sur 4 quadrants
    quad_mask = (r >= 148.0) & (r <= 164.0) & (np.abs(np.sin(ang * 2.0)) > 0.45)
    arr[quad_mask, 0] = 255.0
    arr[quad_mask, 1] = 164.0
    arr[quad_mask, 2] = 64.0
    arr[quad_mask, 3] = 240.0

    # Halo ambre extérieur discret autour de l'anneau
    ring_dist = np.abs(r - 156.0)
    glow = np.where((ring_dist > 22.0) & (ring_dist < 56.0), np.exp(-((ring_dist - 22.0) / 14.0) ** 2) * 0.34, 0.0)
    arr[:, :, 0] = np.where(arr[:, :, 3] < 20, 255.0, arr[:, :, 0])
    arr[:, :, 1] = np.where(arr[:, :, 3] < 20, 92.0, arr[:, :, 1])
    arr[:, :, 2] = np.where(arr[:, :, 3] < 20, 42.0, arr[:, :, 2])
    arr[:, :, 3] = np.maximum(arr[:, :, 3], glow * 255.0)

    im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")
    d = ImageDraw.Draw(im)
    # 8 dents / lames faucheuses asymétriques orientées dans le sens trigonométrique
    for k in range(8):
        a = k * (math.tau / 8.0)
        a_tip = a + 0.16
        p1 = (c + math.cos(a - 0.06) * 176.0, c + math.sin(a - 0.06) * 176.0)
        p2 = (c + math.cos(a + 0.07) * 176.0, c + math.sin(a + 0.07) * 176.0)
        tip = (c + math.cos(a_tip) * 214.0, c + math.sin(a_tip) * 214.0)
        d.polygon([p1, tip, p2], fill=(255, 118, 62, 245))
        # Arête intérieure sombre pour du volume métallique
        p_in = (c + math.cos(a + 0.04) * 184.0, c + math.sin(a + 0.04) * 184.0)
        d.line([tip, p_in], fill=(255, 224, 180, 220), width=3)

    return im.resize((sz, sz), Image.Resampling.LANCZOS)


def make_reaper_core() -> Image.Image:
    sz = 128
    s2 = 256
    c = 128
    im = Image.new("RGBA", (s2, s2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Noyau sombre octogonal + iris losange rouge-ambre menaçant
    pts = [(c + math.cos(i * math.tau / 8.0) * 62, c + math.sin(i * math.tau / 8.0) * 62) for i in range(8)]
    d.polygon(pts, fill=(14, 12, 20, 255), outline=(255, 104, 52, 235))
    iris = [(c, c - 40), (c + 26, c), (c, c + 40), (c - 26, c)]
    d.polygon(iris, fill=(255, 86, 44, 255), outline=(255, 220, 175, 255))
    pupil = [(c, c - 18), (c + 8, c), (c, c + 18), (c - 8, c)]
    d.polygon(pupil, fill=(10, 6, 12, 255))
    return im.resize((sz, sz), Image.Resampling.LANCZOS)


def make_reaper_orb() -> Image.Image:
    sz = 96
    yy, xx = np.mgrid[0:sz, 0:sz]
    r = np.hypot(xx + 0.5 - 48.0, yy + 0.5 - 48.0)
    arr = np.zeros((sz, sz, 4), dtype=np.float32)
    halo = np.exp(-(r / 20.0) ** 2)
    arr[:, :, 0] = 255.0
    arr[:, :, 1] = np.clip(110.0 + halo * 145.0, 0, 255)
    arr[:, :, 2] = np.clip(55.0 + halo * 195.0, 0, 255)
    arr[:, :, 3] = np.clip(halo * 255.0, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), mode="RGBA")


def make_reaper_lance() -> Image.Image:
    w, h = 128, 40
    im = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Halo ambre-blanc sous la lance
    for pad, alpha in [(8, 70), (4, 140)]:
        d.polygon([
            (18 - pad, 40),
            (138, 40 - 12 - pad),
            (242 + pad, 40),
            (138, 40 + 12 + pad),
        ], fill=(255, 118, 60, alpha))
    d.polygon([(22, 40), (140, 29), (242, 40), (140, 51)], fill=(255, 232, 210, 255))
    return im.resize((w, h), Image.Resampling.LANCZOS)


piece_w = make_piece_minus_white()
ring_im = make_reaper_ring()
core_im = make_reaper_core()
orb_im = make_reaper_orb()
lance_im = make_reaper_lance()

piece_w.save(os.path.join(OUT_DIR, "piece_minus_white.png"))
ring_im.save(os.path.join(OUT_DIR, "reaper_ring.png"))
core_im.save(os.path.join(OUT_DIR, "reaper_core.png"))
orb_im.save(os.path.join(OUT_DIR, "reaper_orb.png"))
lance_im.save(os.path.join(OUT_DIR, "reaper_lance.png"))

# Planche de contrôle des props / dalles / Cercle-Faucheur
pchk = Image.new("RGBA", (1100, 320), (8, 12, 20, 255))
pchk.alpha_composite(obsidian_floor.resize((380, 190)), (20, 115))
pchk.alpha_composite(obsidian_slab.resize((340, 64)), (30, 36))
pchk.alpha_composite(piece_w, (440, 100))
pchk.alpha_composite(ring_im, (620, 32))
pchk.alpha_composite(core_im, (684, 96))
pchk.alpha_composite(orb_im, (810, 112))
pchk.alpha_composite(lance_im, (920, 140))
pchk.convert("RGB").save("/tmp/check_slice01_props.png")

print("=== ALL SLICE 01 2D HD ASSETS GENERATED SUCCESSFULLY ===")
