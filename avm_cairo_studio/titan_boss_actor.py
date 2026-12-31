"""titan_boss_actor.py — Articulated Euler Titan Boss, 1930 px Base-Gripped ∫_0^∞ Halberd & Hero Gear.

Faithfully implements Alan Becker's Animation vs. Math Boss Formation & Battle (09:45.0–10:09.0):
  - Seed Fraction Expansion: ( + )/2 + ( − )/2i + 4 hopping e^(±iπ) clones -> Taylor/Trig Mecha Tree
  - 5-Tier Articulated `/ 2 / 2 / 2 / 2 / 2` Fraction Spine-Legs with deep 42° forward dive & S-curve shear
  - Stacked Taylor Torso `(-1)^n/(2n)! π^(2n) + π^(2n+1)(-1)^n/(2n+1)!`
  - Giant Rotated `Σ` (`n = ∞`) Crown cradling a living `BezierEulerActor` `e^(iπ)` pilot
  - Two Outward-Arching 2-Bone IK Formula Arms (`+e^(2i² log(...))`, `i sin(π)`, `e^(-i² log(1-i))`, `-cos(π)`)
    ending in `Σ_{n=0}^∞ (iπ)^n/n!` Claws physically welded near the `0` base handle (0.0 px grip error)
  - Colossal 1930 px Base-Gripped Calligraphic `∫_0^∞` Halberd (`STAFF_BACK_LEN=210`, `STAFF_FWD_LEN=1720`)
    sweeping a multi-layered Analytical Clipped Riemann Coordinate Grid Wall across the full sky!
  - Hero's `= f(∞)` Function Cannon (pumped `∞` piston in 2.5D grip), `[` Bracket Shield & `i` Rotor Umbrella Dome
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

import cairo

from .euler_actor import BezierEulerActor, EulerState
from .glyph_bezier import GlyphContour, draw_glyphs_cairo, draw_math_text, get_font_bank
from .kinematics_physics import lerp, point_segment_distance, wrap_angle
from .motion_db import solve_two_bone_soft

TITAN_UPPER_ARM = 235.0
TITAN_FOREARM = 225.0
STAFF_BACK_LEN = 210.0     # Butt handle down to '0' scroll
STAFF_FWD_LEN = 1720.0     # Colossal reach out to '∞' tip (1930 px total!)
STAFF_HALF_LEN = 470.0     # Legacy export alias
COL_SEP = (0.01, 0.012, 0.02, 0.94)


def clamp(v: float, lo: float, hi: float) -> float:
    return lo if v < lo else (hi if v > hi else v)


def _readable_rot(ang: float) -> float:
    """Keep formula text strictly right-side-up along any bone vector."""
    a = wrap_angle(ang)
    if math.cos(a) < 0.0:
        return wrap_angle(a + math.pi)
    return a


@dataclass
class HeroGearState:
    """Hero's Boss-fight mathematical weapons & shields with welded 2.5D hand targets."""
    active: bool = False
    kind: str = "func_cannon"   # "func_cannon" (= f(∞)) | "bracket_shield" ([) | "rotor_shield" (i dome)
    held: bool = True
    pos: tuple[float, float] = (0.0, 0.0)
    angle: float = math.pi
    pump_offset: float = 0.0    # [-16..+20 px] sliding offset of `∞` along barrel axis
    recoil: float = 0.0         # [0..1] muzzle flash & compression
    rotor_angle: float = -math.pi * 0.5
    rotor_span: float = 2.85
    shatter_u: float = -1.0     # 0..1 crisp geometric shatter burst
    alpha: float = 1.0

    def barrel_dir(self) -> tuple[float, float]:
        return (math.cos(self.angle), math.sin(self.angle))

    def muzzle_pos(self) -> tuple[float, float]:
        dx, dy = self.barrel_dir()
        return (self.pos[0] + dx * 158.0, self.pos[1] + dy * 158.0)

    def body_segment(self) -> tuple[tuple[float, float], tuple[float, float]]:
        """Solid front segment used for head-clearance checks."""
        dx, dy = self.barrel_dir()
        if self.kind == "func_cannon":
            return (
                (self.pos[0] + dx * 34.0, self.pos[1] + dy * 34.0),
                (self.pos[0] + dx * 148.0, self.pos[1] + dy * 148.0),
            )
        if self.kind == "bracket_shield":
            px, py = -dy, dx
            wx = self.pos[0] + dx * 16.0
            wy = self.pos[1] + dy * 16.0
            return ((wx - px * 70.0, wy - py * 70.0), (wx + px * 70.0, wy + py * 70.0))
        return (self.pos, (self.pos[0], self.pos[1] - 125.0))

    def compute_hand_targets(self, facing: float = -1.0) -> tuple[tuple[float, float], tuple[float, float]]:
        """Return exact (hand_R_tgt, hand_L_tgt) welded to ∞ piston / [ spine / i hub."""
        dx, dy = self.barrel_dir()
        if self.kind == "func_cannon":
            icx = self.pos[0] + dx * self.pump_offset
            icy = self.pos[1] + dy * self.pump_offset
            hand_r = (icx - dx * 10.0, icy - dy * 10.0 - 5.0)
            hand_l = (icx - dx * 12.0, icy - dy * 12.0 + 7.0)
            return hand_r, hand_l
        if self.kind == "bracket_shield":
            px, py = -dy, dx
            if py < 0.0:
                px, py = -px, -py
            hand_r = (self.pos[0] - px * 17.0, self.pos[1] - py * 17.0)
            hand_l = (self.pos[0] + px * 17.0, self.pos[1] + py * 17.0)
            return hand_r, hand_l
        # rotor_shield: overhead two-handed grip on the `i` umbrella hub
        return (self.pos[0] + 6.0, self.pos[1] + 5.0), (self.pos[0] - 6.0, self.pos[1] + 5.0)


