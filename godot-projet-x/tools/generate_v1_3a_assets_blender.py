"""
Projet X (Godot 4 · Voie A · V1.3a) — Blender 5.3.0 Headless HD Asset Pipeline.
Generates ONLY the 6 new V1.3a sprites while keeping Hero 2B 100% Piste B 2D untouched:
  - res://assets/sprites/mobs/mob_plus_armor_plate.png
  - res://assets/sprites/mobs/mob_2x_body.png
  - res://assets/sprites/mobs/mob_1x_clone.png
  - res://assets/sprites/boss/miniboss_binomial_x.png
  - res://assets/sprites/boss/miniboss_binomial_b.png
  - res://assets/sprites/boss/boss_armor_shield.png
"""

import math
import os
import sys
import bpy
import bmesh
from mathutils import Vector

TOOLS_DIR = os.path.dirname(os.path.abspath(__file__))
if TOOLS_DIR not in sys.path:
    sys.path.insert(0, TOOLS_DIR)

import generate_assets_blender as gab

BASE_DIR = gab.BASE_DIR
OUT_MOBS = gab.OUT_MOBS
OUT_BOSS = gab.OUT_BOSS


def clean_alpha_file(_path: str) -> None:
    pass


def add_ring_arc(scene, name, r_in, r_out, a_start_deg, a_end_deg, mat, z=0.04, segs=36):
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    v_in = []
    v_out = []
    for i in range(segs + 1):
        t = i / float(segs)
        ang = math.radians(a_start_deg + (a_end_deg - a_start_deg) * t)
        v_in.append(bm.verts.new((math.cos(ang) * r_in, math.sin(ang) * r_in, z)))
        v_out.append(bm.verts.new((math.cos(ang) * r_out, math.sin(ang) * r_out, z)))
    for i in range(segs):
        bm.faces.new((v_in[i], v_out[i], v_out[i + 1], v_in[i + 1]))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_mob_plus_armor_plate():
    path = os.path.join(OUT_MOBS, "mob_plus_armor_plate.png")
    scene, _ = gab.reset_scene(256, 256, ortho_scale=1.9, samples=36)
    mat_obs = gab.make_ink_rim_mat("ArmorObs", gab.OBSIDIAN_CORE, (0.14, 0.19, 0.28), gab.CHALK_RGB, 0.42)
    mat_chalk = gab.make_emissive_mat("ArmorChalk", gab.CHALK_RGB, 1.06)
    mat_gold = gab.make_emissive_mat("ArmorGold", gab.CHAMPAGNE_RGB, 1.04)

    # Curved front-facing cathedral kite crest facing RIGHT (+X)
    shield_pts = [
        (-0.18, 0.72), (0.16, 0.56), (0.36, 0.18), (0.42, 0.0),
        (0.36, -0.18), (0.16, -0.56), (-0.18, -0.72), (-0.02, -0.32),
        (0.06, 0.0), (-0.02, 0.32)
    ]
    gab.add_beveled_blade_poly(scene, "ArmorPlate", shield_pts, 0.10, mat_obs, 0.0, mat_chalk, 0.022)
    # Champagne filigree chevron
    gab.add_poly_line(scene, "Chevron", [(-0.02, 0.44), (0.24, 0.0), (-0.02, -0.44)], 0.018, mat_gold, z=0.09)
    gab.render_to(scene, path)
    clean_alpha_file(path)


