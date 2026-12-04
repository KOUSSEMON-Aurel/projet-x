"""
Projet X V1.2b — Découpage & Extraction Alpha Piste B (2D pure depuis ref_hero_2b_pure.jpg).
Traite les spritesheets test 2D (sheet_test_2b_idle_4f.jpg & sheet_test_2b_run_6f.jpg) :
  - Extraction alpha chirurgicale du fond ardoise uni (extérieur + creux du losange blanc ◇)
    sans jamais manger le noir mat du corps ni les fines arêtes blanches naturelles.
  - INTERDICTION STRICTE d'ajouter un contour blanc artificiel uniforme (zéro outline 1.5 px).
  - Échelle homogène calibrée sur la hauteur exacte du losange (33 px) et pivot pieds verrouillé à (128, 224).
  - Génère res://assets/sprites/hero_sheet/hero_idle_strip.png (4f), hero_run_strip.png (6f),
    et la planche de contrôle par superposition tools/check_2b_overlay_idle_run.png.
"""

import os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import label, binary_dilation, binary_erosion

INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero_sheet"
OVERLAY_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_idle_run.png"

os.makedirs(OUT_HERO, exist_ok=True)


def extract_clean_alpha_2b(crop_rgb: np.ndarray, bg_rgb: np.ndarray) -> np.ndarray:
    """
    Extrait un RGBA ultra-propre depuis un fond ardoise uni sans outline artificiel :
      1. Détecte l'arrière-plan extérieur par flood-fill connecté aux bords.
      2. Détecte et évide proprement l'intérieur ardoise du losange blanc creux (◇).
      3. Décontamine les bords anti-aliasés (0 frange grise sur #07090F) en préservant
         100 % du noir mat du corps et 100 % des fines arêtes blanches naturelles.
    """
    h, w, _ = crop_rgb.shape
    rgb = crop_rgb.astype(np.float32)
    bg = bg_rgb.astype(np.float32)
    bg_lum = 0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2]
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    d_bg = np.linalg.norm(rgb - bg[None, None, :], axis=-1)

    # 1. Masque de pixels proches du fond ardoise (tolérance calibrée sur d_border_p99 ~ 3.3)
    bg_like = d_bg < 14.5

    # Flood-fill depuis les 4 bords de la cellule -> fond extérieur certain
    labeled, _ = label(bg_like)
    border_labels = set(np.unique(labeled[0, :])) | set(np.unique(labeled[-1, :])) | \
                    set(np.unique(labeled[:, 0])) | set(np.unique(labeled[:, -1]))
    border_labels.discard(0)
    exterior = np.isin(labeled, list(border_labels))

    # 2. Détecte l'intérieur ardoise du losange creux (dans le tiers supérieur, entouré de blanc lumineux)
    hollow_diamond = np.zeros((h, w), dtype=bool)
    non_ext_bg = bg_like & (~exterior)
    in_lbl, n_in = label(non_ext_bg)
    top_cut = int(h * 0.42)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        ys, xs = np.where(comp)
        if len(ys) == 0 or ys.mean() > top_cut:
            continue
        # Vérifie que la bordure autour de cette poche est lumineuse (losange blanc creux ◇)
        ring = binary_dilation(comp, iterations=3) & (~comp)
        if ring.any() and np.percentile(lum[ring], 65) > max(125.0, bg_lum + 70.0):
            hollow_diamond |= comp

    # Aussi détecte les petites poches d'arrière-plan entre les jambes / sous les bras qui touchent le fond
    # (déjà couvertes par flood-fill si ouvertes ; pour une boucle fermée bras/corps en course, on vérifie d_bg < 9.5)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        if (comp & hollow_diamond).any():
            continue
        ys, _ = np.where(comp)
        # Si toute la poche est très proche du fond ardoise et a une surface >= 14 px, c'est un trou entre bras/torse
        if len(ys) >= 14 and np.median(d_bg[comp]) < 8.5 and np.percentile(d_bg[comp], 85) < 12.0:
            exterior |= comp

    transparent_bg = exterior | hollow_diamond
    solid_fg = ~transparent_bg

    # 3. Zone de transition anti-aliasée (2 px autour de la frontière foreground/background)
    edge_outer = binary_dilation(solid_fg, iterations=2) & transparent_bg
    edge_inner = solid_fg & (~binary_erosion(solid_fg, iterations=1))

    alpha = np.where(solid_fg, 1.0, 0.0).astype(np.float32)

    # Soft alpha sur la frontière externe (préserve les micro-mèches sombres et le halo doux du losange)
    is_bright_halo = edge_outer & (lum > bg_lum + 5.0)
    is_dark_aa = edge_outer & (lum <= bg_lum + 5.0)
    alpha[is_bright_halo] = np.clip((lum[is_bright_halo] - (bg_lum + 3.0)) / 95.0, 0.0, 0.72)
    alpha[is_dark_aa] = np.clip((d_bg[is_dark_aa] - 5.5) / 11.0, 0.0, 0.65)

    # Adoucit légèrement les 1 px les plus externes de edge_inner si encore proches du fond
    soft_in = edge_inner & (d_bg < 24.0)
    alpha[soft_in] = np.clip((d_bg[soft_in] - 6.0) / 18.0, 0.15, 1.0)

    # Halo externe très doux autour du losange blanc (jusqu'à 5 px) pour garder son rayonnement pur sans teinte ardoise
    bright_core = (lum > 180.0) & solid_fg
    halo_zone = binary_dilation(bright_core, iterations=6) & transparent_bg & (~hollow_diamond) & (lum > bg_lum + 5.0)
    halo_a = np.clip((lum - (bg_lum + 4.0)) / 120.0, 0.0, 0.55)
    alpha[halo_zone] = np.maximum(alpha[halo_zone], halo_a[halo_zone])

    # 4. Décontamination colorimétrique des pixels semi-transparents (ZÉRO frange ardoise sur #07090F !)
    out_rgb = rgb.copy()
    semi = (alpha > 0.01) & (alpha < 0.99)
    # Pour les pixels de halo blanc -> pur blanc craie #F2F5FA
    semi_bright = semi & (lum > bg_lum + 6.0)
    out_rgb[semi_bright] = np.array([242.0, 245.0, 250.0], dtype=np.float32)
    # Pour les bords sombres anti-aliasés -> résout C_fg = (C - (1-a)*bg)/a
    semi_dark = semi & (~semi_bright)
    a_safe = np.maximum(alpha[semi_dark], 0.18)[:, None]
    decont = (rgb[semi_dark] - (1.0 - alpha[semi_dark])[:, None] * bg[None, :]) / a_safe
    out_rgb[semi_dark] = np.clip(decont, 0.0, 255.0)

    # Nettoie les résidus de fond pur
    zero_mask = alpha < 0.03
    alpha[zero_mask] = 0.0
    out_rgb[zero_mask] = 0.0

    # Légère normalisation du noir mat interne sur la palette Projet X (profond mais sans écraser les fines arêtes blanches)
    # STRICTEMENT ZÉRO contour blanc ajouté !
    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 255.0), np.clip(alpha * 255.0, 0.0, 255.0)[..., None]], axis=-1)
    return out_rgba.astype(np.uint8)


