"""
Projet X (Godot 4 · Voie A · V1 Jalon 1) — Colab NVIDIA GPU Volumetric SDF Cathedral Renderer.
Runs on Colab CUDA GPU (PyTorch) to render 5 ultra-high-art dark architectural volumetric backdrops
and monumental pieces in strict 1C Obsidian (#07090F) / Chalk (#F2F5FA) / Silver (#E6ECF5) / Champagne (#E6C67A):
  1. bg_origin_cathedral.png      (1920x960) — L'Origine volumetric obsidian rotunda + silver god-rays
  2. bg_origin_sealed_core.png    (1024x1024 RGBA) — Colossal Sealed Core of L'Équation Totale (4 seal sockets)
  3. bg_algebra_far.png           (1920x960 RGBA) — Monumental Algebra Celestial Scales & volumetric shafts
  4. bg_algebra_mid.png           (1920x960 RGBA) — Sculpted 3D Gothic-Math Obsidian Arches + champagne rim
  5. bg_title_monument.png        (1920x1080) — Atmospheric Title Screen sanctuary with volumetric hero backlight
"""

import math
import os
import time
import torch
import torch.nn.functional as F
import numpy as np
from PIL import Image

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"[COLAB GPU] Device: {device}", torch.cuda.get_device_name(0) if torch.cuda.is_available() else "CPU")

OUT_DIR = "/content/projet_x_gpu_assets"
os.makedirs(OUT_DIR, exist_ok=True)


def make_grid(w: int, h: int):
    ys = torch.linspace(0.0, 1.0, h, device=device)
    xs = torch.linspace(0.0, 1.0, w, device=device)
    yy, xx = torch.meshgrid(ys, xs, indexing="ij")
    return xx, yy


def hash_noise(xx: torch.Tensor, yy: torch.Tensor, scale: float, seed: float = 0.0) -> torch.Tensor:
    """Fast smooth GPU value noise for organic obsidian stone grain & volumetric mist."""
    px = xx * scale + seed * 17.3
    py = yy * scale + seed * 31.7
    ix = torch.floor(px)
    iy = torch.floor(py)
    fx = px - ix
    fy = py - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)

    def h2(a, b):
        return torch.frac(torch.sin(a * 127.1 + b * 311.7) * 43758.5453123)

    n00 = h2(ix, iy)
    n10 = h2(ix + 1.0, iy)
    n01 = h2(ix, iy + 1.0)
    n11 = h2(ix + 1.0, iy + 1.0)
    nx0 = n00 * (1.0 - ux) + n10 * ux
    nx1 = n01 * (1.0 - ux) + n11 * ux
    return nx0 * (1.0 - uy) + nx1 * uy


def fbm(xx: torch.Tensor, yy: torch.Tensor, base_scale: float = 6.0, octaves: int = 5, seed: float = 1.0) -> torch.Tensor:
    val = torch.zeros_like(xx)
    amp = 0.5
    freq = base_scale
    for i in range(octaves):
        val = val + amp * hash_noise(xx, yy, freq, seed + i * 3.7)
        freq *= 2.03
        amp *= 0.5
    return val


def sd_box(px: torch.Tensor, py: torch.Tensor, bx: float, by: float) -> torch.Tensor:
    dx = torch.abs(px) - bx
    dy = torch.abs(py) - by
    outside = torch.sqrt(torch.clamp(dx, min=0.0) ** 2 + torch.clamp(dy, min=0.0) ** 2)
    inside = torch.clamp(torch.maximum(dx, dy), max=0.0)
    return outside + inside


def sd_segment(px: torch.Tensor, py: torch.Tensor, ax: float, ay: float, bx: float, by: float) -> torch.Tensor:
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    denom = max(1e-6, bax * bax + bay * bay)
    h = torch.clamp((pax * bax + pay * bay) / denom, 0.0, 1.0)
    return torch.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2)


