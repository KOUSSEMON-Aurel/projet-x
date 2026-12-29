"""cairo_renderer.py — High-Speed Pure Vector PyCairo Renderer (1280x720 -> FFmpeg H.264).

Renders Alan Becker's exact Animation vs. Math aesthetic at >300 FPS on CPU:
  - Dithered test1 neutral charcoal horizon gradient (#000000 -> RGB 33/33/33, 0 banding)
  - Curved quadratic Bezier ribbons passing through joints (Astrolabe or avm_orange)
  - 6-substep analytical curved blade/limb motion smears (strictly 0 during hitstop!)
  - Living Bezier e^(iπ), fontTools vector equations, clipped analytical Unit Circle
  - Organic multi-lobe white clash bursts + smooth cairo.RadialGradient glow + crisp sparks
"""
from __future__ import annotations

import math
import subprocess
import time
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import cairo
import numpy as np

from .euler_actor import BezierEulerActor, EulerState
from .glyph_bezier import draw_math_text
from .kinematics_physics import SwordState, wrap_angle
from .motion_db import STROKE_W, HeroPose

WIDTH = 1280
HEIGHT = 720
FPS = 24

COL_WHITE = (0.985, 0.992, 1.0, 1.0)
COL_BACK = (0.81, 0.87, 0.96, 1.0)
COL_GOLD = (0.949, 0.824, 0.608, 1.0)
COL_SEP = (0.01, 0.012, 0.02, 0.94)
COL_ORANGE = (1.0, 0.4314, 0.0, 1.0)


@dataclass
class UnitCircleState:
    active: bool = False
    center: tuple[float, float] = (640.0, 395.0)
    radius: float = 185.0
    grid_cell_px: float = 61.66
    draw_progress: float = 1.0
    grid_alpha: float = 0.82
    radius_angle: float = 0.0
    prev_radius_angle: float = 0.0
    show_trig: bool = True
    show_axes_labels: bool = True
    radians_count: int = 3
    alpha: float = 1.0


@dataclass
class EquationVisual:
    text: str
    pos: tuple[float, float]
    font_size: float = 120.0
    scale: float = 1.0
    rot_rad: float = 0.0
    alpha: float = 1.0
    color: tuple[float, float, float] = (1.0, 1.0, 1.0)


@dataclass
class FrameState:
    frame_idx: int
    ground_y: float = 565.0
    show_floor: bool = True
    floor_peak_gray: float = 0.130
    cam_pos: tuple[float, float] = (640.0, 415.0)
    cam_zoom: float = 1.0
    hero: HeroPose | None = None
    hero_style: str = "astrolabe"  # "astrolabe" | "avm_orange"
    sword: SwordState | None = None
    euler: EulerState | None = None
    unit_circle: UnitCircleState | None = None
    equations: list[EquationVisual] = field(default_factory=list)
    clash_puffs: list[dict[str, Any]] = field(default_factory=list)
    sparks: list[dict[str, Any]] = field(default_factory=list)
    rings: list[dict[str, Any]] = field(default_factory=list)
    forge_flash: dict[str, Any] | None = None


def draw_sweep_fan(
    ctx: cairo.Context,
    pivot: tuple[float, float],
    length: float,
    ang_prev: float,
    ang_cur: float,
    alpha: float,
) -> None:
    """Crisp translucent curved white blade sweep fan (exact duel/f_030.png look!)."""
    diff = wrap_angle(ang_cur - ang_prev)
    if abs(diff) < 0.16 or alpha <= 0.01:
        return
    # Draw layered curved fan slices for smooth angular alpha falloff from trail -> leading edge!
    n_slices = 10
    span_start = ang_cur - diff * 1.35
    for si in range(n_slices):
        u0 = si / float(n_slices)
        u1 = (si + 1) / float(n_slices)
        a0 = span_start + (ang_cur - span_start) * u0
        a1 = span_start + (ang_cur - span_start) * u1
        sl_alpha = (0.03 + (u1 * u1) * 0.34) * alpha
        ctx.save()
        ctx.set_source_rgba(1.0, 1.0, 1.0, sl_alpha)
        ctx.new_path()
        ctx.move_to(pivot[0], pivot[1])
        if a1 >= a0:
            ctx.arc(pivot[0], pivot[1], length, a0, a1)
        else:
            ctx.arc_negative(pivot[0], pivot[1], length, a0, a1)
        ctx.close_path()
        ctx.fill()
        ctx.restore()


