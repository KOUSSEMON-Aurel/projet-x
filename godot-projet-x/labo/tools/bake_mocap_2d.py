#!/usr/bin/env python3
"""Cuiseur de Motion Capture 2D (BVH / .mocap3d.json -> hero_motion_clips.json).

100 % Python standard (zéro dépendance externe requise pour le bake).
Option `--preview chemin.png` (nécessite Pillow) pour générer une planche visuelle de contrôle.

Pipeline :
  1. Lit les fichiers `.bvh` (CMU Mocap, Mixamo, Rigify) et `.mocap3d.json` (exportés depuis
     `.fbx` / `.glb` via `godot --headless -s res://labo/tools/bake_mocap_glb.gd`).
  2. Calcule la cinématique directe 3D (FK) selon l'ordre exact des `CHANNELS` de chaque os.
  3. Projette sur le plan sagittal 2D (+X avant, +Y bas, convention Godot 2D) avec alignement
     automatique sur la direction de marche (ou normale de bassin pour les gestes sur place).
  4. Normalise à la hauteur canonique de L'Entité Astrolabe (`~88 px` hors tout, centre tête
     debout à `76 px` du sol) à partir de la somme anatomique des longueurs d'os (indépendant
     de l'accroupissement sur la frame 0 et cohérent entre sujets CMU/Mixamo différents).
  5. Supprime le root motion horizontal tout en conservant `cycle_dist_px` et `avg_speed_px`
     pour synchroniser la foulée sans moonwalk, et boucle proprement (`walk`, `run`, `idle`,
     `aim_hold`) par recherche de couture minimale + crossfade cosinus.
  6. Applique le remappage temporel non linéaire (Anticipation -> Snap -> Hold/Settle) et
     exporte un unique fichier compact `res://labo/hero/hero_motion_clips.json` (< 120 Ko).

Usage :
  python3 labo/tools/bake_mocap_2d.py
  python3 labo/tools/bake_mocap_2d.py --preview /tmp/mocap_bake_check.png
"""

from __future__ import annotations

import argparse
import glob
import json
import math
import os
import sys
from typing import Dict, List, Optional, Sequence, Tuple

Vec3 = Tuple[float, float, float]
Vec2 = Tuple[float, float]
Mat3 = Tuple[float, float, float, float, float, float, float, float, float]

# Ordre canonique des 16 joints 2D exportés par frame (32 floats / frame)
JOINT_ORDER = [
    "hip", "spine", "neck", "head",
    "sh_f", "el_f", "tip_f",
    "sh_b", "el_b", "tip_b",
    "th_f", "kn_f", "ft_f",
    "th_b", "kn_b", "ft_b",
]

# Hauteur cible du centre de la tête Astrolabe en posture debout (+12 px rayon anneau/grad = ~88 px)
TARGET_HEAD_CENTER_PX = 80.5

# Table d'alias (CMU cgspeed, Mixamo, Godot SkeletonProfileHumanoid, Rigify)
BONE_ALIASES = {
    "hips": ["hips", "root", "pelvis"],
    "lower_back": ["lowerback", "spine"],
    "spine": ["spine", "spine1", "spine_01"],
    "spine1": ["spine1", "spine2", "chest", "spine_02", "upperchest"],
    "neck": ["neck1", "neck", "upperchest", "spine2"],
    "head": ["head"],
    "l_sh": ["leftarm", "leftupperarm", "left_arm", "upperarm_l", "upper_arm.l", "lshoulder"],
    "l_el": ["leftforearm", "leftlowerarm", "left_forearm", "lowerarm_l", "forearm.l", "lelbow"],
    "l_hd": ["lefthand", "left_hand", "hand_l", "hand.l", "lwrist"],
    "r_sh": ["rightarm", "rightupperarm", "right_arm", "upperarm_r", "upper_arm.r", "rshoulder"],
    "r_el": ["rightforearm", "rightlowerarm", "right_forearm", "lowerarm_r", "forearm.r", "relbow"],
    "r_hd": ["righthand", "right_hand", "hand_r", "hand.r", "rwrist"],
    "l_th": ["leftupleg", "leftthigh", "leftupperleg", "left_upleg", "thigh_l", "thigh.l", "lhip"],
    "l_kn": ["leftleg", "leftshin", "leftlowerleg", "left_leg", "calf_l", "shin.l", "lknee"],
    "l_ft": ["leftfoot", "left_foot", "foot_l", "foot.l", "lankle"],
    "r_th": ["rightupleg", "rightthigh", "rightupperleg", "right_upleg", "thigh_r", "thigh.r", "rhip"],
    "r_kn": ["rightleg", "rightshin", "rightlowerleg", "right_leg", "calf_r", "shin.r", "rknee"],
    "r_ft": ["rightfoot", "right_foot", "foot_r", "foot.r", "rankle"],
}

# Définitions par défaut si un utilisateur dépose un simple `.bvh` / `.fbx` / `.glb` dans mocap_raw/
DEFAULT_CLIP_PRESETS: Dict[str, dict] = {
    "idle": {
        "loop": True, "fps": 30, "heading": "pelvis", "grounded": True,
        "yaw_offset_deg": 18.0, "spine_smooth": 0.92, "spine_max_camber_px": 1.0,
        "target_torso_lean_deg": 3.5, "upright_torso_blend": 0.85,
        "min_foot_sep_px": 16.5, "min_shoulder_sep_px": 8.0, "min_hand_sep_px": 19.0,
        "auto_loop_sec": [1.6, 3.4],
    },
    "walk": {
        "loop": True, "fps": 36, "heading": "velocity", "grounded": True,
        "yaw_offset_deg": 16.0, "spine_smooth": 0.90, "spine_max_camber_px": 1.2,
        "auto_loop_sec": [0.85, 1.50],
    },
    "run": {
        "loop": True, "fps": 48, "heading": "velocity", "grounded": True,
        "yaw_offset_deg": 8.0, "spine_smooth": 0.88, "spine_max_camber_px": 1.5,
        "auto_loop_sec": [0.50, 0.90],
    },
    "jump_rise": {"loop": False, "fps": 48, "heading": "velocity", "grounded": False, "duration": 0.34, "air_hip_y": -42.0, "spine_smooth": 0.88, "spine_max_camber_px": 1.4},
    "jump_fall": {"loop": False, "fps": 48, "heading": "velocity", "grounded": False, "duration": 0.34, "air_hip_y": -42.0, "spine_smooth": 0.88, "spine_max_camber_px": 1.4},
    "double_jump": {"loop": False, "fps": 48, "heading": "velocity", "grounded": False, "duration": 0.28, "air_hip_y": -42.0, "spine_smooth": 0.84, "spine_max_camber_px": 1.8},
    "land": {"loop": False, "fps": 48, "heading": "velocity", "grounded": True, "duration": 0.24, "yaw_offset_deg": 12.0, "spine_smooth": 0.92, "spine_max_camber_px": 1.2},
    "dodge": {"loop": False, "fps": 50, "heading": "velocity", "grounded": True, "duration": 0.26, "spine_smooth": 0.86, "spine_max_camber_px": 1.6},
    "skid": {"loop": False, "fps": 40, "heading": "velocity", "grounded": True, "duration": 0.28, "yaw_offset_deg": 10.0, "spine_smooth": 0.88, "spine_max_camber_px": 1.4},
    "strike": {
        "loop": False, "fps": 60, "heading": "pelvis", "grounded": True, "duration": 0.22,
        "yaw_offset_deg": 10.0, "spine_smooth": 0.90, "spine_max_camber_px": 1.4,
        "remap": [[0.0, 0.0], [0.20, 0.28], [0.44, 0.72], [0.76, 0.90], [1.0, 1.0]],
    },
    "parry": {
        "loop": False, "fps": 60, "heading": "pelvis", "grounded": True, "duration": 0.22,
        "yaw_offset_deg": 14.0, "spine_smooth": 0.90, "spine_max_camber_px": 1.2,
        "remap": [[0.0, 0.0], [0.16, 0.26], [0.40, 0.72], [0.78, 0.92], [1.0, 1.0]],
    },
    "aim_hold": {
        "loop": True, "fps": 24, "heading": "pelvis", "grounded": True, "crossfade_u": 0.22,
        "yaw_offset_deg": 18.0, "spine_smooth": 0.92, "spine_max_camber_px": 1.1,
    },
    "throw": {
        "loop": False, "fps": 60, "heading": "pelvis", "grounded": True, "duration": 0.24,
        "yaw_offset_deg": 14.0, "spine_smooth": 0.90, "spine_max_camber_px": 1.2,
        "remap": [[0.0, 0.0], [0.18, 0.30], [0.42, 0.68], [0.76, 0.90], [1.0, 1.0]],
    },
}

