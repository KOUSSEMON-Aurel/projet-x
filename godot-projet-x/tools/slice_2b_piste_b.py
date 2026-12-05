"""
Projet X V1.2c — Découpage & Extraction Alpha 100 % Piste B (2D pure depuis ref_hero_2b_pure.jpg).
Traite les 6 planches 2D maîtresses vers 12 strips purs (26 frames) dans res://assets/sprites/hero_sheet/ :
  - sheet_test_2b_idle_4f.jpg       -> hero_idle_strip.png (4f)
  - sheet_test_2b_run_6f.jpg        -> hero_run_strip.png (6f)
  - sheet_2b_air_4f.jpg             -> hero_jump_rise_strip.png (2f), hero_fall_strip.png (2f)
  - sheet_2b_agility_defense_4f.jpg -> hero_dash_strip.png (1f), hero_wall_slide_strip.png (1f),
                                       hero_parry_strip.png (1f), hero_hurt_strip.png (1f)
  - sheet_2b_attacks_combo_4f.jpg   -> hero_attack1_strip.png (2f), hero_attack2_strip.png (2f)
  - sheet_2b_attack3_pogo_4f.jpg    -> hero_attack3_strip.png (2f), hero_pogo_strip.png (2f)

Invariants stricts :
  - Extraction alpha chirurgicale du fond ardoise uni + évidement du losange blanc creux (◇),
    seuils morphologiques invariants à la résolution (254 px ou 512 px HD), top_cut relatif au corps.
  - INTERDICTION STRICTE d'ajouter un contour blanc artificiel uniforme (zéro outline 1.5 px).
  - Échelle homogène verrouillée sur la hauteur du losange de référence (~33.2 px) sur 100 % des états.
  - Centroïde du torse calculé UNIQUEMENT sur le corps noir (jamais biaisé par les croissants blancs !).
  - Poses au sol : pieds verrouillés à (128, 224) ; poses aériennes : centre torse aligné sur (128, 117).
  - Génère tools/check_2b_overlay_idle_run.png et tools/check_2b_overlay_full_kit.png.
"""

import os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import label, binary_dilation, binary_erosion

INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero_sheet"
OVERLAY_IDLE_RUN_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_idle_run.png"
OVERLAY_FULL_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_full_kit.png"

REF_DIAMOND_H = 33.2
REF_IDLE_TORSO_CX = 128.0
REF_IDLE_TORSO_CY = 117.0

os.makedirs(OUT_HERO, exist_ok=True)


