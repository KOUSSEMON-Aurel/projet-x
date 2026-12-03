"""
Projet X (Godot 4 · Voie A · Sprint 1.5) — Blender 5.3.0 Headless HD Asset Pipeline.
Upgrades from Sprint 1 based on DIRECTIVES_GODOT4_SPRINT1_5_CORRECTIONS:
  P0: Articulated sculptural anatomy for Mobs & Sovereign Boss (ZERO boxes, ZERO bare WordArt!)
      - Mob '+' (Le Bélier-Somme): obsidian/chalk cross-sword core + 2 foldable blade wings
      - Mob '−' (Le Faucheur-Inverseur): sleek obsidian/champagne horizontal scythe + orbital compass ring
      - Boss '=' Mechanical Heart: tapered sculptural double blades + celestial astrolabe ring + pivot needle
      - Boss '+x' & '−a' Guardian Arms: asymmetric obsidian/chalk sculptural blade-armatures cradling crisp STIX glyphs
      - Boss '2' Satellite: sharp geometric spear-crown housing an elegant serif '2'
  P1: Strict Champagne Pale Gold (#E6C67A / #D4B475, ZERO neon yellow) + slender thin serif '0'
  P2: High-res anti-aliased Hero parts (512x512 torso/head, 384x384 limbs, smooth collar wisps — NO raised V horns!)
      + pure chalk-white calligraphic slash smears (ZERO yellow tint on virgin slashes)
  P3: 1024x1024 Monolithic Obsidian/Chalk Tileset (seamless dark obsidian interiors, zero boxy brick grid,
      4 varied rhythmic floor tiles, crisp continuous chalk top lip)
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector

BASE_DIR = "/home/aurel/GAME/godot-projet-x"
FONT_MATH = os.path.join(BASE_DIR, "assets/fonts/STIXTwoMath-Regular.ttf")
FONT_BOLD_ITALIC = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-BoldItalic.ttf")
FONT_ITALIC = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-Italic.ttf")
FONT_REGULAR = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-Regular.ttf")

OUT_HERO = os.path.join(BASE_DIR, "assets/sprites/hero")
OUT_EPURES = os.path.join(BASE_DIR, "assets/sprites/epures")
OUT_TILESET = os.path.join(BASE_DIR, "assets/sprites/tileset")
OUT_GLYPHS = os.path.join(BASE_DIR, "assets/sprites/glyphs")
OUT_MOBS = os.path.join(BASE_DIR, "assets/sprites/mobs")
OUT_BOSS = os.path.join(BASE_DIR, "assets/sprites/boss")

for d in (OUT_HERO, OUT_EPURES, OUT_TILESET, OUT_GLYPHS, OUT_MOBS, OUT_BOSS):
    os.makedirs(d, exist_ok=True)

# Strict Sprint 1.5 Champagne Palette (linear-safe sRGB values -> zero neon lemon yellow!)
CHALK_RGB = (0.945, 0.957, 0.980)       # #F2F5FA
SILVER_RGB = (0.58, 0.64, 0.76)         # cool slate silver
CHAMPAGNE_RGB = (0.86, 0.74, 0.49)      # #E6C67A / #D8B979 muted noble champagne gold
CHAMPAGNE_DEEP = (0.52, 0.44, 0.30)     # muted warm bronze-gold bevel
OBSIDIAN_CORE = (0.022, 0.028, 0.048)   # #07090F rich obsidian ink
OBSIDIAN_MID = (0.065, 0.082, 0.128)


def reset_scene(res_x=384, res_y=384, ortho_scale=2.0, samples=36):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 2
    scene.cycles.diffuse_bounces = 1
    scene.cycles.glossy_bounces = 1
    scene.cycles.transparent_max_bounces = 4
    scene.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    scene.cycles.filter_width = 1.65  # Silky anti-aliased edges (zero white stair-stepping!)
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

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
    cam_data.clip_start = 0.05
    cam_data.clip_end = 50.0
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 6.0)
    cam_obj.rotation_euler = (0.0, 0.0, 0.0)
    scene.camera = cam_obj
    return scene, cam_obj


def render_to(scene, filepath):
    scene.render.filepath = filepath
    bpy.ops.render.render(write_still=True)
    print(f"[BLENDER 1.5] Rendered -> {os.path.relpath(filepath, BASE_DIR)}")


def make_emissive_mat(name, rgb, strength=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_ink_rim_mat(name="InkRimMat", core_rgb=OBSIDIAN_CORE, mid_rgb=(0.14, 0.18, 0.28),
                     rim_rgb=CHALK_RGB, rim_power=0.45):
    """Smooth anti-aliased matte obsidian body with luminous chalk (or champagne) Fresnel rim."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = rim_power
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "EASE"
    ramp.color_ramp.elements[0].position = 0.42
    ramp.color_ramp.elements[0].color = (core_rgb[0], core_rgb[1], core_rgb[2], 1.0)
    el_mid = ramp.color_ramp.elements.new(0.62)
    el_mid.color = (mid_rgb[0], mid_rgb[1], mid_rgb[2], 1.0)
    ramp.color_ramp.elements[2].position = 0.76
    ramp.color_ramp.elements[2].color = (rim_rgb[0], rim_rgb[1], rim_rgb[2], 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_glyph_face_mat(name="GlyphFace", tint=CHALK_RGB, side_tint=(0.24, 0.29, 0.40)):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.32
    ramp.color_ramp.elements[0].color = (side_tint[0], side_tint[1], side_tint[2], 1.0)
    ramp.color_ramp.elements[1].position = 0.84
    ramp.color_ramp.elements[1].color = (tint[0], tint[1], tint[2], 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(geom.outputs["Normal"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_smear_mat(name="SmearMat", bright_rgb=CHALK_RGB, tail_rgb=(0.30, 0.36, 0.48)):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_sh = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.04
    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    col_ramp = nt.nodes.new("ShaderNodeValToRGB")
    col_ramp.color_ramp.elements[0].position = 0.0
    col_ramp.color_ramp.elements[0].color = (tail_rgb[0], tail_rgb[1], tail_rgb[2], 1.0)
    col_ramp.color_ramp.elements[1].position = 0.70
    col_ramp.color_ramp.elements[1].color = (bright_rgb[0], bright_rgb[1], bright_rgb[2], 1.0)
    alpha_ramp = nt.nodes.new("ShaderNodeValToRGB")
    alpha_ramp.color_ramp.interpolation = "EASE"
    alpha_ramp.color_ramp.elements[0].position = 0.0
    alpha_ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    el_mid = alpha_ramp.color_ramp.elements.new(0.28)
    el_mid.color = (0.72, 0.72, 0.72, 1.0)
    alpha_ramp.color_ramp.elements[2].position = 0.88
    alpha_ramp.color_ramp.elements[2].color = (1.0, 1.0, 1.0, 1.0)
    el_tip = alpha_ramp.color_ramp.elements.new(1.0)
    el_tip.color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(uv.outputs["UV"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["X"], col_ramp.inputs["Fac"])
    nt.links.new(sep.outputs["X"], alpha_ramp.inputs["Fac"])
    nt.links.new(col_ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(alpha_ramp.outputs["Color"], mix_sh.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix_sh.inputs[1])
    nt.links.new(em.outputs["Emission"], mix_sh.inputs[2])
    nt.links.new(mix_sh.outputs["Shader"], out.inputs["Surface"])
    return mat


def create_tapered_tube(scene, name, points_rad, mat, bevel_res=12, cap_ends=True):
    pts = list(points_rad)
    if cap_ends and len(pts) >= 2:
        x0, y0, z0, r0 = pts[0]
        x1, y1, z1, _ = pts[1]
        dx0, dy0, dz0 = x0 - x1, y0 - y1, z0 - z1
        l0 = max(1e-4, math.sqrt(dx0 * dx0 + dy0 * dy0 + dz0 * dz0))
        ux0, uy0, uz0 = dx0 / l0, dy0 / l0, dz0 / l0
        start_caps = [
            (x0 + ux0 * r0 * 0.90, y0 + uy0 * r0 * 0.90, z0 + uz0 * r0 * 0.90, 0.002),
            (x0 + ux0 * r0 * 0.56, y0 + uy0 * r0 * 0.56, z0 + uz0 * r0 * 0.56, r0 * 0.72),
        ]
        xe, ye, ze, re = pts[-1]
        xp, yp, zp, _ = pts[-2]
        dxe, dye, dze = xe - xp, ye - yp, ze - zp
        le = max(1e-4, math.sqrt(dxe * dxe + dye * dye + dze * dze))
        uxe, uye, uze = dxe / le, dye / le, dze / le
        end_caps = [
            (xe + uxe * re * 0.56, ye + uye * re * 0.56, ze + uze * re * 0.56, re * 0.72),
            (xe + uxe * re * 0.90, ye + uye * re * 0.90, ze + uze * re * 0.90, 0.002),
        ]
        pts = start_caps + pts + end_caps

    curve_data = bpy.data.curves.new(name + "_curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = 1.0
    curve_data.bevel_resolution = bevel_res
    curve_data.use_fill_caps = True
    curve_data.resolution_u = 24
    spline = curve_data.splines.new("NURBS")
    spline.points.add(len(pts) - 1)
    for i, (x, y, z, r) in enumerate(pts):
        spline.points[i].co = (x, y, z, 1.0)
        spline.points[i].radius = r
    spline.use_endpoint_u = True
    spline.order_u = min(4, len(pts))
    obj = bpy.data.objects.new(name, curve_data)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def add_poly_line(scene, name, pts, width, mat, z=0.0, cyclic=False):
    cd = bpy.data.curves.new(name + "_c", type="CURVE")
    cd.dimensions = "3D"
    cd.bevel_depth = width
    cd.bevel_resolution = 6
    sp = cd.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, (x, y) in enumerate(pts):
        sp.points[i].co = (x, y, z, 1.0)
    sp.use_cyclic_u = cyclic
    ob = bpy.data.objects.new(name, cd)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return ob


def add_beveled_blade_poly(scene, name, pts_2d, thickness, mat, z_center=0.0, edge_mat=None, edge_width=0.015):
    """Creates a razor-sharp sculpted obsidian/chalk architectural weapon polygon with crisp glowing bevel edge."""
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    vf = [bm.verts.new((x, y, z_center + thickness * 0.5)) for x, y in pts_2d]
    vb = [bm.verts.new((x, y, z_center - thickness * 0.5)) for x, y in pts_2d]
    bm.faces.new(vf)
    bm.faces.new(list(reversed(vb)))
    n = len(pts_2d)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((vf[i], vb[i], vb[ni], vf[ni]))
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if edge_mat is not None:
        add_poly_line(scene, name + "_edge", pts_2d, edge_width, edge_mat, z=z_center + thickness * 0.5 + 0.01, cyclic=True)
    return obj


def add_stix_glyph_mesh(scene, name, ch, font_path, target_size, loc, mat, extrude=0.07, bevel=0.012):
    font_curve = bpy.data.curves.new(type="FONT", name=name + "_fc")
    font_curve.body = ch
    font_curve.font = bpy.data.fonts.load(font_path)
    font_curve.size = 1.6
    font_curve.extrude = extrude
    font_curve.bevel_depth = bevel
    font_curve.bevel_resolution = 4
    font_curve.align_x = "CENTER"
    font_curve.align_y = "CENTER"
    obj = bpy.data.objects.new(name, font_curve)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    deps = bpy.context.evaluated_depsgraph_get()
    eval_obj = obj.evaluated_get(deps)
    coords = [eval_obj.matrix_world @ Vector(b) for b in eval_obj.bound_box]
    cx = (min(c.x for c in coords) + max(c.x for c in coords)) * 0.5
    cy = (min(c.y for c in coords) + max(c.y for c in coords)) * 0.5
    w = max(0.001, max(c.x for c in coords) - min(c.x for c in coords))
    h = max(0.001, max(c.y for c in coords) - min(c.y for c in coords))
    sf = target_size / max(w, h)
    obj.scale = (sf, sf, 1.0)
    obj.location = (loc[0] - cx * sf, loc[1] - cy * sf, loc[2])
    obj.rotation_euler = (math.radians(-4.0), math.radians(3.0), 0.0)
    return obj


# =============================================================================
# P0.1 — MOBS ARTICULÉS (Le Bélier-Somme '+' & Le Faucheur-Inverseur '−')
# =============================================================================
def build_articulated_mobs():
    # --- MOB '+' : LE BÉLIER-SOMME (Core vertical cross-sword + 2 foldable lateral wing-blades) ---
    # 1) Core Vertical Blade + Glowing Hollow Heart
    scene, _ = reset_scene(384, 384, ortho_scale=2.2, samples=36)
    mat_obs = make_ink_rim_mat("MobPlusObs", OBSIDIAN_CORE, (0.12, 0.16, 0.24), CHALK_RGB, 0.42)
    mat_chalk = make_emissive_mat("MobPlusChalk", CHALK_RGB, 1.04)
    mat_void = make_emissive_mat("MobPlusVoid", (0.015, 0.020, 0.036), 1.0)

    # Sharp vertical cathedral-sword pillar (pointed top & bottom tips — sleek predatory cross-blade!)
    vert_blade = [
        (0.0, 0.92), (0.16, 0.54), (0.14, 0.16), (0.20, 0.0),
        (0.14, -0.16), (0.15, -0.56), (0.0, -0.92),
        (-0.15, -0.56), (-0.14, -0.16), (-0.20, 0.0), (-0.14, 0.16), (-0.16, 0.54)
    ]
    add_beveled_blade_poly(scene, "VertBlade", vert_blade, 0.12, mat_obs, 0.0, mat_chalk, 0.016)
    # Fine luminous center spine + sharp inner diamond eye core
    add_poly_line(scene, "Spine", [(0.0, 0.78), (0.0, -0.78)], 0.012, mat_chalk, z=0.09)
    eye_out = [(0.0, 0.24), (0.15, 0.0), (0.0, -0.24), (-0.15, 0.0)]
    eye_in = [(0.0, 0.14), (0.08, 0.0), (0.0, -0.14), (-0.08, 0.0)]
    add_beveled_blade_poly(scene, "EyeOut", eye_out, 0.04, mat_chalk, 0.11)
    add_beveled_blade_poly(scene, "EyeIn", eye_in, 0.04, mat_void, 0.15)
    render_to(scene, os.path.join(OUT_MOBS, "mob_plus_core.png"))

    # 2) Lateral Articulated Blade-Wing (points Right from origin (0,0); flipped X for Left wing!)
    scene, _ = reset_scene(384, 384, ortho_scale=2.2, samples=36)
    mat_obs = make_ink_rim_mat("MobWingObs", OBSIDIAN_CORE, (0.12, 0.16, 0.24), CHALK_RGB, 0.42)
    mat_chalk = make_emissive_mat("MobWingChalk", CHALK_RGB, 1.04)
    wing_pts = [
        (-0.04, 0.14), (0.36, 0.16), (0.86, 0.02), (0.94, -0.02),
        (0.62, -0.15), (0.28, -0.12), (-0.04, -0.12)
    ]
    add_beveled_blade_poly(scene, "WingBlade", wing_pts, 0.10, mat_obs, 0.0, mat_chalk, 0.015)
    # Swept calligraphic claw barb underneath
    barb_pts = [(0.24, -0.10), (0.54, -0.24), (0.42, -0.08)]
    add_beveled_blade_poly(scene, "WingBarb", barb_pts, 0.06, mat_obs, -0.02, mat_chalk, 0.010)
    add_poly_line(scene, "WingEdge", [(0.04, 0.02), (0.86, 0.0)], 0.011, mat_chalk, z=0.08)
    render_to(scene, os.path.join(OUT_MOBS, "mob_plus_wing.png"))

    # --- MOB '−' : LE FAUCHEUR-INVERSEUR (Sleek Obsidian/Champagne Scythe + Orbital Ring) ---
    # 1) Sleek Raptor Horizontal Scythe Blade (NOT a chunky yellow rectangle!)
    scene, _ = reset_scene(384, 384, ortho_scale=2.2, samples=36)
    mat_obs = make_ink_rim_mat("MobMinusObs", OBSIDIAN_CORE, (0.13, 0.14, 0.18), CHAMPAGNE_RGB, 0.46)
    mat_gold = make_emissive_mat("MobMinusGold", CHAMPAGNE_RGB, 1.02)
    mat_chalk = make_emissive_mat("MobMinusChalk", CHALK_RGB, 1.02)
    scythe_pts = [
        (-0.94, 0.02), (-0.52, 0.16), (0.0, 0.12), (0.52, 0.16), (0.94, 0.02),
        (0.66, -0.10), (0.0, -0.14), (-0.66, -0.10)
    ]
    add_beveled_blade_poly(scene, "ScytheBody", scythe_pts, 0.10, mat_obs, 0.0, mat_gold, 0.015)
    # Razor-thin champagne honed cutting edge along the centerline
    add_poly_line(scene, "ScytheEdge", [(-0.88, 0.02), (0.0, 0.04), (0.88, 0.02)], 0.014, mat_gold, z=0.09)
    # Slender eye slit at center
    slit = [(-0.16, 0.0), (0.0, 0.06), (0.16, 0.0), (0.0, -0.06)]
    add_beveled_blade_poly(scene, "ScytheCore", slit, 0.04, mat_chalk, 0.11)
    render_to(scene, os.path.join(OUT_MOBS, "mob_minus_blade.png"))

    # 2) Delicate Orbital Compass Ring (rotates continuously around Le Faucheur)
    scene, _ = reset_scene(384, 384, ortho_scale=2.2, samples=36)
    mat_gold = make_emissive_mat("OrbGold", CHAMPAGNE_RGB, 0.96)
    mat_silver = make_emissive_mat("OrbSilver", SILVER_RGB, 0.85)
    arc_top = [(math.cos(math.radians(a)) * 0.72, math.sin(math.radians(a)) * 0.72) for a in range(18, 163, 4)]
    arc_bot = [(math.cos(math.radians(a)) * 0.72, math.sin(math.radians(a)) * 0.72) for a in range(198, 343, 4)]
    add_poly_line(scene, "OrbTop", arc_top, 0.012, mat_gold)
    add_poly_line(scene, "OrbBot", arc_bot, 0.012, mat_gold)
    inner_ring = [(math.cos(math.radians(a)) * 0.56, math.sin(math.radians(a)) * 0.56) for a in range(0, 360, 8)]
    add_poly_line(scene, "OrbIn", inner_ring, 0.006, mat_silver, cyclic=True)
    for deg in (90, 270):
        a = math.radians(deg)
        add_poly_line(scene, f"OrbTick_{deg}", [
            (math.cos(a) * 0.52, math.sin(a) * 0.52),
            (math.cos(a) * 0.84, math.sin(a) * 0.84),
        ], 0.011, mat_gold)
    render_to(scene, os.path.join(OUT_MOBS, "mob_minus_ring.png"))


# =============================================================================
# P0.2 — BOSS TITAN « L'ÉQUATION SOUVERAINE » (4 Sculptural Articulated Entities)
# =============================================================================
def build_sovereign_titan_boss():
    # --- 1. Sculpted Tapered '=' Ceremonial Blade-Bar (512x160 — razor lance ends, obsidian core + chalk/gold edges!) ---
    scene, _ = reset_scene(512, 160, ortho_scale=3.4, samples=36)
    mat_obs = make_ink_rim_mat("EqBladeObs", OBSIDIAN_CORE, (0.14, 0.18, 0.28), CHALK_RGB, 0.42)
    mat_chalk = make_emissive_mat("EqBladeChalk", CHALK_RGB, 1.05)
    mat_gold = make_emissive_mat("EqBladeGold", CHAMPAGNE_RGB, 0.98)

    blade_pts = [
        (-1.60, 0.0), (-1.30, 0.16), (1.30, 0.16), (1.60, 0.0),
        (1.30, -0.16), (-1.30, -0.16)
    ]
    add_beveled_blade_poly(scene, "EqLance", blade_pts, 0.12, mat_obs, 0.0, mat_chalk, 0.018)
    # Bright chalk upper ridge & delicate champagne center blood-groove
    add_poly_line(scene, "EqTopLip", [(-1.52, 0.02), (-1.26, 0.12), (1.26, 0.12), (1.52, 0.02)], 0.018, mat_chalk, z=0.09)
    add_poly_line(scene, "EqGoldGroove", [(-1.12, 0.0), (1.12, 0.0)], 0.013, mat_gold, z=0.10)
    # Center keystone diamond notch
    key_d = [(0.0, 0.12), (0.10, 0.0), (0.0, -0.12), (-0.10, 0.0)]
    add_beveled_blade_poly(scene, "EqKey", key_d, 0.05, mat_chalk, 0.12)
    render_to(scene, os.path.join(OUT_BOSS, "boss_eq_blade.png"))

    # --- 2. Celestial Mechanical Astrolabe Ring (512x512 — surrounds the central '=' pivot!) ---
    scene, _ = reset_scene(512, 512, ortho_scale=3.2, samples=36)
    mat_chalk = make_emissive_mat("AstroChalk", (0.85, 0.89, 0.96), 0.90)
    mat_gold = make_emissive_mat("AstroGold", CHAMPAGNE_RGB, 0.94)
    mat_silver = make_emissive_mat("AstroSilver", (0.36, 0.42, 0.54), 0.82)

    outer_r = [(math.cos(math.radians(a)) * 1.38, math.sin(math.radians(a)) * 1.38) for a in range(0, 360, 4)]
    mid_r1 = [(math.cos(math.radians(a)) * 1.16, math.sin(math.radians(a)) * 1.16) for a in range(16, 165, 4)]
    mid_r2 = [(math.cos(math.radians(a)) * 1.16, math.sin(math.radians(a)) * 1.16) for a in range(196, 345, 4)]
    inner_r = [(math.cos(math.radians(a)) * 0.92, math.sin(math.radians(a)) * 0.92) for a in range(0, 360, 6)]
    add_poly_line(scene, "AstroOut", outer_r, 0.011, mat_silver, cyclic=True)
    add_poly_line(scene, "AstroMid1", mid_r1, 0.016, mat_gold)
    add_poly_line(scene, "AstroMid2", mid_r2, 0.016, mat_gold)
    add_poly_line(scene, "AstroIn", inner_r, 0.008, mat_chalk, cyclic=True)

    # Celestial compass ticks around circumference (every 30 deg)
    for deg in range(0, 360, 30):
        a = math.radians(deg)
        major = (deg % 90 == 0)
        r0 = 1.04 if major else 1.26
        r1 = 1.48 if major else 1.38
        add_poly_line(scene, f"Tick_{deg}", [
            (math.cos(a) * r0, math.sin(a) * r0),
            (math.cos(a) * r1, math.sin(a) * r1),
        ], 0.014 if major else 0.008, mat_gold if major else mat_chalk)
    render_to(scene, os.path.join(OUT_BOSS, "boss_eq_astrolabe.png"))

    # --- 3. Weighted Fulcrum Pivot Needle (256x512 — physically swings with equilibrium tilt!) ---
    scene, _ = reset_scene(256, 512, ortho_scale=3.0, samples=36)
    mat_obs = make_ink_rim_mat("NeedleObs", OBSIDIAN_CORE, (0.12, 0.16, 0.24), CHAMPAGNE_RGB, 0.44)
    mat_gold = make_emissive_mat("NeedleGold", CHAMPAGNE_RGB, 1.0)
    mat_chalk = make_emissive_mat("NeedleChalk", CHALK_RGB, 1.02)

    needle_pts = [
        (0.0, 1.32), (0.09, 0.35), (0.14, 0.0), (0.09, -0.35),
        (0.0, -1.32), (-0.09, -0.35), (-0.14, 0.0), (-0.09, 0.35)
    ]
    add_beveled_blade_poly(scene, "FulcrumNeedle", needle_pts, 0.08, mat_obs, 0.0, mat_gold, 0.014)
    hub = [(0.0, 0.18), (0.18, 0.0), (0.0, -0.18), (-0.18, 0.0)]
    add_beveled_blade_poly(scene, "FulcrumHub", hub, 0.06, mat_chalk, 0.08)
    render_to(scene, os.path.join(OUT_BOSS, "boss_eq_needle.png"))

    # --- 4. Left Guardian Armature (Sculptural Asymmetric Ink & Chalk Wings cradling '+x' — ZERO BOX!) ---
    scene, _ = reset_scene(512, 512, ortho_scale=3.0, samples=36)
    mat_obs = make_ink_rim_mat("GuardLObs", OBSIDIAN_CORE, (0.12, 0.16, 0.26), CHALK_RGB, 0.42)
    mat_chalk = make_emissive_mat("GuardLChalk", CHALK_RGB, 1.03)
    mat_gold = make_emissive_mat("GuardLGold", CHAMPAGNE_RGB, 0.96)

    # Sweeping upper dark-ink pauldron blade curving over the left shoulder (Hollow Knight Radiance / Alan Becker wing)
    pauldron_top = [
        (-1.32, 0.92), (-0.52, 0.96), (0.48, 0.62), (0.98, 0.28),
        (0.42, 0.46), (-0.38, 0.62), (-0.98, 0.48), (-1.18, 0.08)
    ]
    add_beveled_blade_poly(scene, "GuardLTopWing", pauldron_top, 0.10, mat_obs, -0.05, mat_chalk, 0.016)
    # Sweeping lower dagger-crescent under-arm pointing down for Slam impact!
    pauldron_bot = [
        (-1.14, -0.12), (-0.86, -0.68), (-0.22, -1.16), (0.28, -0.82),
        (-0.34, -0.74), (-0.72, -0.44), (-0.88, -0.06)
    ]
    add_beveled_blade_poly(scene, "GuardLBotClaw", pauldron_bot, 0.10, mat_obs, -0.05, mat_chalk, 0.015)
    # Floating calligraphic accent spine / compass brace behind glyph (open, never closed box!)
    arc_brace = [(math.cos(math.radians(a)) * 1.12 - 0.1, math.sin(math.radians(a)) * 1.12) for a in range(118, 242, 6)]
    add_poly_line(scene, "GuardLArc", arc_brace, 0.014, mat_gold, z=-0.02)
    # Ink trailing filaments off the outer wingtip
    create_tapered_tube(scene, "GuardLWisp1", [
        (-1.16, 0.68, -0.08, 0.055), (-1.34, 0.40, -0.08, 0.032), (-1.42, 0.08, -0.08, 0.008)
    ], mat_obs)
    render_to(scene, os.path.join(OUT_BOSS, "boss_guardian_left.png"))

    # --- 5. Right Guardian Armature (Asymmetric Champagne-Edged Obsidian Blades cradling '−a' — ZERO BOX!) ---
    scene, _ = reset_scene(512, 512, ortho_scale=3.0, samples=36)
    mat_obs = make_ink_rim_mat("GuardRObs", OBSIDIAN_CORE, (0.14, 0.15, 0.20), CHAMPAGNE_RGB, 0.45)
    mat_gold = make_emissive_mat("GuardRGold", CHAMPAGNE_RGB, 1.00)
    mat_chalk = make_emissive_mat("GuardRChalk", CHALK_RGB, 0.98)

    # Sweeping asymmetric upper scythe-wing curving right
    r_top = [
        (1.32, 0.92), (0.52, 0.96), (-0.48, 0.62), (-0.98, 0.28),
        (-0.42, 0.46), (0.38, 0.62), (0.98, 0.48), (1.18, 0.08)
    ]
    add_beveled_blade_poly(scene, "GuardRTopWing", r_top, 0.10, mat_obs, -0.05, mat_gold, 0.016)
    r_bot = [
        (1.14, -0.12), (0.86, -0.68), (0.22, -1.16), (-0.28, -0.82),
        (0.34, -0.74), (0.72, -0.44), (0.88, -0.06)
    ]
    add_beveled_blade_poly(scene, "GuardRBotClaw", r_bot, 0.10, mat_obs, -0.05, mat_gold, 0.015)
    arc_r = [(math.cos(math.radians(a)) * 1.12 + 0.1, math.sin(math.radians(a)) * 1.12) for a in range(-62, 62, 6)]
    add_poly_line(scene, "GuardRArc", arc_r, 0.014, mat_chalk, z=-0.02)
    create_tapered_tube(scene, "GuardRWisp1", [
        (1.16, 0.68, -0.08, 0.055), (1.34, 0.40, -0.08, 0.032), (1.42, 0.08, -0.08, 0.008)
    ], mat_obs)
    render_to(scene, os.path.join(OUT_BOSS, "boss_guardian_right.png"))

    # --- 6. Satellite Crown-Dagger '2' (512x512 — razor geometric spear-crown housing a noble serif '2'!) ---
    scene, _ = reset_scene(512, 512, ortho_scale=2.6, samples=36)
    mat_obs = make_ink_rim_mat("CrownObs", OBSIDIAN_CORE, (0.14, 0.16, 0.24), CHAMPAGNE_RGB, 0.44)
    mat_gold = make_emissive_mat("CrownGold", CHAMPAGNE_RGB, 1.00)
    mat_chalk = make_emissive_mat("CrownChalk", CHALK_RGB, 1.04)

    # Outer split spear-crown wings (open at top, sharp dagger tip pointing down!)
    spear_l = [(-0.78, 0.56), (-0.42, 0.18), (-0.16, -0.58), (-0.03, -1.12), (-0.28, -0.32), (-0.64, 0.12)]
    spear_r = [(0.78, 0.56), (0.42, 0.18), (0.16, -0.58), (0.03, -1.12), (0.28, -0.32), (0.64, 0.12)]
    add_beveled_blade_poly(scene, "CrownWingL", spear_l, 0.08, mat_obs, -0.04, mat_gold, 0.014)
    add_beveled_blade_poly(scene, "CrownWingR", spear_r, 0.08, mat_obs, -0.04, mat_gold, 0.014)
    # Central downward lancet crest
    lancet = [(0.0, 0.96), (0.14, 0.58), (0.0, 0.42), (-0.14, 0.58)]
    add_beveled_blade_poly(scene, "CrownCrest", lancet, 0.06, mat_obs, -0.02, mat_chalk, 0.012)
    # Noble slender serif '2' set cleanly inside the open crown halo
    mat_two = make_glyph_face_mat("MatCrownTwo", tint=CHALK_RGB, side_tint=CHAMPAGNE_DEEP)
    add_stix_glyph_mesh(scene, "CrownGlyph2", "2", FONT_REGULAR, 0.72, (0.0, 0.04, 0.08), mat_two, extrude=0.05, bevel=0.009)
    render_to(scene, os.path.join(OUT_BOSS, "boss_crown_dagger_2.png"))


# =============================================================================
# P1 — RECALIBRATED CHAMPAGNE GLYPHS & SLENDER SERIF '0' FOR ANNIHILATION
# =============================================================================
def build_calibrated_glyphs():
    glyph_specs = [
        ("glyph_plus.png", "+", FONT_MATH, CHALK_RGB, (0.24, 0.30, 0.44), 0.07, 0.012, 1.32),
        ("glyph_minus.png", "\u2212", FONT_MATH, CHALK_RGB, (0.24, 0.30, 0.44), 0.07, 0.012, 1.32),
        ("glyph_minus_gold.png", "\u2212", FONT_MATH, CHAMPAGNE_RGB, CHAMPAGNE_DEEP, 0.07, 0.012, 1.32),
        ("glyph_x.png", "x", FONT_BOLD_ITALIC, CHALK_RGB, (0.24, 0.30, 0.44), 0.07, 0.012, 1.36),
        ("glyph_a.png", "a", FONT_BOLD_ITALIC, CHAMPAGNE_RGB, CHAMPAGNE_DEEP, 0.07, 0.012, 1.36),
        ("glyph_equals.png", "=", FONT_MATH, CHALK_RGB, (0.24, 0.30, 0.44), 0.07, 0.012, 1.32),
        ("glyph_2.png", "2", FONT_REGULAR, CHAMPAGNE_RGB, CHAMPAGNE_DEEP, 0.06, 0.010, 1.30),
    ]
    for fname, ch, font_path, tint, side_tint, ext, bev, tsize in glyph_specs:
        scene, _ = reset_scene(384, 384, ortho_scale=1.9, samples=32)
        mat = make_glyph_face_mat(f"Mat_{fname}", tint=tint, side_tint=side_tint)
        add_stix_glyph_mesh(scene, f"G_{fname}", ch, font_path, tsize, (0.0, 0.0, 0.0), mat, extrude=ext, bevel=bev)
        render_to(scene, os.path.join(OUT_GLYPHS, fname))

    # --- Slender Mathematical Serif '0' (Pure chalk white face + subtle champagne hairline rim — ZERO chunky yellow donut!) ---
    scene, _ = reset_scene(512, 512, ortho_scale=2.1, samples=40)
    mat_zero = make_glyph_face_mat("MatThinZero", tint=CHALK_RGB, side_tint=CHAMPAGNE_RGB)
    add_stix_glyph_mesh(scene, "ThinZero", "0", FONT_REGULAR, 1.44, (0.0, 0.0, 0.0), mat_zero, extrude=0.05, bevel=0.014)
    # Fine concentric champagne hairline ring framing the zero's shockwave axis
    ring_0 = [(math.cos(math.radians(a)) * 0.90, math.sin(math.radians(a)) * 0.90) for a in range(0, 360, 6)]
    add_poly_line(scene, "ZeroRing", ring_0, 0.008, make_emissive_mat("ZeroGoldRing", CHAMPAGNE_RGB, 0.92), z=-0.04, cyclic=True)
    render_to(scene, os.path.join(OUT_GLYPHS, "glyph_0.png"))


# =============================================================================
# P2 — HERO HIGH-RES ANTI-ALIASED KIT (No Raised V-Horns! Sleek Draped Collar!)
# =============================================================================
def build_hero_v15():
    # 1. Head Diamond (512x512 ultra-crisp, razor-thin facet border, pure hollow obsidian void)
    scene, _ = reset_scene(512, 512, ortho_scale=1.6, samples=44)
    chalk_mat = make_emissive_mat("HeroHeadChalk", CHALK_RGB, 1.08)
    void_mat = make_emissive_mat("HeroHeadVoid", (0.016, 0.021, 0.038), 1.0)
    outer_pts = [(0.0, 0.56), (0.35, 0.04), (0.0, -0.48), (-0.35, 0.04)]
    inner_pts = [(0.0, 0.43), (0.255, 0.04), (0.0, -0.35), (-0.255, 0.04)]

    mesh = bpy.data.meshes.new("DiamondFrame")
    bm = bmesh.new()
    vo = [bm.verts.new((x, y, 0.08)) for x, y in outer_pts]
    vi = [bm.verts.new((x, y, 0.08)) for x, y in inner_pts]
    for i in range(4):
        ni = (i + 1) % 4
        bm.faces.new((vo[i], vo[ni], vi[ni], vi[i]))
    bm.to_mesh(mesh)
    bm.free()
    fobj = bpy.data.objects.new("DiamondFrame", mesh)
    scene.collection.objects.link(fobj)
    fobj.data.materials.append(chalk_mat)

    mesh_v = bpy.data.meshes.new("DiamondCore")
    bm2 = bmesh.new()
    bm2.faces.new([bm2.verts.new((x, y, 0.02)) for x, y in inner_pts])
    bm2.to_mesh(mesh_v)
    bm2.free()
    vobj = bpy.data.objects.new("DiamondCore", mesh_v)
    scene.collection.objects.link(vobj)
    vobj.data.materials.append(void_mat)

    inner_hi = [(0.0, 0.34), (0.19, 0.04), (0.0, -0.26), (-0.19, 0.04)]
    add_poly_line(scene, "InnerFacet", inner_hi, 0.008, make_emissive_mat("InHi", (0.68, 0.74, 0.86), 0.72), z=0.10, cyclic=True)
    render_to(scene, os.path.join(OUT_HERO, "hero_head_diamond.png"))

    # 2. Torso (512x512 — sleek athletic fencer torso + draped downward ink cloak collar, ZERO upward V horns!)
    scene, _ = reset_scene(512, 512, ortho_scale=1.9, samples=44)
    ink_mat = make_ink_rim_mat("HeroTorso15", (0.028, 0.036, 0.062), (0.18, 0.22, 0.32), CHALK_RGB, 0.44)
    create_tapered_tube(scene, "TorsoCore", [
        (0.0, -0.50, 0.0, 0.16),
        (0.01, -0.20, 0.0, 0.185),
        (0.0, 0.10, 0.0, 0.27),
        (0.0, 0.34, 0.0, 0.29),
        (0.0, 0.48, 0.0, 0.13),
    ], ink_mat)
    # Sleek rounded draped shoulders sloping DOWNWARD (never pointing up like arms!)
    create_tapered_tube(scene, "ShoulderL", [
        (-0.08, 0.36, 0.02, 0.16), (-0.28, 0.30, 0.02, 0.14), (-0.36, 0.12, 0.0, 0.08)
    ], ink_mat)
    create_tapered_tube(scene, "ShoulderR", [
        (0.08, 0.36, 0.02, 0.16), (0.28, 0.30, 0.02, 0.14), (0.36, 0.12, 0.0, 0.08)
    ], ink_mat)
    # Subtle downward-draping calligraphic cloak tails at waist
    create_tapered_tube(scene, "WaistTailL", [
        (-0.14, -0.34, -0.03, 0.055), (-0.26, -0.54, -0.03, 0.034), (-0.30, -0.72, -0.03, 0.008)
    ], ink_mat)
    create_tapered_tube(scene, "WaistTailR", [
        (0.14, -0.34, -0.03, 0.050), (0.24, -0.54, -0.03, 0.030), (0.27, -0.70, -0.03, 0.008)
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_torso.png"))

    # 3. High-Res Anti-Aliased Limbs (384x384, smooth 4x supersampled!)
    limb_specs = [
        ("hero_arm_upper.png", 1.5, [(0.0, 0.44, 0.0, 0.14), (0.02, 0.10, 0.0, 0.11), (0.0, -0.24, 0.0, 0.092), (0.0, -0.45, 0.0, 0.080)], []),
        ("hero_arm_lower.png", 1.5, [(0.0, 0.45, 0.0, 0.092), (0.01, 0.12, 0.0, 0.082), (0.0, -0.22, 0.0, 0.068), (0.0, -0.48, 0.0, 0.024)], [
            [(0.03, -0.32, 0.02, 0.028), (0.12, -0.46, 0.02, 0.018), (0.13, -0.56, 0.02, 0.006)],
            [(-0.03, -0.32, 0.02, 0.028), (-0.09, -0.47, 0.02, 0.018), (-0.08, -0.57, 0.02, 0.006)],
        ]),
        ("hero_leg_upper.png", 1.6, [(0.0, 0.50, 0.0, 0.165), (0.03, 0.14, 0.0, 0.14), (0.01, -0.22, 0.0, 0.108), (0.0, -0.50, 0.0, 0.090)], []),
        ("hero_leg_lower.png", 1.6, [(0.0, 0.50, 0.0, 0.102), (-0.02, 0.16, 0.0, 0.090), (-0.01, -0.18, 0.0, 0.066), (0.03, -0.44, 0.0, 0.044), (0.10, -0.58, 0.0, 0.016)], []),
    ]
    for fn, oscale, main_pts, extras in limb_specs:
        scene, _ = reset_scene(384, 384, ortho_scale=oscale, samples=40)
        ink_mat = make_ink_rim_mat("LimbInk_" + fn, (0.028, 0.036, 0.062), (0.18, 0.22, 0.32), CHALK_RGB, 0.44)
        create_tapered_tube(scene, "Main_" + fn, main_pts, ink_mat)
        for idx, epts in enumerate(extras):
            create_tapered_tube(scene, f"Extra_{fn}_{idx}", epts, ink_mat)
        render_to(scene, os.path.join(OUT_HERO, fn))

    # 4. Pure Chalk-White Slash Smear 3 (remove neon yellow accent -> crisp pure chalk + subtle muted champagne glint!)
    scene, _ = reset_scene(512, 512, ortho_scale=2.8, samples=32)
    m_main = make_smear_mat("Smear3Pure", CHALK_RGB, (0.36, 0.43, 0.56))
    m_sub = make_smear_mat("Smear3Sub", (0.82, 0.86, 0.94), (0.18, 0.22, 0.32))
    _build_smear_mesh(scene, "Slash3Main", 1.28, 0.58, -112, 90, 72, m_main, skew_y=0.84)
    _build_smear_mesh(scene, "Slash3Sub", 1.02, 0.90, -120, 76, 56, m_sub, skew_y=0.80)
    render_to(scene, os.path.join(OUT_HERO, "hero_slash_smear_3.png"))

    # 5. Recalibrated Champagne Epure 2C (strict #E6C67A champagne, zero neon!)
    scene, _ = reset_scene(512, 512, ortho_scale=2.6, samples=36)
    chalk_thin = make_emissive_mat("Ep15Chalk", CHALK_RGB, 1.0)
    gold_thin = make_emissive_mat("Ep15Gold", CHAMPAGNE_RGB, 0.96)
    add_poly_line(scene, "BrL", [(-0.70, 0.68), (-0.92, 0.68), (-0.92, -0.68), (-0.70, -0.68)], 0.016, chalk_thin)
    add_poly_line(scene, "BrR", [(0.70, 0.68), (0.92, 0.68), (0.92, -0.68), (0.70, -0.68)], 0.016, chalk_thin)
    arc1 = [(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * 1.08) for a in range(25, 156, 4)]
    arc2 = [(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * 1.08) for a in range(-155, -24, 4)]
    add_poly_line(scene, "ArcT", arc1, 0.008, gold_thin)
    add_poly_line(scene, "ArcB", arc2, 0.008, gold_thin)
    add_poly_line(scene, "ChL", [(-1.16, 0.0), (-0.96, 0.0)], 0.010, gold_thin)
    add_poly_line(scene, "ChR", [(0.96, 0.0), (1.16, 0.0)], 0.010, gold_thin)
    for deg in (45, 90, 135, -45, -90, -135):
        a = math.radians(deg)
        add_poly_line(scene, f"ETk_{deg}", [
            (math.cos(a) * 1.02, math.sin(a) * 1.02),
            (math.cos(a) * 1.14, math.sin(a) * 1.14),
        ], 0.007, chalk_thin)
    render_to(scene, os.path.join(OUT_EPURES, "epure_algebra_action.png"))


def _build_smear_mesh(scene, name, r_out, r_in, a0_deg, a1_deg, segs, mat, skew_y=1.0):
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    a0, a1 = math.radians(a0_deg), math.radians(a1_deg)
    vo_list, vi_list = [], []
    for i in range(segs + 1):
        t = i / segs
        ang = a0 + (a1 - a0) * t
        env = math.sin(math.pi * (t ** 0.78))
        ro = r_out * (0.95 + 0.06 * math.sin(t * math.pi))
        ri = ro - (r_out - r_in) * max(0.02, env)
        vo_list.append((bm.verts.new((math.cos(ang) * ro, math.sin(ang) * ro * skew_y, 0.04)), t))
        vi_list.append((bm.verts.new((math.cos(ang) * ri, math.sin(ang) * ri * skew_y, 0.0)), t))
    for i in range(segs):
        vo0, t0 = vo_list[i]
        vo1, t1 = vo_list[i + 1]
        vi1, _ = vi_list[i + 1]
        vi0, _ = vi_list[i]
        face = bm.faces.new((vo0, vo1, vi1, vi0))
        for loop, uv in zip(face.loops, [(t0, 1.0), (t1, 1.0), (t1, 0.0), (t0, 0.0)]):
            loop[uv_layer].uv = uv
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


# =============================================================================
# P3 — MONOLITHIC OBSIDIAN/CHALK TILESET (512x512 seamless obsidian mass, ZERO brick grid!)
# =============================================================================
def build_monolithic_tileset():
    scene, _ = reset_scene(512, 512, ortho_scale=4.0, samples=32)

    # Seamless vertical obsidian gradient shader (no dark vertical borders -> reads as ONE solid monolith!)
    mat_mono = bpy.data.materials.new("MonolithObs")
    mat_mono.use_nodes = True
    nt = mat_mono.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    rmp = nt.nodes.new("ShaderNodeValToRGB")
    rmp.color_ramp.elements[0].position = 0.0
    rmp.color_ramp.elements[0].color = (0.012, 0.016, 0.028, 1.0)
    rmp.color_ramp.elements[1].position = 1.0
    rmp.color_ramp.elements[1].color = (0.046, 0.058, 0.094, 1.0)
    nt.links.new(tc.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Y"], rmp.inputs["Fac"])
    nt.links.new(rmp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])

    mat_deep = make_emissive_mat("MonoDeep", (0.014, 0.018, 0.032), 1.0)
    mat_chalk = make_emissive_mat("MonoChalk", CHALK_RGB, 1.04)
    mat_chalk_soft = make_emissive_mat("MonoChalkSoft", (0.32, 0.38, 0.50), 0.90)
    mat_seam_subtle = make_emissive_mat("MonoSeam", (0.068, 0.084, 0.130), 1.0)
    mat_gold = make_emissive_mat("MonoGold", CHAMPAGNE_RGB, 0.94)

    def cell(col, row):
        return -1.5 + col * 1.0, 1.5 - row * 1.0

    def box(name, cx, cy, w, h, mat, z=0.0):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy, z))
        ob = bpy.context.active_object
        ob.name = name
        ob.scale = (w, h, 0.08)
        bpy.ops.object.transform_apply(scale=True)
        ob.data.materials.append(mat)
        return ob

    # --- ROW 0: 4 Varied Monolithic Obsidian Ground Slabs (ZERO repetitive vertical ticks or brick seams!) ---
    for col in range(4):
        cx, cy = cell(col, 0)
        box(f"Floor_{col}", cx, cy, 1.004, 1.004, mat_mono, z=0.0)
        # Continuous luminous chalk top horizon lip
        box(f"FloorLip_{col}", cx, cy + 0.464, 1.004, 0.072, mat_chalk, z=0.14)
        box(f"FloorBevel_{col}", cx, cy + 0.405, 1.004, 0.036, mat_chalk_soft, z=0.10)
        # Varied asymmetric architectural accents (break repetition cleanly!)
        if col == 0:
            # Pure smooth obsidian slab (quiet rest space)
            pass
        elif col == 1:
            # Subtle long horizontal carved groove
            box("Groove1", cx, cy + 0.10, 0.72, 0.014, mat_seam_subtle, z=0.08)
        elif col == 2:
            # Single fine champagne drafting accent tick (asymmetric!)
            box("GoldTick2", cx + 0.18, cy + 0.32, 0.022, 0.10, mat_gold, z=0.10)
            box("Groove2", cx - 0.10, cy - 0.12, 0.56, 0.012, mat_seam_subtle, z=0.08)
        elif col == 3:
            # Subtle carved architectural seam notch
            box("Notch3", cx - 0.08, cy + 0.43, 0.10, 0.04, mat_gold, z=0.15)
            box("Groove3", cx + 0.06, cy + 0.04, 0.80, 0.014, mat_seam_subtle, z=0.08)

    # --- ROW 1: Clean Monolith Walls & Deep Solid Fill (Zero busy ladder lines!) ---
    for col in range(4):
        cx, cy = cell(col, 1)
        box(f"Fill_{col}", cx, cy, 1.004, 1.004, mat_deep if col == 1 else mat_mono, z=0.0)
        if col == 0:  # Right-side Arena Wall (chalk face on LEFT inner edge)
            box("WallInL", cx - 0.464, cy, 0.072, 1.004, mat_chalk, z=0.14)
            box("WallInLSub", cx - 0.405, cy, 0.032, 1.004, mat_chalk_soft, z=0.10)
        elif col == 1:  # Pure deep obsidian seamless subsurface fill (zero grid!)
            pass
        elif col == 2:  # Left-side Arena Wall (chalk face on RIGHT inner edge)
            box("WallInR", cx + 0.464, cy, 0.072, 1.004, mat_chalk, z=0.14)
            box("WallInRSub", cx + 0.405, cy, 0.032, 1.004, mat_chalk_soft, z=0.10)
        elif col == 3:  # Wall-jump grip accent (subtle champagne grip grooves on right inner edge)
            box("GripR", cx + 0.464, cy, 0.072, 1.004, mat_chalk, z=0.14)
            box("GripGold1", cx + 0.34, cy + 0.16, 0.14, 0.022, mat_gold, z=0.12)
            box("GripGold2", cx + 0.34, cy - 0.16, 0.14, 0.022, mat_gold, z=0.12)

    # --- ROW 2: Sleek Sculpted Floating Monolith Slabs ---
    for col in range(4):
        cx, cy = cell(col, 2)
        sy = cy + 0.30
        if col == 0:
            box("PlatL", cx + 0.04, sy, 0.92, 0.34, mat_mono, z=0.0)
            box("PlatLTop", cx + 0.03, cy + 0.465, 0.94, 0.070, mat_chalk, z=0.14)
            box("PlatLEnd", cx - 0.41, sy + 0.02, 0.045, 0.32, mat_chalk_soft, z=0.10)
        elif col == 1:
            box("PlatM", cx, sy, 1.004, 0.34, mat_mono, z=0.0)
            box("PlatMTop", cx, cy + 0.465, 1.004, 0.070, mat_chalk, z=0.14)
            box("PlatMUnder", cx, cy + 0.14, 1.004, 0.020, mat_seam_subtle, z=0.08)
        elif col == 2:
            box("PlatR", cx - 0.04, sy, 0.92, 0.34, mat_mono, z=0.0)
            box("PlatRTop", cx - 0.03, cy + 0.465, 0.94, 0.070, mat_chalk, z=0.14)
            box("PlatREnd", cx + 0.41, sy + 0.02, 0.045, 0.32, mat_chalk_soft, z=0.10)
        elif col == 3:
            box("PlatMAccent", cx, sy, 1.004, 0.34, mat_mono, z=0.0)
            box("PlatMAccTop", cx, cy + 0.465, 1.004, 0.070, mat_chalk, z=0.14)
            box("PlatMAccGold", cx, cy + 0.32, 0.28, 0.022, mat_gold, z=0.11)

    # --- ROW 3: Subtle Dark Fluted Support Column + Wall-Jump Left Grip Variant ---
    cx, cy = cell(0, 3)
    box("ColShaft", cx, cy, 0.48, 1.004, mat_deep, z=0.0)
    box("ColRimL", cx - 0.23, cy, 0.020, 1.004, mat_seam_subtle, z=0.08)
    box("ColRimR", cx + 0.23, cy, 0.020, 1.004, mat_seam_subtle, z=0.08)

    cx, cy = cell(1, 3)  # Right-wall grip variant (chalk on left inner edge)
    box("GripLBody", cx, cy, 1.004, 1.004, mat_mono, z=0.0)
    box("GripL", cx - 0.464, cy, 0.072, 1.004, mat_chalk, z=0.14)
    box("GripLGold1", cx - 0.34, cy + 0.16, 0.14, 0.022, mat_gold, z=0.12)
    box("GripLGold2", cx - 0.34, cy - 0.16, 0.14, 0.022, mat_gold, z=0.12)

    render_to(scene, os.path.join(OUT_TILESET, "tileset_obsidian_chalk.png"))


if __name__ == "__main__":
    print("=== SPRINT 1.5 BLENDER 5.3.0 HD ASSET PIPELINE ===")
    build_articulated_mobs()
    build_sovereign_titan_boss()
    build_calibrated_glyphs()
    build_hero_v15()
    build_monolithic_tileset()
    print("=== SPRINT 1.5 BLENDER PIPELINE COMPLETE ===")
