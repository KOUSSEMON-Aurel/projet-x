#!/usr/bin/env python3
"""Objective 24 FPS Frame-by-Frame Parity Judge (Pilot & Full 14m02s Film, dark & Whiteout aware).

Compares rendered MP4(s) frame-for-frame at exact 24.0 FPS against /home/aurel/GAME/ref/Animation_vs_Math.mp4:
  - Hero centroid error (px) & Hero silhouette / dilated-envelope IoU (handles both dark & Whiteout frames)
  - Stage foreground IoU (white equations on dark AND dark ink/cracks on Whiteout)
  - Stage PSNR (excluding hero bbox so Astrolabe palette difference doesn't distort stage fidelity) & full-frame PSNR
  - Per-act breakdown across all 15 Acts + optional 3-panel / 2-panel comparison MP4 & contact sheet.
"""
import argparse
import json
import math
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

REF_MP4 = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
W, H = 1280, 720
FPS = 24
ACT_STARTS = [0, 24, 72, 122, 180, 235, 310, 362, 438, 510, 585, 668, 715, 752, 808]
FULL_QA_TIMES = [
    12.0, 37.0, 100.0, 150.0, 187.0, 250.0,
    295.0, 340.0, 375.0, 425.0, 487.0, 550.0,
    600.0, 637.0, 677.0, 700.0, 712.0, 732.0,
    767.0, 799.0, 828.0, 835.0,
]


