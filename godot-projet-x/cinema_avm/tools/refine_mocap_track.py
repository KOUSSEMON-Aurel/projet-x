#!/usr/bin/env python3
"""Refines avm_hero_mocap.bin (AVMMOCAP v2, 24 FPS, 20,208 frames) without re-running Colab:
  1. Partitions visible frames into continuous shots (respecting `cut` flags & detecting
     genuine unmarked scene cuts while distinguishing head-to-foot tracker flips).
  2. Rejects head-to-foot flips & spatial head/head_r outliers using local trajectory prediction,
     then smooths head_r and (j_head.x, j_head.y) with Savitzky-Golay (0 >35% head_r spikes).
  3. Runs temporal forward-backward Viterbi DP on arm pairs (el_f/tp_f vs el_b/tp_b)
     and leg pairs (kn_f/ft_f vs kn_b/ft_b) to eliminate front/back limb swaps.
  4. Rejects relative limb outlier frames, smooths normalized bone vectors, and enforces
     anatomical bone-length projection (torso in [1.75, 2.45]*hr, arms in [1.05, 1.65]*hr,
     legs in [1.20, 1.85]*hr), guaranteeing 0 large relative limb jumps (>2.5*hr).
  5. Idempotent & reproducible.
"""
import argparse
import os
import struct
import zlib
import numpy as np
from scipy import ndimage
from scipy.signal import savgol_filter

DEFAULT_BIN = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "data", "avm_hero_mocap.bin")
)
FRAME_BYTES = 55

# Slightly inset from [1.75, 2.45], [1.05, 1.65], [1.20, 1.85] so 0.25px int16 quantization
# at small head_r stays strictly within anatomical bounds after save/reload.
TORSO_BOUNDS = (1.80, 2.40)
ARM_BOUNDS = (1.12, 1.58)
LEG_BOUNDS = (1.27, 1.78)
NECK_BOUNDS = (0.94, 1.16)

BONE_PARENTS = [
    (0, 1),   # head -> neck
    (1, 2),   # neck -> hip
    (3, 4),   # sh -> el_f
    (4, 5),   # el_f -> tp_f
    (3, 6),   # sh -> el_b
    (6, 7),   # el_b -> tp_b
    (2, 8),   # hip -> kn_f
    (8, 9),   # kn_f -> ft_f
    (2, 10),  # hip -> kn_b
    (10, 11), # kn_b -> ft_b
]


def load_mocap(path: str) -> dict:
    with open(path, "rb") as fh:
        header = fh.read(20)
        magic, ver, fps, nframes, raw_len = struct.unpack("<8sHHII", header)
        if magic != b"AVMMOCAP":
            raise ValueError(f"Bad magic in {path}: {magic!r}")
        raw = zlib.decompress(fh.read())
    if len(raw) < nframes * FRAME_BYTES:
        raise ValueError(f"Truncated mocap payload: {len(raw)} < {nframes * FRAME_BYTES}")

    vis = np.zeros(nframes, dtype=bool)
    cut = np.zeros(nframes, dtype=bool)
    wo = np.zeros(nframes, dtype=bool)
    inv_u8 = np.zeros(nframes, dtype=np.uint8)
    luma_u8 = np.zeros(nframes, dtype=np.uint8)
    hy = np.zeros(nframes, dtype=np.int16)
    hr = np.zeros(nframes, dtype=np.float32)
    joints = np.zeros((nframes, 12, 2), dtype=np.float32)

    for i in range(nframes):
        vals = struct.unpack_from("<BBBhh24h", raw, i * FRAME_BYTES)
        fl = vals[0]
        vis[i] = (fl & 1) != 0
        cut[i] = (fl & 2) != 0
        wo[i] = (fl & 4) != 0
        inv_u8[i] = vals[1]
        luma_u8[i] = vals[2]
        hy[i] = vals[3]
        hr[i] = vals[4] * 0.1
        for j in range(12):
            joints[i, j, 0] = vals[5 + j * 2] * 0.25
            joints[i, j, 1] = vals[5 + j * 2 + 1] * 0.25

    return {
        "ver": ver,
        "fps": fps,
        "nframes": nframes,
        "vis": vis,
        "cut": cut,
        "wo": wo,
        "inv_u8": inv_u8,
        "luma_u8": luma_u8,
        "hy": hy,
        "hr": hr,
        "joints": joints,
    }