ID_MAT: Mat3 = (1.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0)


def _mat_mul(a: Mat3, b: Mat3) -> Mat3:
    return (
        a[0] * b[0] + a[1] * b[3] + a[2] * b[6],
        a[0] * b[1] + a[1] * b[4] + a[2] * b[7],
        a[0] * b[2] + a[1] * b[5] + a[2] * b[8],
        a[3] * b[0] + a[4] * b[3] + a[5] * b[6],
        a[3] * b[1] + a[4] * b[4] + a[5] * b[7],
        a[3] * b[2] + a[4] * b[5] + a[5] * b[8],
        a[6] * b[0] + a[7] * b[3] + a[8] * b[6],
        a[6] * b[1] + a[7] * b[4] + a[8] * b[7],
        a[6] * b[2] + a[7] * b[5] + a[8] * b[8],
    )


def _mat_vec(m: Mat3, v: Vec3) -> Vec3:
    return (
        m[0] * v[0] + m[1] * v[1] + m[2] * v[2],
        m[3] * v[0] + m[4] * v[1] + m[5] * v[2],
        m[6] * v[0] + m[7] * v[1] + m[8] * v[2],
    )


def _rot_x(deg: float) -> Mat3:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (1.0, 0.0, 0.0, 0.0, c, -s, 0.0, s, c)


def _rot_y(deg: float) -> Mat3:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (c, 0.0, s, 0.0, 1.0, 0.0, -s, 0.0, c)


def _rot_z(deg: float) -> Mat3:
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return (c, -s, 0.0, s, c, 0.0, 0.0, 0.0, 1.0)


ROT_FN = {"Xrotation": _rot_x, "Yrotation": _rot_y, "Zrotation": _rot_z}


def _norm_bone(name: str) -> str:
    s = name.strip().lower()
    if ":" in s:
        s = s.split(":", 1)[1]
    if s.startswith("mixamorig"):
        s = s[len("mixamorig"):].lstrip("_-:")
    return s.replace(" ", "")


def _v3_dist(a: Vec3, b: Vec3) -> float:
    return math.sqrt((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2)


def _v3_lerp(a: Vec3, b: Vec3, t: float) -> Vec3:
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)


def _resolve_bone_map(names: Sequence[str]) -> Dict[str, str]:
    norm_to_orig: Dict[str, str] = {}
    for n in names:
        norm_to_orig.setdefault(_norm_bone(n), n)
    resolved: Dict[str, str] = {}
    for key, aliases in BONE_ALIASES.items():
        for al in aliases:
            if al in norm_to_orig:
                resolved[key] = norm_to_orig[al]
                break
        if key not in resolved:
            for al in aliases:
                for nk, orig in norm_to_orig.items():
                    if nk.endswith(al):
                        resolved[key] = orig
                        break
                if key in resolved:
                    break
    return resolved


def load_bvh_poses(path: str) -> Tuple[List[Dict[str, Vec3]], float, float]:
    """Parse un fichier BVH et retourne (frames_3d, src_fps, anatomical_height)."""
    joints = []
    stack: List[int] = []
    ch_offset = 0
    with open(path, "r", encoding="utf-8", errors="replace") as f:
        lines = f.readlines()

    i = 0
    in_end = False
    while i < len(lines):
        s = lines[i].strip()
        i += 1
        if s == "MOTION":
            break
        if s.startswith("ROOT ") or s.startswith("JOINT "):
            name = s.split(None, 1)[1].strip()
            parent = stack[-1] if stack else -1
            joints.append({
                "name": name,
                "parent": parent,
                "offset": (0.0, 0.0, 0.0),
                "channels": [],
                "ch_off": ch_offset,
                "end_offset": None,
            })
            stack.append(len(joints) - 1)
            in_end = False
        elif s == "End Site":
            in_end = True
        elif s.startswith("OFFSET "):
            p = s.split()
            off = (float(p[1]), float(p[2]), float(p[3]))
            if in_end and stack:
                joints[stack[-1]]["end_offset"] = off
            elif stack:
                joints[stack[-1]]["offset"] = off
        elif s.startswith("CHANNELS "):
            p = s.split()
            n = int(p[1])
            joints[stack[-1]]["channels"] = p[2:2 + n]
            joints[stack[-1]]["ch_off"] = ch_offset
            ch_offset += n
        elif s == "}":
            if in_end:
                in_end = False
            elif stack:
                stack.pop()

    raw_frames: List[List[float]] = []
    ft = 1.0 / 120.0
    while i < len(lines):
        s = lines[i].strip()
        i += 1
        if not s or s.startswith("Frames:"):
            continue
        if s.startswith("Frame Time:"):
            ft = float(s.split(":", 1)[1].strip())
            continue
        vals = [float(x) for x in s.split()]
        if len(vals) >= ch_offset:
            raw_frames.append(vals)

    names = [j["name"] for j in joints]
    n2i = {n: k for k, n in enumerate(names)}
    bmap = _resolve_bone_map(names)
    required = ["hips", "neck", "head", "l_sh", "l_el", "l_hd", "r_sh", "r_el", "r_hd", "l_th", "l_kn", "l_ft", "r_th", "r_kn", "r_ft"]
    missing = [k for k in required if k not in bmap]
    if missing:
        raise ValueError(f"{os.path.basename(path)}: os manquants {missing} (trouvés: {names[:12]}...)")

    # Hauteur anatomique debout exacte calculée depuis la hiérarchie de repos (offsets BVH)
    rest_pos: List[Vec3] = [(0.0, 0.0, 0.0)] * len(joints)
    for k, j in enumerate(joints):
        p = j["parent"]
        ox, oy, oz = j["offset"]
        if p < 0:
            rest_pos[k] = (0.0, 0.0, 0.0)
        else:
            px, py, pz = rest_pos[p]
            rest_pos[k] = (px + ox, py + oy, pz + oz)

    def chain_len(a_key: str, b_key: str) -> float:
        return _v3_dist(rest_pos[n2i[bmap[a_key]]], rest_pos[n2i[bmap[b_key]]])

    leg_l = 0.5 * (
        chain_len("hips", "l_th") + chain_len("l_th", "l_kn") + chain_len("l_kn", "l_ft")
        + chain_len("hips", "r_th") + chain_len("r_th", "r_kn") + chain_len("r_kn", "r_ft")
    )
    spine_l = chain_len("hips", "neck")
    head_l = chain_len("neck", "head")
    head_j = joints[n2i[bmap["head"]]]
    end_off = head_j["end_offset"]
    # Centre visuel de la tête Astrolabe (~1.05 * head_l au-dessus de neck)
    anat_height = max(1e-3, leg_l + spine_l + head_l * 1.12)
    head_end_bonus = _v3_dist((0.0, 0.0, 0.0), end_off) * 0.35 if end_off else 0.0
    anat_height += head_end_bonus

    keep_keys = list(bmap.keys())
    head_idx = n2i[bmap["head"]]
    frames_3d: List[Dict[str, Vec3]] = []
    n_j = len(joints)
    for vals in raw_frames:
        pos: List[Vec3] = [(0.0, 0.0, 0.0)] * n_j
        rot: List[Mat3] = [ID_MAT] * n_j
        for k, j in enumerate(joints):
            ox, oy, oz = j["offset"]
            co = j["ch_off"]
            r_mat = ID_MAT
            for ci, ch in enumerate(j["channels"]):
                v = vals[co + ci]
                if ch == "Xposition":
                    ox += v
                elif ch == "Yposition":
                    oy += v
                elif ch == "Zposition":
                    oz += v
                else:
                    r_mat = _mat_mul(r_mat, ROT_FN[ch](v))
            p = j["parent"]
            if p < 0:
                pos[k] = (ox, oy, oz)
                rot[k] = r_mat
            else:
                dx, dy, dz = _mat_vec(rot[p], (ox, oy, oz))
                px, py, pz = pos[p]
                pos[k] = (px + dx, py + dy, pz + dz)
                rot[k] = _mat_mul(rot[p], r_mat)
        frame_dict = {ck: pos[n2i[bmap[ck]]] for ck in keep_keys}
        if end_off is not None:
            ex, ey, ez = _mat_vec(rot[head_idx], (end_off[0] * 0.42, end_off[1] * 0.42, end_off[2] * 0.42))
            hx, hy, hz = frame_dict["head"]
            frame_dict["head"] = (hx + ex, hy + ey, hz + ez)
        frames_3d.append(frame_dict)

    return frames_3d, (1.0 / ft if ft > 0.0 else 60.0), anat_height