def sd_arch_mask(xx: torch.Tensor, yy: torch.Tensor, cx: float, arch_top: float, half_w: float,
                 pillar_w: float, aspect: float) -> tuple[torch.Tensor, torch.Tensor]:
    """
    Returns (signed_distance_of_arch_wall, inner_rim_glow) in normalized screen space.
    Models a genuine pointed Gothic-Mathematical cathedral arch with sculpted depth!
    """
    dx = (xx - cx) * aspect
    # Arch spring line where columns transition into pointed gothic curve
    spring_y = arch_top + half_w * 0.92
    # Inner arch opening distance
    in_col = torch.abs(dx) - half_w
    # Gothic pointed arch above spring_y (two offset circles meeting at an apex)
    offset = half_w * 0.42
    r_arch = half_w + offset
    dy_arc = yy - spring_y
    d_arc_l = torch.sqrt((dx + offset) ** 2 + dy_arc ** 2) - r_arch
    d_arc_r = torch.sqrt((dx - offset) ** 2 + dy_arc ** 2) - r_arch
    d_arch_open = torch.maximum(d_arc_l, d_arc_r)
    d_open = torch.where(yy < spring_y, d_arch_open, in_col)

    # Outer wall silhouette (thick carved cathedral arch frame)
    outer_col = torch.abs(dx) - (half_w + pillar_w)
    r_out = r_arch + pillar_w
    d_out_l = torch.sqrt((dx + offset) ** 2 + dy_arc ** 2) - r_out
    d_out_r = torch.sqrt((dx - offset) ** 2 + dy_arc ** 2) - r_out
    d_out = torch.where(yy < spring_y, torch.maximum(d_out_l, d_out_r), outer_col)

    # Solid stone arch is where d_open > 0 AND d_out < 0
    wall_sdf = torch.maximum(-d_open, d_out)
    # Sharp luminous architectural edge along inner intrados
    inner_rim = torch.exp(-torch.abs(d_open) * 260.0) * torch.clamp((yy - (arch_top - 0.04)) * 12.0, 0.0, 1.0)
    return wall_sdf, inner_rim


def save_tensor_rgba(rgba: torch.Tensor, filename: str):
    arr = torch.clamp(rgba * 255.0, 0.0, 255.0).to(torch.uint8).cpu().numpy()
    path = os.path.join(OUT_DIR, filename)
    Image.fromarray(arr, mode="RGBA").save(path, "PNG", optimize=True)
    print(f"[COLAB GPU] Saved {filename} ({arr.shape[1]}x{arr.shape[0]})")


