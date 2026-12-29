"""glyph_bezier.py — Exact TrueType/OpenType Bezier glyph extraction & FFD warping for PyCairo.

Extracts exact cubic Bezier paths from NotoSans-Regular.ttf / NotoSansMath-Regular.ttf /
STIXTwoMath-Regular.ttf via fontTools, supports arbitrary per-vertex 2D warping (squash,
bend, wave, shatter) and crisp superscript math layout ("e^(iπ) + 1 = 0").
"""
from __future__ import annotations

import math
import re
from dataclasses import dataclass
from pathlib import Path
from typing import Callable

import cairo
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.ttLib import TTFont

FONT_SEARCH_PATHS = [
    Path("/home/aurel/GAME/godot-projet-x/cinema_avm/assets/fonts/NotoSans-Regular.ttf"),
    Path("/home/aurel/GAME/godot-projet-x/cinema_avm/assets/fonts/NotoSansMath-Regular.ttf"),
    Path("/home/aurel/GAME/godot-projet-x/assets/fonts/STIXTwoMath-Regular.ttf"),
]

# Each op is ("M", (x,y)), ("L", (x,y)), ("C", (c1x,c1y), (c2x,c2y), (x,y)), or ("Z",)
BezierOp = tuple
WarpFn = Callable[[float, float], tuple[float, float]]


@dataclass
class GlyphContour:
    char: str
    ops: list[BezierOp]
    advance_x: float
    bbox: tuple[float, float, float, float]  # xmin, ymin, xmax, ymax (Y-down, origin on baseline)
    offset_x: float = 0.0
    offset_y: float = 0.0
    scale: float = 1.0


class FontBezierBank:
    """Caches exact cubic Bezier contours normalized to em=1.0 (Y-down, baseline at y=0)."""

    def __init__(self) -> None:
        self._fonts: list[tuple[TTFont, dict[int, str], float]] = []
        for fp in FONT_SEARCH_PATHS:
            if fp.exists():
                tt = TTFont(str(fp))
                self._fonts.append((tt, tt.getBestCmap() or {}, float(tt["head"].unitsPerEm)))
        self._cache: dict[str, tuple[list[BezierOp], float, tuple[float, float, float, float]]] = {}

    def _extract_char(self, ch: str) -> tuple[list[BezierOp], float, tuple[float, float, float, float]]:
        if ch in self._cache:
            return self._cache[ch]
        if ch == " ":
            res = ([], 0.30, (0.0, 0.0, 0.30, 0.0))
            self._cache[ch] = res
            return res

        # Map ASCII minus to mathematical minus if needed, fallback cleanly
        candidates = [ch]
        if ch == "−":
            candidates.append("-")
        elif ch == "-":
            candidates.append("−")

        chosen = None
        for cand in candidates:
            cp = ord(cand)
            for tt, cmap, upem in self._fonts:
                if cp in cmap:
                    chosen = (tt, cmap[cp], upem)
                    break
            if chosen is not None:
                break

        if chosen is None:
            res = ([], 0.50, (0.0, -0.7, 0.5, 0.0))
            self._cache[ch] = res
            return res

        tt, gname, upem = chosen
        gset = tt.getGlyphSet()
        adv_x = float(tt["hmtx"][gname][0]) / upem
        pen = DecomposingRecordingPen(gset)
        gset[gname].draw(pen)

        def to_px(pt: tuple[float, float]) -> tuple[float, float]:
            return (float(pt[0]) / upem, -float(pt[1]) / upem)

        ops: list[BezierOp] = []
        cur: tuple[float, float] = (0.0, 0.0)
        start_pt: tuple[float, float] = (0.0, 0.0)
        xs: list[float] = []
        ys: list[float] = []

        def track(p: tuple[float, float]) -> None:
            xs.append(p[0])
            ys.append(p[1])

        def emit_quad(p0: tuple[float, float], q: tuple[float, float], p2: tuple[float, float]) -> None:
            c1 = (p0[0] + (2.0 / 3.0) * (q[0] - p0[0]), p0[1] + (2.0 / 3.0) * (q[1] - p0[1]))
            c2 = (p2[0] + (2.0 / 3.0) * (q[0] - p2[0]), p2[1] + (2.0 / 3.0) * (q[1] - p2[1]))
            ops.append(("C", c1, c2, p2))
            track(c1)
            track(c2)
            track(p2)

        for cmd, args in pen.value:
            if cmd == "moveTo":
                cur = to_px(args[0])
                start_pt = cur
                ops.append(("M", cur))
                track(cur)
            elif cmd == "lineTo":
                nxt = to_px(args[0])
                ops.append(("L", nxt))
                track(nxt)
                cur = nxt
            elif cmd == "curveTo":
                if len(args) == 3:
                    c1, c2, p2 = to_px(args[0]), to_px(args[1]), to_px(args[2])
                    ops.append(("C", c1, c2, p2))
                    track(c1); track(c2); track(p2)
                    cur = p2
            elif cmd == "qCurveTo":
                if not args:
                    continue
                if args[-1] is None:
                    # Closed all-off-curve TrueType spline
                    offs = [to_px(p) for p in args[:-1]]
                    n = len(offs)
                    if n == 0:
                        continue
                    m_last = (0.5 * (offs[-1][0] + offs[0][0]), 0.5 * (offs[-1][1] + offs[0][1]))
                    ops.append(("M", m_last))
                    track(m_last)
                    cur = m_last
                    start_pt = m_last
                    for i in range(n):
                        q = offs[i]
                        qn = offs[(i + 1) % n]
                        p2 = (0.5 * (q[0] + qn[0]), 0.5 * (q[1] + qn[1]))
                        emit_quad(cur, q, p2)
                        cur = p2
                else:
                    pts = [to_px(p) for p in args]
                    if len(pts) == 1:
                        ops.append(("L", pts[0]))
                        track(pts[0])
                        cur = pts[0]
                    else:
                        for i in range(len(pts) - 2):
                            q = pts[i]
                            qn = pts[i + 1]
                            mid = (0.5 * (q[0] + qn[0]), 0.5 * (q[1] + qn[1]))
                            emit_quad(cur, q, mid)
                            cur = mid
                        emit_quad(cur, pts[-2], pts[-1])
                        cur = pts[-1]
            elif cmd in ("closePath", "endPath"):
                ops.append(("Z",))
                cur = start_pt

        bbox = (min(xs), min(ys), max(xs), max(ys)) if xs else (0.0, -0.7, adv_x, 0.0)
        res = (ops, adv_x, bbox)
        self._cache[ch] = res
        return res

    def layout_math_string(self, text: str, font_size: float) -> tuple[list[GlyphContour], tuple[float, float, float, float]]:
        """Lay out text with clean superscript parsing `base^(sup)` centered around (0, 0)."""
        glyphs: list[GlyphContour] = []
        cursor_x = 0.0

        # Tokenize superscripts like e^(iπ)
        tokens: list[tuple[str, bool]] = []
        pos = 0
        for m in re.finditer(r"\^\(([^)]+)\)", text):
            if m.start() > pos:
                tokens.append((text[pos:m.start()], False))
            tokens.append((m.group(1), True))
            pos = m.end()
        if pos < len(text):
            tokens.append((text[pos:], False))

        for seg, is_sup in tokens:
            sc = font_size * (0.48 if is_sup else 1.0)
            y_off = -font_size * 0.44 if is_sup else 0.0
            if is_sup:
                cursor_x += font_size * 0.02
            for ch in seg:
                ops, adv, bbox = self._extract_char(ch)
                glyphs.append(GlyphContour(
                    char=ch,
                    ops=ops,
                    advance_x=adv * sc,
                    bbox=(bbox[0] * sc, bbox[1] * sc, bbox[2] * sc, bbox[3] * sc),
                    offset_x=cursor_x,
                    offset_y=y_off,
                    scale=sc,
                ))
                cursor_x += adv * sc
            if is_sup:
                cursor_x += font_size * 0.05

        if not glyphs:
            return [], (0.0, 0.0, 0.0, 0.0)

        xmin = min(g.offset_x + g.bbox[0] for g in glyphs)
        xmax = max(g.offset_x + g.bbox[2] for g in glyphs)
        ymin = min(g.offset_y + g.bbox[1] for g in glyphs)
        ymax = max(g.offset_y + g.bbox[3] for g in glyphs)
        cx = 0.5 * (xmin + xmax)
        cy = 0.5 * (ymin + ymax)
        for g in glyphs:
            g.offset_x -= cx
            g.offset_y -= cy
        return glyphs, (xmin - cx, ymin - cy, xmax - cx, ymax - cy)


