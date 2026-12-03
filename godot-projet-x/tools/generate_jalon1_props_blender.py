"""
Projet X (Godot 4 · Voie A · V1 Jalon 1) — Blender 5.3.0 Headless Interactive Mechanism Props.
Generates 100% Voie A HD sculpted props (ZERO _draw() in Godot!):
  - prop_balance_fulcrum.png          (384x384): Monumental '=' sculpture seated cleanly on carved obsidian pedestal
  - prop_balance_platform.png         (512x128): Beveled movable obsidian/chalk balance platform + champagne underside
  - prop_sanctuary_zero.png           (384x384): Minimalist '0' Equilibrium Sanctuary plinth + delicate astrolabe halo
  - prop_superposition_dormant.png    (512x128): Spectral dashed silver-gray platform (non-solid until ALGEBRA awakened)
  - prop_superposition_active.png     (512x128): Solidified luminous chalk & champagne monolithic bridge platform
  - prop_belvedere_shard.png          (256x256): Radiant crystalline obsidian/champagne Resonance Shard on plinth
  - prop_emitter_minus.png            (256x256): Calm geometric '−' Emitter Monolith (anti-softlock in Alg03)
  - prop_arena_barrier.png            (128x512): Sculpted champagne & chalk vertical Boss Arena East lock barrier
  - prop_seal_west.png / east / south / north (256x256): Domain Seal medallions for L'Origine's central Core
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector

BASE_DIR = "/home/aurel/GAME/godot-projet-x"
FONT_MATH = os.path.join(BASE_DIR, "assets/fonts/STIXTwoMath-Regular.ttf")
FONT_REG = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-Regular.ttf")
OUT_PROPS = os.path.join(BASE_DIR, "assets/sprites/props")
os.makedirs(OUT_PROPS, exist_ok=True)

CHALK_RGB = (0.945, 0.957, 0.980)
SILVER_RGB = (0.72, 0.78, 0.88)
CHAMPAGNE_RGB = (0.86, 0.74, 0.49)
CHAMPAGNE_DEEP = (0.48, 0.40, 0.26)
OBSIDIAN_CORE = (0.025, 0.032, 0.056)


def reset_scene(res_x=384, res_y=384, ortho_scale=2.4, samples=32):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 2
    scene.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    scene.cycles.filter_width = 1.6
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.01, 0.014, 0.024, 1.0)
        bg.inputs[1].default_value = 0.25

    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 6.0)
    scene.camera = cam_obj
    return scene


def make_em(name, rgb, strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def make_obs_rim(name, rim_rgb=CHALK_RGB):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.42
    rmp = nt.nodes.new("ShaderNodeValToRGB")
    rmp.color_ramp.elements[0].position = 0.42
    rmp.color_ramp.elements[0].color = (OBSIDIAN_CORE[0], OBSIDIAN_CORE[1], OBSIDIAN_CORE[2], 1.0)
    e1 = rmp.color_ramp.elements.new(0.66)
    e1.color = (0.14, 0.18, 0.28, 1.0)
    rmp.color_ramp.elements[2].position = 0.80
    rmp.color_ramp.elements[2].color = (rim_rgb[0], rim_rgb[1], rim_rgb[2], 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], rmp.inputs["Fac"])
    nt.links.new(rmp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def add_line(scene, name, pts, w, mat, z=0.05, cyclic=False):
    cd = bpy.data.curves.new(name + "_c", type="CURVE")
    cd.dimensions = "3D"
    cd.bevel_depth = w
    cd.bevel_resolution = 5
    sp = cd.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, (x, y) in enumerate(pts):
        sp.points[i].co = (x, y, z, 1.0)
    sp.use_cyclic_u = cyclic
    ob = bpy.data.objects.new(name, cd)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return ob


def add_poly(scene, name, pts_2d, depth, mat, z=0.0, edge_mat=None, edge_w=0.015):
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    vf = [bm.verts.new((x, y, z + depth * 0.5)) for x, y in pts_2d]
    vb = [bm.verts.new((x, y, z - depth * 0.5)) for x, y in pts_2d]
    bm.faces.new(vf)
    bm.faces.new(list(reversed(vb)))
    n = len(pts_2d)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((vf[i], vb[i], vb[ni], vf[ni]))
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    if edge_mat:
        add_line(scene, name + "_e", pts_2d, edge_w, edge_mat, z=z + depth * 0.5 + 0.01, cyclic=True)
    return ob


def add_glyph(scene, name, ch, font_path, size, loc, mat):
    fc = bpy.data.curves.new(type="FONT", name=name + "_f")
    fc.body = ch
    fc.font = bpy.data.fonts.load(font_path)
    fc.size = 1.5
    fc.extrude = 0.05
    fc.bevel_depth = 0.010
    fc.align_x = "CENTER"
    fc.align_y = "CENTER"
    ob = bpy.data.objects.new(name, fc)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.active_object
    deps = bpy.context.evaluated_depsgraph_get()
    coords = [ob.evaluated_get(deps).matrix_world @ Vector(b) for b in ob.evaluated_get(deps).bound_box]
    cx = (min(c.x for c in coords) + max(c.x for c in coords)) * 0.5
    cy = (min(c.y for c in coords) + max(c.y for c in coords)) * 0.5
    w = max(0.001, max(c.x for c in coords) - min(c.x for c in coords))
    h = max(0.001, max(c.y for c in coords) - min(c.y for c in coords))
    sf = size / max(w, h)
    ob.scale = (sf, sf, 1.0)
    ob.location = (loc[0] - cx * sf, loc[1] - cy * sf, loc[2])
    return ob


def save(scene, fn):
    p = os.path.join(OUT_PROPS, fn)
    scene.render.filepath = p
    bpy.ops.render.render(write_still=True)
    print(f"[PROPS] Rendered -> assets/sprites/props/{fn}")


def build_all_props():
    # 1. Monumental '=' Balance Fulcrum on carved obsidian pedestal (384x384)
    sc = reset_scene(384, 384, 2.6, 32)
    m_obs = make_obs_rim("FulcObs", CHAMPAGNE_RGB)
    m_ch = make_em("FulcChalk", CHALK_RGB, 1.04)
    m_g = make_em("FulcGold", CHAMPAGNE_RGB, 0.98)
    # Carved stepped pedestal base at bottom (y in -1.12..-0.35)
    add_poly(sc, "PedBase", [(-0.52, -1.12), (0.52, -1.12), (0.36, -0.78), (-0.36, -0.78)], 0.14, m_obs, 0.0, m_ch, 0.015)
    add_poly(sc, "PedStem", [(-0.14, -0.78), (0.14, -0.78), (0.08, -0.14), (-0.08, -0.14)], 0.12, m_obs, -0.02, m_g, 0.012)
    # Celestial fulcrum ring at top (center y=+0.28)
    r_pts = [(math.cos(math.radians(a)) * 0.62, 0.28 + math.sin(math.radians(a)) * 0.62) for a in range(0, 360, 6)]
    add_line(sc, "FulcRing", r_pts, 0.014, m_g, z=0.02, cyclic=True)
    # Crisp sculpted '=' bars inside the open fulcrum ring
    add_poly(sc, "EqT", [(-0.46, 0.42), (0.46, 0.42), (0.40, 0.32), (-0.40, 0.32)], 0.08, m_ch, 0.08)
    add_poly(sc, "EqB", [(-0.46, 0.24), (0.46, 0.24), (0.40, 0.14), (-0.40, 0.14)], 0.08, m_ch, 0.08)
    save(sc, "prop_balance_fulcrum.png")

    # 2. Movable Sculpted Balance Platform (512x128)
    sc = reset_scene(512, 128, 3.6, 32)
    m_obs = make_obs_rim("PlatObs", CHALK_RGB)
    m_ch = make_em("PlatChalk", CHALK_RGB, 1.05)
    m_g = make_em("PlatGold", CHAMPAGNE_RGB, 0.96)
    add_poly(sc, "BPlat", [(-1.68, 0.20), (1.68, 0.20), (1.46, -0.22), (-1.46, -0.22)], 0.12, m_obs, 0.0, m_ch, 0.016)
    add_line(sc, "BPlatTop", [(-1.66, 0.20), (1.66, 0.20)], 0.032, m_ch, z=0.10)
    add_line(sc, "BPlatGold", [(-1.20, -0.10), (1.20, -0.10)], 0.016, m_g, z=0.09)
    add_poly(sc, "BPlatKey", [(0.0, 0.12), (0.14, 0.0), (0.0, -0.12), (-0.14, 0.0)], 0.06, m_g, 0.10)
    save(sc, "prop_balance_platform.png")

    # 3. Minimalist '0' Equilibrium Sanctuary (384x384, Alg04 Checkpoint & Heal)
    sc = reset_scene(384, 384, 2.6, 36)
    m_obs = make_obs_rim("SancObs", CHAMPAGNE_RGB)
    m_ch = make_em("SancChalk", CHALK_RGB, 1.06)
    m_g = make_em("SancGold", CHAMPAGNE_RGB, 0.98)
    add_poly(sc, "SancPlinth", [(-0.76, -1.10), (0.76, -1.10), (0.58, -0.82), (-0.58, -0.82)], 0.14, m_obs, 0.0, m_ch, 0.016)
    add_line(sc, "SancGoldLip", [(-0.56, -0.82), (0.56, -0.82)], 0.018, m_g, z=0.10)
    r1 = [(math.cos(math.radians(a)) * 0.72, 0.08 + math.sin(math.radians(a)) * 0.72) for a in range(0, 360, 6)]
    r2 = [(math.cos(math.radians(a)) * 0.54, 0.08 + math.sin(math.radians(a)) * 0.54) for a in range(0, 360, 8)]
    add_line(sc, "SancRingOut", r1, 0.012, m_g, z=0.02, cyclic=True)
    add_line(sc, "SancRingIn", r2, 0.008, m_ch, z=0.02, cyclic=True)
    add_glyph(sc, "SancZero", "0", FONT_REG, 0.88, (0.0, 0.08, 0.08), m_ch)
    save(sc, "prop_sanctuary_zero.png")

    # 4. Superposition Node DORMANT (512x128 — spectral dashed silver outline, non-solid!)
    sc = reset_scene(512, 128, 3.6, 28)
    m_silv = make_em("SupDorm", (0.58, 0.64, 0.76), 0.75)
    # Dashed horizontal top & bottom segments (clearly reads as dormant dotted ghost platform!)
    for i in range(9):
        x0 = -1.62 + i * 0.38
        x1 = x0 + 0.22
        add_line(sc, f"DashT_{i}", [(x0, 0.18), (x1, 0.18)], 0.018, m_silv, z=0.05)
        add_line(sc, f"DashB_{i}", [(x0, -0.18), (x1, -0.18)], 0.012, m_silv, z=0.05)
    add_line(sc, "DashL", [(-1.62, 0.18), (-1.62, -0.18)], 0.014, m_silv, z=0.05)
    add_line(sc, "DashR", [(1.62, 0.18), (1.62, -0.18)], 0.014, m_silv, z=0.05)
    save(sc, "prop_superposition_dormant.png")

    # 5. Superposition Node ACTIVE (512x128 — solidified radiant chalk + champagne monolith bridge!)
    sc = reset_scene(512, 128, 3.6, 32)
    m_obs = make_obs_rim("SupActObs", CHAMPAGNE_RGB)
    m_ch = make_em("SupActChalk", CHALK_RGB, 1.08)
    m_g = make_em("SupActGold", CHAMPAGNE_RGB, 1.00)
    add_poly(sc, "SupBody", [(-1.68, 0.20), (1.68, 0.20), (1.50, -0.22), (-1.50, -0.22)], 0.12, m_obs, 0.0, m_g, 0.018)
    add_line(sc, "SupTop", [(-1.68, 0.20), (1.68, 0.20)], 0.036, m_ch, z=0.10)
    add_line(sc, "SupMid", [(-1.32, 0.0), (1.32, 0.0)], 0.018, m_g, z=0.09)
    save(sc, "prop_superposition_active.png")

    # 6. Belvédère Secret Resonance Shard (256x256)
    sc = reset_scene(256, 256, 2.2, 36)
    m_obs = make_obs_rim("ShardObs", CHAMPAGNE_RGB)
    m_ch = make_em("ShardChalk", CHALK_RGB, 1.12)
    m_g = make_em("ShardGold", CHAMPAGNE_RGB, 1.02)
    add_poly(sc, "ShardPlinth", [(-0.56, -0.96), (0.56, -0.96), (0.38, -0.68), (-0.38, -0.68)], 0.12, m_obs, 0.0, m_ch, 0.016)
    add_poly(sc, "ShardGem", [(0.0, 0.84), (0.36, 0.12), (0.0, -0.44), (-0.36, 0.12)], 0.12, m_obs, 0.04, m_ch, 0.022)
    add_poly(sc, "ShardIn", [(0.0, 0.56), (0.20, 0.12), (0.0, -0.22), (-0.20, 0.12)], 0.06, m_g, 0.10)
    ring_s = [(math.cos(math.radians(a)) * 0.68, 0.14 + math.sin(math.radians(a)) * 0.68) for a in range(0, 360, 8)]
    add_line(sc, "ShardHalo", ring_s, 0.010, m_g, z=-0.02, cyclic=True)
    save(sc, "prop_belvedere_shard.png")

    # 7. Calm Geometric '−' Emitter Monolith (256x256, Alg03 anti-softlock puzzle emitter)
    sc = reset_scene(256, 256, 2.2, 32)
    m_obs = make_obs_rim("EmitObs", CHAMPAGNE_RGB)
    m_g = make_em("EmitGold", CHAMPAGNE_RGB, 1.00)
    m_ch = make_em("EmitChalk", CHALK_RGB, 1.04)
    add_poly(sc, "EmitObelisk", [(-0.34, -0.96), (0.34, -0.96), (0.24, 0.56), (0.0, 0.90), (-0.24, 0.56)], 0.14, m_obs, 0.0, m_g, 0.016)
    r_em = [(math.cos(math.radians(a)) * 0.42, 0.24 + math.sin(math.radians(a)) * 0.42) for a in range(0, 360, 8)]
    add_line(sc, "EmitHalo", r_em, 0.012, m_g, z=0.06, cyclic=True)
    add_glyph(sc, "EmitMinus", "\u2212", FONT_MATH, 0.46, (0.0, 0.24, 0.10), m_ch)
    save(sc, "prop_emitter_minus.png")

    # 8. Boss Arena East Lock Barrier (128x512)
    sc = reset_scene(128, 512, 3.6, 28)
    m_ch = make_em("BarChalk", CHALK_RGB, 1.08)
    m_g = make_em("BarGold", CHAMPAGNE_RGB, 0.98)
    add_line(sc, "BarMid", [(0.0, -1.72), (0.0, 1.72)], 0.042, m_g, z=0.04)
    add_line(sc, "BarL", [(-0.14, -1.62), (-0.14, 1.62)], 0.016, m_ch, z=0.06)
    add_line(sc, "BarR", [(0.14, -1.62), (0.14, 1.62)], 0.016, m_ch, z=0.06)
    for yd in (-1.1, 0.0, 1.1):
        add_poly(sc, f"BarDia_{yd}", [(0.0, yd + 0.18), (0.16, yd), (0.0, yd - 0.18), (-0.16, yd)], 0.06, m_ch, 0.08)
    save(sc, "prop_arena_barrier.png")

    # 9. Four Domain Seal Medallions for L'Origine's Central Core (256x256)
    seals = [
        ("prop_seal_west.png", "=", CHAMPAGNE_RGB),
        ("prop_seal_east.png", "\u25B3", (0.43, 0.78, 0.90)),
        ("prop_seal_south.png", "\u03A3", (0.88, 0.52, 0.42)),
        ("prop_seal_north.png", "\u222B", (0.43, 0.84, 0.66)),
    ]
    for fn, sym, accent in seals:
        sc = reset_scene(256, 256, 2.2, 32)
        m_obs = make_obs_rim("SealObs_" + fn, accent)
        m_acc = make_em("SealAcc_" + fn, accent, 1.04)
        m_ch = make_em("SealCh_" + fn, CHALK_RGB, 1.04)
        dia = [(0.0, 0.88), (0.88, 0.0), (0.0, -0.88), (-0.88, 0.0)]
        add_poly(sc, "SealBody", dia, 0.10, m_obs, 0.0, m_acc, 0.022)
        ring = [(math.cos(math.radians(a)) * 0.58, math.sin(math.radians(a)) * 0.58) for a in range(0, 360, 8)]
        add_line(sc, "SealRing", ring, 0.010, m_acc, z=0.06, cyclic=True)
        add_glyph(sc, "SealSym", sym, FONT_MATH, 0.68, (0.0, 0.0, 0.10), m_ch)
        save(sc, fn)


if __name__ == "__main__":
    print("=== GENERATING JALON 1 INTERACTIVE PROPS (BLENDER 5.3.0) ===")
    build_all_props()
    print("=== ALL JALON 1 PROPS COMPLETE ===")
