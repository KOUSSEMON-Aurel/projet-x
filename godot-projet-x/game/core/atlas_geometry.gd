class_name AtlasGeometry
extends RefCounted

## Primitives praticables unifiées de l'Atlas ouvert (ZÉRO mur, ZÉRO boîte opaque) :
## - ElasticAxis     : droite numérique corde tendue CFL-stable (dx = 32 px)
## - FloatingSegment : pur segment [a, b], extensible ×2, pivotable ×i, balance =
## - CurveRail       : courbe analytique y = f(x) (sine/parabola), inversible [−], Frenet (T, N)
## - PolarRing       : anneau orbital (r, θ) à gravité radiale
## - MatrixZone      : zone métrique cisaillement/étirement stabilisable par ×i ou ÷2
## - HyperSlice4D      : coupe paramétrique 4D w ∈ [-1, +1] dilatant/apparaissant en temps réel
## - FractalStep       : marches Fibonacci (1, 1, 2, 3, 5) s'allumant en cascade musicale 5.0 s
## - TopologyPortal    : portails couplés de Möbius (A <-> B) conservant l'élan
## - StochasticSegment : segments probabilistes figés en solide 3.5 s par observation (F / [ ] / ralenti)

const AXIS_DX := 32.0
const CURVE_SAMPLES := 44

var axes: Array[Dictionary] = []
var segments: Array[Dictionary] = []
var curves: Array[Dictionary] = []
var polar_rings: Array[Dictionary] = []
var matrix_zones: Array[Dictionary] = []
var hyper_slices: Array[Dictionary] = []
var fractal_steps: Array[Dictionary] = []
var topology_portals: Array[Dictionary] = []
var stochastic_segments: Array[Dictionary] = []
var newly_lit_fractal_events: Array[Dictionary] = []

var w_value: float = 0.0
var dirty_planes: Array[bool] = [true, true, true] # index 0: k=-1, 1: k=0, 2: k=+1
var axes_dirty: Array[bool] = [true, true, true]
var curves_dirty: Array[bool] = [true, true, true]

var _phys_root: Node2D = null
var _eq_groups: Dictionary = {} # group_id -> Array[int] (indices in segments)

# Résultat réutilisable pour requêtes courbe/polaire (0 allocation)
var q_hit: bool = false
var q_pos: Vector2 = Vector2.ZERO
var q_normal: Vector2 = Vector2.UP
var q_tangent: Vector2 = Vector2.RIGHT
var q_index: int = -1
var q_angle: float = 0.0
var q_matrix_scale_x: float = 1.0
var q_matrix_shear_x: float = 0.0


static func k_to_layer(k: int) -> int:
	return 1 if k == 0 else (2 if k < 0 else 4)


static func k_to_idx(k: int) -> int:
	return clampi(k + 1, 0, 2)


func attach_physics_root(root: Node2D) -> void:
	_phys_root = root


func clear_all() -> void:
	axes.clear()
	segments.clear()
	curves.clear()
	polar_rings.clear()
	matrix_zones.clear()
	hyper_slices.clear()
	fractal_steps.clear()
	topology_portals.clear()
	stochastic_segments.clear()
	newly_lit_fractal_events.clear()
	_eq_groups.clear()
	w_value = 0.0
	dirty_planes = [true, true, true]
	axes_dirty = [true, true, true]
	curves_dirty = [true, true, true]


func mark_plane_dirty(k: int) -> void:
	dirty_planes[k_to_idx(k)] = true


func mark_axis_dirty(k: int) -> void:
	axes_dirty[k_to_idx(k)] = true


func add_elastic_axis(d: Dictionary) -> void:
	var x0: float = float(d.get("x0", -400.0))
	var x1: float = float(d.get("x1", 400.0))
	var y: float = float(d.get("y", 0.0))
	var k: int = clampi(int(d.get("k", 0)), -1, 1)
	var span: float = maxf(AXIS_DX * 2.0, x1 - x0)
	var cnt: int = int(ceil(span / AXIS_DX)) + 1
	var y_arr := PackedFloat32Array()
	var vy_arr := PackedFloat32Array()
	y_arr.resize(cnt)
	vy_arr.resize(cnt)
	y_arr.fill(0.0)
	vy_arr.fill(0.0)

	var body := StaticBody2D.new()
	body.name = "Axis_" + str(d.get("id", "ax"))
	body.collision_layer = k_to_layer(k)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(span, 18.0)
	cs.shape = sh
	cs.position = Vector2((x0 + x1) * 0.5, y + 9.0)
	# One-way sur l'axe principal pour autoriser la descente S + Espace ou remontée fluide sans jamais cogner un plafond invisible
	cs.one_way_collision = true
	cs.one_way_collision_margin = 16.0
	body.add_child(cs)
	if _phys_root:
		_phys_root.add_child(body)

	axes.append({
		"id": str(d.get("id", "")),
		"x0": x0, "x1": x1, "y": y, "k": k,
		"ticks_step": int(d.get("ticks_step", 64)),
		"count": cnt, "y_arr": y_arr, "vy_arr": vy_arr,
		"energy": 0.0, "body": body,
		"allow_drop_through": str(d.get("id", "")) == "axis_origin_main",
	})
	mark_plane_dirty(k)


