#!/usr/bin/env python3
"""Colab GPU (L4/T4) 24 FPS Hero Motion-Capture + World Telemetry Extractor for Animation_vs_Math.mp4.

Extracts all 20,208 frames (0.000s .. 842.000s @ exact 24.000 FPS):
  1. avm_hero_mocap.bin  : zlib-compressed exact 12-joint 2D skeleton + head_r + ink_invert + flags + bg_luma + horizon_y
  2. avm_world_telemetry.json : shot cuts, whiteout intervals, per-0.5s math bounding boxes & circle estimates
  3. colab_mocap_qa36.png : visual overlay verification across all 36 QA timestamps
"""
import json
import math
import os
import struct
import subprocess
import time
import zlib
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw
import torch
import torch.nn.functional as F

REF_VIDEO = "/Animation_vs_Math.mp4" if os.path.exists("/Animation_vs_Math.mp4") else "Animation_vs_Math.mp4"
OUT_BIN = "/content/avm_hero_mocap.bin"
OUT_JSON = "/content/avm_world_telemetry.json"
OUT_QA = "/content/colab_mocap_qa36.png"

FPS = 24
DURATION = 842.0
NUM_FRAMES = int(round(DURATION * FPS))  # 20,208 frames
W, H = 1280, 720
GRID_N = 64

QA_TIMESTAMPS = [
    5.0, 12.0, 37.0, 62.0, 100.0, 112.0,
    150.0, 162.0, 187.0, 225.0, 250.0, 295.0,
    325.0, 340.0, 375.0, 400.0, 425.0, 455.0,
    487.0, 500.0, 512.0, 550.0, 600.0, 637.0,
    662.0, 675.0, 687.0, 700.0, 712.0, 732.0,
    750.0, 762.0, 775.0, 787.0, 812.0, 828.0,
]


