#!/usr/bin/env python3
"""
Projet X v3.0 — Blender Cycles 4K GPU Optical & Luminous Mathematical Art Generator.

Designed to run at 4K (4096x4096 -> Lanczos-3 SSAA 2048x2048) for the 7 monumental
domain celestial sculptures and 2K (2048x2048 -> Lanczos-3 SSAA 1024x1024) for the
7 combat/interaction VFX sprites on NVIDIA Colab GPU (OptiX/CUDA) or local Blender 5.3.1.

Pipeline guarantees:
- Pure mathematical optics on 100% transparent RGBA background (film_transparent=True).
- Cycles Light-Path studio reflection dome (visible to Glossy/Transmission rays only,
  pure transparent void to Camera rays) for museum-grade glass refraction & metallic gold.
- 32-bit float HDR Cycles render -> selective high-threshold multi-scale optical bloom ->
  smooth radial border fade (zero square clipping) -> premultiplied Lanczos-3 2x SSAA
  downsample -> AgX-inspired filmic rolloff -> exact straight-alpha PNG compatible with
  both Godot BLEND_MODE_ADD and BLEND_MODE_MIX.

Usage:
    blender --background --python game/tools/render_blender_optical_assets.py -- --device GPU --quality 4k
    blender --background --python game/tools/render_blender_optical_assets.py -- --device AUTO --only sculpture_origin_orrery
"""

import argparse
import math
import os
import sys
import tempfile
import time

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector


SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
OUT_DIR = os.path.join(PROJECT_ROOT, "game", "assets", "optical")


def parse_args():
    argv = sys.argv
    if "--" in argv:
        argv = argv[argv.index("--") + 1 :]
    else:
        argv = []
    p = argparse.ArgumentParser(description="Render Projet X v3.0 4K optical assets in Blender Cycles")
    p.add_argument("--only", type=str, default="", help="Comma-separated asset stems to render")
    p.add_argument("--device", type=str, default="AUTO", choices=["AUTO", "GPU", "CPU"],
                   help="Cycles compute device preference")
    p.add_argument("--quality", type=str, default="4k", choices=["4k", "preview"],
                   help="4k = 4096->2048 sculptures & 2048->1024 VFX (128s); preview = 768/512 (32s)")
    p.add_argument("--samples-scale", type=float, default=1.0, help="Multiplier on sample count")
    p.add_argument("--out-dir", type=str, default=OUT_DIR, help="Output directory for PNGs")
    return p.parse_args(argv)


# ---------------------------------------------------------------------------
# Color helpers
# ---------------------------------------------------------------------------

def hex_to_linear(hex_str: str) -> tuple[float, float, float]:
    h = hex_str.lstrip("#")
    r = int(h[0:2], 16) / 255.0
    g = int(h[2:4], 16) / 255.0
    b = int(h[4:6], 16) / 255.0
    def to_lin(c: float) -> float:
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (to_lin(r), to_lin(g), to_lin(b))


def rgba_lin(hex_str: str, a: float = 1.0) -> tuple[float, float, float, float]:
    r, g, b = hex_to_linear(hex_str)
    return (r, g, b, a)


# ---------------------------------------------------------------------------
# Cycles Device Configuration & Studio Reflection World
# ---------------------------------------------------------------------------

_ACTIVE_DEVICE = "CPU"


def configure_cycles_device(scene, pref: str) -> str:
    global _ACTIVE_DEVICE
    scene.render.engine = "CYCLES"
    if pref == "CPU":
        scene.cycles.device = "CPU"
        _ACTIVE_DEVICE = "CPU"
        return "CPU"

    try:
        cprefs = bpy.context.preferences.addons["cycles"].preferences
        for backend in ("OPTIX", "CUDA"):
            try:
                cprefs.compute_device_type = backend
                cprefs.get_devices()
                gpu_devs = [d for d in cprefs.devices if d.type == backend]
                if gpu_devs:
                    for d in cprefs.devices:
                        d.use = (d.type == backend)
                    scene.cycles.device = "GPU"
                    _ACTIVE_DEVICE = f"GPU/{backend}:{gpu_devs[0].name}"
                    return _ACTIVE_DEVICE
            except Exception:
                continue
    except Exception:
        pass

    scene.cycles.device = "CPU"
    _ACTIVE_DEVICE = "CPU"
    return "CPU"


def setup_optical_reflection_world(scene, warm_hex="#FFF0D0", cool_hex="#7CA8FF", boost: float = 1.35):
    """
    Camera rays see pure transparent black (0,0,0), while Glossy & Transmission rays
    reflect a sculptural high-contrast studio reflection dome -> dazzling glass caustics
    and brushed metallic astrolabe gold on 100% transparent alpha!
    """
    world = bpy.data.worlds.new("OpticalReflectionWorld")
    scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputWorld")
    n_lp = nt.nodes.new("ShaderNodeLightPath")
    n_tc = nt.nodes.new("ShaderNodeTexCoord")
    n_sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(n_tc.outputs["Generated"], n_sep.inputs["Vector"])

    # High-contrast specular reflection strips along Z & X for jewel-like metallic/glass highlights
    n_wave = nt.nodes.new("ShaderNodeTexWave")
    n_wave.wave_type = "BANDS"
    n_wave.bands_direction = "DIAGONAL"
    n_wave.inputs["Scale"].default_value = 3.2
    n_wave.inputs["Distortion"].default_value = 0.8
    nt.links.new(n_tc.outputs["Generated"], n_wave.inputs["Vector"])

    n_ramp = nt.nodes.new("ShaderNodeValToRGB")
    cr = n_ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = (0.015, 0.020, 0.035, 1.0)
    cr.elements[1].position = 0.62
    cr.elements[1].color = rgba_lin(cool_hex, 1.0)
    e2 = cr.elements.new(0.84)
    e2.color = rgba_lin(warm_hex, 1.0)
    e3 = cr.elements.new(0.95)
    e3.color = (1.0, 0.99, 0.96, 1.0)
    nt.links.new(n_wave.outputs["Fac"], n_ramp.inputs["Fac"])

    n_bg_refl = nt.nodes.new("ShaderNodeBackground")
    nt.links.new(n_ramp.outputs["Color"], n_bg_refl.inputs["Color"])
    n_bg_refl.inputs["Strength"].default_value = boost

    n_bg_void = nt.nodes.new("ShaderNodeBackground")
    n_bg_void.inputs["Color"].default_value = (0.0, 0.0, 0.0, 1.0)
    n_bg_void.inputs["Strength"].default_value = 0.0

    # Camera rays get void; reflection/refraction rays get studio dome
    n_mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(n_lp.outputs["Is Camera Ray"], n_mix.inputs["Fac"])
    nt.links.new(n_bg_refl.outputs["Background"], n_mix.inputs[1])
    nt.links.new(n_bg_void.outputs["Background"], n_mix.inputs[2])
    nt.links.new(n_mix.outputs["Shader"], n_out.inputs["Surface"])


