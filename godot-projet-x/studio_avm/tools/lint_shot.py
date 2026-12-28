#!/usr/bin/env python3
"""lint_shot.py v3 — Validateur synchronisé sur becker_clips.json (3,4 têtes Alan Becker)."""
from __future__ import annotations

import json
import math
import sys
from pathlib import Path
from typing import Any

SCRIPT_DIR = Path(__file__).resolve().parent
BASE_POSES_PATH = SCRIPT_DIR.parent / "poses" / "base_poses.json"
BECKER_CLIPS_PATH = SCRIPT_DIR.parent / "poses" / "becker_clips.json"

POINT_KEYS = [
    "head_c", "neck", "mid_spine", "hip",
    "el_L", "hand_L", "el_R", "hand_R",
    "kn_L", "foot_L", "kn_R", "foot_R",
]
LEGACY_ALIASES = {
    "dash_dart": "run_lean",
    "guard_brace": "sword_parry_slide",
    "windup_strike": "sword_slash_overhead",
    "throw_followthrough": "sword_counter_thrust",
    "recoil_knockback": "sword_parry_slide",
    "push_strain": "snap_lunge",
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


def lerp_angle(a: float, b: float, u: float) -> float:
    d = (b - a + math.pi) % (2.0 * math.pi) - math.pi
    return a + d * u


def lerp_bone(pa, ca, pb, cb, u: float):
    va, vb = v_sub(ca, pa), v_sub(cb, pb)
    la, lb = v_len(va), v_len(vb)
    if la < 0.5 or lb < 0.5:
        return v_lerp(va, vb, u)
    ang = lerp_angle(math.atan2(va[1], va[0]), math.atan2(vb[1], vb[0]), u)
    ln = la + (lb - la) * u
    return (math.cos(ang) * ln, math.sin(ang) * ln)


def blend_poses_fk(a: dict, b: dict, u: float) -> dict:
    u = max(0.0, min(1.0, u))
    hip = v_lerp(a["hip"], b["hip"], u)
    mid = v_add(hip, lerp_bone(a["hip"], a["mid_spine"], b["hip"], b["mid_spine"], u))
    nk = v_add(mid, lerp_bone(a["mid_spine"], a["neck"], b["mid_spine"], b["neck"], u))
    hc = v_add(nk, lerp_bone(a["neck"], a["head_c"], b["neck"], b["head_c"], u))
    sha = v_lerp(a["neck"], a["mid_spine"], 0.28)
    shb = v_lerp(b["neck"], b["mid_spine"], 0.28)
    sh = v_lerp(nk, mid, 0.28)
    el_l = v_add(sh, lerp_bone(sha, a["el_L"], shb, b["el_L"], u))
    hn_l = v_add(el_l, lerp_bone(a["el_L"], a["hand_L"], b["el_L"], b["hand_L"], u))
    el_r = v_add(sh, lerp_bone(sha, a["el_R"], shb, b["el_R"], u))
    hn_r = v_add(el_r, lerp_bone(a["el_R"], a["hand_R"], b["el_R"], b["hand_R"], u))
    kn_l = v_add(hip, lerp_bone(a["hip"], a["kn_L"], b["hip"], b["kn_L"], u))
    ft_l = v_add(kn_l, lerp_bone(a["kn_L"], a["foot_L"], b["kn_L"], b["foot_L"], u))
    kn_r = v_add(hip, lerp_bone(a["hip"], a["kn_R"], b["hip"], b["kn_R"], u))
    ft_r = v_add(kn_r, lerp_bone(a["kn_R"], a["foot_R"], b["kn_R"], b["foot_R"], u))
    return {
        "hip": hip, "mid_spine": mid, "neck": nk, "head_c": hc,
        "el_L": el_l, "hand_L": hn_l, "el_R": el_r, "hand_R": hn_r,
        "kn_L": kn_l, "foot_L": ft_l, "kn_R": kn_r, "foot_R": ft_r,
    }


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
    d_clamped = max(abs(l1 - l2) + 0.5, min((l1 + l2) * 0.998, dist))
    d = (to_t[0] / dist, to_t[1] / dist)
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d_clamped * d_clamped - l2 * l2) / max(1e-3, 2.0 * l1 * d_clamped)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    perp = (-d[1], d[0])
    if perp[0] * bend_dir[0] + perp[1] * bend_dir[1] < 0.0:
        perp = (-perp[0], -perp[1])
    return (root[0] + (d[0] * cos_a + perp[0] * sin_a) * l1, root[1] + (d[1] * cos_a + perp[1] * sin_a) * l1)


