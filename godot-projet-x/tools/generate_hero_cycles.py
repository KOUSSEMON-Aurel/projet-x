"""
Projet X V1.2 — Générateur 3D->2D du Héros « L'Inconnu » — FORME 2B PURE (Blender 5.3.0 Cycles).
Modèle strictement fidèle à docs/assets-incoming/ref_hero_2b_pure.jpg :
  - Silhouette athlétique 100 % encre noire liquide fluide avec reflets spéculaires et fin contour blanc craie (#F2F5FA)
  - Tête en losange blanc CREUX lumineux (◇) flottant proprement au-dessus des épaules
  - Volutes/mèches d'encre calligraphique animées autour des épaules, bras et jambes + gouttes d'encre détachées
  - Combat 100 % à MAINS NUES projetant de larges croissants d'encre blanche pure (ZÉRO cape, ZÉRO capuche, ZÉRO épée, ZÉRO ligne 2C)
  - 12 animations (59 frames 256x256 RGBA) — pieds verrouillés à la pixel exacte (128, 224) !
"""

import bpy
import bmesh
import math
import os
import time
from mathutils import Vector, Euler

OUT_DIR = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero_sheet_raw"
UP_CRESCENT_PATH = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero/hero_2b_crescent_up.png"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(os.path.dirname(UP_CRESCENT_PATH), exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_cycles_ortho():
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.cycles.diffuse_bounces = 1
    scene.cycles.glossy_bounces = 1
    scene.cycles.transparent_max_bounces = 6

    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    world = bpy.data.worlds.new("HeroWorld2B")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.008, 0.012, 0.020, 1.0)
        bg.inputs[1].default_value = 0.22

    # Ortho scale = 3.55 -> 256 px = 3.55 units -> 1 unit = 72.1127 px
    # Pivot pieds Z = 0 à 32 px du bas -> y = 224 px exactement -> cam_z = 3.55/2 - 32/72.1127 = 1.3312 !
    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 3.55
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    bpy.context.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, -7.0, 1.331)
    cam_obj.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    scene.camera = cam_obj

    def add_light(name, loc, rot_deg, energy, color, size=2.2):
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = energy
        ld.color = color
        ld.size = size
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = tuple(math.radians(a) for a in rot_deg)

    # Studio rim lighting for glossy liquid-ink musculature (fidèle à ref_hero_2b_pure.jpg)
    add_light("KeyTopFront", (-2.2, -3.6, 3.8), (50, 0, -28), 210.0, (0.90, 0.94, 1.0), 1.9)
    add_light("RimFrontRight", (3.2, -2.0, 2.3), (62, 0, 50), 190.0, (0.96, 0.98, 1.0), 1.6)
    add_light("BackRimCool", (-2.4, 2.4, 2.4), (116, 0, -40), 220.0, (0.86, 0.92, 1.0), 2.4)


def make_liquid_ink_mat(name="HeroLiquidInk2B", rim_pos0=0.64, rim_pos1=0.84, rim_strength=1.45):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")

    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (0.008, 0.011, 0.020, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.42
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.42
    if "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = 0.34
    if "Coat Roughness" in bsdf.inputs:
        bsdf.inputs["Coat Roughness"].default_value = 0.28

    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.95, 0.97, 1.0, 1.0)
    emit.inputs["Strength"].default_value = rim_strength

    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.24
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = rim_pos0
    ramp.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ramp.color_ramp.elements[1].position = rim_pos1
    ramp.color_ramp.elements[1].color = (1.0, 1.0, 1.0, 1.0)

    nt.links.new(lw.outputs["Facing"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], mix.inputs["Fac"])
    nt.links.new(bsdf.outputs["BSDF"], mix.inputs[1])
    nt.links.new(emit.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat


def make_pure_chalk_mat(name="PureChalk2B", strength=2.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.96, 0.98, 1.0, 1.0)
    emit.inputs["Strength"].default_value = strength
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_crescent_mat(name="InkCrescentWhite", strength=1.85, alpha=0.98):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    emit = nt.nodes.new("ShaderNodeEmission")
    emit.inputs["Color"].default_value = (0.96, 0.98, 1.0, 1.0)
    emit.inputs["Strength"].default_value = strength

    uv = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp_u = nt.nodes.new("ShaderNodeValToRGB")
    ramp_u.color_ramp.elements[0].position = 0.0
    ramp_u.color_ramp.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    e1 = ramp_u.color_ramp.elements.new(0.28)
    e1.color = (alpha * 0.88, alpha * 0.88, alpha * 0.88, 1.0)
    ramp_u.color_ramp.elements[-1].position = 0.88
    ramp_u.color_ramp.elements[-1].color = (alpha, alpha, alpha, 1.0)

    nt.links.new(uv.outputs["UV"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["X"], ramp_u.inputs["Fac"])
    nt.links.new(ramp_u.outputs["Color"], mix.inputs["Fac"])
    nt.links.new(transp.outputs["BSDF"], mix.inputs[1])
    nt.links.new(emit.outputs["Emission"], mix.inputs[2])
    nt.links.new(mix.outputs["Shader"], out.inputs["Surface"])
    return mat


# -----------------------------------------------------------------------------
# ANATOMIE ATHLÉTIQUE 2B PURE (ENCRE NOIRE LIQUIDE, MAINS NUES, LOSANGE CREUX)
# -----------------------------------------------------------------------------

def make_sculpted_limb(name, length, r_top, r_mid, r_bot, mat, parent=None, loc=(0, 0, 0)):
    bm = bmesh.new()
    segs = 14
    rings = 9
    verts_rings = []
    for j in range(rings + 1):
        v = j / rings
        z = -v * length
        # Smooth organic muscular taper (deltoid/bicep or quad/calf contour)
        if v < 0.45:
            t = v / 0.45
            r = r_top * (1.0 - t) + r_mid * t
        else:
            t = (v - 0.45) / 0.55
            r = r_mid * (1.0 - t) + r_bot * t
        ring = []
        for i in range(segs):
            ang = i * 2.0 * math.pi / segs
            ring.append(bm.verts.new((math.cos(ang) * r, math.sin(ang) * r * 0.86, z)))
        verts_rings.append(ring)
    for j in range(rings):
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((verts_rings[j][i], verts_rings[j][ni], verts_rings[j + 1][ni], verts_rings[j + 1][i]))
    bm.faces.new(list(reversed(verts_rings[0])))
    bm.faces.new(verts_rings[-1])
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if parent:
        obj.parent = parent
    obj.location = loc
    return obj


def make_bare_ink_hand(name, mat, parent, loc):
    # Martial bare hand with sculpted ink claw-fingers (ZÉRO épée !)
    bm = bmesh.new()
    # Palm
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.056)
    for v in bm.verts:
        v.co.x *= 1.20
        v.co.y *= 0.68
        v.co.z *= 1.15
        v.co.z -= 0.04
    # 3 expressive curved martial finger wisps
    for fi, (ox, oy, oz, ln, ang) in enumerate([
        (0.035, -0.025, -0.085, 0.085, 0.25),
        (0.048, 0.000, -0.092, 0.098, 0.12),
        (0.025, 0.024, -0.082, 0.078, 0.30),
    ]):
        base = Vector((ox, oy, oz))
        tip = base + Vector((math.sin(ang) * ln, 0.0, -math.cos(ang) * ln))
        mid = (base + tip) * 0.5 + Vector((0.015, 0.0, 0.0))
        r0, r1, r2 = 0.019, 0.014, 0.004
        segs = 6
        rings = []
        for pt, rr in [(base, r0), (mid, r1), (tip, r2)]:
            rg = []
            for k in range(segs):
                a = k * 2.0 * math.pi / segs
                rg.append(bm.verts.new((pt.x + math.cos(a) * rr, pt.y + math.sin(a) * rr, pt.z)))
            rings.append(rg)
        for rj in range(2):
            for k in range(segs):
                nk = (k + 1) % segs
                bm.faces.new((rings[rj][k], rings[rj][nk], rings[rj + 1][nk], rings[rj + 1][k]))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.parent = parent
    obj.location = loc
    return obj


def make_agile_ink_foot(name, mat, parent, loc):
    # Sleek agile bare liquid-ink foot (no heavy boot!)
    bm = bmesh.new()
    pts = [
        (-0.06, 0.0, 0.055),
        (0.05, 0.0, 0.052),
        (0.18, 0.0, 0.004),
        (-0.06, 0.0, 0.0),
    ]
    hy = 0.048
    fv = [bm.verts.new((x, -hy, z)) for (x, _, z) in pts]
    bv = [bm.verts.new((x, hy, z)) for (x, _, z) in pts]
    bm.faces.new(fv)
    bm.faces.new(list(reversed(bv)))
    for i in range(4):
        ni = (i + 1) % 4
        bm.faces.new((fv[i], bv[i], bv[ni], fv[ni]))
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.012, segments=2, affect="EDGES")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.parent = parent
    obj.location = loc
    return obj


