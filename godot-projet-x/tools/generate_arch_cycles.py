"""
Projet X V1.2 — Kit Architecture 2.5D Sculptée (Blender 5.3.0 Cycles · Orthographique).
Remplace intégralement les moignons de murs coupés dans les coins par de vraies arches gothiques
de transition complètes, un monolithe 5A obligatoire (Alg01), des colonnes 2.5D et corniches biseautées.
"""

import bpy
import bmesh
import math
import os
import time

OUT_DIR = "/home/aurel/GAME/godot-projet-x/assets/sprites/arch"
os.makedirs(OUT_DIR, exist_ok=True)


def reset_cycles(res_x: int, res_y: int, ortho_scale: float, cam_center=(0.0, 0.0)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 32
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 2
    s.render.resolution_x = res_x
    s.render.resolution_y = res_y
    s.render.film_transparent = True
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"

    w = bpy.data.worlds.new("ArchWorld")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.015, 0.02, 0.032, 1.0)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.28

    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = ortho_scale
    co = bpy.data.objects.new("Cam", cd)
    bpy.context.collection.objects.link(co)
    co.location = (cam_center[0], -10.0, cam_center[1])
    co.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    s.camera = co

    for name, loc, rot, en, col, sz in [
        ("Key", (-4.0, -5.0, 5.5), (50, 0, -32), 260, (0.90, 0.94, 1.0), 4.0),
        ("Rim", (4.5, -3.0, 2.0), (70, 0, 55), 180, (0.92, 0.82, 0.56), 3.0),
    ]:
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = en
        ld.color = col
        ld.size = sz
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = tuple(math.radians(a) for a in rot)


def make_obsidian_mat():
    m = bpy.data.materials.new("Obsidian25D")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.032, 0.042, 0.068, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.42
    bsdf.inputs["Metallic"].default_value = 0.18
    return m


def make_emit_mat(name, rgba, strength=1.25):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = rgba
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def add_beveled_box(name, loc, scale, mat, bevel=0.04):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.data.materials.append(mat)
    return obj


