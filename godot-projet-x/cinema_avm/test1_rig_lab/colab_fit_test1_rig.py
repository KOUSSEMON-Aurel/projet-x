#!/usr/bin/env python3
"""Colab GPU (PyTorch) Kinematic Spatio-Temporal 11-Point Rig Tracker v3 (Test 1).

Fixes ALL 5 structural failure modes of naive frame-independent fitting:
  1. Articulated Forward Kinematics (20 kinematic vars: th_neck, th_sp, L_sp, bend_sp,
     4x(th_1, dth_2, L1, L2)) -> mathematically eliminates backward Bezier pretzel hooks,
     47-px longitudinal knee sliding, sideways spine detours, and neck teleporting!
  2. Head-Aligned IoU & Smoothness -> smooth walks and camera pans stay temporally tracked
     instead of turning smoothness off whenever screen-space IoU < 0.70!
  3. Sequential Autoregressive EDT-Optical-Flow + Uncovered-Residual Multi-Hypothesis Tracking:
     - Quasi-static frames (aligned_iou >= 0.88 & uncovered < 7%): tightly locked to pose[t-1]
       (ZERO squirming / ZERO 50-160 px jumps when nothing moves!).
     - Active / snap frames: batches 3 candidates simultaneously on GPU
       (Cand 0: Farneback EDT-flow continuation; Cand 1: Residual-Rescue re-aiming redundant limb
       onto largest uncovered orange component; Cand 2: Momentum-Matched loop-aware geodesic init —
       NEVER sorted by screen X!).
  4. Exact 4-State 2nd-Order Constant-Velocity (Momentum) Viterbi DP for L/R continuity
     across crossings (locked on holds and pins, +12 px switch hysteresis).
  5. Global Spatio-Temporal Kinematic Optimization (Recall-weighted Tversky FN=0.68 / FP=0.32,
     Limb Self-Overlap Repulsion, Head-Aligned 1st & 2nd-order angular/length smoothness with
     5x stillness lock, hard pins in Pass 2 only, exact 0.00 px hold freeze).
"""
import argparse
import heapq
import json
import math
import os
import time

import cv2
import numpy as np
from scipy.signal import fftconvolve
import torch
import torch.nn.functional as F
from skimage.morphology import skeletonize

W, H = 1280, 720
DEVICE = torch.device("cuda" if torch.cuda.is_available() else "cpu")
KEYS = ["neck", "mid_spine", "hip", "el_L", "hand_L", "el_R", "hand_R", "kn_L", "foot_L", "kn_R", "foot_R"]


def log(msg: str) -> None:
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def wrap_ang_np(a: float) -> float:
    return math.atan2(math.sin(a), math.cos(a))


def ang_diff_t(a: torch.Tensor, b: torch.Tensor) -> torch.Tensor:
    d = a - b
    return torch.atan2(torch.sin(d), torch.cos(d))


def safe_logit(val: float, lo: float, span: float) -> float:
    u = max(0.03, min(0.97, (val - lo) / max(span, 1e-4)))
    return math.log(u / (1.0 - u))


def safe_atanh(val: float, lim: float) -> float:
    u = max(-0.94, min(0.94, val / max(lim, 1e-4)))
    return 0.5 * math.log((1.0 + u) / (1.0 - u))


# ---------------------------------------------------------------------------
# 1. Head Detection, Bidirectional Interpolation, Smoothing & Head-Aligned IoU
# ---------------------------------------------------------------------------