def make_athletic_torso_2b(mat, parent):
    bm = bmesh.new()
    # Athletic sculpted V-tapered ink torso (pelvis -> narrow waist -> broad chest/lats -> ink neck wisp)
    profile = [
        (0.00, 0.132, 0.105),
        (0.12, 0.112, 0.094),
        (0.26, 0.128, 0.105),
        (0.44, 0.188, 0.132),
        (0.56, 0.210, 0.140),
        (0.64, 0.150, 0.105),
        (0.71, 0.070, 0.062),
    ]
    segs = 18
    rings = []
    for z, rx, ry in profile:
        ring = []
        for i in range(segs):
            a = i * 2.0 * math.pi / segs
            # Slight chest projection forward (+X)
            chest = 0.026 * max(0.0, math.cos(a)) * math.sin(min(1.0, z / 0.68) * math.pi)
            ring.append(bm.verts.new((math.cos(a) * rx + chest, math.sin(a) * ry, z)))
        rings.append(ring)
    for j in range(len(rings) - 1):
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((rings[j][i], rings[j][ni], rings[j + 1][ni], rings[j + 1][i]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])

    # Sculpted deltoid shoulder caps for bold athletic silhouette
    for sy in (-0.155, 0.155):
        res = bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.105)
        for v in res["verts"]:
            v.co.x *= 1.05
            v.co.y *= 0.85
            v.co.z *= 0.95
            v.co += Vector((0.0, sy, 0.56))

    mesh = bpy.data.meshes.new("Torso2B")
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new("Torso2B", mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    obj.parent = parent
    return obj


def make_hollow_diamond_head(chalk_mat, parent):
    """Vrai losange blanc CREUX lumineux (◇) flottant proprement au-dessus des épaules — ZERO capuche !"""
    holder = bpy.data.objects.new("HollowDiamondHead", None)
    bpy.context.collection.objects.link(holder)
    holder.parent = parent
    holder.location = (0.04, 0.0, 0.80)

    # 4 outer & 4 inner diamond vertices in XZ plane (facing camera cleanly with crisp hollow center!)
    bm = bmesh.new()
    # Slightly angled 3/4 towards facing (+X) for iconic ref_hero_2b_pure.jpg diamond read
    h_out, w_out = 0.225, 0.135
    h_in, w_in = 0.122, 0.062
    depth = 0.032

    outer = [(0.0, 0.0, h_out), (w_out, 0.0, 0.0), (0.0, 0.0, -h_out), (-w_out, 0.0, 0.0)]
    inner = [(0.0, 0.0, h_in), (w_in, 0.0, 0.0), (0.0, 0.0, -h_in), (-w_in, 0.0, 0.0)]

    fo = [bm.verts.new((x, -depth, z)) for (x, _, z) in outer]
    fi = [bm.verts.new((x, -depth, z)) for (x, _, z) in inner]
    bo = [bm.verts.new((x, depth, z)) for (x, _, z) in outer]
    bi = [bm.verts.new((x, depth, z)) for (x, _, z) in inner]

    for i in range(4):
        ni = (i + 1) % 4
        # Front face ring
        bm.faces.new((fo[i], fo[ni], fi[ni], fi[i]))
        # Back face ring
        bm.faces.new((bo[ni], bo[i], bi[i], bi[ni]))
        # Outer rim
        bm.faces.new((fo[i], bo[i], bo[ni], fo[ni]))
        # Inner hollow rim
        bm.faces.new((fi[ni], bi[ni], bi[i], fi[i]))

    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.006, segments=1, affect="EDGES")
    mesh = bpy.data.meshes.new("HollowDiamondMesh")
    bm.to_mesh(mesh)
    bm.free()

    diamond = bpy.data.objects.new("HollowDiamondFrame", mesh)
    bpy.context.collection.objects.link(diamond)
    diamond.data.materials.append(chalk_mat)
    diamond.parent = holder
    # Slight 3/4 tilt so the diamond feels 3D while keeping the hollow center 100% open & sharp
    diamond.rotation_euler = (0.0, 0.0, math.radians(-14.0))
    return holder


# -----------------------------------------------------------------------------
# VOLUTES / MÈCHES D'ENCRE CALLIGRAPHIQUE 3D + GOUTTES + TRAÎNÉES DASH
# -----------------------------------------------------------------------------

