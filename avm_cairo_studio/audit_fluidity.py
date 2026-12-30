"""audit_fluidity.py — Hard Quantitative Fluidity, Continuity & Physics Audit Gate (v2).

Verifies mathematically across every frame of a compiled single-take timeline:
  1. Native 1.0x cadence (clip_speed in [0.92, 1.15] — ZERO slow-mo!)
  2. Zero stance-foot skating (max_stance_foot_slip_px <= 0.5 px/frame)
  3. Authentic Becker velocity contrast (peak_speed >= 48 px/f & p95/median >= 3.2)
  4. Exact blade-to-blade clash geometry (gap <= 5.0 px, hip separation >= 200 px)
  5. Living Bezier e^(iπ) deformation (aspect ratio variation >= 0.35) + tight iπ crown (<= 62 px)
  6. Unforced kinematic continuity:
       - max_core_jump_px <= 38.0 px/frame (head_c, neck, mid_spine, hip)
       - max_mid_joint_jump_px <= 54.0 px/frame (el_L, el_R, kn_L, kn_R — catches IK pole flips!)
       - ik_knee_inversions == 0 (knees never hyperextend backward on standing poses)
  7. Zero NaN/Inf, zero unexpected upside-down frames
"""
from __future__ import annotations

import math
from typing import Any

import numpy as np

from .cairo_renderer import FrameState
from .euler_actor import BezierEulerActor
from .kinematics_physics import segment_distance
from .motion_db import POINT_KEYS

CORE_KEYS = ("head_c", "neck", "mid_spine", "hip")
MID_JOINT_KEYS = ("el_L", "el_R", "kn_L", "kn_R")


def _knee_forward_signed_dist(
    hip: tuple[float, float],
    knee: tuple[float, float],
    foot: tuple[float, float],
    facing: float,
) -> float:
    """Signed perpendicular distance of knee toward anatomical forward (+facing) direction."""
    vx = foot[0] - hip[0]
    vy = foot[1] - hip[1]
    l = math.hypot(vx, vy)
    if l < 12.0 or vy < 8.0:
        return 0.0
    fs = 1.0 if facing >= 0.0 else -1.0
    # Forward normal to downward vector (vx, vy) in Y-down screen coords is (+vy*fs, -vx*fs)
    return ((knee[0] - hip[0]) * (vy * fs) + (knee[1] - hip[1]) * (-vx * fs)) / l


