"""
Projet X (Godot 4 · Voie A · V1.3b) — Blender 5.3.0 Headless HD Prop Pipeline.
Generates 4 new sculptural props (strictly naked glyphs, zero boxes/frames around symbols):
  - res://assets/sprites/props/prop_theorem_stele.png
  - res://assets/sprites/props/prop_shortcut_pivot.png
  - res://assets/sprites/props/prop_flux_inverter.png
  - res://assets/sprites/props/prop_return_beacon.png
"""

import math
import os
import sys
import bpy
import bmesh

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import generate_assets_blender as gab

OUT_PROPS = os.path.join(gab.BASE_DIR, "assets/sprites/props")
os.makedirs(OUT_PROPS, exist_ok=True)


def add_ring_arc(scene, name, r_in, r_out, a_start_deg, a_end_deg, mat, z=0.05, segs=36, cx=0.0, cy=0.0):
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    v_in = []
    v_out = []
    for i in range(segs + 1):
        t = i / float(segs)
        ang = math.radians(a_start_deg + (a_end_deg - a_start_deg) * t)
        v_in.append(bm.verts.new((cx + math.cos(ang) * r_in, cy + math.sin(ang) * r_in, z)))
        v_out.append(bm.verts.new((cx + math.cos(ang) * r_out, cy + math.sin(ang) * r_out, z)))
    for i in range(segs):
        bm.faces.new((v_in[i], v_out[i], v_out[i + 1], v_in[i + 1]))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_diamond(scene, name, cx, cy, rx, ry, mat, z=0.11):
    pts = [(cx, cy + ry), (cx + rx, cy), (cx, cy - ry), (cx - rx, cy)]
    gab.add_beveled_blade_poly(scene, name, pts, 0.04, mat, z, mat, 0.0)


def build_theorem_stele():
    path = os.path.join(OUT_PROPS, "prop_theorem_stele.png")
    scene, _ = gab.reset_scene(384, 512, ortho_scale=2.7, samples=40)
    mat_obs = gab.make_ink_rim_mat("SteleObs", gab.OBSIDIAN_CORE, (0.13, 0.17, 0.26), gab.CHAMPAGNE_RGB, 0.45)
    mat_gold = gab.make_emissive_mat("SteleGold", gab.CHAMPAGNE_RGB, 1.08)
    mat_chalk = gab.make_emissive_mat("SteleChalk", gab.CHALK_RGB, 1.06)

    # Sculpted cathedral split-obelisk base (forks open at top so naked ≡ floats in empty space!)
    pedestal = [(-0.56, -1.18), (0.56, -1.18), (0.42, -0.86), (-0.42, -0.86)]
    gab.add_beveled_blade_poly(scene, "SteleBase", pedestal, 0.14, mat_obs, 0.0, mat_gold, 0.016)
    left_prong = [(-0.34, -0.88), (-0.12, -0.88), (-0.14, 0.04), (-0.36, 0.54), (-0.28, 0.86), (-0.44, 0.46), (-0.38, -0.22)]
    right_prong = [(-x, y) for (x, y) in left_prong]
    right_prong.reverse()
    gab.add_beveled_blade_poly(scene, "ProngL", left_prong, 0.11, mat_obs, 0.0, mat_chalk, 0.014)
    gab.add_beveled_blade_poly(scene, "ProngR", right_prong, 0.11, mat_obs, 0.0, mat_chalk, 0.014)

    # Open celestial crown arcs (no box!)
    add_ring_arc(scene, "CrownArcL", 0.56, 0.60, 128, 224, mat_gold, z=0.05, cy=0.34)
    add_ring_arc(scene, "CrownArcR", 0.56, 0.60, -44, 52, mat_gold, z=0.05, cy=0.34)
    # 3 floating champagne equilibrium diamonds announcing the 3rd Impulse charge!
    add_diamond(scene, "GemCenter", 0.0, 0.94, 0.11, 0.16, mat_gold, z=0.11)
    add_diamond(scene, "GemLeft", -0.30, 0.80, 0.08, 0.12, mat_gold, z=0.11)
    add_diamond(scene, "GemRight", 0.30, 0.80, 0.08, 0.12, mat_gold, z=0.11)

    # Naked STIX ≡ glyph suspended cleanly between the obsidian forks
    mat_g = gab.make_glyph_face_mat("SteleGlyphMat", gab.CHAMPAGNE_RGB, (0.36, 0.30, 0.18))
    gab.add_stix_glyph_mesh(scene, "GlyphEquiv", "≡", gab.FONT_MATH, 0.58, (0.0, 0.34, 0.14), mat_g, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path)