# =============================================================================
# 1. BG_ORIGIN_CATHEDRAL.PNG (1920x960) — Volumetric Silver/Obsidian Rotunda
# =============================================================================
def render_origin_cathedral():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    dx = (xx - 0.5) * aspect
    dy = yy - 0.44
    rad = torch.sqrt(dx * dx + dy * dy)

    # Deep atmospheric obsidian sanctuary gradient
    mist = fbm(xx, yy, 4.5, 5, seed=2.1)
    fine_grain = fbm(xx, yy, 24.0, 3, seed=7.4)
    col = torch.zeros((H, W, 3), device=device)
    top_obs = torch.tensor([0.042, 0.056, 0.096], device=device)
    bot_obs = torch.tensor([0.014, 0.019, 0.034], device=device)
    col = top_obs * (1.0 - yy.unsqueeze(-1)) + bot_obs * yy.unsqueeze(-1)

    # Volumetric silver-white god-rays radiating from upper zenith oculus (0.5, -0.15)
    ray_dx = (xx - 0.5) * aspect
    ray_dy = yy + 0.16
    ray_ang = torch.atan2(ray_dx, ray_dy)
    rays = (0.5 + 0.5 * torch.sin(ray_ang * 14.0 + mist * 1.4)) ** 3.2
    rays = rays * torch.exp(-torch.abs(ray_ang) * 2.2) * torch.exp(-yy * 1.15) * (0.65 + 0.35 * mist)
    silver = torch.tensor([0.84, 0.89, 0.97], device=device)
    col = col + silver * (rays * 0.11).unsqueeze(-1)

    # 3 receding tiers of monumental Gothic-Mathematical obsidian arches with volumetric depth fog
    arches = [
        (0.50, 0.06, 0.36, 0.068, 0.14),
        (0.16, 0.16, 0.22, 0.055, 0.12),
        (0.84, 0.16, 0.22, 0.055, 0.12),
        (0.50, 0.14, 0.68, 0.045, 0.08),
    ]
    for cx, atop, hw, pw, rim_str in arches:
        sdf, rim = sd_arch_mask(xx, yy, cx, atop, hw, pw, aspect)
        stone = torch.sigmoid(-sdf * 220.0)
        # Sculpted stone shading with subtle bevel & obsidian grain
        stone_col = torch.tensor([0.052, 0.068, 0.108], device=device) * (0.82 + 0.32 * fine_grain.unsqueeze(-1))
        stone_col = stone_col * (1.0 - 0.45 * yy.unsqueeze(-1))
        col = col * (1.0 - stone.unsqueeze(-1) * 0.72) + stone_col * (stone.unsqueeze(-1) * 0.72)
        col = col + silver * (rim * rim_str).unsqueeze(-1)

    # Giant subtle meridian rings & compass graduations framing L'Origine (0)
    for r_ring, alpha_r in [(0.24, 0.16), (0.38, 0.11), (0.56, 0.07)]:
        ring_line = torch.exp(-torch.abs(rad - r_ring) * 320.0)
        col = col + silver * (ring_line * alpha_r).unsqueeze(-1)

    # Fine vertical & horizontal cardinal hairlines passing through the Sealed Core
    v_axis = torch.exp(-torch.abs(dx) * 340.0) * 0.11
    h_axis = torch.exp(-torch.abs(dy) * 340.0) * 0.09
    col = col + silver * (v_axis + h_axis).unsqueeze(-1)

    # Soft bottom abyssal haze & gentle star-like chalk dust motes
    fog = torch.clamp((yy - 0.55) / 0.45, 0.0, 1.0) ** 1.8 * (0.5 + 0.5 * mist)
    col = col + torch.tensor([0.07, 0.09, 0.14], device=device) * (fog * 0.28).unsqueeze(-1)
    motes = (hash_noise(xx, yy, 110.0, 11.2) > 0.9965).float() * (0.35 + 0.65 * mist)
    col = col + silver * (motes * 0.24).unsqueeze(-1)

    rgba = torch.cat([col, torch.ones((H, W, 1), device=device)], dim=-1)
    save_tensor_rgba(rgba, "bg_origin_cathedral.png")