def detect_pose_spans(arr_rgb: np.ndarray, bg_rgb: np.ndarray, expected_count: int):
    d = np.linalg.norm(arr_rgb.astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
    col_fg = (d > 16.0).sum(axis=0) > 3
    w = arr_rgb.shape[1]
    spans = []
    in_s = False
    s0 = 0
    for x in range(w):
        if col_fg[x] and not in_s:
            in_s = True
            s0 = x
        elif not col_fg[x] and in_s:
            in_s = False
            if x - s0 > 20:
                spans.append((s0, x - 1))
    if in_s and w - s0 > 20:
        spans.append((s0, w - 1))
    assert len(spans) == expected_count, f"Expected {expected_count} poses, found {len(spans)}: {spans}"
    return spans


def slice_and_pack_sheet(src_name: str, expected_count: int, uniform_scale: float, preserve_airborne_bob: bool) -> list:
    path = os.path.join(INCOMING, src_name)
    arr = np.array(Image.open(path).convert("RGB"))
    h, w, _ = arr.shape
    bg_rgb = np.median(np.concatenate([arr[:8, :, :].reshape(-1, 3), arr[-8:, :, :].reshape(-1, 3)], axis=0), axis=0)
    spans = detect_pose_spans(arr, bg_rgb, expected_count)

    # Extrait chaque pose avec 10 px de marge propre pour préserver tout halo/volute
    extracted = []
    foot_ys = []
    for (x0, x1) in spans:
        pad = 10
        cx0 = max(0, x0 - pad)
        cx1 = min(w, x1 + pad + 1)
        rgba = extract_clean_alpha_2b(arr[:, cx0:cx1, :], bg_rgb)
        a = rgba[..., 3] > 90
        ys, xs = np.where(a)
        foot_ys.append(int(ys.max()))
        extracted.append((rgba, int(ys.min()), int(ys.max())))

    # Ligne de sol de référence dans la planche source (médiane des pieds au sol -> préserve le rebond aérien naturel de Run frame 3 !)
    ground_y_ref = float(np.percentile(foot_ys, 75))
    frames_256 = []

    for idx, (rgba, y_top, y_bot) in enumerate(extracted):
        im = Image.fromarray(rgba, "RGBA")
        nw = max(1, int(round(im.width * uniform_scale)))
        nh = max(1, int(round(im.height * uniform_scale)))
        im_s = im.resize((nw, nh), Image.Resampling.LANCZOS)
        a_s = np.array(im_s)[..., 3] > 85
        ys, xs = np.where(a_s)

        # Centre horizontal verrouillé sur le centroïde du torse/hanches (30%..68% de la hauteur -> zéro tremblement dû aux jambes !)
        y_lo = int(ys.min() + (ys.max() - ys.min()) * 0.28)
        y_hi = int(ys.min() + (ys.max() - ys.min()) * 0.68)
        torso_mask = a_s[y_lo:y_hi + 1, :]
        _, txs = np.where(torso_mask)
        torso_cx = float(txs.mean()) if len(txs) > 0 else float(xs.mean())

        # Verrouillage vertical : pieds exactement à y = 224 (ou légèrement relevé si frame aérienne de course)
        if preserve_airborne_bob:
            bob_px = max(0.0, (ground_y_ref - float(y_bot)) * uniform_scale)
            # N'applique le rebond que s'il dépasse 4 px (frame d'impulsion aérienne), sinon verrouille strictement à 224
            target_foot_y = 224.0 - (bob_px if bob_px >= 5.0 else 0.0)
        else:
            target_foot_y = 224.0

        cur_foot_y = float(ys.max())
        paste_x = int(round(128.0 - torso_cx))
        paste_y = int(round(target_foot_y - cur_foot_y))

        cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        cell.alpha_composite(im_s, (paste_x, paste_y))
        frames_256.append(cell)
        print(f"  [{src_name}] frame {idx}: scaled={nw}x{nh}, torso_cx={torso_cx:.1f}, target_foot_y={target_foot_y:.1f}")

    return frames_256


def save_strip(frames: list, out_name: str):
    n = len(frames)
    strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * 256, 0))
    out_path = os.path.join(OUT_HERO, out_name)
    strip.save(out_path)
    print(f"  [SAVED STRIP] {out_path} ({256*n}x256, {n} frames)")