def load_bank(shot: dict[str, Any]):
    base = json.loads(BASE_POSES_PATH.read_text(encoding="utf-8"))
    poses = {k: {pk: (float(v[pk][0]), float(v[pk][1])) for pk in POINT_KEYS} for k, v in base["poses"].items()}
    for k, v in shot.get("custom_poses", {}).items():
        poses[k] = {pk: (float(v[pk][0]), float(v[pk][1])) for pk in POINT_KEYS}
    clips = {}
    if BECKER_CLIPS_PATH.exists():
        raw_c = json.loads(BECKER_CLIPS_PATH.read_text(encoding="utf-8")).get("clips", {})
        for cname, rc in raw_c.items():
            frs = [{pk: (float(f[pk][0]), float(f[pk][1])) for pk in POINT_KEYS} for f in rc.get("frames", [])]
            if frs:
                clips[cname] = {"loop": bool(rc.get("loop", False)), "fps": float(rc.get("fps", 24.0)), "cycle_dist": float(rc.get("cycle_dist", 0.0)), "frames": frs}
    return poses, clips


def eval_primitive(clips: dict, name: str, t: float, u: float, params: dict, dist_px: float):
    cname = LEGACY_ALIASES.get(name, name)
    c = clips[cname]
    frs = c["frames"]
    n = len(frs)
    if n == 1:
        return dict(frs[0])
    if c["loop"]:
        cd = c["cycle_dist"]
        ph = (dist_px / cd) if (cd > 1.0 and dist_px > 1.0) else ((t * float(params.get("speed", 1.0))) / max(0.2, n / c["fps"]))
        fidx = (ph % 1.0) * n
        i0 = int(math.floor(fidx)) % n
        i1 = (i0 + 1) % n
    else:
        fidx = max(0.0, min(1.0, u)) * (n - 1)
        i0 = min(n - 1, int(math.floor(fidx)))
        i1 = min(n - 1, i0 + 1)
    return blend_poses_fk(frs[i0], frs[i1], fidx - math.floor(fidx))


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
            pos = v_lerp((float(ka["pos"][0]), float(ka["pos"][1])), (float(kb["pos"][0]), float(kb["pos"][1])), u)
            arc_h = float(kb.get("arc_height", 0.0))
            if abs(arc_h) > 0.01:
                pos = (pos[0], pos[1] - 4.0 * u_lin * (1.0 - u_lin) * arc_h)
            facing = float(ka.get("facing", 1.0))
            if kb.get("turn_at_start", False) or u_lin >= 0.999:
                facing = float(kb.get("facing", facing))
            return pos, facing
    return (640.0, ground_y), 1.0


def resolve_ref(ref, ground_y: float, entity_map: dict):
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
                if ent.get("kind") == "math_weapon":
                    ang = math.radians(float(ent.get("angle_deg", -65.0)))
                    if handle == "grip_R":
                        return (ex + math.cos(ang) * 8.0, ey + math.sin(ang) * 8.0)
                    if handle == "grip_L":
                        return (ex - math.cos(ang) * 20.0, ey - math.sin(ang) * 20.0)
                if handle == "grip_L":
                    return (ex - float(ent.get("grip_half_w", 46.0)), ey)
                if handle == "grip_R":
                    return (ex + float(ent.get("grip_half_w", 46.0)), ey)
                return (ex, ey)
    return None


