class_name StudioPoseLibrary
extends RefCounted

## Bibliothèque de poses canoniques + 12 primitives paramétriques vivantes (Couche 1).
## Calibrée sur les ratios et inclinaisons mesurés dans test1_rig_lab/tracks_pinned.json.
## Toutes les poses locales sont définies facing = +1, racine (0, 0) au sol sous le bassin.

const BASE_POSES_PATH := "res://studio_avm/poses/base_poses.json"
const POINT_KEYS := [
	"head_c", "neck", "mid_spine", "hip",
	"el_L", "hand_L", "el_R", "hand_R",
	"kn_L", "foot_L", "kn_R", "foot_R",
]

static var _loaded: bool = false
static var _poses: Dictionary = {}
static var _rest_lengths: Dictionary = {}


static func ensure_loaded() -> void:
	if _loaded:
		return
	var f := FileAccess.open(BASE_POSES_PATH, FileAccess.READ)
	if f == null:
		push_error("StudioPoseLibrary: cannot open %s" % BASE_POSES_PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("StudioPoseLibrary: invalid JSON in %s" % BASE_POSES_PATH)
		return
	_rest_lengths = parsed.get("meta", {}).get("rest_lengths", {})
	var raw_poses: Dictionary = parsed.get("poses", {})
	for pname in raw_poses.keys():
		_poses[str(pname)] = _dict_to_pose(raw_poses[pname])
	_loaded = true


static func _dict_to_pose(d: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"head_rx": float(d.get("head_rx", 20.0)),
		"head_ry": float(d.get("head_ry", 20.0)),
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
		"head_rx": float(p.get("head_rx", 20.0)),
		"head_ry": float(p.get("head_ry", 20.0)),
		"head_tilt": float(p.get("head_tilt", 0.0)),
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		out[k] = p.get(k, Vector2.ZERO)
	if p.has("smear_arcs") and p["smear_arcs"] is Array:
		out["smear_arcs"] = (p["smear_arcs"] as Array).duplicate(true)
	return out


static func blend_poses(a: Dictionary, b: Dictionary, u_raw: float) -> Dictionary:
	var u: float = u_raw
	var out: Dictionary = {
		"head_rx": lerpf(float(a.get("head_rx", 20.0)), float(b.get("head_rx", 20.0)), u),
		"head_ry": lerpf(float(a.get("head_ry", 20.0)), float(b.get("head_ry", 20.0)), u),
		"head_tilt": lerpf(float(a.get("head_tilt", 0.0)), float(b.get("head_tilt", 0.0)), u),
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		var pa: Vector2 = a.get(k, Vector2.ZERO)
		var pb: Vector2 = b.get(k, Vector2.ZERO)
		out[k] = pa.lerp(pb, u)
	return out


static func apply_custom_poses(custom_dict: Dictionary) -> void:
	ensure_loaded()
	for pname in custom_dict.keys():
		if custom_dict[pname] is Dictionary:
			_poses[str(pname)] = _dict_to_pose(custom_dict[pname])


static func to_world_pose(local_pose: Dictionary, root_world: Vector2, facing: float, scale_f: float) -> Dictionary:
	## Convertit une pose locale (+1) vers le monde SANS scale.x négatif.
	var fs: float = 1.0 if facing >= 0.0 else -1.0
	var sc: float = maxf(0.1, scale_f)
	var out: Dictionary = {
		"head_rx": maxf(4.0, float(local_pose.get("head_rx", 20.0)) * sc),
		"head_ry": maxf(4.0, float(local_pose.get("head_ry", 20.0)) * sc),
		"head_tilt": float(local_pose.get("head_tilt", 0.0)) * fs,
		"smear_arcs": [],
	}
	for k in POINT_KEYS:
		var lp: Vector2 = local_pose.get(k, Vector2.ZERO)
		out[k] = root_world + Vector2(lp.x * fs * sc, lp.y * sc)
	return out


static func eval_primitive(prim_name: String, t: float, params: Dictionary = {}) -> Dictionary:
	## 12 primitives paramétriques vivantes (Couche 1).
	ensure_loaded()
	var speed: float = float(params.get("speed", 1.0))
	var amp: float = float(params.get("amp", 1.0))
	match prim_name:
		"idle_breathe":
			var base: Dictionary = get_pose(str(params.get("base_pose", "idle_ready")))
			var br: float = sin(t * 2.4 * speed) * amp
			var sway: float = sin(t * 1.2 * speed + 0.5) * 1.8 * amp
			base["hip"] = base["hip"] + Vector2(sway * 0.5, br * 1.8)
			base["mid_spine"] = base["mid_spine"] + Vector2(sway * 0.7, br * 2.6)
			base["neck"] = base["neck"] + Vector2(sway, br * 3.4)
			base["head_c"] = base["head_c"] + Vector2(sway * 1.15, br * 3.8)
			base["head_tilt"] = float(base["head_tilt"]) + sin(t * 1.2 * speed) * 0.03 * amp
			base["el_L"] = base["el_L"] + Vector2(-br * 0.8, br * 2.5)
			base["hand_L"] = base["hand_L"] + Vector2(-br * 1.1, br * 3.2)
			base["el_R"] = base["el_R"] + Vector2(br * 0.8, br * 2.4)
			base["hand_R"] = base["hand_R"] + Vector2(br * 1.0, br * 3.1)
			return base

		"walk":
			var ph: float = fposmod(t * 1.45 * speed, 1.0)
			var p: Dictionary = _sample_cycle(
				["run_contact_L", "run_passing_L", "run_contact_R", "run_passing_R"],
				ph
			)
			var calm: Dictionary = get_pose("idle_ready")
			return blend_poses(calm, p, clampf(0.48 * amp, 0.25, 0.65))

		"run_lean":
			var ph: float = fposmod(t * 1.85 * speed, 1.0)
			var p: Dictionary = _sample_cycle(
				["run_contact_L", "run_passing_L", "run_air_L", "run_contact_R", "run_passing_R", "run_air_R"],
				ph
			)
			var extra_lean: float = clampf(float(params.get("lean_deg", 0.0)), -15.0, 22.0) * 0.45 * amp
			if absf(extra_lean) > 0.01:
				p["mid_spine"] = p["mid_spine"] + Vector2(extra_lean * 0.35, 0.0)
				p["neck"] = p["neck"] + Vector2(extra_lean * 0.70, 2.0)
				p["head_c"] = p["head_c"] + Vector2(extra_lean, 4.0)
			return p

		"jump_arc":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.14:
				return blend_poses(get_pose("crouch_anticipation"), get_pose("jump_launch"), u / 0.14)
			elif u < 0.50:
				return blend_poses(get_pose("jump_launch"), get_pose("jump_apex"), (u - 0.14) / 0.36)
			else:
				return blend_poses(get_pose("jump_apex"), get_pose("fall_dive"), (u - 0.50) / 0.50)

		"land_recover":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.12:
				return blend_poses(get_pose("fall_dive"), get_pose("land_absorb"), StudioTimingCurves.eval(u / 0.12, "SNAP_OUT"))
			return blend_poses(get_pose("land_absorb"), get_pose("idle_ready"), StudioTimingCurves.eval((u - 0.12) / 0.88, "SMOOTH"))

		"turn_pivot":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.5:
				return blend_poses(get_pose("skid_brake"), get_pose("turn_pivot_mid"), u / 0.5)
			return blend_poses(get_pose("turn_pivot_mid"), get_pose("idle_ready"), (u - 0.5) / 0.5)

		"dash_dart":
			var p: Dictionary = get_pose("dash_streak")
			var vib: float = sin(t * 28.0 * speed) * 2.2 * amp
			p["foot_L"] = p["foot_L"] + Vector2(0.0, vib)
			p["foot_R"] = p["foot_R"] + Vector2(0.0, -vib)
			return p

		"guard_brace":
			var p: Dictionary = get_pose(str(params.get("variant", "guard_high")))
			var br: float = sin(t * 3.8 * speed) * 1.6 * amp
			p["hip"] = p["hip"] + Vector2(0.0, br)
			p["neck"] = p["neck"] + Vector2(0.0, br * 1.2)
			p["head_c"] = p["head_c"] + Vector2(0.0, br * 1.2)
			return p

		"windup_strike":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.42:
				return blend_poses(get_pose("idle_ready"), get_pose("windup_punch"), StudioTimingCurves.eval(u / 0.42, "SMOOTH"))
			elif u < 0.58:
				return blend_poses(get_pose("windup_punch"), get_pose("strike_lunge"), StudioTimingCurves.eval((u - 0.42) / 0.16, "SNAP_OUT"))
			else:
				return blend_poses(get_pose("strike_lunge"), get_pose("idle_ready"), StudioTimingCurves.eval((u - 0.58) / 0.42, "SMOOTH"))

		"throw_followthrough":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.45:
				return blend_poses(get_pose("idle_ready"), get_pose("throw_windup"), StudioTimingCurves.eval(u / 0.45, "SMOOTH"))
			elif u < 0.62:
				return blend_poses(get_pose("throw_windup"), get_pose("throw_release"), StudioTimingCurves.eval((u - 0.45) / 0.17, "SNAP_OUT"))
			else:
				return blend_poses(get_pose("throw_release"), get_pose("idle_ready"), StudioTimingCurves.eval((u - 0.62) / 0.38, "SMOOTH"))

		"recoil_knockback":
			var u: float = clampf(float(params.get("u", t)), 0.0, 1.0)
			if u < 0.30:
				return blend_poses(get_pose("idle_ready"), get_pose("recoil_hit"), StudioTimingCurves.eval(u / 0.30, "SNAP_OUT"))
			return blend_poses(get_pose("recoil_hit"), get_pose("guard_low"), StudioTimingCurves.eval((u - 0.30) / 0.70, "SMOOTH"))

		"push_strain":
			var p: Dictionary = get_pose("push_heavy")
			var strain: float = sin(t * 9.5 * speed) * 2.5 * amp
			p["hip"] = p["hip"] + Vector2(strain, absf(strain) * 0.6)
			p["mid_spine"] = p["mid_spine"] + Vector2(strain * 1.1, 0.0)
			p["neck"] = p["neck"] + Vector2(strain * 0.8, 0.0)
			p["head_c"] = p["head_c"] + Vector2(strain * 0.8, 0.0)
			return p

		_:
			return get_pose("idle_ready")


static func _sample_cycle(names: Array, ph: float) -> Dictionary:
	var n: int = names.size()
	var fidx: float = fposmod(ph, 1.0) * float(n)
	var i0: int = int(floorf(fidx)) % n
	var i1: int = (i0 + 1) % n
	var frac: float = fidx - floorf(fidx)
	return blend_poses(get_pose(str(names[i0])), get_pose(str(names[i1])), frac)