def extract_clean_alpha_2b(crop_rgb: np.ndarray, bg_rgb: np.ndarray) -> np.ndarray:
    """
    Extrait un RGBA ultra-propre depuis un fond ardoise uni sans outline artificiel :
      1. Flood-fill connecté aux bords pour l'extérieur (seuils invariants à la résolution).
      2. Évidement du cœur ardoise du losange blanc creux (top_cut relatif au corps foreground).
      3. Décontamination des bords anti-aliasés (0 frange grise sur #07090F) en préservant
         100 % du noir mat et 100 % des fines arêtes / croissants blancs naturels.
    """
    h, w, _ = crop_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    hollow_ring_iter = max(2, int(round(3.0 * res_mult)))
    edge_outer_iter = max(2, int(round(2.0 * res_mult)))
    edge_inner_iter = max(1, int(round(1.0 * res_mult)))
    halo_iter = max(5, int(round(6.0 * res_mult)))
    min_pocket_area = int(round(14.0 * res_mult * res_mult))

    rgb = crop_rgb.astype(np.float32)
    bg = bg_rgb.astype(np.float32)
    bg_lum = 0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2]
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    d_bg = np.linalg.norm(rgb - bg[None, None, :], axis=-1)

    bg_like = d_bg < 14.5
    labeled, _ = label(bg_like)
    border_labels = (
        set(np.unique(labeled[0, :]))
        | set(np.unique(labeled[-1, :]))
        | set(np.unique(labeled[:, 0]))
        | set(np.unique(labeled[:, -1]))
    )
    border_labels.discard(0)
    exterior = np.isin(labeled, list(border_labels))

    fg_rough = ~exterior
    ys_rough = np.where(fg_rough)[0]
    if len(ys_rough) > 0:
        top_cut = float(ys_rough.min()) + float(ys_rough.max() - ys_rough.min()) * 0.55
    else:
        top_cut = float(h) * 0.50

    hollow_diamond = np.zeros((h, w), dtype=bool)
    non_ext_bg = bg_like & (~exterior)
    in_lbl, n_in = label(non_ext_bg)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        ys, _ = np.where(comp)
        if len(ys) == 0 or ys.mean() > top_cut:
            continue
        ring = binary_dilation(comp, iterations=hollow_ring_iter) & (~comp)
        if ring.any() and np.percentile(lum[ring], 65) > max(125.0, bg_lum + 70.0):
            hollow_diamond |= comp

    # Pochettes fermées entre bras/jambes/torse
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        if (comp & hollow_diamond).any():
            continue
        ys, _ = np.where(comp)
        if len(ys) >= min_pocket_area and np.median(d_bg[comp]) < 9.5 and np.percentile(d_bg[comp], 85) < 13.0:
            exterior |= comp

    transparent_bg = exterior | hollow_diamond
    solid_fg = ~transparent_bg

    edge_outer = binary_dilation(solid_fg, iterations=edge_outer_iter) & transparent_bg
    edge_inner = solid_fg & (~binary_erosion(solid_fg, iterations=edge_inner_iter))

    alpha = np.where(solid_fg, 1.0, 0.0).astype(np.float32)

    is_bright_halo = edge_outer & (lum > bg_lum + 5.0)
    is_dark_aa = edge_outer & (lum <= bg_lum + 5.0)
    alpha[is_bright_halo] = np.clip((lum[is_bright_halo] - (bg_lum + 3.0)) / 95.0, 0.0, 0.72)
    alpha[is_dark_aa] = np.clip((d_bg[is_dark_aa] - 5.5) / 11.0, 0.0, 0.65)

    soft_in = edge_inner & (d_bg < 24.0)
    alpha[soft_in] = np.clip((d_bg[soft_in] - 6.0) / 18.0, 0.15, 1.0)

    bright_core = (lum > 180.0) & solid_fg
    halo_zone = binary_dilation(bright_core, iterations=halo_iter) & transparent_bg & (~hollow_diamond) & (lum > bg_lum + 5.0)
    halo_a = np.clip((lum - (bg_lum + 4.0)) / 120.0, 0.0, 0.55)
    alpha[halo_zone] = np.maximum(alpha[halo_zone], halo_a[halo_zone])

    out_rgb = rgb.copy()
    semi = (alpha > 0.01) & (alpha < 0.99)
    semi_bright = semi & (lum > bg_lum + 6.0)
    out_rgb[semi_bright] = np.array([242.0, 245.0, 250.0], dtype=np.float32)
    semi_dark = semi & (~semi_bright)
    a_safe = np.maximum(alpha[semi_dark], 0.18)[:, None]
    decont = (rgb[semi_dark] - (1.0 - alpha[semi_dark])[:, None] * bg[None, :]) / a_safe
    out_rgb[semi_dark] = np.clip(decont, 0.0, 255.0)

    zero_mask = alpha < 0.03
    alpha[zero_mask] = 0.0
    out_rgb[zero_mask] = 0.0

    # Harmonisation colorimétrique discrète sur les ombres/arêtes (supprime toute dominante cyan-verte d'air_4f bg=[56,73,80])
    out_lum = 0.2126 * out_rgb[..., 0] + 0.7152 * out_rgb[..., 1] + 0.0722 * out_rgb[..., 2]
    neutral_g = out_rgb[..., 0] * 0.46 + out_rgb[..., 2] * 0.54
    teal_cast = (out_lum < 210.0) & (out_rgb[..., 1] > neutral_g + 1.5) & (alpha > 0.03)
    if teal_cast.any():
        out_rgb[teal_cast, 1] = neutral_g[teal_cast]
        # Garde une légère fraîcheur argentée sans excès vert/cyan
        out_rgb[teal_cast, 2] = np.clip(out_rgb[teal_cast, 2] * 0.96 + out_lum[teal_cast] * 0.04, 0.0, 255.0)

    # STRICTEMENT ZÉRO contour blanc ajouté !
    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 255.0), np.clip(alpha * 255.0, 0.0, 255.0)[..., None]], axis=-1)
    return out_rgba.astype(np.uint8)