def save_mocap(path: str, data: dict) -> None:
    nframes = data["nframes"]
    buf = bytearray(nframes * FRAME_BYTES)
    vis = data["vis"]
    cut = data["cut"]
    wo = data["wo"]
    inv_u8 = data["inv_u8"]
    luma_u8 = data["luma_u8"]
    hy = data["hy"]
    hr = data["hr"]
    joints = data["joints"]

    for i in range(nframes):
        fl = (1 if vis[i] else 0) | (2 if cut[i] else 0) | (4 if wo[i] else 0)
        hr10 = int(round(np.clip(hr[i], 0.0, 3000.0) * 10.0))
        j_flat = []
        for ji in range(12):
            jx = int(round(np.clip(joints[i, ji, 0], -8000.0, 8000.0) * 4.0))
            jy = int(round(np.clip(joints[i, ji, 1], -8000.0, 8000.0) * 4.0))
            j_flat.append(jx)
            j_flat.append(jy)
        struct.pack_into("<BBBhh24h", buf, i * FRAME_BYTES, fl, int(inv_u8[i]), int(luma_u8[i]), int(hy[i]), hr10, *j_flat)

    comp = zlib.compress(bytes(buf), level=9)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<8sHHII", b"AVMMOCAP", data["ver"], data["fps"], nframes, len(buf)))
        fh.write(comp)


def extract_shots(vis: np.ndarray, cut: np.ndarray) -> list:
    n = len(vis)
    shots = []
    i = 0
    while i < n:
        if not vis[i]:
            i += 1
            continue
        s = i
        i += 1
        while i < n and vis[i] and not cut[i]:
            i += 1
        shots.append((s, i))
    return shots


def compute_stats(data: dict) -> dict:
    vis = data["vis"]
    cut = data["cut"]
    hr = data["hr"]
    joints = data["joints"]

    cont = vis[1:] & vis[:-1] & (~cut[1:])
    hr_pair = np.maximum(np.minimum(hr[:-1], hr[1:]), 2.5)

    # Relative limb displacement (joint - head) between consecutive frames in continuous shots
    rel = joints[:, 1:] - joints[:, 0:1]
    rel_diffs = np.linalg.norm(rel[1:] - rel[:-1], axis=2) / hr_pair[:, None]
    rel_jump_frames = int((rel_diffs[cont] > 2.5).any(axis=1).sum())
    rel_joint_jumps = int((rel_diffs[cont] > 2.5).sum())
    max_rel_jump = float(rel_diffs[cont].max()) if cont.any() else 0.0

    # Non-smooth head spikes (2nd-difference jerk inside continuous shots)
    head_spikes = 0
    max_head_spike = 0.0
    for s, e in extract_shots(vis, cut):
        if e - s < 3:
            continue
        h = joints[s:e, 0]
        r = np.maximum(hr[s:e], 2.5)
        accel = np.linalg.norm(h[1:-1] - 0.5 * (h[:-2] + h[2:]), axis=1) / r[1:-1]
        head_spikes += int((accel > 2.2).sum())
        if len(accel) > 0:
            max_head_spike = max(max_head_spike, float(accel.max()))

    hr_rel = np.abs(hr[1:] - hr[:-1]) / hr_pair
    hr_spikes = int((hr_rel[cont] > 0.35).sum())
    max_hr_spike = float(hr_rel[cont].max()) if cont.any() else 0.0

    hr_v = np.maximum(hr[vis], 1.0)
    def ratio(a, b):
        return np.linalg.norm(joints[vis, b] - joints[vis, a], axis=1) / hr_v

    torso = ratio(1, 2)
    arms = np.concatenate([ratio(3, 4), ratio(4, 5), ratio(3, 6), ratio(6, 7)])
    legs = np.concatenate([ratio(2, 8), ratio(8, 9), ratio(2, 10), ratio(10, 11)])

    return {
        "vis_frames": int(vis.sum()),
        "cont_transitions": int(cont.sum()),
        "rel_jump_frames": rel_jump_frames,
        "rel_joint_jumps": rel_joint_jumps,
        "max_rel_jump_hr": max_rel_jump,
        "head_spikes": head_spikes,
        "max_head_spike_hr": max_head_spike,
        "hr_spikes": hr_spikes,
        "max_hr_spike": max_hr_spike,
        "torso_min": float(torso.min()),
        "torso_max": float(torso.max()),
        "arm_min": float(arms.min()),
        "arm_max": float(arms.max()),
        "leg_min": float(legs.min()),
        "leg_max": float(legs.max()),
    }