def make_ink_tendril_tube(name, pts, radii, mat):
    bm = bmesh.new()
    segs = 8
    rings = []
    n = len(pts)
    for j in range(n):
        p = Vector(pts[j])
        if j == 0:
            tang = (Vector(pts[1]) - p).normalized()
        elif j == n - 1:
            tang = (p - Vector(pts[j - 1])).normalized()
        else:
            tang = (Vector(pts[j + 1]) - Vector(pts[j - 1])).normalized()
        # Orthonormal frame
        up = Vector((0.0, 1.0, 0.0))
        if abs(tang.dot(up)) > 0.92:
            up = Vector((0.0, 0.0, 1.0))
        side = tang.cross(up).normalized()
        norm = side.cross(tang).normalized()
        r = radii[j]
        rg = []
        for k in range(segs):
            a = k * 2.0 * math.pi / segs
            # Ribbon-like slight flatness in Y for calligraphic stroke quality
            vpos = p + side * (math.cos(a) * r) + norm * (math.sin(a) * r * 0.55)
            rg.append(bm.verts.new(vpos))
        rings.append(rg)
    for j in range(n - 1):
        for k in range(segs):
            nk = (k + 1) % segs
            bm.faces.new((rings[j][k], rings[j][nk], rings[j + 1][nk], rings[j + 1][k]))
    bm.faces.new(list(reversed(rings[0])))
    bm.faces.new(rings[-1])

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def build_ink_tendrils_and_droplets(ink_mat, tendril_mat, chalk_mat, root_hip_pos, torso_top_pos, arm_pos, leg_pos, params, phase):
    """Volutes d'encre calligraphique réparties organiquement autour du corps (épaules, bras, hanches, mollets — ZÉRO aile !)."""
    objs = []
    trail_len = params.get("trail_len", 0.46)
    rise = params.get("tendril_rise", 0.14)
    curl = params.get("tendril_curl", 0.22)
    dash_streaks = params.get("dash_streaks", False)
    burst_out = params.get("burst_out", False)
    is_fast = trail_len > 0.88

    # 6 organic wisps anchored across distinct anatomical regions (neck/shoulder curl, mid-back S-wisp, forearm lick, hip ribbon, calf curl)
    tendril_specs = [
        # (anchor, y_depth, base_r, len_mult, dir_x, dir_z, curl_freq, phase_off)
        (torso_top_pos + Vector((-0.06, -0.05, 0.06)), -0.05, 0.036, 0.72, -0.68, 0.42, 4.6, 0.2),   # Shoulder/neck curl
        (torso_top_pos + Vector((-0.10, 0.09, -0.06)), 0.09, 0.042, 1.15, -1.00, 0.10, 3.8, 1.4),    # Upper back flowing wisp
        (arm_pos + Vector((-0.04, -0.04, 0.04)), -0.04, 0.030, 0.68, -0.78, -0.18, 4.2, 2.5),        # Forearm trailing lick
        (root_hip_pos + Vector((-0.09, 0.09, 0.08)), 0.09, 0.036, 1.00, -0.95, -0.08, 3.6, 3.6),     # Waist/hip fluid ribbon
        (root_hip_pos + Vector((-0.06, -0.08, -0.18)), -0.08, 0.032, 0.86, -0.82, -0.34, 4.0, 4.7),  # Outer thigh downward curl
        (leg_pos + Vector((-0.04, 0.06, 0.08)), 0.06, 0.026, 0.64, -0.70, -0.22, 4.8, 5.5),          # Calf/ankle ink tail
    ]

    for ti, (anchor, yd, br, lmult, dx_dir, dz_dir, cfreq, poff) in enumerate(tendril_specs):
        pts = []
        radii = []
        segs = 10
        L = trail_len * lmult
        for j in range(segs + 1):
            u = j / segs
            if burst_out:
                ang = (ti / 6.0) * math.tau + 0.4
                px = anchor.x + math.cos(ang) * u * 0.50 - 0.10 * u
                pz = anchor.z + math.sin(ang) * u * 0.36 + 0.04 * u
            else:
                wave = math.sin(phase * math.tau - u * cfreq + poff) * curl * (u ** 1.1)
                # Graceful S-curl at tip when slow/idle, streamlined horizontal whip when running/dashing
                spiral_x = math.cos(u * math.pi * 1.6 + poff) * (0.04 if is_fast else 0.11) * u
                spiral_z = math.sin(u * math.pi * 1.6 + poff) * (0.05 if is_fast else 0.12) * u
                eff_dz = dz_dir * (0.28 if is_fast else 0.72) + rise * 0.45
                px = anchor.x + dx_dir * u * L + spiral_x
                pz = anchor.z + eff_dz * u * L + wave + spiral_z
            py = yd + math.sin(u * 2.8 + poff) * 0.03
            pts.append((px, py, max(0.06, pz)))
            r = br * ((1.0 - u) ** 0.90) * (0.80 + 0.20 * math.sin(u * math.pi)) + 0.003
            radii.append(r)
        objs.append(make_ink_tendril_tube(f"InkTendril_{ti}", pts, radii, tendril_mat))

    # Detached floating liquid-ink droplets & micro white flecks orbiting silhouette
    for di in range(8):
        a = di * 0.82 + phase * math.tau
        u = 0.22 + (di % 4) * 0.22
        dx = torso_top_pos.x - u * (trail_len * 0.88 + 0.14) + math.cos(a) * 0.16
        dz = root_hip_pos.z + 0.18 + (di % 4 - 1.5) * 0.34 + math.sin(a) * 0.10
        dz = max(0.12, min(2.30, dz))
        dy = -0.14 if di % 2 == 0 else 0.12
        is_white = (di in (1, 4, 7))
        rad = 0.015 if is_white else 0.022
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=rad)
        for v in bm.verts:
            if is_fast:
                v.co.x *= 1.85
                v.co.z *= 0.70
            else:
                v.co.z *= 1.35
        mesh = bpy.data.meshes.new(f"InkDrop_{di}")
        bm.to_mesh(mesh)
        bm.free()
        drop = bpy.data.objects.new(f"InkDrop_{di}", mesh)
        bpy.context.collection.objects.link(drop)
        drop.location = (dx, dy, dz)
        drop.data.materials.append(chalk_mat if is_white else tendril_mat)
        objs.append(drop)

    # Pure white calligraphic speed-ink streaks during DASH (exactement pose #4 de ref_hero_2b_pure.jpg !)
    if dash_streaks:
        streak_specs = [
            (torso_top_pos + Vector((-0.05, -0.16, 0.08)), 0.92, 0.026),
            (torso_top_pos + Vector((-0.12, -0.18, -0.08)), 1.05, 0.036),
            (root_hip_pos + Vector((-0.06, -0.16, 0.05)), 0.88, 0.028),
            (root_hip_pos + Vector((-0.14, -0.16, -0.22)), 0.76, 0.022),
        ]
        for si, (start, slen, sw) in enumerate(streak_specs):
            pts = []
            rads = []
            for j in range(6):
                u = j / 5.0
                pts.append((start.x - u * slen, start.y, max(0.08, start.z - u * 0.04)))
                rads.append(sw * math.sin(u * math.pi) * (1.0 - 0.35 * u) + 0.003)
            objs.append(make_ink_tendril_tube(f"DashWhiteStreak_{si}", pts, rads, chalk_mat))

    return objs