def strip_detached_wall_line_on_left(rgba: np.ndarray) -> np.ndarray:
    """Retire un éventuel trait de mur parasite isolé tout à gauche de wall_slide sans toucher la main."""
    a = rgba[..., 3] > 28
    lbl, nl = label(a)
    if nl <= 1:
        return rgba
    # Garder la composante principale (le héros) et toute particule/halo qui n'est pas un fil vertical haut à x<=28
    areas = [int((lbl == i).sum()) for i in range(1, nl + 1)]
    main_id = int(np.argmax(areas)) + 1
    out = rgba.copy()
    for lid in range(1, nl + 1):
        if lid == main_id:
            continue
        ys, xs = np.where(lbl == lid)
        ch = int(ys.max() - ys.min() + 1)
        cw = int(xs.max() - xs.min() + 1)
        if xs.min() <= 26 and ch >= 35 and cw <= 14:
            out[lbl == lid] = 0
            print(f"    [wall_slide cleanup] removed detached vertical wall line bbox=({xs.min()}..{xs.max()}, {ys.min()}..{ys.max()})")
    return out


def detect_pose_spans(arr_rgb: np.ndarray, bg_rgb: np.ndarray, expected_count: int):
    h, w, _ = arr_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    min_px_per_col = max(3, int(round(3.0 * res_mult)))
    min_span_w = max(20, int(round(20.0 * res_mult)))
    d = np.linalg.norm(arr_rgb.astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
    col_fg = (d > 16.0).sum(axis=0) > min_px_per_col
    spans = []
    in_s = False
    s0 = 0
    for x in range(w):
        if col_fg[x] and not in_s:
            in_s = True
            s0 = x
        elif not col_fg[x] and in_s:
            in_s = False
            if x - s0 > min_span_w:
                spans.append((s0, x - 1))
    if in_s and w - s0 > min_span_w:
        spans.append((s0, w - 1))
    assert len(spans) == expected_count, f"Expected {expected_count} poses, found {len(spans)}: {spans}"
    return spans


def measure_diamond_heights(arr_rgb: np.ndarray, bg_rgb: np.ndarray, spans: list) -> list:
    h, _, _ = arr_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    lum = 0.2126 * arr_rgb[..., 0] + 0.7152 * arr_rgb[..., 1] + 0.0722 * arr_rgb[..., 2]
    heights = []
    for x0, x1 in spans:
        sub_lum = lum[:, x0:x1 + 1]
        sub_d = np.linalg.norm(arr_rgb[:, x0:x1 + 1].astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
        ys_fg = np.where(sub_d > 16.0)[0]
        fg_top = int(ys_fg.min()) if len(ys_fg) else 0
        fg_bot = int(ys_fg.max()) if len(ys_fg) else h - 1
        y_cap = fg_top + (fg_bot - fg_top) * 0.55

        bright = sub_lum > 180.0
        lbl, nl = label(bright)
        best = None
        for lid in range(1, nl + 1):
            ys, xs = np.where(lbl == lid)
            ch = int(ys.max() - ys.min() + 1)
            cw = int(xs.max() - xs.min() + 1)
            if ys.mean() > y_cap:
                continue
            # Exclure les grands arcs/croissants blancs d'attaque
            if (18 * res_mult <= ch <= 60 * res_mult) and (10 * res_mult <= cw <= 48 * res_mult):
                aspect = ch / max(1.0, float(cw))
                if 1.05 <= aspect <= 2.45:
                    if best is None or ys.min() < best[0]:
                        best = (int(ys.min()), ch, cw)
        if best is not None:
            heights.append(float(best[1]))
    return heights


def extract_and_pack_sheet(
    src_name: str,
    expected_count: int,
    anchor_modes: list,
    fixed_scale: float = None,
    scale_stat: str = "median",
    preserve_airborne_bob: bool = False,
    cleanup_wall_indices: set = None,
) -> list:
    """
    anchor_modes: liste par frame de "ground" (pieds à y=224) ou "air" (centre torse à (128, 117)).
    """
    path = os.path.join(INCOMING, src_name)
    arr = np.array(Image.open(path).convert("RGB"))
    h, w, _ = arr.shape
    res_mult = max(1.0, float(h) / 254.0)
    margin_rows = max(8, int(round(10 * res_mult)))
    bg_rgb = np.median(
        np.concatenate([arr[:margin_rows, :, :].reshape(-1, 3), arr[-margin_rows:, :, :].reshape(-1, 3)], axis=0),
        axis=0,
    )
    spans = detect_pose_spans(arr, bg_rgb, expected_count)

    if fixed_scale is not None:
        uniform_scale = fixed_scale
    else:
        dh_list = measure_diamond_heights(arr, bg_rgb, spans)
        assert len(dh_list) > 0, f"Could not detect diamond heights in {src_name}"
        ref_dh = float(np.percentile(dh_list, 75)) if scale_stat == "p75" else float(np.median(dh_list))
        uniform_scale = REF_DIAMOND_H / ref_dh
        print(f"  [{src_name}] diamonds_px={[round(v, 1) for v in dh_list]} -> {scale_stat}={ref_dh:.2f} -> scale={uniform_scale:.4f}")

    pad = int(round(10 * res_mult))
    extracted = []
    foot_ys = []
    for idx, (x0, x1) in enumerate(spans):
        cx0 = max(0, x0 - pad)
        cx1 = min(w, x1 + pad + 1)
        rgba = extract_clean_alpha_2b(arr[:, cx0:cx1, :], bg_rgb)
        if cleanup_wall_indices and idx in cleanup_wall_indices:
            rgba = strip_detached_wall_line_on_left(rgba)
        # Enregistre les coordonnées verticales AVANT rognage serré pour conserver le ground_y_ref relatif de la planche (bobbing Run[3])
        ys_orig, xs_orig = np.where(rgba[..., 3] > 20)
        ys_solid, _ = np.where(rgba[..., 3] > 90)
        foot_ys.append(int(ys_solid.max()))
        ay0, ay1 = max(0, int(ys_orig.min()) - 1), min(rgba.shape[0], int(ys_orig.max()) + 2)
        ax0, ax1 = max(0, int(xs_orig.min()) - 1), min(rgba.shape[1], int(xs_orig.max()) + 2)
        rgba_tight = rgba[ay0:ay1, ax0:ax1, :]
        extracted.append((rgba_tight, int(ys_solid.min()), int(ys_solid.max())))

    ground_y_ref = float(np.percentile(foot_ys, 75))
    frames_256 = []

    for idx, (rgba, y_top, y_bot) in enumerate(extracted):
        im = Image.fromarray(rgba, "RGBA")
        nw = max(1, int(round(im.width * uniform_scale)))
        nh = max(1, int(round(im.height * uniform_scale)))
        # Si une pose large + croissant blanc approche 256 px, borne proprement à 254 px tout en conservant le ratio
        if nw > 254 or nh > 254:
            clamp_r = min(254.0 / nw, 254.0 / nh)
            nw = max(1, int(round(nw * clamp_r)))
            nh = max(1, int(round(nh * clamp_r)))
        im_s = im.resize((nw, nh), Image.Resampling.LANCZOS)
        arr_s = np.array(im_s)
        a_s = arr_s[..., 3] > 85
        lum_s = 0.2126 * arr_s[..., 0] + 0.7152 * arr_s[..., 1] + 0.0722 * arr_s[..., 2]

        # CORPS NOIR UNIQUEMENT (exclut les grands croissants d'encre blanche d'attaque !)
        body_s = a_s & (lum_s < 145.0)
        bys, bxs = np.where(body_s)
        if len(bys) < 40:
            bys, bxs = np.where(a_s)

        y_lo = int(bys.min() + (bys.max() - bys.min()) * 0.25)
        y_hi = int(bys.min() + (bys.max() - bys.min()) * 0.65)
        torso_mask = body_s[y_lo:y_hi + 1, :]
        tys, txs = np.where(torso_mask)
        if len(txs) > 0:
            body_torso_cx = float(txs.mean())
            body_torso_cy = float(y_lo + tys.mean())
        else:
            body_torso_cx = float(bxs.mean())
            body_torso_cy = float(bys.mean())

        mode = anchor_modes[idx]
        paste_x = int(round(REF_IDLE_TORSO_CX - body_torso_cx))
        # Garde anti-rognage des pointes de croissant blanc sur les bords gauche/droite
        paste_x = max(1, min(255 - nw, paste_x))

        if mode == "ground":
            if preserve_airborne_bob:
                bob_px = max(0.0, (ground_y_ref - float(y_bot)) * uniform_scale)
                target_foot_y = 224.0 - (bob_px if bob_px >= 5.0 else 0.0)
            else:
                target_foot_y = 224.0
            ys_all, _ = np.where(a_s)
            cur_foot_y = float(bys.max()) if len(bys) > 0 else float(ys_all.max())
            paste_y = int(round(target_foot_y - cur_foot_y))
            paste_y = max(1, min(255 - nh, paste_y))
        else:
            # Poses aériennes : centre du torse aligné exactement sur le centre torse d'idle (128, 117)
            paste_y = int(round(REF_IDLE_TORSO_CY - body_torso_cy))
            paste_y = max(1, min(255 - nh, paste_y))

        cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        cell.alpha_composite(im_s, (paste_x, paste_y))
        frames_256.append(cell)
        print(
            f"  [{src_name}] f{idx} ({mode}): scaled={nw}x{nh}, body_torso=({body_torso_cx:.1f},{body_torso_cy:.1f}), paste=({paste_x},{paste_y})"
        )

    return frames_256


def save_strip(frames: list, out_name: str):
    n = len(frames)
    strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * 256, 0))
    out_path = os.path.join(OUT_HERO, out_name)
    strip.save(out_path)
    print(f"  [SAVED STRIP] {out_path} ({256*n}x256, {n} frames)")


