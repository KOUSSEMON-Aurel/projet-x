"""boss_formation_24s.py — 24.0s (576f @ 24 FPS) Continuous Euler Titan Boss Formation & Real-Physics Battle.

Faithful beat-for-beat recreation of Animation vs. Math (09:45.0 -> 10:09.0):
  - 0.00–1.67 s (f=0..40)   : Empty ( + )/2 + ( − )/2i + 4 hopping e^(±iπ) clones jumping into slots
  - 1.67–5.50 s (f=40..132) : Self-expanding Taylor Σ / cos(π)+i sin(π) / log Mecha tree & Σ tower
  - 5.50–7.00 s (f=132..168): Camera whip-pan to Astrolabe Hero stepping back clutching `= f(∞)`
  - 7.00–11.33s (f=168..272): Epic 9:1 dolly-zoom out as 5 `/ 2` tiers rise, Σ Crown + e^(iπ) + arms unfurl
  - 11.33–13.0s (f=272..312): Hero close-up rapid-pumping `∞` inside `= f(∞)` firing parallel white rays
  - 13.0–18.25s (f=312..438): Right Σ Claw catches rays (`lim_{x→∞}`), forges 1930 px `∫_0^∞`, absorbs 5 Dirichlet terms, glares
  - 18.25–24.0s (f=438..576): Wide-scale 0.31x Alan Becker Boss Combat:
      1) Continuous `f(∞)` beam mirror-reflected off 2-frame `∫_0^∞` whip + diagonal sky waves
      2) Second continuous beam mirror-reflected on backhand whip
      3) Floor-sweeping 1720 px Riemann cleave physically traversing Hero -> `= f(∞)` knocked away + knockdown
      4) Floor-hugging 36-number avalanche onto `[` Bracket Shield + direct 2-frame `∫_0^∞` spear pierce
      5) 13f coiled anticipation -> 2-frame 42 deg full-body cathedral Riemann Grid Wall slam onto tiny `i` dome!
"""
from __future__ import annotations

import json
import math
import subprocess
import sys
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from avm_cairo_studio.audio_sync import mix_timeline_audio
from avm_cairo_studio.audit_fluidity import audit_timeline
from avm_cairo_studio.cairo_renderer import CairoSceneRenderer, FrameState
from avm_cairo_studio.euler_actor import BezierEulerActor, EulerState
from avm_cairo_studio.export_godot import export_baked_timeline_json
from avm_cairo_studio.kinematics_physics import (
    lerp,
    lerp_v2,
    solve_hero_from_weapon,
    wrap_angle,
)
from avm_cairo_studio.motion_db import CROUCH_HIP_H, GUARD_HIP_H, HeroPose, play_root_motion_clip
from avm_cairo_studio.titan_boss_actor import (
    STAFF_BACK_LEN,
    STAFF_FWD_LEN,
    HeroGearState,
    TitanBossActor,
    TitanBossState,
    clamp,
)

OUT_DIR = Path("/home/aurel/GAME/captures-cairo-avm")
REF_MP4 = Path("/home/aurel/GAME/ref/Animation_vs_Math.mp4")

GROUND_Y = 565.0
N_FRAMES = 576  # 24.000 s @ 24 FPS


def _smoothstep(u: float) -> float:
    x = clamp(u, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def _quintic(u: float) -> float:
    x = clamp(u, 0.0, 1.0)
    return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)


def _ray_segment_intersection(
    ray_o: tuple[float, float],
    ray_d: tuple[float, float],
    seg_a: tuple[float, float],
    seg_b: tuple[float, float],
) -> tuple[tuple[float, float], float] | None:
    """Exact 2D ray-segment intersection returning (hit_pt, ray_t) if intersecting."""
    rx, ry = ray_d
    sx, sy = seg_b[0] - seg_a[0], seg_b[1] - seg_a[1]
    denom = rx * sy - ry * sx
    if abs(denom) < 1e-6:
        return None
    qpx = seg_a[0] - ray_o[0]
    qpy = seg_a[1] - ray_o[1]
    t = (qpx * sy - qpy * sx) / denom
    u = (qpx * ry - qpy * rx) / denom
    if t >= 0.0 and -0.05 <= u <= 1.05:
        return (ray_o[0] + rx * t, ray_o[1] + ry * t), t
    return None


def _eval_camera(f: int) -> tuple[float, float, float]:
    """Piecewise smooth single-take camera matching Animation_vs_Math 09:45.0–10:09.0 (wide 0.31x combat!)."""
    keys = [
        (0,   420.0,  445.0, 1.02),
        (40,  420.0,  440.0, 1.00),
        (126, 415.0,  372.0, 0.84),
        (132, 425.0,  376.0, 0.84),
        (140, 1600.0, 466.0, 1.18),  # Whip-pan to Hero stepping back with `= f(∞)`
        (166, 1645.0, 466.0, 1.18),
        (182, 1260.0, 295.0, 0.62),  # Grand dolly-zoom out begins!
        (256, 995.0,  118.0, 0.42),  # Full 9:1 Titan Mecha reveal!
        (271, 995.0,  118.0, 0.42),
        (279, 1625.0, 468.0, 1.28),  # Punch-zoom on Hero pumping `= f(∞)`!
        (310, 1630.0, 468.0, 1.28),
        (318, 720.0, -235.0, 0.88),  # Whip up-left to Right Σ Claw catching rays (`lim_{x -> ∞}`)
        (345, 705.0, -235.0, 0.90),
        (355, 960.0,  80.0,  0.38),  # Wide arena as Titan twirls & plants 1930 px `∫_0^∞`!
        (412, 940.0,  75.0,  0.38),
        (419, 360.0, -370.0, 1.06),  # Dramatic zoom on e^(iπ) glaring inside Σ Crown (staff clear left!)
        (435, 365.0, -370.0, 1.06),
        (444, 1520.0, 20.0,  0.31),  # TRUE Alan Becker monumental wide battle framing (`0.31x`)!
        (500, 1620.0, 45.0,  0.31),
        (526, 1700.0, 60.0,  0.32),
        (554, 1760.0, 40.0,  0.31),  # Stay wide for the cathedral 1720 px Riemann Grid Wall slam!
        (575, 1780.0, 50.0,  0.31),
    ]
    if f <= keys[0][0]:
        return keys[0][1], keys[0][2], keys[0][3]
    for idx in range(len(keys) - 1):
        f0, x0, y0, z0 = keys[idx]
        f1, x1, y1, z1 = keys[idx + 1]
        if f0 <= f <= f1:
            u = _quintic((f - f0) / float(max(1, f1 - f0)))
            return lerp(x0, x1, u), lerp(y0, y1, u), lerp(z0, z1, u)
    return keys[-1][1], keys[-1][2], keys[-1][3]


def _build_seed_clones(f: int, base_x: float, gy: float, ea: BezierEulerActor) -> list[EulerState]:
    if f > 42:
        return []
    base_y = gy - 78.0
    num_y = base_y - 40.0
    lx_mid = base_x - 26.0 - 87.5
    rx_mid = base_x + 28.0 + 97.5
    specs = [
        (base_x + 255.0, (lx_mid - 52.0, num_y), 4,  18),
        (base_x + 330.0, (lx_mid + 54.0, num_y), 10, 24),
        (base_x + 410.0, (rx_mid - 56.0, num_y), 16, 30),
        (base_x + 485.0, (rx_mid + 58.0, num_y), 22, 36),
    ]
    out: list[EulerState] = []
    for ci, (sx, tgt, f_go, f_land) in enumerate(specs):
        if f >= f_land:
            continue
        if f < f_go:
            u_app = f / float(max(1, f_go))
            cx = lerp(sx + 65.0, sx, u_app)
            hop = abs(math.sin((f + ci * 2.1) * 0.72))
            cy = gy - 14.0 - hop * 24.0
            sx_q, sy_q = 1.0 - hop * 0.14, 1.0 + hop * 0.16
            rot = -0.18 * math.sin((f + ci) * 0.72)
        else:
            u = (f - f_go) / float(max(1, f_land - f_go))
            cx = lerp(sx, tgt[0], u)
            arc = 4.0 * u * (1.0 - u) * (135.0 + ci * 14.0)
            cy = lerp(gy - 14.0, tgt[1] + 24.0, u) - arc
            sx_q = 0.88 + 0.24 * math.sin(u * math.pi)
            sy_q = 1.0 / sx_q
            rot = lerp(-0.35, 0.25, u)
        st = EulerState(
            pos=(cx, cy), facing=-1.0,
            squash_x=sx_q, squash_y=sy_q, lean_rad=-0.12, body_rot=rot,
            w_leg=0.45 if f < f_go else 0.15,
            chirp_u=(f - f_go) / 6.0 if (f_go <= f <= f_go + 6) else -1.0,
            alpha=1.0,
        )
        ea._crown_inited = False
        ea.step_crown(st, dt=1.0 / 24.0)
        out.append(st)
    return out


