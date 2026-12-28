#!/usr/bin/env python3
"""math_svg_cache.py — Cache vectoriel Typst/SVG + moteur symbolique SymPy (Couche 4).

Opérations symboliques déterministes :
  - combine(a, b)          : fusion et simplification exacte
  - annihilate(a, b)       : vérifie simplify(a + b) == 0 -> '0' + méta onde dorée
  - multiply_i(expr)       : rotation complexe 90° exacte (1 -> i -> -1 -> -i)
  - break_equation(lhs,rhs): découpe l'équation en jetons adressables (handles grip_L/R)
  - taylor_expand(expr,v,n): génère les termes ordonnés du développement de Taylor
"""
from __future__ import annotations

import hashlib
import json
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path
from typing import Any

import sympy as sp

CACHE_DIR = Path(__file__).resolve().parent.parent / "cache"
CACHE_INDEX = CACHE_DIR / "math_paths.json"


def _has_typst() -> bool:
    try:
        import typst  # noqa: F401
        return True
    except Exception:
        return False


def compile_typst_svg(typst_expr: str, font_size_pt: float = 38.0, color: str = "white") -> dict[str, Any]:
    """Compile une expression Typst en SVG vectoriel et la met en cache SHA-256."""
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    index: dict[str, Any] = {}
    if CACHE_INDEX.exists():
        try:
            index = json.loads(CACHE_INDEX.read_text(encoding="utf-8"))
        except Exception:
            index = {}

    key_src = f"typst_v1|{font_size_pt:.1f}|{color}|{typst_expr}"
    h = hashlib.sha256(key_src.encode("utf-8")).hexdigest()[:16]
    if h in index:
        entry = index[h]
        svg_p = CACHE_DIR / entry["svg_file"]
        if svg_p.exists():
            return entry

    svg_file = f"expr_{h}.svg"
    svg_path = CACHE_DIR / svg_file

    if _has_typst():
        import typst
        src = (
            f'#set page(width: auto, height: auto, margin: 4pt, fill: none)\n'
            f'#set text(fill: {color}, size: {font_size_pt:.1f}pt)\n'
            f'$ {typst_expr} $\n'
        ).encode("utf-8")
        svg_bytes = typst.compile(src, format="svg")
        svg_text = svg_bytes.decode("utf-8")
        svg_path.write_text(svg_text, encoding="utf-8")
        root = ET.fromstring(svg_text)
        vb = root.attrib.get("viewBox", "0 0 120 40").split()
        w_pt = float(vb[2]) if len(vb) >= 4 else 120.0
        h_pt = float(vb[3]) if len(vb) >= 4 else 40.0
        backend = "typst"
    else:
        # Repli vectoriel immédiat basé sur texte SVG propre (rendu ThorVG/STIXTwoMath côté Godot)
        est_w = max(36.0, len(typst_expr) * font_size_pt * 0.56)
        est_h = font_size_pt * 1.4
        esc = typst_expr.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        svg_text = (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {est_w:.1f} {est_h:.1f}" '
            f'width="{est_w:.1f}pt" height="{est_h:.1f}pt">'
            f'<text x="{est_w*0.5:.1f}" y="{est_h*0.72:.1f}" text-anchor="middle" '
            f'font-family="STIX Two Math, Noto Sans Math, serif" font-size="{font_size_pt:.1f}" fill="{color}">{esc}</text></svg>'
        )
        svg_path.write_text(svg_text, encoding="utf-8")
        w_pt, h_pt = est_w, est_h
        backend = "svg_font_fallback"

    entry = {
        "hash": h,
        "expr": typst_expr,
        "color": color,
        "svg_file": svg_file,
        "svg_path": str(svg_path),
        "width_pt": round(w_pt, 2),
        "height_pt": round(h_pt, 2),
        "backend": backend,
    }
    index[h] = entry
    CACHE_INDEX.write_text(json.dumps(index, indent=2, ensure_ascii=False), encoding="utf-8")
    return entry


def sympy_to_typst(expr: sp.Expr) -> str:
    """Convertit proprement un objet SymPy courant en syntaxe mathématique Typst."""
    s = str(expr)
    s = s.replace("**", "^").replace("*", " ").replace("I", "i").replace("pi", "pi")
    s = s.replace("exp(i pi)", "e^(i pi)").replace("E^(i pi)", "e^(i pi)")
    return s


def op_combine(expr_a: str, expr_b: str) -> dict[str, Any]:
    a = sp.sympify(expr_a, locals={"i": sp.I, "e": sp.E, "pi": sp.pi})
    b = sp.sympify(expr_b, locals={"i": sp.I, "e": sp.E, "pi": sp.pi})
    res = sp.simplify(a + b)
    return {"op": "combine", "input": [expr_a, expr_b], "result": str(res), "typst": sympy_to_typst(res)}


