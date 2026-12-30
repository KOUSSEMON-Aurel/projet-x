#!/usr/bin/env python3
"""spike_duel_8s.py — Jalon Bloquant 1 (v3): First-Principles Physics & Algebraic Conservation Duel.

Reproduces Alan Becker's true physical & algebraic laws (04:45.5 - 04:54.5) in 192 frames @ 24 FPS:
  - True lower-stem `+` handle grip with 2.5D Z-order & 0 head-blade collisions
  - Coiled-tail weapon grip & full 2D body rotation on `e^(iπ)`
  - 45 deg straight-line lunge -> (+1) + (-1) = 0 disarms Hero to bare `+` + airborne gravity knockback!
  - `e^(iπ)` pumps `-1 -> 4` (shedding `1`s) -> parabolic heavy `4` smash converts `4 -> 3` & `+1 -> +`
    while smashing Hero flat on his back (4:1 mass ratio!)
  - Roll-up re-arm -> `3 -> 2` slash -> overhead two-handed load-buckling block (`2 -> 1`)
  - Parallel dual `+1` -> `+2` fusion -> `×` twist -> symmetrical `2 × 2` Bow firing horizontal `'4'` arrow!
"""
from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

ROOT = Path("/home/aurel/GAME")
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from avm_cairo_studio.audio_sync import mix_timeline_audio
from avm_cairo_studio.audit_fluidity import audit_timeline
from avm_cairo_studio.cairo_renderer import Bow2x2State, CairoSceneRenderer
from avm_cairo_studio.choreographer import SceneChoreographer
from avm_cairo_studio.euler_actor import EulerState
from avm_cairo_studio.kinematics_physics import (
    EULER_BLADE_LEN,
    SwordState,
    lerp,
    solve_hero_from_weapon,
)
from avm_cairo_studio.motion_db import GUARD_HIP_H, build_or_load_motion_db

OUT_DIR = ROOT / "captures-cairo-avm"
REF_MP4 = ROOT / "ref" / "Animation_vs_Math.mp4"


def build_spike_duel_8s(hero_style: str = "astrolabe") -> tuple[SceneChoreographer, list]:
    build_or_load_motion_db(force_rebuild=True)

    sc = SceneChoreographer(ground_y=565.0, fps=24, hero_style=hero_style)
    sc.add_music(0.0, 8.2, "amb_duel_pulse.ogg", gain=0.28)

    # 1. Extended-arm martial A-stance holding `+1` by the lower handle stem of `+` (8f)
    sc.add_guard_beat(8, hero_x=455.0, euler_x=755.0, hero_sword_ang=-0.78, zoom=1.06, sword_kind="+1")

    # 2. Full 45 deg line-of-force lunge vs horizontal fencing e^(iπ) -> `+1 - 1 = 0` DISARM to bare `+` + airborne knockback! (19f)
    hx, ex = sc.add_duel_exchange(
        "lunge_45_rebound",
        clash_y=456.0,
        power=1.0,
        zoom=1.12,
        sword_kind="+1",
        post_clash_hero_kind="+",
        post_clash_euler_blade=0.0,
    )

    # 3. e^(iπ) pumps `-1 -> 4` (shedding 1s) -> parabolic heavy `4` smash -> `4 -> 3`, Hero disarmed to bare `+` & knocked flat on back -> roll-up & re-arm! (42f)
    hx, ex = sc.add_euler_pump_4_and_heavy_smash_knockdown(zoom=1.08)

    # 4. Extended forward slash against e^(iπ) riding `3` -> `3 -> 2`, Hero disarmed to bare `+`! (15f)
    hx, ex = sc.add_duel_exchange(
        "low_rearm_slash",
        clash_y=456.0,
        power=0.95,
        zoom=1.12,
        sword_kind="+1",
        euler_tail_glyph="3",
        post_clash_hero_kind="+",
        post_clash_euler_tail="2",
        post_clash_euler_blade=1.0,
    )

    # 5. Quick catch of bouncing `1` onto bare `+` -> `+1` (10f)
    hx, ex = sc.add_pickup_one_onto_plus(n_frames=10, hero_step_dx=28.0, euler_tail_glyph="2", euler_blade_active=1.0, zoom=1.06)

    # 6. Overhead TWO-HANDED load-buckling block ABOVE Astrolabe head! `2 -> 1`, Hero disarmed to bare `+`, shoves e^(iπ) high! (17f)
    hx, ex = sc.add_duel_exchange(
        "overhead_load_block",
        clash_y=412.0,
        power=1.0,
        zoom=1.10,
        sword_kind="+1",
        euler_tail_glyph="2",
        post_clash_hero_kind="+",
        post_clash_euler_tail=None,
        post_clash_euler_blade=1.0,
    )

    # 7. Crisp re-arm + mid-air clash (`+1 - 1 = 0` -> bare `+`!) (23f)
    hx, ex = sc.add_pickup_one_onto_plus(n_frames=8, hero_step_dx=26.0, euler_tail_glyph=None, euler_blade_active=1.0, zoom=1.06)
    hx, ex = sc.add_duel_exchange(
        "aerial_clash",
        clash_y=424.0,
        power=0.98,
        zoom=1.12,
        sword_kind="+1",
        post_clash_hero_kind="+",
        post_clash_euler_blade=1.0,
        n_coil_override=4,
        n_rec_override=5,
    )

    # 8. Signature AvM climax: Parallel Dual `+1` -> `+2` -> `×` twist -> `2 × 2` Bow firing horizontal `'4'` arrowhead! (46f)
    hx_bow, ex_end = sc.add_parallel_dual_plus1_to_bow_2x2_shot(zoom=1.04)

    # 9. Pad remaining frames cleanly to exact 192 frames holding `2 × 2` archer follow-through (0.00 px foot slip!)
    rem = 192 - sc.n_frames
    if rem > 0:
        gy = sc.ground_y
        prev_p = sc.hero_track[-1]
        last_e = sc.euler_track[-1]
        ph, psw, pbow, peu, pcam = [], [], [], [], []
        fL_st = prev_p.joints["foot_L"]
        fR_st = prev_p.joints["foot_R"]
        for i in range(rem):
            u = (i + 1) / float(rem)
            hy_c = gy - GUARD_HIP_H
            bow_grip = (hx_bow + 56.0, hy_c - 38.0)
            hand_r_rest = (hx_bow - 44.0, hy_c - 35.0)
            hp = solve_hero_from_weapon(
                hip=(hx_bow, hy_c), foot_L=fL_st, foot_R=fR_st,
                hilt=hand_r_rest, blade_angle=0.0, spine_lean_rad=0.08, spine_bow=0.08,
                two_handed=False, offhand_target=bow_grip,
                contact_L=True, contact_R=True, prev_pose=prev_p,
                strict_handle_grip=False, avoid_head_blade_len=0.0,
            )
            prev_p = hp
            ph.append(hp)
            psw.append(SwordState(active=False))
            pbow.append(Bow2x2State(active=True, grip_pos=hp.joints["hand_L"], aim_angle=0.0, draw_pull=0.0, alpha=1.0))
            peu.append(EulerState(
                pos=(lerp(last_e.pos[0], ex_end + 18.0, u), gy), facing=-1.0,
                squash_x=lerp(1.16, 1.04, u), squash_y=lerp(0.86, 0.96, u),
                body_rot=lerp(last_e.body_rot, 0.78, u),
                w_arm=0.0, blade_active=0.0, blade_len=EULER_BLADE_LEN,
            ))
            pcam.append((0.5 * (hx_bow + ex_end), 428.0, 1.02))
        sc._append_chunk(ph, psw, peu, pcam, bows=pbow, stitch_frames=0)

    frames = sc.finalize_frames()[:192]
    return sc, frames


