class_name StudioMathWorld2D
extends Node2D

## MathWorld2D v3 — Identité 100 % Animation vs. Math :
##   - Typographie sans-serif blanche monumentale unifiée (`NotoSans`/`NotoSansMath`, "avm_sans"
##     par défaut, "typst" en option pour Test 2).
##   - Armes mathématiques physiques ("math_weapon" : épée "+1" avec garde "+" et lame "1" à bec,
##     bâton "1"/"−") avec poignées `grip_L`/`grip_R` pour `two_hand_grip` ET éventail blanc
##     translucide automatique sur 1–2 frames de balayage rapide (exact style duel f=030!).
##   - Rival e^(iπ) duelliste articulé ("living_rival") qui manie sa propre lame blanche!
##   - Étincelles de choc blanches fines et sèches (`clash_sparks`) + ondes fines (`shock_ring`)
##     sur fond noir pur (ZÉRO flash gris sale!).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const CACHE_INDEX_PATH := "res://studio_avm/cache/math_paths.json"
const CACHE_DIR_RES := "res://studio_avm/cache"

const COL_WHITE := Color(1.0, 1.0, 1.0, 1.0)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)

var _entities: Array[Dictionary] = []
var _entity_by_id: Dictionary = {}
var _svg_index: Dictionary = {}
var _tex_cache: Dictionary = {}
var _rings: Array[Dictionary] = []        # Ondes de choc blanches fines
var _sparks: Array[Dictionary] = []       # Traits fins radiaux blancs (exact style duel f=030!)
var _clash_puffs: Array[Dictionary] = []  # Bouffée blanche localisée + halo doux de choc (2-3 frames)
var _ground_y: float = 565.0
var _shot_t: float = 0.0
var _cam_zoom: float = 1.0
var _actor_pose_lookup: Callable

var _batch = VEC_BATCH_SCRIPT.new()
var _pts_grid := PackedVector2Array()
var _col_grid := PackedColorArray()
var _pts_main := PackedVector2Array()
var _col_main := PackedColorArray()
var _pts_gold := PackedVector2Array()
var _col_gold := PackedColorArray()


func _ready() -> void:
	_load_svg_index()