def build_boss_formation_24s(
    hero_style: str = "astrolabe",
) -> tuple[list[FrameState], list[dict[str, Any]], list[tuple[float, float, str, float]], list[dict[str, Any]]]:
    gy = GROUND_Y
    titan_actor = TitanBossActor()
    clone_ea = BezierEulerActor()

    audio_cues: list[dict[str, Any]] = []
    raw_vfx: list[dict[str, Any]] = []
    boss_impacts: list[dict[str, Any]] = []

    def add_sfx(frame: int, sfx: str, gain: float = 0.75) -> None:
        audio_cues.append({"frame": int(frame), "sfx": sfx, "gain": float(gain)})

    def add_ring(frame: int, pos: tuple[float, float], max_r: float = 240.0, dur: float = 0.42, shake: tuple[float, float, float] | None = None) -> None:
        ev: dict[str, Any] = {"frame": int(frame), "type": "ring", "pos": pos, "max_r": max_r, "dur": dur}
        if shake is not None:
            ev["shake"] = shake
        raw_vfx.append(ev)

    def add_clash(frame: int, pos: tuple[float, float], power: float = 1.0, n_sparks: int = 20) -> None:
        raw_vfx.append({"frame": int(frame), "type": "clash", "pos": pos, "power": power, "n_sparks": n_sparks})

    # Scheduled Audio Cues locked to exact physical events!
    for f_c in (6, 12, 18, 24):
        add_sfx(f_c, "chirp", 0.56)
    for f_l in (18, 24, 30, 36):
        add_sfx(f_l, "formula_snap", 0.74)
    add_sfx(48, "complex_rot", 0.72)
    add_sfx(74, "formula_snap", 0.80)
    add_sfx(98, "rival_appear", 0.78)
    add_sfx(146, "foot", 0.56)
    add_sfx(158, "foot", 0.56)
    for k, ft in enumerate((176, 188, 200, 212, 224)):
        add_sfx(ft, "land", 0.68 + k * 0.04)
    add_sfx(236, "rival_appear", 0.90)
    add_sfx(250, "chapter_chime", 0.82)
    pump_shot_frames = (280, 288, 296, 304)
    for idx_s, fs in enumerate(pump_shot_frames):
        add_sfx(fs, "strike_1" if idx_s % 2 == 0 else "strike_2", 0.82)
        add_sfx(fs, "formula_snap", 0.64)
    add_sfx(318, "portal_whoosh", 0.86)
    add_sfx(332, "complex_rot", 0.82)
    add_sfx(344, "annihilation_zero", 0.92)
    add_sfx(356, "complex_rot", 0.80)
    add_sfx(370, "impact_frame", 0.96)
    add_sfx(390, "formula_snap", 0.76)
    add_sfx(408, "chapter_chime", 0.78)
    add_sfx(422, "chirp_lo", 0.84)
    add_sfx(426, "rival_appear", 0.80)
    # Phase 7 Combat SFX locked to the 5 real physical impacts!
    add_sfx(444, "strike_1", 0.80)
    add_sfx(452, "strike_3", 0.92)
    add_sfx(454, "parry", 0.96)          # Beam Reflection #1!
    add_sfx(454, "impact_frame", 0.94)
    add_sfx(470, "strike_2", 0.84)
    add_sfx(474, "strike_3", 0.94)
    add_sfx(476, "parry", 0.96)          # Beam Reflection #2!
    add_sfx(476, "impact_frame", 0.92)
    add_sfx(500, "strike_3", 0.96)
    add_sfx(502, "impact_frame", 1.00)   # Direct Floor-Sweeping Cleave through Hero!
    add_sfx(508, "land", 0.84)
    add_sfx(524, "formula_snap", 0.86)   # Hero snaps up `[` Bracket Shield!
    add_sfx(526, "portal_whoosh", 0.86)  # 36-Number Floor Avalanche!
    add_sfx(532, "parry", 0.76)
    add_sfx(536, "parry", 0.80)
    add_sfx(539, "impact_frame", 0.96)   # Direct ∫_0^∞ Spear Pierce into `[` Shield!
    add_sfx(552, "complex_rot", 0.88)    # `i` Umbrella Dome opens!
    add_sfx(565, "strike_3", 1.00)       # 2-Frame Cataclysmic Whip!
    add_sfx(567, "annihilation_zero", 1.00)  # Cathedral Riemann Wall Slam onto `i` Dome!
    add_sfx(567, "parry", 0.96)

    # Pre-generate native 1.0x knockdown_prone_rise clip for f=502..523 (22 frames, facing=-1.0!)
    kd_start_x = 2280.0
    kd_clip = play_root_motion_clip("knockdown_prone_rise", start_hip_x=kd_start_x, ground_y=gy, facing=-1.0, lock_contacts=False)
    for i_k in range(len(kd_clip)):
        u_kb = min(1.0, i_k / 9.0)
        shift_x = 160.0 * (1.0 - (1.0 - u_kb) ** 2.2)  # Hurled rightward 2280 -> 2440!
        kd_clip[i_k].joints = {k: (v[0] + shift_x, v[1]) for k, v in kd_clip[i_k].joints.items()}
        kd_clip[i_k].contact_L = False
        kd_clip[i_k].contact_R = False
    kd_end_hip = kd_clip[-1].joints["hip"]

    # Dense 36-token complex/decimal avalanche (matching 10:07.0–10:07.5 LEFT!)
    avalanche_tokens = [
        "3.14", "1592", "−4.93", "2680220", "8979", "525i", "−0.59", "3035889", "0.23",
        "4.05", "2.55", "−5.16", "358", "38462", "94172", "4338", "454", "−1.39264",
        "8712", "640", "18189", "1386", "320454", "1879", "0.08", "2145", "53306",
        "−3.14i", "6.28", "7682", "−9.87", "1.414", "2.718", "−1.61i", "0.577", "9758i",
    ]

    frames: list[FrameState] = []
    prev_hero: HeroPose | None = None
    prev_titan: TitanBossState | None = None
    staff_trail_ang = -math.pi * 0.5

    hx_cur = 1620.0
    fL_pin = (1658.0, gy)
    fR_pin = (1582.0, gy)
    active_rays: list[dict[str, Any]] = []
    rel_r_365 = (275.0, -125.0)
    rel_r_516 = (1080.0, -110.0)

    for f in range(N_FRAMES):
        t = f / 24.0
        rays_frame: list[dict[str, Any]] = []

        # =====================================================================
        # 1. HERO + HERO MATH GEAR (`= f(∞)`, `[` Bracket Shield, `i` Umbrella Dome)
        # =====================================================================
        if f < 138:
            br = math.sin(f * 0.16)
            hx_cur = 1620.0
            hy_cur = gy - GUARD_HIP_H - br * 1.8
            fL_pin, fR_pin = (1658.0, gy), (1582.0, gy)
            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 54.0, hy_cur - 22.0 + br * 1.5),
                angle=math.pi - 0.30, pump_offset=0.0, recoil=0.0, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_pin, foot_R=fR_pin,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=0.10, spine_bow=0.14,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=True, contact_R=True, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        elif f < 166:
            # Phase 3 (09:50.75–09:51.9): 2 cautious foot-locked steps backward (1620 -> 1685)
            if f < 144:
                u = (f - 138) / 6.0
                fL_cur = (lerp(1658.0, 1692.0, u), gy - 16.0 * math.sin(u * math.pi))
                fR_cur = (1582.0, gy); cL, cR = False, True; hx_cur = lerp(1620.0, 1638.0, u)
            elif f < 150:
                u = (f - 144) / 6.0
                fL_cur = (1692.0, gy)
                fR_cur = (lerp(1582.0, 1618.0, u), gy - 15.0 * math.sin(u * math.pi))
                cL, cR = True, False; hx_cur = lerp(1638.0, 1654.0, u)
            elif f < 156:
                u = (f - 150) / 6.0
                fL_cur = (lerp(1692.0, 1724.0, u), gy - 16.0 * math.sin(u * math.pi))
                fR_cur = (1618.0, gy); cL, cR = False, True; hx_cur = lerp(1654.0, 1670.0, u)
            elif f < 162:
                u = (f - 156) / 6.0
                fL_cur = (1724.0, gy)
                fR_cur = (lerp(1618.0, 1648.0, u), gy - 15.0 * math.sin(u * math.pi))
                cL, cR = True, False; hx_cur = lerp(1670.0, 1685.0, u)
            else:
                fL_cur, fR_cur = (1724.0, gy), (1648.0, gy); cL, cR = True, True; hx_cur = 1685.0
            fL_pin, fR_pin = (1724.0, gy), (1648.0, gy)
            hy_cur = gy - GUARD_HIP_H - 2.5 * math.sin((f - 138) * 0.5)
            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 54.0, hy_cur - 22.0),
                angle=math.pi - 0.32, pump_offset=-4.0, recoil=0.0, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_cur, foot_R=fR_cur,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=-0.06, spine_bow=0.10,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=cL, contact_R=cR, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        elif f < 274:
            br = math.sin(f * 0.18)
            u_aim = _smoothstep((f - 240) / 34.0)
            hx_cur = 1685.0
            hy_cur = gy - GUARD_HIP_H - br * 1.8
            ang_c = lerp(math.pi - 0.32, math.pi + 0.42, u_aim)
            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 55.0, hy_cur - 24.0 - u_aim * 6.0),
                angle=ang_c, pump_offset=lerp(-4.0, -12.0, u_aim), recoil=0.0, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_pin, foot_R=fR_pin,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=lerp(-0.04, 0.18, u_aim), spine_bow=0.18,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=True, contact_R=True, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        elif f < 318:
            # Phase 5 (09:56.4–09:58.25): Close-up rapid pumping of `∞` inside `= f(∞)` (clear air ahead of chest!)
            hx_base = 1685.0
            pump = -12.0
            rec = 0.0
            for fs in pump_shot_frames:
                df = f - fs
                if -3 <= df <= 4:
                    if df < 0:
                        pump = lerp(-4.0, -14.0, (df + 3) / 3.0)
                    elif df == 0:
                        pump = 16.0; rec = 1.0
                    else:
                        u_r = df / 4.0
                        pump = lerp(16.0, -10.0, u_r)
                        rec = max(0.0, 1.0 - u_r * 1.4)
            hx_cur = hx_base + rec * 9.0
            hy_cur = gy - GUARD_HIP_H + rec * 3.0
            ang_c = math.pi + 0.44 - rec * 0.05
            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 55.0, hy_cur - 27.0),
                angle=ang_c, pump_offset=pump, recoil=rec, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_pin, foot_R=fR_pin,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=0.18 - rec * 0.12, spine_bow=0.18,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=True, contact_R=True, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )
            if f in pump_shot_frames:
                mp = gear.muzzle_pos()
                for dy_r in (-14.0, 0.0, 14.0):
                    active_rays.append({
                        "start_f": f, "dur_f": 28,
                        "p0": (mp[0], mp[1] + dy_r),
                        "dir": (math.cos(ang_c), math.sin(ang_c)),
                        "speed": 96.0, "len": 460.0, "width": 5.5 if dy_r == 0.0 else 3.2,
                    })

        elif f < 438:
            # Phase 6 (09:58.25–10:03.25): Hero backs up cleanly (1685 -> 2180 over 90f) into true wide-arena duel spacing!
            if f < 348:
                hx_cur = 1685.0
                hy_cur = gy - GUARD_HIP_H - math.sin(f * 0.22) * 2.0
                fL_cur, fR_cur = fL_pin, fR_pin
                cL, cR = True, True
            else:
                u_bk = (f - 348) / 84.0
                hx_cur = lerp(1685.0, 2180.0, _smoothstep(min(1.0, u_bk)))
                stride_ph = ((f - 348) % 12) / 12.0
                if f < 432:
                    hy_cur = gy - GUARD_HIP_H - abs(math.sin(stride_ph * math.pi)) * 10.0
                    fL_cur = (hx_cur + 38.0 + math.sin(stride_ph * math.tau) * 20.0, gy - max(0.0, math.sin(stride_ph * math.tau)) * 18.0)
                    fR_cur = (hx_cur - 38.0 - math.sin(stride_ph * math.tau) * 20.0, gy - max(0.0, -math.sin(stride_ph * math.tau)) * 18.0)
                    cL, cR = False, False
                else:
                    fL_pin, fR_pin = (2218.0, gy), (2142.0, gy)
                    fL_cur, fR_cur = fL_pin, fR_pin
                    hy_cur = gy - GUARD_HIP_H
                    cL, cR = True, True
            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 55.0, hy_cur - 27.0),
                angle=math.pi + 0.34, pump_offset=-8.0, recoil=0.0, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_cur, foot_R=fR_cur,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=0.16, spine_bow=0.16,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=cL, contact_R=cR, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        elif f < 502:
            # Phase 7A (10:03.25–10:05.92): Firing continuous full-screen beams & agile hop to x=2280!
            if f < 464:
                hx_cur = 2180.0
                hy_cur = gy - GUARD_HIP_H
                fL_cur, fR_cur = (2218.0, gy), (2142.0, gy)
                cL, cR = True, True
                firing = (444 <= f <= 461)
                pump = 14.0 + 3.0 * math.sin(f * 1.4) if firing else -10.0
                rec = 0.85 if f == 444 else (0.55 if firing else 0.0)
                ang_c = math.pi + 0.25
            elif f < 484:
                # Agile evasive hop rightward (2180 -> 2280) firing continuous beam #2!
                u = (f - 464) / 20.0
                hx_cur = lerp(2180.0, 2280.0, _smoothstep(u))
                u_h = clamp((u - 0.10) / 0.80, 0.0, 1.0)
                hop_y = 4.0 * u_h * (1.0 - u_h) * 62.0
                hy_cur = gy - GUARD_HIP_H - hop_y
                fL_cur = (hx_cur + 38.0, gy - hop_y * 0.78)
                fR_cur = (hx_cur - 38.0, gy - hop_y * 0.88)
                cL, cR = False, False
                firing = (470 <= f <= 482)
                pump = 14.0 + 3.0 * math.sin(f * 1.4) if firing else -10.0
                rec = 0.85 if f == 470 else (0.55 if firing else 0.0)
                ang_c = math.pi + 0.26
            else:
                # Planted at x=2280 bracing before the floor-sweeping ∫_0^∞ cleave hits at f=502!
                hx_cur = 2280.0
                hy_cur = gy - GUARD_HIP_H + 5.0 * clamp((f - 492) / 10.0, 0.0, 1.0)
                fL_pin, fR_pin = (2320.0, gy), (2240.0, gy)
                fL_cur, fR_cur = fL_pin, fR_pin
                cL, cR = True, True
                pump = -12.0; rec = 0.0; ang_c = math.pi + 0.26

            gear = HeroGearState(
                active=True, kind="func_cannon", held=True,
                pos=(hx_cur - 55.0, hy_cur - 26.0),
                angle=ang_c, pump_offset=pump, recoil=rec, alpha=1.0,
            )
            hr_t, hl_t = gear.compute_hand_targets(-1.0)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_cur, foot_R=fR_cur,
                hilt=hr_t, blade_angle=gear.angle, spine_lean_rad=0.18 - rec * 0.10, spine_bow=0.18,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=cL, contact_R=cR, prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        elif f < 524:
            # Phase 7B (10:05.92–10:06.83): Direct physical impact hurls Hero rightward (2280 -> 2440) on 22f native 1.0x knockdown_prone_rise!
            ik = f - 502
            hp = kd_clip[ik].copy()
            hx_cur = hp.joints["hip"][0]
            u_fly = clamp(ik / 15.0, 0.0, 1.0)
            g_pos = lerp_v2((2225.0, 470.0), (2690.0, gy - 22.0), 1.0 - (1.0 - u_fly) ** 1.7)
            g_pos = (g_pos[0], g_pos[1] - 4.0 * u_fly * (1.0 - u_fly) * 195.0)
            gear = HeroGearState(
                active=True, kind="func_cannon", held=False,
                pos=g_pos, angle=lerp(math.pi + 0.26, math.pi + 3.2, u_fly),
                pump_offset=0.0, recoil=0.0, alpha=max(0.0, 1.0 - max(0.0, (ik - 16) / 6.0)),
            )

        elif f < 548:
            # Phase 7C (10:06.83–10:07.83): Hero raises `[` Bracket Shield vs 36-number floor avalanche -> pierced at f=539!
            u_in = clamp((f - 523) / 4.0, 0.0, 1.0)
            u_skid1 = _smoothstep((f - 529) / 10.0)
            u_blast = _smoothstep((f - 539) / 9.0)
            hx_cur = lerp(kd_end_hip[0], 2445.0, u_in) + 45.0 * u_skid1 + 105.0 * u_blast
            hy_cur = lerp(kd_end_hip[1], gy - 50.0, u_in)
            is_moving = (f < 528) or (529 <= f <= 547)
            fL_cur, fR_cur = (hx_cur + 46.0, gy), (hx_cur - 44.0, gy)
            cL, cR = (not is_moving), (not is_moving)

            sh_rec = 0.95 if f in (532, 536, 539) else (0.35 if 530 <= f <= 539 else 0.0)
            if f < 541:
                gear = HeroGearState(
                    active=True, kind="bracket_shield", held=True,
                    pos=(hx_cur - 48.0, hy_cur - 22.0),
                    angle=math.pi, recoil=sh_rec, alpha=1.0,
                )
                hr_t, hl_t = gear.compute_hand_targets(-1.0)
            else:
                u_sh = clamp((f - 541) / 6.0, 0.0, 1.0)
                gear = HeroGearState(
                    active=True, kind="bracket_shield", held=False,
                    pos=(hx_cur - 58.0 + u_sh * 95.0, hy_cur - 42.0 - u_sh * 90.0),
                    angle=math.pi + u_sh * 2.2, recoil=0.0, alpha=max(0.0, 1.0 - u_sh),
                )
                hr_t = lerp_v2((hx_cur - 48.0, hy_cur - 38.0), (hx_cur - 12.0, hy_cur - 56.0), u_sh)
                hl_t = lerp_v2((hx_cur - 48.0, hy_cur - 6.0), (hx_cur - 22.0, hy_cur - 52.0), u_sh)

            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_cur, foot_R=fR_cur,
                hilt=hr_t, blade_angle=math.pi, spine_lean_rad=0.26 - sh_rec * 0.14, spine_bow=0.22,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=cL, contact_R=cR, is_hitstop=(f == 539), prev_pose=prev_hero,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        else:
            # Phase 7D (10:07.83–10:09.00): Low crouch + semi-circular `i` Umbrella Dome parrying 1720 px Riemann Wall at f=564!
            u_cr = _smoothstep((f - 548) / 5.0)
            hx_cur = 2595.0
            fL_pin, fR_pin = (2641.0, gy), (2551.0, gy)
            imp_drop = 9.0 * math.exp(-max(0, f - 567) * 0.55) if f >= 567 else 0.0
            hy_cur = lerp(gy - 50.0, gy - CROUCH_HIP_H, u_cr) + imp_drop
            rot_hub = (hx_cur - 10.0, hy_cur - 58.0)
            shatter_u = (f - 570) / 6.0 if f >= 570 else -1.0
            gear = HeroGearState(
                active=True, kind="rotor_shield", held=(f < 570),
                pos=rot_hub, angle=-math.pi * 0.5,
                rotor_angle=(f - 548) * 1.15, rotor_span=2.85, shatter_u=shatter_u, alpha=1.0,
            )
            if f < 570:
                hr_t, hl_t = gear.compute_hand_targets(-1.0)
            else:
                u_rec = clamp((f - 569) / 6.0, 0.0, 1.0)
                hr_t = lerp_v2((rot_hub[0] + 6.0, rot_hub[1] + 5.0), (hx_cur - 46.0, hy_cur - 22.0), u_rec)
                hl_t = lerp_v2((rot_hub[0] - 6.0, rot_hub[1] + 5.0), (hx_cur + 38.0, hy_cur - 16.0), u_rec)
            hp = solve_hero_from_weapon(
                hip=(hx_cur, hy_cur), foot_L=fL_pin, foot_R=fR_pin,
                hilt=hr_t, blade_angle=-math.pi * 0.5, spine_lean_rad=0.14, spine_bow=0.20,
                facing=-1.0, two_handed=False, offhand_target=hl_t,
                contact_L=True, contact_R=True, is_hitstop=(567 <= f <= 569),
                prev_pose=prev_hero, strict_handle_grip=False, avoid_head_blade_len=0.0,
            )

        hp.ring_phase = t * 1.45
        prev_hero = hp

        # =====================================================================
        # 2. EULER TITAN BOSS FORMATION, 1930 px `∫_0^∞` HALBERD & REAL COMBAT
        # =====================================================================
        tb = TitanBossState(active=True, base_pos=(350.0, gy))
        if f < 168:
            tb.phase = "seed_fractions"
            tb.morph_u = clamp(f / 128.0, 0.0, 1.0)
            tb.seed_clones = _build_seed_clones(f, tb.base_pos[0], gy, clone_ea)

        elif f < 272:
            u_rise = _smoothstep((f - 168) / 96.0)
            tb.phase = "rising"
            tb.morph_u = u_rise
            tb.pelvis_lean_px = 18.0 * math.sin(u_rise * math.pi)
            tb.squash_y = 1.0 - 0.06 * math.sin(u_rise * math.pi * 5.0)
            tb.torso_lean_rad = 0.06 * math.sin(u_rise * math.pi)
            tb.crown_rot_rad = -0.08 * (1.0 - u_rise)
            tb.pilot_facing = 1.0
            u_arm = _smoothstep((f - 220) / 48.0)
            tb.wrist_L_target = (lerp(180.0, -230.0, u_arm), lerp(-240.0, -350.0, u_arm))
            tb.wrist_R_target = (lerp(520.0, 930.0, u_arm), lerp(-240.0, -350.0, u_arm))
            tb.claw_L_angle = math.pi
            tb.claw_R_angle = 0.0

        elif f < 348:
            # Phase 5–6A: Right Σ Claw catches rays (`lim_{x -> ∞}`), Left Σ Claw starts gliding in early at f=340!
            tb.phase = "assembled"
            br = math.sin(f * 0.16)
            u_catch = _smoothstep((f - 306) / 14.0)
            u_comp = _smoothstep((f - 322) / 22.0)
            tb.pelvis_lean_px = lerp(0.0, 32.0, u_catch) + br * 4.0
            tb.torso_lean_rad = lerp(0.0, 0.08, u_catch)
            tb.crown_rot_rad = lerp(0.0, 0.06, u_catch)
            # Early smooth glide of Left Σ Claw starting f=340 so f=348..357 stays < 85 px/f!
            u_l_early = _smoothstep((f - 340) / 17.0)
            tb.wrist_L_target = lerp_v2((-205.0, -335.0 + br * 12.0), (260.0, -145.0), u_l_early)
            tb.wrist_R_target = (lerp(905.0, 740.0, u_catch), lerp(-345.0, -245.0, u_catch))
            tb.claw_L_angle = lerp(math.pi, 0.35, u_l_early)
            tb.claw_R_angle = lerp(0.0, 0.36, u_catch)

            if f >= 316:
                tb.lim_pos = (tb.wrist_R_target[0] + 24.0, tb.wrist_R_target[1] + 6.0)
                if f < 342:
                    vals = ("x → 8", "x → 19", "x → 34", "x → 56", "x → 78", "x → 98", "x → ∞")
                    tb.lim_counter_text = vals[min(len(vals) - 1, int((f - 316) / 4))]
                    tb.lim_orb_r = lerp(22.0, 72.0, math.sin(u_comp * math.pi * 0.85))
                else:
                    tb.lim_counter_text = "x → ∞"
                    tb.lim_orb_r = max(0.0, 68.0 * (1.0 - (f - 342) / 6.0))
                    tb.staff_active = True
                    tb.staff_curl = 0.0
                    tb.staff_scale_len = 0.48
                    tb.staff_glow = 1.0
                    tb.staff_center = (tb.wrist_R_target[0], tb.wrist_R_target[1] + 120.0)
                    tb.staff_angle = -math.pi * 0.5 + 0.42
                    tb.staff_held_R = True
                    tb.staff_grip_off_R = 120.0
                    if f == 344:
                        add_ring(f, tb.lim_pos, max_r=260.0, dur=0.45, shake=(120.0, -90.0, 0.35))
                        add_clash(f, tb.lim_pos, power=1.05, n_sparks=20)
                if f < 344:
                    for ri in range(9):
                        spread = (ri - 4) * 38.0 * (1.0 - u_comp * 0.85)
                        rays_frame.append({
                            "kind": "ray",
                            "p0": (1580.0, 445.0 + spread * 1.4),
                            "p1": (tb.lim_pos[0], tb.lim_pos[1] + spread * 0.25),
                            "width": 4.2, "alpha": 0.72 * (1.0 - u_comp * 0.25),
                        })

        elif f < 414:
            # Phase 6B: Two-claw twirl expanding rod -> full 1930 px base-gripped `∫_0^∞`, planting `0` at floor (f=370) & Dirichlet terms!
            tb.phase = "assembled"
            tb.staff_active = True
            if f < 358:
                u_in = _smoothstep((f - 348) / 10.0)
                u_l_early = _smoothstep((f - 340) / 18.0)
                tb.pelvis_lean_px = lerp(32.0, 4.0, u_in)
                tb.torso_lean_rad = lerp(0.08, 0.0, u_in)
                tb.staff_center = lerp_v2((740.0, -125.0), (350.0, -15.0), u_in)
                tb.staff_angle = lerp(-math.pi * 0.5 + 0.42, -math.pi * 0.5 - 0.14, u_in)
                tb.staff_scale_len = lerp(0.48, 0.74, u_in)
                tb.staff_curl = clamp(u_in * 0.45, 0.0, 1.0)
                tb.staff_glow = 1.0
                tb.staff_held_L = False
                tb.staff_held_R = True
                tb.staff_grip_off_R = lerp(120.0, 145.0, u_in)
                tb.wrist_L_target = lerp_v2((-205.0, -335.0), (315.0, -125.0), u_l_early)
                tb.claw_L_angle = lerp(math.pi, 0.35, u_l_early)
            elif f < 370:
                u_tw = _smoothstep((f - 358) / 12.0)
                tb.pelvis_lean_px = lerp(4.0, -28.0, u_tw)
                tb.torso_lean_rad = lerp(0.0, -0.06, u_tw)
                # Plant `0` butt cleanly onto ground_y at x=120!
                tb.staff_center = lerp_v2((350.0, -15.0), (120.0, gy - STAFF_BACK_LEN + 10.0), u_tw)
                tb.staff_angle = lerp(-math.pi * 0.5 - 0.14, -math.pi * 0.5, u_tw)
                tb.staff_scale_len = lerp(0.74, 1.0, u_tw)
                tb.staff_curl = clamp(0.45 + u_tw * 0.65, 0.0, 1.0)
                tb.staff_glow = 1.0 - 0.55 * u_tw
                tb.staff_held_L = True
                tb.staff_grip_off_L = lerp(110.0, 620.0, u_tw)
                if f < 365:
                    tb.staff_held_R = True
                    tb.staff_grip_off_R = lerp(145.0, 420.0, clamp((f - 358) / 7.0, 0.0, 1.0))
                else:
                    u_rel = _smoothstep((f - 364) / 18.0)
                    if f == 365 and prev_titan is not None:
                        rel_r_365 = prev_titan.wrist_R
                    tb.staff_held_R = False
                    wr_lin = lerp_v2(rel_r_365, (775.0, -310.0), u_rel)
                    tb.wrist_R_target = (wr_lin[0], wr_lin[1] + 4.0 * u_rel * (1.0 - u_rel) * 175.0)
                    tb.claw_R_angle = lerp(-0.3, 0.15, u_rel)
            else:
                u_ch = (f - 370) / 44.0
                slam_sq = 0.09 * math.exp(-(f - 370) * 0.45)
                tb.pelvis_lean_px = lerp(-28.0, -10.0, u_ch)
                tb.squash_y = 1.0 - slam_sq
                tb.staff_center = (120.0, gy - STAFF_BACK_LEN + 10.0)
                tb.staff_angle = -math.pi * 0.5
                tb.staff_scale_len = 1.0
                tb.staff_curl = 1.0
                tb.staff_glow = 0.35 + 0.65 * math.sin(clamp((f - 388) / 24.0, 0.0, 1.0) * math.pi)
                tb.staff_held_L = True
                tb.staff_held_R = False
                tb.staff_grip_off_L = 620.0  # Left Σ Claw grips towering vertical `∫_0^∞` cleanly at shoulder height!
                u_rel = _smoothstep((f - 364) / 18.0)
                wr_lin = lerp_v2(rel_r_365, (775.0, -310.0 + math.sin(f * 0.25) * 16.0), u_rel)
                tb.wrist_R_target = (wr_lin[0], wr_lin[1] + 4.0 * u_rel * (1.0 - u_rel) * 175.0)
                tb.claw_R_angle = 0.15
                if f >= 384:
                    tb.dirichlet_terms_u = clamp((f - 384) / 28.0, 0.0, 1.0)
                if f == 370:
                    add_ring(f, (120.0, gy - 4.0), max_r=310.0, dur=0.50, shake=(0.0, 180.0, 0.42))
                    add_clash(f, (120.0, gy - 4.0), power=1.0, n_sparks=16)

        elif f < 438:
            # Phase 6C (10:02.25–10:03.25): Dramatic Σ Crown close-up — `∫_0^∞` stays cleanly vertical on LEFT (00:18.0 LEFT!)
            tb.phase = "assembled"
            u_g = _smoothstep((f - 414) / 23.0)
            tb.pelvis_lean_px = lerp(-10.0, 4.0, u_g)
            tb.crown_rot_rad = lerp(0.0, 0.08, u_g)
            tb.pilot_facing = 1.0
            tb.pilot_lean_rad = lerp(0.0, 0.26, u_g)
            tb.pilot_tail_lance = math.sin(clamp((f - 420) / 14.0, 0.0, 1.0) * math.pi)
            tb.pilot_chirp_u = (f - 422) / 10.0 if 422 <= f <= 432 else -1.0
            tb.staff_active = True
            tb.staff_center = (120.0, gy - STAFF_BACK_LEN + 10.0)
            tb.staff_angle = -math.pi * 0.5
            tb.staff_scale_len = 1.0
            tb.staff_curl = 1.0
            tb.staff_glow = 0.45
            tb.staff_held_L = True
            tb.staff_held_R = False
            tb.staff_grip_off_L = 620.0
            # Right arm stays cleanly arched out-right (NEVER tangled across e^(iπ)!)
            tb.wrist_R_target = (lerp(775.0, 740.0, u_g), lerp(-310.0, -210.0, u_g))
            tb.claw_R_angle = lerp(0.15, 0.35, u_g)

        else:
            # =================================================================
            # PHASE 7 (18.25–24.00 s): TRUE ALAN BECKER WIDE-SCALE BOSS COMBAT!
            #   Base-gripped 1930 px `∫_0^∞` Halberd, 2-Frame `u**3.4` Whips,
            #   Hard Collision Hitstop & 0.0 px Impact Contact Accuracy!
            # =================================================================
            tb.phase = "assembled"
            tb.staff_active = True
            tb.staff_scale_len = 1.0
            tb.staff_curl = 1.0
            tb.pilot_facing = 1.0

            # Smooth dynamic Titan surge forward across the arena (`350 -> 920`) so `∫_0^∞` covers Hero completely!
            if f < 448:
                bx_t = lerp(350.0, 760.0, _smoothstep((f - 438) / 10.0))
            elif f < 504:
                bx_t = lerp(760.0, 860.0, _smoothstep((f - 486) / 16.0))
            elif f < 556:
                bx_t = lerp(860.0, 910.0, _smoothstep((f - 524) / 24.0))
            else:
                bx_t = lerp(910.0, 940.0, _smoothstep((f - 556) / 8.0))
            tb.base_pos = (bx_t, gy)

            # ---- EXCHANGE 1 (f=438..465): 2-Frame Upward Whip Reflecting Continuous Beam #1! ----
            if f < 466:
                tb.bg_wave_alpha = clamp((f - 446) / 8.0, 0.0, 1.0) * 0.85
                if f < 452:
                    # Coiled low-left anticipation (`f=438..451`) keeping base comfortably inside BOTH shoulders' reach!
                    u_c = _smoothstep((f - 438) / 14.0)
                    tb.pelvis_lean_px = lerp(4.0, -68.0, u_c)
                    tb.torso_lean_rad = lerp(0.02, -0.20, u_c)
                    tb.crown_rot_rad = lerp(0.08, -0.16, u_c)
                    tb.staff_center = lerp_v2((120.0, 365.0), (bx_t - 45.0, 15.0), u_c)
                    tb.staff_angle = lerp(-math.pi * 0.5, -2.42, u_c)
                    tb.staff_held_L = True
                    tb.staff_grip_off_L = lerp(620.0, 65.0, u_c)
                    # Smoothly bring Right Σ Claw onto upper base grip (`off = 225`) by f=448 (well within reach!)
                    if f < 448:
                        u_gr = _smoothstep((f - 438) / 10.0)
                        u48 = _smoothstep((448 - 438) / 14.0)
                        sc48 = lerp_v2((120.0, 365.0), (760.0 - 45.0, 15.0), u48)
                        sa48 = lerp(-math.pi * 0.5, -2.42, u48)
                        gp48 = (sc48[0] + math.cos(sa48) * 225.0, sc48[1] + math.sin(sa48) * 225.0)
                        tb.staff_held_R = False
                        tb.wrist_R_target = lerp_v2((740.0, -210.0), gp48, u_gr)
                    else:
                        tb.staff_held_R = True
                        tb.staff_grip_off_R = 225.0
                elif f <= 454:
                    # 2-FRAME BALLISTIC WHIP (`u ** 3.4` — zero braking before beam collision at f=454!)
                    u_w = ((f - 452) / 2.0) ** 3.4
                    tb.pelvis_lean_px = lerp(-68.0, 125.0, u_w)
                    tb.torso_lean_rad = lerp(-0.20, 0.30, u_w)
                    tb.crown_rot_rad = lerp(-0.16, 0.24, u_w)
                    tb.staff_center = lerp_v2((bx_t - 45.0, 15.0), (bx_t + 175.0, 145.0), u_w)
                    tb.staff_angle = lerp(-2.42, -0.52, u_w)
                    tb.staff_glow = 0.95
                    tb.staff_held_L = True; tb.staff_held_R = True
                    tb.staff_grip_off_L = 65.0; tb.staff_grip_off_R = 225.0
                else:
                    # Hitstop (f=454..456) + weighted follow-through holding mirror angle against beam!
                    u_f = _smoothstep((f - 456) / 9.0)
                    tb.pelvis_lean_px = lerp(125.0, 88.0, u_f)
                    tb.torso_lean_rad = lerp(0.30, 0.18, u_f)
                    tb.crown_rot_rad = lerp(0.24, 0.14, u_f)
                    tb.staff_center = lerp_v2((bx_t + 175.0, 145.0), (bx_t + 165.0, 120.0), u_f)
                    tb.staff_angle = lerp(-0.52, -0.34, u_f)
                    tb.staff_glow = 0.65 * (1.0 - 0.6 * u_f)
                    tb.staff_held_L = True; tb.staff_held_R = True
                    tb.staff_grip_off_L = 65.0; tb.staff_grip_off_R = 225.0

            # ---- EXCHANGE 2 (f=466..487): 2-Frame Down-Right Whip Reflecting Continuous Beam #2! ----
            elif f < 488:
                tb.bg_wave_alpha = 0.85 * (1.0 - clamp((f - 480) / 8.0, 0.0, 1.0))
                if f < 474:
                    u_c = _smoothstep((f - 466) / 8.0)
                    tb.pelvis_lean_px = lerp(88.0, -55.0, u_c)
                    tb.torso_lean_rad = lerp(0.18, -0.16, u_c)
                    tb.crown_rot_rad = lerp(0.14, -0.12, u_c)
                    # Keep staff_center cleanly right-of-crown so elbow_R never crosses shoulder line!
                    tb.staff_center = lerp_v2((bx_t + 165.0, 120.0), (bx_t + 145.0, -55.0), u_c)
                    tb.staff_angle = lerp(-0.34, -1.62, u_c)
                elif f <= 476:
                    # 2-FRAME BALLISTIC WHIP (`u ** 3.4`!) cleanly intercepting & reflecting Beam #2!
                    u_w = ((f - 474) / 2.0) ** 3.4
                    tb.pelvis_lean_px = lerp(-55.0, 138.0, u_w)
                    tb.torso_lean_rad = lerp(-0.16, 0.34, u_w)
                    tb.crown_rot_rad = lerp(-0.12, 0.28, u_w)
                    tb.staff_center = lerp_v2((bx_t + 145.0, -55.0), (bx_t + 175.0, 52.0), u_w)
                    tb.staff_angle = lerp(-1.62, 0.38, u_w)
                    tb.staff_glow = 0.95
                else:
                    u_f = _smoothstep((f - 478) / 9.0)
                    tb.pelvis_lean_px = lerp(138.0, 95.0, u_f)
                    tb.torso_lean_rad = lerp(0.34, 0.20, u_f)
                    tb.crown_rot_rad = lerp(0.28, 0.14, u_f)
                    tb.staff_center = lerp_v2((bx_t + 175.0, 52.0), (bx_t + 150.0, 38.0), u_f)
                    tb.staff_angle = lerp(0.38, 0.22, u_f)
                    tb.staff_glow = 0.45 * (1.0 - u_f)
                tb.staff_held_L = True; tb.staff_held_R = True
                tb.staff_grip_off_L = 55.0; tb.staff_grip_off_R = 225.0

            # ---- EXCHANGE 3 (f=488..516): Floor-Sweeping 1720 px Cleave Directly Through Hero at f=502! ----
            elif f < 517:
                tgt3 = (2280.0, gy - 26.0)
                sc_hit3 = (860.0 + 215.0, -20.0)
                ang_hit3 = math.atan2(tgt3[1] - sc_hit3[1], tgt3[0] - sc_hit3[0])  # Exact 0.00 px aim through Hero!
                if f < 499:
                    u_c = _smoothstep((f - 488) / 11.0)
                    tb.pelvis_lean_px = lerp(95.0, -88.0, u_c)
                    tb.squash_y = lerp(1.0, 1.07, u_c)
                    tb.torso_lean_rad = lerp(0.20, -0.28, u_c)
                    tb.crown_rot_rad = lerp(0.14, -0.24, u_c)
                    tb.staff_center = lerp_v2((bx_t + 150.0, 38.0), (bx_t - 20.0, -105.0), u_c)
                    tb.staff_angle = lerp(0.22, -2.32, u_c)
                elif f <= 502:
                    # 3-FRAME BALLISTIC CLEAVE (`u ** 3.4`!) slamming straight through Hero at f=502!
                    u_w = ((f - 499) / 3.0) ** 3.4
                    tb.pelvis_lean_px = lerp(-88.0, 165.0, u_w)
                    tb.squash_y = lerp(1.07, 0.89, u_w)
                    tb.torso_lean_rad = lerp(-0.28, 0.44, u_w)
                    tb.crown_rot_rad = lerp(-0.24, 0.36, u_w)
                    tb.staff_center = lerp_v2((bx_t - 20.0, -105.0), sc_hit3, u_w)
                    tb.staff_angle = lerp(-2.32, ang_hit3, u_w)
                    tb.staff_glow = 1.0
                elif f <= 504:
                    # Hard 2-frame impact hitstop right on Hero / floor!
                    trem = 4.0 if f == 503 else -3.0
                    tb.pelvis_lean_px = 165.0 + trem
                    tb.squash_y = 0.89
                    tb.torso_lean_rad = 0.44
                    tb.crown_rot_rad = 0.36
                    tb.staff_center = sc_hit3
                    tb.staff_angle = ang_hit3
                    tb.staff_glow = 0.90
                else:
                    # Recoil sweep back up-left (`f=505..516`)!
                    u_r = _smoothstep((f - 504) / 12.0)
                    tb.pelvis_lean_px = lerp(165.0, -15.0, u_r)
                    tb.squash_y = lerp(0.89, 1.0, u_r)
                    tb.torso_lean_rad = lerp(0.44, 0.04, u_r)
                    tb.crown_rot_rad = lerp(0.36, 0.04, u_r)
                    tb.staff_center = lerp_v2(sc_hit3, (bx_t - 110.0, -155.0), u_r)
                    tb.staff_angle = lerp(ang_hit3, -2.58, u_r)
                    tb.staff_glow = max(0.0, 0.7 - u_r)
                tb.staff_held_L = True
                tb.staff_held_R = (f < 516)
                tb.staff_grip_off_L = 55.0
                tb.staff_grip_off_R = 225.0
                if f == 515 and prev_titan is not None:
                    rel_r_516 = prev_titan.wrist_R
                if f == 516:
                    tb.wrist_R_target = rel_r_516
                if f == 502:
                    boss_impacts.append({"frame": f, "target": tgt3})
                    add_ring(f, tgt3, max_r=420.0, dur=0.52, shake=(420.0, 260.0, 0.62))
                    add_clash(f, tgt3, power=1.45, n_sparks=28)

            # ---- EXCHANGE 4 (f=517..547): 36-Number Floor Avalanche + Direct 2-Frame `∫_0^∞` Spear Pierce on `[` at f=539! ----
            elif f < 548:
                tgt4 = (2442.0, gy - 66.0)   # Exact `[` Bracket Shield wall at f=539!
                sc_hit4 = (905.0 + 175.0, 125.0)
                ang_hit4 = math.atan2(tgt4[1] - sc_hit4[1], tgt4[0] - sc_hit4[0])  # 0.00 px exact pierce!
                if f < 537:
                    u_av = _smoothstep((f - 517) / 14.0)
                    tb.pelvis_lean_px = lerp(-15.0, 65.0, u_av)
                    tb.torso_lean_rad = lerp(0.04, 0.22, u_av)
                    tb.crown_rot_rad = lerp(0.04, 0.16, u_av)
                    tb.staff_center = lerp_v2((bx_t - 110.0, -155.0), (bx_t - 145.0, -120.0), u_av)
                    tb.staff_angle = lerp(-2.58, -2.72, u_av)
                    tb.staff_held_L = True
                    tb.staff_held_R = False
                    tb.staff_grip_off_L = 55.0
                    # Right Arm arches gracefully DOWNWARD toward the floor like a hose pouring the 36-number avalanche (00:21.83 LEFT!)
                    tb.wrist_R_target = lerp_v2(rel_r_516, (bx_t + 365.0, 215.0), u_av)
                    tb.claw_R_angle = lerp(0.25, 0.78, u_av)
                elif f <= 539:
                    # 2-FRAME BALLISTIC SPEAR THRUST (`u ** 3.4`!) piercing directly into `[` Shield!
                    u_w = ((f - 537) / 2.0) ** 3.4
                    tb.pelvis_lean_px = lerp(65.0, 155.0, u_w)
                    tb.torso_lean_rad = lerp(0.22, 0.36, u_w)
                    tb.crown_rot_rad = lerp(0.16, 0.28, u_w)
                    tb.staff_center = lerp_v2((bx_t - 145.0, -120.0), sc_hit4, u_w)
                    tb.staff_angle = lerp(-2.72, ang_hit4, u_w)
                    tb.staff_glow = 0.95
                    tb.staff_held_L = True; tb.staff_held_R = (f >= 539)
                    tb.staff_grip_off_L = 55.0; tb.staff_grip_off_R = 225.0
                    tb.wrist_R_target = (sc_hit4[0] + math.cos(ang_hit4) * 225.0, sc_hit4[1] + math.sin(ang_hit4) * 225.0)
                elif f <= 541:
                    # Hard 2-frame impact hitstop shattering `[`!
                    tb.pelvis_lean_px = 155.0
                    tb.torso_lean_rad = 0.36
                    tb.crown_rot_rad = 0.28
                    tb.staff_center = sc_hit4
                    tb.staff_angle = ang_hit4
                    tb.staff_glow = 0.85
                    tb.staff_held_L = True; tb.staff_held_R = True
                    tb.staff_grip_off_L = 55.0; tb.staff_grip_off_R = 225.0
                else:
                    # Sweep overhead to begin final coil!
                    u_r = _smoothstep((f - 541) / 6.0)
                    tb.pelvis_lean_px = lerp(155.0, 10.0, u_r)
                    tb.torso_lean_rad = lerp(0.36, -0.05, u_r)
                    tb.crown_rot_rad = lerp(0.28, -0.04, u_r)
                    tb.staff_center = lerp_v2(sc_hit4, (bx_t + 40.0, -165.0), u_r)
                    tb.staff_angle = lerp(ang_hit4, -1.65, u_r)
                    tb.staff_held_L = True; tb.staff_held_R = True
                    tb.staff_grip_off_L = 55.0; tb.staff_grip_off_R = 225.0

                if f == 539:
                    boss_impacts.append({"frame": f, "target": tgt4})
                    add_ring(f, tgt4, max_r=380.0, dur=0.46, shake=(380.0, 110.0, 0.56))
                    add_clash(f, tgt4, power=1.35, n_sparks=26)

                # Dense floor-hugging 36-number avalanche pouring out of Right Σ Claw into `[` Shield (f=524..546)!
                if 524 <= f <= 546:
                    src_p = (bx_t + 365.0, 235.0)
                    shield_x = hx_cur - 62.0
                    for ni, txt in enumerate(avalanche_tokens):
                        f_go = 524 + (ni % 12) * 0.95
                        age = f - f_go
                        if age < 0.0:
                            continue
                        u_n = age / 7.2
                        floor_h = 18.0 + (ni % 5) * 26.0
                        if u_n <= 1.0:
                            # Surges sharply down to floor & rolls horizontally into `[`!
                            nx = lerp(src_p[0], shield_x, u_n)
                            ny = lerp(src_p[1], gy - floor_h, min(1.0, u_n * 1.45))
                            rays_frame.append({
                                "kind": "num", "text": txt, "pos": (nx, ny),
                                "rot": 0.0, "size": 52.0, "alpha": 0.96,
                            })
                        elif u_n <= 2.1:
                            ud = u_n - 1.0
                            vy = -195.0 if ni % 2 == 0 else -75.0
                            vx = 240.0 if f >= 539 else -160.0
                            nx = shield_x + ud * (vx + (ni % 4) * 55.0)
                            ny = (gy - floor_h) + vy * ud + 280.0 * ud * ud
                            rays_frame.append({
                                "kind": "num", "text": txt, "pos": (nx, ny),
                                "rot": ud * (3.6 if ni % 2 == 0 else -3.8),
                                "size": 48.0, "alpha": max(0.0, 1.0 - ud / 1.1),
                            })
                    if f in (532, 536):
                        add_clash(f, (shield_x, gy - 75.0), power=0.90, n_sparks=14)

            # ---- EXCHANGE 5 (f=548..575): 17f Coiled Tension -> 2-Frame Cataclysmic 175 deg Cathedral Riemann Wall Slam at f=567 (00:23.67)! ----
            else:
                tgt5 = (2585.0, gy - 190.0)   # Exact upper rim of Hero's `i` Umbrella Dome at f=567!
                sc_hit5 = (940.0 + 215.0, 35.0)
                ang_hit5 = math.atan2(tgt5[1] - sc_hit5[1], tgt5[0] - sc_hit5[0])
                if f < 565:
                    u_c = _smoothstep((f - 548) / 13.0)
                    tb.pelvis_lean_px = lerp(10.0, -96.0, u_c)
                    tb.squash_y = lerp(1.0, 1.08, u_c)
                    tb.torso_lean_rad = lerp(-0.05, -0.30, u_c)
                    tb.crown_rot_rad = lerp(-0.04, -0.26, u_c)
                    tb.staff_center = lerp_v2((bx_t + 40.0, -165.0), (bx_t - 65.0, -210.0), u_c)
                    tb.staff_angle = lerp(-1.65, -2.86, u_c)
                elif f <= 567:
                    # 2-FRAME CATACLYSMIC FULL-BODY WHIP (`u ** 3.6`, 175 deg -> 0.00 px SLAM ON `i` DOME AT 00:23.67!)
                    u_w = ((f - 565) / 2.0) ** 3.6
                    tb.pelvis_lean_px = lerp(-96.0, 198.0, u_w)
                    tb.squash_y = lerp(1.08, 0.86, u_w)
                    tb.torso_lean_rad = lerp(-0.30, 0.54, u_w)
                    tb.crown_rot_rad = lerp(-0.26, 0.58, u_w)
                    tb.staff_center = lerp_v2((bx_t - 65.0, -210.0), sc_hit5, u_w)
                    tb.staff_angle = lerp(-2.86, ang_hit5, u_w)
                    tb.staff_glow = 1.0
                elif f <= 569:
                    # 3-FRAME HARD IMPACT HITSTOP with monumental 1720 px Riemann Grid Wall towering over tiny `i` Dome!
                    trem = 5.0 if f == 568 else -4.0
                    tb.pelvis_lean_px = 198.0 + trem
                    tb.squash_y = 0.86
                    tb.torso_lean_rad = 0.54
                    tb.crown_rot_rad = 0.58
                    tb.staff_center = sc_hit5
                    tb.staff_angle = ang_hit5
                    tb.staff_glow = 1.0
                else:
                    # Powerful recoil whip back up-left (`00:23.833` LEFT) as `i` Dome shatters!
                    u_r = _smoothstep((f - 569) / 6.0)
                    tb.pelvis_lean_px = lerp(198.0, 40.0, u_r)
                    tb.squash_y = lerp(0.86, 1.0, u_r)
                    tb.torso_lean_rad = lerp(0.54, 0.12, u_r)
                    tb.crown_rot_rad = lerp(0.58, 0.08, u_r)
                    tb.staff_center = lerp_v2(sc_hit5, (bx_t + 35.0, -145.0), u_r)
                    tb.staff_angle = lerp(ang_hit5, -2.55, u_r)
                    tb.staff_glow = max(0.0, 0.85 - u_r)
                tb.staff_held_L = True; tb.staff_held_R = True
                tb.staff_grip_off_L = 55.0; tb.staff_grip_off_R = 225.0
                if f == 567:
                    boss_impacts.append({"frame": f, "target": tgt5})
                    add_ring(f, tgt5, max_r=520.0, dur=0.55, shake=(480.0, -240.0, 0.65))
                    add_clash(f, tgt5, power=1.60, n_sparks=32)

        # Update trailing angle for the Monumental Clipped Riemann Grid Wall!
        if tb.staff_active:
            if prev_titan is None or not prev_titan.staff_active:
                staff_trail_ang = tb.staff_angle
            elif 567 <= f <= 569:
                # Hold the monumental 170 deg cathedral Riemann Grid Wall visible during the 3f impact hitstop (00:23.67 LEFT!)
                staff_trail_ang = wrap_angle(staff_trail_ang + wrap_angle(tb.staff_angle - staff_trail_ang) * 0.08)
            elif f in (454, 455, 476, 477, 502, 503, 539, 540):
                # Keep crisp wide Riemann Grid smear glowing right through each impact hitstop!
                staff_trail_ang = wrap_angle(staff_trail_ang + wrap_angle(tb.staff_angle - staff_trail_ang) * 0.14)
            else:
                lag = 0.28 if f >= 438 else 0.55
                staff_trail_ang = wrap_angle(staff_trail_ang + wrap_angle(tb.staff_angle - staff_trail_ang) * lag)
            tb.staff_trail_angle = staff_trail_ang

        # Solve Titan Boss 2-bone IK & base-gripped 1930 px Halberd endpoints!
        titan_actor.solve_kinematics(tb, prev_titan)
        prev_titan = tb

        # ---- REAL MIRROR BEAM REFLECTION PHYSICS for Phase 7 Exchanges 1 & 2! ----
        if (444 <= f <= 461) or (470 <= f <= 482):
            mp = gear.muzzle_pos()
            rd = gear.barrel_dir()
            hit = _ray_segment_intersection(mp, rd, tb.staff_p0, tb.staff_p1)
            if hit is not None and f in (454, 455, 456, 457, 458, 459, 460, 476, 477, 478, 479, 480, 481):
                p_hit, _ = hit
                # Incoming full-screen laser stops EXACTLY at p_hit on `∫_0^∞`!
                rays_frame.append({"kind": "ray", "p0": mp, "p1": p_hit, "width": 11.0, "alpha": 0.98})
                # Mirror reflection off the staff normal!
                sx, sy = math.cos(tb.staff_angle), math.sin(tb.staff_angle)
                nx, ny = -sy, sx
                dot = rd[0] * nx + rd[1] * ny
                ref_dx, ref_dy = rd[0] - 2.0 * dot * nx, rd[1] - 2.0 * dot * ny
                p_ref = (p_hit[0] + ref_dx * 2200.0, p_hit[1] + ref_dy * 2200.0)
                rays_frame.append({"kind": "ray", "p0": p_hit, "p1": p_ref, "width": 9.5, "alpha": 0.92})
                if f in (454, 476):
                    boss_impacts.append({"frame": f, "target": p_hit})
                    add_ring(f, p_hit, max_r=380.0, dur=0.45, shake=(310.0, -160.0, 0.50))
                    add_clash(f, p_hit, power=1.40, n_sparks=26)
            else:
                # Continuous full-screen laser beam streaking across the arena!
                p_far = (mp[0] + rd[0] * 2600.0, mp[1] + rd[1] * 2600.0)
                rays_frame.append({"kind": "ray", "p0": mp, "p1": p_far, "width": 9.5, "alpha": 0.95})

        # Advance Phase 5 discrete pump rays
        for r in active_rays:
            age = f - r["start_f"]
            if 0 <= age <= r["dur_f"]:
                head_d = age * r["speed"]
                tail_d = max(0.0, head_d - r["len"])
                dx, dy = r["dir"]
                p0 = (r["p0"][0] + dx * tail_d, r["p0"][1] + dy * tail_d)
                p1 = (r["p0"][0] + dx * head_d, r["p0"][1] + dy * head_d)
                al = 1.0 - max(0.0, (age - r["dur_f"] * 0.72) / (r["dur_f"] * 0.28))
                rays_frame.append({"kind": "ray", "p0": p0, "p1": p1, "width": r["width"], "alpha": al})

        # Camera + procedural rumble & impact shake
        cx, cy, cz = _eval_camera(f)
        if 80 <= f <= 130:
            amp = 2.8 * ((f - 80) / 50.0)
            cx += math.sin(f * 2.7) * amp
            cy += math.cos(f * 3.3) * amp

        rings_f: list[dict[str, Any]] = []
        puffs_f: list[dict[str, Any]] = []
        sparks_f: list[dict[str, Any]] = []
        for ev in raw_vfx:
            age_s = (f - ev["frame"]) / 24.0
            if age_s < 0.0:
                continue
            if ev["type"] == "ring":
                dur = ev["dur"]
                if age_s <= dur:
                    u = age_s / dur
                    rings_f.append({"pos": ev["pos"], "u": u, "max_r": ev["max_r"], "color": (1.0, 1.0, 1.0)})
                sh = ev.get("shake")
                if sh is not None and age_s <= sh[2]:
                    su = age_s / sh[2]
                    dec = math.exp(-su * 6.0) * math.cos(su * math.pi * 4.0)
                    cx += sh[0] * 0.09 * dec
                    cy += sh[1] * 0.09 * dec
            elif ev["type"] == "clash":
                if age_s <= 0.24:
                    puffs_f.append({"pos": ev["pos"], "u": age_s / 0.24, "glow_r": 120.0 * ev["power"]})
                if age_s <= 0.44:
                    u = age_s / 0.44
                    n_sp = ev["n_sparks"]
                    for si in range(n_sp):
                        ang = (si / float(n_sp)) * math.tau + ev["frame"] * 0.37
                        sparks_f.append({
                            "origin": ev["pos"],
                            "dir": (math.cos(ang), math.sin(ang)),
                            "u": u,
                            "r0": 22.0,
                            "travel": (175.0 + (si % 5) * 42.0) * ev["power"],
                            "len": 60.0 * ev["power"],
                            "color": (0.949, 0.824, 0.608) if (si % 3 == 0) else (1.0, 1.0, 1.0),
                        })

        frames.append(FrameState(
            frame_idx=f,
            ground_y=gy,
            show_floor=True,
            cam_pos=(cx, cy),
            cam_zoom=cz,
            hero=hp,
            hero_style=hero_style,
            titan_boss=tb,
            hero_gear=gear,
            math_rays=rays_frame,
            clash_puffs=puffs_f,
            sparks=sparks_f,
            rings=rings_f,
        ))

    music_segments = [
        (0.0, 7.2, "amb_duel_pulse.ogg", 0.28),
        (6.4, 18.6, "music_boss_tension.ogg", 0.34),
        (17.8, 24.0, "music_boss_phase2.ogg", 0.42),
    ]
    return frames, audio_cues, music_segments, boss_impacts