def lint_shot(shot_path: Path) -> dict[str, Any]:
    errors: list[str] = []
    warnings: list[str] = []
    shot = json.loads(shot_path.read_text(encoding="utf-8"))
    fps = float(shot.get("fps", 24.0))
    duration_s = float(shot.get("duration_s", 0.0))
    ground_y = float(shot.get("ground_y", 565.0))
    if fps <= 0 or duration_s <= 0:
        return {"ok": False, "errors": ["Invalid fps or duration_s"], "warnings": []}

    total_frames = int(round(duration_s * fps))
    poses, clips = load_bank(shot)
    entities = shot.get("entities", [])
    entity_map = {e["id"]: e for e in entities if isinstance(e, dict) and "id" in e}

    upside_down_count = 0
    max_foot_slide = 0.0
    max_ik_err = 0.0

    for ac in shot.get("actors", []):
        aid = ac.get("id", "actor")
        sc = float(ac.get("scale", 1.0))
        allow_inv = bool(ac.get("allow_inversion", False))
        segs = ac.get("segments", [])
        if not segs:
            errors.append(f"Actor '{aid}' has no segments")
        for seg in segs:
            k = seg.get("kind", "pose")
            if k == "primitive":
                nm = LEGACY_ALIASES.get(seg.get("name", ""), seg.get("name", ""))
                if nm not in clips:
                    errors.append(f"Actor '{aid}': unknown primitive '{seg.get('name')}'")
            elif k == "pose" and seg.get("name") not in poses:
                errors.append(f"Actor '{aid}': unknown pose '{seg.get('name')}'")
            elif k == "pose_blend":
                for fld in ("from", "to"):
                    if seg.get(fld) not in poses:
                        errors.append(f"Actor '{aid}': unknown pose_blend.{fld} '{seg.get(fld)}'")
        for c in ac.get("constraints", []):
            ct = c.get("type", "")
            if ct not in ("pin_foot_L", "pin_foot_R", "ik_hand_L", "ik_hand_R", "two_hand_grip", "look_at"):
                errors.append(f"Actor '{aid}': unknown constraint '{ct}'")
            elif ct in ("pin_foot_L", "pin_foot_R", "ik_hand_L", "ik_hand_R", "look_at"):
                if resolve_ref(c.get("target"), ground_y, entity_map) is None:
                    errors.append(f"Actor '{aid}': unresolvable constraint target {c.get('target')!r}")
            elif ct == "two_hand_grip":
                if resolve_ref(c.get("target_L"), ground_y, entity_map) is None or resolve_ref(c.get("target_R"), ground_y, entity_map) is None:
                    errors.append(f"Actor '{aid}': unresolvable two_hand_grip target")

        if errors:
            continue

        prev_pin_pos = {}
        prev_x = None
        dist_px = 0.0
        thigh_len, shin_len = 44.0 * sc, 44.0 * sc
        uarm_len, farm_len = 38.0 * sc, 38.0 * sc
        max_leg, max_arm = (thigh_len + shin_len) * 0.985, (uarm_len + farm_len) * 0.985

        for fi in range(total_frames):
            t_s = fi / fps
            root_pos, facing = eval_root(ac, t_s, ground_y)
            if prev_x is not None:
                dist_px += abs(root_pos[0] - prev_x)
            prev_x = root_pos[0]
            fs = 1.0 if facing >= 0.0 else -1.0

            lp = poses["idle_ready"]
            for s in segs:
                t0, t1 = float(s.get("t0", 0.0)), float(s.get("t1", duration_s))
                if t0 - 5e-4 <= t_s <= t1 + 5e-4:
                    u = max(0.0, min(1.0, (t_s - t0) / max(1e-4, t1 - t0)))
                    k = s.get("kind", "pose")
                    if k == "primitive":
                        lp = eval_primitive(clips, s["name"], t_s - t0, u, s.get("params", {}), dist_px)
                    elif k == "pose":
                        lp = dict(poses[s["name"]])
                    elif k == "pose_blend":
                        lp = blend_poses_fk(poses[s["from"]], poses[s["to"]], eval_curve(u, s.get("curve", "SMOOTH")))
                    break
            p = {k: (root_pos[0] + lp[k][0] * fs * sc, root_pos[1] + lp[k][1] * sc) for k in POINT_KEYS}
            active_pids = set()
            for ci, c in enumerate(ac.get("constraints", [])):
                if not (float(c.get("t0", 0.0)) - 5e-4 <= t_s <= float(c.get("t1", duration_s)) + 5e-4):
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
                        sh_d = v_mul(v_norm(v_sub(locked_f, p["hip"])), (d_hf - max_leg) * w)
                        for mv in ("hip", "mid_spine", "neck", "head_c", "el_L", "hand_L", "el_R", "hand_R"):
                            p[mv] = v_add(p[mv], sh_d)
                    p[fk] = locked_f
                    p[kk] = solve_two_bone(p["hip"], locked_f, thigh_len, shin_len, (fs, -0.18))
                    pid = f"{ci}_{fk}"
                    active_pids.add(pid)
                    if pid in prev_pin_pos and isinstance(c.get("target"), list):
                        max_foot_slide = max(max_foot_slide, v_dist(locked_f, prev_pin_pos[pid]))
                    prev_pin_pos[pid] = locked_f
            for pid in list(prev_pin_pos.keys()):
                if pid not in active_pids:
                    del prev_pin_pos[pid]
            if not allow_inv and p["head_c"][1] > p["hip"][1] + 18.0 * sc:
                upside_down_count += 1

    if upside_down_count > 0:
        errors.append(f"upside_down_frames={upside_down_count}")
    if max_foot_slide > 2.0:
        errors.append(f"max_foot_slide_px={max_foot_slide:.2f} (> 2.0 px)")

    return {
        "ok": len(errors) == 0,
        "shot": str(shot_path),
        "frames": total_frames,
        "becker_clips_loaded": len(clips),
        "upside_down_count": upside_down_count,
        "max_foot_slide_px": round(max_foot_slide, 3),
        "max_ik_err_px": round(max_ik_err, 3),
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
