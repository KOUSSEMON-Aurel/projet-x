"""euler_actor.py — Living Deformable Bezier Spline Actor for e^(iπ) (v2 Typographic Pure).

Models Alan Becker's expressive `e^(iπ)` as a crisp NotoSans-weight cubic-Bezier spline
(stroke_w = 8.8 px, flat butt terminals, bounded squash so `e` never pancakes):
  - Tightly anchored 2nd-order spring `iπ` crown (max lag <= 11 px, dome-collision-repelled)
  - Pure typographic `'1'` blade extending organically from `e`'s lower tail (ZERO "te" crossguard!)
  - Live algebraic tail-number morphing into springy vector `'3'` or `'2'` legs beneath `e`!
"""
from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Any

import cairo

from .glyph_bezier import GlyphContour, draw_glyphs_cairo, get_font_bank


@dataclass
class EulerState:
    pos: tuple[float, float]                 # bottom anchor on/above ground_y
    facing: float = -1.0                     # -1 faces left (toward hero), +1 faces right
    squash_x: float = 1.0                    # horizontal stretch (bounded in [0.82, 1.22])
    squash_y: float = 1.0                    # vertical stretch (bounded in [0.82, 1.24])
    lean_rad: float = 0.0                    # spine forward/back shear
    whip_bend: float = 0.0                   # quadratic dorsal bend (-1 coil back, +1 lunge)
    body_rot: float = 0.0                    # whole-body tilt (e.g. DAZED lying on floor)
    w_leg: float = 0.0                       # 0..1 lower tail uncurls downward as spring leg
    leg_lift: float = 0.0                    # extra lift height (px) when standing on tail/number
    w_arm: float = 0.0                       # 0..1 tail reaches out to grip pure '1' blade
    blade_active: float = 0.0                # 0..1 visibility of e^(iπ)'s pure '1' blade
    blade_angle: float = -1.85               # radians (0=+X, -pi/2=UP, pi=-X)
    blade_len: float = 98.0
    blade_prev_angle: float = -1.85          # for curved crescent sweep fan
    blade_smear_active: bool = False
    tail_glyph: str | None = None            # None | "3" | "2" (live spring-leg number morph!)
    tail_squash: float = 1.0                 # vertical compression factor of tail_glyph spring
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
    omega: float = 40.0
    zeta: float = 0.82

    def reset(self, x: float, y: float) -> None:
        self.x, self.y, self.vx, self.vy = x, y, 0.0, 0.0

    def step(self, tx: float, ty: float, dt: float) -> tuple[float, float]:
        if dt <= 1e-6:
            return (self.x, self.y)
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
    """Computes exact deformed Bezier curves, pure '1' blade geometry, and PyCairo rendering."""

    BASE_H = 74.0
    BASE_W = 60.0
    STROKE_W = 8.8
    CROWN_MAX_LAG = 11.0

    def __init__(self) -> None:
        self.crown_spring = Spring2D(omega=40.0, zeta=0.82)
        self._crown_inited = False
        bank = get_font_bank()
        self._crown_glyphs, _ = bank.layout_math_string("iπ", 44.0)
        self._tail_glyphs: dict[str, list[GlyphContour]] = {}
        for dg in ("2", "3"):
            gl, _ = bank.layout_math_string(dg, 86.0)
            self._tail_glyphs[dg] = gl

    def reset(self, pos: tuple[float, float]) -> None:
        self.crown_spring.reset(pos[0] + 41.0, pos[1] - 69.0)
        self._crown_inited = True

    def _clamped_squash(self, st: EulerState) -> tuple[float, float]:
        return (
            max(0.82, min(1.22, st.squash_x)),
            max(0.82, min(1.24, st.squash_y)),
        )

    def _deform_local(self, lx: float, ly: float, st: EulerState) -> tuple[float, float]:
        """Deform a local `e` control point around bottom-center (0, 0) (Y-down, body in y <= 0)."""
        sx, sy = self._clamped_squash(st)
        h = max(0.0, min(1.3, -ly / self.BASE_H))
        x = lx * sx
        y = ly * sy - st.leg_lift
        x += math.tan(max(-0.78, min(0.78, st.lean_rad))) * (-y) * 0.66
        x += st.whip_bend * (h * h) * 24.0 * (-1.0 if st.facing < 0 else 1.0)
        if abs(st.body_rot) > 1e-4:
            cr, sr = math.cos(st.body_rot), math.sin(st.body_rot)
            ry = y + 24.0
            nx = x * cr - ry * sr
            ny = x * sr + ry * cr - 24.0
            x, y = nx, ny
        return (st.pos[0] + x, st.pos[1] + y)

    def compute_blade_geometry(self, st: EulerState) -> tuple[tuple[float, float], tuple[float, float]]:
        """Return exact world (hilt_pos, tip_pos) of e^(iπ)'s pure typographic '1' blade."""
        front_x = -38.0 if st.facing < 0.0 else 38.0
        grip_lx = front_x + math.cos(st.blade_angle) * 5.0
        grip_ly = -30.0 + math.sin(st.blade_angle) * 5.0
        hilt = self._deform_local(grip_lx, grip_ly, st)
        tip = (
            hilt[0] + math.cos(st.blade_angle) * st.blade_len,
            hilt[1] + math.sin(st.blade_angle) * st.blade_len,
        )
        return hilt, tip

    def step_crown(self, st: EulerState, dt: float) -> None:
        """Update tightly-anchored 2nd-order spring for the floating `iπ` exponent crown."""
        sx, sy = self._clamped_squash(st)
        anchor = self._deform_local(41.0, -69.0, st)
        if not self._crown_inited:
            self.crown_spring.reset(anchor[0], anchor[1])
            self._crown_inited = True
        cx, cy = self.crown_spring.step(anchor[0], anchor[1], dt)

        # Hard max lag clamp (<= 11 px) so `iπ` NEVER detaches into `e      iπ`
        dx = cx - anchor[0]
        dy = cy - anchor[1]
        dist = math.hypot(dx, dy)
        if dist > self.CROWN_MAX_LAG:
            sc = self.CROWN_MAX_LAG / dist
            cx = anchor[0] + dx * sc
            cy = anchor[1] + dy * sc
            self.crown_spring.x = cx
            self.crown_spring.y = cy
            self.crown_spring.vx *= 0.4
            self.crown_spring.vy *= 0.4

        # Dome exclusion box so `iπ` NEVER clips inside `e` when upright
        if abs(st.body_rot) < 0.35:
            min_x = st.pos[0] + 25.0 * sx
            max_y = st.pos[1] - 50.0 * sy - st.leg_lift
            if cx < min_x:
                cx = min_x
                self.crown_spring.x = cx
                if self.crown_spring.vx < 0.0:
                    self.crown_spring.vx = 0.0
            if cy > max_y:
                cy = max_y
                self.crown_spring.y = cy
                if self.crown_spring.vy > 0.0:
                    self.crown_spring.vy = 0.0

        st.crown_pos = (cx, cy)
        st.crown_rot = max(
            -0.28,
            min(0.28, st.lean_rad * 0.38 + st.body_rot * 0.65 + self.crown_spring.vx * 0.00025),
        )

    def build_spline_segments(self, st: EulerState) -> list[tuple[tuple[float, float], ...]]:
        """Return cubic Bezier segments [(p0, c1, c2, p3), ...] for crisp NotoSans-weight `e`."""
        d = lambda lx, ly: self._deform_local(lx, ly, st)
        p_bar_l = d(-27.5, -39.5)
        p_bar_r = d(27.5, -39.5)
        p_top = d(0.0, -73.0)
        p_mid_l = d(-28.5, -38.0)
        p_bot = d(1.8, -5.0)

        segs = [
            # Crisp crossbar
            (p_bar_l, d(-8.5, -39.5 - st.whip_bend * 3.0), d(10.0, -39.5 - st.whip_bend * 3.0), p_bar_r),
            # Right ascent to upper dome (wide open eye!)
            (p_bar_r, d(29.0, -60.0), d(18.5, -73.0), p_top),
            # Left descent along dorsal spine
            (p_top, d(-18.5, -73.0), d(-28.5, -59.0), p_mid_l),
            # Lower left curve to base
            (p_mid_l, d(-28.5, -16.0), d(-17.5, -5.0), p_bot),
        ]

        # Lower tail: blends REST curl, SPRING_LEG (when no numeric tail_glyph), and BLADE_GRIP
        rest_c1, rest_c2, rest_end = d(14.5, -5.0), d(22.5, -8.5), d(26.5, -14.5)
        leg_end = (st.pos[0] + 8.0 * (-st.facing), st.pos[1] - 3.5)
        leg_c1 = (p_bot[0] + 18.0, p_bot[1] + 8.0)
        leg_c2 = (leg_end[0] - 14.0 * st.facing, 0.5 * (p_bot[1] + leg_end[1]) + 11.0)

        hilt, _ = self.compute_blade_geometry(st)
        if st.tail_glyph in ("2", "3") and st.w_arm > 0.1:
            # Route arm cleanly up-left above the numeric spring-leg so it NEVER crosses over '3' or '2'!
            arm_c1 = (p_bot[0] - 26.0, p_bot[1] - 10.0)
            arm_c2 = (hilt[0] - 8.0, hilt[1] + 6.0)
        elif st.facing < 0.0:
            arm_c1 = (p_bot[0] - 17.0, p_bot[1] + 8.0)
            arm_c2 = (hilt[0] - 10.0, max(hilt[1] + 18.0, p_bot[1] - 5.0))
        else:
            arm_c1 = (p_bot[0] + 22.0, p_bot[1] + 7.0)
            arm_c2 = (hilt[0] + 9.0, hilt[1] + 15.0)
        arm_end = hilt

        # When morphed into a numeric spring-leg ('3' or '2'), suppress spline leg so the digit reads cleanly!
        wl = 0.0 if st.tail_glyph in ("2", "3") else max(0.0, min(1.0, st.w_leg))
        wa = max(0.0, min(1.0, st.w_arm))
        wr = max(0.0, 1.0 - wl - wa)
        s = wr + wl + wa
        wr, wl, wa = wr / s, wl / s, wa / s

        def mix3(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> tuple[float, float]:
            return (a[0] * wr + b[0] * wl + c[0] * wa, a[1] * wr + b[1] * wl + c[1] * wa)

        segs.append((p_bot, mix3(rest_c1, leg_c1, arm_c1), mix3(rest_c2, leg_c2, arm_c2), mix3(rest_end, leg_end, arm_end)))
        return segs

    def compute_bbox(self, st: EulerState) -> tuple[float, float, float, float]:
        """Exact bounding box of `e`'s deformed body (including morphed numeric tail leg if active)."""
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
        if st.tail_glyph in ("2", "3"):
            xs.extend([st.pos[0] - 18.0, st.pos[0] + 18.0])
            ys.append(st.pos[1])
        return (min(xs), min(ys), max(xs), max(ys))

    def draw_cairo(self, ctx: cairo.Context, st: EulerState, draw_sweep_fan_fn: Any = None) -> None:
        if st.alpha <= 0.005:
            return
        ctx.save()
        segs = self.build_spline_segments(st)

        # 1. Morphed numeric tail spring-leg ('3' or '2') organically welded beneath `e`!
        if st.tail_glyph in self._tail_glyphs:
            sc_y = max(0.58, min(1.32, st.tail_squash))
            sc_x = 1.0 + (1.0 - sc_y) * 0.28
            glyph_h = 58.0 * sc_y
            gx = st.pos[0] + 2.0 * (-st.facing)
            gy = st.pos[1] - glyph_h * 0.50
            # Short crisp connector stem welding e's bowl down into the top crown of '3'/'2'
            p_bot = segs[3][3]
            ctx.save()
            ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha)
            ctx.set_line_width(self.STROKE_W)
            ctx.set_line_cap(cairo.LINE_CAP_ROUND)
            ctx.new_path()
            ctx.move_to(p_bot[0], p_bot[1])
            ctx.line_to(gx, st.pos[1] - glyph_h * 0.94)
            ctx.stroke()
            ctx.restore()

            draw_glyphs_cairo(
                ctx,
                self._tail_glyphs[st.tail_glyph],
                gx,
                gy,
                scale_x=sc_x,
                scale_y=sc_y,
                rot_rad=st.lean_rad * 0.30,
                color=(1.0, 1.0, 1.0, st.alpha),
            )

        # 2. Pure mitered typographic `'1'` digit blade (50 deg open hook, ZERO "te" artifact!)
        if st.blade_active > 0.04:
            hilt, tip = self.compute_blade_geometry(st)
            if st.blade_smear_active and draw_sweep_fan_fn is not None:
                draw_sweep_fan_fn(
                    ctx, hilt, st.blade_len, st.blade_prev_angle, st.blade_angle, st.alpha * st.blade_active
                )
            ang = st.blade_angle
            dx, dy = math.cos(ang), math.sin(ang)
            px, py = -dy, dx
            w_blade = 8.2

            side = 1.0 if st.facing < 0.0 else -1.0
            c50, s50 = math.cos(0.87), math.sin(0.87)
            nx = -dx * c50 + px * side * s50
            ny = -dy * c50 + py * side * s50

            ctx.save()
            ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha * st.blade_active)
            ctx.set_line_width(w_blade)
            ctx.set_line_cap(cairo.LINE_CAP_BUTT)
            ctx.set_line_join(cairo.LINE_JOIN_MITER)
            ctx.new_path()
            ctx.move_to(hilt[0] - dx * 8.0, hilt[1] - dy * 8.0)
            ctx.line_to(tip[0], tip[1])
            ctx.line_to(tip[0] + nx * 24.0, tip[1] + ny * 24.0)
            ctx.stroke()
            ctx.restore()

        # 3. Crisp NotoSans-weight cubic-Bezier `e` body spline (butt terminals, round dome joins)
        ctx.set_source_rgba(1.0, 1.0, 1.0, st.alpha)
        ctx.set_line_width(self.STROKE_W)
        ctx.set_line_cap(cairo.LINE_CAP_BUTT)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        ctx.new_path()
        ctx.move_to(*segs[0][0])
        for _, c1, c2, p3 in segs:
            ctx.curve_to(c1[0], c1[1], c2[0], c2[1], p3[0], p3[1])
        ctx.stroke()

        # 4. Tightly-anchored 2nd-order spring `iπ` vector crown
        draw_glyphs_cairo(
            ctx,
            self._crown_glyphs,
            st.crown_pos[0],
            st.crown_pos[1],
            rot_rad=st.crown_rot,
            color=(1.0, 1.0, 1.0, st.alpha),
        )

        # 5. Expressive white chirp arcs
        if 0.0 <= st.chirp_u <= 1.0:
            cp = (st.crown_pos[0] + 20.0 * st.facing, st.crown_pos[1] - 14.0)
            arc_c = -0.35 if st.facing >= 0.0 else (math.pi + 0.35)
            ctx.set_line_width(2.6)
            for ri in range(3):
                ru = max(0.0, min(1.0, (st.chirp_u - ri * 0.14) / 0.72))
                if 0.01 < ru < 0.99:
                    ctx.set_source_rgba(1.0, 1.0, 1.0, (1.0 - ru) * 0.95 * st.alpha)
                    ctx.new_path()
                    ctx.arc(cp[0], cp[1], 13.0 + ru * 38.0, arc_c - 0.58, arc_c + 0.58)
                    ctx.stroke()
        ctx.restore()
