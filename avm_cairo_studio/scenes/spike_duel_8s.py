#!/usr/bin/env python3
"""spike_duel_8s.py — Jalon Bloquant 1 (v2): 8-second continuous AvM algebraic sword duel.

Showcases every v2 upgrade side-by-side against Animation vs. Math (04:45.5 - 04:53.5):
  - Sleek AvM proportions (HEAD_R=24.5, STROKE_W=9.8), wide martial A-stances, zero IK flips
  - Crisp typographic `+1` Sword (`+` butt-capped hilt + gap + `'1'` blade) & `+2` Greatsword
  - Pure `e^(iπ)` with `'1'` blade (ZERO "te" crossguard!), tight `iπ` crown, bounded squash
  - Giant translucent `0` clash cancellations (e^(iπ)+1=0) and `1` on `+2` heavy cleave!
  - `e^(iπ)` numeric tail-morph hops (`3` -> detaches `1` -> `2`)
  - Hero dual-wield catch (`+1` & `+1`) -> algebraic fusion (`+1 + +1 = +2`) -> heavy cleave!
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
from avm_cairo_studio.cairo_renderer import CairoSceneRenderer
from avm_cairo_studio.choreographer import SceneChoreographer
from avm_cairo_studio.motion_db import build_or_load_motion_db

OUT_DIR = ROOT / "captures-cairo-avm"
REF_MP4 = ROOT / "ref" / "Animation_vs_Math.mp4"


def build_spike_duel_8s(hero_style: str = "astrolabe") -> tuple[SceneChoreographer, list]:
    # Rebuild root-motion cache cleanly for updated HEAD_R=24.5 proportions
    build_or_load_motion_db(force_rebuild=True)

    sc = SceneChoreographer(ground_y=565.0, fps=24, hero_style=hero_style)
    sc.add_music(0.0, 8.2, "amb_duel_pulse.ogg", gain=0.28)

    # 1. Tense wide martial A-stance opening (6f)
    sc.add_guard_beat(6, hero_x=455.0, euler_x=745.0, zoom=1.06)

    # 2. Fast aggressive 2-hit opening combo (flashing crisp expanding `0` on each clash!)
    sc.add_duel_exchange("overhead_cleave", clash_y=450.0, power=0.92, zoom=1.14, n_coil_override=4, n_rec_override=3)
    sc.add_duel_exchange("rapid_thrust", clash_y=462.0, power=0.88, zoom=1.18, n_coil_override=3, n_rec_override=4)

    # 3. e^(iπ) heavy counter -> Astrolabe braced parry-slide with heel sparks!
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=458.0, power=0.96, zoom=1.12)

    # 4. Agile chase across stage + dramatic high mid-air clash + dynamic pushback!
    sc.add_euler_tail_hop_retreat(12, euler_to_x=ex + 55.0, hero_advance_to_x=hx + 80.0, zoom=1.06)
    hx, ex = sc.add_duel_exchange("aerial_clash", clash_y=414.0, power=1.0, zoom=1.14)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=452.0, power=0.96, zoom=1.14, n_rec_override=5)

    # 5. Live algebraic tail-number morph (~00:03.7..00:05.5): e^(iπ) springs on big `3` -> pops `1` -> rebounds on `2`!
    hx, ex = sc.add_euler_number_morph_hop(
        euler_to_x=ex + 55.0,
        hero_advance_to_x=hx + 78.0,
        from_digit="3",
        to_digit="2",
        spawn_flying_one=True,
        zoom=1.06,
    )
    sc.add_duel_exchange("rising_uppercut", clash_y=432.0, power=0.95, zoom=1.16, euler_tail_glyph="2")
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=456.0, power=0.98, zoom=1.12, euler_tail_glyph="2", n_rec_override=5)

    # 6. Signature AvM climax (~00:05.8..00:07.7): catch `+1` -> DUAL-WIELD `+1` & `+1` -> FUSE `+2` -> Heavy Cleave (giant `1`!)
    hx, ex = sc.add_dual_catch_and_plus2_cleave(clash_y=446.0, zoom=1.12, keep_plus2=True)

    # 7. Taut finishing guard holding forged `+2` Greatsword proudly forward-up to exact 192 frames (8.000 s @ 24 FPS)
    rem = 192 - sc.n_frames
    if rem > 0:
        sc.add_guard_beat(rem, hero_x=hx, euler_x=ex, hero_sword_ang=-0.92, zoom=1.05, sword_kind="+2")

    frames = sc.finalize_frames()[:192]
    return sc, frames


def build_side_by_side(our_mp4: Path, out_cmp_mp4: Path) -> None:
    if not REF_MP4.exists():
        return
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-ss", "285.5", "-t", "8.0", "-i", str(REF_MP4),
        "-i", str(our_mp4),
        "-filter_complex",
        "[0:v]fps=24,scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='ORIGINAL Animation vs. Math (04\\:45.5 - 04\\:53.5)':x=14:y=6:fontsize=17:fontcolor=0xF5D996[left];"
        "[1:v]scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='OURS avm_cairo_studio v2 (Typo +1/+2, 3->2 Morph, Continuous IK)':x=14:y=6:fontsize=17:fontcolor=0xA6F5C4[right];"
        "[left][right]hstack=inputs=2[v]",
        "-map", "[v]", "-map", "1:a:0",
        "-c:v", "libx264", "-crf", "17", "-preset", "fast", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "192k", "-shortest",
        str(out_cmp_mp4),
    ]
    subprocess.run(cmd, check=True)


def main() -> int:
    sc, frames = build_spike_duel_8s("astrolabe")
    audit = audit_timeline(frames, sc.clash_log)
    print("=== SPIKE 8S FLUIDITY AUDIT ===")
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
