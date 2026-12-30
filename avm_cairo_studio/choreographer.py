"""choreographer.py — High-Level Continuous Single-Take Director DSL (v3 Physics & Conservation).

Compiles director-level physical, Newtonian & strictly algebraically conservative beats:
  - True lower-stem handle welding (`welded_hilt` -> 0.00 px grip error even across Hermite stitches!)
  - Strict algebraic matter conservation (`+1 - 1 = 0` disarms Hero to bare `+`, `4 -> 3 -> 2 -> 1`)
  - `add_pickup_one_onto_plus`: re-arms bare `+` by catching a bouncing `1`
  - `add_euler_pump_4_and_heavy_smash_knockdown`: e^(iπ) pumps to `4` (shedding `1`s), parabolic heavy
    smash converts `4 -> 3` & `+1 -> +` while knocking Hero flat on his back (4:1 mass ratio!)
  - `add_parallel_dual_plus1_to_bow_2x2_shot`: parallel dual `+1` -> `+2` -> `×` twist ->
    symmetrical `2 × 2` Bow draw -> firing horizontal `'4'` arrowhead (`2 × 2 = 4`)!
"""
from __future__ import annotations

import math
from typing import Any

from .cairo_renderer import Bow2x2State, EquationVisual, FrameState, UnitCircleState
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
    welded_hilt,
    welded_offhand_hilt,
)
from .motion_db import (
    CROUCH_HIP_H,
    GUARD_HIP_H,
    HeroPose,
    plan_foot_locked_locomotion,
    play_root_motion_clip,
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
    """Single-take continuous timeline builder outputting FrameStates + AudioCues + Clash/Conservation Logs."""

    def __init__(self, ground_y: float = 565.0, fps: int = 24, hero_style: str = "astrolabe") -> None:
        self.ground_y = ground_y
        self.fps = fps
        self.dt = 1.0 / float(fps)
        self.hero_style = hero_style
        self.euler_actor = BezierEulerActor()

        self.hero_track: list[HeroPose] = []
        self.sword_track: list[SwordState] = []
        self.offhand_sword_track: list[SwordState | None] = []
        self.bow_track: list[Bow2x2State | None] = []
        self.euler_track: list[EulerState] = []
        self.cam_targets: list[tuple[float, float, float]] = []
        self.unit_circle_track: list[UnitCircleState | None] = []
        self.equations_track: list[list[EquationVisual]] = []

        self.raw_events: list[dict[str, Any]] = []
        self.audio_cues: list[dict[str, Any]] = []
        self.music_segments: list[tuple[float, float, str, float]] = []
        self.clash_log: list[dict[str, Any]] = []
        self.conservation_log: list[dict[str, Any]] = []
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
        bows: list[Bow2x2State | None] | None = None,
        stitch_frames: int = 3,
    ) -> int:
        """Append a continuous chunk, stitching Hero poses with C1 Hermite & strict lower-stem grip weld."""
        base_f = self.n_frames
        if self.sword_track and swords and self.sword_track[-1].active and swords[0].active:
            swords[0].prev_angle = self.sword_track[-1].angle
            swords[0].smear_active = False

        if stitch_frames > 0 and self.hero_track:
            heroes = hermite_c1_stitch(self.hero_track, heroes, n_blend=stitch_frames)
            for bi in range(min(stitch_frames, len(heroes))):
                if swords[bi].active and swords[bi].held:
                    swords[bi].hilt = welded_hilt(heroes[bi], swords[bi].angle)
                    swords[bi].smear_active = False
                if offhand_swords is not None and offhand_swords[bi] is not None and offhand_swords[bi].active:
                    offhand_swords[bi].hilt = welded_offhand_hilt(heroes[bi], offhand_swords[bi].angle)
                    offhand_swords[bi].smear_active = False

        n = len(heroes)
        for i in range(n):
            self._ring_phase += self.dt * (1.25 if not heroes[i].is_hitstop else 0.0)
            heroes[i].ring_phase = self._ring_phase
            self.hero_track.append(heroes[i])
            self.sword_track.append(swords[i])
            self.offhand_sword_track.append(offhand_swords[i] if offhand_swords is not None else None)
            self.bow_track.append(bows[i] if bows is not None else None)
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
        euler_blade_kind: str = "1",
        post_clash_hero_kind: str | None = None,
        post_clash_euler_blade: float | None = None,
        post_clash_euler_tail: str | None = "__KEEP__",
        n_coil_override: int | None = None,
        n_rec_override: int | None = None,
    ) -> tuple[float, float]:
        """Append a physically coupled & algebraically conservative duel exchange."""
        start_pose = self.hero_track[-1] if self.hero_track else None
        start_sword = self.sword_track[-1] if self.sword_track else None
        start_euler = self.euler_track[-1] if self.euler_track else None
        hx0 = start_pose.joints["hip"][0] if start_pose else 460.0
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
            euler_blade_kind=euler_blade_kind,
            post_clash_hero_kind=post_clash_hero_kind,
            post_clash_euler_blade=post_clash_euler_blade,
            post_clash_euler_tail=post_clash_euler_tail,
            n_coil_override=n_coil_override,
            n_rec_override=n_rec_override,
        )
        n = len(res["hero"])
        cam_tgts: list[tuple[float, float, float]] = []
        for i in range(n):
            mx = 0.5 * (res["hero"][i].joints["hip"][0] + res["euler"][i].pos[0])
            z_cur = zoom + (0.06 if res["clash_local_idx"] <= i <= res["clash_local_idx"] + 2 else 0.0)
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
        if res["post_hero_kind"] != sword_kind or res["post_euler_tail"] != euler_tail_glyph:
            self.conservation_log.append({
                "frame": clash_abs,
                "move": move_type,
                "expected_hero_kind": res["post_hero_kind"],
                "expected_euler_tail": res["post_euler_tail"],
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
        hero_sword_ang: float = -0.88,
        euler_blade_ang: float = -2.02,
        zoom: float = 1.04,
        euler_hop: bool = True,
        sword_kind: str = "+1",
        euler_tail_glyph: str | None = None,
        euler_blade_active: float = 1.0,
    ) -> None:
        """Wide martial A-stance with extended arms gripping the lower stem of `+` cleanly away from head!"""
        heroes: list[HeroPose] = []
        swords: list[SwordState] = []
        eulers: list[EulerState] = []
        cams: list[tuple[float, float, float]] = []

        sw_len = PLUS2_SWORD_LEN if sword_kind == "+2" else (14.0 if sword_kind == "+" else SWORD_LEN)
        fL = (hero_x - 42.0, self.ground_y)
        fR = (hero_x + 36.0, self.ground_y)
        prev_ha = self.sword_track[-1].angle if (self.sword_track and self.sword_track[-1].active) else hero_sword_ang
        prev_ea = self.euler_track[-1].blade_angle if self.euler_track else euler_blade_ang
        prev_pose = self.hero_track[-1] if self.hero_track else None

        for i in range(n_frames):
            ph = i / float(max(1, n_frames))
            br = math.sin(ph * math.tau)
            hip = (hero_x + br * 2.5, self.ground_y - GUARD_HIP_H - br * 2.8)
            hilt_tgt = (hip[0] + 48.0, hip[1] - 26.0 + br * 2.2)
            ha = hero_sword_ang + br * 0.05
            hp = solve_hero_from_weapon(
                hip=hip, foot_L=fL, foot_R=fR, hilt=hilt_tgt, blade_angle=ha,
                spine_lean_rad=0.22, spine_bow=0.22, facing=1.0,
                two_handed=True, contact_L=True, contact_R=True,
                prev_pose=prev_pose, avoid_head_blade_len=sw_len,
            )
            sw = SwordState(
                active=True, hilt=welded_hilt(hp, ha), angle=ha, prev_angle=prev_ha,
                length=sw_len, kind=sword_kind,
            )

            hop = abs(math.sin(ph * math.pi * 2.0)) if euler_hop else 0.0
            ey = self.ground_y - hop * 14.0
            esx = 1.0 - hop * 0.10
            esy = 1.0 + hop * 0.12
            ea = euler_blade_ang - br * 0.06
            t_lift = 60.0 if euler_tail_glyph in ("2", "3", "4") else (hop * 7.0)
            eu = EulerState(
                pos=(euler_x, ey), facing=-1.0, squash_x=esx, squash_y=esy,
                lean_rad=-0.06, w_arm=1.0 if euler_blade_active > 0.1 else 0.0,
                w_leg=0.0 if euler_tail_glyph else (hop * 0.50),
                leg_lift=t_lift, blade_active=euler_blade_active, blade_angle=ea,
                blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
                tail_glyph=euler_tail_glyph,
                tail_squash=(0.86 + 0.16 * hop) if euler_tail_glyph else 1.0,
            )
            heroes.append(hp); swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (hero_x + euler_x), 432.0, zoom))
            prev_pose, prev_ha, prev_ea = hp, ha, ea

        self._append_chunk(heroes, swords, eulers, cams, stitch_frames=2 if self.n_frames > 0 else 0)

    def add_pickup_one_onto_plus(
        self,
        n_frames: int = 10,
        hero_step_dx: float = 30.0,
        euler_tail_glyph: str | None = None,
        euler_blade_active: float = 1.0,
        zoom: float = 1.06,
    ) -> tuple[float, float]:
        """Hero (holding bare `+` after an annihilation!) catches a bouncing `'1'` onto `+` -> `+1`!"""
        start_pose = self.hero_track[-1]
        start_sword = self.sword_track[-1]
        start_euler = self.euler_track[-1]
        hx0 = start_pose.joints["hip"][0]
        ex0 = start_euler.pos[0]
        gy = self.ground_y
        snap_i = max(3, n_frames // 2)
        base_f = self.n_frames
        self.add_sfx(base_f + snap_i, "formula_snap", 0.84)

        heroes, swords, eulers, cams, eqs = [], [], [], [], []
        prev_pose = start_pose
        prev_ha = start_sword.angle if start_sword.active else -0.82
        prev_ea = start_euler.blade_angle
        tok_start = (hx0 + hero_step_dx + 125.0, gy - 82.0)
        fL_start = start_pose.joints["foot_L"]
        fR_start = start_pose.joints["foot_R"]
        fL_end = (hx0 + hero_step_dx - 42.0, gy)
        fR_end = (hx0 + hero_step_dx + 36.0, gy)

        for i in range(n_frames):
            u = (i + 1) / float(n_frames)
            hx_c = lerp(hx0, hx0 + hero_step_dx, u)
            hy_c = gy - GUARD_HIP_H - 4.0 * math.sin(u * math.pi)
            ha = lerp_angle(prev_ha, -0.78, 0.38)
            hilt_tgt = (hx_c + 48.0, hy_c - 26.0)
            armed = (i >= snap_i)
            cur_kind = "+1" if armed else "+"
            cur_len = SWORD_LEN if armed else 14.0
            if i < snap_i:
                us = (i + 1) / float(snap_i)
                fL_cur = (lerp(fL_start[0], fL_end[0], us), gy - 12.0 * math.sin(us * math.pi))
                fR_cur = (lerp(fR_start[0], fR_end[0], us), gy - 14.0 * math.sin(us * math.pi))
                cL_cur, cR_cur = False, False
            else:
                fL_cur, fR_cur = fL_end, fR_end
                cL_cur, cR_cur = True, True
            hp = solve_hero_from_weapon(
                hip=(hx_c, hy_c),
                foot_L=fL_cur,
                foot_R=fR_cur,
                hilt=hilt_tgt,
                blade_angle=ha,
                spine_lean_rad=0.26,
                spine_bow=0.24,
                two_handed=True,
                contact_L=cL_cur,
                contact_R=cR_cur,
                prev_pose=prev_pose,
                avoid_head_blade_len=cur_len,
            )
            wh = welded_hilt(hp, ha)
            if i == snap_i:
                flash_p = (wh[0] + math.cos(ha) * 34.0, wh[1] + math.sin(ha) * 34.0)
                self.raw_events.append({"frame": base_f + i, "type": "forge_flash", "pos": flash_p})

            swords.append(SwordState(active=True, hilt=wh, angle=ha, prev_angle=prev_ha, length=cur_len, kind=cur_kind))
            heroes.append(hp)

            # Bouncing '1' token flies into the top of '+' right at snap_i!
            eq_l: list[EquationVisual] = []
            if not armed:
                ut = (i + 1) / float(snap_i)
                tgt_one = (wh[0] + math.cos(ha) * 44.0, wh[1] + math.sin(ha) * 44.0)
                p1 = lerp_v2(tok_start, tgt_one, ut)
                p1 = (p1[0], p1[1] - 4.0 * ut * (1.0 - ut) * 46.0)
                eq_l.append(EquationVisual("1", p1, 68.0, rot_rad=lerp(-1.4, ha + math.pi * 0.5, ut)))
            eqs.append(eq_l)

            hop = abs(math.sin(u * math.pi * 1.5))
            t_lift = 60.0 if euler_tail_glyph in ("2", "3", "4") else (hop * 10.0)
            eu = EulerState(
                pos=(ex0, gy - hop * 20.0), facing=-1.0,
                squash_x=1.0 - hop * 0.10, squash_y=1.0 + hop * 0.12,
                body_rot=lerp(start_euler.body_rot, 0.12, u),
                w_arm=1.0 if euler_blade_active > 0.1 else 0.0,
                w_leg=0.0 if euler_tail_glyph else (hop * 0.55),
                leg_lift=t_lift, blade_active=euler_blade_active,
                blade_angle=lerp_angle(prev_ea, -1.96, 0.3), blade_len=EULER_BLADE_LEN,
                blade_prev_angle=prev_ea, tail_glyph=euler_tail_glyph,
                tail_squash=(0.82 + 0.22 * hop) if euler_tail_glyph else 1.0,
            )
            eulers.append(eu)
            cams.append((0.5 * (hx_c + ex0), 430.0, zoom))
            prev_pose, prev_ha, prev_ea = hp, ha, eu.blade_angle

        self._append_chunk(heroes, swords, eulers, cams, eqs=eqs, stitch_frames=2)
        return hx0 + hero_step_dx, ex0

    def add_euler_pump_4_and_heavy_smash_knockdown(self, zoom: float = 1.08) -> tuple[float, float]:
        """Exact 04:48.25 -> 04:50.25 sequence (38 frames):
          - f=0..9  : e^(iπ) pumps -1 -> -2 -> -3 -> -4 (shedding two '1's onto left floor to conserve -1!),
                      Hero catches first '1' onto bare '+' -> '+1'.
          - f=10..17: e^(iπ) leaps in high gravity parabola (apex 124 px, body_rot +0.35 -> -0.62) swinging massive '4'!
          - f=18    : IMPACT (-4 + 1 = -3): giant '0', '4' turns into '3' under e^(iπ), Hero's '+1' turns into bare '+'!
          - f=19..29: 4:1 mass impulse smashes Hero FLAT ON HIS BACK (1.0x knockdown_prone_rise) holding bare '+'!
          - f=30..37: Hero springs upright & scoops second floor '1' onto bare '+' -> '+1'!
        """
        start_pose = self.hero_track[-1]
        start_sword = self.sword_track[-1]
        start_euler = self.euler_track[-1]
        hx0 = start_pose.joints["hip"][0]
        ex0 = start_euler.pos[0]
        gy = self.ground_y

        # Part A: Pump (10f) + High Ballistic Leap Smash (8f) + 2f Hitstop = 20f
        n_pump = 10
        n_leap = 8
        n_hs = 2
        n_a = n_pump + n_leap + n_hs
        impact_i = n_pump + n_leap - 1  # 17

        base_a = self.n_frames
        self.add_sfx(base_a + 2, "chirp", 0.58)
        self.add_sfx(base_a + 5, "formula_snap", 0.80)
        self.add_sfx(base_a + 10, "jump", 0.72)
        self.add_sfx(base_a + impact_i - 1, "strike_3", 0.94)
        self.add_sfx(base_a + impact_i, "impact_frame", 0.98)

        hx_clash = hx0 + 34.0
        # Exact geometric blade-to-blade intersection for e^(iπ)'s heavy `'4'` club at impact_i!
        ha_impact = -0.58
        hp_probe = solve_hero_from_weapon(
            hip=(hx_clash, gy - 50.0), foot_L=(hx_clash - 44.0, gy), foot_R=(hx_clash + 38.0, gy),
            hilt=(hx_clash + 48.0, gy - 84.0), blade_angle=ha_impact, spine_lean_rad=-0.14, spine_bow=0.15,
            two_handed=True, contact_L=True, contact_R=True, avoid_head_blade_len=SWORD_LEN,
        )
        sw_hilt_imp = welded_hilt(hp_probe, ha_impact)
        p_clash_exact = (sw_hilt_imp[0] + math.cos(ha_impact) * (SWORD_LEN * 0.72),
                         sw_hilt_imp[1] + math.sin(ha_impact) * (SWORD_LEN * 0.72))
        e_ang_imp = 2.68
        e_len_imp = EULER_BLADE_LEN + 8.0
        e_rot_imp = -0.62
        probe_e = EulerState(
            pos=(hx_clash + 235.0, gy - 45.0), facing=-1.0,
            squash_x=1.20, squash_y=0.84, lean_rad=-0.22, whip_bend=0.65, body_rot=e_rot_imp,
            w_arm=1.0, blade_active=1.0, blade_kind="4", blade_angle=e_ang_imp, blade_len=e_len_imp,
        )
        eh_p, _ = self.euler_actor.compute_blade_geometry(probe_e)
        e_tgt_hx = p_clash_exact[0] - math.cos(e_ang_imp) * (e_len_imp * 0.72)
        e_tgt_hy = p_clash_exact[1] - math.sin(e_ang_imp) * (e_len_imp * 0.72)
        ex_clash = max(hx_clash + 215.0, probe_e.pos[0] + (e_tgt_hx - eh_p[0]))
        ey_clash = min(gy, probe_e.pos[1] + (e_tgt_hy - eh_p[1]))

        heroes_a, swords_a, eulers_a, cams_a, eqs_a = [], [], [], [], []
        prev_pose = start_pose
        prev_ha = start_sword.angle if start_sword.active else -0.82
        prev_ea = start_euler.blade_angle
        floor_one2_pos = (hx_clash - 68.0, gy - 22.0)
        fL_pump = (hx_clash - 44.0, gy)
        fR_pump = (hx_clash + 38.0, gy)

        for i in range(n_a):
            eq_l: list[EquationVisual] = []
            if i < n_pump:
                u = (i + 1) / float(n_pump)
                hx_c = lerp(hx0, hx_clash, u * 0.5)
                hy_c = gy - GUARD_HIP_H
                armed = (i >= 5)
                cur_kind = "+1" if armed else "+"
                cur_len = SWORD_LEN if armed else 14.0
                ha = lerp_angle(prev_ha, -0.78, 0.35)
                hilt_tgt = (hx_c + 48.0, hy_c - 28.0)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_pump, foot_R=fR_pump,
                    hilt=hilt_tgt, blade_angle=ha, spine_lean_rad=0.22, spine_bow=0.22,
                    two_handed=True, contact_L=(i >= 2), contact_R=(i >= 2),
                    prev_pose=prev_pose, avoid_head_blade_len=cur_len,
                )
                wh = welded_hilt(hp, ha)
                if i == 5:
                    self.raw_events.append({"frame": base_a + i, "type": "forge_flash", "pos": (wh[0] + 30.0, wh[1] - 24.0)})
                sw = SwordState(active=True, hilt=wh, angle=ha, prev_angle=prev_ha, length=cur_len, kind=cur_kind)

                # e^(iπ) pumps up -1 -> '2' -> '3' -> '4' while ejecting two '1' tokens left!
                e_dig = "2" if i < 3 else ("3" if i < 6 else "4")
                pulse = abs(math.sin(i * 0.95))
                eu = EulerState(
                    pos=(ex0, gy - pulse * 14.0), facing=-1.0,
                    squash_x=1.0 + 0.14 * (1.0 - pulse), squash_y=1.0 - 0.12 * (1.0 - pulse),
                    body_rot=0.14 * math.sin(i * 0.8),
                    w_arm=0.0, w_leg=0.0, leg_lift=60.0,
                    blade_active=0.0, blade_kind="4", blade_angle=-1.55,
                    blade_len=e_len_imp, blade_prev_angle=prev_ea,
                    tail_glyph=e_dig, tail_squash=0.76 + 0.30 * pulse,
                    chirp_u=(i - 2) / 7.0 if 2 <= i <= 8 else -1.0,
                )
                if i < 5:
                    u1 = (i + 1) / 5.0
                    p1 = lerp_v2((ex0 - 30.0, gy - 84.0), (wh[0] + 32.0, wh[1] - 24.0), u1)
                    p1 = (p1[0], p1[1] - 4.0 * u1 * (1.0 - u1) * 65.0)
                    eq_l.append(EquationVisual("1", p1, 66.0, rot_rad=-u1 * 2.8))
                if i >= 4:
                    u2 = min(1.0, (i - 3) / 6.0)
                    p2 = lerp_v2((ex0 - 25.0, gy - 90.0), floor_one2_pos, u2)
                    p2 = (p2[0], p2[1] - 4.0 * u2 * (1.0 - u2) * 85.0)
                    eq_l.append(EquationVisual("1", p2, 64.0, rot_rad=-u2 * 3.6))
                is_hs_f = False

            elif i < n_pump + n_leap:
                u = (i - n_pump + 1) / float(n_leap)
                hx_c = lerp(lerp(hx0, hx_clash, 0.5), hx_clash, u)
                hy_c = gy - lerp(GUARD_HIP_H, 50.0, u)
                ha = lerp_angle(-0.78, ha_impact, u)
                hilt_tgt = (hx_c + 48.0, hy_c - 34.0)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_pump, foot_R=fR_pump,
                    hilt=hilt_tgt, blade_angle=ha, spine_lean_rad=lerp(0.22, -0.14, u), spine_bow=0.15,
                    two_handed=True, contact_L=True, contact_R=True,
                    prev_pose=prev_pose, avoid_head_blade_len=SWORD_LEN,
                )
                wh = welded_hilt(hp, ha)
                sw = SwordState(active=True, hilt=wh, angle=ha, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")

                # True gravity parabola for e^(iπ) swinging massive '4' club dead-on into Hero's '+1'!
                ex_c = lerp(ex0, ex_clash, u)
                ey_c = lerp(gy, ey_clash, u) - 4.0 * u * (1.0 - u) * 116.0
                e_rot = lerp(0.35, e_rot_imp, u * u)
                e_ang = lerp_angle(-1.55, e_ang_imp, u ** 1.6)
                eu = EulerState(
                    pos=(ex_c, ey_c), facing=-1.0,
                    squash_x=lerp(0.88, 1.20, u), squash_y=lerp(1.16, 0.84, u),
                    lean_rad=-0.22 * u, whip_bend=0.65 * u, body_rot=e_rot,
                    w_arm=1.0, w_leg=0.0, leg_lift=0.0,
                    blade_active=1.0, blade_kind="4", blade_angle=e_ang,
                    blade_len=e_len_imp, blade_prev_angle=prev_ea,
                    blade_smear_active=(u >= 0.72),
                )
                if i == impact_i:
                    p_cl = p_clash_exact
                    self.raw_events.append({
                        "frame": base_a + i, "type": "clash", "pos": p_cl, "power": 1.10, "clash_glyph": "0"
                    })
                    self.raw_events.append({
                        "frame": base_a + i, "type": "shock_ring", "pos": p_cl,
                        "max_r": 215.0, "dur": 0.45, "camera_punch": (-380.0, 120.0, 0.62),
                    })
                    self.clash_log.append({"frame": base_a + i, "move": "heavy_4_smash", "pos": p_cl})
                    self.conservation_log.append({
                        "frame": base_a + i, "move": "heavy_4_smash",
                        "expected_hero_kind": "+", "expected_euler_tail": "3",
                    })
                eq_l.append(EquationVisual("1", floor_one2_pos, 64.0, rot_rad=-0.45))
                is_hs_f = False

            else:
                # 2-frame heavy hitstop: (-4) + (+1) = -3 ALREADY APPLIED -> Hero holds bare '+', e has '3'!
                hi = i - (n_pump + n_leap)
                trem = 1.6 if (hi % 2 == 0) else -1.6
                hx_c = hx_clash + trem * 0.5
                hy_c = gy - 44.0
                ha = ha_impact
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_pump, foot_R=fR_pump,
                    hilt=(hx_c + 46.0, hy_c - 30.0), blade_angle=ha, spine_lean_rad=-0.18, spine_bow=-0.25,
                    two_handed=True, contact_L=True, contact_R=True, is_hitstop=True,
                    prev_pose=prev_pose, avoid_head_blade_len=14.0,
                )
                wh = welded_hilt(hp, ha)
                sw = SwordState(active=True, hilt=wh, angle=ha, prev_angle=ha, length=14.0, kind="+")
                eu = EulerState(
                    pos=(ex_clash - trem * 0.5, gy), facing=-1.0,
                    squash_x=1.20, squash_y=0.84, body_rot=-0.42,
                    w_arm=0.0, w_leg=0.0, leg_lift=60.0,
                    blade_active=0.0, blade_kind="1", blade_angle=-2.4,
                    blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.4,
                    tail_glyph="3", tail_squash=0.72,
                )
                eq_l.append(EquationVisual("1", floor_one2_pos, 64.0, rot_rad=-0.45))
                is_hs_f = True

            heroes_a.append(hp); swords_a.append(sw); eulers_a.append(eu); eqs_a.append(eq_l)
            cams_a.append((0.5 * (hp.joints["hip"][0] + eu.pos[0]), 426.0, zoom + (0.06 if is_hs_f else 0.0)))
            prev_pose, prev_ha, prev_ea = hp, sw.angle, eu.blade_angle

        self._append_chunk(heroes_a, swords_a, eulers_a, cams_a, eqs=eqs_a, stitch_frames=2)

        # Part B: Full 22f 4:1 Mass Ratio Knockdown onto Back & Athletic Stand-Up (1.0x clip, allow_prone=True!)
        base_kd = self.n_frames
        kd_poses = play_root_motion_clip("knockdown_prone_rise", start_hip_x=hx_clash - 12.0, ground_y=gy, facing=1.0, lock_contacts=False)
        n_kd = len(kd_poses)
        self.add_sfx(base_kd + 5, "land", 0.78)
        kd_sw, kd_eu, kd_cam, kd_eq = [], [], [], []
        ex_after = ex_clash + 36.0
        for i in range(n_kd):
            u = i / float(max(1, n_kd - 1))
            shift_x = -68.0 * (1.0 - (1.0 - min(1.0, u * 1.6)) ** 2)
            kd_poses[i].joints = {k: (v[0] + shift_x, v[1]) for k, v in kd_poses[i].joints.items()}
            kd_poses[i].contact_L = False
            kd_poses[i].contact_R = False
            kd_poses[i].allow_prone = True
            ha_k = lerp(ha_impact, -0.92, u)
            kd_sw.append(SwordState(active=True, hilt=welded_hilt(kd_poses[i], ha_k), angle=ha_k, prev_angle=ha_k, length=14.0, kind="+"))
            hop_e = 4.0 * u * (1.0 - u) * 34.0
            kd_eu.append(EulerState(
                pos=(lerp(ex_clash, ex_after, u), gy - hop_e), facing=-1.0,
                squash_x=1.0 - 0.12 * (hop_e / 34.0), squash_y=1.0 + 0.12 * (hop_e / 34.0),
                body_rot=lerp(-0.42, 0.08, u),
                w_arm=0.0, w_leg=0.0, leg_lift=60.0,
                blade_active=0.0, blade_angle=-2.05, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.05,
                tail_glyph="3", tail_squash=0.78 + 0.28 * (hop_e / 34.0),
            ))
            kd_eq.append([EquationVisual("1", floor_one2_pos, 64.0, rot_rad=-0.45)])
            kd_cam.append((0.5 * (kd_poses[i].joints["hip"][0] + ex_after), 430.0, zoom))

        self._append_chunk(kd_poses, kd_sw, kd_eu, kd_cam, eqs=kd_eq, stitch_frames=0)

        # Part C: Spring upright & scoop second floor '1' onto bare '+' -> '+1' (8f)!
        hx_end, ex_end = self.add_pickup_one_onto_plus(
            n_frames=8, hero_step_dx=42.0, euler_tail_glyph="3", euler_blade_active=1.0, zoom=zoom
        )
        return hx_end, ex_end

    def add_parallel_dual_plus1_to_bow_2x2_shot(
        self,
        zoom: float = 1.04,
        hold_archer_end: bool = True,
    ) -> tuple[float, float]:
        """Exact 04:52.25 -> 04:55.00 climax (46 frames):
          - f=0..9  : Parallel dual `+1` swords extended forward (`04:52.50`!)
          - f=10..15: Claps both `+1`s -> `+2` Greatsword extended forward-up (`04:52.75`!)
          - f=16..22: Offhand twists a `+` by 45 deg into `×` (`04:53.00`), taps `+2` -> unfolds `2 × 2` Bow!
          - f=23..33: Archer stance draws `×` bowstring smoothly back (`draw_pull: 0 -> 34 px`, `04:53.83`!)
          - f=34..45: Releases supersonic horizontal `'4'` arrowhead (`2 × 2 = 4`, `04:54.17`) blasting e^(iπ) tumbling!
        """
        start_pose = self.hero_track[-1]
        start_sword = self.sword_track[-1]
        start_euler = self.euler_track[-1]
        hx0 = start_pose.joints["hip"][0]
        ex0 = max(hx0 + 295.0, start_euler.pos[0])
        gy = self.ground_y

        n_tot = 46
        base_f = self.n_frames
        self.add_sfx(base_f + 2, "formula_snap", 0.78)
        self.add_sfx(base_f + 12, "formula_snap", 0.90)
        self.add_sfx(base_f + 22, "formula_snap", 0.88)
        self.add_sfx(base_f + 34, "strike_3", 0.95)
        self.add_sfx(base_f + 38, "impact_frame", 0.98)

        heroes, swords, offhands, bows, eulers, cams, eqs = [], [], [], [], [], [], []
        prev_pose = start_pose
        prev_ha = start_sword.angle if start_sword.active else -0.85
        prev_ea = start_euler.blade_angle
        fL_st = (hx0 - 42.0, gy)
        fR_st = (hx0 + 38.0, gy)

        for i in range(n_tot):
            eq_l: list[EquationVisual] = []
            sw_r = SwordState(active=False)
            sw_l: SwordState | None = None
            bow_st: Bow2x2State | None = None

            if i < 10:
                # Phase 1: TWO PARALLEL `+1` SWORDS HELD FORWARD (exact 04:52.501 silhouette!)
                u = i / 9.0
                hx_c = hx0 + lerp(0.0, 10.0, u)
                hy_c = gy - GUARD_HIP_H - 3.0 * math.sin(u * math.pi)
                ha_r = lerp_angle(prev_ha, -0.36, 0.45)
                ha_l = -0.18
                hilt_r_tgt = (hx_c + 52.0, hy_c - 32.0)
                hand_l_tgt = (hx_c + 44.0, hy_c - 10.0)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                    hilt=hilt_r_tgt, blade_angle=ha_r, spine_lean_rad=0.28, spine_bow=0.26,
                    two_handed=False, offhand_target=hand_l_tgt,
                    contact_L=True, contact_R=True, prev_pose=prev_pose,
                    avoid_head_blade_len=SWORD_LEN,
                )
                wh_r = welded_hilt(hp, ha_r)
                wh_l = welded_offhand_hilt(hp, ha_l)
                if i == 2:
                    self.raw_events.append({"frame": base_f + i, "type": "forge_flash", "pos": wh_r})
                sw_r = SwordState(active=True, hilt=wh_r, angle=ha_r, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")
                sw_l = SwordState(active=True, hilt=wh_l, angle=ha_l, prev_angle=ha_l, length=SWORD_LEN, kind="+1")

            elif i < 16:
                # Phase 2: Clap both `+1`s -> `+2` Greatsword extended forward-up (04:52.667!)
                u = (i - 10) / 5.0
                hx_c = hx0 + 10.0
                hy_c = gy - GUARD_HIP_H
                if i < 12:
                    uf = (i - 9) / 2.0
                    ha_r = lerp_angle(-0.36, -0.78, uf)
                    hilt_r_tgt = (hx_c + 50.0, hy_c - 36.0)
                    hand_l_tgt = lerp_v2((hx_c + 44.0, hy_c - 10.0), (hx_c + 42.0, hy_c - 26.0), uf)
                    hp = solve_hero_from_weapon(
                        hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                        hilt=hilt_r_tgt, blade_angle=ha_r, spine_lean_rad=0.22, spine_bow=0.20,
                        two_handed=False, offhand_target=hand_l_tgt,
                        contact_L=True, contact_R=True, prev_pose=prev_pose,
                        avoid_head_blade_len=SWORD_LEN,
                    )
                    sw_r = SwordState(active=True, hilt=welded_hilt(hp, ha_r), angle=ha_r, prev_angle=prev_ha, length=SWORD_LEN, kind="+1")
                    sw_l = SwordState(active=True, hilt=welded_offhand_hilt(hp, ha_r + 0.12), angle=ha_r + 0.12, prev_angle=ha_r + 0.12, length=SWORD_LEN, kind="+1")
                else:
                    um = (i - 12) / 3.0
                    ha_r = lerp_angle(-0.78, -0.92, um)
                    hilt_r_tgt = (hx_c + 50.0, hy_c - 42.0)
                    hp = solve_hero_from_weapon(
                        hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                        hilt=hilt_r_tgt, blade_angle=ha_r, spine_lean_rad=0.16, spine_bow=0.12,
                        two_handed=True, contact_L=True, contact_R=True, prev_pose=prev_pose,
                        avoid_head_blade_len=PLUS2_SWORD_LEN,
                    )
                    wh = welded_hilt(hp, ha_r)
                    if i == 12:
                        self.raw_events.append({"frame": base_f + i, "type": "forge_flash", "pos": wh})
                    sw_r = SwordState(active=True, hilt=wh, angle=ha_r, prev_angle=prev_ha, length=PLUS2_SWORD_LEN, kind="+2")

            elif i < 23:
                # Phase 3: Offhand twists a `+` by 45 deg into `×` (04:53.001) and taps `+2`!
                u = (i - 16) / 6.0
                hx_c = hx0 + 10.0
                hy_c = gy - GUARD_HIP_H - 3.0 * math.sin(u * math.pi)
                ha_r = lerp_angle(-0.92, -1.08, u)
                hilt_r_tgt = (hx_c + 46.0, hy_c - 44.0)
                hand_l_tgt = lerp_v2((hx_c + 26.0, hy_c - 18.0), (hx_c + 44.0, hy_c - 38.0), u)
                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                    hilt=hilt_r_tgt, blade_angle=ha_r, spine_lean_rad=0.12, spine_bow=0.10,
                    two_handed=False, offhand_target=hand_l_tgt,
                    contact_L=True, contact_R=True, prev_pose=prev_pose,
                    avoid_head_blade_len=PLUS2_SWORD_LEN,
                )
                wh = welded_hilt(hp, ha_r)
                if i == 22:
                    self.raw_events.append({"frame": base_f + i, "type": "forge_flash", "pos": wh})
                sw_r = SwordState(active=True, hilt=wh, angle=ha_r, prev_angle=prev_ha, length=PLUS2_SWORD_LEN, kind="+2")
                # Spinning `+` -> `×` right in Hero's left hand!
                eq_l.append(EquationVisual("+", hp.joints["hand_L"], 54.0, rot_rad=lerp(0.0, math.pi * 0.25, u)))

            else:
                # Phase 4 & 5: Symmetrical `2 × 2` BOW draw (f=23..33) & firing horizontal `'4'` arrowhead (f=34..45)!
                hx_c = hx0 + 10.0
                hy_c = gy - GUARD_HIP_H
                bow_grip = (hx_c + 56.0, hy_c - 38.0)
                bow_alpha = 1.0
                if i < 34:
                    ud = (i - 23) / 10.0
                    pull = 36.0 * (1.0 - (1.0 - ud) ** 2.2)
                    hand_r_draw = (bow_grip[0] - 12.0 - pull, bow_grip[1])
                    lean = lerp(0.14, -0.06, ud)
                else:
                    pull = 0.0
                    u_snap = min(1.0, (i - 33) / 3.0)
                    snap_e = 1.0 - (1.0 - u_snap) ** 1.8
                    follow_pt = (hx_c - 44.0, hy_c - 35.0)
                    start_rel = (hx_c + 8.0, hy_c - 38.0)
                    hand_r_draw = lerp_v2(start_rel, follow_pt, snap_e)
                    lean = lerp(-0.08, 0.06, snap_e)
                    if not hold_archer_end and i >= 42:
                        u_back = (i - 41) / 4.0
                        hand_r_draw = lerp_v2(follow_pt, (hx_c + 24.0, hy_c - 30.0), u_back)
                        bow_alpha = max(0.15, 1.0 - 0.75 * u_back)

                hp = solve_hero_from_weapon(
                    hip=(hx_c, hy_c), foot_L=fL_st, foot_R=fR_st,
                    hilt=hand_r_draw, blade_angle=0.0, spine_lean_rad=lean, spine_bow=0.08,
                    two_handed=False, offhand_target=bow_grip,
                    contact_L=True, contact_R=True, prev_pose=prev_pose,
                    strict_handle_grip=False, avoid_head_blade_len=0.0,
                )
                # Weld bow riser directly to extended front hand_L!
                bow_st = Bow2x2State(active=True, grip_pos=hp.joints["hand_L"], aim_angle=0.0, draw_pull=pull, alpha=bow_alpha)

                # Supersonic horizontal `'4'` arrow (rot_rad = +pi/2 -> sharp triangle nose points RIGHT!)
                if 34 <= i <= 38:
                    ua = (i - 34) / 4.0
                    arrow_x = lerp(bow_grip[0] + 22.0, ex0 - 24.0, ua)
                    eq_l.append(EquationVisual("4", (arrow_x, bow_grip[1]), 82.0, rot_rad=math.pi * 0.5))
                    if i == 38:
                        hit_p = (ex0 - 18.0, bow_grip[1])
                        self.raw_events.append({"frame": base_f + i, "type": "clash", "pos": hit_p, "power": 1.15})
                        self.raw_events.append({
                            "frame": base_f + i, "type": "shock_ring", "pos": hit_p,
                            "max_r": 250.0, "dur": 0.55, "camera_punch": (420.0, -70.0, 0.65),
                        })

            # e^(iπ) braces nervously, then gets blasted into a spinning parabolic tumble by the `'4'` arrow at f=38!
            if i < 38:
                hop = abs(math.sin(i * 0.42)) * 10.0
                e_ang = lerp_angle(prev_ea, -2.10, 0.25)
                eu = EulerState(
                    pos=(ex0, gy - hop), facing=-1.0,
                    squash_x=0.92 if i >= 23 else 1.0, squash_y=1.10 if i >= 23 else 1.0,
                    lean_rad=0.18 if i >= 23 else -0.04, body_rot=0.15 if i >= 26 else 0.0,
                    w_arm=1.0, w_leg=0.0, leg_lift=0.0,
                    blade_active=1.0, blade_angle=e_ang, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
                )
            else:
                ut = (i - 38) / float(max(1, n_tot - 39))
                ex_c = lerp(ex0, ex0 + 185.0, ut)
                ey_c = gy - 4.0 * ut * (1.0 - ut) * 115.0
                eu = EulerState(
                    pos=(ex_c, ey_c), facing=-1.0,
                    squash_x=1.16, squash_y=0.86,
                    body_rot=lerp(0.15, 3.25, ut),  # full 180 deg tumbling knockback!
                    w_arm=0.0, w_leg=0.0, leg_lift=0.0,
                    blade_active=0.0, blade_angle=-2.1, blade_len=EULER_BLADE_LEN, blade_prev_angle=-2.1,
                )

            heroes.append(hp); swords.append(sw_r); offhands.append(sw_l)
            bows.append(bow_st); eulers.append(eu); eqs.append(eq_l)
            cams.append((0.5 * (hp.joints["hip"][0] + eu.pos[0]), 428.0, zoom))
            prev_pose = hp
            prev_ha = sw_r.angle if sw_r.active else prev_ha
            prev_ea = eu.blade_angle

        self._append_chunk(heroes, swords, eulers, cams, eqs=eqs, offhand_swords=offhands, bows=bows, stitch_frames=2)
        return hx0 + 10.0, ex0 + 185.0

    def add_euler_tail_hop_retreat(
        self,
        n_frames: int,
        euler_to_x: float,
        hero_advance_to_x: float,
        zoom: float = 1.04,
        sword_kind: str = "+1",
    ) -> None:
        """e^(iπ) hops back on its spring-tail while Astrolabe advances foot-locked with blade clear of head!"""
        hx0 = self.hero_track[-1].joints["hip"][0]
        ex0 = self.euler_track[-1].pos[0]
        sw_len = PLUS2_SWORD_LEN if sword_kind == "+2" else (14.0 if sword_kind == "+" else SWORD_LEN)

        walk_poses, step_fs = plan_foot_locked_locomotion(hx0, hero_advance_to_x, self.ground_y, mode="sprint", armed_angle=-0.85)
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
        prev_ha = self.sword_track[-1].angle if self.sword_track[-1].active else -0.82
        for i in range(n):
            u = (i + 1) / float(n)
            # Forward-down / forward-up combat carry strictly CLEAR of Astrolabe head!
            sw_ang = lerp_angle(-0.62, -0.88, u)
            hilt = welded_hilt(walk_poses[i], sw_ang)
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
                body_rot=0.28 * arc,
                w_arm=0.90, w_leg=0.80 * arc + 0.15, leg_lift=12.0 * arc,
                blade_active=1.0, blade_angle=-2.04 - 0.16 * arc, blade_len=EULER_BLADE_LEN, blade_prev_angle=prev_ea,
            )
            prev_ea = eu.blade_angle
            swords.append(sw); eulers.append(eu)
            cams.append((0.5 * (walk_poses[i].joints["hip"][0] + ex), 430.0, zoom))

        self._append_chunk(walk_poses, swords, eulers, cams, stitch_frames=2)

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
                bow_2x2=self.bow_track[fi],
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
