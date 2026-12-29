"""euler_actor.py — Living Deformable Bezier Spline Actor for e^(iπ).

Models Alan Becker's expressive `e^(iπ)` as a single thick rounded cubic-Bezier spline
whose crossbar, upper dome, dorsal spine, and articulated lower tail bend, squash,
stretch (up to 1.55x slingshot), uncurl downward into a springy hopping leg, or whip
forward to grip and swing its white math-staff blade, crowned by a 2nd-order spring `iπ`.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

import cairo

from .glyph_bezier import draw_glyphs_cairo, get_font_bank


@dataclass
class EulerState:
    pos: tuple[float, float]                 # bottom anchor on/above ground_y
    facing: float = -1.0                     # -1 faces left (toward hero), +1 faces right
    squash_x: float = 1.0                    # horizontal stretch (>1 wide slingshot/impact)
    squash_y: float = 1.0                    # vertical stretch
    lean_rad: float = 0.0                    # spine forward/back shear
    whip_bend: float = 0.0                   # quadratic dorsal bend (-1 coil back, +1 lunge)
    body_rot: float = 0.0                    # whole-body tilt (e.g. DAZED lying on floor)
    w_leg: float = 0.0                       # 0..1 lower tail uncurls downward as spring leg
    leg_lift: float = 0.0                    # extra lift height (px) when standing on tail
    w_arm: float = 0.0                       # 0..1 tail reaches out to grip white blade
    blade_active: float = 0.0                # 0..1 visibility of e^(iπ)'s white math-staff
    blade_angle: float = -1.85               # radians (0=+X, -pi/2=UP, pi=-X)
    blade_len: float = 118.0
    blade_prev_angle: float = -1.85          # for 1-2 frame sub-frame curved sweep fan
    blade_smear_active: bool = False
    crown_pos: tuple[float, float] = (0.0, 0.0)
    crown_rot: float = 0.0
    chirp_u: float = -1.0                    # 0..1 active chirp arc phase (<0 = off)
    alpha: float = 1.0


@dataclass
class Spring2D:
    x: float = 0.0
    y: float = 0.0
    vx: float = 0.0
    vy: float = 0.0
    omega: float = 19.0
    zeta: float = 0.48

    def reset(self, x: float, y: float) -> None:
        self.x, self.y, self.vx, self.vy = x, y, 0.0, 0.0

    def step(self, tx: float, ty: float, dt: float) -> tuple[float, float]:
        if dt <= 1e-6:
            return (self.x, self.y)
        # Semi-implicit sub-stepped 2nd-order spring (unconditionally stable at 24fps)
        n_sub = 4
        h = dt / n_sub
        w2 = self.omega * self.omega
        c = 2.0 * self.zeta * self.omega
        for _ in range(n_sub):
            ax = w2 * (tx - self.x) - c * self.vx
            ay = w2 * (ty - self.y) - c * self.vy
            self.vx += ax * h
            self.vy += ay * h
            self.x += self.vx * h
            self.y += self.vy * h
        return (self.x, self.y)


class BezierEulerActor:
    """Computes exact deformed Bezier curves, blade hilt/tip geometry, and PyCairo rendering."""

    BASE_H = 88.0
    BASE_W = 74.0
    STROKE_W = 11.0

    def __init__(self) -> None:
        self.crown_spring = Spring2D(omega=19.0, zeta=0.48)
        self._crown_inited = False
        self._crown_glyphs, _ = get_font_bank().layout_math_string("iπ", 54.0)

    def reset(self, pos: tuple[float, float]) -> None:
        self.crown_spring.reset(pos[0] + 54.0, pos[1] - 84.0)
        self._crown_inited = True

    def _deform_local(self, lx: float, ly: float, st: EulerState) -> tuple[float, float]:
        """Deform a local `e` control point around bottom-center (0, 0) (Y-down, body in y <= 0)."""
        sx = st.squash_x
        sy = st.squash_y
        # Height fraction 0 at base -> 1 at crown
        h = max(0.0, min(1.3, -ly / self.BASE_H))
        x = lx * sx
        y = ly * sy - st.leg_lift
        # Elastic spine lean + quadratic whip bend (top dome whips ahead/behind base)
        x += math.tan(max(-0.85, min(0.85, st.lean_rad))) * (-y) * 0.72
        x += st.whip_bend * (h * h) * 34.0 * (-1.0 if st.facing < 0 else 1.0)
        # Whole-body tilt (used when DAZED lying on side)
        if abs(st.body_rot) > 1e-4:
            cr, sr = math.cos(st.body_rot), math.sin(st.body_rot)
            # Pivot around mid-lower bowl (0, -28)
            ry = y + 28.0
            nx = x * cr - ry * sr
            ny = x * sr + ry * cr - 28.0
            x, y = nx, ny
        return (st.pos[0] + x, st.pos[1] + y)

    def compute_blade_geometry(self, st: EulerState) -> tuple[tuple[float, float], tuple[float, float]]:
        """Return exact world (hilt_pos, tip_pos) of e^(iπ)'s white math-staff."""
        # Keep grip cleanly outside the front silhouette of `e` (never cutting across the crossbar!)
        front_x = -46.0 if st.facing < 0.0 else 46.0
        grip_lx = front_x + math.cos(st.blade_angle) * 6.0
        grip_ly = -38.0 + math.sin(st.blade_angle) * 6.0
        hilt = self._deform_local(grip_lx, grip_ly, st)
        tip = (
            hilt[0] + math.cos(st.blade_angle) * st.blade_len,
            hilt[1] + math.sin(st.blade_angle) * st.blade_len,
        )
        return hilt, tip

    def step_crown(self, st: EulerState, dt: float) -> None:
        """Update 2nd-order spring for the floating `iπ` exponent crown."""
        anchor = self._deform_local(50.0, -82.0, st)
        if not self._crown_inited:
            self.crown_spring.reset(anchor[0], anchor[1])
            self._crown_inited = True
        cx, cy = self.crown_spring.step(anchor[0], anchor[1], dt)
        st.crown_pos = (cx, cy)
        st.crown_rot = max(-0.35, min(0.35, st.lean_rad * 0.45 + st.body_rot * 0.65 + self.crown_spring.vx * 0.00035))

    def build_spline_segments(self, st: EulerState) -> list[tuple[tuple[float, float], ...]]:
        """Return list of cubic Bezier segments [(p0, c1, c2, p3), ...] for `e`'s body & articulated tail."""
        d = lambda lx, ly: self._deform_local(lx, ly, st)
        # Canonical readable `e` centerline (crossbar -> upper dome -> dorsal spine -> bottom bowl)
        p_bar_l = d(-33.0, -47.0)
        p_bar_r = d(33.0, -47.0)
        p_top = d(0.0, -87.0)
        p_mid_l = d(-34.0, -45.0)
        p_bot = d(2.0, -6.0)

        segs = [
            # Crossbar (slight expressive arch with whip_bend)
            (p_bar_l, d(-10.0, -47.0 - st.whip_bend * 4.0), d(12.0, -47.0 - st.whip_bend * 4.0), p_bar_r),
            # Right ascent to upper dome
            (p_bar_r, d(35.0, -72.0), d(22.0, -87.0), p_top),
            # Left descent along dorsal spine
            (p_top, d(-22.0, -87.0), d(-34.0, -70.0), p_mid_l),
            # Lower left curve to base
            (p_mid_l, d(-34.0, -19.0), d(-21.0, -6.0), p_bot),
        ]

        # Articulated lower tail (blends seamlessly between REST curl, SPRING_LEG, and BLADE_GRIP!)
        # 1) Canonical rest tail curling up-right
        rest_c1, rest_c2, rest_end = d(18.0, -6.0), d(27.0, -10.0), d(32.0, -17.0)
        # 2) Spring leg: uncurls downward onto ground_y as an S-shaped elastic foot!
        leg_end = (st.pos[0] + 10.0 * (-st.facing), st.pos[1] - 4.0)
        leg_c1 = (p_bot[0] + 22.0, p_bot[1] + 10.0)
        leg_c2 = (leg_end[0] - 18.0 * st.facing, 0.5 * (p_bot[1] + leg_end[1]) + 14.0)
        # 3) Blade grip: tail sweeps cleanly underneath the bowl & up to front hilt (zero self-crossing!)
        hilt, _ = self.compute_blade_geometry(st)
        if st.facing < 0.0:
            arm_c1 = (p_bot[0] - 20.0, p_bot[1] + 10.0)
            arm_c2 = (hilt[0] - 12.0, max(hilt[1] + 22.0, p_bot[1] - 6.0))
        else:
            arm_c1 = (p_bot[0] + 26.0, p_bot[1] + 8.0)
            arm_c2 = (hilt[0] + 10.0, hilt[1] + 18.0)
        arm_end = hilt

        wl = max(0.0, min(1.0, st.w_leg))
        wa = max(0.0, min(1.0, st.w_arm))
        wr = max(0.0, 1.0 - wl - wa)
        s = wr + wl + wa
        wr, wl, wa = wr / s, wl / s, wa / s

        def mix3(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> tuple[float, float]:
            return (a[0] * wr + b[0] * wl + c[0] * wa, a[1] * wr + b[1] * wl + c[1] * wa)

        segs.append((p_bot, mix3(rest_c1, leg_c1, arm_c1), mix3(rest_c2, leg_c2, arm_c2), mix3(rest_end, leg_end, arm_end)))
        return segs

    def compute_bbox(self, st: EulerState) -> tuple[float, float, float, float]:
        """Exact bounding box of `e`'s deformed body spline (used by audit_fluidity.py)."""
        segs = self.build_spline_segments(st)
        xs: list[float] = []
        ys: list[float] = []
        for p0, c1, c2, p3 in segs:
            for k in range(5):
                u = k / 4.0
                om = 1.0 - u
                x = om**3 * p0[0] + 3 * om**2 * u * c1[0] + 3 * om * u**2 * c2[0] + u**3 * p3[0]
                y = om**3 * p0[1] + 3 * om**2 * u * c1[1] + 3 * om * u**2 * c2[1] + u**3 * p3[1]
                xs.append(x)
                ys.append(y)
        return (min(xs), min(ys), max(xs), max(ys))

    def draw_cairo(self, ctx: cairo.Context, st: EulerState, draw_sweep_fan_fn: Any = None) -> None:
        if st.alpha <= 0.005:
            return
        ctx.save()
        # 1. White math-staff blade + sub-frame curved sweep fan
        if st.blade_active > 0.04:
            hilt, tip = self.compute_blade_geometry(st)
            if st.blade_smear_active and draw_sweep_fan_fn is not None:
                draw_sweep_fan_fn(ctx, hilt, st.blade_len, st.blade_prev_angle, st.blade_angle, st.alpha * st.blade_active)
            ang = st.blade_angle
            dx, dy = math.cos(ang), math.sin(ang)
            px, py = -dy, dx
            ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha * st.blade_active)
            ctx.set_line_width(self.STROKE_W * 0.96)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND)
            ctx.move_to(hilt[0] - dx * 18.0, hilt[1] - dy * 18.0)
            ctx.line_to(tip[0], tip[1])
            ctx.stroke()
            # Crisp small cross-guard / V-notch (duel/f_020.png signature!)
            g0 = (hilt[0] + dx * 10.0, hilt[1] + dy * 10.0)
            ctx.set_line_width(self.STROKE_W * 0.72)
            ctx.move_to(g0[0] - px * 17.0, g0[1] - py * 17.0)
            ctx.line_to(g0[0] + px * 17.0, g0[1] + py * 17.0)
            ctx.stroke()

        # 2. Articulated cubic-Bezier `e` body spline
        segs = self.build_spline_segments(st)
        ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha)
        ctx.set_line_width(self.STROKE_W)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        ctx.new_path()
        ctx.move_to(*segs[0][0])
        for _, c1, c2, p3 in segs:
            ctx.curve_to(c1[0], c1[1], c2[0], c2[1], p3[0], p3[1])
        ctx.stroke()

        # 3. 2nd-order spring floating `iπ` vector crown
        draw_glyphs_cairo(
            ctx, self._crown_glyphs,
            st.crown_pos[0], st.crown_pos[1],
            rot_rad=st.crown_rot,
            color=(1.0, 1.0, 1.0, st.alpha),
        )

        # 4. Expressive white chirp arcs
        if 0.0 <= st.chirp_u <= 1.0:
            cp = (st.crown_pos[0] + 24.0 * st.facing, st.crown_pos[1] - 18.0)
            arc_c = -0.35 if st.facing >= 0.0 else (math.pi + 0.35)
            ctx.set_line_width(3.0)
            for ri in range(3):
                ru = max(0.0, min(1.0, (st.chirp_u - ri * 0.14) / 0.72))
                if 0.01 < ru < 0.99:
                    ctx.set_source_rgba(1.0, 1.0, 1.0, (1.0 - ru) * 0.95 * st.alpha)
                    ctx.new_path()
                    ctx.arc(cp[0], cp[1], 16.0 + ru * 46.0, arc_c - 0.58, arc_c + 0.58)
                    ctx.stroke()
        ctx.restore()
