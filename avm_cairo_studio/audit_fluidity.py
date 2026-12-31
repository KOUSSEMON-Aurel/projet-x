"""audit_fluidity.py — Hard Quantitative Physics, Grip & Conservation Audit Gate (v3).

Verifies mathematically across every frame of a compiled single-take timeline:
  1. Native 1.0x cadence (clip_speed in [0.92, 1.15])
  2. Zero stance-foot skating (max_stance_foot_slip_px <= 0.5 px/frame)
  3. Authentic Becker velocity contrast (peak_speed >= 48 px/f & p95/median >= 3.2)
  4. Exact blade-to-blade clash geometry (gap <= 5.0 px, hip separation >= 200 px)
  5. Physical grip lock (`max_grip_hand_error_px <= 2.5` on lower '+' handle stem)
  6. Astrolabe head clearance (`head_weapon_collisions == 0` — ZERO blade cutting head!)
  7. Strict algebraic matter conservation (`algebraic_conservation_errors == 0`)
  8. Living rotated `e^(iπ)` (`euler_aspect_ratio_variation >= 0.35`, `euler_body_rot_range_rad >= 0.80`, `max_crown_detach_px <= 62.0`)
  9. Unforced continuity (`max_core_jump_px <= 40.0`, `max_mid_joint_jump_px <= 54.0`, `ik_knee_inversions == 0`)
 10. Zero NaN/Inf, zero unintended upside-down frames
"""
from __future__ import annotations

import math
from typing import Any

import numpy as np

from .cairo_renderer import FrameState
from .euler_actor import BezierEulerActor
from .kinematics_physics import (
    HAND_R_HANDLE_OFF,
    point_segment_distance,
    segment_distance,
    wrap_angle,
)
from .motion_db import HEAD_R, POINT_KEYS

CORE_KEYS = ("head_c", "neck", "mid_spine", "hip")
MID_JOINT_KEYS = ("el_L", "el_R", "kn_L", "kn_R")


def _knee_forward_signed_dist(
    hip: tuple[float, float],
    knee: tuple[float, float],
    foot: tuple[float, float],
    facing: float,
) -> float:
    vx = foot[0] - hip[0]
    vy = foot[1] - hip[1]
    l = math.hypot(vx, vy)
    if l < 12.0 or vy < 8.0:
        return 0.0
    fs = 1.0 if facing >= 0.0 else -1.0
    return ((knee[0] - hip[0]) * (vy * fs) + (knee[1] - hip[1]) * (-vx * fs)) / l