def build_mob_2x_body():
    path = os.path.join(OUT_MOBS, "mob_2x_body.png")
    scene, _ = gab.reset_scene(384, 384, ortho_scale=2.3, samples=40)
    mat_obs = gab.make_ink_rim_mat("Mult2xObs", gab.OBSIDIAN_CORE, (0.11, 0.15, 0.24), gab.CHALK_RGB, 0.42)
    mat_chalk = gab.make_emissive_mat("Mult2xChalk", gab.CHALK_RGB, 1.04)
    mat_gold = gab.make_emissive_mat("Mult2xGold", gab.CHAMPAGNE_RGB, 1.06)
    mat_void = gab.make_emissive_mat("Mult2xVoid", (0.014, 0.018, 0.032), 1.0)

    # Twin overlapping obsidian spire silhouette with subtle central champagne fracture seam (NO box behind glyphs!)
    left_wing = [
        (-0.04, 0.88), (-0.42, 0.52), (-0.64, 0.12), (-0.54, -0.38),
        (-0.26, -0.82), (-0.04, -0.68), (-0.04, 0.68)
    ]
    right_wing = [(-x, y) for (x, y) in left_wing]
    right_wing.reverse()
    gab.add_beveled_blade_poly(scene, "HalfL", left_wing, 0.11, mat_obs, 0.0, mat_chalk, 0.015)
    gab.add_beveled_blade_poly(scene, "HalfR", right_wing, 0.11, mat_obs, 0.0, mat_chalk, 0.015)

    # Subtle outer compass halo + subtle broken champagne split seam (gap around glyphs so glyphs read naked!)
    add_ring_arc(scene, "HaloTop", 0.72, 0.75, 32, 148, mat_gold, z=0.05)
    add_ring_arc(scene, "HaloBot", 0.72, 0.75, 212, 328, mat_gold, z=0.05)
    gab.add_poly_line(scene, "SplitTop", [(0.0, 0.88), (0.0, 0.30)], 0.016, mat_gold, z=0.09)
    gab.add_poly_line(scene, "SplitBot", [(0.0, -0.30), (0.0, -0.88)], 0.016, mat_gold, z=0.09)

    mat_2 = gab.make_glyph_face_mat("Glyph2Face", gab.CHAMPAGNE_RGB, (0.34, 0.29, 0.20))
    mat_x = gab.make_glyph_face_mat("GlyphXFace", gab.CHALK_RGB, (0.28, 0.34, 0.45))
    gab.add_stix_glyph_mesh(scene, "Glyph2", "2", gab.FONT_MATH, 0.46, (-0.19, 0.02, 0.14), mat_2, extrude=0.05, bevel=0.010)
    gab.add_stix_glyph_mesh(scene, "GlyphX", "x", gab.FONT_BOLD_ITALIC, 0.42, (0.19, -0.01, 0.14), mat_x, extrude=0.05, bevel=0.010)

    gab.render_to(scene, path)
    clean_alpha_file(path)


def build_mob_1x_clone():
    path = os.path.join(OUT_MOBS, "mob_1x_clone.png")
    scene, _ = gab.reset_scene(320, 320, ortho_scale=2.0, samples=36)
    mat_obs = gab.make_ink_rim_mat("CloneObs", gab.OBSIDIAN_CORE, (0.12, 0.16, 0.25), gab.CHALK_RGB, 0.44)
    mat_chalk = gab.make_emissive_mat("CloneChalk", gab.CHALK_RGB, 1.04)
    mat_gold = gab.make_emissive_mat("CloneGold", gab.CHAMPAGNE_RGB, 1.03)
    mat_void = gab.make_emissive_mat("CloneVoid", (0.014, 0.018, 0.032), 1.0)

    shard = [
        (0.0, 0.80), (0.28, 0.34), (0.42, -0.04), (0.24, -0.58),
        (0.0, -0.82), (-0.28, -0.44), (-0.36, 0.06), (-0.18, 0.54)
    ]
    gab.add_beveled_blade_poly(scene, "CloneShard", shard, 0.10, mat_obs, 0.0, mat_chalk, 0.016)
    gab.add_poly_line(scene, "CloneSpineTop", [(0.0, 0.68), (0.0, 0.26)], 0.012, mat_gold, z=0.08)
    gab.add_poly_line(scene, "CloneSpineBot", [(0.0, -0.26), (0.0, -0.68)], 0.012, mat_gold, z=0.08)
    mat_x = gab.make_glyph_face_mat("CloneX", gab.CHALK_RGB, (0.28, 0.34, 0.45))
    gab.add_stix_glyph_mesh(scene, "GlyphX1", "x", gab.FONT_BOLD_ITALIC, 0.42, (0.0, 0.0, 0.14), mat_x, extrude=0.05, bevel=0.010)

    gab.render_to(scene, path)
    clean_alpha_file(path)