func add_floating_segment(d: Dictionary) -> void:
	var x0: float = float(d.get("x0", -100.0))
	var x1: float = float(d.get("x1", 100.0))
	var y: float = float(d.get("y", -218.0))
	var k: int = clampi(int(d.get("k", 0)), -1, 1)
	var hw: float = maxf(24.0, (x1 - x0) * 0.5)
	var cx: float = (x0 + x1) * 0.5

	var body := StaticBody2D.new()
	body.name = "Seg_" + str(d.get("id", "s"))
	body.position = Vector2(cx, y)
	body.collision_layer = k_to_layer(k)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(hw * 2.0, 10.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 5.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 14.0
	body.add_child(cs)
	if _phys_root:
		_phys_root.add_child(body)

	var eq_grp: String = str(d.get("linked_eq_group", ""))
	var idx: int = segments.size()
	segments.append({
		"id": str(d.get("id", "")),
		"center": Vector2(cx, y),
		"base_y": y,
		"hw": hw, "base_hw": hw,
		"k": k,
		"tag": str(d.get("tag", "")),
		"linked_eq_group": eq_grp,
		"eq_offset": 0.0,
		"eq_bias": 0.0,
		"expand_timer": 0.0,
		"expand_mult": 1.0,
		"pivotable_i": bool(d.get("pivotable_i", false)),
		"pivot_angle": 0.0,
		"target_pivot": 0.0,
		"flex_y": 0.0, "flex_vy": 0.0, "contact_u": 0.0, "glow": 0.0,
		"boost_bounce": 0.0,
		"body": body, "cs": cs, "shape": sh,
	})
	if not eq_grp.is_empty():
		if not _eq_groups.has(eq_grp):
			_eq_groups[eq_grp] = []
		(_eq_groups[eq_grp] as Array).append(idx)
	mark_plane_dirty(k)


func add_curve_rail(d: Dictionary) -> void:
	var k: int = clampi(int(d.get("k", 0)), -1, 1)
	var amp: float = float(d.get("amp", 120.0))
	var pts := PackedVector2Array()
	pts.resize(CURVE_SAMPLES + 1)
	var nrms := PackedVector2Array()
	nrms.resize(CURVE_SAMPLES + 1)
	var c := {
		"id": str(d.get("id", "")),
		"x0": float(d.get("x0", -400.0)),
		"x1": float(d.get("x1", 400.0)),
		"base_y": float(d.get("base_y", -500.0)),
		"type": str(d.get("type", "sine")),
		"base_amp": amp,
		"cur_amp": amp,
		"target_sign": 1.0,
		"amp_mult": 1.0,
		"amp_timer": 0.0,
		"freq": float(d.get("freq", 0.005)),
		"phase": float(d.get("phase", 0.0)),
		"invertible": bool(d.get("invertible", true)),
		"k": k,
		"glow": 0.0,
		"invert_flash": 0.0,
		"pts": pts,
		"nrms": nrms,
		"hatch_progress": 0.0, # Piloté par Boss 2 L'Intégrale
		"hatch_dir": 1.0,      # +1 dessous, -1 dessus (retourné par [−])
		"min_y": 0.0, "max_y": 0.0,
	}
	_rebuild_curve_samples(c)
	curves.append(c)
	mark_plane_dirty(k)


func add_polar_ring(d: Dictionary) -> void:
	var k: int = clampi(int(d.get("k", 0)), -1, 1)
	var gaps := PackedFloat32Array()
	var raw_g: Array = d.get("gap_angles_deg", [])
	for v in raw_g:
		gaps.append(deg_to_rad(float(v)))
	polar_rings.append({
		"id": str(d.get("id", "")),
		"center": Vector2(float(d.get("cx", 0.0)), float(d.get("cy", 0.0))),
		"radius": maxf(60.0, float(d.get("radius", 200.0))),
		"k": k,
		"gaps": gaps,
		"glow": 0.0,
	})
	mark_plane_dirty(k)


func add_matrix_zone(d: Dictionary) -> void:
	matrix_zones.append({
		"id": str(d.get("id", "")),
		"center": Vector2(float(d.get("cx", 0.0)), float(d.get("cy", 0.0))),
		"size": Vector2(float(d.get("w", 400.0)), float(d.get("h", 260.0))),
		"base_shear_x": float(d.get("shear_x", 0.25)),
		"base_scale_x": float(d.get("scale_x", 1.2)),
		"cur_shear_x": float(d.get("shear_x", 0.25)),
		"cur_scale_x": float(d.get("scale_x", 1.2)),
		"stabilizable": bool(d.get("stabilizable", true)),
		"stabilized": false,
		"pulse": 0.0,
	})


func add_hyper_slice(d: Dictionary) -> void:
	var cx: float = float(d.get("cx", 0.0))
	var cy: float = float(d.get("cy", 0.0))
	var bw: float = float(d.get("base_width", 240.0))
	var k: int = clampi(int(d.get("k", 0)), -1, 1)

	var body := StaticBody2D.new()
	body.name = "Hyper4D_" + str(d.get("id", "h"))
	body.position = Vector2(cx, cy)
	body.collision_layer = k_to_layer(k)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(bw, 10.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 5.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 14.0
	body.add_child(cs)
	if _phys_root:
		_phys_root.add_child(body)

	var hs := {
		"id": str(d.get("id", "")),
		"base_cx": cx, "cx": cx, "cy": cy,
		"base_width": bw, "cur_width": 0.0,
		"w_center": float(d.get("w_center", 0.0)),
		"w_half_span": maxf(0.12, float(d.get("w_half_span", 0.45))),
		"k": k, "alpha": 0.0, "active": false,
		"body": body, "cs": cs, "shape": sh,
	}
	_update_hyper_slice(hs, w_value, true)
	hyper_slices.append(hs)
	mark_plane_dirty(k)


func add_fractal_step(d: Dictionary) -> void:
	var cx: float = float(d.get("cx", 0.0))
	var cy: float = float(d.get("cy", 0.0))
	var hw: float = maxf(36.0, float(d.get("width", 120.0)) * 0.5)
	var k: int = clampi(int(d.get("k", 0)), -1, 1)
	var order: int = int(d.get("order", 0))
	var starts_lit: bool = bool(d.get("always_lit", order == 0))

	var body := StaticBody2D.new()
	body.name = "Frac_" + str(d.get("id", "f"))
	body.position = Vector2(cx, cy)
	body.collision_layer = k_to_layer(k)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(hw * 2.0, 10.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 5.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 14.0
	cs.disabled = not starts_lit
	body.add_child(cs)
	if _phys_root:
		_phys_root.add_child(body)

	fractal_steps.append({
		"id": str(d.get("id", "")),
		"group": str(d.get("group", "fib_1")),
		"order": order,
		"fib_val": int(d.get("fib_val", 1)),
		"note_idx": order % 5,
		"cx": cx, "cy": cy, "hw": hw, "k": k,
		"always_lit": starts_lit,
		"lit_timer": 0.0,
		"pending_delay": -1.0,
		"lit": starts_lit,
		"glow": 1.0 if starts_lit else 0.0,
		"body": body, "cs": cs, "shape": sh,
	})
	mark_plane_dirty(k)


func add_topology_portal(d: Dictionary) -> void:
	var ed := Vector2(float(d.get("exit_dx", 1.0)), float(d.get("exit_dy", 0.0)))
	if ed.length_squared() < 0.001:
		ed = Vector2.RIGHT
	topology_portals.append({
		"id": str(d.get("id", "")),
		"pair_id": str(d.get("pair_id", "")),
		"pos": Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))),
		"radius": maxf(34.0, float(d.get("radius", 48.0))),
		"k": clampi(int(d.get("k", 0)), -1, 1),
		"exit_dir": ed.normalized(),
		"flip_x": bool(d.get("flip_x", false)),
		"pulse": 0.0,
	})


