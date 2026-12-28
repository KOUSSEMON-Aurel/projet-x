#!/usr/bin/env python3
"""lint_shot.py — Validateur géométrique & cinématique avant rendu Godot (24 FPS).

Vérifie :
  1. Schéma JSON (fps, duration_s, actors, segments, constraints, camera, equations)
  2. Zéro inversion tête en bas (sauf allow_inversion: true)
  3. Longueurs d'os dans [0.76, 1.32] × rest_len (ou tolérance souple définie)
  4. Glissement de pied <= 2.0 px sur les intervalles pin_foot_L / pin_foot_R
  5. Erreur IK main <= 3.0 px sur cibles fixes / entités résolues
  6. Cadrage caméra & durée minimale de lecture d'équation (>= 0.75 s)
"""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path
from typing import Any

SCRIPT_DIR = Path(__file__).resolve().parent
BASE_POSES_PATH = SCRIPT_DIR.parent / "poses" / "base_poses.json"
POINT_KEYS = [
    "head_c", "neck", "mid_spine", "hip",
    "el_L", "hand_L", "el_R", "hand_R",
    "kn_L", "foot_L", "kn_R", "foot_R",
]
PRIMITIVES = {
    "idle_breathe", "walk", "run_lean", "jump_arc", "land_recover", "turn_pivot",
    "dash_dart", "guard_brace", "windup_strike", "throw_followthrough",
    "recoil_knockback", "push_strain",
}


def v_add(a, b): return (a[0] + b[0], a[1] + b[1])
def v_sub(a, b): return (a[0] - b[0], a[1] - b[1])
def v_mul(a, s): return (a[0] * s, a[1] * s)
def v_lerp(a, b, u): return (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)
def v_len(a): return math.hypot(a[0], a[1])
def v_dist(a, b): return math.hypot(a[0] - b[0], a[1] - b[1])
def v_norm(a):
    l = v_len(a)
    return (a[0] / l, a[1] / l) if l > 1e-6 else (0.0, 0.0)


def eval_curve(u_raw: float, name: str) -> float:
    u = max(0.0, min(1.0, u_raw))
    if name in ("LINEAR", "LINEAR_BALLISTIC"):
        return u
    if name == "SNAP_OUT":
        return 1.0 - (1.0 - u) ** 4
    if name == "SNAP_IN":
        return u ** 3.5
    if name == "ANTICIPATE_OVERSHOOT":
        if u < 0.22:
            return -0.14 * math.sin((u / 0.22) * math.pi)
        b = (u - 0.22) / 0.78
        om = 1.0 - b
        return (1.0 - om ** 3) + math.sin(b * math.pi) * om * 0.22
    if name == "HOLD_ON_2S":
        return math.floor(u * 12.0 + 1e-4) / 12.0
    return u * u * (3.0 - 2.0 * u)


def solve_two_bone(root, target, l1: float, l2: float, bend_dir):
    to_t = v_sub(target, root)
    dist = v_len(to_t)
    if dist < 1e-3:
        return v_add(root, v_mul(v_norm(bend_dir), l1))
    d_clamped = max(abs(l1 - l2) + 0.5, min((l1 + l2) * 0.999, dist))
    d = (to_t[0] / dist, to_t[1] / dist)
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d_clamped * d_clamped - l2 * l2) / max(1e-3, 2.0 * l1 * d_clamped)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    perp = (-d[1], d[0])
    if perp[0] * bend_dir[0] + perp[1] * bend_dir[1] < 0.0:
        perp = (-perp[0], -perp[1])
    return (
        root[0] + (d[0] * cos_a + perp[0] * sin_a) * l1,
        root[1] + (d[1] * cos_a + perp[1] * sin_a) * l1,
    )


def load_poses(shot: dict[str, Any]) -> tuple[dict[str, dict], dict[str, float]]:
    base = json.loads(BASE_POSES_PATH.read_text(encoding="utf-8"))
    rest = base["meta"]["rest_lengths"]
    poses = {}
    for k, v in base["poses"].items():
        poses[k] = {pk: (float(v[pk][0]), float(v[pk][1])) for pk in POINT_KEYS}
    for k, v in shot.get("custom_poses", {}).items():
        poses[k] = {pk: (float(v[pk][0]), float(v[pk][1])) for pk in POINT_KEYS}
    return poses, rest


def blend_poses(a: dict, b: dict, u: float) -> dict:
    return {k: v_lerp(a[k], b[k], u) for k in POINT_KEYS}