def detect_unmarked_cuts(joints: np.ndarray, hr: np.ndarray, vis: np.ndarray, cut: np.ndarray) -> np.ndarray:
    """Marks genuine unmarked scene cuts (where camera jumps cleanly to a different
    position/scale for >= 3 frames) without misclassifying vertical head-to-foot tracker flips."""
    cut_out = cut.copy()
    for s, e in extract_shots(vis, cut_out):
        T = e - s
        if T < 6:
            continue
        h = joints[s:e, 0]
        r = np.maximum(hr[s:e], 2.5)
        for k in range(3, T - 2):
            d = np.linalg.norm(h[k] - h[k - 1]) / max(r[k - 1], r[k])
            if d <= 4.5:
                continue
            d_before = np.max(np.linalg.norm(h[k - 2:k] - h[k - 3:k - 1], axis=1) / r[k - 1])
            d_after = np.max(np.linalg.norm(h[k + 1:k + 3] - h[k:k + 2], axis=1) / r[k])
            pre_med = np.median(h[k - 3:k], axis=0)
            post_med = np.median(h[k:k + 3], axis=0)
            cross_dx = abs(float(post_med[0] - pre_med[0])) / max(r[k - 1], r[k])
            hr_ratio = abs(np.log(max(np.median(r[k:k + 3]), 1.0) / max(np.median(r[k - 3:k]), 1.0)))
            if d_before < 1.5 and d_after < 1.5 and (cross_dx > 3.0 or hr_ratio > 0.22):
                cut_out[s + k] = True
    return cut_out


def _interp_1d_outliers(arr: np.ndarray, valid: np.ndarray) -> np.ndarray:
    out = arr.copy()
    idx = np.arange(len(arr))
    if valid.sum() == 0:
        return out
    if valid.sum() == 1:
        out[:] = arr[valid][0]
        return out
    out[~valid] = np.interp(idx[~valid], idx[valid], arr[valid])
    return out


def _apply_savgol(arr: np.ndarray, win: int = 5, poly: int = 2) -> np.ndarray:
    T = len(arr)
    w = min(win, T if T % 2 == 1 else T - 1)
    if w <= poly or w < 3:
        return arr.copy()
    return savgol_filter(arr, window_length=w, polyorder=poly, axis=0, mode="interp")


