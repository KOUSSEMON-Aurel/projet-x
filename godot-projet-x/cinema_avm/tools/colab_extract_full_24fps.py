#!/usr/bin/env python3
"""Colab GPU Full 14m02s (20,208 frames @ 24 FPS) Ground-Truth Extractor (v3) for Animation_vs_Math.mp4.

Streams all 20,208 frames sequentially via a single ffmpeg pipe (zero seek drift, < 3.2 GB RAM)
in rolling sub-windows with +-24 frame overlap, producing:
  1. avm_hero_24fps.bin       : AVMHERO2 (20,208 frames) - exact head ellipses, curved medial splines,
                                pre-triangulated silhouette meshes, hold flags, and LOCAL bg_l under hero.
  2. avm_stage_g1_24fps.bin   : AVMSTG03 frames 0..5639     (00:00 -> 03:55, Acts I-V)
  3. avm_stage_g2_24fps.bin   : AVMSTG03 frames 5640..12239 (03:55 -> 08:30, Acts VI-IX)
  4. avm_stage_g3_24fps.bin   : AVMSTG03 frames 12240..17159 (08:30 -> 11:55, Acts X-XII)
  5. avm_stage_g4_24fps.bin   : AVMSTG03 frames 17160..20207 (11:55 -> 14:02, Acts XIII-XV)
  6. colab_full_v3_qa18.png   : 18-timestamp visual verification sheet covering Acts IV-XV.
"""
import gc
import json
import math
import os
import struct
import subprocess
import time
import zlib

import cv2
import mapbox_earcut as earcut
import numpy as np
from PIL import Image, ImageDraw
from skimage.morphology import skeletonize

REF_VIDEO = "/content/Animation_vs_Math.mp4"
if not os.path.exists(REF_VIDEO):
    REF_VIDEO = "Animation_vs_Math.mp4"

SHOTS_JSON = "/content/shots_table_24fps.json"
OUT_DIR = "/content/avm_full_out"
os.makedirs(OUT_DIR, exist_ok=True)

FPS = 24
W, H = 1280, 720
BG_W, BG_H = 80, 45
TOTAL_FRAMES = 20208
HALO = 24
SUB_WIN = 2800

GROUPS = [
    ("g1", 0, 5640),
    ("g2", 5640, 12240),
    ("g3a", 12240, 13060),
    ("g3b", 13060, 13880),
    ("g3c", 13880, 15520),
    ("g3d", 15520, 17160),
    ("g4", 17160, TOTAL_FRAMES),
]

QA_TIMES = [
    150.0, 187.0, 225.0, 250.0, 295.0, 340.0,
    375.0, 425.0, 487.0, 550.0, 600.0, 637.0,
    677.0, 700.0, 712.0, 767.0, 799.0, 828.0,
]
QA_FRAME_SET = {int(round(t * FPS)): t for t in QA_TIMES}


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def load_shot_cuts() -> list:
    if os.path.exists(SHOTS_JSON):
        with open(SHOTS_JSON, "r") as f:
            data = json.load(f)
        cuts = [int(s["start_frame"]) for s in data.get("shots", [])]
        if cuts:
            log(f"Loaded {len(cuts)} shots from {SHOTS_JSON}")
            return cuts
    log("shots_table_24fps.json missing; scanning 320x180 shot cuts...")
    sw, sh = 320, 180
    cmd = [
        "ffmpeg", "-v", "error", "-i", REF_VIDEO,
        "-vf", f"fps={FPS},scale={sw}:{sh}:flags=area",
        "-frames:v", str(TOTAL_FRAMES),
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, bufsize=sw * sh * 3 * 16)
    prev_sig = None
    prev_wo = False
    cuts = [0]
    fb = sw * sh * 3
    for idx in range(TOTAL_FRAMES):
        raw = proc.stdout.read(fb)
        if len(raw) < fb:
            break
        arr = np.frombuffer(raw, dtype=np.uint8).reshape((sh, sw, 3))
        luma = (0.299 * arr[:, :, 0] + 0.587 * arr[:, :, 1] + 0.114 * arr[:, :, 2]) / 255.0
        is_wo = float(luma.mean()) > 0.55
        sig = luma.reshape(9, 20, 16, 20).mean(axis=(1, 3))
        if prev_sig is not None:
            diff = float(np.abs(sig - prev_sig).mean())
            if ((is_wo != prev_wo) or diff > 0.115) and (idx - cuts[-1] >= 6):
                cuts.append(idx)
        prev_sig = sig
        prev_wo = is_wo
    proc.stdout.close()
    proc.wait()
    log(f"Detected {len(cuts)} shots.")
    return cuts