def load_mocap3d_json(path: str) -> Tuple[List[Dict[str, Vec3]], float, float]:
    """Lit un dump 3D généré depuis .fbx / .glb par `bake_mocap_glb.gd`."""
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)
    fps = float(data.get("fps", 60.0))
    raw_frames = data["frames"]
    if not raw_frames:
        raise ValueError(f"{path}: aucune frame")
    names = list(raw_frames[0].keys())
    bmap = _resolve_bone_map(names)
    frames_3d: List[Dict[str, Vec3]] = []
    for rf in raw_frames:
        frames_3d.append({ck: (float(rf[orig][0]), float(rf[orig][1]), float(rf[orig][2])) for ck, orig in bmap.items()})
    f0 = frames_3d[0]
    leg_l = 0.5 * (
        _v3_dist(f0["hips"], f0["l_th"]) + _v3_dist(f0["l_th"], f0["l_kn"]) + _v3_dist(f0["l_kn"], f0["l_ft"])
        + _v3_dist(f0["hips"], f0["r_th"]) + _v3_dist(f0["r_th"], f0["r_kn"]) + _v3_dist(f0["r_kn"], f0["r_ft"])
    )
    anat_h = max(1e-3, leg_l + _v3_dist(f0["hips"], f0["neck"]) + _v3_dist(f0["neck"], f0["head"]) * 1.25)
    return frames_3d, fps, anat_h


def _compute_heading(frames: Sequence[Dict[str, Vec3]], mode: str) -> Tuple[float, float]:
    if mode == "velocity" and len(frames) >= 2:
        dx = frames[-1]["hips"][0] - frames[0]["hips"][0]
        dz = frames[-1]["hips"][2] - frames[0]["hips"][2]
        d = math.hypot(dx, dz)
        if d > 1e-2:
            return dx / d, dz / d
    # Normale de bassin moyennée sur la fenêtre : cross(up, left_hip - right_hip) = (-(lz-rz), lx-rx)
    fx, fz = 0.0, 0.0
    for fr in frames:
        vx = fr["l_th"][0] - fr["r_th"][0]
        vz = fr["l_th"][2] - fr["r_th"][2]
        fx += -vz
        fz += vx
    d = math.hypot(fx, fz)
    if d < 1e-6:
        return 0.0, 1.0
    return fx / d, fz / d


def _project_frames(
    frames_3d: Sequence[Dict[str, Vec3]],
    scale: float,
    fx: float,
    fz: float,
    swap_lr: bool,
    grounded: bool,
    air_hip_y: float,
    spine_smooth: float = 0.90,
    spine_max_camber_px: float = 1.3,
) -> Tuple[List[List[Vec2]], List[float]]:
    """Projette vers Godot 2D (+X avant, +Y bas). Retourne (poses_2d, root_fwd_px)."""
    # Référence sol (5e centile du pied le plus bas pour absorber les micro-bruits marqueurs tout en gardant le vol)
    foot_ys = sorted(min(fr["l_ft"][1], fr["r_ft"][1]) for fr in frames_3d)
    floor_y = foot_ys[max(0, int(len(foot_ys) * 0.04))]
    hip_ys = [fr["hips"][1] for fr in frames_3d]
    avg_hip_y = sum(hip_ys) / max(1, len(hip_ys))

    h0x, _, h0z = frames_3d[0]["hips"]
    poses: List[List[Vec2]] = []
    root_fwds: List[float] = []

    for fr in frames_3d:
        hx, hy, hz = fr["hips"]
        root_fwd = ((hx - h0x) * fx + (hz - h0z) * fz) * scale
        root_fwds.append(root_fwd)

        def p2(v: Vec3) -> Vec2:
            px = ((v[0] - hx) * fx + (v[2] - hz) * fz) * scale
            if grounded:
                py = -(v[1] - floor_y) * scale
            else:
                # Garde le décalage relatif au bassin + légère respiration verticale du bassin sans l'arc parabolique global
                py = air_hip_y - (v[1] - hy) * scale - max(-6.5, min(6.5, (hy - avg_hip_y) * scale * 0.28))
            return (px, py)

        hip = p2(fr["hips"])
        neck = p2(fr["neck"])
        head = p2(fr["head"])
        # Dégagement optique subtil de la tête Astrolabe (évite qu'elle morde la clavicule sur dodge/land)
        hn_dx, hn_dy = head[0] - neck[0], head[1] - neck[1]
        hn_len = math.hypot(hn_dx, hn_dy)
        if hn_len > 1e-3:
            head = (head[0] + (hn_dx / hn_len) * 2.0, head[1] + (hn_dy / hn_len) * 2.0)

        # Colonne sobre et tendue : borne strictement la cambrure (très légère arche dorsale vers -X,
        # jamais de ventre en avant ni de « S » / point d'interrogation)
        sp_raw = fr.get("spine", _v3_lerp(fr["hips"], fr["neck"], 0.45))
        sp1_raw = fr.get("spine1", sp_raw)
        sp_mid_3d = _v3_lerp(sp_raw, sp1_raw, 0.48)
        sp_mid = p2(sp_mid_3d)
        chord_mid = ((hip[0] + neck[0]) * 0.5, (hip[1] + neck[1]) * 0.5)
        sx = sp_mid[0] * (1.0 - spine_smooth) + chord_mid[0] * spine_smooth
        sy = sp_mid[1] * (1.0 - spine_smooth) + chord_mid[1] * spine_smooth
        sp_dx, sp_dy = neck[0] - hip[0], neck[1] - hip[1]
        sp_len = math.hypot(sp_dx, sp_dy)
        if sp_len > 1e-3:
            # Normale dorsale pointant vers l'arrière (-X quand la colonne est droite)
            bnx, bny = sp_dy / sp_len, -sp_dx / sp_len
            if bnx > 0.0:
                bnx, bny = -bnx, -bny
            off_x, off_y = sx - chord_mid[0], sy - chord_mid[1]
            camber = off_x * bnx + off_y * bny
            camber = max(0.0, min(spine_max_camber_px, camber))
            spine = (chord_mid[0] + bnx * camber, chord_mid[1] + bny * camber)
        else:
            spine = chord_mid

        # Droit = avant (fg), Gauche = arrière (bg) par défaut (inversible via swap_lr)
        f_pfx, b_pfx = ("l_", "r_") if swap_lr else ("r_", "l_")
        pose = [
            hip, spine, neck, head,
            p2(fr[f_pfx + "sh"]), p2(fr[f_pfx + "el"]), p2(fr[f_pfx + "hd"]),
            p2(fr[b_pfx + "sh"]), p2(fr[b_pfx + "el"]), p2(fr[b_pfx + "hd"]),
            p2(fr[f_pfx + "th"]), p2(fr[f_pfx + "kn"]), p2(fr[f_pfx + "ft"]),
            p2(fr[b_pfx + "th"]), p2(fr[b_pfx + "kn"]), p2(fr[b_pfx + "ft"]),
        ]
        poses.append(pose)

    return poses, root_fwds


