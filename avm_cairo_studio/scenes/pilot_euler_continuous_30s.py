#!/usr/bin/env python3
"""pilot_euler_continuous_30s.py — Jalon 2: 30-second Continuous Single-Take AvM Film!

ZERO hard camera jump cuts across all 720 frames (30.000 s @ 24 FPS), paced crisply from
00:00 to 00:30 with zero dead time:
  Act 1 (0.0-5.4 s)   : Foot-locked walk, native 1.0x idle_breathe + think_chin + reach_tap
                        on `1 + 1 = 2`, e^(iπ) spring-tail ambush shatters equation, Astrolabe
                        catches flying `+` & `1` mid-air and forges the physical `+1` Sword.
  Act 2 (5.4-14.6 s)  : Full 10-exchange continuous sword duel (+1 Sword vs Bezier e^(iπ))
                        with parry-slides, tail-hop chases, rising uppercuts, duck-spin & aerial!
  Act 3 (14.6-21.2 s) : Analytical Unit Circle `1 × i × i = −1` whip -> native 1.0x knockdown
                        onto floor -> hands push up -> grab `+1` -> defiant parry + counter!
  Act 4 (21.2-26.6 s) : Sprint slicing `−i`, `π` & `i²` mid-stride -> crouch jump Newtonian
                        parabola -> aerial finisher slam -> `e^(iπ) + 1 = 0` annihilation!
  Act 5 (26.6-30.0 s) : Continuous reconciliation: walk, native 1.0x reach_tap, e^(iπ) springs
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
    lerp_v2,
    solve_hero_from_weapon,
)
from avm_cairo_studio.motion_db import (
    HeroPose,
    build_or_load_motion_db,
    plan_foot_locked_locomotion,
    play_root_motion_clip,
)

OUT_DIR = ROOT / "captures-cairo-avm"
TARGET_FRAMES = 720  # Exact 30.000 s @ 24 FPS


def _idle_euler_offscreen(x: float, y: float) -> EulerState:
    return EulerState(pos=(x, y), facing=-1.0, alpha=0.0)


def build_pilot_30s(hero_style: str = "astrolabe") -> tuple[SceneChoreographer, list]:
    # Rebuild clip cache so updated think_chin / contact locks are always fresh
    build_or_load_motion_db(force_rebuild=True)

    sc = SceneChoreographer(ground_y=565.0, fps=24, hero_style=hero_style)
    gy = sc.ground_y

    sc.add_music(0.0, 5.8, "amb_origin_void.ogg", gain=0.26)
    sc.add_music(5.2, 15.0, "amb_duel_pulse.ogg", gain=0.28)
    sc.add_music(14.4, 21.6, "music_boss_tension.ogg", gain=0.27)
    sc.add_music(21.0, 26.8, "music_boss_phase2.ogg", gain=0.29)
    sc.add_music(26.2, 30.2, "amb_origin_void.ogg", gain=0.26)

    # =========================================================================
    # ACT 1 (0.0 -> ~5.4 s, ~130 f) : Walk -> Breathe -> Think -> Tap -> Ambush & Mid-Air Forge!
    # =========================================================================
    eq_pos = (795.0, 442.0)

    # 1a. Foot-locked walk in (210 -> 425, ~30f)
    walk_in, w_steps = plan_foot_locked_locomotion(210.0, 425.0, gy, mode="walk")
    n_walk = len(walk_in)
    for sf in w_steps:
        sc.add_sfx(sf, "foot", 0.44)
    sc._append_chunk(
        walk_in,
        [SwordState(active=False)] * n_walk,
        [_idle_euler_offscreen(1380.0, gy)] * n_walk,
        [(585.0 + i * 1.4, 422.0, 1.00) for i in range(n_walk)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 124.0)] for _ in range(n_walk)],
        stitch_frames=0,
    )

    # 1b. Native 1.0x `idle_breathe` (16f) + `think_chin` (16f) — curious discovery beat!
    hx = sc.hero_track[-1].joints["hip"][0]
    idle_p = play_root_motion_clip("idle_breathe", hx, gy, facing=1.0)[:16]
    sc._append_chunk(
        idle_p,
        [SwordState(active=False)] * len(idle_p),
        [_idle_euler_offscreen(1380.0, gy)] * len(idle_p),
        [(630.0, 424.0, 1.04) for _ in range(len(idle_p))],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 124.0)] for _ in range(len(idle_p))],
        stitch_frames=3,
    )

    hx = sc.hero_track[-1].joints["hip"][0]
    think_p = play_root_motion_clip("think_chin", hx, gy, facing=1.0)
    nt = len(think_p)
    sc._append_chunk(
        think_p,
        [SwordState(active=False)] * nt,
        [_idle_euler_offscreen(1380.0, gy)] * nt,
        [(638.0, 424.0, 1.07) for _ in range(nt)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 124.0)] for _ in range(nt)],
        stitch_frames=3,
    )

    # 1c. Native 1.0x `reach_tap` (21f) while e^(iπ) hops in on its spring-tail + 16f cheeky taunt standoff!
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
        ex = lerp(1360.0, 915.0, u)
        ey = gy - arc * 74.0
        eulers_r.append(EulerState(
            pos=(ex, ey), facing=-1.0,
            squash_x=1.20 - arc * 0.38, squash_y=0.82 + arc * 0.42,
            lean_rad=-0.20 * arc + 0.14 * (1.0 - arc),
            w_leg=0.85 * arc + 0.15, leg_lift=16.0 * arc,
            alpha=min(1.0, u * 4.5),
            chirp_u=(i - 14) / 10.0 if i >= 14 else -1.0,
        ))
    sc._append_chunk(
        reach_p,
        [SwordState(active=False)] * nr,
        eulers_r,
        [(lerp(638.0, 680.0, i / float(nr)), 424.0, 1.04) for i in range(nr)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 124.0)] for _ in range(nr)],
        stitch_frames=2,
    )

    # 1c2. Cheeky 18f standoff: e^(iπ) bounces playfully & chirps high before lunging at 1+1=2!
    hx_s = sc.hero_track[-1].joints["hip"][0]
    taunt_h = play_root_motion_clip("idle_breathe", hx_s, gy, facing=1.0)[:18]
    base_taunt = sc.n_frames
    sc.add_sfx(base_taunt + 5, "chirp_hi", 0.62)
    taunt_e: list[EulerState] = []
    for i in range(18):
        hop = abs(math.sin(i * 0.45))
        taunt_e.append(EulerState(
            pos=(lerp(915.0, 885.0, i / 17.0), gy - hop * 28.0), facing=-1.0,
            squash_x=1.0 - hop * 0.14, squash_y=1.0 + hop * 0.16,
            lean_rad=math.sin(i * 0.45) * 0.16, w_leg=hop * 0.7, leg_lift=hop * 12.0,
            chirp_u=(i - 5) / 12.0 if i >= 5 else -1.0,
        ))
    sc._append_chunk(
        taunt_h,
        [SwordState(active=False)] * 18,
        taunt_e,
        [(682.0, 424.0, 1.06) for _ in range(18)],
        eqs=[[EquationVisual("1 + 1 = 2", eq_pos, 124.0)] for _ in range(18)],
        stitch_frames=3,
    )

    # 1d. Shatter `1 + 1 = 2` + Astrolabe catches flying `+` & `1` mid-air and FORGES the `+1` Sword! (32f)
    base_sh = sc.n_frames
    n_sh = 32
    hx0 = sc.hero_track[-1].joints["hip"][0]
    sh_heroes, sh_swords, sh_eulers, sh_cams, sh_eqs = [], [], [], [], []

    sc.add_sfx(base_sh + 3, "formula_snap", 0.90)
    sc.raw_events.append({"frame": base_sh + 3, "type": "clash", "pos": (800.0, 442.0), "power": 0.85})
    sc.raw_events.append({"frame": base_sh + 20, "type": "forge_flash", "pos": (468.0, 448.0)})
    sc.add_sfx(base_sh + 20, "formula_snap", 0.86)
    sc.add_sfx(base_sh + 21, "parry", 0.74)

    tok_init = {
        "1a": (595.0, 442.0),
        "+":  (695.0, 442.0),
        "1b": (795.0, 442.0),
        "=":  (895.0, 442.0),
        "2":  (995.0, 442.0),
    }

    for i in range(n_sh):
        if i < 4:
            u = (i + 1) / 4.0
            ex = lerp(885.0, 815.0, u)
            ey = gy - 4.0 * u * (1.0 - u) * 48.0
            eu = EulerState(
                pos=(ex, ey), facing=-1.0,
                squash_x=lerp(0.82, 1.44, u), squash_y=lerp(1.22, 0.70, u),
                lean_rad=-0.32 * u, whip_bend=0.85 * u, w_leg=0.3 * (1.0 - u),
            )
        else:
            u = (i - 3) / float(n_sh - 4)
            ex = lerp(815.0, 795.0, u)
            arc = 4.0 * u * (1.0 - u) * 34.0
            deploy = max(0.0, min(1.0, (u - 0.35) / 0.35))
            eu = EulerState(
                pos=(ex, gy - arc), facing=-1.0,
                squash_x=lerp(1.44, 1.0, min(1.0, u * 1.5)), squash_y=lerp(0.70, 1.0, min(1.0, u * 1.5)),
                lean_rad=lerp(-0.32, -0.08, u), whip_bend=lerp(0.85, 0.0, u),
                w_arm=deploy, w_leg=0.4 * (1.0 - deploy),
                blade_active=deploy, blade_angle=lerp(-1.25, -1.96, deploy),
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-1.96,
            )
        sh_eulers.append(eu)

        if i < 20:
            u = i / 19.0
            hx_cur = lerp(hx0, 430.0, u)
            hop = 4.0 * max(0.0, (u - 0.35) / 0.65) * (1.0 - max(0.0, (u - 0.35) / 0.65)) * 44.0 if u > 0.35 else 0.0
            hy_cur = gy - 76.0 - hop
            hilt = (hx_cur + lerp(32.0, 48.0, u), hy_cur - lerp(28.0, 42.0, u))
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=(hx_cur - 34.0, gy - hop * 0.65), foot_R=(hx_cur + 32.0, gy - hop * 0.50),
                hilt=hilt, blade_angle=-1.25, spine_lean_rad=lerp(-0.18, 0.24, u), spine_bow=lerp(-0.5, 0.35, u),
                two_handed=True, contact_L=False, contact_R=False,
            )
            sw = SwordState(active=False)
        else:
            u = (i - 20) / float(n_sh - 20)
            hx_cur = lerp(430.0, 455.0, u)
            hy_cur = gy - lerp(86.0, 74.0, u)
            hilt = (hx_cur + 46.0, hy_cur - 26.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=(415.0, gy), foot_R=(493.0, gy),
                hilt=hilt, blade_angle=lerp(-1.55, -1.12, u), spine_lean_rad=0.22, spine_bow=0.25,
                two_handed=True, contact_L=(u >= 0.4), contact_R=(u >= 0.4),
            )
            sw = SwordState(active=True, hilt=hilt, angle=lerp(-1.55, -1.12, u), prev_angle=-1.55, length=SWORD_LEN)

        sh_heroes.append(hp); sh_swords.append(sw)
        sh_cams.append((lerp(665.0, 625.0, i / float(n_sh)), 424.0, 1.06))

        if i < 3:
            sh_eqs.append([EquationVisual("1 + 1 = 2", eq_pos, 124.0)])
        else:
            dt_sh = (i - 2) / 24.0
            eq_list: list[EquationVisual] = []
            for txt, key, vx, vy, rv in (
                ("1", "1a", -440.0, -340.0, -4.2),
                ("=", "=",  480.0, -300.0,  3.8),
                ("2", "2",  620.0, -380.0,  5.1),
            ):
                p0 = tok_init[key]
                tx = p0[0] + vx * dt_sh
                ty = p0[1] + vy * dt_sh + 760.0 * dt_sh * dt_sh
                al = max(0.0, 1.0 - dt_sh * 1.45)
                if al > 0.02:
                    eq_list.append(EquationVisual(txt, (tx, ty), 118.0, rot_rad=rv * dt_sh, alpha=al))
            if i < 20:
                u_f = (i - 2) / 18.0
                u_e = u_f * u_f * (3.0 - 2.0 * u_f)
                tgt_hilt = (468.0, 448.0)
                p_plus = lerp_v2(tok_init["+"], tgt_hilt, u_e)
                p_plus = (p_plus[0], p_plus[1] - 4.0 * u_f * (1.0 - u_f) * 85.0)
                p_one = lerp_v2(tok_init["1b"], (tgt_hilt[0] + 10.0, tgt_hilt[1] - 48.0), u_e)
                p_one = (p_one[0], p_one[1] - 4.0 * u_f * (1.0 - u_f) * 125.0)
                eq_list.append(EquationVisual("+", p_plus, lerp(118.0, 86.0, u_e), rot_rad=(1.0 - u_e) * 1.8))
                eq_list.append(EquationVisual("1", p_one, lerp(118.0, 112.0, u_e), rot_rad=(1.0 - u_e) * -2.2))
            sh_eqs.append(eq_list)

    sc._append_chunk(sh_heroes, sh_swords, sh_eulers, sh_cams, eqs=sh_eqs, stitch_frames=2)

    # =========================================================================
    # ACT 2 (~5.0 -> 14.5 s, ~228 f) : Full 10-Exchange Continuous Alan Becker Sword Duel!
    # =========================================================================
    sc.add_guard_beat(10, hero_x=455.0, euler_x=795.0, zoom=1.08)
    sc.add_duel_exchange("overhead_cleave", clash_y=432.0, power=0.92, zoom=1.16)
    sc.add_duel_exchange("rapid_thrust", clash_y=446.0, power=0.88, zoom=1.20)
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=440.0, power=0.96, zoom=1.14)
    sc.add_euler_tail_hop_retreat(14, euler_to_x=ex + 70.0, hero_advance_to_x=hx + 90.0, zoom=1.06)
    sc.add_duel_exchange("rising_uppercut", clash_y=418.0, power=0.95, zoom=1.18)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=436.0, power=1.0, zoom=1.18)
    sc.add_euler_tail_hop_retreat(14, euler_to_x=ex - 25.0, hero_advance_to_x=hx + 65.0, zoom=1.08)
    sc.add_duel_exchange("aerial_clash", clash_y=412.0, power=1.0, zoom=1.16)
    sc.add_duel_exchange("rapid_thrust", clash_y=442.0, power=0.92, zoom=1.20)
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=438.0, power=0.98, zoom=1.14)
    sc.add_euler_tail_hop_retreat(14, euler_to_x=ex + 45.0, hero_advance_to_x=hx + 60.0, zoom=1.08)
    sc.add_duel_exchange("overhead_cleave", clash_y=430.0, power=0.95, zoom=1.16)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=434.0, power=1.0, zoom=1.18)

    # =========================================================================
    # ACT 3 (~14.5 -> 21.2 s, ~160 f) : Unit Circle `1 × i × i = −1` -> 1.0x Knockdown -> Grab + Counter!
    # =========================================================================
    base_uc = sc.n_frames
    uc_ctr = (640.0, 400.0)
    uc_r = 180.0
    n_uc_build = 76
    sc.add_sfx(base_uc + 2, "portal_whoosh", 0.74)
    sc.add_sfx(base_uc + 26, "complex_rot", 0.80)
    sc.add_sfx(base_uc + 64, "complex_rot", 0.94)
    sc.add_sfx(base_uc + 75, "impact_frame", 0.96)
    sc.raw_events.append({"frame": base_uc + 75, "type": "clash", "pos": (460.0, 400.0), "power": 1.0})
    sc.raw_events.append({
        "frame": base_uc + 75, "type": "shock_ring", "pos": (460.0, 400.0),
        "max_r": 225.0, "dur": 0.44, "camera_punch": (-460.0, 100.0, 0.62),
    })

    uc_h, uc_sw, uc_eu, uc_cam, uc_circ, uc_eqs = [], [], [], [], [], []
    hx_start = sc.hero_track[-1].joints["hip"][0]
    ex_start = sc.euler_track[-1].pos[0]
    prev_ra = 0.0

    for i in range(n_uc_build):
        u_pos = min(1.0, i / 16.0)
        hx_c = lerp(hx_start, 465.0, u_pos * u_pos * (3.0 - 2.0 * u_pos))
        ex_c = lerp(ex_start, 955.0, u_pos * u_pos * (3.0 - 2.0 * u_pos))

        draw_p = min(1.0, (i + 1) / 18.0)
        g_alpha = max(0.0, min(0.84, (i - 10) / 14.0 * 0.84))
        if i < 26:
            ra = 0.0
        elif i < 46:
            t1 = (i - 26) / 20.0
            ra = -math.pi * 0.5 * (1.0 - (1.0 - t1) ** 3)
        elif i < 66:
            ra = -math.pi * 0.5
        else:
            t2 = (i - 66) / 10.0
            ra = lerp(-math.pi * 0.5, -math.pi, t2 ** 2.6)

        uc_circ.append(UnitCircleState(
            active=True, center=uc_ctr, radius=uc_r, grid_cell_px=60.0,
            draw_progress=draw_p, grid_alpha=g_alpha,
            radius_angle=ra, prev_radius_angle=prev_ra,
            show_trig=True, show_axes_labels=True, radians_count=3, alpha=1.0,
        ))
        prev_ra = ra

        eq_a = max(0.0, min(1.0, (i - 28) / 10.0))
        uc_eqs.append([EquationVisual("1 × i × i = −1", (640.0, 126.0), 56.0, alpha=eq_a)] if eq_a > 0.01 else [])

        locked = (i >= 18)
        fL = (426.0, gy) if locked else (hx_c - 38.0, gy)
        fR = (502.0, gy) if locked else (hx_c + 36.0, gy)
        br = math.sin(i * 0.25)
        hip = (hx_c, gy - 72.0 - br * 2.5)
        hilt = (hx_c + 42.0, hip[1] - 28.0)
        sw_a = -1.10 + br * 0.05
        uc_h.append(solve_hero_from_weapon(
            hip=hip, foot_L=fL, foot_R=fR, hilt=hilt, blade_angle=sw_a,
            spine_lean_rad=0.16, spine_bow=0.18, two_handed=True,
            contact_L=locked, contact_R=locked, is_hitstop=(i == n_uc_build - 1),
        ))
        uc_sw.append(SwordState(active=True, hilt=hilt, angle=sw_a, prev_angle=sw_a, length=SWORD_LEN))

        whip_t = max(0.0, (i - 58) / 17.0)
        esx = 1.0 + 0.45 * math.sin(whip_t * math.pi)
        e_ang = lerp(-1.85, -3.02, whip_t ** 2.2)
        uc_eu.append(EulerState(
            pos=(ex_c, gy), facing=-1.0, squash_x=esx, squash_y=1.0 / esx,
            lean_rad=0.30 * math.sin(whip_t * math.pi) - 0.15,
            whip_bend=-0.7 * (1.0 - whip_t) + 0.8 * whip_t if i >= 58 else 0.0,
            w_arm=1.0, blade_active=1.0, blade_angle=e_ang, blade_len=EULER_BLADE_LEN,
            blade_prev_angle=e_ang,
        ))
        uc_cam.append((640.0, 386.0, lerp(1.00, 0.96, min(1.0, i / 20.0))))

    sc._append_chunk(uc_h, uc_sw, uc_eu, uc_cam, ucs=uc_circ, eqs=uc_eqs, stitch_frames=3)

    # 3b. Native 1.0x `knockdown_prone_rise` (22f = 0.92s!)
    base_kd = sc.n_frames
    kd_poses = play_root_motion_clip("knockdown_prone_rise", start_hip_x=430.0, ground_y=gy, facing=1.0, lock_contacts=False)
    n_kd = len(kd_poses)
    for i in range(n_kd):
        u_kb = min(1.0, i / 8.0)
        shift_x = -130.0 * (1.0 - (1.0 - u_kb) ** 2.2)
        kd_poses[i].joints = {k: (v[0] + shift_x, v[1]) for k, v in kd_poses[i].joints.items()}
        kd_poses[i].contact_L = False
        kd_poses[i].contact_R = False
    sc.add_sfx(base_kd + 6, "land", 0.78)

    kd_sw, kd_eu, kd_cam, kd_uc, kd_eq = [], [], [], [], []
    for i in range(n_kd):
        u_sw = min(1.0, i / 10.0)
        sw_p = lerp_v2((460.0, 445.0), (210.0, gy - 8.0), 1.0 - (1.0 - u_sw) ** 2)
        sw_p = (sw_p[0], sw_p[1] - 4.0 * u_sw * (1.0 - u_sw) * 85.0)
        sw_a = lerp(-1.10, math.pi, u_sw)
        kd_sw.append(SwordState(active=True, hilt=sw_p, angle=sw_a, prev_angle=sw_a, length=SWORD_LEN))
        kd_eu.append(EulerState(
            pos=(955.0, gy - abs(math.sin(i * 0.4)) * 12.0), facing=-1.0,
            squash_x=1.0 - abs(math.sin(i * 0.4)) * 0.08, squash_y=1.0 + abs(math.sin(i * 0.4)) * 0.10,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.15 + math.sin(i * 0.3) * 0.12,
            blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.15,
        ))
        kd_cam.append((580.0, 392.0, 0.98))
        kd_uc.append(UnitCircleState(
            active=True, center=uc_ctr, radius=uc_r, grid_cell_px=60.0,
            draw_progress=1.0, grid_alpha=0.84, radius_angle=-math.pi, prev_radius_angle=-math.pi,
            show_trig=True, show_axes_labels=True, radians_count=3, alpha=1.0,
        ))
        kd_eq.append([EquationVisual("1 × i × i = −1", (640.0, 126.0), 56.0, alpha=1.0)])
    sc._append_chunk(kd_poses, kd_sw, kd_eu, kd_cam, ucs=kd_uc, eqs=kd_eq, stitch_frames=0)

    # 3c. Astrolabe snatches `+1` Sword back off the floor & Unit Circle fades cleanly! (20f)
    base_grab = sc.n_frames
    n_grab = 20
    hx_g0 = sc.hero_track[-1].joints["hip"][0]
    sc.add_sfx(base_grab + 9, "formula_snap", 0.72)
    g_h, g_sw, g_eu, g_cam, g_uc, g_eq = [], [], [], [], [], []
    for i in range(n_grab):
        u = (i + 1) / float(n_grab)
        hx_c = lerp(hx_g0, 245.0, u)
        hy_c = gy - 76.0 + 18.0 * math.sin(u * math.pi)
        if i < 9:
            sw_p = (210.0, gy - 8.0)
            sw_a = math.pi
            hilt_tgt = lerp_v2((hx_c, hy_c - 30.0), sw_p, (i + 1) / 9.0)
        else:
            u2 = (i - 8) / float(n_grab - 8)
            sw_p = lerp_v2((210.0, gy - 8.0), (hx_c + 44.0, hy_c - 26.0), 1.0 - (1.0 - u2) ** 2.5)
            sw_a = lerp(math.pi, -1.25, 1.0 - (1.0 - u2) ** 2.5)
            hilt_tgt = sw_p
        g_h.append(solve_hero_from_weapon(
            hip=(hx_c, hy_c), foot_L=(hx_c - 36.0, gy), foot_R=(hx_c + 36.0, gy),
            hilt=hilt_tgt, blade_angle=sw_a if i >= 9 else -1.5,
            spine_lean_rad=0.25 if i >= 9 else -0.25, spine_bow=0.30,
            two_handed=True, contact_L=False, contact_R=False,
        ))
        g_sw.append(SwordState(active=True, hilt=sw_p, angle=sw_a, prev_angle=sw_a, length=SWORD_LEN))
        g_eu.append(EulerState(
            pos=(lerp(955.0, 960.0, u), gy), facing=-1.0,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.05, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
        ))
        fade_uc = max(0.0, 1.0 - u * 1.25)
        g_uc.append(UnitCircleState(
            active=(fade_uc > 0.02), center=uc_ctr, radius=uc_r, grid_cell_px=60.0,
            draw_progress=1.0, grid_alpha=0.84, radius_angle=-math.pi, prev_radius_angle=-math.pi,
            alpha=fade_uc,
        ) if fade_uc > 0.02 else None)
        g_eq.append([EquationVisual("1 × i × i = −1", (640.0, 126.0), 56.0, alpha=fade_uc)] if fade_uc > 0.02 else [])
        g_cam.append((lerp(580.0, 590.0, u), lerp(392.0, 422.0, u), lerp(0.98, 1.04, u)))
    sc._append_chunk(g_h, g_sw, g_eu, g_cam, ucs=g_uc, eqs=g_eq, stitch_frames=2)

    # 3d. Defiant close-in + parry-slide + rising counter pushing e^(iπ) back before projectile barrage! (~64f)
    sc.add_euler_tail_hop_retreat(14, euler_to_x=820.0, hero_advance_to_x=440.0, zoom=1.08)
    sc.add_duel_exchange("parry_slide", clash_y=438.0, power=0.96, zoom=1.16)
    hx_c3, ex_c3 = sc.add_duel_exchange("rising_uppercut", clash_y=420.0, power=0.98, zoom=1.18)
    # e^(iπ) springs far right to x=960 to fire projectiles while hero backs up slightly then sprints!
    sc.add_euler_tail_hop_retreat(16, euler_to_x=960.0, hero_advance_to_x=235.0, zoom=1.04)

    # =========================================================================
    # ACT 4 (~20.5 -> 26.2 s, ~136 f) : Sprint Slicing 3 Projectiles (`−i`, `π`, `i²`) -> Parabolic Vault -> `e^(iπ) + 1 = 0`!
    # =========================================================================
    base_sp = sc.n_frames
    hx_sp0 = sc.hero_track[-1].joints["hip"][0]
    sp_poses, sp_steps = plan_foot_locked_locomotion(hx_sp0, 680.0, gy, mode="sprint", armed_angle=-2.25)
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
    prev_sa = -2.25
    slice_set = (slice1_f, slice2_f, slice3_f)

    for i in range(n_sp):
        u = i / float(max(1, n_sp - 1))
        hp_base = sp_poses[i]
        hx_c, hy_c = hp_base.joints["hip"]

        in_sl = any(sf - 1 <= i <= sf + 1 for sf in slice_set)
        if any(i == sf - 1 for sf in slice_set):
            sa = -1.15
            hilt = (hx_c + 44.0, hy_c - 34.0)
            sm = True
        elif any(i == sf for sf in slice_set):
            sa = 0.22
            hilt = (hx_c + 56.0, hy_c - 18.0)
            sm = True
            sc.raw_events.append({"frame": base_sp + i, "type": "clash", "pos": (hilt[0] + 105.0, hilt[1] + 14.0), "power": 0.80})
        elif any(i == sf + 1 for sf in slice_set):
            sa = 0.36
            hilt = (hx_c + 48.0, hy_c - 14.0)
            sm = False
        else:
            sa = -2.22
            hilt = hp_base.joints["hand_R"]
            sm = False

        if in_sl:
            hp_cur = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=hp_base.joints["foot_L"], foot_R=hp_base.joints["foot_R"],
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.45, spine_bow=0.80,
                two_handed=True, contact_L=hp_base.contact_L, contact_R=hp_base.contact_R,
            )
        else:
            hp_cur = hp_base

        sp_h.append(hp_cur)
        sp_sw.append(SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_sa, length=SWORD_LEN, smear_active=sm))
        prev_sa = sa

        th = max(
            max(0.0, 1.0 - abs(i - 2) / 3.5),
            max(0.0, 1.0 - abs(i - (slice1_f + 1)) / 3.5),
            max(0.0, 1.0 - abs(i - (slice2_f + 1)) / 3.5),
        )
        esx = 1.0 + 0.44 * th
        sp_eu.append(EulerState(
            pos=(960.0, gy), facing=-1.0, squash_x=esx, squash_y=1.0 / esx,
            lean_rad=-0.26 * th, whip_bend=0.8 * th,
            w_arm=1.0, blade_active=1.0, blade_angle=-2.85 if th > 0.3 else -2.05,
            blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
        ))
        sp_cam.append((lerp(590.0, 775.0, u), 422.0, lerp(1.04, 1.12, u)))

        eq_l: list[EquationVisual] = []
        for sym, f_start, f_end, y0, y1, r0, r1 in (
            ("−i", 1, slice1_f, 446.0, 440.0, -0.22, 0.24),
            ("π", slice1_f, slice2_f, 424.0, 434.0, 0.20, -0.24),
            ("i^(2)", slice2_f, slice3_f, 436.0, 430.0, -0.18, 0.20),
        ):
            if f_start <= i <= f_end:
                tt = (i - f_start) / float(max(1, f_end - f_start))
                tgt_x = sp_poses[f_end].joints["hip"][0] + 150.0
                p = lerp_v2((920.0, y0), (tgt_x, y1), tt)
                eq_l.append(EquationVisual(sym, p, 92.0, rot_rad=lerp(r0, r1, tt)))
        sp_eq.append(eq_l)

    sc._append_chunk(sp_h, sp_sw, sp_eu, sp_cam, eqs=sp_eq, stitch_frames=2)

    # 4a2. Final blistering close-quarters clash right before the parabolic aerial finisher! (~30f)
    sc.add_duel_exchange("overhead_cleave", clash_y=430.0, power=0.96, zoom=1.18)
    sc.add_duel_exchange("rapid_thrust", clash_y=442.0, power=0.94, zoom=1.20)

    # 4b. Crouch Anticipation (4f) -> Newtonian Parabolic Vault (15f) -> Overhead Finisher Slam -> `e^(iπ) + 1 = 0`!
    base_fin = sc.n_frames
    n_crouch, n_air, n_slam_snap, n_slam_hs, n_settle = 4, 15, 2, 3, 30
    n_fin = n_crouch + n_air + n_slam_snap + n_slam_hs + n_settle
    impact_i = n_crouch + n_air + n_slam_snap - 1

    sc.add_sfx(base_fin + n_crouch, "jump", 0.78)
    sc.add_sfx(base_fin + impact_i - 1, "strike_3", 0.94)
    sc.add_sfx(base_fin + impact_i, "impact_frame", 0.98)
    sc.add_sfx(base_fin + impact_i + 1, "annihilation_zero", 0.98)
    sc.add_sfx(base_fin + impact_i + 16, "chapter_chime", 0.72)

    sc.raw_events.append({"frame": base_fin + impact_i, "type": "clash", "pos": (910.0, 455.0), "power": 1.15})
    sc.raw_events.append({
        "frame": base_fin + impact_i, "type": "shock_ring", "pos": (910.0, 455.0),
        "max_r": 315.0, "dur": 0.78, "color": (1.0, 1.0, 1.0),
        "camera_punch": (540.0, -130.0, 0.76),
    })
    sc.raw_events.append({
        "frame": base_fin + impact_i + 1, "type": "shock_ring", "pos": (910.0, 455.0),
        "max_r": 240.0, "dur": 0.68, "color": (0.95, 0.82, 0.61),
    })

    fh, fsw, feu, fcam, feq = [], [], [], [], []
    hx_f0 = sc.hero_track[-1].joints["hip"][0]
    fL_crouch = (hx_f0 - 34.0, gy)
    fR_crouch = (hx_f0 + 36.0, gy)
    prev_fa = -2.22

    for i in range(n_fin):
        if i < n_crouch:
            u = (i + 1) / float(n_crouch)
            hx_c, hy_c = hx_f0, gy - lerp(74.0, 50.0, u)
            hilt = (hx_c + 26.0, hy_c - 22.0)
            sa = lerp(-2.15, -2.55, u)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=fL_crouch, foot_R=fR_crouch,
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.40, spine_bow=0.65,
                two_handed=True, contact_L=True, contact_R=True,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN)
            eu = EulerState(pos=(960.0, gy), facing=-1.0, w_arm=1.0, blade_active=1.0, blade_angle=-2.05, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05)
        elif i < n_crouch + n_air:
            u = (i - n_crouch + 1) / float(n_air)
            hx_c = lerp(hx_f0, 760.0, u)
            hy_c = gy - 78.0 - 4.0 * u * (1.0 - u) * 195.0
            sa = lerp(-2.55, -2.85, u)
            hilt = (hx_c + 18.0, hy_c - 58.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(hx_c - 32.0, hy_c + 52.0), foot_R=(hx_c + 24.0, hy_c + 44.0),
                hilt=hilt, blade_angle=sa, spine_lean_rad=-0.22 + 0.15 * u, spine_bow=-0.85,
                two_handed=True, contact_L=False, contact_R=False,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN)
            eu = EulerState(
                pos=(lerp(960.0, 945.0, u), gy), facing=-1.0,
                squash_x=1.0 - 0.14 * u, squash_y=1.0 + 0.16 * u,
                lean_rad=-0.18, w_arm=1.0, blade_active=1.0, blade_angle=lerp(-2.05, -2.55, u),
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
            )
        elif i < n_crouch + n_air + n_slam_snap:
            si = i - (n_crouch + n_air)
            p = 0.38 if si == 0 else 1.0
            hx_c = lerp(760.0, 780.0, p)
            hy_c = gy - lerp(96.0, 68.0, p)
            sa = lerp(-2.85, 0.18, p)
            hilt = (hx_c + 54.0, hy_c - 18.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(hx_c - 44.0, gy), foot_R=(hx_c + 48.0, gy),
                hilt=hilt, blade_angle=sa, spine_lean_rad=lerp(-0.10, 0.56, p), spine_bow=0.95,
                two_handed=True, contact_L=(si == 1), contact_R=(si == 1),
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=prev_fa, length=SWORD_LEN, smear_active=True)
            eu = EulerState(
                pos=(945.0, gy), facing=-1.0, squash_x=lerp(0.90, 1.56, p), squash_y=lerp(1.12, 0.62, p),
                lean_rad=0.42 * p, whip_bend=-0.9 * p, w_arm=1.0 - p * 0.4,
                blade_active=1.0 - p * 0.5, blade_angle=-2.55, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.55,
            )
        elif i < n_crouch + n_air + n_slam_snap + n_slam_hs:
            trem = 2.0 if (i % 2 == 0) else -2.0
            hx_c, hy_c = 780.0 + trem * 0.5, gy - 68.0
            sa = 0.18
            hilt = (hx_c + 54.0, hy_c - 18.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(736.0, gy), foot_R=(828.0, gy),
                hilt=hilt, blade_angle=sa, spine_lean_rad=0.56, spine_bow=0.95,
                two_handed=True, contact_L=True, contact_R=True, is_hitstop=True,
            )
            sw = SwordState(active=True, hilt=hilt, angle=sa, prev_angle=sa, length=SWORD_LEN, smear_active=False)
            eu = EulerState(
                pos=(945.0 - trem, gy), facing=-1.0, squash_x=1.56, squash_y=0.62,
                lean_rad=0.42, whip_bend=-0.9, w_arm=0.3, blade_active=0.35, blade_angle=-2.55,
                blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.55,
            )
        else:
            u = (i - (n_crouch + n_air + n_slam_snap + n_slam_hs) + 1) / float(n_settle)
            u_e = 1.0 - (1.0 - u) ** 2.2
            hx_c = lerp(780.0, 680.0, u_e)
            hy_c = gy - lerp(68.0, 82.0, u_e)
            sw_fade = max(0.0, 1.0 - u * 4.0)
            hilt = (hx_c + lerp(54.0, 26.0, u_e), hy_c - 20.0)
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c), foot_L=(hx_c - 30.0, gy), foot_R=(hx_c + 30.0, gy),
                hilt=hilt, blade_angle=0.18, spine_lean_rad=lerp(0.56, 0.08, u_e), spine_bow=lerp(0.95, 0.05, u_e),
                two_handed=(sw_fade > 0.05), contact_L=False, contact_R=False,
            )
            sw = SwordState(active=(sw_fade > 0.02), hilt=hilt, angle=0.18, prev_angle=0.18, length=SWORD_LEN, alpha=sw_fade)
            u_t = min(1.0, u * 1.8)
            eu = EulerState(
                pos=(lerp(945.0, 1005.0, u_t), gy - 4.0 * u_t * (1.0 - u_t) * 48.0), facing=-1.0,
                squash_x=lerp(1.56, 1.16, u_t), squash_y=lerp(0.62, 0.84, u_t),
                body_rot=lerp(0.0, 0.82, u_t),
            )

        fh.append(hp); fsw.append(sw); feu.append(eu)
        prev_fa = sw.angle if sw.active else prev_fa

        if i >= impact_i:
            u_id = min(1.0, (i - impact_i + 1) / 10.0)
            sc_id = lerp(0.35, 1.0, min(1.0, u_id * 1.6)) * (1.0 + 0.14 * math.sin(u_id * math.pi) * (1.0 - u_id * 0.5) if u_id < 1.0 else 1.0)
            feq.append([EquationVisual("e^(iπ) + 1 = 0", (830.0, 238.0), 112.0, scale=sc_id, alpha=min(1.0, u_id * 2.5))])
        else:
            feq.append([])

        fcam.append((
            lerp(775.0, 825.0, min(1.0, i / 24.0)),
            lerp(422.0, 392.0, max(0.0, (i - impact_i) / 22.0)),
            lerp(1.12, 1.24, min(1.0, i / float(impact_i))) if i <= impact_i else lerp(1.24, 0.96, min(1.0, (i - impact_i) / 22.0)),
        ))

    sc._append_chunk(fh, fsw, feu, fcam, eqs=feq, stitch_frames=2)

    # =========================================================================
    # ACT 5 (~26.0 -> 30.0 s, ~96 f) : Crisp Continuous Reconciliation Finale!
    # =========================================================================
    base_w2 = sc.n_frames
    w2_poses, w2_steps = plan_foot_locked_locomotion(680.0, 835.0, gy, mode="walk")
    nw2 = len(w2_poses)
    for sf in w2_steps:
        sc.add_sfx(base_w2 + sf, "foot", 0.38)
    sc._append_chunk(
        w2_poses,
        [SwordState(active=False)] * nw2,
        [EulerState(pos=(1005.0, gy), facing=-1.0, squash_x=1.16, squash_y=0.84, body_rot=0.82)] * nw2,
        [(835.0, 395.0, 0.98) for _ in range(nw2)],
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (830.0, 238.0), 112.0)] for _ in range(nw2)],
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
        arc = 4.0 * u * (1.0 - u) * 38.0
        eu_t2.append(EulerState(
            pos=(1005.0, gy - arc), facing=-1.0,
            squash_x=lerp(1.16, 1.0, u), squash_y=lerp(0.84, 1.0, u),
            body_rot=lerp(0.82, 0.0, u),
            w_leg=0.85 * math.sin(u * math.pi), leg_lift=14.0 * math.sin(u * math.pi),
            chirp_u=(i - 10) / 14.0 if i >= 10 else -1.0,
        ))
    sc._append_chunk(
        tap2,
        [SwordState(active=False)] * nt2,
        eu_t2,
        [(865.0, 398.0, 1.02) for _ in range(nt2)],
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (830.0, 238.0), 112.0)] for _ in range(nt2)],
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
            pos=(1005.0, gy - hop * 28.0), facing=-1.0,
            squash_x=1.0 - hop * 0.14, squash_y=1.0 + hop * 0.16,
            lean_rad=math.sin(i * 0.28) * 0.10,
            w_leg=hop * 0.75, leg_lift=hop * 10.0,
            chirp_u=(i - 4) / 16.0 if 4 <= i <= 20 else -1.0,
        ))
        cam_end.append((lerp(865.0, 850.0, u), lerp(398.0, 382.0, u), lerp(1.02, 0.86, u)))

    sc._append_chunk(
        hh_poses,
        [SwordState(active=False)] * rem,
        eu_end,
        cam_end,
        eqs=[[EquationVisual("e^(iπ) + 1 = 0", (830.0, 238.0), 112.0)] for _ in range(rem)],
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