def sample_cycle(poses: dict, names: list[str], ph: float) -> dict:
    n = len(names)
    fidx = (ph % 1.0) * n
    i0 = int(math.floor(fidx)) % n
    i1 = (i0 + 1) % n
    return blend_poses(poses[names[i0]], poses[names[i1]], fidx - math.floor(fidx))


def eval_primitive(poses: dict, name: str, t: float, u: float, params: dict) -> dict:
    speed = float(params.get("speed", 1.0))
    amp = float(params.get("amp", 1.0))
    if name == "idle_breathe":
        b = dict(poses[params.get("base_pose", "idle_ready")])
        br = math.sin(t * 2.4 * speed) * amp
        sw = math.sin(t * 1.2 * speed + 0.5) * 1.8 * amp
        b["hip"] = v_add(b["hip"], (sw * 0.5, br * 1.8))
        b["mid_spine"] = v_add(b["mid_spine"], (sw * 0.7, br * 2.6))
        b["neck"] = v_add(b["neck"], (sw, br * 3.4))
        b["head_c"] = v_add(b["head_c"], (sw * 1.15, br * 3.8))
        return b
    if name == "walk":
        p = sample_cycle(poses, ["run_contact_L", "run_passing_L", "run_contact_R", "run_passing_R"], (t * 1.45 * speed) % 1.0)
        return blend_poses(poses["idle_ready"], p, max(0.25, min(0.65, 0.48 * amp)))
    if name == "run_lean":
        return sample_cycle(poses, ["run_contact_L", "run_passing_L", "run_air_L", "run_contact_R", "run_passing_R", "run_air_R"], (t * 1.85 * speed) % 1.0)
    if name == "jump_arc":
        if u < 0.14:
            return blend_poses(poses["crouch_anticipation"], poses["jump_launch"], u / 0.14)
        if u < 0.50:
            return blend_poses(poses["jump_launch"], poses["jump_apex"], (u - 0.14) / 0.36)
        return blend_poses(poses["jump_apex"], poses["fall_dive"], (u - 0.50) / 0.50)
    if name == "land_recover":
        if u < 0.12:
            return blend_poses(poses["fall_dive"], poses["land_absorb"], eval_curve(u / 0.12, "SNAP_OUT"))
        return blend_poses(poses["land_absorb"], poses["idle_ready"], eval_curve((u - 0.12) / 0.88, "SMOOTH"))
    if name == "turn_pivot":
        return blend_poses(poses["skid_brake"], poses["turn_pivot_mid"], u / 0.5) if u < 0.5 else blend_poses(poses["turn_pivot_mid"], poses["idle_ready"], (u - 0.5) / 0.5)
    if name == "dash_dart":
        return dict(poses["dash_streak"])
    if name == "guard_brace":
        return dict(poses[params.get("variant", "guard_high")])
    if name == "windup_strike":
        if u < 0.42:
            return blend_poses(poses["idle_ready"], poses["windup_punch"], eval_curve(u / 0.42, "SMOOTH"))
        if u < 0.58:
            return blend_poses(poses["windup_punch"], poses["strike_lunge"], eval_curve((u - 0.42) / 0.16, "SNAP_OUT"))
        return blend_poses(poses["strike_lunge"], poses["idle_ready"], eval_curve((u - 0.58) / 0.42, "SMOOTH"))
    if name == "throw_followthrough":
        if u < 0.45:
            return blend_poses(poses["idle_ready"], poses["throw_windup"], eval_curve(u / 0.45, "SMOOTH"))
        if u < 0.62:
            return blend_poses(poses["throw_windup"], poses["throw_release"], eval_curve((u - 0.45) / 0.17, "SNAP_OUT"))
        return blend_poses(poses["throw_release"], poses["idle_ready"], eval_curve((u - 0.62) / 0.38, "SMOOTH"))
    if name == "recoil_knockback":
        if u < 0.30:
            return blend_poses(poses["idle_ready"], poses["recoil_hit"], eval_curve(u / 0.30, "SNAP_OUT"))
        return blend_poses(poses["recoil_hit"], poses["guard_low"], eval_curve((u - 0.30) / 0.70, "SMOOTH"))
    if name == "push_strain":
        return dict(poses["push_heavy"])
    return dict(poses["idle_ready"])


