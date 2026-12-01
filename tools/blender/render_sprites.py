import math
import os
import tempfile
import bpy
import bmesh
from mathutils import Euler


OUTPUT_DIR = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "..", "public", "assets", "sprites")
)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def setup_render(width: int, height: int):
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.filter_size = 0.01
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    if hasattr(scene, "eevee"):
        scene.eevee.taa_render_samples = 8


def setup_lighting():
    # World ambient subtle deep blue
    world = bpy.data.worlds.new("SpriteWorld")
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (0.04, 0.07, 0.14, 1.0)
        bg.inputs["Strength"].default_value = 0.9

    def add_light(name, kind, loc, rot, energy, color, size=2.0):
        ldata = bpy.data.lights.new(name=name, type=kind)
        ldata.energy = energy
        ldata.color = color
        if hasattr(ldata, "size"):
            ldata.size = size
        lobj = bpy.data.objects.new(name=name, object_data=ldata)
        lobj.location = loc
        lobj.rotation_euler = rot
        bpy.context.collection.objects.link(lobj)
        return lobj

    # Key light: warm gold-white from top-front-right
    add_light("KeyLight", "AREA", (3.2, -4.0, 3.6), (0.9, 0.0, 0.65), 140.0, (1.0, 0.92, 0.78), 2.5)
    # Rim light: cool cyan from back-left for Dead Cells edge pop
    add_light("RimLight", "AREA", (-3.5, 2.5, 2.2), (1.1, 0.0, -2.2), 180.0, (0.2, 0.85, 1.0), 2.0)
    # Bottom fill: subtle indigo
    add_light("FillLight", "AREA", (0.0, -3.5, -2.8), (2.2, 0.0, 0.0), 55.0, (0.45, 0.55, 1.0), 3.0)


def setup_camera(ortho_scale: float):
    cdata = bpy.data.cameras.new("OrthoCam")
    cdata.type = "ORTHO"
    cdata.ortho_scale = ortho_scale
    cam = bpy.data.objects.new("OrthoCam", cdata)
    cam.location = (0.0, -7.0, 0.0)
    cam.rotation_euler = (math.pi / 2.0, 0.0, 0.0)
    bpy.context.collection.objects.link(cam)
    bpy.context.scene.camera = cam
    return cam


def make_material(name, base_color, metallic=0.6, roughness=0.25, emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission_color is not None:
            bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name, size_xyz, loc, mat, rot=(0.0, 0.0, 0.0)):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size_xyz, verts=bm.verts)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def add_octahedron(name, radius_xyz, loc, mat, rot=(0.0, 0.0, 0.0)):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    verts = [
        bm.verts.new((0.0, 0.0, radius_xyz[2])),
        bm.verts.new((0.0, 0.0, -radius_xyz[2])),
        bm.verts.new((radius_xyz[0], 0.0, 0.0)),
        bm.verts.new((-radius_xyz[0], 0.0, 0.0)),
        bm.verts.new((0.0, radius_xyz[1], 0.0)),
        bm.verts.new((0.0, -radius_xyz[1], 0.0)),
    ]
    faces = [
        (0, 2, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2),
        (1, 4, 2), (1, 3, 4), (1, 5, 3), (1, 2, 5),
    ]
    for f in faces:
        bm.faces.new([verts[i] for i in f])
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = loc
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def assemble_sheet(frame_paths, frame_w: int, frame_h: int, out_path: str):
    count = len(frame_paths)
    sheet_w = frame_w * count
    sheet_buf = [0.0] * (sheet_w * frame_h * 4)

    for idx, fpath in enumerate(frame_paths):
        img = bpy.data.images.load(fpath)
        px = list(img.pixels)
        for y in range(frame_h):
            src_row = y * frame_w * 4
            dst_row = (y * sheet_w + idx * frame_w) * 4
            sheet_buf[dst_row : dst_row + frame_w * 4] = px[src_row : src_row + frame_w * 4]
        bpy.data.images.remove(img)

    out_img = bpy.data.images.new("Sheet", width=sheet_w, height=frame_h, alpha=True)
    out_img.pixels.foreach_set(sheet_buf)
    out_img.filepath_raw = out_path
    out_img.file_format = "PNG"
    out_img.save()
    bpy.data.images.remove(out_img)
    print(f"Saved {out_path} ({sheet_w}x{frame_h})")


