#!/usr/bin/env python3
"""build_becker_clips.py — Extrait et régularise la banque v3 (proportions 3,4 têtes Alan Becker).

Lit en LECTURE SEULE :
  - godot-projet-x/cinema_avm/test1_rig_lab/tracks_pinned.json (calm, hard)
  - godot-projet-x/cinema_avm/test1_rig_lab/tracks_raw.json    (combat, duel)

Génère :
  - godot-projet-x/studio_avm/poses/becker_clips.json (17 clips Becker 24 FPS nettoyés)
  - godot-projet-x/studio_avm/poses/base_poses.json   (30 poses canoniques 3,4 têtes)

Proportions canoniques à scale=1.0 (racine (0,0) au sol sous le bassin, facing=+1) :
  head_r = 32.0, stroke_w = 13.2 (0.412 * head_r), hauteur debout ~218 px,
  torso = 68 (34+34), neck_to_head = 34, upper_arm = 38, forearm = 38, thigh = 44, shin = 44.
"""
from __future__ import annotations

import json
import math
from pathlib import Path
from typing import Any

import numpy as np
from scipy.signal import savgol_filter

STUDIO_DIR = Path(__file__).resolve().parent.parent
TEST1_DIR = STUDIO_DIR.parent / "cinema_avm" / "test1_rig_lab"
CLIPS_OUT = STUDIO_DIR / "poses" / "becker_clips.json"
POSES_OUT = STUDIO_DIR / "poses" / "base_poses.json"

POINT_KEYS = [
    "head_c", "neck", "mid_spine", "hip",
    "el_L", "hand_L", "el_R", "hand_R",
    "kn_L", "foot_L", "kn_R", "foot_R",
]

HEAD_R = 32.0
STROKE_W = 13.2
REST = {
    "spine_lo": 34.0,
    "spine_hi": 34.0,
    "neck_to_head": 34.0,
    "upper_arm": 38.0,
    "forearm": 38.0,
    "thigh": 44.0,
    "shin": 44.0,
    "head_r": HEAD_R,
    "stroke_w": STROKE_W,
}


def _v_sub(a, b): return (a[0] - b[0], a[1] - b[1])
def _v_add(a, b): return (a[0] + b[0], a[1] + b[1])
def _v_lerp(a, b, u): return (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)
def _v_len(a): return math.hypot(a[0], a[1])


def _clamp_bone(parent, child, rest_len: float, lo: float = 0.80, hi: float = 1.22):
    dx, dy = child[0] - parent[0], child[1] - parent[1]
    l = math.hypot(dx, dy)
    if l < 1e-4:
        return (parent[0], parent[1] + rest_len)
    nl = max(rest_len * lo, min(rest_len * hi, l))
    return (parent[0] + dx / l * nl, parent[1] + dy / l * nl)


