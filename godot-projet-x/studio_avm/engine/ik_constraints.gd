class_name StudioIKConstraints
extends RefCounted

## Solveur de contraintes cinématiques exactes v3 (proportions 3,4 têtes Alan Becker :
## thigh = 44, shin = 44, upper_arm = 38, forearm = 38, spine = 68).


static func solve_two_bone(root: Vector2, target: Vector2, l1: float, l2: float, bend_dir: Vector2) -> Vector2:
	var to_t: Vector2 = target - root
	var dist: float = to_t.length()
	if dist < 0.001:
		return root + bend_dir.normalized() * l1
	var min_d: float = absf(l1 - l2) + 0.5
	var max_d: float = (l1 + l2) * 0.998
	var d_clamped: float = clampf(dist, min_d, max_d)
	var dir: Vector2 = to_t / dist
	var cos_a: float = clampf((l1 * l1 + d_clamped * d_clamped - l2 * l2) / maxf(0.001, 2.0 * l1 * d_clamped), -1.0, 1.0)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var perp := Vector2(-dir.y, dir.x)
	if perp.dot(bend_dir) < 0.0:
		perp = -perp
	return root + (dir * cos_a + perp * sin_a) * l1


static func apply_constraints(
	pose_world: Dictionary,
	constraints: Array,
	world_lookup: Callable,
	facing: float,
	scale_f: float
) -> Dictionary:
	var fs: float = 1.0 if facing >= 0.0 else -1.0
	var sc: float = maxf(0.1, scale_f)
	var thigh: float = 44.0 * sc
	var shin: float = 44.0 * sc
	var uarm: float = 38.0 * sc
	var farm: float = 38.0 * sc
	var max_leg: float = (thigh + shin) * 0.985
	var max_arm: float = (uarm + farm) * 0.985

	var p: Dictionary = StudioPoseLibrary.clone_pose(pose_world)

	for c in constraints:
		if not (c is Dictionary):
			continue
		var ctype: String = str(c.get("type", ""))
		var w: float = clampf(float(c.get("weight", 1.0)), 0.0, 1.0)
		if w <= 0.001:
			continue
		if ctype == "pin_foot_L" or ctype == "pin_foot_R":
			var target: Vector2 = _resolve_target(c.get("target"), world_lookup)
			if not target.is_finite():
				continue
			var f_key: String = "foot_L" if ctype == "pin_foot_L" else "foot_R"
			var k_key: String = "kn_L" if ctype == "pin_foot_L" else "kn_R"
			var locked_f: Vector2 = (p[f_key] as Vector2).lerp(target, w)
			var hip: Vector2 = p["hip"]
			var d_hf: float = hip.distance_to(locked_f)
			if d_hf > max_leg:
				var shift: Vector2 = (locked_f - hip).normalized() * (d_hf - max_leg) * w
				for mv in ["hip", "mid_spine", "neck", "head_c", "el_L", "hand_L", "el_R", "hand_R"]:
					p[mv] = p[mv] + shift
				hip = p["hip"]
			p[f_key] = locked_f
			p[k_key] = solve_two_bone(hip, locked_f, thigh, shin, Vector2(fs, -0.18))

	for c in constraints:
		if not (c is Dictionary):
			continue
		var ctype: String = str(c.get("type", ""))
		var w: float = clampf(float(c.get("weight", 1.0)), 0.0, 1.0)
		if w <= 0.001:
			continue
		if ctype == "ik_hand_L" or ctype == "ik_hand_R":
			var target: Vector2 = _resolve_target(c.get("target"), world_lookup)
			if not target.is_finite():
				continue
			_apply_coupled_hand_ik(p, ctype == "ik_hand_L", target, w, fs, sc, uarm, farm, max_arm, bool(c.get("allow_step", false)))
		elif ctype == "two_hand_grip":
			var t_l: Vector2 = _resolve_target(c.get("target_L"), world_lookup)
			var t_r: Vector2 = _resolve_target(c.get("target_R"), world_lookup)
			if t_l.is_finite() and t_r.is_finite():
				var mid_t: Vector2 = (t_l + t_r) * 0.5
				var sh0: Vector2 = (p["neck"] as Vector2).lerp(p["mid_spine"], 0.28)
				var reach_d: float = sh0.distance_to(mid_t)
				if reach_d > max_arm * 0.88:
					_lean_spine_toward(p, mid_t, clampf((reach_d - max_arm * 0.88) / maxf(1.0, max_arm * 0.55), 0.0, 0.85) * w, fs, sc)
				var sh: Vector2 = (p["neck"] as Vector2).lerp(p["mid_spine"], 0.28)
				var hl: Vector2 = t_l if sh.distance_to(t_l) <= max_arm else sh + (t_l - sh).normalized() * max_arm
				var hr: Vector2 = t_r if sh.distance_to(t_r) <= max_arm else sh + (t_r - sh).normalized() * max_arm
				p["hand_L"] = (p["hand_L"] as Vector2).lerp(hl, w)
				p["el_L"] = solve_two_bone(sh, p["hand_L"], uarm, farm, Vector2(-fs * 0.35, 0.94))
				p["hand_R"] = (p["hand_R"] as Vector2).lerp(hr, w)
				p["el_R"] = solve_two_bone(sh, p["hand_R"], uarm, farm, Vector2(-fs * 0.35, 0.94))

	for c in constraints:
		if not (c is Dictionary):
			continue
		if str(c.get("type", "")) == "look_at":
			var target: Vector2 = _resolve_target(c.get("target"), world_lookup)
			if target.is_finite():
				var w: float = clampf(float(c.get("weight", 1.0)), 0.0, 1.0)
				var d: Vector2 = target - (p["head_c"] as Vector2)
				if d.length_squared() > 4.0:
					var desired_tilt: float = clampf(atan2(d.y, maxf(12.0, absf(d.x))) * fs, -0.45, 0.45)
					p["head_tilt"] = lerpf(float(p["head_tilt"]), desired_tilt, w)

	return p