def render_frames_to_sheet(frame_w: int, frame_h: int, num_frames: int, pose_fn, out_name: str):
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmpdir:
        paths = []
        for i in range(num_frames):
            pose_fn(i)
            fpath = os.path.join(tmpdir, f"frame_{i:02d}.png")
            bpy.context.scene.render.filepath = fpath
            bpy.ops.render.render(write_still=True)
            paths.append(fpath)
        assemble_sheet(paths, frame_w, frame_h, os.path.join(OUTPUT_DIR, out_name))


def build_and_render_hero():
    clear_scene()
    setup_render(64, 64)
    setup_lighting()
    setup_camera(2.4)

    mat_slate = make_material("HeroSlate", (0.14, 0.22, 0.36), metallic=0.85, roughness=0.22)
    mat_gold = make_material("HeroGold", (0.98, 0.78, 0.22), metallic=0.92, roughness=0.18, emission_color=(1.0, 0.75, 0.15), emission_strength=0.45)
    mat_cyan = make_material("HeroCyan", (0.2, 0.85, 1.0), metallic=0.1, roughness=0.1, emission_color=(0.22, 0.88, 1.0), emission_strength=2.8)
    mat_cape = make_material("HeroCape", (0.08, 0.55, 0.92), metallic=0.3, roughness=0.35, emission_color=(0.15, 0.72, 1.0), emission_strength=1.1)

    root = bpy.data.objects.new("HeroRoot", None)
    bpy.context.collection.objects.link(root)

    core = add_octahedron("HeroCore", (0.24, 0.24, 0.32), (0.0, 0.0, 0.08), mat_cyan)
    blade_a = add_box("BladeA", (0.16, 0.18, 1.48), (0.0, 0.0, 0.0), mat_slate, (0.0, 0.52, 0.0))
    blade_b = add_box("BladeB", (0.16, 0.16, 1.48), (0.0, 0.0, 0.0), mat_slate, (0.0, -0.52, 0.0))
    crown = add_octahedron("Crown", (0.16, 0.16, 0.16), (0.0, 0.0, 0.68), mat_gold)
    foot_l = add_box("FootL", (0.14, 0.14, 0.42), (-0.28, 0.0, -0.52), mat_gold, (0.0, 0.3, 0.0))
    foot_r = add_box("FootR", (0.14, 0.14, 0.42), (0.28, 0.0, -0.52), mat_gold, (0.0, -0.3, 0.0))

    cape1 = add_box("Cape1", (0.36, 0.1, 0.16), (-0.34, 0.12, 0.16), mat_cape)
    cape2 = add_box("Cape2", (0.34, 0.08, 0.13), (-0.64, 0.14, 0.12), mat_cape)
    cape3 = add_box("Cape3", (0.28, 0.06, 0.1), (-0.9, 0.16, 0.08), mat_cyan)
    slash_arc = add_octahedron("SlashArc", (0.42, 0.08, 0.68), (0.68, -0.1, 0.08), mat_gold)

    for o in [core, blade_a, blade_b, crown, foot_l, foot_r, cape1, cape2, cape3, slash_arc]:
        o.parent = root

    def pose(i: int):
        root.location = (0.0, 0.0, 0.0)
        root.rotation_euler = (0.0, 0.0, 0.0)
        root.scale = (1.0, 1.0, 1.0)
        blade_a.rotation_euler = (0.0, 0.52, 0.0)
        blade_b.rotation_euler = (0.0, -0.52, 0.0)
        foot_l.location = (-0.28, 0.0, -0.52)
        foot_r.location = (0.28, 0.0, -0.52)
        slash_arc.hide_render = True

        wave = math.sin(i * 1.57)
        cape1.location = (-0.34, 0.12, 0.16 + wave * 0.04)
        cape2.location = (-0.64, 0.14, 0.10 - wave * 0.06)
        cape3.location = (-0.90, 0.16, 0.04 + wave * 0.08)

        if i < 4:  # Idle
            root.location.z = math.sin(i * math.pi / 2.0) * 0.06
            crown.location.z = 0.68 + math.sin(i * math.pi / 2.0) * 0.05
        elif i < 8:  # Run
            t = (i - 4) * math.pi / 2.0
            root.rotation_euler = (0.0, 0.24, 0.0)
            root.location.z = abs(math.sin(t)) * 0.08
            foot_l.location = (-0.22 + math.sin(t) * 0.24, 0.0, -0.50 + max(0.0, math.cos(t)) * 0.14)
            foot_r.location = (0.22 - math.sin(t) * 0.24, 0.0, -0.50 + max(0.0, -math.cos(t)) * 0.14)
        elif i == 8:  # Jump
            root.location.z = 0.1
            root.scale = (0.92, 1.0, 1.12)
            blade_a.rotation_euler = (0.0, 0.36, 0.0)
            blade_b.rotation_euler = (0.0, -0.36, 0.0)
        elif i == 9:  # Fall
            root.location.z = -0.05
            blade_a.rotation_euler = (0.0, 0.72, 0.0)
            blade_b.rotation_euler = (0.0, -0.72, 0.0)
            cape1.location.z = 0.30
            cape2.location.z = 0.38
            cape3.location.z = 0.44
        elif i == 10:  # Dash
            root.rotation_euler = (0.0, 0.65, 0.0)
            root.scale = (1.18, 1.0, 0.85)
            cape1.location = (-0.42, 0.12, 0.02)
            cape2.location = (-0.78, 0.14, 0.0)
            cape3.location = (-1.10, 0.16, -0.02)
        else:  # Attack (11)
            root.rotation_euler = (0.0, 0.32, 0.0)
            blade_a.rotation_euler = (0.0, 0.95, 0.0)
            blade_b.rotation_euler = (0.0, -0.15, 0.0)
            slash_arc.hide_render = False

    render_frames_to_sheet(64, 64, 12, pose, "hero-x.png")


