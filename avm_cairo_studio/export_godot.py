"""export_godot.py — Engine-Agnostic Baked 24 FPS Timeline Exporter for Projet X (Godot 4.7).

Saves resolved frame-by-frame joint trajectories, sword kinematics, Euler Bezier parameters,
camera curves, and audio cues into a lightweight JSON file so Projet X can replay any
avm_cairo_studio sequence in real time later with zero rewrite.
"""
from __future__ import annotations

import json
from pathlib import Path
from typing import Any

from .cairo_renderer import FrameState


def export_baked_timeline_json(
    frames: list[FrameState],
    audio_cues: list[dict[str, Any]],
    out_json: Path,
    fps: int = 24,
) -> dict[str, Any]:
    baked_frames: list[dict[str, Any]] = []
    for st in frames:
        entry: dict[str, Any] = {
            "f": st.frame_idx,
            "cam": [round(st.cam_pos[0], 2), round(st.cam_pos[1], 2), round(st.cam_zoom, 4)],
        }
        if st.hero is not None:
            entry["hero"] = {
                "joints": {k: [round(v[0], 2), round(v[1], 2)] for k, v in st.hero.joints.items()},
                "head_tilt": round(st.hero.head_tilt, 3),
                "facing": st.hero.facing,
                "hitstop": st.hero.is_hitstop,
            }
        if st.sword is not None and st.sword.active:
            entry["sword"] = {
                "kind": st.sword.kind,
                "hilt": [round(st.sword.hilt[0], 2), round(st.sword.hilt[1], 2)],
                "angle": round(st.sword.angle, 4),
                "smear": st.sword.smear_active,
            }
        if st.offhand_sword is not None and st.offhand_sword.active:
            entry["offhand_sword"] = {
                "kind": st.offhand_sword.kind,
                "hilt": [round(st.offhand_sword.hilt[0], 2), round(st.offhand_sword.hilt[1], 2)],
                "angle": round(st.offhand_sword.angle, 4),
                "smear": st.offhand_sword.smear_active,
            }
        if st.bow_2x2 is not None and st.bow_2x2.active:
            entry["bow_2x2"] = {
                "grip": [round(st.bow_2x2.grip_pos[0], 2), round(st.bow_2x2.grip_pos[1], 2)],
                "aim": round(st.bow_2x2.aim_angle, 4),
                "draw_pull": round(st.bow_2x2.draw_pull, 2),
            }
        if st.euler is not None and st.euler.alpha > 0.01:
            entry["euler"] = {
                "pos": [round(st.euler.pos[0], 2), round(st.euler.pos[1], 2)],
                "squash": [round(st.euler.squash_x, 3), round(st.euler.squash_y, 3)],
                "lean": round(st.euler.lean_rad, 3),
                "whip": round(st.euler.whip_bend, 3),
                "body_rot": round(st.euler.body_rot, 3),
                "w_leg": round(st.euler.w_leg, 3),
                "w_arm": round(st.euler.w_arm, 3),
                "tail_glyph": st.euler.tail_glyph,
                "tail_squash": round(st.euler.tail_squash, 3),
                "blade_kind": st.euler.blade_kind,
                "blade_angle": round(st.euler.blade_angle, 4),
                "blade_active": round(st.euler.blade_active, 3),
                "crown": [round(st.euler.crown_pos[0], 2), round(st.euler.crown_pos[1], 2)],
            }
        if st.hero_gear is not None and st.hero_gear.active:
            entry["hero_gear"] = {
                "kind": st.hero_gear.kind,
                "held": st.hero_gear.held,
                "pos": [round(st.hero_gear.pos[0], 2), round(st.hero_gear.pos[1], 2)],
                "angle": round(st.hero_gear.angle, 4),
                "pump_offset": round(st.hero_gear.pump_offset, 2),
            }
        if st.titan_boss is not None and st.titan_boss.active:
            entry["titan_boss"] = {
                "phase": st.titan_boss.phase,
                "morph_u": round(st.titan_boss.morph_u, 3),
                "pelvis_lean_px": round(st.titan_boss.pelvis_lean_px, 2),
                "crown_center": [round(st.titan_boss.crown_center[0], 2), round(st.titan_boss.crown_center[1], 2)],
                "wrist_L": [round(st.titan_boss.wrist_L[0], 2), round(st.titan_boss.wrist_L[1], 2)],
                "wrist_R": [round(st.titan_boss.wrist_R[0], 2), round(st.titan_boss.wrist_R[1], 2)],
                "staff_active": st.titan_boss.staff_active,
                "staff_center": [round(st.titan_boss.staff_center[0], 2), round(st.titan_boss.staff_center[1], 2)],
                "staff_angle": round(st.titan_boss.staff_angle, 4),
            }
        if st.zero_glyphs:
            entry["zero_glyphs"] = [
                {"glyph": z["glyph"], "pos": [round(z["pos"][0], 1), round(z["pos"][1], 1)], "alpha": round(z["alpha"], 3)}
                for z in st.zero_glyphs
            ]
        baked_frames.append(entry)

    payload = {
        "format": "avm_cairo_baked_timeline_v3",
        "fps": fps,
        "frame_count": len(baked_frames),
        "audio_cues": audio_cues,
        "frames": baked_frames,
    }
    out_json.parent.mkdir(parents=True, exist_ok=True)
    out_json.write_text(json.dumps(payload, separators=(",", ":")), encoding="utf-8")
    return {
        "ok": True,
        "out_json": str(out_json),
        "frames": len(baked_frames),
        "size_kb": round(out_json.stat().st_size / 1024.0, 1),
    }