def audit_timeline(frames: list[FrameState], clash_log: list[dict[str, Any]]) -> dict[str, Any]:
    errors: list[str] = []
    euler_actor = BezierEulerActor()

    nan_count = 0
    upside_down = 0
    ik_knee_inversions = 0
    clip_speeds: list[float] = []
    stance_slips: list[float] = []
    tip_speeds: list[float] = []
    euler_aspects: list[float] = []
    crown_detaches: list[float] = []

    max_core_jump = 0.0
    max_core_jump_info: dict[str, Any] | None = None
    max_mid_jump = 0.0
    max_mid_jump_info: dict[str, Any] | None = None

    prev_hero = None
    prev_sword_tip = None

    for st in frames:
        h = st.hero
        if h is not None:
            clip_speeds.append(float(h.clip_speed))
            for k in POINT_KEYS:
                x, y = h.joints[k]
                if not (math.isfinite(x) and math.isfinite(y)):
                    nan_count += 1
            if not h.allow_prone and h.joints["head_c"][1] > h.joints["hip"][1] + 18.0:
                upside_down += 1

            # Check standing knee inversion (hyperextension backward)
            if not h.allow_prone:
                for kn_k, ft_k in (("kn_L", "foot_L"), ("kn_R", "foot_R")):
                    fwd_d = _knee_forward_signed_dist(h.joints["hip"], h.joints[kn_k], h.joints[ft_k], h.facing)
                    if fwd_d < -6.5:
                        ik_knee_inversions += 1

            if prev_hero is not None:
                if h.contact_L and prev_hero.contact_L:
                    slip = math.hypot(
                        h.joints["foot_L"][0] - prev_hero.joints["foot_L"][0],
                        h.joints["foot_L"][1] - prev_hero.joints["foot_L"][1],
                    )
                    stance_slips.append(slip)
                if h.contact_R and prev_hero.contact_R:
                    slip = math.hypot(
                        h.joints["foot_R"][0] - prev_hero.joints["foot_R"][0],
                        h.joints["foot_R"][1] - prev_hero.joints["foot_R"][1],
                    )
                    stance_slips.append(slip)

                if not h.is_hitstop and not prev_hero.is_hitstop and not h.allow_prone and not prev_hero.allow_prone:
                    for ck in CORE_KEYS:
                        d = math.hypot(
                            h.joints[ck][0] - prev_hero.joints[ck][0],
                            h.joints[ck][1] - prev_hero.joints[ck][1],
                        )
                        if d > max_core_jump:
                            max_core_jump = d
                            max_core_jump_info = {"frame": st.frame_idx, "joint": ck, "px": round(d, 2)}
                    for mk in MID_JOINT_KEYS:
                        d = math.hypot(
                            h.joints[mk][0] - prev_hero.joints[mk][0],
                            h.joints[mk][1] - prev_hero.joints[mk][1],
                        )
                        if d > max_mid_jump:
                            max_mid_jump = d
                            max_mid_jump_info = {"frame": st.frame_idx, "joint": mk, "px": round(d, 2)}

                v_hand = math.hypot(
                    h.joints["hand_R"][0] - prev_hero.joints["hand_R"][0],
                    h.joints["hand_R"][1] - prev_hero.joints["hand_R"][1],
                )
                v_tip = v_hand
                if st.sword is not None and st.sword.active and prev_sword_tip is not None:
                    cur_tip = st.sword.tip()
                    v_tip = max(v_hand, math.hypot(cur_tip[0] - prev_sword_tip[0], cur_tip[1] - prev_sword_tip[1]))
                tip_speeds.append(v_tip)

            prev_hero = h
            prev_sword_tip = st.sword.tip() if (st.sword is not None and st.sword.active) else None

        if st.euler is not None and st.euler.alpha > 0.25:
            xmin, ymin, xmax, ymax = euler_actor.compute_bbox(st.euler)
            w = max(1.0, xmax - xmin)
            ht = max(1.0, ymax - ymin)
            euler_aspects.append(w / ht)
            anchor = euler_actor._deform_local(41.0, -69.0, st.euler)
            cd = math.hypot(st.euler.crown_pos[0] - anchor[0], st.euler.crown_pos[1] - anchor[1])
            crown_detaches.append(cd)

    # Clash geometric checks
    clash_gaps: list[float] = []
    clash_hip_dists: list[float] = []
    for cl in clash_log:
        fi = int(cl["frame"])
        if 0 <= fi < len(frames):
            st = frames[fi]
            if st.sword is not None and st.sword.active and st.euler is not None and st.euler.blade_active > 0.1:
                eh, et = euler_actor.compute_blade_geometry(st.euler)
                gap = segment_distance(st.sword.hilt, st.sword.tip(), eh, et)
                clash_gaps.append(gap)
                if st.hero is not None:
                    hdist = abs(st.euler.pos[0] - st.hero.joints["hip"][0])
                    clash_hip_dists.append(hdist)

    min_spd = min(clip_speeds) if clip_speeds else 1.0
    max_spd = max(clip_speeds) if clip_speeds else 1.0
    max_slip = max(stance_slips) if stance_slips else 0.0
    peak_tip = max(tip_speeds) if tip_speeds else 0.0
    med_tip = float(np.median([v for v in tip_speeds if v > 0.05])) if any(v > 0.05 for v in tip_speeds) else 1.0
    p95_tip = float(np.percentile(tip_speeds, 95)) if tip_speeds else 0.0
    snap_ratio = p95_tip / max(1.0, med_tip)
    max_gap = max(clash_gaps) if clash_gaps else 0.0
    min_hdist = min(clash_hip_dists) if clash_hip_dists else 999.0
    euler_var = (max(euler_aspects) - min(euler_aspects)) / max(0.1, float(np.median(euler_aspects))) if euler_aspects else 0.0
    max_crown = max(crown_detaches) if crown_detaches else 0.0

    if nan_count > 0:
        errors.append(f"nan_count={nan_count}")
    if upside_down > 0:
        errors.append(f"upside_down_glitches={upside_down}")
    if ik_knee_inversions > 0:
        errors.append(f"ik_knee_inversions={ik_knee_inversions}")
    if min_spd < 0.92 or max_spd > 1.15:
        errors.append(f"clip_speed_range=[{min_spd:.2f}, {max_spd:.2f}] outside [0.92, 1.15]")
    if max_slip > 0.5:
        errors.append(f"max_stance_foot_slip_px={max_slip:.3f} (> 0.5)")
    if max_core_jump > 38.0:
        errors.append(f"max_core_jump_px={max_core_jump:.2f} (> 38.0) at {max_core_jump_info}")
    if max_mid_jump > 54.0:
        errors.append(f"max_mid_joint_jump_px={max_mid_jump:.2f} (> 54.0) at {max_mid_jump_info}")
    if peak_tip < 48.0:
        errors.append(f"peak_weapon_or_hand_speed_px_f={peak_tip:.1f} (< 48.0)")
    if snap_ratio < 3.2:
        errors.append(f"snap_contrast_p95_over_med={snap_ratio:.2f} (< 3.2)")
    if clash_gaps and max_gap > 5.0:
        errors.append(f"max_clash_blade_gap_px={max_gap:.2f} (> 5.0)")
    if clash_hip_dists and min_hdist < 200.0:
        errors.append(f"min_clash_hip_dist_px={min_hdist:.1f} (< 200.0)")
    if euler_aspects and euler_var < 0.35:
        errors.append(f"euler_aspect_ratio_variation={euler_var:.3f} (< 0.35)")
    if crown_detaches and max_crown > 62.0:
        errors.append(f"max_crown_detach_px={max_crown:.2f} (> 62.0)")

    return {
        "ok": len(errors) == 0,
        "frames": len(frames),
        "clashes_checked": len(clash_gaps),
        "clip_speed_range": [round(min_spd, 3), round(max_spd, 3)],
        "max_stance_foot_slip_px": round(max_slip, 4),
        "max_core_jump_px": round(max_core_jump, 2),
        "max_core_jump_at": max_core_jump_info,
        "max_mid_joint_jump_px": round(max_mid_jump, 2),
        "max_mid_joint_jump_at": max_mid_jump_info,
        "ik_knee_inversions": ik_knee_inversions,
        "peak_weapon_or_hand_speed_px_f": round(peak_tip, 1),
        "snap_contrast_p95_over_med": round(snap_ratio, 2),
        "max_clash_blade_gap_px": round(max_gap, 3),
        "min_clash_hip_dist_px": round(min_hdist, 1) if clash_hip_dists else None,
        "euler_aspect_ratio_variation": round(euler_var, 3),
        "max_crown_detach_px": round(max_crown, 2),
        "upside_down_glitches": upside_down,
        "nan_count": nan_count,
        "errors": errors,
    }