def build_and_render_enemy_mirror():
    clear_scene()
    setup_render(64, 64)
    setup_lighting()
    setup_camera(2.3)

    mat_violet = make_material("MirrorViolet", (0.58, 0.25, 0.95), metallic=0.85, roughness=0.16, emission_color=(0.65, 0.28, 1.0), emission_strength=1.4)
    mat_silver = make_material("MirrorSilver", (0.78, 0.86, 0.96), metallic=0.95, roughness=0.1)

    core = add_octahedron("MirrorCore", (0.38, 0.25, 0.62), (0.0, 0.0, 0.0), mat_violet)
    frame_a = add_box("FrameA", (0.9, 0.12, 0.12), (0.0, 0.0, 0.55), mat_silver, (0.0, 0.45, 0.0))
    frame_b = add_box("FrameB", (0.9, 0.12, 0.12), (0.0, 0.0, -0.55), mat_silver, (0.0, -0.45, 0.0))
    shard_l = add_octahedron("ShardL", (0.14, 0.14, 0.28), (-0.72, 0.0, 0.0), mat_silver)
    shard_r = add_octahedron("ShardR", (0.14, 0.14, 0.28), (0.72, 0.0, 0.0), mat_silver)

    def pose(i: int):
        a = (i / 6.0) * math.pi * 2.0
        core.location.z = math.sin(a) * 0.08
        core.rotation_euler = (0.0, 0.0, a * 0.5)
        frame_a.rotation_euler = (0.0, 0.45 + math.sin(a) * 0.18, 0.0)
        frame_b.rotation_euler = (0.0, -0.45 - math.sin(a) * 0.18, 0.0)
        shard_l.location = (-0.72, math.sin(a) * 0.2, math.cos(a) * 0.22)
        shard_r.location = (0.72, -math.sin(a) * 0.2, -math.cos(a) * 0.22)

    render_frames_to_sheet(64, 64, 6, pose, "enemy-mirror.png")


def build_and_render_enemy_sentinel():
    clear_scene()
    setup_render(64, 64)
    setup_lighting()
    setup_camera(2.3)

    mat_obs = make_material("Obsidian", (0.12, 0.14, 0.2), metallic=0.85, roughness=0.3)
    mat_amber = make_material("Amber", (0.98, 0.58, 0.12), metallic=0.8, roughness=0.2, emission_color=(1.0, 0.55, 0.1), emission_strength=1.8)

    body = add_octahedron("SentinelBody", (0.48, 0.48, 0.58), (0.0, 0.0, 0.0), mat_obs)
    eye = add_box("Eye", (0.34, 0.56, 0.14), (0.0, -0.1, 0.05), mat_amber)
    plate_l = add_box("PlateL", (0.16, 0.28, 0.64), (-0.64, 0.0, 0.0), mat_amber)
    plate_r = add_box("PlateR", (0.16, 0.28, 0.64), (0.64, 0.0, 0.0), mat_amber)

    def pose(i: int):
        a = (i / 6.0) * math.pi * 2.0
        bob = math.sin(a) * 0.08
        body.location.z = bob
        eye.location.z = 0.05 + bob
        plate_l.location = (-0.64, math.sin(a) * 0.15, bob + math.cos(a) * 0.12)
        plate_r.location = (0.64, -math.sin(a) * 0.15, bob - math.cos(a) * 0.12)

    render_frames_to_sheet(64, 64, 6, pose, "enemy-sentinel.png")