func add_stochastic_segment(d: Dictionary) -> void:
	var cx: float = float(d.get("cx", 0.0))
	var cy: float = float(d.get("cy", 0.0))
	var hw: float = maxf(36.0, float(d.get("width", 180.0)) * 0.5)
	var k: int = clampi(int(d.get("k", 0)), -1, 1)

	var body := StaticBody2D.new()
	body.name = "Stoch_" + str(d.get("id", "st"))
	body.position = Vector2(cx, cy)
	body.collision_layer = k_to_layer(k)
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(hw * 2.0, 10.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 5.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 14.0
	cs.disabled = true
	body.add_child(cs)
	if _phys_root:
		_phys_root.add_child(body)

	stochastic_segments.append({
		"id": str(d.get("id", "")),
		"cx": cx, "cy": cy, "hw": hw, "k": k,
		"lock_timer": 0.0,
		"locked": false,
		"jitter_phase": float(str(d.get("id", "st")).hash() & 255) * 0.05,
		"body": body, "cs": cs, "shape": sh,
	})
	mark_plane_dirty(k)


func trigger_fractal_next_step(group_id: String, current_order: int, dur: float = 6.0) -> bool:
	## Progression active pas-à-pas des marches Fibonacci : marcher sur la marche n
	## allume uniquement la marche n + 1 (zéro auto-résolution passive depuis fib_1).
	var progressed := false
	var next_ord: int = current_order + 1
	for fs in fractal_steps:
		if str(fs["group"]) != group_id:
			continue
		var ord: int = int(fs["order"])
		if ord <= current_order and bool(fs["lit"]):
			fs["lit_timer"] = maxf(float(fs["lit_timer"]), dur)
			fs["glow"] = maxf(float(fs["glow"]), 0.72)
		elif ord == next_ord:
			if not bool(fs["lit"]):
				if float(fs["pending_delay"]) < 0.0:
					fs["pending_delay"] = 0.08
				progressed = true
			else:
				fs["lit_timer"] = maxf(float(fs["lit_timer"]), dur)
				fs["glow"] = maxf(float(fs["glow"]), 0.85)
				progressed = true
	return progressed


func trigger_fractal_cascade(group_id: String, dur: float = 5.0) -> int:
	var count := 0
	for fs in fractal_steps:
		if str(fs["group"]) != group_id:
			continue
		var ord: int = int(fs["order"])
		if ord == 0:
			fs["lit_timer"] = maxf(float(fs["lit_timer"]), dur)
			fs["glow"] = 1.0
			newly_lit_fractal_events.append({"pos": Vector2(float(fs["cx"]), float(fs["cy"])), "note_idx": int(fs["note_idx"])})
		else:
			if not bool(fs["lit"]):
				if float(fs["pending_delay"]) < 0.0:
					fs["pending_delay"] = float(ord) * 0.14
			else:
				fs["lit_timer"] = maxf(float(fs["lit_timer"]), dur)
				fs["glow"] = maxf(float(fs["glow"]), 0.85)
		count += 1
	return count


func trigger_fractal_near(pos: Vector2, radius: float = 160.0, dur: float = 5.0) -> int:
	var grp_hit: String = ""
	for fs in fractal_steps:
		var fc := Vector2(float(fs["cx"]), float(fs["cy"]))
		if fc.distance_to(pos) <= radius + float(fs["hw"]) * 0.6:
			grp_hit = str(fs["group"])
			break
	if not grp_hit.is_empty():
		return trigger_fractal_cascade(grp_hit, dur)
	return 0


func collapse_stochastic_near(pos: Vector2, radius: float = 340.0, dur: float = 3.5) -> int:
	var cnt := 0
	for st in stochastic_segments:
		var sc := Vector2(float(st["cx"]), float(st["cy"]))
		if sc.distance_to(pos) <= radius + float(st["hw"]):
			var was_locked: bool = bool(st["locked"])
			st["lock_timer"] = maxf(float(st["lock_timer"]), dur)
			st["locked"] = true
			var cs: CollisionShape2D = st["cs"] as CollisionShape2D
			if is_instance_valid(cs):
				cs.disabled = false
			mark_plane_dirty(int(st["k"]))
			if not was_locked:
				cnt += 1
	return cnt


func query_topology_portal(pos: Vector2, k: int) -> Dictionary:
	for tp in topology_portals:
		if int(tp["k"]) != k:
			continue
		if (tp["pos"] as Vector2).distance_to(pos) <= float(tp["radius"]):
			var pid: String = str(tp["pair_id"])
			for dst in topology_portals:
				if str(dst["id"]) == pid:
					tp["pulse"] = 1.0
					dst["pulse"] = 1.0
					return {
						"exit_pos": (dst["pos"] as Vector2) + (dst["exit_dir"] as Vector2) * (float(dst["radius"]) * 0.55) + Vector2(0.0, 44.0),
						"exit_dir": dst["exit_dir"],
						"exit_k": int(dst["k"]),
						"flip_x": bool(dst["flip_x"]),
					}
	return {}


func is_on_4d_or_stochastic_surface(pos: Vector2, k: int) -> bool:
	for hs in hyper_slices:
		if int(hs["k"]) == k and bool(hs["active"]) and absf(pos.y - float(hs["cy"])) <= 22.0 and absf(pos.x - float(hs["cx"])) <= float(hs["cur_width"]) * 0.5 + 10.0:
			return true
	for st in stochastic_segments:
		if int(st["k"]) == k and bool(st["locked"]) and absf(pos.y - float(st["cy"])) <= 22.0 and absf(pos.x - float(st["cx"])) <= float(st["hw"]) + 10.0:
			return true
	return false


func set_w_value(new_w: float) -> void:
	var clamped: float = clampf(new_w, -1.0, 1.0)
	if absf(clamped - w_value) < 0.0005:
		return
	w_value = clamped
	for hs in hyper_slices:
		_update_hyper_slice(hs, w_value, false)


func _update_hyper_slice(hs: Dictionary, w: float, force: bool) -> void:
	var dw: float = (w - float(hs["w_center"])) / float(hs["w_half_span"])
	var inside: float = maxf(0.0, 1.0 - dw * dw)
	var factor: float = sqrt(inside)
	var new_w_px: float = float(hs["base_width"]) * factor
	var new_cx: float = float(hs["base_cx"]) + sin(clampf(dw, -1.0, 1.0) * PI * 0.65) * 34.0
	var is_act: bool = new_w_px >= 28.0
	if force or absf(new_w_px - float(hs["cur_width"])) > 0.25 or is_act != bool(hs["active"]):
		hs["cur_width"] = new_w_px
		hs["cx"] = new_cx
		hs["alpha"] = factor
		hs["active"] = is_act
		var body: StaticBody2D = hs["body"] as StaticBody2D
		var cs: CollisionShape2D = hs["cs"] as CollisionShape2D
		var sh: RectangleShape2D = hs["shape"] as RectangleShape2D
		if is_instance_valid(body):
			body.position = Vector2(new_cx, float(hs["cy"]))
		if is_instance_valid(sh):
			sh.size.x = maxf(24.0, new_w_px)
		if is_instance_valid(cs):
			cs.disabled = not is_act
		mark_plane_dirty(int(hs["k"]))


func _eval_curve_y_and_slope(c: Dictionary, x: float) -> Vector2:
	var x0: float = float(c["x0"])
	var x1: float = float(c["x1"])
	var amp: float = float(c["cur_amp"])
	var base_y: float = float(c["base_y"])
	if str(c["type"]) == "parabola":
		var mid: float = (x0 + x1) * 0.5
		var hw: float = maxf(1.0, (x1 - x0) * 0.5)
		var u: float = clampf((x - mid) / hw, -1.0, 1.0)
		var y: float = base_y + amp * (1.0 - u * u)
		var dy_dx: float = amp * (-2.0 * u / hw)
		return Vector2(y, dy_dx)
	var freq: float = float(c["freq"])
	var ph: float = (x - x0) * freq + float(c["phase"])
	var y_s: float = base_y + amp * sin(ph)
	var dy_s: float = amp * freq * cos(ph)
	return Vector2(y_s, dy_s)


func _rebuild_curve_samples(c: Dictionary) -> void:
	var x0: float = float(c["x0"])
	var x1: float = float(c["x1"])
	var pts: PackedVector2Array = c["pts"]
	var nrms: PackedVector2Array = c["nrms"]
	var min_y: float = 1e9
	var max_y: float = -1e9
	for i in range(CURVE_SAMPLES + 1):
		var u: float = float(i) / float(CURVE_SAMPLES)
		var x: float = lerpf(x0, x1, u)
		var ys := _eval_curve_y_and_slope(c, x)
		pts[i] = Vector2(x, ys.x)
		nrms[i] = Vector2(ys.y, -1.0).normalized()
		min_y = minf(min_y, ys.x)
		max_y = maxf(max_y, ys.x)
	c["min_y"] = min_y
	c["max_y"] = max_y


func invert_curve(curve_idx: int) -> bool:
	if curve_idx < 0 or curve_idx >= curves.size():
		return false
	var c: Dictionary = curves[curve_idx]
	if not bool(c["invertible"]):
		return false
	c["target_sign"] = -float(c["target_sign"])
	c["invert_flash"] = 1.0
	c["glow"] = 1.0
	c["hatch_dir"] = -float(c["hatch_dir"])
	curves_dirty[k_to_idx(int(c["k"]))] = true
	mark_plane_dirty(int(c["k"]))
	return true


func amplify_curve(curve_idx: int, mult: float = 1.75, dur: float = 6.0) -> bool:
	if curve_idx < 0 or curve_idx >= curves.size():
		return false
	var c: Dictionary = curves[curve_idx]
	c["amp_mult"] = mult
	c["amp_timer"] = dur
	c["glow"] = 1.0
	curves_dirty[k_to_idx(int(c["k"]))] = true
	mark_plane_dirty(int(c["k"]))
	return true


func expand_segment(seg_idx: int, mult: float = 2.0, dur: float = 6.0) -> bool:
	if seg_idx < 0 or seg_idx >= segments.size():
		return false
	var s: Dictionary = segments[seg_idx]
	s["expand_mult"] = mult
	s["expand_timer"] = dur
	s["glow"] = 1.0
	mark_plane_dirty(int(s["k"]))
	return true


func boost_segment_bounce(seg_idx: int, dur: float = 6.0) -> void:
	if seg_idx < 0 or seg_idx >= segments.size():
		return
	segments[seg_idx]["boost_bounce"] = dur
	segments[seg_idx]["glow"] = 1.0
	mark_plane_dirty(int(segments[seg_idx]["k"]))


func rotate_pivotable_segments_near(pos: Vector2, radius: float) -> int:
	var count := 0
	var r2: float = radius * radius
	for s in segments:
		if not bool(s["pivotable_i"]):
			continue
		if (s["center"] as Vector2).distance_squared_to(pos) <= r2:
			s["target_pivot"] = float(s["target_pivot"]) + PI * 0.5
			s["glow"] = 1.0
			mark_plane_dirty(int(s["k"]))
			count += 1
	return count


func stabilize_matrix_zones_near(pos: Vector2, radius: float) -> int:
	var count := 0
	for mz in matrix_zones:
		if not bool(mz["stabilizable"]) or bool(mz["stabilized"]):
			continue
		var c: Vector2 = mz["center"]
		var sz: Vector2 = mz["size"] * 0.5 + Vector2(radius, radius)
		if absf(pos.x - c.x) <= sz.x and absf(pos.y - c.y) <= sz.y:
			mz["stabilized"] = true
			mz["pulse"] = 1.0
			count += 1
	return count


func step_simulation(delta: float, hero_pos: Vector2, hero_vel: Vector2, hero_k: int, hero_grounded: bool, cam_center: Vector2, active_radius: float) -> void:
	var dt: float = minf(delta, 0.025)
	var ar2: float = active_radius * active_radius

	# 1. Axes-cordes élastiques (ne simule que si proche ou vibrant)
	for ax in axes:
		var x0: float = float(ax["x0"])
		var x1: float = float(ax["x1"])
		var ay: float = float(ax["y"])
		var ak: int = int(ax["k"])
		var near_cam: bool = cam_center.x + active_radius >= x0 and cam_center.x - active_radius <= x1 and absf(cam_center.y - ay) <= active_radius
		var energy: float = float(ax["energy"])
		var hero_on: bool = hero_grounded and hero_k == ak and absf(hero_pos.y - ay) <= 22.0 and hero_pos.x >= x0 and hero_pos.x <= x1
		if not near_cam and energy < 0.002 and not hero_on:
			continue
		var cnt: int = int(ax["count"])
		var ya: PackedFloat32Array = ax["y_arr"]
		var vya: PackedFloat32Array = ax["vy_arr"]
		if hero_on:
			var h_idx: int = clampi(int(round((hero_pos.x - x0) / AXIS_DX)), 2, cnt - 3)
			var w_acc: float = (460.0 + absf(hero_vel.x) * 0.45) * dt
			vya[h_idx - 1] += w_acc * 0.52
			vya[h_idx] += w_acc
			vya[h_idx + 1] += w_acc * 0.52
			energy = maxf(energy, 0.5)
		if energy >= 0.002:
			var max_abs: float = 0.0
			for i in range(1, cnt - 1):
				var yc: float = ya[i]
				var lap: float = ya[i - 1] + ya[i + 1] - 2.0 * yc
				vya[i] += (2100.0 * lap - 34.0 * yc - 4.3 * vya[i]) * dt
			for i in range(1, cnt - 1):
				var ny: float = clampf(ya[i] + vya[i] * dt, -18.0, 20.0)
				ya[i] = ny
				var ab: float = absf(ny) + absf(vya[i]) * 0.02
				if ab > max_abs:
					max_abs = ab
			ya[0] = 0.0
			vya[0] = 0.0
			ya[cnt - 1] = 0.0
			vya[cnt - 1] = 0.0
			ax["energy"] = max_abs
			if max_abs < 0.008 and not hero_on:
				ya.fill(0.0)
				vya.fill(0.0)
				ax["energy"] = 0.0
			mark_axis_dirty(ak)

	# 2. Segments flottants + balances '=' + expansion ×2 + pivot ×i
	for grp_id in _eq_groups.keys():
		var pair: Array = _eq_groups[grp_id]
		if pair.size() == 2:
			var sa: Dictionary = segments[int(pair[0])]
			var sb: Dictionary = segments[int(pair[1])]
			var ca: Vector2 = sa["center"]
			var cb: Vector2 = sb["center"]
			var on_a: bool = hero_grounded and hero_k == int(sa["k"]) and absf(hero_pos.y - ca.y) <= 22.0 and absf(hero_pos.x - ca.x) <= float(sa["hw"]) + 10.0
			var on_b: bool = hero_grounded and hero_k == int(sb["k"]) and absf(hero_pos.y - cb.y) <= 22.0 and absf(hero_pos.x - cb.x) <= float(sb["hw"]) + 10.0
			var target_off: float = float(sa["eq_bias"]) + (88.0 if on_a else (-88.0 if on_b else 0.0))
			var cur_off: float = float(sa["eq_offset"])
			var nxt_off: float = lerpf(cur_off, clampf(target_off, -110.0, 110.0), 1.0 - exp(-4.2 * dt))
			if absf(nxt_off - cur_off) > 0.02:
				sa["eq_offset"] = nxt_off
				sb["eq_offset"] = -nxt_off
				mark_plane_dirty(int(sa["k"]))

	for s in segments:
		var c: Vector2 = s["center"]
		if c.distance_squared_to(cam_center) > ar2 and float(s["expand_timer"]) <= 0.0:
			continue
		var sk: int = int(s["k"])
		var changed := false
		var et: float = float(s["expand_timer"])
		if et > 0.0:
			et = maxf(0.0, et - dt)
			s["expand_timer"] = et
			if et <= 0.0:
				s["expand_mult"] = 1.0
		var target_hw: float = float(s["base_hw"]) * float(s["expand_mult"])
		var cur_hw: float = float(s["hw"])
		if absf(target_hw - cur_hw) > 0.25:
			cur_hw = lerpf(cur_hw, target_hw, 1.0 - exp(-8.5 * dt))
			s["hw"] = cur_hw
			var sh: RectangleShape2D = s["shape"] as RectangleShape2D
			if is_instance_valid(sh):
				sh.size.x = cur_hw * 2.0
			changed = true

		var pa: float = float(s["pivot_angle"])
		var tp: float = float(s["target_pivot"])
		if absf(tp - pa) > 0.002:
			pa = lerpf(pa, tp, 1.0 - exp(-11.0 * dt))
			s["pivot_angle"] = pa
			var body_p: StaticBody2D = s["body"] as StaticBody2D
			if is_instance_valid(body_p):
				body_p.rotation = pa
			var cs_p: CollisionShape2D = s["cs"] as CollisionShape2D
			if is_instance_valid(cs_p):
				cs_p.one_way_collision = absf(sin(pa)) < 0.35
			changed = true

		var new_y: float = float(s["base_y"]) + float(s["eq_offset"])
		if absf(new_y - c.y) > 0.05:
			c.y = new_y
			s["center"] = c
			var body_y: StaticBody2D = s["body"] as StaticBody2D
			if is_instance_valid(body_y):
				body_y.position = c
			changed = true

		if float(s["boost_bounce"]) > 0.0:
			s["boost_bounce"] = maxf(0.0, float(s["boost_bounce"]) - dt)
			changed = true

		var hero_on: bool = hero_grounded and hero_k == sk and absf(hero_pos.y - c.y) <= 22.0 and absf(hero_pos.x - c.x) <= cur_hw + 14.0
		var fy: float = float(s["flex_y"])
		var fvy: float = float(s["flex_vy"])
		var target_rest: float = 2.6 if hero_on else 0.0
		if hero_on or absf(fy) > 0.03 or absf(fvy) > 0.08:
			var old_cu: float = float(s["contact_u"])
			var new_cu: float = old_cu
			if hero_on:
				new_cu = lerpf(old_cu, clampf((hero_pos.x - c.x) / maxf(cur_hw, 1.0), -0.82, 0.82), 1.0 - exp(-16.0 * dt))
				s["contact_u"] = new_cu
			var prev_fy: float = fy
			fvy += (520.0 * (target_rest - fy) - 17.5 * fvy) * dt
			fy = clampf(fy + fvy * dt, -10.0, 12.5)
			s["flex_y"] = fy
			s["flex_vy"] = fvy
			if absf(fy - prev_fy) > 0.012 or absf(new_cu - old_cu) > 0.012:
				changed = true
		var gl: float = float(s["glow"])
		var ngl: float = minf(1.0, gl + dt * 3.0) if hero_on else maxf(0.0, gl - dt * 2.0)
		if absf(ngl - gl) > 0.005:
			s["glow"] = ngl
			changed = true
		if changed:
			mark_plane_dirty(sk)

	# 3. Courbes d'Analyse (morphing inversion / amplification)
	for c in curves:
		var at: float = float(c["amp_timer"])
		if at > 0.0:
			at = maxf(0.0, at - dt)
			c["amp_timer"] = at
			if at <= 0.0:
				c["amp_mult"] = 1.0
		var target_amp: float = float(c["base_amp"]) * float(c["target_sign"]) * float(c["amp_mult"])
		var cur_amp: float = float(c["cur_amp"])
		if absf(target_amp - cur_amp) > 0.15:
			c["cur_amp"] = lerpf(cur_amp, target_amp, 1.0 - exp(-7.5 * dt))
			_rebuild_curve_samples(c)
			curves_dirty[k_to_idx(int(c["k"]))] = true
		var fl: float = float(c["invert_flash"])
		if fl > 0.0:
			c["invert_flash"] = maxf(0.0, fl - dt * 2.8)
			curves_dirty[k_to_idx(int(c["k"]))] = true
		if float(c["hatch_progress"]) > 0.005:
			curves_dirty[k_to_idx(int(c["k"]))] = true
		var gl: float = float(c["glow"])
		if gl > 0.0:
			c["glow"] = maxf(0.0, gl - dt * 1.4)

	# 4. Zones matricielles
	for mz in matrix_zones:
		var tsx: float = 0.0 if bool(mz["stabilized"]) else float(mz["base_shear_x"])
		var tsc: float = 1.0 if bool(mz["stabilized"]) else float(mz["base_scale_x"])
		mz["cur_shear_x"] = lerpf(float(mz["cur_shear_x"]), tsx, 1.0 - exp(-6.0 * dt))
		mz["cur_scale_x"] = lerpf(float(mz["cur_scale_x"]), tsc, 1.0 - exp(-6.0 * dt))
		mz["pulse"] = maxf(0.0, float(mz["pulse"]) - dt * 2.0)

	# 5. Glow des anneaux polaires (pas de rebuild maillage requis)
	for pr in polar_rings:
		var gl: float = float(pr["glow"])
		if gl > 0.0:
			pr["glow"] = maxf(0.0, gl - dt * 1.8)

	# 6. Marches fractales Fibonacci (cascade 5.0 s)
	for fs in fractal_steps:
		var pd: float = float(fs["pending_delay"])
		if pd >= 0.0:
			pd -= dt
			fs["pending_delay"] = pd
			if pd <= 0.0:
				fs["pending_delay"] = -1.0
				fs["lit"] = true
				fs["lit_timer"] = 5.0
				fs["glow"] = 1.0
				var cs_f: CollisionShape2D = fs["cs"] as CollisionShape2D
				if is_instance_valid(cs_f):
					cs_f.disabled = false
				newly_lit_fractal_events.append({"pos": Vector2(float(fs["cx"]), float(fs["cy"])), "note_idx": int(fs["note_idx"])})
				mark_plane_dirty(int(fs["k"]))
		var lt: float = float(fs["lit_timer"])
		if lt > 0.0:
			lt = maxf(0.0, lt - dt)
			fs["lit_timer"] = lt
			if lt <= 0.0 and not bool(fs["always_lit"]):
				fs["lit"] = false
				var cs_off: CollisionShape2D = fs["cs"] as CollisionShape2D
				if is_instance_valid(cs_off):
					cs_off.disabled = true
				mark_plane_dirty(int(fs["k"]))
		var hero_on_fs: bool = hero_grounded and hero_k == int(fs["k"]) and bool(fs["lit"]) and absf(hero_pos.y - float(fs["cy"])) <= 22.0 and absf(hero_pos.x - float(fs["cx"])) <= float(fs["hw"]) + 10.0
		if hero_on_fs:
			fs["glow"] = maxf(float(fs["glow"]), 0.88)
			fs["lit_timer"] = maxf(float(fs["lit_timer"]), 6.0)
			trigger_fractal_next_step(str(fs["group"]), int(fs["order"]), 6.0)
		if float(fs["glow"]) > 0.0:
			fs["glow"] = maxf(0.0, float(fs["glow"]) - dt * 1.4)

	# 7. Segments stochastiques (retour progressif au flou probabiliste après 3.5 s)
	for st in stochastic_segments:
		var slt: float = float(st["lock_timer"])
		if slt > 0.0:
			slt = maxf(0.0, slt - dt)
			st["lock_timer"] = slt
			if slt <= 0.0 and bool(st["locked"]):
				st["locked"] = false
				var cs_s: CollisionShape2D = st["cs"] as CollisionShape2D
				if is_instance_valid(cs_s):
					cs_s.disabled = true
				mark_plane_dirty(int(st["k"]))

	# 8. Pulse des portails de topologie
	for tp in topology_portals:
		if float(tp["pulse"]) > 0.0:
			tp["pulse"] = maxf(0.0, float(tp["pulse"]) - dt * 2.4)


func pluck_at(pos: Vector2, k: int, impulse_vy: float, spread_px: float = 46.0) -> void:
	for ax in axes:
		if int(ax["k"]) != k:
			continue
		var x0: float = float(ax["x0"])
		var x1: float = float(ax["x1"])
		if pos.x >= x0 - spread_px and pos.x <= x1 + spread_px and absf(pos.y - float(ax["y"])) <= 30.0:
			var cnt: int = int(ax["count"])
			var vya: PackedFloat32Array = ax["vy_arr"]
			var cf: float = (pos.x - x0) / AXIS_DX
			var ri: int = maxi(2, int(ceil(spread_px * 2.2 / AXIS_DX)))
			var i0: int = maxi(1, int(floor(cf)) - ri)
			var i1: int = mini(cnt - 2, int(ceil(cf)) + ri)
			var inv_s2: float = 1.0 / maxf(spread_px * spread_px, 36.0)
			for i in range(i0, i1 + 1):
				var dx: float = (x0 + float(i) * AXIS_DX) - pos.x
				vya[i] = clampf(vya[i] + impulse_vy * exp(-(dx * dx) * inv_s2), -520.0, 520.0)
			ax["energy"] = maxf(float(ax["energy"]), 1.0)
			mark_axis_dirty(k)
			return
	for s in segments:
		if int(s["k"]) != k:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		if absf(pos.y - c.y) <= 28.0 and absf(pos.x - c.x) <= hw + 22.0:
			s["contact_u"] = clampf((pos.x - c.x) / maxf(hw, 1.0), -0.82, 0.82)
			s["flex_vy"] = clampf(float(s["flex_vy"]) + impulse_vy * 0.62, -320.0, 320.0)
			s["glow"] = minf(1.0, float(s["glow"]) + 0.65)
			mark_plane_dirty(k)
			return


func sample_surface_deflection(world_x: float, hero_y: float, k: int) -> float:
	for ax in axes:
		if int(ax["k"]) != k or float(ax["energy"]) < 0.002:
			continue
		var x0: float = float(ax["x0"])
		var x1: float = float(ax["x1"])
		if world_x >= x0 and world_x <= x1 and absf(hero_y - float(ax["y"])) <= 26.0:
			var cnt: int = int(ax["count"])
			var f: float = clampf((world_x - x0) / AXIS_DX, 0.0, float(cnt - 1))
			var i0: int = mini(int(floor(f)), cnt - 2)
			var ya: PackedFloat32Array = ax["y_arr"]
			return lerpf(ya[i0], ya[i0 + 1], f - float(i0))
	for s in segments:
		if int(s["k"]) != k or absf(float(s["flex_y"])) < 0.03:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		if absf(hero_y - c.y) <= 24.0 and absf(world_x - c.x) <= hw + 18.0:
			var u: float = clampf((world_x - c.x) / maxf(hw, 1.0), -1.0, 1.0)
			return float(s["flex_y"]) * (1.0 - u * u) * (1.0 + 0.36 * float(s["contact_u"]) * u)
	return 0.0


func query_inverted_ceiling(pos: Vector2, prev_y: float, k: int, hero_height: float = 88.0, snap_tol: float = 24.0) -> bool:
	## Détection analytique propre d'appui plafond quand gravity_sign < 0.0 (sans bloquer les sauts montants normaux).
	q_hit = false
	var best_dy: float = 1e9
	var foot_y: float = pos.y - hero_height
	var prev_foot_y: float = prev_y - hero_height
	for s in segments:
		if int(s["k"]) != k or absf(sin(float(s["pivot_angle"]))) > 0.35:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		if absf(pos.x - c.x) > hw + 6.0:
			continue
		var ceil_y: float = c.y + 3.0
		var dy: float = ceil_y - foot_y # positif si les pieds ont légèrement pénétré au-dessus de la face inférieure
		if prev_foot_y >= ceil_y - 22.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_pos = Vector2(pos.x, ceil_y + hero_height)
			s["glow"] = maxf(float(s["glow"]), 0.78)
	for ax in axes:
		if int(ax["k"]) != k:
			continue
		var x0: float = float(ax["x0"])
		var x1: float = float(ax["x1"])
		if pos.x < x0 or pos.x > x1:
			continue
		var ceil_y: float = float(ax["y"]) + 4.0
		var dy: float = ceil_y - foot_y
		if prev_foot_y >= ceil_y - 22.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_pos = Vector2(pos.x, ceil_y + hero_height)
	for hs in hyper_slices:
		if int(hs["k"]) != k or not bool(hs["active"]):
			continue
		var hw: float = float(hs["cur_width"]) * 0.5
		if absf(pos.x - float(hs["cx"])) > hw + 6.0:
			continue
		var ceil_y: float = float(hs["cy"]) + 3.0
		var dy: float = ceil_y - foot_y
		if prev_foot_y >= ceil_y - 22.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_pos = Vector2(pos.x, ceil_y + hero_height)
	for fs in fractal_steps:
		if int(fs["k"]) != k or not bool(fs["lit"]):
			continue
		if absf(pos.x - float(fs["cx"])) > float(fs["hw"]) + 6.0:
			continue
		var ceil_y: float = float(fs["cy"]) + 3.0
		var dy: float = ceil_y - foot_y
		if prev_foot_y >= ceil_y - 22.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_pos = Vector2(pos.x, ceil_y + hero_height)
			fs["glow"] = maxf(float(fs["glow"]), 0.78)
	for st in stochastic_segments:
		if int(st["k"]) != k or not bool(st["locked"]):
			continue
		if absf(pos.x - float(st["cx"])) > float(st["hw"]) + 6.0:
			continue
		var ceil_y: float = float(st["cy"]) + 3.0
		var dy: float = ceil_y - foot_y
		if prev_foot_y >= ceil_y - 22.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_pos = Vector2(pos.x, ceil_y + hero_height)
	return q_hit


static func _point_to_seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab: Vector2 = b - a
	var l2: float = ab.length_squared()
	if l2 < 0.0001:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)


