"""
Projet X (Godot 4 · Voie A) — Blender 5.3.0 Headless HD Asset Pipeline.
Generates:
  1. Hero modular parts (2B calligraphic ink + crisp chalk rim + hollow diamond head)
  2. Calligraphic attack smear frames (3-hit combo + pogo down) & 2C blueprint epures
  3. 16-tile beveled obsidian/chalk sculpted tileset (4x4 @ 128x128 -> 512x512)
  4. Naked giant serif math glyphs from genuine STIX Two Math / Text fonts (ZERO boxes!)
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector, Euler

BASE_DIR = "/home/aurel/GAME/godot-projet-x"
FONT_MATH = os.path.join(BASE_DIR, "assets/fonts/STIXTwoMath-Regular.ttf")
FONT_BOLD_ITALIC = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-BoldItalic.ttf")
FONT_REGULAR = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-Regular.ttf")

OUT_HERO = os.path.join(BASE_DIR, "assets/sprites/hero")
OUT_EPURES = os.path.join(BASE_DIR, "assets/sprites/epures")
OUT_TILESET = os.path.join(BASE_DIR, "assets/sprites/tileset")
OUT_GLYPHS = os.path.join(BASE_DIR, "assets/sprites/glyphs")

for d in (OUT_HERO, OUT_EPURES, OUT_TILESET, OUT_GLYPHS):
    os.makedirs(d, exist_ok=True)


def reset_scene(res_x=256, res_y=256, ortho_scale=2.0, samples=24):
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

    # World: pure pitch dark so lighting comes cleanly from our controlled lights/shaders
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.01, 0.015, 0.025, 1.0)
        bg.inputs[1].default_value = 0.35

    # Orthographic camera looking straight down -Z onto XY plane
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


def add_key_lights(scene, top_energy=3.2, rim_energy=2.0):
    # Top-front soft key light (sculpts bevels and chalk edges cleanly)
    ld1 = bpy.data.lights.new("TopKey", type="AREA")
    ld1.energy = top_energy * 18.0
    ld1.size = 4.0
    ld1.color = (0.94, 0.96, 1.0)
    l1 = bpy.data.objects.new("TopKey", ld1)
    scene.collection.objects.link(l1)
    l1.location = (0.6, 2.2, 4.5)
    l1.rotation_euler = (math.radians(-24), math.radians(8), 0.0)

    # Cool silver-blue rim from below-left for subtle architectural depth
    ld2 = bpy.data.lights.new("RimLight", type="AREA")
    ld2.energy = rim_energy * 12.0
    ld2.size = 3.5
    ld2.color = (0.65, 0.74, 0.90)
    l2 = bpy.data.objects.new("RimLight", ld2)
    scene.collection.objects.link(l2)
    l2.location = (-2.6, -1.8, 2.5)
    l2.rotation_euler = (math.radians(32), math.radians(-38), 0.0)


def make_emissive_mat(name, color_rgba, strength=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = color_rgba
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_ink_rim_mat(name="InkRimMat", core_rgb=(0.032, 0.042, 0.068), rim_rgb=(0.95, 0.97, 1.0), rim_power=0.48):
    """
    Rich matte calligraphic ink body with a crisp, unmistakable chalk Fresnel contour rim.
    Makes sculpted 3D silhouettes read dramatically at 80px scale against #07090F!
    """
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = rim_power

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "EASE"
    ramp.color_ramp.elements[0].position = 0.40
    ramp.color_ramp.elements[0].color = (core_rgb[0], core_rgb[1], core_rgb[2], 1.0)
    el_mid = ramp.color_ramp.elements.new(0.58)
    el_mid.color = (0.20, 0.25, 0.36, 1.0)
    ramp.color_ramp.elements[2].position = 0.70
    ramp.color_ramp.elements[2].color = (rim_rgb[0], rim_rgb[1], rim_rgb[2], 1.0)

    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.10

    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_obsidian_slab_mat(name="ObsidianSlab"):
    """Sculpted matte obsidian stone with vertical depth gradient."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.62
    bsdf.inputs["Specular IOR Level"].default_value = 0.35

    texcoord = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (0.015, 0.020, 0.036, 1.0)
    ramp.color_ramp.elements[1].position = 0.95
    ramp.color_ramp.elements[1].color = (0.085, 0.110, 0.175, 1.0)

    nt.links.new(texcoord.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return mat


def make_glyph_face_mat(name="GlyphFace", tint=(0.94, 0.96, 0.99), side_tint=(0.24, 0.29, 0.40)):
    """
    Sculpted mathematical glyph shader: bright crisp chalk (or pale gold) front face
    with subtle cool obsidian depth on extruded bevel edges so glyphs have real tactile weight.
    """
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    geom = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")

    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.interpolation = "LINEAR"
    ramp.color_ramp.elements[0].position = 0.35
    ramp.color_ramp.elements[0].color = (side_tint[0], side_tint[1], side_tint[2], 1.0)
    ramp.color_ramp.elements[1].position = 0.85
    ramp.color_ramp.elements[1].color = (tint[0], tint[1], tint[2], 1.0)

    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0

    nt.links.new(geom.outputs["Normal"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_smear_mat(name="SmearMat", bright_rgb=(0.96, 0.97, 1.0), tail_rgb=(0.35, 0.42, 0.56)):
    """Transparent-fading calligraphic smear gradient along U (spline length) + sharp outer edge."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix_sh = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.1

    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")

    col_ramp = nt.nodes.new("ShaderNodeValToRGB")
    col_ramp.color_ramp.elements[0].position = 0.0
    col_ramp.color_ramp.elements[0].color = (tail_rgb[0], tail_rgb[1], tail_rgb[2], 1.0)
    col_ramp.color_ramp.elements[1].position = 0.72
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


def create_tapered_tube(scene, name, points_rad, mat, bevel_res=10, smooth=True, cap_ends=True):
    """Creates a smooth organic 3D tube along (x, y, z, radius) with rounded spherical caps (no flat cut ends!)."""
    pts = list(points_rad)
    if cap_ends and len(pts) >= 2:
        # Add smooth rounded hemisphere-like dome points at start and end
        x0, y0, z0, r0 = pts[0]
        x1, y1, z1, _ = pts[1]
        dx0, dy0, dz0 = x0 - x1, y0 - y1, z0 - z1
        l0 = max(1e-4, math.sqrt(dx0 * dx0 + dy0 * dy0 + dz0 * dz0))
        ux0, uy0, uz0 = dx0 / l0, dy0 / l0, dz0 / l0
        start_caps = [
            (x0 + ux0 * r0 * 0.92, y0 + uy0 * r0 * 0.92, z0 + uz0 * r0 * 0.92, 0.002),
            (x0 + ux0 * r0 * 0.58, y0 + uy0 * r0 * 0.58, z0 + uz0 * r0 * 0.58, r0 * 0.72),
        ]
        xe, ye, ze, re = pts[-1]
        xp, yp, zp, _ = pts[-2]
        dxe, dye, dze = xe - xp, ye - yp, ze - zp
        le = max(1e-4, math.sqrt(dxe * dxe + dye * dye + dze * dze))
        uxe, uye, uze = dxe / le, dye / le, dze / le
        end_caps = [
            (xe + uxe * re * 0.58, ye + uye * re * 0.58, ze + uze * re * 0.58, re * 0.72),
            (xe + uxe * re * 0.92, ye + uye * re * 0.92, ze + uze * re * 0.92, 0.002),
        ]
        pts = start_caps + pts + end_caps

    curve_data = bpy.data.curves.new(name + "_curve", type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.bevel_depth = 1.0
    curve_data.bevel_resolution = bevel_res
    curve_data.use_fill_caps = True
    curve_data.resolution_u = 20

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


def render_to(scene, filepath):
    scene.render.filepath = filepath
    bpy.ops.render.render(write_still=True)
    print(f"[BLENDER] Rendered -> {os.path.relpath(filepath, BASE_DIR)}")


# =============================================================================
# 1. HERO MODULAR PARTS (2B Calligraphic Silhouette + Crisp Hollow Diamond Head)
# =============================================================================
def build_hero_parts():
    # --- A. Hollow Diamond Head (256x256, centered cleanly, crisp razor-sharp frame) ---
    scene, _ = reset_scene(256, 256, ortho_scale=1.6, samples=28)
    chalk_mat = make_emissive_mat("DiamondChalk", (0.95, 0.97, 1.0, 1.0), strength=1.12)
    void_mat = make_emissive_mat("DiamondVoid", (0.016, 0.022, 0.042, 1.0), strength=1.0)
    ink_mat = make_ink_rim_mat("NeckInk", rim_power=0.32)

    # Outer diamond vertices (sleek vertical ratio 0.66 width x 1.08 height, crisp thinner border)
    outer_pts = [(0.0, 0.56), (0.36, 0.04), (0.0, -0.48), (-0.36, 0.04)]
    inner_pts = [(0.0, 0.42), (0.255, 0.04), (0.0, -0.34), (-0.255, 0.04)]

    # Build faceted diamond ring mesh (outer to inner quad strip)
    mesh = bpy.data.meshes.new("DiamondFrame")
    bm = bmesh.new()
    v_out = [bm.verts.new((x, y, 0.08)) for x, y in outer_pts]
    v_in = [bm.verts.new((x, y, 0.08)) for x, y in inner_pts]
    for i in range(4):
        ni = (i + 1) % 4
        bm.faces.new((v_out[i], v_out[ni], v_in[ni], v_in[i]))
    bm.to_mesh(mesh)
    bm.free()
    frame_obj = bpy.data.objects.new("DiamondFrame", mesh)
    scene.collection.objects.link(frame_obj)
    frame_obj.data.materials.append(chalk_mat)

    # Pure deep obsidian hollow interior plane slightly behind
    mesh_void = bpy.data.meshes.new("DiamondCore")
    bm2 = bmesh.new()
    vi2 = [bm2.verts.new((x, y, 0.02)) for x, y in inner_pts]
    bm2.faces.new(vi2)
    bm2.to_mesh(mesh_void)
    bm2.free()
    void_obj = bpy.data.objects.new("DiamondCore", mesh_void)
    scene.collection.objects.link(void_obj)
    void_obj.data.materials.append(void_mat)

    # Delicate inner highlight facet (gives sculptural jewel sharpness like reference 2B)
    inner_hi = [(0.0, 0.31), (0.175, 0.04), (0.0, -0.23), (-0.175, 0.04)]
    hi_curve = bpy.data.curves.new("InnerFacet", type="CURVE")
    hi_curve.dimensions = "3D"
    hi_curve.bevel_depth = 0.009
    sp = hi_curve.splines.new("POLY")
    sp.points.add(len(inner_hi) - 1)
    for i, (x, y) in enumerate(inner_hi):
        sp.points[i].co = (x, y, 0.10, 1.0)
    sp.use_cyclic_u = True
    hi_obj = bpy.data.objects.new("InnerFacet", hi_curve)
    scene.collection.objects.link(hi_obj)
    hi_obj.data.materials.append(make_emissive_mat("InnerFacetMat", (0.72, 0.78, 0.90, 1.0), 0.75))

    # Subtle calligraphic ink wisps drifting off bottom neck point
    create_tapered_tube(scene, "NeckWispL", [
        (-0.04, -0.44, -0.05, 0.032),
        (-0.14, -0.52, -0.05, 0.024),
        (-0.26, -0.56, -0.05, 0.008),
    ], ink_mat)
    create_tapered_tube(scene, "NeckWispR", [
        (0.05, -0.45, -0.05, 0.028),
        (0.16, -0.53, -0.05, 0.018),
        (0.24, -0.51, -0.05, 0.006),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_head_diamond.png"))

    # --- B. Torso (256x256, athletic fluid ink torso + curling shoulder ink tendrils from 2B ref) ---
    scene, _ = reset_scene(256, 256, ortho_scale=1.9, samples=28)
    ink_mat = make_ink_rim_mat("HeroTorsoInk", core_rgb=(0.028, 0.036, 0.060), rim_rgb=(0.95, 0.97, 1.0), rim_power=0.48)

    # Central sculpted spine/chest/waist silhouette
    create_tapered_tube(scene, "TorsoCore", [
        (0.0, -0.52, 0.0, 0.16),
        (0.01, -0.22, 0.0, 0.19),
        (0.0, 0.08, 0.0, 0.28),
        (0.0, 0.34, 0.0, 0.31),
        (0.0, 0.50, 0.0, 0.14),
    ], ink_mat, bevel_res=10)

    # Sculpted shoulder caps
    create_tapered_tube(scene, "ShoulderL", [
        (-0.08, 0.36, 0.02, 0.17),
        (-0.28, 0.32, 0.02, 0.15),
        (-0.36, 0.16, 0.0, 0.09),
    ], ink_mat, bevel_res=8)
    create_tapered_tube(scene, "ShoulderR", [
        (0.08, 0.36, 0.02, 0.17),
        (0.28, 0.32, 0.02, 0.15),
        (0.36, 0.16, 0.0, 0.09),
    ], ink_mat, bevel_res=8)

    # Iconic curling calligraphy shoulder ink tendrils (direct homage to 2B reference)
    create_tapered_tube(scene, "TendrilL1", [
        (-0.24, 0.36, -0.04, 0.075),
        (-0.44, 0.50, -0.04, 0.052),
        (-0.56, 0.66, -0.04, 0.026),
        (-0.46, 0.78, -0.04, 0.008),
    ], ink_mat)
    create_tapered_tube(scene, "TendrilL2", [
        (-0.30, 0.24, -0.06, 0.050),
        (-0.52, 0.26, -0.06, 0.032),
        (-0.64, 0.38, -0.06, 0.010),
    ], ink_mat)
    create_tapered_tube(scene, "TendrilR1", [
        (0.24, 0.36, -0.04, 0.068),
        (0.45, 0.48, -0.04, 0.044),
        (0.55, 0.62, -0.04, 0.014),
    ], ink_mat)
    # Waist ink ribbons
    create_tapered_tube(scene, "WaistWispL", [
        (-0.14, -0.34, -0.03, 0.055),
        (-0.28, -0.50, -0.03, 0.036),
        (-0.34, -0.66, -0.03, 0.010),
    ], ink_mat)
    create_tapered_tube(scene, "WaistWispR", [
        (0.14, -0.36, -0.03, 0.052),
        (0.26, -0.54, -0.03, 0.032),
        (0.32, -0.68, -0.03, 0.009),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_torso.png"))

    # --- C. Upper Arm (192x192, origin at top y=+0.52, pointing down) ---
    scene, _ = reset_scene(192, 192, ortho_scale=1.5, samples=24)
    ink_mat = make_ink_rim_mat("ArmUpInk", rim_power=0.35)
    create_tapered_tube(scene, "UpperArm", [
        (0.0, 0.44, 0.0, 0.145),
        (0.03, 0.12, 0.0, 0.115),
        (0.01, -0.24, 0.0, 0.095),
        (0.0, -0.46, 0.0, 0.082),
    ], ink_mat, bevel_res=8)
    create_tapered_tube(scene, "ArmWisp", [
        (-0.08, 0.24, -0.03, 0.045),
        (-0.20, 0.06, -0.03, 0.025),
        (-0.18, -0.14, -0.03, 0.008),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_arm_upper.png"))

    # --- D. Lower Arm + Calligraphic Claw/Ink Hand (192x192) ---
    scene, _ = reset_scene(192, 192, ortho_scale=1.5, samples=24)
    ink_mat = make_ink_rim_mat("ArmLoInk", rim_power=0.36)
    create_tapered_tube(scene, "Forearm", [
        (0.0, 0.46, 0.0, 0.095),
        (0.02, 0.14, 0.0, 0.085),
        (0.01, -0.16, 0.0, 0.068),
        (0.0, -0.34, 0.0, 0.082),
        (0.02, -0.52, 0.0, 0.024),
    ], ink_mat, bevel_res=8)
    # Expressive slender ink fingers
    create_tapered_tube(scene, "Finger1", [
        (0.04, -0.32, 0.02, 0.032),
        (0.14, -0.44, 0.02, 0.022),
        (0.16, -0.56, 0.02, 0.008),
    ], ink_mat)
    create_tapered_tube(scene, "Finger2", [
        (-0.04, -0.32, 0.02, 0.032),
        (-0.11, -0.46, 0.02, 0.020),
        (-0.09, -0.58, 0.02, 0.008),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_arm_lower.png"))

    # --- E. Upper Leg (192x192) ---
    scene, _ = reset_scene(192, 192, ortho_scale=1.6, samples=24)
    ink_mat = make_ink_rim_mat("LegUpInk", rim_power=0.35)
    create_tapered_tube(scene, "Thigh", [
        (0.0, 0.50, 0.0, 0.17),
        (0.04, 0.16, 0.0, 0.145),
        (0.02, -0.22, 0.0, 0.11),
        (0.0, -0.52, 0.0, 0.092),
    ], ink_mat, bevel_res=8)
    create_tapered_tube(scene, "KneeWisp", [
        (-0.08, -0.16, -0.03, 0.048),
        (-0.20, -0.36, -0.03, 0.028),
        (-0.24, -0.54, -0.03, 0.008),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_leg_upper.png"))

    # --- F. Lower Leg + Tapered Agile Ink Foot (192x192) ---
    scene, _ = reset_scene(192, 192, ortho_scale=1.6, samples=24)
    ink_mat = make_ink_rim_mat("LegLoInk", rim_power=0.36)
    create_tapered_tube(scene, "Shin", [
        (0.0, 0.52, 0.0, 0.105),
        (-0.03, 0.18, 0.0, 0.095),
        (-0.02, -0.18, 0.0, 0.068),
        (0.02, -0.44, 0.0, 0.048),
        (0.10, -0.58, 0.0, 0.016),
    ], ink_mat, bevel_res=8)
    create_tapered_tube(scene, "AnkleWisp", [
        (-0.05, -0.14, -0.03, 0.038),
        (-0.16, -0.34, -0.03, 0.020),
        (-0.22, -0.48, -0.03, 0.007),
    ], ink_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_leg_lower.png"))


# =============================================================================
# 2. CALLIGRAPHIC ATTACK SMEAR FRAMES & 2C BLUEPRINT EPURES
# =============================================================================
def build_smear_mesh(scene, name, radius_outer, radius_inner, angle_start_deg, angle_end_deg,
                     segments, mat, skew_y=1.0, notch_amp=0.0):
    """Builds a razor-sharp sculpted calligraphic crescent smear with clean UV for alpha/color fade."""
    mesh = bpy.data.meshes.new(name + "_mesh")
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    a0 = math.radians(angle_start_deg)
    a1 = math.radians(angle_end_deg)

    verts_out = []
    verts_in = []
    for i in range(segments + 1):
        t = i / segments
        ang = a0 + (a1 - a0) * t
        # Taper cleanly at both ends, widest around t=0.68 (kinetic whip!)
        thick_env = math.sin(math.pi * (t ** 0.78))
        r_out = radius_outer * (0.94 + 0.08 * math.sin(t * math.pi))
        notch = notch_amp * math.sin(t * 27.0) * (1.0 - t) * thick_env
        r_in = r_out - (radius_outer - radius_inner) * max(0.02, thick_env) + notch

        vo = bm.verts.new((math.cos(ang) * r_out, math.sin(ang) * r_out * skew_y, 0.05))
        vi = bm.verts.new((math.cos(ang) * r_in, math.sin(ang) * r_in * skew_y, 0.0))
        verts_out.append((vo, t))
        verts_in.append((vi, t))

    for i in range(segments):
        vo0, t0 = verts_out[i]
        vo1, t1 = verts_out[i + 1]
        vi1, _ = verts_in[i + 1]
        vi0, _ = verts_in[i]
        face = bm.faces.new((vo0, vo1, vi1, vi0))
        uvs = [(t0, 1.0), (t1, 1.0), (t1, 0.0), (t0, 0.0)]
        for loop, uv in zip(face.loops, uvs):
            loop[uv_layer].uv = uv

    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_smears_and_epures():
    # --- Smear 1: Swift horizontal sweeping arc (attack_1) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.6, samples=24)
    m_main = make_smear_mat("Smear1Main", (0.97, 0.98, 1.0), (0.34, 0.42, 0.58))
    m_sub = make_smear_mat("Smear1Sub", (0.76, 0.82, 0.94), (0.14, 0.18, 0.28))
    build_smear_mesh(scene, "Slash1Main", 1.14, 0.62, -82, 66, 64, m_main, skew_y=0.72, notch_amp=0.014)
    build_smear_mesh(scene, "Slash1Echo", 0.94, 0.83, -96, 52, 48, m_sub, skew_y=0.68, notch_amp=0.008)
    # Kinetic ink droplets trailing off tip
    drop_mat = make_emissive_mat("InkSpark", (0.94, 0.96, 1.0, 1.0), 1.05)
    for idx, (x, y, sx, sy, rot) in enumerate([
        (0.55, 0.78, 0.08, 0.018, 0.8),
        (0.76, 0.64, 0.05, 0.014, 0.5),
        (0.35, -0.78, 0.06, 0.015, -0.6),
    ]):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, location=(x, y, 0.06))
        d = bpy.context.active_object
        d.scale = (sx, sy, 0.01)
        d.rotation_euler = (0.0, 0.0, rot)
        d.data.materials.append(drop_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_slash_smear_1.png"))

    # --- Smear 2: Rising reverse cross-slash (attack_2) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.6, samples=24)
    m_main = make_smear_mat("Smear2Main", (0.97, 0.98, 1.0), (0.38, 0.45, 0.60))
    m_sub = make_smear_mat("Smear2Sub", (0.80, 0.85, 0.96), (0.15, 0.20, 0.32))
    build_smear_mesh(scene, "Slash2Main", 1.18, 0.60, 88, -72, 64, m_main, skew_y=0.80, notch_amp=0.016)
    build_smear_mesh(scene, "Slash2Inner", 0.90, 0.79, 104, -50, 48, m_sub, skew_y=0.76, notch_amp=0.008)
    render_to(scene, os.path.join(OUT_HERO, "hero_slash_smear_2.png"))

    # --- Smear 3: Heavy climax wide calligraphic arc (attack_3) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.8, samples=24)
    m_main = make_smear_mat("Smear3Main", (0.98, 0.99, 1.0), (0.45, 0.52, 0.68))
    m_gold = make_smear_mat("Smear3Accent", (0.92, 0.82, 0.54), (0.28, 0.24, 0.16))
    build_smear_mesh(scene, "Slash3Main", 1.28, 0.58, -112, 90, 72, m_main, skew_y=0.84, notch_amp=0.018)
    build_smear_mesh(scene, "Slash3Accent", 1.04, 0.92, -120, 76, 56, m_gold, skew_y=0.80, notch_amp=0.008)
    drop_mat = make_emissive_mat("Drop3", (0.96, 0.97, 1.0, 1.0), 1.1)
    for x, y, sx, sy, rot in [
        (0.20, 1.08, 0.11, 0.022, 1.25),
        (-0.08, 1.12, 0.07, 0.016, 1.55),
        (0.54, 0.95, 0.09, 0.018, 0.95),
        (0.84, -0.78, 0.07, 0.016, -0.75),
    ]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, location=(x, y, 0.06))
        d = bpy.context.active_object
        d.scale = (sx, sy, 0.01)
        d.rotation_euler = (0.0, 0.0, rot)
        d.data.materials.append(drop_mat)
    render_to(scene, os.path.join(OUT_HERO, "hero_slash_smear_3.png"))

    # --- Pogo Down Smear (downward sweeping crescent underneath hero) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.5, samples=24)
    m_pogo = make_smear_mat("SmearPogo", (0.97, 0.98, 1.0), (0.36, 0.44, 0.58))
    build_smear_mesh(scene, "SlashPogo", 1.10, 0.66, -162, -18, 64, m_pogo, skew_y=0.72, notch_amp=0.012)
    render_to(scene, os.path.join(OUT_HERO, "hero_pogo_smear.png"))

    # --- 2C Evolutionary Algebra Epure (Compass Arcs + Sharp [ ] Brackets, pure HD transparent) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.6, samples=24)
    chalk_thin = make_emissive_mat("EpureChalk", (0.95, 0.97, 1.0, 1.0), 1.05)
    gold_thin = make_emissive_mat("EpureGold", (0.90, 0.78, 0.48, 1.0), 1.05)

    def add_poly_line(name, pts, width, mat, cyclic=False):
        cd = bpy.data.curves.new(name + "_c", type="CURVE")
        cd.dimensions = "3D"
        cd.bevel_depth = width
        cd.bevel_resolution = 4
        sp = cd.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for i, (x, y) in enumerate(pts):
            sp.points[i].co = (x, y, 0.0, 1.0)
        sp.use_cyclic_u = cyclic
        ob = bpy.data.objects.new(name, cd)
        scene.collection.objects.link(ob)
        ob.data.materials.append(mat)

    # Wide calligraphic brackets [  ]
    add_poly_line("BracketL", [(-0.70, 0.68), (-0.92, 0.68), (-0.92, -0.68), (-0.70, -0.68)], 0.018, chalk_thin)
    add_poly_line("BracketR", [(0.70, 0.68), (0.92, 0.68), (0.92, -0.68), (0.70, -0.68)], 0.018, chalk_thin)

    # Fine compass arc (upper & lower partial drafting arcs)
    arc1 = [(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * 1.08) for a in range(25, 156, 5)]
    arc2 = [(math.cos(math.radians(a)) * 1.08, math.sin(math.radians(a)) * 1.08) for a in range(-155, -24, 5)]
    add_poly_line("CompassArcTop", arc1, 0.008, gold_thin)
    add_poly_line("CompassArcBot", arc2, 0.008, gold_thin)

    # Fine axis chord & balance ticks
    add_poly_line("BalanceChord", [(-1.16, 0.0), (-0.96, 0.0)], 0.010, gold_thin)
    add_poly_line("BalanceChordR", [(0.96, 0.0), (1.16, 0.0)], 0.010, gold_thin)
    for ang_deg in (45, 90, 135, -45, -90, -135):
        a = math.radians(ang_deg)
        add_poly_line(f"Tick_{ang_deg}", [
            (math.cos(a) * 1.02, math.sin(a) * 1.02),
            (math.cos(a) * 1.14, math.sin(a) * 1.14),
        ], 0.007, chalk_thin)
    render_to(scene, os.path.join(OUT_EPURES, "epure_algebra_action.png"))

    # --- Parry Aperture Ring (3A) ---
    scene, _ = reset_scene(384, 384, ortho_scale=2.5, samples=24)
    chalk_thin = make_emissive_mat("ParryChalk", (0.96, 0.97, 1.0, 1.0), 1.12)
    gold_thin = make_emissive_mat("ParryGold", (0.91, 0.79, 0.50, 1.0), 1.10)
    ring_out = [(math.cos(math.radians(a)) * 0.94, math.sin(math.radians(a)) * 0.94) for a in range(0, 360, 6)]
    ring_in = [(math.cos(math.radians(a)) * 0.78, math.sin(math.radians(a)) * 0.78) for a in range(0, 360, 8)]

    def add_line(name, pts, w, mat, cyclic=False):
        cd = bpy.data.curves.new(name + "_c", type="CURVE")
        cd.dimensions = "3D"
        cd.bevel_depth = w
        sp = cd.splines.new("POLY")
        sp.points.add(len(pts) - 1)
        for i, (x, y) in enumerate(pts):
            sp.points[i].co = (x, y, 0.0, 1.0)
        sp.use_cyclic_u = cyclic
        ob = bpy.data.objects.new(name, cd)
        scene.collection.objects.link(ob)
        ob.data.materials.append(mat)

    add_line("RingOut", ring_out, 0.016, chalk_thin, cyclic=True)
    add_line("RingIn", ring_in, 0.008, gold_thin, cyclic=True)
    # 4 cardinal diamond ticks
    for a_deg in (0, 90, 180, 270):
        a = math.radians(a_deg)
        add_line(f"Card_{a_deg}", [
            (math.cos(a) * 0.72, math.sin(a) * 0.72),
            (math.cos(a) * 1.08, math.sin(a) * 1.08),
        ], 0.016, gold_thin)
    render_to(scene, os.path.join(OUT_EPURES, "epure_parry_guard.png"))


# =============================================================================
# 3. SCULPTED OBSIDIAN/CHALK 16-TILE TILESET (512x512 -> 4x4 @ 128x128)
# =============================================================================
def build_tileset():
    # Single 4x4 orthographic camera covering X in [-2, 2], Y in [-2, 2]
    # Each tile occupies a 1.0 x 1.0 Blender unit cell -> exact 128x128 px!
    scene, _ = reset_scene(512, 512, ortho_scale=4.0, samples=32)
    add_key_lights(scene, top_energy=2.8, rim_energy=1.6)

    mat_obs = make_obsidian_slab_mat("TileObsidian")
    mat_obs_dark = make_emissive_mat("TileObsDark", (0.024, 0.032, 0.056, 1.0), 1.0)
    mat_seam = make_emissive_mat("TileSeam", (0.12, 0.16, 0.25, 1.0), 1.0)
    mat_chalk = make_emissive_mat("TileChalkEdge", (0.94, 0.96, 0.99, 1.0), 1.08)
    mat_chalk_soft = make_emissive_mat("TileChalkSoft", (0.52, 0.59, 0.72, 1.0), 0.95)
    mat_gold_notch = make_emissive_mat("TileGoldNotch", (0.86, 0.74, 0.46, 1.0), 1.0)

    def cell_center(col, row):
        # col 0..3 left->right, row 0..3 top->bottom
        cx = -1.5 + col * 1.0
        cy = 1.5 - row * 1.0
        return cx, cy

    def add_beveled_box(name, cx, cy, w, h, d, mat, bevel=0.035, z_off=0.0):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy, z_off))
        ob = bpy.context.active_object
        ob.name = name
        ob.scale = (w, h, d)
        bpy.ops.object.transform_apply(scale=True)
        if bevel > 0.0:
            mod = ob.modifiers.new("Bevel", "BEVEL")
            mod.width = bevel
            mod.segments = 2
        ob.data.materials.append(mat)
        return ob

    def add_strip(name, cx, cy, w, h, mat, z=0.22):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy, z))
        ob = bpy.context.active_object
        ob.name = name
        ob.scale = (w, h, 0.06)
        bpy.ops.object.transform_apply(scale=True)
        ob.data.materials.append(mat)
        return ob

    # --- ROW 0: Ground top-left, top-mid, top-right, cracked top-mid ---
    for col in range(4):
        cx, cy = cell_center(col, 0)
        # Main obsidian sculpted block (fills exact 1.0x1.0 tile cleanly for seamless tiling)
        add_beveled_box(f"GndBody_{col}", cx, cy, 1.002, 1.002, 0.36, mat_obs, bevel=0.025)
        # Sculpted horizontal architectural inset seam
        add_strip(f"GndSeam_{col}", cx, cy + 0.16, 0.94, 0.018, mat_seam, z=0.20)
        add_strip(f"GndSub_{col}", cx, cy - 0.18, 0.88, 0.014, mat_seam, z=0.20)
        # Crisp bright white chalk top edge lip (with subtle soft under-bevel)
        if col == 3:
            # Cracked / architectural notch tile: split chalk lip with subtle recessed notch
            add_strip("GndChalk3A", cx - 0.28, cy + 0.455, 0.44, 0.072, mat_chalk, z=0.24)
            add_strip("GndChalk3B", cx + 0.24, cy + 0.455, 0.52, 0.072, mat_chalk, z=0.24)
            add_strip("GndNotch3", cx - 0.04, cy + 0.41, 0.08, 0.045, mat_gold_notch, z=0.23)
        else:
            add_strip(f"GndChalk_{col}", cx, cy + 0.458, 1.002, 0.078, mat_chalk, z=0.24)
            add_strip(f"GndUnder_{col}", cx, cy + 0.395, 0.99, 0.032, mat_chalk_soft, z=0.22)
        # Fine graduation ticks along top floor (subtle mathematical drafting identity!)
        for tx in (-0.30, 0.0, 0.30):
            add_strip(f"Tick_{col}_{tx}", cx + tx, cy + 0.33, 0.018, 0.085, mat_chalk_soft, z=0.21)

        if col == 0:  # Left corner vertical chalk edge
            add_strip("CornerL", cx - 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            add_strip("CornerLSub", cx - 0.40, cy, 0.028, 0.98, mat_chalk_soft, z=0.22)
        elif col == 2:  # Right corner vertical chalk edge
            add_strip("CornerR", cx + 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            add_strip("CornerRSub", cx + 0.40, cy, 0.028, 0.98, mat_chalk_soft, z=0.22)

    # --- ROW 1: Left wall, Solid fill, Right wall, Wall-jump grip accent ---
    for col in range(4):
        cx, cy = cell_center(col, 1)
        add_beveled_box(f"WallBody_{col}", cx, cy, 1.002, 1.002, 0.34, mat_obs if col != 1 else mat_obs_dark, bevel=0.015)
        if col == 0:  # Left wall-jump face
            add_strip("WallLChalk", cx - 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            add_strip("WallLSub", cx - 0.395, cy, 0.026, 0.98, mat_chalk_soft, z=0.22)
            for ty in (-0.30, 0.0, 0.30):
                add_strip(f"GripL_{ty}", cx - 0.30, cy + ty, 0.14, 0.024, mat_chalk_soft, z=0.22)
        elif col == 1:  # Deep solid fill with subtle engraved relief grid
            add_strip("FillH", cx, cy, 0.96, 0.016, mat_seam, z=0.19)
            add_strip("FillV", cx, cy, 0.016, 0.96, mat_seam, z=0.19)
        elif col == 2:  # Right wall-jump face
            add_strip("WallRChalk", cx + 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            add_strip("WallRSub", cx + 0.395, cy, 0.026, 0.98, mat_chalk_soft, z=0.22)
            for ty in (-0.30, 0.0, 0.30):
                add_strip(f"GripR_{ty}", cx + 0.30, cy + ty, 0.14, 0.024, mat_chalk_soft, z=0.22)
        elif col == 3:  # Reinforced wall-jump grip slab (both sides grip-accented with pale gold notch)
            add_strip("WallGripL", cx - 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            add_strip("WallGripR", cx + 0.462, cy, 0.072, 1.002, mat_chalk, z=0.24)
            for ty in (-0.25, 0.0, 0.25):
                add_strip(f"GoldGrip_{ty}", cx, cy + ty, 0.48, 0.028, mat_gold_notch, z=0.22)

    # --- ROW 2: Thin sculpted floating platforms (left cap, mid, right cap, standalone plinth) ---
    for col in range(4):
        cx, cy = cell_center(col, 2)
        # Sleek beveled upper floating slab (height 0.40 centered near top of cell so hitbox aligns cleanly!)
        slab_y = cy + 0.28
        if col == 0:  # Left cap
            add_beveled_box("PlatL", cx + 0.04, slab_y, 0.92, 0.38, 0.32, mat_obs, bevel=0.04)
            add_strip("PlatLTop", cx + 0.03, cy + 0.46, 0.94, 0.076, mat_chalk, z=0.24)
            add_strip("PlatLEnd", cx - 0.41, slab_y + 0.04, 0.055, 0.34, mat_chalk_soft, z=0.22)
        elif col == 1:  # Middle segment
            add_beveled_box("PlatM", cx, slab_y, 1.002, 0.38, 0.32, mat_obs, bevel=0.02)
            add_strip("PlatMTop", cx, cy + 0.46, 1.002, 0.076, mat_chalk, z=0.24)
            add_strip("PlatMUnder", cx, cy + 0.12, 0.96, 0.026, mat_chalk_soft, z=0.21)
            add_strip("PlatMTick", cx, cy + 0.33, 0.022, 0.12, mat_gold_notch, z=0.22)
        elif col == 2:  # Right cap
            add_beveled_box("PlatR", cx - 0.04, slab_y, 0.92, 0.38, 0.32, mat_obs, bevel=0.04)
            add_strip("PlatRTop", cx - 0.03, cy + 0.46, 0.94, 0.076, mat_chalk, z=0.24)
            add_strip("PlatREnd", cx + 0.41, slab_y + 0.04, 0.055, 0.34, mat_chalk_soft, z=0.22)
        elif col == 3:  # Standalone plinth
            add_beveled_box("PlatSolo", cx, slab_y, 0.88, 0.40, 0.32, mat_obs, bevel=0.045)
            add_strip("PlatSoloTop", cx, cy + 0.46, 0.88, 0.078, mat_chalk, z=0.24)
            add_strip("PlatSoloMid", cx, cy + 0.27, 0.56, 0.026, mat_gold_notch, z=0.22)

    # --- ROW 3: Dark monolith pillar, Pillar capital, 45° ramp up-right, 45° ramp down-right ---
    # (0,3) Fluted obsidian pillar shaft
    cx, cy = cell_center(0, 3)
    add_beveled_box("PillarShaft", cx, cy, 0.62, 1.002, 0.30, mat_obs_dark, bevel=0.03)
    add_strip("PillarFluteL", cx - 0.28, cy, 0.034, 1.002, mat_chalk_soft, z=0.20)
    add_strip("PillarFluteR", cx + 0.28, cy, 0.034, 1.002, mat_chalk_soft, z=0.20)
    add_strip("PillarFluteM", cx, cy, 0.020, 1.002, mat_seam, z=0.20)

    # (1,3) Pillar capital crown
    cx, cy = cell_center(1, 3)
    add_beveled_box("PillarCapTop", cx, cy + 0.30, 0.94, 0.36, 0.32, mat_obs, bevel=0.035)
    add_beveled_box("PillarCapBase", cx, cy - 0.18, 0.64, 0.64, 0.28, mat_obs_dark, bevel=0.025)
    add_strip("PillarCapEdge", cx, cy + 0.46, 0.94, 0.075, mat_chalk, z=0.24)
    add_strip("PillarCapAccent", cx, cy + 0.14, 0.72, 0.028, mat_gold_notch, z=0.22)

    # (2,3) 45° ramp ascending left -> right
    cx, cy = cell_center(2, 3)
    mesh_r1 = bpy.data.meshes.new("RampUp")
    bm = bmesh.new()
    pts_front = [(-0.5, -0.5, 0.18), (0.5, -0.5, 0.18), (0.5, 0.5, 0.18)]
    pts_back = [(-0.5, -0.5, -0.18), (0.5, -0.5, -0.18), (0.5, 0.5, -0.18)]
    vf = [bm.verts.new((cx + x, cy + y, z)) for x, y, z in pts_front]
    vb = [bm.verts.new((cx + x, cy + y, z)) for x, y, z in pts_back]
    bm.faces.new(vf)
    bm.faces.new(list(reversed(vb)))
    for i in range(3):
        ni = (i + 1) % 3
        bm.faces.new((vf[i], vb[i], vb[ni], vf[ni]))
    bm.to_mesh(mesh_r1)
    bm.free()
    r1_obj = bpy.data.objects.new("RampUp", mesh_r1)
    scene.collection.objects.link(r1_obj)
    r1_obj.data.materials.append(mat_obs)
    # Diagonal bright chalk top edge (kept strictly inside cell boundary so zero 1px bleed into Row 2!)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy - 0.02, 0.23))
    e1 = bpy.context.active_object
    e1.scale = (1.26, 0.072, 0.06)
    e1.rotation_euler = (0.0, 0.0, math.radians(45))
    e1.data.materials.append(mat_chalk)

    # (3,3) 45° ramp descending left -> right
    cx, cy = cell_center(3, 3)
    mesh_r2 = bpy.data.meshes.new("RampDown")
    bm = bmesh.new()
    pts_front = [(-0.5, -0.5, 0.18), (0.5, -0.5, 0.18), (-0.5, 0.5, 0.18)]
    pts_back = [(-0.5, -0.5, -0.18), (0.5, -0.5, -0.18), (-0.5, 0.5, -0.18)]
    vf = [bm.verts.new((cx + x, cy + y, z)) for x, y, z in pts_front]
    vb = [bm.verts.new((cx + x, cy + y, z)) for x, y, z in pts_back]
    bm.faces.new(vf)
    bm.faces.new(list(reversed(vb)))
    for i in range(3):
        ni = (i + 1) % 3
        bm.faces.new((vf[i], vb[i], vb[ni], vf[ni]))
    bm.to_mesh(mesh_r2)
    bm.free()
    r2_obj = bpy.data.objects.new("RampDown", mesh_r2)
    scene.collection.objects.link(r2_obj)
    r2_obj.data.materials.append(mat_obs)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(cx, cy - 0.02, 0.23))
    e2 = bpy.context.active_object
    e2.scale = (1.26, 0.072, 0.06)
    e2.rotation_euler = (0.0, 0.0, math.radians(-45))
    e2.data.materials.append(mat_chalk)

    render_to(scene, os.path.join(OUT_TILESET, "tileset_obsidian_chalk.png"))


# =============================================================================
# 4. NAKED GIANT SERIF MATH GLYPHS (ZERO BOXES, ZERO FRAMES, STIX TWO MATH!)
# =============================================================================
def build_naked_glyphs():
    glyph_specs = [
        # (filename, char, font_path, tint_rgb, side_rgb, extrude, bevel)
        ("glyph_equals.png", "=", FONT_MATH, (0.95, 0.97, 1.0), (0.24, 0.30, 0.44), 0.10, 0.018),
        ("glyph_plus.png", "+", FONT_MATH, (0.95, 0.97, 1.0), (0.24, 0.30, 0.44), 0.09, 0.016),
        ("glyph_minus.png", "\u2212", FONT_MATH, (0.95, 0.97, 1.0), (0.24, 0.30, 0.44), 0.09, 0.016),
        ("glyph_minus_gold.png", "\u2212", FONT_MATH, (0.94, 0.82, 0.52), (0.42, 0.34, 0.18), 0.09, 0.018),
        ("glyph_x.png", "x", FONT_BOLD_ITALIC, (0.95, 0.97, 1.0), (0.24, 0.30, 0.44), 0.09, 0.015),
        ("glyph_a.png", "a", FONT_BOLD_ITALIC, (0.94, 0.82, 0.52), (0.40, 0.32, 0.18), 0.09, 0.015),
        ("glyph_2.png", "2", FONT_MATH, (0.94, 0.82, 0.52), (0.38, 0.30, 0.17), 0.09, 0.016),
        ("glyph_0.png", "0", FONT_MATH, (0.98, 0.96, 0.90), (0.78, 0.68, 0.42), 0.11, 0.022),
    ]

    for fname, ch, font_path, tint, side_tint, extrude, bevel in glyph_specs:
        scene, _ = reset_scene(384, 384, ortho_scale=1.9, samples=28)
        mat = make_glyph_face_mat(f"Mat_{fname}", tint=tint, side_tint=side_tint)

        font_curve = bpy.data.curves.new(type="FONT", name=f"Glyph_{fname}")
        font_curve.body = ch
        font_curve.font = bpy.data.fonts.load(font_path)
        font_curve.size = 1.85
        font_curve.extrude = extrude
        font_curve.bevel_depth = bevel
        font_curve.bevel_resolution = 4
        font_curve.align_x = "CENTER"
        font_curve.align_y = "CENTER"

        obj = bpy.data.objects.new(f"Glyph_{fname}", font_curve)
        scene.collection.objects.link(obj)
        obj.data.materials.append(mat)

        # Convert to mesh to measure exact bounding box and center perfectly at (0,0)
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.convert(target="MESH")
        obj = bpy.context.active_object

        # Compute exact bbox center & scale to fit cleanly inside 76% of the frame (generous padding, zero clipping)
        deps = bpy.context.evaluated_depsgraph_get()
        eval_obj = obj.evaluated_get(deps)
        coords = [eval_obj.matrix_world @ Vector(b) for b in eval_obj.bound_box]
        min_x = min(c.x for c in coords)
        max_x = max(c.x for c in coords)
        min_y = min(c.y for c in coords)
        max_y = max(c.y for c in coords)
        cx = (min_x + max_x) * 0.5
        cy = (min_y + max_y) * 0.5
        w = max(0.001, max_x - min_x)
        h = max(0.001, max_y - min_y)
        target_max = 1.38
        scale_f = target_max / max(w, h)
        obj.location = (-cx * scale_f, -cy * scale_f, 0.0)
        obj.scale = (scale_f, scale_f, 1.0)
        # Slight dramatic 3D tilt (5 deg) so extruded bevel depth glints cleanly in orthographic view!
        obj.rotation_euler = (math.radians(-6.0), math.radians(5.0), 0.0)

        render_to(scene, os.path.join(OUT_GLYPHS, fname))

    # --- Single Sculpted Beveled Bar for '=' Sweep Blades & Construction '=' ---
    scene, _ = reset_scene(512, 128, ortho_scale=3.2, samples=24)
    mat_bar = make_glyph_face_mat("MatEqualsBar", tint=(0.96, 0.98, 1.0), side_tint=(0.45, 0.52, 0.66))
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.0, 0.0))
    bar = bpy.context.active_object
    bar.scale = (2.88, 0.22, 0.14)
    bpy.ops.object.transform_apply(scale=True)
    mod = bar.modifiers.new("Bevel", "BEVEL")
    mod.width = 0.038
    mod.segments = 3
    bar.data.materials.append(mat_bar)
    bar.rotation_euler = (math.radians(-8.0), 0.0, 0.0)
    render_to(scene, os.path.join(OUT_GLYPHS, "glyph_equals_bar.png"))


if __name__ == "__main__":
    print("=== STARTING BLENDER 5.3.0 HEADLESS HD ASSET PIPELINE ===")
    build_hero_parts()
    build_smears_and_epures()
    build_tileset()
    build_naked_glyphs()
    print("=== BLENDER PIPELINE COMPLETE ===")