def build_and_render_boss_mirror():
    clear_scene()
    setup_render(96, 96)
    setup_lighting()
    setup_camera(3.2)

    mat_dark = make_material("BossDark", (0.11, 0.12, 0.22), metallic=0.9, roughness=0.2)
    mat_gold = make_material("BossGold", (0.96, 0.76, 0.22), metallic=0.92, roughness=0.18, emission_color=(1.0, 0.75, 0.15), emission_strength=0.6)
    mat_violet = make_material("BossViolet", (0.72, 0.3, 1.0), metallic=0.5, roughness=0.15, emission_color=(0.78, 0.35, 1.0), emission_strength=2.2)
    mat_cyan = make_material("BossCyan", (0.2, 0.92, 1.0), metallic=0.1, roughness=0.1, emission_color=(0.2, 0.92, 1.0), emission_strength=3.4)
    mat_danger = make_material("BossDanger", (1.0, 0.2, 0.42), metallic=0.2, roughness=0.15, emission_color=(1.0, 0.2, 0.45), emission_strength=3.5)

    root = bpy.data.objects.new("BossRoot", None)
    bpy.context.collection.objects.link(root)

    left_wing = add_octahedron("WingL", (0.42, 0.32, 1.05), (-0.34, 0.0, 0.0), mat_dark)
    right_wing = add_octahedron("WingR", (0.42, 0.32, 1.05), (0.34, 0.0, 0.0), mat_dark)
    core = add_octahedron("BossCore", (0.3, 0.3, 0.56), (0.0, -0.08, 0.0), mat_violet)
    crest = add_octahedron("Crest", (0.28, 0.2, 0.38), (0.0, 0.0, 1.15), mat_gold)

    shards = [
        add_octahedron("Shard0", (0.16, 0.16, 0.36), (-1.05, 0.0, 0.55), mat_gold),
        add_octahedron("Shard1", (0.16, 0.16, 0.36), (1.05, 0.0, 0.55), mat_gold),
        add_octahedron("Shard2", (0.16, 0.16, 0.36), (-1.05, 0.0, -0.55), mat_violet),
        add_octahedron("Shard3", (0.16, 0.16, 0.36), (1.05, 0.0, -0.55), mat_violet),
    ]
    for o in [left_wing, right_wing, core, crest, *shards]:
        o.parent = root

    def set_mat(obj, mat):
        obj.data.materials.clear()
        obj.data.materials.append(mat)

    def pose(i: int):
        root.location = (0.0, 0.0, 0.0)
        root.rotation_euler = Euler((0.0, 0.0, 0.0))
        left_wing.location = (-0.34, 0.0, 0.0)
        right_wing.location = (0.34, 0.0, 0.0)
        set_mat(core, mat_violet)

        if i < 4:  # Idle
            a = (i / 4.0) * math.pi * 2.0
            root.location.z = math.sin(a) * 0.08
            for k, s in enumerate(shards):
                ang = a + k * (math.pi / 2.0)
                s.location = (math.cos(ang) * 1.05, math.sin(ang) * 0.2, math.sin(ang) * 0.68)
        elif i < 6:  # Telegraph (shards pull tight, crimson core)
            set_mat(core, mat_danger)
            tight = 0.72 if i == 4 else 0.58
            root.location.z = -0.06
            for k, s in enumerate(shards):
                sx = -tight if k % 2 == 0 else tight
                sz = 0.45 if k < 2 else -0.45
                s.location = (sx, -0.1, sz)
        elif i == 6:  # Dash charge
            set_mat(core, mat_danger)
            root.rotation_euler = Euler((0.0, 0.38, 0.0))
            for k, s in enumerate(shards):
                s.location = (-1.15, 0.0, (k - 1.5) * 0.35)
        else:  # Stun / vulnerable (wings split open, cyan core exposed)
            set_mat(core, mat_cyan)
            left_wing.location = (-0.66, 0.0, -0.1)
            right_wing.location = (0.66, 0.0, -0.1)
            for k, s in enumerate(shards):
                sx = -1.25 if k % 2 == 0 else 1.25
                sz = -0.75 if k >= 2 else -0.45
                s.location = (sx, 0.0, sz)

    render_frames_to_sheet(96, 96, 8, pose, "boss-mirror.png")


if __name__ == "__main__":
    build_and_render_hero()
    build_and_render_enemy_mirror()
    build_and_render_enemy_sentinel()
    build_and_render_boss_mirror()
    print("All Blender 3D->pixel spritesheets generated successfully.")