# =============================================================================
# 2. BG_ORIGIN_SEALED_CORE.PNG (1024x1024 RGBA) — Colossal Sealed Core Monument
# =============================================================================
def render_origin_sealed_core():
    S = 1024
    xx, yy = make_grid(S, S)
    px = (xx - 0.5) * 2.0
    py = (yy - 0.5) * 2.0
    r = torch.sqrt(px * px + py * py)
    ang = torch.atan2(py, px)
    grain = fbm(xx, yy, 18.0, 4, seed=4.4)

    rgb = torch.zeros((S, S, 3), device=device)
    alpha = torch.zeros((S, S), device=device)

    silver = torch.tensor([0.88, 0.92, 0.98], device=device)
    obs_dark = torch.tensor([0.045, 0.058, 0.092], device=device)

    # Outer carved obsidian astrolabe ring (r in 0.68..0.82)
    ring_sdf = torch.abs(r - 0.75) - 0.055
    ring_mask = torch.sigmoid(-ring_sdf * 140.0)
    ring_bevel = torch.exp(-torch.abs(ring_sdf) * 200.0)
    # Subtle 12-division clock/compass tick engravings on the outer ring
    ticks = torch.exp(-torch.abs(torch.sin(ang * 12.0)) * 55.0) * (r > 0.62).float() * (r < 0.86).float()

    # Inner dark obsidian diamond sanctuary (rotated square |px|+|py| < 0.44)
    diam_sdf = (torch.abs(px) + torch.abs(py)) * 0.7071 - 0.34
    diam_mask = torch.sigmoid(-diam_sdf * 140.0)
    diam_rim = torch.exp(-torch.abs(diam_sdf) * 180.0)

    # Inner hollow void core '0' diamond
    void_sdf = (torch.abs(px) + torch.abs(py)) * 0.7071 - 0.16
    void_mask = torch.sigmoid(-void_sdf * 140.0)
    void_rim = torch.exp(-torch.abs(void_sdf) * 220.0)

    # 4 cardinal seal conduits extending West, East, North, South
    c_h = sd_box(px, py, 0.92, 0.024)
    c_v = sd_box(px, py, 0.024, 0.92)
    cond_sdf = torch.minimum(c_h, c_v)
    cond_mask = torch.sigmoid(-cond_sdf * 140.0) * (r > 0.34).float()
    cond_rim = torch.exp(-torch.abs(cond_sdf) * 200.0) * (r > 0.34).float()

    # Combine solid obsidian stone geometry
    stone = torch.clamp(ring_mask + diam_mask + cond_mask, 0.0, 1.0)
    stone_col = obs_dark * (0.78 + 0.36 * grain.unsqueeze(-1))
    rgb = stone_col * stone.unsqueeze(-1)
    # Carve pure abyssal hollow interior inside inner diamond
    rgb = rgb * (1.0 - void_mask.unsqueeze(-1) * 0.82)

    # Crisp luminous silver-chalk architectural rims & compass rings
    thin_r1 = torch.exp(-torch.abs(r - 0.56) * 240.0) * 0.65
    thin_r2 = torch.exp(-torch.abs(r - 0.90) * 240.0) * 0.45
    rims = torch.clamp(ring_bevel * 0.85 + diam_rim * 1.0 + void_rim * 0.95 + cond_rim * 0.55 + ticks * 0.42 + thin_r1 + thin_r2, 0.0, 1.4)
    rgb = rgb + silver * rims.unsqueeze(-1)

    # Soft central ethereal silver glow
    glow = torch.exp(-r * r * 3.2) * 0.24
    rgb = rgb + silver * glow.unsqueeze(-1)

    alpha = torch.clamp(stone * 0.94 + rims * 0.95 + glow * 0.75, 0.0, 1.0)
    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_origin_sealed_core.png")


# =============================================================================
# 3. BG_ALGEBRA_FAR.PNG (1920x960 RGBA) — Volumetric Celestial Balance & God-Rays
# =============================================================================
def render_algebra_far():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    dx = (xx - 0.5) * aspect
    dy = yy - 0.34
    rad = torch.sqrt(dx * dx + dy * dy)
    mist = fbm(xx, yy, 5.0, 5, seed=9.3)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.88, 0.92, 0.98], device=device)

    rgb = torch.zeros((H, W, 3), device=device)
    alpha = torch.zeros((H, W), device=device)

    # Soft champagne-silver volumetric shafts angled gracefully across the upper cathedral
    ray_dx = (xx - 0.52) * aspect
    ray_dy = yy + 0.22
    ray_ang = torch.atan2(ray_dx, ray_dy)
    shafts = (0.5 + 0.5 * torch.sin(ray_ang * 11.0 + 0.6 + mist * 1.2)) ** 3.8
    shafts = shafts * torch.exp(-torch.abs(ray_ang) * 2.1) * torch.exp(-yy * 1.35) * (0.6 + 0.4 * mist)
    rgb = rgb + (champagne * 0.65 + chalk * 0.35) * (shafts * 0.22).unsqueeze(-1)
    alpha = alpha + shafts * 0.22

    # Colossal celestial meridian pillar & concentric astrolabe rings
    meridian = torch.exp(-torch.abs(dx) * 280.0) * torch.clamp(1.0 - yy * 0.9, 0.0, 1.0)
    r1 = torch.exp(-torch.abs(rad - 0.18) * 260.0)
    r2 = torch.exp(-torch.abs(rad - 0.34) * 280.0)
    r3 = torch.exp(-torch.abs(rad - 0.52) * 300.0)

    # Monumental tilted celestial balance beam spanning the horizon
    beam = torch.exp(-sd_segment(dx, dy, -0.78, 0.08, 0.78, -0.08) * 220.0)
    # Left & right suspended vertical balance cords + parabolic cradles
    cord_l = torch.exp(-sd_segment(dx, dy, -0.56, 0.058, -0.56, 0.34) * 280.0)
    cord_r = torch.exp(-sd_segment(dx, dy, 0.56, -0.058, 0.56, 0.22) * 280.0)
    bowl_l = torch.exp(-torch.abs(torch.sqrt((dx + 0.56) ** 2 + (dy - 0.26) ** 2) - 0.16) * 240.0) * (dy > 0.31).float()
    bowl_r = torch.exp(-torch.abs(torch.sqrt((dx - 0.56) ** 2 + (dy - 0.14) ** 2) - 0.16) * 240.0) * (dy > 0.19).float()

    gold_lines = torch.clamp(r1 * 0.42 + r3 * 0.24 + beam * 0.44 + bowl_l * 0.38 + bowl_r * 0.38, 0.0, 0.55)
    chalk_lines = torch.clamp(meridian * 0.28 + r2 * 0.24 + cord_l * 0.24 + cord_r * 0.24, 0.0, 0.42)

    rgb = rgb + champagne * gold_lines.unsqueeze(-1) + chalk * chalk_lines.unsqueeze(-1)
    alpha = torch.clamp(alpha + gold_lines + chalk_lines, 0.0, 0.65)
    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_algebra_far.png")