def op_annihilate(expr_a: str, expr_b: str) -> dict[str, Any]:
    a = sp.sympify(expr_a, locals={"i": sp.I, "e": sp.E, "pi": sp.pi})
    b = sp.sympify(expr_b, locals={"i": sp.I, "e": sp.E, "pi": sp.pi})
    res = sp.simplify(a + b)
    is_zero = bool(res == 0)
    return {
        "op": "annihilate",
        "input": [expr_a, expr_b],
        "is_zero": is_zero,
        "result": str(res),
        "typst": "0" if is_zero else sympy_to_typst(res),
        "burst_color": "#F2D29B" if is_zero else "#FFFFFF",
    }


def op_multiply_i(expr_str: str) -> dict[str, Any]:
    a = sp.sympify(expr_str, locals={"i": sp.I, "e": sp.E, "pi": sp.pi})
    res = sp.simplify(a * sp.I)
    return {
        "op": "multiply_i",
        "input": expr_str,
        "result": str(res),
        "typst": sympy_to_typst(res),
        "rotation_deg": 90.0,
    }


def op_break_equation(lhs: str, rhs: str, spacing_px: float = 54.0) -> dict[str, Any]:
    tokens_raw = lhs.split() + ["="] + rhs.split()
    n = len(tokens_raw)
    total_w = (n - 1) * spacing_px
    tokens = []
    for i, tok in enumerate(tokens_raw):
        lx = -0.5 * total_w + i * spacing_px
        tokens.append({
            "index": i,
            "text": tok,
            "local_x": round(lx, 1),
            "grip_L": [round(lx - 18.0, 1), 0.0],
            "grip_R": [round(lx + 18.0, 1), 0.0],
        })
    return {"op": "break_equation", "lhs": lhs, "rhs": rhs, "tokens": tokens}


def op_taylor_expand(expr_str: str, var_str: str = "x", order: int = 5) -> dict[str, Any]:
    v = sp.Symbol(var_str)
    expr = sp.sympify(expr_str, locals={"i": sp.I, "e": sp.E, "pi": sp.pi, var_str: v})
    ser = sp.series(expr, v, 0, order + 1).removeO()
    terms = [sympy_to_typst(t) for t in sp.Add.make_args(ser)]
    return {"op": "taylor_expand", "input": expr_str, "var": var_str, "order": order, "terms": terms}


def warm_shot_formulas(shot_path: Path) -> list[dict[str, Any]]:
    shot = json.loads(shot_path.read_text(encoding="utf-8"))
    built = []
    for ent in shot.get("entities", []):
        if ent.get("kind") in ("equation", "symbol") and "typst" in ent:
            fs = float(ent.get("font_size", 42.0))
            built.append(compile_typst_svg(ent["typst"], fs, "white"))
            built.append(compile_typst_svg(ent["typst"], fs, "black"))
    return built


def self_test() -> int:
    c1 = op_combine("2*x", "3*x")
    assert c1["result"] == "5*x", c1

    a1 = op_annihilate("exp(I*pi)", "1")
    assert a1["is_zero"] and a1["result"] == "0", a1

    m1 = op_multiply_i("1")
    m2 = op_multiply_i(m1["result"])
    m3 = op_multiply_i(m2["result"])
    m4 = op_multiply_i(m3["result"])
    assert (m1["result"], m2["result"], m3["result"], m4["result"]) == ("I", "-1", "-I", "1"), (m1, m2, m3, m4)

    b1 = op_break_equation("1 + 1", "2")
    assert len(b1["tokens"]) == 5 and b1["tokens"][3]["text"] == "=", b1

    t1 = op_taylor_expand("exp(x)", "x", 4)
    assert len(t1["terms"]) == 5, t1

    # Cache compile & warm latency check
    _ = compile_typst_svg("e^(i pi) + 1 = 0", 42.0, "white")
    t0 = time.perf_counter()
    e_hit = compile_typst_svg("e^(i pi) + 1 = 0", 42.0, "white")
    dt_ms = (time.perf_counter() - t0) * 1000.0
    assert dt_ms < 5.0, f"Cache hit too slow: {dt_ms:.2f} ms"
    print(json.dumps({
        "ok": True,
        "backend": e_hit["backend"],
        "cache_hit_ms": round(dt_ms, 3),
        "ops": {"combine": c1, "annihilate": a1, "multiply_i_cycle": [m1["result"], m2["result"], m3["result"], m4["result"]], "break_tokens": len(b1["tokens"]), "taylor_terms": t1["terms"]},
    }, indent=2, ensure_ascii=False))
    return 0


def main() -> int:
    if len(sys.argv) >= 2 and sys.argv[1] == "--self-test":
        return self_test()
    if len(sys.argv) >= 2 and sys.argv[1] == "--warm-shot":
        res = warm_shot_formulas(Path(sys.argv[2]))
        print(f"Warmed {len(res)} SVG cache entries.")
        return 0
    print("Usage: math_svg_cache.py --self-test | --warm-shot <sXX.json>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
