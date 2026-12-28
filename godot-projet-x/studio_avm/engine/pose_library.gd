class_name StudioPoseLibrary
extends RefCounted

## Bibliothèque v3 — 17 clips Alan Becker réels (becker_clips.json, proportions 3,4 têtes,
## head_r = 32 px, stroke_w = 13.2 px) + 34 poses canoniques + Blend FK Angulaire avec
## Overlapping Action hiérarchique.

const BASE_POSES_PATH := "res://studio_avm/poses/base_poses.json"
const BECKER_CLIPS_PATH := "res://studio_avm/poses/becker_clips.json"

const POINT_KEYS := [
	"head_c", "neck", "mid_spine", "hip",
	"el_L", "hand_L", "el_R", "hand_R",
	"kn_L", "foot_L", "kn_R", "foot_R",
]

const LEGACY_ALIASES := {
	"dash_dart": "run_lean",
	"guard_brace": "sword_parry_slide",
	"windup_strike": "sword_slash_overhead",
	"throw_followthrough": "sword_counter_thrust",
	"recoil_knockback": "sword_parry_slide",
	"push_strain": "snap_lunge",
}

static var _loaded: bool = false
static var _poses: Dictionary = {}
static var _clips: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(BASE_POSES_PATH):
		var f := FileAccess.open(BASE_POSES_PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				var raw_poses: Dictionary = parsed.get("poses", {})
				for pname in raw_poses.keys():
					_poses[str(pname)] = _dict_to_pose(raw_poses[pname])
	if FileAccess.file_exists(BECKER_CLIPS_PATH):
		var fc := FileAccess.open(BECKER_CLIPS_PATH, FileAccess.READ)
		if fc != null:
			var cparsed = JSON.parse_string(fc.get_as_text())
			fc.close()
			if cparsed is Dictionary:
				var raw_c: Dictionary = cparsed.get("clips", {})
				for cname in raw_c.keys():
					var rc: Dictionary = raw_c[cname]
					var frames: Array[Dictionary] = []
					for rf in rc.get("frames", []):
						if rf is Dictionary:
							frames.append(_dict_to_pose(rf))
					if not frames.is_empty():
						_clips[str(cname)] = {
							"loop": bool(rc.get("loop", false)),
							"fps": float(rc.get("fps", 24.0)),
							"cycle_dist": float(rc.get("cycle_dist", 0.0)),
							"frames": frames,
						}


static func _dict_to_pose(d: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"head_rx": float(d.get("head_rx", 32.0)),
		"head_ry": float(d.get("head_ry", 32.0)),
		"head_tilt": float(d.get("head_tilt", 0.0)),
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		var arr = d.get(k, [0.0, 0.0])
		if arr is Vector2:
			out[k] = arr
		elif arr is Array and arr.size() >= 2:
			out[k] = Vector2(float(arr[0]), float(arr[1]))
		else:
			out[k] = Vector2.ZERO
	return out


static func has_pose(name: String) -> bool:
	ensure_loaded()
	return _poses.has(name)


static func get_pose_names() -> PackedStringArray:
	ensure_loaded()
	var arr := PackedStringArray()
	for k in _poses.keys():
		arr.append(str(k))
	return arr


static func get_pose(name: String) -> Dictionary:
	ensure_loaded()
	if not _poses.has(name):
		return clone_pose(_poses.get("idle_ready", {}))
	return clone_pose(_poses[name])


static func clone_pose(p: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"head_rx": float(p.get("head_rx", 32.0)),
		"head_ry": float(p.get("head_ry", 32.0)),
		"head_tilt": float(p.get("head_tilt", 0.0)),
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		out[k] = p.get(k, Vector2.ZERO)
	if p.has("smear_arcs") and p["smear_arcs"] is Array:
		out["smear_arcs"] = (p["smear_arcs"] as Array).duplicate(true)
	return out


static func _lerp_bone(pa: Vector2, ca: Vector2, pb: Vector2, cb: Vector2, u: float) -> Vector2:
	var va: Vector2 = ca - pa
	var vb: Vector2 = cb - pb
	var la: float = va.length()
	var lb: float = vb.length()
	if la < 0.5 or lb < 0.5:
		return va.lerp(vb, u)
	var ang: float = lerp_angle(va.angle(), vb.angle(), u)
	var ln: float = lerpf(la, lb, u)
	return Vector2(cos(ang), sin(ang)) * ln


static func blend_poses(a: Dictionary, b: Dictionary, u_raw: float, overlap_strength: float = 0.0) -> Dictionary:
	var u: float = clampf(u_raw, 0.0, 1.0)
	if u <= 0.0001:
		return clone_pose(a)
	if u >= 0.9999:
		return clone_pose(b)

	var ov: float = clampf(overlap_strength, 0.0, 0.35)
	var u_hip: float = clampf(u * (1.0 + ov * 0.6), 0.0, 1.0)
	var u_sp: float = u
	var u_prx: float = clampf((u - ov * 0.25) / maxf(0.1, 1.0 - ov * 0.25), 0.0, 1.0)
	var u_dst: float = clampf((u - ov * 0.55) / maxf(0.1, 1.0 - ov * 0.55), 0.0, 1.0)

	var hip_a: Vector2 = a["hip"]; var hip_b: Vector2 = b["hip"]
	var hip: Vector2 = hip_a.lerp(hip_b, u_hip)
	var mid_sp: Vector2 = hip + _lerp_bone(hip_a, a["mid_spine"], hip_b, b["mid_spine"], u_sp)
	var neck: Vector2 = mid_sp + _lerp_bone(a["mid_spine"], a["neck"], b["mid_spine"], b["neck"], u_prx)
	var head_c: Vector2 = neck + _lerp_bone(a["neck"], a["head_c"], b["neck"], b["head_c"], u_dst)

	var sh_a: Vector2 = (a["neck"] as Vector2).lerp(a["mid_spine"], 0.28)
	var sh_b: Vector2 = (b["neck"] as Vector2).lerp(b["mid_spine"], 0.28)
	var sh: Vector2 = neck.lerp(mid_sp, 0.28)

	var el_l: Vector2 = sh + _lerp_bone(sh_a, a["el_L"], sh_b, b["el_L"], u_prx)
	var hand_l: Vector2 = el_l + _lerp_bone(a["el_L"], a["hand_L"], b["el_L"], b["hand_L"], u_dst)
	var el_r: Vector2 = sh + _lerp_bone(sh_a, a["el_R"], sh_b, b["el_R"], u_prx)
	var hand_r: Vector2 = el_r + _lerp_bone(a["el_R"], a["hand_R"], b["el_R"], b["hand_R"], u_dst)

	var kn_l: Vector2 = hip + _lerp_bone(hip_a, a["kn_L"], hip_b, b["kn_L"], u_prx)
	var foot_l: Vector2 = kn_l + _lerp_bone(a["kn_L"], a["foot_L"], b["kn_L"], b["foot_L"], u_dst)
	var kn_r: Vector2 = hip + _lerp_bone(hip_a, a["kn_R"], hip_b, b["kn_R"], u_prx)
	var foot_r: Vector2 = kn_r + _lerp_bone(a["kn_R"], a["foot_R"], b["kn_R"], b["foot_R"], u_dst)

	return {
		"hip": hip, "mid_spine": mid_sp, "neck": neck, "head_c": head_c,
		"el_L": el_l, "hand_L": hand_l, "el_R": el_r, "hand_R": hand_r,
		"kn_L": kn_l, "foot_L": foot_l, "kn_R": kn_r, "foot_R": foot_r,
		"head_rx": lerpf(float(a.get("head_rx", 32.0)), float(b.get("head_rx", 32.0)), u_dst),
		"head_ry": lerpf(float(a.get("head_ry", 32.0)), float(b.get("head_ry", 32.0)), u_dst),
		"head_tilt": lerp_angle(float(a.get("head_tilt", 0.0)), float(b.get("head_tilt", 0.0)), u_dst),
		"smear_arcs": [],
	}


static func apply_custom_poses(custom_dict: Dictionary) -> void:
	ensure_loaded()
	for pname in custom_dict.keys():
		if custom_dict[pname] is Dictionary:
			_poses[str(pname)] = _dict_to_pose(custom_dict[pname])


static func to_world_pose(local_pose: Dictionary, root_world: Vector2, facing: float, scale_f: float) -> Dictionary:
	var fs: float = 1.0 if facing >= 0.0 else -1.0
	var sc: float = maxf(0.1, scale_f)
	var out: Dictionary = {
		"head_rx": maxf(5.0, float(local_pose.get("head_rx", 32.0)) * sc),
		"head_ry": maxf(5.0, float(local_pose.get("head_ry", 32.0)) * sc),
		"head_tilt": float(local_pose.get("head_tilt", 0.0)) * fs,
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		var lp: Vector2 = local_pose.get(k, Vector2.ZERO)
		out[k] = root_world + Vector2(lp.x * fs * sc, lp.y * sc)
	return out


static func eval_primitive(prim_name: String, t: float, params: Dictionary = {}) -> Dictionary:
	ensure_loaded()
	var cname: String = str(LEGACY_ALIASES.get(prim_name, prim_name))
	if not _clips.has(cname):
		return get_pose("idle_ready")
	var clip: Dictionary = _clips[cname]
	var frames: Array = clip["frames"]
	var n: int = frames.size()
	if n == 1:
		return clone_pose(frames[0])

	var is_loop: bool = bool(clip["loop"])
	var speed: float = float(params.get("speed", 1.0))
	var cycle_dist: float = float(clip.get("cycle_dist", 0.0))
	var dist_px: float = float(params.get("dist_px", 0.0))
	var u: float = clampf(float(params.get("u", 0.0)), 0.0, 1.0)

	var fidx: float
	var i0: int
	var i1: int
	if is_loop:
		var ph: float
		if cycle_dist > 1.0 and params.has("dist_px") and dist_px > 1.0:
			ph = dist_px / cycle_dist
		else:
			var dur: float = maxf(0.2, float(n) / float(clip["fps"]))
			ph = (t * speed) / dur
		fidx = fposmod(ph, 1.0) * float(n)
		i0 = int(floorf(fidx)) % n
		i1 = (i0 + 1) % n
	else:
		var use_u: float = u if params.has("u") else clampf((t * speed) / maxf(0.1, float(n) / float(clip["fps"])), 0.0, 1.0)
		fidx = use_u * float(n - 1)
		i0 = clampi(int(floorf(fidx)), 0, n - 1)
		i1 = clampi(i0 + 1, 0, n - 1)

	return blend_poses(frames[i0], frames[i1], fidx - floorf(fidx), 0.0)