func _load_svg_index() -> void:
	_svg_index.clear()
	if not FileAccess.file_exists(CACHE_INDEX_PATH):
		return
	var f := FileAccess.open(CACHE_INDEX_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		_svg_index = parsed


func set_actor_pose_lookup(cb: Callable) -> void:
	_actor_pose_lookup = cb


func load_entities(entities_raw: Array, _math_ops: Array, ground_y: float, _shot_dir: String = "") -> void:
	_load_svg_index()
	_entities.clear()
	_entity_by_id.clear()
	_rings.clear()
	_sparks.clear()
	_clash_puffs.clear()
	_ground_y = ground_y
	for raw in entities_raw:
		if not (raw is Dictionary):
			continue
		var e: Dictionary = (raw as Dictionary).duplicate(true)
		var eid: String = str(e.get("id", "ent_%d" % _entities.size()))
		e["id"] = eid
		e["_broken_active"] = false
		e["_broken_tokens"] = []
		e["_mood"] = str(e.get("mood", "IDLE"))
		e["_mood_t0"] = 0.0
		e["_chirp_t"] = -10.0
		e["_prev_ang"] = deg_to_rad(float(e.get("angle_deg", -65.0)))
		e["_ang_delta"] = 0.0
		e["_prev_arm_ang"] = deg_to_rad(float(e.get("arm_angle_deg", -140.0)))
		e["_arm_delta"] = 0.0
		e["_prev_rad_ang"] = float(e.get("radius_angle", 0.0))
		e["_rad_ang_vel"] = 0.0
		_entities.append(e)
		_entity_by_id[eid] = e
	queue_redraw()


func spawn_clash_sparks(pos: Vector2, count: int = 14, radius_spd: float = 460.0, col: Color = COL_WHITE) -> void:
	## Exact style duel f=030 : bouffée blanche organique localisée (3 frames) + halo radial doux + fins traits radiaux blancs.
	_clash_puffs.append({"pos": pos, "age": 0.0, "dur": 0.14, "glow_r": 155.0, "col": col})
	var n: int = clampi(count, 6, 22)
	for i in range(n):
		var s: float = sin(float(i * 29 + int(_shot_t * 100.0)) * 12.9898) * 43758.5453
		var rnd: float = s - floorf(s)
		var s2: float = sin(float(i * 47 + 7) * 78.233) * 43758.5453
		var rnd2: float = s2 - floorf(s2)
		var ang: float = TAU * (float(i) + rnd * 0.65) / float(n)
		_sparks.append({
			"origin": pos,
			"dir": Vector2(cos(ang), sin(ang)),
			"r0": 14.0 + rnd * 18.0,
			"len": 24.0 + rnd2 * 44.0,
			"spd": radius_spd * (0.55 + rnd * 0.75),
			"age": 0.0,
			"dur": 0.15 + rnd2 * 0.11,
			"col": col,
		})


func spawn_shock_ring(pos: Vector2, max_r: float = 160.0, dur: float = 0.34, col: Color = COL_WHITE) -> void:
	_rings.append({"pos": pos, "age": 0.0, "dur": dur, "max_r": max_r, "col": col})


func evaluate(shot_t: float, dt: float, cam_zoom: float, _ink_invert: float = 0.0) -> void:
	_shot_t = shot_t
	_cam_zoom = maxf(0.25, cam_zoom)
	if dt > 0.0001:
		for i in range(_rings.size() - 1, -1, -1):
			_rings[i]["age"] = float(_rings[i]["age"]) + dt
			if float(_rings[i]["age"]) >= float(_rings[i]["dur"]):
				_rings.remove_at(i)
		for i in range(_sparks.size() - 1, -1, -1):
			_sparks[i]["age"] = float(_sparks[i]["age"]) + dt
			if float(_sparks[i]["age"]) >= float(_sparks[i]["dur"]):
				_sparks.remove_at(i)
		for i in range(_clash_puffs.size() - 1, -1, -1):
			_clash_puffs[i]["age"] = float(_clash_puffs[i]["age"]) + dt
			if float(_clash_puffs[i]["age"]) >= float(_clash_puffs[i]["dur"]):
				_clash_puffs.remove_at(i)

		for e in _entities:
			var kind: String = str(e.get("kind", ""))
			if bool(e.get("_broken_active", false)):
				for tk in e["_broken_tokens"]:
					var tp: Vector2 = tk["pos"]
					var tv: Vector2 = tk["vel"]
					tv.y += 1180.0 * dt
					tp += tv * dt
					var fl: float = _ground_y - 26.0
					if tp.y > fl:
						tp.y = fl
						tv.y = -absf(tv.y) * 0.42
						tv.x *= 0.80
						tk["rot_vel"] = float(tk["rot_vel"]) * 0.70
					tk["pos"] = tp; tk["vel"] = tv
					tk["rot"] = float(tk["rot"]) + float(tk["rot_vel"]) * dt
			elif kind == "math_weapon":
				var ang: float = deg_to_rad(_eval_scalar(e, "angle_deg", _shot_t, -65.0))
				e["_ang_delta"] = wrapf(ang - float(e.get("_prev_ang", ang)), -PI, PI)
				e["_prev_ang"] = ang
			elif kind == "living_rival":
				var aang: float = deg_to_rad(_eval_scalar(e, "arm_angle_deg", _shot_t, -145.0))
				e["_arm_delta"] = wrapf(aang - float(e.get("_prev_arm_ang", aang)), -PI, PI)
				e["_prev_arm_ang"] = aang
			elif kind == "unit_circle":
				var cur_ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
				e["_rad_ang_vel"] = (cur_ang - float(e.get("_prev_rad_ang", cur_ang))) / dt
				e["_prev_rad_ang"] = cur_ang
	else:
		# Hitstop (dt == 0) : efface tout delta de smear pour zéro bavure figée!
		for e in _entities:
			e["_ang_delta"] = 0.0
			e["_arm_delta"] = 0.0
	queue_redraw()


func trigger_event(ev: Dictionary) -> void:
	var etype: String = str(ev.get("type", ""))
	var eid: String = str(ev.get("entity", ""))
	if etype == "clash_sparks" or etype == "sparks":
		var pa: Array = ev.get("pos", [640.0, 440.0])
		var col: Color = COL_GOLD if bool(ev.get("gold", false)) else COL_WHITE
		spawn_clash_sparks(Vector2(float(pa[0]), float(pa[1])), int(ev.get("count", 14)), float(ev.get("speed", 460.0)), col)
		if bool(ev.get("ring", false)):
			spawn_shock_ring(Vector2(float(pa[0]), float(pa[1])), float(ev.get("ring_r", 115.0)), 0.26, col)
		return
	if etype == "shock_ring":
		var pa2: Array = ev.get("pos", [640.0, 440.0])
		spawn_shock_ring(Vector2(float(pa2[0]), float(pa2[1])), float(ev.get("max_r", 220.0)), float(ev.get("dur", 0.45)), COL_WHITE)
		return
	if etype == "rival_mood" and _entity_by_id.has(eid):
		var ent: Dictionary = _entity_by_id[eid]
		ent["_mood"] = str(ev.get("mood", "IDLE"))
		ent["_mood_t0"] = _shot_t
		if bool(ev.get("chirp", false)) or str(ent["_mood"]) == "HAPPY_CHIRP":
			ent["_chirp_t"] = _shot_t
		return
	if etype == "math_op":
		var op: String = str(ev.get("op", ""))
		if op == "break_equation" and _entity_by_id.has(eid):
			var e_b: Dictionary = _entity_by_id[eid]
			if not bool(e_b.get("_broken_active", false)):
				e_b["_broken_active"] = true
				var pos: Vector2 = _eval_entity_pos(e_b, _shot_t)
				var fs: float = float(e_b.get("font_size", 124))
				var raw_toks: PackedStringArray = str(e_b.get("text", "1 + 1 = 2")).split(" ", false)
				var n: int = raw_toks.size()
				var sp_px: float = fs * 0.72
				var toks: Array = []
				for ti in range(n):
					var lx: float = (-0.5 * float(n - 1) + float(ti)) * sp_px
					var dir_x: float = (float(ti) - float(n - 1) * 0.5) * 140.0 - 40.0
					toks.append({
						"text": raw_toks[ti],
						"pos": pos + Vector2(lx, 0.0),
						"vel": Vector2(dir_x, -280.0 - float((ti % 3) * 85)),
						"rot": 0.0,
						"rot_vel": (float(ti) - float(n - 1) * 0.5) * 2.8,
					})
				e_b["_broken_tokens"] = toks
				spawn_clash_sparks(pos, 12, 460.0, COL_WHITE)
		elif op == "annihilate":
			var bpos := _eval_entity_pos(_entity_by_id[eid], _shot_t) if _entity_by_id.has(eid) else Vector2(640.0, 420.0)
			if ev.has("pos"):
				bpos = Vector2(float(ev["pos"][0]), float(ev["pos"][1]))
			spawn_shock_ring(bpos, float(ev.get("max_r", 280.0)), float(ev.get("dur", 0.65)), COL_WHITE)
			spawn_shock_ring(bpos, float(ev.get("max_r", 280.0)) * 0.72, float(ev.get("dur", 0.65)) * 0.85, COL_GOLD)
			spawn_clash_sparks(bpos, 16, 560.0, COL_WHITE)


func get_handle_world(ref: String):
	var parts: PackedStringArray = ref.split(".")
	if parts.size() < 2:
		return null
	var eid: String = parts[0]
	var hname: String = parts[1]
	if not _entity_by_id.has(eid):
		return null
	var e: Dictionary = _entity_by_id[eid]
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	if str(e.get("kind", "")) == "math_weapon":
		var ang: float = deg_to_rad(_eval_scalar(e, "angle_deg", _shot_t, -65.0))
		var axis := Vector2(cos(ang), sin(ang))
		match hname:
			"grip_R": return pos + axis * 8.0
			"grip_L": return pos - axis * 20.0
			"tip": return pos + axis * float(e.get("length", 145.0))
			_: return pos
	match hname:
		"center": return pos
		"grip_L": return pos + Vector2(-float(e.get("grip_half_w", 46.0)), 0.0)
		"grip_R": return pos + Vector2(float(e.get("grip_half_w", 46.0)), 0.0)
		"radius_tip":
			var r: float = _eval_scalar(e, "radius", _shot_t, 200.0)
			var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
			return pos + Vector2(cos(ang), sin(ang)) * r
		_: return pos


func _eval_entity_pos(e: Dictionary, t: float) -> Vector2:
	if e.has("attach_to") and _actor_pose_lookup.is_valid():
		var att: Dictionary = e["attach_to"]
		if t >= float(att.get("t0", 0.0)) - 0.001 and t <= float(att.get("t1", 9999.0)) + 0.001:
			var jpos = _actor_pose_lookup.call(str(att.get("actor", "astrolabe")), str(att.get("joint", "hand_R")))
			if jpos is Vector2:
				var off_a: Array = att.get("offset", [0.0, 0.0])
				return jpos + Vector2(float(off_a[0]), float(off_a[1]))

	if e.has("pos_keys"):
		var keys: Array = e["pos_keys"]
		if keys.is_empty():
			return Vector2(640.0, 360.0)
		if keys.size() == 1 or t <= float(keys[0].get("t", 0.0)):
			return Vector2(float(keys[0]["pos"][0]), float(keys[0]["pos"][1]))
		var last: Dictionary = keys[keys.size() - 1]
		if t >= float(last.get("t", 0.0)):
			return Vector2(float(last["pos"][0]), float(last["pos"][1]))
		for i in range(keys.size() - 1):
			var ka: Dictionary = keys[i]; var kb: Dictionary = keys[i + 1]
			var ta: float = float(ka.get("t", 0.0)); var tb: float = float(kb.get("t", ta + 0.001))
			if t >= ta and t <= tb:
				var u_lin: float = clampf((t - ta) / maxf(0.0001, tb - ta), 0.0, 1.0)
				var u: float = StudioTimingCurves.eval(u_lin, str(kb.get("curve", "SMOOTH")))
				var pa := Vector2(float(ka["pos"][0]), float(ka["pos"][1]))
				var pb := Vector2(float(kb["pos"][0]), float(kb["pos"][1]))
				var p: Vector2 = pa.lerp(pb, u)
				var arc_h: float = float(kb.get("arc_height", 0.0))
				if absf(arc_h) > 0.01:
					p.y -= 4.0 * u_lin * (1.0 - u_lin) * arc_h
				return p
	var pa_d: Array = e.get("pos", [640.0, 360.0])
	return Vector2(float(pa_d[0]), float(pa_d[1]))


func _eval_scalar(e: Dictionary, field_base: String, t: float, fallback: float) -> float:
	var kname: String = field_base + "_keys"
	if e.has(kname):
		var keys: Array = e[kname]
		if keys.is_empty():
			return fallback
		if keys.size() == 1 or t <= float(keys[0].get("t", 0.0)):
			return float(keys[0].get("v", fallback))
		var last: Dictionary = keys[keys.size() - 1]
		if t >= float(last.get("t", 0.0)):
			return float(last.get("v", fallback))
		for i in range(keys.size() - 1):
			var ka: Dictionary = keys[i]; var kb: Dictionary = keys[i + 1]
			var ta: float = float(ka.get("t", 0.0)); var tb: float = float(kb.get("t", ta + 0.001))
			if t >= ta and t <= tb:
				var u_lin: float = clampf((t - ta) / maxf(0.0001, tb - ta), 0.0, 1.0)
				var u: float = StudioTimingCurves.eval(u_lin, str(kb.get("curve", "SMOOTH")))
				return lerpf(float(ka.get("v", fallback)), float(kb.get("v", fallback)), u)
	return float(e.get(field_base, fallback))


func _get_svg_texture(typst_expr: String, font_size: float, color_name: String) -> ImageTexture:
	var cache_key: String = "%s|%.1f|%s" % [typst_expr, font_size, color_name]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key]
	var matched_file: String = ""
	for h in _svg_index.keys():
		var ent: Dictionary = _svg_index[h]
		if str(ent.get("expr", "")) == typst_expr and str(ent.get("color", "white")) == color_name:
			matched_file = CACHE_DIR_RES + "/" + str(ent.get("svg_file", ""))
			break
	if matched_file.is_empty() or not FileAccess.file_exists(matched_file):
		return null
	var f := FileAccess.open(matched_file, FileAccess.READ)
	if f == null:
		return null
	var svg_txt: String = f.get_as_text()
	f.close()
	var img := Image.new()
	if img.load_svg_from_string(svg_txt, 3.0) != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


