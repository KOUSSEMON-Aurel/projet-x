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


def render_arch_transition(side: str):
    """Full floor-to-ceiling sculpted gothic archway framing West or East passage cleanly (384x960)."""
    reset_cycles(384, 960, ortho_scale=10.0, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkRim", (0.94, 0.96, 0.99, 1.0), 1.15)
    gold = make_emit_mat("GoldTrim", (0.90, 0.78, 0.48, 1.0), 1.12)

    sign = -1.0 if side == "left" else 1.0
    # Outer monumental stone jamb (flush with room edge)
    add_beveled_box("OuterJamb", (sign * 1.15, 0.2, 0.0), (1.70, 0.85, 10.0), obs, 0.05)
    # Recessed inner fluted column
    add_beveled_box("InnerFlute", (sign * 0.22, 0.35, 0.0), (0.42, 0.55, 9.8), obs, 0.04)
    # Sculpted gothic lintel arch curving smoothly into ceiling (ZERO abrupt square cut!)
    for i in range(14):
        u = i / 13.0
        ang = u * math.pi * 0.5
        ax = sign * (1.85 - math.sin(ang) * 1.95)
        az = 2.0 + math.cos(ang) * 2.85
        seg = add_beveled_box(f"ArchVoussoir_{i}", (ax, 0.12, az), (0.52, 0.72, 0.62), obs, 0.04)
        seg.rotation_euler = (0.0, sign * ang * 0.85, 0.0)
        # Fine champagne gothic rib along inner curve
        rib = add_beveled_box(f"ArchRib_{i}", (ax - sign * 0.14, -0.26, az - 0.10), (0.045, 0.05, 0.52), gold, 0.008)
        rib.rotation_euler = (0.0, sign * ang * 0.85, 0.0)

    # Top spandrel fill cleanly to top edge
    add_beveled_box("TopSpandrel", (sign * 0.55, 0.45, 4.45), (3.2, 0.65, 1.35), obs, 0.04)
    # Crisp chalk vertical edge line + subtle champagne diamond ornaments
    add_beveled_box("ChalkInnerEdge", (sign * 0.02, -0.28, -0.6), (0.045, 0.04, 7.6), chalk, 0.006)
    for kz in [-3.2, -1.2, 0.8]:
        k = add_beveled_box(f"Knot_{kz}", (sign * 0.55, -0.32, kz), (0.16, 0.08, 0.16), gold, 0.01)
        k.rotation_euler = (0.0, math.radians(45.0), 0.0)
    # Base plinth
    add_beveled_box("PlinthBase", (sign * 0.72, 0.0, -4.65), (2.2, 0.95, 0.75), obs, 0.05)

    out = os.path.join(OUT_DIR, f"arch_transition_{side}.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


def render_monolith_alg01():
    """Monumental sculpted obsidian obstacle wall (256x384) for Alg01_Seuil mandatory 5A balance puzzle."""
    reset_cycles(256, 384, ortho_scale=4.2, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkTop", (0.95, 0.97, 1.0, 1.0), 1.25)
    gold = make_emit_mat("GoldInlay", (0.90, 0.78, 0.48, 1.0), 1.15)

    # Tapered stepped obsidian monolith block
    add_beveled_box("CoreWall", (0.0, 0.0, -0.08), (2.25, 0.85, 3.85), obs, 0.06)
    add_beveled_box("InnerRecess", (0.0, -0.38, -0.10), (1.72, 0.18, 3.30), obs, 0.04)
    # Razor-crisp chalk top walkable ledge
    add_beveled_box("ChalkCap", (0.0, -0.42, 1.84), (2.32, 0.16, 0.085), chalk, 0.01)
    # Subtle champagne '=' relief carved into the monolith face (visual storytelling: use '=' to clear!)
    add_beveled_box("EqTop", (0.0, -0.49, 0.22), (0.88, 0.06, 0.10), gold, 0.015)
    add_beveled_box("EqBot", (0.0, -0.49, -0.10), (0.88, 0.06, 0.10), gold, 0.015)
    # Vertical hairline frames
    for sx in [-0.95, 0.95]:
        add_beveled_box(f"Trim_{sx}", (sx, -0.46, -0.05), (0.035, 0.04, 3.45), gold, 0.005)

    out = os.path.join(OUT_DIR, "monolith_wall_alg01.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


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
    print("=== RENDERING 2.5D ARCHITECTURE KIT (BLENDER 5.3.0 CYCLES) ===")
    render_arch_transition("left")
    render_arch_transition("right")
    render_monolith_alg01()
    render_pillar_25d()
    render_cornice_25d()
    print(f"=== 2.5D ARCH KIT COMPLETE in {time.time()-t0:.1f}s ===")


if __name__ == "__main__":
    main()
