#!/usr/bin/env python3
"""pilot_euler_continuous_30s.py — Jalon 2 (v2): 30-second Continuous Single-Take AvM Film!

ZERO hard camera jump cuts across all 720 frames (30.000 s @ 24 FPS), upgraded with v2
typographic weapons (`+1`, dual `+1`, `+2`), giant `0`/`1` clash cancellations, `e^(iπ)`
`3 -> 2` tail-number spring morphs, sleek proportions, and zero IK pole jumps:
  Act 1 (0.0-5.4 s)   : Foot-locked walk, native 1.0x idle_breathe + think_chin + reach_tap
                        on `1 + 1 = 2`, e^(iπ) spring-tail ambush shatters equation, Astrolabe
                        catches flying `+` & `1` mid-air and forges the typographic `+1` Sword.
  Act 2 (5.4-15.2 s)  : Continuous algebraic sword duel featuring giant `0` clash glyphs,
                        parry-slides, `e^(iπ)` `3 -> 2` tail-number morphs, aerial clash, and
                        dual `+1` catch -> `+1 + +1 = +2` Greatsword heavy cleave (giant `1`)!
  Act 3 (15.2-21.6 s) : Analytical Unit Circle `1 × i × i = −1` whip -> native 1.0x knockdown
                        onto floor -> hands push up -> grab `+1` -> defiant parry + counter!
  Act 4 (21.6-26.8 s) : Sprint slicing `−i`, `π` & `i^(2)` mid-stride -> crouch jump parabolic
                        vault -> aerial finisher slam -> `e^(iπ) + 1 = 0` annihilation!
  Act 5 (26.8-30.0 s) : Continuous reconciliation: walk, native 1.0x reach_tap, e^(iπ) springs
                        upright on tail with happy chirps, Astrolabe upright hands_hips finale.
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path

ROOT = Path("/home/aurel/GAME")
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from avm_cairo_studio.audio_sync import mix_timeline_audio
from avm_cairo_studio.audit_fluidity import audit_timeline
from avm_cairo_studio.cairo_renderer import (
    CairoSceneRenderer,
    EquationVisual,
    UnitCircleState,
)
from avm_cairo_studio.choreographer import SceneChoreographer
from avm_cairo_studio.euler_actor import EulerState
from avm_cairo_studio.export_godot import export_baked_timeline_json
from avm_cairo_studio.kinematics_physics import (
    EULER_BLADE_LEN,
    SWORD_LEN,
    SwordState,
    lerp,
    lerp_angle,
    lerp_v2,
    solve_hero_from_weapon,
)
from avm_cairo_studio.motion_db import (
    CROUCH_HIP_H,
    GUARD_HIP_H,
    STANDING_HIP_H,
    build_or_load_motion_db,
    plan_foot_locked_locomotion,
    play_root_motion_clip,
)

OUT_DIR = ROOT / "captures-cairo-avm"
TARGET_FRAMES = 720  # Exact 30.000 s @ 24 FPS


def _idle_euler_offscreen(x: float, y: float) -> EulerState:
    return EulerState(pos=(x, y), facing=-1.0, alpha=0.0)


def build_pilot_30s(hero_style: str = "astrolabe") -> tuple[SceneChoreographer, list]:
    build_or_load_motion_db(force_rebuild=True)

    sc = SceneChoreographer(ground_y=565.0, fps=24, hero_style=hero_style)
    gy = sc.ground_y

    sc.add_music(0.0, 5.8, "amb_origin_void.ogg", gain=0.26)
    sc.add_music(5.2, 15.6, "amb_duel_pulse.ogg", gain=0.28)
    sc.add_music(15.0, 22.0, "music_boss_tension.ogg", gain=0.27)
    sc.add_music(21.4, 27.0, "music_boss_phase2.ogg", gain=0.29)
    sc.add_music(26.4, 30.2, "amb_origin_void.ogg", gain=0.26)

    # =========================================================================
    # ACT 1 (0.0 -> ~5.3 s) : Walk -> Breathe -> Think -> Tap -> Ambush & Forge `+1` Sword!
    # =========================================================================
    eq_pos = (785.0, 456.0)

    # 1a. Foot-locked walk in
    walk_in, w_steps = plan_foot_locked_locomotion(235.0, 430.0, gy, mode="walk")
    n_walk = len(walk_in)
    for sf in w_steps:
        sc.add_sfx(sf, "foot", 0.44)
    sc._append_chunk(
        walk_in,
        [SwordState(active=False)] * n_walk,
        [_idle_euler_offscreen(1360.0, gy)] * n_walk,
        [(590.0 + i * 1.4, 430.0, 1.02) for i in range(n_walk)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 108.0)] for _ in range(n_walk)],
        stitch_frames=0,
    )

    # 1b. Native 1.0x `idle_breathe` (14f) + `think_chin` (16f)
    hx = sc.hero_track[-1].joints["hip"][0]
    idle_p = play_root_motion_clip("idle_breathe", hx, gy, facing=1.0)[:14]
    sc._append_chunk(
        idle_p,
        [SwordState(active=False)] * len(idle_p),
        [_idle_euler_offscreen(1360.0, gy)] * len(idle_p),
        [(632.0, 432.0, 1.05) for _ in range(len(idle_p))],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 108.0)] for _ in range(len(idle_p))],
        stitch_frames=3,
    )

    hx = sc.hero_track[-1].joints["hip"][0]
    think_p = play_root_motion_clip("think_chin", hx, gy, facing=1.0)
    nt = len(think_p)
    sc._append_chunk(
        think_p,
        [SwordState(active=False)] * nt,
        [_idle_euler_offscreen(1360.0, gy)] * nt,
        [(640.0, 432.0, 1.08) for _ in range(nt)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 108.0)] for _ in range(nt)],
        stitch_frames=3,
    )

    # 1c. Native 1.0x `reach_tap` (21f) while e^(iπ) hops in on its spring-tail + cheeky standoff (14f)
    hx = sc.hero_track[-1].joints["hip"][0]
    reach_p = play_root_motion_clip("reach_tap", hx, gy, facing=1.0)
    nr = len(reach_p)
    base_r = sc.n_frames
    sc.add_sfx(base_r + 2, "rival_appear", 0.72)
    sc.add_sfx(base_r + 14, "chirp", 0.56)
    eulers_r: list[EulerState] = []
    for i in range(nr):
        u = (i + 1) / float(nr)
        hop_ph = (u * 2.0) % 1.0
        arc = 4.0 * hop_ph * (1.0 - hop_ph)
        ex = lerp(1320.0, 895.0, u)
        ey = gy - arc * 66.0
        eulers_r.append(EulerState(
            pos=(ex, ey), facing=-1.0,
            squash_x=1.14 - arc * 0.28, squash_y=0.88 + arc * 0.30,
            lean_rad=-0.18 * arc + 0.12 * (1.0 - arc),
            w_leg=0.80 * arc + 0.15, leg_lift=14.0 * arc,
            alpha=min(1.0, u * 4.5),
            chirp_u=(i - 14) / 10.0 if i >= 14 else -1.0,
        ))
    sc._append_chunk(
        reach_p,
        [SwordState(active=False)] * nr,
        eulers_r,
        [(lerp(640.0, 675.0, i / float(nr)), 432.0, 1.05) for i in range(nr)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 108.0)] for _ in range(nr)],
        stitch_frames=2,
    )

    hx_s = sc.hero_track[-1].joints["hip"][0]
    taunt_h = play_root_motion_clip("idle_breathe", hx_s, gy, facing=1.0)[:14]
    base_taunt = sc.n_frames
    sc.add_sfx(base_taunt + 4, "chirp_hi", 0.62)
    taunt_e: list[EulerState] = []
    for i in range(14):
        hop = abs(math.sin(i * 0.50))
        taunt_e.append(EulerState(
            pos=(lerp(895.0, 865.0, i / 13.0), gy - hop * 24.0), facing=-1.0,
            squash_x=1.0 - hop * 0.12, squash_y=1.0 + hop * 0.14,
            lean_rad=math.sin(i * 0.50) * 0.14, w_leg=hop * 0.65, leg_lift=hop * 10.0,
            chirp_u=(i - 4) / 10.0 if i >= 4 else -1.0,
        ))
    sc._append_chunk(
        taunt_h,
        [SwordState(active=False)] * 14,
        taunt_e,
        [(678.0, 432.0, 1.06) for _ in range(14)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 108.0)] for _ in range(14)],
        stitch_frames=3,
    )

    # 1d. Shatter `1 + 1 = 2` + Astrolabe catches flying `+` & `1` and FORGES typographic `+1` Sword! (30f)
    base_sh = sc.n_frames
    n_sh = 30
    hx0 = sc.hero_track[-1].joints["hip"][0]
    sh_heroes, sh_swords, sh_eulers, sh_cams, sh_eqs = [], [], [], [], []

    sc.add_sfx(base_sh + 3, "formula_snap", 0.90)
    sc.raw_events.append({"frame": base_sh + 3, "type": "clash", "pos": (785.0, 456.0), "power": 0.85})
    sc.raw_events.append({"frame": base_sh + 19, "type": "forge_flash", "pos": (488.0, 478.0)})
    sc.add_sfx(base_sh + 19, "formula_snap", 0.86)
    sc.add_sfx(base_sh + 20, "parry", 0.74)

    tok_init = {
        "1a": (610.0, 456.0),
        "+":  (695.0, 456.0),
        "1b": (785.0, 456.0),
        "=":  (870.0, 456.0),
        "2":  (955.0, 456.0),
    }

    prev_p = sc.hero_track[-1]
    prev_sa = -1.25
    for i in range(n_sh):
        if i < 4:
            u = (i + 1) / 4.0
            ex = lerp(865.0, 795.0, u)
            ey = gy - 4.0 * u * (1.0 - u) * 42.0
            eu = EulerState(
                pos=(ex, ey), facing=-1.0,
                squash_x=lerp(0.86, 1.22, u), squash_y=lerp(1.16, 0.82, u),
                lean_rad=-0.28 * u, whip_bend=0.75 * u, w_leg=0.25 * (1.0 - u),
            )
        else:
            u = (i - 3) / float(n_sh - 4)
            ex = lerp(795.0, 765.0, u)
            arc = 4.0 * u * (1.0 - u) * 30.0
            deploy = max(0.0, min(1.0, (u - 0.35) / 0.35))
            eu = EulerState(
                pos=(ex, gy - arc), facing=-1.0,
                squash_x=lerp(1.22, 1.0, min(1.0, u * 1.5)), squash_y=lerp(0.82, 1.0, min(1.0, u * 1.5)),
                lean_rad=lerp(-0.28, -0.06, u), whip_bend=lerp(0.75, 0.0, u),
                w_arm=deploy, w_leg=0.35 * (1.0 - deploy),
                blade_active=deploy, blade_angle=lerp(-1.30, -2.02, deploy),
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.02,
            )
        sh_eulers.append(eu)

        if i < 19:
            u = i / 18.0
            hx_cur = lerp(hx0, 450.0, u)
            hop = 4.0 * max(0.0, (u - 0.35) / 0.65) * (1.0 - max(0.0, (u - 0.35) / 0.65)) * 36.0 if u > 0.35 else 0.0
            hy_cur = gy - GUARD_HIP_H - 4.0 - hop
            hilt = (hx_cur + lerp(26.0, 38.0, u), hy_cur - lerp(22.0, 32.0, u))
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=(hx_cur - 32.0, gy - hop * 0.60), foot_R=(hx_cur + 28.0, gy - hop * 0.45),
                hilt=hilt, blade_angle=-1.25, spine_lean_rad=lerp(-0.14, 0.22, u), spine_bow=lerp(-0.4, 0.30, u),
                two_handed=True, contact_L=False, contact_R=False, prev_pose=prev_p,
            )
            sw = SwordState(active=False)
        else:
            u = (i - 19) / float(n_sh - 19)
            hx_cur = lerp(450.0, 470.0, u)
            hy_cur = gy - lerp(64.0, GUARD_HIP_H, u)
            hilt = (hx_cur + 36.0, hy_cur - 22.0)
            sa = lerp_angle(-1.45, -1.08, u)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=(428.0, gy), foot_R=(506.0, gy),
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.20, spine_bow=0.22,
                two_handed=True, contact_L=(u >= 0.4), contact_R=(u >= 0.4), prev_pose=prev_p,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_sa, length=SWORD_LEN, kind="+1")
            prev_sa = sa

        prev_p = hp
        sh_heroes.append(hp); sh_swords.append(sw)
        sh_cams.append((lerp(660.0, 620.0, i / float(n_sh)), 432.0, 1.06))

        if i < 3:
            sh_eqs.append([EquationVisual("1 + 1 = 2", eq_pos, 108.0)])
        else:
            dt_sh = (i - 2) / 24.0
            eq_list: list[EquationVisual] = []
            for txt, key, vx, vy, rv in (
                ("1", "1a", -420.0, -320.0, -4.2),
                ("=", "=",  460.0, -280.0,  3.8),
                ("2", "2",  580.0, -360.0,  5.1),
            ):
                p0 = tok_init[key]
                tx = p0[0] + vx * dt_sh
                ty = p0[1] + vy * dt_sh + 740.0 * dt_sh * dt_sh
                al = max(0.0, 1.0 - dt_sh * 1.45)
                if al > 0.02:
                    eq_list.append(EquationVisual(txt, (tx, ty), 102.0, rot_rad=rv * dt_sh, alpha=al))
            if i < 19:
                u_f = (i - 2) / 17.0
                u_e = u_f * u_f * (3.0 - 2.0 * u_f)
                tgt_hilt = (488.0, 478.0)
                p_plus = lerp_v2(tok_init["+"], tgt_hilt, u_e)
                p_plus = (p_plus[0], p_plus[1] - 4.0 * u_f * (1.0 - u_f) * 76.0)
                p_one = lerp_v2(tok_init["1b"], (tgt_hilt[0] + 8.0, tgt_hilt[1] - 42.0), u_e)
                p_one = (p_one[0], p_one[1] - 4.0 * u_f * (1.0 - u_f) * 112.0)
                eq_list.append(EquationVisual("+", p_plus, lerp(102.0, 74.0, u_e), rot_rad=(1.0 - u_e) * 1.8))
                eq_list.append(EquationVisual("1", p_one, lerp(102.0, 96.0, u_e), rot_rad=(1.0 - u_e) * -2.2))
            sh_eqs.append(eq_list)

    sc._append_chunk(sh_heroes, sh_swords, sh_eulers, sh_cams, eqs=sh_eqs, stitch_frames=2)

    # =========================================================================
    # ACT 2 (~5.0 -> 15.2 s) : Continuous Algebraic Duel (`0` clashes, `3->2` tail morph, `+1 + +1 = +2`!)
    # =========================================================================
    sc.add_guard_beat(8, hero_x=470.0, euler_x=765.0, zoom=1.08)
    sc.add_duel_exchange("overhead_cleave", clash_y=450.0, power=0.92, zoom=1.14, n_rec_override=4)
    sc.add_duel_exchange("rapid_thrust", clash_y=462.0, power=0.88, zoom=1.18, n_rec_override=4)
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=458.0, power=0.96, zoom=1.12)

    # e^(iπ) tail-number morph (`3` -> detaches `1` -> `2` spring-leg) + counter exchanges!
    hx, ex = sc.add_euler_number_morph_hop(
        euler_to_x=ex + 60.0, hero_advance_to_x=hx + 78.0,
        from_digit="3", to_digit="2", spawn_flying_one=True, zoom=1.06,
    )
    sc.add_duel_exchange("rising_uppercut", clash_y=432.0, power=0.95, zoom=1.16, euler_tail_glyph="2")
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=452.0, power=1.0, zoom=1.16, euler_tail_glyph="2")

    sc.add_euler_tail_hop_retreat(12, euler_to_x=ex - 20.0, hero_advance_to_x=hx + 60.0, zoom=1.08)
    sc.add_duel_exchange("aerial_clash", clash_y=416.0, power=1.0, zoom=1.14)

    # Dual-wield `+1` & `+1` -> algebraic fusion `+2` Greatsword -> heavy cleave (giant `1`!)
    hx, ex = sc.add_dual_catch_and_plus2_cleave(clash_y=446.0, zoom=1.12, keep_plus2=False)

    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=456.0, power=0.98, zoom=1.12)
    sc.add_euler_tail_hop_retreat(12, euler_to_x=ex + 40.0, hero_advance_to_x=hx + 55.0, zoom=1.08)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=452.0, power=1.0, zoom=1.16)

    # =========================================================================
    # ACT 3 (~15.2 -> 21.6 s) : Unit Circle `1 × i × i = −1` -> 1.0x Knockdown -> Grab + Counter!
    # =========================================================================
    base_uc = sc.n_frames
    uc_ctr = (640.0, 412.0)
    uc_r = 165.0
    n_uc_build = 72
    sc.add_sfx(base_uc + 2, "portal_whoosh", 0.74)
    sc.add_sfx(base_uc + 24, "complex_rot", 0.80)
    sc.add_sfx(base_uc + 60, "complex_rot", 0.94)
    sc.add_sfx(base_uc + 71, "impact_frame", 0.96)
    sc.raw_events.append({"frame": base_uc + 71, "type": "clash", "pos": (475.0, 412.0), "power": 1.0})
    sc.raw_events.append({
        "frame": base_uc + 71, "type": "shock_ring", "pos": (475.0, 412.0),
        "max_r": 210.0, "dur": 0.44, "camera_punch": (-440.0, 95.0, 0.58),
    })

    uc_h, uc_sw, uc_eu, uc_cam, uc_circ, uc_eqs = [], [], [], [], [], []
    hx_start = sc.hero_track[-1].joints["hip"][0]
    ex_start = sc.euler_track[-1].pos[0]
    prev_ra = 0.0
    prev_p = sc.hero_track[-1]
    prev_sa = sc.sword_track[-1].angle if sc.sword_track[-1].active else -1.08

    for i in range(n_uc_build):
        u_pos = min(1.0, i / 16.0)
        hx_c = lerp(hx_start, 465.0, u_pos * u_pos * (3.0 - 2.0 * u_pos))
        ex_c = lerp(ex_start, 935.0, u_pos * u_pos * (3.0 - 2.0 * u_pos))

        draw_p = min(1.0, (i + 1) / 18.0)
        g_alpha = max(0.0, min(0.84, (i - 10) / 14.0 * 0.84))
        if i < 24:
            ra = 0.0
        elif i < 44:
            t1 = (i - 24) / 20.0
            ra = -math.pi * 0.5 * (1.0 - (1.0 - t1) ** 3)
        elif i < 62:
            ra = -math.pi * 0.5
        else:
            t2 = (i - 62) / 10.0
            ra = lerp(-math.pi * 0.5, -math.pi, t2 ** 2.6)

        uc_circ.append(UnitCircleState(
            active=True, center=uc_ctr, radius=uc_r, grid_cell_px=55.0,
            draw_progress=draw_p, grid_alpha=g_alpha,
            radius_angle=ra, prev_radius_angle=prev_ra,
            show_trig=True, show_axes_labels=True, radians_count=3, alpha=1.0,
        ))
        prev_ra = ra

        eq_a = max(0.0, min(1.0, (i - 26) / 10.0))
        uc_eqs.append([EquationVisual("1 × i × i = −1", (640.0, 152.0), 52.0, alpha=eq_a)] if eq_a > 0.01 else [])

        locked = (i >= 18)
        fL = (426.0, gy) if locked else (hx_c - 38.0, gy)
        fR = (500.0, gy) if locked else (hx_c + 34.0, gy)
        br = math.sin(i * 0.25)
        hip = (hx_c, gy - GUARD_HIP_H - br * 2.2)
        hilt = (hx_c + 35.0, hip[1] - 22.0)
        sw_a = -1.08 + br * 0.05
        hp = solve_hero_from_weapon(
            hip=hip, foot_L=fL, foot_R=fR, hilt=hilt, blade_angle=sw_a,
            spine_lean_rad=0.16, spine_bow=0.18, two_handed=True,
            contact_L=locked, contact_R=locked, is_hitstop=(i == n_uc_build - 1),
            prev_pose=prev_p,
        )
        prev_p = hp
        uc_h.append(hp)
        uc_sw.append(SwordState(active=True, hilt=hilt, angle=sw_a, prev_angle=prev_sa, length=SWORD_LEN))
        prev_sa = sw_a

        whip_t = max(0.0, (i - 54) / 17.0)
        esx = 1.0 + 0.22 * math.sin(whip_t * math.pi)
        e_ang = lerp(-1.88, -3.00, whip_t ** 2.2)
        uc_eu.append(EulerState(
            pos=(ex_c, gy), facing=-1.0, squash_x=esx, squash_y=1.0 / esx,
            lean_rad=0.26 * math.sin(whip_t * math.pi) - 0.14,
            whip_bend=-0.65 * (1.0 - whip_t) + 0.75 * whip_t if i >= 54 else 0.0,
            w_arm=1.0, blade_active=1.0, blade_angle=e_ang, blade_len=EULER_BLADE_LEN,
            blade_prev_angle=e_ang,
        ))
        uc_cam.append((640.0, 400.0, lerp(1.02, 0.98, min(1.0, i / 20.0))))

    sc._append_chunk(uc_h, uc_sw, uc_eu, uc_cam, ucs=uc_circ, eqs=uc_eqs, stitch_frames=3)

    # 3b. Native 1.0x `knockdown_prone_rise` (22f = 0.92s!)
    base_kd = sc.n_frames
    kd_poses = play_root_motion_clip("knockdown_prone_rise", start_hip_x=430.0, ground_y=gy, facing=1.0, lock_contacts=False)
    n_kd = len(kd_poses)
    for i in range(n_kd):
        u_kb = min(1.0, i / 8.0)
        shift_x = -115.0 * (1.0 - (1.0 - u_kb) ** 2.2)
        kd_poses[i].joints = {k: (v[0] + shift_x, v[1]) for k, v in kd_poses[i].joints.items()}
        kd_poses[i].contact_L = False
        kd_poses[i].contact_R = False
    sc.add_sfx(base_kd + 6, "land", 0.78)

    kd_sw, kd_eu, kd_cam, kd_uc, kd_eq = [], [], [], [], []
    for i in range(n_kd):
        u_sw = min(1.0, i / 10.0)
        sw_p = lerp_v2((460.0, 465.0), (240.0, gy - 8.0), 1.0 - (1.0 - u_sw) ** 2)
        sw_p = (sw_p[0], sw_p[1] - 4.0 * u_sw * (1.0 - u_sw) * 74.0)
        sw_a = lerp(-1.08, math.pi, u_sw)
        kd_sw.append(SwordState(active=True, hilt=sw_p, angle=sw_a, prev_angle=sw_a, length=SWORD_LEN))
        kd_eu.append(EulerState(
            pos=(935.0, gy - abs(math.sin(i * 0.4)) * 10.0), facing=-1.0,
            squash_x=1.0 - abs(math.sin(i * 0.4)) * 0.08, squash_y=1.0 + abs(math.sin(i * 0.4)) * 0.09,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.12 + math.sin(i * 0.3) * 0.10,
            blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.12,
        ))
        kd_cam.append((585.0, 404.0, 0.99))
        kd_uc.append(UnitCircleState(
            active=True, center=uc_ctr, radius=uc_r, grid_cell_px=55.0,
            draw_progress=1.0, grid_alpha=0.84, radius_angle=-math.pi, prev_radius_angle=-math.pi,
            show_trig=True, show_axes_labels=True, radians_count=3, alpha=1.0,
        ))
        kd_eq.append([EquationVisual("1 × i × i = −1", (640.0, 152.0), 52.0, alpha=1.0)])
    sc._append_chunk(kd_poses, kd_sw, kd_eu, kd_cam, ucs=kd_uc, eqs=kd_eq, stitch_frames=0)

    # 3c. Astrolabe snatches `+1` Sword back off the floor & Unit Circle fades cleanly! (20f)
    base_grab = sc.n_frames
    n_grab = 20
    hx_g0 = sc.hero_track[-1].joints["hip"][0]
    sc.add_sfx(base_grab + 9, "formula_snap", 0.72)
    g_h, g_sw, g_eu, g_cam, g_uc, g_eq = [], [], [], [], [], []
    prev_p = sc.hero_track[-1]
    prev_sa = math.pi
    for i in range(n_grab):
        u = (i + 1) / float(n_grab)
        hx_c = lerp(hx_g0, 270.0, u)
        hy_c = gy - 60.0 + 12.0 * math.sin(u * math.pi)
        if i < 9:
            sw_p = (240.0, gy - 8.0)
            sw_a = math.pi
            hilt_tgt = lerp_v2((hx_c, hy_c - 22.0), sw_p, (i + 1) / 9.0)
        else:
            u2 = (i - 8) / float(n_grab - 8)
            sw_p = lerp_v2((240.0, gy - 8.0), (hx_c + 34.0, hy_c - 22.0), 1.0 - (1.0 - u2) ** 2.5)
            sw_a = lerp_angle(math.pi, -1.20, 1.0 - (1.0 - u2) ** 2.5)
            hilt_tgt = sw_p
        hp = solve_hero_from_weapon(
            hip=(hx_c, hy_c), foot_L=(hx_c - 32.0, gy), foot_R=(hx_c + 32.0, gy),
            hilt=hilt_tgt, blade_angle=sw_a if i >= 9 else -1.5,
            spine_lean_rad=0.22 if i >= 9 else -0.22, spine_bow=0.26,
            two_handed=True, contact_L=False, contact_R=False, prev_pose=prev_p,
        )
        prev_p = hp
        g_h.append(hp)
        g_sw.append(SwordState(active=True, hilt=sw_p, angle=sw_a, prev_angle=prev_sa, length=SWORD_LEN))
        prev_sa = sw_a
        g_eu.append(EulerState(
            pos=(lerp(935.0, 955.0, u), gy), facing=-1.0,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.05, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
        ))
        fade_uc = max(0.0, 1.0 - u * 1.25)
        g_uc.append(UnitCircleState(
            active=(fade_uc > 0.02), center=uc_ctr, radius=uc_r, grid_cell_px=55.0,
            draw_progress=1.0, grid_alpha=0.84, radius_angle=-math.pi, prev_radius_angle=-math.pi,
            alpha=fade_uc,
        ) if fade_uc > 0.02 else None)
        g_eq.append([EquationVisual("1 × i × i = −1", (640.0, 152.0), 52.0, alpha=fade_uc)] if fade_uc > 0.02 else [])
        g_cam.append((lerp(585.0, 610.0, u), lerp(404.0, 428.0, u), lerp(0.99, 1.04, u)))
    sc._append_chunk(g_h, g_sw, g_eu, g_cam, ucs=g_uc, eqs=g_eq, stitch_frames=3)

    # 3d. Defiant close-in parry-slide + rising counter pushing e^(iπ) far right before sprint barrage!
    sc.add_euler_tail_hop_retreat(12, euler_to_x=790.0, hero_advance_to_x=435.0, zoom=1.08)
    sc.add_duel_exchange("parry_slide", clash_y=456.0, power=0.96, zoom=1.14)
    hx_c3, ex_c3 = sc.add_duel_exchange("rising_uppercut", clash_y=436.0, power=0.98, zoom=1.16)
    # Keep hero facing right while e^(iπ) springs far right to x=965 to unleash math projectiles!
    sc.add_guard_beat(8, hero_x=hx_c3, euler_x=min(965.0, ex_c3 + 95.0), zoom=1.04)

    # =========================================================================
    # ACT 4 (~21.4 -> 26.8 s) : Sprint Slicing `−i`, `π`, `i^(2)` -> Parabolic Vault -> `e^(iπ) + 1 = 0`!
    # =========================================================================
    base_sp = sc.n_frames
    hx_sp0 = sc.hero_track[-1].joints["hip"][0]
    sp_poses, sp_steps = plan_foot_locked_locomotion(hx_sp0, 725.0, gy, mode="sprint", armed_angle=-2.15)
    n_sp = len(sp_poses)
    for sf in sp_steps:
        sc.add_sfx(base_sp + sf, "foot", 0.48)

    slice1_f = max(3, int(n_sp * 0.26))
    slice2_f = min(n_sp - 5, max(slice1_f + 5, int(n_sp * 0.54)))
    slice3_f = min(n_sp - 2, max(slice2_f + 5, int(n_sp * 0.82)))
    for sfx_nm, sf in (("strike_1", slice1_f), ("strike_2", slice2_f), ("strike_3", slice3_f)):
        sc.add_sfx(base_sp + sf - 1, sfx_nm, 0.85)
        sc.add_sfx(base_sp + sf, "parry", 0.89)

    sp_h, sp_sw, sp_eu, sp_cam, sp_eq = [], [], [], [], []
    prev_sa = sc.sword_track[-1].angle if sc.sword_track[-1].active else -2.15
    prev_p = sc.hero_track[-1]
    slice_set = (slice1_f, slice2_f, slice3_f)

    for i in range(n_sp):
        u = i / float(max(1, n_sp - 1))
        hp_base = sp_poses[i]
        hx_c, hy_c = hp_base.joints["hip"]

        in_sl = any(sf - 1 <= i <= sf + 1 for sf in slice_set)
        if any(i == sf - 1 for sf in slice_set):
            sa = -1.10
            hilt = (hx_c + 34.0, hy_c - 26.0)
            sm = True
        elif any(i == sf for sf in slice_set):
            sa = 0.20
            hilt = (hx_c + 44.0, hy_c - 14.0)
            sm = True
            sc.raw_events.append({
                "frame": base_sp + i, "type": "clash", "pos": (hilt[0] + 84.0, hilt[1] + 12.0), "power": 0.78
            })
        elif any(i == sf + 1 for sf in slice_set):
            sa = 0.34
            hilt = (hx_c + 38.0, hy_c - 12.0)
            sm = False
        else:
            sa = -2.12
            ax, ay = math.cos(sa), math.sin(sa)
            hr = hp_base.joints["hand_R"]
            hilt = (hr[0] - ax * 4.5, hr[1] - ay * 4.5)
            sm = False

        if in_sl:
            hp_cur = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=hp_base.joints["foot_L"], foot_R=hp_base.joints["foot_R"],
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.42, spine_bow=0.72,
                two_handed=True, contact_L=hp_base.contact_L, contact_R=hp_base.contact_R,
                prev_pose=prev_p,
            )
        else:
            hp_cur = hp_base

        prev_p = hp_cur
        sp_h.append(hp_cur)
        sp_sw.append(SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_sa, length=SWORD_LEN, smear_active=sm))
        prev_sa = sa

        th = max(
            max(0.0, 1.0 - abs(i - 2) / 3.5),
            max(0.0, 1.0 - abs(i - (slice1_f + 1)) / 3.5),
            max(0.0, 1.0 - abs(i - (slice2_f + 1)) / 3.5),
        )
        esx = 1.0 + 0.22 * th
        sp_eu.append(EulerState(
            pos=(965.0, gy), facing=-1.0, squash_x=esx, squash_y=1.0 / esx,
            lean_rad=-0.22 * th, whip_bend=0.72 * th,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.82 if th > 0.3 else -2.04,
            blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.04,
        ))
        sp_cam.append((lerp(625.0, 795.0, u), 430.0, lerp(1.04, 1.12, u)))

        eq_l: list[EquationVisual] = []
        for sym, f_start, f_end, y0, y1, r0, r1 in (
            ("−i", 1, slice1_f, 464.0, 458.0, -0.22, 0.24),
            ("π", slice1_f, slice2_f, 444.0, 452.0, 0.20, -0.24),
            ("i^(2)", slice2_f, slice3_f, 454.0, 448.0, -0.18, 0.20),
        ):
            if f_start <= i <= f_end:
                tt = (i - f_start) / float(max(1, f_end - f_start))
                tgt_x = sp_poses[f_end].joints["hip"][0] + 124.0
                p = lerp_v2((925.0, y0), (tgt_x, y1), tt)
                eq_l.append(EquationVisual(sym, p, 80.0, rot_rad=lerp(r0, r1, tt)))
        sp_eq.append(eq_l)

    sc._append_chunk(sp_h, sp_sw, sp_eu, sp_cam, eqs=sp_eq, stitch_frames=2)

    # 4a2. Final close-quarters clash before the parabolic aerial finisher (3f stitch for smooth sprint->coil)
    sc.add_duel_exchange("overhead_cleave", clash_y=448.0, power=0.96, zoom=1.16, stitch_frames=3, n_rec_override=4)

    # 4b. Crouch Anticipation (4f) -> Parabolic Vault (15f) -> Overhead Finisher Slam -> `e^(iπ) + 1 = 0`!
    base_fin = sc.n_frames
    n_crouch, n_air, n_slam_snap, n_slam_hs, n_settle = 4, 15, 3, 3, 27
    n_fin = n_crouch + n_air + n_slam_snap + n_slam_hs + n_settle
    impact_i = n_crouch + n_air + n_slam_snap - 1

    sc.add_sfx(base_fin + n_crouch, "jump", 0.78)
    sc.add_sfx(base_fin + impact_i - 1, "strike_3", 0.94)
    sc.add_sfx(base_fin + impact_i, "impact_frame", 0.98)
    sc.add_sfx(base_fin + impact_i + 1, "annihilation_zero", 0.98)
    sc.add_sfx(base_fin + impact_i + 16, "chapter_chime", 0.72)

    sc.raw_events.append({
        "frame": base_fin + impact_i, "type": "clash", "pos": (905.0, 470.0), "power": 1.15, "clash_glyph": "0"
    })
    sc.raw_events.append({
        "frame": base_fin + impact_i, "type": "shock_ring", "pos": (905.0, 470.0),
        "max_r": 295.0, "dur": 0.76, "color": (1.0, 1.0, 1.0),
        "camera_punch": (500.0, -120.0, 0.72),
    })
    sc.raw_events.append({
        "frame": base_fin + impact_i + 1, "type": "shock_ring", "pos": (905.0, 470.0),
        "max_r": 225.0, "dur": 0.66, "color": (0.95, 0.82, 0.61),
    })

    fh, fsw, feu, fcam, feq = [], [], [], [], []
    hx_f0 = sc.hero_track[-1].joints["hip"][0]
    fL_crouch = (hx_f0 - 30.0, gy)
    fR_crouch = (hx_f0 + 30.0, gy)
    prev_fa = sc.sword_track[-1].angle if sc.sword_track[-1].active else -1.85
    prev_p = sc.hero_track[-1]
    crouch_end_hilt = (hx_f0 + 22.0, gy - CROUCH_HIP_H - 18.0)
    air_end_hip = (772.0, gy - 68.0)
    air_end_hilt = (786.0, gy - 110.0)

    for i in range(n_fin):
        if i < n_crouch:
            u = (i + 1) / float(n_crouch)
            hx_c, hy_c = hx_f0, gy - lerp(GUARD_HIP_H, CROUCH_HIP_H, u)
            hilt = (hx_c + 22.0, hy_c - 18.0)
            sa = lerp_angle(prev_fa, -2.15, 0.50)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=fL_crouch, foot_R=fR_crouch,
                hilt=hilt, blade_angle=sa, spine_lean_rad=lerp(0.16, 0.34, u), spine_bow=lerp(0.16, 0.52, u),
                two_handed=True, contact_L=True, contact_R=True, prev_pose=prev_p,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN)
            eu = EulerState(pos=(955.0, gy), facing=-1.0, w_arm=1.0, blade_active=1.0, blade_angle=-2.05, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05)
        elif i < n_crouch + n_air:
            u = (i - n_crouch + 1) / float(n_air)
            hx_c = lerp(hx_f0, air_end_hip[0], u)
            # Continuous parabolic vault starting seamlessly from CROUCH_HIP_H -> apex -> air_end_hip!
            hy_c = gy - lerp(CROUCH_HIP_H, 68.0, u) - (math.sin(u * math.pi) ** 1.15) * 128.0
            u_pose = min(1.0, u * 2.2)
            sa = lerp_angle(-2.15, -2.42, u)
            hilt = (hx_c + lerp(22.0, 14.0, u_pose), hy_c - lerp(18.0, 42.0, u_pose))
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c),
                foot_L=(hx_c - lerp(30.0, 26.0, u_pose), min(gy, hy_c + 44.0)),
                foot_R=(hx_c + lerp(30.0, 20.0, u_pose), min(gy, hy_c + 38.0)),
                hilt=hilt, blade_angle=sa,
                spine_lean_rad=lerp(0.34, -0.10, u_pose),
                spine_bow=lerp(0.52, -0.52, u_pose),
                two_handed=True, contact_L=False, contact_R=False, prev_pose=prev_p,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN)
            eu = EulerState(
                pos=(lerp(955.0, 940.0, u), gy), facing=-1.0,
                squash_x=1.0 - 0.12 * u, squash_y=1.0 + 0.14 * u,
                lean_rad=-0.16, w_arm=1.0, blade_active=1.0, blade_angle=lerp(-2.05, -2.52, u),
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
            )
        elif i < n_crouch + n_air + n_slam_snap:
            si = i - (n_crouch + n_air)
            p = (0.28, 0.66, 1.0)[si]
            hx_c = lerp(air_end_hip[0], 790.0, p)
            hy_c = lerp(air_end_hip[1], gy - 54.0, p)
            sa = lerp_angle(-2.42, 0.16, p)
            hilt = lerp_v2(air_end_hilt, (790.0 + 44.0, gy - 54.0 - 16.0), p)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c),
                foot_L=lerp_v2((air_end_hip[0] - 26.0, air_end_hip[1] + 44.0), (790.0 - 38.0, gy), p),
                foot_R=lerp_v2((air_end_hip[0] + 20.0, air_end_hip[1] + 38.0), (790.0 + 40.0, gy), p),
                hilt=hilt, blade_angle=sa, spine_lean_rad=lerp(-0.10, 0.44, p), spine_bow=lerp(-0.52, 0.72, p),
                two_handed=True, contact_L=(si == n_slam_snap - 1), contact_R=(si == n_slam_snap - 1), prev_pose=prev_p,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN, smear_active=True)
            eu = EulerState(
                pos=(940.0, gy), facing=-1.0, squash_x=lerp(0.92, 1.22, p), squash_y=lerp(1.10, 0.82, p),
                lean_rad=0.38 * p, whip_bend=-0.85 * p, w_arm=1.0 - p * 0.4,
                blade_active=1.0 - p * 0.5, blade_angle=-2.52, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.52,
            )
        elif i < n_crouch + n_air + n_slam_snap + n_slam_hs:
            trem = 1.6 if (i % 2 == 0) else -1.6
            hx_c, hy_c = 790.0 + trem * 0.45, gy - 54.0
            sa = 0.16
            hilt = (hx_c + 44.0, hy_c - 16.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(752.0, gy), foot_R=(830.0, gy),
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.44, spine_bow=0.72,
                two_handed=True, contact_L=True, contact_R=True, is_hitstop=True, prev_pose=prev_p,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=sa, length=SWORD_LEN, smear_active=False)
            eu = EulerState(
                pos=(940.0 - trem, gy), facing=-1.0, squash_x=1.22, squash_y=0.82,
                lean_rad=0.38, whip_bend=-0.85, w_arm=0.3, blade_active=0.35, blade_angle=-2.52,
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.52,
            )
        else:
            u = (i - (n_crouch + n_air + n_slam_snap + n_slam_hs) + 1) / float(n_settle)
            u_e = 1.0 - (1.0 - u) ** 2.2
            hx_c = lerp(790.0, 705.0, u_e)
            hy_c = gy - lerp(54.0, STANDING_HIP_H, u_e)
            sw_fade = max(0.0, 1.0 - u * 4.0)
            hilt = (hx_c + lerp(44.0, 22.0, u_e), hy_c - 16.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(hx_c - 24.0, gy), foot_R=(hx_c + 24.0, gy),
                hilt=hilt, blade_angle=0.16, spine_lean_rad=lerp(0.44, 0.08, u_e), spine_bow=lerp(0.72, 0.05, u_e),
                two_handed=(sw_fade > 0.05), contact_L=False, contact_R=False, prev_pose=prev_p,
            )
            sw = SwordState(active=(sw_fade > 0.02), hilt=hilt, angle=0.16, prev_angle=0.16, length=SWORD_LEN, alpha=sw_fade)
            u_t = min(1.0, u * 1.8)
            eu = EulerState(
                pos=(lerp(940.0, 995.0, u_t), gy - 4.0 * u_t * (1.0 - u_t) * 42.0), facing=-1.0,
                squash_x=lerp(1.22, 1.12, u_t), squash_y=lerp(0.82, 0.88, u_t),
                body_rot=lerp(0.0, 0.78, u_t),
            )

        prev_p = hp
        fh.append(hp); fsw.append(sw); feu.append(eu)
        prev_fa = sw.angle if sw.active else prev_fa

        if i >= impact_i:
            u_id = min(1.0, (i - impact_i + 1) / 10.0)
            sc_id = lerp(0.35, 1.0, min(1.0, u_id * 1.6)) * (1.0 + 0.14 * math.sin(u_id * math.pi) * (1.0 - u_id * 0.5) if u_id < 1.0 else 1.0)
            feq.append([EquationVisual("e^(iπ) + 1 = 0", (835.0, 255.0), 102.0, scale=sc_id, alpha=min(1.0, u_id * 2.5))])
        else:
            feq.append([])

        fcam.append((
            lerp(785.0, 835.0, min(1.0, i / 24.0)),
            lerp(430.0, 404.0, max(0.0, (i - impact_i) / 22.0)),
            lerp(1.12, 1.22, min(1.0, i / float(impact_i))) if i <= impact_i else lerp(1.22, 0.98, min(1.0, (i - impact_i) / 22.0)),
        ))

    sc._append_chunk(fh, fsw, feu, fcam, eqs=feq, stitch_frames=2)

    # =========================================================================
    # ACT 5 (~26.5 -> 30.0 s) : Crisp Continuous Reconciliation Finale!
    # =========================================================================
    base_w2 = sc.n_frames
    w2_poses, w2_steps = plan_foot_locked_locomotion(705.0, 845.0, gy, mode="walk")
    nw2 = len(w2_poses)
    for sf in w2_steps:
        sc.add_sfx(base_w2 + sf, "foot", 0.38)
    sc._append_chunk(
        w2_poses,
        [SwordState(active=False)] * nw2,
        [EulerState(pos=(995.0, gy), facing=-1.0, squash_x=1.12, squash_y=0.88, body_rot=0.78)] * nw2,
        [(845.0, 406.0, 1.00) for _ in range(nw2)],
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (835.0, 255.0), 102.0)] for _ in range(nw2)],
        stitch_frames=3,
    )

    base_t = sc.n_frames
    hx_t = sc.hero_track[-1].joints["hip"][0]
    tap2 = play_root_motion_clip("reach_tap", hx_t, gy, facing=1.0)
    nt2 = len(tap2)
    sc.add_sfx(base_t + 10, "chirp", 0.62)
    eu_t2: list[EulerState] = []
    for i in range(nt2):
        u = max(0.0, (i - 7) / float(nt2 - 7))
        arc = 4.0 * u * (1.0 - u) * 34.0
        eu_t2.append(EulerState(
            pos=(995.0, gy - arc), facing=-1.0,
            squash_x=lerp(1.12, 1.0, u), squash_y=lerp(0.88, 1.0, u),
            body_rot=lerp(0.78, 0.0, u),
            w_leg=0.80 * math.sin(u * math.pi), leg_lift=12.0 * math.sin(u * math.pi),
            chirp_u=(i - 10) / 14.0 if i >= 10 else -1.0,
        ))
    sc._append_chunk(
        tap2,
        [SwordState(active=False)] * nt2,
        eu_t2,
        [(870.0, 408.0, 1.04) for _ in range(nt2)],
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (835.0, 255.0), 102.0)] for _ in range(nt2)],
        stitch_frames=3,
    )

    rem = max(24, TARGET_FRAMES - sc.n_frames)
    loops_hh = (rem // 24) + 2
    hx_end = sc.hero_track[-1].joints["hip"][0]
    hh_poses = play_root_motion_clip("hands_hips", hx_end, gy, facing=1.0, loops=loops_hh)[:rem]
    base_hh = sc.n_frames
    sc.add_sfx(base_hh + 4, "chirp_hi", 0.68)
    sc.add_sfx(base_hh + 20, "chapter_chime", 0.78)

    eu_end, cam_end = [], []
    for i in range(rem):
        u = i / float(max(1, rem - 1))
        hop = abs(math.sin(i * 0.28)) * (1.0 - 0.50 * u)
        eu_end.append(EulerState(
            pos=(995.0, gy - hop * 24.0), facing=-1.0,
            squash_x=1.0 - hop * 0.12, squash_y=1.0 + hop * 0.14,
            lean_rad=math.sin(i * 0.28) * 0.09,
            w_leg=hop * 0.70, leg_lift=hop * 9.0,
            chirp_u=(i - 4) / 16.0 if 4 <= i <= 20 else -1.0,
        ))
        cam_end.append((lerp(870.0, 855.0, u), lerp(408.0, 392.0, u), lerp(1.04, 0.90, u)))

    sc._append_chunk(
        hh_poses,
        [SwordState(active=False)] * rem,
        eu_end,
        cam_end,
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (835.0, 255.0), 102.0)] for _ in range(rem)],
        stitch_frames=3,
    )

    print(f"Total unclipped frames built: {sc.n_frames} (target {TARGET_FRAMES}, Act 5 hands_hips={rem}f = {rem/24:.2f}s)")
    frames = sc.finalize_frames()[:TARGET_FRAMES]
    return sc, frames


def main() -> int:
    sc, frames = build_pilot_30s("astrolabe")
    audit = audit_timeline(frames, sc.clash_log)
    print("=== PILOT 30S CONTINUOUS FLUIDITY AUDIT ===")
    print(json.dumps(audit, indent=2))

    wav_path = OUT_DIR / "pilot_euler_continuous_30s_audio.wav"
    audio_res = mix_timeline_audio(len(frames), 24.0, sc.audio_cues, sc.music_segments, wav_path)
    print("=== PILOT 30S AUDIO ===")
    print(json.dumps(audio_res, indent=2))

    mp4_path = OUT_DIR / "pilot_euler_continuous_30s.mp4"
    renderer = CairoSceneRenderer()
    ren_res = renderer.render_to_mp4(frames, mp4_path, audio_wav=wav_path)
    print("=== PILOT 30S RENDER ===")
    print(json.dumps(ren_res, indent=2))

    export_res = export_baked_timeline_json(
        frames, sc.audio_cues, OUT_DIR / "pilot_euler_continuous_30s_godot_baked.json", fps=24
    )
    print("=== GODOT EXPORT CHECK ===")
    print(json.dumps(export_res, indent=2))

    if not audit["ok"] or not audio_res["ok"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