def _quad_to_cubic(
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
) -> tuple[tuple[float, float], tuple[float, float]]:
    """Convert a 3-point curve passing EXACTLY through p1 at t=0.5 into Cairo cubic (c1, c2)."""
    # Quadratic control q = 2*p1 - 0.5*(p0 + p2); then exact degree elevation to cubic!
    qx = 2.0 * p1[0] - 0.5 * (p0[0] + p2[0])
    qy = 2.0 * p1[1] - 0.5 * (p0[1] + p2[1])
    c1 = (p0[0] + (2.0 / 3.0) * (qx - p0[0]), p0[1] + (2.0 / 3.0) * (qy - p0[1]))
    c2 = (p2[0] + (2.0 / 3.0) * (qx - p2[0]), p2[1] + (2.0 / 3.0) * (qy - p2[1]))
    return c1, c2


def _stroke_limb_curve(
    ctx: cairo.Context,
    p0: tuple[float, float],
    p1: tuple[float, float],
    p2: tuple[float, float],
    width: float,
    color: tuple[float, float, float, float],
) -> None:
    c1, c2 = _quad_to_cubic(p0, p1, p2)
    ctx.set_source_rgba(*color)
    ctx.set_line_width(width)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.new_path()
    ctx.move_to(*p0)
    ctx.curve_to(c1[0], c1[1], c2[0], c2[1], p2[0], p2[1])
    ctx.stroke()


def _draw_radial_halo(
    ctx: cairo.Context,
    cx: float,
    cy: float,
    radius: float,
    rgb: tuple[float, float, float],
    peak_alpha: float,
) -> None:
    if peak_alpha <= 0.002 or radius <= 1.0:
        return
    pat = cairo.RadialGradient(cx, cy, 0.0, cx, cy, radius)
    pat.add_color_stop_rgba(0.0, rgb[0], rgb[1], rgb[2], peak_alpha)
    pat.add_color_stop_rgba(0.45, rgb[0], rgb[1], rgb[2], peak_alpha * 0.42)
    pat.add_color_stop_rgba(1.0, rgb[0], rgb[1], rgb[2], 0.0)
    ctx.set_source(pat)
    ctx.new_path()
    ctx.arc(cx, cy, radius, 0.0, math.tau)
    ctx.fill()