def make_white_ink_crescent(mat, center, rx, rz, start_deg, end_deg, width_peak, y_plane=-0.26):
    """Croissant d'encre blanche PURE projeté à mains nues (fidèle à pose #3 de ref_hero_2b_pure.jpg)."""
    objs = []
    # Main sweeping calligraphic white crescent + 2 delicate feathered inner wisps
    strokes = [
        (1.00, width_peak, 0.0, 0.0),
        (0.84, width_peak * 0.34, 8.0, -0.02),
        (1.10, width_peak * 0.24, -6.0, -0.01),
    ]
    for si, (rmult, w_max, ang_off, y_off) in enumerate(strokes):
        bm = bmesh.new()
        uv_layer = bm.loops.layers.uv.new("UVMap")
        segs = 30
        inner_v = []
        outer_v = []
        for i in range(segs + 1):
            u = i / segs
            ang = math.radians(start_deg + ang_off + (end_deg - start_deg) * u)
            # Iconic calligraphic ink crescent profile: razor thin tail -> thick sweeping belly -> sharp tip!
            taper = (math.sin(u * math.pi) ** 0.72) * (0.28 + 0.72 * u)
            w = w_max * taper
            r_in_x = max(0.06, rx * rmult - w * 0.58)
            r_out_x = rx * rmult + w * 0.42
            r_in_z = max(0.06, rz * rmult - w * 0.58)
            r_out_z = rz * rmult + w * 0.42
            ix = center[0] + math.cos(ang) * r_in_x
            iz = center[2] + math.sin(ang) * r_in_z
            ox = center[0] + math.cos(ang) * r_out_x
            oz = center[2] + math.sin(ang) * r_out_z
            inner_v.append(bm.verts.new((ix, y_plane + y_off, iz)))
            outer_v.append(bm.verts.new((ox, y_plane + y_off, oz)))
        for i in range(segs):
            u0 = i / segs
            u1 = (i + 1) / segs
            f = bm.faces.new((inner_v[i], outer_v[i], outer_v[i + 1], inner_v[i + 1]))
            f.loops[0][uv_layer].uv = (u0, 0.0)
            f.loops[1][uv_layer].uv = (u0, 1.0)
            f.loops[2][uv_layer].uv = (u1, 1.0)
            f.loops[3][uv_layer].uv = (u1, 0.0)
        mesh = bpy.data.meshes.new(f"WhiteInkCrescent_{si}")
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(f"WhiteInkCrescent_{si}", mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(mat)
        objs.append(obj)

    # 5 detached calligraphic white ink splash droplets along the leading edge
    for di in range(5):
        u = 0.42 + di * 0.13
        ang = math.radians(start_deg + (end_deg - start_deg) * u)
        rad_j = 1.08 + (di % 2) * 0.10
        dx = center[0] + math.cos(ang) * rx * rad_j
        dz = center[2] + math.sin(ang) * rz * rad_j
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.022 if di % 2 == 0 else 0.014)
        for v in bm.verts:
            v.co.x *= 1.5
            v.co.z *= 0.85
        mesh = bpy.data.meshes.new(f"CrescentDrop_{di}")
        bm.to_mesh(mesh)
        bm.free()
        d = bpy.data.objects.new(f"CrescentDrop_{di}", mesh)
        bpy.context.collection.objects.link(d)
        d.location = (dx, y_plane - 0.02, dz)
        d.data.materials.append(mat)
        objs.append(d)

    return objs


# -----------------------------------------------------------------------------
# RIG ARTICULÉ 2B PUR (0 CAPE, 0 ÉPÉE)
# -----------------------------------------------------------------------------