def add_curved_arch_ribbon(name, pts, width, depth, mat):
    """Extrude un ruban gothique courbe continu (ZÉRO effet peigne/escalier !)."""
    bm = bmesh.new()
    n = len(pts)
    front_in, front_out, back_in, back_out = [], [], [], []
    for i in range(n):
        x, z = pts[i]
        if i == 0:
            tx, tz = pts[1][0] - x, pts[1][1] - z
        elif i == n - 1:
            tx, tz = x - pts[i - 1][0], z - pts[i - 1][1]
        else:
            tx, tz = pts[i + 1][0] - pts[i - 1][0], pts[i + 1][1] - pts[i - 1][1]
        ln = max(1e-5, math.hypot(tx, tz))
        nx, nz = -tz / ln, tx / ln
        front_in.append(bm.verts.new((x - nx * width * 0.5, -depth * 0.5, z - nz * width * 0.5)))
        front_out.append(bm.verts.new((x + nx * width * 0.5, -depth * 0.5, z + nz * width * 0.5)))
        back_in.append(bm.verts.new((x - nx * width * 0.5, depth * 0.5, z - nz * width * 0.5)))
        back_out.append(bm.verts.new((x + nx * width * 0.5, depth * 0.5, z + nz * width * 0.5)))
    for i in range(n - 1):
        bm.faces.new((front_in[i], front_out[i], front_out[i + 1], front_in[i + 1]))
        bm.faces.new((back_out[i], back_in[i], back_in[i + 1], back_out[i + 1]))
        bm.faces.new((front_out[i], back_out[i], back_out[i + 1], front_out[i + 1]))
        bm.faces.new((back_in[i], front_in[i], front_in[i + 1], back_in[i + 1]))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def render_arch_transition(side: str):
    """Arche/colonne gothique-mathématique sobre et épurée (384x960) — ZÉRO peigne/escalier industriel !"""
    reset_cycles(384, 960, ortho_scale=10.0, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    obs_dark = bpy.data.materials.new("ObsidianDeep")
    obs_dark.use_nodes = True
    obs_dark.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.018, 0.024, 0.042, 1.0)
    obs_dark.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.52
    chalk = make_emit_mat("ChalkRim", (0.86, 0.90, 0.96, 1.0), 0.78)
    gold = make_emit_mat("GoldTrim", (0.88, 0.76, 0.48, 1.0), 0.72)

    sign = -1.0 if side == "left" else 1.0
    # Pilastre gothique fin plaqué au bord de salle (dégage largement la zone HUD en haut !)
    add_beveled_box("OuterJamb", (sign * 1.48, 0.25, 0.0), (1.05, 0.80, 10.0), obs_dark, 0.05)
    add_beveled_box("InnerPilaster", (sign * 0.88, 0.15, -0.35), (0.34, 0.55, 9.1), obs, 0.04)
    # Chapiteau sobre à mi-hauteur supérieure
    add_beveled_box("Capital", (sign * 0.95, 0.05, 2.35), (0.64, 0.72, 0.24), obs, 0.03)
    add_beveled_box("CapitalTrim", (sign * 0.95, -0.32, 2.46), (0.66, 0.04, 0.035), gold, 0.005)
    # Socle bas biseauté
    add_beveled_box("PlinthBase", (sign * 1.10, 0.02, -4.68), (1.45, 0.88, 0.68), obs, 0.05)
    add_beveled_box("PlinthLine", (sign * 1.10, -0.44, -4.34), (1.40, 0.04, 0.035), chalk, 0.005)

    # Courbe d'ogive gothique CONTINUE et fluide (1 seule nervure lisse sans barres horizontales !)
    arch_stone_pts = []
    arch_trim_pts = []
    for i in range(25):
        u = i / 24.0
        # Démarre du chapiteau (z=2.40) et s'incurve gracieusement vers le haut/extérieur (z=5.0)
        ang = u * math.pi * 0.48
        ax = sign * (0.88 - (1.0 - math.cos(ang)) * 0.78)
        az = 2.40 + math.sin(ang) * 2.65
        arch_stone_pts.append((ax + sign * 0.26, az))
        arch_trim_pts.append((ax + sign * 0.02, az))

    add_curved_arch_ribbon("GothicArchStone", arch_stone_pts, 0.52, 0.62, obs)
    trim_obj = add_curved_arch_ribbon("GothicArchGoldLine", arch_trim_pts, 0.032, 0.05, gold)
    trim_obj.location.y = -0.32

    # Fine arête verticale craie douce sur le fût du pilastre (uniquement sous le chapiteau)
    add_beveled_box("ChalkInnerEdge", (sign * 0.72, -0.26, -1.05), (0.026, 0.04, 6.7), chalk, 0.004)
    # Filet or champagne vertical très fin encastré dans le pilastre
    add_beveled_box("GoldVein", (sign * 1.06, -0.22, -1.05), (0.022, 0.04, 6.5), gold, 0.004)

    out = os.path.join(OUT_DIR, f"arch_transition_{side}.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH V1.2b]", out)