def _regularize_frame(p: dict[str, tuple[float, float]], head_rx: float = HEAD_R, head_ry: float = HEAD_R, head_tilt: float = 0.0) -> dict[str, Any]:
    hip = p["hip"]
    mid = _clamp_bone(hip, p["mid_spine"], REST["spine_lo"], 0.84, 1.16)
    nk = _clamp_bone(mid, p["neck"], REST["spine_hi"], 0.84, 1.16)
    hc = _clamp_bone(nk, p["head_c"], REST["neck_to_head"], 0.90, 1.12)
    sh = _v_lerp(nk, mid, 0.28)
    el_l = _clamp_bone(sh, p["el_L"], REST["upper_arm"], 0.80, 1.20)
    hn_l = _clamp_bone(el_l, p["hand_L"], REST["forearm"], 0.80, 1.22)
    el_r = _clamp_bone(sh, p["el_R"], REST["upper_arm"], 0.80, 1.20)
    hn_r = _clamp_bone(el_r, p["hand_R"], REST["forearm"], 0.80, 1.22)
    kn_l = _clamp_bone(hip, p["kn_L"], REST["thigh"], 0.82, 1.18)
    ft_l = _clamp_bone(kn_l, p["foot_L"], REST["shin"], 0.82, 1.20)
    kn_r = _clamp_bone(hip, p["kn_R"], REST["thigh"], 0.82, 1.18)
    ft_r = _clamp_bone(kn_r, p["foot_R"], REST["shin"], 0.82, 1.20)
    return {
        "head_c": [round(hc[0], 2), round(hc[1], 2)],
        "neck": [round(nk[0], 2), round(nk[1], 2)],
        "mid_spine": [round(mid[0], 2), round(mid[1], 2)],
        "hip": [round(hip[0], 2), round(hip[1], 2)],
        "el_L": [round(el_l[0], 2), round(el_l[1], 2)],
        "hand_L": [round(hn_l[0], 2), round(hn_l[1], 2)],
        "el_R": [round(el_r[0], 2), round(el_r[1], 2)],
        "hand_R": [round(hn_r[0], 2), round(hn_r[1], 2)],
        "kn_L": [round(kn_l[0], 2), round(kn_l[1], 2)],
        "foot_L": [round(ft_l[0], 2), round(ft_l[1], 2)],
        "kn_R": [round(kn_r[0], 2), round(kn_r[1], 2)],
        "foot_R": [round(ft_r[0], 2), round(ft_r[1], 2)],
        "head_rx": round(max(HEAD_R * 0.88, min(HEAD_R * 1.12, head_rx)), 2),
        "head_ry": round(max(HEAD_R * 0.88, min(HEAD_R * 1.12, head_ry)), 2),
        "head_tilt": round(head_tilt, 3),
    }


def _extract_slice(track: list[dict], f0: int, f1: int, flip_x: bool = False, ground_ref: str = "slice_max", smooth_win: int = 5) -> list[dict]:
    sub = track[f0:f1 + 1]
    r_med = float(np.median([0.5 * (f["head_rx"] + f["head_ry"]) for f in sub]))
    sc = HEAD_R / max(8.0, r_med)
    # Sol de référence cohérent sur tout l'extrait (évite que la hauteur de saut soit écrasée!)
    if ground_ref == "slice_max":
        g_y = float(np.percentile([max(f["foot_L"][1], f["foot_R"][1]) for f in sub], 85))
    elif ground_ref == "bottom_any":
        g_y = float(np.percentile([max(f["foot_L"][1], f["foot_R"][1], f["hip"][1], f["hand_L"][1], f["hand_R"][1]) for f in sub], 90))
    else:
        g_y = float(np.median([max(f["foot_L"][1], f["foot_R"][1]) for f in sub]))

    pts_seq = {k: [] for k in POINT_KEYS}
    tilts = []
    for f in sub:
        cx = float(f["hip"][0])
        sx = -sc if flip_x else sc
        for k in POINT_KEYS:
            if k == "head_c":
                raw = (float(f["head_cx"]), float(f["head_cy"]))
            else:
                raw = (float(f[k][0]), float(f[k][1]))
            pts_seq[k].append([(raw[0] - cx) * sx, (raw[1] - g_y) * sc])
        tilts.append(float(f.get("head_tilt", 0.0)) * (-1.0 if flip_x else 1.0))

    n = len(sub)
    if smooth_win >= 5 and n >= smooth_win:
        w = smooth_win if smooth_win % 2 == 1 else smooth_win + 1
        w = min(w, n if n % 2 == 1 else n - 1)
        if w >= 5:
            for k in POINT_KEYS:
                arr = np.array(pts_seq[k], dtype=float)
                arr[:, 0] = savgol_filter(arr[:, 0], w, 2)
                arr[:, 1] = savgol_filter(arr[:, 1], w, 2)
                pts_seq[k] = arr.tolist()

    frames = []
    for i in range(n):
        p = {k: (pts_seq[k][i][0], pts_seq[k][i][1]) for k in POINT_KEYS}
        sp = _v_sub(p["neck"], p["hip"])
        tilt = max(-0.55, min(0.55, math.atan2(sp[0], max(8.0, -sp[1])) * 0.5))
        frames.append(_regularize_frame(p, HEAD_R, HEAD_R, tilt))
    return frames