# =============================================================================
# 4. BG_ALGEBRA_MID.PNG (1920x960 RGBA) — Sculpted 3D Gothic-Math Obsidian Arches
# =============================================================================
def render_algebra_mid():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    grain = fbm(xx, yy, 20.0, 4, seed=5.5)
    mist = fbm(xx, yy, 4.0, 4, seed=12.1)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.86, 0.90, 0.96], device=device)
    obs_stone = torch.tensor([0.072, 0.092, 0.142], device=device)

    rgb = torch.zeros((H, W, 3), device=device)
    alpha = torch.zeros((H, W), device=device)

    arch_list = [
        (0.17, 0.18, 0.21, 0.056),
        (0.50, 0.08, 0.34, 0.068),
        (0.83, 0.18, 0.21, 0.056),
    ]
    for cx, atop, hw, pw in arch_list:
        sdf, rim = sd_arch_mask(xx, yy, cx, atop, hw, pw, aspect)
        stone = torch.sigmoid(-sdf * 180.0)
        # Sculpted SDF bevel shading (ambient occlusion near edges)
        ao = torch.clamp(-sdf * 28.0, 0.25, 1.0)
        shaded = obs_stone * (0.70 + 0.38 * grain.unsqueeze(-1)) * ao.unsqueeze(-1)
        # Subtle engraved horizontal stonework bands
        band = torch.exp(-torch.abs(torch.sin(yy * 28.0)) * 40.0) * stone * 0.08
        shaded = shaded + chalk * band.unsqueeze(-1)

        # Fade gracefully toward abyssal floor and upper haze
        v_fade = torch.clamp((yy - 0.02) * 3.5, 0.0, 1.0) * torch.clamp((1.03 - yy) * 4.5, 0.0, 1.0)
        s_a = stone * v_fade * (0.58 + 0.12 * mist)
        r_a = rim * v_fade * 0.34

        rgb = rgb * (1.0 - s_a.unsqueeze(-1)) + shaded * s_a.unsqueeze(-1) + champagne * r_a.unsqueeze(-1)
        alpha = torch.clamp(alpha + s_a + r_a, 0.0, 0.82)

    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_algebra_mid.png")


