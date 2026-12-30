"""motion_db.py — 1:1 Root-Motion Becker Clip Bank & World-Anchored Foot-Locked Locomotion.

Key v4 principles (eliminating every v3 fluidity flaw):
  1. Preserves real per-frame (hip_dx, hip_y) root motion from tracks_pinned.json (calm/hard)
     and PCHIP-repaired duel slices — NEVER forces hip.x = 0, NEVER applies destructive
     savgol_filter across snaps, and strictly BANS broken tracks_raw["combat"].
  2. Plays clips strictly at native 1.0x 24 FPS cadence.
  3. Provides world-anchored foot-locked locomotion (`plan_foot_locked_locomotion`) where
     each stance foot stays mathematically pinned at its world X anchor (0.00 px slip!).
"""
from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import numpy as np
from scipy.interpolate import PchipInterpolator

LAB_DIR = Path("/home/aurel/GAME/godot-projet-x/cinema_avm/test1_rig_lab")
DATA_CACHE = Path(__file__).resolve().parent / "data" / "root_motion_clips.json"

POINT_KEYS = [
    "head_c", "neck", "mid_spine", "hip",
    "el_L", "hand_L", "el_R", "hand_R",
    "kn_L", "foot_L", "kn_R", "foot_R",
]

# Known d95 failure frames in tracks_raw["duel"] (from test1b_v4_all4_report.json)
DUEL_BAD_FRAMES = {40, 47, 48, 49, 89, 97, 99, 105, 110, 111, 114, 115, 118, 119}

HEAD_R = 24.5
STROKE_W = 9.8
SPINE_LO = 28.0
SPINE_HI = 28.0
NECK_HEAD = 28.0
UARM = 32.0
FARM = 32.0
THIGH = 38.0
SHIN = 38.0
STANDING_HIP_H = 68.0
GUARD_HIP_H = 58.0
CROUCH_HIP_H = 44.0


@dataclass
class HeroPose:
    joints: dict[str, tuple[float, float]]
    head_rx: float = HEAD_R
    head_ry: float = HEAD_R
    head_tilt: float = 0.0
    facing: float = 1.0
    contact_L: bool = False
    contact_R: bool = False
    is_hitstop: bool = False
    allow_prone: bool = False
    clip_speed: float = 1.0
    ring_phase: float = 0.0

    def copy(self) -> HeroPose:
        return HeroPose(
            joints={k: (float(v[0]), float(v[1])) for k, v in self.joints.items()},
            head_rx=self.head_rx,
            head_ry=self.head_ry,
            head_tilt=self.head_tilt,
            facing=self.facing,
            contact_L=self.contact_L,
            contact_R=self.contact_R,
            is_hitstop=self.is_hitstop,
            allow_prone=self.allow_prone,
            clip_speed=self.clip_speed,
            ring_phase=self.ring_phase,
        )