def reset_scene(res: int, samples: int, device_pref: str, ortho: bool = False,
                cam_loc=(0.0, -7.8, 0.0), cam_target=(0.0, 0.0, 0.0),
                lens: float = 55.0, ortho_scale: float = 6.4,
                refl_warm="#FFF0D0", refl_cool="#7CA8FF", refl_boost: float = 1.45):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    configure_cycles_device(scene, device_pref)

    scene.cycles.samples = max(12, samples)
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.015
    scene.cycles.use_denoising = True
    try:
        scene.cycles.denoiser = "OPENIMAGEDENOISE"
        if hasattr(scene.cycles, "denoising_use_gpu"):
            scene.cycles.denoising_use_gpu = ("GPU" in _ACTIVE_DEVICE)
    except Exception:
        pass
    try:
        scene.cycles.use_auto_tile = True
        scene.cycles.tile_size = 4096 if "GPU" in _ACTIVE_DEVICE else 2048
    except Exception:
        pass
    scene.cycles.max_bounces = 10
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 6
    scene.cycles.transmission_bounces = 10
    scene.cycles.transparent_max_bounces = 14
    scene.cycles.sample_clamp_direct = 20.0
    scene.cycles.sample_clamp_indirect = 8.0

    scene.render.resolution_x = res
    scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "OPEN_EXR"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "32"

    setup_optical_reflection_world(scene, refl_warm, refl_cool, refl_boost)

    cam_data = bpy.data.cameras.new("Cam")
    cam_data.type = "ORTHO" if ortho else "PERSP"
    cam_data.lens = lens
    cam_data.ortho_scale = ortho_scale
    cam_data.clip_start = 0.05
    cam_data.clip_end = 100.0
    cam_obj = bpy.data.objects.new("Cam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = Vector(cam_loc)
    direction = Vector(cam_target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    return scene, cam_obj


def add_area_light(name: str, loc, target, color_hex: str, energy: float, size: float = 3.0):
    ld = bpy.data.lights.new(name, type="AREA")
    ld.color = hex_to_linear(color_hex)
    ld.energy = energy
    ld.shape = "DISK"
    ld.size = size
    obj = bpy.data.objects.new(name, ld)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(loc)
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    return obj


def add_studio_optical_rig(key_hex="#FFF4DC", rim_hex="#9CC8FF", fill_hex="#F2D29B", strength=1.0):
    add_area_light("KeyLight", (4.8, -5.2, 5.4), (0, 0, 0), key_hex, 420.0 * strength, size=3.4)
    add_area_light("RimLight", (-5.4, 4.4, 3.6), (0, 0, 0), rim_hex, 520.0 * strength, size=2.8)
    add_area_light("UnderFill", (0.6, -4.4, -5.0), (0, 0, 0), fill_hex, 190.0 * strength, size=4.0)


# ---------------------------------------------------------------------------
# High-Contrast Museum-Grade Optical Shaders (Cycles)
# ---------------------------------------------------------------------------

def mat_optical_glass(name: str, tint_hex: str, rim_hex: str, ior: float = 1.54,
                      rim_emit: float = 4.2, core_emit: float = 0.10, fresnel_pow: float = 2.8,
                      thin_film_ior: float = 1.72, base_alpha: float = 0.30, roughness: float = 0.04):
    """Deep jewel-tinted 3D refractive glass with blazing Fresnel caustic rims."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_lw = nt.nodes.new("ShaderNodeLayerWeight")
    n_lw.inputs["Blend"].default_value = 0.36

    n_pow = nt.nodes.new("ShaderNodeMath")
    n_pow.operation = "POWER"
    n_pow.inputs[1].default_value = fresnel_pow
    nt.links.new(n_lw.outputs["Facing"], n_pow.inputs[0])

    n_transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    n_transp.inputs["Color"].default_value = rgba_lin(tint_hex, 1.0)

    n_glass = nt.nodes.new("ShaderNodeBsdfPrincipled")
    n_glass.inputs["Base Color"].default_value = rgba_lin(tint_hex, 1.0)
    n_glass.inputs["Roughness"].default_value = roughness
    n_glass.inputs["IOR"].default_value = ior
    n_glass.inputs["Transmission Weight"].default_value = 0.94
    if "Transmission Dispersion Scale" in n_glass.inputs:
        n_glass.inputs["Transmission Dispersion Scale"].default_value = 0.28
    if "Coat Weight" in n_glass.inputs:
        n_glass.inputs["Coat Weight"].default_value = 0.85
        n_glass.inputs["Coat Roughness"].default_value = 0.03
    if "Thin Film IOR" in n_glass.inputs:
        n_glass.inputs["Thin Film IOR"].default_value = thin_film_ior
    n_glass.inputs["Emission Color"].default_value = rgba_lin(tint_hex, 1.0)
    n_glass.inputs["Emission Strength"].default_value = core_emit

    n_alpha_add = nt.nodes.new("ShaderNodeMath")
    n_alpha_add.operation = "MULTIPLY_ADD"
    n_alpha_add.use_clamp = True
    n_alpha_add.inputs[1].default_value = 1.0 - base_alpha
    n_alpha_add.inputs[2].default_value = base_alpha
    nt.links.new(n_pow.outputs["Value"], n_alpha_add.inputs[0])

    n_mix_body = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(n_alpha_add.outputs["Value"], n_mix_body.inputs["Fac"])
    nt.links.new(n_transp.outputs["BSDF"], n_mix_body.inputs[1])
    nt.links.new(n_glass.outputs["BSDF"], n_mix_body.inputs[2])

    n_rim_str = nt.nodes.new("ShaderNodeMath")
    n_rim_str.operation = "MULTIPLY"
    n_rim_str.inputs[1].default_value = rim_emit
    nt.links.new(n_pow.outputs["Value"], n_rim_str.inputs[0])

    n_rim_emit = nt.nodes.new("ShaderNodeEmission")
    n_rim_emit.inputs["Color"].default_value = rgba_lin(rim_hex, 1.0)
    nt.links.new(n_rim_str.outputs["Value"], n_rim_emit.inputs["Strength"])

    n_add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(n_mix_body.outputs["Shader"], n_add.inputs[0])
    nt.links.new(n_rim_emit.outputs["Emission"], n_add.inputs[1])
    nt.links.new(n_add.outputs["Shader"], n_out.inputs["Surface"])
    return mat


def mat_luminous_brass(name: str, base_hex: str = "#C99A4E", rim_hex: str = "#FFF4D6",
                       base_emit: float = 0.12, rim_emit: float = 2.6, roughness: float = 0.13):
    """High-contrast sculpted watchmaking gold/brass with deep shadows & crisp Fresnel gleams."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_lw = nt.nodes.new("ShaderNodeLayerWeight")
    n_lw.inputs["Blend"].default_value = 0.34

    n_pow = nt.nodes.new("ShaderNodeMath")
    n_pow.operation = "POWER"
    n_pow.inputs[1].default_value = 3.0
    nt.links.new(n_lw.outputs["Facing"], n_pow.inputs[0])

    n_bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    n_bsdf.inputs["Base Color"].default_value = rgba_lin(base_hex, 1.0)
    n_bsdf.inputs["Metallic"].default_value = 0.96
    n_bsdf.inputs["Roughness"].default_value = roughness
    if "Coat Weight" in n_bsdf.inputs:
        n_bsdf.inputs["Coat Weight"].default_value = 0.60
        n_bsdf.inputs["Coat Roughness"].default_value = 0.04
    n_bsdf.inputs["Emission Color"].default_value = rgba_lin(base_hex, 1.0)
    n_bsdf.inputs["Emission Strength"].default_value = base_emit

    n_rim_str = nt.nodes.new("ShaderNodeMath")
    n_rim_str.operation = "MULTIPLY"
    n_rim_str.inputs[1].default_value = rim_emit
    nt.links.new(n_pow.outputs["Value"], n_rim_str.inputs[0])

    n_rim = nt.nodes.new("ShaderNodeEmission")
    n_rim.inputs["Color"].default_value = rgba_lin(rim_hex, 1.0)
    nt.links.new(n_rim_str.outputs["Value"], n_rim.inputs["Strength"])

    n_add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(n_bsdf.outputs["BSDF"], n_add.inputs[0])
    nt.links.new(n_rim.outputs["Emission"], n_add.inputs[1])
    nt.links.new(n_add.outputs["Shader"], n_out.inputs["Surface"])
    return mat


def mat_plasma_filament(name: str, core_hex: str = "#FFFFFF", edge_hex: str = "#F2D29B",
                        core_str: float = 5.8, edge_str: float = 1.4, edge_softness: float = 1.6):
    """Crisp optical filament wire: bright white-tinted core -> saturated hue border."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_lw = nt.nodes.new("ShaderNodeLayerWeight")
    n_lw.inputs["Blend"].default_value = 0.45

    n_pow = nt.nodes.new("ShaderNodeMath")
    n_pow.operation = "POWER"
    n_pow.inputs[1].default_value = edge_softness
    nt.links.new(n_lw.outputs["Facing"], n_pow.inputs[0])

    n_mix_col = nt.nodes.new("ShaderNodeMix")
    n_mix_col.data_type = "RGBA"
    n_mix_col.inputs["A"].default_value = rgba_lin(core_hex, 1.0)
    n_mix_col.inputs["B"].default_value = rgba_lin(edge_hex, 1.0)
    nt.links.new(n_pow.outputs["Value"], n_mix_col.inputs["Factor"])

    n_mix_str = nt.nodes.new("ShaderNodeMapRange")
    n_mix_str.inputs["From Min"].default_value = 0.0
    n_mix_str.inputs["From Max"].default_value = 1.0
    n_mix_str.inputs["To Min"].default_value = core_str
    n_mix_str.inputs["To Max"].default_value = edge_str
    nt.links.new(n_pow.outputs["Value"], n_mix_str.inputs["Value"])

    n_em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(n_mix_col.outputs["Result"], n_em.inputs["Color"])
    nt.links.new(n_mix_str.outputs["Result"], n_em.inputs["Strength"])

    nt.links.new(n_em.outputs["Emission"], n_out.inputs["Surface"])
    return mat


def mat_energy_veil(name: str, col_a_hex: str, col_b_hex: str, strength: float = 1.15,
                    opacity: float = 0.34, fresnel_boost: float = 3.0, stripe_freq: float = 12.0):
    """Delicate gossamer optical silk ribbon with subtle striated caustics and crisp Fresnel edges."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_tc = nt.nodes.new("ShaderNodeTexCoord")
    n_lw = nt.nodes.new("ShaderNodeLayerWeight")
    n_lw.inputs["Blend"].default_value = 0.38

    n_wave = nt.nodes.new("ShaderNodeTexWave")
    n_wave.wave_type = "BANDS"
    n_wave.bands_direction = "DIAGONAL"
    n_wave.inputs["Scale"].default_value = stripe_freq
    n_wave.inputs["Distortion"].default_value = 2.4
    n_wave.inputs["Detail"].default_value = 2.5
    nt.links.new(n_tc.outputs["Generated"], n_wave.inputs["Vector"])

    n_mix_col = nt.nodes.new("ShaderNodeMix")
    n_mix_col.data_type = "RGBA"
    n_mix_col.inputs["A"].default_value = rgba_lin(col_a_hex, 1.0)
    n_mix_col.inputs["B"].default_value = rgba_lin(col_b_hex, 1.0)
    nt.links.new(n_wave.outputs["Fac"], n_mix_col.inputs["Factor"])

    n_fpow = nt.nodes.new("ShaderNodeMath")
    n_fpow.operation = "POWER"
    n_fpow.inputs[1].default_value = 2.4
    nt.links.new(n_lw.outputs["Facing"], n_fpow.inputs[0])

    n_str_calc = nt.nodes.new("ShaderNodeMath")
    n_str_calc.operation = "MULTIPLY_ADD"
    n_str_calc.inputs[1].default_value = fresnel_boost
    n_str_calc.inputs[2].default_value = strength
    nt.links.new(n_fpow.outputs["Value"], n_str_calc.inputs[0])

    n_wave_mod = nt.nodes.new("ShaderNodeMapRange")
    n_wave_mod.inputs["From Min"].default_value = 0.0
    n_wave_mod.inputs["From Max"].default_value = 1.0
    n_wave_mod.inputs["To Min"].default_value = 0.42
    n_wave_mod.inputs["To Max"].default_value = 1.35
    nt.links.new(n_wave.outputs["Fac"], n_wave_mod.inputs["Value"])

    n_final_str = nt.nodes.new("ShaderNodeMath")
    n_final_str.operation = "MULTIPLY"
    nt.links.new(n_str_calc.outputs["Value"], n_final_str.inputs[0])
    nt.links.new(n_wave_mod.outputs["Result"], n_final_str.inputs[1])

    n_em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(n_mix_col.outputs["Result"], n_em.inputs["Color"])
    nt.links.new(n_final_str.outputs["Value"], n_em.inputs["Strength"])

    n_transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    n_transp.inputs["Color"].default_value = (1.0, 1.0, 1.0, 1.0)

    n_op = nt.nodes.new("ShaderNodeMath")
    n_op.operation = "MULTIPLY_ADD"
    n_op.use_clamp = True
    n_op.inputs[1].default_value = 0.85 - opacity
    n_op.inputs[2].default_value = opacity
    nt.links.new(n_fpow.outputs["Value"], n_op.inputs[0])

    n_mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(n_op.outputs["Value"], n_mix.inputs["Fac"])
    nt.links.new(n_transp.outputs["BSDF"], n_mix.inputs[1])
    nt.links.new(n_em.outputs["Emission"], n_mix.inputs[2])

    nt.links.new(n_mix.outputs["Shader"], n_out.inputs["Surface"])
    return mat


def mat_uv_gradient_energy(name: str, col_head: str, col_mid: str, col_tail: str,
                           head_str: float = 9.5, tail_str: float = 0.25,
                           v_edge_sharp: float = 1.65):
    """UV-driven calligraphic energy ribbon: razor-bright cutting edge tapering to silky wake."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_uv = nt.nodes.new("ShaderNodeUVMap")
    n_sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(n_uv.outputs["UV"], n_sep.inputs["Vector"])

    n_ramp_col = nt.nodes.new("ShaderNodeValToRGB")
    cr = n_ramp_col.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = rgba_lin(col_tail, 1.0)
    cr.elements[1].position = 0.55
    cr.elements[1].color = rgba_lin(col_mid, 1.0)
    e2 = cr.elements.new(0.92)
    e2.color = rgba_lin(col_head, 1.0)
    nt.links.new(n_sep.outputs["X"], n_ramp_col.inputs["Fac"])

    n_vpow = nt.nodes.new("ShaderNodeMath")
    n_vpow.operation = "POWER"
    n_vpow.inputs[1].default_value = v_edge_sharp
    nt.links.new(n_sep.outputs["Y"], n_vpow.inputs[0])

    n_uramp = nt.nodes.new("ShaderNodeValToRGB")
    ur = n_uramp.color_ramp
    ur.interpolation = "B_SPLINE"
    ur.elements[0].position = 0.0
    ur.elements[0].color = (0.0, 0.0, 0.0, 1.0)
    ur.elements[1].position = 0.42
    ur.elements[1].color = (0.62, 0.62, 0.62, 1.0)
    ue2 = ur.elements.new(0.84)
    ue2.color = (1.0, 1.0, 1.0, 1.0)
    ue3 = ur.elements.new(1.0)
    ue3.color = (0.0, 0.0, 0.0, 1.0)
    nt.links.new(n_sep.outputs["X"], n_uramp.inputs["Fac"])

    n_fac = nt.nodes.new("ShaderNodeMath")
    n_fac.operation = "MULTIPLY"
    nt.links.new(n_uramp.outputs["Color"], n_fac.inputs[0])
    nt.links.new(n_vpow.outputs["Value"], n_fac.inputs[1])

    n_edge_boost = nt.nodes.new("ShaderNodeMapRange")
    n_edge_boost.clamp = True
    n_edge_boost.inputs["From Min"].default_value = 0.74
    n_edge_boost.inputs["From Max"].default_value = 0.98
    n_edge_boost.inputs["To Min"].default_value = 0.0
    n_edge_boost.inputs["To Max"].default_value = 0.88
    nt.links.new(n_sep.outputs["Y"], n_edge_boost.inputs["Value"])

    n_mix_hot = nt.nodes.new("ShaderNodeMix")
    n_mix_hot.data_type = "RGBA"
    n_mix_hot.inputs["B"].default_value = rgba_lin("#FFFFFF", 1.0)
    nt.links.new(n_edge_boost.outputs["Result"], n_mix_hot.inputs["Factor"])
    nt.links.new(n_ramp_col.outputs["Color"], n_mix_hot.inputs["A"])

    n_str = nt.nodes.new("ShaderNodeMapRange")
    n_str.inputs["From Min"].default_value = 0.0
    n_str.inputs["From Max"].default_value = 1.0
    n_str.inputs["To Min"].default_value = tail_str
    n_str.inputs["To Max"].default_value = head_str
    nt.links.new(n_fac.outputs["Value"], n_str.inputs["Value"])

    n_em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(n_mix_hot.outputs["Result"], n_em.inputs["Color"])
    nt.links.new(n_str.outputs["Result"], n_em.inputs["Strength"])

    n_transp = nt.nodes.new("ShaderNodeBsdfTransparent")
    n_mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(n_fac.outputs["Value"], n_mix.inputs["Fac"])
    nt.links.new(n_transp.outputs["BSDF"], n_mix.inputs[1])
    nt.links.new(n_em.outputs["Emission"], n_mix.inputs[2])
    nt.links.new(n_mix.outputs["Shader"], n_out.inputs["Surface"])
    return mat


def mat_iridescent_crystal(name: str, col_a: str, col_b: str, ior: float = 1.66,
                           rim_emit: float = 4.2, core_emit: float = 0.28):
    """High-dispersion faceted jewel crystal with sharp studio reflections & iridescent rims."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    n_out = nt.nodes.new("ShaderNodeOutputMaterial")
    n_lw = nt.nodes.new("ShaderNodeLayerWeight")
    n_lw.inputs["Blend"].default_value = 0.40

    n_ramp = nt.nodes.new("ShaderNodeValToRGB")
    cr = n_ramp.color_ramp
    cr.elements[0].position = 0.0
    cr.elements[0].color = rgba_lin(col_a, 1.0)
    cr.elements[1].position = 0.70
    cr.elements[1].color = rgba_lin(col_b, 1.0)
    e2 = cr.elements.new(0.95)
    e2.color = rgba_lin("#FFFFFF", 1.0)
    nt.links.new(n_lw.outputs["Facing"], n_ramp.inputs["Fac"])

    n_bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(n_ramp.outputs["Color"], n_bsdf.inputs["Base Color"])
    n_bsdf.inputs["Roughness"].default_value = 0.025
    n_bsdf.inputs["IOR"].default_value = ior
    n_bsdf.inputs["Transmission Weight"].default_value = 0.96
    if "Transmission Dispersion Scale" in n_bsdf.inputs:
        n_bsdf.inputs["Transmission Dispersion Scale"].default_value = 0.42
    if "Coat Weight" in n_bsdf.inputs:
        n_bsdf.inputs["Coat Weight"].default_value = 0.90
        n_bsdf.inputs["Coat Roughness"].default_value = 0.015
    if "Thin Film IOR" in n_bsdf.inputs:
        n_bsdf.inputs["Thin Film IOR"].default_value = 1.82
    nt.links.new(n_ramp.outputs["Color"], n_bsdf.inputs["Emission Color"])
    n_bsdf.inputs["Emission Strength"].default_value = core_emit

    n_fpow = nt.nodes.new("ShaderNodeMath")
    n_fpow.operation = "POWER"
    n_fpow.inputs[1].default_value = 3.0
    nt.links.new(n_lw.outputs["Facing"], n_fpow.inputs[0])

    n_rstr = nt.nodes.new("ShaderNodeMath")
    n_rstr.operation = "MULTIPLY"
    n_rstr.inputs[1].default_value = rim_emit
    nt.links.new(n_fpow.outputs["Value"], n_rstr.inputs[0])

    n_em = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(n_ramp.outputs["Color"], n_em.inputs["Color"])
    nt.links.new(n_rstr.outputs["Value"], n_em.inputs["Strength"])

    n_add = nt.nodes.new("ShaderNodeAddShader")
    nt.links.new(n_bsdf.outputs["BSDF"], n_add.inputs[0])
    nt.links.new(n_em.outputs["Emission"], n_add.inputs[1])
    nt.links.new(n_add.outputs["Shader"], n_out.inputs["Surface"])
    return mat


# ---------------------------------------------------------------------------
# Procedural 3D Geometry Builders
# ---------------------------------------------------------------------------

def link_obj(obj, mat=None, smooth=True):
    bpy.context.scene.collection.objects.link(obj)
    if mat is not None:
        if len(obj.data.materials) == 0:
            obj.data.materials.append(mat)
        else:
            obj.data.materials[0] = mat
    if smooth and obj.type == "MESH":
        for poly in obj.data.polygons:
            poly.use_smooth = True
    return obj


def make_beveled_ring(name: str, radius: float, width: float, thickness: float,
                      segments: int = 160, arc_start: float = 0.0, arc_end: float = math.tau,
                      rot_euler=(0.0, 0.0, 0.0), loc=(0.0, 0.0, 0.0), mat=None):
    """Precision beveled astrolabe flat-band ring (full or partial arc)."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    closed = abs((arc_end - arc_start) - math.tau) < 1e-4
    n = segments if closed else segments + 1

    hw = width * 0.5
    ht = thickness * 0.5
    bev = min(hw, ht) * 0.34
    profile = [
        (hw, -ht + bev),
        (hw - bev, -ht),
        (-hw + bev, -ht),
        (-hw, -ht + bev),
        (-hw, ht - bev),
        (-hw + bev, ht),
        (hw - bev, ht),
        (hw, ht - bev),
    ]
    p_len = len(profile)
    rings = []
    for i in range(n):
        t = i / segments
        ang = arc_start + t * (arc_end - arc_start)
        ca, sa = math.cos(ang), math.sin(ang)
        ring_v = []
        for dr, dz in profile:
            r = radius + dr
            ring_v.append(bm.verts.new((r * ca, r * sa, dz)))
        rings.append(ring_v)

    for i in range(segments):
        r0 = rings[i]
        r1 = rings[(i + 1) % n]
        for j in range(p_len):
            jn = (j + 1) % p_len
            bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))

    if not closed:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    return link_obj(obj, mat, smooth=True)


def make_tube_curve(name: str, points, radius: float = 0.022, closed: bool = False,
                    taper_ends: bool = False, mat=None, rot_euler=(0.0, 0.0, 0.0),
                    loc=(0.0, 0.0, 0.0), bevel_res: int = 8):
    cd = bpy.data.curves.new(name, type="CURVE")
    cd.dimensions = "3D"
    cd.resolution_u = 8
    cd.bevel_depth = radius
    cd.bevel_resolution = bevel_res
    cd.use_fill_caps = True

    sp = cd.splines.new("POLY")
    pts = list(points)
    sp.points.add(len(pts) - 1)
    n = len(pts)
    for idx, p in enumerate(pts):
        sp.points[idx].co = (p[0], p[1], p[2], 1.0)
        if taper_ends and n > 2:
            u = idx / (n - 1)
            sp.points[idx].radius = max(0.04, math.sin(u * math.pi) ** 0.72)
        else:
            sp.points[idx].radius = 1.0
    sp.use_cyclic_u = closed

    obj = bpy.data.objects.new(name, cd)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    return link_obj(obj, mat, smooth=True)


def make_tapered_spike(name: str, p0, p1, r_base: float, sides: int = 6, mat=None):
    v0 = Vector(p0)
    v1 = Vector(p1)
    axis = v1 - v0
    length = axis.length
    if length < 1e-6:
        return None
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    mid_z = length * 0.14
    v_start = bm.verts.new((0.0, 0.0, 0.0))
    ring = []
    for i in range(sides):
        a = (i / sides) * math.tau
        ring.append(bm.verts.new((math.cos(a) * r_base, math.sin(a) * r_base, mid_z)))
    v_end = bm.verts.new((0.0, 0.0, length))
    for i in range(sides):
        inext = (i + 1) % sides
        bm.faces.new((v_start, ring[inext], ring[i]))
        bm.faces.new((ring[i], ring[inext], v_end))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = v0
    obj.rotation_euler = axis.to_track_quat("Z", "Y").to_euler()
    return link_obj(obj, mat, smooth=False)


def make_crystal_prism(name: str, radius: float, height: float, sides: int = 6,
                       bevel_w: float = 0.024, loc=(0.0, 0.0, 0.0), rot_euler=(0.0, 0.0, 0.0),
                       mat=None, aspect_y: float = 1.0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    top = bm.verts.new((0.0, 0.0, height * 0.5))
    bot = bm.verts.new((0.0, 0.0, -height * 0.5))
    mid_top, mid_bot = [], []
    belt = height * 0.13
    for i in range(sides):
        a = (i / sides) * math.tau
        ca, sa = math.cos(a) * radius, math.sin(a) * radius * aspect_y
        mid_top.append(bm.verts.new((ca, sa, belt)))
        mid_bot.append(bm.verts.new((ca * 0.94, sa * 0.94, -belt)))
    for i in range(sides):
        inext = (i + 1) % sides
        bm.faces.new((top, mid_top[i], mid_top[inext]))
        bm.faces.new((mid_top[i], mid_bot[i], mid_bot[inext], mid_top[inext]))
        bm.faces.new((bot, mid_bot[inext], mid_bot[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel_w > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=2, affect="EDGES")
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    return link_obj(obj, mat, smooth=False)


def make_sphere(name: str, radius: float, loc=(0.0, 0.0, 0.0), segs: int = 40, rings: int = 24, mat=None):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=radius)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    return link_obj(obj, mat, smooth=True)


def make_ribbon_mesh(name: str, eval_fn, u_steps: int, v_steps: int,
                     closed_u: bool = False, mat=None, rot_euler=(0.0, 0.0, 0.0),
                     loc=(0.0, 0.0, 0.0), solidify: float = 0.0):
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    uv_layer = bm.loops.layers.uv.new("UVMap")

    u_count = u_steps if closed_u else u_steps + 1
    grid = []
    for iu in range(u_count):
        u = iu / u_steps
        col = []
        for iv in range(v_steps + 1):
            v = iv / v_steps
            col.append(bm.verts.new(eval_fn(u, v)))
        grid.append(col)

    for iu in range(u_steps):
        iu_next = (iu + 1) % u_count if closed_u else iu + 1
        u0, u1 = iu / u_steps, (iu + 1) / u_steps
        for iv in range(v_steps):
            v0, v1 = iv / v_steps, (iv + 1) / v_steps
            f = bm.faces.new((grid[iu][iv], grid[iu_next][iv], grid[iu_next][iv + 1], grid[iu][iv + 1]))
            f.loops[0][uv_layer].uv = (u0, v0)
            f.loops[1][uv_layer].uv = (u1, v0)
            f.loops[2][uv_layer].uv = (u1, v1)
            f.loops[3][uv_layer].uv = (u0, v1)

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new(name, mesh)
    obj.location = Vector(loc)
    obj.rotation_euler = Euler(rot_euler, "XYZ")
    link_obj(obj, mat, smooth=True)
    if solidify > 0.0:
        mod = obj.modifiers.new("Solidify", "SOLIDIFY")
        mod.thickness = solidify
        mod.offset = 0.0
    return obj


def add_degree_ticks(parent_prefix: str, radius: float, count: int, major_every: int,
                     rot_euler=(0.0, 0.0, 0.0), tick_len: float = 0.12, mat_minor=None, mat_major=None):
    rot_m = Euler(rot_euler, "XYZ").to_matrix()
    mesh_min = bpy.data.meshes.new(f"{parent_prefix}_ticks_min")
    mesh_maj = bpy.data.meshes.new(f"{parent_prefix}_ticks_maj")
    bm_min = bmesh.new()
    bm_maj = bmesh.new()

    for i in range(count):
        ang = (i / count) * math.tau
        is_maj = (i % major_every == 0)
        bm = bm_maj if is_maj else bm_min
        tl = tick_len * (1.75 if is_maj else 1.0)
        tw = 0.013 if is_maj else 0.007
        th = 0.015 if is_maj else 0.008
        ca, sa = math.cos(ang), math.sin(ang)
        r0 = radius - tl * 0.5
        r1 = radius + tl * 0.5
        d_rad = Vector((ca, sa, 0.0))
        d_tan = Vector((-sa, ca, 0.0))
        d_z = Vector((0.0, 0.0, 1.0))
        corners = [
            d_rad * r0 - d_tan * tw - d_z * th,
            d_rad * r1 - d_tan * tw * 0.55 - d_z * th * 0.55,
            d_rad * r1 + d_tan * tw * 0.55 - d_z * th * 0.55,
            d_rad * r0 + d_tan * tw - d_z * th,
            d_rad * r0 - d_tan * tw + d_z * th,
            d_rad * r1 - d_tan * tw * 0.55 + d_z * th * 0.55,
            d_rad * r1 + d_tan * tw * 0.55 + d_z * th * 0.55,
            d_rad * r0 + d_tan * tw + d_z * th,
        ]
        vs = [bm.verts.new(rot_m @ c) for c in corners]
        for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
            bm.faces.new([vs[k] for k in f])

    for bm, mesh, nm, mat in [
        (bm_min, mesh_min, f"{parent_prefix}_ticks_min", mat_minor),
        (bm_maj, mesh_maj, f"{parent_prefix}_ticks_maj", mat_major),
    ]:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        link_obj(bpy.data.objects.new(nm, mesh), mat, smooth=False)


# ---------------------------------------------------------------------------
# Physically-Based Optical HDR Post-Processing & Lanczos-3 2x SSAA (NumPy)
# ---------------------------------------------------------------------------

def lanczos3_downsample_2x(img: np.ndarray) -> np.ndarray:
    """Exact separable 2x Lanczos-3 SSAA downsampler on float32 premultiplied RGBA."""
    h, w, c = img.shape
    assert h % 2 == 0 and w % 2 == 0
    # Filter taps centered at 0.5 between even/odd pixels: offsets [-5..+6] -> scaled by 0.5
    offs = np.arange(-5, 7, dtype=np.float32)  # 12 taps
    x = (offs - 0.5) * 0.5
    w_k = np.sinc(x) * np.sinc(x / 3.0)
    w_k[np.abs(x) >= 3.0] = 0.0
    w_k /= np.sum(w_k)

    # Horizontal pass: (h, w, c) -> (h, w//2, c)
    pad_x = np.pad(img, ((0, 0), (5, 6), (0, 0)), mode="edge")
    tmp = np.zeros((h, w // 2, c), dtype=np.float32)
    for k, wt in enumerate(w_k):
        if wt != 0.0:
            tmp += wt * pad_x[:, k : k + w : 2, :]

    # Vertical pass: (h, w//2, c) -> (h//2, w//2, c)
    pad_y = np.pad(tmp, ((5, 6), (0, 0), (0, 0)), mode="edge")
    out = np.zeros((h // 2, w // 2, c), dtype=np.float32)
    for k, wt in enumerate(w_k):
        if wt != 0.0:
            out += wt * pad_y[k : k + h : 2, :, :]

    return np.maximum(out, 0.0)


def gaussian_blur_fft(img: np.ndarray, sigma: float) -> np.ndarray:
    """Fast exact 2D Gaussian blur via zero-padded rfft2."""
    if sigma <= 0.15:
        return img.copy()
    h, w = img.shape[:2]
    pad = min(max(int(math.ceil(sigma * 3.0)), 8), max(h, w) // 2)
    fh = (((h + 2 * pad) + 15) // 16) * 16
    fw = (((w + 2 * pad) + 15) // 16) * 16

    fy = np.fft.fftfreq(fh)[:, None]
    fx = np.fft.rfftfreq(fw)[None, :]
    kernel_f = np.exp(-2.0 * (math.pi * sigma) ** 2 * (fx * fx + fy * fy)).astype(np.float32)

    out = np.empty_like(img)
    for ch in range(img.shape[2]):
        padded = np.zeros((fh, fw), dtype=np.float32)
        padded[pad : pad + h, pad : pad + w] = img[:, :, ch]
        blurred = np.fft.irfft2(np.fft.rfft2(padded) * kernel_f, s=(fh, fw))
        out[:, :, ch] = blurred[pad : pad + h, pad : pad + w]
    return out


def star_diffraction_glow(bright_rgb: np.ndarray, length_px: float, strength: float,
                          angles_deg=(0.0, 90.0)) -> np.ndarray:
    if strength <= 0.0:
        return np.zeros_like(bright_rgb)
    h, w, _ = bright_rgb.shape
    acc = np.zeros_like(bright_rgb)
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.rfftfreq(w)[None, :]
    sig_perp = max(1.0, (w / 1024.0) * 1.4)
    sig_par = length_px
    for deg in angles_deg:
        th = math.radians(deg)
        ct, st = math.cos(th), math.sin(th)
        u = fx * ct + fy * st
        v = -fx * st + fy * ct
        kf = np.exp(-2.0 * (math.pi ** 2) * ((sig_par * u) ** 2 + (sig_perp * v) ** 2)).astype(np.float32)
        for ch in range(3):
            acc[:, :, ch] += np.fft.irfft2(np.fft.rfft2(bright_rgb[:, :, ch]) * kf, s=(h, w))
    return acc * (strength / max(1, len(angles_deg)))


def filmic_highlight_tonemap(rgb_lin: np.ndarray, exposure: float = 1.0,
                             highlight_desat: float = 0.22) -> np.ndarray:
    """AgX-inspired filmic curve preserving saturated midtones with luminous ivory-white HDR peaks."""
    x = np.maximum(rgb_lin * exposure, 0.0)
    lum = 0.2126 * x[:, :, 0] + 0.7152 * x[:, :, 1] + 0.0722 * x[:, :, 2]
    desat_t = np.clip((lum - 1.1) / (lum + 2.6), 0.0, 1.0) * highlight_desat
    x = x * (1.0 - desat_t[:, :, None]) + lum[:, :, None] * desat_t[:, :, None]

    a, b, c, d, e = 2.51, 0.03, 2.43, 0.59, 0.14
    mapped = np.clip((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0)
    srgb = np.where(mapped <= 0.0031308, mapped * 12.92,
                    1.055 * (np.maximum(mapped, 1e-8) ** (1.0 / 2.4)) - 0.055)
    return np.clip(srgb, 0.0, 1.0)


def postprocess_exr_to_png(exr_path: str, png_path: str, target_res: int, *,
                           exposure: float = 1.0,
                           bloom_thresh: float = 1.15,
                           bloom_tight: tuple[float, float] = (3.2, 0.34),
                           bloom_med: tuple[float, float] = (14.0, 0.22),
                           bloom_wide: tuple[float, float] = (42.0, 0.09),
                           star_len: float = 0.0,
                           star_str: float = 0.0,
                           star_angles=(0.0, 90.0),
                           radial_start: float = 0.78,
                           radial_end: float = 0.96,
                           alpha_boost: float = 1.0):
    img = bpy.data.images.load(exr_path, check_existing=False)
    w, h = img.size[0], img.size[1]
    buf = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(buf)
    bpy.data.images.remove(img)
    arr = buf.reshape(h, w, 4)

    # Exact premultiplied Lanczos-3 SSAA downsampling in linear HDR space BEFORE bloom/tonemap
    # (4096->2048 or 2048->1024): super-crisp optical anti-aliasing + 4x faster FFT bloom!
    while arr.shape[0] > target_res and arr.shape[0] % 2 == 0:
        arr = lanczos3_downsample_2x(arr)
    h, w = arr.shape[:2]

    rgb_pre = np.maximum(arr[:, :, :3], 0.0)
    alpha_geom = np.clip(arr[:, :, 3], 0.0, 1.0)
    if float(rgb_pre.max()) < 1e-4:
        raise RuntimeError(f"Empty/black EXR render detected for {png_path} (max RGB={rgb_pre.max():.6f})")

    # Selective HDR bloom extraction (high threshold preserves crisp jewel contrast!)
    lum = 0.2126 * rgb_pre[:, :, 0] + 0.7152 * rgb_pre[:, :, 1] + 0.0722 * rgb_pre[:, :, 2]
    excess = np.maximum(lum - bloom_thresh, 0.0)
    scale = excess / np.maximum(lum, 1e-5)
    bright = rgb_pre * scale[:, :, None]

    # Scale Gaussian radii cleanly to output resolution (1024px reference)
    res_mul = w / 1024.0
    bloom = np.zeros_like(rgb_pre)
    for sig, weight in (bloom_tight, bloom_med, bloom_wide):
        if weight > 0.0 and sig > 0.0:
            bloom += gaussian_blur_fft(bright, sig * res_mul) * weight

    if star_str > 0.0 and star_len > 0.0:
        bloom += star_diffraction_glow(bright, star_len * res_mul, star_str, star_angles)

    rgb_hdr = rgb_pre + bloom

    # Smooth radial edge safety fade (guarantees 0.000 alpha well before all 4 borders!)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx + 0.5) / w * 2.0 - 1.0
    ny = (yy + 0.5) / h * 2.0 - 1.0
    rr = np.sqrt(nx * nx + ny * ny)
    t = np.clip((rr - radial_start) / max(1e-4, radial_end - radial_start), 0.0, 1.0)
    smooth_fade = 1.0 - (t * t * (3.0 - 2.0 * t))

    rgb_hdr *= smooth_fade[:, :, None]
    alpha_geom *= smooth_fade

    # Filmic tone-mapping -> premultiplied sRGB [0, 1]
    rgb_srgb_pre = filmic_highlight_tonemap(rgb_hdr, exposure=exposure)

    # Exact premultiplied -> straight-alpha recovery (100% accurate in both ADD and MIX)
    max_rgb = np.max(rgb_srgb_pre, axis=2)
    alpha_out = np.clip(np.maximum(alpha_geom * alpha_boost, max_rgb), 0.0, 1.0)
    tiny = alpha_out < (2.5 / 255.0)
    alpha_out[tiny] = 0.0

    rgb_straight = np.zeros_like(rgb_srgb_pre)
    valid = ~tiny
    rgb_straight[valid] = np.clip(rgb_srgb_pre[valid] / alpha_out[valid, None], 0.0, 1.0)

    out_rgba = np.concatenate([rgb_straight, alpha_out[:, :, None]], axis=2).astype(np.float32)

    out_img = bpy.data.images.new("OpticalOut", w, h, alpha=True, float_buffer=False)
    out_img.colorspace_settings.name = "sRGB"
    out_img.pixels.foreach_set(out_rgba.ravel())
    out_img.filepath_raw = png_path
    out_img.file_format = "PNG"
    bpy.context.scene.render.image_settings.compression = 100
    out_img.save()
    bpy.data.images.remove(out_img)


def render_and_save(stem: str, out_dir: str, target_res: int, post_kw: dict):
    os.makedirs(out_dir, exist_ok=True)
    png_path = os.path.join(out_dir, f"{stem}.png")
    with tempfile.NamedTemporaryFile(suffix=".exr", delete=False) as tf:
        exr_path = tf.name
    try:
        bpy.context.scene.render.filepath = exr_path
        bpy.ops.render.render(write_still=True)
        postprocess_exr_to_png(exr_path, png_path, target_res, **post_kw)
    finally:
        if os.path.exists(exr_path):
            os.remove(exr_path)
    return png_path


# ===========================================================================
# PART A — 7 Monumental Domain Celestial Optical Sculptures (4096 -> 2048)
# ===========================================================================

def build_sculpture_origin_orrery(res: int, samples: int, device_pref: str):
    """Radiant golden-ivory celestial Astrolabe Orrery (#F2D29B / #FFFFFF)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.6, 1.65), lens=54.0,
                refl_warm="#FFE8B8", refl_cool="#7898CC", refl_boost=1.65)
    add_studio_optical_rig(key_hex="#FFF5DF", rim_hex="#FFD584", fill_hex="#8EA8DC", strength=1.2)

    m_brass = mat_luminous_brass("Brass", "#C8984C", "#FFF2CC", base_emit=0.14, rim_emit=2.5, roughness=0.13)
    m_dark_gold = mat_luminous_brass("DarkGold", "#8C642C", "#F2D29B", base_emit=0.06, rim_emit=2.0, roughness=0.18)
    m_gold_glass = mat_optical_glass("GoldGlass", "#D4A456", "#FFF4D4", ior=1.56, rim_emit=3.8, core_emit=0.12, base_alpha=0.30)
    m_white_fil = mat_plasma_filament("WhiteFil", "#FFFFFF", "#F2D29B", core_str=5.6, edge_str=1.5)
    m_warm_fil = mat_plasma_filament("WarmFil", "#FFF3D2", "#DFAA56", core_str=3.8, edge_str=1.2)
    m_core_crystal = mat_iridescent_crystal("CoreCrystal", "#F2D29B", "#FFFFFF", ior=1.72, rim_emit=5.0, core_emit=0.85)

    # 5 nested sculpted gimballed armillary rings with rich metallic & optical-glass contrast
    ring_specs = [
        (2.44, 0.095, 0.048, (math.radians(74), math.radians(14), math.radians(8)), m_brass),
        (2.14, 0.125, 0.036, (math.radians(52), math.radians(-28), math.radians(22)), m_gold_glass),
        (1.80, 0.082, 0.040, (math.radians(84), math.radians(46), math.radians(-15)), m_dark_gold),
        (1.42, 0.100, 0.030, (math.radians(32), math.radians(18), math.radians(35)), m_gold_glass),
        (1.04, 0.062, 0.030, (math.radians(68), math.radians(-52), math.radians(-10)), m_brass),
    ]
    for idx, (rad, w, th, rot, mat) in enumerate(ring_specs):
        make_beveled_ring(f"Ring_{idx}", rad, w, th, segments=180, rot_euler=rot, mat=mat)
        # Inner hairline bezel groove
        make_beveled_ring(f"RingInlay_{idx}", rad - w * 0.32, 0.014, th * 1.15, segments=160,
                          rot_euler=rot, mat=m_warm_fil if idx % 2 else m_white_fil)
        # Crisp outer luminous filament wire
        rm = Euler(rot, "XYZ").to_matrix()
        pts = [rm @ Vector((math.cos(k / 160 * math.tau) * (rad + w * 0.56),
                            math.sin(k / 160 * math.tau) * (rad + w * 0.56), 0.0)) for k in range(160)]
        make_tube_curve(f"RingWire_{idx}", pts, radius=0.010 if idx in (0, 2) else 0.007,
                        closed=True, mat=m_white_fil if idx in (0, 2) else m_warm_fil)

    # Precision sculpted astrolabe degree ticks
    add_degree_ticks("OuterTicks", 2.28, 72, 6, rot_euler=ring_specs[0][3], tick_len=0.12,
                     mat_minor=m_dark_gold, mat_major=m_white_fil)
    add_degree_ticks("MidTicks", 1.96, 48, 4, rot_euler=ring_specs[1][3], tick_len=0.09,
                     mat_minor=m_brass, mat_major=m_warm_fil)

    # Outer partial compass vernier arcs
    for k, (a0, a1, rad, rot) in enumerate([
        (0.12, 1.38, 2.66, (math.radians(74), math.radians(14), math.radians(8))),
        (3.26, 4.52, 2.66, (math.radians(74), math.radians(14), math.radians(8))),
        (1.85, 2.88, 2.58, (math.radians(52), math.radians(-28), math.radians(22))),
    ]):
        make_beveled_ring(f"Arc_{k}", rad, 0.036, 0.020, segments=80, arc_start=a0, arc_end=a1,
                          rot_euler=rot, mat=m_brass)

    # Celestial polar axis spire
    axis_rot = Euler((math.radians(18), math.radians(-16), 0.0), "XYZ").to_matrix()
    make_tapered_spike("PolarTop", (0, 0, 0), axis_rot @ Vector((0, 0, 2.74)), 0.036, mat=m_warm_fil)
    make_tapered_spike("PolarBot", (0, 0, 0), axis_rot @ Vector((0, 0, -2.74)), 0.036, mat=m_warm_fil)

    # Orbiting crystalline celestial nodes with fine brass collars
    for i, (rot, rad, ang, srad) in enumerate([
        (ring_specs[0][3], 2.44, 0.55, 0.145),
        (ring_specs[1][3], 2.14, 2.65, 0.115),
        (ring_specs[2][3], 1.80, 4.35, 0.125),
        (ring_specs[3][3], 1.42, 1.40, 0.100),
    ]):
        pos = Euler(rot, "XYZ").to_matrix() @ Vector((math.cos(ang) * rad, math.sin(ang) * rad, 0.0))
        make_crystal_prism(f"Planet_{i}", srad, srad * 2.1, sides=6, bevel_w=srad * 0.1,
                           loc=pos, rot_euler=(0.3, 0.4, ang), mat=m_core_crystal)
        make_beveled_ring(f"PlanetHalo_{i}", srad * 1.75, 0.018, 0.010, segments=64,
                          rot_euler=(rot[0] + 0.5, rot[1], rot[2]), loc=pos, mat=m_white_fil)

    # Radiant focal star-core: faceted luminous octahedron inside refractive lens + crisp compass rays
    make_crystal_prism("CoreOcta", 0.34, 0.68, sides=4, bevel_w=0.02,
                       rot_euler=(0.3, 0.2, 0.4), mat=m_white_fil)
    make_sphere("CoreLens", 0.54, mat=m_gold_glass)
    for k in range(8):
        ang = (k / 8) * math.tau
        length = 1.18 if k % 2 == 0 else 0.74
        tip = axis_rot @ Vector((math.cos(ang) * length, math.sin(ang) * length * 0.25, math.sin(ang) * length * 0.92))
        make_tapered_spike(f"CoreRay_{k}", (0, 0, 0), tip, 0.024 if k % 2 == 0 else 0.015, mat=m_white_fil)

    return dict(exposure=1.02, bloom_thresh=1.18, bloom_tight=(3.0, 0.34),
                bloom_med=(13.0, 0.22), bloom_wide=(40.0, 0.09),
                star_len=44.0, star_str=0.14, star_angles=(0.0, 90.0))


def build_sculpture_algebra_scales(res: int, samples: int, device_pref: str):
    """Luminous crystalline balance prism & opposing golden-amber/silver-blue arcs (#F2A84B / #7EA8FF)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.6, 0.75), lens=54.0,
                refl_warm="#FFD599", refl_cool="#7EA8FF", refl_boost=1.65)
    add_studio_optical_rig(key_hex="#FFE0B0", rim_hex="#7EA8FF", fill_hex="#FFF6E2", strength=1.2)

    m_gold_crys = mat_iridescent_crystal("GoldCrys", "#D88228", "#FFE6B0", ior=1.66, rim_emit=4.4, core_emit=0.40)
    m_blue_crys = mat_iridescent_crystal("BlueCrys", "#4B7BE8", "#D6E8FF", ior=1.66, rim_emit=4.4, core_emit=0.40)
    m_ivory_crys = mat_iridescent_crystal("IvoryCrys", "#BCCEE8", "#FFF4DC", ior=1.62, rim_emit=4.0, core_emit=0.30)
    m_gold_brass = mat_luminous_brass("GoldBrass", "#C98532", "#FFE6B0", base_emit=0.12, rim_emit=2.6)
    m_blue_metal = mat_luminous_brass("BlueMetal", "#5682D8", "#D8EAFF", base_emit=0.12, rim_emit=2.6)
    m_gold_fil = mat_plasma_filament("GoldFil", "#FFF3D2", "#F2A84B", core_str=5.6, edge_str=1.6)
    m_blue_fil = mat_plasma_filament("BlueFil", "#FFFFFF", "#7EA8FF", core_str=5.6, edge_str=1.6)
    m_white_fil = mat_plasma_filament("WhiteFil", "#FFFFFF", "#D4E2FF", core_str=6.2, edge_str=1.6)
    m_gold_glass = mat_optical_glass("GoldGlass", "#E09036", "#FFE4B0", rim_emit=3.8, core_emit=0.15)
    m_blue_glass = mat_optical_glass("BlueGlass", "#5E8EF0", "#D6E8FF", rim_emit=3.8, core_emit=0.15)

    # Sculpted tall faceted crystal fulcrum prism
    make_crystal_prism("FulcrumPrism", 0.44, 3.40, sides=6, bevel_w=0.028,
                       loc=(0.0, 0.0, -0.05), rot_euler=(0.0, 0.0, math.radians(15)), mat=m_ivory_crys)
    make_tapered_spike("ApexTop", (0, 0, 1.35), (0, 0, 2.42), 0.044, mat=m_white_fil)
    make_tapered_spike("ApexBot", (0, 0, -1.35), (0, 0, -2.38), 0.036, mat=m_white_fil)
    make_crystal_prism("ApexJewel", 0.16, 0.34, sides=4, bevel_w=0.012, loc=(0, 0, 2.48), mat=m_white_fil)

    # Precision fulcrum collar rings
    make_beveled_ring("FulcrumRingA", 0.74, 0.060, 0.028, segments=120,
                      rot_euler=(math.radians(82), 0.0, 0.0), loc=(0, 0, 0.56), mat=m_gold_brass)
    make_beveled_ring("FulcrumRingB", 0.54, 0.032, 0.020, segments=96,
                      rot_euler=(math.radians(78), 0.0, 0.0), loc=(0, 0, 0.56), mat=m_white_fil)

    # Sweeping arched sculpted balance beam
    beam_pts = []
    for i in range(81):
        u = i / 80.0
        x = (u * 2.0 - 1.0) * 2.18
        z = 0.72 + 0.24 * math.cos(u * math.pi * 2.0 - math.pi) * 0.5 - 0.14 * (x * x) / 4.6
        y = 0.14 * math.sin(u * math.pi)
        beam_pts.append((x, y, z))
    make_tube_curve("BeamMain", beam_pts, radius=0.048, mat=m_ivory_crys)
    make_tube_curve("BeamCore", [(p[0], p[1] - 0.03, p[2] + 0.032) for p in beam_pts],
                    radius=0.014, taper_ends=True, mat=m_white_fil)

    # Opposing Gold-Amber Left vs Silver-Blue Right equilibrium arcs & suspended crystals
    for side, mat_g, mat_m, mat_f in [
        (-1, m_gold_glass, m_gold_brass, m_gold_fil),
        (1, m_blue_glass, m_blue_metal, m_blue_fil),
    ]:
        a0 = math.radians(116) if side == -1 else math.radians(-64)
        a1 = math.radians(244) if side == -1 else math.radians(64)
        make_beveled_ring(f"EqOuterArc_{side}", 2.40, 0.095, 0.038, segments=96,
                          arc_start=a0, arc_end=a1,
                          rot_euler=(math.radians(86), math.radians(side * 10), 0.0), mat=mat_g)
        make_beveled_ring(f"EqMidArc_{side}", 2.18, 0.042, 0.022, segments=80,
                          arc_start=a0 + 0.12, arc_end=a1 - 0.12,
                          rot_euler=(math.radians(82), math.radians(side * -10), 0.0), mat=mat_m)
        make_beveled_ring(f"EqInnerArc_{side}", 1.94, 0.022, 0.014, segments=80,
                          arc_start=a0 + 0.22, arc_end=a1 - 0.22,
                          rot_euler=(math.radians(76), math.radians(side * -16), 0.0), mat=mat_f)

        px = side * 1.92
        pz_top = 0.58
        pz_pan = -0.68
        for k in range(3):
            ang = (k / 3.0) * math.tau + 0.35
            bot = (px + math.cos(ang) * 0.58, math.sin(ang) * 0.58, pz_pan)
            make_tube_curve(f"Susp_{side}_{k}", [(px, 0.0, pz_top), bot], radius=0.011, mat=mat_f)
        make_crystal_prism(f"BeamHook_{side}", 0.09, 0.18, sides=4, bevel_w=0.008,
                           loc=(px, 0.0, pz_top), mat=mat_f)

        make_beveled_ring(f"PanRingA_{side}", 0.65, 0.080, 0.030, segments=96,
                          rot_euler=(math.radians(15), math.radians(side * 8), 0.0),
                          loc=(px, 0.0, pz_pan), mat=mat_m)
        make_beveled_ring(f"PanRingB_{side}", 0.46, 0.032, 0.018, segments=72,
                          rot_euler=(math.radians(15), math.radians(side * 8), 0.0),
                          loc=(px, 0.0, pz_pan - 0.11), mat=mat_f)

        if side == -1:
            make_crystal_prism("GoldWeight", 0.36, 0.84, sides=4, bevel_w=0.022,
                               loc=(px, 0.0, pz_pan + 0.44), rot_euler=(0.16, 0.24, 0.32), mat=m_gold_crys)
            make_beveled_ring("GoldOrbit", 0.54, 0.022, 0.014, segments=72,
                              rot_euler=(math.radians(65), math.radians(24), 0.0),
                              loc=(px, 0.0, pz_pan + 0.44), mat=m_gold_fil)
        else:
            make_crystal_prism("BlueWeightA", 0.30, 0.72, sides=3, bevel_w=0.020,
                               loc=(px, 0.0, pz_pan + 0.48), rot_euler=(0.18, -0.2, 0.4), mat=m_blue_crys)
            make_crystal_prism("BlueWeightB", 0.28, 0.66, sides=3, bevel_w=0.020,
                               loc=(px, 0.0, pz_pan + 0.40), rot_euler=(math.pi - 0.18, 0.2, -0.2), mat=m_blue_glass)
            make_beveled_ring("BlueOrbit", 0.54, 0.022, 0.014, segments=72,
                              rot_euler=(math.radians(65), math.radians(-24), 0.0),
                              loc=(px, 0.0, pz_pan + 0.44), mat=m_blue_fil)

    # Dual horizontal '=' harmonic light bars across the axis
    for z_bar in (0.14, -0.14):
        make_tube_curve(f"EqBar_{z_bar:.2f}", [(-1.32, 0.35, z_bar), (1.32, 0.35, z_bar)],
                        radius=0.020, taper_ends=True, mat=m_white_fil)

    return dict(exposure=1.04, bloom_thresh=1.18, bloom_tight=(3.0, 0.34),
                bloom_med=(13.0, 0.22), bloom_wide=(38.0, 0.09))


def build_sculpture_analysis_aurora(res: int, samples: int, device_pref: str):
    """Flowing 3D translucent emerald-cyan sine-wave light ribbon & calculus curve (#4CE0B3 / #8BF5E0)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.5, 1.05), lens=54.0,
                refl_warm="#B0FFF0", refl_cool="#269A86", refl_boost=1.5)
    add_studio_optical_rig(key_hex="#C0FFF2", rim_hex="#4CE0B3", fill_hex="#8BF5E0", strength=1.15)

    m_veil_a = mat_energy_veil("AuroraVeilA", "#1E9C82", "#8BF5E0", strength=1.10, opacity=0.32, fresnel_boost=2.8, stripe_freq=11.0)
    m_veil_b = mat_energy_veil("AuroraVeilB", "#34C9A4", "#D6FFF7", strength=0.95, opacity=0.26, fresnel_boost=3.2, stripe_freq=17.0)
    m_fil_bright = mat_plasma_filament("CalcBright", "#FFFFFF", "#8BF5E0", core_str=6.2, edge_str=1.8)
    m_fil_em = mat_plasma_filament("CalcEm", "#B8FFF2", "#4CE0B3", core_str=3.8, edge_str=1.3)
    m_crys = mat_iridescent_crystal("InflectCrys", "#4CE0B3", "#FFFFFF", ior=1.68, rim_emit=4.8, core_emit=0.55)

    def ribbon_primary(u, v):
        t = (u - 0.5) * 2.0
        env = math.sin(u * math.pi) ** 0.72
        x = t * 2.68
        phase = t * math.pi * 1.65
        z_c = 0.90 * math.sin(phase) + 0.24 * math.sin(phase * 2.0 + 0.5)
        y_c = 0.64 * math.cos(phase * 0.85)
        twist = t * 1.48 + 0.38
        dv = (v - 0.5) * 1.08 * env
        return (x, y_c + dv * math.sin(twist), z_c + dv * math.cos(twist))

    make_ribbon_mesh("AuroraMain", ribbon_primary, u_steps=160, v_steps=20, mat=m_veil_a, solidify=0.012)

    def ribbon_deriv(u, v):
        t = (u - 0.5) * 2.0
        env = math.sin(u * math.pi) ** 0.82
        x = t * 2.50
        phase = t * math.pi * 1.65
        z_c = 0.74 * math.cos(phase) - 0.18 * math.sin(phase * 1.5)
        y_c = -0.56 * math.sin(phase * 0.9) + 0.36
        twist = -t * 1.18 - 0.25
        dv = (v - 0.5) * 0.64 * env
        return (x, y_c + dv * math.sin(twist), z_c + dv * math.cos(twist))

    make_ribbon_mesh("AuroraDeriv", ribbon_deriv, u_steps=140, v_steps=16, mat=m_veil_b, solidify=0.010)

    # Crisp luminous calculus curves & edge filaments
    for v_edge, rad, mat in [(0.02, 0.016, m_fil_em), (0.50, 0.026, m_fil_bright), (0.98, 0.020, m_fil_bright)]:
        pts = [ribbon_primary(i / 150.0, v_edge) for i in range(151)]
        make_tube_curve(f"MainCurve_{v_edge:.2f}", pts, radius=rad, taper_ends=True, mat=mat)

    pts_d = [ribbon_deriv(i / 130.0, 0.5) for i in range(131)]
    make_tube_curve("DerivCurve", pts_d, radius=0.018, taper_ends=True, mat=m_fil_em)

    # Coordinate x-axis & vertical Riemann integral light-chords
    make_tube_curve("BaselineX", [(-2.64, 0.26, 0.0), (2.64, 0.26, 0.0)],
                    radius=0.010, taper_ends=True, mat=m_fil_em)
    for k in range(21):
        u = 0.08 + (k / 20.0) * 0.84
        p_c = ribbon_primary(u, 0.5)
        if abs(p_c[2]) > 0.14:
            make_tube_curve(f"Riemann_{k}", [(p_c[0], p_c[1], 0.0), p_c],
                            radius=0.007, taper_ends=True, mat=m_fil_em)

    # Faceted extrema / inflection crystals + tangent light-vectors
    for u_node in (0.20, 0.50, 0.80):
        pt = Vector(ribbon_primary(u_node, 0.5))
        pt_next = Vector(ribbon_primary(min(0.99, u_node + 0.02), 0.5))
        tan = (pt_next - pt).normalized()
        make_crystal_prism(f"Extremum_{u_node:.2f}", 0.15, 0.36, sides=4, bevel_w=0.014,
                           loc=pt, rot_euler=(0.2, 0.3, 0.5), mat=m_crys)
        make_beveled_ring(f"ExtHalo_{u_node:.2f}", 0.29, 0.018, 0.010, segments=64,
                          rot_euler=(math.radians(78), 0.2, 0.0), loc=pt, mat=m_fil_bright)
        make_tapered_spike(f"TanFwd_{u_node:.2f}", pt, pt + tan * 0.72, 0.014, mat=m_fil_bright)
        make_tapered_spike(f"TanBack_{u_node:.2f}", pt, pt - tan * 0.72, 0.014, mat=m_fil_em)

    return dict(exposure=1.02, bloom_thresh=1.10, bloom_tight=(3.2, 0.36),
                bloom_med=(14.0, 0.24), bloom_wide=(42.0, 0.10))


def build_sculpture_polar_mandala(res: int, samples: int, device_pref: str):
    """Iridescent concentric harmonic lotus/rose mandala (#F2C14E / #F77F52)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.6, 1.35), lens=55.0,
                refl_warm="#FFE098", refl_cool="#FF7A48", refl_boost=1.6)
    add_studio_optical_rig(key_hex="#FFE29E", rim_hex="#F77F52", fill_hex="#FFF2D0", strength=1.2)

    m_petal_glass = mat_iridescent_crystal("PetalGlass", "#D4882A", "#F77F52", ior=1.58, rim_emit=3.8, core_emit=0.26)
    m_inner_glass = mat_optical_glass("InnerLotus", "#E8683C", "#FFE099", ior=1.54, rim_emit=4.0, core_emit=0.22, base_alpha=0.30)
    m_gold_fil = mat_plasma_filament("GoldFil", "#FFF9E4", "#F2C14E", core_str=5.8, edge_str=1.6)
    m_coral_fil = mat_plasma_filament("CoralFil", "#FFE8CC", "#F77F52", core_str=4.5, edge_str=1.4)
    m_brass = mat_luminous_brass("PolarBrass", "#C89438", "#FFF3CE", base_emit=0.14, rim_emit=2.5)

    tilt = (math.radians(76), 0.0, math.radians(15))
    rot_m = Euler(tilt, "XYZ").to_matrix()

    def build_petal(idx, count, r_in, r_out, max_w, z_lift, mat_body, mat_edge, phase_off=0.0):
        ang = (idx / count) * math.tau + phase_off
        ca, sa = math.cos(ang), math.sin(ang)

        def eval_petal(u, v):
            r = r_in + u * (r_out - r_in)
            profile_w = math.sin(u * math.pi) ** 0.78 * (1.0 - 0.18 * u) * max_w
            w_off = (v - 0.5) * 2.0 * profile_w
            cup = (1.0 - (2.0 * v - 1.0) ** 2) * 0.20 * math.sin(u * math.pi)
            lift = z_lift + 0.30 * (u ** 1.6) + cup
            return tuple(rot_m @ Vector((ca * r - sa * w_off, sa * r + ca * w_off, lift)))

        make_ribbon_mesh(f"Petal_{count}_{idx}", eval_petal, u_steps=26, v_steps=10,
                         mat=mat_body, solidify=0.016)
        edge_pts = [eval_petal(i / 28.0, 0.0) for i in range(29)] + [eval_petal(1.0 - i / 28.0, 1.0) for i in range(1, 29)]
        make_tube_curve(f"PetalEdge_{count}_{idx}", edge_pts, radius=0.010, mat=mat_edge)
        # Subtle glowing central petal spine vein
        vein_pts = [eval_petal(0.08 + i / 20.0 * 0.84, 0.5) for i in range(21)]
        make_tube_curve(f"PetalVein_{count}_{idx}", vein_pts, radius=0.007, taper_ends=True, mat=mat_edge)

    for i in range(12):
        build_petal(i, 12, 0.65, 2.48, 0.42, -0.18, m_petal_glass, m_gold_fil, phase_off=0.0)
    for i in range(8):
        build_petal(i, 8, 0.36, 1.56, 0.30, 0.26, m_inner_glass, m_coral_fil, phase_off=math.pi / 8.0)

    # True mathematical Polar Rose curves r = R * cos(k * theta)
    for k_freq, rad_r, z_off, r_tube, mat_c in [
        (4, 2.24, 0.34, 0.016, m_gold_fil),
        (6, 1.68, -0.28, 0.012, m_coral_fil),
    ]:
        pts = []
        for i in range(280):
            th = (i / 280.0) * math.tau
            r = rad_r * math.cos(k_freq * th)
            z = z_off + 0.11 * math.sin(2.0 * k_freq * th)
            pts.append(rot_m @ Vector((r * math.cos(th), r * math.sin(th), z)))
        make_tube_curve(f"RoseCurve_{k_freq}", pts, radius=r_tube, closed=True, mat=mat_c)

    make_beveled_ring("PolarOuter", 2.52, 0.058, 0.028, segments=180, rot_euler=tilt, mat=m_brass)
    make_beveled_ring("PolarMid", 1.72, 0.036, 0.020, segments=144, rot_euler=tilt, mat=m_gold_fil)
    make_beveled_ring("PolarInner", 0.78, 0.048, 0.024, segments=120, rot_euler=tilt, mat=m_brass)
    add_degree_ticks("PolarTicks", 2.61, 48, 4, rot_euler=tilt, tick_len=0.12,
                     mat_minor=m_coral_fil, mat_major=m_gold_fil)
    make_crystal_prism("PolarCore", 0.36, 0.58, sides=8, bevel_w=0.018, rot_euler=tilt, mat=m_gold_fil)

    return dict(exposure=1.02, bloom_thresh=1.18, bloom_tight=(3.0, 0.34),
                bloom_med=(13.0, 0.22), bloom_wide=(38.0, 0.09))


def build_sculpture_tesseract_crystal(res: int, samples: int, device_pref: str):
    """Dramatic 3D perspective-projected violet-blue hypercube + golden inner cube (#7E8CE0 / #C4A5FF)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.6, 0.92), lens=54.0,
                refl_warm="#F2D29B", refl_cool="#7E8CE0", refl_boost=1.7)
    add_studio_optical_rig(key_hex="#DEC8FF", rim_hex="#7E8CE0", fill_hex="#F2D29B", strength=1.25)

    m_outer_glass = mat_optical_glass("TessGlass", "#4658CC", "#C4A5FF", ior=1.45,
                                      rim_emit=3.2, core_emit=0.04, fresnel_pow=3.4,
                                      base_alpha=0.08, thin_film_ior=1.82)
    m_outer_edge = mat_plasma_filament("TessEdge", "#EAE0FF", "#7E8CE0", core_str=5.2, edge_str=1.6)
    m_strut = mat_plasma_filament("TessStrut", "#DFD0FF", "#A892FF", core_str=3.6, edge_str=1.3)
    m_inner_gold = mat_iridescent_crystal("InnerGold", "#E89828", "#FFE694", ior=1.68, rim_emit=5.6, core_emit=1.15)
    m_inner_edge = mat_plasma_filament("InnerGoldEdge", "#FFF4C4", "#FFAA28", core_str=8.5, edge_str=3.2)
    m_vert_jewel = mat_iridescent_crystal("VertJewel", "#9E84FF", "#FFFFFF", ior=1.74, rim_emit=4.8, core_emit=0.8)

    rot_xw = math.radians(22)
    rot_zw = math.radians(16)
    rot_3d = Euler((math.radians(24), math.radians(-18), math.radians(32)), "XYZ").to_matrix()

    verts_3d = []
    for i in range(16):
        x = 1.0 if (i & 1) else -1.0
        y = 1.0 if (i & 2) else -1.0
        z = 1.0 if (i & 4) else -1.0
        w = 1.0 if (i & 8) else -1.0
        cx, sx = math.cos(rot_xw), math.sin(rot_xw)
        x, w = x * cx - w * sx, x * sx + w * cx
        cz, sz = math.cos(rot_zw), math.sin(rot_zw)
        z, w = z * cz - w * sz, z * sz + w * cz
        scale = 2.66 / (3.15 - w)
        verts_3d.append(rot_3d @ Vector((x * scale, y * scale, z * scale)))

    def build_cube_faces(name, idxs, mat):
        mesh = bpy.data.meshes.new(name)
        bm = bmesh.new()
        bvs = [bm.verts.new(verts_3d[k]) for k in idxs]
        for fd in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
            bm.faces.new([bvs[k] for k in fd])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        o = bpy.data.objects.new(name, mesh)
        link_obj(o, mat, smooth=False)
        mod = o.modifiers.new("Solidify", "SOLIDIFY")
        mod.thickness = 0.028
        return o

    build_cube_faces("OuterCubeGlass", list(range(8, 16)), m_outer_glass)
    build_cube_faces("InnerCubeGold", list(range(0, 8)), m_inner_gold)

    for i in range(16):
        for bit in (1, 2, 4, 8):
            j = i | bit
            if j > i:
                p0, p1 = verts_3d[i], verts_3d[j]
                if bit == 8:
                    make_tube_curve(f"Strut_{i}_{j}", [p0, p1], radius=0.018, mat=m_strut)
                    mid = (p0 + p1) * 0.5
                    ring_rot = (p1 - p0).normalized().to_track_quat("Z", "Y").to_euler()
                    make_beveled_ring(f"StrutCollar_{i}_{j}", 0.088, 0.022, 0.012, segments=48,
                                      rot_euler=ring_rot, loc=mid, mat=m_outer_edge)
                elif i >= 8:
                    make_tube_curve(f"OuterEdge_{i}_{j}", [p0, p1], radius=0.026, mat=m_outer_edge)
                else:
                    make_tube_curve(f"InnerEdge_{i}_{j}", [p0, p1], radius=0.036, mat=m_inner_edge)

    for i, v in enumerate(verts_3d):
        is_outer = i >= 8
        make_crystal_prism(f"Vert_{i}", 0.10 if is_outer else 0.072,
                           0.22 if is_outer else 0.16, sides=4, bevel_w=0.010,
                           loc=v, mat=m_vert_jewel if is_outer else m_inner_edge)

    make_beveled_ring("TessHaloRing", 2.54, 0.028, 0.015, segments=160,
                      rot_euler=(math.radians(66), math.radians(-22), math.radians(15)),
                      mat=m_outer_edge)

    return dict(exposure=1.04, bloom_thresh=1.15, bloom_tight=(3.0, 0.36),
                bloom_med=(14.0, 0.24), bloom_wide=(40.0, 0.10))


def build_sculpture_fibonacci_nebula(res: int, samples: int, device_pref: str):
    """Glowing golden-coral logarithmic Fibonacci spiral & phi rings (#E0846C / #F2D29B)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.6, 1.50), lens=54.0,
                refl_warm="#FFE2B4", refl_cool="#D86C54", refl_boost=1.6)
    add_studio_optical_rig(key_hex="#FFE2B8", rim_hex="#E0846C", fill_hex="#FFF2D6", strength=1.2)

    m_ribbon = mat_energy_veil("FibVeil", "#C86248", "#F2D29B", strength=1.05, opacity=0.34, fresnel_boost=2.9, stripe_freq=13.0)
    m_glass = mat_optical_glass("FibGlass", "#D47058", "#FFE8C2", ior=1.54, rim_emit=3.8, core_emit=0.14, base_alpha=0.28)
    m_brass = mat_luminous_brass("FibBrass", "#C48A48", "#FFEEC8", base_emit=0.12, rim_emit=2.4)
    m_gold_fil = mat_plasma_filament("FibGoldFil", "#FFF9EA", "#F2D29B", core_str=5.8, edge_str=1.7)
    m_coral_fil = mat_plasma_filament("FibCoralFil", "#FFE8DC", "#E0846C", core_str=4.5, edge_str=1.5)
    m_seed_crys = mat_iridescent_crystal("SeedCrys", "#E0846C", "#FFF0CC", ior=1.68, rim_emit=4.6, core_emit=0.55)

    phi = (1.0 + math.sqrt(5.0)) * 0.5
    b_growth = math.log(phi) / (math.pi * 0.5)
    tilt = (math.radians(68), math.radians(-12), math.radians(18))
    rot_m = Euler(tilt, "XYZ").to_matrix()

    th_min, th_max = -2.2, 11.4
    r_scale = 0.088

    def eval_spiral_ribbon(u, v):
        th = th_min + u * (th_max - th_min)
        r = r_scale * math.exp(b_growth * th)
        env = math.sin(u * math.pi) ** 0.55
        w_rib = (0.08 + 0.25 * (r / 2.4)) * env
        z_base = (u - 0.5) * 0.74
        r_pt = r + (v - 0.5) * w_rib * 0.65
        z_pt = z_base + (v - 0.5) * w_rib * 1.15
        return tuple(rot_m @ Vector((r_pt * math.cos(th), r_pt * math.sin(th), z_pt)))

    make_ribbon_mesh("FibSpiralRibbon", eval_spiral_ribbon, u_steps=200, v_steps=14,
                     mat=m_ribbon, solidify=0.014)

    pts_main = [eval_spiral_ribbon(i / 180.0, 0.95) for i in range(181)]
    pts_inner = [eval_spiral_ribbon(i / 180.0, 0.05) for i in range(181)]
    make_tube_curve("FibMainFil", pts_main, radius=0.022, taper_ends=True, mat=m_gold_fil)
    make_tube_curve("FibInnerFil", pts_inner, radius=0.012, taper_ends=True, mat=m_coral_fil)

    pts_twin = []
    for i in range(151):
        u = i / 150.0
        th = th_min + 0.8 + u * (th_max - th_min - 1.4) + math.pi
        r = r_scale * 0.82 * math.exp(b_growth * (th - math.pi))
        z = -(u - 0.5) * 0.56
        pts_twin.append(rot_m @ Vector((r * math.cos(th), r * math.sin(th), z)))
    make_tube_curve("FibTwinFil", pts_twin, radius=0.014, taper_ends=True, mat=m_coral_fil)

    # Terraced golden-ratio concentric phi rings
    for k, (rad, a0, a1, z_off, mat_r) in enumerate([
        (0.58, 0.0, math.tau, 0.16, m_brass),
        (0.94, 0.4, 5.2, 0.06, m_gold_fil),
        (1.52, -0.8, 3.8, -0.06, m_glass),
        (2.46, 0.2, 3.4, -0.18, m_glass),
    ]):
        make_beveled_ring(f"PhiRing_{k}", rad, 0.048 if k < 2 else 0.062, 0.024, segments=128,
                          arc_start=a0, arc_end=a1, rot_euler=tilt,
                          loc=tuple(rot_m @ Vector((0, 0, z_off))), mat=mat_r)

    # 64 Phyllotaxis golden-angle crystalline seed prisms (137.508 deg)
    golden_ang = math.radians(137.507764)
    for n in range(1, 65):
        r = 0.24 * math.sqrt(n) * 1.18
        if r > 2.28:
            continue
        ang = n * golden_ang
        z = (0.36 - 0.007 * n) + 0.06 * math.sin(ang * 2.0)
        sz = 0.044 + 0.044 * (r / 2.28)
        pos = rot_m @ Vector((r * math.cos(ang), r * math.sin(ang), z))
        make_crystal_prism(f"PhiSeed_{n}", sz, sz * 2.2, sides=4, bevel_w=sz * 0.09,
                           loc=pos, rot_euler=(ang, 0.4, 0.2),
                           mat=m_seed_crys if n % 2 == 0 else m_gold_fil)

    make_crystal_prism("FibCore", 0.24, 0.42, sides=8, bevel_w=0.014, rot_euler=tilt, mat=m_gold_fil)

    return dict(exposure=1.02, bloom_thresh=1.18, bloom_tight=(3.0, 0.34),
                bloom_med=(13.0, 0.22), bloom_wide=(38.0, 0.09))


def build_sculpture_mobius_torus(res: int, samples: int, device_pref: str):
    """Sleek twisting translucent turquoise-white 3D Mobius ribbon with edge caustics (#7DE8D8 / #FFFFFF)."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -8.5, 1.60), lens=54.0,
                refl_warm="#E8FFFC", refl_cool="#38C4BC", refl_boost=1.65)
    add_studio_optical_rig(key_hex="#E6FFFC", rim_hex="#7DE8D8", fill_hex="#8CF4E8", strength=1.2)

    m_mob_glass = mat_optical_glass("MobiusGlass", "#3BC8BE", "#ECFFFD", ior=1.54,
                                    rim_emit=4.4, core_emit=0.16, base_alpha=0.28, thin_film_ior=1.78)
    m_mob_veil = mat_energy_veil("MobiusVeil", "#2BA8A0", "#B8FFF6", strength=1.05, opacity=0.28, fresnel_boost=2.8, stripe_freq=20.0)
    m_edge_fil = mat_plasma_filament("MobiusEdge", "#FFFFFF", "#7DE8D8", core_str=6.2, edge_str=1.9)
    m_sub_fil = mat_plasma_filament("MobiusSub", "#D8FFFA", "#48C8BE", core_str=3.8, edge_str=1.2)

    tilt = (math.radians(58), math.radians(-22), math.radians(16))
    rot_m = Euler(tilt, "XYZ").to_matrix()

    R = 1.72
    W = 0.72

    def eval_mobius(u, v):
        ang = u * math.tau
        half = ang * 0.5
        s = (v - 0.5) * 2.0 * W
        camber = 0.11 * (1.0 - (2.0 * v - 1.0) ** 2)
        rad = R + s * math.cos(half) + camber * math.sin(half)
        z = s * math.sin(half) - camber * math.cos(half)
        return tuple(rot_m @ Vector((rad * math.cos(ang), rad * math.sin(ang), z)))

    make_ribbon_mesh("MobiusRibbon", eval_mobius, u_steps=220, v_steps=24,
                     closed_u=False, mat=m_mob_glass, solidify=0.024)

    # Single continuous 4-pi closed boundary edge filament
    edge_pts = []
    for i in range(320):
        ang = (i / 320.0) * math.tau * 2.0
        half = ang * 0.5
        rad = R + W * math.cos(half)
        z = W * math.sin(half)
        edge_pts.append(rot_m @ Vector((rad * math.cos(ang), rad * math.sin(ang), z)))
    make_tube_curve("MobiusBoundary", edge_pts, radius=0.024, closed=True, mat=m_edge_fil)

    # Interior geodesic light-threads
    for s_frac in (-0.52, 0.0, 0.52):
        n_g = 260 if s_frac != 0.0 else 160
        turns = 2.0 if s_frac != 0.0 else 1.0
        g_pts = []
        for i in range(n_g):
            ang = (i / n_g) * math.tau * turns
            half = ang * 0.5
            s = W * s_frac
            g_pts.append(rot_m @ Vector(((R + s * math.cos(half)) * math.cos(ang),
                                         (R + s * math.cos(half)) * math.sin(ang),
                                         s * math.sin(half))))
        make_tube_curve(f"MobiusGeo_{s_frac:.2f}", g_pts, radius=0.011 if s_frac != 0.0 else 0.014,
                        closed=True, mat=m_sub_fil)

    # Ghost torus meridian rings
    for k in range(10):
        phi = (k / 10.0) * math.tau
        ring_pts = []
        for j in range(56):
            th = (j / 56.0) * math.tau
            rr = R + (W * 1.24) * math.cos(th)
            zz = (W * 1.24) * math.sin(th)
            ring_pts.append(rot_m @ Vector((rr * math.cos(phi), rr * math.sin(phi), zz)))
        make_tube_curve(f"GhostMeridian_{k}", ring_pts, radius=0.007, closed=True, mat=m_mob_veil)

    make_beveled_ring("MobiusEyeRing", 0.54, 0.024, 0.014, segments=96, rot_euler=tilt, mat=m_edge_fil)

    return dict(exposure=1.02, bloom_thresh=1.15, bloom_tight=(3.0, 0.36),
                bloom_med=(14.0, 0.24), bloom_wide=(40.0, 0.10))


# ===========================================================================
# PART B — 7 High-Craft Optical Combat & Interaction VFX (2048 -> 1024)
# ===========================================================================

def build_vfx_annihilation_zero(res: int, samples: int, device_pref: str):
    """Blinding gold-white concentric '= 0' implosion shockwave ring with radial rays."""
    reset_scene(res, samples, device_pref, ortho=True, cam_loc=(0.0, 0.0, 8.0), ortho_scale=6.8,
                refl_warm="#FFFFFF", refl_cool="#FFAA44", refl_boost=1.4)
    add_studio_optical_rig(key_hex="#FFFFFF", rim_hex="#F2D29B", fill_hex="#FF9E38", strength=1.1)

    m_white_hot = mat_plasma_filament("ZeroHot", "#FFFFFF", "#FFF0C2", core_str=9.5, edge_str=3.0)
    m_gold_ring = mat_plasma_filament("ZeroGold", "#FFF2C8", "#F2B83E", core_str=6.2, edge_str=2.0)
    m_amber_edge = mat_optical_glass("ZeroShell", "#FF9A36", "#FFEFC2", rim_emit=4.8, core_emit=0.35, base_alpha=0.22)

    make_beveled_ring("ShockMain", 1.58, 0.13, 0.07, segments=160, mat=m_white_hot)
    make_beveled_ring("ShockOuterShell", 1.80, 0.22, 0.10, segments=160, mat=m_amber_edge)
    make_beveled_ring("ShockInnerRipple", 1.12, 0.048, 0.03, segments=120, mat=m_gold_ring)
    make_beveled_ring("ShockOuterFine", 2.20, 0.028, 0.018, segments=160, mat=m_gold_ring)

    for k, (a0, a1, rad) in enumerate([
        (0.2, 1.3, 2.38), (1.9, 2.8, 2.32), (3.4, 4.5, 2.40), (5.0, 5.9, 2.30),
    ]):
        make_beveled_ring(f"ShockArc_{k}", rad, 0.040, 0.018, segments=64, arc_start=a0, arc_end=a1, mat=m_gold_ring)

    for i in range(28):
        ang = (i / 28.0) * math.tau + (0.04 if i % 2 else 0.0)
        ca, sa = math.cos(ang), math.sin(ang)
        is_card = (i % 7 == 0)
        is_maj = (i % 2 == 0)
        r_start = 0.24 if is_card else (0.58 if is_maj else 1.26)
        r_end = 2.68 if is_card else (2.34 if is_maj else 2.00)
        rb = 0.048 if is_card else (0.028 if is_maj else 0.016)
        make_tapered_spike(f"BurstRay_{i}", (ca * r_start, sa * r_start, 0.05),
                           (ca * r_end, sa * r_end, 0.05), rb, mat=m_white_hot if is_maj else m_gold_ring)

    make_sphere("ZeroCore", 0.32, mat=m_white_hot)
    make_beveled_ring("ZeroCoreRing", 0.56, 0.036, 0.02, segments=80, mat=m_white_hot)

    return dict(exposure=1.02, bloom_thresh=0.85, bloom_tight=(3.6, 0.42),
                bloom_med=(14.0, 0.28), bloom_wide=(40.0, 0.14),
                star_len=50.0, star_str=0.18, star_angles=(0.0, 90.0, 45.0, 135.0))


def build_vfx_slash_crescent(res: int, samples: int, device_pref: str):
    """Dynamic tapered calligraphic gold-white energy crescent slash (sweeping right)."""
    reset_scene(res, samples, device_pref, ortho=True, cam_loc=(0.0, 0.0, 8.0), ortho_scale=6.6,
                refl_warm="#FFFFFF", refl_cool="#F2B84B", refl_boost=1.2)
    add_studio_optical_rig(key_hex="#FFFFFF", rim_hex="#F2D29B", fill_hex="#FFAA44", strength=1.0)

    m_slash_main = mat_uv_gradient_energy("SlashMain", "#FFFFFF", "#F6D99A", "#E6822E",
                                          head_str=9.5, tail_str=0.20, v_edge_sharp=1.65)
    m_slash_wake = mat_uv_gradient_energy("SlashWake", "#FFF6DC", "#F2C14E", "#D66424",
                                          head_str=4.2, tail_str=0.10, v_edge_sharp=2.1)
    m_lead_fil = mat_plasma_filament("SlashLeadFil", "#FFFFFF", "#FFE8B8", core_str=9.0, edge_str=2.6)

    a_start = math.radians(-122.0)
    a_end = math.radians(96.0)

    def eval_crescent(u, v):
        ang = a_start + (u ** 0.92) * (a_end - a_start)
        r_outer = 2.08 + 0.28 * math.sin(u * math.pi * 0.95)
        thick_env = (math.sin(u * math.pi) ** 0.85) * (0.35 + 0.85 * u)
        r = r_outer - (1.0 - v) * (0.90 * thick_env)
        return (r * math.cos(ang) - 0.18, r * math.sin(ang), (v - 0.5) * 0.05)

    make_ribbon_mesh("SlashBlade", eval_crescent, u_steps=140, v_steps=20, mat=m_slash_main)

    def eval_wake(u, v):
        ang = (a_start - 0.12) + u * (a_end - a_start - 0.10)
        r_outer = 1.62 + 0.22 * math.sin(u * math.pi)
        r = r_outer - (1.0 - v) * (0.40 * (math.sin(u * math.pi) ** 1.1))
        return (r * math.cos(ang) - 0.18, r * math.sin(ang), -0.05)

    make_ribbon_mesh("SlashWakeRibbon", eval_wake, u_steps=110, v_steps=12, mat=m_slash_wake)

    lead_pts = [eval_crescent(0.06 + (i / 110.0) * 0.93, 0.985) for i in range(111)]
    make_tube_curve("SlashLeadingWire", lead_pts, radius=0.032, taper_ends=True, mat=m_lead_fil)

    hair_pts = []
    for i in range(81):
        u = 0.28 + (i / 80.0) * 0.68
        p = eval_crescent(u, 1.0)
        v_rad = Vector((p[0] + 0.18, p[1], 0.0)).normalized()
        hair_pts.append((p[0] + v_rad.x * 0.16, p[1] + v_rad.y * 0.16, 0.03))
    make_tube_curve("SlashHairline", hair_pts, radius=0.013, taper_ends=True, mat=m_lead_fil)

    for k, (u_s, r_off, l_sp) in enumerate([
        (0.16, 0.12, 0.42), (0.28, -0.22, 0.34), (0.42, 0.18, 0.28), (0.08, -0.08, 0.36),
    ]):
        p0 = Vector(eval_crescent(u_s, 0.65))
        p1 = Vector(eval_crescent(max(0.0, u_s - 0.08), 0.65))
        tan = (p1 - p0).normalized()
        rad_dir = Vector((p0.x + 0.18, p0.y, 0.0)).normalized()
        s0 = p0 + rad_dir * r_off
        make_tapered_spike(f"SlashSpark_{k}", s0, s0 + tan * l_sp, 0.020, mat=m_lead_fil)

    return dict(exposure=1.02, bloom_thresh=0.85, bloom_tight=(3.4, 0.40),
                bloom_med=(13.0, 0.26), bloom_wide=(36.0, 0.12))


def build_vfx_portal_vortex(res: int, samples: int, device_pref: str):
    """Swirling luminous turquoise-white Mobius portal vortex ring with crisp edge glow."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, 0.0, 8.2), lens=54.0,
                refl_warm="#E4FFFC", refl_cool="#38C4BC", refl_boost=1.45)
    add_studio_optical_rig(key_hex="#E4FFFC", rim_hex="#4FE3D0", fill_hex="#8CFFF0", strength=1.1)

    m_vortex_veil = mat_uv_gradient_energy("VortexVeil", "#FFFFFF", "#7DE8D8", "#188894",
                                           head_str=6.8, tail_str=0.18, v_edge_sharp=1.6)
    m_rim_fil = mat_plasma_filament("PortalRim", "#FFFFFF", "#7DE8D8", core_str=7.5, edge_str=2.2)
    m_cyan_fil = mat_plasma_filament("PortalCyan", "#C4FFF8", "#3CCDC0", core_str=4.8, edge_str=1.6)

    for arm in range(6):
        base_ang = (arm / 6.0) * math.tau

        def eval_arm(u, v, a0=base_ang):
            ang = a0 + u * 2.48
            r_center = 2.38 - (u ** 0.72) * 1.24
            width = (0.42 * math.sin(u * math.pi) ** 0.75) * (1.0 - 0.35 * u)
            r = r_center + (v - 0.5) * width
            z = -0.55 * (u ** 1.4) + 0.06 * math.sin(ang * 2.0)
            return (r * math.cos(ang), r * math.sin(ang), z)

        make_ribbon_mesh(f"VortexArm_{arm}", eval_arm, u_steps=80, v_steps=10, mat=m_vortex_veil)
        pts = [eval_arm(i / 80.0, 0.92) for i in range(81)]
        make_tube_curve(f"VortexWire_{arm}", pts, radius=0.018, taper_ends=True,
                        mat=m_rim_fil if arm % 2 == 0 else m_cyan_fil)

    lip_pts = []
    for i in range(200):
        th = (i / 200.0) * math.tau
        r = 1.18 + 0.06 * math.sin(th * 3.0)
        z = 0.12 * math.cos(th * 3.0)
        lip_pts.append((r * math.cos(th), r * math.sin(th), z))
    make_tube_curve("PortalLipMain", lip_pts, radius=0.040, closed=True, mat=m_rim_fil)
    make_beveled_ring("PortalLipOuter", 1.38, 0.048, 0.022, segments=160, mat=m_cyan_fil)

    for k in range(12):
        ang = (k / 12.0) * math.tau
        r = 1.92 + 0.18 * (k % 2)
        p0 = Vector((math.cos(ang) * r, math.sin(ang) * r, 0.08))
        tan = Vector((-math.sin(ang), math.cos(ang), 0.0))
        make_tapered_spike(f"PortalSpark_{k}", p0, p0 + tan * 0.36, 0.022, mat=m_rim_fil)

    return dict(exposure=1.02, bloom_thresh=0.90, bloom_tight=(3.2, 0.38),
                bloom_med=(13.0, 0.25), bloom_wide=(38.0, 0.12))


def build_vfx_boss_aura(res: int, samples: int, device_pref: str):
    """Majestic pulsing geometric halo ring with cardinal calibration rays (hollow center)."""
    reset_scene(res, samples, device_pref, ortho=True, cam_loc=(0.0, 0.0, 8.0), ortho_scale=6.9,
                refl_warm="#FFF6E0", refl_cool="#C4A058", refl_boost=1.45)
    add_studio_optical_rig(key_hex="#FFF8E8", rim_hex="#F2D29B", fill_hex="#FFFFFF", strength=1.1)

    m_white_fil = mat_plasma_filament("BossHot", "#FFFFFF", "#F8E5BE", core_str=6.8, edge_str=2.0)
    m_gold_fil = mat_plasma_filament("BossGold", "#FFF4D8", "#F2D29B", core_str=4.2, edge_str=1.4)
    m_brass = mat_luminous_brass("BossBrass", "#C89848", "#FFF6DC", base_emit=0.14, rim_emit=2.6)
    m_glass = mat_optical_glass("BossGlass", "#D4A454", "#FFFFFF", rim_emit=3.8, core_emit=0.14, base_alpha=0.22)

    make_beveled_ring("HaloOuter", 2.02, 0.070, 0.036, segments=180, mat=m_white_fil)
    make_beveled_ring("HaloCorona", 1.88, 0.22, 0.04, segments=180, mat=m_glass)
    make_beveled_ring("HaloInner", 1.66, 0.038, 0.022, segments=160, mat=m_brass)

    poly_pts = [(math.cos((i / 12.0) * math.tau + math.pi / 12.0) * 1.98,
                 math.sin((i / 12.0) * math.tau + math.pi / 12.0) * 1.98, 0.04) for i in range(12)]
    make_tube_curve("BossDodecagon", poly_pts, radius=0.015, closed=True, mat=m_gold_fil)

    for i in range(8):
        ang = (i / 8.0) * math.tau
        ca, sa = math.cos(ang), math.sin(ang)
        if i % 2 == 0:
            make_tapered_spike(f"CardOut_{i}", (ca * 1.92, sa * 1.92, 0.06),
                               (ca * 2.86, sa * 2.86, 0.06), 0.058, mat=m_white_fil)
            make_tapered_spike(f"CardIn_{i}", (ca * 1.96, sa * 1.96, 0.06),
                               (ca * 1.38, sa * 1.38, 0.06), 0.038, mat=m_gold_fil)
            make_crystal_prism(f"CardNode_{i}", 0.095, 0.16, sides=4, bevel_w=0.008,
                               loc=(ca * 2.02, sa * 2.02, 0.08), mat=m_white_fil)
        else:
            make_tapered_spike(f"DiagOut_{i}", (ca * 1.96, sa * 1.96, 0.05),
                               (ca * 2.42, sa * 2.42, 0.05), 0.028, mat=m_gold_fil)

    add_degree_ticks("BossTicks", 1.76, 48, 4, tick_len=0.10, mat_minor=m_gold_fil, mat_major=m_white_fil)

    return dict(exposure=1.02, bloom_thresh=1.05, bloom_tight=(3.2, 0.36),
                bloom_med=(13.0, 0.24), bloom_wide=(38.0, 0.10))


def build_vfx_altar_sigil(res: int, samples: int, device_pref: str):
    """Radiant golden-ivory awakening mandala ring for Power Altars & Sanctuaries."""
    reset_scene(res, samples, device_pref, ortho=True, cam_loc=(0.0, 0.0, 8.0), ortho_scale=6.8,
                refl_warm="#FFF4D8", refl_cool="#C49A48", refl_boost=1.5)
    add_studio_optical_rig(key_hex="#FFF8E6", rim_hex="#F2D29B", fill_hex="#FFE2A8", strength=1.1)

    m_white_gold = mat_plasma_filament("AltarHot", "#FFFFFF", "#F6DFB0", core_str=6.5, edge_str=1.9)
    m_gold_fil = mat_plasma_filament("AltarGold", "#FFF4DA", "#F2D29B", core_str=4.2, edge_str=1.4)
    m_brass = mat_luminous_brass("AltarBrass", "#C49240", "#FFF8E4", base_emit=0.15, rim_emit=2.6)
    m_veil = mat_optical_glass("AltarGlass", "#D8A852", "#FFF8E4", rim_emit=3.8, core_emit=0.18, base_alpha=0.22)

    make_beveled_ring("SigilOuter", 2.34, 0.072, 0.032, segments=180, mat=m_brass)
    make_beveled_ring("SigilOuterWire", 2.42, 0.020, 0.014, segments=180, mat=m_white_gold)
    make_beveled_ring("SigilMid", 1.78, 0.046, 0.024, segments=160, mat=m_brass)
    make_beveled_ring("SigilInner", 0.96, 0.040, 0.022, segments=120, mat=m_white_gold)

    for rot_off in (0.0, math.pi / 4.0):
        sq_pts = [(math.cos(rot_off + (i / 4.0) * math.tau) * 2.28,
                   math.sin(rot_off + (i / 4.0) * math.tau) * 2.28, 0.05) for i in range(4)]
        make_tube_curve(f"OctagramSq_{rot_off:.2f}", sq_pts, radius=0.022, closed=True, mat=m_white_gold)

    for i in range(8):
        ang = (i / 8.0) * math.tau + math.pi / 8.0
        ca, sa = math.cos(ang), math.sin(ang)

        def eval_sigil_petal(u, v, c=ca, s=sa):
            r = 0.88 + u * 1.18
            w = math.sin(u * math.pi) ** 0.85 * 0.34
            off = (v - 0.5) * 2.0 * w
            return (c * r - s * off, s * r + c * off, 0.02)

        make_ribbon_mesh(f"SigilPetal_{i}", eval_sigil_petal, u_steps=20, v_steps=8, mat=m_veil)
        e_pts = [eval_sigil_petal(k / 20.0, 0.0) for k in range(21)] + [eval_sigil_petal(1.0 - k / 20.0, 1.0) for k in range(1, 21)]
        make_tube_curve(f"SigilPetalRim_{i}", e_pts, radius=0.012, mat=m_gold_fil)

    add_degree_ticks("SigilTicks", 2.12, 32, 4, tick_len=0.14, mat_minor=m_gold_fil, mat_major=m_white_gold)
    for i in range(8):
        a = (i / 8.0) * math.tau
        ca, sa = math.cos(a), math.sin(a)
        make_crystal_prism(f"SigilNode_{i}", 0.09, 0.14, sides=4, bevel_w=0.008,
                           loc=(ca * 2.34, sa * 2.34, 0.07), mat=m_white_gold)
        make_tapered_spike(f"SigilSpoke_{i}", (ca * 0.35, sa * 0.35, 0.04),
                           (ca * 1.74, sa * 1.74, 0.04), 0.020, mat=m_gold_fil)

    make_crystal_prism("SigilCore", 0.34, 0.30, sides=8, bevel_w=0.015, mat=m_white_gold)

    return dict(exposure=1.02, bloom_thresh=1.08, bloom_tight=(3.0, 0.36),
                bloom_med=(13.0, 0.24), bloom_wide=(38.0, 0.10))


def build_vfx_shard_crystal(res: int, samples: int, device_pref: str):
    """Faceted luminous diamond-prism crystal glow for Theorem Shards & Rescued Spirits."""
    reset_scene(res, samples, device_pref, ortho=False, cam_loc=(0.0, -7.2, 0.60), lens=55.0,
                refl_warm="#FFF4D0", refl_cool="#98D8FF", refl_boost=1.8)
    add_studio_optical_rig(key_hex="#FFFFFF", rim_hex="#9CE0FF", fill_hex="#F2D29B", strength=1.3)

    m_outer_crys = mat_iridescent_crystal("ShardOuter", "#DF9628", "#5EC8FF", ior=1.82, rim_emit=3.4, core_emit=0.14)
    m_inner_core = mat_plasma_filament("ShardCore", "#FFF4CE", "#F2B644", core_str=5.0, edge_str=1.8)
    m_wire = mat_plasma_filament("ShardWire", "#FFF6DC", "#E8B858", core_str=4.6, edge_str=1.5)

    make_crystal_prism("ShardMain", 0.94, 2.78, sides=6, bevel_w=0.048,
                       rot_euler=(math.radians(8), math.radians(-12), math.radians(18)),
                       mat=m_outer_crys)
    make_crystal_prism("ShardHeart", 0.32, 1.02, sides=4, bevel_w=0.015,
                       rot_euler=(math.radians(8), math.radians(-12), math.radians(45)),
                       mat=m_inner_core)

    make_beveled_ring("ShardOrbitA", 1.40, 0.034, 0.018, segments=128,
                      rot_euler=(math.radians(74), math.radians(24), math.radians(-12)),
                      mat=m_wire)
    make_beveled_ring("ShardOrbitB", 1.16, 0.020, 0.012, segments=112,
                      rot_euler=(math.radians(66), math.radians(-38), math.radians(18)),
                      mat=m_wire)

    glint_c = Vector((0.30, -0.58, 0.54))
    for dx, dz, length, rad in [
        (1, 0, 0.65, 0.018), (-1, 0, 0.65, 0.018),
        (0, 1, 0.82, 0.022), (0, -1, 0.82, 0.022),
    ]:
        make_tapered_spike(f"Glint_{dx}_{dz}", glint_c,
                           glint_c + Vector((dx * length, 0.0, dz * length)), rad, mat=m_inner_core)

    return dict(exposure=1.02, bloom_thresh=1.05, bloom_tight=(3.4, 0.38),
                bloom_med=(14.0, 0.26), bloom_wide=(38.0, 0.12),
                star_len=38.0, star_str=0.14, star_angles=(0.0, 90.0))


def build_vfx_impact_star(res: int, samples: int, device_pref: str):
    """Sharp 4-point calligraphic anime/Alan-Becker parry & crit impact star flare (#FFF6D6 -> #F2D29B)."""
    reset_scene(res, samples, device_pref, ortho=True, cam_loc=(0.0, 0.0, 8.0), ortho_scale=6.9,
                refl_warm="#FFFFFF", refl_cool="#F2D29B", refl_boost=1.2)
    add_studio_optical_rig(key_hex="#FFFFFF", rim_hex="#FFF6D6", fill_hex="#F2D29B", strength=1.0)

    m_hot = mat_plasma_filament("StarHot", "#FFFFFF", "#FFF6D6", core_str=10.5, edge_str=3.4)
    m_gold = mat_plasma_filament("StarGold", "#FFF6D6", "#F2D29B", core_str=6.2, edge_str=2.0)

    for name, dx, dy, length, rb in [
        ("RayR", 1, 0, 2.75, 0.15),
        ("RayL", -1, 0, 2.75, 0.15),
        ("RayU", 0, 1, 2.42, 0.13),
        ("RayD", 0, -1, 2.42, 0.13),
    ]:
        make_tapered_spike(name, (0, 0, 0.05), (dx * length, dy * length, 0.05), rb, sides=4, mat=m_hot)

    s2 = math.sqrt(0.5)
    for idx, (dx, dy) in enumerate([(s2, s2), (-s2, s2), (-s2, -s2), (s2, -s2)]):
        make_tapered_spike(f"DiagRay_{idx}", (0, 0, 0.02), (dx * 1.48, dy * 1.48, 0.02),
                           0.062, sides=4, mat=m_gold)

    make_beveled_ring("ImpactRing", 0.72, 0.044, 0.018, segments=120, mat=m_gold)
    make_crystal_prism("ImpactCore", 0.34, 0.24, sides=4, bevel_w=0.01, mat=m_hot)

    for k in range(8):
        ang = (k / 8.0) * math.tau + 0.22
        r0 = 0.96 + 0.28 * (k % 2)
        ca, sa = math.cos(ang), math.sin(ang)
        make_tapered_spike(f"ImpactSpark_{k}", (ca * r0, sa * r0, 0.04),
                           (ca * (r0 + 0.42), sa * (r0 + 0.42), 0.04), 0.024, mat=m_gold)

    return dict(exposure=1.04, bloom_thresh=0.82, bloom_tight=(3.6, 0.42),
                bloom_med=(13.0, 0.28), bloom_wide=(38.0, 0.14),
                star_len=56.0, star_str=0.20, star_angles=(0.0, 90.0))


# ---------------------------------------------------------------------------
# Registry & Main Runner
# ---------------------------------------------------------------------------

# (stem, builder, 4k_render_res, 4k_target_res, 4k_samples, preview_res, preview_samples)
ASSETS = [
    ("sculpture_origin_orrery",     build_sculpture_origin_orrery,     4096, 1024, 128, 768, 32),
    ("sculpture_algebra_scales",    build_sculpture_algebra_scales,    4096, 1024, 128, 768, 32),
    ("sculpture_analysis_aurora",   build_sculpture_analysis_aurora,   4096, 1024, 128, 768, 32),
    ("sculpture_polar_mandala",     build_sculpture_polar_mandala,     4096, 1024, 128, 768, 32),
    ("sculpture_tesseract_crystal", build_sculpture_tesseract_crystal, 4096, 1024, 128, 768, 32),
    ("sculpture_fibonacci_nebula",  build_sculpture_fibonacci_nebula,  4096, 1024, 128, 768, 32),
    ("sculpture_mobius_torus",      build_sculpture_mobius_torus,      4096, 1024, 128, 768, 32),
    ("vfx_annihilation_zero",       build_vfx_annihilation_zero,       2048,  512, 128, 512, 28),
    ("vfx_slash_crescent",          build_vfx_slash_crescent,          2048,  512, 128, 512, 28),
    ("vfx_portal_vortex",           build_vfx_portal_vortex,           2048,  512, 128, 512, 28),
    ("vfx_boss_aura",               build_vfx_boss_aura,               2048,  512, 128, 512, 28),
    ("vfx_altar_sigil",             build_vfx_altar_sigil,             2048,  512, 128, 512, 28),
    ("vfx_shard_crystal",           build_vfx_shard_crystal,           2048,  512, 128, 512, 28),
    ("vfx_impact_star",             build_vfx_impact_star,             2048,  512, 128, 512, 28),
]


def main():
    args = parse_args()
    only = {s.strip() for s in args.only.split(",") if s.strip()} if args.only else None
    t_total = time.time()
    rendered = []

    for stem, builder, r4k, t4k, s4k, rprev, sprev in ASSETS:
        if only is not None and stem not in only:
            continue
        t0 = time.time()
        render_res = r4k if args.quality == "4k" else rprev
        target_res = t4k if args.quality == "4k" else rprev
        base_samples = s4k if args.quality == "4k" else sprev
        samples = max(12, int(round(base_samples * args.samples_scale)))

        post_kw = builder(render_res, samples, args.device)
        png_path = render_and_save(stem, args.out_dir, target_res, post_kw)
        kb = os.path.getsize(png_path) / 1024.0
        dt = time.time() - t0
        print(f"[OPTICAL] {stem}.png ({render_res}->{target_res}, {samples}s, {_ACTIVE_DEVICE}) -> {kb:.1f} KB ({dt:.2f}s)", flush=True)
        rendered.append((stem, png_path, kb))

    total_kb = sum(kb for _, _, kb in rendered)
    print(f"[OPTICAL] Done: {len(rendered)} assets, {total_kb:.1f} KB ({total_kb/1024.0:.2f} MB) in {time.time()-t_total:.1f}s", flush=True)


if __name__ == "__main__":
    main()
