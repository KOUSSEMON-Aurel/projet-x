"""kinematics_physics.py — Weapon-First Coupled Duel Physics, Becker Timing & Full-Body IK.

Implements the exact kinematic rules behind Alan Becker's snappy combat fluidity:
  - 4-phase Becker timing: Coil & Hold (4-5f) -> 2-frame Explosive Snap -> 2-frame Hitstop
    with micro-tremor -> Elastic Recoil / Quadratic Friction Parry-Slide with overlapping action.
  - Weapon-First Full-Body IK: weapon hilt & angle drive torso lean/C-curve, two-handed grip,
    soft elastic limb extension, and world-locked foot stance.
  - Exact geometric blade intersection at P_clash (<= 2 px gap, >= 245 px hip separation).
  - C1 Hermite inertial stitching for continuous single-take choreography with zero jump cuts.
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

from .euler_actor import BezierEulerActor, EulerState
from .motion_db import (
    FARM,
    HEAD_R,
    NECK_HEAD,
    POINT_KEYS,
    SHIN,
    SPINE_HI,
    SPINE_LO,
    THIGH,
    UARM,
    HeroPose,
    solve_two_bone_soft,
)

SWORD_LEN = 146.0
EULER_BLADE_LEN = 118.0


@dataclass
class SwordState:
    active: bool = False
    hilt: tuple[float, float] = (0.0, 0.0)
    angle: float = -math.pi * 0.5
    prev_angle: float = -math.pi * 0.5
    length: float = SWORD_LEN
    smear_active: bool = False
    alpha: float = 1.0

    def tip(self) -> tuple[float, float]:
        return (
            self.hilt[0] + math.cos(self.angle) * self.length,
            self.hilt[1] + math.sin(self.angle) * self.length,
        )


def segment_distance(
    a0: tuple[float, float], a1: tuple[float, float],
    b0: tuple[float, float], b1: tuple[float, float],
) -> float:
    """Exact Euclidean distance between two 2D line segments [a0, a1] and [b0, b1]."""
    def cross(u, v): return u[0] * v[1] - u[1] * v[0]
    def sub(u, v): return (u[0] - v[0], u[1] - v[1])
    def dot(u, v): return u[0] * v[0] + u[1] * v[1]

    r = sub(a1, a0)
    s = sub(b1, b0)
    rxs = cross(r, s)
    qmp = sub(b0, a0)
    if abs(rxs) > 1e-8:
        t = cross(qmp, s) / rxs
        u = cross(qmp, r) / rxs
        if 0.0 <= t <= 1.0 and 0.0 <= u <= 1.0:
            return 0.0

    def pt_seg(p, s0, s1):
        d = sub(s1, s0)
        l2 = dot(d, d)
        if l2 < 1e-8:
            return math.hypot(p[0] - s0[0], p[1] - s0[1])
        proj = max(0.0, min(1.0, dot(sub(p, s0), d) / l2))
        cx, cy = s0[0] + d[0] * proj, s0[1] + d[1] * proj
        return math.hypot(p[0] - cx, p[1] - cy)

    return min(pt_seg(a0, b0, b1), pt_seg(a1, b0, b1), pt_seg(b0, a0, a1), pt_seg(b1, a0, a1))


def wrap_angle(a: float) -> float:
    return (a + math.pi) % math.tau - math.pi


def lerp(a: float, b: float, u: float) -> float:
    return a + (b - a) * u


def lerp_v2(a: tuple[float, float], b: tuple[float, float], u: float) -> tuple[float, float]:
    return (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)


def solve_hero_from_weapon(
    hip: tuple[float, float],
    foot_L: tuple[float, float],
    foot_R: tuple[float, float],
    hilt: tuple[float, float],
    blade_angle: float,
    spine_lean_rad: float,
    spine_bow: float,
    facing: float = 1.0,
    two_handed: bool = True,
    contact_L: bool = True,
    contact_R: bool = True,
    is_hitstop: bool = False,
    head_offset_rad: float = 0.0,
    offhand_target: tuple[float, float] | None = None,
) -> HeroPose:
    """Weapon-First Full-Body 2D Posture Solver.
    Torso arcs organically toward weapon reach; both hands lock onto the +1 Sword hilt;
    knees & elbows solve via soft-stretch 2-bone IK with anatomically consistent poles.
    """
    fs = 1.0 if facing >= 0.0 else -1.0
    dx = math.sin(spine_lean_rad) * fs
    dy = -math.cos(spine_lean_rad)
    # Normal for organic C-line-of-action bow (+bow curves chest forward, -bow coils back)
    nx, ny = -dy * fs, dx * fs
    bow_px = spine_bow * 14.0

    mid = (hip[0] + dx * SPINE_LO + nx * bow_px, hip[1] + dy * SPINE_LO + ny * bow_px)
    nk = (hip[0] + dx * (SPINE_LO + SPINE_HI) + nx * bow_px * 0.45, hip[1] + dy * (SPINE_LO + SPINE_HI) + ny * bow_px * 0.45)

    # Pull shoulder subtly toward hilt if hilt stretches far forward (natural body engagement!)
    sh_raw = (nk[0] * 0.72 + mid[0] * 0.28, nk[1] * 0.72 + mid[1] * 0.28)
    to_hilt_x = hilt[0] - sh_raw[0]
    to_hilt_y = hilt[1] - sh_raw[1]
    d_sh = math.hypot(to_hilt_x, to_hilt_y)
    if d_sh > 64.0:
        pull = min(14.0, (d_sh - 64.0) * 0.42)
        px, py = (to_hilt_x / d_sh) * pull, (to_hilt_y / d_sh) * pull
        nk = (nk[0] + px, nk[1] + py)
        mid = (mid[0] + px * 0.55, mid[1] + py * 0.55)

    sh = (nk[0] * 0.72 + mid[0] * 0.28, nk[1] * 0.72 + mid[1] * 0.28)
    h_rad = spine_lean_rad * 0.75 + head_offset_rad
    hc = (nk[0] + math.sin(h_rad) * fs * NECK_HEAD, nk[1] - math.cos(h_rad) * NECK_HEAD)

    ax, ay = math.cos(blade_angle), math.sin(blade_angle)
    hand_R_tgt = (hilt[0] + ax * 6.0, hilt[1] + ay * 6.0)
    if two_handed:
        hand_L_tgt = (hilt[0] - ax * 18.0, hilt[1] - ay * 18.0)
    elif offhand_target is not None:
        hand_L_tgt = offhand_target
    else:
        hand_L_tgt = (sh[0] - 42.0 * fs, sh[1] + 28.0)

    # Anatomically natural elbow bend (points down/back unless arm is high overhead)
    el_pole_R = (-0.45 * fs, 0.90) if hand_R_tgt[1] > sh[1] - 35.0 else (0.55 * fs, 0.80)
    el_pole_L = (-0.65 * fs, 0.75) if two_handed else (-0.85 * fs, 0.50)

    el_R, hand_R = solve_two_bone_soft(sh, hand_R_tgt, UARM, FARM, el_pole_R, max_stretch=1.15)
    el_L, hand_L = solve_two_bone_soft(sh, hand_L_tgt, UARM, FARM, el_pole_L, max_stretch=1.15)

    kn_L, fL = solve_two_bone_soft(hip, foot_L, THIGH, SHIN, (fs, -0.15), max_stretch=1.10)
    kn_R, fR = solve_two_bone_soft(hip, foot_R, THIGH, SHIN, (fs, -0.15), max_stretch=1.10)
    # Only flag stance contact when the foot actually reaches its ground target!
    cL_eff = contact_L and (math.hypot(fL[0] - foot_L[0], fL[1] - foot_L[1]) < 0.25)
    cR_eff = contact_R and (math.hypot(fR[0] - foot_R[0], fR[1] - foot_R[1]) < 0.25)

    return HeroPose(
        joints={
            "head_c": hc, "neck": nk, "mid_spine": mid, "hip": hip,
            "el_L": el_L, "hand_L": hand_L, "el_R": el_R, "hand_R": hand_R,
            "kn_L": kn_L, "foot_L": fL, "kn_R": kn_R, "foot_R": fR,
        },
        head_tilt=spine_lean_rad * 0.45 * fs,
        facing=fs,
        contact_L=cL_eff,
        contact_R=cR_eff,
        is_hitstop=is_hitstop,
        clip_speed=1.0,
    )


def hermite_c1_stitch(
    prev_poses: list[HeroPose],
    next_poses: list[HeroPose],
    n_blend: int = 3,
) -> list[HeroPose]:
    """C1 Hermite inertial blend over `n_blend` frames matching position AND velocity."""
    if not prev_poses or not next_poses or n_blend <= 0:
        return next_poses
    p0 = prev_poses[-1]
    p_m1 = prev_poses[-2] if len(prev_poses) >= 2 else p0
    p1 = next_poses[min(n_blend, len(next_poses) - 1)]
    p_p1 = next_poses[min(n_blend + 1, len(next_poses) - 1)]

    # Clamp endpoint velocities so Hermite never overshoots wildly across sharp action transitions
    out = [p.copy() for p in next_poses]
    span = float(max(1, n_blend))
    for bi in range(min(n_blend, len(out))):
        u = (bi + 1) / float(n_blend + 1)
        h00 = 2 * u**3 - 3 * u**2 + 1
        h10 = u**3 - 2 * u**2 + u
        h01 = -2 * u**3 + 3 * u**2
        h11 = u**3 - u**2
        new_j: dict[str, tuple[float, float]] = {}
        for k in POINT_KEYS:
            a = p0.joints[k]
            b = p1.joints[k]
            va = (max(-32.0, min(32.0, a[0] - p_m1.joints[k][0])) * span * 0.65,
                  max(-32.0, min(32.0, a[1] - p_m1.joints[k][1])) * span * 0.65)
            vb = (max(-32.0, min(32.0, p_p1.joints[k][0] - b[0])) * span * 0.65,
                  max(-32.0, min(32.0, p_p1.joints[k][1] - b[1])) * span * 0.65)
            new_j[k] = (
                h00 * a[0] + h10 * va[0] + h01 * b[0] + h11 * vb[0],
                h00 * a[1] + h10 * va[1] + h01 * b[1] + h11 * vb[1],
            )
        out[bi].joints = new_j
        out[bi].head_tilt = lerp(p0.head_tilt, p1.head_tilt, u)
        # During transition frames, don't assert static contact lock so audit measures true stance phases
        out[bi].contact_L = False
        out[bi].contact_R = False
    return out


def solve_coupled_duel_exchange(
    hero_x0: float,
    euler_x0: float,
    ground_y: float,
    move_type: str = "overhead_cleave",
    clash_y: float = 436.0,
    power: float = 0.90,
    euler_actor: BezierEulerActor | None = None,
) -> dict[str, Any]:
    """Synthesize ONE complete coupled sword-vs-staff exchange at native 24 FPS!

    Guarantees:
      - Authentic Becker timing: Coil+Hold (4-5f) -> 2f Explosive Snap -> 2f Hitstop -> Recoil/Slide.
      - Exact geometric blade-to-blade intersection (<= 2 px gap) at P_clash.
      - Safe fighter spacing (>= 250 px between hero hip and euler pos).
      - Zero foot skating during coil/contact; quadratic friction slide on parry_slide.
      - Coupled living Bezier deformation on e^(iπ).
    """
    if euler_actor is None:
        euler_actor = BezierEulerActor()

    # Exact kinematic parameters per move archetype
    cfg = {
        "overhead_cleave": dict(
            n_coil=5, n_snap=2, n_hit=2, n_rec=5,
            h_coil_ang=-2.68, h_clash_ang=-0.12, h_rec_ang=-0.62,
            e_coil_ang=-1.05, e_clash_ang=-2.88, e_rec_ang=-2.15,
            h_lunge=58.0, e_lunge=-24.0, h_slide=-18.0, e_slide=46.0,
            h_coil_hip_y=-78.0, h_clash_hip_y=-70.0, h_lean_coil=-0.24, h_lean_clash=0.44,
            e_squash_coil=(0.82, 1.22), e_squash_clash=(1.28, 0.78),
            two_handed=True, crouch_dodge=False, heel_sparks=False, aerial=False,
        ),
        "rising_uppercut": dict(
            n_coil=4, n_snap=2, n_hit=2, n_rec=5,
            h_coil_ang=1.18, h_clash_ang=-0.62, h_rec_ang=-1.18,
            e_coil_ang=-2.15, e_clash_ang=2.68, e_rec_ang=-2.05,
            h_lunge=48.0, e_lunge=-20.0, h_slide=-14.0, e_slide=52.0,
            h_coil_hip_y=-58.0, h_clash_hip_y=-86.0, h_lean_coil=0.35, h_lean_clash=-0.16,
            e_squash_coil=(1.22, 0.80), e_squash_clash=(0.76, 1.34),
            two_handed=True, crouch_dodge=False, heel_sparks=False, aerial=False,
        ),
        "parry_slide": dict(
            # e^(iπ) coils in slingshot and brings a heavy staff chop; Astrolabe blocks & slides back!
            n_coil=5, n_snap=2, n_hit=2, n_rec=7,
            h_coil_ang=-1.42, h_clash_ang=-0.68, h_rec_ang=-0.88,
            e_coil_ang=-0.75, e_clash_ang=-3.05, e_rec_ang=-2.35,
            h_lunge=16.0, e_lunge=-62.0, h_slide=-78.0, e_slide=22.0,
            h_coil_hip_y=-80.0, h_clash_hip_y=-62.0, h_lean_coil=0.10, h_lean_clash=-0.28,
            e_squash_coil=(1.50, 0.68), e_squash_clash=(1.32, 0.78),
            two_handed=True, crouch_dodge=False, heel_sparks=True, aerial=False,
        ),
        "duck_spin_counter": dict(
            # Astrolabe ducks super low under e's high sweep, then explodes up with a spinning counter!
            n_coil=5, n_snap=2, n_hit=2, n_rec=6,
            h_coil_ang=-2.82, h_clash_ang=0.16, h_rec_ang=-0.95,
            e_coil_ang=-3.10, e_clash_ang=-2.55, e_rec_ang=-1.65,
            h_lunge=74.0, e_lunge=-12.0, h_slide=-10.0, e_slide=88.0,
            h_coil_hip_y=-46.0, h_clash_hip_y=-74.0, h_lean_coil=0.58, h_lean_clash=0.48,
            e_squash_coil=(1.34, 0.74), e_squash_clash=(0.74, 1.36),
            two_handed=True, crouch_dodge=True, heel_sparks=False, aerial=False,
        ),
        "rapid_thrust": dict(
            n_coil=3, n_snap=2, n_hit=2, n_rec=4,
            h_coil_ang=-0.45, h_clash_ang=0.02, h_rec_ang=-0.75,
            e_coil_ang=-1.35, e_clash_ang=-2.92, e_rec_ang=-2.10,
            h_lunge=64.0, e_lunge=-18.0, h_slide=-22.0, e_slide=36.0,
            h_coil_hip_y=-76.0, h_clash_hip_y=-68.0, h_lean_coil=-0.18, h_lean_clash=0.52,
            e_squash_coil=(0.86, 1.18), e_squash_clash=(1.26, 0.80),
            two_handed=False, crouch_dodge=False, heel_sparks=False, aerial=False,
        ),
        "aerial_clash": dict(
            n_coil=5, n_snap=2, n_hit=2, n_rec=6,
            h_coil_ang=-2.78, h_clash_ang=0.22, h_rec_ang=-0.95,
            e_coil_ang=-1.05, e_clash_ang=-2.65, e_rec_ang=-1.80,
            h_lunge=82.0, e_lunge=-36.0, h_slide=-24.0, e_slide=72.0,
            h_coil_hip_y=-54.0, h_clash_hip_y=-148.0, h_lean_coil=0.30, h_lean_clash=0.36,
            e_squash_coil=(0.78, 1.32), e_squash_clash=(1.36, 0.74),
            two_handed=True, crouch_dodge=False, heel_sparks=False, aerial=True,
        ),
    }[move_type]

    # Compute exact clash geometry so BOTH blades intersect dead-on at P_clash while bodies stay >= 260 px apart!
    mid_x = 0.5 * (hero_x0 + euler_x0) + (cfg["h_lunge"] + cfg["e_lunge"]) * 0.35
    h_ca = cfg["h_clash_ang"]
    e_ca = cfg["e_clash_ang"]
    p_clash = (mid_x, clash_y - (44.0 if cfg["aerial"] else 0.0))

    # Hero blade contacts P_clash at 70% of SWORD_LEN (~102 px from hilt)
    h_reach_blade = SWORD_LEN * 0.70
    h_hilt_clash = (p_clash[0] - math.cos(h_ca) * h_reach_blade, p_clash[1] - math.sin(h_ca) * h_reach_blade)
    hero_x_clash = h_hilt_clash[0] - 54.0

    # Euler blade contacts P_clash at 76% of EULER_BLADE_LEN (~90 px from hilt)
    e_reach_blade = EULER_BLADE_LEN * 0.76
    e_hilt_clash = (p_clash[0] - math.cos(e_ca) * e_reach_blade, p_clash[1] - math.sin(e_ca) * e_reach_blade)
    # Solve exact euler_x_clash by compensating Euler's grip offset (-40*sx + lean + whip)
    e_est_x = e_hilt_clash[0] + 54.0
    # Guarantee strict hip separation >= 265 px while keeping blade intersection exact!
    if e_est_x - hero_x_clash < 268.0:
        pad = 0.5 * (268.0 - (e_est_x - hero_x_clash))
        hero_x_clash -= pad
        e_est_x += pad
        # Re-anchor P_clash cleanly at the midpoint
        h_hilt_clash = (hero_x_clash + 54.0, h_hilt_clash[1])
        p_clash = (h_hilt_clash[0] + math.cos(h_ca) * h_reach_blade, h_hilt_clash[1] + math.sin(h_ca) * h_reach_blade)

    # Exact refinement of euler_x_clash using EulerActor.compute_blade_geometry so blade gap == 0.00 px!
    probe_e = EulerState(
        pos=(e_est_x, ground_y - (46.0 if cfg["aerial"] else 0.0)),
        facing=-1.0,
        squash_x=cfg["e_squash_clash"][0],
        squash_y=cfg["e_squash_clash"][1],
        lean_rad=-0.22,
        whip_bend=0.65,
        w_arm=1.0,
        w_leg=0.35 if cfg["aerial"] else 0.0,
        leg_lift=18.0 if cfg["aerial"] else 0.0,
        blade_active=1.0,
        blade_angle=e_ca,
    )
    e_h_probe, _ = euler_actor.compute_blade_geometry(probe_e)
    e_target_hilt_x = p_clash[0] - math.cos(e_ca) * e_reach_blade
    e_target_hilt_y = p_clash[1] - math.sin(e_ca) * e_reach_blade
    euler_x_clash = e_est_x + (e_target_hilt_x - e_h_probe[0])
    euler_y_clash = probe_e.pos[1] + (e_target_hilt_y - e_h_probe[1])
    if euler_y_clash > ground_y:
        # Keep Euler above floor; lift clash_y slightly if needed so blade still intersects dead-on!
        dy_fix = ground_y - euler_y_clash
        euler_y_clash = ground_y
        p_clash = (p_clash[0], p_clash[1] + dy_fix)
        h_hilt_clash = (h_hilt_clash[0], h_hilt_clash[1] + dy_fix)

    hero_x_coil = hero_x_clash - cfg["h_lunge"]
    euler_x_coil = euler_x_clash - cfg["e_lunge"]
    hero_x_end = hero_x_clash + cfg["h_slide"]
    euler_x_end = euler_x_clash + cfg["e_slide"]

    # Stance foot anchors (locked cleanly on ground during coil and impact!)
    h_foot_L_coil = (hero_x_coil - 34.0, ground_y)
    h_foot_R_coil = (hero_x_coil + 28.0, ground_y)
    h_foot_L_clash = (hero_x_clash - 52.0, ground_y - (42.0 if cfg["aerial"] else 0.0))
    h_foot_R_clash = (hero_x_clash + 46.0, ground_y - (26.0 if cfg["aerial"] else 0.0))

    n_coil, n_snap, n_hit, n_rec = cfg["n_coil"], cfg["n_snap"], cfg["n_hit"], cfg["n_rec"]
    total = n_coil + n_snap + n_hit + n_rec
    clash_local_idx = n_coil + n_snap - 1

    hero_frames: list[HeroPose] = []
    sword_frames: list[SwordState] = []
    euler_frames: list[EulerState] = []
    events: list[dict[str, Any]] = []

    prev_h_ang = cfg["h_coil_ang"]
    prev_e_ang = cfg["e_coil_ang"]

    for fi in range(total):
        is_hit = False
        smear_h = False
        smear_e = False

        if fi < n_coil:
            # Phase 1: Coil-back anticipation decelerating into a crisp visual HOLD!
            u = (fi + 1) / float(n_coil)
            u_hold = 1.0 - (1.0 - u) ** 2.8  # Fast coil -> slows to hold on last 2 frames!
            hx = lerp(hero_x0, hero_x_coil, u_hold)
            hy = ground_y + lerp(-82.0, cfg["h_coil_hip_y"], u_hold)
            h_ang = lerp(cfg["h_coil_ang"] * 0.72, cfg["h_coil_ang"], u_hold)
            h_lean = lerp(0.08, cfg["h_lean_coil"], u_hold)
            h_bow = lerp(0.0, -0.85 if not cfg["crouch_dodge"] else 0.95, u_hold)

            # Hilt positioned naturally behind shoulder / low coil
            hilt_x = hx + (-28.0 if h_ang < -1.8 else 24.0) * u_hold
            hilt_y = hy - (46.0 if h_ang < -1.8 else 14.0)
            fL = h_foot_L_coil
            fR = h_foot_R_coil
            cL, cR = True, True

            ex = lerp(euler_x0, euler_x_coil, u_hold)
            ey = ground_y
            e_ang = lerp(cfg["e_coil_ang"] * 0.85, cfg["e_coil_ang"], u_hold)
            e_sx = lerp(1.0, cfg["e_squash_coil"][0], u_hold)
            e_sy = lerp(1.0, cfg["e_squash_coil"][1], u_hold)
            e_lean = lerp(0.0, 0.34, u_hold)  # leans BACK right (coiling!)
            e_whip = lerp(0.0, -0.85, u_hold)
            e_leg = 0.25 * u_hold if cfg["aerial"] else 0.0
            e_lift = 0.0

        elif fi < n_coil + n_snap:
            # Phase 2: 2-Frame Explosive Snap! (frame 0 = mid-whip, frame 1 = EXACT IMPACT!)
            si = fi - n_coil
            p = 0.36 if (n_snap >= 2 and si == 0) else 1.0
            hx = lerp(hero_x_coil, hero_x_clash, p)
            hy = ground_y + lerp(cfg["h_coil_hip_y"], cfg["h_clash_hip_y"], p)
            if cfg["aerial"] and si == 0:
                hy -= 35.0
            h_ang = lerp(cfg["h_coil_ang"], h_ca, p)
            h_lean = lerp(cfg["h_lean_coil"], cfg["h_lean_clash"], p)
            h_bow = lerp(-0.85, 0.95, p)
            hilt_x = lerp(hero_x_coil - 18.0, h_hilt_clash[0], p)
            hilt_y = lerp(ground_y + cfg["h_coil_hip_y"] - 40.0, h_hilt_clash[1], p)

            if cfg["aerial"]:
                fL = lerp_v2(h_foot_L_coil, h_foot_L_clash, p)
                fR = lerp_v2(h_foot_R_coil, h_foot_R_clash, p)
                cL, cR = False, False
            else:
                # Stance rear foot pushes off, lead foot whips forward & slams at p==1.0!
                fL = h_foot_L_coil if si == 0 else h_foot_L_clash
                fR = (lerp(h_foot_R_coil[0], h_foot_R_clash[0], 0.55), ground_y - 26.0) if si == 0 else h_foot_R_clash
                cL = (si == 1)
                cR = (si == 1)

            ex = lerp(euler_x_coil, euler_x_clash, p)
            ey = lerp(ground_y, euler_y_clash, p)
            e_ang = lerp(cfg["e_coil_ang"], e_ca, p)
            e_sx = lerp(cfg["e_squash_coil"][0], cfg["e_squash_clash"][0], p)
            e_sy = lerp(cfg["e_squash_coil"][1], cfg["e_squash_clash"][1], p)
            e_lean = lerp(0.34, -0.22, p)
            e_whip = lerp(-0.85, 0.65, p)
            e_leg = 0.35 * p if cfg["aerial"] else 0.0
            e_lift = 18.0 * p if cfg["aerial"] else 0.0

            smear_h = abs(wrap_angle(h_ang - prev_h_ang)) > 0.20
            smear_e = abs(wrap_angle(e_ang - prev_e_ang)) > 0.20

            if si == n_snap - 1:
                events.append({
                    "frame_offset": fi,
                    "type": "clash",
                    "pos": p_clash,
                    "power": power,
                    "move": move_type,
                })
                events.append({"frame_offset": max(0, fi - 1), "type": "sfx", "sfx": "strike_2" if power < 0.92 else "strike_3", "gain": 0.86})
                events.append({"frame_offset": fi, "type": "sfx", "sfx": "parry" if move_type != "duck_spin_counter" else "impact_frame", "gain": 0.92})

        elif fi < n_coil + n_snap + n_hit:
            # Phase 3: 2-Frame Contact Hitstop with crisp ±1.5 px strain tremor (ZERO smear!)
            is_hit = True
            hi = fi - (n_coil + n_snap)
            trem = 1.6 if (hi % 2 == 0) else -1.6
            hx = hero_x_clash + trem * 0.5
            hy = ground_y + cfg["h_clash_hip_y"]
            h_ang = h_ca + trem * 0.008
            h_lean = cfg["h_lean_clash"]
            h_bow = 0.95
            hilt_x = h_hilt_clash[0] + trem * 0.6
            hilt_y = h_hilt_clash[1] - trem * 0.5
            fL, fR = h_foot_L_clash, h_foot_R_clash
            cL, cR = (not cfg["aerial"]), (not cfg["aerial"])

            ex = euler_x_clash - trem * 0.5
            ey = euler_y_clash
            e_ang = e_ca - trem * 0.008
            e_sx, e_sy = cfg["e_squash_clash"]
            e_lean = -0.22
            e_whip = 0.65
            e_leg = 0.35 if cfg["aerial"] else 0.0
            e_lift = 18.0 if cfg["aerial"] else 0.0

        else:
            # Phase 4: Momentum-Conserving Recoil / Quadratic Friction Parry-Slide & Elastic Settle!
            ri = fi - (n_coil + n_snap + n_hit)
            u = (ri + 1) / float(n_rec)
            # Quadratic friction slide: fast initial kick, decelerating to stop (1 - (1-u)^2)
            u_fric = 1.0 - (1.0 - u) ** 2
            # Underdamped overshoot bounce on weapon & torso
            overshoot = math.exp(-3.4 * u) * math.sin(u * math.pi * 1.45) * 0.22

            hx = lerp(hero_x_clash, hero_x_end, u_fric)
            if cfg["aerial"]:
                # Fast parabolic landing onto ground_y with crisp knee absorb on final 2 frames!
                u_land = min(1.0, u * 1.25)
                hy = ground_y + lerp(cfg["h_clash_hip_y"], -74.0, u_land * u_land)
            else:
                hy = ground_y + lerp(cfg["h_clash_hip_y"], -80.0, u_fric) + 8.0 * math.sin(u * math.pi)
            h_ang = lerp(h_ca, cfg["h_rec_ang"], u_fric) + overshoot * 0.55
            h_lean = lerp(cfg["h_lean_clash"], 0.14, u_fric) - overshoot * 0.35
            h_bow = lerp(0.95, 0.10, u_fric)
            hilt_x = hx + lerp(54.0, 32.0, u_fric)
            hilt_y = hy - lerp(28.0, 42.0, u_fric)

            if cfg["heel_sparks"]:
                # Parry slide: both feet stay braced wide and slide together with heel sparks!
                slide_dx = hx - hero_x_clash
                fL = (h_foot_L_clash[0] + slide_dx, ground_y)
                fR = (h_foot_R_clash[0] + slide_dx, ground_y)
                cL, cR = False, False  # sliding, not statically pinned
                if ri in (0, 2, 4):
                    events.append({"frame_offset": fi, "type": "heel_sparks", "pos": fR, "dir": 1.0})
            else:
                # Plant cleanly at the fixed end stance once grounded -> exact 0.00 px foot slip!
                planted = (u >= 0.80) if cfg["aerial"] else (u >= 0.55)
                if planted:
                    fL = (hero_x_end - 36.0, ground_y)
                    fR = (hero_x_end + 34.0, ground_y)
                    cL, cR = True, True
                else:
                    fL = lerp_v2(h_foot_L_clash, (hero_x_end - 36.0, ground_y), u)
                    fR = lerp_v2(h_foot_R_clash, (hero_x_end + 34.0, ground_y), u)
                    cL, cR = False, False

            ex = lerp(euler_x_clash, euler_x_end, u_fric)
            # Knockback hop arc on heavy counter!
            hop_arc = 4.0 * u * (1.0 - u) * (46.0 if cfg["e_slide"] > 60.0 else 0.0)
            ey = lerp(euler_y_clash, ground_y, min(1.0, u * 1.4)) - hop_arc
            e_ang = lerp(e_ca, cfg["e_rec_ang"], u_fric) - overshoot * 0.55
            e_sx = lerp(cfg["e_squash_clash"][0], 1.0, u_fric) + overshoot * 0.25
            e_sy = lerp(cfg["e_squash_clash"][1], 1.0, u_fric) - overshoot * 0.20
            e_lean = lerp(-0.22, 0.08, u_fric)
            e_whip = lerp(0.65, 0.0, u_fric)
            e_leg = max(0.0, 0.65 * math.sin(u * math.pi)) if cfg["e_slide"] > 60.0 else 0.0
            e_lift = 10.0 * e_leg

        hero_pose = solve_hero_from_weapon(
            hip=(hx, hy),
            foot_L=fL,
            foot_R=fR,
            hilt=(hilt_x, hilt_y),
            blade_angle=h_ang,
            spine_lean_rad=h_lean,
            spine_bow=h_bow,
            facing=1.0,
            two_handed=cfg["two_handed"],
            contact_L=cL,
            contact_R=cR,
            is_hitstop=is_hit,
        )
        sword_st = SwordState(
            active=True,
            hilt=(hilt_x, hilt_y),
            angle=h_ang,
            prev_angle=prev_h_ang,
            length=SWORD_LEN,
            smear_active=smear_h and not is_hit,
        )
        euler_st = EulerState(
            pos=(ex, ey),
            facing=-1.0,
            squash_x=e_sx,
            squash_y=e_sy,
            lean_rad=e_lean,
            whip_bend=e_whip,
            w_arm=1.0,
            w_leg=e_leg,
            leg_lift=e_lift,
            blade_active=1.0,
            blade_angle=e_ang,
            blade_len=EULER_BLADE_LEN,
            blade_prev_angle=prev_e_ang,
            blade_smear_active=smear_e and not is_hit,
        )

        hero_frames.append(hero_pose)
        sword_frames.append(sword_st)
        euler_frames.append(euler_st)
        prev_h_ang = h_ang
        prev_e_ang = e_ang

    return {
        "hero": hero_frames,
        "sword": sword_frames,
        "euler": euler_frames,
        "events": events,
        "clash_local_idx": clash_local_idx,
        "clash_pos": p_clash,
        "hero_x_end": hero_x_end,
        "euler_x_end": euler_x_end,
    }