func _draw() -> void:
	_pts_grid.clear(); _col_grid.clear()
	_pts_main.clear(); _col_main.clear()
	_pts_gold.clear(); _col_gold.clear()
	var inv_z: float = 1.0 / maxf(0.35, _cam_zoom)

	for e in _entities:
		if _shot_t < float(e.get("t0", -1.0)) - 0.001 or _shot_t > float(e.get("t1", 9999.0)) + 0.001:
			continue
		var alpha: float = clampf(_eval_scalar(e, "alpha", _shot_t, 1.0), 0.0, 1.0)
		if alpha <= 0.005:
			continue
		if str(e.get("kind", "")) == "unit_circle":
			_queue_unit_circle(e, alpha)

	_batch.begin()
	_batch.add_lines(_pts_grid, _col_grid, maxf(1.25, 1.35 * inv_z), 0.85)
	_batch.add_lines(_pts_gold, _col_gold, maxf(2.0, 2.5 * inv_z), 0.88)
	_batch.add_lines(_pts_main, _col_main, maxf(2.1, 2.75 * inv_z), 0.90)
	_batch.end_and_draw(self)

	for e in _entities:
		if _shot_t < float(e.get("t0", -1.0)) - 0.001 or _shot_t > float(e.get("t1", 9999.0)) + 0.001:
			continue
		var alpha: float = clampf(_eval_scalar(e, "alpha", _shot_t, 1.0), 0.0, 1.0)
		if alpha <= 0.005:
			continue
		match str(e.get("kind", "")):
			"unit_circle": _draw_unit_circle_overlays(e, alpha)
			"equation", "symbol": _draw_equation_entity(e, alpha)
			"math_weapon": _draw_math_weapon(e, alpha)
			"living_rival": _draw_living_rival(e, alpha)

	# Ondes de choc fines
	for rg in _rings:
		var u: float = clampf(float(rg["age"]) / maxf(0.01, float(rg["dur"])), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.6)
		var rad: float = lerpf(18.0, float(rg["max_r"]), ease_u)
		var c: Color = rg["col"]
		draw_arc(rg["pos"], rad, 0.0, TAU, 56, Color(c.r, c.g, c.b, (1.0 - u) * 0.88), maxf(1.6, 4.2 * (1.0 - u * 0.7)), true)

	# Bouffées blanches localisées + halo radial velouté sans anneaux (exact duel/f_030.png!)
	for pf in _clash_puffs:
		var u: float = clampf(float(pf["age"]) / maxf(0.01, float(pf["dur"])), 0.0, 1.0)
		var fade: float = pow(1.0 - u, 1.55)
		var pp: Vector2 = pf["pos"]
		var gr: float = float(pf["glow_r"]) * (0.90 + u * 0.28)
		var c: Color = pf["col"]
		for gi in range(16, 0, -1):
			var frac: float = float(gi) / 16.0
			var a_step: float = (1.0 - frac * 0.72) * 0.028 * fade
			draw_circle(pp, gr * frac, Color(c.r, c.g, c.b, a_step))
		var pr: float = 23.0 * (1.0 - u * 0.30)
		draw_circle(pp, pr, Color(1.0, 1.0, 1.0, 0.96 * fade))
		draw_circle(pp + Vector2(-12.0, -9.0), pr * 0.74, Color(1.0, 1.0, 1.0, 0.92 * fade))
		draw_circle(pp + Vector2(13.0, 8.0), pr * 0.66, Color(1.0, 1.0, 1.0, 0.90 * fade))
		draw_circle(pp + Vector2(8.0, -12.0), pr * 0.56, Color(1.0, 1.0, 1.0, 0.88 * fade))

	# Étincelles radiales fines Alan Becker (duel f=030!)
	for sp in _sparks:
		var u: float = clampf(float(sp["age"]) / maxf(0.01, float(sp["dur"])), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var orig: Vector2 = sp["origin"]
		var dir: Vector2 = sp["dir"]
		var r_head: float = float(sp["r0"]) + ease_u * float(sp["spd"]) * float(sp["dur"])
		var seg_l: float = float(sp["len"]) * (1.0 - u * 0.75)
		var c: Color = sp["col"]
		draw_line(orig + dir * maxf(0.0, r_head - seg_l), orig + dir * r_head, Color(c.r, c.g, c.b, (1.0 - u) * 0.96), maxf(1.6, 2.6 * (1.0 - u * 0.4)), true)


func _draw_sweep_fan(pivot: Vector2, length: float, ang_prev: float, ang_cur: float, alpha: float) -> void:
	## Éventail blanc translucide sur 1–2 frames de balayage rapide (exact style duel f=030!)
	var diff: float = wrapf(ang_cur - ang_prev, -PI, PI)
	if absf(diff) < 0.15:
		return
	var steps: int = 12
	var fan_pts := PackedVector2Array([pivot])
	for i in range(steps + 1):
		var a: float = ang_prev + diff * (float(i) / float(steps))
		fan_pts.append(pivot + Vector2(cos(a), sin(a)) * length)
	var cols := PackedColorArray([Color(1.0, 1.0, 1.0, 0.05 * alpha)])
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		cols.append(Color(1.0, 1.0, 1.0, (0.04 + u * u * 0.34) * alpha))
	draw_polygon(fan_pts, cols)


func _draw_math_weapon(e: Dictionary, alpha: float) -> void:
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	var ang: float = deg_to_rad(_eval_scalar(e, "angle_deg", _shot_t, -65.0))
	var delta_a: float = float(e.get("_ang_delta", 0.0))
	var length: float = float(e.get("length", 145.0))
	var sw: float = float(e.get("stroke_w", 11.0))
	var wtype: String = str(e.get("weapon_type", "plus_one_sword"))
	var col := Color(1.0, 1.0, 1.0, alpha)

	var axis := Vector2(cos(ang), sin(ang))
	var perp := Vector2(-axis.y, axis.x)

	# 1. Éventail de mouvement blanc translucide automatique sur balayage rapide (1–2 frames max!)
	if absf(delta_a) > 0.15:
		_draw_sweep_fan(pos, length, ang - delta_a * 1.55, ang, alpha)

	# 2. Géométrie exacte de l'arme (+1 Sword avec garde '+' et bec du '1', ou bâton '1'/'−')
	if wtype == "plus_one_sword":
		# Pommeau + lame '1'
		var pommel: Vector2 = pos - axis * 28.0
		var tip: Vector2 = pos + axis * length
		draw_line(pommel, tip, col, sw, true)
		# Garde '+' nette centrée au grip
		var guard_hw: float = float(e.get("guard_hw", 30.0))
		draw_line(pos - perp * guard_hw, pos + perp * guard_hw, col, sw * 0.90, true)
		# Bec du chiffre '1' au sommet de la lame (signature duel/f_020.png!)
		var beak_dir: Vector2 = (-axis * 0.72 - perp * 0.69).normalized()
		draw_line(tip, tip + beak_dir * 32.0, col, sw * 0.92, true)
	else:
		# Bâton / lame '1' ou '−'
		draw_line(pos - axis * 20.0, pos + axis * length, col, sw, true)


func _queue_unit_circle(e: Dictionary, alpha: float) -> void:
	var ctr: Vector2 = _eval_entity_pos(e, _shot_t)
	var r: float = _eval_scalar(e, "radius", _shot_t, 268.0)
	var draw_prog: float = clampf(_eval_scalar(e, "draw_progress", _shot_t, 1.0), 0.0, 1.0)
	var g_alpha: float = clampf(_eval_scalar(e, "grid_alpha", _shot_t, 0.85), 0.0, 1.0) * alpha
	var step: float = maxf(24.0, float(e.get("grid_cell_px", 89.0)))

	if g_alpha > 0.01 and draw_prog > 0.65:
		var n_max: int = int(floor(r / step))
		for ix in range(-n_max, n_max + 1):
			var lx: float = float(ix) * step
			var rem: float = r * r - lx * lx
			if rem <= 4.0:
				continue
			var hy: float = sqrt(rem)
			_pts_grid.append(ctr + Vector2(lx, -hy)); _pts_grid.append(ctr + Vector2(lx, hy))
			_col_grid.append(Color(1.0, 1.0, 1.0, (0.34 if ix == 0 else 0.22) * g_alpha))
		for iy in range(-n_max, n_max + 1):
			var ly: float = float(iy) * step
			var rem: float = r * r - ly * ly
			if rem <= 4.0:
				continue
			var hx: float = sqrt(rem)
			_pts_grid.append(ctr + Vector2(-hx, ly)); _pts_grid.append(ctr + Vector2(hx, ly))
			_col_grid.append(Color(1.0, 1.0, 1.0, (0.34 if iy == 0 else 0.22) * g_alpha))

	var arc_span: float = TAU * draw_prog
	var prev := ctr + Vector2(r, 0.0)
	var c_ring := Color(1.0, 1.0, 1.0, 0.96 * alpha)
	for s in range(1, 129):
		var a: float = -arc_span * float(s) / 128.0
		var cur := ctr + Vector2(cos(a), sin(a)) * r
		_pts_main.append(prev); _pts_main.append(cur); _col_main.append(c_ring)
		prev = cur

	if bool(e.get("show_radius", true)):
		var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
		var tip := ctr + Vector2(cos(ang), sin(ang)) * r
		_pts_main.append(ctr); _pts_main.append(tip); _col_main.append(c_ring)
		if bool(e.get("show_trig", false)):
			var px := Vector2(tip.x, ctr.y)
			var c_tri := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92 * alpha)
			_pts_gold.append(ctr); _pts_gold.append(px); _col_gold.append(c_tri)
			_pts_gold.append(px); _pts_gold.append(tip); _col_gold.append(c_tri)