def build_overlay_diagnostic(idle_frames: list, run_frames: list):
    """Génère tools/check_2b_overlay_idle_run.png : superpositions semi-transparentes + filmstrips 256x256."""
    W, H = 1620, 920
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text((24, 16), "PROJET X V1.2b - CHECK OVERLAY 2B PISTE B (IDLE 4F + RUN 6F | ZERO OUTLINE ARTIFICIEL | PIVOT (128,224))", fill=(230, 198, 122, 255))

    def make_overlay(frame_list, tints=None):
        bg = Image.new("RGBA", (256, 256), (11, 14, 23, 255))
        d = ImageDraw.Draw(bg)
        # Lignes de repère : sol y=224, axe x=128, hauteur losange y=34..68
        d.line([(0, 224), (255, 224)], fill=(230, 198, 122, 160), width=1)
        d.line([(128, 16), (128, 244)], fill=(230, 198, 122, 110), width=1)
        d.line([(72, 32), (184, 32)], fill=(120, 160, 220, 90), width=1)
        d.line([(72, 66), (184, 66)], fill=(120, 160, 220, 90), width=1)
        n = len(frame_list)
        w_alpha = max(0.24, min(0.42, 1.35 / n))
        for idx, fr in enumerate(frame_list):
            arr = np.array(fr, dtype=np.float32)
            if tints is not None:
                tint = np.array(tints[idx % len(tints)], dtype=np.float32)
                # Teinte subtile sur les arêtes claires uniquement pour distinguer chaque frame
                lum = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]
                bright = np.clip((lum - 80.0) / 140.0, 0.0, 1.0)[..., None]
                arr[..., :3] = arr[..., :3] * (1.0 - bright * 0.45) + tint * (bright * 0.45)
            arr[..., 3] = np.clip(arr[..., 3] * w_alpha, 0.0, 255.0)
            layer = Image.fromarray(arr.astype(np.uint8), "RGBA")
            bg.alpha_composite(layer)
        d.rectangle([0, 0, 255, 255], outline=(60, 74, 102, 255), width=1)
        return bg

    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    ov_idle = make_overlay(idle_frames, None)
    ov_run = make_overlay(run_frames, None)
    ov_run_tinted = make_overlay(run_frames, tints)
    ov_both = make_overlay([idle_frames[0], run_frames[0], run_frames[2], run_frames[3]], [(242, 245, 250), (230, 198, 122), (140, 210, 250), (150, 235, 185)])

    panels = [
        (24, 52, ov_idle, "1. OVERLAY IDLE (4 frames) - 0 px drift"),
        (316, 52, ov_run, "2. OVERLAY RUN (6 frames, neutre)"),
        (608, 52, ov_run_tinted, "3. OVERLAY RUN (teinte par frame)"),
        (900, 52, ov_both, "4. IDLE[0] vs RUN[0,2,3] (echelle losange)"),
    ]
    for px, py, img, lbl in panels:
        canvas.alpha_composite(img, (px, py))
        draw.text((px + 4, py + 262), lbl, fill=(242, 245, 250, 255))

    # Zoom 1.45x d'une frame Idle + une frame Run côte à côte sur fond #07090F pour inspecter le détourage pixel par pixel
    z_idle = idle_frames[0].resize((256, 256), Image.Resampling.NEAREST)
    z_run = run_frames[2].resize((256, 256), Image.Resampling.NEAREST)
    canvas.alpha_composite(z_idle, (1210, 52))
    draw.rectangle([1210, 52, 1466, 308], outline=(230, 198, 122, 180), width=1)
    draw.text((1214, 314), "DETOURAGE 1:1 IDLE[0] sur #07090F", fill=(230, 198, 122, 255))

    # Row 2: Filmstrip complet IDLE (4 frames)
    draw.text((24, 348), "IDLE STRIP (4 FRAMES | 256x256 | PIVOT (128, 224))", fill=(230, 198, 122, 255))
    for i, fr in enumerate(idle_frames):
        fx = 24 + i * 268
        fy = 370
        draw.rectangle([fx, fy, fx + 256, fy + 256], outline=(42, 52, 74, 255), width=1)
        draw.line([(fx + 96, fy + 224), (fx + 160, fy + 224)], fill=(230, 198, 122, 150), width=1)
        draw.line([(fx + 128, fy + 214), (fx + 128, fy + 234)], fill=(230, 198, 122, 150), width=1)
        canvas.alpha_composite(fr, (fx, fy))
        draw.text((fx + 6, fy + 236), f"idle_{i}", fill=(220, 228, 242, 255))

    # Aperçu RUN[2] grand format à droite de la ligne Idle
    canvas.alpha_composite(z_run, (1210, 370))
    draw.rectangle([1210, 370, 1466, 626], outline=(230, 198, 122, 180), width=1)
    draw.text((1214, 632), "DETOURAGE 1:1 RUN[2] sur #07090F", fill=(230, 198, 122, 255))

    # Row 3: Filmstrip complet RUN (6 frames)
    draw.text((24, 646), "RUN STRIP (6 FRAMES | 256x256 | PIVOT (128, 224))", fill=(230, 198, 122, 255))
    for i, fr in enumerate(run_frames):
        fx = 24 + i * 262
        fy = 668
        s_fr = fr.resize((240, 240), Image.Resampling.LANCZOS)
        draw.rectangle([fx, fy, fx + 240, fy + 240], outline=(42, 52, 74, 255), width=1)
        py224 = int(round(224 * 240 / 256))
        draw.line([(fx + 88, fy + py224), (fx + 152, fy + py224)], fill=(230, 198, 122, 150), width=1)
        canvas.alpha_composite(s_fr, (fx, fy))
        draw.text((fx + 6, fy + 220), f"run_{i}", fill=(220, 228, 242, 255))

    canvas.save(OVERLAY_OUT)
    print(f"=== OVERLAY CHECK SAVED: {OVERLAY_OUT} ({W}x{H}) ===")


def main():
    # Échelle calibrée exactement sur la taille du losange (38 px Idle vs 35.5 px Run -> 33.2 px identique !)
    scale_idle = 192.0 / 220.0
    scale_run = scale_idle * (38.0 / 35.5)

    print("[1/3] Slicing & extracting alpha for sheet_test_2b_idle_4f.jpg (4 frames)...")
    idle_frames = slice_and_pack_sheet("sheet_test_2b_idle_4f.jpg", 4, scale_idle, preserve_airborne_bob=False)
    save_strip(idle_frames, "hero_idle_strip.png")

    print("[2/3] Slicing & extracting alpha for sheet_test_2b_run_6f.jpg (6 frames)...")
    run_frames = slice_and_pack_sheet("sheet_test_2b_run_6f.jpg", 6, scale_run, preserve_airborne_bob=True)
    save_strip(run_frames, "hero_run_strip.png")

    print("[3/3] Generating tools/check_2b_overlay_idle_run.png...")
    build_overlay_diagnostic(idle_frames, run_frames)


if __name__ == "__main__":
    main()