def triangulate_mask_binary(mask_u8: np.ndarray, eps_px: float = 0.70,
                            supersample: int = 1, min_area: float = 4.0):
    """Triangulate binary mask (0/255) into (verts [N,2] float32, tris [M,3] uint32)."""
    if int(mask_u8.max()) == 0:
        return np.zeros((0, 2), np.float32), np.zeros((0, 3), np.uint32)
    if supersample > 1:
        work = cv2.resize(mask_u8, (mask_u8.shape[1] * supersample, mask_u8.shape[0] * supersample),
                          interpolation=cv2.INTER_CUBIC)
        work = (work >= 127).astype(np.uint8) * 255
    else:
        work = (mask_u8 > 0).astype(np.uint8) * 255

    contours, hierarchy = cv2.findContours(work, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_TC89_KCOS)
    if hierarchy is None or len(contours) == 0:
        return np.zeros((0, 2), np.float32), np.zeros((0, 3), np.uint32)

    hier = hierarchy[0]
    all_verts, all_tris = [], []
    v_off = 0
    inv_s = 1.0 / float(supersample)
    eps_w = eps_px * float(supersample)
    min_a_w = min_area * float(supersample * supersample)

    for ci in range(len(contours)):
        if hier[ci][3] != -1:
            continue
        outer = contours[ci]
        if cv2.contourArea(outer) < min_a_w:
            continue
        approx_o = cv2.approxPolyDP(outer, eps_w, True).reshape(-1, 2).astype(np.float32) * inv_s
        if len(approx_o) < 3:
            continue
        rings = [approx_o]
        ring_ends = [len(approx_o)]
        child = hier[ci][2]
        while child != -1:
            hc = contours[child]
            if cv2.contourArea(hc) >= min_a_w * 0.45:
                ah = cv2.approxPolyDP(hc, eps_w * 0.85, True).reshape(-1, 2).astype(np.float32) * inv_s
                if len(ah) >= 3:
                    rings.append(ah)
                    ring_ends.append(ring_ends[-1] + len(ah))
            child = hier[child][0]
        vc = np.vstack(rings).astype(np.float32)
        ea = np.array(ring_ends, dtype=np.uint32)
        ti = earcut.triangulate_float32(vc, ea)
        if len(ti) >= 3:
            all_verts.append(vc)
            all_tris.append(ti.reshape(-1, 3).astype(np.uint32) + v_off)
            v_off += len(vc)

    if not all_verts:
        return np.zeros((0, 2), np.float32), np.zeros((0, 3), np.uint32)
    return np.vstack(all_verts), np.vstack(all_tris)


def triangulate_band(mask_bool: np.ndarray, clean_luma: np.ndarray, bg_up: np.ndarray,
                     is_dark: bool, eps_px: float, supersample: int, min_area: float,
                     tiled: bool, shade_min: int, shade_max: int):
    """Triangulate one luminance band (hi, mid, or dark-ink) with exact per-component packed shade byte.
    Returns (verts [N,2] float32, shades [N] uint8, tris [M,3] uint32).
    """
    if not mask_bool.any():
        return (np.zeros((0, 2), np.float32), np.zeros((0,), np.uint8), np.zeros((0, 3), np.uint32))

    tiles = []
    if tiled:
        tw, th = W // 4, H // 3  # 320 x 240
        for ty in range(3):
            y0, y1 = ty * th, (ty + 1) * th
            for tx in range(4):
                x0, x1 = tx * tw, (tx + 1) * tw
                sub = mask_bool[y0:y1, x0:x1]
                if sub.any():
                    tiles.append((x0, y0, x1, y1))
    else:
        tiles.append((0, 0, W, H))

    all_verts, all_shades, all_tris = [], [], []
    v_off = 0
    inv_s = 1.0 / float(supersample)
    eps_w = eps_px * float(supersample)
    min_a_w = min_area * float(supersample * supersample)
    dark_bit = 0x80 if is_dark else 0x00

    for x0, y0, x1, y1 in tiles:
        sub_m = mask_bool[y0:y1, x0:x1]
        sub_u8 = sub_m.astype(np.uint8) * 255
        if supersample > 1:
            work = cv2.resize(sub_u8, ((x1 - x0) * supersample, (y1 - y0) * supersample),
                              interpolation=cv2.INTER_CUBIC)
            work = (work >= 127).astype(np.uint8) * 255
        else:
            work = sub_u8

        contours, hierarchy = cv2.findContours(work, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_TC89_KCOS)
        if hierarchy is None or len(contours) == 0:
            continue
        hier = hierarchy[0]
        sub_clean = clean_luma[y0:y1, x0:x1]
        sub_bg = bg_up[y0:y1, x0:x1]
        sh_h, sh_w = sub_m.shape

        for ci in range(len(contours)):
            if hier[ci][3] != -1:
                continue
            outer = contours[ci]
            if cv2.contourArea(outer) < min_a_w:
                continue
            approx_o = cv2.approxPolyDP(outer, eps_w, True).reshape(-1, 2).astype(np.float32) * inv_s
            if len(approx_o) < 3:
                continue

            # Compute exact alpha needed over bg_up to reproduce clean_luma
            bx, by, bw, bh = cv2.boundingRect(outer)
            rx0 = max(0, int(bx * inv_s))
            ry0 = max(0, int(by * inv_s))
            rx1 = min(sh_w, int(math.ceil((bx + bw) * inv_s)) + 1)
            ry1 = min(sh_h, int(math.ceil((by + bh) * inv_s)) + 1)
            a_byte = shade_max
            if rx1 > rx0 and ry1 > ry0:
                pm = sub_m[ry0:ry1, rx0:rx1]
                if pm.any():
                    pc = sub_clean[ry0:ry1, rx0:rx1][pm]
                    pb = sub_bg[ry0:ry1, rx0:rx1][pm]
                    bg_m = float(pb.mean())
                    if not is_dark:
                        l_hi = float(np.percentile(pc, 82))
                        alpha = (l_hi - bg_m) / max(255.0 - bg_m, 1.0)
                    else:
                        l_lo = float(np.percentile(pc, 18))
                        alpha = (bg_m - l_lo) / max(bg_m, 1.0)
                    a_byte = int(np.clip(round(alpha * 127.0), shade_min, shade_max))

            rings = [approx_o]
            ring_ends = [len(approx_o)]
            child = hier[ci][2]
            while child != -1:
                hc = contours[child]
                if cv2.contourArea(hc) >= min_a_w * 0.45:
                    ah = cv2.approxPolyDP(hc, eps_w * 0.85, True).reshape(-1, 2).astype(np.float32) * inv_s
                    if len(ah) >= 3:
                        rings.append(ah)
                        ring_ends.append(ring_ends[-1] + len(ah))
                child = hier[child][0]

            vc = np.vstack(rings).astype(np.float32)
            vc[:, 0] += float(x0)
            vc[:, 1] += float(y0)
            ea = np.array(ring_ends, dtype=np.uint32)
            ti = earcut.triangulate_float32(vc, ea)
            if len(ti) >= 3:
                all_verts.append(vc)
                all_shades.append(np.full((len(vc),), dark_bit | a_byte, dtype=np.uint8))
                all_tris.append(ti.reshape(-1, 3).astype(np.uint32) + v_off)
                v_off += len(vc)

    if not all_verts:
        return (np.zeros((0, 2), np.float32), np.zeros((0,), np.uint8), np.zeros((0, 3), np.uint32))
    return np.vstack(all_verts), np.concatenate(all_shades), np.vstack(all_tris)