def _make_overlay_tile(frame_list: list, tints=None, title_line: str = "") -> Image.Image:
    bg = Image.new("RGBA", (256, 256), (11, 14, 23, 255))
    d = ImageDraw.Draw(bg)
    d.line([(0, 224), (255, 224)], fill=(230, 198, 122, 175), width=1)
    d.line([(128, 12), (128, 246)], fill=(230, 198, 122, 125), width=1)
    d.line([(64, 117), (192, 117)], fill=(210, 165, 90, 85), width=1)
    d.line([(72, 31), (184, 31)], fill=(120, 160, 220, 90), width=1)
    d.line([(72, 65), (184, 65)], fill=(120, 160, 220, 90), width=1)
    n = max(1, len(frame_list))
    w_alpha = max(0.24, min(0.55, 1.45 / n))
    for idx, fr in enumerate(frame_list):
        arr = np.array(fr, dtype=np.float32)
        if tints is not None:
            tint = np.array(tints[idx % len(tints)], dtype=np.float32)
            lum = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]
            bright = np.clip((lum - 85.0) / 140.0, 0.0, 1.0)[..., None]
            arr[..., :3] = arr[..., :3] * (1.0 - bright * 0.45) + tint * (bright * 0.45)
        arr[..., 3] = np.clip(arr[..., 3] * w_alpha, 0.0, 255.0)
        bg.alpha_composite(Image.fromarray(arr.astype(np.uint8), "RGBA"))
    d.rectangle([0, 0, 255, 255], outline=(64, 78, 108, 255), width=1)
    if title_line:
        d.text((6, 6), title_line, fill=(230, 198, 122, 230))
    return bg