class HeroRig2B:
    def __init__(self):
        self.ink_mat = make_liquid_ink_mat("HeroLiquidInk2B", 0.64, 0.84, 1.45)
        self.tendril_mat = make_liquid_ink_mat("HeroInkTendril2B", 0.74, 0.92, 1.05)
        self.chalk_mat = make_pure_chalk_mat()
        self.crescent_mat = make_crescent_mat()

        self.root = bpy.data.objects.new("HeroRoot2B", None)
        bpy.context.collection.objects.link(self.root)

        self.hip = bpy.data.objects.new("Hip", None)
        bpy.context.collection.objects.link(self.hip)
        self.hip.parent = self.root
        self.hip.location = (0.0, 0.0, 0.94)

        self.torso = bpy.data.objects.new("TorsoPivot", None)
        bpy.context.collection.objects.link(self.torso)
        self.torso.parent = self.hip
        self.torso_mesh = make_athletic_torso_2b(self.ink_mat, self.torso)

        self.head = make_hollow_diamond_head(self.chalk_mat, self.torso)

        # Bare athletic arms (front Y=-0.16, back Y=+0.16)
        self.arm_f_u = bpy.data.objects.new("ArmFU", None)
        bpy.context.collection.objects.link(self.arm_f_u)
        self.arm_f_u.parent = self.torso
        self.arm_f_u.location = (0.01, -0.165, 0.56)
        make_sculpted_limb("ArmFUMesh", 0.34, 0.072, 0.068, 0.052, self.ink_mat, self.arm_f_u)

        self.arm_f_l = bpy.data.objects.new("ArmFL", None)
        bpy.context.collection.objects.link(self.arm_f_l)
        self.arm_f_l.parent = self.arm_f_u
        self.arm_f_l.location = (0.0, 0.0, -0.33)
        make_sculpted_limb("ArmFLMesh", 0.32, 0.055, 0.050, 0.036, self.ink_mat, self.arm_f_l)
        make_bare_ink_hand("HandF", self.ink_mat, self.arm_f_l, (0.0, 0.0, -0.30))

        self.arm_b_u = bpy.data.objects.new("ArmBU", None)
        bpy.context.collection.objects.link(self.arm_b_u)
        self.arm_b_u.parent = self.torso
        self.arm_b_u.location = (-0.01, 0.165, 0.56)
        make_sculpted_limb("ArmBUMesh", 0.34, 0.070, 0.064, 0.050, self.ink_mat, self.arm_b_u)

        self.arm_b_l = bpy.data.objects.new("ArmBL", None)
        bpy.context.collection.objects.link(self.arm_b_l)
        self.arm_b_l.parent = self.arm_b_u
        self.arm_b_l.location = (0.0, 0.0, -0.33)
        make_sculpted_limb("ArmBLMesh", 0.32, 0.052, 0.048, 0.034, self.ink_mat, self.arm_b_l)
        make_bare_ink_hand("HandB", self.ink_mat, self.arm_b_l, (0.0, 0.0, -0.30))

        # Sculpted athletic bare ink legs
        self.leg_f_u = bpy.data.objects.new("LegFU", None)
        bpy.context.collection.objects.link(self.leg_f_u)
        self.leg_f_u.parent = self.hip
        self.leg_f_u.location = (0.02, -0.095, 0.0)
        make_sculpted_limb("LegFUMesh", 0.48, 0.098, 0.090, 0.064, self.ink_mat, self.leg_f_u)

        self.leg_f_l = bpy.data.objects.new("LegFL", None)
        bpy.context.collection.objects.link(self.leg_f_l)
        self.leg_f_l.parent = self.leg_f_u
        self.leg_f_l.location = (0.0, 0.0, -0.46)
        make_sculpted_limb("LegFLMesh", 0.45, 0.066, 0.062, 0.038, self.ink_mat, self.leg_f_l)
        make_agile_ink_foot("FootF", self.ink_mat, self.leg_f_l, (0.0, 0.0, -0.45))

        self.leg_b_u = bpy.data.objects.new("LegBU", None)
        bpy.context.collection.objects.link(self.leg_b_u)
        self.leg_b_u.parent = self.hip
        self.leg_b_u.location = (-0.02, 0.095, 0.0)
        make_sculpted_limb("LegBUMesh", 0.48, 0.096, 0.088, 0.062, self.ink_mat, self.leg_b_u)

        self.leg_b_l = bpy.data.objects.new("LegBL", None)
        bpy.context.collection.objects.link(self.leg_b_l)
        self.leg_b_l.parent = self.leg_b_u
        self.leg_b_l.location = (0.0, 0.0, -0.46)
        make_sculpted_limb("LegBLMesh", 0.45, 0.064, 0.060, 0.036, self.ink_mat, self.leg_b_l)
        make_agile_ink_foot("FootB", self.ink_mat, self.leg_b_l, (0.0, 0.0, -0.45))

        self.temp_objs = []

    def clear_temps(self):
        for o in self.temp_objs:
            if o.name in bpy.data.objects:
                mesh = o.data
                bpy.data.objects.remove(o, do_unlink=True)
                if mesh and mesh.users == 0:
                    bpy.data.meshes.remove(mesh)
        self.temp_objs.clear()

    def set_pose(self, p, phase=0.0):
        self.clear_temps()
        self.hip.location = (p.get("hip_x", 0.0), 0.0, p.get("hip_z", 0.94))
        self.torso.rotation_euler = (0.0, math.radians(p.get("torso_r", 8.0)), 0.0)
        self.head.rotation_euler = (0.0, math.radians(p.get("head_r", -4.0)), 0.0)
        self.arm_f_u.rotation_euler = (0.0, math.radians(p.get("afu", 12.0)), 0.0)
        self.arm_f_l.rotation_euler = (0.0, math.radians(p.get("afl", -28.0)), 0.0)
        self.arm_b_u.rotation_euler = (0.0, math.radians(p.get("abu", -12.0)), 0.0)
        self.arm_b_l.rotation_euler = (0.0, math.radians(p.get("abl", -20.0)), 0.0)
        self.leg_f_u.rotation_euler = (0.0, math.radians(p.get("lfu", -14.0)), 0.0)
        self.leg_f_l.rotation_euler = (0.0, math.radians(p.get("lfl", 18.0)), 0.0)
        self.leg_b_u.rotation_euler = (0.0, math.radians(p.get("lbu", 16.0)), 0.0)
        self.leg_b_l.rotation_euler = (0.0, math.radians(p.get("lbl", 14.0)), 0.0)

        bpy.context.view_layer.update()

        # Snap lowest foot vertex strictly onto Z=0.0 for grounded animations (exact pivot (128, 224)!)
        if p.get("ground_lock", True):
            min_z = 999.0
            for obj in [self.leg_f_l, self.leg_b_l]:
                for child in obj.children:
                    if child.type == "MESH":
                        mw = child.matrix_world
                        for v in child.data.vertices:
                            wz = (mw @ v.co).z
                            if wz < min_z:
                                min_z = wz
            if min_z < 900.0:
                self.hip.location.z -= min_z
                bpy.context.view_layer.update()

        # Compute exact world anchors for living calligraphic ink tendrils (distributed across body!)
        hip_w = self.hip.matrix_world.translation.copy()
        torso_top_w = (self.torso.matrix_world @ Vector((0.0, 0.0, 0.58))).copy()
        arm_w = (self.arm_b_l.matrix_world @ Vector((0.0, 0.0, -0.12))).copy()
        leg_w = (self.leg_b_l.matrix_world @ Vector((0.0, 0.0, -0.18))).copy()

        self.temp_objs.extend(
            build_ink_tendrils_and_droplets(self.ink_mat, self.tendril_mat, self.chalk_mat, hip_w, torso_top_w, arm_w, leg_w, p, phase)
        )

        # Bare-handed pure white ink crescent on attack / pogo frames!
        if p.get("crescent", None):
            c = p["crescent"]
            self.temp_objs.extend(
                make_white_ink_crescent(
                    self.crescent_mat, c["center"], c["rx"], c["rz"], c["s"], c["e"], c["w"]
                )
            )

        bpy.context.view_layer.update()


def lerp_pose(a, b, t):
    out = {}
    keys = set(a.keys()) | set(b.keys())
    for k in keys:
        if k in ("ground_lock", "crescent", "dash_streaks", "burst_out"):
            out[k] = b.get(k, a.get(k))
            continue
        va = a.get(k, 0.0)
        vb = b.get(k, va)
        out[k] = va * (1.0 - t) + vb * t
    return out