def audit_timeline(
    frames: list[FrameState],
    clash_log: list[dict[str, Any]],
    conservation_log: list[dict[str, Any]] | None = None,
    boss_impacts: list[dict[str, Any]] | None = None,
) -> dict[str, Any]:
    errors: list[str] = []
    euler_actor = BezierEulerActor()

    nan_count = 0
    upside_down = 0
    ik_knee_inversions = 0
    head_weapon_collisions = 0
    head_collision_frames: list[int] = []
    max_grip_err = 0.0
    max_grip_at: int | None = None
    max_gear_grip_err = 0.0
    max_gear_grip_at: int | None = None
    has_hero_gear = False

    has_titan = False
    titan_nan_count = 0
    titan_non_whip_arm_jump_max = 0.0
    titan_non_whip_arm_jump_at: dict[str, Any] | None = None
    titan_peak_tip_speed = 0.0
    titan_staff_grip_max = 0.0
    titan_staff_grip_at: int | None = None
    titan_pelvis_leans: list[float] = []
    prev_titan = None

    clip_speeds: list[float] = []
    stance_slips: list[float] = []
    tip_speeds: list[float] = []
    euler_aspects: list[float] = []
    euler_rots: list[float] = []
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

            if not h.allow_prone:
                for kn_k, ft_k in (("kn_L", "foot_L"), ("kn_R", "foot_R")):
                    fwd_d = _knee_forward_signed_dist(h.joints["hip"], h.joints[kn_k], h.joints[ft_k], h.facing)
                    if fwd_d < -6.5:
                        ik_knee_inversions += 1

            # Verify lower-stem handle grip weld & Astrolabe head-blade clearance!
            sw = st.sword
            if sw is not None and sw.active and sw.held and not h.allow_prone:
                ax, ay = math.cos(sw.angle), math.sin(sw.angle)
                handle_r = (sw.hilt[0] - ax * HAND_R_HANDLE_OFF, sw.hilt[1] - ay * HAND_R_HANDLE_OFF)
                g_err = math.hypot(h.joints["hand_R"][0] - handle_r[0], h.joints["hand_R"][1] - handle_r[1])
                if g_err > max_grip_err:
                    max_grip_err = g_err
                    max_grip_at = st.frame_idx

                if sw.kind != "+":
                    b0 = (sw.hilt[0] + ax * 14.0, sw.hilt[1] + ay * 14.0)
                    b1 = sw.tip()
                    d_hd, _ = point_segment_distance(h.joints["head_c"], b0, b1)
                    if d_hd < HEAD_R * 0.75:
                        head_weapon_collisions += 1
                        head_collision_frames.append(st.frame_idx)

            # Verify HeroGear (`= f(∞)`, `[`, `i` Rotor) welded grip & Astrolabe head clearance!
            hg = st.hero_gear
            if hg is not None and hg.active and hg.held and not h.allow_prone:
                has_hero_gear = True
                hr_tgt, _ = hg.compute_hand_targets(h.facing)
                g_err = math.hypot(h.joints["hand_R"][0] - hr_tgt[0], h.joints["hand_R"][1] - hr_tgt[1])
                if g_err > max_gear_grip_err:
                    max_gear_grip_err = g_err
                    max_gear_grip_at = st.frame_idx
                if hg.kind in ("func_cannon", "bracket_shield"):
                    b0, b1 = hg.body_segment()
                    d_hd, _ = point_segment_distance(h.joints["head_c"], b0, b1)
                    if d_hd < HEAD_R * 0.75:
                        head_weapon_collisions += 1
                        head_collision_frames.append(st.frame_idx)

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
                if sw is not None and sw.active and prev_sword_tip is not None:
                    cur_tip = sw.tip()
                    v_tip = max(v_hand, math.hypot(cur_tip[0] - prev_sword_tip[0], cur_tip[1] - prev_sword_tip[1]))
                tip_speeds.append(v_tip)

            prev_hero = h
            prev_sword_tip = sw.tip() if (sw is not None and sw.active) else None

        if st.euler is not None and st.euler.alpha > 0.25:
            xmin, ymin, xmax, ymax = euler_actor.compute_bbox(st.euler)
            w = max(1.0, xmax - xmin)
            ht = max(1.0, ymax - ymin)
            euler_aspects.append(w / ht)
            euler_rots.append(float(st.euler.body_rot))
            anchor = euler_actor._deform_local(41.0, -69.0, st.euler)
            cd = math.hypot(st.euler.crown_pos[0] - anchor[0], st.euler.crown_pos[1] - anchor[1])
            crown_detaches.append(cd)

        tb = st.titan_boss
        if tb is not None and tb.active and tb.phase in ("rising", "assembled"):
            has_titan = True
            t_pts = [
                tb.torso_center, tb.crown_center,
                tb.shoulder_L, tb.elbow_L, tb.wrist_L,
                tb.shoulder_R, tb.elbow_R, tb.wrist_R,
                tb.staff_p0, tb.staff_p1,
            ] + list(tb.tier_centers)
            for tx, ty in t_pts:
                if not (math.isfinite(tx) and math.isfinite(ty)):
                    titan_nan_count += 1
            if tb.phase == "assembled":
                titan_pelvis_leans.append(float(tb.pelvis_lean_px))
                if prev_titan is not None and prev_titan.phase == "assembled":
                    if tb.staff_active and prev_titan.staff_active:
                        tip_v = math.hypot(
                            tb.staff_p1[0] - prev_titan.staff_p1[0],
                            tb.staff_p1[1] - prev_titan.staff_p1[1],
                        )
                        if tip_v > titan_peak_tip_speed:
                            titan_peak_tip_speed = tip_v
                    is_whip = (
                        tb.staff_active and prev_titan.staff_active
                        and abs(wrap_angle(tb.staff_angle - prev_titan.staff_angle)) >= 0.35
                    )
                    if not is_whip:
                        for attr in ("elbow_L", "wrist_L", "elbow_R", "wrist_R"):
                            p0 = getattr(prev_titan, attr)
                            p1 = getattr(tb, attr)
                            jd = math.hypot(p1[0] - p0[0], p1[1] - p0[1])
                            if jd > titan_non_whip_arm_jump_max:
                                titan_non_whip_arm_jump_max = jd
                                titan_non_whip_arm_jump_at = {"frame": st.frame_idx, "joint": attr, "px": round(jd, 2)}
                if tb.staff_active:
                    if tb.staff_held_L:
                        gd, _ = point_segment_distance(tb.wrist_L, tb.staff_p0, tb.staff_p1)
                        if gd > titan_staff_grip_max:
                            titan_staff_grip_max = gd
                            titan_staff_grip_at = st.frame_idx
                    if tb.staff_held_R:
                        gd, _ = point_segment_distance(tb.wrist_R, tb.staff_p0, tb.staff_p1)
                        if gd > titan_staff_grip_max:
                            titan_staff_grip_max = gd
                            titan_staff_grip_at = st.frame_idx
            prev_titan = tb
        else:
            prev_titan = None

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

    # Strict algebraic conservation checks
    cons_errors = 0
    cons_checked = 0
    if conservation_log:
        for ev in conservation_log:
            fi = int(ev["frame"]) + 3
            if 0 <= fi < len(frames):
                cons_checked += 1
                st = frames[fi]
                exp_h = ev.get("expected_hero_kind")
                exp_e = ev.get("expected_euler_tail")
                if exp_h is not None and (st.sword is None or not st.sword.active or st.sword.kind != exp_h):
                    cons_errors += 1
                if exp_e is not None and (st.euler is None or st.euler.tail_glyph != exp_e):
                    cons_errors += 1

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
    euler_rot_range = (max(euler_rots) - min(euler_rots)) if euler_rots else 0.0
    max_crown = max(crown_detaches) if crown_detaches else 0.0

    if nan_count > 0:
        errors.append(f"nan_count={nan_count}")
    if upside_down > 0:
        errors.append(f"upside_down_glitches={upside_down}")
    if ik_knee_inversions > 0:
        errors.append(f"ik_knee_inversions={ik_knee_inversions}")
    if head_weapon_collisions > 0:
        errors.append(f"head_weapon_collisions={head_weapon_collisions} at frames {head_collision_frames[:6]}")
    if max_grip_err > 2.5:
        errors.append(f"max_grip_hand_error_px={max_grip_err:.2f} (> 2.5) at frame {max_grip_at}")
    if cons_errors > 0:
        errors.append(f"algebraic_conservation_errors={cons_errors}")
    if min_spd < 0.92 or max_spd > 1.15:
        errors.append(f"clip_speed_range=[{min_spd:.2f}, {max_spd:.2f}] outside [0.92, 1.15]")
    if max_slip > 0.5:
        errors.append(f"max_stance_foot_slip_px={max_slip:.3f} (> 0.5)")
    if max_core_jump > 40.0:
        errors.append(f"max_core_jump_px={max_core_jump:.2f} (> 40.0) at {max_core_jump_info}")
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
    if euler_rots and euler_rot_range < 0.80:
        errors.append(f"euler_body_rot_range_rad={euler_rot_range:.2f} (< 0.80)")
    if crown_detaches and max_crown > 62.0:
        errors.append(f"max_crown_detach_px={max_crown:.2f} (> 62.0)")

    # Boss impact physical contact check (zero ghost telepathy hits!)
    boss_impact_gaps: list[float] = []
    if boss_impacts:
        for bi in boss_impacts:
            fi = int(bi["frame"])
            tgt = bi["target"]
            if 0 <= fi < len(frames):
                tb_f = frames[fi].titan_boss
                if tb_f is not None and tb_f.active and tb_f.staff_active:
                    gd, _ = point_segment_distance(tgt, tb_f.staff_p0, tb_f.staff_p1)
                    boss_impact_gaps.append(gd)
                else:
                    boss_impact_gaps.append(999.0)
    titan_impact_gap_max = max(boss_impact_gaps) if boss_impact_gaps else 0.0

    titan_shear_range = (max(titan_pelvis_leans) - min(titan_pelvis_leans)) if titan_pelvis_leans else 0.0
    if has_hero_gear and max_gear_grip_err > 2.5:
        errors.append(f"hero_gear_grip_error_px={max_gear_grip_err:.2f} (> 2.5) at frame {max_gear_grip_at}")
    if has_titan:
        if titan_nan_count > 0:
            errors.append(f"titan_nan_count={titan_nan_count}")
        if titan_non_whip_arm_jump_max > 165.0:
            errors.append(f"titan_non_whip_arm_jump_px={titan_non_whip_arm_jump_max:.2f} (> 165.0) at {titan_non_whip_arm_jump_at}")
        if titan_staff_grip_max > 6.0:
            errors.append(f"titan_staff_grip_error_px={titan_staff_grip_max:.2f} (> 6.0) at frame {titan_staff_grip_at}")
        if titan_pelvis_leans and titan_shear_range < 90.0:
            errors.append(f"titan_spine_shear_range_px={titan_shear_range:.1f} (< 90.0)")
        if titan_peak_tip_speed < 500.0:
            errors.append(f"titan_peak_tip_speed_px_f={titan_peak_tip_speed:.1f} (< 500.0 — mushy slow swing!)")
        if boss_impact_gaps and titan_impact_gap_max > 32.0:
            errors.append(f"titan_impact_gap_max_px={titan_impact_gap_max:.2f} (> 32.0 — ghost impact!)")

    res: dict[str, Any] = {
        "ok": len(errors) == 0,
        "frames": len(frames),
        "clashes_checked": len(clash_gaps),
        "conservation_checked": cons_checked,
        "algebraic_conservation_errors": cons_errors,
        "head_weapon_collisions": head_weapon_collisions,
        "max_grip_hand_error_px": round(max_grip_err, 4),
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
        "euler_body_rot_range_rad": round(euler_rot_range, 2),
        "max_crown_detach_px": round(max_crown, 2),
        "upside_down_glitches": upside_down,
        "nan_count": nan_count,
        "errors": errors,
    }
    if has_hero_gear:
        res["hero_gear_grip_error_px"] = round(max_gear_grip_err, 4)
    if has_titan:
        res["titan_nan_count"] = titan_nan_count
        res["titan_non_whip_arm_jump_px"] = round(titan_non_whip_arm_jump_max, 2)
        res["titan_non_whip_arm_jump_at"] = titan_non_whip_arm_jump_at
        res["titan_peak_tip_speed_px_f"] = round(titan_peak_tip_speed, 1)
        res["titan_staff_grip_error_px"] = round(titan_staff_grip_max, 4)
        res["titan_spine_shear_range_px"] = round(titan_shear_range, 2)
        if boss_impact_gaps:
            res["boss_impacts_checked"] = len(boss_impact_gaps)
            res["titan_impact_gap_max_px"] = round(titan_impact_gap_max, 2)
    return res
