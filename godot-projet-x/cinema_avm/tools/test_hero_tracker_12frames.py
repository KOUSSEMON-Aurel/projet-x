#!/usr/bin/env python3
"""Refined 16-joint differentiable stick-figure tracker v2 — tested on 12 tough frames before Colab GPU batch run."""
import subprocess
import numpy as np
from scipy import ndimage
from PIL import Image, ImageDraw
import torch
import torch.nn.functional as F

REF = "/home/aurel/GAME/ref/Animation_vs_Math.mp4"
OUT_IMG = "/tmp/test_tracker_v2_12frames.png"
TEST_SECS = [5.0, 12.0, 37.0, 100.0, 112.0, 250.0, 325.0, 375.0, 487.0, 675.0, 700.0, 787.0]


def grab_frame(sec: float) -> np.ndarray:
    cmd = [
        "ffmpeg", "-v", "error", "-ss", f"{sec:.3f}", "-i", REF,
        "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
    ]
    raw = subprocess.check_output(cmd)
    return np.frombuffer(raw, dtype=np.uint8).reshape((720, 1280, 3))


def detect_orange_and_head(img_rgb: np.ndarray):
    rgb = img_rgb.astype(np.float32) / 255.0
    r, g, b = rgb[:, :, 0], rgb[:, :, 1], rgb[:, :, 2]
    chroma = r - b
    hue_ratio = (g - b) / np.maximum(chroma, 1e-4)

    mask = (r > 0.34) & (chroma > 0.22) & (r > g + 0.05) & (g >= b - 0.03) & (hue_ratio < 0.72)
    if mask.sum() < 15:
        return None

    lbl, ncomp = ndimage.label(mask)
    if ncomp == 0:
        return None
    sizes = ndimage.sum(mask, lbl, range(1, ncomp + 1))
    main_idx = int(np.argmax(sizes)) + 1
    main_mask = (lbl == main_idx)
    ys, xs = np.where(main_mask)
    cy_m, cx_m = ys.mean(), xs.mean()
    span_m = max(ys.max() - ys.min(), xs.max() - xs.min(), 20.0)

    keep = np.zeros_like(mask)
    for ci in range(1, ncomp + 1):
        if sizes[ci - 1] < 6:
            continue
        cm = (lbl == ci)
        cyi, cxi = np.where(cm)
        if np.hypot(cyi.mean() - cy_m, cxi.mean() - cx_m) < span_m * 1.15:
            keep |= cm
    mask = keep

    ys, xs = np.where(mask)
    y0, y1 = max(0, int(ys.min()) - 25), min(720, int(ys.max()) + 25)
    x0, x1 = max(0, int(xs.min()) - 25), min(1280, int(xs.max()) + 25)
    patch_bg = (~mask[y0:y1, x0:x1])
    bg_luma = float(rgb[y0:y1, x0:x1].mean(axis=2)[patch_bg].mean()) if patch_bg.sum() > 20 else float(rgb.mean())
    ink_invert = float(np.clip((bg_luma - 0.35) / 0.40, 0.0, 1.0))

    filled = ndimage.binary_fill_holes(mask)
    holes = filled & (~mask)
    hlbl, nh = ndimage.label(holes)
    best_head = None
    best_score = -1e9
    bbox_h = max(float(ys.max() - ys.min()), float(xs.max() - xs.min()), 12.0)

    dt_mask = ndimage.distance_transform_edt(mask)
    stroke_r = float(np.percentile(dt_mask[mask], 80)) if mask.sum() > 20 else 2.5

    best_hole_mask = None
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
            r_inner = np.sqrt(area / np.pi)
            r_outer = r_inner + stroke_r * 1.35
            rel_r = r_outer / max(bbox_h, 1.0)
            size_ok = 1.0 if (0.06 <= rel_r <= 0.45) else 0.25
            score = (circ * 2.2 + aspect * 1.8) * size_ok * np.log1p(area)
            if score > best_score and circ > 0.45 and aspect > 0.55:
                best_score = score
                best_head = (float(hxs.mean()), float(hys.mean()), float(r_outer), float(stroke_r))
                best_hole_mask = hm

    if best_head is None:
        dt_fill = ndimage.distance_transform_edt(filled)
        py, px = np.unravel_index(np.argmax(dt_fill), dt_fill.shape)
        best_head = (float(px), float(py), max(3.0, float(dt_fill[py, px])), max(1.5, stroke_r))

    # Build exact head-ring exclusion mask so zero head-ring pixels leak into body!
    hx, hy, hr, sr = best_head
    if best_hole_mask is not None:
        # Dilate hole by 2.4 * stroke_r within cropped bbox for speed
        pad = int(np.ceil(sr * 3.0)) + 4
        hys, hxs = np.where(best_hole_mask)
        hy0, hy1 = max(0, int(hys.min()) - pad), min(720, int(hys.max()) + pad + 1)
        hx0, hx1 = max(0, int(hxs.min()) - pad), min(1280, int(hxs.max()) + pad + 1)
        sub_hole = best_hole_mask[hy0:hy1, hx0:hx1]
        dil_iters = max(2, int(np.ceil(sr * 2.45)))
        sub_excl = ndimage.binary_dilation(sub_hole, iterations=dil_iters)
        head_excl = np.zeros_like(mask)
        head_excl[hy0:hy1, hx0:hx1] = sub_excl
    else:
        yy, xx = np.ogrid[:720, :1280]
        head_excl = ((xx - hx) ** 2 + (yy - hy) ** 2) <= (hr * 1.28) ** 2

    return mask, head_excl, best_head, ink_invert