func compute_min_polar_segment_clearance() -> float:
	## Vérifie qu'aucun segment plat (0° ou pivoté 90°) ni axe n'intersecte un anneau polaire sur le même plan k.
	## Retourne la marge minimale (en px) entre tout segment/axe et la circonférence d'un anneau (< 0 si intersection).
	var min_clear: float = 1e9
	for pr in polar_rings:
		var pk: int = int(pr["k"])
		var pc: Vector2 = pr["center"]
		var r: float = float(pr["radius"])
		for s in segments:
			if int(s["k"]) != pk:
				continue
			var c: Vector2 = s["center"]
			var hw: float = float(s["base_hw"])
			var d0: float = _point_to_seg_dist(pc, c - Vector2(hw, 0.0), c + Vector2(hw, 0.0)) - r
			min_clear = minf(min_clear, d0)
			if bool(s["pivotable_i"]):
				var d90: float = _point_to_seg_dist(pc, c - Vector2(0.0, hw), c + Vector2(0.0, hw)) - r
				min_clear = minf(min_clear, d90)
		for ax in axes:
			if int(ax["k"]) != pk:
				continue
			var ay: float = float(ax["y"])
			var da: float = _point_to_seg_dist(pc, Vector2(float(ax["x0"]), ay), Vector2(float(ax["x1"]), ay)) - r
			min_clear = minf(min_clear, da)
		for st in stochastic_segments:
			if int(st["k"]) != pk:
				continue
			var sc := Vector2(float(st["cx"]), float(st["cy"]))
			var shw: float = float(st["hw"])
			min_clear = minf(min_clear, _point_to_seg_dist(pc, sc - Vector2(shw, 0.0), sc + Vector2(shw, 0.0)) - r)
		for fs in fractal_steps:
			if int(fs["k"]) != pk:
				continue
			var fc := Vector2(float(fs["cx"]), float(fs["cy"]))
			var fhw: float = float(fs["hw"])
			min_clear = minf(min_clear, _point_to_seg_dist(pc, fc - Vector2(fhw, 0.0), fc + Vector2(fhw, 0.0)) - r)
		for hs in hyper_slices:
			if int(hs["k"]) != pk:
				continue
			var hc := Vector2(float(hs["base_cx"]), float(hs["cy"]))
			var hhw: float = float(hs["base_width"]) * 0.5
			min_clear = minf(min_clear, _point_to_seg_dist(pc, hc - Vector2(hhw, 0.0), hc + Vector2(hhw, 0.0)) - r)
	return min_clear