def triangulate_stage_multiband(clean_luma: np.ndarray, bg_up: np.ndarray,
                                m_hi: np.ndarray, m_mid: np.ndarray, m_neg: np.ndarray):
    """Combine mid-grey grids, bright white equations, and dark ink cracks into one uint16-safe ArrayMesh."""
    v_mid, s_mid, t_mid = triangulate_band(m_mid, clean_luma, bg_up, False, 1.25, 1, 5.5, True, 6, 56)
    v_hi, s_hi, t_hi = triangulate_band(m_hi, clean_luma, bg_up, False, 0.62, 2, 2.5, False, 20, 127)
    v_neg, s_neg, t_neg = triangulate_band(m_neg, clean_luma, bg_up, True, 0.80, 1, 3.5, True, 16, 127)

    # Budget guard for uint16 vertex/triangle indices
    tot_v = len(v_mid) + len(v_hi) + len(v_neg)
    tot_t = len(t_mid) + len(t_hi) + len(t_neg)
    if tot_v > 56000 or tot_t > 60000:
        v_mid, s_mid, t_mid = triangulate_band(m_mid, clean_luma, bg_up, False, 2.10, 1, 14.0, True, 6, 56)
        tot_v = len(v_mid) + len(v_hi) + len(v_neg)
        tot_t = len(t_mid) + len(t_hi) + len(t_neg)
    if tot_v > 56000 or tot_t > 60000:
        v_hi, s_hi, t_hi = triangulate_band(m_hi, clean_luma, bg_up, False, 1.15, 1, 5.0, True, 20, 127)
        v_neg, s_neg, t_neg = triangulate_band(m_neg, clean_luma, bg_up, True, 1.40, 1, 8.0, True, 16, 127)
        tot_v = len(v_mid) + len(v_hi) + len(v_neg)
        tot_t = len(t_mid) + len(t_hi) + len(t_neg)
    if tot_v > 64000 or tot_t > 64000:
        v_mid = np.zeros((0, 2), np.float32)
        s_mid = np.zeros((0,), np.uint8)
        t_mid = np.zeros((0, 3), np.uint32)

    parts_v, parts_s, parts_t = [], [], []
    off = 0
    for vv, ss, tt in ((v_mid, s_mid, t_mid), (v_hi, s_hi, t_hi), (v_neg, s_neg, t_neg)):
        if len(vv) > 0 and len(tt) > 0:
            parts_v.append(vv)
            parts_s.append(ss)
            parts_t.append(tt + off)
            off += len(vv)

    if not parts_v:
        return (np.zeros((0, 2), np.float32), np.zeros((0,), np.uint8), np.zeros((0, 3), np.uint32))
    return np.vstack(parts_v), np.concatenate(parts_s), np.vstack(parts_t)