_GLOBAL_BANK: FontBezierBank | None = None


def get_font_bank() -> FontBezierBank:
    global _GLOBAL_BANK
    if _GLOBAL_BANK is None:
        _GLOBAL_BANK = FontBezierBank()
    return _GLOBAL_BANK


def draw_glyphs_cairo(
    ctx: cairo.Context,
    glyphs: list[GlyphContour],
    x: float,
    y: float,
    scale_x: float = 1.0,
    scale_y: float = 1.0,
    rot_rad: float = 0.0,
    color: tuple[float, float, float, float] = (1.0, 1.0, 1.0, 1.0),
    ffd: WarpFn | None = None,
) -> None:
    """Draw vector Bezier glyphs onto a PyCairo context with optional per-vertex FFD warp."""
    if color[3] <= 0.004 or not glyphs:
        return
    ctx.save()
    ctx.translate(x, y)
    if abs(rot_rad) > 1e-5:
        ctx.rotate(rot_rad)
    if abs(scale_x - 1.0) > 1e-5 or abs(scale_y - 1.0) > 1e-5:
        ctx.scale(scale_x, scale_y)
    ctx.set_source_rgba(*color)
    ctx.set_fill_rule(cairo.FILL_RULE_WINDING)

    for g in glyphs:
        if not g.ops:
            continue
        ox, oy, sc = g.offset_x, g.offset_y, g.scale

        def xf(pt: tuple[float, float]) -> tuple[float, float]:
            px = ox + pt[0] * sc
            py = oy + pt[1] * sc
            return ffd(px, py) if ffd is not None else (px, py)

        ctx.new_path()
        for op in g.ops:
            kind = op[0]
            if kind == "M":
                ctx.move_to(*xf(op[1]))
            elif kind == "L":
                ctx.line_to(*xf(op[1]))
            elif kind == "C":
                c1 = xf(op[1]); c2 = xf(op[2]); p2 = xf(op[3])
                ctx.curve_to(c1[0], c1[1], c2[0], c2[1], p2[0], p2[1])
            elif kind == "Z":
                ctx.close_path()
        ctx.fill()
    ctx.restore()


def draw_math_text(
    ctx: cairo.Context,
    text: str,
    x: float,
    y: float,
    font_size: float,
    color: tuple[float, float, float, float] = (1.0, 1.0, 1.0, 1.0),
    rot_rad: float = 0.0,
    scale: float = 1.0,
    ffd: WarpFn | None = None,
) -> tuple[float, float, float, float]:
    glyphs, bbox = get_font_bank().layout_math_string(text, font_size)
    draw_glyphs_cairo(ctx, glyphs, x, y, scale, scale, rot_rad, color, ffd=ffd)
    return bbox