def build_idle_run_overlay(idle_frames: list, run_frames: list):
    W, H = 1620, 920
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text((24, 16), "PROJET X V1.2c - CHECK OVERLAY IDLE 4F + RUN 6F (PIVOT (128,224))", fill=(230, 198, 122, 255))
    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    panels = [
        (24, 52, _make_overlay_tile(idle_frames, None), "1. IDLE (4f)"),
        (316, 52, _make_overlay_tile(run_frames, None), "2. RUN (6f, neutre)"),
        (608, 52, _make_overlay_tile(run_frames, tints), "3. RUN (teintes)"),
        (900, 52, _make_overlay_tile([idle_frames[0], run_frames[0], run_frames[2], run_frames[3]], tints), "4. IDLE[0] vs RUN"),
    ]
    for px, py, img, lbl in panels:
        canvas.alpha_composite(img, (px, py))
        draw.text((px + 4, py + 262), lbl, fill=(242, 245, 250, 255))

    canvas.alpha_composite(idle_frames[0], (1210, 52))
    draw.rectangle([1210, 52, 1466, 308], outline=(230, 198, 122, 180), width=1)
    canvas.alpha_composite(run_frames[2], (1210, 370))
    draw.rectangle([1210, 370, 1466, 626], outline=(230, 198, 122, 180), width=1)

    for i, fr in enumerate(idle_frames):
        fx, fy = 24 + i * 268, 370
        draw.rectangle([fx, fy, fx + 256, fy + 256], outline=(42, 52, 74, 255), width=1)
        canvas.alpha_composite(fr, (fx, fy))
    for i, fr in enumerate(run_frames):
        fx, fy = 24 + i * 262, 668
        draw.rectangle([fx, fy, fx + 240, fy + 240], outline=(42, 52, 74, 255), width=1)
        canvas.alpha_composite(fr.resize((240, 240), Image.Resampling.LANCZOS), (fx, fy))
    canvas.save(OVERLAY_IDLE_RUN_OUT)
    print(f"=== OVERLAY IDLE/RUN SAVED: {OVERLAY_IDLE_RUN_OUT} ===")