def open_rgb_pipe(mp4_path: str, start_sec: float, num_frames: int, scale_w: int = W, scale_h: int = H):
    vf = f"fps={FPS}"
    if scale_w != W or scale_h != H:
        vf += f",scale={scale_w}:{scale_h}:flags=area"
    cmd = [
        "ffmpeg", "-v", "error",
        "-ss", f"{start_sec:.4f}",
        "-i", mp4_path,
        "-vf", vf,
        "-frames:v", str(num_frames),
        "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    return subprocess.Popen(cmd, stdout=subprocess.PIPE, bufsize=scale_w * scale_h * 3 * 4)


def hero_mask_orange(img: np.ndarray) -> np.ndarray:
    r = img[:, :, 0].astype(np.int16)
    g = img[:, :, 1].astype(np.int16)
    b = img[:, :, 2].astype(np.int16)
    return (r > 82) & ((r - b) > 55) & ((r - g) > 38) & (b < 185)


def stage_fg_mask(img: np.ndarray, hero_m: np.ndarray) -> np.ndarray:
    """Detect crisp equations/cracks on both dark scenes and Whiteout scenes."""
    r = img[:, :, 0].astype(np.int32)
    g = img[:, :, 1].astype(np.int32)
    b = img[:, :, 2].astype(np.int32)
    luma = (77 * r + 150 * g + 29 * b) >> 8
    is_wo = float(luma.mean()) > 135.0
    if not is_wo:
        row_floor = np.percentile(luma[:, ::8], 20, axis=1)
        min_rgb = np.minimum(np.minimum(r, g), b)
        fg = (min_rgb - row_floor[:, None]) > 46
    else:
        row_ceil = np.percentile(luma[:, ::8], 80, axis=1)
        max_rgb = np.maximum(np.maximum(r, g), b)
        fg = (row_ceil[:, None] - max_rgb) > 46
    if hero_m.any():
        fg &= (~ndimage.binary_dilation(hero_m, iterations=1))
    return fg


def dilate_roi(mask: np.ndarray, iters: int) -> np.ndarray:
    """Fast exact binary dilation restricted to mask bounding box."""
    ys, xs = np.where(mask)
    if len(xs) == 0:
        return mask
    sh, sw = mask.shape
    pad = iters + 2
    y0, y1 = max(0, int(ys.min()) - pad), min(sh, int(ys.max()) + pad + 1)
    x0, x1 = max(0, int(xs.min()) - pad), min(sw, int(xs.max()) + pad + 1)
    out = np.zeros_like(mask)
    out[y0:y1, x0:x1] = ndimage.binary_dilation(mask[y0:y1, x0:x1], iterations=iters)
    return out


def astrolabe_hero_mask(img_ast: np.ndarray, ref_fg_m: np.ndarray, ref_hero_m: np.ndarray, local_wo: bool) -> np.ndarray:
    r = img_ast[:, :, 0].astype(np.int32)
    g = img_ast[:, :, 1].astype(np.int32)
    b = img_ast[:, :, 2].astype(np.int32)
    gold = (r > 110) & (g > 82) & ((r - b) > 28)
    luma = (77 * r + 150 * g + 29 * b) >> 8
    if ref_hero_m.any():
        env = dilate_roi(ref_hero_m, 12)
        if not local_wo:
            ink = luma > 88
        else:
            ink = luma < 140
        return (gold & env) | (ink & env & (~ref_fg_m))
    return gold


def compute_centroid(mask: np.ndarray):
    ys, xs = np.where(mask)
    if len(xs) < 6:
        return None
    return (float(xs.mean()), float(ys.mean()))


def get_act_idx(t_sec: float) -> int:
    a = 0
    for i, st in enumerate(ACT_STARTS):
        if t_sec >= st:
            a = i
    return a


def evaluate_video(ref_mp4: str, cand_mp4: str, start_sec: float, end_sec: float, mode: str) -> dict:
    num_frames = int(round((end_sec - start_sec) * FPS))
    sw, sh = 640, 360
    p_ref = open_rgb_pipe(ref_mp4, start_sec, num_frames, sw, sh)
    p_cnd = open_rgb_pipe(cand_mp4, 0.0, num_frames, sw, sh)
    fbytes = sw * sh * 3

    hero_ious, hero_env_ious, centroid_errs_px, stage_ious, psnrs, stage_psnrs = [], [], [], [], [], []
    per_act = {i + 1: {"env_ious": [], "cerrs": [], "stage_ious": [], "stage_psnrs": []} for i in range(15)}
    worst_frames = []

    for fi in range(num_frames):
        rb = p_ref.stdout.read(fbytes)
        cb = p_cnd.stdout.read(fbytes)
        if len(rb) < fbytes or len(cb) < fbytes:
            break
        im_r = np.frombuffer(rb, dtype=np.uint8).reshape((sh, sw, 3))
        im_c = np.frombuffer(cb, dtype=np.uint8).reshape((sh, sw, 3))
        t_cur = start_sec + fi / FPS
        act_id = get_act_idx(t_cur) + 1

        diff = im_r.astype(np.float32) - im_c.astype(np.float32)
        mse = float(np.mean(diff * diff))
        psnr = 50.0 if mse < 1e-4 else 10.0 * math.log10((255.0 * 255.0) / mse)
        psnrs.append(psnr)

        hm_r = hero_mask_orange(im_r)
        fg_r = stage_fg_mask(im_r, hm_r)

        # Stage PSNR excluding hero envelope (measures exact background/equation/3D sphere/grid fidelity!)
        excl_hero = dilate_roi(hm_r, 4) if hm_r.any() else np.zeros((sh, sw), dtype=bool)
        st_diff = diff[~excl_hero]
        st_mse = float(np.mean(st_diff * st_diff)) if len(st_diff) > 0 else mse
        st_psnr = 50.0 if st_mse < 1e-4 else 10.0 * math.log10((255.0 * 255.0) / st_mse)
        stage_psnrs.append(st_psnr)
        per_act[act_id]["stage_psnrs"].append(st_psnr)

        if mode == "original":
            hm_c = hero_mask_orange(im_c)
            fg_c = stage_fg_mask(im_c, hm_c)
        else:
            local_wo = False
            if hm_r.any():
                ring = dilate_roi(hm_r, 6) & (~hm_r)
                if ring.any():
                    rl = im_r[ring].mean()
                    local_wo = rl > 130.0
            hm_c = astrolabe_hero_mask(im_c, fg_r, hm_r, local_wo)
            fg_c = stage_fg_mask(im_c, hm_c)

        if int(hm_r.sum()) >= 8:
            inter = int((hm_r & hm_c).sum())
            union = int((hm_r | hm_c).sum())
            h_iou = float(inter) / float(max(union, 1))
            hero_ious.append(h_iou)

            hm_r_d = dilate_roi(hm_r, 2)
            hm_c_d = dilate_roi(hm_c, 2)
            e_iou = float((hm_r_d & hm_c_d).sum()) / float(max(int((hm_r_d | hm_c_d).sum()), 1))
            hero_env_ious.append(e_iou)
            per_act[act_id]["env_ious"].append(e_iou)

            c_r = compute_centroid(hm_r)
            c_c = compute_centroid(hm_c)
            cerr = math.hypot(c_r[0] - c_c[0], c_r[1] - c_c[1]) * 2.0 if (c_r and c_c) else 120.0
            centroid_errs_px.append(cerr)
            per_act[act_id]["cerrs"].append(cerr)

            if (mode == "original" and (h_iou < 0.72 or cerr > 10.0)) or (mode == "astrolabe" and (e_iou < 0.55 or cerr > 14.0)):
                worst_frames.append({"frame": fi, "t": round(t_cur, 3), "act": act_id, "hero_iou": round(h_iou, 3), "env_iou": round(e_iou, 3), "cerr_px": round(cerr, 2)})

        if int(fg_r.sum()) >= 12:
            wr_u = fg_r & (~excl_hero)
            wc_u = fg_c & (~excl_hero)
            u_w = int((wr_u | wc_u).sum())
            if u_w >= 8:
                w_iou = float((wr_u & wc_u).sum()) / float(u_w)
                stage_ious.append(w_iou)
                per_act[act_id]["stage_ious"].append(w_iou)

    p_ref.stdout.close(); p_ref.wait()
    p_cnd.stdout.close(); p_cnd.wait()

    act_summary = {}
    for aid, d in per_act.items():
        if d["stage_psnrs"]:
            act_summary[f"act_{aid:02d}"] = {
                "mean_stage_psnr_db": round(float(np.mean(d["stage_psnrs"])), 2),
                "mean_stage_fg_iou": round(float(np.mean(d["stage_ious"])), 4) if d["stage_ious"] else None,
                "mean_hero_env_iou": round(float(np.mean(d["env_ious"])), 4) if d["env_ious"] else None,
                "mean_centroid_px": round(float(np.mean(d["cerrs"])), 2) if d["cerrs"] else None,
            }

    worst_frames.sort(key=lambda x: x["env_iou"])
    return {
        "mode": mode,
        "frames_evaluated": len(psnrs),
        "hero_frames": len(hero_ious),
        "mean_hero_iou": round(float(np.mean(hero_ious)) if hero_ious else 0.0, 4),
        "mean_hero_envelope_iou": round(float(np.mean(hero_env_ious)) if hero_env_ious else 0.0, 4),
        "mean_centroid_err_px": round(float(np.mean(centroid_errs_px)) if centroid_errs_px else 0.0, 2),
        "p95_centroid_err_px": round(float(np.percentile(centroid_errs_px, 95)) if centroid_errs_px else 0.0, 2),
        "mean_white_iou": round(float(np.mean(stage_ious)) if stage_ious else 0.0, 4),
        "mean_stage_psnr_db": round(float(np.mean(stage_psnrs)) if stage_psnrs else 0.0, 2),
        "mean_psnr_db": round(float(np.mean(psnrs)) if psnrs else 0.0, 2),
        "flagged_count": len(worst_frames),
        "worst_10_frames": worst_frames[:10],
        "per_act": act_summary,
    }


def build_contact_sheet_2panel(ref_mp4: str, ast_mp4: str, start_sec: float, out_png: str) -> None:
    tw, th = 640, 360
    sheet = Image.new("RGB", (tw * 2, th * len(FULL_QA_TIMES)), (20, 20, 26))
    font = ImageFont.truetype("/usr/share/fonts/noto/NotoSans-Bold.ttf", 18)
    os.makedirs("/tmp/avm_sheet_tmp", exist_ok=True)
    for row, qt in enumerate(FULL_QA_TIMES):
        rel_t = qt - start_sec
        for col_i, (mp4, t_seek, lbl, color) in enumerate([
            (ref_mp4, qt, f"REF {int(qt)//60:02d}:{int(qt)%60:02d}", (255, 100, 100)),
            (ast_mp4, rel_t, f"NOUS ASTROLABE {int(qt)//60:02d}:{int(qt)%60:02d}", (242, 210, 155)),
        ]):
            tmp_p = f"/tmp/avm_sheet_tmp/r{row}_c{col_i}.png"
            subprocess.run([
                "ffmpeg", "-v", "error", "-y", "-ss", f"{max(0.0, t_seek):.4f}",
                "-i", mp4, "-frames:v", "1", "-vf", f"scale={tw}:{th}", tmp_p
            ], check=True)
            im = Image.open(tmp_p)
            sheet.paste(im, (col_i * tw, row * th))
            dr = ImageDraw.Draw(sheet)
            dr.rectangle([col_i * tw, row * th, col_i * tw + 265, row * th + 28], fill=(8, 10, 16))
            dr.text((col_i * tw + 8, row * th + 4), lbl, fill=color, font=font)
    sheet.save(out_png)
    subprocess.run(["rm", "-rf", "/tmp/avm_sheet_tmp"], check=False)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--start-sec", type=float, default=0.0)
    ap.add_argument("--end-sec", type=float, default=842.0)
    ap.add_argument("--orig-mp4", default="")
    ap.add_argument("--ast-mp4", required=True)
    ap.add_argument("--out-scorecard", required=True)
    ap.add_argument("--out-sheet-png", default="")
    args = ap.parse_args()

    scorecard = {"range_sec": [args.start_sec, args.end_sec], "fps": FPS, "gates": {}}
    if args.orig_mp4 and os.path.exists(args.orig_mp4):
        print(f"[ParityJudge] Evaluating ORIGINAL 1:1 ({args.start_sec}..{args.end_sec}s)...", flush=True)
        sc_orig = evaluate_video(REF_MP4, args.orig_mp4, args.start_sec, args.end_sec, "original")
        scorecard["original_1to1"] = sc_orig
        scorecard["gates"]["orig_hero_iou_pass"] = sc_orig["mean_hero_iou"] >= 0.85
        scorecard["gates"]["orig_centroid_pass"] = sc_orig["mean_centroid_err_px"] <= 4.0
        scorecard["gates"]["orig_white_iou_pass"] = sc_orig["mean_white_iou"] >= 0.85
        scorecard["gates"]["orig_psnr_pass"] = sc_orig["mean_psnr_db"] >= 30.0

    print(f"[ParityJudge] Evaluating ASTROLABE THICK ({args.start_sec}..{args.end_sec}s)...", flush=True)
    sc_ast = evaluate_video(REF_MP4, args.ast_mp4, args.start_sec, args.end_sec, "astrolabe")
    scorecard["astrolabe_thick"] = sc_ast
    scorecard["gates"]["ast_centroid_pass"] = sc_ast["mean_centroid_err_px"] <= 4.5
    scorecard["gates"]["ast_env_iou_pass"] = sc_ast["mean_hero_envelope_iou"] >= 0.72
    scorecard["gates"]["ast_stage_iou_pass"] = sc_ast["mean_white_iou"] >= 0.84
    scorecard["gates"]["ast_stage_psnr_pass"] = sc_ast["mean_stage_psnr_db"] >= 28.0
    scorecard["all_pass"] = all(scorecard["gates"].values())

    with open(args.out_scorecard, "w") as f:
        json.dump(scorecard, f, indent=2)
    print(f"[ParityJudge] ASTROLABE summary: env_iou={sc_ast['mean_hero_envelope_iou']} cerr={sc_ast['mean_centroid_err_px']}px stage_iou={sc_ast['mean_white_iou']} stage_psnr={sc_ast['mean_stage_psnr_db']}dB all_pass={scorecard['all_pass']}", flush=True)

    if args.out_sheet_png:
        print(f"[ParityJudge] Building 22-timestamp full-film REF | ASTROLABE contact sheet -> {args.out_sheet_png}", flush=True)
        build_contact_sheet_2panel(REF_MP4, args.ast_mp4, args.start_sec, args.out_sheet_png)


if __name__ == "__main__":
    main()