@dataclass
class TitanBossState:
    """Complete articulated frame state of the Euler Titan Boss."""
    active: bool = False
    phase: str = "assembled"    # "seed_fractions" | "rising" | "assembled"
    morph_u: float = 1.0
    base_pos: tuple[float, float] = (350.0, 565.0)
    pelvis_lean_px: float = 0.0
    squash_y: float = 1.0
    torso_lean_rad: float = 0.0
    crown_rot_rad: float = 0.0
    # Living `e^(iπ)` pilot seated inside the giant Σ Crown
    pilot_lean_rad: float = 0.0
    pilot_facing: float = 1.0
    pilot_chirp_u: float = -1.0
    pilot_tail_lance: float = 0.0
    # Outward-arching 2-Bone IK Arm targets
    wrist_L_target: tuple[float, float] = (-260.0, -350.0)
    wrist_R_target: tuple[float, float] = (940.0, -350.0)
    elbow_L_pole: tuple[float, float] = (-0.90, -0.35)
    elbow_R_pole: tuple[float, float] = (0.90, -0.35)
    claw_L_angle: float = math.pi
    claw_R_angle: float = 0.0
    # Colossal 1930 px Base-Gripped ∫_0^∞ Halberd
    staff_active: bool = False
    staff_center: tuple[float, float] = (140.0, 355.0)   # Base-handle pivot near '0' scroll!
    staff_angle: float = -math.pi * 0.5                  # Direction from '0' butt -> '∞' tip
    staff_trail_angle: float = -math.pi * 0.5            # Trailing angle for Clipped Riemann Grid Wall
    staff_curl: float = 1.0                              # 0.0 = laser rod -> 1.0 = calligraphic ∫_0^∞
    staff_scale_len: float = 1.0                         # 0.45..1.0 length expansion during forging
    staff_glow: float = 0.0
    staff_held_L: bool = False
    staff_held_R: bool = False
    staff_grip_off_L: float = 45.0                       # Near '0' handle base!
    staff_grip_off_R: float = 215.0                      # Upper base grip!
    # Background diagonal parallel wave lines during beam reflections (10:04.6–10:05.7)
    bg_wave_alpha: float = 0.0
    # Formation / Forging overlays
    seed_clones: list[EulerState] = field(default_factory=list)
    lim_counter_text: str | None = None
    lim_pos: tuple[float, float] = (0.0, 0.0)
    lim_orb_r: float = 0.0
    dirichlet_terms_u: float = -1.0
    alpha: float = 1.0
    # Solved kinematics cache
    tier_centers: list[tuple[float, float]] = field(default_factory=list)
    torso_center: tuple[float, float] = (350.0, -100.0)
    crown_center: tuple[float, float] = (350.0, -355.0)
    shoulder_L: tuple[float, float] = (190.0, -355.0)
    elbow_L: tuple[float, float] = (-40.0, -310.0)
    wrist_L: tuple[float, float] = (-240.0, -355.0)
    shoulder_R: tuple[float, float] = (510.0, -355.0)
    elbow_R: tuple[float, float] = (730.0, -310.0)
    wrist_R: tuple[float, float] = (930.0, -355.0)
    staff_p0: tuple[float, float] = (140.0, 565.0)
    staff_p1: tuple[float, float] = (140.0, -1365.0)