def build_full_kit_overlay(strips_dict: dict):
    """Génère tools/check_2b_overlay_full_kit.png : 5 superpositions + 26 frames des 12 états sur #07090F."""
    W, H = 1920, 1260
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text(
        (24, 14),
        "PROJET X V1.2c - FULL KIT 100% PISTE B 2D OVERLAY CHECK (12 ETATS / 26 FRAMES | ZERO OUTLINE ARTIFICIEL | SOL y=224 | TORSE y=117)",
        fill=(230, 198, 122, 255),
    )

    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    idle0 = strips_dict["idle"][0]

    ov_specs = [
        ("1. IDLE + RUN (sol)", strips_dict["idle"][:2] + strips_dict["run"][:4]),
        ("2. JUMP + FALL vs IDLE (air)", [idle0] + strips_dict["jump_rise"] + strips_dict["fall"]),
        ("3. DASH + WALL + PARRY + HURT", [idle0] + strips_dict["dash"] + strips_dict["wall_slide"] + strips_dict["parry"] + strips_dict["hurt"]),
        ("4. ATTACK 1/2/3 vs IDLE (sol)", [idle0, strips_dict["attack_1"][1], strips_dict["attack_2"][1], strips_dict["attack_3"][1]]),
        ("5. POGO + MIX COMPLET vs IDLE", [idle0] + strips_dict["pogo_down"] + [strips_dict["dash"][0], strips_dict["attack_1"][1], strips_dict["attack_3"][1]]),
    ]
    for i, (title, flist) in enumerate(ov_specs):
        ox = 24 + i * 378
        oy = 46
        tile = _make_overlay_tile(flist, tints)
        canvas.alpha_composite(tile, (ox, oy))
        draw.text((ox + 4, oy + 262), title, fill=(242, 245, 250, 255))

    # Grille des 26 frames (3 rangées de cellules 188x188, ligne sol y=224 et croix torse tracées)
    ordered = []
    for k in ["idle", "run", "jump_rise", "fall", "dash", "wall_slide", "parry", "hurt", "attack_1", "attack_2", "attack_3", "pogo_down"]:
        for idx, fr in enumerate(strips_dict[k]):
            ordered.append((f"{k}_{idx}", k in ("jump_rise", "fall", "dash", "wall_slide", "pogo_down"), fr))

    cell_s = 196
    cols = 9
    for idx, (lbl, is_air, fr) in enumerate(ordered):
        r = idx // cols
        c = idx % cols
        fx = 24 + c * (cell_s + 12)
        fy = 350 + r * (cell_s + 28)
        draw.rectangle([fx, fy, fx + cell_s, fy + cell_s], fill=(10, 13, 22, 255), outline=(44, 54, 78, 255), width=1)
        if not is_air:
            gy = fy + int(round(224 * cell_s / 256.0))
            draw.line([(fx + 18, gy), (fx + cell_s - 18, gy)], fill=(230, 198, 122, 165), width=1)
        else:
            cy = fy + int(round(REF_IDLE_TORSO_CY * cell_s / 256.0))
            cx = fx + cell_s // 2
            draw.line([(cx - 14, cy), (cx + 14, cy)], fill=(130, 195, 245, 165), width=1)
            draw.line([(cx, cy - 14), (cx, cy + 14)], fill=(130, 195, 245, 165), width=1)
        canvas.alpha_composite(fr.resize((cell_s, cell_s), Image.Resampling.LANCZOS), (fx, fy))
        tag = "AIR" if is_air else "SOL"
        draw.text((fx + 6, fy + cell_s + 4), f"{lbl} [{tag}]", fill=(224, 232, 245, 255))

    canvas.save(OVERLAY_FULL_OUT)
    print(f"=== FULL KIT OVERLAY SAVED: {OVERLAY_FULL_OUT} ({W}x{H}) ===")