def _solve_2b(root, target, l1, l2, bend):
    dx, dy = target[0] - root[0], target[1] - root[1]
    d = math.hypot(dx, dy)
    if d < 1e-3:
        return (root[0] + bend[0] * l1, root[1] + bend[1] * l1)
    dc = max(abs(l1 - l2) + 0.5, min((l1 + l2) * 0.998, d))
    ux, uy = dx / d, dy / d
    ca = max(-1.0, min(1.0, (l1 * l1 + dc * dc - l2 * l2) / (2.0 * l1 * dc)))
    sa = math.sqrt(max(0.0, 1.0 - ca * ca))
    px, py = -uy, ux
    if px * bend[0] + py * bend[1] < 0:
        px, py = -px, -py
    return (root[0] + (ux * ca + px * sa) * l1, root[1] + (uy * ca + py * sa) * l1)


def _make_pose(hip, lean_deg, hand_l, hand_r, foot_l, foot_r, el_pole_l=(-0.7, 0.7), el_pole_r=(-0.5, 0.85), kn_pole=(1.0, -0.15), head_extra=(0.0, 0.0), hrx=HEAD_R, hry=HEAD_R):
    rad = math.radians(lean_deg)
    dx, dy = math.sin(rad), -math.cos(rad)
    mid = (hip[0] + dx * 34.0, hip[1] + dy * 34.0)
    nk = (mid[0] + dx * 34.0, mid[1] + dy * 34.0)
    hc = (nk[0] + dx * 34.0 + head_extra[0], nk[1] + dy * 34.0 + head_extra[1])
    sh = _v_lerp(nk, mid, 0.28)
    el_l = _solve_2b(sh, hand_l, REST["upper_arm"], REST["forearm"], el_pole_l)
    el_r = _solve_2b(sh, hand_r, REST["upper_arm"], REST["forearm"], el_pole_r)
    kn_l = _solve_2b(hip, foot_l, REST["thigh"], REST["shin"], kn_pole)
    kn_r = _solve_2b(hip, foot_r, REST["thigh"], REST["shin"], kn_pole)
    return _regularize_frame({
        "head_c": hc, "neck": nk, "mid_spine": mid, "hip": hip,
        "el_L": el_l, "hand_L": hand_l, "el_R": el_r, "hand_R": hand_r,
        "kn_L": kn_l, "foot_L": foot_l, "kn_R": kn_r, "foot_R": foot_r,
    }, hrx, hry, rad * 0.45)


def _synth_loco_cycle(n_frames: int, is_run: bool) -> list[dict]:
    """Cycle de marche / sprint 3,4 têtes Alan Becker ultra-fluide (vrai arc de pied asymétrique)."""
    frames = []
    for i in range(n_frames):
        ph = i / float(n_frames)
        th = ph * math.tau
        if is_run:
            # Sprint Becker (inspiré de hard f=102..119) : forte inclinaison + vraie phase aérienne
            lean = 32.0 + 4.0 * math.sin(th * 2.0)
            bob = -7.0 * abs(math.sin(th)) + 5.0 * math.cos(th * 2.0)
            hip = (0.0, -78.0 + bob)
            def foot_pos(p_off):
                u = (ph + p_off) % 1.0
                if u < 0.44:
                    # Poussée ferme au sol
                    s = u / 0.44
                    return (48.0 - 104.0 * s, 0.0)
                # Fouetté aérien haut vers l'avant
                s = (u - 0.44) / 0.56
                x = -56.0 + 104.0 * (0.5 - 0.5 * math.cos(s * math.pi))
                y = -46.0 * math.sin(s * math.pi) ** 0.85
                return (x, y)
            fl, fr = foot_pos(0.0), foot_pos(0.5)
            # Bras amples en contre-balancier
            sw_r = math.sin(th)
            sw_l = -sw_r
            hl = (10.0 + sw_l * 52.0, -104.0 - abs(sw_l) * 14.0 + sw_l * 10.0)
            hr = (14.0 + sw_r * 52.0, -104.0 - abs(sw_r) * 14.0 + sw_r * 10.0)
            frames.append(_make_pose(hip, lean, hl, hr, fl, fr))
        else:
            # Marche fluide Becker (3,4 têtes, appui posé + léger rebond)
            lean = 8.0 + 2.0 * math.sin(th * 2.0)
            bob = -4.5 * abs(math.sin(th))
            hip = (0.0, -84.0 + bob)
            def wfoot(p_off):
                u = (ph + p_off) % 1.0
                if u < 0.55:
                    s = u / 0.55
                    return (32.0 - 64.0 * s, 0.0)
                s = (u - 0.55) / 0.45
                return (-32.0 + 64.0 * (0.5 - 0.5 * math.cos(s * math.pi)), -18.0 * math.sin(s * math.pi))
            fl, fr = wfoot(0.0), wfoot(0.5)
            sw = math.sin(th)
            hl = (-sw * 28.0, -82.0 - abs(sw) * 5.0)
            hr = (sw * 28.0, -82.0 - abs(sw) * 5.0)
            frames.append(_make_pose(hip, lean, hl, hr, fl, fr))
    return frames