func compute_min_suspended_clearance() -> float:
	## Vérifie le dégagement vertical libre (>= 200 px) sous tout segment suspendu directement au-dessus d'un axe élastique (même plan k).
	var min_h: float = 1e9
	for s in segments:
		if bool(s["pivotable_i"]) or not str(s["linked_eq_group"]).is_empty():
			continue
		var sk: int = int(s["k"])
		var c: Vector2 = s["center"]
		var hw: float = float(s["base_hw"])
		for ax in axes:
			if int(ax["k"]) != sk:
				continue
			var ay: float = float(ax["y"])
			if c.y >= ay - 4.0 or c.y < ay - 360.0:
				continue
			var overlap_x: bool = (c.x + hw > float(ax["x0"]) + 20.0) and (c.x - hw < float(ax["x1"]) - 20.0)
			if overlap_x:
				# Exclut les ponts quasi au ras du sol (ex. alg_gap_expandable y=-28 dans un fossé)
				var gap_h: float = ay - c.y
				if gap_h >= 60.0:
					min_h = minf(min_h, gap_h)
	return min_h


func query_curve_ground(pos: Vector2, prev_y: float, k: int, snap_tol: float = 22.0) -> bool:
	q_hit = false
	var best_dy: float = 1e9
	for i in range(curves.size()):
		var c: Dictionary = curves[i]
		if int(c["k"]) != k:
			continue
		var x0: float = float(c["x0"])
		var x1: float = float(c["x1"])
		if pos.x < x0 or pos.x > x1:
			continue
		if pos.y < float(c["min_y"]) - snap_tol or pos.y > float(c["max_y"]) + snap_tol:
			continue
		var ys := _eval_curve_y_and_slope(c, pos.x)
		var cy: float = ys.x
		var dy: float = pos.y - cy
		if prev_y <= cy + 20.0 and dy >= -14.0 and dy <= snap_tol and absf(dy) < best_dy:
			best_dy = absf(dy)
			q_hit = true
			q_index = i
			q_pos = Vector2(pos.x, cy)
			q_tangent = Vector2(1.0, ys.y).normalized()
			q_normal = Vector2(ys.y, -1.0).normalized()
			c["glow"] = maxf(float(c["glow"]), 0.72)
	return q_hit