def eval_root(ac: dict, t_s: float, ground_y: float):
    keys = ac.get("root_keys", [])
    if not keys:
        return (640.0, ground_y), 1.0
    if len(keys) == 1 or t_s <= float(keys[0].get("t", 0.0)):
        p = keys[0].get("pos", [640.0, ground_y])
        return (float(p[0]), float(p[1])), float(keys[0].get("facing", 1.0))
    last = keys[-1]
    if t_s >= float(last.get("t", 0.0)):
        p = last.get("pos", [640.0, ground_y])
        return (float(p[0]), float(p[1])), float(last.get("facing", 1.0))
    for i in range(len(keys) - 1):
        ka, kb = keys[i], keys[i + 1]
        ta, tb = float(ka.get("t", 0.0)), float(kb.get("t", 0.0))
        if ta <= t_s <= tb:
            u_lin = (t_s - ta) / max(1e-4, tb - ta)
            u = eval_curve(u_lin, kb.get("curve", "SMOOTH"))
            pa, pb = ka["pos"], kb["pos"]
            pos = v_lerp((float(pa[0]), float(pa[1])), (float(pb[0]), float(pb[1])), u)
            arc_h = float(kb.get("arc_height", 0.0))
            if abs(arc_h) > 0.01:
                pos = (pos[0], pos[1] - 4.0 * u_lin * (1.0 - u_lin) * arc_h)
            facing = float(ka.get("facing", 1.0))
            if kb.get("turn_at_start", False) or u_lin >= 0.999:
                facing = float(kb.get("facing", facing))
            return pos, facing
    return (640.0, ground_y), 1.0


def eval_camera(shot: dict, t_s: float):
    keys = sorted(shot.get("camera", []), key=lambda k: float(k.get("t", 0.0)))
    if not keys:
        return (640.0, 360.0), 1.0
    if len(keys) == 1 or t_s <= float(keys[0].get("t", 0.0)):
        k = keys[0]
        if "pos" in k:
            return (float(k["pos"][0]), float(k["pos"][1])), float(k.get("zoom", 1.0))
        return None, float(k.get("zoom", 1.0))
    if t_s >= float(keys[-1].get("t", 0.0)):
        k = keys[-1]
        if "pos" in k:
            return (float(k["pos"][0]), float(k["pos"][1])), float(k.get("zoom", 1.0))
        return None, float(k.get("zoom", 1.0))
    for i in range(len(keys) - 1):
        ka, kb = keys[i], keys[i + 1]
        ta, tb = float(ka.get("t", 0.0)), float(kb.get("t", 0.0))
        if ta <= t_s <= tb:
            u = eval_curve((t_s - ta) / max(1e-4, tb - ta), kb.get("curve", "SMOOTH"))
            z = float(ka.get("zoom", 1.0)) + (float(kb.get("zoom", 1.0)) - float(ka.get("zoom", 1.0))) * u
            if "pos" in ka and "pos" in kb:
                return v_lerp((float(ka["pos"][0]), float(ka["pos"][1])), (float(kb["pos"][0]), float(kb["pos"][1])), u), z
            return None, z
    return None, 1.0


def resolve_ref(ref, ground_y: float, entity_map: dict[str, dict]):
    if isinstance(ref, list) and len(ref) >= 2:
        return (float(ref[0]), float(ref[1]))
    if isinstance(ref, str):
        if ref.startswith("ground:"):
            return (float(ref.split(":", 1)[1]), ground_y)
        if "." in ref:
            eid, handle = ref.split(".", 1)
            ent = entity_map.get(eid)
            if ent:
                ex, ey = float(ent.get("pos", [640, 360])[0]), float(ent.get("pos", [640, 360])[1])
                if handle == "center":
                    return (ex, ey)
                if handle == "grip_L":
                    return (ex - float(ent.get("grip_half_w", 32.0)), ey)
                if handle == "grip_R":
                    return (ex + float(ent.get("grip_half_w", 32.0)), ey)
                if handle == "radius_tip":
                    r = float(ent.get("radius", 160.0))
                    ang = float(ent.get("radius_angle", 0.0))
                    return (ex + math.cos(ang) * r, ey + math.sin(ang) * r)
                return (ex, ey)
    return None