def _synth_jump_arc() -> list[dict]:
    frames = []
    for i in range(20):
        u = i / 19.0
        if u < 0.16:
            s = u / 0.16
            hip = (-4.0 * s, -84.0 + 24.0 * s)
            frames.append(_make_pose(hip, 16.0 * s, (-24, -70), (24, -72), (-22, 0), (22, 0)))
        elif u < 0.52:
            s = (u - 0.16) / 0.36
            frames.append(_make_pose((0, -88 + 8 * s), 22.0, (-34, -120 - 15 * s), (44, -158 + 20 * s), (-36 + 22 * s, -16 - 14 * s), (36, -34 - 12 * s)))
        else:
            s = (u - 0.52) / 0.48
            frames.append(_make_pose((0, -80 + 4 * s), 18.0 - 6.0 * s, (-42, -138), (38, -138), (-14, -22 + 18 * s), (26, -26 + 22 * s)))
    return frames


def _synth_land_recover() -> list[dict]:
    frames = []
    for i in range(12):
        u = i / 11.0
        dip = math.sin(min(1.0, u / 0.45) * math.pi * 0.5) if u < 0.45 else math.cos((u - 0.45) / 0.55 * math.pi * 0.5)
        hip = (-6.0 * dip, -84.0 + 30.0 * dip)
        frames.append(_make_pose(hip, 22.0 * dip + 4.0, (-32 * dip - 14, -76 + 28 * dip), (36 * dip + 20, -76 + 28 * dip), (-26, 0), (28, 0)))
    return frames


def _synth_hands_hips() -> list[dict]:
    """Pose fière Alan Becker mains sur les hanches (colonne droite, coudes nets, respiration douce)."""
    frames = []
    for i in range(28):
        th = (i / 28.0) * math.tau
        br = math.sin(th)
        hip = (0.0, -86.0 - 2.0 * br)
        lean = 4.0 + 1.0 * br
        frames.append(_make_pose(
            hip, lean,
            hand_l=(-18.0, -82.0 - 1.5 * br),
            hand_r=(18.0, -82.0 - 1.5 * br),
            foot_l=(-24.0, 0.0),
            foot_r=(24.0, 0.0),
            el_pole_l=(-1.0, 0.05),
            el_pole_r=(1.0, 0.05),
            kn_pole=(1.0, -0.10),
        ))
    return frames


def _synth_turn_pivot() -> list[dict]:
    frames = []
    for i in range(10):
        u = i / 9.0
        mid = math.sin(u * math.pi)
        frames.append(_make_pose((0, -82 + 12 * mid), 10.0 * (1.0 - 2.0 * u), (-20, -82), (24, -84), (-18 + 12 * mid, 0), (22 - 12 * mid, 0)))
    return frames