def fit_head_ellipse(orange_mask: np.ndarray, prev_head):
    ys, xs = np.where(orange_mask > 0)
    if len(xs) < 12:
        return None
    x0, x1 = max(0, int(xs.min()) - 4), min(W, int(xs.max()) + 5)
    y0, y1 = max(0, int(ys.min()) - 4), min(H, int(ys.max()) + 5)
    roi = (orange_mask[y0:y1, x0:x1] > 0).astype(np.uint8) * 255
    rh, rw = roi.shape
    span = max(rh, rw, 12)

    edt = cv2.distanceTransform(roi, cv2.DIST_L2, 5)
    nz = edt[edt > 0.5]
    stroke_w = float(np.percentile(nz, 68) * 2.0) if len(nz) > 4 else max(3.5, span * 0.06)
    stroke_w = float(np.clip(stroke_w, 2.4, 24.0))

    contours, hierarchy = cv2.findContours(roi, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    best_hole = None
    best_score = -1e9
    if hierarchy is not None:
        hier = hierarchy[0]
        for ci, cnt in enumerate(contours):
            if hier[ci][3] == -1:
                continue
            area = cv2.contourArea(cnt)
            if area < 12.0 or len(cnt) < 5:
                continue
            perim = cv2.arcLength(cnt, True)
            if perim <= 1e-3:
                continue
            circ = 4.0 * math.pi * area / (perim * perim)
            if circ < 0.42:
                continue
            (ecx, ecy), (ew, eh), eang = cv2.fitEllipse(cnt)
            aspect = max(ew, eh) / max(min(ew, eh), 1.0)
            if aspect > 1.85:
                continue
            rx_in, ry_in = ew * 0.5, eh * 0.5
            r_in = math.sqrt(max(1.0, rx_in * ry_in))
            if r_in < 2.2 or r_in > span * 0.44:
                continue
            gx, gy = x0 + ecx, y0 + ecy
            rel_y = ecy / max(rh, 1.0)
            score = circ * 3.0 + (1.0 - rel_y) * 1.4 - abs(aspect - 1.0) * 1.2
            if prev_head is not None:
                d_prev = math.hypot(gx - prev_head[0], gy - prev_head[1])
                score -= d_prev / max(span * 1.1, 40.0)
                r_prev = 0.5 * (prev_head[2] + prev_head[3])
                r_out = r_in + stroke_w * 0.5
                score -= abs(r_out - r_prev) / max(r_prev, 10.0) * 1.5
            if score > best_score:
                best_score = score
                best_hole = (
                    gx, gy,
                    rx_in + stroke_w * 0.52,
                    ry_in + stroke_w * 0.52,
                    math.radians(eang),
                    stroke_w,
                    True,
                )

    if best_hole is not None:
        return best_hole

    top_cut = y0 + int(rh * 0.28)
    top_ys = ys[ys <= top_cut]
    top_xs = xs[ys <= top_cut]
    if len(top_xs) >= 5:
        gx, gy = float(top_xs.mean()), float(top_ys.mean())
    else:
        gx, gy = float(xs.mean()), float(ys.min()) + span * 0.14
    r_est = prev_head[2] if prev_head is not None else max(6.0, span * 0.13)
    if prev_head is not None and math.hypot(gx - prev_head[0], gy - prev_head[1]) < span * 0.45:
        gx = 0.65 * gx + 0.35 * prev_head[0]
        gy = 0.65 * gy + 0.35 * prev_head[1]
    return (gx, gy, r_est, r_est, 0.0, stroke_w, False)


def extract_medial_branches(orange_mask: np.ndarray, head_info):
    hx, hy, hrx, hry, hang, stroke_w, _ = head_info
    ys, xs = np.where(orange_mask > 0)
    if len(xs) < 12:
        return []
    pad = 8
    x0, x1 = max(0, int(xs.min()) - pad), min(W, int(xs.max()) + pad)
    y0, y1 = max(0, int(ys.min()) - pad), min(H, int(ys.max()) + pad)
    roi = (orange_mask[y0:y1, x0:x1] > 0).astype(np.uint8)
    rh, rw = roi.shape

    edt = cv2.distanceTransform(roi * 255, cv2.DIST_L2, 5)
    body = roi.copy()
    cv2.ellipse(
        body,
        (int(round(hx - x0)), int(round(hy - y0))),
        (max(1, int(round(hrx + stroke_w * 0.32))), max(1, int(round(hry + stroke_w * 0.32)))),
        math.degrees(hang), 0, 360, 0, -1,
    )
    if int(body.sum()) < 8:
        return []

    body_clean = cv2.morphologyEx(body * 255, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    skel = skeletonize(body_clean > 0)
    sy, sx = np.where(skel)
    if len(sx) < 3:
        return []

    pts_set = set(zip(sx.tolist(), sy.tolist()))
    adj = {}
    for px, py in pts_set:
        nbrs = []
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if dx == 0 and dy == 0:
                    continue
                q = (px + dx, py + dy)
                if q in pts_set:
                    nbrs.append(q)
        adj[(px, py)] = nbrs

    nodes = {p for p, nb in adj.items() if len(nb) != 2}
    if not nodes:
        nodes = {next(iter(pts_set))}

    visited_edges = set()
    raw_paths = []
    for n in nodes:
        for nb in adj[n]:
            ekey = (min(n, nb), max(n, nb))
            if ekey in visited_edges:
                continue
            path = [n, nb]
            visited_edges.add(ekey)
            cur, prev = nb, n
            while cur not in nodes:
                nexts = [q for q in adj[cur] if q != prev]
                if not nexts:
                    break
                nxt = nexts[0]
                ek2 = (min(cur, nxt), max(cur, nxt))
                if ek2 in visited_edges:
                    break
                visited_edges.add(ek2)
                path.append(nxt)
                prev, cur = cur, nxt
            raw_paths.append(path)

    min_spur = max(4.0, stroke_w * 0.62)
    filtered = []
    for p in raw_paths:
        plen = sum(math.hypot(p[i + 1][0] - p[i][0], p[i + 1][1] - p[i][1]) for i in range(len(p) - 1))
        d0, d1 = len(adj[p[0]]), len(adj[p[-1]])
        if plen < min_spur and ((d0 == 1 and d1 >= 3) or (d1 == 1 and d0 >= 3)):
            continue
        if plen < 2.2:
            continue
        filtered.append(p)
    if not filtered:
        filtered = raw_paths

    filtered.sort(key=lambda p: sum(math.hypot(p[i + 1][0] - p[i][0], p[i + 1][1] - p[i][1]) for i in range(len(p) - 1)), reverse=True)
    filtered = filtered[:10]

    head_outer = max(hrx, hry) + stroke_w * 0.65
    branches = []
    for p in filtered:
        cum = [0.0]
        for i in range(len(p) - 1):
            cum.append(cum[-1] + math.hypot(p[i + 1][0] - p[i][0], p[i + 1][1] - p[i][1]))
        total_l = cum[-1]
        n_samples = int(np.clip(round(total_l / 14.0) + 2, 3, 7))
        sampled = []
        for si in range(n_samples):
            td = total_l * (si / float(n_samples - 1))
            j = 0
            while j < len(cum) - 2 and cum[j + 1] < td:
                j += 1
            segl = max(cum[j + 1] - cum[j], 1e-5)
            u = float(np.clip((td - cum[j]) / segl, 0.0, 1.0))
            lx = p[j][0] * (1.0 - u) + p[j + 1][0] * u
            ly = p[j][1] * (1.0 - u) + p[j + 1][1] * u
            ix = int(np.clip(round(lx), 0, rw - 1))
            iy = int(np.clip(round(ly), 0, rh - 1))
            hw = float(edt[iy, ix])
            if hw < 1.2:
                hw = stroke_w * 0.45
            sampled.append((x0 + lx, y0 + ly, min(hw, stroke_w * 0.72)))

        tip_flags = 0
        d0_h = math.hypot((x0 + p[0][0]) - hx, (y0 + p[0][1]) - hy)
        d1_h = math.hypot((x0 + p[-1][0]) - hx, (y0 + p[-1][1]) - hy)
        if len(adj[p[0]]) == 1 and d0_h > head_outer + 3.0:
            tip_flags |= 1
        elif len(adj[p[0]]) >= 3:
            tip_flags |= 4
        if len(adj[p[-1]]) == 1 and d1_h > head_outer + 3.0:
            tip_flags |= 2
        elif len(adj[p[-1]]) >= 3:
            tip_flags |= 8
        role = 0 if (min(d0_h, d1_h) <= head_outer + 5.0 or (len(adj[p[0]]) >= 3 and len(adj[p[-1]]) >= 3)) else 1
        branches.append({"role": role, "tip_flags": tip_flags, "pts": sampled})
    return branches


def compute_bg80(clean_luma: np.ndarray, k9: np.ndarray) -> np.ndarray:
    s160 = cv2.resize(clean_luma, (160, 90), interpolation=cv2.INTER_AREA)
    opened = cv2.morphologyEx(s160, cv2.MORPH_OPEN, k9).astype(np.float32)
    closed = cv2.morphologyEx(s160, cv2.MORPH_CLOSE, k9).astype(np.float32)
    loc_med = cv2.medianBlur(s160, 15).astype(np.float32)
    w_b = np.clip((loc_med - 96.0) / 64.0, 0.0, 1.0)
    bg160 = np.clip(opened * (1.0 - w_b) + closed * w_b, 0.0, 255.0).astype(np.uint8)
    return cv2.resize(bg160, (BG_W, BG_H), interpolation=cv2.INTER_AREA)


def mask_iou_bool(a: np.ndarray, b: np.ndarray) -> float:
    sa = int(a.sum())
    sb = int(b.sum())
    if sa == 0 and sb == 0:
        return 1.0
    if sa == 0 or sb == 0:
        return 0.0
    inter = int((a & b).sum())
    union = sa + sb - inter
    return float(inter) / float(max(union, 1))


def main() -> None:
    t_start = time.time()
    cuts = load_shot_cuts()
    cut_pts = sorted(set([0] + [c for c in cuts if c < TOTAL_FRAMES] + [TOTAL_FRAMES]))
    shot_of = np.zeros((TOTAL_FRAMES,), dtype=np.int32)
    shot_bounds = []
    for si in range(len(cut_pts) - 1):
        a, b = cut_pts[si], cut_pts[si + 1]
        shot_of[a:b] = si
        shot_bounds.append((a, b))

    # Open ONE sequential 24 FPS decode pipe across all 20,208 frames -> ZERO seek drift!
    cmd = [
        "ffmpeg", "-v", "error", "-i", REF_VIDEO,
        "-vf", f"fps={FPS}",
        "-frames:v", str(TOTAL_FRAMES),
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, bufsize=W * H * 3 * 4)
    fbytes = W * H * 3

    k2 = np.ones((2, 2), np.uint8)
    k5 = np.ones((5, 5), np.uint8)
    k9 = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9))
    k15 = np.ones((15, 15), np.uint8)

    # Persistent state across rolling windows
    hero_records = []
    group_stage_records = {g[0]: [] for g in GROUPS}
    group_of_frame = [None] * TOTAL_FRAMES
    group_local_idx = np.zeros((TOTAL_FRAMES,), dtype=np.int32)
    for gid, gs, ge in GROUPS:
        for gi in range(gs, ge):
            group_of_frame[gi] = gid
        group_local_idx[gs:ge] = np.arange(ge - gs, dtype=np.int32)

    prev_om = None
    prev_head = None
    prev_head_pos = None
    prev_local_bg = 0
    prev_bg80 = None
    prev_hi = None
    prev_mid = None
    prev_neg = None
    last_hero_debug = None
    last_stage_debug = None

    qa_ref_imgs = {}
    qa_hero_debug = {}
    qa_stage_debug = {}

    hero_holds = 0
    bg_holds = 0
    vec_holds = 0
    deocc_count = 0

    # Rolling decoded ring buffer storing (global_fi -> raw_luma[H,W], orange_packed[H,W//8], horizon_y)
    buf_luma = {}
    buf_orange = {}
    buf_horizon = {}
    decoded_next = 0

    def decode_up_to(target_end: int) -> None:
        nonlocal decoded_next
        while decoded_next < min(target_end, TOTAL_FRAMES):
            raw = proc.stdout.read(fbytes)
            if len(raw) < fbytes:
                break
            img = np.frombuffer(raw, dtype=np.uint8).reshape((H, W, 3))
            if decoded_next in QA_FRAME_SET:
                qa_ref_imgs[decoded_next] = img.copy()

            r = img[:, :, 0].astype(np.int16)
            g = img[:, :, 1].astype(np.int16)
            b = img[:, :, 2].astype(np.int16)
            # Works cleanly on BOTH #000000 black AND #FFFFFF whiteout!
            om = (r > 82) & ((r - b) > 55) & ((r - g) > 38) & (b < 185)
            om_u8 = om.astype(np.uint8)
            if int(om_u8.sum()) >= 10:
                om_u8 = cv2.morphologyEx(om_u8, cv2.MORPH_OPEN, k2)
                nlab, lbl, stats, cents = cv2.connectedComponentsWithStats(om_u8, connectivity=8)
                if nlab > 2:
                    areas = stats[1:, cv2.CC_STAT_AREA]
                    main_i = int(np.argmax(areas)) + 1
                    mx, my = cents[main_i]
                    mw = max(stats[main_i, cv2.CC_STAT_WIDTH], stats[main_i, cv2.CC_STAT_HEIGHT], 28)
                    keep = np.zeros_like(om_u8)
                    for ci in range(1, nlab):
                        if stats[ci, cv2.CC_STAT_AREA] < 4:
                            continue
                        if math.hypot(cents[ci][0] - mx, cents[ci][1] - my) <= mw * 2.2 + 30.0:
                            keep[lbl == ci] = 1
                    om_u8 = keep
            else:
                om_u8[:] = 0

            luma = ((77 * r + 150 * g + 29 * b) >> 8).astype(np.uint8)
            row_floor = np.percentile(luma[:, ::8], 20, axis=1)
            low_rows = np.where(row_floor[340:] > 5)[0]
            hy = int(340 + low_rows[0]) if len(low_rows) > 0 else 518

            buf_luma[decoded_next] = luma
            buf_orange[decoded_next] = np.packbits(om_u8, axis=1)
            buf_horizon[decoded_next] = hy
            decoded_next += 1

    # Process all 20,208 frames in rolling sub-windows of SUB_WIN frames
    for win_start in range(0, TOTAL_FRAMES, SUB_WIN):
        win_end = min(TOTAL_FRAMES, win_start + SUB_WIN)
        log(f"--- Window [{win_start}..{win_end - 1}] ({win_start/FPS:.1f}s -> {win_end/FPS:.1f}s) ---")
        t_dec = time.time()
        decode_up_to(min(TOTAL_FRAMES, win_end + HALO))
        log(f"  Decoded up to {decoded_next}/{TOTAL_FRAMES} ({time.time() - t_dec:.1f}s)")

        t_proc = time.time()
        for fi in range(win_start, win_end):
            if fi not in buf_luma:
                break
            raw_luma = buf_luma[fi]
            om = np.unpackbits(buf_orange[fi], axis=1)
            hy = buf_horizon[fi]
            vis = int(om.sum()) >= 12

            # 1. Universal temporal de-occlusion on raw_luma (0..255) + TELEA inpaint fallback
            clean_luma = raw_luma
            if vis:
                clean_luma = raw_luma.copy()
                om_dil = cv2.dilate(om, k5, iterations=1)
                ys, xs = np.where(om_dil > 0)
                y0, y1 = max(0, int(ys.min()) - 14), min(H, int(ys.max()) + 15)
                x0, x1 = max(0, int(xs.min()) - 14), min(W, int(xs.max()) + 15)
                sub_om = om_dil[y0:y1, x0:x1] > 0
                sub_ring = (cv2.dilate(om_dil[y0:y1, x0:x1], k15, iterations=1) > 0) & (~sub_om)
                cur_roi = raw_luma[y0:y1, x0:x1]

                s0, s1 = shot_bounds[int(shot_of[fi])]
                filled = np.zeros_like(sub_om)
                restored = cur_roi.copy()

                for delta in range(1, HALO + 1):
                    for cand in (fi - delta, fi + delta):
                        if cand < s0 or cand >= s1 or cand not in buf_luma:
                            continue
                        c_om = cv2.dilate(np.unpackbits(buf_orange[cand], axis=1)[y0:y1, x0:x1], k5, iterations=1) > 0
                        usable = sub_om & (~filled) & (~c_om)
                        if not usable.any():
                            continue
                        both_free = sub_ring & (~c_om)
                        if int(both_free.sum()) < 16:
                            continue
                        cand_roi = buf_luma[cand][y0:y1, x0:x1]
                        ring_diff = float(np.abs(cur_roi[both_free].astype(np.int16) - cand_roi[both_free].astype(np.int16)).mean())
                        if ring_diff > 14.0:
                            continue
                        restored[usable] = cand_roi[usable]
                        filled[usable] = True
                    if filled[sub_om].all():
                        break

                still_occ = sub_om & (~filled)
                if still_occ.any():
                    restored = cv2.inpaint(restored, still_occ.astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA)
                clean_luma[y0:y1, x0:x1] = restored
                deocc_count += 1

            # 2. Compute 80x45 low-frequency tone field + multi-band residual masks
            bg80 = compute_bg80(clean_luma, k9)
            gid = group_of_frame[fi]
            li = int(group_local_idx[fi])

            bg_is_hold = False
            if li > 0 and prev_bg80 is not None and fi > 0 and shot_of[fi] == shot_of[fi - 1]:
                if int(np.abs(bg80.astype(np.int16) - prev_bg80.astype(np.int16)).max()) <= 2:
                    bg_is_hold = True
                    bg_holds += 1
            used_bg80 = prev_bg80 if bg_is_hold else bg80
            if not bg_is_hold:
                prev_bg80 = bg80

            bg_up = cv2.resize(used_bg80, (W, H), interpolation=cv2.INTER_LINEAR).astype(np.int16)
            cl_i16 = clean_luma.astype(np.int16)
            pos = cl_i16 - bg_up
            neg = bg_up - cl_i16
            m_hi = pos >= 38
            m_mid = (pos >= 11) & (pos < 38)
            m_neg = (neg >= 28) & (bg_up >= 45)

            vec_is_hold = False
            if li > 0 and bg_is_hold and prev_hi is not None and fi > 0 and shot_of[fi] == shot_of[fi - 1]:
                if (mask_iou_bool(m_hi, prev_hi) >= 0.990
                        and mask_iou_bool(m_neg, prev_neg) >= 0.985
                        and (mask_iou_bool(m_mid, prev_mid) >= 0.935 or (int(m_mid.sum()) < 800 and int(prev_mid.sum()) < 800))):
                    vec_is_hold = True
                    vec_holds += 1

            st_buf = bytearray()
            st_flags = (1 if vec_is_hold else 0) | (2 if bg_is_hold else 0)
            st_buf += struct.pack("<B", st_flags)
            if not bg_is_hold:
                st_buf += used_bg80.tobytes()
            if not vec_is_hold:
                sv, ss, st = triangulate_stage_multiband(clean_luma, bg_up, m_hi, m_mid, m_neg)
                prev_hi, prev_mid, prev_neg = m_hi, m_mid, m_neg
                st_buf += struct.pack("<HH", len(sv), len(st))
                if len(sv) > 0:
                    st_buf += np.clip(np.round(sv * 4.0), -32000, 32000).astype("<i2").tobytes()
                    st_buf += ss.astype(np.uint8).tobytes()
                if len(st) > 0:
                    st_buf += st.astype("<u2").tobytes()
                last_stage_debug = (used_bg80.copy(), sv, ss, st)
            else:
                if last_stage_debug is not None:
                    last_stage_debug = (used_bg80.copy(), last_stage_debug[1], last_stage_debug[2], last_stage_debug[3])

            group_stage_records[gid].append(bytes(st_buf))
            if fi in QA_FRAME_SET:
                qa_stage_debug[fi] = last_stage_debug

            # 3. Extract hero record with LOCAL bg_l under hero (handles split screens & Hypersphere orb!)
            if vis:
                hys, hxs = np.where(om > 0)
                local_bg_l = int(np.clip(round(float(np.median(bg_up[hys, hxs]))), 0, 255))
            else:
                local_bg_l = int(np.clip(round(float(used_bg80.mean())), 0, 255))
            is_wo = 1 if local_bg_l >= 135 else 0

            if not vis:
                hero_records.append(struct.pack("<BBH6hBHH", (is_wo << 2), local_bg_l, hy, 0, 0, 0, 0, 0, 0, 0, 0, 0))
                prev_om = None
                prev_head = None
                prev_head_pos = None
                prev_local_bg = local_bg_l
                if fi in QA_FRAME_SET:
                    qa_hero_debug[fi] = None
                continue

            h_is_hold = False
            if (prev_om is not None and fi > 0 and shot_of[fi] == shot_of[fi - 1]
                    and abs(local_bg_l - prev_local_bg) <= 10):
                inter = int((om & prev_om).sum())
                union = int((om | prev_om).sum())
                if union > 0 and (float(inter) / float(union)) > 0.968:
                    h_is_hold = True
                    hero_holds += 1

            if h_is_hold:
                hero_records.append(struct.pack("<BBH", 1 | 2 | (is_wo << 2), local_bg_l, hy))
                if fi in QA_FRAME_SET:
                    qa_hero_debug[fi] = last_hero_debug
                continue

            if fi > 0 and shot_of[fi] != shot_of[fi - 1]:
                prev_head = None
                prev_head_pos = None

            head_info = fit_head_ellipse(om, prev_head)
            if head_info is None:
                hero_records.append(struct.pack("<BBH6hBHH", (is_wo << 2), local_bg_l, hy, 0, 0, 0, 0, 0, 0, 0, 0, 0))
                prev_om = None
                continue

            hx, hy_c, hrx, hry, hang, stroke_w, found_hole = head_info
            is_smear = False
            if prev_head_pos is not None:
                if math.hypot(hx - prev_head_pos[0], hy_c - prev_head_pos[1]) > max(42.0, hrx * 2.2) and not found_hole:
                    is_smear = True
            prev_head = head_info
            prev_head_pos = (hx, hy_c)
            prev_om = om
            prev_local_bg = local_bg_l

            branches = extract_medial_branches(om, head_info)
            has_branches = len(branches) > 0
            hv, ht = triangulate_mask_binary(om * 255, eps_px=0.70, supersample=1, min_area=4.0)
            if len(hv) > 64000 or len(ht) > 64000:
                hv, ht = triangulate_mask_binary(om * 255, eps_px=1.40, supersample=1, min_area=8.0)

            last_hero_debug = (head_info, branches, hv, ht, local_bg_l)
            if fi in QA_FRAME_SET:
                qa_hero_debug[fi] = last_hero_debug

            h_flags = 1 | (is_wo << 2) | ((1 if is_smear else 0) << 3) | ((1 if has_branches else 0) << 4)
            hbuf = bytearray()
            hbuf += struct.pack(
                "<BBH6hB",
                h_flags, local_bg_l, hy,
                int(np.clip(round(hx * 4.0), -32000, 32000)),
                int(np.clip(round(hy_c * 4.0), -32000, 32000)),
                int(np.clip(round(hrx * 4.0), 4, 32000)),
                int(np.clip(round(hry * 4.0), 4, 32000)),
                int(np.clip(round(hang * 1000.0), -32000, 32000)),
                int(np.clip(round(stroke_w * 4.0), 4, 32000)),
                len(branches),
            )
            for br in branches:
                pts = br["pts"]
                hbuf += struct.pack("<BBB", br["role"], br["tip_flags"], len(pts))
                for px, py, hw in pts:
                    hbuf += struct.pack(
                        "<hhB",
                        int(np.clip(round(px * 4.0), -32000, 32000)),
                        int(np.clip(round(py * 4.0), -32000, 32000)),
                        int(np.clip(round(hw * 4.0), 1, 255)),
                    )
            hbuf += struct.pack("<HH", len(hv), len(ht))
            if len(hv) > 0:
                hbuf += np.clip(np.round(hv * 4.0), -32000, 32000).astype("<i2").tobytes()
            if len(ht) > 0:
                hbuf += ht.astype("<u2").tobytes()
            hero_records.append(bytes(hbuf))

        # Evict frames older than win_end - HALO to keep RAM strictly < 3.2 GB!
        evict_before = win_end - HALO
        for old_f in list(buf_luma.keys()):
            if old_f < evict_before:
                del buf_luma[old_f]
                del buf_orange[old_f]
                del buf_horizon[old_f]
        gc.collect()
        log(f"  Processed window in {time.time() - t_proc:.1f}s (total elapsed {time.time() - t_start:.1f}s)")

    proc.stdout.close()
    proc.wait()

    # Write avm_hero_24fps.bin
    n_hero = len(hero_records)
    h_offs = []
    cur = n_hero * 4
    for r in hero_records:
        h_offs.append(cur)
        cur += len(r)
    h_payload = struct.pack(f"<{n_hero}I", *h_offs) + b"".join(hero_records)
    h_comp = zlib.compress(h_payload, level=6)
    hero_path = os.path.join(OUT_DIR, "avm_hero_24fps.bin")
    with open(hero_path, "wb") as f:
        f.write(struct.pack("<8sHHIII", b"AVMHERO2", 2, FPS, n_hero, len(h_payload), 0))
        f.write(h_comp)
    log(f"Wrote avm_hero_24fps.bin: {len(h_comp)/(1024*1024):.2f} MB ({n_hero} frames, {hero_holds} holds)")

    # Write 7 stage group banks (AVMSTG03)
    for gid, gs, ge in GROUPS:
        recs = group_stage_records[gid]
        gn = len(recs)
        offs = []
        cur = gn * 4
        for r in recs:
            offs.append(cur)
            cur += len(r)
        pl = struct.pack(f"<{gn}I", *offs) + b"".join(recs)
        cp = zlib.compress(pl, level=6)
        sp = os.path.join(OUT_DIR, f"avm_stage_{gid}_24fps.bin")
        with open(sp, "wb") as f:
            f.write(struct.pack("<8sHHIIII", b"AVMSTG03", 3, FPS, gs, gn, len(pl), 0))
            f.write(cp)
        log(f"Wrote avm_stage_{gid}_24fps.bin: {len(cp)/(1024*1024):.2f} MB (frames {gs}..{gs + gn - 1})")

    log(f"Summary: deocc={deocc_count}, bg_holds={bg_holds}, vec_holds={vec_holds}, hero_holds={hero_holds}")

    # Build 18-timestamp QA diagnostic sheet covering Acts IV-XV
    log("Generating colab_full_v3_qa18.png...")
    tw, th = 426, 240
    sheet = Image.new("RGB", (tw * 3, th * len(QA_TIMES)), (16, 16, 20))
    for row, qt in enumerate(QA_TIMES):
        fi = int(round(qt * FPS))
        ref_im = Image.fromarray(qa_ref_imgs[fi]).resize((tw, th), Image.BILINEAR) if fi in qa_ref_imgs else Image.new("RGB", (tw, th))
        sheet.paste(ref_im, (0, row * th))

        # Reconstruct stage (bg80 bilinear + multi-band vector mesh)
        if fi in qa_stage_debug and qa_stage_debug[fi] is not None:
            b80, sv, ss, st = qa_stage_debug[fi]
            bg_img = Image.fromarray(b80, mode="L").resize((W, H), Image.BILINEAR).convert("RGBA")
            ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            dov = ImageDraw.Draw(ov)
            for i0, i1, i2 in st:
                sh_b = int(ss[i0])
                is_dk = (sh_b & 0x80) != 0
                al = int(round(float(sh_b & 0x7F) / 127.0 * 255.0))
                col = (0, 0, 0, al) if is_dk else (255, 255, 255, al)
                dov.polygon([(float(sv[i0, 0]), float(sv[i0, 1])),
                             (float(sv[i1, 0]), float(sv[i1, 1])),
                             (float(sv[i2, 0]), float(sv[i2, 1]))], fill=col)
            stage_rgb = Image.alpha_composite(bg_img, ov).convert("RGB")
        else:
            stage_rgb = Image.new("RGB", (W, H), (0, 0, 0))

        p_orig = stage_rgb.copy()
        p_ast = stage_rgb.copy()
        if fi in qa_hero_debug and qa_hero_debug[fi] is not None:
            hinfo, branches, hv, ht, lbg = qa_hero_debug[fi]
            do = ImageDraw.Draw(p_orig)
            for i0, i1, i2 in ht:
                do.polygon([(float(hv[i0, 0]), float(hv[i0, 1])),
                            (float(hv[i1, 0]), float(hv[i1, 1])),
                            (float(hv[i2, 0]), float(hv[i2, 1]))], fill=(255, 110, 0))
            da = ImageDraw.Draw(p_ast)
            hx, hy_c, hrx, hry, hang, sw, _ = hinfo
            hx, hy_c, hrx, hry, sw = float(hx), float(hy_c), float(hrx), float(hry), float(sw)
            inv = lbg >= 135
            fg_c = (14, 16, 24) if inv else (248, 250, 255)
            gd_c = (188, 132, 40) if inv else (242, 210, 155)
            for br in branches:
                pts = br["pts"]
                for pi in range(len(pts) - 1):
                    wpx = max(2, int(round(float(pts[pi][2]) + float(pts[pi + 1][2]))))
                    da.line([(float(pts[pi][0]), float(pts[pi][1])), (float(pts[pi + 1][0]), float(pts[pi + 1][1]))], fill=fg_c, width=wpx)
            da.ellipse([hx - hrx, hy_c - hry, hx + hrx, hy_c + hry], outline=gd_c, width=max(2, int(round(sw * 0.65))))
            da.ellipse([hx - 3, hy_c - 3, hx + 3, hy_c + 3], fill=gd_c)

        sheet.paste(p_orig.resize((tw, th), Image.BILINEAR), (tw, row * th))
        sheet.paste(p_ast.resize((tw, th), Image.BILINEAR), (tw * 2, row * th))
        dr = ImageDraw.Draw(sheet)
        dr.text((8, row * th + 6), f"REF {int(qt)//60:02d}:{int(qt)%60:02d}", fill=(255, 100, 100))
        dr.text((tw + 8, row * th + 6), f"STAGE+ORIG {int(qt)//60:02d}:{int(qt)%60:02d}", fill=(100, 255, 120))
        dr.text((tw * 2 + 8, row * th + 6), f"STAGE+ASTRO {int(qt)//60:02d}:{int(qt)%60:02d}", fill=(242, 210, 155))

    sheet.save(os.path.join(OUT_DIR, "colab_full_v3_qa18.png"))
    log(f"ALL FULL 14m02s EXTRACTIONS COMPLETE in {time.time() - t_start:.1f}s!")


if __name__ == "__main__":
    main()