def extract_frame_features(img_rgb: np.ndarray, idx: int):
    """Fast CPU extraction of orange mask, head circle, normalized 64x64 body grid + DT, bg_luma, horizon_y."""
    # Downsample 2x (640x360) for global stats & fast initial mask search
    small = img_rgb[::2, ::2].astype(np.float32) / 255.0
    sr, sg, sb = small[:, :, 0], small[:, :, 1], small[:, :, 2]
    schroma = sr - sb
    shue = (sg - sb) / np.maximum(schroma, 1e-4)
    smask = (sr > 0.34) & (schroma > 0.22) & (sr > sg + 0.05) & (sg >= sb - 0.03) & (shue < 0.72)

    luma_small = (0.299 * sr + 0.587 * sg + 0.114 * sb)
    bg_luma = float(luma_small.mean())
    is_whiteout = bg_luma > 0.55

    # Small histogram signature for scene-cut detection (8x4 grid mean luma)
    sig = luma_small.reshape(4, 90, 8, 80).mean(axis=(1, 3)).astype(np.float32)

    # Detect floor horizon on dark frames (vertical luminance profile of left/right borders)
    horizon_y = 518
    if not is_whiteout and bg_luma < 0.25:
        # Median across x to ignore bright white math glyphs
        row_med = np.median(luma_small, axis=1)
        # Floor gradient starts where row_med rises above 0.015 in lower half
        low_rows = np.where(row_med[160:] > 0.018)[0]
        if len(low_rows) > 0:
            horizon_y = int((160 + low_rows[0]) * 2)

    # Non-orange foreground math bbox (every 12 frames = 0.5s)
    math_info = None
    if idx % 12 == 0:
        if is_whiteout:
            fmask = (luma_small < 0.70) & (~smask)
        else:
            fmask = (luma_small > 0.35) & (~smask)
        fy, fx = np.where(fmask)
        if len(fx) > 15:
            math_info = [
                int(fx.min() * 2), int(fy.min() * 2),
                int(fx.max() * 2), int(fy.max() * 2),
                int(len(fx))
            ]

    if int(smask.sum()) < 4:
        return {
            "visible": False, "bg_luma": bg_luma, "is_whiteout": is_whiteout,
            "horizon_y": horizon_y, "sig": sig, "math_info": math_info,
        }

    # Find bbox in 640x360 and crop full-res 1280x720 ROI with padding!
    sys_, sxs_ = np.where(smask)
    ry0 = max(0, int(sys_.min()) * 2 - 28)
    ry1 = min(H, int(sys_.max()) * 2 + 30)
    rx0 = max(0, int(sxs_.min()) * 2 - 28)
    rx1 = min(W, int(sxs_.max()) * 2 + 30)

    roi = img_rgb[ry0:ry1, rx0:rx1].astype(np.float32) / 255.0
    r, g, b = roi[:, :, 0], roi[:, :, 1], roi[:, :, 2]
    chroma = r - b
    hue = (g - b) / np.maximum(chroma, 1e-4)
    mask = (r > 0.34) & (chroma > 0.22) & (r > g + 0.05) & (g >= b - 0.03) & (hue < 0.72)

    if int(mask.sum()) < 14:
        return {
            "visible": False, "bg_luma": bg_luma, "is_whiteout": is_whiteout,
            "horizon_y": horizon_y, "sig": sig, "math_info": math_info,
        }

    lbl, ncomp = ndimage.label(mask)
    sizes = ndimage.sum(mask, lbl, range(1, ncomp + 1))
    main_idx = int(np.argmax(sizes)) + 1
    main_mask = (lbl == main_idx)
    ys, xs = np.where(main_mask)
    cy_m, cx_m = ys.mean(), xs.mean()
    span_m = max(ys.max() - ys.min(), xs.max() - xs.min(), 18.0)

    keep = np.zeros_like(mask)
    for ci in range(1, ncomp + 1):
        if sizes[ci - 1] < 5:
            continue
        cm = (lbl == ci)
        cyi, cxi = np.where(cm)
        if np.hypot(cyi.mean() - cy_m, cxi.mean() - cx_m) < span_m * 1.15:
            keep |= cm
    mask = keep

    # Local background luma around hero -> exact ink_invert
    bg_px = ~mask
    if bg_px.sum() > 20:
        local_luma = float(roi.mean(axis=2)[bg_px].mean())
    else:
        local_luma = bg_luma
    ink_invert = float(np.clip((local_luma - 0.35) / 0.40, 0.0, 1.0))

    ys, xs = np.where(mask)
    bbox_h = max(float(ys.max() - ys.min()), float(xs.max() - xs.min()), 10.0)
    dt_mask = ndimage.distance_transform_edt(mask)
    stroke_r = float(np.percentile(dt_mask[mask], 80)) if mask.sum() > 20 else 2.0

    filled = ndimage.binary_fill_holes(mask)
    holes = filled & (~mask)
    hlbl, nh = ndimage.label(holes)

    best_head = None
    best_hole_mask = None
    best_score = -1e9
    has_hole = False

    if nh > 0:
        for hi in range(1, nh + 1):
            hm = (hlbl == hi)
            area = float(hm.sum())
            if area < 4.0:
                continue
            hys, hxs = np.where(hm)
            hw = float(hxs.max() - hxs.min() + 1)
            hh = float(hys.max() - hys.min() + 1)
            aspect = min(hw, hh) / max(hw, hh)
            perim = float((hm ^ ndimage.binary_erosion(hm)).sum())
            circ = (4.0 * np.pi * area) / max(perim * perim, 1.0)
            r_inner = math.sqrt(area / math.pi)
            r_outer = r_inner + stroke_r * 1.35
            rel_r = r_outer / max(bbox_h, 1.0)
            size_ok = 1.0 if (0.055 <= rel_r <= 0.48) else 0.22
            score = (circ * 2.2 + aspect * 1.8) * size_ok * math.log1p(area)
            if score > best_score and circ > 0.42 and aspect > 0.52:
                best_score = score
                best_head = (float(hxs.mean()), float(hys.mean()), float(r_outer), float(stroke_r))
                best_hole_mask = hm
                has_hole = True

    if best_head is None:
        dt_fill = ndimage.distance_transform_edt(filled)
        py, px = np.unravel_index(np.argmax(dt_fill), dt_fill.shape)
        r_est = max(2.8, float(dt_fill[py, px]))
        best_head = (float(px), float(py), r_est, max(1.4, stroke_r))

    hx_loc, hy_loc, hr, sr = best_head
    if best_hole_mask is not None:
        dil_iters = max(2, int(math.ceil(sr * 2.45)))
        head_excl = ndimage.binary_dilation(best_hole_mask, iterations=dil_iters)
    else:
        rh, rw = mask.shape
        yy, xx = np.ogrid[:rh, :rw]
        head_excl = ((xx - hx_loc) ** 2 + (yy - hy_loc) ** 2) <= (hr * 1.28) ** 2

    body_loc = mask & (~head_excl)
    if body_loc.sum() < 5:
        body_loc = mask

    cx_loc = 0.5 * (xs.min() + xs.max())
    cy_loc = 0.5 * (ys.min() + ys.max())
    half_box = max(xs.max() - xs.min(), ys.max() - ys.min(), hr * 6.0) * 0.62

    gx = np.linspace(cx_loc - half_box, cx_loc + half_box, GRID_N, dtype=np.float32)
    gy = np.linspace(cy_loc - half_box, cy_loc + half_box, GRID_N, dtype=np.float32)
    GXX, GYY = np.meshgrid(gx, gy)

    rh, rw = mask.shape
    sxi = np.clip(np.round(GXX).astype(np.int32), 0, rw - 1)
    syi = np.clip(np.round(GYY).astype(np.int32), 0, rh - 1)
    in_b = (GXX >= 0) & (GXX < rw) & (GYY >= 0) & (GYY < rh)
    body_grid = (body_loc[syi, sxi] & in_b).astype(np.float32)

    nx = (GXX - hx_loc) / max(hr, 1.0)
    ny = (GYY - hy_loc) / max(hr, 1.0)
    dist_h = np.hypot(nx, ny)

    if body_grid.sum() > 2:
        dt_out = ndimage.distance_transform_edt(body_grid < 0.5).astype(np.float32) * (2.0 * half_box / GRID_N / max(hr, 1.0))
        annulus = (body_grid > 0.5) & (dist_h < 2.2)
        if annulus.sum() >= 3:
            init_ang = float(math.atan2(float(ny[annulus].mean()), float(nx[annulus].mean())))
        else:
            init_ang = float(math.atan2(float((ny * body_grid).sum()), float((nx * body_grid).sum())))
    else:
        dt_out = np.zeros((GRID_N, GRID_N), dtype=np.float32)
        init_ang = math.pi * 0.5

    # Subsample up to 160 positive body points in normalized hr coordinates for ultra-fast GPU Chamfer!
    py_idx, px_idx = np.where(body_grid > 0.5)
    n_pos = len(px_idx)
    pos_pts = np.zeros((160, 2), dtype=np.float32)
    pos_cnt = 0
    if n_pos > 0:
        if n_pos <= 160:
            pos_pts[:n_pos, 0] = nx[py_idx, px_idx]
            pos_pts[:n_pos, 1] = ny[py_idx, px_idx]
            pos_cnt = n_pos
        else:
            sel = np.linspace(0, n_pos - 1, 160).astype(np.int32)
            pos_pts[:, 0] = nx[py_idx[sel], px_idx[sel]]
            pos_pts[:, 1] = ny[py_idx[sel], px_idx[sel]]
            pos_cnt = 160

    return {
        "visible": True,
        "has_hole": has_hole,
        "hx": float(hx_loc + rx0),
        "hy": float(hy_loc + ry0),
        "hr": float(hr),
        "cx": float(cx_loc + rx0),
        "cy": float(cy_loc + ry0),
        "half_box": float(half_box),
        "ink_invert": ink_invert,
        "bg_luma": bg_luma,
        "is_whiteout": is_whiteout,
        "horizon_y": horizon_y,
        "init_ang": init_ang,
        "dt_out": dt_out,
        "pos_pts": pos_pts,
        "pos_cnt": pos_cnt,
        "sig": sig,
        "math_info": math_info,
    }