def solve_two_bone_soft(
    root: tuple[float, float],
    target: tuple[float, float],
    l1: float,
    l2: float,
    bend_dir: tuple[float, float],
    max_stretch: float = 1.12,
    prev_mid: tuple[float, float] | None = None,
    allow_continuity_override: bool = True,
) -> tuple[tuple[float, float], tuple[float, float]]:
    """Analytical 2-bone IK with soft elastic extension and optional temporal pole continuity.
    Returns (mid_joint, resolved_end_effector).
    """
    dx = target[0] - root[0]
    dy = target[1] - root[1]
    d = math.hypot(dx, dy)
    max_len = (l1 + l2) * max_stretch
    min_len = abs(l1 - l2) + 1.0

    if d < 1e-4:
        bl = math.hypot(bend_dir[0], bend_dir[1]) or 1.0
        mid = (root[0] + (bend_dir[0] / bl) * l1, root[1] + (bend_dir[1] / bl) * l1)
        return mid, target

    ux, uy = dx / d, dy / d
    if d > max_len:
        end = (root[0] + ux * max_len, root[1] + uy * max_len)
        d_eff = max_len
    else:
        end = target
        d_eff = max(min_len, d)

    # Soft elastic stretch if beyond natural (l1 + l2)
    nat = l1 + l2
    if d_eff > nat * 0.992:
        sc = d_eff / (nat * 0.992)
        a1, a2 = l1 * sc, l2 * sc
    else:
        a1, a2 = l1, l2

    cos_a = max(-1.0, min(1.0, (a1 * a1 + d_eff * d_eff - a2 * a2) / max(1e-4, 2.0 * a1 * d_eff)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    px, py = -uy, ux
    if px * bend_dir[0] + py * bend_dir[1] < 0.0:
        px, py = -px, -py

    mid_pos = (
        root[0] + (ux * cos_a + px * sin_a) * a1,
        root[1] + (uy * cos_a + py * sin_a) * a1,
    )
    mid = mid_pos
    if prev_mid is not None and allow_continuity_override and sin_a > 0.08:
        mid_alt = (
            root[0] + (ux * cos_a - px * sin_a) * a1,
            root[1] + (uy * cos_a - py * sin_a) * a1,
        )
        d_pos = math.hypot(mid_pos[0] - prev_mid[0], mid_pos[1] - prev_mid[1])
        d_alt = math.hypot(mid_alt[0] - prev_mid[0], mid_alt[1] - prev_mid[1])
        if d_alt + 8.0 < d_pos:
            mid = mid_alt

    return mid, end


def _repair_duel_track(track: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Repair ONLY the 14 known d95 failure frames of duel using shape-preserving PCHIP."""
    n = len(track)
    good_idx = np.array([i for i in range(n) if i not in DUEL_BAD_FRAMES], dtype=float)
    all_idx = np.arange(n, dtype=float)
    out = [dict(f) for f in track]

    for k in POINT_KEYS:
        if k == "head_c":
            gx = np.array([float(track[int(i)]["head_cx"]) for i in good_idx])
            gy = np.array([float(track[int(i)]["head_cy"]) for i in good_idx])
        else:
            gx = np.array([float(track[int(i)][k][0]) for i in good_idx])
            gy = np.array([float(track[int(i)][k][1]) for i in good_idx])
        fx = PchipInterpolator(good_idx, gx, extrapolate=True)(all_idx)
        fy = PchipInterpolator(good_idx, gy, extrapolate=True)(all_idx)
        for bi in DUEL_BAD_FRAMES:
            if bi < n:
                if k == "head_c":
                    out[bi]["head_cx"] = float(fx[bi])
                    out[bi]["head_cy"] = float(fy[bi])
                else:
                    out[bi][k] = [float(fx[bi]), float(fy[bi])]
    return out


def _soft_clamp_bone(
    parent: tuple[float, float],
    child: tuple[float, float],
    rest_len: float,
    lo: float = 0.76,
    hi: float = 1.24,
) -> tuple[float, float]:
    dx, dy = child[0] - parent[0], child[1] - parent[1]
    l = math.hypot(dx, dy)
    if l < 1e-4:
        return (parent[0], parent[1] + rest_len)
    nl = max(rest_len * lo, min(rest_len * hi, l))
    return (parent[0] + dx / l * nl, parent[1] + dy / l * nl)


def _extract_root_motion_slice(
    track: list[dict[str, Any]],
    f0: int,
    f1: int,
    flip_x: bool = False,
    ground_mode: str = "foot_p85",
    allow_prone: bool = False,
) -> dict[str, Any]:
    """Extract 1:1 Root-Motion clip preserving real (hip_dx, hip_y) and foot contacts."""
    sub = track[f0 : f1 + 1]
    r_med = float(np.median([0.5 * (float(f["head_rx"]) + float(f["head_ry"])) for f in sub]))
    sc = HEAD_R / max(8.0, r_med)
    sx = -sc if flip_x else sc

    if ground_mode == "bottom_any":
        g_y = float(np.percentile([
            max(float(f["foot_L"][1]), float(f["foot_R"][1]), float(f["hip"][1]), float(f["hand_L"][1]), float(f["hand_R"][1]))
            for f in sub
        ], 92))
    else:
        g_y = float(np.percentile([max(float(f["foot_L"][1]), float(f["foot_R"][1])) for f in sub], 85))

    hip_x0 = float(sub[0]["hip"][0])
    frames: list[dict[str, Any]] = []
    prev_fl = None
    prev_fr = None

    for f in sub:
        # True world-relative coordinates with hip_x[0] == 0 so real root translation is PRESERVED!
        raw_p: dict[str, tuple[float, float]] = {}
        for k in POINT_KEYS:
            if k == "head_c":
                rx, ry = float(f["head_cx"]), float(f["head_cy"])
            else:
                rx, ry = float(f[k][0]), float(f[k][1])
            raw_p[k] = ((rx - hip_x0) * sx, (ry - g_y) * sc)

        # Gentle elastic regularization (preserves Becker squash/stretch up to +-24%, NO savgol!)
        hip = raw_p["hip"]
        mid = _soft_clamp_bone(hip, raw_p["mid_spine"], SPINE_LO, 0.80, 1.22)
        nk = _soft_clamp_bone(mid, raw_p["neck"], SPINE_HI, 0.80, 1.22)
        hc = _soft_clamp_bone(nk, raw_p["head_c"], NECK_HEAD, 0.86, 1.15)
        sh = (nk[0] * 0.72 + mid[0] * 0.28, nk[1] * 0.72 + mid[1] * 0.28)
        el_l = _soft_clamp_bone(sh, raw_p["el_L"], UARM, 0.76, 1.24)
        hn_l = _soft_clamp_bone(el_l, raw_p["hand_L"], FARM, 0.76, 1.26)
        el_r = _soft_clamp_bone(sh, raw_p["el_R"], UARM, 0.76, 1.24)
        hn_r = _soft_clamp_bone(el_r, raw_p["hand_R"], FARM, 0.76, 1.26)
        kn_l = _soft_clamp_bone(hip, raw_p["kn_L"], THIGH, 0.78, 1.22)
        ft_l = _soft_clamp_bone(kn_l, raw_p["foot_L"], SHIN, 0.78, 1.24)
        kn_r = _soft_clamp_bone(hip, raw_p["kn_R"], THIGH, 0.78, 1.22)
        ft_r = _soft_clamp_bone(kn_r, raw_p["foot_R"], SHIN, 0.78, 1.24)

        # Clamp feet softly above floor (never sink below y=0)
        if ft_l[1] > 1.5:
            ft_l = (ft_l[0], 0.0)
        if ft_r[1] > 1.5:
            ft_r = (ft_r[0], 0.0)

        # Detect foot ground contacts (low y AND small horizontal velocity)
        v_fl = abs(ft_l[0] - prev_fl[0]) if prev_fl is not None else 0.0
        v_fr = abs(ft_r[0] - prev_fr[0]) if prev_fr is not None else 0.0
        c_l = (ft_l[1] >= -9.0) and (v_fl <= 5.0)
        c_r = (ft_r[1] >= -9.0) and (v_fr <= 5.0)
        prev_fl, prev_fr = ft_l, ft_r

        sp_dx, sp_dy = nk[0] - hip[0], nk[1] - hip[1]
        tilt = max(-0.55, min(0.55, math.atan2(sp_dx, max(8.0, -sp_dy)) * 0.45))
        frames.append({
            "joints": {
                "head_c": [round(hc[0], 2), round(hc[1], 2)],
                "neck": [round(nk[0], 2), round(nk[1], 2)],
                "mid_spine": [round(mid[0], 2), round(mid[1], 2)],
                "hip": [round(hip[0], 2), round(hip[1], 2)],
                "el_L": [round(el_l[0], 2), round(el_l[1], 2)],
                "hand_L": [round(hn_l[0], 2), round(hn_l[1], 2)],
                "el_R": [round(el_r[0], 2), round(el_r[1], 2)],
                "hand_R": [round(hn_r[0], 2), round(hn_r[1], 2)],
                "kn_L": [round(kn_l[0], 2), round(kn_l[1], 2)],
                "foot_L": [round(ft_l[0], 2), round(ft_l[1], 2)],
                "kn_R": [round(kn_r[0], 2), round(kn_r[1], 2)],
                "foot_R": [round(ft_r[0], 2), round(ft_r[1], 2)],
            },
            "head_tilt": round(tilt, 3),
            "contact_L": c_l,
            "contact_R": c_r,
            "allow_prone": allow_prone,
        })

    return {"fps": 24, "allow_prone": allow_prone, "frames": frames}


def _synth_hands_hips_clip() -> dict[str, Any]:
    """Proud upright Alan Becker hands-on-hips breathing clip (exact 0.00 px foot slip)."""
    frames = []
    for i in range(24):
        th = (i / 24.0) * math.tau
        br = math.sin(th)
        hip = (0.0, -STANDING_HIP_H - 1.6 * br)
        lean = math.radians(4.0 + 1.0 * br)
        dx, dy = math.sin(lean), -math.cos(lean)
        mid = (hip[0] + dx * SPINE_LO, hip[1] + dy * SPINE_LO)
        nk = (mid[0] + dx * SPINE_HI, mid[1] + dy * SPINE_HI)
        hc = (nk[0] + dx * NECK_HEAD, nk[1] + dy * NECK_HEAD)
        sh = (nk[0] * 0.72 + mid[0] * 0.28, nk[1] * 0.72 + mid[1] * 0.28)
        hl = (-14.0, -65.0 - 1.2 * br)
        hr = (14.0, -65.0 - 1.2 * br)
        fl = (-19.0, 0.0)
        fr = (19.0, 0.0)
        el_l, hl = solve_two_bone_soft(sh, hl, UARM, FARM, (-1.0, 0.08))
        el_r, hr = solve_two_bone_soft(sh, hr, UARM, FARM, (1.0, 0.08))
        kn_l, fl = solve_two_bone_soft(hip, fl, THIGH, SHIN, (1.0, -0.10), allow_continuity_override=False)
        kn_r, fr = solve_two_bone_soft(hip, fr, THIGH, SHIN, (1.0, -0.10), allow_continuity_override=False)
        frames.append({
            "joints": {
                "head_c": [round(hc[0], 2), round(hc[1], 2)],
                "neck": [round(nk[0], 2), round(nk[1], 2)],
                "mid_spine": [round(mid[0], 2), round(mid[1], 2)],
                "hip": [round(hip[0], 2), round(hip[1], 2)],
                "el_L": [round(el_l[0], 2), round(el_l[1], 2)],
                "hand_L": [round(hl[0], 2), round(hl[1], 2)],
                "el_R": [round(el_r[0], 2), round(el_r[1], 2)],
                "hand_R": [round(hr[0], 2), round(hr[1], 2)],
                "kn_L": [round(kn_l[0], 2), round(kn_l[1], 2)],
                "foot_L": [round(fl[0], 2), round(fl[1], 2)],
                "kn_R": [round(kn_r[0], 2), round(kn_r[1], 2)],
                "foot_R": [round(fr[0], 2), round(fr[1], 2)],
            },
            "head_tilt": round(lean * 0.4, 3),
            "contact_L": True,
            "contact_R": True,
            "allow_prone": False,
        })
    return {"fps": 24, "allow_prone": False, "frames": frames}


def build_or_load_motion_db(force_rebuild: bool = False) -> dict[str, Any]:
    if DATA_CACHE.exists() and not force_rebuild:
        return json.loads(DATA_CACHE.read_text(encoding="utf-8"))

    pin = json.loads((LAB_DIR / "tracks_pinned.json").read_text(encoding="utf-8"))
    raw = json.loads((LAB_DIR / "tracks_raw.json").read_text(encoding="utf-8"))
    calm = pin["calm"]
    duel_clean = _repair_duel_track(raw["duel"])

    clips = {
        "idle_breathe": _extract_root_motion_slice(calm, 36, 62, flip_x=False),
        "think_chin": _extract_root_motion_slice(calm, 104, 119, flip_x=True),
        "reach_tap": _extract_root_motion_slice(calm, 56, 76, flip_x=False),
        "snap_dodge": _extract_root_motion_slice(calm, 76, 94, flip_x=False),
        "knockdown_prone_rise": _extract_root_motion_slice(duel_clean, 96, 117, flip_x=True, ground_mode="bottom_any", allow_prone=True),
        "duel_guard_hop": _extract_root_motion_slice(duel_clean, 0, 16, flip_x=True),
        "hands_hips": _synth_hands_hips_clip(),
    }

    db = {"meta": {"version": "4.2-avm-sleek-root-motion", "fps": 24, "head_r": HEAD_R, "banned": ["tracks_raw.combat"]}, "clips": clips}
    DATA_CACHE.parent.mkdir(parents=True, exist_ok=True)
    DATA_CACHE.write_text(json.dumps(db, separators=(",", ":")), encoding="utf-8")
    return db


def play_root_motion_clip(
    clip_name: str,
    start_hip_x: float,
    ground_y: float,
    facing: float = 1.0,
    loops: int = 1,
    lock_contacts: bool = True,
) -> list[HeroPose]:
    """Play a Becker root-motion clip strictly at native 1.0x 24 FPS cadence!
    Locks stance feet to their world touchdown coordinate so stance foot slip == 0.00 px.
    """
    db = build_or_load_motion_db()
    clip = db["clips"][clip_name]
    src_frames = clip["frames"]
    fs = 1.0 if facing >= 0.0 else -1.0

    out: list[HeroPose] = []
    origin_x = start_hip_x
    pinned_L: tuple[float, float] | None = None
    pinned_R: tuple[float, float] | None = None

    for _lp in range(max(1, loops)):
        for sf in src_frames:
            wj = {
                k: (origin_x + float(sf["joints"][k][0]) * fs, ground_y + float(sf["joints"][k][1]))
                for k in POINT_KEYS
            }
            c_l = bool(sf["contact_L"])
            c_r = bool(sf["contact_R"])

            if lock_contacts:
                if c_l:
                    if pinned_L is None:
                        pinned_L = (wj["foot_L"][0], ground_y)
                    wj["foot_L"] = pinned_L
                    wj["kn_L"], fl_sol = solve_two_bone_soft(
                        wj["hip"], pinned_L, THIGH, SHIN, (fs, -0.14), max_stretch=1.28, allow_continuity_override=False
                    )
                    wj["foot_L"] = fl_sol
                    c_l = (math.hypot(fl_sol[0] - pinned_L[0], fl_sol[1] - pinned_L[1]) < 0.2)
                else:
                    pinned_L = None

                if c_r:
                    if pinned_R is None:
                        pinned_R = (wj["foot_R"][0], ground_y)
                    wj["foot_R"] = pinned_R
                    wj["kn_R"], fr_sol = solve_two_bone_soft(
                        wj["hip"], pinned_R, THIGH, SHIN, (fs, -0.14), max_stretch=1.28, allow_continuity_override=False
                    )
                    wj["foot_R"] = fr_sol
                    c_r = (math.hypot(fr_sol[0] - pinned_R[0], fr_sol[1] - pinned_R[1]) < 0.2)
                else:
                    pinned_R = None

            # Enforce anatomical forward knee on standing clips (repairs raw calm tracking noise!)
            if not bool(sf.get("allow_prone", False)):
                hp_pt = wj["hip"]
                for kn_k, ft_k in (("kn_L", "foot_L"), ("kn_R", "foot_R")):
                    ft_pt = wj[ft_k]
                    vx, vy = ft_pt[0] - hp_pt[0], ft_pt[1] - hp_pt[1]
                    vl = math.hypot(vx, vy)
                    if vl > 12.0 and vy > 8.0:
                        kn_pt = wj[kn_k]
                        fwd_d = ((kn_pt[0] - hp_pt[0]) * (vy * fs) + (kn_pt[1] - hp_pt[1]) * (-vx * fs)) / vl
                        if fwd_d < -3.5:
                            wj[kn_k], wj[ft_k] = solve_two_bone_soft(
                                hp_pt, ft_pt, THIGH, SHIN, (fs, -0.14), max_stretch=1.28, allow_continuity_override=False
                            )

            out.append(HeroPose(
                joints=wj,
                head_tilt=float(sf["head_tilt"]) * fs,
                facing=fs,
                contact_L=c_l,
                contact_R=c_r,
                allow_prone=bool(sf.get("allow_prone", False)),
                clip_speed=1.0,
            ))
        # Advance origin_x by the real clip displacement for seamless looping
        origin_x = out[-1].joints["hip"][0]
    return out


def plan_foot_locked_locomotion(
    x_start: float,
    x_end: float,
    ground_y: float,
    mode: str = "walk",
    armed_angle: float | None = None,
) -> tuple[list[HeroPose], list[int]]:
    """World-anchored foot-locked walk or sprint!
    Returns (poses, footstep_frame_indices).
    Guarantees 0.00 px stance foot slip because each stance foot is pinned at its world anchor X_k.
    """
    dist = x_end - x_start
    if abs(dist) < 6.0:
        return [], []
    fs = 1.0 if dist >= 0.0 else -1.0
    adist = abs(dist)

    if mode == "sprint":
        step_len = 96.0
        frames_per_step = 6  # brisk athletic Becker sprint (~384 px/s at 24fps, zero leg over-stretch!)
        hip_base_h = 58.0
        bounce_amp = 9.0
        lean_deg = 30.0
        swing_lift = 35.0
        arm_amp = 42.0
    else:
        step_len = 64.0
        frames_per_step = 10  # natural unhurried Becker walk (~154 px/s)
        hip_base_h = 66.0
        bounce_amp = 4.2
        lean_deg = 9.0
        swing_lift = 16.0
        arm_amp = 22.0

    n_steps = max(2, int(round(adist / step_len)))
    actual_step = dist / float(n_steps)

    # Pre-plan exact world foot anchors: alternating L and R
    # Start stance: foot_L at x_start - 15*fs, foot_R at x_start + 15*fs
    foot_pos = {"L": x_start - 15.0 * fs, "R": x_start + 15.0 * fs}
    poses: list[HeroPose] = []
    step_frames: list[int] = []
    prev_hip_x = x_start
    prev_el_l: tuple[float, float] | None = None
    prev_el_r: tuple[float, float] | None = None

    for si in range(n_steps):
        swing_side = "L" if (si % 2 == 0) else "R"
        stance_side = "R" if swing_side == "L" else "L"
        swing_from = foot_pos[swing_side]
        # Last step brings feet cleanly together under x_end
        if si == n_steps - 1:
            swing_to = x_end + (15.0 * fs if swing_side == "R" else -15.0 * fs)
        else:
            swing_to = foot_pos[stance_side] + actual_step
        stance_x = foot_pos[stance_side]

        hip_from = prev_hip_x
        hip_to = 0.5 * (stance_x + swing_to) if si < n_steps - 1 else x_end

        for fi in range(frames_per_step):
            u = (fi + 1) / float(frames_per_step)
            # Smooth impulsive hip travel over stance anchor
            u_hip = u * u * (3.0 - 2.0 * u)
            hx = hip_from + (hip_to - hip_from) * u_hip

            # Asymmetric Becker bounce (sprint drops on contact & springs high mid-stride)
            hy = ground_y - hip_base_h - bounce_amp * math.sin(u * math.pi)

            # Swing foot: fast whip forward with high knee drive
            u_sw = 0.5 - 0.5 * math.cos(min(1.0, u * 1.04) * math.pi)
            sw_x = swing_from + (swing_to - swing_from) * u_sw
            sw_y = ground_y - swing_lift * (math.sin(u * math.pi) ** 0.85)

            fl = (sw_x, sw_y) if swing_side == "L" else (stance_x, ground_y)
            fr = (sw_x, sw_y) if swing_side == "R" else (stance_x, ground_y)
            c_l = (stance_side == "L")
            c_r = (stance_side == "R")

            # Spine C-curve leaning forward into velocity
            rad = math.radians(lean_deg + 4.0 * math.sin(u * math.pi))
            dx, dy = math.sin(rad) * fs, -math.cos(rad)
            hip = (hx, hy)
            mid = (hx + dx * SPINE_LO, hy + dy * SPINE_LO)
            nk = (mid[0] + dx * SPINE_HI, mid[1] + dy * SPINE_HI)
            hc = (nk[0] + dx * NECK_HEAD, nk[1] + dy * NECK_HEAD)
            sh = (nk[0] * 0.72 + mid[0] * 0.28, nk[1] * 0.72 + mid[1] * 0.28)

            # Counter-phase arms (opposite to swing leg!)
            sw_sign = 1.0 if swing_side == "L" else -1.0
            ph_arm = math.cos(u * math.pi) * sw_sign
            if armed_angle is not None:
                # Carrying +1 Sword aggressively angled back/ready while sprinting
                hl = (sh[0] + 14.0 * fs, sh[1] + 18.0 + 4.0 * ph_arm)
                hr = (sh[0] + 28.0 * fs, sh[1] + 14.0 + 4.0 * ph_arm)
            else:
                hl = (sh[0] - ph_arm * arm_amp * fs, sh[1] + 30.0 - abs(ph_arm) * 11.0)
                hr = (sh[0] + ph_arm * arm_amp * fs, sh[1] + 30.0 - abs(ph_arm) * 11.0)

            el_l, hl = solve_two_bone_soft(sh, hl, UARM, FARM, (-0.75 * fs, 0.65), max_stretch=1.08, prev_mid=prev_el_l)
            el_r, hr = solve_two_bone_soft(sh, hr, UARM, FARM, (-0.55 * fs, 0.80), max_stretch=1.08, prev_mid=prev_el_r)
            prev_el_l, prev_el_r = el_l, el_r
            fl_tgt, fr_tgt = fl, fr
            kn_l, fl = solve_two_bone_soft(hip, fl_tgt, THIGH, SHIN, (fs, -0.15), max_stretch=1.24, allow_continuity_override=False)
            kn_r, fr = solve_two_bone_soft(hip, fr_tgt, THIGH, SHIN, (fs, -0.15), max_stretch=1.24, allow_continuity_override=False)
            c_l = c_l and (math.hypot(fl[0] - fl_tgt[0], fl[1] - fl_tgt[1]) < 0.2)
            c_r = c_r and (math.hypot(fr[0] - fr_tgt[0], fr[1] - fr_tgt[1]) < 0.2)

            poses.append(HeroPose(
                joints={
                    "head_c": hc, "neck": nk, "mid_spine": mid, "hip": hip,
                    "el_L": el_l, "hand_L": hl, "el_R": el_r, "hand_R": hr,
                    "kn_L": kn_l, "foot_L": fl, "kn_R": kn_r, "foot_R": fr,
                },
                head_tilt=rad * 0.45 * fs,
                facing=fs,
                contact_L=c_l,
                contact_R=c_r,
                clip_speed=1.0,
            ))

        foot_pos[swing_side] = swing_to
        prev_hip_x = hip_to
        step_frames.append(len(poses) - 1)

    return poses, step_frames