class TitanBossActor:
    """High-speed pure-vector PyCairo renderer & 2-bone IK solver for the Euler Titan Boss."""

    def __init__(self) -> None:
        self.euler_actor = BezierEulerActor()
        bank = get_font_bank()

        # Pre-cache every typographic glyph contour ONCE
        self._sigma_crown, _ = bank.layout_math_string("Σ", 320.0)
        self._n_inf, _ = bank.layout_math_string("n = ∞", 46.0)
        self._sigma_claw, _ = bank.layout_math_string("Σ", 128.0)
        self._claw_sub, _ = bank.layout_math_string("n=0", 26.0)
        self._claw_sup, _ = bank.layout_math_string("∞", 32.0)
        self._claw_term, _ = bank.layout_math_string("(iπ)ⁿ", 28.0)
        self._claw_den, _ = bank.layout_math_string("n!", 26.0)

        self._t_num1, _ = bank.layout_math_string("(−1)ⁿ", 40.0)
        self._t_den1, _ = bank.layout_math_string("(2n)!", 40.0)
        self._t_mul1, _ = bank.layout_math_string("π^(2n) +", 52.0)
        self._t_num2, _ = bank.layout_math_string("π^(2n+1)(−1)ⁿ", 38.0)
        self._t_den2, _ = bank.layout_math_string("(2n+1)!", 38.0)

        self._uarm_L, _ = bank.layout_math_string("+ e^(2i² log((1−i)/(1+i)))", 38.0)
        self._farm_L, _ = bank.layout_math_string("i sin(π)", 50.0)
        self._uarm_R, _ = bank.layout_math_string("e^(−i² log(1−i))", 40.0)
        self._farm_R, _ = bank.layout_math_string("− cos(π)", 50.0)

        self._leg_2, _ = bank.layout_math_string("2", 86.0)
        self._leg_2i, _ = bank.layout_math_string("2i", 80.0)

        self._inf_lim, _ = bank.layout_math_string("∞", 96.0)
        self._zero_lim, _ = bank.layout_math_string("0", 84.0)
        self._dirichlet_terms: list[list[GlyphContour]] = [
            bank.layout_math_string(txt, 40.0)[0]
            for txt in (
                "e^(2i) sin(t)/t dt",
                "sin²(t)/t² dt",
                "sin³(t)/t³ dt",
                "sin⁴(t)/t⁴ dt",
                "sin⁵(t)/t⁵ dt",
            )
        ]

        self._seed_plus, _ = bank.layout_math_string("+", 56.0)
        self._seed_minus, _ = bank.layout_math_string("−", 56.0)
        self._seed_2, _ = bank.layout_math_string("2", 62.0)
        self._seed_2i, _ = bank.layout_math_string("2i", 62.0)
        self._seed_eip, _ = bank.layout_math_string("e^(iπ)", 54.0)
        self._seed_emip, _ = bank.layout_math_string("e^(−iπ)", 54.0)
        self._seed_trig, _ = bank.layout_math_string("cos(π) + i sin(π)", 42.0)
        self._seed_sigma_sm, _ = bank.layout_math_string("Σ", 90.0)

        self._gear_eq, _ = bank.layout_math_string("=", 76.0)
        self._gear_f, _ = bank.layout_math_string("f", 96.0)
        self._gear_lp, _ = bank.layout_math_string("(", 84.0)
        self._gear_rp, _ = bank.layout_math_string(")", 84.0)
        self._gear_inf, _ = bank.layout_math_string("∞", 72.0)
        self._gear_i, _ = bank.layout_math_string("i", 54.0)

    def solve_kinematics(self, st: TitanBossState, prev_st: TitanBossState | None = None) -> None:
        """Compute exact spine-leg S-curve, torso, crown, base-gripped 1930 px halberd, and outward 2-bone IK arms."""
        if not st.active:
            return

        bx, gy = st.base_pos
        rise = 1.0 if st.phase == "assembled" else (clamp(st.morph_u, 0.0, 1.0) if st.phase == "rising" else 0.0)
        sy = st.squash_y * (0.28 + 0.72 * rise)
        dh = 108.0 * sy

        tiers: list[tuple[float, float]] = []
        for k in range(5):
            u_k = (k + 1) / 5.0
            tx = bx + st.pelvis_lean_px * (u_k ** 1.45)
            ty = gy - 44.0 * sy - k * dh
            tiers.append((tx, ty))
        st.tier_centers = tiers

        px = bx + st.pelvis_lean_px
        py = gy - 548.0 * sy
        st.torso_center = (
            px + math.sin(st.torso_lean_rad) * 112.0 * (0.45 + 0.55 * rise),
            py - math.cos(st.torso_lean_rad) * 112.0 * (0.45 + 0.55 * rise),
        )
        crown_base = (
            px + math.sin(st.torso_lean_rad) * 230.0 * (0.45 + 0.55 * rise),
            py - math.cos(st.torso_lean_rad) * 230.0 * (0.45 + 0.55 * rise),
        )
        st.crown_center = (
            crown_base[0] + math.sin(st.crown_rot_rad) * 114.0,
            crown_base[1] - math.cos(st.crown_rot_rad) * 114.0,
        )

        cc, cs = math.cos(st.crown_rot_rad), math.sin(st.crown_rot_rad)
        sh_off = 162.0 * (0.45 + 0.55 * rise)
        st.shoulder_L = (st.crown_center[0] - cc * sh_off, st.crown_center[1] - cs * sh_off)
        st.shoulder_R = (st.crown_center[0] + cc * sh_off, st.crown_center[1] + cs * sh_off)

        # Base-gripped colossal ∫_0^∞ Halberd world endpoints!
        sl = clamp(st.staff_scale_len, 0.35, 1.25)
        sdx, sdy = math.cos(st.staff_angle), math.sin(st.staff_angle)
        back_l = STAFF_BACK_LEN * sl
        fwd_l = STAFF_FWD_LEN * sl
        st.staff_p0 = (st.staff_center[0] - sdx * back_l, st.staff_center[1] - sdy * back_l)
        st.staff_p1 = (st.staff_center[0] + sdx * fwd_l, st.staff_center[1] + sdy * fwd_l)

        max_arm = (TITAN_UPPER_ARM + TITAN_FOREARM) * 1.12

        def _clamp_staff_grip(sh: tuple[float, float], off: float) -> tuple[float, float]:
            pt = (st.staff_center[0] + sdx * off, st.staff_center[1] + sdy * off)
            if math.hypot(pt[0] - sh[0], pt[1] - sh[1]) <= max_arm:
                return pt
            seg_a = (st.staff_center[0] - sdx * (back_l - 45.0), st.staff_center[1] - sdy * (back_l - 45.0))
            seg_b = (st.staff_center[0] + sdx * (fwd_l - 120.0), st.staff_center[1] + sdy * (fwd_l - 120.0))
            _, q = point_segment_distance(sh, seg_a, seg_b)
            return q

        wL_tgt = _clamp_staff_grip(st.shoulder_L, st.staff_grip_off_L) if (st.staff_active and st.staff_held_L) else st.wrist_L_target
        wR_tgt = _clamp_staff_grip(st.shoulder_R, st.staff_grip_off_R) if (st.staff_active and st.staff_held_R) else st.wrist_R_target

        # Keep arms arching cleanly OUTSIDE the crown & Taylor torso (zero tangled text over e^(iπ)!)
        pole_L = st.elbow_L_pole
        pole_R = st.elbow_R_pole
        if wL_tgt[0] > st.crown_center[0] - 80.0:
            pole_L = (-0.92, -0.38)
        if wR_tgt[0] < st.crown_center[0] + 80.0:
            pole_R = (0.92, -0.38)

        is_whip = (
            prev_st is not None and prev_st.active and prev_st.staff_active and st.staff_active
            and abs(wrap_angle(st.staff_angle - prev_st.staff_angle)) >= 0.35
        )
        prev_el_L = None if is_whip else (prev_st.elbow_L if (prev_st is not None and prev_st.active and prev_st.phase == st.phase) else None)
        prev_el_R = None if is_whip else (prev_st.elbow_R if (prev_st is not None and prev_st.active and prev_st.phase == st.phase) else None)

        arm_scale = 0.35 + 0.65 * rise
        u_len = TITAN_UPPER_ARM * arm_scale
        f_len = TITAN_FOREARM * arm_scale

        st.elbow_L, st.wrist_L = solve_two_bone_soft(
            st.shoulder_L, wL_tgt, u_len, f_len, pole_L,
            max_stretch=1.18, prev_mid=prev_el_L, allow_continuity_override=(not is_whip),
        )
        st.elbow_R, st.wrist_R = solve_two_bone_soft(
            st.shoulder_R, wR_tgt, u_len, f_len, pole_R,
            max_stretch=1.18, prev_mid=prev_el_R, allow_continuity_override=(not is_whip),
        )

        # Soft silhouette clearance on elbows if still tucked inside crown/torso (preserves wrist grip!)
        for el_attr, sh_pt, wr_pt, side_x in (
            ("elbow_L", st.shoulder_L, st.wrist_L, -1.0),
            ("elbow_R", st.shoulder_R, st.wrist_R, 1.0),
        ):
            ex, ey = getattr(st, el_attr)
            for ref_c in (st.crown_center, st.torso_center):
                dx_c = ex - ref_c[0]
                dy_c = ey - ref_c[1]
                dc = math.hypot(dx_c, dy_c)
                if dc < 145.0:
                    push = (145.0 - dc) * 0.65
                    ex += side_x * push
                    ey -= push * 0.25
            setattr(st, el_attr, (ex, ey))

        if st.staff_active and st.staff_held_L:
            st.claw_L_angle = math.atan2(st.wrist_L[1] - st.elbow_L[1], st.wrist_L[0] - st.elbow_L[0])
        if st.staff_active and st.staff_held_R:
            st.claw_R_angle = math.atan2(st.wrist_R[1] - st.elbow_R[1], st.wrist_R[0] - st.elbow_R[0])

    # ------------------------------------------------------------------
    # Rendering: Phase 1-2 Seed Fractions (09:45.0 -> 09:52.0)
    # ------------------------------------------------------------------
    def _draw_seed_fractions(self, ctx: cairo.Context, st: TitanBossState) -> None:
        bx, gy = st.base_pos
        u = clamp(st.morph_u, 0.0, 1.0)
        col = (1.0, 1.0, 1.0, st.alpha)
        base_y = gy - 78.0

        ctx.save()
        expand = clamp((u - 0.30) / 0.70, 0.0, 1.0)
        wL = lerp(175.0, 290.0, expand)
        wR = lerp(195.0, 340.0, expand)
        lx0, lx1 = bx - 26.0 - wL, bx - 26.0
        rx0, rx1 = bx + 28.0, bx + 28.0 + wR

        ctx.set_source_rgba(*col)
        ctx.set_line_width(6.2)
        ctx.set_line_cap(cairo.LINE_CAP_BUTT)
        ctx.new_path()
        ctx.move_to(lx0, base_y); ctx.line_to(lx1, base_y)
        ctx.move_to(rx0, base_y); ctx.line_to(rx1, base_y)
        ctx.stroke()

        draw_glyphs_cairo(ctx, self._seed_2, 0.5 * (lx0 + lx1), base_y + 44.0, color=col)
        draw_glyphs_cairo(ctx, self._seed_plus, bx + 1.0, base_y + 4.0, scale_x=0.82, scale_y=0.82, color=col)
        draw_glyphs_cairo(ctx, self._seed_2i, 0.5 * (rx0 + rx1), base_y + 44.0, color=col)

        num_y = base_y - 40.0
        if u < 0.36:
            draw_glyphs_cairo(ctx, self._seed_plus, 0.5 * (lx0 + lx1), num_y, scale_x=0.72, scale_y=0.72, color=col)
            draw_glyphs_cairo(ctx, self._seed_minus, 0.5 * (rx0 + rx1), num_y, scale_x=0.72, scale_y=0.72, color=col)
            slot_specs = (
                (0.16, self._seed_eip,  0.5 * (lx0 + lx1) - 52.0, num_y),
                (0.21, self._seed_emip, 0.5 * (lx0 + lx1) + 54.0, num_y),
                (0.26, self._seed_eip,  0.5 * (rx0 + rx1) - 56.0, num_y),
                (0.31, self._seed_emip, 0.5 * (rx0 + rx1) + 58.0, num_y),
            )
            for t_lock, glyphs, sx, sy in slot_specs:
                if u >= t_lock:
                    pop = 1.0 + 0.16 * math.exp(-(u - t_lock) * 35.0)
                    draw_glyphs_cairo(ctx, glyphs, sx, sy, scale_x=pop, scale_y=pop, color=col)
        else:
            # Clean, non-overlapping Taylor & Trig Mecha Tree Expansion!
            e1 = clamp((u - 0.36) / 0.26, 0.0, 1.0)
            e2 = clamp((u - 0.58) / 0.42, 0.0, 1.0)
            # Wide outer Taylor Σ wings pushed cleanly outward
            for sx_wing in (lx0 + 28.0, rx1 - 60.0):
                sc_w = 0.55 + 0.46 * e1
                draw_glyphs_cairo(ctx, self._seed_sigma_sm, sx_wing, num_y - 18.0 * e1, scale_x=sc_w, scale_y=sc_w, color=col)
                draw_glyphs_cairo(ctx, self._claw_sub, sx_wing, num_y + 22.0, scale_x=0.82, scale_y=0.82, color=col)
                draw_glyphs_cairo(ctx, self._claw_sup, sx_wing, num_y - 56.0 * e1, scale_x=0.82, scale_y=0.82, color=col)
                draw_glyphs_cairo(ctx, self._claw_term, sx_wing + 42.0, num_y - 28.0 * e1, scale_x=0.82, scale_y=0.82, color=col)
                draw_glyphs_cairo(ctx, self._claw_den, sx_wing + 42.0, num_y - 4.0 * e1, scale_x=0.82, scale_y=0.82, color=col)

            # Inner cos(π)+i sin(π) separated cleanly from vertical rising branch!
            draw_glyphs_cairo(ctx, self._seed_trig, rx0 + 115.0, num_y - 4.0, scale_x=0.82, scale_y=0.82, color=col)
            draw_glyphs_cairo(
                ctx, self._seed_trig, bx - 68.0, num_y - 135.0 * e1,
                scale_x=0.78, scale_y=0.78, rot_rad=-math.pi * 0.5 * e1, color=col,
            )

            if e2 > 0.01:
                tower_y = lerp(num_y - 60.0, base_y - 275.0, 1.0 - (1.0 - e2) ** 2.2)
                sc_t = 0.25 + 0.34 * e2
                draw_glyphs_cairo(
                    ctx, self._sigma_crown, bx + 16.0, tower_y,
                    scale_x=sc_t, scale_y=sc_t, rot_rad=math.pi * 0.5, color=col,
                )
                draw_glyphs_cairo(
                    ctx, self._n_inf, bx + 16.0, tower_y + 30.0 * e2,
                    scale_x=0.68, scale_y=0.68, color=col,
                )
                draw_glyphs_cairo(ctx, self._uarm_L, bx + 185.0, base_y - 148.0 * e2, scale_x=0.68, scale_y=0.68, color=col)
                draw_glyphs_cairo(ctx, self._uarm_R, bx - 205.0, base_y - 145.0 * e2, scale_x=0.72, scale_y=0.72, color=col)
                ctx.set_source_rgba(*col)
                ctx.set_line_width(4.8)
                ctx.new_path()
                ctx.move_to(bx - 130.0, base_y - 16.0); ctx.line_to(bx - 130.0, base_y - 118.0 * e2)
                ctx.move_to(bx + 70.0, base_y - 96.0 * e2); ctx.line_to(bx + 255.0, base_y - 96.0 * e2)
                ctx.stroke()

        for cl in st.seed_clones:
            if cl.alpha > 0.02:
                self.euler_actor.draw_cairo(ctx, cl)
        ctx.restore()

    # ------------------------------------------------------------------
    # Rendering: Full-Scale 1720 px Clipped Riemann Grid Wall + Calligraphic ∫_0^∞
    # ------------------------------------------------------------------
    def _draw_riemann_sweep_sector(self, ctx: cairo.Context, st: TitanBossState) -> None:
        diff = wrap_angle(st.staff_angle - st.staff_trail_angle)
        if abs(diff) < 0.04 or st.staff_curl < 0.35:
            return

        sl = clamp(st.staff_scale_len, 0.35, 1.25)
        r_fwd = STAFF_FWD_LEN * sl
        cx, cy = st.staff_center
        a_cur = st.staff_angle
        # Allow monumental up to 170 deg cathedral Riemann grid wall (matching 10:08.67!)
        span = clamp(diff, -2.96, 2.96)
        a_prev = a_cur - span
        alpha = st.alpha * min(1.0, abs(span) / 0.28)

        # 1. Multi-slice angular wash (bright near leading ∫_0^∞ edge, fading smoothly toward trailing edge!)
        n_wedges = 8
        for wi in range(n_wedges):
            u0 = wi / float(n_wedges)
            u1 = (wi + 1) / float(n_wedges)
            w_a0 = a_prev + span * u0
            w_a1 = a_prev + span * u1
            w_int = (u1 ** 1.55) * alpha
            ctx.save()
            ctx.set_source_rgba(0.90, 0.93, 0.99, 0.19 * w_int)
            ctx.new_path()
            ctx.move_to(cx, cy)
            if w_a1 >= w_a0:
                ctx.arc(cx, cy, r_fwd, w_a0, w_a1)
            else:
                ctx.arc_negative(cx, cy, r_fwd, w_a0, w_a1)
            ctx.close_path()
            ctx.fill()
            ctx.restore()

        # 2. Crisp world-aligned Cartesian coordinate grid + intersection dots clipped strictly inside the swept wall!
        ctx.save()
        ctx.new_path()
        ctx.move_to(cx, cy)
        if a_cur >= a_prev:
            ctx.arc(cx, cy, r_fwd, a_prev, a_cur)
        else:
            ctx.arc_negative(cx, cy, r_fwd, a_prev, a_cur)
        ctx.close_path()
        ctx.clip()

        step = 82.0
        x_min = math.floor((cx - r_fwd) / step) * step
        x_max = math.ceil((cx + r_fwd) / step) * step
        y_min = math.floor((cy - r_fwd) / step) * step
        y_max = math.ceil((cy + r_fwd) / step) * step

        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.30 * alpha)
        ctx.set_line_width(2.2)
        x = x_min
        while x <= x_max + 0.5:
            ctx.move_to(x, y_min); ctx.line_to(x, y_max)
            x += step
        y = y_min
        while y <= y_max + 0.5:
            ctx.move_to(x_min, y); ctx.line_to(x_max, y)
            y += step
        ctx.stroke()

        # Crisp grid intersection dots (subsampled only inside disk radius)
        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.52 * alpha)
        r_sq = (r_fwd - 10.0) ** 2
        x = x_min
        while x <= x_max + 0.5:
            dx_sq = (x - cx) ** 2
            if dx_sq <= r_sq:
                y = y_min
                while y <= y_max + 0.5:
                    if dx_sq + (y - cy) ** 2 <= r_sq:
                        ctx.new_path()
                        ctx.arc(x, y, 3.2, 0.0, math.tau)
                        ctx.fill()
                    y += step
            x += step
        ctx.restore()

        # 3. Glowing outer circular rim arc + trailing radial edge
        ctx.save()
        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.78 * alpha)
        ctx.set_line_width(4.2)
        ctx.new_path()
        if a_cur >= a_prev:
            ctx.arc(cx, cy, r_fwd, a_prev, a_cur)
        else:
            ctx.arc_negative(cx, cy, r_fwd, a_prev, a_cur)
        ctx.stroke()
        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.32 * alpha)
        ctx.set_line_width(2.2)
        ctx.new_path()
        ctx.move_to(cx, cy)
        ctx.line_to(cx + math.cos(a_prev) * r_fwd, cy + math.sin(a_prev) * r_fwd)
        ctx.stroke()
        ctx.restore()

    def _draw_integral_staff(self, ctx: cairo.Context, st: TitanBossState) -> None:
        if not st.staff_active:
            return
        self._draw_riemann_sweep_sector(ctx, st)

        sl = clamp(st.staff_scale_len, 0.35, 1.25)
        back_l = STAFF_BACK_LEN * sl
        fwd_l = STAFF_FWD_LEN * sl
        cx, cy = st.staff_center
        curl = clamp(st.staff_curl, 0.0, 1.0)
        glow = clamp(st.staff_glow, 0.0, 1.0)

        ctx.save()
        ctx.translate(cx, cy)
        ctx.rotate(st.staff_angle)

        if glow > 0.02:
            ctx.set_source_rgba(0.95, 0.97, 1.0, 0.24 * glow * st.alpha)
            ctx.set_line_width(38.0 + 22.0 * glow)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND)
            ctx.new_path()
            ctx.move_to(-back_l * 0.85, 0.0); ctx.line_to(fwd_l * 0.94, 0.0)
            ctx.stroke()

        # Main colossal calligraphic ∫ shaft (-back_l near '0' -> +fwd_l out to '∞'!)
        ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha)
        ctx.set_line_width(17.5)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.new_path()
        ctx.move_to(-back_l * (1.0 - 0.14 * curl), 0.0)
        ctx.line_to(fwd_l * (1.0 - 0.06 * curl), 0.0)
        ctx.stroke()

        if curl > 0.02:
            s = curl
            # Top '∞' scroll (+fwd_l)
            t0 = (fwd_l * 0.91, 0.0)
            t1 = (fwd_l * (0.96 + 0.04 * s), 0.0)
            t2 = (fwd_l * (0.99 + 0.02 * s), 72.0 * s)
            t3 = (fwd_l * 0.95, 102.0 * s)
            ctx.set_line_width(14.5)
            ctx.new_path()
            ctx.move_to(*t0)
            ctx.curve_to(t1[0], t1[1], t2[0], t2[1], t3[0], t3[1])
            ctx.stroke()
            ctx.new_path(); ctx.arc(t3[0], t3[1], 17.0 * s, 0.0, math.tau); ctx.fill()

            # Bottom '0' scroll (-back_l)
            b0 = (-back_l * 0.72, 0.0)
            b1 = (-back_l * (0.86 + 0.12 * s), 0.0)
            b2 = (-back_l * (0.95 + 0.06 * s), -64.0 * s)
            b3 = (-back_l * 0.82, -92.0 * s)
            ctx.new_path()
            ctx.move_to(*b0)
            ctx.curve_to(b1[0], b1[1], b2[0], b2[1], b3[0], b3[1])
            ctx.stroke()
            ctx.new_path(); ctx.arc(b3[0], b3[1], 15.5 * s, 0.0, math.tau); ctx.fill()
        ctx.restore()

        # Upright `∞` (far tip) and `0` (base handle) limits!
        if curl > 0.45:
            lim_a = clamp((curl - 0.45) / 0.40, 0.0, 1.0) * st.alpha
            col_lim = (1.0, 1.0, 1.0, lim_a)
            dx, dy = math.cos(st.staff_angle), math.sin(st.staff_angle)
            px, py = -dy, dx
            inf_p = (cx + dx * (fwd_l * 0.96) + px * 92.0, cy + dy * (fwd_l * 0.96) + py * 92.0)
            zro_p = (cx - dx * (back_l * 0.84) + px * 84.0, cy - dy * (back_l * 0.84) + py * 84.0)
            draw_glyphs_cairo(ctx, self._inf_lim, inf_p[0], inf_p[1], color=col_lim)
            draw_glyphs_cairo(ctx, self._zero_lim, zro_p[0], zro_p[1], color=col_lim)

        # Five Dirichlet/sinc integrand terms charging along vertical ∫_0^∞ (10:00.5–10:02.0)
        if 0.0 <= st.dirichlet_terms_u <= 1.0:
            du = st.dirichlet_terms_u
            dx, dy = math.cos(st.staff_angle), math.sin(st.staff_angle)
            px, py = -dy, dx
            for idx, glyphs in enumerate(self._dirichlet_terms):
                t_appear = idx * 0.11
                t_abs = clamp((du - 0.62 - idx * 0.04) / 0.22, 0.0, 1.0)
                a_in = clamp((du - t_appear) / 0.12, 0.0, 1.0)
                a_term = a_in * (1.0 - t_abs) * st.alpha
                if a_term > 0.02:
                    s_off = lerp(fwd_l * 0.72, fwd_l * 0.14, idx / 4.0)
                    lat = lerp(225.0, 22.0, t_abs ** 1.8)
                    tx = cx + dx * s_off - px * lat
                    ty = cy + dy * s_off - py * lat
                    draw_glyphs_cairo(
                        ctx, glyphs, tx, ty,
                        scale_x=1.0 - 0.25 * t_abs, scale_y=1.0 - 0.25 * t_abs,
                        color=(1.0, 1.0, 1.0, a_term),
                    )

    # ------------------------------------------------------------------
    # Rendering: Assembled / Rising Euler Titan Boss
    # ------------------------------------------------------------------
    def _draw_sigma_claw(
        self,
        ctx: cairo.Context,
        wrist: tuple[float, float],
        angle: float,
        alpha: float,
        scale: float = 1.0,
    ) -> None:
        col = (1.0, 1.0, 1.0, alpha)
        ctx.save()
        ctx.translate(wrist[0], wrist[1])
        ctx.rotate(angle)
        draw_glyphs_cairo(ctx, self._sigma_claw, 0.0, 0.0, scale_x=scale * 1.06, scale_y=scale * 1.06, color=(0.01, 0.012, 0.02, 0.85 * alpha))
        draw_glyphs_cairo(ctx, self._sigma_claw, 0.0, 0.0, scale_x=scale, scale_y=scale, color=col)
        ctx.restore()
        draw_glyphs_cairo(ctx, self._claw_sup, wrist[0], wrist[1] - 72.0 * scale, scale_x=scale, scale_y=scale, color=col)
        draw_glyphs_cairo(ctx, self._claw_sub, wrist[0], wrist[1] + 72.0 * scale, scale_x=scale, scale_y=scale, color=col)

    def draw_titan(self, ctx: cairo.Context, st: TitanBossState | None) -> None:
        if st is None or not st.active or st.alpha <= 0.005:
            return
        if st.phase == "seed_fractions":
            self._draw_seed_fractions(ctx, st)
            return

        rise = 1.0 if st.phase == "assembled" else clamp(st.morph_u, 0.0, 1.0)
        col = (1.0, 1.0, 1.0, st.alpha)
        ctx.save()

        # 0. Subtle diagonal parallel derivative/wave lines across the sky during beam deflections (10:04.6–10:05.7)
        if st.bg_wave_alpha > 0.01:
            ctx.save()
            ctx.set_source_rgba(1.0, 1.0, 1.0, 0.14 * st.bg_wave_alpha * st.alpha)
            ctx.set_line_width(3.0)
            bx0 = st.base_pos[0] - 900.0
            for wi in range(18):
                lx = bx0 + wi * 165.0
                ctx.move_to(lx - 720.0, 1050.0)
                ctx.line_to(lx + 420.0, -1450.0)
            ctx.stroke()
            ctx.restore()

        # 1. Articulated 5-tier `/ 2 / 2 / 2 / 2 / 2` Spine-Legs with dynamic S-curve shear!
        bar_widths = (172.0, 156.0, 146.0, 138.0, 132.0)
        sy = st.squash_y * (0.28 + 0.72 * rise)
        ctx.set_source_rgba(*col)
        ctx.set_line_width(7.2)
        ctx.set_line_cap(cairo.LINE_CAP_BUTT)
        for k, (tx, ty) in enumerate(st.tier_centers):
            t_vis = clamp((rise * 5.0) - k * 0.55, 0.0, 1.0) if st.phase == "rising" else 1.0
            if t_vis <= 0.02:
                continue
            bw = bar_widths[k] * (0.6 + 0.4 * t_vis)
            by_bar = ty - 50.0 * sy
            ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha * t_vis)
            ctx.new_path()
            ctx.move_to(tx - bw * 0.5, by_bar)
            ctx.line_to(tx + bw * 0.5, by_bar)
            ctx.stroke()
            glyph = self._leg_2i if (st.phase == "rising" and k < 2 and rise < 0.75) else self._leg_2
            draw_glyphs_cairo(
                ctx, glyph, tx, ty,
                scale_x=0.95 + 0.05 * t_vis, scale_y=st.squash_y * (0.85 + 0.15 * t_vis),
                color=(1.0, 1.0, 1.0, st.alpha * t_vis),
            )

        # 2. Stacked Taylor Series Torso
        tcx, tcy = st.torso_center
        ctx.save()
        ctx.translate(tcx, tcy)
        ctx.rotate(st.torso_lean_rad)
        draw_glyphs_cairo(ctx, self._t_num1, -72.0, -76.0, color=col)
        draw_glyphs_cairo(ctx, self._t_den1, -72.0, -28.0, color=col)
        ctx.set_source_rgba(*col)
        ctx.set_line_width(5.6)
        ctx.new_path()
        ctx.move_to(-128.0, -52.0); ctx.line_to(-16.0, -52.0)
        ctx.stroke()
        draw_glyphs_cairo(ctx, self._t_mul1, 74.0, -52.0, color=col)
        draw_glyphs_cairo(ctx, self._t_num2, 0.0, 32.0, color=col)
        draw_glyphs_cairo(ctx, self._t_den2, 0.0, 82.0, color=col)
        ctx.new_path()
        ctx.move_to(-118.0, 56.0); ctx.line_to(118.0, 56.0)
        ctx.stroke()
        ctx.restore()

        # 3. Giant Rotated `Σ` (`n = ∞`) Crown Helmet + Seated Living `e^(iπ)` Sovereign!
        ccx, ccy = st.crown_center
        ctx.save()
        ctx.translate(ccx, ccy)
        ctx.rotate(st.crown_rot_rad)
        draw_glyphs_cairo(ctx, self._sigma_crown, 0.0, 0.0, rot_rad=math.pi * 0.5, color=col)
        draw_glyphs_cairo(ctx, self._n_inf, 0.0, 86.0, color=col)
        if rise > 0.35:
            pilot_a = clamp((rise - 0.35) / 0.35, 0.0, 1.0) * st.alpha
            ctx.save()
            ctx.translate(0.0, -28.0)
            ctx.scale(1.38, 1.38)
            p_st = EulerState(
                pos=(0.0, 0.0), facing=st.pilot_facing,
                squash_x=1.0 + 0.08 * st.pilot_tail_lance,
                squash_y=1.0 - 0.06 * st.pilot_tail_lance,
                lean_rad=st.pilot_lean_rad, body_rot=st.pilot_lean_rad * 0.35,
                w_arm=st.pilot_tail_lance, blade_active=st.pilot_tail_lance,
                blade_kind="minus_tail",
                blade_angle=0.05 if st.pilot_facing >= 0.0 else (math.pi - 0.05),
                blade_len=66.0, chirp_u=st.pilot_chirp_u, alpha=pilot_a,
            )
            self.euler_actor._crown_inited = False
            self.euler_actor.step_crown(p_st, dt=1.0 / 24.0)
            self.euler_actor.draw_cairo(ctx, p_st)
            ctx.restore()
        ctx.restore()

        # 4. Colossal 1930 px `∫_0^∞` Halberd + Clipped Riemann Grid Wall (drawn BEFORE Σ claws!)
        self._draw_integral_staff(ctx, st)

        # 5. Outward-Arching 2-Bone IK Mathematical Arms + Σ Claws
        arm_alpha = st.alpha * clamp((rise - 0.25) / 0.45, 0.0, 1.0) if st.phase == "rising" else st.alpha
        if arm_alpha > 0.02:
            acol = (1.0, 1.0, 1.0, arm_alpha)
            uL_mid = (0.5 * (st.shoulder_L[0] + st.elbow_L[0]), 0.5 * (st.shoulder_L[1] + st.elbow_L[1]))
            uL_ang = math.atan2(st.elbow_L[1] - st.shoulder_L[1], st.elbow_L[0] - st.shoulder_L[0])
            draw_glyphs_cairo(ctx, self._uarm_L, uL_mid[0], uL_mid[1], rot_rad=_readable_rot(uL_ang), color=acol)

            fL_mid = (0.5 * (st.elbow_L[0] + st.wrist_L[0]), 0.5 * (st.elbow_L[1] + st.wrist_L[1]))
            fL_ang = math.atan2(st.wrist_L[1] - st.elbow_L[1], st.wrist_L[0] - st.elbow_L[0])
            draw_glyphs_cairo(ctx, self._farm_L, fL_mid[0], fL_mid[1], rot_rad=_readable_rot(fL_ang), color=acol)

            uR_mid = (0.5 * (st.shoulder_R[0] + st.elbow_R[0]), 0.5 * (st.shoulder_R[1] + st.elbow_R[1]))
            uR_ang = math.atan2(st.elbow_R[1] - st.shoulder_R[1], st.elbow_R[0] - st.shoulder_R[0])
            draw_glyphs_cairo(ctx, self._uarm_R, uR_mid[0], uR_mid[1], rot_rad=_readable_rot(uR_ang), color=acol)

            fR_mid = (0.5 * (st.elbow_R[0] + st.wrist_R[0]), 0.5 * (st.elbow_R[1] + st.wrist_R[1]))
            fR_ang = math.atan2(st.wrist_R[1] - st.elbow_R[1], st.wrist_R[0] - st.elbow_R[0])
            draw_glyphs_cairo(ctx, self._farm_R, fR_mid[0], fR_mid[1], rot_rad=_readable_rot(fR_ang), color=acol)

            self._draw_sigma_claw(ctx, st.wrist_L, st.claw_L_angle, arm_alpha)
            self._draw_sigma_claw(ctx, st.wrist_R, st.claw_R_angle, arm_alpha)

        # 6. `lim_{x -> ∞}` Singularity Orb & Counter (09:58.25–09:59.25)
        if st.lim_orb_r > 1.0:
            ox, oy = st.lim_pos
            pat = cairo.RadialGradient(ox, oy, 0.0, ox, oy, st.lim_orb_r * 2.1)
            pat.add_color_stop_rgba(0.0, 1.0, 1.0, 1.0, 0.96 * st.alpha)
            pat.add_color_stop_rgba(0.45, 0.92, 0.96, 1.0, 0.52 * st.alpha)
            pat.add_color_stop_rgba(1.0, 1.0, 1.0, 1.0, 0.0)
            ctx.set_source(pat)
            ctx.new_path(); ctx.arc(ox, oy, st.lim_orb_r * 2.1, 0.0, math.tau); ctx.fill()
            ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha)
            ctx.new_path(); ctx.arc(ox, oy, st.lim_orb_r * 0.58, 0.0, math.tau); ctx.fill()

        if st.lim_counter_text:
            ox, oy = st.lim_pos
            draw_math_text(ctx, "lim", ox + 115.0, oy - 74.0, 62.0, color=col)
            draw_math_text(ctx, st.lim_counter_text, ox + 118.0, oy - 24.0, 42.0, color=col)

        ctx.restore()

    # ------------------------------------------------------------------
    # Rendering: Hero's Boss-Fight Math Gear (`= f(∞)`, `[`, `i` Rotor Umbrella)
    # ------------------------------------------------------------------
    def draw_hero_gear(self, ctx: cairo.Context, gear: HeroGearState | None) -> None:
        if gear is None or not gear.active or gear.alpha <= 0.005:
            return
        col = (1.0, 1.0, 1.0, gear.alpha)
        ctx.save()

        if gear.kind == "func_cannon":
            gx, gy = gear.pos
            pointing_left = math.cos(gear.angle) < 0.0
            rot = wrap_angle(gear.angle + math.pi) if pointing_left else gear.angle
            sign_fwd = -1.0 if pointing_left else 1.0
            rec_shift = -sign_fwd * gear.recoil * 10.0

            ctx.translate(gx, gy)
            ctx.rotate(rot)
            draw_glyphs_cairo(ctx, self._gear_eq, sign_fwd * 126.0 + rec_shift, 4.0, color=col)
            draw_glyphs_cairo(ctx, self._gear_f, sign_fwd * 68.0 + rec_shift * 0.7, 2.0, color=col)
            draw_glyphs_cairo(ctx, self._gear_lp, -28.0 + rec_shift * 0.3, 0.0, color=col)
            draw_glyphs_cairo(ctx, self._gear_rp, 32.0 + rec_shift * 0.3, 0.0, color=col)
            draw_glyphs_cairo(ctx, self._gear_inf, sign_fwd * gear.pump_offset, 2.0, color=col)

            if gear.recoil > 0.05:
                mx = sign_fwd * 160.0
                r_fl = 34.0 + 44.0 * gear.recoil
                pat = cairo.RadialGradient(mx, 0.0, 0.0, mx, 0.0, r_fl)
                pat.add_color_stop_rgba(0.0, 1.0, 1.0, 1.0, 0.94 * gear.recoil * gear.alpha)
                pat.add_color_stop_rgba(0.5, 0.95, 0.97, 1.0, 0.40 * gear.recoil * gear.alpha)
                pat.add_color_stop_rgba(1.0, 1.0, 1.0, 1.0, 0.0)
                ctx.set_source(pat)
                ctx.new_path(); ctx.arc(mx, 0.0, r_fl, 0.0, math.tau); ctx.fill()

        elif gear.kind == "bracket_shield":
            dx, dy = gear.barrel_dir()
            px, py = -dy, dx
            wx = gear.pos[0] + dx * 16.0
            wy = gear.pos[1] + dy * 16.0
            h_half = 76.0
            serif = 38.0
            p_top_in = (wx - dx * serif - px * h_half, wy - dy * serif - py * h_half)
            p_top_out = (wx - px * h_half, wy - py * h_half)
            p_bot_out = (wx + px * h_half, wy + py * h_half)
            p_bot_in = (wx - dx * serif + px * h_half, wy - dy * serif + py * h_half)

            ctx.set_source_rgba(*col)
            ctx.set_line_width(12.0)
            ctx.set_line_cap(cairo.LINE_CAP_BUTT)
            ctx.set_line_join(cairo.LINE_JOIN_MITER)
            ctx.new_path()
            ctx.move_to(*p_top_in); ctx.line_to(*p_top_out); ctx.line_to(*p_bot_out); ctx.line_to(*p_bot_in)
            ctx.stroke()

            if gear.recoil > 0.05:
                ctx.set_source_rgba(1.0, 1.0, 1.0, 0.50 * gear.recoil * gear.alpha)
                ctx.set_line_width(24.0)
                ctx.new_path(); ctx.move_to(*p_top_out); ctx.line_to(*p_bot_out); ctx.stroke()

        elif gear.kind == "rotor_shield":
            # Crisp semi-circular `i` Imaginary Umbrella Dome strictly ABOVE crouching Hero (10:08.5–10:08.8)!
            cx, cy = gear.pos
            r_dome = 142.0
            if gear.shatter_u < 0.0:
                a0 = -math.pi * 0.96
                a1 = -math.pi * 0.04
                ctx.set_source_rgba(0.88, 0.91, 0.96, 0.34 * gear.alpha)
                ctx.new_path()
                ctx.move_to(cx - r_dome * 0.99, cy)
                ctx.arc(cx, cy, r_dome, a0, a1)
                ctx.close_path()
                ctx.fill()

                ctx.set_source_rgba(1.0, 1.0, 1.0, 0.95 * gear.alpha)
                ctx.set_line_width(5.2)
                ctx.new_path()
                ctx.arc(cx, cy, r_dome, a0, a1)
                ctx.stroke()

                # Oscillating `i` rotor vector strictly confined INSIDE the upper dome!
                osc_ang = -math.pi * 0.5 + 0.42 * math.pi * math.sin(gear.rotor_angle)
                tip = (cx + math.cos(osc_ang) * r_dome, cy + math.sin(osc_ang) * r_dome)
                ctx.set_line_width(5.2)
                ctx.new_path(); ctx.move_to(cx, cy); ctx.line_to(*tip); ctx.stroke()
                draw_glyphs_cairo(
                    ctx, self._gear_i,
                    cx + math.cos(osc_ang) * (r_dome * 0.58),
                    cy + math.sin(osc_ang) * (r_dome * 0.58) - 10.0,
                    color=col,
                )
            else:
                su = clamp(gear.shatter_u, 0.0, 1.0)
                sa = (1.0 - su) * gear.alpha
                if sa > 0.02:
                    ctx.set_source_rgba(1.0, 1.0, 1.0, 0.95 * sa)
                    for si in range(12):
                        ang = -math.pi * 0.95 + (si / 11.0) * math.pi * 0.90
                        dist = r_dome * (0.75 + 1.55 * su)
                        sx = cx + math.cos(ang) * dist
                        sy = cy + math.sin(ang) * dist + 170.0 * su * su
                        rot_s = ang + su * (3.8 if si % 2 == 0 else -4.0)
                        sz = 28.0 * (1.0 - 0.30 * su)
                        ctx.save()
                        ctx.translate(sx, sy); ctx.rotate(rot_s)
                        ctx.new_path()
                        ctx.move_to(-sz, -sz * 0.38)
                        ctx.line_to(sz, 0.0)
                        ctx.line_to(-sz * 0.25, sz * 0.55)
                        ctx.close_path()
                        ctx.fill()
                        ctx.restore()

        ctx.restore()

    # ------------------------------------------------------------------
    # Rendering: Continuous & Reflected f(∞) Laser Beams + Complex Number Avalanche
    # ------------------------------------------------------------------
    def draw_math_rays(self, ctx: cairo.Context, rays: list[dict[str, Any]]) -> None:
        if not rays:
            return
        ctx.save()
        for item in rays:
            kind = item.get("kind", "ray")
            alpha = float(item.get("alpha", 1.0))
            if alpha <= 0.01:
                continue
            if kind == "ray":
                p0 = item["p0"]
                p1 = item["p1"]
                w = float(item.get("width", 6.0))
                ctx.set_line_cap(cairo.LINE_CAP_ROUND)
                ctx.set_source_rgba(0.92, 0.96, 1.0, 0.28 * alpha)
                ctx.set_line_width(w * 3.0)
                ctx.new_path(); ctx.move_to(*p0); ctx.line_to(*p1); ctx.stroke()
                ctx.set_source_rgba(1.0, 1.0, 1.0, alpha)
                ctx.set_line_width(w)
                ctx.new_path(); ctx.move_to(*p0); ctx.line_to(*p1); ctx.stroke()
            elif kind == "num":
                pos = item["pos"]
                draw_math_text(
                    ctx,
                    str(item["text"]),
                    float(pos[0]),
                    float(pos[1]),
                    float(item.get("size", 50.0)),
                    color=(1.0, 1.0, 1.0, alpha),
                    rot_rad=float(item.get("rot", 0.0)),
                )
        ctx.restore()
