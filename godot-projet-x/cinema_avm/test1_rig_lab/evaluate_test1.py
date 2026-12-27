#!/usr/bin/env python3
"""Objective Test 1 Evaluator & Exact Curved-Rig Rasterizer (Zero-Cheating Audit).

Implements:
  1. Exact rasterization of the canonical 11-point curved rig (matching FixedCurvedRig.gd:
     quadratic Bezier passing through p1 at t=0.5 via ctrl = 2*p1 - 0.5*(p0+p2),
     constant stroke_w round-capped ribbons + hollow elliptical head ring + optional smear_arcs).
  2. Pre-committed 5-gate FAIL definition on every frame:
     - Gate 1 (IoU): silhouette IoU < 0.88 * IoU_plafond_manuel (or < 0.80 * ceiling on smear frames)
     - Gate 2 (Extremity D95): 95th-percentile distance from real ref medial pixels to rig centerline > max(8.0 px, 0.35 * head_r)
     - Gate 3 (L/R Swap): crossed arm/leg assignment beats direct assignment by > 14 px between f-1 and f
     - Gate 4 (Hold error): false-positive hold on moving frame (ref edge shift > 1.5 px) OR joint drift > 0.5 px on true ref hold
     - Gate 5 (Quasi-Static Jitter): when head-aligned mask IoU >= 0.88 and edge shift <= 3.5 px ("rien ne se passe"),
       max head-relative body joint jump > max(12.0 px, 4.0 * edge_shift)
  3. Hold Precision / Recall against ground-truth holds.
  4. Real film-wide extrapolation using avm_hero_24fps.bin (exact calm vs fast-action frame distribution across 16,608 hero frames).
"""
import argparse
import json
import math
import os
import struct
import zlib

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

W, H = 1280, 720


def sample_quad_bezier(p0, p1, p2, steps=12):
    p0 = np.asarray(p0, dtype=np.float32)
    p1 = np.asarray(p1, dtype=np.float32)
    p2 = np.asarray(p2, dtype=np.float32)
    ctrl = 2.0 * p1 - 0.5 * (p0 + p2)
    us = np.linspace(0.0, 1.0, steps + 1, dtype=np.float32)[:, None]
    om = 1.0 - us
    return om * om * p0 + 2.0 * om * us * ctrl + us * us * p2