def build_shortcut_pivot():
    path = os.path.join(OUT_PROPS, "prop_shortcut_pivot.png")
    scene, _ = gab.reset_scene(320, 320, ortho_scale=2.2, samples=40)
    mat_obs = gab.make_ink_rim_mat("PivotObs", gab.OBSIDIAN_CORE, (0.14, 0.18, 0.27), gab.CHAMPAGNE_RGB, 0.46)
    mat_gold = gab.make_emissive_mat("PivotGold", gab.CHAMPAGNE_RGB, 1.07)
    mat_chalk = gab.make_emissive_mat("PivotChalk", gab.CHALK_RGB, 1.04)

    # Sculpted balance pedestal + twin rotating counterweight blades framing a naked = glyph
    stem = [(-0.22, -0.94), (0.22, -0.94), (0.11, -0.44), (-0.11, -0.44)]
    gab.add_beveled_blade_poly(scene, "PivotStem", stem, 0.12, mat_obs, 0.0, mat_gold, 0.015)
    wing_l = [(-0.86, 0.12), (-0.42, 0.24), (-0.34, 0.0), (-0.48, -0.18), (-0.82, -0.04)]
    wing_r = [(-x, -y) for (x, y) in wing_l]
    wing_r.reverse()
    gab.add_beveled_blade_poly(scene, "WingL", wing_l, 0.09, mat_obs, 0.02, mat_chalk, 0.014)
    gab.add_beveled_blade_poly(scene, "WingR", wing_r, 0.09, mat_obs, 0.02, mat_chalk, 0.014)

    add_ring_arc(scene, "PivotArcTop", 0.50, 0.54, 34, 146, mat_gold, z=0.06, cy=0.14)
    add_ring_arc(scene, "PivotArcBot", 0.50, 0.54, 214, 326, mat_gold, z=0.06, cy=0.14)

    mat_eq = gab.make_glyph_face_mat("PivotEq", gab.CHAMPAGNE_RGB, (0.36, 0.30, 0.18))
    gab.add_stix_glyph_mesh(scene, "GlyphEq", "=", gab.FONT_MATH, 0.52, (0.0, 0.14, 0.14), mat_eq, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path)


def build_flux_inverter():
    path = os.path.join(OUT_PROPS, "prop_flux_inverter.png")
    scene, _ = gab.reset_scene(320, 320, ortho_scale=2.2, samples=40)
    mat_obs = gab.make_ink_rim_mat("FluxObs", gab.OBSIDIAN_CORE, (0.14, 0.18, 0.27), gab.CHALK_RGB, 0.48)
    mat_gold = gab.make_emissive_mat("FluxGold", gab.CHAMPAGNE_RGB, 1.07)
    mat_chalk = gab.make_emissive_mat("FluxChalk", gab.CHALK_RGB, 1.05)

    # Tall sleek cathedral tuning-fork pylon emitting horizontal flux
    top_vane = [(0.0, 0.94), (0.18, 0.44), (0.08, 0.26), (-0.08, 0.26), (-0.18, 0.44)]
    bot_vane = [(x, -y) for (x, y) in top_vane]
    bot_vane.reverse()
    gab.add_beveled_blade_poly(scene, "VaneTop", top_vane, 0.10, mat_obs, 0.0, mat_gold, 0.015)
    gab.add_beveled_blade_poly(scene, "VaneBot", bot_vane, 0.10, mat_obs, 0.0, mat_gold, 0.015)

    # Open side resonance arcs pointing left/right
    add_ring_arc(scene, "FluxArcR1", 0.46, 0.50, -48, 48, mat_gold, z=0.06)
    add_ring_arc(scene, "FluxArcR2", 0.68, 0.71, -36, 36, mat_chalk, z=0.06)
    add_ring_arc(scene, "FluxArcL1", 0.46, 0.50, 132, 228, mat_gold, z=0.06)

    mat_m = gab.make_glyph_face_mat("FluxMinus", gab.CHAMPAGNE_RGB, (0.36, 0.30, 0.18))
    gab.add_stix_glyph_mesh(scene, "GlyphMinus", "−", gab.FONT_MATH, 0.56, (0.0, 0.0, 0.14), mat_m, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path)


def build_return_beacon():
    path = os.path.join(OUT_PROPS, "prop_return_beacon.png")
    scene, _ = gab.reset_scene(320, 384, ortho_scale=2.4, samples=40)
    mat_obs = gab.make_ink_rim_mat("BeaconObs", gab.OBSIDIAN_CORE, (0.13, 0.18, 0.28), gab.CHALK_RGB, 0.46)
    mat_chalk = gab.make_emissive_mat("BeaconChalk", gab.CHALK_RGB, 1.07)
    mat_gold = gab.make_emissive_mat("BeaconGold", gab.CHAMPAGNE_RGB, 1.06)

    base = [(-0.46, -0.96), (0.46, -0.96), (0.32, -0.72), (-0.32, -0.72)]
    gab.add_beveled_blade_poly(scene, "BeaconBase", base, 0.12, mat_obs, 0.0, mat_gold, 0.015)
    add_ring_arc(scene, "OuterL", 0.62, 0.68, 108, 252, mat_chalk, z=0.05, cy=0.10)
    add_ring_arc(scene, "OuterR", 0.62, 0.68, -72, 72, mat_chalk, z=0.05, cy=0.10)
    add_ring_arc(scene, "InnerTop", 0.44, 0.47, 24, 156, mat_gold, z=0.06, cy=0.10)
    add_ring_arc(scene, "InnerBot", 0.44, 0.47, 204, 336, mat_gold, z=0.06, cy=0.10)
    add_diamond(scene, "ApexGem", 0.0, 0.90, 0.09, 0.14, mat_chalk, z=0.10)

    mat_0 = gab.make_glyph_face_mat("BeaconZero", gab.CHALK_RGB, (0.30, 0.36, 0.46))
    gab.add_stix_glyph_mesh(scene, "GlyphZero", "0", gab.FONT_MATH, 0.56, (0.0, 0.10, 0.14), mat_0, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path)


if __name__ == "__main__":
    print("=== V1.3b BLENDER 5.3.0 HD PROPS ===")
    build_theorem_stele()
    build_shortcut_pivot()
    build_flux_inverter()
    build_return_beacon()
    print("=== V1.3b BLENDER PROPS COMPLETE ===")