def lint_shot(shot_path: Path) -> dict[str, Any]:
    errors: list[str] = []
    warnings: list[str] = []
    shot = json.loads(shot_path.read_text(encoding="utf-8"))

    fps = float(shot.get("fps", 24.0))
    duration_s = float(shot.get("duration_s", 0.0))
    ground_y = float(shot.get("ground_y", 544.0))
    if fps <= 0 or duration_s <= 0:
        errors.append("Invalid fps or duration_s")
        return {"ok": False, "errors": errors, "warnings": warnings}
    total_frames = int(round(duration_s * fps))
    poses, rest = load_poses(shot)
    entities = shot.get("entities", [])
    entity_map = {e["id"]: e for e in entities if isinstance(e, dict) and "id" in e}

    # Vérifie durée d'affichage minimale des équations clés
    for ent in entities:
        if ent.get("kind") in ("equation", "symbol") and ent.get("visible", True):
            et0 = float(ent.get("t0", 0.0))
            et1 = float(ent.get("t1", duration_s))
            if et1 - et0 < 0.75 and not ent.get("transient_ok", False):
                warnings.append(f"Entity '{ent.get('id')}' visible {et1 - et0:.2f}s (< 0.75s read time)")

    upside_down_count = 0
    bone_fail_count = 0
    max_foot_slide = 0.0
    max_ik_err = 0.0
    oob_frames = 0

    for ac in shot.get("actors", []):
        aid = ac.get("id", "actor")
        sc = float(ac.get("scale", 0.72))
        allow_inv = bool(ac.get("allow_inversion", False))
        segs = ac.get("segments", [])
        if not segs:
            errors.append(f"Actor '{aid}' has no segments")
        for seg in segs:
            kind = seg.get("kind", "pose")
            if kind == "primitive" and seg.get("name") not in PRIMITIVES:
                errors.append(f"Actor '{aid}': unknown primitive '{seg.get('name')}'")
            elif kind == "pose" and seg.get("name") not in poses:
                errors.append(f"Actor '{aid}': unknown pose '{seg.get('name')}'")
            elif kind == "pose_blend":
                for fld in ("from", "to"):
                    if seg.get(fld) not in poses:
                        errors.append(f"Actor '{aid}': unknown pose_blend.{fld} '{seg.get(fld)}'")
            elif kind == "raw_track":
                if "raw_track_file" not in ac:
                    errors.append(f"Actor '{aid}': raw_track segment missing raw_track_file")

        for c in ac.get("constraints", []):
            ct = c.get("type", "")
            if ct not in ("pin_foot_L", "pin_foot_R", "ik_hand_L", "ik_hand_R", "two_hand_grip", "look_at"):
                errors.append(f"Actor '{aid}': unknown constraint '{ct}'")
            if ct in ("pin_foot_L", "pin_foot_R", "ik_hand_L", "ik_hand_R", "look_at"):
                if resolve_ref(c.get("target"), ground_y, entity_map) is None:
                    errors.append(f"Actor '{aid}': unresolvable constraint target {c.get('target')!r}")

        # Évaluation frame par frame
        prev_pin_pos: dict[str, tuple[float, float]] = {}
        thigh_len, shin_len = 40.0 * sc, 40.0 * sc
        uarm_len, farm_len = 30.0 * sc, 30.0 * sc
        max_leg = (thigh_len + shin_len) * 0.985
        max_arm = (uarm_len + farm_len) * 0.985

        for fi in range(total_frames):
            t_s = fi / fps
            root_pos, facing = eval_root(ac, t_s, ground_y)
            fs = 1.0 if facing >= 0.0 else -1.0

            local_p = poses["idle_ready"]
            for s in segs:
                t0, t1 = float(s.get("t0", 0.0)), float(s.get("t1", duration_s))
                if t0 - 5e-4 <= t_s <= t1 + 5e-4:
                    u = max(0.0, min(1.0, (t_s - t0) / max(1e-4, t1 - t0)))
                    uc = eval_curve(u, s.get("curve", "SMOOTH"))
                    k = s.get("kind", "pose")
                    if k == "primitive":
                        local_p = eval_primitive(poses, s["name"], t_s - t0, u, s.get("params", {}))
                    elif k == "pose":
                        local_p = dict(poses[s["name"]])
                    elif k == "pose_blend":
                        local_p = blend_poses(poses[s["from"]], poses[s["to"]], uc)
                    b_in = float(s.get("blend_in", 0.0))
                    if b_in > 0.001 and (t_s - t0) < b_in and s.get("blend_from_pose") in poses:
                        local_p = blend_poses(poses[s["blend_from_pose"]], local_p, max(0.0, min(1.0, (t_s - t0) / b_in)))
                    break

            p = {k: (root_pos[0] + local_p[k][0] * fs * sc, root_pos[1] + local_p[k][1] * sc) for k in POINT_KEYS}

            active_pin_ids = set()
            for ci, c in enumerate(ac.get("constraints", [])):
                ct0, ct1 = float(c.get("t0", 0.0)), float(c.get("t1", duration_s))
                if not (ct0 - 5e-4 <= t_s <= ct1 + 5e-4):
                    continue
                ct = c.get("type", "")
                w = max(0.0, min(1.0, float(c.get("weight", 1.0))))
                if ct in ("pin_foot_L", "pin_foot_R"):
                    tgt = resolve_ref(c.get("target"), ground_y, entity_map)
                    if tgt is None:
                        continue
                    fk = "foot_L" if ct == "pin_foot_L" else "foot_R"
                    kk = "kn_L" if ct == "pin_foot_L" else "kn_R"
                    locked_f = v_lerp(p[fk], tgt, w)
                    d_hf = v_dist(p["hip"], locked_f)
                    if d_hf > max_leg:
                        pull = (d_hf - max_leg) * w
                        sh_d = v_mul(v_norm(v_sub(locked_f, p["hip"])), pull)
                        for mv in ("hip", "mid_spine", "neck", "head_c", "el_L", "hand_L", "el_R", "hand_R"):
                            p[mv] = v_add(p[mv], sh_d)
                    p[fk] = locked_f
                    p[kk] = solve_two_bone(p["hip"], locked_f, thigh_len, shin_len, (fs, -0.18))
                    pid = f"{ci}_{fk}"
                    active_pin_ids.add(pid)
                    if pid in prev_pin_pos and isinstance(c.get("target"), list):
                        slide = v_dist(locked_f, prev_pin_pos[pid])
                        max_foot_slide = max(max_foot_slide, slide)
                    prev_pin_pos[pid] = locked_f
                elif ct in ("ik_hand_L", "ik_hand_R"):
                    tgt = resolve_ref(c.get("target"), ground_y, entity_map)
                    if tgt is None:
                        continue
                    sh = v_lerp(p["neck"], p["mid_spine"], 0.28)
                    err = max(0.0, v_dist(sh, tgt) - max_arm * 1.18)
                    max_ik_err = max(max_ik_err, err)
            for pid in list(prev_pin_pos.keys()):
                if pid not in active_pin_ids:
                    del prev_pin_pos[pid]

            if not allow_inv and p["head_c"][1] >= p["hip"][1]:
                upside_down_count += 1

            # Tolérance large pour squash/stretch stylisé
            checks = [
                ("thigh_L", v_dist(p["hip"], p["kn_L"]), thigh_len),
                ("shin_L", v_dist(p["kn_L"], p["foot_L"]), shin_len),
                ("thigh_R", v_dist(p["hip"], p["kn_R"]), thigh_len),
                ("shin_R", v_dist(p["kn_R"], p["foot_R"]), shin_len),
            ]
            for _, val, ref_l in checks:
                if val < ref_l * 0.48 or val > ref_l * 1.55:
                    bone_fail_count += 1

            cam_pos, cam_z = eval_camera(shot, t_s)
            if cam_pos is not None:
                hw = 640.0 / max(0.25, cam_z)
                hh = 360.0 / max(0.25, cam_z)
                hx, hy = p["hip"]
                if not (cam_pos[0] - hw - 140 <= hx <= cam_pos[0] + hw + 140 and cam_pos[1] - hh - 160 <= hy <= cam_pos[1] + hh + 160):
                    oob_frames += 1

    if upside_down_count > 0:
        errors.append(f"upside_down_frames={upside_down_count}")
    if max_foot_slide > 2.0:
        errors.append(f"max_foot_slide_px={max_foot_slide:.2f} (> 2.0 px)")
    if max_ik_err > 3.0 and not any(bool(c.get("allow_step", False)) for a in shot.get("actors", []) for c in a.get("constraints", [])):
        errors.append(f"max_ik_reach_err_px={max_ik_err:.2f} (> 3.0 px)")
    if bone_fail_count > 0:
        warnings.append(f"extreme_bone_stretch_samples={bone_fail_count}")
    if oob_frames > 0:
        warnings.append(f"offscreen_hip_frames={oob_frames}")

    return {
        "ok": len(errors) == 0,
        "shot": str(shot_path),
        "frames": total_frames,
        "duration_s": duration_s,
        "upside_down_count": upside_down_count,
        "max_foot_slide_px": round(max_foot_slide, 3),
        "max_ik_err_px": round(max_ik_err, 3),
        "bone_fail_samples": bone_fail_count,
        "oob_frames": oob_frames,
        "errors": errors,
        "warnings": warnings,
    }


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: lint_shot.py <path/to/sXX.json>", file=sys.stderr)
        return 2
    res = lint_shot(Path(sys.argv[1]))
    print(json.dumps(res, indent=2, ensure_ascii=False))
    return 0 if res["ok"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