def _find_best_loop_window(poses: Sequence[List[Vec2]], src_fps: float, min_sec: float, max_sec: float) -> Tuple[int, int]:
    """Trouve le cycle (start, end) de distance de pose + vitesse minimale."""
    n = len(poses)
    min_len = max(12, int(round(min_sec * src_fps)))
    max_len = min(n - 3, int(round(max_sec * src_fps)))
    if max_len <= min_len:
        return 0, n - 1
    best_cost = 1e18
    best = (0, min_len)
    # Sous-échantillonnage pas 2 pour rapidité sur clips longs
    step = 2 if n > 180 else 1
    for i in range(1, n - min_len - 1, step):
        pi = poses[i]
        pi_p = poses[i - 1]
        for j in range(i + min_len, min(n - 1, i + max_len) + 1, step):
            pj = poses[j]
            pj_p = poses[j - 1]
            cost = 0.0
            for k in range(len(pi)):
                dx = pj[k][0] - pi[k][0]
                dy = pj[k][1] - pi[k][1]
                vx = (pj[k][0] - pj_p[k][0]) - (pi[k][0] - pi_p[k][0])
                vy = (pj[k][1] - pj_p[k][1]) - (pi[k][1] - pi_p[k][1])
                w = 1.6 if k in (12, 15, 6, 9) else 1.0
                cost += w * (dx * dx + dy * dy + 2.2 * (vx * vx + vy * vy))
            if cost < best_cost:
                best_cost = cost
                best = (i, j)
    return best


def _eval_remap(u: float, knots: Sequence[Sequence[float]]) -> float:
    u = max(0.0, min(1.0, u))
    for k in range(len(knots) - 1):
        x0, y0 = float(knots[k][0]), float(knots[k][1])
        x1, y1 = float(knots[k + 1][0]), float(knots[k + 1][1])
        if u <= x1 or k == len(knots) - 2:
            t = (u - x0) / max(1e-6, x1 - x0)
            t = max(0.0, min(1.0, t))
            # Smoothstep léger sur chaque segment de remappage (snappy mais sans choc C0)
            st = t * t * (3.0 - 2.0 * t)
            return y0 + (y1 - y0) * st
    return u


def _sample_pose(poses: Sequence[List[Vec2]], idx_f: float) -> List[Vec2]:
    n = len(poses)
    if n == 1:
        return list(poses[0])
    idx_f = max(0.0, min(float(n - 1), idx_f))
    i0 = int(math.floor(idx_f))
    i1 = min(n - 1, i0 + 1)
    t = idx_f - i0
    p0, p1 = poses[i0], poses[i1]
    return [(p0[k][0] + (p1[k][0] - p0[k][0]) * t, p0[k][1] + (p1[k][1] - p0[k][1]) * t) for k in range(len(p0))]


def _make_seamless_loop(poses: List[List[Vec2]], crossfade_u: float = 0.14) -> List[List[Vec2]]:
    """Ferme la boucle par distribution symétrique de l'écart fin-début (aucun saut de couture)."""
    n = len(poses)
    if n < 6:
        return poses
    k_n = len(poses[0])
    gap = [(poses[-1][k][0] - poses[0][k][0], poses[-1][k][1] - poses[0][k][1]) for k in range(k_n)]
    out: List[List[Vec2]] = []
    # Correction inertielle douce sur les extrémités (fenêtre cosinus) + légère dérive linéaire globale
    band = max(0.06, min(0.45, crossfade_u))
    for i in range(n):
        u = i / float(n)
        # w(0) = -0.5, w(1) = +0.5 -> p(0) et p(n) coïncident exactement !
        if u < band:
            s = u / band
            w = -0.5 * (0.5 * (1.0 + math.cos(math.pi * s)))
        elif u > 1.0 - band:
            s = (u - (1.0 - band)) / band
            w = 0.5 * (0.5 * (1.0 - math.cos(math.pi * s)))
        else:
            w = 0.0
        # Mélange 35 % dérive linéaire + 65 % fenêtre couture
        w_tot = 0.35 * (u - 0.5) + 0.65 * w
        out.append([(poses[i][k][0] - gap[k][0] * w_tot, poses[i][k][1] - gap[k][1] * w_tot) for k in range(k_n)])
    return out


def _rotate_cycle_to_front_contact(poses: List[List[Vec2]]) -> Tuple[List[List[Vec2]], float]:
    """Aligne u=0.0 sur la pose de contact du pied avant (y max & x > 0) pour synchroniser walk <-> run."""
    n = len(poses)
    if n < 8:
        return poses, 0.5
    best_i = 0
    best_score = -1e18
    for i in range(n):
        ft_f = poses[i][12]
        # Basse altitude (y proche de 0) et pied avant projeté devant le bassin
        score = ft_f[1] * 2.4 + ft_f[0] * 0.45
        if score > best_score:
            best_score = score
            best_i = i
    rotated = poses[best_i:] + poses[:best_i]

    # Trouve la phase de contact du pied arrière (cherchée près de 0.5)
    best_b = n // 2
    best_b_score = -1e18
    for i in range(n):
        ft_b = rotated[i][15]
        phase = i / float(n)
        dist_half = min(abs(phase - 0.5), 1.0 - abs(phase - 0.5))
        score = ft_b[1] * 2.4 + ft_b[0] * 0.45 - dist_half * 18.0
        if score > best_b_score:
            best_b_score = score
            best_b = i
    return rotated, round(best_b / float(n), 3)


def _pingpong_smooth(poses: Sequence[List[Vec2]]) -> List[List[Vec2]]:
    if len(poses) < 4:
        return list(poses)
    return list(poses) + list(reversed(poses[1:-1]))