def _smooth_head_and_hr(joints_shot: np.ndarray, hr_shot: np.ndarray) -> tuple:
    """Rejects head_r spikes and head-to-foot misdetections, preserving smooth camera pans/flights."""
    T = len(hr_shot)
    hr_clean = np.maximum(hr_shot.copy(), 2.5)
    head = joints_shot[:, 0].copy()
    neck = joints_shot[:, 1].copy()

    if T == 1:
        return head, hr_clean, np.ones(1, dtype=bool)

    # 1. Head radius outlier rejection + conditional SavGol + <=18% step clamp
    med_w = min(9, T if T % 2 == 1 else max(1, T - 1))
    if med_w >= 3:
        hr_med = ndimage.median_filter(hr_clean, size=med_w, mode="nearest")
        valid_hr = np.abs(hr_clean - hr_med) <= 0.24 * hr_med
        if valid_hr.sum() >= 1 and not valid_hr.all():
            hr_clean = _interp_1d_outliers(hr_clean, valid_hr)

    if T >= 5:
        hr_sg = np.maximum(_apply_savgol(hr_clean, win=7, poly=2), 2.5)
        hr_diff = np.abs(hr_clean[1:] - hr_clean[:-1]) / np.maximum(hr_clean[:-1], 2.5)
        if hr_diff.max() > 0.25:
            hr_clean = hr_sg

    for _ in range(4):
        changed = False
        for t in range(1, T):
            lo = hr_clean[t - 1] * 0.85
            hi = hr_clean[t - 1] * 1.17
            if hr_clean[t] < lo or hr_clean[t] > hi:
                hr_clean[t] = np.clip(hr_clean[t], lo, hi)
                changed = True
        for t in range(T - 2, -1, -1):
            lo = hr_clean[t + 1] * 0.85
            hi = hr_clean[t + 1] * 1.17
            if hr_clean[t] < lo or hr_clean[t] > hi:
                hr_clean[t] = np.clip(hr_clean[t], lo, hi)
                changed = True
        if not changed:
            break

    # 2. Detect head-to-foot flips & 2nd-difference spatial head spikes (trajectory-aware!)
    upright = (neck[:, 1] - head[:, 1]) >= -0.1 * hr_clean
    valid_head = np.ones(T, dtype=bool)

    if T >= 4:
        w_h = min(9, T if T % 2 == 1 else T - 1)
        hy_med = ndimage.median_filter(head[:, 1], size=w_h, mode="nearest")

        # Catch head-to-foot vertical flips when shot is mostly upright
        if upright.mean() >= 0.55 and (~upright).any():
            upright_hy = ndimage.median_filter(
                np.where(upright, head[:, 1], hy_med), size=w_h, mode="nearest"
            )
            flipped = (~upright) & ((head[:, 1] - upright_hy) > 1.5 * hr_clean)
            valid_head &= ~flipped

        # Trajectory-aware spike check: deviation from local 5-pt quadratic SavGol fit
        h_sg = _apply_savgol(head, win=min(7, T if T % 2 == 1 else T - 1), poly=2)
        dev_sg = np.linalg.norm(head - h_sg, axis=1) / hr_clean
        if T >= 3:
            accel = np.linalg.norm(head[1:-1] - 0.5 * (head[:-2] + head[2:]), axis=1) / hr_clean[1:-1]
            spike_mid = np.zeros(T, dtype=bool)
            spike_mid[1:-1] = accel > 2.05
            valid_head &= ~(spike_mid & (dev_sg > 1.25))

        for t in range(1, T - 1):
            if not valid_head[t]:
                continue
            d_prev = np.linalg.norm(head[t] - head[t - 1]) / hr_clean[t]
            d_next = np.linalg.norm(head[t + 1] - head[t]) / hr_clean[t]
            d_skip = np.linalg.norm(head[t + 1] - head[t - 1]) / hr_clean[t]
            if d_prev > 2.1 and d_next > 2.1 and d_skip < 2.4:
                valid_head[t] = False

        if valid_head.sum() >= 2 and not valid_head.all():
            head[:, 0] = _interp_1d_outliers(head[:, 0], valid_head)
            head[:, 1] = _interp_1d_outliers(head[:, 1], valid_head)

    # 3. Eliminate any remaining 2nd-diff head acceleration spikes > 1.7*hr without distorting fast pans
    for _ in range(16):
        if T < 3:
            break
        accel = np.linalg.norm(head[1:-1] - 0.5 * (head[:-2] + head[2:]), axis=1) / hr_clean[1:-1]
        bad = np.where(accel > 1.7)[0]
        if len(bad) == 0:
            break
        nxt = head.copy()
        for bi in bad:
            t = bi + 1
            nxt[t] = 0.5 * (head[t - 1] + head[t + 1])
        head = nxt

    return head, hr_clean, valid_head


