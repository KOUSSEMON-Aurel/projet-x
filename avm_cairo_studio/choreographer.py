"""choreographer.py — High-Level Continuous Single-Take Director DSL.

Compiles director-level physical & acting beats (walk, think, forge_sword, duel_exchange,
unit_circle_whip, knockdown_and_rise, deflect_sprint, aerial_finisher, truce) into a single
continuous 24 FPS timeline with:
  - 2nd-order spring camera tracking & impact trauma punch (ZERO hard jump cuts!)
  - Automatic VFX particle simulation (clash puffs, radial sparks, heel sparks, shock rings)
  - Automatic sample-accurate audio cue generation
  - Exact clash metadata for audit_fluidity.py
"""
from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Any

from .cairo_renderer import EquationVisual, FrameState, UnitCircleState
from .euler_actor import BezierEulerActor, EulerState, Spring2D
from .kinematics_physics import (
    EULER_BLADE_LEN,
    SWORD_LEN,
    SwordState,
    hermite_c1_stitch,
    lerp,
    lerp_v2,
    solve_coupled_duel_exchange,
    solve_hero_from_weapon,
    wrap_angle,
)
from .motion_db import (
    FARM,
    NECK_HEAD,
    SHIN,
    SPINE_HI,
    SPINE_LO,
    THIGH,
    UARM,
    HeroPose,
    plan_foot_locked_locomotion,
    play_root_motion_clip,
    solve_two_bone_soft,
)


class CameraSpring:
    """Smooth continuous single-take camera with 2nd-order tracking + impact trauma punch."""

    def __init__(self, x: float = 640.0, y: float = 415.0, zoom: float = 1.02) -> None:
        self.pos_spring = Spring2D(x=x, y=y, omega=7.5, zeta=0.88)
        self.zoom = zoom
        self.zvel = 0.0
        self.punch_x = 0.0
        self.punch_y = 0.0
        self.trauma = 0.0

    def trigger_punch(self, ix: float, iy: float, trauma: float = 0.45) -> None:
        self.punch_x += ix
        self.punch_y += iy
        self.trauma = min(1.0, self.trauma + trauma)

    def step(self, tx: float, ty: float, tzoom: float, dt: float, frame_i: int) -> tuple[tuple[float, float], float]:
        cx, cy = self.pos_spring.step(tx, ty, dt)
        # Zoom spring
        za = 42.0 * (tzoom - self.zoom) - 11.5 * self.zvel
        self.zvel += za * dt
        self.zoom = max(0.70, min(1.45, self.zoom + self.zvel * dt))

        # Decay punch & trauma
        decay = math.exp(-14.0 * dt)
        self.punch_x *= decay
        self.punch_y *= decay
        self.trauma = max(0.0, self.trauma - 2.6 * dt)
        sh = self.trauma * self.trauma * 11.0
        jx = math.sin(frame_i * 19.3) * sh
        jy = math.cos(frame_i * 23.7) * sh
        return (cx + self.punch_x * 0.045 + jx, cy + self.punch_y * 0.045 + jy), self.zoom