def _solve_2bone_ik(root: Vec2, target: Vec2, l1: float, l2: float, bend_fwd: bool) -> Tuple[Vec2, Vec2]:
    dx = target[0] - root[0]
    dy = target[1] - root[1]
    d = math.hypot(dx, dy)
    max_d = max(1e-3, l1 + l2 - 0.15)
    min_d = max(1.0, abs(l1 - l2) + 0.15)
    if d < 1e-4:
        ux, uy = 0.0, 1.0
        d = min_d
    else:
        ux, uy = dx / d, dy / d
        d = max(min_d, min(max_d, d))
    cos_a = max(-1.0, min(1.0, (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)))
    sin_a = math.sqrt(max(0.0, 1.0 - cos_a * cos_a))
    # Normale candidate 1 et 2
    p1 = (root[0] + (ux * cos_a - uy * sin_a) * l1, root[1] + (uy * cos_a + ux * sin_a) * l1)
    p2 = (root[0] + (ux * cos_a + uy * sin_a) * l1, root[1] + (uy * cos_a - ux * sin_a) * l1)
    if bend_fwd:
        mid = p1 if p1[0] >= p2[0] else p2
    else:
        # Coude : préfère vers l'arrière (-X) et le bas (+Y)
        mid = p1 if (p1[0] * -1.0 + p1[1] * 0.55) >= (p2[0] * -1.0 + p2[1] * 0.55) else p2
    end = (root[0] + ux * d, root[1] + uy * d)
    return mid, end