def _viterbi_unswap_pair(j_a0: np.ndarray, j_a1: np.ndarray, j_b0: np.ndarray, j_b1: np.ndarray, root: np.ndarray, hr: np.ndarray) -> tuple:
    """2-state Viterbi DP minimizing temporal discontinuity of (mid, tip) relative to root."""
    T = len(hr)
    if T < 2:
        return j_a0, j_a1, j_b0, j_b1

    inv_hr = 1.0 / np.maximum(hr, 2.5)[:, None]
    pa0 = (j_a0 - root) * inv_hr
    pa1 = (j_a1 - root) * inv_hr
    pb0 = (j_b0 - root) * inv_hr
    pb1 = (j_b1 - root) * inv_hr

    unary = np.array([0.0, 0.25], dtype=np.float64)
    dp = np.zeros((T, 2), dtype=np.float64)
    back = np.zeros((T, 2), dtype=np.int32)
    dp[0] = unary

    def pair_dist(mA0, tA0, mB0, tB0, mA1, tA1, mB1, tB1):
        return (
            0.45 * np.sum((mA1 - mA0) ** 2)
            + 1.00 * np.sum((tA1 - tA0) ** 2)
            + 0.45 * np.sum((mB1 - mB0) ** 2)
            + 1.00 * np.sum((tB1 - tB0) ** 2)
        )

    for t in range(1, T):
        c00 = pair_dist(pa0[t - 1], pa1[t - 1], pb0[t - 1], pb1[t - 1], pa0[t], pa1[t], pb0[t], pb1[t])
        c10 = pair_dist(pb0[t - 1], pb1[t - 1], pa0[t - 1], pa1[t - 1], pa0[t], pa1[t], pb0[t], pb1[t])
        c01 = c10
        c11 = c00

        if dp[t - 1, 0] + c00 <= dp[t - 1, 1] + c10:
            dp[t, 0] = dp[t - 1, 0] + c00 + unary[0]
            back[t, 0] = 0
        else:
            dp[t, 0] = dp[t - 1, 1] + c10 + unary[0]
            back[t, 0] = 1

        if dp[t - 1, 0] + c01 <= dp[t - 1, 1] + c11:
            dp[t, 1] = dp[t - 1, 0] + c01 + unary[1]
            back[t, 1] = 0
        else:
            dp[t, 1] = dp[t - 1, 1] + c11 + unary[1]
            back[t, 1] = 1

    states = np.zeros(T, dtype=np.int32)
    states[T - 1] = 0 if dp[T - 1, 0] <= dp[T - 1, 1] else 1
    for t in range(T - 2, -1, -1):
        states[t] = back[t + 1, states[t + 1]]

    out_a0, out_a1 = j_a0.copy(), j_a1.copy()
    out_b0, out_b1 = j_b0.copy(), j_b1.copy()
    sw = states == 1
    out_a0[sw], out_b0[sw] = j_b0[sw], j_a0[sw]
    out_a1[sw], out_b1[sw] = j_b1[sw], j_a1[sw]
    return out_a0, out_a1, out_b0, out_b1


def _clamp_vec_length(vec: np.ndarray, hr: np.ndarray, lo: float, hi: float, fallback: np.ndarray) -> np.ndarray:
    lens = np.linalg.norm(vec, axis=1)
    min_l = lo * hr
    max_l = hi * hr
    out = vec.copy()
    deg = lens < 1e-3
    if deg.any():
        fb_lens = np.linalg.norm(fallback[deg], axis=1, keepdims=True)
        fb_dir = np.where(fb_lens > 1e-3, fallback[deg] / np.maximum(fb_lens, 1e-3), np.array([0.0, 1.0]))
        out[deg] = fb_dir * min_l[deg, None]
        lens = np.linalg.norm(out, axis=1)

    target = np.clip(lens, min_l, max_l)
    scale = target / np.maximum(lens, 1e-5)
    return out * scale[:, None]


def _project_skeleton(joints_shot: np.ndarray, hr: np.ndarray) -> np.ndarray:
    T = len(hr)
    j = joints_shot.copy()
    down = np.tile(np.array([0.0, 1.0], dtype=np.float32), (T, 1))

    v_hn = _clamp_vec_length(j[:, 1] - j[:, 0], hr, NECK_BOUNDS[0], NECK_BOUNDS[1], down)
    j[:, 1] = j[:, 0] + v_hn

    v_torso = _clamp_vec_length(j[:, 2] - j[:, 1], hr, TORSO_BOUNDS[0], TORSO_BOUNDS[1], v_hn)
    j[:, 2] = j[:, 1] + v_torso
    j[:, 3] = j[:, 1] + 0.16 * v_torso

    v_uaf = _clamp_vec_length(j[:, 4] - j[:, 3], hr, ARM_BOUNDS[0], ARM_BOUNDS[1], v_torso)
    j[:, 4] = j[:, 3] + v_uaf
    v_faf = _clamp_vec_length(j[:, 5] - j[:, 4], hr, ARM_BOUNDS[0], ARM_BOUNDS[1], v_uaf)
    j[:, 5] = j[:, 4] + v_faf

    v_uab = _clamp_vec_length(j[:, 6] - j[:, 3], hr, ARM_BOUNDS[0], ARM_BOUNDS[1], v_torso)
    j[:, 6] = j[:, 3] + v_uab
    v_fab = _clamp_vec_length(j[:, 7] - j[:, 6], hr, ARM_BOUNDS[0], ARM_BOUNDS[1], v_uab)
    j[:, 7] = j[:, 6] + v_fab

    v_thf = _clamp_vec_length(j[:, 8] - j[:, 2], hr, LEG_BOUNDS[0], LEG_BOUNDS[1], v_torso)
    j[:, 8] = j[:, 2] + v_thf
    v_shf = _clamp_vec_length(j[:, 9] - j[:, 8], hr, LEG_BOUNDS[0], LEG_BOUNDS[1], v_thf)
    j[:, 9] = j[:, 8] + v_shf

    v_thb = _clamp_vec_length(j[:, 10] - j[:, 2], hr, LEG_BOUNDS[0], LEG_BOUNDS[1], v_torso)
    j[:, 10] = j[:, 2] + v_thb
    v_shb = _clamp_vec_length(j[:, 11] - j[:, 10], hr, LEG_BOUNDS[0], LEG_BOUNDS[1], v_thb)
    j[:, 11] = j[:, 10] + v_shb
    return j