def build_animation_poses():
    anims = {}

    # 1. IDLE (8f): Poised athletic martial ink stance, breathing torso, living curling tendrils
    idle = []
    for i in range(8):
        u = i / 8.0
        s = math.sin(u * math.tau)
        c = math.cos(u * math.tau)
        idle.append({
            "hip_z": 0.94 + s * 0.025,
            "torso_r": 9.0 + s * 3.0,
            "head_r": -5.0 - s * 2.5,
            "afu": 18.0 + s * 5.0,
            "afl": -38.0 - s * 5.0,
            "abu": -18.0 - c * 5.0,
            "abl": -24.0 + s * 4.0,
            "lfu": -18.0 - s * 2.0,
            "lfl": 20.0 + s * 2.0,
            "lbu": 18.0 + s * 2.0,
            "lbl": 14.0 - s * 2.0,
            "trail_len": 0.48 + 0.08 * s,
            "tendril_rise": 0.36,
            "tendril_curl": 0.24,
            "ground_lock": True,
        })
    anims["idle"] = idle

    # 2. RUN (8f): Predatory low forward sprint lean with long streaming ink tendrils behind (pose #2 ref_hero_2b_pure!)
    run = []
    for i in range(8):
        u = i / 8.0
        a = u * math.tau
        s = math.sin(a)
        c = math.cos(a)
        run.append({
            "hip_z": 0.90 + abs(c) * 0.065,
            "torso_r": 34.0 + c * 4.0,
            "head_r": -18.0 - c * 3.0,
            "afu": -44.0 * s + 8.0,
            "afl": -54.0 + 18.0 * c,
            "abu": 46.0 * s + 8.0,
            "abl": -48.0 - 16.0 * c,
            "lfu": -54.0 * s - 4.0,
            "lfl": max(6.0, 62.0 * c + 24.0),
            "lbu": 54.0 * s - 4.0,
            "lbl": max(6.0, -62.0 * c + 24.0),
            "trail_len": 1.18 + 0.14 * s,
            "tendril_rise": 0.16,
            "tendril_curl": 0.22,
            "ground_lock": True,
        })
    anims["run"] = run

    # 3. JUMP_RISE (4f): Coiled athletic ink leap with tendrils streaming downward
    jr_a = {
        "hip_z": 0.98, "torso_r": 22.0, "head_r": -14.0,
        "afu": -52.0, "afl": -32.0, "abu": 44.0, "abl": -30.0,
        "lfu": -64.0, "lfl": 84.0, "lbu": 32.0, "lbl": 28.0,
        "trail_len": 0.72, "tendril_rise": -0.32, "tendril_curl": 0.18, "ground_lock": False,
    }
    jr_b = {
        "hip_z": 1.12, "torso_r": 14.0, "head_r": -8.0,
        "afu": -72.0, "afl": -22.0, "abu": 32.0, "abl": -36.0,
        "lfu": -52.0, "lfl": 64.0, "lbu": 18.0, "lbl": 48.0,
        "trail_len": 0.85, "tendril_rise": -0.45, "tendril_curl": 0.20, "ground_lock": False,
    }
    anims["jump_rise"] = [lerp_pose(jr_a, jr_b, i / 3.0) for i in range(4)]

    # 4. FALL (4f): Poised martial descent with ink tendrils flaring upward
    fall = []
    for i in range(4):
        u = i / 4.0
        s = math.sin(u * math.tau)
        fall.append({
            "hip_z": 1.06 + s * 0.02, "torso_r": 12.0, "head_r": 8.0,
            "afu": -58.0 + s * 6.0, "afl": -34.0, "abu": 46.0 - s * 6.0, "abl": -24.0,
            "lfu": -32.0, "lfl": 44.0, "lbu": 20.0, "lbl": 54.0,
            "trail_len": 0.68, "tendril_rise": 0.56, "tendril_curl": 0.24, "ground_lock": False,
        })
    anims["fall"] = fall

    # 5. WALL_SLIDE (4f): Bare hand braced cleanly on wall, legs tucked, tendrils flowing up
    ws = []
    for i in range(4):
        u = i / 4.0
        s = math.sin(u * math.tau)
        ws.append({
            "hip_z": 0.96, "torso_r": -8.0, "head_r": 10.0,
            "afu": -72.0, "afl": -24.0, "abu": 28.0, "abl": -48.0,
            "lfu": -44.0, "lfl": 76.0, "lbu": -14.0, "lbl": 44.0,
            "trail_len": 0.62, "tendril_rise": 0.58 + s * 0.05, "tendril_curl": 0.20, "ground_lock": False,
        })
    anims["wall_slide"] = ws

    # 6. DASH (4f): Sleek horizontal ink arrow + white speed streaks (pose #4 ref_hero_2b_pure!)
    dash = []
    for i in range(4):
        u = i / 3.0
        dash.append({
            "hip_x": 0.14 + u * 0.08, "hip_z": 0.86,
            "torso_r": 54.0, "head_r": -30.0,
            "afu": 64.0, "afl": -14.0, "abu": 72.0, "abl": -12.0,
            "lfu": -62.0, "lfl": 78.0, "lbu": 58.0, "lbl": 14.0,
            "trail_len": 1.32, "tendril_rise": 0.04, "tendril_curl": 0.08,
            "dash_streaks": True, "ground_lock": False,
        })
    anims["dash"] = dash

    # 7. ATTACK_1 (5f): Wide bare-handed martial swipe projecting huge pure white ink crescent (pose #3 ref_hero_2b_pure!)
    anims["attack_1"] = [
        {
            "hip_x": -0.06, "hip_z": 0.90, "torso_r": -6.0, "head_r": 6.0,
            "afu": 58.0, "afl": -54.0, "abu": -36.0, "abl": -24.0,
            "lfu": -26.0, "lfl": 28.0, "lbu": 26.0, "lbl": 16.0,
            "trail_len": 0.58, "tendril_rise": 0.34, "tendril_curl": 0.24, "ground_lock": True,
        },
        {
            "hip_x": 0.10, "hip_z": 0.86, "torso_r": 26.0, "head_r": -14.0,
            "afu": -72.0, "afl": -20.0, "abu": 52.0, "abl": -30.0,
            "lfu": -46.0, "lfl": 34.0, "lbu": 46.0, "lbl": 10.0,
            "trail_len": 0.96, "tendril_rise": 0.24, "tendril_curl": 0.20, "ground_lock": True,
            "crescent": {"center": (0.28, 0.0, 1.06), "rx": 1.12, "rz": 0.94, "s": 115, "e": -18, "w": 0.28},
        },
        {
            "hip_x": 0.16, "hip_z": 0.85, "torso_r": 32.0, "head_r": -16.0,
            "afu": -92.0, "afl": -10.0, "abu": 62.0, "abl": -22.0,
            "lfu": -50.0, "lfl": 36.0, "lbu": 50.0, "lbl": 10.0,
            "trail_len": 1.08, "tendril_rise": 0.20, "tendril_curl": 0.18, "ground_lock": True,
            "crescent": {"center": (0.32, 0.0, 1.02), "rx": 1.24, "rz": 1.02, "s": 108, "e": -52, "w": 0.32},
        },
        {
            "hip_x": 0.12, "hip_z": 0.88, "torso_r": 22.0, "head_r": -10.0,
            "afu": -58.0, "afl": -28.0, "abu": 44.0, "abl": -28.0,
            "lfu": -38.0, "lfl": 30.0, "lbu": 38.0, "lbl": 12.0,
            "trail_len": 0.84, "tendril_rise": 0.28, "tendril_curl": 0.22, "ground_lock": True,
            "crescent": {"center": (0.34, 0.0, 0.98), "rx": 1.16, "rz": 0.92, "s": 40, "e": -62, "w": 0.18},
        },
        {
            "hip_x": 0.04, "hip_z": 0.92, "torso_r": 12.0, "head_r": -6.0,
            "afu": 6.0, "afl": -34.0, "abu": 10.0, "abl": -26.0,
            "lfu": -22.0, "lfl": 22.0, "lbu": 22.0, "lbl": 14.0,
            "trail_len": 0.62, "tendril_rise": 0.34, "tendril_curl": 0.24, "ground_lock": True,
        },
    ]

    # 8. ATTACK_2 (5f): Rising bare-handed backhand ink crescent sweep
    anims["attack_2"] = [
        {
            "hip_x": -0.04, "hip_z": 0.86, "torso_r": 30.0, "head_r": -14.0,
            "afu": 34.0, "afl": -22.0, "abu": -36.0, "abl": -26.0,
            "lfu": -38.0, "lfl": 36.0, "lbu": 36.0, "lbl": 16.0,
            "trail_len": 0.66, "tendril_rise": 0.28, "tendril_curl": 0.22, "ground_lock": True,
        },
        {
            "hip_x": 0.12, "hip_z": 0.92, "torso_r": 6.0, "head_r": -4.0,
            "afu": -102.0, "afl": -14.0, "abu": 52.0, "abl": -26.0,
            "lfu": -36.0, "lfl": 24.0, "lbu": 40.0, "lbl": 12.0,
            "trail_len": 0.98, "tendril_rise": 0.32, "tendril_curl": 0.20, "ground_lock": True,
            "crescent": {"center": (0.28, 0.0, 1.12), "rx": 1.16, "rz": 0.96, "s": -52, "e": 86, "w": 0.28},
        },
        {
            "hip_x": 0.16, "hip_z": 0.95, "torso_r": -6.0, "head_r": 4.0,
            "afu": -130.0, "afl": -10.0, "abu": 62.0, "abl": -22.0,
            "lfu": -32.0, "lfl": 20.0, "lbu": 38.0, "lbl": 14.0,
            "trail_len": 1.06, "tendril_rise": 0.38, "tendril_curl": 0.20, "ground_lock": True,
            "crescent": {"center": (0.30, 0.0, 1.18), "rx": 1.24, "rz": 1.02, "s": -38, "e": 116, "w": 0.32},
        },
        {
            "hip_x": 0.10, "hip_z": 0.93, "torso_r": 2.0, "head_r": 0.0,
            "afu": -92.0, "afl": -28.0, "abu": 38.0, "abl": -28.0,
            "lfu": -26.0, "lfl": 22.0, "lbu": 30.0, "lbl": 14.0,
            "trail_len": 0.80, "tendril_rise": 0.36, "tendril_curl": 0.22, "ground_lock": True,
            "crescent": {"center": (0.30, 0.0, 1.20), "rx": 1.16, "rz": 0.94, "s": 32, "e": 116, "w": 0.17},
        },
        {
            "hip_x": 0.02, "hip_z": 0.94, "torso_r": 10.0, "head_r": -5.0,
            "afu": 12.0, "afl": -36.0, "abu": -10.0, "abl": -26.0,
            "lfu": -20.0, "lfl": 20.0, "lbu": 20.0, "lbl": 14.0,
            "trail_len": 0.56, "tendril_rise": 0.36, "tendril_curl": 0.24, "ground_lock": True,
        },
    ]

    # 9. ATTACK_3 (6f): Heavy wide double-hand lunge tearing a massive 220° pure white ink crescent!
    anims["attack_3"] = [
        {
            "hip_x": -0.10, "hip_z": 0.88, "torso_r": -14.0, "head_r": 10.0,
            "afu": -138.0, "afl": -30.0, "abu": -118.0, "abl": -26.0,
            "lfu": -18.0, "lfl": 26.0, "lbu": 34.0, "lbl": 22.0,
            "trail_len": 0.72, "tendril_rise": 0.44, "tendril_curl": 0.26, "ground_lock": True,
        },
        {
            "hip_x": -0.02, "hip_z": 0.90, "torso_r": 2.0, "head_r": 0.0,
            "afu": -144.0, "afl": -14.0, "abu": -94.0, "abl": -22.0,
            "lfu": -32.0, "lfl": 28.0, "lbu": 42.0, "lbl": 18.0,
            "trail_len": 0.92, "tendril_rise": 0.40, "tendril_curl": 0.24, "ground_lock": True,
            "crescent": {"center": (0.24, 0.0, 1.14), "rx": 1.16, "rz": 1.06, "s": 145, "e": 55, "w": 0.28},
        },
        {
            "hip_x": 0.16, "hip_z": 0.82, "torso_r": 36.0, "head_r": -18.0,
            "afu": -72.0, "afl": -12.0, "abu": 58.0, "abl": -22.0,
            "lfu": -58.0, "lfl": 42.0, "lbu": 54.0, "lbl": 10.0,
            "trail_len": 1.24, "tendril_rise": 0.20, "tendril_curl": 0.18, "ground_lock": True,
            "crescent": {"center": (0.24, 0.0, 1.04), "rx": 1.26, "rz": 1.08, "s": 135, "e": -55, "w": 0.36},
        },
        {
            "hip_x": 0.20, "hip_z": 0.80, "torso_r": 40.0, "head_r": -20.0,
            "afu": -44.0, "afl": -20.0, "abu": 66.0, "abl": -18.0,
            "lfu": -60.0, "lfl": 44.0, "lbu": 56.0, "lbl": 10.0,
            "trail_len": 1.28, "tendril_rise": 0.16, "tendril_curl": 0.16, "ground_lock": True,
            "crescent": {"center": (0.26, 0.0, 0.98), "rx": 1.28, "rz": 1.04, "s": 110, "e": -68, "w": 0.32},
        },
        {
            "hip_x": 0.14, "hip_z": 0.86, "torso_r": 26.0, "head_r": -12.0,
            "afu": -24.0, "afl": -30.0, "abu": 44.0, "abl": -26.0,
            "lfu": -44.0, "lfl": 34.0, "lbu": 42.0, "lbl": 14.0,
            "trail_len": 0.94, "tendril_rise": 0.26, "tendril_curl": 0.22, "ground_lock": True,
            "crescent": {"center": (0.36, 0.0, 0.92), "rx": 1.22, "rz": 0.96, "s": 25, "e": -68, "w": 0.16},
        },
        {
            "hip_x": 0.04, "hip_z": 0.92, "torso_r": 12.0, "head_r": -6.0,
            "afu": 10.0, "afl": -36.0, "abu": -8.0, "abl": -26.0,
            "lfu": -22.0, "lfl": 22.0, "lbu": 22.0, "lbl": 14.0,
            "trail_len": 0.60, "tendril_rise": 0.34, "tendril_curl": 0.24, "ground_lock": True,
        },
    ]

    # 10. POGO_DOWN (4f): Martial downward bare-handed crescent strike
    anims["pogo_down"] = [
        {
            "hip_z": 1.18, "torso_r": 24.0, "head_r": 12.0,
            "afu": 18.0, "afl": -38.0, "abu": -54.0, "abl": -26.0,
            "lfu": -54.0, "lfl": 76.0, "lbu": -20.0, "lbl": 62.0,
            "trail_len": 0.72, "tendril_rise": 0.56, "tendril_curl": 0.22, "ground_lock": False,
        },
        {
            "hip_z": 1.16, "torso_r": 32.0, "head_r": 16.0,
            "afu": 6.0, "afl": -10.0, "abu": -68.0, "abl": -22.0,
            "lfu": -44.0, "lfl": 64.0, "lbu": -12.0, "lbl": 54.0,
            "trail_len": 0.84, "tendril_rise": 0.62, "tendril_curl": 0.20, "ground_lock": False,
            "crescent": {"center": (0.04, 0.0, 0.66), "rx": 0.98, "rz": 0.76, "s": -15, "e": -165, "w": 0.28},
        },
        {
            "hip_z": 1.18, "torso_r": 28.0, "head_r": 12.0,
            "afu": -4.0, "afl": -14.0, "abu": -58.0, "abl": -24.0,
            "lfu": -40.0, "lfl": 58.0, "lbu": -8.0, "lbl": 48.0,
            "trail_len": 0.80, "tendril_rise": 0.58, "tendril_curl": 0.20, "ground_lock": False,
            "crescent": {"center": (0.04, 0.0, 0.62), "rx": 1.04, "rz": 0.80, "s": -25, "e": -175, "w": 0.24},
        },
        {
            "hip_z": 1.14, "torso_r": 16.0, "head_r": 4.0,
            "afu": -24.0, "afl": -34.0, "abu": -30.0, "abl": -28.0,
            "lfu": -36.0, "lfl": 52.0, "lbu": 8.0, "lbl": 42.0,
            "trail_len": 0.68, "tendril_rise": 0.52, "tendril_curl": 0.22, "ground_lock": False,
        },
    ]

    # 11. PARRY (4f): Bare-handed martial ward stance (palms raised, tendrils coiling tight)
    anims["parry"] = [
        {
            "hip_z": 0.90, "torso_r": -6.0, "head_r": 4.0,
            "afu": -64.0, "afl": -54.0, "abu": -36.0, "abl": -56.0,
            "lfu": -28.0, "lfl": 32.0, "lbu": 26.0, "lbl": 20.0,
            "trail_len": 0.54, "tendril_rise": 0.42, "tendril_curl": 0.28, "ground_lock": True,
        },
        {
            "hip_z": 0.88, "torso_r": -10.0, "head_r": 6.0,
            "afu": -84.0, "afl": -32.0, "abu": -52.0, "abl": -44.0,
            "lfu": -34.0, "lfl": 36.0, "lbu": 32.0, "lbl": 22.0,
            "trail_len": 0.66, "tendril_rise": 0.46, "tendril_curl": 0.30, "ground_lock": True,
        },
        {
            "hip_z": 0.90, "torso_r": -8.0, "head_r": 4.0,
            "afu": -76.0, "afl": -38.0, "abu": -44.0, "abl": -48.0,
            "lfu": -30.0, "lfl": 32.0, "lbu": 28.0, "lbl": 18.0,
            "trail_len": 0.62, "tendril_rise": 0.44, "tendril_curl": 0.28, "ground_lock": True,
        },
        {
            "hip_z": 0.92, "torso_r": 4.0, "head_r": -2.0,
            "afu": -22.0, "afl": -42.0, "abu": -16.0, "abl": -34.0,
            "lfu": -22.0, "lfl": 24.0, "lbu": 22.0, "lbl": 16.0,
            "trail_len": 0.52, "tendril_rise": 0.38, "tendril_curl": 0.24, "ground_lock": True,
        },
    ]

    # 12. HURT (3f): Crisp backward recoil with ink tendrils splashing outward
    anims["hurt"] = [
        {
            "hip_x": -0.10, "hip_z": 0.90, "torso_r": -24.0, "head_r": -14.0,
            "afu": -44.0, "afl": -32.0, "abu": 58.0, "abl": -24.0,
            "lfu": -18.0, "lfl": 32.0, "lbu": 38.0, "lbl": 26.0,
            "trail_len": 0.72, "tendril_rise": 0.34, "tendril_curl": 0.26, "burst_out": True, "ground_lock": True,
        },
        {
            "hip_x": -0.14, "hip_z": 0.88, "torso_r": -28.0, "head_r": -18.0,
            "afu": -52.0, "afl": -22.0, "abu": 66.0, "abl": -18.0,
            "lfu": -14.0, "lfl": 36.0, "lbu": 42.0, "lbl": 28.0,
            "trail_len": 0.80, "tendril_rise": 0.38, "tendril_curl": 0.28, "burst_out": True, "ground_lock": True,
        },
        {
            "hip_x": -0.06, "hip_z": 0.91, "torso_r": -10.0, "head_r": -6.0,
            "afu": -14.0, "afl": -36.0, "abu": 24.0, "abl": -26.0,
            "lfu": -18.0, "lfl": 24.0, "lbu": 26.0, "lbl": 18.0,
            "trail_len": 0.56, "tendril_rise": 0.36, "tendril_curl": 0.24, "ground_lock": True,
        },
    ]

    return anims