def build_base_poses(clips: dict[str, dict]) -> dict[str, dict]:
    """30 poses canoniques 3,4 têtes synchronisées avec becker_clips.json."""
    poses = {
        "idle_ready": _make_pose((0, -84), 4.0, (-18, -76), (22, -78), (-20, 0), (20, 0)),
        "idle_curious": _make_pose((0, -84), 12.0, (-18, -82), (42, -134), (-18, 0), (20, 0)),
        "idle_confident": clips["hands_hips"]["frames"][len(clips["hands_hips"]["frames"]) // 2],
        "think_chin": clips["think_chin"]["frames"][len(clips["think_chin"]["frames"]) // 2],
        "crouch_anticipation": _make_pose((-6, -58), 22.0, (-36, -54), (36, -56), (-28, 0), (28, 0)),
        "run_contact_L": clips["run_lean"]["frames"][0],
        "run_passing_L": clips["run_lean"]["frames"][3],
        "run_air_L": clips["run_lean"]["frames"][6],
        "run_contact_R": clips["run_lean"]["frames"][8],
        "run_passing_R": clips["run_lean"]["frames"][11],
        "run_air_R": clips["run_lean"]["frames"][14],
        "skid_brake": _make_pose((-6, -68), -22.0, (-56, -78), (34, -86), (-22, 0), (54, 0)),
        "turn_pivot_mid": clips["turn_pivot"]["frames"][5],
        "jump_launch": clips["jump_arc"]["frames"][4],
        "jump_apex": clips["jump_arc"]["frames"][10],
        "fall_dive": clips["jump_arc"]["frames"][17],
        "land_absorb": clips["land_recover"]["frames"][4],
        "dash_streak": _make_pose((0, -72), 48.0, (-36, -92), (-18, -68), (-68, -42), (10, -18)),
        "guard_high": _make_pose((-4, -80), -4.0, (28, -148), (34, -142), (-30, 0), (34, 0)),
        "guard_low": clips["sword_parry_slide"]["frames"][8],
        "windup_punch": _make_pose((-6, -78), -14.0, (42, -126), (-52, -108), (36, 0), (-36, 0)),
        "strike_lunge": _make_pose((6, -68), 34.0, (-36, -86), (92, -124), (-52, 0), (48, 0)),
        "uppercut_slash": _make_pose((0, -84), 8.0, (-32, -88), (44, -192), (-30, 0), (34, 0)),
        "kick_high": _make_pose((0, -82), -20.0, (-48, -94), (24, -86), (-4, 0), (78, -118)),
        "throw_windup": _make_pose((-6, -78), -18.0, (44, -128), (-64, -152), (36, 0), (-36, 0)),
        "throw_release": _make_pose((6, -72), 30.0, (-34, -86), (86, -150), (-46, 0), (48, 0)),
        "recoil_hit": _make_pose((-4, -78), -28.0, (22, -144), (34, -132), (-22, 0), (26, 0)),
        "push_heavy": _make_pose((4, -72), 34.0, (74, -122), (82, -114), (-58, 0), (20, 0)),
        "reach_forward": _make_pose((2, -82), 14.0, (-18, -80), (78, -134), (-22, 0), (26, 0)),
        "celebrate_eureka": _make_pose((0, -86), 0.0, (-36, -188), (36, -188), (-20, 0), (20, 0)),
        "sword_ready": clips["sword_ready"]["frames"][4],
        "sword_overhead": clips["sword_slash_overhead"]["frames"][6],
        "sword_cleave": clips["sword_slash_overhead"]["frames"][-3],
        "prone_flat": clips["knockdown_prone_rise"]["frames"][4],
    }
    return poses


def main() -> int:
    pin = json.loads((TEST1_DIR / "tracks_pinned.json").read_text(encoding="utf-8"))
    raw = json.loads((TEST1_DIR / "tracks_raw.json").read_text(encoding="utf-8"))

    calm = pin["calm"]
    hard = pin["hard"]
    duel = raw["duel"]
    combat = raw["combat"]

    clips: dict[str, dict[str, Any]] = {
        "idle_breathe": {"loop": True, "fps": 24, "frames": _extract_slice(calm, 36, 62, flip_x=False, smooth_win=7)},
        "think_chin": {"loop": True, "fps": 24, "frames": _extract_slice(calm, 98, 119, flip_x=True, smooth_win=7)},
        "hands_hips": {"loop": True, "fps": 24, "frames": _synth_hands_hips()},
        "reach_tap": {"loop": False, "fps": 24, "frames": _extract_slice(calm, 56, 76, flip_x=False, smooth_win=5)},
        "snap_lunge": {"loop": False, "fps": 24, "frames": _extract_slice(calm, 76, 94, flip_x=False, smooth_win=5)},
        "walk": {"loop": True, "fps": 24, "cycle_dist": 190.0, "frames": _synth_loco_cycle(24, is_run=False)},
        "run_lean": {"loop": True, "fps": 24, "cycle_dist": 310.0, "frames": _synth_loco_cycle(16, is_run=True)},
        "jump_arc": {"loop": False, "fps": 24, "frames": _synth_jump_arc()},
        "land_recover": {"loop": False, "fps": 24, "frames": _synth_land_recover()},
        "turn_pivot": {"loop": False, "fps": 24, "frames": _synth_turn_pivot()},
        # Combat épée & chute/relevé directement issus du duel Alan Becker (duel f=000..119, orienté +1 droite!)
        "sword_ready": {"loop": False, "fps": 24, "frames": _extract_slice(duel, 0, 16, flip_x=True, smooth_win=5)},
        "sword_slash_overhead": {"loop": False, "fps": 24, "frames": _extract_slice(duel, 16, 34, flip_x=True, smooth_win=5)},
        "sword_spin_slash": {"loop": False, "fps": 24, "frames": _extract_slice(duel, 34, 49, flip_x=True, smooth_win=5)},
        "sword_parry_slide": {"loop": False, "fps": 24, "frames": _extract_slice(duel, 49, 78, flip_x=True, smooth_win=5)},
        "sword_counter_thrust": {"loop": False, "fps": 24, "frames": _extract_slice(duel, 82, 96, flip_x=True, smooth_win=5)},
        "knockdown_prone_rise": {"loop": False, "fps": 24, "allow_prone": True, "frames": _extract_slice(duel, 96, 119, flip_x=True, ground_ref="bottom_any", smooth_win=5)},
        "rapid_combo": {"loop": False, "fps": 24, "frames": _extract_slice(combat, 8, 44, flip_x=True, smooth_win=5)},
    }

    out_clips = {
        "meta": {"version": "3.0", "proportions": "3.4-head Alan Becker", "rest_lengths": REST},
        "clips": clips,
    }
    CLIPS_OUT.write_text(json.dumps(out_clips, separators=(",", ":")), encoding="utf-8")

    base_poses = {
        "meta": {"version": "3.0", "facing": 1, "units": "px at scale=1.0 (3.4-head Becker, head_r=32, stroke_w=13.2)", "rest_lengths": REST},
        "poses": build_base_poses(clips),
    }
    POSES_OUT.write_text(json.dumps(base_poses, indent=2), encoding="utf-8")

    # Vérification qualité de tous les clips générés
    for name, c in clips.items():
        frs = c["frames"]
        inv = sum(1 for f in frs if f["head_c"][1] > f["hip"][1] + 18.0)
        h_med = float(np.median([max(f["foot_L"][1], f["foot_R"][1]) - (f["head_c"][1] - HEAD_R) for f in frs]))
        print(f"clip {name:22s}: n={len(frs):2d} h_med={h_med:5.1f}px upside_down={inv}")
    print(f"Wrote {len(clips)} clips -> {CLIPS_OUT} ({CLIPS_OUT.stat().st_size // 1024} KB)")
    print(f"Wrote {len(base_poses['poses'])} poses -> {POSES_OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
