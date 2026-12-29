#!/usr/bin/env python3
"""spike_duel_8s.py — Jalon Bloquant 1: 8-second continuous single-take sword duel benchmark.

Renders:
  1. /home/aurel/GAME/captures-cairo-avm/spike_duel_8s.mp4 (192 frames @ 24 FPS, -16 LUFS audio)
  2. /home/aurel/GAME/captures-cairo-avm/spike_vs_original_8s.mp4 (Left: original 04:45.5-04:53.5, Right: ours)
Runs audit_fluidity.py and prints full quantitative metrics.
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

OUT_DIR = ROOT / "captures-cairo-avm"
REF_MP4 = ROOT / "ref" / "Animation_vs_Math.mp4"


def build_spike_duel_8s(hero_style: str = "astrolabe") -> tuple[SceneChoreographer, list]:
    sc = SceneChoreographer(ground_y=565.0, fps=24, hero_style=hero_style)
    sc.add_music(0.0, 8.2, "amb_duel_pulse.ogg", gain=0.28)

    # 1. Tense opening martial stance (10f)
    sc.add_guard_beat(10, hero_x=455.0, euler_x=790.0, zoom=1.08)

    # 2. Overhead cleave clash (14f)
    sc.add_duel_exchange("overhead_cleave", clash_y=432.0, power=0.92, zoom=1.16)

    # 3. Lightning feint thrust (11f)
    sc.add_duel_exchange("rapid_thrust", clash_y=446.0, power=0.86, zoom=1.20)

    # 4. e^(iπ) heavy slingshot chop -> Astrolabe braced parry-slide with heel sparks! (16f)
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=442.0, power=0.96, zoom=1.14)

    # 5. e^(iπ) bounces back playfully on uncurled tail while Astrolabe presses forward foot-locked!
    sc.add_euler_tail_hop_retreat(18, euler_to_x=ex + 75.0, hero_advance_to_x=hx + 95.0, zoom=1.06)

    # 6. Low crouch rising uppercut lifting e^(iπ)! (13f)
    sc.add_duel_exchange("rising_uppercut", clash_y=418.0, power=0.94, zoom=1.18)

    # 7. Duck under high sweep -> explosive spin counter blasting e^(iπ) back! (15f)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=438.0, power=1.0, zoom=1.18)

    # 8. Brief pressure advance + dramatic aerial mid-air clash! (15f)
    sc.add_euler_tail_hop_retreat(16, euler_to_x=ex - 40.0, hero_advance_to_x=hx + 65.0, zoom=1.08)
    sc.add_duel_exchange("aerial_clash", clash_y=410.0, power=1.0, zoom=1.16)

    # 9. Rapid finishing exchange: thrust + parry slide + overhead finale!
    sc.add_duel_exchange("rapid_thrust", clash_y=442.0, power=0.90, zoom=1.18)
    hx, ex = sc.add_duel_exchange("parry_slide", clash_y=440.0, power=0.96, zoom=1.12)
    hx, ex = sc.add_duel_exchange("duck_spin_counter", clash_y=432.0, power=1.0, zoom=1.16)
    hx, ex = sc.add_duel_exchange("rising_uppercut", clash_y=420.0, power=0.96, zoom=1.14)

    # Pad cleanly to EXACT 192 frames (8.000 s @ 24 FPS)
    rem = 192 - sc.n_frames
    if rem > 0:
        sc.add_guard_beat(rem, hero_x=hx, euler_x=ex, zoom=1.04)

    frames = sc.finalize_frames()[:192]
    return sc, frames


def build_side_by_side(our_mp4: Path, out_cmp_mp4: Path) -> None:
    if not REF_MP4.exists():
        return
    # Left = original Animation_vs_Math.mp4 04:45.5..04:53.5 (8.0s), Right = our spike_duel_8s.mp4
    cmd = [
        "ffmpeg", "-y", "-hide_banner", "-loglevel", "error",
        "-ss", "285.5", "-t", "8.0", "-i", str(REF_MP4),
        "-i", str(our_mp4),
        "-filter_complex",
        "[0:v]fps=24,scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='ORIGINAL Animation vs. Math (04\\:45.5 - 04\\:53.5)':x=14:y=6:fontsize=17:fontcolor=0xF5D996[left];"
        "[1:v]scale=960:540:flags=lanczos,drawbox=x=0:y=0:w=960:h=28:color=black@0.75:t=fill,"
        "drawtext=text='OURS avm_cairo_studio (Python Physics + Bezier e^(i pi) + PyCairo)':x=14:y=6:fontsize=17:fontcolor=0xA6F5C4[right];"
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