func _draw_unit_circle_overlays(e: Dictionary, alpha: float) -> void:
	var ctr: Vector2 = _eval_entity_pos(e, _shot_t)
	var r: float = _eval_scalar(e, "radius", _shot_t, 268.0)
	var g_alpha: float = clampf(_eval_scalar(e, "grid_alpha", _shot_t, 0.85), 0.0, 1.0) * alpha
	var step: float = maxf(24.0, float(e.get("grid_cell_px", 89.0)))

	var vel_a: float = float(e.get("_rad_ang_vel", 0.0))
	if bool(e.get("show_radius", true)) and absf(vel_a) > 0.9:
		var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
		_draw_sweep_fan(ctr, r - 1.0, ang - clampf(vel_a * 0.16, -0.75, 0.75), ang, alpha)

	if g_alpha > 0.05:
		var n_max: int = int(floor(r / step))
		var p_col := Color(1.0, 1.0, 1.0, 0.50 * g_alpha)
		var dot_r: float = maxf(1.6, 1.85 / maxf(0.35, _cam_zoom))
		for ix in range(-n_max, n_max + 1):
			var lx: float = float(ix) * step
			for iy in range(-n_max, n_max + 1):
				var ly: float = float(iy) * step
				if lx * lx + ly * ly < (r - 10.0) * (r - 10.0):
					draw_circle(ctr + Vector2(lx, ly), dot_r, p_col)

	var rad_cnt: int = int(e.get("radians_count", 0))
	var draw_prog: float = clampf(_eval_scalar(e, "draw_progress", _shot_t, 1.0), 0.0, 1.0)
	var rad_fade: float = clampf((draw_prog - 0.72) / 0.28, 0.0, 1.0)
	if rad_cnt > 0 and rad_fade > 0.01:
		for k in range(clampi(rad_cnt, 0, 6)):
			var a0: float = -float(k); var a1: float = -float(k + 1)
			var poly := PackedVector2Array([ctr])
			for s in range(13):
				var aa: float = lerpf(a0, a1, float(s) / 12.0)
				poly.append(ctr + Vector2(cos(aa), sin(aa)) * (r - 1.5))
			draw_colored_polygon(poly, Color(0.86, 0.89, 0.94, (0.20 if k % 2 == 0 else 0.11) * alpha * rad_fade))

	if bool(e.get("show_radius", true)):
		var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
		var tip := ctr + Vector2(cos(ang), sin(ang)) * r
		draw_circle(ctr, 4.2, Color(1.0, 1.0, 1.0, alpha))
		draw_circle(tip, 5.5, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha))

	if bool(e.get("show_axes_labels", false)):
		var lsz: int = clampi(int(round(r * 0.16)), 22, 36)
		var pad: float = maxf(28.0, r * 0.13)
		var lc := Color(1.0, 1.0, 1.0, alpha)
		MathGlyphEngine.draw_glyph(self, "1", ctr + Vector2(r + pad, 0.0), lsz, lc)
		MathGlyphEngine.draw_glyph(self, "−1", ctr + Vector2(-r - pad * 1.15, 0.0), lsz, lc)
		MathGlyphEngine.draw_glyph(self, "i", ctr + Vector2(0.0, -r - pad), lsz, lc, false)
		MathGlyphEngine.draw_glyph(self, "−i", ctr + Vector2(0.0, r + pad), lsz, lc, false)
		MathGlyphEngine.draw_glyph(self, "0", ctr + Vector2(15.0, 18.0), maxi(16, int(lsz * 0.72)), Color(1.0, 1.0, 1.0, 0.55 * alpha))