class SceneChoreographer:
    """Single-take continuous timeline builder outputting FrameStates + AudioCues + ClashLog."""

    def __init__(self, ground_y: float = 565.0, fps: int = 24, hero_style: str = "astrolabe") -> None:
        self.ground_y = ground_y
        self.fps = fps
        self.dt = 1.0 / float(fps)
        self.hero_style = hero_style
        self.euler_actor = BezierEulerActor()

        self.hero_track: list[HeroPose] = []
        self.sword_track: list[SwordState] = []
        self.euler_track: list[EulerState] = []
        self.cam_targets: list[tuple[float, float, float]] = []  # (tx, ty, tzoom)
        self.unit_circle_track: list[UnitCircleState | None] = []
        self.equations_track: list[list[EquationVisual]] = []

        self.raw_events: list[dict[str, Any]] = []
        self.audio_cues: list[dict[str, Any]] = []
        self.music_segments: list[tuple[float, float, str, float]] = []
        self.clash_log: list[dict[str, Any]] = []
        self._ring_phase: float = 0.0

    @property
    def n_frames(self) -> int:
        return len(self.hero_track)

    def add_music(self, t0: float, t1: float, filename: str, gain: float = 0.28) -> None:
        self.music_segments.append((t0, t1, filename, gain))

    def add_sfx(self, frame_idx: int, sfx: str, gain: float = 0.72) -> None:
        self.audio_cues.append({"frame": max(0, int(frame_idx)), "sfx": sfx, "gain": gain})

    def _append_chunk(
        self,
        heroes: list[HeroPose],
        swords: list[SwordState],
        eulers: list[EulerState],
        cam_tgts: list[tuple[float, float, float]],
        ucs: list[UnitCircleState | None] | None = None,
        eqs: list[list[EquationVisual]] | None = None,
        stitch_frames: int = 3,
    ) -> int:
        """Append a continuous chunk, stitching Hero poses with C1 Hermite continuity."""
        base_f = self.n_frames
        if stitch_frames > 0 and self.hero_track:
            heroes = hermite_c1_stitch(self.hero_track, heroes, n_blend=stitch_frames)
            # Keep sword hilt welded to hand_R during stitched frames if sword is active!
            for bi in range(min(stitch_frames, len(heroes))):
                if swords[bi].active:
                    swords[bi].hilt = heroes[bi].joints["hand_R"]

        n = len(heroes)
        for i in range(n):
            self._ring_phase += self.dt * (1.25 if not heroes[i].is_hitstop else 0.0)
            heroes[i].ring_phase = self._ring_phase
            self.hero_track.append(heroes[i])
            self.sword_track.append(swords[i])
            self.euler_track.append(eulers[i])
            self.cam_targets.append(cam_tgts[i])
            self.unit_circle_track.append(ucs[i] if ucs is not None else None)
            self.equations_track.append(eqs[i] if eqs is not None else [])
        return base_f

    def add_duel_exchange(
        self,
        move_type: str,
        clash_y: float = 436.0,
        power: float = 0.90,
        zoom: float = 1.14,
        stitch_frames: int = 2,
    ) -> tuple[float, float]:
        """Append a physically coupled sword-vs-staff duel exchange."""
        hx0 = self.hero_track[-1].joints["hip"][0] if self.hero_track else 455.0
        ex0 = self.euler_track[-1].pos[0] if self.euler_track else 795.0
        res = solve_coupled_duel_exchange(
            hero_x0=hx0, euler_x0=ex0, ground_y=self.ground_y,
            move_type=move_type, clash_y=clash_y, power=power,
            euler_actor=self.euler_actor,
        )
        n = len(res["hero"])
        cam_tgts: list[tuple[float, float, float]] = []
        for i in range(n):
            mx = 0.5 * (res["hero"][i].joints["hip"][0] + res["euler"][i].pos[0])
            # Dynamic zoom punch right on impact!
            z_cur = zoom + (0.08 if i >= res["clash_local_idx"] and i <= res["clash_local_idx"] + 2 else 0.0)
            cam_tgts.append((mx, 428.0, z_cur))

        base_f = self._append_chunk(
            res["hero"], res["sword"], res["euler"], cam_tgts,
            stitch_frames=stitch_frames if self.n_frames > 0 else 0,
        )
        clash_abs = base_f + res["clash_local_idx"]
        self.clash_log.append({
            "frame": clash_abs,
            "move": move_type,
            "pos": res["clash_pos"],
        })
        for ev in res["events"]:
            ev_abs = dict(ev)
            ev_abs["frame"] = base_f + int(ev["frame_offset"])
            if ev["type"] == "sfx":
                self.add_sfx(ev_abs["frame"], ev["sfx"], ev.get("gain", 0.85))
            else:
                self.raw_events.append(ev_abs)
        return res["hero_x_end"], res["euler_x_end"]

    def add_guard_beat(
        self,
        n_frames: int,
        hero_x: float,
        euler_x: float,
        hero_sword_ang: float = -1.12,
        euler_blade_ang: float = -1.96,
        zoom: float = 1.06,
        euler_hop: bool = True,
    ) -> None:
        """Crisp martial readiness beat with athletic combat stance (sword clear of head!)."""
        heroes: list[HeroPose] = []
        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []

        fL = (hero_x - 40.0, self.ground_y)
        fR = (hero_x + 38.0, self.ground_y)
        prev_ha = hero_sword_ang
        prev_ea = euler_blade_ang

        for i in range(n_frames):
            ph = i / float(max(1, n_frames))
            br = math.sin(ph * math.tau)
            hip = (hero_x + br * 3.5, self.ground_y - 74.0 - br * 4.5)
            hilt = (hip[0] + 46.0, hip[1] - 26.0 + br * 3.0)
            ha = hero_sword_ang + br * 0.07
            hp = solve_hero_from_weapon(
                hip=hip, foot_L=fL, foot_R=fR, hilt=hilt, blade_angle=ha,
                spine_lean_rad=0.22, spine_bow=0.25, facing=1.0,
                two_handed=True, contact_L=True, contact_R=True,
            )
            sw = SwordState(active=True, hilt=hilt, angle=ha, prev_angle=prev_ha, length=SWORD_LEN)

            hop = abs(math.sin(ph * math.pi * 2.0)) if euler_hop else 0.0
            ey = self.ground_y - hop * 18.0
            esx = 1.0 - hop * 0.12
            esy = 1.0 + hop * 0.14
            ea = euler_blade_ang - br * 0.07
            eu = EulerState(
                pos=(euler_x, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.08, w_arm=1.0, w_leg=hop * 0.55, leg_lift=hop * 8.0,
                blade_active=1.0, blade_angle=ea, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
            )
            heroes.append(hp); swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (hero_x + euler_x), 426.0, zoom))
            prev_ha, prev_ea = ha, ea

        self._append_chunk(heroes, swords, eulers, cams, stitch_frames=2 if self.n_frames > 0 else 0)

    def add_euler_tail_hop_retreat(
        self,
        n_frames: int,
        euler_to_x: float,
        hero_advance_to_x: float,
        zoom: float = 1.04,
    ) -> None:
        """e^(iπ) hops back on its uncurled spring-tail while Astrolabe advances in combat stance!"""
        hx0 = self.hero_track[-1].joints["hip"][0]
        ex0 = self.euler_track[-1].pos[0]

        walk_poses, step_fs = plan_foot_locked_locomotion(hx0, hero_advance_to_x, self.ground_y, mode="sprint", armed_angle=-2.28)
        if not walk_poses:
            self.add_guard_beat(n_frames, hx0, euler_to_x, zoom=zoom)
            return
        n = len(walk_poses)
        base_f = self.n_frames
        for sf in step_fs:
            self.add_sfx(base_f + sf, "foot", 0.45)

        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []
        prev_ea = -2.02
        for i in range(n):
            u = (i + 1) / float(n)
            hilt = walk_poses[i].joints["hand_R"]
            # Sleek diagonal combat carry angled clear behind shoulder (-2.28 -> -1.25 ready!)
            sw_ang = lerp(-2.22, -1.18, u)
            sw = SwordState(active=True, hilt=hilt, angle=sw_ang, prev_angle=sw_ang, length=SWORD_LEN)
            hop_ph = (u * 2.0) % 1.0
            arc = 4.0 * hop_ph * (1.0 - hop_ph)
            ex = lerp(ex0, euler_to_x, u)
            ey = self.ground_y - arc * 52.0
            esx = 1.18 - arc * 0.36
            esy = 0.84 + arc * 0.40
            eu = EulerState(
                pos=(ex, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.12 + 0.24 * (1.0 - arc), whip_bend=-0.35 + 0.65 * arc,
                w_arm=0.85, w_leg=0.85 * arc + 0.15, leg_lift=14.0 * arc,
                blade_active=1.0, blade_angle=-2.02 - 0.18 * arc, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
            )
            prev_ea = eu.blade_angle
            swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (walk_poses[i].joints["hip"][0] + ex), 424.0, zoom))

        self._append_chunk(walk_poses, swords, eulers, cams, stitch_frames=2)

    def finalize_frames(self) -> list[FrameState]:
        """Run spring camera, Euler iπ crown spring, and VFX particle lifetimes across the continuous timeline."""
        n = self.n_frames
        if n == 0:
            return []

        init_cam = self.cam_targets[0]
        cam = CameraSpring(init_cam[0], init_cam[1], init_cam[2])
        self.euler_actor.reset(self.euler_track[0].pos)

        events_by_frame: dict[int, list[dict[str, Any]]] = {}
        for ev in self.raw_events:
            fi = int(ev["frame"])
            events_by_frame.setdefault(fi, []).append(ev)

        active_puffs: list[dict[str, Any]] = []
        active_sparks: list[dict[str, Any]] = []
        active_rings: list[dict[str, Any]] = []
        active_forge: dict[str, Any] | None = None

        out: list[FrameState] = []
        for fi in range(n):
            is_hs = self.hero_track[fi].is_hitstop
            sim_dt = 0.0 if is_hs else self.dt

            # Fire physical VFX events on this frame
            for ev in events_by_frame.get(fi, []):
                et = ev["type"]
                if et == "clash":
                    pos = ev["pos"]
                    pw = float(ev.get("power", 0.90))
                    cam.trigger_punch(320.0 * pw, -65.0 * pw, trauma=0.48 * pw)
                    active_puffs.append({"pos": pos, "age": 0.0, "dur": 0.14, "glow_r": 158.0 * (0.85 + 0.25 * pw)})
                    cnt = int(14 + 4 * pw)
                    for si in range(cnt):
                        s1 = math.sin((si * 29 + fi * 13) * 12.9898) * 43758.5453
                        r1 = s1 - math.floor(s1)
                        s2 = math.sin((si * 47 + fi * 7) * 78.233) * 43758.5453
                        r2 = s2 - math.floor(s2)
                        ang = math.tau * (si + r1 * 0.62) / float(cnt)
                        active_sparks.append({
                            "origin": pos,
                            "dir": (math.cos(ang), math.sin(ang)),
                            "r0": 14.0 + r1 * 18.0,
                            "len": 24.0 + r2 * 44.0,
                            "travel": (70.0 + r1 * 75.0) * pw,
                            "age": 0.0,
                            "dur": 0.16 + r2 * 0.10,
                            "color": (1.0, 1.0, 1.0),
                        })
                elif et == "heel_sparks":
                    pos = ev["pos"]
                    d_x = float(ev.get("dir", 1.0))
                    for si in range(5):
                        ang = (-0.25 - si * 0.18) if d_x > 0 else (math.pi + 0.25 + si * 0.18)
                        active_sparks.append({
                            "origin": pos,
                            "dir": (math.cos(ang), math.sin(ang)),
                            "r0": 4.0 + si * 3.0,
                            "len": 14.0 + si * 4.0,
                            "travel": 36.0 + si * 9.0,
                            "age": 0.0,
                            "dur": 0.14,
                            "color": (1.0, 0.96, 0.86),
                        })
                elif et == "shock_ring":
                    active_rings.append({
                        "pos": ev["pos"], "age": 0.0, "dur": float(ev.get("dur", 0.55)),
                        "max_r": float(ev.get("max_r", 260.0)), "color": ev.get("color", (1.0, 1.0, 1.0)),
                    })
                    if ev.get("camera_punch"):
                        ix, iy, tr = ev["camera_punch"]
                        cam.trigger_punch(ix, iy, tr)
                elif et == "forge_flash":
                    active_forge = {"pos": ev["pos"], "age": 0.0, "dur": 0.18}
                    cam.trigger_punch(180.0, -40.0, trauma=0.28)
                elif et == "camera_punch":
                    cam.trigger_punch(float(ev.get("ix", 0.0)), float(ev.get("iy", 0.0)), float(ev.get("trauma", 0.35)))

            # Update Euler iπ crown 2nd-order spring
            eu = self.euler_track[fi]
            self.euler_actor.step_crown(eu, sim_dt if sim_dt > 0 else self.dt * 0.2)

            # Update continuous spring camera
            tx, ty, tz = self.cam_targets[fi]
            cpos, czoom = cam.step(tx, ty, tz, self.dt, fi)

            # Snapshot active VFX normalized u
            puffs_snap = [{"pos": p["pos"], "u": min(1.0, p["age"] / p["dur"]), "glow_r": p["glow_r"]} for p in active_puffs]
            sparks_snap = [
                {"origin": s["origin"], "dir": s["dir"], "r0": s["r0"], "len": s["len"],
                 "travel": s["travel"], "u": min(1.0, s["age"] / s["dur"]), "color": s["color"]}
                for s in active_sparks
            ]
            rings_snap = [{"pos": r["pos"], "u": min(1.0, r["age"] / r["dur"]), "max_r": r["max_r"], "color": r["color"]} for r in active_rings]
            forge_snap = ({"pos": active_forge["pos"], "u": min(1.0, active_forge["age"] / active_forge["dur"])} if active_forge else None)

            out.append(FrameState(
                frame_idx=fi,
                ground_y=self.ground_y,
                cam_pos=cpos,
                cam_zoom=czoom,
                hero=self.hero_track[fi],
                hero_style=self.hero_style,
                sword=self.sword_track[fi],
                euler=eu,
                unit_circle=self.unit_circle_track[fi],
                equations=self.equations_track[fi],
                clash_puffs=puffs_snap,
                sparks=sparks_snap,
                rings=rings_snap,
                forge_flash=forge_snap,
            ))

            # Advance particle ages using wall dt (particles fade crisp even across 2f hitstop!)
            step_vfx_dt = self.dt * (0.45 if is_hs else 1.0)
            active_puffs = [p for p in active_puffs if (p.__setitem__("age", p["age"] + step_vfx_dt) or True) and p["age"] < p["dur"]]
            active_sparks = [s for s in active_sparks if (s.__setitem__("age", s["age"] + step_vfx_dt) or True) and s["age"] < s["dur"]]
            active_rings = [r for r in active_rings if (r.__setitem__("age", r["age"] + self.dt) or True) and r["age"] < r["dur"]]
            if active_forge is not None:
                active_forge["age"] += self.dt
                if active_forge["age"] >= active_forge["dur"]:
                    active_forge = None

        return out