def _apply_run_polish(poses_2d: List[List[Vec2]], cfg: dict) -> List[List[Vec2]]:
    arm_gain = float(cfg.get("arm_swing_gain", 1.0))
    extra_lean = math.radians(float(cfg.get("extra_lean_deg", 0.0)))
    rear_push = float(cfg.get("rear_push_gain", 1.0))
    if abs(arm_gain - 1.0) < 1e-3 and abs(extra_lean) < 1e-4 and abs(rear_push - 1.0) < 1e-3:
        return poses_2d
    if not poses_2d:
        return poses_2d

    # Longueurs de référence par os (médiane pour zéro étirement)
    def med_len(a: int, b: int) -> float:
        ds = sorted(math.hypot(p[b][0] - p[a][0], p[b][1] - p[a][1]) for p in poses_2d)
        return max(4.0, ds[len(ds) // 2])

    l_ua_f, l_fa_f = med_len(4, 5), med_len(5, 6)
    l_ua_b, l_fa_b = med_len(7, 8), med_len(8, 9)
    l_th_f, l_sh_f = med_len(10, 11), med_len(11, 12)
    l_th_b, l_sh_b = med_len(13, 14), med_len(14, 15)

    # Angles moyens des bras autour des épaules pour amplifier le balancement sans décaler le repos
    ang_f_mean = sum(math.atan2(p[5][1] - p[4][1], p[5][0] - p[4][0]) for p in poses_2d) / len(poses_2d)
    ang_b_mean = sum(math.atan2(p[8][1] - p[7][1], p[8][0] - p[7][0]) for p in poses_2d) / len(poses_2d)
    ca, sa = math.cos(extra_lean), math.sin(extra_lean)

    out: List[List[Vec2]] = []
    for p in poses_2d:
        np = list(p)
        # 1. Balancement athlétique des bras (+35 %, coude strictement bas/arrière)
        if abs(arm_gain - 1.0) >= 1e-3:
            for sh_i, el_i, hd_i, mean_a, lua, lfa in (
                (4, 5, 6, ang_f_mean, l_ua_f, l_fa_f),
                (7, 8, 9, ang_b_mean, l_ua_b, l_fa_b),
            ):
                sh = np[sh_i]
                el_ang = math.atan2(np[el_i][1] - sh[1], np[el_i][0] - sh[0])
                fa_ang = math.atan2(np[hd_i][1] - np[el_i][1], np[hd_i][0] - np[el_i][0])
                diff = math.atan2(math.sin(el_ang - mean_a), math.cos(el_ang - mean_a))
                new_el_a = mean_a + diff * arm_gain
                # Empêche le coude de remonter au-dessus de l'épaule
                el_x = sh[0] + math.cos(new_el_a) * lua
                el_y = max(sh[1] + 2.5, sh[1] + math.sin(new_el_a) * lua)
                el_dx, el_dy = el_x - sh[0], el_y - sh[1]
                el_d = max(1e-3, math.hypot(el_dx, el_dy))
                new_el = (sh[0] + (el_dx / el_d) * lua, sh[1] + (el_dy / el_d) * lua)
                rel_fa = math.atan2(math.sin(fa_ang - el_ang), math.cos(fa_ang - el_ang))
                # Garde l'avant-bras replié naturellement vers l'avant (+X) / haut modéré
                rel_fa = max(-2.25, min(-0.22, rel_fa))
                new_fa_a = math.atan2(new_el[1] - sh[1], new_el[0] - sh[0]) + rel_fa
                new_hd = (new_el[0] + math.cos(new_fa_a) * lfa, new_el[1] + math.sin(new_fa_a) * lfa)
                np[el_i] = new_el
                np[hd_i] = new_hd

        # 2. Inclinaison vers l'avant (+5° sur buste/tête/bras autour du bassin)
        if abs(extra_lean) >= 1e-4:
            hx, hy = np[0]
            for ji in (1, 2, 3, 4, 5, 6, 7, 8, 9):
                rx, ry = np[ji][0] - hx, np[ji][1] - hy
                np[ji] = (hx + rx * ca - ry * sa, hy + rx * sa + ry * ca)

        # 3. Poussée arrière amplifiée (+15 %) à longueurs de cuisse/tibia constantes
        if abs(rear_push - 1.0) >= 1e-3:
            hx = np[0][0]
            for th_i, kn_i, ft_i, l1, l2 in (
                (10, 11, 12, l_th_f, l_sh_f),
                (13, 14, 15, l_th_b, l_sh_b),
            ):
                ft = np[ft_i]
                if ft[0] < hx - 2.0:
                    dx = ft[0] - hx
                    tgt = (hx + dx * rear_push, ft[1])
                    kn_n, ft_n = _solve_2bone_ik(np[th_i], tgt, l1, l2, True)
                    np[kn_i] = kn_n
                    np[ft_i] = ft_n
        out.append(np)
    return out


def _synthesize_aerodynamic_skim(sampled: List[List[Vec2]]) -> List[List[Vec2]]:
    """Remplace l'esquive recroquevillée CMU 127_29 par un glissé/plongeon profilé tendu à longueurs constantes."""
    n = len(sampled)
    if n < 4:
        return sampled
    ref = sampled[0]
    def bl(a: int, b: int) -> float:
        return max(4.0, math.hypot(ref[b][0] - ref[a][0], ref[b][1] - ref[a][1]))

    l_sp = bl(0, 2)
    l_hd = bl(2, 3)
    l_ua_f, l_fa_f = bl(4, 5), bl(5, 6)
    l_ua_b, l_fa_b = bl(7, 8), bl(8, 9)
    l_th_f, l_sh_f = bl(10, 11), bl(11, 12)
    l_th_b, l_sh_b = bl(13, 14), bl(14, 15)

    # Pose clé d'esquive aérodynamique (corps incliné à ~52°, jambe arrière flèche tendue, bras balayés arrière)
    def build_skim_pose(skim_w: float) -> List[Vec2]:
        hip = (4.0 * skim_w, -31.0)
        lean = math.radians(52.0)
        neck = (hip[0] + math.sin(lean) * l_sp, hip[1] - math.cos(lean) * l_sp)
        spine = ((hip[0] + neck[0]) * 0.5 - 0.6, (hip[1] + neck[1]) * 0.5)
        hd_ang = math.radians(38.0)
        head = (neck[0] + math.sin(hd_ang) * l_hd, neck[1] - math.cos(hd_ang) * l_hd)
        sh_f = (neck[0] + 1.5, neck[1] + 2.0)
        sh_b = (neck[0] - 2.5, neck[1] + 1.2)
        # Bras avant replié / profilé le long du flanc, bras arrière lancé loin derrière
        el_f, tip_f = _solve_2bone_ik(sh_f, (sh_f[0] - l_ua_f * 0.72 - l_fa_f * 0.55, sh_f[1] + 10.5), l_ua_f, l_fa_f, False)
        el_b, tip_b = _solve_2bone_ik(sh_b, (sh_b[0] - (l_ua_b + l_fa_b) * 0.90, sh_b[1] + 4.0), l_ua_b, l_fa_b, False)
        # Jambe avant d'attaque fléchie sous le buste, jambe arrière en flèche rasante
        th_f = (hip[0] + 1.5, hip[1] + 1.0)
        th_b = (hip[0] - 1.5, hip[1] + 1.0)
        kn_f, ft_f = _solve_2bone_ik(th_f, (hip[0] + 16.5, -1.5), l_th_f, l_sh_f, True)
        kn_b, ft_b = _solve_2bone_ik(th_b, (hip[0] - (l_th_b + l_sh_b) * 0.94, -4.5), l_th_b, l_sh_b, True)
        return [hip, spine, neck, head, sh_f, el_f, tip_f, sh_b, el_b, tip_b, th_f, kn_f, ft_f, th_b, kn_b, ft_b]

    # Pose de récupération sobre et dynamique (les derniers 30 %)
    def build_recov_pose() -> List[Vec2]:
        hip = (1.5, -42.5)
        lean = math.radians(11.0)
        neck = (hip[0] + math.sin(lean) * l_sp, hip[1] - math.cos(lean) * l_sp)
        spine = ((hip[0] + neck[0]) * 0.5 - 0.5, (hip[1] + neck[1]) * 0.5)
        head = (neck[0] + math.sin(lean * 0.6) * l_hd, neck[1] - math.cos(lean * 0.6) * l_hd)
        sh_f = (neck[0] + 2.5, neck[1] + 2.0)
        sh_b = (neck[0] - 2.5, neck[1] + 1.5)
        el_f, tip_f = _solve_2bone_ik(sh_f, (sh_f[0] + 10.0, sh_f[1] + 22.0), l_ua_f, l_fa_f, False)
        el_b, tip_b = _solve_2bone_ik(sh_b, (sh_b[0] - 11.0, sh_b[1] + 20.0), l_ua_b, l_fa_b, False)
        th_f = (hip[0] + 1.8, hip[1] + 0.8)
        th_b = (hip[0] - 1.8, hip[1] + 0.8)
        kn_f, ft_f = _solve_2bone_ik(th_f, (hip[0] + 11.0, 0.0), l_th_f, l_sh_f, True)
        kn_b, ft_b = _solve_2bone_ik(th_b, (hip[0] - 10.0, 0.0), l_th_b, l_sh_b, True)
        return [hip, spine, neck, head, sh_f, el_f, tip_f, sh_b, el_b, tip_b, th_f, kn_f, ft_f, th_b, kn_b, ft_b]

    skim_pose = build_skim_pose(1.0)
    recov_pose = build_recov_pose()
    entry_pose = build_recov_pose()
    out: List[List[Vec2]] = []
    for k in range(n):
        u = k / float(max(1, n - 1))
        if u < 0.16:
            s = u / 0.16
            t = 1.0 - (1.0 - s) * (1.0 - s)
            a, b = entry_pose, skim_pose
        elif u <= 0.70:
            t = 0.0
            a, b = skim_pose, skim_pose
        else:
            s = (u - 0.70) / 0.30
            t = s * s * (3.0 - 2.0 * s)
            a, b = skim_pose, recov_pose
        pose = [(a[j][0] + (b[j][0] - a[j][0]) * t, a[j][1] + (b[j][1] - a[j][1]) * t) for j in range(16)]
        # Alignement doux du pied bas près de y=0
        low = max(pose[12][1], pose[15][1])
        if low > 0.0:
            pose = [(pt[0], pt[1] - low) for pt in pose]
        out.append(pose)
    return out


def bake_single_clip(clip_name: str, src_path: str, cfg: dict) -> dict:
    if src_path.endswith(".mocap3d.json"):
        frames_3d, src_fps, anat_h = load_mocap3d_json(src_path)
    else:
        frames_3d, src_fps, anat_h = load_bvh_poses(src_path)

    n_src = len(frames_3d)
    f0 = max(0, min(n_src - 2, int(cfg.get("start_frame", 0))))
    f1 = max(f0 + 1, min(n_src - 1, int(cfg.get("end_frame", n_src - 1))))
    sub = frames_3d[f0:f1 + 1]

    # Échelle uniforme sur la taille anatomique + éventuel léger ajustement optique
    scale = (TARGET_HEAD_CENTER_PX / anat_h) * float(cfg.get("scale_mult", 1.0))
    heading_mode = str(cfg.get("heading", "pelvis"))
    raw_fx, raw_fz = _compute_heading(sub, heading_mode)
    if bool(cfg.get("flip_heading", False)):
        raw_fx, raw_fz = -raw_fx, -raw_fz
    fx, fz = raw_fx, raw_fz
    if "yaw_offset_deg" in cfg:
        rad = math.radians(float(cfg["yaw_offset_deg"]))
        c, s = math.cos(rad), math.sin(rad)
        fx, fz = raw_fx * c - raw_fz * s, raw_fx * s + raw_fz * c

    grounded = bool(cfg.get("grounded", True))
    air_hip_y = float(cfg.get("air_hip_y", -42.0))
    swap_lr = bool(cfg.get("swap_lr", False))
    spine_smooth = float(cfg.get("spine_smooth", 0.90))
    spine_max_camber = float(cfg.get("spine_max_camber_px", 1.3))

    poses_2d, _proj_fwds = _project_frames(sub, scale, fx, fz, swap_lr, grounded, air_hip_y, spine_smooth, spine_max_camber)
    # Distance réelle de déplacement calculée sur l'axe de marche pur (avant yaw 3/4) pour zéro moonwalk
    h0x, _, h0z = sub[0]["hips"]
    root_fwds = [((fr["hips"][0] - h0x) * raw_fx + (fr["hips"][2] - h0z) * raw_fz) * scale for fr in sub]

    # Redressement doux de la posture moyenne du buste (ex. idle fier et droit tout en gardant la respiration Mocap)
    upright_blend = float(cfg.get("upright_torso_blend", 0.0))
    if upright_blend > 0.001 and poses_2d:
        target_lean = math.radians(float(cfg.get("target_torso_lean_deg", 3.5)))
        leans = [math.atan2(p[2][0] - p[0][0], max(1.0, p[0][1] - p[2][1])) for p in poses_2d]
        mean_lean = sum(leans) / len(leans)
        delta_ang = (target_lean - mean_lean) * upright_blend
        ca, sa = math.cos(delta_ang), math.sin(delta_ang)
        fixed_poses: List[List[Vec2]] = []
        for p in poses_2d:
            np = list(p)
            hx, hy = p[0]
            for ji in (1, 2, 3, 4, 5, 6, 7, 8, 9):
                rx, ry = p[ji][0] - hx, p[ji][1] - hy
                np[ji] = (hx + rx * ca - ry * sa, hy + rx * sa + ry * ca)
            fixed_poses.append(np)
        poses_2d = fixed_poses

    # Séparation minimale des appuis, épaules et bras en posture calme (évite le profil collé en 1 seule ligne)
    min_foot_sep = float(cfg.get("min_foot_sep_px", 0.0))
    min_sh_sep = float(cfg.get("min_shoulder_sep_px", 0.0))
    min_hand_sep = float(cfg.get("min_hand_sep_px", 0.0))
    if (min_foot_sep > 0.0 or min_sh_sep > 0.0 or min_hand_sep > 0.0) and poses_2d:
        sep_poses: List[List[Vec2]] = []
        for p in poses_2d:
            np = list(p)
            if min_foot_sep > 0.0:
                cur_sep = np[12][0] - np[15][0]
                if cur_sep < min_foot_sep:
                    add = (min_foot_sep - cur_sep) * 0.5
                    np[10] = (np[10][0] + add * 0.24, np[10][1])
                    np[11] = (np[11][0] + add * 0.62, np[11][1])
                    np[12] = (np[12][0] + add, np[12][1])
                    np[13] = (np[13][0] - add * 0.24, np[13][1])
                    np[14] = (np[14][0] - add * 0.62, np[14][1])
                    np[15] = (np[15][0] - add, np[15][1])
                # Déverrouillage subtil des genoux vers l'avant (+X) façon ref_hero_astrolabe.png
                for ti, ki, fi in ((10, 11, 12), (13, 14, 15)):
                    mid_x = (np[ti][0] + np[fi][0]) * 0.5
                    if np[ki][0] < mid_x + 1.8:
                        np[ki] = (mid_x + 1.8, np[ki][1])
            if min_sh_sep > 0.0:
                cur_sh = np[4][0] - np[7][0]
                if cur_sh < min_sh_sep:
                    add_s = (min_sh_sep - cur_sh) * 0.5
                    np[4] = (np[4][0] + add_s, np[4][1])
                    np[5] = (np[5][0] + add_s * 0.6, np[5][1])
                    np[7] = (np[7][0] - add_s, np[7][1])
                    np[8] = (np[8][0] - add_s * 0.6, np[8][1])
            if min_hand_sep > 0.0:
                cur_h = np[6][0] - np[9][0]
                if cur_h < min_hand_sep:
                    add_h = (min_hand_sep - cur_h) * 0.5
                    np[5] = (np[5][0] + add_h * 0.42, np[5][1])
                    np[6] = (np[6][0] + add_h, np[6][1])
                    np[8] = (np[8][0] - add_h * 0.42, np[8][1])
                    np[9] = (np[9][0] - add_h, np[9][1])
            sep_poses.append(np)
        poses_2d = sep_poses

    # Polish v2 course (balancement bras +35 %, lean +5°, poussée arrière +15 %)
    poses_2d = _apply_run_polish(poses_2d, cfg)

    # Recherche de boucle optimale pour walk / run / idle si demandée
    loop = bool(cfg.get("loop", False))
    cycle_dist_px = abs(root_fwds[-1] - root_fwds[0])
    if loop and "auto_loop_sec" in cfg and not bool(cfg.get("pingpong", False)):
        lo_s, hi_s = float(cfg["auto_loop_sec"][0]), float(cfg["auto_loop_sec"][1])
        li, lj = _find_best_loop_window(poses_2d, src_fps, lo_s, hi_s)
        poses_2d = poses_2d[li:lj + 1]
        cycle_dist_px = abs(root_fwds[lj] - root_fwds[li])

    if bool(cfg.get("pingpong", False)):
        poses_2d = _pingpong_smooth(poses_2d)

    # Offset vertical subtil si spécifié (ex. s'assurer que le pied bas touche exactement y=0 en grounded)
    if grounded and not bool(cfg.get("keep_float", False)):
        lows = sorted(max(p[12][1], p[15][1]) for p in poses_2d)
        base_low = lows[min(len(lows) - 1, int(len(lows) * 0.92))]
        if abs(base_low) > 0.05:
            poses_2d = [[(pt[0], pt[1] - base_low) for pt in p] for p in poses_2d]

    src_dur = max(0.05, (len(poses_2d) - 1) / src_fps)
    out_dur = float(cfg.get("duration", src_dur))
    out_fps = float(cfg.get("fps", 48))
    n_out = max(4, int(round(out_dur * out_fps)))
    remap = cfg.get("remap", None)

    sampled: List[List[Vec2]] = []
    for k in range(n_out):
        u = k / float(n_out) if loop else k / float(max(1, n_out - 1))
        in_u = _eval_remap(u, remap) if remap else u
        sampled.append(_sample_pose(poses_2d, in_u * float(len(poses_2d) - 1)))

    if loop and not bool(cfg.get("pingpong", False)):
        sampled = _make_seamless_loop(sampled, float(cfg.get("crossfade_u", 0.16)))

    contact_f = 0.0
    contact_b = 0.5
    if bool(cfg.get("align_gait_contact", False)):
        sampled, contact_b = _rotate_cycle_to_front_contact(sampled)

    # Décalage horizontal léger optionnel pour garder le centre de masse visuel bien ancré
    if bool(cfg.get("center_x", False)):
        mean_x = sum(sum(pt[0] for pt in p) / len(p) for p in sampled) / len(sampled)
        sampled = [[(pt[0] - mean_x, pt[1]) for pt in p] for p in sampled]

    # Déplacement root horizontal (optionnel sur strike/dodge pour sentir l'élan)
    root_x_shift = float(cfg.get("root_x_shift_max", 0.0))
    if root_x_shift != 0.0:
        for k in range(len(sampled)):
            u = k / float(max(1, len(sampled) - 1))
            # Accentue la fente autour du pic u=0.45
            shift = math.sin(min(1.0, u * 1.15) * math.pi) * root_x_shift
            sampled[k] = [(pt[0] + shift, pt[1]) for pt in sampled[k]]

    if bool(cfg.get("stylized_aerodynamic_skim", False)):
        sampled = _synthesize_aerodynamic_skim(sampled)

    flat_frames: List[List[float]] = []
    for p in sampled:
        row: List[float] = []
        for x, y in p:
            row.append(round(x, 1))
            row.append(round(y, 1))
        flat_frames.append(row)

    # Mesures de contrôle
    head_ys = [-p[3][1] for p in sampled]
    avg_speed_px = cycle_dist_px / max(0.05, out_dur)
    return {
        "source": str(cfg.get("source_label", os.path.basename(src_path))),
        "loop": loop,
        "fps": round(out_fps, 2),
        "duration": round(out_dur, 4),
        "cycle_dist_px": round(float(cfg.get("cycle_dist_override", cycle_dist_px)), 1),
        "avg_speed_px": round(avg_speed_px, 1),
        "contacts": [contact_f, contact_b] if clip_name in ("walk", "run") else [],
        "head_h_px": [round(min(head_ys), 1), round(max(head_ys), 1)],
        "frames": flat_frames,
    }


def render_preview(baked: dict, out_path: str) -> None:
    from PIL import Image, ImageDraw

    clips = baked["clips"]
    names = list(clips.keys())
    cols = 8
    cw, ch = 128, 134
    img = Image.new("RGB", (170 + cols * cw, len(names) * ch), (3, 4, 8))
    dr = ImageDraw.Draw(img)

    def quad_pts(p0: Vec2, c: Vec2, p1: Vec2, steps: int = 8) -> List[Vec2]:
        pts = []
        for s in range(steps + 1):
            t = s / float(steps)
            u = 1.0 - t
            pts.append((u * u * p0[0] + 2 * u * t * c[0] + t * t * p1[0], u * u * p0[1] + 2 * u * t * c[1] + t * t * p1[1]))
        return pts

    def limb_ctrl(a: Vec2, b: Vec2, c: Vec2) -> Vec2:
        # Contrôle quadratique adapté à l'angle (arrondi organique sans gonfler sur les plis très serrés)
        d0x, d0y = a[0] - b[0], a[1] - b[1]
        d1x, d1y = c[0] - b[0], c[1] - b[1]
        l0, l1 = math.hypot(d0x, d0y) or 1.0, math.hypot(d1x, d1y) or 1.0
        cos_a = max(-1.0, min(1.0, (d0x * d1x + d0y * d1y) / (l0 * l1)))
        sharp = max(0.0, min(1.0, (cos_a + 0.15) / 1.15))
        pull = 0.72 * (1.0 - sharp) + 0.48 * sharp
        pass_ctrl = (2.0 * b[0] - 0.5 * (a[0] + c[0]), 2.0 * b[1] - 0.5 * (a[1] + c[1]))
        return (b[0] * (1.0 - pull) + pass_ctrl[0] * pull, b[1] * (1.0 - pull) + pass_ctrl[1] * pull)

    for r, nm in enumerate(names):
        cl = clips[nm]
        frs = cl["frames"]
        nf = len(frs)
        y_base = r * ch + ch - 22
        dr.line([(0, r * ch + ch - 1), (img.width, r * ch + ch - 1)], fill=(20, 28, 44))
        dr.text(
            (10, r * ch + 14),
            f"{nm}\n{cl['source']}\n{nf}f @ {cl['fps']:.0f}Hz ({cl['duration']:.2f}s)\n"
            f"loop={cl['loop']} dist={cl['cycle_dist_px']}px\nhead={cl['head_h_px']}px",
            fill=(242, 210, 155),
        )
        for ci in range(cols):
            fi = int(ci * (nf - 1) / max(1, cols - 1))
            row = frs[fi]
            pts = [(row[k * 2], row[k * 2 + 1]) for k in range(16)]
            cx = 170 + ci * cw + cw // 2
            dr.line([(170 + ci * cw, y_base), (170 + (ci + 1) * cw, y_base)], fill=(45, 58, 82))
            dr.line([(170 + ci * cw, y_base - 88), (170 + (ci + 1) * cw, y_base - 88)], fill=(22, 28, 40))

            def sc(p: Vec2) -> Vec2:
                return (cx + p[0], y_base + p[1])

            # Rendu aperçu en demi-membres géométriques nets (zéro courbe nouille)
            for i0, i1, i2 in [(7, 8, 9), (13, 14, 15)]:
                a, b, c_pt = sc(pts[i0]), sc(pts[i1]), sc(pts[i2])
                dr.line([a, b, c_pt], fill=(125, 148, 182), width=1)
            hip, sp, nk, hd = sc(pts[0]), sc(pts[1]), sc(pts[2]), sc(pts[3])
            dr.line([hip, sp, nk], fill=(245, 250, 255), width=2)
            for i0, i1, i2 in [(4, 5, 6), (10, 11, 12)]:
                a, b, c_pt = sc(pts[i0]), sc(pts[i1]), sc(pts[i2])
                dr.line([a, b, c_pt], fill=(248, 252, 255), width=2)
            for ji in (0, 2, 5, 8, 11, 14):
                jp = sc(pts[ji])
                dr.ellipse([jp[0] - 1, jp[1] - 1, jp[0] + 1, jp[1] + 1], fill=(230, 196, 138))
            for ei in (3, 6, 9, 12, 15):
                ep = sc(pts[ei])
                dr.ellipse([ep[0] - 2, ep[1] - 2, ep[0] + 2, ep[1] + 2], fill=(242, 210, 155))
            dr.ellipse([hd[0] - 7, hd[1] - 7, hd[0] + 7, hd[1] + 7], outline=(248, 252, 255), width=1)
            dr.ellipse([hd[0] - 10, hd[1] - 10, hd[0] + 10, hd[1] + 10], outline=(242, 210, 155), width=1)
            dr.text((170 + ci * cw + 4, r * ch + 4), f"f{fi}", fill=(100, 122, 155))

    img.save(out_path)
    print(f"Preview saved -> {out_path} ({img.width}x{img.height})")


def main() -> int:
    script_dir = os.path.dirname(os.path.abspath(__file__))
    labo_dir = os.path.dirname(script_dir)

    ap = argparse.ArgumentParser(description="Bake 2D mocap clips (BVH / .mocap3d.json) to JSON for AstrolabeHeroRig.")
    ap.add_argument("--raw-dir", default=os.path.join(labo_dir, "mocap_raw"))
    ap.add_argument("--out", default=os.path.join(labo_dir, "hero", "hero_motion_clips.json"))
    ap.add_argument("--preview", default="", help="Chemin PNG optionnel (nécessite Pillow)")
    args = ap.parse_args()

    manifest_path = os.path.join(args.raw_dir, "mocap_manifest.json")
    manifest: Dict[str, dict] = {}
    if os.path.isfile(manifest_path):
        with open(manifest_path, "r", encoding="utf-8") as f:
            manifest = json.load(f).get("clips", {})

    # Découverte automatique des fichiers .bvh et .mocap3d.json dans raw_dir
    discovered: Dict[str, str] = {}
    for p in sorted(glob.glob(os.path.join(args.raw_dir, "*.bvh")) + glob.glob(os.path.join(args.raw_dir, "*.mocap3d.json"))):
        base = os.path.basename(p)
        if base.endswith(".mocap3d.json"):
            stem = base[:-len(".mocap3d.json")].lower()
        else:
            stem = os.path.splitext(base)[0].lower()
        # Si un .mocap3d.json (export Mixamo FBX/GLB) porte le même nom qu'un .bvh, il le remplace
        discovered[stem] = p

    clip_names = list(dict.fromkeys(list(manifest.keys()) + list(discovered.keys())))
    if not clip_names:
        print(f"ERREUR: aucun clip trouvé dans {args.raw_dir}", file=sys.stderr)
        return 1

    baked_clips: Dict[str, dict] = {}
    for cname in clip_names:
        cfg = dict(DEFAULT_CLIP_PRESETS.get(cname, {}))
        m_cfg = manifest.get(cname, {})
        if cname in discovered and ("file" not in m_cfg or not m_cfg.get("lock_manifest", False)):
            src_path = discovered[cname]
            if m_cfg.get("file", "") == os.path.basename(src_path):
                cfg.update(m_cfg)
        elif "file" in m_cfg:
            src_path = os.path.join(args.raw_dir, m_cfg["file"])
            cfg.update(m_cfg)
        else:
            src_path = discovered[cname]

        if not os.path.isfile(src_path):
            print(f"ATTENTION: source introuvable pour '{cname}': {src_path}", file=sys.stderr)
            continue

        baked_clips[cname] = bake_single_clip(cname, src_path, cfg)
        bc = baked_clips[cname]
        print(f"  [OK] {cname:12s} <- {os.path.basename(src_path):22s} | {len(bc['frames']):3d}f @ {bc['fps']:4.0f}Hz | {bc['duration']:.2f}s | dist={bc['cycle_dist_px']:5.1f}px | head={bc['head_h_px']}")

    payload = {
        "version": 1,
        "joint_order": JOINT_ORDER,
        "target_head_center_px": TARGET_HEAD_CENTER_PX,
        "credits": "CMU Graphics Lab Motion Capture Database (public domain, BVH conversion via cgspeed / una-dinosauria/cmu-mocap)",
        "clips": baked_clips,
    }
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    raw_json = json.dumps(payload, separators=(",", ":"), ensure_ascii=False)
    with open(args.out, "w", encoding="utf-8") as f:
        f.write(raw_json)
    size_kb = len(raw_json.encode("utf-8")) / 1024.0
    print(f"\nExported {len(baked_clips)} clips -> {args.out} ({size_kb:.1f} KB)")

    if args.preview:
        render_preview(payload, args.preview)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