func eval_curve_at(curve_idx: int, x: float) -> Vector2:
	if curve_idx < 0 or curve_idx >= curves.size():
		return Vector2.ZERO
	var c: Dictionary = curves[curve_idx]
	var ys := _eval_curve_y_and_slope(c, x)
	return Vector2(clampf(x, float(c["x0"]), float(c["x1"])), ys.x)


func query_polar_ring_attach(pos: Vector2, k: int, tol: float = 26.0) -> bool:
	q_hit = false
	var best_d: float = tol + 1.0
	for i in range(polar_rings.size()):
		var pr: Dictionary = polar_rings[i]
		if int(pr["k"]) != k:
			continue
		var c: Vector2 = pr["center"]
		var r: float = float(pr["radius"])
		var rel: Vector2 = pos - c
		var dist: float = rel.length()
		var err: float = absf(dist - r)
		if err <= tol and err < best_d and dist > 10.0:
			var ang: float = wrapf(rel.angle(), 0.0, TAU)
			if not _angle_in_ring_gap(pr, ang):
				best_d = err
				q_hit = true
				q_index = i
				q_angle = ang
				q_normal = rel / dist
				q_tangent = Vector2(-q_normal.y, q_normal.x)
				q_pos = c + q_normal * r
				pr["glow"] = maxf(float(pr["glow"]), 0.85)
	return q_hit