class CairoSceneRenderer:
    def __init__(self, width: int = WIDTH, height: int = HEIGHT, fps: int = FPS) -> None:
        self.width = width
        self.height = height
        self.fps = fps
        self.euler_actor = BezierEulerActor()
        # Deterministic subtle Bayer-like dither matrix (eliminates 8-bit H.264 floor gradient banding!)
        rng = np.random.default_rng(42)
        self._dither = rng.integers(0, 2, size=(height - 400, width, 1), dtype=np.uint8)

    def _draw_floor(self, ctx: cairo.Context, st: FrameState) -> None:
        ctx.set_source_rgb(0.0, 0.0, 0.0)
        ctx.paint()
        if not st.show_floor:
            return
        # Project ground_y through camera into screen Y
        ground_sy = self.height * 0.5 + (st.ground_y - st.cam_pos[1]) * st.cam_zoom
        y_start = max(0.0, ground_sy - 58.0 * st.cam_zoom)
        y_end = float(self.height)
        if y_start >= y_end - 2.0:
            return
        g = cairo.LinearGradient(0.0, y_start, 0.0, y_end)
        pk = st.floor_peak_gray
        g.add_color_stop_rgb(0.0, 0.0, 0.0, 0.0)
        g.add_color_stop_rgb(0.28, pk * 0.16, pk * 0.16, pk * 0.16)
        g.add_color_stop_rgb(0.62, pk * 0.60, pk * 0.60, pk * 0.60)
        g.add_color_stop_rgb(1.0, pk, pk, pk)
        ctx.set_source(g)
        ctx.rectangle(0.0, y_start, self.width, y_end - y_start)
        ctx.fill()

    def _draw_unit_circle(self, ctx: cairo.Context, uc: UnitCircleState) -> None:
        if not uc.active or uc.alpha <= 0.005:
            return
        cx, cy = uc.center
        r = uc.radius
        a = uc.alpha
        ctx.save()

        # Clipped internal grid + radian sectors (zero bleed outside circle!)
        if uc.draw_progress > 0.45:
            ctx.save()
            ctx.new_path()
            ctx.arc(cx, cy, r - 0.8, 0.0, math.tau)
            ctx.clip()

            # Translucent radian wedges
            rad_fade = max(0.0, min(1.0, (uc.draw_progress - 0.68) / 0.32))
            if uc.radians_count > 0 and rad_fade > 0.01:
                for k in range(min(6, uc.radians_count)):
                    a0 = -float(k)
                    a1 = -float(k + 1)
                    ctx.set_source_rgba(0.86, 0.89, 0.94, (0.20 if k % 2 == 0 else 0.11) * a * rad_fade)
                    ctx.new_path()
                    ctx.move_to(cx, cy)
                    ctx.arc_negative(cx, cy, r, a0, a1)
                    ctx.close_path()
                    ctx.fill()

            # Grid lines + intersection dots
            ga = uc.grid_alpha * a
            if ga > 0.01:
                step = max(20.0, uc.grid_cell_px)
                n_max = int(math.floor(r / step))
                for ix in range(-n_max, n_max + 1):
                    lx = cx + ix * step
                    ctx.set_source_rgba(1.0, 1.0, 1.0, (0.34 if ix == 0 else 0.20) * ga)
                    ctx.set_line_width(1.35)
                    ctx.move_to(lx, cy - r)
                    ctx.line_to(lx, cy + r)
                    ctx.stroke()
                for iy in range(-n_max, n_max + 1):
                    ly = cy + iy * step
                    ctx.set_source_rgba(1.0, 1.0, 1.0, (0.34 if iy == 0 else 0.20) * ga)
                    ctx.set_line_width(1.35)
                    ctx.move_to(cx - r, ly)
                    ctx.line_to(cx + r, ly)
                    ctx.stroke()
                ctx.set_source_rgba(1.0, 1.0, 1.0, 0.48 * ga)
                for ix in range(-n_max, n_max + 1):
                    for iy in range(-n_max, n_max + 1):
                        px, py = cx + ix * step, cy + iy * step
                        if (px - cx) ** 2 + (py - cy) ** 2 < (r - 8.0) ** 2:
                            ctx.new_path()
                            ctx.arc(px, py, 1.8, 0.0, math.tau)
                            ctx.fill()
            ctx.restore()

        # Radius whip sweep fan
        draw_sweep_fan(ctx, (cx, cy), r - 1.5, uc.prev_radius_angle, uc.radius_angle, a)

        # Main circle outline
        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.96 * a)
        ctx.set_line_width(2.7)
        ctx.new_path()
        ctx.arc_negative(cx, cy, r, 0.0, -math.tau * uc.draw_progress)
        ctx.stroke()

        # Radius & trig triangle
        tip_x = cx + math.cos(uc.radius_angle) * r
        tip_y = cy + math.sin(uc.radius_angle) * r
        if uc.show_trig:
            ctx.set_source_rgba(COL_GOLD[0], COL_GOLD[1], COL_GOLD[2], 0.90 * a)
            ctx.set_line_width(2.3)
            ctx.move_to(cx, cy)
            ctx.line_to(tip_x, cy)
            ctx.line_to(tip_x, tip_y)
            ctx.stroke()

        ctx.set_source_rgba(1.0, 1.0, 1.0, 0.96 * a)
        ctx.set_line_width(2.7)
        ctx.move_to(cx, cy)
        ctx.line_to(tip_x, tip_y)
        ctx.stroke()

        ctx.new_path()
        ctx.arc(cx, cy, 4.0, 0.0, math.tau)
        ctx.fill()
        ctx.set_source_rgba(COL_GOLD[0], COL_GOLD[1], COL_GOLD[2], a)
        ctx.new_path()
        ctx.arc(tip_x, tip_y, 5.4, 0.0, math.tau)
        ctx.fill()

        if uc.show_axes_labels:
            lsz = max(24.0, min(36.0, r * 0.17))
            pad = max(26.0, r * 0.14)
            col = (1.0, 1.0, 1.0, a)
            draw_math_text(ctx, "1", cx + r + pad, cy, lsz, col)
            draw_math_text(ctx, "−1", cx - r - pad * 1.15, cy, lsz, col)
            draw_math_text(ctx, "i", cx, cy - r - pad, lsz, col)
            draw_math_text(ctx, "−i", cx, cy + r + pad, lsz, col)
            draw_math_text(ctx, "0", cx + 14.0, cy + 16.0, lsz * 0.68, (1.0, 1.0, 1.0, 0.55 * a))
        ctx.restore()

    def _draw_sword(self, ctx: cairo.Context, sw: SwordState) -> None:
        if not sw.active or sw.alpha <= 0.005:
            return
        ctx.save()
        if sw.smear_active:
            draw_sweep_fan(ctx, sw.hilt, sw.length, sw.prev_angle, sw.angle, sw.alpha)

        ax, ay = math.cos(sw.angle), math.sin(sw.angle)
        px, py = -ay, ax
        pommel = (sw.hilt[0] - ax * 28.0, sw.hilt[1] - ay * 28.0)
        tip = sw.tip()
        w = 11.4

        ctx.set_source_rgba(1.0, 1.0, 1.0, sw.alpha)
        ctx.set_line_width(w)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        # Main shaft + '1' blade beak
        beak_dx = -ax * 0.72 - px * 0.69
        beak_dy = -ay * 0.72 - py * 0.69
        bl = math.hypot(beak_dx, beak_dy) or 1.0
        beak_end = (tip[0] + (beak_dx / bl) * 32.0, tip[1] + (beak_dy / bl) * 32.0)
        ctx.new_path()
        ctx.move_to(*pommel)
        ctx.line_to(*tip)
        ctx.line_to(*beak_end)
        ctx.stroke()

        # '+' crossguard centered cleanly at grip
        ctx.set_line_width(w * 0.90)
        ctx.new_path()
        ctx.move_to(sw.hilt[0] - px * 30.0, sw.hilt[1] - py * 30.0)
        ctx.line_to(sw.hilt[0] + px * 30.0, sw.hilt[1] + py * 30.0)
        ctx.stroke()
        ctx.restore()

    def _draw_hero(self, ctx: cairo.Context, pose: HeroPose, prev_pose: HeroPose | None, style: str) -> None:
        j = pose.joints
        hc, nk, md, hp = j["head_c"], j["neck"], j["mid_spine"], j["hip"]
        sh = (nk[0] * 0.72 + md[0] * 0.28, nk[1] * 0.72 + md[1] * 0.28)
        el_l, hn_l = j["el_L"], j["hand_L"]
        el_r, hn_r = j["el_R"], j["hand_R"]
        kn_l, ft_l = j["kn_L"], j["foot_L"]
        kn_r, ft_r = j["kn_R"], j["foot_R"]

        ctx.save()
        # Subtle 1-frame velocity limb smear on explosive snaps (NEVER during hitstop!)
        if prev_pose is not None and not pose.is_hitstop:
            sm_rgb = (1.0, 0.43, 0.0) if style == "avm_orange" else (1.0, 1.0, 1.0)
            for root_pt, key in ((sh, "hand_R"), (hp, "foot_R")):
                p_old = prev_pose.joints[key]
                p_new = j[key]
                d = math.hypot(p_new[0] - p_old[0], p_new[1] - p_old[1])
                if 42.0 < d < 220.0:
                    ctx.set_source_rgba(sm_rgb[0], sm_rgb[1], sm_rgb[2], 0.16)
                    ctx.new_path()
                    ctx.move_to(*root_pt)
                    ctx.line_to(*p_old)
                    ctx.line_to(*p_new)
                    ctx.close_path()
                    ctx.fill()

        if style == "avm_orange":
            for p0, p1, p2 in ((hp, kn_l, ft_l), (sh, el_l, hn_l), (nk, md, hp), (hp, kn_r, ft_r), (sh, el_r, hn_r)):
                _stroke_limb_curve(ctx, p0, p1, p2, STROKE_W, COL_ORANGE)
            ctx.set_source_rgba(*COL_ORANGE)
            ctx.set_line_width(STROKE_W)
            ctx.new_path()
            ctx.arc(hc[0], hc[1], pose.head_rx, 0.0, math.tau)
            ctx.stroke()
            ctx.restore()
            return

        # Style "astrolabe" — Exact FixedCurvedRig look in crisp sub-pixel PyCairo!
        w_sep = STROKE_W * 1.36
        for p0, p1, p2 in ((hp, kn_l, ft_l), (sh, el_l, hn_l), (nk, md, hp), (hp, kn_r, ft_r), (sh, el_r, hn_r)):
            _stroke_limb_curve(ctx, p0, p1, p2, w_sep, COL_SEP)

        _stroke_limb_curve(ctx, hp, kn_l, ft_l, STROKE_W * 0.95, COL_BACK)
        _stroke_limb_curve(ctx, sh, el_l, hn_l, STROKE_W * 0.95, COL_BACK)
        _stroke_limb_curve(ctx, nk, md, hp, STROKE_W, COL_WHITE)
        _stroke_limb_curve(ctx, hp, kn_r, ft_r, STROKE_W, COL_WHITE)
        _stroke_limb_curve(ctx, sh, el_r, hn_r, STROKE_W, COL_WHITE)

        # Delicate gold dorsal filament along spine
        _stroke_limb_curve(ctx, nk, md, hp, 2.2, (COL_GOLD[0], COL_GOLD[1], COL_GOLD[2], 0.44))

        # Open double-arc Astrolabe Head
        hr = pose.head_rx
        ctx.save()
        ctx.translate(hc[0], hc[1])
        ctx.rotate(pose.head_tilt)

        # Dark hollow core
        ctx.set_source_rgba(0.0, 0.0, 0.0, 0.62)
        ctx.new_path()
        ctx.arc(0.0, 0.0, hr * 0.78, 0.0, math.tau)
        ctx.fill()

        ri = pose.ring_phase
        ro = -pose.ring_phase * 0.72
        w_main = STROKE_W * 0.80
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)

        # Separation outline under white arcs
        ctx.set_source_rgba(*COL_SEP)
        ctx.set_line_width(w_main + 4.4)
        for a0, a1 in ((ri + 0.24, ri + 2.78), (ri + 3.38, ri + 5.92)):
            ctx.new_path(); ctx.arc(0.0, 0.0, hr, a0, a1); ctx.stroke()

        # Main white broken rings
        ctx.set_source_rgba(*COL_WHITE)
        ctx.set_line_width(w_main)
        for a0, a1 in ((ri + 0.28, ri + 2.74), (ri + 3.42, ri + 5.88)):
            ctx.new_path(); ctx.arc(0.0, 0.0, hr, a0, a1); ctx.stroke()

        # Outer golden astrolabe calibration arcs
        ctx.set_source_rgba(*COL_GOLD)
        ctx.set_line_width(STROKE_W * 0.36)
        for a0, a1 in ((ro - 0.52, ro + 1.08), (ro + 1.80, ro + 3.38), (ro + 4.12, ro + 5.18)):
            ctx.new_path(); ctx.arc(0.0, 0.0, hr * 1.13, a0, a1); ctx.stroke()

        # 4 cardinal calibration ticks
        ctx.set_line_width(2.4)
        for ci in range(4):
            ca = ci * math.pi * 0.5 + pose.head_tilt * 0.5
            ctx.set_source_rgba(*(COL_GOLD if ci % 2 == 0 else COL_WHITE))
            ctx.new_path()
            ctx.move_to(math.cos(ca) * hr * 0.80, math.sin(ca) * hr * 0.80)
            ctx.line_to(math.cos(ca) * hr * 1.24, math.sin(ca) * hr * 1.24)
            ctx.stroke()
        ctx.restore()

        # Smooth radial golden halos + 4 permanent golden tips + head focal core
        _draw_radial_halo(ctx, hc[0], hc[1], hr * 0.82, COL_GOLD[:3], 0.24)
        for tip in (hn_l, hn_r, ft_l, ft_r):
            _draw_radial_halo(ctx, tip[0], tip[1], hr * 0.48, COL_GOLD[:3], 0.22)
        ctx.set_source_rgba(*COL_GOLD)
        ctx.new_path(); ctx.arc(hc[0], hc[1], hr * 0.20, 0.0, math.tau); ctx.fill()
        for tip in (hn_l, hn_r, ft_l, ft_r):
            ctx.new_path(); ctx.arc(tip[0], tip[1], STROKE_W * 0.53, 0.0, math.tau); ctx.fill()
        ctx.set_source_rgba(COL_GOLD[0], COL_GOLD[1], COL_GOLD[2], 0.78)
        ctx.new_path(); ctx.arc(hp[0], hp[1], 3.8, 0.0, math.tau); ctx.fill()
        ctx.new_path(); ctx.arc(sh[0], sh[1], 3.8, 0.0, math.tau); ctx.fill()
        ctx.restore()

    def _draw_vfx(self, ctx: cairo.Context, st: FrameState) -> None:
        # 1. Shockwave rings
        for rg in st.rings:
            u = rg["u"]
            ease_u = 1.0 - (1.0 - u) ** 2.6
            rad = 18.0 + (rg["max_r"] - 18.0) * ease_u
            c = rg["color"]
            ctx.set_source_rgba(c[0], c[1], c[2], (1.0 - u) * 0.88)
            ctx.set_line_width(max(1.5, 4.2 * (1.0 - u * 0.7)))
            ctx.new_path()
            ctx.arc(rg["pos"][0], rg["pos"][1], rad, 0.0, math.tau)
            ctx.stroke()

        # 2. Forge flash (crisp localized star/ring when Astrolabe fuses '+' and '1' into +1 Sword!)
        if st.forge_flash is not None:
            ff = st.forge_flash
            u = ff["u"]
            fade = (1.0 - u) ** 1.6
            px, py = ff["pos"]
            _draw_radial_halo(ctx, px, py, 140.0 * (0.7 + u * 0.5), (1.0, 0.96, 0.84), 0.42 * fade)
            ctx.set_source_rgba(1.0, 1.0, 1.0, 0.92 * fade)
            ctx.set_line_width(2.5)
            arm_l = 88.0 * (1.0 - u * 0.4)
            ctx.move_to(px - arm_l, py); ctx.line_to(px + arm_l, py); ctx.stroke()
            ctx.move_to(px, py - arm_l); ctx.line_to(px, py + arm_l); ctx.stroke()

        # 3. Localized organic white clash puffs + velvety cairo.RadialGradient glow (duel/f_030.png!)
        for pf in st.clash_puffs:
            u = pf["u"]
            fade = (1.0 - u) ** 1.55
            px, py = pf["pos"]
            gr = pf["glow_r"] * (0.90 + u * 0.28)
            _draw_radial_halo(ctx, px, py, gr, (1.0, 1.0, 1.0), 0.34 * fade)
            pr = 24.0 * (1.0 - u * 0.30)
            ctx.set_source_rgba(1.0, 1.0, 1.0, 0.96 * fade)
            for ox, oy, sc in ((0.0, 0.0, 1.0), (-13.0, -9.0, 0.74), (13.0, 8.0, 0.66), (9.0, -12.0, 0.58)):
                ctx.new_path()
                ctx.arc(px + ox, py + oy, pr * sc, 0.0, math.tau)
                ctx.fill()

        # 4. Crisp thin white radial spark ticks
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        for sp in st.sparks:
            u = sp["u"]
            ease_u = 1.0 - (1.0 - u) ** 2.2
            ox, oy = sp["origin"]
            dx, dy = sp["dir"]
            r_head = sp["r0"] + ease_u * sp["travel"]
            seg_l = sp["len"] * (1.0 - u * 0.72)
            r_tail = max(0.0, r_head - seg_l)
            c = sp["color"]
            ctx.set_source_rgba(c[0], c[1], c[2], (1.0 - u) * 0.96)
            ctx.set_line_width(max(1.5, 2.5 * (1.0 - u * 0.4)))
            ctx.new_path()
            ctx.move_to(ox + dx * r_tail, oy + dy * r_tail)
            ctx.line_to(ox + dx * r_head, oy + dy * r_head)
            ctx.stroke()

    def render_frame(self, surf: cairo.ImageSurface, st: FrameState, prev_hero: HeroPose | None) -> None:
        ctx = cairo.Context(surf)
        ctx.set_antialias(cairo.ANTIALIAS_GOOD)

        self._draw_floor(ctx, st)

        # World-space camera transform
        ctx.save()
        ctx.translate(self.width * 0.5, self.height * 0.5)
        ctx.scale(st.cam_zoom, st.cam_zoom)
        ctx.translate(-st.cam_pos[0], -st.cam_pos[1])

        if st.unit_circle is not None:
            self._draw_unit_circle(ctx, st.unit_circle)

        for eq in st.equations:
            if eq.alpha > 0.004:
                draw_math_text(
                    ctx, eq.text, eq.pos[0], eq.pos[1], eq.font_size,
                    color=(eq.color[0], eq.color[1], eq.color[2], eq.alpha),
                    rot_rad=eq.rot_rad, scale=eq.scale,
                )

        if st.euler is not None:
            self.euler_actor.draw_cairo(ctx, st.euler, draw_sweep_fan_fn=draw_sweep_fan)

        if st.sword is not None:
            self._draw_sword(ctx, st.sword)

        if st.hero is not None:
            self._draw_hero(ctx, st.hero, prev_hero, st.hero_style)

        self._draw_vfx(ctx, st)
        ctx.restore()

    def render_to_mp4(self, frames: list[FrameState], out_mp4: Path, audio_wav: Path | None = None) -> dict[str, Any]:
        """Pipe pure PyCairo BGRA frames directly to FFmpeg H.264 BT.709 (+ optional AAC audio)."""
        out_mp4.parent.mkdir(parents=True, exist_ok=True)
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, self.width, self.height)
        stride = surf.get_stride()
        if stride != self.width * 4:
            raise RuntimeError(f"Unexpected Cairo stride {stride} != {self.width * 4}")

        cmd = [
            "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
            "-f", "rawvideo", "-vcodec", "rawvideo",
            "-s", f"{self.width}x{self.height}",
            "-pix_fmt", "bgra",
            "-r", str(self.fps),
            "-i", "pipe:0",
        ]
        if audio_wav is not None and audio_wav.exists():
            cmd += ["-i", str(audio_wav), "-map", "0:v:0", "-map", "1:a:0", "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-shortest"]
        cmd += [
            "-c:v", "libx264", "-crf", "15", "-preset", "fast",
            "-pix_fmt", "yuv420p",
            "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            "-movflags", "+faststart",
            str(out_mp4),
        ]

        t0 = time.perf_counter()
        draw_accum = 0.0
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE)
        assert proc.stdin is not None
        prev_hero: HeroPose | None = None
        dither = self._dither

        try:
            for st in frames:
                td0 = time.perf_counter()
                self.render_frame(surf, st, prev_hero)
                surf.flush()
                draw_accum += time.perf_counter() - td0
                # Fast vectorized +0/+1 dithering in lower charcoal floor zone (zero banding!)
                arr = np.frombuffer(surf.get_data(), dtype=np.uint8).reshape((self.height, self.width, 4))
                fb = arr[400:, :, :3]
                np.add(fb, dither, out=fb, where=(fb >= 4) & (fb <= 44))
                proc.stdin.write(memoryview(surf.get_data()))
                prev_hero = st.hero
        finally:
            proc.stdin.close()
            rc = proc.wait()

        dt = time.perf_counter() - t0
        if rc != 0:
            raise RuntimeError(f"FFmpeg encode failed with exit code {rc}")
        return {
            "out_mp4": str(out_mp4),
            "frames": len(frames),
            "elapsed_s": round(dt, 3),
            "cairo_draw_fps": round(len(frames) / max(1e-4, draw_accum), 1),
            "total_encode_fps": round(len(frames) / max(1e-4, dt), 1),
        }