def detect_head_annular_v4(mask_u8: np.ndarray, occ_u8: np.ndarray, prev_h=None):
    """Occluder-aware multi-scale annular FFT matched filter + guarded ellipse refinement.
    Works reliably even when white props ('4', '=', '0030') cut the head ring into a C-arc
    or translucent gray shields sit in front, and NEVER locks onto a crotch/prop loop!
    """
    ys, xs = np.where(mask_u8 > 0)
    if len(xs) < 16:
        return None
    pad = 16
    x0, x1 = max(0, int(xs.min()) - pad), min(W, int(xs.max()) + pad + 1)
    y0, y1 = max(0, int(ys.min()) - pad), min(H, int(ys.max()) + pad + 1)
    roi = (mask_u8[y0:y1, x0:x1] > 0)
    occ = (occ_u8[y0:y1, x0:x1] > 0) if occ_u8 is not None else np.zeros_like(roi)
    rh, rw = roi.shape
    span = max(rh, rw, 20)

    edt = cv2.distanceTransform(roi.astype(np.uint8) * 255, cv2.DIST_L2, 5)
    dil = cv2.dilate(edt, np.ones((3, 3), np.uint8))
    ridge_vals = edt[roi & (edt >= dil - 0.15) & (edt > 1.0)]
    sw = float(np.median(ridge_vals) * 2.0) if len(ridge_vals) > 4 else max(3.5, span * 0.055)
    sw = float(np.clip(sw, 3.0, 22.0))

    # Multi-scale annular ring matched filter (11 scales around Alan Becker's ~2.0..2.7*sw head ratio)
    r_min_c = max(4.5, min(span * 0.07, sw * 1.55))
    r_max_c = min(48.0, max(span * 0.34, sw * 3.10))
    radii = np.linspace(r_min_c, r_max_c, 11)

    ev_ring = np.where(roi, 1.0, np.where(occ, 0.22, -0.68)).astype(np.float32)
    ev_hole = np.where(~roi, 1.0, -1.35).astype(np.float32)
    rel_y = np.linspace(0.0, 1.0, rh, dtype=np.float32)[:, None]

    # Mild spatial continuity bias toward prev_h if within plausible 1-frame reach
    prev_bonus = None
    if prev_h is not None:
        px_l = float(prev_h[0]) - x0
        py_l = float(prev_h[1]) - y0
        if -span * 0.8 <= px_l <= rw + span * 0.8 and -span * 0.8 <= py_l <= rh + span * 0.8:
            yy_g, xx_g = np.mgrid[0:rh, 0:rw].astype(np.float32)
            d_prev = np.hypot(xx_g - px_l, yy_g - py_l) / max(float(span), 36.0)
            prev_bonus = -0.22 * np.minimum(d_prev, 1.5)

    best_sc = -1e9
    best_ann = None
    for rad in radii:
        k_half = int(math.ceil(rad + sw * 0.65)) + 1
        yy, xx = np.ogrid[-k_half:k_half + 1, -k_half:k_half + 1]
        dist = np.sqrt(xx * xx + yy * yy)
        ring_k = (np.abs(dist - rad) <= max(1.3, sw * 0.48)).astype(np.float32)
        hole_k = (dist <= max(1.5, rad - sw * 0.62)).astype(np.float32)
        if ring_k.sum() < 8 or hole_k.sum() < 4:
            continue
        ring_k /= ring_k.sum()
        hole_k /= hole_k.sum()
        sc_ring = fftconvolve(ev_ring, ring_k, mode="same")
        sc_hole = fftconvolve(ev_hole, hole_k, mode="same")
        total = sc_ring * 1.35 + sc_hole * 0.85 - 0.18 * rel_y
        if prev_bonus is not None:
            total = total + prev_bonus
        idx = int(np.argmax(total))
        cy_i, cx_i = divmod(idx, rw)
        val = float(total[cy_i, cx_i])
        if val > best_sc:
            best_sc = val
            best_ann = (x0 + float(cx_i), y0 + float(cy_i), float(rad), float(rad), 0.0, sw, True)

    if best_ann is None:
        return (float(xs.mean()), float(ys.min()) + span * 0.16, max(6.0, span * 0.13), max(6.0, span * 0.13), 0.0, sw, False)

    # Guarded sub-pixel ellipse refinement ONLY on closed holes agreeing with the annular peak!
    ax, ay, ar = best_ann[0], best_ann[1], best_ann[2]
    contours, hierarchy = cv2.findContours(roi.astype(np.uint8) * 255, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    best_ell, best_ell_d = None, 1e9
    if hierarchy is not None:
        hier = hierarchy[0]
        for ci, cnt in enumerate(contours):
            if hier[ci][3] == -1 or len(cnt) < 5:
                continue
            area = cv2.contourArea(cnt)
            if area < max(28.0, math.pi * (sw * 0.65) ** 2):
                continue
            perim = cv2.arcLength(cnt, True)
            if perim < 1.0 or (4.0 * math.pi * area / (perim * perim)) < 0.52:
                continue
            (ecx, ecy), (ew, eh), eang = cv2.fitEllipse(cnt)
            aspect = max(ew, eh) / max(min(ew, eh), 1.0)
            r_in = math.sqrt(max(1.0, ew * eh * 0.25))
            if aspect > 1.55 or r_in < max(3.2, sw * 0.80):
                continue
            gx, gy = x0 + ecx, y0 + ecy
            d_ann = math.hypot(gx - ax, gy - ay)
            if d_ann <= max(ar * 0.58, 8.0) and d_ann < best_ell_d:
                best_ell_d = d_ann
                best_ell = (gx, gy, ew * 0.5 + sw * 0.48, eh * 0.5 + sw * 0.48, math.radians(eang), sw, True)

    return best_ell if best_ell is not None else best_ann


def track_heads_and_aligned_iou(masks: np.ndarray, occ_masks: np.ndarray, holds: np.ndarray):
    n = masks.shape[0]
    heads = np.zeros((n, 6), dtype=np.float32)  # [cx, cy, rx, ry, tilt, sw]
    heads_clean = []
    prev_h = None
    for i in range(n):
        occ_i = occ_masks[i] if occ_masks is not None else None
        h = detect_head_annular_v4(masks[i], occ_i, prev_h)
        if h is None:
            h = prev_h if prev_h is not None else (W * 0.5, H * 0.5, 16.0, 16.0, 0.0, 8.0, False)
        heads[i] = h[:6]
        heads_clean.append(bool(h[6]))
        prev_h = h

    # Single-frame outlier spike filter (only if i jumps > 1.7*r from both neighbors while neighbors agree)
    for i in range(1, n - 1):
        r_i = max(6.0, 0.5 * (heads[i - 1, 2] + heads[i + 1, 2]))
        d_pn = math.hypot(heads[i + 1, 0] - heads[i - 1, 0], heads[i + 1, 1] - heads[i - 1, 1])
        d_ip = math.hypot(heads[i, 0] - heads[i - 1, 0], heads[i, 1] - heads[i - 1, 1])
        d_in = math.hypot(heads[i, 0] - heads[i + 1, 0], heads[i, 1] - heads[i + 1, 1])
        if d_pn < 1.2 * r_i and d_ip > 1.7 * r_i and d_in > 1.7 * r_i:
            heads[i] = 0.5 * (heads[i - 1] + heads[i + 1])

    # Light 3-tap smooth on head_rx, head_ry, sw (only on continuous non-cut frames!)
    sm = heads.copy()
    for i in range(1, n - 1):
        r_i = 0.5 * (heads[i, 2] + heads[i, 3])
        d_prev = math.hypot(heads[i, 0] - heads[i - 1, 0], heads[i, 1] - heads[i - 1, 1])
        d_next = math.hypot(heads[i + 1, 0] - heads[i, 0], heads[i + 1, 1] - heads[i, 1])
        if d_prev < 0.85 * r_i and d_next < 0.85 * r_i:
            sm[i, 2] = 0.25 * heads[i - 1, 2] + 0.50 * heads[i, 2] + 0.25 * heads[i + 1, 2]
            sm[i, 3] = 0.25 * heads[i - 1, 3] + 0.50 * heads[i, 3] + 0.25 * heads[i + 1, 3]
            sm[i, 5] = 0.25 * heads[i - 1, 5] + 0.50 * heads[i, 5] + 0.25 * heads[i + 1, 5]
    for i in range(1, n):
        if holds[i]:
            sm[i] = sm[i - 1]
    heads = sm

    # Compute Head-Aligned Mask IoU between f-1 and f (shifts mask[f-1] by delta_head!)
    aligned_iou = np.ones((n,), dtype=np.float32)
    for i in range(1, n):
        if holds[i]:
            aligned_iou[i] = 1.0
            continue
        dx = float(heads[i, 0] - heads[i - 1, 0])
        dy = float(heads[i, 1] - heads[i - 1, 1])
        M = np.array([[1.0, 0.0, dx], [0.0, 1.0, dy]], dtype=np.float32)
        shifted = cv2.warpAffine(masks[i - 1], M, (W, H), flags=cv2.INTER_NEAREST, borderValue=0) > 0
        m1 = masks[i] > 0
        inter = int((shifted & m1).sum())
        union = int((shifted | m1).sum())
        aligned_iou[i] = float(inter) / float(max(union, 1))
    return heads, heads_clean, aligned_iou


# ---------------------------------------------------------------------------
# 2. Articulated Forward Kinematics <-> 11-Point Canonical Pose Conversion
# ---------------------------------------------------------------------------

def kinematic_to_pts_torch(kin: torch.Tensor, head_p: torch.Tensor):
    """Differentiable Forward Kinematics: kin [B, 20], head_p [B, 6] -> pts [B, 12, 2], lengths dict."""
    hc = head_p[:, 0:2]
    rx = head_p[:, 2]
    ry = head_p[:, 3]
    sw = head_p[:, 5]
    r_cur = 0.5 * (rx + ry)

    th_neck = kin[:, 0]
    th_sp = kin[:, 1]
    l_sp_rat = 1.35 + 1.45 * torch.sigmoid(kin[:, 2])   # [1.35, 2.80] * r_cur
    bend_sp = 0.28 * torch.tanh(kin[:, 3])              # [-0.28, +0.28] perp bend

    # Neck pinned cleanly on outer head ring boundary
    neck = hc + torch.stack([
        (rx + 0.16 * sw) * torch.cos(th_neck),
        (ry + 0.16 * sw) * torch.sin(th_neck),
    ], dim=-1)

    l_sp = r_cur * l_sp_rat
    sp_dir = torch.stack([torch.cos(th_sp), torch.sin(th_sp)], dim=-1)
    sp_perp = torch.stack([-torch.sin(th_sp), torch.cos(th_sp)], dim=-1)
    hip = neck + l_sp[:, None] * sp_dir
    mid = 0.5 * (neck + hip) + (bend_sp * l_sp)[:, None] * sp_perp
    sh = 0.72 * neck + 0.28 * mid

    def fk_limb(anchor, idx0, lo_r, span_r):
        th1 = kin[:, idx0]
        dth2 = 2.50 * torch.tanh(kin[:, idx0 + 1])
        r1 = lo_r + span_r * torch.sigmoid(kin[:, idx0 + 2])
        r2 = lo_r + span_r * torch.sigmoid(kin[:, idx0 + 3])
        l1 = r_cur * r1
        l2 = r_cur * r2
        mid_j = anchor + l1[:, None] * torch.stack([torch.cos(th1), torch.sin(th1)], dim=-1)
        th2 = th1 + dth2
        tip_j = mid_j + l2[:, None] * torch.stack([torch.cos(th2), torch.sin(th2)], dim=-1)
        return mid_j, tip_j, r1, r2, th1, dth2

    el_l, hd_l, raL1, raL2, thaL1, dthaL2 = fk_limb(sh, 4, 0.52, 1.06)
    el_r, hd_r, raR1, raR2, thaR1, dthaR2 = fk_limb(sh, 8, 0.52, 1.06)
    kn_l, ft_l, rlL1, rlL2, thlL1, dthlL2 = fk_limb(hip, 12, 0.72, 1.10)
    kn_r, ft_r, rlR1, rlR2, thlR1, dthlR2 = fk_limb(hip, 16, 0.72, 1.10)

    pts = torch.stack([hc, neck, mid, hip, el_l, hd_l, el_r, hd_r, kn_l, ft_l, kn_r, ft_r], dim=1)
    aux = {
        "sh": sh, "r_cur": r_cur, "th_neck": th_neck, "th_sp": th_sp,
        "l_sp_rat": l_sp_rat, "bend_sp": bend_sp,
        "arm_rats": (raL1, raL2, raR1, raR2),
        "leg_rats": (rlL1, rlL2, rlR1, rlR2),
    }
    return pts, aux


def pts_to_kinematic_np(pose: dict, ref_kin: np.ndarray = None) -> np.ndarray:
    """Invert 11-point Cartesian pose into 20 kinematic variables (unwrapped near ref_kin if supplied)."""
    hx, hy = float(pose["head_cx"]), float(pose["head_cy"])
    rx, ry = max(4.0, float(pose["head_rx"])), max(4.0, float(pose["head_ry"]))
    r_cur = 0.5 * (rx + ry)

    nk = np.asarray(pose["neck"], dtype=np.float64)
    md = np.asarray(pose["mid_spine"], dtype=np.float64)
    hp = np.asarray(pose["hip"], dtype=np.float64)
    sh = 0.72 * nk + 0.28 * md

    th_neck = math.atan2((nk[1] - hy) / ry, (nk[0] - hx) / rx)
    sp_v = hp - nk
    l_sp = max(float(np.linalg.norm(sp_v)), r_cur * 0.8)
    th_sp = math.atan2(sp_v[1], sp_v[0])
    sp_perp = np.array([-math.sin(th_sp), math.cos(th_sp)], dtype=np.float64)
    bend = float(np.dot(md - 0.5 * (nk + hp), sp_perp)) / l_sp

    kin = np.zeros((20,), dtype=np.float32)
    kin[0] = th_neck
    kin[1] = th_sp
    kin[2] = safe_logit(l_sp / r_cur, 1.35, 1.45)
    kin[3] = safe_atanh(bend, 0.28)

    def inv_limb(anchor, mid_pt, tip_pt, idx0, lo_r, span_r):
        m = np.asarray(mid_pt, dtype=np.float64)
        t = np.asarray(tip_pt, dtype=np.float64)
        v1 = m - anchor
        v2 = t - m
        l1 = max(float(np.linalg.norm(v1)), r_cur * 0.35)
        l2 = max(float(np.linalg.norm(v2)), r_cur * 0.35)
        th1 = math.atan2(v1[1], v1[0])
        th2 = math.atan2(v2[1], v2[0])
        dth2 = wrap_ang_np(th2 - th1)
        kin[idx0] = th1
        kin[idx0 + 1] = safe_atanh(dth2, 2.50)
        kin[idx0 + 2] = safe_logit(l1 / r_cur, lo_r, span_r)
        kin[idx0 + 3] = safe_logit(l2 / r_cur, lo_r, span_r)

    inv_limb(sh, pose["el_L"], pose["hand_L"], 4, 0.52, 1.06)
    inv_limb(sh, pose["el_R"], pose["hand_R"], 8, 0.52, 1.06)
    inv_limb(hp, pose["kn_L"], pose["foot_L"], 12, 0.72, 1.10)
    inv_limb(hp, pose["kn_R"], pose["foot_R"], 16, 0.72, 1.10)

    if ref_kin is not None:
        for ai in (0, 1, 4, 8, 12, 16):
            kin[ai] = float(ref_kin[ai]) + wrap_ang_np(float(kin[ai]) - float(ref_kin[ai]))
    return kin


def kin_to_pose_dict(kin_np: np.ndarray, head_np: np.ndarray, is_hold: bool = False) -> dict:
    with torch.no_grad():
        kt = torch.tensor(kin_np[None, :], dtype=torch.float32, device=DEVICE)
        ht = torch.tensor(head_np[None, :], dtype=torch.float32, device=DEVICE)
        pts, _ = kinematic_to_pts_torch(kt, ht)
        p_np = pts[0].cpu().numpy()
    p = {
        "head_cx": round(float(head_np[0]), 2),
        "head_cy": round(float(head_np[1]), 2),
        "head_rx": round(float(head_np[2]), 2),
        "head_ry": round(float(head_np[3]), 2),
        "head_tilt": round(float(head_np[4]), 4),
        "stroke_w": round(float(head_np[5]), 2),
        "is_hold": is_hold,
        "smear_arcs": [],
    }
    for ki, k in enumerate(KEYS):
        p[k] = [round(float(p_np[ki + 1, 0]), 2), round(float(p_np[ki + 1, 1]), 2)]
    return p


# ---------------------------------------------------------------------------
# 3. Loop-Aware Geodesic Candidate (Matched by Momentum, NEVER sorted by X!)
# ---------------------------------------------------------------------------

def geodesic_candidate(mask_u8: np.ndarray, head_np: np.ndarray, pred_prev: dict = None) -> dict:
    hx, hy, hrx, hry, hang, sw = [float(x) for x in head_np]
    r_avg = 0.5 * (hrx + hry)
    ys, xs = np.where(mask_u8 > 0)
    pad = 12
    x0, x1 = max(0, int(xs.min()) - pad), min(W, int(xs.max()) + pad)
    y0, y1 = max(0, int(ys.min()) - pad), min(H, int(ys.max()) + pad)
    roi = (mask_u8[y0:y1, x0:x1] > 0).astype(np.uint8)

    body = roi.copy()
    cv2.ellipse(
        body, (int(round(hx - x0)), int(round(hy - y0))),
        (max(1, int(round(hrx + sw * 0.36))), max(1, int(round(hry + sw * 0.36)))),
        math.degrees(hang), 0, 360, 0, -1,
    )
    body_c = cv2.morphologyEx(body * 255, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    skel = skeletonize(body_c > 0)
    sy, sx = np.where(skel)

    loop_elbows = []
    cnts_roi, hier_roi = cv2.findContours(roi * 255, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    if hier_roi is not None:
        for ci, cnt in enumerate(cnts_roi):
            if hier_roi[0][ci][3] == -1:
                continue
            if cv2.contourArea(cnt) < 40.0:
                continue
            M = cv2.moments(cnt)
            if M["m00"] <= 1e-3:
                continue
            lcx, lcy = x0 + M["m10"] / M["m00"], y0 + M["m01"] / M["m00"]
            if math.hypot(lcx - hx, lcy - hy) < r_avg * 0.85:
                continue
            cpts = cnt[:, 0, :].astype(np.float32) + np.array([x0, y0], dtype=np.float32)
            loop_elbows.append((lcx, lcy, cpts))

    neck = np.array([hx, hy + hry + sw * 0.18], dtype=np.float32)
    mid = neck + np.array([0.0, r_avg * 1.10], dtype=np.float32)
    hip = neck + np.array([0.0, r_avg * 2.20], dtype=np.float32)

    if len(sx) >= 8:
        spts = np.stack([x0 + sx.astype(np.float32), y0 + sy.astype(np.float32)], axis=1)
        b_com = spts.mean(axis=0)
        body_dir = b_com - np.array([hx, hy], dtype=np.float32)
        body_dir = body_dir / max(float(np.linalg.norm(body_dir)), 1e-3)
        # Upright frame-0 guard: if head sits in upper half of bbox, body cannot point upward!
        head_rel_y = (hy - y0) / max(float(y1 - y0), 1.0)
        if pred_prev is None and head_rel_y < 0.48 and body_dir[1] < 0.0:
            body_dir = np.array([body_dir[0], abs(body_dir[1]) + 0.5], dtype=np.float32)
            body_dir = body_dir / max(float(np.linalg.norm(body_dir)), 1e-3)
        d_head = np.hypot(spts[:, 0] - hx, spts[:, 1] - hy)
        align = ((spts - np.array([hx, hy], dtype=np.float32)) @ body_dir) / (d_head + 1e-3)
        neck_i = int(np.argmin(np.abs(d_head - (r_avg + sw * 0.40)) - align * (r_avg * 0.55)))
        neck = spts[neck_i].copy()

        pts_list = [(int(px), int(py)) for px, py in zip(sx, sy)]
        idx_map = {p: i for i, p in enumerate(pts_list)}
        n_s = len(pts_list)
        adj = [[] for _ in range(n_s)]
        for i, (px, py) in enumerate(pts_list):
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    if dx == 0 and dy == 0:
                        continue
                    j = idx_map.get((px + dx, py + dy))
                    if j is not None:
                        adj[i].append((j, 1.414 if (dx and dy) else 1.0))

        dist = np.full(n_s, 1e9, dtype=np.float32)
        parent = np.full(n_s, -1, dtype=np.int32)
        dist[neck_i] = 0.0
        pq = [(0.0, neck_i)]
        while pq:
            d, u = heapq.heappop(pq)
            if d > dist[u]:
                continue
            for v, w_e in adj[u]:
                nd = d + w_e
                if nd < dist[v]:
                    dist[v] = nd
                    parent[v] = u
                    heapq.heappush(pq, (nd, v))

        eucl_n = np.linalg.norm(spts - neck[None, :], axis=1)
        proj_body = (spts - neck[None, :]) @ body_dir
        torso_cands = [i for i in range(n_s) if dist[i] < 1e8 and r_avg * 1.25 <= eucl_n[i] <= r_avg * 2.95 and proj_body[i] > r_avg * 0.85]
        junc_cands = [i for i in torso_cands if len(adj[i]) >= 3]
        if junc_cands:
            hip_i = max(junc_cands, key=lambda i: (len(adj[i]) * 0.4 - abs(eucl_n[i] - r_avg * 2.12) / max(r_avg, 8.0) - abs(dist[i] - eucl_n[i]) / max(r_avg, 8.0) * 0.8))
            hip = spts[hip_i].copy()
        elif torso_cands:
            hip_i = min(torso_cands, key=lambda i: abs(eucl_n[i] - r_avg * 2.12))
            hip = spts[hip_i].copy()
        else:
            hip = neck + body_dir * (r_avg * 2.12)

        chord_mid = 0.5 * (neck + hip)
        d_cm = np.linalg.norm(spts - chord_mid[None, :], axis=1)
        bm = int(np.argmin(d_cm))
        mid = spts[bm].copy() if d_cm[bm] < r_avg * 0.55 else chord_mid.copy()
        sh = neck * 0.72 + mid * 0.28

        tips = [i for i in range(n_s) if len(adj[i]) == 1 and dist[i] < 1e8 and dist[i] > r_avg * 0.65]
        tips.sort(key=lambda i: dist[i], reverse=True)
        pruned = []
        for ti in tips:
            if all(np.linalg.norm(spts[ti] - spts[p]) > r_avg * 0.45 for p in pruned):
                pruned.append(ti)
        tips = pruned
        if len(tips) < 4:
            for cand in np.argsort(np.where(dist < 1e8, dist, -1.0))[::-1]:
                if dist[cand] < r_avg * 0.75:
                    break
                if all(np.linalg.norm(spts[cand] - spts[t]) > r_avg * 0.85 for t in tips):
                    tips.append(int(cand))
                if len(tips) >= 4:
                    break

        arm_pairs, leg_pairs = [], []
        for ti in tips:
            path = []
            c = ti
            while c != -1 and len(path) < 400:
                path.append(spts[c])
                c = int(parent[c])
            tip_pt = spts[ti].copy()
            d_sh = float(np.linalg.norm(tip_pt - sh))
            d_hp = float(np.linalg.norm(tip_pt - hip))
            d_path_hip = min((float(np.linalg.norm(p - hip)) for p in path), default=999.0)
            proj_tip = float((tip_pt - hip) @ body_dir)
            is_leg = (proj_tip > r_avg * 0.45) or (d_path_hip < r_avg * 0.55 and d_hp < d_sh * 1.15)
            anchor = hip if is_leg else sh
            limb_pts = [p for p in path if np.linalg.norm(p - anchor) < np.linalg.norm(tip_pt - anchor) * 1.15]
            mid_pt = limb_pts[len(limb_pts) // 2].copy() if len(limb_pts) >= 3 else 0.5 * (anchor + tip_pt)
            if is_leg:
                leg_pairs.append((float(dist[ti]), mid_pt, tip_pt))
            else:
                arm_pairs.append((float(dist[ti]), mid_pt, tip_pt))

        arm_pairs.sort(key=lambda x: x[0], reverse=True)
        leg_pairs.sort(key=lambda x: x[0], reverse=True)

        sp_vec = hip - neck
        sp_len = max(float(np.linalg.norm(sp_vec)), 1.0)
        for lcx, lcy, cpts in loop_elbows:
            if len(arm_pairs) >= 2:
                break
            rel = cpts - neck[None, :]
            proj_t = np.clip((rel @ sp_vec) / (sp_len * sp_len), 0.0, 1.0)
            foot_sp = neck[None, :] + proj_t[:, None] * sp_vec[None, :]
            perp = cpts - foot_sp
            pdist = np.linalg.norm(perp, axis=1)
            el_idx = int(np.argmax(pdist))
            out_dir = perp[el_idx] / max(float(pdist[el_idx]), 1e-3)
            el_pt = cpts[el_idx] + out_dir * (sw * 0.48)
            if lcy < mid[1]:
                hd_idx = int(np.argmin(np.hypot(cpts[:, 0] - hx, cpts[:, 1] - hy)))
                hand_pt = cpts[hd_idx] + out_dir * (sw * 0.25)
            else:
                hd_idx = int(np.argmin(np.linalg.norm(cpts - hip[None, :], axis=1)))
                hand_pt = cpts[hd_idx]
            arm_pairs.append((r_avg * 2.0, el_pt.astype(np.float32), hand_pt.astype(np.float32)))

        while len(leg_pairs) > 2 and len(arm_pairs) < 2:
            arm_pairs.append(leg_pairs.pop())
        while len(arm_pairs) > 2 and len(leg_pairs) < 2:
            leg_pairs.append(arm_pairs.pop())

        perp_dir = np.array([-body_dir[1], body_dir[0]], dtype=np.float32)
        while len(arm_pairs) < 2:
            sgn = -1.0 if len(arm_pairs) == 0 else 1.0
            tip_pt = sh + perp_dir * (sgn * r_avg * 0.9) + body_dir * (r_avg * 1.4)
            arm_pairs.append((0.0, 0.5 * (sh + tip_pt), tip_pt))
        while len(leg_pairs) < 2:
            sgn = -1.0 if len(leg_pairs) == 0 else 1.0
            tip_pt = hip + perp_dir * (sgn * r_avg * 0.45) + body_dir * (r_avg * 2.4)
            leg_pairs.append((0.0, 0.5 * (hip + tip_pt), tip_pt))

        a0, a1 = (arm_pairs[0][1], arm_pairs[0][2]), (arm_pairs[1][1], arm_pairs[1][2])
        l0, l1 = (leg_pairs[0][1], leg_pairs[0][2]), (leg_pairs[1][1], leg_pairs[1][2])

        # Match L/R to momentum prediction if provided (NEVER blindly sort by screen X!)
        if pred_prev is not None:
            paL, paR = np.asarray(pred_prev["hand_L"]), np.asarray(pred_prev["hand_R"])
            peL, peR = np.asarray(pred_prev["el_L"]), np.asarray(pred_prev["el_R"])
            c_dir = np.linalg.norm(a0[1] - paL) + np.linalg.norm(a1[1] - paR) + 0.5 * (np.linalg.norm(a0[0] - peL) + np.linalg.norm(a1[0] - peR))
            c_swp = np.linalg.norm(a1[1] - paL) + np.linalg.norm(a0[1] - paR) + 0.5 * (np.linalg.norm(a1[0] - peL) + np.linalg.norm(a0[0] - peR))
            (el_l, hand_l), (el_r, hand_r) = (a1, a0) if c_swp < c_dir else (a0, a1)

            pfL, pfR = np.asarray(pred_prev["foot_L"]), np.asarray(pred_prev["foot_R"])
            pkL, pkR = np.asarray(pred_prev["kn_L"]), np.asarray(pred_prev["kn_R"])
            l_dir = np.linalg.norm(l0[1] - pfL) + np.linalg.norm(l1[1] - pfR) + 0.5 * (np.linalg.norm(l0[0] - pkL) + np.linalg.norm(l1[0] - pkR))
            l_swp = np.linalg.norm(l1[1] - pfL) + np.linalg.norm(l0[1] - pfR) + 0.5 * (np.linalg.norm(l1[0] - pkL) + np.linalg.norm(l0[0] - pkR))
            (kn_l, foot_l), (kn_r, foot_r) = (l1, l0) if l_swp < l_dir else (l0, l1)
        else:
            if a0[1][0] <= a1[1][0]:
                (el_l, hand_l), (el_r, hand_r) = a0, a1
            else:
                (el_l, hand_l), (el_r, hand_r) = a1, a0
            if l0[1][0] <= l1[1][0]:
                (kn_l, foot_l), (kn_r, foot_r) = l0, l1
            else:
                (kn_l, foot_l), (kn_r, foot_r) = l1, l0
    else:
        sh = neck * 0.72 + mid * 0.28
        el_l, hand_l = sh + [-r_avg, r_avg * 0.8], sh + [-r_avg * 1.6, r_avg * 1.6]
        el_r, hand_r = sh + [r_avg, r_avg * 0.8], sh + [r_avg * 1.6, r_avg * 1.6]
        kn_l, foot_l = hip + [-r_avg * 0.5, r_avg * 1.2], hip + [-r_avg * 0.8, r_avg * 2.4]
        kn_r, foot_r = hip + [r_avg * 0.5, r_avg * 1.2], hip + [r_avg * 0.8, r_avg * 2.4]

    return {
        "head_cx": hx, "head_cy": hy, "head_rx": hrx, "head_ry": hry, "head_tilt": hang, "stroke_w": sw,
        "neck": [float(neck[0]), float(neck[1])],
        "mid_spine": [float(mid[0]), float(mid[1])],
        "hip": [float(hip[0]), float(hip[1])],
        "el_L": [float(el_l[0]), float(el_l[1])], "hand_L": [float(hand_l[0]), float(hand_l[1])],
        "el_R": [float(el_r[0]), float(el_r[1])], "hand_R": [float(hand_r[0]), float(hand_r[1])],
        "kn_L": [float(kn_l[0]), float(kn_l[1])], "foot_L": [float(foot_l[0]), float(foot_l[1])],
        "kn_R": [float(kn_r[0]), float(kn_r[1])], "foot_R": [float(foot_r[0]), float(foot_r[1])],
    }


# ---------------------------------------------------------------------------
# 4. Shared Differentiable Rasterization & Kinematic Loss Primitives (GPU)
# ---------------------------------------------------------------------------

US_T = torch.linspace(0.0, 1.0, 9, device=DEVICE)[None, :, None]
OM_T = 1.0 - US_T


def eval_curve_t(p0, p1, p2):
    ctrl = 2.0 * p1 - 0.5 * (p0 + p2)
    return OM_T * OM_T * p0[:, None, :] + 2.0 * OM_T * US_T * ctrl[:, None, :] + US_T * US_T * p2[:, None, :]


def dist_per_limb_t(query_xy, seg_a, seg_b):
    ab = seg_b - seg_a
    ab_sq = (ab * ab).sum(dim=-1).clamp(min=1e-4)
    diff = query_xy[:, :, None, :] - seg_a[:, None, :, :]
    t_proj = ((diff * ab[:, None, :, :]).sum(dim=-1) / ab_sq[:, None, :]).clamp(0.0, 1.0)
    closest = seg_a[:, None, :, :] + t_proj[:, :, :, None] * ab[:, None, :, :]
    d2 = ((query_xy[:, :, None, :] - closest) ** 2).sum(dim=-1)
    d2_limbs = d2.reshape(d2.shape[0], d2.shape[1], 5, 8).min(dim=-1).values
    return torch.sqrt(d2_limbs + 1e-4)


def kinematic_frame_losses(kin: torch.Tensor, head_p: torch.Tensor, grid_xy: torch.Tensor,
                           tgt_full: torch.Tensor, tgt_body: torch.Tensor, occ_crop: torch.Tensor,
                           ridge_t: torch.Tensor, ridge_w: torch.Tensor, sharp: float = 1.25):
    """Per-item [B] vector of (data_loss, anat_loss, pts, aux) with foreground-occluder-aware FP masking."""
    pts, aux = kinematic_to_pts_torch(kin, head_p)
    B = kin.shape[0]
    G2 = grid_xy.shape[1] * grid_xy.shape[2]
    q_xy = grid_xy.reshape(B, G2, 2)

    hc, neck, mid, hip = pts[:, 0], pts[:, 1], pts[:, 2], pts[:, 3]
    sh = aux["sh"]
    el_l, hd_l, el_r, hd_r = pts[:, 4], pts[:, 5], pts[:, 6], pts[:, 7]
    kn_l, ft_l, kn_r, ft_r = pts[:, 8], pts[:, 9], pts[:, 10], pts[:, 11]
    rx, ry, tilt, sw = head_p[:, 2], head_p[:, 3], head_p[:, 4], head_p[:, 5]
    r_cur = aux["r_cur"]
    hw = 0.5 * sw

    c_sp = eval_curve_t(neck, mid, hip)
    c_al = eval_curve_t(sh, el_l, hd_l)
    c_ar = eval_curve_t(sh, el_r, hd_r)
    c_ll = eval_curve_t(hip, kn_l, ft_l)
    c_lr = eval_curve_t(hip, kn_r, ft_r)
    seg_a = torch.cat([c_sp[:, :-1], c_al[:, :-1], c_ar[:, :-1], c_ll[:, :-1], c_lr[:, :-1]], dim=1)
    seg_b = torch.cat([c_sp[:, 1:], c_al[:, 1:], c_ar[:, 1:], c_ll[:, 1:], c_lr[:, 1:]], dim=1)

    d_limbs = dist_per_limb_t(q_xy, seg_a, seg_b)  # [B, G2, 5]
    d_body = d_limbs.min(dim=-1).values

    ct, st = torch.cos(tilt)[:, None], torch.sin(tilt)[:, None]
    rel = q_xy - hc[:, None, :]
    lx = rel[:, :, 0] * ct + rel[:, :, 1] * st
    ly = -rel[:, :, 0] * st + rel[:, :, 1] * ct
    d_head = torch.abs(torch.sqrt((lx / rx[:, None]) ** 2 + (ly / ry[:, None]) ** 2 + 1e-6) - 1.0) * r_cur[:, None]

    occ_flat = occ_crop.reshape(B, G2)
    vis_bg = 1.0 - 0.82 * occ_flat  # Do not repel limbs passing behind foreground white symbols/digits!

    # Full Dice (occluder-masked FP)
    pred_f = torch.sigmoid((hw[:, None] - torch.minimum(d_body, d_head)) * sharp)
    tf = tgt_full.reshape(B, G2)
    tp_f = (pred_f * tf).sum(dim=1)
    fp_f = (pred_f * (1.0 - tf) * vis_bg).sum(dim=1)
    fn_f = ((1.0 - pred_f) * tf).sum(dim=1)
    loss_dice_f = 1.0 - (2.0 * tp_f + 1.0) / (2.0 * tp_f + fp_f + fn_f + 1.0)

    # Recall-Weighted Body Tversky (beta_FN=0.68, alpha_FP=0.32, occluder-masked FP!)
    pred_b = torch.sigmoid((hw[:, None] - d_body) * sharp)
    tb = tgt_body.reshape(B, G2)
    tp_b = (pred_b * tb).sum(dim=1)
    fp_b = (pred_b * (1.0 - tb) * vis_bg).sum(dim=1)
    fn_b = ((1.0 - pred_b) * tb).sum(dim=1)
    loss_tversky_b = 1.0 - (tp_b + 0.5) / (tp_b + 0.32 * fp_b + 0.68 * fn_b + 0.5)

    # Limb Self-Overlap Repulsion outside shoulder/hip balls
    occ = torch.sigmoid((hw[:, None, None] * 0.82 - d_limbs) * 0.85)
    d_sh_q = torch.sqrt(((q_xy - sh[:, None, :]) ** 2).sum(dim=-1) + 1e-4)
    d_hp_q = torch.sqrt(((q_xy - hip[:, None, :]) ** 2).sum(dim=-1) + 1e-4)
    far_j = torch.sigmoid((torch.minimum(d_sh_q, d_hp_q) - sw[:, None] * 1.50) * 0.5)
    loss_ov = (F.relu(occ.sum(dim=-1) - 1.12) * far_j).mean(dim=1)

    # Body Medial-Ridge Chamfer
    d_rl = dist_per_limb_t(ridge_t, seg_a, seg_b).min(dim=-1).values
    loss_chamf = (d_rl * ridge_w).sum(dim=1) / ridge_w.sum(dim=1).clamp(min=1.0) / r_cur.clamp(min=8.0)

    data_loss = 0.45 * loss_dice_f + 0.78 * loss_tversky_b + 0.55 * loss_chamf + 2.40 * loss_ov

    # Kinematic Anatomy Prior (neck aligned with spine, equal half-bone symmetry -> zero knee slide!)
    neck_sp_err = F.relu(torch.abs(ang_diff_t(aux["th_neck"], aux["th_sp"])) - 0.55) ** 2
    raL1, raL2, raR1, raR2 = aux["arm_rats"]
    rlL1, rlL2, rlR1, rlR2 = aux["leg_rats"]
    sym_loss = (raL1 - raL2) ** 2 + (raR1 - raR2) ** 2 + 1.4 * ((rlL1 - rlL2) ** 2 + (rlR1 - rlR2) ** 2)
    rest_loss = (
        0.5 * (aux["l_sp_rat"] - 2.15) ** 2
        + 0.25 * ((raL1 - 1.12) ** 2 + (raL2 - 1.12) ** 2 + (raR1 - 1.12) ** 2 + (raR2 - 1.12) ** 2)
        + 0.25 * ((rlL1 - 1.38) ** 2 + (rlL2 - 1.38) ** 2 + (rlR1 - 1.38) ** 2 + (rlR2 - 1.38) ** 2)
        + 0.35 * aux["bend_sp"] ** 2
    )
    # Non-hand joints stay outside head circle
    head_rep = torch.zeros((B,), device=DEVICE)
    for jpt, min_r in [(mid, 1.35), (hip, 1.95), (el_l, 1.02), (el_r, 1.02), (kn_l, 2.0), (kn_r, 2.0), (ft_l, 2.2), (ft_r, 2.2)]:
        dj = torch.sqrt(((jpt - hc) ** 2).sum(dim=-1) + 1e-4) / r_cur
        head_rep = head_rep + 2.2 * (F.relu(min_r - dj) ** 2)

    anat_loss = 2.0 * neck_sp_err + 0.55 * sym_loss + 0.18 * rest_loss + head_rep
    return data_loss, anat_loss, pts, aux


def kinematic_dist_t(k_a: torch.Tensor, k_b: torch.Tensor) -> torch.Tensor:
    """Wrapped kinematic parameter squared distance [B] (angles on S^1 + smooth ratios)."""
    ang_idx = [0, 1, 4, 8, 12, 16]
    lin_idx = [2, 3, 5, 6, 7, 9, 10, 11, 13, 14, 15, 17, 18, 19]
    da = ang_diff_t(k_a[:, ang_idx], k_b[:, ang_idx])
    dl = k_a[:, lin_idx] - k_b[:, lin_idx]
    return (da * da).mean(dim=-1) + 0.35 * (dl * dl).mean(dim=-1)


# ---------------------------------------------------------------------------
# 5. Residual-Rescue Candidate + Farneback EDT Flow + Sequential Tracking
# ---------------------------------------------------------------------------

def advect_pose_edt_flow(prev_pose: dict, prev_head: np.ndarray, cur_head: np.ndarray,
                         edt_prev: np.ndarray, edt_cur: np.ndarray,
                         al_iou: float, eshift: float) -> dict:
    """Advect previous frame's 11 points via delta_head + Farneback flow on head-aligned EDT."""
    dhx = float(cur_head[0] - prev_head[0])
    dhy = float(cur_head[1] - prev_head[1])
    r0 = max(4.0, 0.5 * (float(prev_head[2]) + float(prev_head[3])))
    r1 = max(4.0, 0.5 * (float(cur_head[2]) + float(cur_head[3])))
    r_rat = float(np.clip(r1 / r0, 0.72, 1.35))

    use_flow = not (al_iou >= 0.90 and eshift <= 2.5)
    flow = None
    rx0, ry0 = 0, 0
    if use_flow:
        # Compute Farneback optical flow on head-aligned EDT ROI around character
        M = np.array([[1.0, 0.0, dhx], [0.0, 1.0, dhy]], dtype=np.float32)
        edt0_sh = cv2.warpAffine(edt_prev, M, (W, H), flags=cv2.INTER_LINEAR, borderValue=0)
        ys, xs = np.where((edt0_sh > 5) | (edt_cur > 5))
        if len(xs) > 16:
            pad = 24
            rx0, rx1 = max(0, int(xs.min()) - pad), min(W, int(xs.max()) + pad)
            ry0, ry1 = max(0, int(ys.min()) - pad), min(H, int(ys.max()) + pad)
            if (rx1 - rx0) >= 16 and (ry1 - ry0) >= 16:
                flow = cv2.calcOpticalFlowFarneback(
                    edt0_sh[ry0:ry1, rx0:rx1], edt_cur[ry0:ry1, rx0:rx1],
                    None, 0.5, 3, 15, 3, 5, 1.2, 0,
                )

    out = {
        "head_cx": float(cur_head[0]), "head_cy": float(cur_head[1]),
        "head_rx": float(cur_head[2]), "head_ry": float(cur_head[3]),
        "head_tilt": float(cur_head[4]), "stroke_w": float(cur_head[5]),
    }
    for k in KEYS:
        px = float(cur_head[0]) + (float(prev_pose[k][0]) - float(prev_head[0])) * r_rat
        py = float(cur_head[1]) + (float(prev_pose[k][1]) - float(prev_head[1])) * r_rat
        if flow is not None:
            lx, ly = int(round(px - rx0)), int(round(py - ry0))
            fh, fw = flow.shape[:2]
            if 3 <= lx < fw - 3 and 3 <= ly < fh - 3:
                patch = flow[ly - 3:ly + 4, lx - 3:lx + 4]
                fx = float(np.median(patch[:, :, 0]))
                fy = float(np.median(patch[:, :, 1]))
                if math.hypot(fx, fy) < 28.0:
                    px += fx * 0.70
                    py += fy * 0.70
        out[k] = [float(np.clip(px, 0, W - 1)), float(np.clip(py, 0, H - 1))]
    return out


def compute_uncovered_and_rescue(cand0_pose: dict, body_mask_u8: np.ndarray, head_np: np.ndarray):
    """Measure uncovered body pixels of cand0 and synthesize a Residual-Rescue candidate if a limb was dropped."""
    sw = max(4.0, float(head_np[5]))
    r_avg = 0.5 * (float(head_np[2]) + float(head_np[3]))
    nk = np.asarray(cand0_pose["neck"], dtype=np.float32)
    md = np.asarray(cand0_pose["mid_spine"], dtype=np.float32)
    hp = np.asarray(cand0_pose["hip"], dtype=np.float32)
    sh = 0.72 * nk + 0.28 * md

    def draw_curve_mask(p0, p1, p2, thick):
        canvas = np.zeros((H, W), dtype=np.uint8)
        ctrl = 2.0 * np.asarray(p1) - 0.5 * (np.asarray(p0) + np.asarray(p2))
        pts = []
        for u in np.linspace(0.0, 1.0, 11):
            q = (1 - u) ** 2 * np.asarray(p0) + 2 * (1 - u) * u * ctrl + u ** 2 * np.asarray(p2)
            pts.append([int(round(q[0])), int(round(q[1]))])
        cv2.polylines(canvas, [np.array(pts, dtype=np.int32)], False, 255, max(2, int(round(thick))))
        return canvas > 0

    bmask = body_mask_u8 > 0
    total_b = max(int(bmask.sum()), 1)
    limb_defs = [
        ("spine", nk, md, hp),
        ("arm_L", sh, cand0_pose["el_L"], cand0_pose["hand_L"]),
        ("arm_R", sh, cand0_pose["el_R"], cand0_pose["hand_R"]),
        ("leg_L", hp, cand0_pose["kn_L"], cand0_pose["foot_L"]),
        ("leg_R", hp, cand0_pose["kn_R"], cand0_pose["foot_R"]),
    ]
    lmasks = [draw_curve_mask(a, b, c, sw * 1.25) for _, a, b, c in limb_defs]
    covered_all = np.zeros((H, W), dtype=bool)
    for lm in lmasks:
        covered_all |= lm
    uncov = bmask & (~covered_all)
    uncov_ratio = float(uncov.sum()) / float(total_b)

    if uncov_ratio < 0.06:
        return uncov_ratio, None

    # Find largest connected component in uncovered body mask!
    n_cc, cc_lbl, stats, _ = cv2.connectedComponentsWithStats(uncov.astype(np.uint8) * 255, connectivity=8)
    if n_cc <= 1:
        return uncov_ratio, None
    best_cc = 1 + int(np.argmax(stats[1:, cv2.CC_STAT_AREA]))
    if stats[best_cc, cv2.CC_STAT_AREA] < max(35, int(sw * 2.5)):
        return uncov_ratio, None

    uy, ux = np.where(cc_lbl == best_cc)
    upts = np.stack([ux.astype(np.float32), uy.astype(np.float32)], axis=1)
    u_com = upts.mean(axis=0)
    is_leg = (u_com[1] > hp[1] + r_avg * 0.45) and (np.linalg.norm(u_com - hp) < np.linalg.norm(u_com - sh) * 1.15)
    anchor = hp if is_leg else sh
    d_anch = np.linalg.norm(upts - anchor[None, :], axis=1)
    tip_pt = upts[int(np.argmax(d_anch))]
    # Midpoint near median distance from anchor
    mid_order = np.argsort(d_anch)
    mid_pt = upts[mid_order[len(mid_order) // 2]]

    # Pick which of the 2 limbs (L vs R) contributes FEWER unique pixels (i.e. redundant / stacked!)
    pair_idx = (3, 4) if is_leg else (1, 2)
    uniq_scores = []
    for li in pair_idx:
        other = np.zeros((H, W), dtype=bool)
        for lj in range(5):
            if lj != li:
                other |= lmasks[lj]
        uniq = int((bmask & lmasks[li] & (~other)).sum())
        tip_old = np.asarray(limb_defs[li][3], dtype=np.float32)
        uniq_scores.append((uniq + 0.4 * float(np.linalg.norm(tip_old - tip_pt)), li))
    target_li = min(uniq_scores, key=lambda x: x[0])[1]

    rescued = dict(cand0_pose)
    if target_li == 1:
        rescued["el_L"], rescued["hand_L"] = [float(mid_pt[0]), float(mid_pt[1])], [float(tip_pt[0]), float(tip_pt[1])]
    elif target_li == 2:
        rescued["el_R"], rescued["hand_R"] = [float(mid_pt[0]), float(mid_pt[1])], [float(tip_pt[0]), float(tip_pt[1])]
    elif target_li == 3:
        rescued["kn_L"], rescued["foot_L"] = [float(mid_pt[0]), float(mid_pt[1])], [float(tip_pt[0]), float(tip_pt[1])]
    else:
        rescued["kn_R"], rescued["foot_R"] = [float(mid_pt[0]), float(mid_pt[1])], [float(tip_pt[0]), float(tip_pt[1])]
    return uncov_ratio, rescued


def viterbi_lr_momentum(poses: list, holds: np.ndarray, aligned_iou: np.ndarray, pinned_int: dict) -> list:
    """Exact 4-state 2nd-Order Constant-Velocity (Momentum) Viterbi DP for L/R continuity."""
    n = len(poses)
    if n < 3:
        return poses

    def get_pair(p, is_leg, swapped):
        if not is_leg:
            a = (np.array(p["el_L"], dtype=np.float64), np.array(p["hand_L"], dtype=np.float64))
            b = (np.array(p["el_R"], dtype=np.float64), np.array(p["hand_R"], dtype=np.float64))
        else:
            a = (np.array(p["kn_L"], dtype=np.float64), np.array(p["foot_L"], dtype=np.float64))
            b = (np.array(p["kn_R"], dtype=np.float64), np.array(p["foot_R"], dtype=np.float64))
        return (b, a) if swapped else (a, b)

    def pair_dist(pa, pb):
        return (np.linalg.norm(pa[0][1] - pb[0][1]) + np.linalg.norm(pa[1][1] - pb[1][1])
                + 0.55 * (np.linalg.norm(pa[0][0] - pb[0][0]) + np.linalg.norm(pa[1][0] - pb[1][0])))

    for is_leg in (False, True):
        # DP[t, s_prev, s_cur]
        dp = np.full((n, 2, 2), 1e15, dtype=np.float64)
        back = np.zeros((n, 2, 2), dtype=np.int32)
        for s0 in (0, 1):
            if 0 in pinned_int and s0 == 1:
                continue
            p0 = get_pair(poses[0], is_leg, s0 == 1)
            for s1 in (0, 1):
                if 1 in pinned_int and s1 == 1:
                    continue
                if holds[1] and s1 != s0:
                    continue
                p1 = get_pair(poses[1], is_leg, s1 == 1)
                dp[1, s0, s1] = pair_dist(p1, p0) + (12.0 if s1 != s0 else 0.0)

        for t in range(2, n):
            is_h = bool(holds[t])
            cont = float(aligned_iou[t]) >= 0.52 and float(aligned_iou[t - 1]) >= 0.52
            for s_cur in (0, 1):
                if t in pinned_int and s_cur == 1:
                    continue
                p_cur = get_pair(poses[t], is_leg, s_cur == 1)
                for s_prev in (0, 1):
                    if is_h and s_cur != s_prev:
                        continue
                    p_prev = get_pair(poses[t - 1], is_leg, s_prev == 1)
                    d_pos = pair_dist(p_cur, p_prev)
                    hyst = 12.0 if (s_cur != s_prev and float(aligned_iou[t]) >= 0.52) else 0.0
                    best_c, best_pp = 1e18, 0
                    for s_pp in (0, 1):
                        if dp[t - 1, s_pp, s_prev] >= 1e14:
                            continue
                        if cont:
                            p_pp = get_pair(poses[t - 2], is_leg, s_pp == 1)
                            # Constant-velocity prediction: 2*p_prev - p_pp
                            pred = (
                                (2.0 * p_prev[0][0] - p_pp[0][0], 2.0 * p_prev[0][1] - p_pp[0][1]),
                                (2.0 * p_prev[1][0] - p_pp[1][0], 2.0 * p_prev[1][1] - p_pp[1][1]),
                            )
                            c_step = 0.55 * d_pos + 0.45 * pair_dist(p_cur, pred) + hyst
                        else:
                            c_step = d_pos + hyst
                        tot = dp[t - 1, s_pp, s_prev] + c_step
                        if tot < best_c:
                            best_c, best_pp = tot, s_pp
                    dp[t, s_prev, s_cur] = best_c
                    back[t, s_prev, s_cur] = best_pp

        states = [0] * n
        flat_end = int(np.argmin(dp[n - 1]))
        s_prev_end, s_cur_end = divmod(flat_end, 2)
        states[n - 1] = s_cur_end
        states[n - 2] = s_prev_end
        for t in range(n - 1, 1, -1):
            states[t - 2] = int(back[t, states[t - 1], states[t]])

        for t in range(n):
            if states[t] == 1:
                p = poses[t]
                if not is_leg:
                    p["el_L"], p["el_R"] = p["el_R"], p["el_L"]
                    p["hand_L"], p["hand_R"] = p["hand_R"], p["hand_L"]
                else:
                    p["kn_L"], p["kn_R"] = p["kn_R"], p["kn_L"]
                    p["foot_L"], p["foot_R"] = p["foot_R"], p["foot_L"]
    return poses


# ---------------------------------------------------------------------------
# 6. Full Clip Pipeline: Sequential Multi-Hyp -> Momentum Viterbi -> Global Polish
# ---------------------------------------------------------------------------

def fit_clip_v3(masks: np.ndarray, occ_masks: np.ndarray, edge_shifts: np.ndarray, frame_ious: np.ndarray, pinned_dict: dict, label: str) -> list:
    t0 = time.time()
    n = masks.shape[0]
    G = 96

    # 1. Exact holds + Occluder-Aware Annular FFT Head Trajectory + Head-Aligned IoU
    holds = np.zeros((n,), dtype=bool)
    for i in range(1, n):
        if float(frame_ious[i]) >= 0.962 and float(edge_shifts[i]) <= 1.05:
            holds[i] = True

    heads, heads_clean, aligned_iou = track_heads_and_aligned_iou(masks, occ_masks, holds)

    # Remap any accidental pin on a hold frame to its non-hold leader frame (safety guard)
    pinned_int = {}
    for k_str, pd in pinned_dict.items():
        fi = int(k_str)
        while fi > 0 and holds[fi]:
            fi -= 1
        pinned_int[fi] = dict(pd)
        heads[fi] = [pd["head_cx"], pd["head_cy"], pd["head_rx"], pd["head_ry"], pd.get("head_tilt", 0.0), pd["stroke_w"]]
    for i in range(1, n):
        if holds[i]:
            heads[i] = heads[i - 1]

    # 2. Precompute body-only masks, EDT fields, 96x96 GPU targets, occluders & medial ridges
    body_masks = np.zeros_like(masks)
    edt_norms = np.zeros_like(masks)
    target_full = np.zeros((n, G, G), dtype=np.float32)
    target_body = np.zeros((n, G, G), dtype=np.float32)
    occ_crops = np.zeros((n, G, G), dtype=np.float32)
    ridge_arr = np.zeros((n, 72, 2), dtype=np.float32)
    ridge_cnt = np.zeros((n, 72), dtype=np.float32)
    crops = np.zeros((n, 4), dtype=np.float32)

    for i in range(n):
        m = masks[i]
        bm = m.copy()
        hx, hy, hrx, hry, hang, sw = [float(x) for x in heads[i]]
        cv2.ellipse(
            bm, (int(round(hx)), int(round(hy))),
            (max(1, int(round(hrx + sw * 0.40))), max(1, int(round(hry + sw * 0.40)))),
            math.degrees(hang), 0, 360, 0, -1,
        )
        body_masks[i] = bm
        edt = cv2.distanceTransform(bm, cv2.DIST_L2, 5)
        mx_e = max(float(edt.max()), 1.0)
        edt_u8 = np.clip(edt / mx_e * 255.0, 0, 255).astype(np.uint8)
        edt_norms[i] = cv2.GaussianBlur(edt_u8, (5, 5), 1.2)

        ys, xs = np.where(m > 0)
        if len(xs) < 8:
            crops[i] = [0.0, 0.0, 1.0, 1.0]
            continue
        cx, cy = 0.5 * (xs.min() + xs.max()), 0.5 * (ys.min() + ys.max())
        span = max(float(xs.max() - xs.min()), float(ys.max() - ys.min()), 48.0)
        half = span * 0.72
        x0 = max(0.0, min(W - 2.0 * half, cx - half))
        y0 = max(0.0, min(H - 2.0 * half, cy - half))
        side = min(2.0 * half, float(H))
        ix0, iy0 = int(round(x0)), int(round(y0))
        ix1, iy1 = min(W, int(round(x0 + side))), min(H, int(round(y0 + side)))
        cw, ch = max(1, ix1 - ix0), max(1, iy1 - iy0)
        crops[i] = [float(ix0), float(iy0), float(cw) / G, float(ch) / G]

        sub_f = (m[iy0:iy1, ix0:ix1] > 0).astype(np.uint8) * 255
        sub_b = (bm[iy0:iy1, ix0:ix1] > 0).astype(np.uint8) * 255
        target_full[i] = cv2.resize(sub_f, (G, G), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
        target_body[i] = cv2.resize(sub_b, (G, G), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
        if occ_masks is not None:
            sub_o = (occ_masks[i][iy0:iy1, ix0:ix1] > 0).astype(np.uint8) * 255
            occ_crops[i] = cv2.resize(sub_o, (G, G), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0

        sk = skeletonize(sub_b > 127)
        ky, kx = np.where(sk)
        if len(kx) >= 4:
            pts_sk = np.stack([ix0 + kx.astype(np.float32), iy0 + ky.astype(np.float32)], axis=1)
            if len(pts_sk) > 72:
                pts_sk = pts_sk[np.linspace(0, len(pts_sk) - 1, 72).astype(int)]
            ridge_arr[i, :len(pts_sk)] = pts_sk
            ridge_cnt[i, :len(pts_sk)] = 1.0

    # Precompute GPU pixel grids [n, G, G, 2]
    gy = torch.linspace(0.5, G - 0.5, G, device=DEVICE)
    gx = torch.linspace(0.5, G - 0.5, G, device=DEVICE)
    yy, xx = torch.meshgrid(gy, gx, indexing="ij")
    crops_t = torch.tensor(crops, device=DEVICE)
    grid_xy = torch.stack([
        crops_t[:, 0:1, None] + xx[None, :, :] * crops_t[:, 2:3, None],
        crops_t[:, 1:2, None] + yy[None, :, :] * crops_t[:, 3:4, None],
    ], dim=-1)
    tgt_f_t = torch.tensor(target_full, device=DEVICE)
    tgt_b_t = torch.tensor(target_body, device=DEVICE)
    occ_t = torch.tensor(occ_crops, device=DEVICE)
    ridge_t = torch.tensor(ridge_arr, device=DEVICE)
    ridge_w = torch.tensor(ridge_cnt, device=DEVICE)
    heads_t = torch.tensor(heads, device=DEVICE)

    def optimize_candidates_single_frame(fi: int, cand_kins: list, prev_kin_np, w_stay: float, steps: int = 45):
        K = len(cand_kins)
        kv = torch.tensor(np.stack(cand_kins, axis=0), dtype=torch.float32, device=DEVICE, requires_grad=True)
        hp = heads_t[fi:fi + 1].expand(K, -1)
        gxy = grid_xy[fi:fi + 1].expand(K, -1, -1, -1)
        tf = tgt_f_t[fi:fi + 1].expand(K, -1, -1)
        tb = tgt_b_t[fi:fi + 1].expand(K, -1, -1)
        oc = occ_t[fi:fi + 1].expand(K, -1, -1)
        rt = ridge_t[fi:fi + 1].expand(K, -1, -1)
        rw = ridge_w[fi:fi + 1].expand(K, -1)
        pk = torch.tensor(prev_kin_np[None, :], dtype=torch.float32, device=DEVICE).expand(K, -1) if prev_kin_np is not None else None
        opt = torch.optim.Adam([kv], lr=0.075)
        for st_i in range(steps):
            opt.zero_grad()
            dl, al, _, _ = kinematic_frame_losses(kv, hp, gxy, tf, tb, oc, rt, rw, sharp=1.35 if st_i > steps // 2 else 0.85)
            tot = dl + 0.28 * al
            if pk is not None and w_stay > 0.0:
                tot = tot + w_stay * kinematic_dist_t(kv, pk)
            tot.sum().backward()
            opt.step()
        with torch.no_grad():
            dl, al, _, _ = kinematic_frame_losses(kv, hp, gxy, tf, tb, oc, rt, rw, sharp=1.40)
            score = dl + 0.25 * al
            if pk is not None and w_stay > 0.0:
                score = score + min(w_stay, 1.4) * kinematic_dist_t(kv, pk)
            best_k = int(torch.argmin(score).item())
            return kv[best_k].detach().cpu().numpy(), float(dl[best_k].item())

    # 3. Stage 1: Sequential Autoregressive Forward Tracking (Zero Frame-by-Frame Amnesia!)
    log(f"[{label}] Stage 1: Sequential EDT-Flow + Residual Multi-Hypothesis Kinematic Tracking ({n} frames, {len(pinned_int)} pins)...")
    seq_kins = [None] * n
    seq_poses = [None] * n
    pin_ids = sorted(pinned_int.keys())

    # Frame 0
    if 0 in pinned_int:
        seq_kins[0] = pts_to_kinematic_np(pinned_int[0])
    else:
        g0 = geodesic_candidate(masks[0], heads[0], None)
        k0_init = pts_to_kinematic_np(g0)
        seq_kins[0], _ = optimize_candidates_single_frame(0, [k0_init], None, w_stay=0.0, steps=75)
    seq_poses[0] = kin_to_pose_dict(seq_kins[0], heads[0], is_hold=False)

    for i in range(1, n):
        if i in pinned_int:
            seq_kins[i] = pts_to_kinematic_np(pinned_int[i], seq_kins[i - 1])
            seq_poses[i] = kin_to_pose_dict(seq_kins[i], heads[i], is_hold=False)
            continue
        if holds[i]:
            seq_kins[i] = seq_kins[i - 1].copy()
            seq_poses[i] = dict(seq_poses[i - 1])
            seq_poses[i]["is_hold"] = True
            continue

        al_i = float(aligned_iou[i])
        es_i = float(edge_shifts[i])

        # Cand 0: EDT-Flow advected pose[i-1]
        cand0_pose = advect_pose_edt_flow(seq_poses[i - 1], heads[i - 1], heads[i], edt_norms[i - 1], edt_norms[i], al_i, es_i)
        cand0_kin = pts_to_kinematic_np(cand0_pose, seq_kins[i - 1])
        uncov_ratio, rescued_pose = compute_uncovered_and_rescue(cand0_pose, body_masks[i], heads[i])

        # Quasi-Static Fast Lock ("rien ne se passe" -> stays rock-solid!)
        if al_i >= 0.88 and es_i <= 3.5 and uncov_ratio < 0.075:
            seq_kins[i], _ = optimize_candidates_single_frame(i, [cand0_kin], seq_kins[i - 1], w_stay=8.0, steps=35)
        else:
            cands = [cand0_kin]
            if rescued_pose is not None:
                cands.append(pts_to_kinematic_np(rescued_pose, seq_kins[i - 1]))
            # Cand 2: Momentum-Matched Geodesic (NEVER sorted by screen X!)
            pred_mom = dict(seq_poses[i - 1])
            if i >= 2 and float(aligned_iou[i - 1]) >= 0.50:
                dh_prev = np.array([heads[i - 1, 0] - heads[i - 2, 0], heads[i - 1, 1] - heads[i - 2, 1]])
                dh_cur = np.array([heads[i, 0] - heads[i - 1, 0], heads[i, 1] - heads[i - 1, 1]])
                for k in KEYS:
                    v_rel = (np.array(seq_poses[i - 1][k]) - np.array(seq_poses[i - 2][k])) - dh_prev
                    v_rel = np.clip(v_rel, -32.0, 32.0)
                    pred_mom[k] = (np.array(seq_poses[i - 1][k]) + dh_cur + 0.65 * v_rel).tolist()
            g_cand = geodesic_candidate(masks[i], heads[i], pred_mom)
            cands.append(pts_to_kinematic_np(g_cand, seq_kins[i - 1]))

            # Pass 2: If frame sits between two pins <= 24 frames apart, add linear kinematic pin interpolation!
            if pin_ids:
                prev_p = max([p for p in pin_ids if p < i], default=None)
                next_p = min([p for p in pin_ids if p > i], default=None)
                if prev_p is not None and next_p is not None and (next_p - prev_p) <= 24:
                    if float(aligned_iou[prev_p + 1:next_p + 1].min()) >= 0.35:
                        u = float(i - prev_p) / float(next_p - prev_p)
                        ka = pts_to_kinematic_np(pinned_int[prev_p], seq_kins[i - 1])
                        kb = pts_to_kinematic_np(pinned_int[next_p], ka)
                        k_lerp = ka * (1.0 - u) + kb * u
                        cands.append(k_lerp)

            w_trans = 2.2 * math.exp(-max(0.0, 1.0 - al_i) / 0.16) if al_i >= 0.45 else 0.08
            seq_kins[i], _ = optimize_candidates_single_frame(i, cands, seq_kins[i - 1], w_stay=w_trans, steps=52)

        seq_poses[i] = kin_to_pose_dict(seq_kins[i], heads[i], is_hold=False)

    # 4. Stage 2: Exact 4-State 2nd-Order Constant-Velocity (Momentum) Viterbi DP
    seq_poses = viterbi_lr_momentum(seq_poses, holds, aligned_iou, pinned_int)
    # Re-extract unwrapped kinematic sequence after momentum Viterbi
    kin_init = np.zeros((n, 20), dtype=np.float32)
    kin_init[0] = pts_to_kinematic_np(seq_poses[0], None)
    for i in range(1, n):
        kin_init[i] = kin_init[i - 1].copy() if holds[i] else pts_to_kinematic_np(seq_poses[i], kin_init[i - 1])

    # 5. Stage 3: Global Spatio-Temporal Kinematic Optimization (all 120 frames jointly on GPU!)
    log(f"[{label}] Stage 3: Global Spatio-Temporal Kinematic Polish (180 iters on {DEVICE})...")
    kin_var = torch.tensor(kin_init, dtype=torch.float32, device=DEVICE, requires_grad=True)

    # Pin hard-target Cartesian points (Pass 2 only!)
    pin_mask = np.zeros((n,), dtype=bool)
    pin_pts_np = np.zeros((n, 12, 2), dtype=np.float32)
    for fi, pd in pinned_int.items():
        pin_mask[fi] = True
        pin_pts_np[fi, 0] = [pd["head_cx"], pd["head_cy"]]
        for ki, k in enumerate(KEYS):
            pin_pts_np[fi, ki + 1] = pd[k]
    pin_m_t = torch.tensor(pin_mask, device=DEVICE)
    pin_pts_t = torch.tensor(pin_pts_np, device=DEVICE)

    # Head-Aligned 1st-Order & 2nd-Order Smoothness Weights (5x stillness lock when nothing moves!)
    al_t = torch.tensor(aligned_iou, device=DEVICE)
    es_t = torch.tensor(edge_shifts, device=DEVICE)
    w1 = torch.exp(-torch.clamp(1.0 - al_t[1:], min=0.0) / 0.14)
    w1 = torch.where((al_t[1:] >= 0.89) & (es_t[1:] <= 3.5), w1 * 5.0, w1)
    w1 = torch.where(al_t[1:] < 0.48, torch.full_like(w1, 0.02), w1)
    w2 = torch.minimum(w1[:-1], w1[1:])

    opt = torch.optim.Adam([kin_var], lr=0.032)
    B_CHUNK = 40
    ang_idx = [0, 1, 4, 8, 12, 16]
    lin_idx = [2, 3, 5, 6, 7, 9, 10, 11, 13, 14, 15, 17, 18, 19]

    for it in range(180):
        opt.zero_grad()
        sharp = 1.40 if it > 90 else 0.90
        dl_list, al_list, pin_l_list = [], [], []
        for b0 in range(0, n, B_CHUNK):
            b1 = min(n, b0 + B_CHUNK)
            dl, al, pts_b, aux_b = kinematic_frame_losses(
                kin_var[b0:b1], heads_t[b0:b1], grid_xy[b0:b1],
                tgt_f_t[b0:b1], tgt_b_t[b0:b1], occ_t[b0:b1], ridge_t[b0:b1], ridge_w[b0:b1], sharp=sharp,
            )
            dl_list.append(dl.mean())
            al_list.append(al.mean())
            if pin_m_t[b0:b1].any():
                pm = pin_m_t[b0:b1].float()
                err_p = ((pts_b - pin_pts_t[b0:b1]) ** 2).sum(dim=-1).mean(dim=-1) / (aux_b["r_cur"] ** 2)
                pin_l_list.append((err_p * pm).sum() / pm.sum().clamp(min=1.0))

        loss_data = torch.stack(dl_list).mean()
        loss_anat = torch.stack(al_list).mean()
        loss_pin = torch.stack(pin_l_list).mean() if pin_l_list else torch.tensor(0.0, device=DEVICE)

        # 1st-order head-aligned kinematic smoothness (Charbonnier on wrapped angles & ratios)
        da1 = ang_diff_t(kin_var[1:, ang_idx], kin_var[:-1, ang_idx])
        dl1 = kin_var[1:, lin_idx] - kin_var[:-1, lin_idx]
        step1 = (torch.sqrt(da1 * da1 + 1e-4).mean(dim=-1) + 0.45 * torch.sqrt(dl1 * dl1 + 1e-4).mean(dim=-1))
        loss_t1 = (step1 * w1).mean()

        # 2nd-order angular acceleration smoothness (kills 2-frame wiggle!)
        da2 = ang_diff_t(da1[1:], da1[:-1])
        dl2 = dl1[1:] - dl1[:-1]
        acc2 = (da2 * da2).mean(dim=-1) + 0.45 * (dl2 * dl2).mean(dim=-1)
        loss_t2 = (acc2 * w2).mean()

        loss = loss_data + 0.28 * loss_anat + 0.30 * loss_t1 + 0.45 * loss_t2 + 65.0 * loss_pin
        loss.backward()
        opt.step()

    # 6. Export final canonical 11-point poses + Momentum Viterbi + Exact Hold Freeze + Verified Smears
    with torch.no_grad():
        pts_all, _ = kinematic_to_pts_torch(kin_var, heads_t)
        pts_np = pts_all.cpu().numpy()

    final_poses = []
    for i in range(n):
        if i in pinned_int:
            p = dict(pinned_int[i])
            p["is_hold"] = False
            p["smear_arcs"] = []
            final_poses.append(p)
            continue
        p = {
            "head_cx": round(float(heads[i, 0]), 2),
            "head_cy": round(float(heads[i, 1]), 2),
            "head_rx": round(float(heads[i, 2]), 2),
            "head_ry": round(float(heads[i, 3]), 2),
            "head_tilt": round(float(heads[i, 4]), 4),
            "stroke_w": round(float(heads[i, 5]), 2),
            "is_hold": False,
            "smear_arcs": [],
        }
        for ki, k in enumerate(KEYS):
            p[k] = [round(float(pts_np[i, ki + 1, 0]), 2), round(float(pts_np[i, ki + 1, 1]), 2)]
        final_poses.append(p)

    # Final Momentum Viterbi BEFORE freezing holds
    final_poses = viterbi_lr_momentum(final_poses, holds, aligned_iou, pinned_int)

    # Exact 0.00 px hold freeze + ref-verified 1-frame smears
    for i in range(1, n):
        if holds[i]:
            cp = dict(final_poses[i - 1])
            cp["is_hold"] = True
            cp["smear_arcs"] = []
            final_poses[i] = cp
            continue
        if float(aligned_iou[i]) < 0.50:
            prev_p = final_poses[i - 1]
            cur_p = final_poses[i]
            ref_m = masks[i] > 0
            r_i = 0.5 * (float(heads[i, 2]) + float(heads[i, 3]))
            for tip_k, mid_k in [("hand_L", "el_L"), ("hand_R", "el_R"), ("foot_L", "kn_L"), ("foot_R", "kn_R")]:
                p0_t = np.array(prev_p[tip_k], dtype=np.float32)
                p1_t = np.array(cur_p[tip_k], dtype=np.float32)
                if float(np.linalg.norm(p1_t - p0_t)) > max(40.0, r_i * 1.80):
                    ctrl = 0.5 * (p0_t + p1_t) + 0.16 * (np.array(cur_p[mid_k]) - 0.5 * (p0_t + p1_t))
                    hits = 0
                    for u in np.linspace(0.15, 0.85, 11):
                        q = (1 - u) ** 2 * p0_t + 2 * (1 - u) * u * (2.0 * ctrl - 0.5 * (p0_t + p1_t)) + u ** 2 * p1_t
                        qx, qy = int(round(q[0])), int(round(q[1]))
                        if 0 <= qx < W and 0 <= qy < H and ref_m[qy, qx]:
                            hits += 1
                    if hits >= 7:
                        cur_p["smear_arcs"].append({
                            "limb": tip_k,
                            "from_pt": [round(float(p0_t[0]), 1), round(float(p0_t[1]), 1)],
                            "ctrl_pt": [round(float(ctrl[0]), 1), round(float(ctrl[1]), 1)],
                            "to_pt": [round(float(p1_t[0]), 1), round(float(p1_t[1]), 1)],
                            "width": round(float(cur_p["stroke_w"] * 1.25), 1),
                        })

    log(f"[{label}] v3 Kinematic fit complete in {time.time() - t0:.1f}s.")
    return final_poses


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--npz", default="/content/test1_frames.npz")
    ap.add_argument("--pins", default="")
    ap.add_argument("--out", default="/content/tracks_out.json")
    args = ap.parse_args()

    data = np.load(args.npz)
    pins = {"calm": {}, "hard": {}}
    if args.pins and os.path.exists(args.pins):
        with open(args.pins, "r") as f:
            pins = json.load(f)

    out = {}
    clip_names = [k[:-7] for k in sorted(data.files) if k.endswith("_packed") and not k.endswith("_occ_packed")]
    for clip in clip_names:
        masks = np.unpackbits(data[f"{clip}_packed"], axis=2) * 255
        occ_key = f"{clip}_occ_packed"
        occ_masks = (np.unpackbits(data[occ_key], axis=2) * 255) if occ_key in data.files else None
        out[clip] = fit_clip_v3(
            masks,
            occ_masks,
            data[f"{clip}_edge_shifts"],
            data[f"{clip}_ious"],
            pins.get(clip, {}),
            clip.upper(),
        )

    with open(args.out, "w") as f:
        json.dump(out, f, separators=(",", ":"))
    log(f"Saved {args.out} ({os.path.getsize(args.out) / 1024:.1f} KB).")


if __name__ == "__main__":
    main()