def build_side_by_side(our_mp4: Path, out_cmp_mp4: Path) -> None:
    if not REF_MP4.exists():
        return
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-ss", "585.0", "-t", "24.0", "-i", str(REF_MP4),
        "-i", str(our_mp4),
        "-filter_complex",
        "[0:v]fps=24,scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='ORIGINAL Animation vs. Math (09\\:45.0 - 10\\:09.0)':x=14:y=6:fontsize=17:fontcolor=0xF5D996[left];"
        "[1:v]scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='OURS avm_cairo_studio v3.1 (1930px Halberd, 2f Whips, 0px Impacts)':x=14:y=6:fontsize=17:fontcolor=0xA6F5C4[right];"
        "[left][right]hstack=inputs=2[v]",
        "-map", "[v]", "-map", "1:a:0",
        "-c:v", "libx264", "-crf", "17", "-preset", "fast", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k", "-shortest",
        str(out_cmp_mp4),
    ]
    subprocess.run(cmd, check=True)


def main() -> int:
    frames, audio_cues, music_segments, boss_impacts = build_boss_formation_24s("astrolabe")
    audit = audit_timeline(frames, clash_log=[], conservation_log=[], boss_impacts=boss_impacts)
    print("=== BOSS FORMATION 24S FLUIDITY & COMBAT PHYSICS AUDIT (v3.1) ===")
    print(json.dumps(audit, indent=2))

    wav_path = OUT_DIR / "boss_formation_24s_audio.wav"
    audio_res = mix_timeline_audio(len(frames), 24.0, audio_cues, music_segments, wav_path)
    print("=== BOSS FORMATION 24S AUDIO ===")
    print(json.dumps(audio_res, indent=2))

    mp4_path = OUT_DIR / "boss_formation_24s.mp4"
    renderer = CairoSceneRenderer()
    ren_res = renderer.render_to_mp4(frames, mp4_path, audio_wav=wav_path)
    print("=== BOSS FORMATION 24S RENDER ===")
    print(json.dumps(ren_res, indent=2))

    cmp_mp4 = OUT_DIR / "boss_vs_original_24s.mp4"
    build_side_by_side(mp4_path, cmp_mp4)
    print(f"SIDE_BY_SIDE_READY: {cmp_mp4}")

    out_json = OUT_DIR / "boss_formation_24s_godot_baked.json"
    exp_res = export_baked_timeline_json(frames, audio_cues, out_json, fps=24)
    print("=== GODOT EXPORT CHECK ===")
    print(json.dumps(exp_res, indent=2))

    if not audit["ok"] or not audio_res["ok"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