func is_polar_angle_in_gap(ring_idx: int, ang_rad: float) -> bool:
	if ring_idx < 0 or ring_idx >= polar_rings.size():
		return true
	return _angle_in_ring_gap(polar_rings[ring_idx], wrapf(ang_rad, 0.0, TAU))


func _angle_in_ring_gap(pr: Dictionary, ang: float) -> bool:
	var gaps: PackedFloat32Array = pr["gaps"]
	var i: int = 0
	while i + 1 < gaps.size():
		var a0: float = wrapf(gaps[i], 0.0, TAU)
		var a1: float = wrapf(gaps[i + 1], 0.0, TAU)
		if a0 <= a1:
			if ang >= a0 and ang <= a1:
				return true
		else:
			if ang >= a0 or ang <= a1:
				return true
		i += 2
	return false


func sample_matrix_at(pos: Vector2) -> void:
	q_matrix_scale_x = 1.0
	q_matrix_shear_x = 0.0
	for mz in matrix_zones:
		var c: Vector2 = mz["center"]
		var hs: Vector2 = mz["size"] * 0.5
		if absf(pos.x - c.x) <= hs.x and absf(pos.y - c.y) <= hs.y:
			q_matrix_scale_x = float(mz["cur_scale_x"])
			q_matrix_shear_x = float(mz["cur_shear_x"])
			return


func has_plane_k_near(pos: Vector2, target_k: int, radius: float = 420.0) -> bool:
	var r2: float = radius * radius
	for s in segments:
		if int(s["k"]) == target_k and (s["center"] as Vector2).distance_squared_to(pos) <= r2:
			return true
	for pr in polar_rings:
		if int(pr["k"]) == target_k and (pr["center"] as Vector2).distance_to(pos) <= radius + float(pr["radius"]):
			return true
	for ax in axes:
		if int(ax["k"]) == target_k and pos.x >= float(ax["x0"]) - radius and pos.x <= float(ax["x1"]) + radius and absf(pos.y - float(ax["y"])) <= radius:
			return true
	return false


func snap_vector_arrival(pos: Vector2, k: int, tol: float = 18.0) -> Vector2:
	for ax in axes:
		if int(ax["k"]) == k and pos.x >= float(ax["x0"]) and pos.x <= float(ax["x1"]) and absf(pos.y - float(ax["y"])) <= tol:
			return Vector2(pos.x, float(ax["y"]))
	for s in segments:
		if int(s["k"]) != k or absf(sin(float(s["pivot_angle"]))) > 0.35:
			continue
		var c: Vector2 = s["center"]
		if absf(pos.x - c.x) <= float(s["hw"]) + 6.0 and absf(pos.y - c.y) <= tol:
			return Vector2(pos.x, c.y)
	for hs in hyper_slices:
		if int(hs["k"]) == k and bool(hs["active"]) and absf(pos.x - float(hs["cx"])) <= float(hs["cur_width"]) * 0.5 + 6.0 and absf(pos.y - float(hs["cy"])) <= tol:
			return Vector2(pos.x, float(hs["cy"]))
	for fs in fractal_steps:
		if int(fs["k"]) == k and bool(fs["lit"]) and absf(pos.x - float(fs["cx"])) <= float(fs["hw"]) + 6.0 and absf(pos.y - float(fs["cy"])) <= tol:
			return Vector2(pos.x, float(fs["cy"]))
	for st in stochastic_segments:
		if int(st["k"]) == k and bool(st["locked"]) and absf(pos.x - float(st["cx"])) <= float(st["hw"]) + 6.0 and absf(pos.y - float(st["cy"])) <= tol:
			return Vector2(pos.x, float(st["cy"]))
	if query_curve_ground(pos, pos.y - tol, k, tol):
		return q_pos
	if query_polar_ring_attach(pos, k, tol + 10.0):
		return q_pos
	return pos