# =============================================================================
# 5. BG_TITLE_MONUMENT.PNG (1920x1080) — Sculptural Asymmetric Title Sanctuary
# =============================================================================
def render_title_monument():
    W, H = 1920, 1080
    aspect = W / H
    xx, yy = make_grid(W, H)
    mist = fbm(xx, yy, 5.0, 5, seed=14.7)
    grain = fbm(xx, yy, 22.0, 3, seed=3.1)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.90, 0.94, 0.99], device=device)

    # Rich asymmetric obsidian depth (illuminated monument on left x~0.31, serene dark velvet right x~0.68 for Title!)
    dx_hero = (xx - 0.31) * aspect
    dy_hero = yy - 0.48
    r_hero = torch.sqrt(dx_hero * dx_hero + dy_hero * dy_hero)

    top_c = torch.tensor([0.044, 0.058, 0.098], device=device)
    bot_c = torch.tensor([0.015, 0.020, 0.036], device=device)
    col = top_c * (1.0 - yy.unsqueeze(-1)) + bot_c * yy.unsqueeze(-1)

    # Soft volumetric spotlight halo behind Hero's obsidian pedestal on the left
    hero_bloom = torch.exp(-r_hero * r_hero * 3.4) * (0.75 + 0.25 * mist)
    col = col + (chalk * 0.6 + champagne * 0.4) * (hero_bloom * 0.14).unsqueeze(-1)

    # Dramatic volumetric light shafts angling down onto the left Hero sanctuary
    ray_ang = torch.atan2((xx - 0.26) * aspect, yy + 0.18)
    shafts = (0.5 + 0.5 * torch.sin(ray_ang * 13.0 + mist * 1.4)) ** 3.4
    shafts = shafts * torch.exp(-torch.abs(ray_ang) * 2.4) * torch.exp(-yy * 1.1)
    col = col + champagne * (shafts * 0.095).unsqueeze(-1)

    # Monumental cathedral arch framing the Hero on the left (x = 0.31)
    sdf, rim = sd_arch_mask(xx, yy, 0.31, 0.07, 0.32, 0.062, aspect)
    stone = torch.sigmoid(-sdf * 190.0)
    stone_col = torch.tensor([0.056, 0.072, 0.114], device=device) * (0.8 + 0.3 * grain.unsqueeze(-1))
    col = col * (1.0 - stone.unsqueeze(-1) * 0.72) + stone_col * (stone.unsqueeze(-1) * 0.72)
    col = col + champagne * (rim * 0.24).unsqueeze(-1)

    # Celestial astrolabe rings & tilted equilibrium line centered behind the Hero
    for rr, a_val, is_gold in [(0.24, 0.24, True), (0.36, 0.14, False), (0.48, 0.10, True)]:
        rl = torch.exp(-torch.abs(r_hero - rr) * 290.0)
        col = col + (champagne if is_gold else chalk) * (rl * a_val).unsqueeze(-1)

    # Subtle tilted balance chord crossing gently into the right half
    chord = torch.exp(-sd_segment(dx_hero, dy_hero, -0.52, 0.12, 0.78, -0.14) * 280.0) * 0.16
    col = col + champagne * chord.unsqueeze(-1)

    # Sculpted monolithic dark obsidian pedestal base under Hero at left-bottom (x ~ 0.31, y > 0.75)
    ped_sdf = sd_box(xx - 0.31, yy - 0.89, 0.145, 0.13)
    ped_mask = torch.sigmoid(-ped_sdf * 260.0)
    ped_top = torch.exp(-torch.abs(yy - 0.76) * 380.0) * (torch.abs(xx - 0.31) < 0.148).float()
    ped_col = torch.tensor([0.032, 0.042, 0.072], device=device) * (0.85 + 0.25 * grain.unsqueeze(-1))
    col = col * (1.0 - ped_mask.unsqueeze(-1)) + ped_col * ped_mask.unsqueeze(-1)
    col = col + chalk * (ped_top * 0.92).unsqueeze(-1)

    # Darken right side subtly so serif title typography 'PROJET X' has razor-sharp contrast
    right_vignette = torch.clamp((xx - 0.52) * 1.4, 0.0, 0.38)
    col = col * (1.0 - right_vignette.unsqueeze(-1))

    # Fine floating chalk & champagne motes
    motes = (hash_noise(xx, yy, 130.0, 21.4) > 0.996).float() * (0.35 + 0.65 * mist)
    col = col + (chalk * 0.7 + champagne * 0.3) * (motes * 0.32).unsqueeze(-1)

    rgba = torch.cat([col, torch.ones((H, W, 1), device=device)], dim=-1)
    save_tensor_rgba(rgba, "bg_title_monument.png")


if __name__ == "__main__":
    t0 = time.time()
    render_origin_cathedral()
    render_origin_sealed_core()
    render_algebra_far()
    render_algebra_mid()
    render_title_monument()
    print(f"[COLAB GPU] ALL 5 VOLUMETRIC HIGH-ART ASSETS RENDERED IN {time.time() - t0:.2f}s!")