def rasterize_rig(pose: dict, include_smears: bool = True):
    """Rasterize canonical 11-point curved rig into (full_mask_bool [H,W], centerline_mask_bool [H,W])."""
    img_full = Image.new("L", (W, H), 0)
    img_ctr = Image.new("L", (W, H), 0)
    df = ImageDraw.Draw(img_full)
    dc = ImageDraw.Draw(img_ctr)

    hc = (float(pose["head_cx"]), float(pose["head_cy"]))
    hrx = max(3.0, float(pose["head_rx"]))
    hry = max(3.0, float(pose["head_ry"]))
    tilt = float(pose.get("head_tilt", 0.0))
    sw = max(2.2, float(pose.get("stroke_w", 9.0)))
    hw = sw * 0.5

    nk = np.asarray(pose["neck"], dtype=np.float32)
    md = np.asarray(pose["mid_spine"], dtype=np.float32)
    hp = np.asarray(pose["hip"], dtype=np.float32)
    sh = nk * 0.72 + md * 0.28

    curves = [
        sample_quad_bezier(nk, md, hp, 12),
        sample_quad_bezier(sh, pose["el_L"], pose["hand_L"], 12),
        sample_quad_bezier(sh, pose["el_R"], pose["hand_R"], 12),
        sample_quad_bezier(hp, pose["kn_L"], pose["foot_L"], 12),
        sample_quad_bezier(hp, pose["kn_R"], pose["foot_R"], 12),
    ]

    w_int = max(2, int(round(sw)))
    for pts in curves:
        poly = [(float(p[0]), float(p[1])) for p in pts]
        df.line(poly, fill=255, width=w_int, joint="curve")
        dc.line(poly, fill=255, width=2)
        for px, py in (poly[0], poly[len(poly) // 2], poly[-1]):
            df.ellipse([px - hw, py - hw, px + hw, py + hw], fill=255)

    # Elliptical head ring (centerline radius hrx, hry, stroke width sw)
    ct, st = math.cos(tilt), math.sin(tilt)
    ang_pts = []
    for k in range(37):
        a = 2.0 * math.pi * k / 36.0
        lx = math.cos(a) * hrx
        ly = math.sin(a) * hry
        ang_pts.append((hc[0] + lx * ct - ly * st, hc[1] + lx * st + ly * ct))
    df.line(ang_pts, fill=255, width=w_int, joint="curve")
    dc.line(ang_pts, fill=255, width=2)

    if include_smears:
        for sm in pose.get("smear_arcs", []):
            pts = sample_quad_bezier(sm["from_pt"], sm["ctrl_pt"], sm["to_pt"], 12)
            poly = [(float(p[0]), float(p[1])) for p in pts]
            sm_w = max(3, int(round(float(sm.get("width", sw * 1.4)))))
            df.line(poly, fill=255, width=sm_w, joint="curve")
            dc.line(poly, fill=255, width=2)

    return (np.array(img_full) > 127), (np.array(img_ctr) > 127)


def compute_frame_metrics(pose: dict, ref_mask: np.ndarray, occ_mask: np.ndarray = None) -> dict:
    rig_mask, rig_ctr = rasterize_rig(pose, include_smears=True)
    inter_raw = int((rig_mask & ref_mask).sum())
    union_raw = int((rig_mask | ref_mask).sum())
    iou_raw = float(inter_raw) / float(max(union_raw, 1))
    if occ_mask is not None:
        # Exclude opaque foreground math symbols from rig overdraw penalty
        rig_vis = rig_mask & (~occ_mask)
        inter = int((rig_mask & ref_mask).sum())
        union = int((rig_vis | ref_mask).sum())
        iou = float(inter) / float(max(union, 1))
    else:
        iou = iou_raw

    # D95_skel_to_rig: distance from real high-EDT ridge/interior of ref_mask to rig centerline
    ys, xs = np.where(ref_mask)
    if len(xs) < 8:
        return {"iou": iou, "d95_px": 0.0, "head_r": float(pose.get("head_rx", 20.0))}
    pad = 40
    y0, y1 = max(0, int(ys.min()) - pad), min(H, int(ys.max()) + pad + 1)
    x0, x1 = max(0, int(xs.min()) - pad), min(W, int(xs.max()) + pad + 1)
    sub_ref = ref_mask[y0:y1, x0:x1]
    sub_ctr = rig_ctr[y0:y1, x0:x1]

    # Approximate medial ridge of ref_mask using local EDT peaks (fast, zero skimage dependency locally)
    edt = ndimage.distance_transform_edt(sub_ref)
    max_f = ndimage.maximum_filter(edt, size=3)
    ridge = sub_ref & (edt >= np.maximum(1.2, max_f - 0.35))
    if not ridge.any():
        ridge = sub_ref

    if not sub_ctr.any():
        d95 = 999.0
    else:
        dt_rig = ndimage.distance_transform_edt(~sub_ctr)
        dists = dt_rig[ridge]
        d95 = float(np.percentile(dists, 95)) if len(dists) else 0.0

    head_r = 0.5 * (float(pose["head_rx"]) + float(pose["head_ry"]))
    return {"iou": round(iou, 4), "iou_raw": round(iou_raw, 4), "d95_px": round(d95, 2), "head_r": round(head_r, 2)}


def detect_lr_swap(prev_pose: dict, cur_pose: dict) -> dict:
    """Detect whether left/right arms or legs swapped identities between consecutive frames."""
    def check_pair(k_mid_l, k_tip_l, k_mid_r, k_tip_r):
        pl0 = np.asarray(prev_pose[k_tip_l], dtype=np.float32)
        pr0 = np.asarray(prev_pose[k_tip_r], dtype=np.float32)
        pl1 = np.asarray(cur_pose[k_tip_l], dtype=np.float32)
        pr1 = np.asarray(cur_pose[k_tip_r], dtype=np.float32)
        ml0 = np.asarray(prev_pose[k_mid_l], dtype=np.float32)
        mr0 = np.asarray(prev_pose[k_mid_r], dtype=np.float32)
        ml1 = np.asarray(cur_pose[k_mid_l], dtype=np.float32)
        mr1 = np.asarray(cur_pose[k_mid_r], dtype=np.float32)
        direct = (np.linalg.norm(pl1 - pl0) + np.linalg.norm(pr1 - pr0)
                  + 0.5 * (np.linalg.norm(ml1 - ml0) + np.linalg.norm(mr1 - mr0)))
        crossed = (np.linalg.norm(pl1 - pr0) + np.linalg.norm(pr1 - pl0)
                   + 0.5 * (np.linalg.norm(ml1 - mr0) + np.linalg.norm(mr1 - ml0)))
        # Swap flagged when crossed assignment is dramatically cheaper (> 14 px) AND endpoints were separated
        sep = 0.5 * (np.linalg.norm(pl0 - pr0) + np.linalg.norm(pl1 - pr1))
        return bool(sep > 14.0 and (direct - crossed) > 14.0)

    arm_sw = check_pair("el_L", "hand_L", "el_R", "hand_R")
    leg_sw = check_pair("kn_L", "foot_L", "kn_R", "foot_R")
    return {"arm_swap": arm_sw, "leg_swap": leg_sw, "any_swap": arm_sw or leg_sw}


def max_joint_drift(p0: dict, p1: dict) -> float:
    keys = ["neck", "mid_spine", "hip", "el_L", "hand_L", "el_R", "hand_R", "kn_L", "foot_L", "kn_R", "foot_R"]
    md = math.hypot(float(p1["head_cx"]) - float(p0["head_cx"]), float(p1["head_cy"]) - float(p0["head_cy"]))
    for k in keys:
        d = math.hypot(float(p1[k][0]) - float(p0[k][0]), float(p1[k][1]) - float(p0[k][1]))
        if d > md:
            md = d
    return md


def max_body_rel_jump(p0: dict, p1: dict) -> float:
    """Maximum head-relative displacement across all 11 body joints between f-1 and f."""
    keys = ["neck", "mid_spine", "hip", "el_L", "hand_L", "el_R", "hand_R", "kn_L", "foot_L", "kn_R", "foot_R"]
    dhx = float(p1["head_cx"]) - float(p0["head_cx"])
    dhy = float(p1["head_cy"]) - float(p0["head_cy"])
    md = 0.0
    for k in keys:
        dx = (float(p1[k][0]) - float(p0[k][0])) - dhx
        dy = (float(p1[k][1]) - float(p0[k][1])) - dhy
        d = math.hypot(dx, dy)
        if d > md:
            md = d
    return md


def head_aligned_mask_iou(m0: np.ndarray, m1: np.ndarray, dhx: float, dhy: float) -> float:
    ys0, xs0 = np.where(m0)
    ys1, xs1 = np.where(m1)
    if len(xs0) < 4 or len(xs1) < 4:
        return 0.0
    pad = int(max(abs(dhx), abs(dhy))) + 16
    x0 = max(0, min(int(xs0.min()), int(xs1.min())) - pad)
    y0 = max(0, min(int(ys0.min()), int(ys1.min())) - pad)
    x1 = min(W, max(int(xs0.max()), int(xs1.max())) + pad + 1)
    y1 = min(H, max(int(ys0.max()), int(ys1.max())) + pad + 1)
    sub0 = m0[y0:y1, x0:x1].astype(np.uint8)
    sub1 = m1[y0:y1, x0:x1]
    s0 = ndimage.shift(sub0, shift=(round(dhy), round(dhx)), order=0, cval=0) > 0
    inter = int((s0 & sub1).sum())
    union = int((s0 | sub1).sum())
    return float(inter) / float(max(union, 1))


def evaluate_manual_benchmark(npz_path: str, bench_json: str, out_verify_png: str = "") -> dict:
    data = np.load(npz_path)
    with open(bench_json, "r") as f:
        bench = json.load(f)
    per_frame = {}
    ious, d95s = [], []

    crops = {}
    if os.path.exists("/tmp/test1_bench10_crops.json"):
        with open("/tmp/test1_bench10_crops.json", "r") as f:
            crops = json.load(f)

    sheet = Image.new("RGB", (560 * 2, 560 * 5), (12, 12, 16)) if out_verify_png else None
    keys_order = [
        ("calm", 8), ("calm", 32), ("calm", 58), ("calm", 84), ("calm", 110),
        ("hard", 10), ("hard", 36), ("hard", 64), ("hard", 88), ("hard", 108),
    ]

    for idx, (clip, fi) in enumerate(keys_order):
        k = f"{clip}_{fi}"
        pose = bench[k]
        ref_m = np.unpackbits(data[f"{clip}_packed"][fi], axis=1) > 0
        m = compute_frame_metrics(pose, ref_m)
        per_frame[k] = m
        ious.append(m["iou"])
        d95s.append(m["d95_px"])

        if sheet is not None:
            ref_rgb = np.array(Image.open(f"/tmp/test1_ref/{clip}/f_{fi:03d}.png").convert("RGB"))
            rig_m, _ = rasterize_rig(pose, include_smears=True)
            # Color-code overlay: orange=ref only (missed), cyan=rig only (excess), green=overlap!
            ov = (ref_rgb * 0.45).astype(np.uint8)
            ov[ref_m & rig_m] = [60, 235, 110]
            ov[ref_m & (~rig_m)] = [255, 80, 40]
            ov[(~ref_m) & rig_m] = [0, 220, 255]
            x0, y0, x1, y1 = crops.get(k, [0, 0, W, H])
            cim = Image.fromarray(ov[y0:y1, x0:x1]).resize((560, 560), Image.Resampling.NEAREST)
            dr = ImageDraw.Draw(cim)
            dr.rectangle([0, 0, 440, 24], fill=(8, 10, 16))
            dr.text((6, 5), f"{k.upper()} IoU={m['iou']:.3f} D95={m['d95_px']:.1f}px (green=hit, red=miss, cyan=over)", fill=(255, 235, 140))
            r_i, c_i = divmod(idx, 2)
            sheet.paste(cim, (c_i * 560, r_i * 560))

    if sheet is not None:
        sheet.save(out_verify_png)

    res = {
        "iou_plafond_median": round(float(np.median(ious)), 4),
        "iou_plafond_mean": round(float(np.mean(ious)), 4),
        "iou_plafond_min": round(float(np.min(ious)), 4),
        "iou_plafond_max": round(float(np.max(ious)), 4),
        "d95_median_px": round(float(np.median(d95s)), 2),
        "d95_max_px": round(float(np.max(d95s)), 2),
        "per_frame": per_frame,
    }
    return res


def evaluate_track(npz_path: str, tracks_json: str, iou_ceiling: float, bench_keys_by_clip: dict = None) -> dict:
    data = np.load(npz_path)
    with open(tracks_json, "r") as f:
        tracks = json.load(f)

    iou_thresh_std = 0.88 * iou_ceiling
    iou_thresh_smear = 0.80 * iou_ceiling
    out = {"iou_ceiling": iou_ceiling, "iou_thresh_std": round(iou_thresh_std, 4), "iou_thresh_smear": round(iou_thresh_smear, 4), "clips": {}}

    for clip in sorted(tracks.keys()):
        if f"{clip}_packed" not in data.files:
            continue
        poses = tracks[clip]
        gt_holds = data[f"{clip}_gt_holds"].astype(bool)
        edge_shifts = data[f"{clip}_edge_shifts"]
        packed = data[f"{clip}_packed"]
        occ_packed = data[f"{clip}_occ_packed"] if f"{clip}_occ_packed" in data.files else None

        ious, ious_raw, d95s, still_jumps = [], [], [], []
        upside_down_cnt = 0
        fail_frames = []
        fail_reasons_cnt = {"iou": 0, "d95": 0, "lr_swap": 0, "hold_fp": 0, "hold_drift": 0, "jitter": 0}
        hold_tp = hold_fp = hold_fn = 0
        heldout_ious = []
        heldout_set = set(bench_keys_by_clip.get(clip, [])) if bench_keys_by_clip else set()
        prev_ref_m = None

        for fi in range(len(poses)):
            p = poses[fi]
            ref_m = np.unpackbits(packed[fi], axis=1) > 0
            occ_m = (np.unpackbits(occ_packed[fi], axis=1) > 0) if occ_packed is not None else None
            fm = compute_frame_metrics(p, ref_m, occ_m)
            ious.append(fm["iou"])
            ious_raw.append(fm["iou_raw"])
            d95s.append(fm["d95_px"])
            if float(p["head_cy"]) > float(p["hip"][1]) + 0.5 * fm["head_r"]:
                upside_down_cnt += 1
            if fi in heldout_set:
                heldout_ious.append(fm["iou"])

            reasons = []
            has_smear = len(p.get("smear_arcs", [])) > 0
            th_iou = iou_thresh_smear if has_smear else iou_thresh_std
            if fm["iou"] < th_iou:
                reasons.append(f"iou({fm['iou']:.3f}<{th_iou:.3f})")
                fail_reasons_cnt["iou"] += 1

            th_d95 = max(8.0, 0.35 * fm["head_r"])
            if fm["d95_px"] > th_d95:
                reasons.append(f"d95({fm['d95_px']:.1f}>{th_d95:.1f})")
                fail_reasons_cnt["d95"] += 1

            pred_hold = bool(p.get("is_hold", False))
            if fi > 0:
                sw = detect_lr_swap(poses[fi - 1], p)
                if sw["any_swap"]:
                    reasons.append("lr_swap(" + ("arm" if sw["arm_swap"] else "") + ("+" if sw["arm_swap"] and sw["leg_swap"] else "") + ("leg" if sw["leg_swap"] else "") + ")")
                    fail_reasons_cnt["lr_swap"] += 1

                # Hold precision/recall & pre-committed Gate 4
                if pred_hold and gt_holds[fi]:
                    hold_tp += 1
                elif pred_hold and not gt_holds[fi]:
                    hold_fp += 1
                    if float(edge_shifts[fi]) > 1.5:
                        reasons.append(f"hold_fp(shift={float(edge_shifts[fi]):.2f}px)")
                        fail_reasons_cnt["hold_fp"] += 1
                elif (not pred_hold) and gt_holds[fi]:
                    hold_fn += 1

                if gt_holds[fi]:
                    drf = max_joint_drift(poses[fi - 1], p)
                    if drf > 0.5:
                        reasons.append(f"hold_drift({drf:.2f}px)")
                        fail_reasons_cnt["hold_drift"] += 1

                # Gate 5: Quasi-static jitter gate (catches squirming lines when nothing moves!)
                dhx = float(p["head_cx"]) - float(poses[fi - 1]["head_cx"])
                dhy = float(p["head_cy"]) - float(poses[fi - 1]["head_cy"])
                al_iou = head_aligned_mask_iou(prev_ref_m, ref_m, dhx, dhy)
                eshift = float(edge_shifts[fi])
                if al_iou >= 0.88 and eshift <= 3.5:
                    rj = max_body_rel_jump(poses[fi - 1], p)
                    still_jumps.append(rj)
                    th_jit = max(12.0, 4.0 * eshift)
                    if rj > th_jit:
                        reasons.append(f"jitter({rj:.1f}>{th_jit:.1f}px)")
                        fail_reasons_cnt["jitter"] += 1

            prev_ref_m = ref_m
            if reasons:
                fail_frames.append({"f": fi, "iou": fm["iou"], "d95_px": fm["d95_px"], "reasons": reasons})

        h_prec = hold_tp / max(hold_tp + hold_fp, 1)
        h_rec = hold_tp / max(hold_tp + hold_fn, 1)
        out["clips"][clip] = {
            "total_frames": len(poses),
            "fail_count": len(fail_frames),
            "fail_rate_per_100": round(len(fail_frames) / max(len(poses), 1) * 100.0, 2),
            "fail_reasons_breakdown": fail_reasons_cnt,
            "iou_median": round(float(np.median(ious)), 4),
            "iou_raw_unmasked_median": round(float(np.median(ious_raw)), 4),
            "iou_p05": round(float(np.percentile(ious, 5)), 4),
            "iou_min": round(float(np.min(ious)), 4),
            "upside_down_count": upside_down_cnt,
            "d95_median_px": round(float(np.median(d95s)), 2),
            "d95_p95_px": round(float(np.percentile(d95s, 95)), 2),
            "jitter_still_count": len(still_jumps),
            "jitter_still_p95_px": round(float(np.percentile(still_jumps, 95)), 2) if still_jumps else 0.0,
            "jitter_still_max_px": round(float(np.max(still_jumps)), 2) if still_jumps else 0.0,
            "heldout_5f_iou_median": round(float(np.median(heldout_ious)), 4) if heldout_ious else None,
            "holds_gt": int(gt_holds.sum()),
            "hold_tp": hold_tp,
            "hold_fp": hold_fp,
            "hold_fn": hold_fn,
            "hold_precision": round(h_prec, 4),
            "hold_recall": round(h_rec, 4),
            "failed_frames": fail_frames,
        }
    return out


def compute_film_motion_profile(hero_bin_path: str) -> dict:
    """Measure EXACT real fraction of calm vs fast/hard frames across all 20,208 frames of avm_hero_24fps.bin."""
    with open(hero_bin_path, "rb") as f:
        magic, ver, fps, n, raw_len, _ = struct.unpack("<8sHHIII", f.read(24))
        assert magic == b"AVMHERO2"
        raw = zlib.decompress(f.read())
    offs = struct.unpack(f"<{n}I", raw[:n * 4])

    vis_count = 0
    hold_count = 0
    hard_frames = 0
    calm_frames = 0
    prev_h = None

    for fi in range(n):
        off = offs[fi]
        fl = raw[off]
        vis = (fl & 1) != 0
        if not vis:
            prev_h = None
            continue
        vis_count += 1
        is_hold = (fl & 2) != 0
        if is_hold:
            hold_count += 1
            calm_frames += 1
            continue
        is_smear = (fl & 8) != 0
        hx, hy, hrx, hry, hang, sw = struct.unpack_from("<6h", raw, off + 4)
        hx, hy, r_avg = hx * 0.25, hy * 0.25, 0.125 * (hrx + hry)
        n_br = raw[off + 16]
        # Classify frame as HARD if: smear, high head speed (> 0.35*r_avg/frame), or complex branch count (>= 6 or <= 2)
        speed_norm = math.hypot(hx - prev_h[0], hy - prev_h[1]) / max(r_avg, 6.0) if prev_h is not None else 0.0
        prev_h = (hx, hy)
        if is_smear or speed_norm > 0.35 or n_br >= 6 or n_br <= 2:
            hard_frames += 1
        else:
            calm_frames += 1

    return {
        "total_film_frames": n,
        "hero_visible_frames": vis_count,
        "hero_visible_sec": round(vis_count / fps, 1),
        "calm_like_frames": calm_frames,
        "hard_like_frames": hard_frames,
        "calm_fraction": round(calm_frames / max(vis_count, 1), 4),
        "hard_fraction": round(hard_frames / max(vis_count, 1), 4),
        "hold_frames": hold_count,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--mode", choices=["bench10", "eval", "extrapolate"], required=True)
    ap.add_argument("--npz", default="/tmp/test1_frames.npz")
    ap.add_argument("--bench-json", default="/home/aurel/GAME/godot-projet-x/cinema_avm/test1_rig_lab/test1_manual_benchmark_10f.json")
    ap.add_argument("--tracks-json", default="")
    ap.add_argument("--iou-ceiling", type=float, default=0.85)
    ap.add_argument("--out-png", default="")
    ap.add_argument("--out-json", default="")
    ap.add_argument("--hero-bin", default="/home/aurel/GAME/godot-projet-x/cinema_avm/data/avm_hero_24fps.bin")
    args = ap.parse_args()

    if args.mode == "bench10":
        res = evaluate_manual_benchmark(args.npz, args.bench_json, args.out_png)
    elif args.mode == "eval":
        res = evaluate_track(args.npz, args.tracks_json, args.iou_ceiling, {"calm": [8, 32, 58, 84, 110], "hard": [10, 36, 64, 88, 108]})
    else:
        res = compute_film_motion_profile(args.hero_bin)

    txt = json.dumps(res, indent=2)
    if args.out_json:
        with open(args.out_json, "w") as f:
            f.write(txt)
    print(txt)


if __name__ == "__main__":
    main()