def build_miniboss_binomial_pair():
    # V1.3b Polish #3 : Silhouettes très élancées / lames-rapières acérées, distinctes des gros bras du Boss final !
    # 1) +x Duelist (lame-fuseau verticale effilée encre & craie + aileron supérieur acéré)
    path_x = os.path.join(OUT_BOSS, "miniboss_binomial_x.png")
    scene, _ = gab.reset_scene(384, 384, ortho_scale=2.25, samples=40)
    mat_obs = gab.make_ink_rim_mat("BinXObs", gab.OBSIDIAN_CORE, (0.14, 0.19, 0.30), gab.CHALK_RGB, 0.48)
    mat_chalk = gab.make_emissive_mat("BinXChalk", gab.CHALK_RGB, 1.06)

    spire_x = [
        (0.04, 1.02), (0.20, 0.56), (0.36, 0.14), (0.26, -0.34),
        (0.02, -1.00), (-0.18, -0.52), (-0.34, -0.06), (-0.16, 0.48)
    ]
    gab.add_beveled_blade_poly(scene, "BinSpireX", spire_x, 0.10, mat_obs, 0.0, mat_chalk, 0.017)
    # Fine rapier crest plume extending upward-left
    plume_x = [(-0.14, 0.46), (-0.42, 0.86), (-0.22, 0.34)]
    gab.add_beveled_blade_poly(scene, "BinPlumeX", plume_x, 0.06, mat_obs, 0.02, mat_chalk, 0.014)
    add_ring_arc(scene, "OrbitX1", 0.54, 0.57, 130, 235, mat_chalk, z=0.06)
    gab.add_poly_line(scene, "SpineXTop", [(0.02, 0.90), (0.02, 0.28)], 0.012, mat_chalk, z=0.09)
    gab.add_poly_line(scene, "SpineXBot", [(0.02, -0.28), (0.02, -0.90)], 0.012, mat_chalk, z=0.09)

    mat_gx = gab.make_glyph_face_mat("BinGlyphX", gab.CHALK_RGB, (0.28, 0.34, 0.45))
    gab.add_stix_glyph_mesh(scene, "PlusX_Sign", "+", gab.FONT_MATH, 0.34, (-0.16, 0.0, 0.15), mat_gx, extrude=0.05, bevel=0.010)
    gab.add_stix_glyph_mesh(scene, "PlusX_Var", "x", gab.FONT_BOLD_ITALIC, 0.38, (0.14, 0.0, 0.15), mat_gx, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path_x)
    clean_alpha_file(path_x)

    # 2) −b Duelist (lame-croissant élancée asymétrique or champagne + queue de faux acérée)
    path_b = os.path.join(OUT_BOSS, "miniboss_binomial_b.png")
    scene, _ = gab.reset_scene(384, 384, ortho_scale=2.25, samples=40)
    mat_obs_b = gab.make_ink_rim_mat("BinBObs", gab.OBSIDIAN_CORE, (0.16, 0.14, 0.12), gab.CHAMPAGNE_RGB, 0.48)
    mat_gold = gab.make_emissive_mat("BinBGold", gab.CHAMPAGNE_RGB, 1.07)

    spire_b = [
        (-0.04, 1.00), (0.22, 0.54), (0.34, 0.06), (0.20, -0.44),
        (-0.04, -1.02), (-0.28, -0.46), (-0.36, -0.02), (-0.22, 0.46)
    ]
    gab.add_beveled_blade_poly(scene, "BinSpireB", spire_b, 0.10, mat_obs_b, 0.0, mat_gold, 0.017)
    # Swept downward-right crescent barb
    barb_b = [(0.18, -0.38), (0.46, -0.84), (0.26, -0.22)]
    gab.add_beveled_blade_poly(scene, "BinBarbB", barb_b, 0.06, mat_obs_b, 0.02, mat_gold, 0.014)
    add_ring_arc(scene, "OrbitB1", 0.54, 0.57, -55, 50, mat_gold, z=0.06)
    gab.add_poly_line(scene, "SpineBTop", [(-0.02, 0.90), (-0.02, 0.28)], 0.012, mat_gold, z=0.09)
    gab.add_poly_line(scene, "SpineBBot", [(-0.02, -0.28), (-0.02, -0.90)], 0.012, mat_gold, z=0.09)

    mat_gb = gab.make_glyph_face_mat("BinGlyphB", gab.CHAMPAGNE_RGB, (0.38, 0.30, 0.18))
    gab.add_stix_glyph_mesh(scene, "MinusB_Sign", "−", gab.FONT_MATH, 0.34, (-0.16, 0.0, 0.15), mat_gb, extrude=0.05, bevel=0.010)
    gab.add_stix_glyph_mesh(scene, "MinusB_Var", "b", gab.FONT_BOLD_ITALIC, 0.38, (0.14, 0.0, 0.15), mat_gb, extrude=0.05, bevel=0.010)
    gab.render_to(scene, path_b)
    clean_alpha_file(path_b)


