"""choreographer.py — High-Level Continuous Single-Take Director DSL (v2 Algebraic Combat).

Compiles director-level physical, acting & algebraic beats into a single continuous 24 FPS
timeline with:
  - 2nd-order spring camera tracking & impact trauma punch (ZERO hard jump cuts!)
  - Automatic giant translucent clash cancellation glyphs ('0' on +1 vs e^(iπ), '1' on +2 vs e^(iπ))
  - e^(iπ) numeric tail-morph hops ('3' -> detaches '1' -> '2')
  - Hero dual-wield catch (+1 & +1) -> algebraic fusion (+1 + +1 = +2) -> heavy +2 cleave
  - Clean inter-chunk weapon angle continuity & sample-accurate audio cue generation
"""
from __future__ import annotations

import math
from typing import Any

from .cairo_renderer import EquationVisual, FrameState, UnitCircleState
from .euler_actor import BezierEulerActor, EulerState, Spring2D
from .kinematics_physics import (
    EULER_BLADE_LEN,
    PLUS2_SWORD_LEN,
    SWORD_LEN,
    SwordState,
    hermite_c1_stitch,
    lerp,
    lerp_angle,
    lerp_v2,
    solve_coupled_duel_exchange,
    solve_hero_from_weapon,
)
from .motion_db import (
    CROUCH_HIP_H,
    GUARD_HIP_H,
    HeroPose,
    plan_foot_locked_locomotion,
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
        za = 42.0 * (tzoom - self.zoom) - 11.5 * self.zvel
        self.zvel += za * dt
        self.zoom = max(0.70, min(1.45, self.zoom + self.zvel * dt))

        decay = math.exp(-14.0 * dt)
        self.punch_x *= decay
        self.punch_y *= decay
        self.trauma = max(0.0, self.trauma - 2.6 * dt)
        sh = self.trauma * self.trauma * 10.5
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
        self.offhand_sword_track: list[SwordState | None] = []
        self.euler_track: list[EulerState] = []
        self.cam_targets: list[tuple[float, float, float]] = []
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
        offhand_swords: list[SwordState | None] | None = None,
        stitch_frames: int = 3,
    ) -> int:
        """Append a continuous chunk, stitching Hero poses with C1 Hermite & clean weapon continuity."""
        base_f = self.n_frames
        if self.sword_track and swords and self.sword_track[-1].active and swords[0].active:
            # Ensure chunk boundary never inherits an unrelated default prev_angle (zero fake smear!)
            swords[0].prev_angle = self.sword_track[-1].angle
            swords[0].smear_active = False

        if stitch_frames > 0 and self.hero_track:
            heroes = hermite_c1_stitch(self.hero_track, heroes, n_blend=stitch_frames)
            for bi in range(min(stitch_frames, len(heroes))):
                if swords[bi].active:
                    ax, ay = math.cos(swords[bi].angle), math.sin(swords[bi].angle)
                    hr = heroes[bi].joints["hand_R"]
                    swords[bi].hilt = (hr[0] - ax * 4.5, hr[1] - ay * 4.5)
                    swords[bi].smear_active = False

        n = len(heroes)
        for i in range(n):
            self._ring_phase += self.dt * (1.25 if not heroes[i].is_hitstop else 0.0)
            heroes[i].ring_phase = self._ring_phase
            self.hero_track.append(heroes[i])
            self.sword_track.append(swords[i])
            self.offhand_sword_track.append(offhand_swords[i] if offhand_swords is not None else None)
            self.euler_track.append(eulers[i])
            self.cam_targets.append(cam_tgts[i])
            self.unit_circle_track.append(ucs[i] if ucs is not None else None)
            self.equations_track.append(eqs[i] if eqs is not None else [])
        return base_f

    def add_duel_exchange(
        self,
        move_type: str,
        clash_y: float = 456.0,
        power: float = 0.90,
        zoom: float = 1.12,
        stitch_frames: int = 2,
        sword_kind: str = "+1",
        euler_tail_glyph: str | None = None,
        n_coil_override: int | None = None,
        n_rec_override: int | None = None,
    ) -> tuple[float, float]:
        """Append a physically coupled sword-vs-blade duel exchange with shared-anchor continuity."""
        start_pose = self.hero_track[-1] if self.hero_track else None
        start_sword = self.sword_track[-1] if self.sword_track else None
        start_euler = self.euler_track[-1] if self.euler_track else None
        hx0 = start_pose.joints["hip"][0] if start_pose else 470.0
        ex0 = start_euler.pos[0] if start_euler else 765.0

        res = solve_coupled_duel_exchange(
            hero_x0=hx0,
            euler_x0=ex0,
            ground_y=self.ground_y,
            move_type=move_type,
            clash_y=clash_y,
            power=power,
            euler_actor=self.euler_actor,
            start_pose=start_pose,
            start_sword=start_sword,
            start_euler=start_euler,
            sword_kind=sword_kind,
            euler_tail_glyph=euler_tail_glyph,
            n_coil_override=n_coil_override,
            n_rec_override=n_rec_override,
        )
        n = len(res["hero"])
        cam_tgts: list[tuple[float, float, float]] = []
        for i in range(n):
            mx = 0.5 * (res["hero"][i].joints["hip"][0] + res["euler"][i].pos[0])
            z_cur = zoom + (0.07 if res["clash_local_idx"] <= i <= res["clash_local_idx"] + 2 else 0.0)
            cam_tgts.append((mx, 434.0, z_cur))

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
        hero_sword_ang: float = -1.08,
        euler_blade_ang: float = -2.02,
        zoom: float = 1.04,
        euler_hop: bool = True,
        sword_kind: str = "+1",
        euler_tail_glyph: str | None = None,
    ) -> None:
        """Wide martial A-stance readiness beat (rear leg taut, front knee bent, weapon clear!)."""
        heroes: list[HeroPose] = []
        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []

        sw_len = PLUS2_SWORD_LEN if sword_kind == "+2" else SWORD_LEN
        fL = (hero_x - 42.0, self.ground_y)
        fR = (hero_x + 36.0, self.ground_y)
        prev_ha = self.sword_track[-1].angle if (self.sword_track and self.sword_track[-1].active) else hero_sword_ang
        prev_ea = self.euler_track[-1].blade_angle if self.euler_track else euler_blade_ang
        prev_pose = self.hero_track[-1] if self.hero_track else None

        for i in range(n_frames):
            ph = i / float(max(1, n_frames))
            br = math.sin(ph * math.tau)
            hip = (hero_x + br * 2.5, self.ground_y - GUARD_HIP_H - br * 3.0)
            hilt = (hip[0] + 36.0, hip[1] - 22.0 + br * 2.4)
            ha = hero_sword_ang + br * 0.06
            hp = solve_hero_from_weapon(
                hip=hip, foot_L=fL, foot_R=fR, hilt=hilt, blade_angle=ha,
                spine_lean_rad=0.20, spine_bow=0.22, facing=1.0,
                two_handed=True, contact_L=True, contact_R=True,
                prev_pose=prev_pose,
            )
            sw = SwordState(active=True, hilt=hilt, angle=ha, prev_angle=prev_ha, length=sw_len, kind=sword_kind)

            hop = abs(math.sin(ph * math.pi * 2.0)) if euler_hop else 0.0
            ey = self.ground_y - hop * 14.0
            esx = 1.0 - hop * 0.10
            esy = 1.0 + hop * 0.12
            ea = euler_blade_ang - br * 0.06
            t_lift = 60.0 if euler_tail_glyph in ("2", "3") else (hop * 7.0)
            eu = EulerState(
                pos=(euler_x, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.06, w_arm=1.0, w_leg=0.0 if euler_tail_glyph else (hop * 0.50),
                leg_lift=t_lift, blade_active=1.0, blade_angle=ea, blade_len=EULER_BLADE_LEN,
                blade_prev_angle=prev_ea, tail_glyph=euler_tail_glyph,
                tail_squash=(0.86 + 0.16 * hop) if euler_tail_glyph else 1.0,
            )
            heroes.append(hp); swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (hero_x + euler_x), 432.0, zoom))
            prev_pose, prev_ha, prev_ea = hp, ha, ea

        self._append_chunk(heroes, swords, eulers, cams, stitch_frames=2 if self.n_frames > 0 else 0)

    def add_euler_tail_hop_retreat(
        self,
        n_frames: int,
        euler_to_x: float,
        hero_advance_to_x: float,
        zoom: float = 1.04,
        sword_kind: str = "+1",
    ) -> None:
        """e^(iπ) hops back on its spring-tail while Astrolabe advances foot-locked!"""
        hx0 = self.hero_track[-1].joints["hip"][0]
        ex0 = self.euler_track[-1].pos[0]
        sw_len = PLUS2_SWORD_LEN if sword_kind == "+2" else SWORD_LEN

        walk_poses, step_fs = plan_foot_locked_locomotion(hx0, hero_advance_to_x, self.ground_y, mode="sprint", armed_angle=-2.18)
        if not walk_poses:
            self.add_guard_beat(n_frames, hx0, euler_to_x, zoom=zoom, sword_kind=sword_kind)
            return
        n = len(walk_poses)
        base_f = self.n_frames
        for sf in step_fs:
            self.add_sfx(base_f + sf, "foot", 0.45)

        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []
        prev_ea = self.euler_track[-1].blade_angle
        prev_ha = self.sword_track[-1].angle if self.sword_track[-1].active else -2.18
        for i in range(n):
            u = (i + 1) / float(n)
            sw_ang = lerp_angle(-2.12, -1.16, u)
            ax, ay = math.cos(sw_ang), math.sin(sw_ang)
            hr = walk_poses[i].joints["hand_R"]
            hilt = (hr[0] - ax * 4.5, hr[1] - ay * 4.5)
            sw = SwordState(active=True, hilt=hilt, angle=sw_ang, prev_angle=prev_ha, length=sw_len, kind=sword_kind)
            prev_ha = sw_ang

            hop_ph = (u * 2.0) % 1.0
            arc = 4.0 * hop_ph * (1.0 - hop_ph)
            ex = lerp(ex0, euler_to_x, u)
            ey = self.ground_y - arc * 46.0
            esx = 1.14 - arc * 0.28
            esy = 0.88 + arc * 0.30
            eu = EulerState(
                pos=(ex, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.10 + 0.20 * (1.0 - arc), whip_bend=-0.30 + 0.55 * arc,
                w_arm=0.90, w_leg=0.80 * arc + 0.15, leg_lift=12.0 * arc,
                blade_active=1.0, blade_angle=-2.04 - 0.16 * arc, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
            )
            prev_ea = eu.blade_angle
            swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (walk_poses[i].joints["hip"][0] + ex), 430.0, zoom))

        self._append_chunk(walk_poses, swords, eulers, cams, stitch_frames=2)

    def add_euler_number_morph_hop(
        self,
        euler_to_x: float,
        hero_advance_to_x: float,
        from_digit: str = "3",
        to_digit: str = "2",
        spawn_flying_one: bool = True,
        zoom: float = 1.05,
    ) -> tuple[float, float]:
        """Live algebraic gag: e^(iπ) coils onto a '3' spring-leg, pops out a spinning '1' (3-1=2!),
        and rebounds onto a '2' spring-leg while Astrolabe advances foot-locked!
        """
        hx0 = self.hero_track[-1].joints["hip"][0]
        ex0 = self.euler_track[-1].pos[0]

        walk_poses, step_fs = plan_foot_locked_locomotion(
            hx0, hero_advance_to_x, self.ground_y, mode="sprint", armed_angle=-2.10
        )
        if len(walk_poses) < 16:
            # Ensure enough frames (>=16f = 0.67s) so both '3' and '2' spring digits read crisply!
            pad_n = 18 - len(walk_poses)
            extra = []
            hx_last = walk_poses[-1].joints["hip"][0] if walk_poses else hx0
            prev_p = walk_poses[-1] if walk_poses else self.hero_track[-1]
            for pi in range(pad_n):
                u = (pi + 1) / float(pad_n)
                hip = (hx_last, self.ground_y - GUARD_HIP_H - 2.0 * math.sin(u * math.pi))
                hilt = (hip[0] + 34.0, hip[1] - 24.0)
                hp = solve_hero_from_weapon(
                    hip=hip, foot_L=(hx_last - 40.0, self.ground_y), foot_R=(hx_last + 36.0, self.ground_y),
                    hilt=hilt, blade_angle=-1.18, spine_lean_rad=0.22, spine_bow=0.25,
                    two_handed=True, contact_L=(pi >= 1), contact_R=(pi >= 1), prev_pose=prev_p,
                )
                extra.append(hp)
                prev_p = hp
            walk_poses = walk_poses + extra

        n = len(walk_poses)
        split_i = n // 2
        base_f = self.n_frames
        for sf in step_fs:
            self.add_sfx(base_f + sf, "foot", 0.44)
        self.add_sfx(base_f + 1, "chirp", 0.56)
        self.add_sfx(base_f + split_i, "formula_snap", 0.72)

        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []
        eqs: list[list[EquationVisual]] = []

        prev_ha = self.sword_track[-1].angle if self.sword_track[-1].active else -1.15
        prev_ea = self.euler_track[-1].blade_angle
        split_pos = (lerp(ex0, euler_to_x, 0.52), self.ground_y - 68.0)

        for i in range(n):
            u = (i + 1) / float(n)
            sw_ang = lerp_angle(-1.95, -1.08, u)
            ax, ay = math.cos(sw_ang), math.sin(sw_ang)
            hr = walk_poses[i].joints["hand_R"]
            hilt = (hr[0] - ax * 4.5, hr[1] - ay * 4.5)
            swords.append(SwordState(active=True, hilt=hilt, angle=sw_ang, prev_angle=prev_ha, length=SWORD_LEN))
            prev_ha = sw_ang

            # 2 crisp spring bounces: 1st half on '3', apex splits '1', 2nd half rebounds on '2'!
            if i < split_i:
                u1 = i / float(max(1, split_i - 1))
                digit = from_digit
                # Compress on f=0..2, spring high on f=3..split_i-1
                arc = 4.0 * max(0.0, u1 - 0.15) / 0.85 * (1.0 - max(0.0, u1 - 0.15) / 0.85) * 64.0 if u1 > 0.15 else 0.0
                t_sq = lerp(0.64, 1.24, min(1.0, u1 * 1.4)) if u1 < 0.7 else 1.15
            else:
                u2 = (i - split_i) / float(max(1, n - split_i - 1))
                digit = to_digit
                # Land & compress '2' like a spring, then rebound cleanly ready for battle!
                arc = 4.0 * u2 * (1.0 - u2) * 44.0
                t_sq = 0.68 + 0.42 * math.sin(u2 * math.pi)

            ex = lerp(ex0, euler_to_x, u)
            ey = self.ground_y - arc
            esx = 1.0 + (1.0 - t_sq) * 0.22
            esy = 1.0 - (1.0 - t_sq) * 0.20
            ea = -2.06 - 0.18 * (arc / 64.0)
            eu = EulerState(
                pos=(ex, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.12 + 0.18 * (1.0 - arc / 64.0), whip_bend=0.35 * (arc / 64.0),
                w_arm=0.0, w_leg=0.0, leg_lift=60.0 * max(0.75, min(1.15, t_sq)),
                blade_active=0.0, blade_angle=ea, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
                tail_glyph=digit, tail_squash=t_sq,
                chirp_u=(i - 1) / 9.0 if 1 <= i <= 10 else -1.0,
            )
            prev_ea = ea
            eulers.append(eu)

            eq_l: list[EquationVisual] = []
            if spawn_flying_one and i >= split_i:
                uf = (i - split_i) / float(max(1, n - split_i - 1))
                # Spinning detached '1' arcs down-left out of the '3' -> '2' split!
                px = lerp(split_pos[0], split_pos[0] - 110.0, uf)
                py = lerp(split_pos[1], self.ground_y - 36.0, uf) - 4.0 * uf * (1.0 - uf) * 52.0
                eq_l.append(EquationVisual("1", (px, py), 66.0, rot_rad=-uf * 3.8, alpha=max(0.0, 1.0 - uf * 0.55)))
            eqs.append(eq_l)
            cams.append((0.5 * (walk_poses[i].joints["hip"][0] + ex), 426.0, zoom))

        self._append_chunk(walk_poses, swords, eulers, cams, eqs=eqs, stitch_frames=2)
        return walk_poses[-1].joints["hip"][0], euler_to_x

    def add_dual_catch_and_plus2_cleave(
        self,
        clash_y: float = 446.0,
        zoom: float = 1.12,
        keep_plus2: bool = False,
    ) -> tuple[float, float]:
        """Signature AvM algebraic climax (32f continuous):
          1. f=0..4  : e^(iπ) flings a spinning `+1` token; Astrolabe reaches out with left hand.
          2. f=5..11 : Astrolabe catches it -> DUAL-WIELDS two `+1` blades (`offhand_sword` + `sword`)!
          3. f=12..17: Claps hands together -> forge flash (`+1 + +1 = +2`!) -> monumental `+2` Greatsword!
          4. f=18..31: Explosive `+2` heavy cleave against e^(iπ) -> giant translucent `'1'` (2 + e^(iπ) = 1)!
        """
        start_pose = self.hero_track[-1]
        start_sword = self.sword_track[-1]
        start_euler = self.euler_track[-1]

        hx0 = start_pose.joints["hip"][0]
        ex0 = start_euler.pos[0]
        gy = self.ground_y

        n_setup = 18  # f=0..4 fly-in, f=5..11 dual-wield (+1 & +1), f=12..17 fuse into +2!
        base_f = self.n_frames
        self.add_sfx(base_f + 5, "parry", 0.64)
        self.add_sfx(base_f + 13, "formula_snap", 0.90)
        self.add_sfx(base_f + 14, "parry", 0.78)

        heroes: list[HeroPose] = []
        swords: list[SwordState] = []
        offhands: list[SwordState | None] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []
        eqs: list[list[EquationVisual]] = []

        prev_pose = start_pose
        prev_ha = start_sword.angle if start_sword.active else -1.05
        prev_ea = start_euler.blade_angle

        fL_st = (hx0 - 42.0, gy)
        fR_st = (hx0 + 36.0, gy)
        tok_start = (ex0 - 45.0, gy - 78.0)

        for i in range(n_setup):
            if i < 5:
                # Sub-beat 1: Spinning '+1' token flies toward hero's open left hand
                u = (i + 1) / 5.0
                hx_c = hx0
                hy_c = gy - GUARD_HIP_H - 2.0 * math.sin(u * math.pi)
                hilt_r = (hx_c + 34.0, hy_c - 20.0)
                ha = lerp_angle(prev_ha, -0.78, 0.45)
                off_tgt = lerp_v2((hx_c - 22.0, hy_c - 20.0), (hx_c - 28.0, hy_c - 42.0), u)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                    hilt=hilt_r, blade_angle=ha, spine_lean_rad=0.14, spine_bow=0.15,
                    two_handed=False, offhand_target=off_tgt,
                    contact_L=True, contact_R=True, prev_pose=prev_pose,
                )
                sw_r = SwordState(active=True, hilt=hilt_r, angle=ha, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")
                sw_l = None
                p_tok = lerp_v2(tok_start, (hx_c - 28.0, hy_c - 42.0), u)
                p_tok = (p_tok[0], p_tok[1] - 4.0 * u * (1.0 - u) * 58.0)
                eq_l = [EquationVisual("+1", p_tok, 64.0, rot_rad=(1.0 - u) * 2.6)]
            elif i < 12:
                # Sub-beat 2 (7 frames): DUAL-WIELDING TWO `+1` SWORDS!
                u = (i - 5) / 6.0
                hx_c = hx0 + lerp(0.0, 12.0, u)
                hy_c = gy - GUARD_HIP_H + 5.0 * math.sin(u * math.pi)
                hilt_r = (hx_c + 38.0, hy_c - 24.0)
                ha = lerp_angle(-0.78, -0.52, u)
                off_tgt = (hx_c - 30.0 + u * 8.0, hy_c - 38.0 + u * 6.0)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                    hilt=hilt_r, blade_angle=ha, spine_lean_rad=0.22, spine_bow=0.26,
                    two_handed=False, offhand_target=off_tgt,
                    contact_L=True, contact_R=True, prev_pose=prev_pose,
                )
                sw_r = SwordState(active=True, hilt=hilt_r, angle=ha, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")
                ang_l = lerp_angle(-2.45, -2.12, u)
                sw_l = SwordState(
                    active=True, hilt=hp.joints["hand_L"], angle=ang_l, prev_angle=ang_l,
                    length=SWORD_LEN * 0.96, kind="+1", beak_side=-1.0,
                )
                eq_l = []
            else:
                # Sub-beat 3 (6 frames): Hands slam together -> FUSE `+1 + +1 = +2` Greatsword!
                u = (i - 12) / 5.0
                hx_c = hx0 + 12.0
                hy_c = gy - lerp(GUARD_HIP_H, CROUCH_HIP_H + 8.0, u)
                fuse_pt = (hx_c + 26.0, hy_c - 32.0)
                if i < 14:
                    # Two +1 blades converging tightly into chest center!
                    uf = (i - 11) / 2.0
                    hilt_r = lerp_v2((hx_c + 38.0, hy_c - 24.0), (fuse_pt[0] + 6.0, fuse_pt[1]), uf)
                    off_tgt = lerp_v2((hx_c - 22.0, hy_c - 32.0), (fuse_pt[0] - 6.0, fuse_pt[1]), uf)
                    ha = lerp_angle(-0.52, -1.52, uf)
                    hp = solve_hero_from_weapon(
                        hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                        hilt=hilt_r, blade_angle=ha, spine_lean_rad=0.16, spine_bow=0.10,
                        two_handed=False, offhand_target=off_tgt,
                        contact_L=True, contact_R=True, prev_pose=prev_pose,
                    )
                    sw_r = SwordState(active=True, hilt=hilt_r, angle=ha, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")
                    ang_l = lerp_angle(-2.12, -1.62, uf)
                    sw_l = SwordState(
                        active=True, hilt=hp.joints["hand_L"], angle=ang_l, prev_angle=ang_l,
                        length=SWORD_LEN * 0.96, kind="+1", beak_side=-1.0,
                    )
                else:
                    # Merged `+2` Greatsword raised boldly forward-up in clear black space!
                    if i == 14:
                        self.raw_events.append({"frame": base_f + i, "type": "forge_flash", "pos": fuse_pt})
                    um = (i - 14) / 3.0
                    hilt_r = lerp_v2(fuse_pt, (hx_c + 32.0, hy_c - 30.0), um)
                    ha = lerp_angle(-1.05, -1.48, um)
                    hp = solve_hero_from_weapon(
                        hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                        hilt=hilt_r, blade_angle=ha, spine_lean_rad=lerp(0.12, -0.06, um),
                        spine_bow=lerp(0.05, -0.35, um), two_handed=True,
                        contact_L=True, contact_R=True, prev_pose=prev_pose,
                    )
                    sw_r = SwordState(
                        active=True, hilt=hilt_r, angle=ha, prev_angle=prev_ha,
                        length=PLUS2_SWORD_LEN, kind="+2",
                    )
                    sw_l = None
                eq_l = []

            # Euler reacts nervously, bracing on guard as it sees the +2 fusion!
            eu_hop = abs(math.sin(i * 0.45)) * 8.0
            e_ang = lerp_angle(prev_ea, -1.25 if i >= 13 else -2.05, 0.25)
            eu = EulerState(
                pos=(ex0 + (6.0 if i >= 14 else 0.0), gy - eu_hop), facing=-1.0,
                squash_x=0.92 if i >= 14 else 1.0, squash_y=1.10 if i >= 14 else 1.0,
                lean_rad=0.22 if i >= 14 else -0.06, whip_bend=-0.55 if i >= 14 else 0.0,
                w_arm=1.0, blade_active=1.0, blade_angle=e_ang, blade_len=EULER_BLADE_LEN,
                blade_prev_angle=prev_ea,
            )

            heroes.append(hp); swords.append(sw_r); offhands.append(sw_l)
            eulers.append(eu); eqs.append(eq_l)
            cams.append((0.5 * (hx_c + ex0), 430.0, zoom - (0.04 if i < 12 else 0.0)))
            prev_pose, prev_ha, prev_ea = hp, sw_r.angle, e_ang

        self._append_chunk(heroes, swords, eulers, cams, eqs=eqs, offhand_swords=offhands, stitch_frames=2)

        # Sub-beat 4: Devastating `+2` Heavy Overhead Cleave -> giant translucent `'1'` (2 + e^(iπ) = 1)!
        hx_end, ex_end = self.add_duel_exchange(
            "overhead_cleave",
            clash_y=clash_y,
            power=1.05,
            zoom=zoom + 0.06,
            stitch_frames=0,
            sword_kind="+2",
            n_coil_override=3,
            n_rec_override=7,
        )
        # On recoil after `+2` hits `e^(iπ)` (-1), if keep_plus2 is False, shed a flying '1' shard -> revert to '+1'!
        if not keep_plus2:
            cl_f = self.clash_log[-1]["frame"]
            cl_p = self.clash_log[-1]["pos"]
            for k in range(3, 9):
                idx = cl_f + k
                if 0 <= idx < self.n_frames:
                    if k >= 4:
                        self.sword_track[idx].kind = "+1"
                        self.sword_track[idx].length = SWORD_LEN
                    u_sh = (k - 3) / 5.0
                    sp = (cl_p[0] + 45.0 * u_sh, cl_p[1] - 75.0 * u_sh + 35.0 * u_sh * u_sh)
                    self.equations_track[idx].append(
                        EquationVisual("1", sp, 64.0, rot_rad=u_sh * 3.4, alpha=max(0.0, 1.0 - u_sh))
                    )
        return hx_end, ex_end

    def finalize_frames(self) -> list[FrameState]:
        """Run spring camera, tightly-anchored Euler iπ spring, zero-glyph flashes, and VFX."""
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
        active_zeros: list[dict[str, Any]] = []
        active_forge: dict[str, Any] | None = None

        out: list[FrameState] = []
        for fi in range(n):
            is_hs = self.hero_track[fi].is_hitstop
            sim_dt = 0.0 if is_hs else self.dt

            for ev in events_by_frame.get(fi, []):
                et = ev["type"]
                if et == "clash":
                    pos = ev["pos"]
                    pw = float(ev.get("power", 0.90))
                    cam.trigger_punch(300.0 * pw, -60.0 * pw, trauma=0.45 * pw)
                    active_puffs.append({"pos": pos, "age": 0.0, "dur": 0.14, "glow_r": 145.0 * (0.85 + 0.25 * pw)})
                    c_glyph = ev.get("clash_glyph")
                    if c_glyph:
                        active_zeros.append({
                            "glyph": str(c_glyph),
                            "pos": pos,
                            "age": 0.0,
                            "dur": 0.40,
                            "font_size": 215.0 * (0.92 + 0.12 * pw),
                        })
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
                            "r0": 12.0 + r1 * 16.0,
                            "len": 20.0 + r2 * 38.0,
                            "travel": (62.0 + r1 * 68.0) * pw,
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
                            "len": 12.0 + si * 3.5,
                            "travel": 32.0 + si * 8.0,
                            "age": 0.0,
                            "dur": 0.14,
                            "color": (1.0, 0.96, 0.86),
                        })
                elif et == "shock_ring":
                    active_rings.append({
                        "pos": ev["pos"], "age": 0.0, "dur": float(ev.get("dur", 0.55)),
                        "max_r": float(ev.get("max_r", 240.0)), "color": ev.get("color", (1.0, 1.0, 1.0)),
                    })
                    if ev.get("camera_punch"):
                        ix, iy, tr = ev["camera_punch"]
                        cam.trigger_punch(ix, iy, tr)
                elif et == "forge_flash":
                    active_forge = {"pos": ev["pos"], "age": 0.0, "dur": 0.18}
                    cam.trigger_punch(165.0, -36.0, trauma=0.26)
                elif et == "camera_punch":
                    cam.trigger_punch(float(ev.get("ix", 0.0)), float(ev.get("iy", 0.0)), float(ev.get("trauma", 0.35)))

            eu = self.euler_track[fi]
            self.euler_actor.step_crown(eu, sim_dt if sim_dt > 0 else self.dt * 0.2)

            tx, ty, tz = self.cam_targets[fi]
            cpos, czoom = cam.step(tx, ty, tz, self.dt, fi)

            puffs_snap = [{"pos": p["pos"], "u": min(1.0, p["age"] / p["dur"]), "glow_r": p["glow_r"]} for p in active_puffs]
            sparks_snap = [
                {"origin": s["origin"], "dir": s["dir"], "r0": s["r0"], "len": s["len"],
                 "travel": s["travel"], "u": min(1.0, s["age"] / s["dur"]), "color": s["color"]}
                for s in active_sparks
            ]
            rings_snap = [{"pos": r["pos"], "u": min(1.0, r["age"] / r["dur"]), "max_r": r["max_r"], "color": r["color"]} for r in active_rings]
            zeros_snap = [
                {
                    "glyph": z["glyph"],
                    "pos": z["pos"],
                    "font_size": z["font_size"],
                    "scale": lerp(0.52, 1.28, min(1.0, z["age"] / z["dur"])),
                    "alpha": 0.76 * ((1.0 - min(1.0, z["age"] / z["dur"])) ** 1.55),
                }
                for z in active_zeros
            ]
            forge_snap = ({"pos": active_forge["pos"], "u": min(1.0, active_forge["age"] / active_forge["dur"])} if active_forge else None)

            out.append(FrameState(
                frame_idx=fi,
                ground_y=self.ground_y,
                cam_pos=cpos,
                cam_zoom=czoom,
                hero=self.hero_track[fi],
                hero_style=self.hero_style,
                sword=self.sword_track[fi],
                offhand_sword=self.offhand_sword_track[fi],
                euler=eu,
                unit_circle=self.unit_circle_track[fi],
                equations=self.equations_track[fi],
                zero_glyphs=zeros_snap,
                clash_puffs=puffs_snap,
                sparks=sparks_snap,
                rings=rings_snap,
                forge_flash=forge_snap,
            ))

            step_vfx_dt = self.dt * (0.45 if is_hs else 1.0)
            active_puffs = [p for p in active_puffs if (p.__setitem__("age", p["age"] + step_vfx_dt) or True) and p["age"] < p["dur"]]
            active_sparks = [s for s in active_sparks if (s.__setitem__("age", s["age"] + step_vfx_dt) or True) and s["age"] < s["dur"]]
            active_rings = [r for r in active_rings if (r.__setitem__("age", r["age"] + self.dt) or True) and r["age"] < r["dur"]]
            active_zeros = [z for z in active_zeros if (z.__setitem__("age", z["age"] + self.dt) or True) and z["age"] < z["dur"]]
            if active_forge is not None:
                active_forge["age"] += self.dt
                if active_forge["age"] >= active_forge["dur"]:
                    active_forge = None

        return out