def optimize_shot_gpu(shot_feats: list, device: torch.device):
    """Two-pass GPU optimization on an entire continuous shot:
       Pass 1: 4-seed parallel fit per frame (90 steps) -> best global pose per frame
       Pass 2: Joint temporal sequence polish across the shot (55 steps) -> butter-smooth 24 FPS motion!
    """
    T = len(shot_feats)
    if T == 0:
        return np.zeros((0, 11, 2), dtype=np.float32)

    dt_all = torch.tensor(np.stack([f["dt_out"] for f in shot_feats], axis=0), dtype=torch.float32, device=device)  # (T, G, G)
    pos_all = torch.tensor(np.stack([f["pos_pts"] for f in shot_feats], axis=0), dtype=torch.float32, device=device)  # (T, 160, 2)
    pos_cnt = torch.tensor([f["pos_cnt"] for f in shot_feats], dtype=torch.float32, device=device)  # (T,)
    pos_valid = (torch.arange(160, device=device).view(1, 160) < pos_cnt.view(T, 1)).float()  # (T, 160)

    hx = torch.tensor([f["hx"] for f in shot_feats], dtype=torch.float32, device=device)
    hy = torch.tensor([f["hy"] for f in shot_feats], dtype=torch.float32, device=device)
    hr = torch.tensor([max(f["hr"], 1.5) for f in shot_feats], dtype=torch.float32, device=device)
    cx = torch.tensor([f["cx"] for f in shot_feats], dtype=torch.float32, device=device)
    cy = torch.tensor([f["cy"] for f in shot_feats], dtype=torch.float32, device=device)
    hb = torch.tensor([f["half_box"] for f in shot_feats], dtype=torch.float32, device=device)
    init_ang = torch.tensor([f["init_ang"] for f in shot_feats], dtype=torch.float32, device=device)

    u_samp = torch.linspace(0.12, 1.0, 5, device=device).view(1, 1, 5, 1)

    def build_joints(angles, lengths):
        # angles: (N, 10), lengths: (N, 9)
        def unit(a):
            return torch.stack([torch.cos(a), torch.sin(a)], dim=-1)
        neck = unit(angles[:, 0]) * 1.02
        lt = torch.clamp(lengths[:, 0:1], 1.25, 3.15)
        hip = neck + unit(angles[:, 1]) * lt
        sh = neck + (hip - neck) * 0.16
        la = torch.clamp(lengths[:, 1:5], 0.65, 2.25)
        ll = torch.clamp(lengths[:, 5:9], 0.72, 2.40)

        el_f = sh + unit(angles[:, 2]) * la[:, 0:1]
        tp_f = el_f + unit(angles[:, 3]) * la[:, 1:2]
        el_b = sh + unit(angles[:, 4]) * la[:, 2:3]
        tp_b = el_b + unit(angles[:, 5]) * la[:, 3:4]
        kn_f = hip + unit(angles[:, 6]) * ll[:, 0:1]
        ft_f = kn_f + unit(angles[:, 7]) * ll[:, 1:2]
        kn_b = hip + unit(angles[:, 8]) * ll[:, 2:3]
        ft_b = kn_b + unit(angles[:, 9]) * ll[:, 3:4]

        p0s = torch.stack([neck, sh, el_f, sh, el_b, hip, kn_f, hip, kn_b], dim=1)
        p1s = torch.stack([hip, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b], dim=1)
        joints = torch.stack([neck, hip, sh, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b], dim=1)
        return p0s, p1s, joints

    def eval_data_terms(p0s, p1s, joints, dt_b, pos_b, pval_b, hx_b, hy_b, hr_b, cx_b, cy_b, hb_b, iang_b, angles, lengths, use_repul=True):
        ab = p1s - p0s  # (N, 9, 2)
        ab2 = (ab * ab).sum(dim=-1).clamp(min=1e-5)

        # Recall Chamfer: pos_b (N, 160, 2) -> p0s (N, 9, 2)
        diff_k = pos_b.unsqueeze(2) - p0s.unsqueeze(1)  # (N, 160, 9, 2)
        tk = ((diff_k * ab.unsqueeze(1)).sum(dim=-1) / ab2.unsqueeze(1)).clamp(0.0, 1.0)
        cl_k = p0s.unsqueeze(1) + tk.unsqueeze(-1) * ab.unsqueeze(1)
        d_k = torch.sqrt(((pos_b.unsqueeze(2) - cl_k) ** 2).sum(dim=-1).min(dim=-1).values + 1e-5)  # (N, 160)
        denom = pval_b.sum(dim=1).clamp(min=1.0)
        chamfer_cov = ((d_k ** 2) * pval_b).sum(dim=1) / denom + 0.35 * (d_k * pval_b).sum(dim=1) / denom

        # Precision Chamfer via grid_sample
        bone_pts = p0s.unsqueeze(2) + u_samp * ab.unsqueeze(2)  # (N, 9, 5, 2)
        norm_gx = (bone_pts[:, :, :, 0] * hr_b.view(-1, 1, 1) + hx_b.view(-1, 1, 1) - (cx_b - hb_b).view(-1, 1, 1)) / (2.0 * hb_b.view(-1, 1, 1)) * 2.0 - 1.0
        norm_gy = (bone_pts[:, :, :, 1] * hr_b.view(-1, 1, 1) + hy_b.view(-1, 1, 1) - (cy_b - hb_b).view(-1, 1, 1)) / (2.0 * hb_b.view(-1, 1, 1)) * 2.0 - 1.0
        g_in = torch.stack([norm_gx, norm_gy], dim=-1)
        dt_samp = F.grid_sample(dt_b.unsqueeze(1), g_in, align_corners=True, padding_mode="border")
        chamfer_prec = (dt_samp ** 2).mean(dim=(1, 2, 3)) + 0.25 * dt_samp.abs().mean(dim=(1, 2, 3))

        neck_align = (1.0 - torch.cos(angles[:, 0] - iang_b)) * 1.60 + (1.0 - torch.cos(angles[:, 0] - angles[:, 1])) * 0.45
        hip_r = torch.sqrt((joints[:, 1] ** 2).sum(dim=-1) + 1e-5)
        hip_out = F.relu(1.65 - hip_r) ** 2 * 2.5
        prior = (
            neck_align + hip_out
            + 0.08 * (lengths[:, 0] - 2.10) ** 2
            + 0.06 * ((lengths[:, 1:5] - 1.32) ** 2).mean(dim=1)
            + 0.06 * ((lengths[:, 5:9] - 1.52) ** 2).mean(dim=1)
        )
        loss = chamfer_cov * 2.8 + chamfer_prec * 1.45 + prior
        if use_repul:
            tp_f, tp_b = joints[:, 4], joints[:, 6]
            ft_f, ft_b = joints[:, 8], joints[:, 10]
            el_f, el_b = joints[:, 3], joints[:, 5]
            kn_f, kn_b = joints[:, 7], joints[:, 9]
            arm_sep = torch.exp(-((tp_f - tp_b) ** 2).sum(dim=-1) / 0.85) + 0.5 * torch.exp(-((el_f - el_b) ** 2).sum(dim=-1) / 0.45)
            leg_sep = torch.exp(-((ft_f - ft_b) ** 2).sum(dim=-1) / 0.85) + 0.5 * torch.exp(-((kn_f - kn_b) ** 2).sum(dim=-1) / 0.45)
            loss = loss + (arm_sep + leg_sep) * (0.14 + 0.45 * chamfer_cov.detach().clamp(max=1.0))
        return loss, chamfer_cov * 2.5 + chamfer_prec * 1.5

    # ---- PASS 1: 4-seed independent fit (chunked by 128 frames for GPU memory efficiency) ----
    seed_cfg = torch.tensor([
        [0.0, 0.0, -1.15, -0.75, +1.15, +0.75, -0.55, -0.20, +0.55, +0.20],
        [0.0, 0.0, +1.15, +0.75, -1.15, -0.75, +0.55, +0.20, -0.55, -0.20],
        [0.0, 0.0, -2.10, -1.60, +0.85, +0.55, -0.85, +0.35, +0.45, +0.80],
        [0.0, 0.0, +2.10, +1.60, -0.85, -0.55, +0.85, -0.35, -0.45, -0.80],
    ], dtype=torch.float32, device=device)

    best_angles = torch.zeros((T, 10), dtype=torch.float32, device=device)
    best_lengths = torch.zeros((T, 9), dtype=torch.float32, device=device)

    CHUNK = 128
    for c0 in range(0, T, CHUNK):
        c1 = min(T, c0 + CHUNK)
        M = c1 - c0
        B = 4
        ang = (init_ang[c0:c1].view(M, 1, 1) + seed_cfg.view(1, B, 10)).reshape(M * B, 10).clone().detach().requires_grad_(True)
        lng = torch.tensor([2.10, 1.32, 1.32, 1.32, 1.32, 1.52, 1.52, 1.52, 1.52], dtype=torch.float32, device=device).view(1, 9).repeat(M * B, 1).clone().detach().requires_grad_(True)

        dt_b = dt_all[c0:c1].repeat_interleave(B, dim=0)
        pos_b = pos_all[c0:c1].repeat_interleave(B, dim=0)
        pval_b = pos_valid[c0:c1].repeat_interleave(B, dim=0)
        hx_b = hx[c0:c1].repeat_interleave(B, dim=0)
        hy_b = hy[c0:c1].repeat_interleave(B, dim=0)
        hr_b = hr[c0:c1].repeat_interleave(B, dim=0)
        cx_b = cx[c0:c1].repeat_interleave(B, dim=0)
        cy_b = cy[c0:c1].repeat_interleave(B, dim=0)
        hb_b = hb[c0:c1].repeat_interleave(B, dim=0)
        iang_b = init_ang[c0:c1].repeat_interleave(B, dim=0)

        opt = torch.optim.Adam([ang, lng], lr=0.16)
        sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=95, eta_min=0.015)
        for _ in range(95):
            opt.zero_grad()
            p0s, p1s, joints = build_joints(ang, lng)
            loss, _ = eval_data_terms(p0s, p1s, joints, dt_b, pos_b, pval_b, hx_b, hy_b, hr_b, cx_b, cy_b, hb_b, iang_b, ang, lng, True)
            loss.sum().backward()
            opt.step()
            sched.step()

        with torch.no_grad():
            p0s, p1s, joints = build_joints(ang, lng)
            _, score = eval_data_terms(p0s, p1s, joints, dt_b, pos_b, pval_b, hx_b, hy_b, hr_b, cx_b, cy_b, hb_b, iang_b, ang, lng, False)
            score_m = score.view(M, B)
            win = torch.argmin(score_m, dim=1)
            ang_m = ang.view(M, B, 10)
            lng_m = lng.view(M, B, 9)
            idx_m = torch.arange(M, device=device)
            best_angles[c0:c1] = ang_m[idx_m, win]
            best_lengths[c0:c1] = lng_m[idx_m, win]

    # ---- PASS 1.5: Temporal Front/Back Arm & Leg Assignment Consistency across the shot ----
    with torch.no_grad():
        _, _, j_pass1 = build_joints(best_angles, best_lengths)  # (T, 11, 2)
        for ti in range(1, T):
            # Check if swapping F/B arm reduces joint jump from ti-1!
            prev_af = j_pass1[ti - 1, 3:5]  # el_f, tp_f
            prev_ab = j_pass1[ti - 1, 5:7]
            cur_af = j_pass1[ti, 3:5]
            cur_ab = j_pass1[ti, 5:7]
            cost_keep = ((cur_af - prev_af) ** 2).sum() + ((cur_ab - prev_ab) ** 2).sum()
            cost_swap = ((cur_ab - prev_af) ** 2).sum() + ((cur_af - prev_ab) ** 2).sum()
            if cost_swap < cost_keep * 0.88:
                best_angles[ti, [2, 3, 4, 5]] = best_angles[ti, [4, 5, 2, 3]].clone()
                best_lengths[ti, [1, 2, 3, 4]] = best_lengths[ti, [3, 4, 1, 2]].clone()
                j_pass1[ti, 3:5], j_pass1[ti, 5:7] = cur_ab.clone(), cur_af.clone()

            # Check if swapping F/B leg reduces joint jump from ti-1!
            prev_lf = j_pass1[ti - 1, 7:9]
            prev_lb = j_pass1[ti - 1, 9:11]
            cur_lf = j_pass1[ti, 7:9]
            cur_lb = j_pass1[ti, 9:11]
            cost_keep = ((cur_lf - prev_lf) ** 2).sum() + ((cur_lb - prev_lb) ** 2).sum()
            cost_swap = ((cur_lb - prev_lf) ** 2).sum() + ((cur_lf - prev_lb) ** 2).sum()
            if cost_swap < cost_keep * 0.88:
                best_angles[ti, [6, 7, 8, 9]] = best_angles[ti, [8, 9, 6, 7]].clone()
                best_lengths[ti, [5, 6, 7, 8]] = best_lengths[ti, [7, 8, 5, 6]].clone()
                j_pass1[ti, 7:9], j_pass1[ti, 9:11] = cur_lb.clone(), cur_lf.clone()

    # ---- PASS 2: Joint Temporal Polish across the shot (eliminates jitter & bridges 1-2 frame glitches!) ----
    if T >= 3:
        ang_s = best_angles.clone().detach().requires_grad_(True)
        lng_s = best_lengths.clone().detach().requires_grad_(True)
        opt2 = torch.optim.Adam([ang_s, lng_s], lr=0.045)
        sched2 = torch.optim.lr_scheduler.CosineAnnealingLR(opt2, T_max=55, eta_min=0.005)
        for _ in range(55):
            opt2.zero_grad()
            p0s, p1s, joints = build_joints(ang_s, lng_s)
            data_loss, _ = eval_data_terms(p0s, p1s, joints, dt_all, pos_all, pos_valid, hx, hy, hr, cx, cy, hb, init_ang, ang_s, lng_s, False)
            # Temporal smoothness in world-normalized joint space!
            vel = joints[1:] - joints[:-1]
            acc = joints[2:] - 2.0 * joints[1:-1] + joints[:-2]
            temp_loss = 0.22 * (vel ** 2).mean(dim=(1, 2)).sum() + 0.42 * (acc ** 2).mean(dim=(1, 2)).sum()
            (data_loss.sum() + temp_loss).backward()
            opt2.step()
            sched2.step()
        best_angles = ang_s.detach()
        best_lengths = lng_s.detach()

    with torch.no_grad():
        _, _, joints_norm = build_joints(best_angles, best_lengths)  # (T, 11, 2)
        joints_world = joints_norm * hr.view(T, 1, 1) + torch.stack([hx, hy], dim=-1).view(T, 1, 2)
        return joints_world.cpu().numpy()