def render_upward_ink_crescent():
    """Rend un croissant d'encre blanche pur dédié à l'attaque vers le haut (ZÉRO épée !)."""
    clear_scene()
    setup_cycles_ortho()
    scene = bpy.context.scene
    scene.render.resolution_x = 256
    scene.render.resolution_y = 256
    cam = scene.camera
    cam.location = (0.0, -7.0, 0.0)
    cam.data.ortho_scale = 2.6
    mat = make_crescent_mat("UpCrescent2B", strength=1.9, alpha=0.98)
    make_white_ink_crescent(mat, (0.0, 0.0, -0.15), 1.05, 0.86, 15, 165, 0.34, y_plane=0.0)
    scene.render.filepath = UP_CRESCENT_PATH
    bpy.ops.render.render(write_still=True)


def main():
    t0 = time.time()
    clear_scene()
    setup_cycles_ortho()
    rig = HeroRig2B()
    anims = build_animation_poses()

    scene = bpy.context.scene
    total = sum(len(v) for v in anims.values())
    done = 0
    for anim_name, frames in anims.items():
        n = len(frames)
        for idx, pose in enumerate(frames):
            phase = idx / max(1, n)
            rig.set_pose(pose, phase=phase)
            out_path = os.path.join(OUT_DIR, f"{anim_name}_{idx:02d}.png")
            scene.render.filepath = out_path
            bpy.ops.render.render(write_still=True)
            done += 1
        print(f"  [2B CYCLES] {anim_name:12s} ({n} frames) — {done}/{total} ({time.time() - t0:.1f}s)")

    render_upward_ink_crescent()
    print(f"=== HERO 2B PURE CYCLES RENDER COMPLETE: {total} frames + up crescent in {time.time() - t0:.1f}s ===")


if __name__ == "__main__":
    main()