def render_monolith_alg01():
    """Stèle monolithique obsidienne affinée (256x384) : biseaux fins, flancs cannelés et dégradé fondu au décor."""
    reset_cycles(256, 384, ortho_scale=4.2, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    # Matériau obsidienne avec dégradé vertical (base fondue dans l'ombre, sommet légèrement éclairé)
    obs_grad = bpy.data.materials.new("MonolithObsidianGrad")
    obs_grad.use_nodes = True
    nt = obs_grad.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.36
    bsdf.inputs["Metallic"].default_value = 0.22
    tex = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.012, 0.016, 0.028, 1.0)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (0.052, 0.066, 0.104, 1.0)
    nt.links.new(tex.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])

    chalk = make_emit_mat("ChalkTop", (0.94, 0.96, 1.0, 1.0), 1.18)
    gold = make_emit_mat("GoldInlay", (0.90, 0.78, 0.48, 1.0), 1.02)
    gold_soft = make_emit_mat("GoldHairline", (0.86, 0.74, 0.46, 1.0), 0.62)

    # Corps central biseauté avec retrait architectural progressif (plus fin qu'un bloc brut)
    add_beveled_box("BasePlinth", (0.0, 0.05, -1.78), (2.26, 0.90, 0.36), obs_grad, 0.05)
    add_beveled_box("CoreStele", (0.0, 0.02, -0.04), (2.06, 0.80, 3.68), obs_grad, 0.08)
    add_beveled_box("InnerChamferPanel", (0.0, -0.38, -0.02), (1.46, 0.14, 3.16), obs_grad, 0.05)
    # Fine corniche supérieure sculptée + arête marchable craie nette
    add_beveled_box("TopCrown", (0.0, -0.04, 1.72), (2.24, 0.88, 0.24), obs, 0.05)
    add_beveled_box("ChalkCap", (0.0, -0.46, 1.85), (2.28, 0.10, 0.055), chalk, 0.008)
    # Symbole '=' gravé sobrement (barres effilées biseautées) + cadre filaire discret
    add_beveled_box("EqTop", (0.0, -0.48, 0.20), (0.76, 0.05, 0.075), gold, 0.015)
    add_beveled_box("EqBot", (0.0, -0.48, -0.08), (0.76, 0.05, 0.075), gold, 0.015)
    for sx in [-0.82, 0.82]:
        add_beveled_box(f"Trim_{sx}", (sx, -0.45, -0.04), (0.022, 0.03, 3.10), gold_soft, 0.004)
    # Losange discret sous le sommet
    k = add_beveled_box("TopDiamond", (0.0, -0.47, 1.24), (0.12, 0.04, 0.12), gold_soft, 0.008)
    k.rotation_euler = (0.0, math.radians(45.0), 0.0)

    out = os.path.join(OUT_DIR, "monolith_wall_alg01.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [MONOLITH V1.2b]", out)


def render_pillar_25d():
    """Sculpted gothic support pillar (256x512) with capital, fluting & base."""
    reset_cycles(256, 512, ortho_scale=6.4, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkTrim", (0.92, 0.95, 1.0, 1.0), 1.10)
    gold = make_emit_mat("GoldFissure", (0.90, 0.78, 0.48, 1.0), 1.12)

    add_beveled_box("Shaft", (0.0, 0.0, 0.0), (1.05, 0.75, 5.4), obs, 0.05)
    add_beveled_box("Capital", (0.0, -0.08, 2.75), (1.65, 0.92, 0.58), obs, 0.05)
    add_beveled_box("Base", (0.0, -0.08, -2.75), (1.65, 0.92, 0.62), obs, 0.05)
    add_beveled_box("CapLine", (0.0, -0.52, 3.00), (1.68, 0.06, 0.06), chalk, 0.008)
    add_beveled_box("CenterVein", (0.0, -0.40, 0.0), (0.04, 0.04, 4.7), gold, 0.006)

    out = os.path.join(OUT_DIR, "pillar_column_25d.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


def render_cornice_25d():
    """Sculpted beveled obsidian bridge/cornice (384x128) with downward shadow depth & champagne hairline."""
    reset_cycles(384, 128, ortho_scale=4.8, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkWalk", (0.95, 0.97, 1.0, 1.0), 1.25)
    gold = make_emit_mat("GoldLine", (0.90, 0.78, 0.48, 1.0), 1.14)

    add_beveled_box("TopSlab", (0.0, 0.0, 0.44), (4.55, 0.72, 0.42), obs, 0.04)
    add_beveled_box("UnderBevel", (0.0, 0.12, 0.06), (3.85, 0.52, 0.46), obs, 0.06)
    add_beveled_box("WalkEdge", (0.0, -0.38, 0.64), (4.60, 0.08, 0.07), chalk, 0.01)
    add_beveled_box("GoldInlay", (0.0, -0.37, 0.36), (3.40, 0.05, 0.04), gold, 0.006)
    k = add_beveled_box("Keystone", (0.0, -0.40, 0.36), (0.16, 0.06, 0.16), gold, 0.01)
    k.rotation_euler = (0.0, math.radians(45.0), 0.0)

    out = os.path.join(OUT_DIR, "ledge_cornice_25d.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


def main():
    t0 = time.time()
    print("=== RENDERING V1.2b REFINED GOTHIC ARCHES & MONOLITH (BLENDER 5.3.0 CYCLES) ===")
    render_arch_transition("left")
    render_arch_transition("right")
    render_monolith_alg01()
    print(f"=== V1.2b ARCH REFINEMENT COMPLETE in {time.time()-t0:.1f}s ===")


if __name__ == "__main__":
    main()