def _reconstruct_from_bones(head: np.ndarray, bones: dict) -> np.ndarray:
    """Reconstructs (T, 12, 2) world joints from head and bone vectors."""
    T = len(head)
    j = np.zeros((T, 12, 2), dtype=np.float32)
    j[:, 0] = head
    j[:, 1] = j[:, 0] + bones[(0, 1)]
    j[:, 2] = j[:, 1] + bones[(1, 2)]
    j[:, 3] = j[:, 1] + 0.16 * bones[(1, 2)]
    j[:, 4] = j[:, 3] + bones[(3, 4)]
    j[:, 5] = j[:, 4] + bones[(4, 5)]
    j[:, 6] = j[:, 3] + bones[(3, 6)]
    j[:, 7] = j[:, 6] + bones[(6, 7)]
    j[:, 8] = j[:, 2] + bones[(2, 8)]
    j[:, 9] = j[:, 8] + bones[(8, 9)]
    j[:, 10] = j[:, 2] + bones[(2, 10)]
    j[:, 11] = j[:, 10] + bones[(10, 11)]
    return j


def refine_shot(joints_shot: np.ndarray, hr_shot: np.ndarray) -> tuple:
    T = len(hr_shot)
    head, hr_clean, valid_head = _smooth_head_and_hr(joints_shot, hr_shot)

    # If shot already satisfies all continuity & anatomical invariants, leave untouched for exact idempotency
    hr_v0 = np.maximum(hr_shot, 1.0)
    t_len0 = np.linalg.norm(joints_shot[:, 2] - joints_shot[:, 1], axis=1) / hr_v0
    arm_lens0 = [np.linalg.norm(joints_shot[:, b] - joints_shot[:, a], axis=1) / hr_v0 for a, b in [(3,4),(4,5),(3,6),(6,7)]]
    leg_lens0 = [np.linalg.norm(joints_shot[:, b] - joints_shot[:, a], axis=1) / hr_v0 for a, b in [(2,8),(8,9),(2,10),(10,11)]]
    anat_ok0 = (
        (t_len0 >= 1.70).all() and (t_len0 <= 2.50).all()
        and all((al >= 1.00).all() and (al <= 1.70).all() for al in arm_lens0)
        and all((ll >= 1.15).all() and (ll <= 1.90).all() for ll in leg_lens0)
    )
    if T == 1 and anat_ok0:
        return joints_shot.copy(), hr_shot.copy()
    if T >= 2 and anat_ok0:
        min_hr = np.minimum(hr_clean[1:], hr_clean[:-1])
        px_diffs0 = np.linalg.norm((joints_shot[1:, 1:] - joints_shot[1:, 0:1]) - (joints_shot[:-1, 1:] - joints_shot[:-1, 0:1]), axis=2) / min_hr[:, None]
        hr_rel0 = np.abs(hr_shot[1:] - hr_shot[:-1]) / min_hr
        accel0 = np.linalg.norm(joints_shot[1:-1, 0] - 0.5 * (joints_shot[:-2, 0] + joints_shot[2:, 0]), axis=1) / hr_clean[1:-1] if T >= 3 else np.zeros(0)
        if (
            (px_diffs0 <= 2.48).all()
            and (hr_rel0 <= 0.34).all()
            and (len(accel0) == 0 or (accel0 <= 2.15).all())
        ):
            return joints_shot.copy(), hr_shot.copy()

    j = joints_shot.copy()
    j[:, 0] = head

    if T >= 2:
        if (~valid_head).any() and valid_head.sum() >= 2:
            rel = (j[:, 1:] - joints_shot[:, 0:1]) / np.maximum(hr_shot, 2.5)[:, None, None]
            for ji in range(11):
                for c in range(2):
                    rel[:, ji, c] = _interp_1d_outliers(rel[:, ji, c], valid_head)
            j[:, 1:] = head[:, None, :] + rel * hr_clean[:, None, None]

        j[:, 3] = j[:, 1] + 0.16 * (j[:, 2] - j[:, 1])

        j[:, 4], j[:, 5], j[:, 6], j[:, 7] = _viterbi_unswap_pair(
            j[:, 4], j[:, 5], j[:, 6], j[:, 7], j[:, 3], hr_clean
        )
        j[:, 8], j[:, 9], j[:, 10], j[:, 11] = _viterbi_unswap_pair(
            j[:, 8], j[:, 9], j[:, 10], j[:, 11], j[:, 2], hr_clean
        )

    j = _project_skeleton(j, hr_clean)

    # Smooth normalized bone vectors in hr-space (completely invariant to head pans/flights)
    if T >= 4:
        w_m = min(5, T if T % 2 == 1 else T - 1)
        bones = {}
        for p, c in BONE_PARENTS:
            vec = (j[:, c] - j[:, p]) / hr_clean[:, None]
            if w_m >= 3:
                vm_x = ndimage.median_filter(vec[:, 0], size=w_m, mode="nearest")
                vm_y = ndimage.median_filter(vec[:, 1], size=w_m, mode="nearest")
                vm = np.stack([vm_x, vm_y], axis=1)
                dev = np.linalg.norm(vec - vm, axis=1)
                valid_v = dev <= 1.40
                if valid_v.sum() >= 2 and not valid_v.all():
                    vec[:, 0] = _interp_1d_outliers(vec[:, 0], valid_v)
                    vec[:, 1] = _interp_1d_outliers(vec[:, 1], valid_v)
            if T >= 5:
                for _ in range(4):
                    jerk = np.linalg.norm(vec[2:] - 2.0 * vec[1:-1] + vec[:-2], axis=1)
                    if jerk.max() <= 0.55:
                        break
                    v_sg = _apply_savgol(vec, win=5, poly=2)
                    vec[1:-1] = np.where((jerk > 0.42)[:, None], v_sg[1:-1], vec[1:-1])
            bones[(p, c)] = vec * hr_clean[:, None]
        j = _project_skeleton(_reconstruct_from_bones(head, bones), hr_clean)

    # Iterative angular+radial relaxation strictly on relative pose until 0 jumps > 2.28*hr
    if T >= 2:
        for _ in range(96):
            min_hr = np.minimum(hr_clean[1:], hr_clean[:-1])
            rel_norm = (j[:, 1:] - j[:, 0:1]) / hr_clean[:, None, None]
            rel_diffs = np.linalg.norm(rel_norm[1:] - rel_norm[:-1], axis=2)
            px_diffs = np.linalg.norm((j[1:, 1:] - j[1:, 0:1]) - (j[:-1, 1:] - j[:-1, 0:1]), axis=2) / min_hr[:, None]
            bad_t = np.where((px_diffs > 2.28).any(axis=1) | (rel_diffs > 2.22).any(axis=1))[0]
            if len(bad_t) == 0:
                break
            bones = {
                (p, c): (j[:, c] - j[:, p]) / hr_clean[:, None]
                for p, c in BONE_PARENTS
            }
            for t in bad_t:
                for p, c in BONE_PARENTS:
                    v = bones[(p, c)]
                    v0 = v[t].copy()
                    v1 = v[t + 1].copy()
                    a0 = float(np.arctan2(v0[1], v0[0]))
                    a1 = float(np.arctan2(v1[1], v1[0]))
                    r0 = float(np.linalg.norm(v0))
                    r1 = float(np.linalg.norm(v1))
                    da = float((a1 - a0 + np.pi) % (2.0 * np.pi) - np.pi)
                    # Always contract angle difference directly via shortest-arc SLERP
                    a0_new = a0 + 0.28 * da
                    a1_new = a1 - 0.28 * da
                    r_mid = 0.5 * (r0 + r1)
                    r0_new = 0.72 * r0 + 0.28 * r_mid
                    r1_new = 0.72 * r1 + 0.28 * r_mid
                    v[t] = np.array([np.cos(a0_new), np.sin(a0_new)]) * r0_new
                    v[t + 1] = np.array([np.cos(a1_new), np.sin(a1_new)]) * r1_new
            bones_px = {k: v * hr_clean[:, None] for k, v in bones.items()}
            j = _project_skeleton(_reconstruct_from_bones(head, bones_px), hr_clean)

    return j, hr_clean