static func _apply_coupled_hand_ik(
	p: Dictionary, is_left: bool, target: Vector2, w: float,
	fs: float, sc: float, uarm: float, farm: float, max_arm: float, allow_step: bool
) -> void:
	var sh: Vector2 = (p["neck"] as Vector2).lerp(p["mid_spine"], 0.28)
	var dist: float = sh.distance_to(target)
	if dist > max_arm * 0.90:
		var lean_u: float = clampf((dist - max_arm * 0.90) / maxf(1.0, max_arm * 0.65), 0.0, 1.0) * w
		_lean_spine_toward(p, target, lean_u, fs, sc)
		sh = (p["neck"] as Vector2).lerp(p["mid_spine"], 0.28)
		dist = sh.distance_to(target)
		if allow_step and dist > max_arm:
			var step_shift := Vector2(target.x - sh.x, 0.0).limit_length(dist - max_arm * 0.95) * w
			for k in StudioPoseLibrary.POINT_KEYS:
				p[k] = p[k] + step_shift
			sh = (p["neck"] as Vector2).lerp(p["mid_spine"], 0.28)

	var h_key: String = "hand_L" if is_left else "hand_R"
	var e_key: String = "el_L" if is_left else "el_R"
	var desired_h: Vector2 = target if sh.distance_to(target) <= max_arm else sh + (target - sh).normalized() * max_arm
	p[h_key] = (p[h_key] as Vector2).lerp(desired_h, w)
	p[e_key] = solve_two_bone(sh, p[h_key], uarm, farm, Vector2(-fs * 0.55, 0.85))


static func _lean_spine_toward(p: Dictionary, target: Vector2, u: float, fs: float, sc: float) -> void:
	var hip: Vector2 = p["hip"]
	var spine_len: float = 68.0 * sc
	var dir: Vector2 = target - hip
	if dir.length_squared() < 1.0:
		return
	var desired_ang: float = clampf(atan2(dir.x, -dir.y), -0.68, 0.68)
	if fs > 0.0:
		desired_ang = clampf(desired_ang, -0.35, 0.68)
	else:
		desired_ang = clampf(desired_ang, -0.68, 0.35)
	var cur_vec: Vector2 = (p["neck"] as Vector2) - hip
	var cur_ang: float = atan2(cur_vec.x, -cur_vec.y)
	var ang: float = lerpf(cur_ang, desired_ang, clampf(u, 0.0, 1.0))
	var rot_d := Vector2(sin(ang), -cos(ang))
	var old_neck: Vector2 = p["neck"]
	p["mid_spine"] = hip + rot_d * (spine_len * 0.5)
	p["neck"] = hip + rot_d * spine_len
	p["head_c"] = (p["head_c"] as Vector2) + ((p["neck"] as Vector2) - old_neck)


static func _resolve_target(raw_target, world_lookup: Callable) -> Vector2:
	if raw_target is Vector2:
		return raw_target
	if raw_target is Array and raw_target.size() >= 2:
		return Vector2(float(raw_target[0]), float(raw_target[1]))
	if raw_target is String and world_lookup.is_valid():
		var res = world_lookup.call(str(raw_target))
		if res is Vector2:
			return res
	return Vector2(INF, INF)