def fit_skeleton_batched(mask: np.ndarray, head_excl: np.ndarray, head_info, grid_n: int = 64, steps: int = 140):
    """Vectorized 4-seed simultaneous optimization (same exact kernel we'll run on Colab GPU!)."""
    hx, hy, hr, stroke_r = head_info
    body_full = mask & (~head_excl)
    if body_full.sum() < 5:
        body_full = mask
    ys, xs = np.where(mask)
    cx = 0.5 * (xs.min() + xs.max())
    cy = 0.5 * (ys.min() + ys.max())
    half_box = max(xs.max() - xs.min(), ys.max() - ys.min(), hr * 6.0) * 0.62

    gx = np.linspace(cx - half_box, cx + half_box, grid_n, dtype=np.float32)
    gy = np.linspace(cy - half_box, cy + half_box, grid_n, dtype=np.float32)
    GXX, GYY = np.meshgrid(gx, gy)

    sx = np.clip(np.round(GXX).astype(np.int32), 0, 1279)
    sy = np.clip(np.round(GYY).astype(np.int32), 0, 719)
    body_grid = body_full[sy, sx].astype(np.float32)
    dist_head = np.hypot(GXX - hx, GYY - hy)

    nx = torch.tensor((GXX - hx) / hr, dtype=torch.float32)
    ny = torch.tensor((GYY - hy) / hr, dtype=torch.float32)
    target = torch.tensor(body_grid, dtype=torch.float32)

    if body_grid.sum() > 2:
        dt_outside = ndimage.distance_transform_edt(body_grid < 0.5).astype(np.float32) * (2.0 * half_box / grid_n / hr)
        # Find exact neck attachment angle from orange pixels just outside head rim (1.06..2.0 * hr)
        annulus = (body_grid > 0.5) & (dist_head < hr * 2.15)
        if annulus.sum() >= 3:
            by_mean = float(ny.numpy()[annulus].mean())
            bx_mean = float(nx.numpy()[annulus].mean())
        else:
            by_mean = float((ny.numpy() * body_grid).sum() / body_grid.sum())
            bx_mean = float((nx.numpy() * body_grid).sum() / body_grid.sum())
        init_ang = float(np.arctan2(by_mean, bx_mean))
    else:
        dt_outside = np.zeros_like(body_grid)
        init_ang = np.pi * 0.5

    dt_t = torch.tensor(dt_outside, dtype=torch.float32)
    grid_pts = torch.stack([nx, ny], dim=-1)  # (G, G, 2)
    pos_mask = target > 0.5
    pos_pts = grid_pts[pos_mask]  # (K, 2)

    # 4 diverse seeds optimized simultaneously as batch B=4!
    B = 4
    seed_cfg = torch.tensor([
        # [a_neck, a_torso, uaf, laf, uab, lab, thf, shf, thb, shb]
        [0.0, 0.0, -1.15, -0.75, +1.15, +0.75, -0.55, -0.20, +0.55, +0.20],  # wide arms & stride
        [0.0, 0.0, +1.15, +0.75, -1.15, -0.75, +0.55, +0.20, -0.55, -0.20],  # mirrored stride
        [0.0, 0.0, -2.10, -1.60, +0.85, +0.55, -0.85, +0.35, +0.45, +0.80],  # raised/reaching arm + bent knee
        [0.0, 0.0, +2.10, +1.60, -0.85, -0.55, +0.85, -0.35, -0.45, -0.80],  # mirrored raised/bent
    ], dtype=torch.float32)

    angles = (init_ang + seed_cfg).clone().detach().requires_grad_(True)  # (B, 10)
    lengths = torch.tensor([[2.10, 1.32, 1.32, 1.32, 1.32, 1.52, 1.52, 1.52, 1.52]] * B, dtype=torch.float32, requires_grad=True)  # (B, 9)

    opt = torch.optim.Adam([angles, lengths], lr=0.16)
    sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=steps, eta_min=0.015)

    sr_norm = max(0.24, (stroke_r / hr) * 1.15)
    sharp = max(0.14, (2.0 * half_box / grid_n / hr) * 0.85)
    u_samp = torch.linspace(0.12, 1.0, 5).view(1, 1, 5, 1)

    def build_batch():
        def unit(a):
            return torch.stack([torch.cos(a), torch.sin(a)], dim=-1)  # (B, 2)

        neck = unit(angles[:, 0]) * 1.04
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

        p0s = torch.stack([neck, sh, el_f, sh, el_b, hip, kn_f, hip, kn_b], dim=1)  # (B, 9, 2)
        p1s = torch.stack([hip, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b], dim=1)  # (B, 9, 2)
        joints = torch.stack([neck, hip, sh, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b], dim=1)  # (B, 11, 2)
        return p0s, p1s, joints

    dt_batched = dt_t.view(1, 1, grid_n, grid_n).expand(B, 1, grid_n, grid_n)

    for _ in range(steps):
        opt.zero_grad()
        p0s, p1s, joints = build_batch()
        ab = p1s - p0s  # (B, 9, 2)
        ab2 = (ab * ab).sum(dim=-1).clamp(min=1e-5)  # (B, 9)

        # 1. Recall Chamfer on ALL positive orange body pixels (fast: only K pixels!)
        if len(pos_pts) > 0:
            # pos_pts: (K, 2) -> (1, K, 1, 2)
            diff_k = pos_pts.view(1, -1, 1, 2) - p0s.unsqueeze(1)  # (B, K, 9, 2)
            tk = ((diff_k * ab.unsqueeze(1)).sum(dim=-1) / ab2.unsqueeze(1)).clamp(0.0, 1.0)
            cl_k = p0s.unsqueeze(1) + tk.unsqueeze(-1) * ab.unsqueeze(1)
            d_k = torch.sqrt(((pos_pts.view(1, -1, 1, 2) - cl_k) ** 2).sum(dim=-1).min(dim=-1).values + 1e-5)  # (B, K)
            chamfer_cov = (d_k ** 2).mean(dim=1) + 0.35 * d_k.mean(dim=1)  # (B,)
        else:
            chamfer_cov = torch.zeros(B)

        # 2. Precision Chamfer: sample 5 pts along every bone -> stay inside orange mask!
        bone_pts = p0s.unsqueeze(2) + u_samp * ab.unsqueeze(2)  # (B, 9, 5, 2)
        norm_gx = (bone_pts[:, :, :, 0] * hr + hx - (cx - half_box)) / (2.0 * half_box) * 2.0 - 1.0
        norm_gy = (bone_pts[:, :, :, 1] * hr + hy - (cy - half_box)) / (2.0 * half_box) * 2.0 - 1.0
        g_in = torch.stack([norm_gx, norm_gy], dim=-1)  # (B, 9, 5, 2)
        dt_samp = F.grid_sample(dt_batched, g_in, align_corners=True, padding_mode="border")  # (B, 1, 9, 5)
        chamfer_prec = (dt_samp ** 2).mean(dim=(1, 2, 3)) + 0.25 * dt_samp.abs().mean(dim=(1, 2, 3))  # (B,)

        # 3. Anti-collapse repulsion (only pulls apart duplicate limbs while uncovered orange remains!)
        tp_f, tp_b = joints[:, 4], joints[:, 6]
        ft_f, ft_b = joints[:, 8], joints[:, 10]
        el_f, el_b = joints[:, 3], joints[:, 5]
        kn_f, kn_b = joints[:, 7], joints[:, 9]
        arm_sep = torch.exp(-((tp_f - tp_b) ** 2).sum(dim=-1) / 0.85) + 0.5 * torch.exp(-((el_f - el_b) ** 2).sum(dim=-1) / 0.45)
        leg_sep = torch.exp(-((ft_f - ft_b) ** 2).sum(dim=-1) / 0.85) + 0.5 * torch.exp(-((kn_f - kn_b) ** 2).sum(dim=-1) / 0.45)
        repul = (arm_sep + leg_sep) * (0.14 + 0.45 * chamfer_cov.detach().clamp(max=1.0))

        # 4. Anatomical prior (use 1 - cos so neck NEVER flips 180 deg to top of head!)
        neck_align = (1.0 - torch.cos(angles[:, 0] - init_ang)) * 1.60 + (1.0 - torch.cos(angles[:, 0] - angles[:, 1])) * 0.45
        # Penalize torso/hip passing back inside head disk
        hip_r = torch.sqrt((joints[:, 1] ** 2).sum(dim=-1) + 1e-5)
        hip_out = F.relu(1.65 - hip_r) ** 2 * 2.5
        prior = (
            neck_align + hip_out
            + 0.08 * (lengths[:, 0] - 2.10) ** 2
            + 0.06 * ((lengths[:, 1:5] - 1.32) ** 2).mean(dim=1)
            + 0.06 * ((lengths[:, 5:9] - 1.52) ** 2).mean(dim=1)
        )

        per_seed = chamfer_cov * 2.8 + chamfer_prec * 1.45 + repul + prior
        per_seed.sum().backward()
        opt.step()
        sched.step()

    with torch.no_grad():
        p0s, p1s, joints = build_batch()
        # Final score: pure coverage + precision (no repulsion bias)
        ab = p1s - p0s
        ab2 = (ab * ab).sum(dim=-1).clamp(min=1e-5)
        if len(pos_pts) > 0:
            diff_k = pos_pts.view(1, -1, 1, 2) - p0s.unsqueeze(1)
            tk = ((diff_k * ab.unsqueeze(1)).sum(dim=-1) / ab2.unsqueeze(1)).clamp(0.0, 1.0)
            cl_k = p0s.unsqueeze(1) + tk.unsqueeze(-1) * ab.unsqueeze(1)
            d_k = torch.sqrt(((pos_pts.view(1, -1, 1, 2) - cl_k) ** 2).sum(dim=-1).min(dim=-1).values + 1e-5)
            cov = (d_k ** 2).mean(dim=1)
        else:
            cov = torch.zeros(B)
        bone_pts = p0s.unsqueeze(2) + u_samp * ab.unsqueeze(2)
        norm_gx = (bone_pts[:, :, :, 0] * hr + hx - (cx - half_box)) / (2.0 * half_box) * 2.0 - 1.0
        norm_gy = (bone_pts[:, :, :, 1] * hr + hy - (cy - half_box)) / (2.0 * half_box) * 2.0 - 1.0
        dt_samp = F.grid_sample(dt_batched, torch.stack([norm_gx, norm_gy], dim=-1), align_corners=True, padding_mode="border")
        prec = (dt_samp ** 2).mean(dim=(1, 2, 3))
        scores = cov * 2.5 + prec * 1.5
        best_i = int(torch.argmin(scores).item())
        best_j = joints[best_i].numpy() * hr + np.array([hx, hy])
        return float(scores[best_i].item()), best_j