func has_any_surface_below(pos: Vector2, max_drop: float = 680.0) -> bool:
	var y_max: float = pos.y + max_drop
	for ax in axes:
		var ay: float = float(ax["y"])
		if ay >= pos.y - 40.0 and ay <= y_max and pos.x >= float(ax["x0"]) - 280.0 and pos.x <= float(ax["x1"]) + 280.0:
			return true
	for s in segments:
		var c: Vector2 = s["center"]
		if c.y >= pos.y - 40.0 and c.y <= y_max and absf(pos.x - c.x) <= float(s["hw"]) + 280.0:
			return true
	for c in curves:
		if float(c["max_y"]) >= pos.y - 40.0 and float(c["min_y"]) <= y_max and pos.x >= float(c["x0"]) - 240.0 and pos.x <= float(c["x1"]) + 240.0:
			return true
	for pr in polar_rings:
		var pc: Vector2 = pr["center"]
		var r: float = float(pr["radius"])
		if pc.y + r >= pos.y - 40.0 and pc.y - r <= y_max and absf(pos.x - pc.x) <= r + 260.0:
			return true
	for hs in hyper_slices:
		if float(hs["cy"]) >= pos.y - 40.0 and float(hs["cy"]) <= y_max and absf(pos.x - float(hs["cx"])) <= float(hs["base_width"]) * 0.5 + 240.0:
			return true
	for fs in fractal_steps:
		if float(fs["cy"]) >= pos.y - 40.0 and float(fs["cy"]) <= y_max and absf(pos.x - float(fs["cx"])) <= float(fs["hw"]) + 260.0:
			return true
	for st in stochastic_segments:
		if float(st["cy"]) >= pos.y - 40.0 and float(st["cy"]) <= y_max and absf(pos.x - float(st["cx"])) <= float(st["hw"]) + 260.0:
			return true
	return false


func is_on_drop_through_surface(pos: Vector2, k: int) -> bool:
	for s in segments:
		if int(s["k"]) == k and absf(pos.y - (s["center"] as Vector2).y) <= 18.0 and absf(pos.x - (s["center"] as Vector2).x) <= float(s["hw"]) + 6.0:
			return true
	for ax in axes:
		if int(ax["k"]) == k and bool(ax["allow_drop_through"]) and absf(pos.y - float(ax["y"])) <= 18.0 and absf(pos.x) <= 220.0:
			return true
	for hs in hyper_slices:
		if int(hs["k"]) == k and bool(hs["active"]) and absf(pos.y - float(hs["cy"])) <= 18.0 and absf(pos.x - float(hs["cx"])) <= float(hs["cur_width"]) * 0.5 + 6.0:
			return true
	for fs in fractal_steps:
		if int(fs["k"]) == k and bool(fs["lit"]) and absf(pos.y - float(fs["cy"])) <= 18.0 and absf(pos.x - float(fs["cx"])) <= float(fs["hw"]) + 6.0:
			return true
	for st in stochastic_segments:
		if int(st["k"]) == k and bool(st["locked"]) and absf(pos.y - float(st["cy"])) <= 18.0 and absf(pos.x - float(st["cx"])) <= float(st["hw"]) + 6.0:
			return true
	return false


func find_segment_by_id(sid: String) -> int:
	for i in range(segments.size()):
		if str(segments[i]["id"]) == sid:
			return i
	return -1


func is_segment_pivoted_90(sid: String) -> bool:
	var idx: int = find_segment_by_id(sid)
	if idx < 0:
		return false
	return absf(sin(float(segments[idx]["pivot_angle"]))) > 0.65


func get_segment_pivot_angle(sid: String) -> float:
	var idx: int = find_segment_by_id(sid)
	if idx < 0:
		return 0.0
	return float(segments[idx]["pivot_angle"])


func set_segment_target_pivot(sid: String, ang: float, snap: bool = false) -> void:
	var idx: int = find_segment_by_id(sid)
	if idx < 0:
		return
	var s: Dictionary = segments[idx]
	s["target_pivot"] = ang
	if snap:
		s["pivot_angle"] = ang
		var body_p: StaticBody2D = s["body"] as StaticBody2D
		if is_instance_valid(body_p):
			body_p.rotation = ang
		var cs_p: CollisionShape2D = s["cs"] as CollisionShape2D
		if is_instance_valid(cs_p):
			cs_p.one_way_collision = absf(sin(ang)) < 0.35
	s["glow"] = 1.0
	mark_plane_dirty(int(s["k"]))


func get_segment_center(sid: String) -> Vector2:
	var idx: int = find_segment_by_id(sid)
	if idx < 0:
		return Vector2.ZERO
	return segments[idx]["center"] as Vector2


func bump_eq_group_bias(seg_idx: int, delta_bias: float) -> bool:
	if seg_idx < 0 or seg_idx >= segments.size():
		return false
	var grp: String = str(segments[seg_idx]["linked_eq_group"])
	if grp.is_empty() or not _eq_groups.has(grp):
		return false
	var pair: Array = _eq_groups[grp]
	if pair.is_empty():
		return false
	var sa: Dictionary = segments[int(pair[0])]
	sa["eq_bias"] = clampf(float(sa["eq_bias"]) + delta_bias, -110.0, 110.0)
	sa["glow"] = 1.0
	mark_plane_dirty(int(sa["k"]))
	return true


func is_eq_group_tilted(grp: String, thresh: float = 48.0) -> bool:
	if not _eq_groups.has(grp):
		return false
	var pair: Array = _eq_groups[grp]
	if pair.is_empty():
		return false
	var sa: Dictionary = segments[int(pair[0])]
	return absf(float(sa["eq_offset"])) >= thresh or absf(float(sa["eq_bias"])) >= thresh


func is_segment_expanded(sid: String) -> bool:
	var idx: int = find_segment_by_id(sid)
	if idx < 0:
		return false
	return float(segments[idx]["expand_mult"]) > 1.4 or float(segments[idx]["expand_timer"]) > 0.0


func is_curve_inverted(cid: String) -> bool:
	var idx: int = find_curve_by_id(cid)
	if idx < 0:
		return false
	return float(curves[idx]["target_sign"]) < 0.0


func both_slices_active(id_a: String, id_b: String) -> bool:
	var a_on := false
	var b_on := false
	for hs in hyper_slices:
		var hid: String = str(hs["id"])
		if hid == id_a and bool(hs["active"]):
			a_on = true
		elif hid == id_b and bool(hs["active"]):
			b_on = true
	return a_on and b_on


func find_curve_by_id(cid: String) -> int:
	for i in range(curves.size()):
		if str(curves[i]["id"]) == cid:
			return i
	return -1


func find_curve_near(pos: Vector2, radius: float = 110.0) -> int:
	var best_i: int = -1
	var best_d: float = radius
	for i in range(curves.size()):
		var c: Dictionary = curves[i]
		var cx: float = clampf(pos.x, float(c["x0"]), float(c["x1"]))
		var ys := _eval_curve_y_and_slope(c, cx)
		var d: float = pos.distance_to(Vector2(cx, ys.x))
		if d < best_d:
			best_d = d
			best_i = i
	return best_i


func find_segment_near(pos: Vector2, k: int, radius: float = 65.0) -> int:
	var best_i: int = -1
	var best_d: float = radius
	for i in range(segments.size()):
		var s: Dictionary = segments[i]
		if int(s["k"]) != k:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		var dx: float = maxf(0.0, absf(pos.x - c.x) - hw)
		var dy: float = absf(pos.y - c.y)
		var d: float = sqrt(dx * dx + dy * dy)
		if d < best_d:
			best_d = d
			best_i = i
	return best_i