def build_side_by_side(our_mp4: Path, out_cmp_mp4: Path) -> None:
    if not REF_MP4.exists():
        return
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-ss", "286.5", "-t", "8.0", "-i", str(REF_MP4),
        "-i", str(our_mp4),
        "-filter_complex",
        "[0:v]fps=24,scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='ORIGINAL Animation vs. Math (04\\:46.5 - 04\\:54.5)':x=14:y=6:fontsize=17:fontcolor=0xF5D996[left];"
        "[1:v]scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='OURS avm_cairo_studio v3 (Real Grip, +1-1=0, 4->3->2->1, 2x2 Bow)':x=14:y=6:fontsize=17:fontcolor=0xA6F5C4[right];"
        "[left][right]hstack=inputs=2[v]",
        "-map", "[v]", "-map", "1:a:0",
        "-c:v", "libx264", "-crf", "17", "-preset", "fast", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k", "-shortest",
        str(out_cmp_mp4),
    ]
    subprocess.run(cmd, check=True)


def main() -> int:
    sc, frames = build_spike_duel_8s("astrolabe")
    audit = audit_timeline(frames, sc.clash_log, sc.conservation_log)
    print("=== SPIKE 8S FLUIDITY & PHYSICS AUDIT (v3) ===")
    print(json.dumps(audit, indent=2))

    wav_path = OUT_DIR / "spike_duel_8s_audio.wav"
    audio_res = mix_timeline_audio(len(frames), 24.0, sc.audio_cues, sc.music_segments, wav_path)
    print("=== SPIKE 8S AUDIO ===")
    print(json.dumps(audio_res, indent=2))

    mp4_path = OUT_DIR / "spike_duel_8s.mp4"
    renderer = CairoSceneRenderer()
    ren_res = renderer.render_to_mp4(frames, mp4_path, audio_wav=wav_path)
    print("=== SPIKE 8S RENDER ===")
    print(json.dumps(ren_res, indent=2))

    cmp_mp4 = OUT_DIR / "spike_vs_original_8s.mp4"
    build_side_by_side(mp4_path, cmp_mp4)
    print(f"SIDE_BY_SIDE_READY: {cmp_mp4}")

    if not audit["ok"] or not audio_res["ok"]:
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