def main():
    cols, rows = 4, 3
    cw, ch = 480, 270
    canvas = Image.new("RGB", (cw * cols, ch * rows), (12, 12, 16))
    draw = ImageDraw.Draw(canvas)

    for idx, sec in enumerate(TEST_SECS):
        img = grab_frame(sec)
        det = detect_orange_and_head(img)
        r, c = divmod(idx, cols)
        ox, oy = c * cw, r * ch
        canvas.paste(Image.fromarray(img).resize((cw, ch), Image.Resampling.BILINEAR), (ox, oy))
        sx, sy = cw / 1280.0, ch / 720.0

        if det is not None:
            mask, head_excl, head_info, ink_inv = det
            loss, j = fit_skeleton_batched(mask, head_excl, head_info)
            hx, hy, hr, _ = head_info
            neck, hip, sh, el_f, tp_f, el_b, tp_b, kn_f, ft_f, kn_b, ft_b = j

            def P(pt):
                return (ox + float(pt[0]) * sx, oy + float(pt[1]) * sy)

            hx_s, hy_s, hr_s = ox + hx * sx, oy + hy * sy, hr * sx
            draw.ellipse([hx_s - hr_s, hy_s - hr_s, hx_s + hr_s, hy_s + hr_s], outline=(255, 220, 80), width=2)
            for a, b in [(sh, el_b), (el_b, tp_b), (hip, kn_b), (kn_b, ft_b)]:
                draw.line([P(a), P(b)], fill=(255, 60, 220), width=2)
            for a, b in [(neck, hip), (sh, el_f), (el_f, tp_f), (hip, kn_f), (kn_f, ft_f)]:
                draw.line([P(a), P(b)], fill=(0, 255, 255), width=2)
            for pt in [tp_f, tp_b, ft_f, ft_b]:
                px, py = P(pt)
                draw.ellipse([px - 3, py - 3, px + 3, py + 3], fill=(255, 230, 90))
            lbl = f"t={sec:.0f}s hr={hr:.1f} err={loss:.3f} inv={ink_inv:.1f}"
        else:
            lbl = f"t={sec:.0f}s NO HERO"
        draw.rectangle([ox + 4, oy + 4, ox + 290, oy + 22], fill=(0, 0, 0))
        draw.text((ox + 8, oy + 6), lbl, fill=(255, 255, 160))
        print(lbl, flush=True)

    canvas.save(OUT_IMG)
    print("Saved:", OUT_IMG)


if __name__ == "__main__":
    main()