def main():
    strips = {}

    # 1. Idle (4f) & Run (6f) — échelles historiques verrouillées V1.2b
    scale_idle = 192.0 / 220.0
    scale_run = scale_idle * (38.0 / 35.5)

    print("[1/6] sheet_test_2b_idle_4f.jpg -> idle (4f)")
    strips["idle"] = extract_and_pack_sheet("sheet_test_2b_idle_4f.jpg", 4, ["ground"] * 4, fixed_scale=scale_idle)
    save_strip(strips["idle"], "hero_idle_strip.png")

    print("[2/6] sheet_test_2b_run_6f.jpg -> run (6f)")
    strips["run"] = extract_and_pack_sheet(
        "sheet_test_2b_run_6f.jpg", 6, ["ground"] * 6, fixed_scale=scale_run, preserve_airborne_bob=True
    )
    save_strip(strips["run"], "hero_run_strip.png")

    # 2. Air (4f : jump_rise 2f + fall 2f) — source 2064x512 HD
    print("[3/6] sheet_2b_air_4f.jpg -> jump_rise (2f) + fall (2f)")
    air_frames = extract_and_pack_sheet("sheet_2b_air_4f.jpg", 4, ["air"] * 4, scale_stat="median")
    strips["jump_rise"] = air_frames[:2]
    strips["fall"] = air_frames[2:4]
    save_strip(strips["jump_rise"], "hero_jump_rise_strip.png")
    save_strip(strips["fall"], "hero_fall_strip.png")

    # 3. Agility & Defense (4f : dash 1f [air], wall_slide 1f [air], parry 1f [ground], hurt 1f [ground])
    print("[4/6] sheet_2b_agility_defense_4f.jpg -> dash + wall_slide + parry + hurt")
    agil_frames = extract_and_pack_sheet(
        "sheet_2b_agility_defense_4f.jpg",
        4,
        ["air", "air", "ground", "ground"],
        scale_stat="median",
        cleanup_wall_indices={1},
    )
    strips["dash"] = [agil_frames[0]]
    strips["wall_slide"] = [agil_frames[1]]
    strips["parry"] = [agil_frames[2]]
    strips["hurt"] = [agil_frames[3]]
    save_strip(strips["dash"], "hero_dash_strip.png")
    save_strip(strips["wall_slide"], "hero_wall_slide_strip.png")
    save_strip(strips["parry"], "hero_parry_strip.png")
    save_strip(strips["hurt"], "hero_hurt_strip.png")

    # 4. Attacks Combo 1 & 2 (4f : attack_1 2f [ground] + attack_2 2f [ground])
    print("[5/6] sheet_2b_attacks_combo_4f.jpg -> attack_1 (2f) + attack_2 (2f)")
    atk_combo = extract_and_pack_sheet(
        "sheet_2b_attacks_combo_4f.jpg", 4, ["ground", "ground", "ground", "ground"], scale_stat="p75"
    )
    strips["attack_1"] = atk_combo[:2]
    strips["attack_2"] = atk_combo[2:4]
    save_strip(strips["attack_1"], "hero_attack1_strip.png")
    save_strip(strips["attack_2"], "hero_attack2_strip.png")

    # 5. Attack 3 & Pogo (4f : attack_3 2f [ground] + pogo_down 2f [air])
    print("[6/6] sheet_2b_attack3_pogo_4f.jpg -> attack_3 (2f) + pogo_down (2f)")
    atk3_pogo = extract_and_pack_sheet(
        "sheet_2b_attack3_pogo_4f.jpg", 4, ["ground", "ground", "air", "air"], scale_stat="median"
    )
    strips["attack_3"] = atk3_pogo[:2]
    strips["pogo_down"] = atk3_pogo[2:4]
    save_strip(strips["attack_3"], "hero_attack3_strip.png")
    save_strip(strips["pogo_down"], "hero_pogo_strip.png")

    build_idle_run_overlay(strips["idle"], strips["run"])
    build_full_kit_overlay(strips)
    print("=== ALL 12 PISTE B 2D HERO STRIPS + OVERLAYS COMPLETE ===")


if __name__ == "__main__":
    main()