def build_boss_armor_shield():
    path = os.path.join(OUT_BOSS, "boss_armor_shield.png")
    scene, _ = gab.reset_scene(256, 256, ortho_scale=2.1, samples=36)
    mat_obs = gab.make_ink_rim_mat("ShieldObs", gab.OBSIDIAN_CORE, (0.14, 0.16, 0.24), gab.CHAMPAGNE_RGB, 0.45)
    mat_gold = gab.make_emissive_mat("ShieldGold", gab.CHAMPAGNE_RGB, 1.05)
    mat_chalk = gab.make_emissive_mat("ShieldChalk", gab.CHALK_RGB, 1.04)

    # Hollow obsidian-backed octagonal ward ring + 4 beveled obsidian-gold clasps
    add_ring_arc(scene, "WardBack", 0.72, 0.88, 0, 360, mat_obs, z=0.03, segs=48)
    add_ring_arc(scene, "WardOut", 0.77, 0.84, 0, 360, mat_gold, z=0.05, segs=48)
    add_ring_arc(scene, "WardIn", 0.65, 0.68, 0, 360, mat_chalk, z=0.06, segs=48)
    for ang in (0.0, 90.0, 180.0, 270.0):
        rad = math.radians(ang)
        cx = math.cos(rad) * 0.78
        cy = math.sin(rad) * 0.78
        p1 = (cx - 0.08 * math.sin(rad) + 0.12 * math.cos(rad), cy + 0.08 * math.cos(rad) + 0.12 * math.sin(rad))
        p2 = (cx + 0.08 * math.sin(rad) + 0.12 * math.cos(rad), cy - 0.08 * math.cos(rad) + 0.12 * math.sin(rad))
        p3 = (cx + 0.08 * math.sin(rad) - 0.12 * math.cos(rad), cy - 0.08 * math.cos(rad) - 0.12 * math.sin(rad))
        p4 = (cx - 0.08 * math.sin(rad) - 0.12 * math.cos(rad), cy + 0.08 * math.cos(rad) - 0.12 * math.sin(rad))
        gab.add_beveled_blade_poly(scene, f"Clasp_{int(ang)}", [p1, p2, p3, p4], 0.05, mat_obs, 0.08, mat_gold, 0.016)

    gab.render_to(scene, path)
    clean_alpha_file(path)


if __name__ == "__main__":
    print("=== V1.3a BLENDER 5.3.0 HD ASSETS ===")
    build_mob_plus_armor_plate()
    build_mob_2x_body()
    build_mob_1x_clone()
    build_miniboss_binomial_pair()
    build_boss_armor_shield()
    print("=== V1.3a BLENDER ASSETS COMPLETE ===")