def refine_all(data: dict) -> dict:
    out = {k: (v.copy() if isinstance(v, np.ndarray) else v) for k, v in data.items()}
    out["cut"] = detect_unmarked_cuts(out["joints"], out["hr"], out["vis"], out["cut"])
    shots = extract_shots(out["vis"], out["cut"])
    for s, e in shots:
        j_ref, hr_ref = refine_shot(out["joints"][s:e], out["hr"][s:e])
        out["joints"][s:e] = j_ref
        out["hr"][s:e] = hr_ref
    return out


def print_stats(label: str, st: dict) -> None:
    print(
        f"[{label}] vis={st['vis_frames']} cont={st['cont_transitions']} | "
        f"rel_limb_jumps(>2.5hr)={st['rel_jump_frames']} (joints={st['rel_joint_jumps']}, max={st['max_rel_jump_hr']:.2f}hr) | "
        f"head_spikes(>2.2hr)={st['head_spikes']} (max={st['max_head_spike_hr']:.2f}hr) | "
        f"hr_spikes(>35%)={st['hr_spikes']} (max={st['max_hr_spike']*100:.1f}%) | "
        f"torso=[{st['torso_min']:.2f},{st['torso_max']:.2f}] "
        f"arm=[{st['arm_min']:.2f},{st['arm_max']:.2f}] "
        f"leg=[{st['leg_min']:.2f},{st['leg_max']:.2f}]"
    )