def main():
    t0_all = time.time()
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"Device: {device}, extracting {NUM_FRAMES} frames @ {FPS} FPS from {REF_VIDEO}...", flush=True)

    # 1. Decode all 20,208 frames via ffmpeg pipe and extract CPU features in parallel!
    cmd = [
        "ffmpeg", "-v", "error", "-i", REF_VIDEO,
        "-vf", f"fps={FPS},scale={W}:{H}",
        "-frames:v", str(NUM_FRAMES),
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, bufsize=W * H * 3 * 4)
    frame_bytes = W * H * 3

    qa_frame_indices = {int(round(ts * FPS)): ts for ts in QA_TIMESTAMPS}
    qa_images = {}

    feats = [None] * NUM_FRAMES
    pool = ThreadPoolExecutor(max_workers=os.cpu_count() or 4)
    pending = []

    for idx in range(NUM_FRAMES):
        raw = proc.stdout.read(frame_bytes)
        if len(raw) < frame_bytes:
            break
        img = np.frombuffer(raw, dtype=np.uint8).reshape((H, W, 3)).copy()
        if idx in qa_frame_indices:
            qa_images[idx] = img.copy()
        pending.append((idx, pool.submit(extract_frame_features, img, idx)))

        # Drain in batches of 64 to cap RAM usage!
        if len(pending) >= 64:
            for pi, fut in pending:
                feats[pi] = fut.result()
            pending.clear()
            if (idx + 1) % 2000 == 0:
                print(f"  Decoded & segmented {idx + 1}/{NUM_FRAMES} frames ({time.time() - t0_all:.1f}s)...", flush=True)

    for pi, fut in pending:
        feats[pi] = fut.result()
    pool.shutdown()
    proc.wait()

    # Fill any trailing frames if video ended 1-2 frames early
    valid_n = sum(1 for f in feats if f is not None)
    for idx in range(valid_n, NUM_FRAMES):
        feats[idx] = feats[valid_n - 1]
    print(f"Stage 1 CPU feature extraction done in {time.time() - t0_all:.1f}s!", flush=True)

    # 2. Detect hard scene cuts + split into continuous visible hero shots!
    cuts = [False] * NUM_FRAMES
    cut_times = []
    for i in range(1, NUM_FRAMES):
        diff = float(np.abs(feats[i]["sig"] - feats[i - 1]["sig"]).mean())
        if diff > 0.14:
            cuts[i] = True
            cut_times.append(round(i / float(FPS), 3))
        elif feats[i]["visible"] and feats[i - 1]["visible"]:
            # Also treat huge instant head jump or scale jump as a shot cut!
            dh = math.hypot(feats[i]["hx"] - feats[i - 1]["hx"], feats[i]["hy"] - feats[i - 1]["hy"])
            dr = abs(feats[i]["hr"] - feats[i - 1]["hr"]) / max(feats[i - 1]["hr"], 5.0)
            if dh > max(160.0, feats[i - 1]["hr"] * 5.0) or dr > 0.55:
                cuts[i] = True

    # Group consecutive visible frames within same shot (cap shot length at 360 frames = 15s for GPU RAM!)
    shots = []
    cur_shot = []
    for i in range(NUM_FRAMES):
        if feats[i]["visible"] and not cuts[i] and len(cur_shot) < 360:
            cur_shot.append(i)
        else:
            if cur_shot:
                shots.append(cur_shot)
                cur_shot = []
            if feats[i]["visible"]:
                cur_shot = [i]
    if cur_shot:
        shots.append(cur_shot)

    print(f"Detected {len(cut_times)} visual cuts, {len(shots)} continuous hero shots ({sum(len(s) for s in shots)} visible frames).", flush=True)

    # Smooth head (hx, hy, hr) mildly within each shot to kill 1-frame head-hole occlusion spikes!
    for sh in shots:
        if len(sh) >= 5:
            hxs = np.array([feats[i]["hx"] for i in sh], dtype=np.float32)
            hys = np.array([feats[i]["hy"] for i in sh], dtype=np.float32)
            hrs = np.array([feats[i]["hr"] for i in sh], dtype=np.float32)
            holes = np.array([feats[i]["has_hole"] for i in sh], dtype=bool)
            # Median filter hr over 5 frames to eliminate sudden hole-loss spikes
            hrs_med = ndimage.median_filter(hrs, size=5, mode="nearest")
            # For frames where hole detection failed, replace hr with median & blend hx/hy
            for k, i in enumerate(sh):
                if not holes[k] or abs(hrs[k] - hrs_med[k]) > hrs_med[k] * 0.28:
                    feats[i]["hr"] = float(hrs_med[k])

    # 3. GPU Batched Differentiable 16-Joint Tracking across ALL shots!
    t_gpu0 = time.time()
    all_joints = np.zeros((NUM_FRAMES, 12, 2), dtype=np.float32)  # [head, neck, hip, sh, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b]

    for si, sh in enumerate(shots):
        s_feats = [feats[i] for i in sh]
        j11 = optimize_shot_gpu(s_feats, device)  # (T, 11, 2)
        for k, fi in enumerate(sh):
            all_joints[fi, 0, 0] = feats[fi]["hx"]
            all_joints[fi, 0, 1] = feats[fi]["hy"]
            all_joints[fi, 1:, :] = j11[k]
        if (si + 1) % 30 == 0 or si == len(shots) - 1:
            print(f"  GPU tracked shot {si + 1}/{len(shots)} ({time.time() - t_gpu0:.1f}s)...", flush=True)

    # 4. Pack compact binary avm_hero_mocap.bin (zlib-compressed!)
    # Header: 8s magic "AVMMOCAP", H version=2, H fps=24, I num_frames
    # Per frame (55 bytes):
    #   B flags (bit0=vis, bit1=cut, bit2=whiteout)
    #   B ink_invert_u8
    #   B bg_luma_u8
    #   h horizon_y
    #   h head_r_x10
    #   24h (12 joints * x,y * 4) -> total 3 + 4 + 48 = 55 bytes/frame
    buf = bytearray()
    for i in range(NUM_FRAMES):
        f = feats[i]
        fl = (1 if f["visible"] else 0) | (2 if cuts[i] else 0) | (4 if f["is_whiteout"] else 0)
        inv_u8 = int(round(np.clip(f.get("ink_invert", 0.0), 0.0, 1.0) * 255.0))
        luma_u8 = int(round(np.clip(f["bg_luma"], 0.0, 1.0) * 255.0))
        hor_y = int(np.clip(f["horizon_y"], 0, 720))
        hr10 = int(round(np.clip(f.get("hr", 0.0), 0.0, 3000.0) * 10.0))
        j_flat = []
        for ji in range(12):
            jx = int(round(np.clip(all_joints[i, ji, 0], -8000.0, 8000.0) * 4.0))
            jy = int(round(np.clip(all_joints[i, ji, 1], -8000.0, 8000.0) * 4.0))
            j_flat.append(jx)
            j_flat.append(jy)
        buf.extend(struct.pack("<BBBhh24h", fl, inv_u8, luma_u8, hor_y, hr10, *j_flat))

    comp = zlib.compress(bytes(buf), level=9)
    with open(OUT_BIN, "wb") as fh:
        fh.write(struct.pack("<8sHHII", b"AVMMOCAP", 2, FPS, NUM_FRAMES, len(buf)))
        fh.write(comp)
    print(f"Saved {OUT_BIN}: raw={len(buf)} B -> compressed={len(comp)} B ({len(comp)/1024.0:.1f} KB)", flush=True)

    # 5. Export world telemetry JSON (every 0.5s + all scene cuts)
    samples = []
    for i in range(0, NUM_FRAMES, 12):
        f = feats[i]
        rec = {
            "t": round(i / float(FPS), 2),
            "vis": bool(f["visible"]),
            "wo": bool(f["is_whiteout"]),
            "luma": round(f["bg_luma"], 3),
            "hy": int(f["horizon_y"]),
            "math": f["math_info"],
        }
        if f["visible"]:
            rec["hero"] = [
                round(float(all_joints[i, 0, 0]), 1),
                round(float(all_joints[i, 0, 1]), 1),
                round(float(f["hr"]), 1),
                round(float(all_joints[i, 5, 0]), 1),
                round(float(all_joints[i, 5, 1]), 1),
                round(float(max(all_joints[i, 9, 1], all_joints[i, 11, 1])), 1),
            ]
        samples.append(rec)

    with open(OUT_JSON, "w", encoding="utf-8") as fh:
        json.dump({"fps": FPS, "num_frames": NUM_FRAMES, "cuts": cut_times, "samples_half_sec": samples}, fh)
    print(f"Saved {OUT_JSON} ({os.path.getsize(OUT_JSON)/1024.0:.1f} KB)", flush=True)

    # 6. Render 36-frame visual QA overlay sheet (6x6 grid)
    cols, rows = 6, 6
    cw, ch = 320, 180
    canvas = Image.new("RGB", (cw * cols, ch * rows), (12, 12, 16))
    draw = ImageDraw.Draw(canvas)
    sx, sy = cw / float(W), ch / float(H)

    for slot, ts in enumerate(QA_TIMESTAMPS):
        fi = min(NUM_FRAMES - 1, int(round(ts * FPS)))
        r_i, c_i = divmod(slot, cols)
        ox, oy = c_i * cw, r_i * ch
        if fi in qa_images:
            canvas.paste(Image.fromarray(qa_images[fi]).resize((cw, ch), Image.Resampling.BILINEAR), (ox, oy))
        if feats[fi]["visible"]:
            j = all_joints[fi]
            hr_v = feats[fi]["hr"]
            def P(k):
                return (ox + float(j[k, 0]) * sx, oy + float(j[k, 1]) * sy)
            hxs, hys, hrs = ox + float(j[0, 0]) * sx, oy + float(j[0, 1]) * sy, hr_v * sx
            draw.ellipse([hxs - hrs, hys - hrs, hxs + hrs, hys + hrs], outline=(255, 220, 80), width=2)
            # BG limbs (magenta)
            for a, b in [(3, 6), (6, 7), (2, 10), (10, 11)]:
                draw.line([P(a), P(b)], fill=(255, 60, 220), width=2)
            # FG limbs + torso (cyan)
            for a, b in [(1, 2), (3, 4), (4, 5), (2, 8), (8, 9)]:
                draw.line([P(a), P(b)], fill=(0, 255, 255), width=2)
        draw.rectangle([ox + 2, oy + 2, ox + 120, oy + 16], fill=(0, 0, 0))
        draw.text((ox + 5, oy + 3), f"{int(ts)//60:02d}:{int(ts)%60:02d} {'V' if feats[fi]['visible'] else '-'}", fill=(255, 230, 130))

    canvas.save(OUT_QA)
    print(f"Saved {OUT_QA}. TOTAL TIME: {time.time() - t0_all:.1f}s!", flush=True)


if __name__ == "__main__":
    main()