func _draw_equation_entity(e: Dictionary, alpha: float) -> void:
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	var fs: int = int(e.get("font_size", 124))
	var sc: float = maxf(0.1, _eval_scalar(e, "scale", _shot_t, 1.0))
	var rot_deg: float = _eval_scalar(e, "rot_deg", _shot_t, 0.0)
	var tint := Color(1.0, 1.0, 1.0, alpha)

	if bool(e.get("_broken_active", false)):
		for tk in e["_broken_tokens"]:
			MathGlyphEngine.draw_glyph(self, str(tk["text"]), tk["pos"], int(round(fs * sc)), tint, false, Vector2.ONE, float(tk["rot"]))
		return

	# Par défaut : sans-serif blanc monumental Animation vs. Math ("avm_sans").
	# "typst" reste disponible en opt-in (ou si seul le champ `typst` est fourni sans `text`, comme Test 2).
	var rmode: String = str(e.get("render_mode", "typst" if (e.has("typst") and not e.has("text")) else "avm_sans"))
	if rmode == "typst" and e.has("typst"):
		var tex: ImageTexture = _get_svg_texture(str(e["typst"]), float(fs), "white")
		if tex != null:
			var tsz: Vector2 = tex.get_size() * (sc / 2.2)
			draw_set_transform(pos, deg_to_rad(rot_deg), Vector2.ONE)
			draw_texture_rect(tex, Rect2(-tsz * 0.5, tsz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return

	# Support exposant propre pour "e^(iπ) + 1 = 0" ou "i²" en NotoSans unifié!
	var txt: String = str(e.get("text", ""))
	if txt == "e^(iπ) + 1 = 0":
		var sz_f: int = int(round(fs * sc))
		MathGlyphEngine.draw_power(self, "e", "iπ", pos + Vector2(-float(sz_f) * 1.48, 0.0), sz_f, tint, false)
		MathGlyphEngine.draw_glyph(self, "+ 1 = 0", pos + Vector2(float(sz_f) * 0.72, 0.0), sz_f, tint, false)
	elif not txt.is_empty():
		MathGlyphEngine.draw_glyph(self, txt, pos, int(round(fs * sc)), tint, false, Vector2.ONE, deg_to_rad(rot_deg))


func _draw_living_rival(e: Dictionary, alpha: float) -> void:
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	var body_g: String = str(e.get("glyph_body", "e"))
	var crown_g: String = str(e.get("glyph_crown", "iπ"))
	var sz: int = int(e.get("font_size", 134))
	var facing: float = _eval_scalar(e, "facing", _shot_t, -1.0)
	var mood: String = str(e.get("_mood", "IDLE"))
	var lt: float = _shot_t - float(e.get("_mood_t0", 0.0))

	var squash := Vector2.ONE
	var off := Vector2.ZERO
	var rot: float = deg_to_rad(_eval_scalar(e, "lean_deg", _shot_t, 0.0))
	match mood:
		"IDLE":
			var br: float = sin(_shot_t * 3.2)
			squash = Vector2(1.0 - br * 0.04, 1.0 + br * 0.045)
			off = Vector2(0.0, -absf(br) * 3.0)
		"STARTLED":
			squash = Vector2(0.84, 1.24)
			off = Vector2(sin(_shot_t * 42.0) * 4.0, -20.0 * sin(clampf(lt * 3.0, 0.0, 1.0) * PI))
			rot += -0.22 * facing
		"HOP_FLEE":
			var ph: float = fposmod(lt * 3.4, 1.0)
			var arc: float = 4.0 * ph * (1.0 - ph)
			squash = Vector2(1.0 / sqrt(maxf(0.6, 1.0 - 0.22 * cos(ph * TAU))), sqrt(maxf(0.6, 1.0 - 0.22 * cos(ph * TAU))))
			off = Vector2(0.0, -arc * 48.0)
			rot += (0.18 - ph * 0.30) * facing
		"FIGHT_BOUNCE":
			var ph2: float = sin(lt * 9.5)
			squash = Vector2(1.0 + ph2 * 0.13, 1.0 - ph2 * 0.13)
			off = Vector2(0.0, -absf(ph2) * 20.0)
			rot += 0.16 * facing
		"EXHAUSTED_LIE":
			squash = Vector2(1.16, 0.82)
			rot = -0.82 * (1.0 if facing >= 0.0 else -1.0)
			off = Vector2(0.0, 8.0)
		"TRUCE_NOD":
			var nod: float = sin(lt * 4.2)
			squash = Vector2(1.0 + nod * 0.05, 1.0 - nod * 0.05)
			rot += (0.04 + nod * 0.14) * facing
		"HAPPY_CHIRP":
			var hop: float = absf(sin(lt * 6.5))
			squash = Vector2(1.0 - hop * 0.12, 1.0 + hop * 0.14)
			off = Vector2(0.0, -hop * 26.0)
			rot += sin(lt * 6.5) * 0.12
		"SHIVER_SCARED":
			squash = Vector2(1.08, 0.90)
			off = Vector2(sin(_shot_t * 48.0) * 4.5, 4.0)

	var col := Color(1.0, 1.0, 1.0, alpha)
	var body_c := pos + Vector2(0.0, -float(sz) * 0.38) + off

	# Lame / bras articulé blanc de e^(iπ) (exact style duel/f_020.png & f_065.png!)
	var arm_vis: float = _eval_scalar(e, "arm_active", _shot_t, 0.0)
	if arm_vis > 0.05:
		var aang: float = deg_to_rad(_eval_scalar(e, "arm_angle_deg", _shot_t, -145.0))
		var adelta: float = float(e.get("_arm_delta", 0.0))
		var alen: float = float(e.get("arm_len", 108.0))
		var asw: float = float(e.get("arm_stroke_w", 10.5))
		var pivot := body_c + Vector2(float(sz) * 0.18 * facing, -float(sz) * 0.08)
		if absf(adelta) > 0.15:
			_draw_sweep_fan(pivot, alen, aang - adelta * 1.5, aang, alpha * arm_vis)
		var adir := Vector2(cos(aang), sin(aang))
		var aperp := Vector2(-adir.y, adir.x)
		var ac := Color(1.0, 1.0, 1.0, alpha * arm_vis)
		draw_line(pivot - adir * 16.0, pivot + adir * alen, ac, asw, true)
		# Petite encoche / garde de bâton math
		draw_line(pivot + adir * 12.0 - aperp * 18.0, pivot + adir * 12.0 + aperp * 18.0, ac, asw * 0.78, true)

	MathGlyphEngine.draw_glyph(self, body_g, body_c, sz, col, false, squash, rot)
	if not crown_g.is_empty():
		var csz: int = maxi(14, int(round(float(sz) * 0.44)))
		var b_px: Vector2 = MathGlyphEngine.measure(body_g, sz, false)
		var c_px: Vector2 = MathGlyphEngine.measure(crown_g, csz, false)
		var c_off := Vector2(b_px.x * 0.40 * squash.x + c_px.x * 0.46, -float(sz) * 0.40 * squash.y).rotated(rot)
		MathGlyphEngine.draw_glyph(self, crown_g, body_c + c_off, csz, col, false, Vector2.ONE, rot * 0.55)

	var chirp_t: float = float(e.get("_chirp_t", -10.0))
	if _shot_t >= chirp_t and _shot_t <= chirp_t + 0.55:
		var cu: float = clampf((_shot_t - chirp_t) / 0.55, 0.0, 1.0)
		var cp := body_c + Vector2(float(sz) * 0.42 * facing, -float(sz) * 0.52)
		for ri in range(3):
			var ru: float = clampf(cu - float(ri) * 0.13, 0.0, 1.0)
			if ru > 0.01:
				var arc_c: float = -0.35 if facing >= 0.0 else (PI + 0.35)
				draw_arc(cp, 18.0 + ru * 48.0, arc_c - 0.62, arc_c + 0.62, 14, Color(1.0, 1.0, 1.0, (1.0 - ru) * 0.96), 3.2, true)