def main() -> int:
    ap = argparse.ArgumentParser(description="Refine avm_hero_mocap.bin temporal continuity & anatomy.")
    ap.add_argument("--input", default=DEFAULT_BIN)
    ap.add_argument("--output", default=DEFAULT_BIN)
    ap.add_argument("--verify-only", action="store_true")
    args = ap.parse_args()

    data_before = load_mocap(args.input)
    st_before = compute_stats(data_before)
    print_stats("BEFORE", st_before)

    if args.verify_only:
        ok = (
            st_before["rel_jump_frames"] == 0
            and st_before["head_spikes"] == 0
            and st_before["hr_spikes"] == 0
            and st_before["torso_min"] >= 1.65
            and st_before["torso_max"] <= 2.55
        )
        return 0 if ok else 1

    data_after = refine_all(data_before)
    save_mocap(args.output, data_after)
    data_reloaded = load_mocap(args.output)
    st_after = compute_stats(data_reloaded)
    print_stats("AFTER ", st_after)

    data_idem = refine_all(data_reloaded)
    max_idem_diff = float(np.max(np.abs(data_idem["joints"][data_idem["vis"]] - data_reloaded["joints"][data_reloaded["vis"]])))
    st_idem = compute_stats(data_idem)
    print_stats("IDEMP ", st_idem)
    print(f"Idempotency max joint delta = {max_idem_diff:.4f} px")

    assert st_after["rel_jump_frames"] == 0, f"Remaining large limb jumps: {st_after['rel_jump_frames']}"
    assert st_after["head_spikes"] == 0, f"Remaining head spikes: {st_after['head_spikes']}"
    assert st_after["hr_spikes"] == 0, f"Remaining head_r spikes: {st_after['hr_spikes']}"
    assert st_after["torso_min"] >= 1.70 and st_after["torso_max"] <= 2.50, "Torso ratio out of bounds"
    assert st_after["arm_min"] >= 1.00 and st_after["arm_max"] <= 1.70, "Arm ratio out of bounds"
    assert st_after["leg_min"] >= 1.15 and st_after["leg_max"] <= 1.90, "Leg ratio out of bounds"
    assert max_idem_diff < 0.01, f"Not idempotent: max_idem_diff={max_idem_diff}"
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
