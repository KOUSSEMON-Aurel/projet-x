class_name StudioMathWorld2D
extends Node2D

## MathWorld2D (Couche 4) — Entités mathématiques vectorielles sans scintillement :
##   - "unit_circle"  : Cercle Unité analytique + grille cartésienne strictement clippée par cordes
##                      sqrt(r²-d²) + épaisseur compensée au zoom (0 scintillement en mouvement/overlap).
##   - "equation" / "symbol" : Rendu Typst SVG haute netteté (ThorVG scale 3.0) avec repli
##                      MathGlyphEngine (STIXTwoMath/NotoSansMath), poignées grip_L/grip_R,
##                      break_equation, combine, annihilate (= 0 onde dorée), multiply_i, taylor_expand.
##   - "curve_rail"   : Courbes y = f(x) praticables (sin, cos, parabola) avec tangente & fléchissement.
##   - "living_rival" : Personnages vivants (e^(iπ), φ, δ, ζ) droits lisibles + squash/stretch + chirp.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const CACHE_INDEX_PATH := "res://studio_avm/cache/math_paths.json"
const CACHE_DIR_RES := "res://studio_avm/cache"

const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)
const COL_WHITE := Color(0.97, 0.98, 1.0, 1.0)
const COL_DARK := Color(0.03, 0.035, 0.05, 1.0)

var _entities: Array[Dictionary] = []
var _entity_by_id: Dictionary = {}
var _svg_index: Dictionary = {}
var _tex_cache: Dictionary = {}      # hash_key -> ImageTexture
var _bursts: Array[Dictionary] = []  # {pos, age, dur, max_r, col}
var _ground_y: float = 544.0
var _shot_t: float = 0.0
var _cam_zoom: float = 1.0
var _ink_invert: float = 0.0
var _actor_focus_xs: Array[float] = []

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


func load_entities(entities_raw: Array, _math_ops: Array, ground_y: float, _shot_dir: String = "") -> void:
	_load_svg_index()
	_entities.clear()
	_entity_by_id.clear()
	_bursts.clear()
	_ground_y = ground_y
	for raw in entities_raw:
		if not (raw is Dictionary):
			continue
		var e: Dictionary = (raw as Dictionary).duplicate(true)
		var eid: String = str(e.get("id", "ent_%d" % _entities.size()))
		e["id"] = eid
		e["_broken_u"] = 0.0
		e["_broken_active"] = false
		e["_annihilate_t"] = -1.0
		e["_rot_i_t"] = -1.0
		e["_rot_i_base"] = float(e.get("rot_deg", 0.0))
		e["_mood"] = str(e.get("mood", "IDLE"))
		e["_mood_t0"] = 0.0
		e["_chirp_t"] = -10.0
		_entities.append(e)
		_entity_by_id[eid] = e
	queue_redraw()


func set_actor_focus_xs(xs: Array[float]) -> void:
	_actor_focus_xs = xs


func evaluate(shot_t: float, dt: float, cam_zoom: float, ink_invert: float) -> void:
	_shot_t = shot_t
	_cam_zoom = maxf(0.25, cam_zoom)
	_ink_invert = clampf(ink_invert, 0.0, 1.0)
	for i in range(_bursts.size() - 1, -1, -1):
		_bursts[i]["age"] = float(_bursts[i]["age"]) + dt
		if float(_bursts[i]["age"]) >= float(_bursts[i]["dur"]):
			_bursts.remove_at(i)
	queue_redraw()


func trigger_event(ev: Dictionary) -> void:
	var etype: String = str(ev.get("type", ""))
	var eid: String = str(ev.get("entity", ""))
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
			_entity_by_id[eid]["_broken_active"] = true
			_entity_by_id[eid]["_broken_t0"] = _shot_t
		elif op == "annihilate":
			var bpos := _eval_entity_pos(_entity_by_id[eid], _shot_t) if _entity_by_id.has(eid) else Vector2(640.0, 420.0)
			if ev.has("pos"):
				var pa: Array = ev["pos"]
				bpos = Vector2(float(pa[0]), float(pa[1]))
			_bursts.append({
				"pos": bpos,
				"age": 0.0,
				"dur": float(ev.get("dur", 0.95)),
				"max_r": float(ev.get("max_r", 230.0)),
				"col": COL_GOLD,
			})
			if _entity_by_id.has(eid):
				_entity_by_id[eid]["_annihilate_t"] = _shot_t
		elif op == "multiply_i" and _entity_by_id.has(eid):
			var ent_m: Dictionary = _entity_by_id[eid]
			ent_m["_rot_i_t"] = _shot_t
			ent_m["_rot_i_base"] = float(ent_m.get("_rot_i_base", 0.0)) + 90.0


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
	match hname:
		"center":
			return pos
		"grip_L":
			return pos + Vector2(-float(e.get("grip_half_w", 34.0)), 0.0)
		"grip_R":
			return pos + Vector2(float(e.get("grip_half_w", 34.0)), 0.0)
		"top":
			return pos + Vector2(0.0, -float(e.get("radius", 40.0)))
		"radius_tip":
			var r: float = _eval_scalar(e, "radius", _shot_t, 160.0)
			var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
			return pos + Vector2(cos(ang), sin(ang)) * r
		_:
			return pos


func sample_rail_y(rail_id: String, world_x: float) -> Dictionary:
	if not _entity_by_id.has(rail_id):
		return {"pos": Vector2(world_x, _ground_y), "tangent": Vector2.RIGHT}
	var e: Dictionary = _entity_by_id[rail_id]
	var y: float = _eval_curve_y(e, world_x, _shot_t)
	var dy: float = _eval_curve_y(e, world_x + 2.0, _shot_t) - _eval_curve_y(e, world_x - 2.0, _shot_t)
	return {"pos": Vector2(world_x, y), "tangent": Vector2(4.0, dy).normalized()}


func _eval_entity_pos(e: Dictionary, t: float) -> Vector2:
	if e.has("pos_keys"):
		var keys: Array = e["pos_keys"]
		if keys.is_empty():
			return Vector2(640.0, 360.0)
		if keys.size() == 1 or t <= float(keys[0].get("t", 0.0)):
			var p0: Array = keys[0]["pos"]
			return Vector2(float(p0[0]), float(p0[1]))
		var last: Dictionary = keys[keys.size() - 1]
		if t >= float(last.get("t", 0.0)):
			var pl: Array = last["pos"]
			return Vector2(float(pl[0]), float(pl[1]))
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


func _eval_curve_y(e: Dictionary, x: float, t: float) -> float:
	var base_y: float = float(e.get("base_y", 420.0))
	var amp: float = float(e.get("amp", 52.0))
	var freq: float = float(e.get("freq", 0.011))
	var phase: float = float(e.get("phase", 0.0)) + t * float(e.get("scroll_speed", 0.0))
	var fn: String = str(e.get("fn", "sin"))
	var y: float = base_y
	if fn == "sin":
		y = base_y - sin((x - float(e.get("x0", 200.0))) * freq + phase) * amp
	elif fn == "cos":
		y = base_y - cos((x - float(e.get("x0", 200.0))) * freq + phase) * amp
	elif fn == "parabola":
		var cx: float = float(e.get("cx", 640.0))
		y = base_y + (x - cx) * (x - cx) * float(e.get("coeff", -0.0008))
	return y


func _get_svg_texture(typst_expr: String, font_size: float, color_name: String) -> ImageTexture:
	var cache_key: String = "%s|%.1f|%s" % [typst_expr, font_size, color_name]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key]
	# Recherche dans l'index généré par math_svg_cache.py
	var matched_file: String = ""
	for h in _svg_index.keys():
		var ent: Dictionary = _svg_index[h]
		if str(ent.get("expr", "")) == typst_expr and absf(float(ent.get("width_pt", 0.0))) > 0.0:
			var sf: String = str(ent.get("svg_file", ""))
			var ctag: String = str(ent.get("color", ""))
			if ctag == color_name or (ctag.is_empty() and ((color_name == "black") == _is_svg_dark(CACHE_DIR_RES + "/" + sf))):
				matched_file = CACHE_DIR_RES + "/" + sf
				break
	if matched_file.is_empty() or not FileAccess.file_exists(matched_file):
		return null
	var f := FileAccess.open(matched_file, FileAccess.READ)
	if f == null:
		return null
	var svg_txt: String = f.get_as_text()
	f.close()
	var img := Image.new()
	var err: int = img.load_svg_from_string(svg_txt, 3.0)
	if err != OK:
		return null
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex


func _is_svg_dark(res_path: String) -> bool:
	var f := FileAccess.open(res_path, FileAccess.READ)
	if f == null:
		return false
	var head: String = f.get_as_text().substr(0, 600)
	f.close()
	return 'fill="#000000"' in head or 'fill="black"' in head


func _draw() -> void:
	_pts_grid.clear(); _col_grid.clear()
	_pts_main.clear(); _col_main.clear()
	_pts_gold.clear(); _col_gold.clear()

	var col_fg: Color = COL_WHITE.lerp(COL_DARK, _ink_invert * 0.96)
	var col_gd: Color = COL_GOLD.lerp(COL_DARK, _ink_invert * 0.92)
	var inv_z: float = 1.0 / maxf(0.35, _cam_zoom)

	# 1. Rendu des cercles unité & courbes d'abord (plan arrière net)
	for e in _entities:
		var t0: float = float(e.get("t0", -1.0))
		var t1: float = float(e.get("t1", 9999.0))
		if _shot_t < t0 - 0.001 or _shot_t > t1 + 0.001:
			continue
		var kind: String = str(e.get("kind", ""))
		var alpha: float = clampf(_eval_scalar(e, "alpha", _shot_t, 1.0), 0.0, 1.0)
		if alpha <= 0.005:
			continue
		if kind == "unit_circle":
			_queue_unit_circle(e, alpha, col_fg, inv_z)
		elif kind == "curve_rail":
			_queue_curve_rail(e, alpha, col_fg, inv_z)

	# Envoi vectoriel batché AA (épaisseur compensée au zoom -> ZERO scintillement!)
	_batch.begin()
	_batch.add_lines(_pts_grid, _col_grid, maxf(1.25, 1.35 * inv_z), 0.85)
	_batch.add_lines(_pts_gold, _col_gold, maxf(2.0, 2.5 * inv_z), 0.88)
	_batch.add_lines(_pts_main, _col_main, maxf(2.1, 2.75 * inv_z), 0.90)
	_batch.end_and_draw(self)

	# 2. Labels du cercle unité, équations Typst SVG / glyphes, rivaux vivants
	for e in _entities:
		var t0: float = float(e.get("t0", -1.0))
		var t1: float = float(e.get("t1", 9999.0))
		if _shot_t < t0 - 0.001 or _shot_t > t1 + 0.001:
			continue
		var kind: String = str(e.get("kind", ""))
		var alpha: float = clampf(_eval_scalar(e, "alpha", _shot_t, 1.0), 0.0, 1.0)
		if alpha <= 0.005:
			continue
		if kind == "unit_circle":
			_draw_unit_circle_overlays(e, alpha, col_fg)
		elif kind == "equation" or kind == "symbol":
			_draw_equation_entity(e, alpha, col_fg, col_gd)
		elif kind == "living_rival":
			_draw_living_rival(e, alpha, col_fg)

	# 3. Ondes dorées d'annihilation '= 0'
	for b in _bursts:
		var u: float = clampf(float(b["age"]) / maxf(0.01, float(b["dur"])), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.6)
		var rad: float = lerpf(16.0, float(b["max_r"]), ease_u)
		var a: float = (1.0 - u) * 0.92
		var bp: Vector2 = b["pos"]
		var bc: Color = b["col"]
		if TEX_GOLD_HALO != null:
			var hr: float = rad * 0.95
			draw_texture_rect(TEX_GOLD_HALO, Rect2(bp - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(bc.r, bc.g, bc.b, a * 0.40))
		draw_arc(bp, rad, 0.0, TAU, 64, Color(bc.r, bc.g, bc.b, a), maxf(2.0, 5.2 * (1.0 - u * 0.7)), true)
		draw_arc(bp, rad * 0.72, 0.0, TAU, 48, Color(col_fg.r, col_fg.g, col_fg.b, a * 0.78), 2.0, true)


func _queue_unit_circle(e: Dictionary, alpha: float, col_fg: Color, inv_z: float) -> void:
	var ctr: Vector2 = _eval_entity_pos(e, _shot_t)
	var r: float = _eval_scalar(e, "radius", _shot_t, 268.0)
	var draw_prog: float = clampf(_eval_scalar(e, "draw_progress", _shot_t, 1.0), 0.0, 1.0)
	var g_alpha: float = clampf(_eval_scalar(e, "grid_alpha", _shot_t, 0.85), 0.0, 1.0) * alpha
	var step: float = maxf(24.0, float(e.get("grid_cell_px", 89.0)))

	# Grille cartésienne STRICTEMENT clippée à l'intérieur du disque via sqrt(r² - d²)
	if g_alpha > 0.01 and draw_prog > 0.65:
		var g_col := Color(col_fg.r, col_fg.g, col_fg.b, 0.28 * g_alpha)
		var n_max: int = int(floor(r / step))
		for ix in range(-n_max, n_max + 1):
			var lx: float = float(ix) * step
			var rem: float = r * r - lx * lx
			if rem <= 4.0:
				continue
			var hy: float = sqrt(rem)
			var lc: Color = Color(col_fg.r, col_fg.g, col_fg.b, (0.34 if ix == 0 else 0.22) * g_alpha)
			_pts_grid.append(ctr + Vector2(lx, -hy))
			_pts_grid.append(ctr + Vector2(lx, hy))
			_col_grid.append(lc)
		for iy in range(-n_max, n_max + 1):
			var ly: float = float(iy) * step
			var rem: float = r * r - ly * ly
			if rem <= 4.0:
				continue
			var hx: float = sqrt(rem)
			var lc: Color = Color(col_fg.r, col_fg.g, col_fg.b, (0.34 if iy == 0 else 0.22) * g_alpha)
			_pts_grid.append(ctr + Vector2(-hx, ly))
			_pts_grid.append(ctr + Vector2(hx, ly))
			_col_grid.append(lc)

	# Circonférence AA 128 segments (épaisseur constante écran via inv_z)
	var arc_span: float = TAU * draw_prog
	var segs: int = 128
	var c_ring := Color(col_fg.r, col_fg.g, col_fg.b, 0.96 * alpha)
	var prev := ctr + Vector2(r, 0.0)
	for s in range(1, segs + 1):
		var a: float = -arc_span * float(s) / float(segs)
		var cur := ctr + Vector2(cos(a), sin(a)) * r
		_pts_main.append(prev); _pts_main.append(cur); _col_main.append(c_ring)
		prev = cur

	# Deuxième cercle concentrique optionnel (parité ref 06:26!)
	var inner_r: float = float(e.get("inner_radius_ratio", 0.0)) * r
	if inner_r > 8.0:
		var c_in := Color(col_fg.r, col_fg.g, col_fg.b, 0.56 * alpha)
		var p_in := ctr + Vector2(inner_r, 0.0)
		for s in range(1, 97):
			var a: float = -TAU * float(s) / 96.0
			var cur_in := ctr + Vector2(cos(a), sin(a)) * inner_r
			_pts_grid.append(p_in); _pts_grid.append(cur_in); _col_grid.append(c_in)
			p_in = cur_in

	# Rayon actif + triangle trigonométrique cos/sin optionnel
	if bool(e.get("show_radius", true)):
		var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
		var tip := ctr + Vector2(cos(ang), sin(ang)) * r
		_pts_main.append(ctr); _pts_main.append(tip); _col_main.append(c_ring)
		if bool(e.get("show_trig", false)):
			var px := Vector2(tip.x, ctr.y)
			var c_tri := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92 * alpha)
			_pts_gold.append(ctr); _pts_gold.append(px); _col_gold.append(c_tri)
			_pts_gold.append(px); _pts_gold.append(tip); _col_gold.append(c_tri)
	var _unused_z: float = inv_z


func _draw_unit_circle_overlays(e: Dictionary, alpha: float, col_fg: Color) -> void:
	var ctr: Vector2 = _eval_entity_pos(e, _shot_t)
	var r: float = _eval_scalar(e, "radius", _shot_t, 268.0)
	var g_alpha: float = clampf(_eval_scalar(e, "grid_alpha", _shot_t, 0.85), 0.0, 1.0) * alpha
	var step: float = maxf(24.0, float(e.get("grid_cell_px", 89.0)))

	# Points d'intersection nets inside circle
	if g_alpha > 0.05:
		var n_max: int = int(floor(r / step))
		var p_col := Color(col_fg.r, col_fg.g, col_fg.b, 0.50 * g_alpha)
		var dot_r: float = maxf(1.6, 1.85 / maxf(0.35, _cam_zoom))
		for ix in range(-n_max, n_max + 1):
			var lx: float = float(ix) * step
			for iy in range(-n_max, n_max + 1):
				var ly: float = float(iy) * step
				if lx * lx + ly * ly < (r - 10.0) * (r - 10.0):
					draw_circle(ctr + Vector2(lx, ly), dot_r, p_col)

	# Secteurs 1 rad..6 rad optionnels (fade-in propre lié à draw_progress)
	var rad_cnt: int = int(e.get("radians_count", 0))
	var draw_prog: float = clampf(_eval_scalar(e, "draw_progress", _shot_t, 1.0), 0.0, 1.0)
	var rad_fade: float = clampf((draw_prog - 0.72) / 0.28, 0.0, 1.0)
	if rad_cnt > 0 and rad_fade > 0.01:
		for k in range(clampi(rad_cnt, 0, 6)):
			var a0: float = -float(k)
			var a1: float = -float(k + 1)
			var poly := PackedVector2Array([ctr])
			for s in range(13):
				var aa: float = lerpf(a0, a1, float(s) / 12.0)
				poly.append(ctr + Vector2(cos(aa), sin(aa)) * (r - 1.5))
			draw_colored_polygon(poly, Color(0.86, 0.89, 0.94, (0.22 if k % 2 == 0 else 0.13) * alpha * rad_fade))

	# Point centre & extrémité du rayon
	if bool(e.get("show_radius", true)):
		var ang: float = _eval_scalar(e, "radius_angle", _shot_t, 0.0)
		var tip := ctr + Vector2(cos(ang), sin(ang)) * r
		draw_circle(ctr, 4.2, Color(col_fg.r, col_fg.g, col_fg.b, alpha))
		draw_circle(tip, 5.5, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha))

	# Labels axes optionnels
	if bool(e.get("show_axes_labels", false)):
		var lsz: int = clampi(int(round(r * 0.14)), 18, 32)
		var pad: float = maxf(24.0, r * 0.11)
		var lc := Color(col_fg.r, col_fg.g, col_fg.b, alpha)
		MathGlyphEngine.draw_glyph(self, "1", ctr + Vector2(r + pad, 0.0), lsz, lc)
		MathGlyphEngine.draw_glyph(self, "−1", ctr + Vector2(-r - pad * 1.1, 0.0), lsz, lc)
		MathGlyphEngine.draw_glyph(self, "i", ctr + Vector2(0.0, -r - pad), lsz, lc, true)
		MathGlyphEngine.draw_glyph(self, "−i", ctr + Vector2(0.0, r + pad), lsz, lc, true)
		MathGlyphEngine.draw_glyph(self, "0", ctr + Vector2(14.0, 16.0), maxi(14, int(lsz * 0.72)), Color(lc.r, lc.g, lc.b, 0.52 * alpha))


func _queue_curve_rail(e: Dictionary, alpha: float, col_fg: Color, _inv_z: float) -> void:
	var x0: float = float(e.get("x0", 120.0))
	var x1: float = float(e.get("x1", 1160.0))
	var steps: int = 96
	var c := Color(col_fg.r, col_fg.g, col_fg.b, 0.85 * alpha)
	var prev := Vector2(x0, _eval_curve_y(e, x0, _shot_t))
	for i in range(1, steps + 1):
		var x: float = lerpf(x0, x1, float(i) / float(steps))
		var cur := Vector2(x, _eval_curve_y(e, x, _shot_t))
		_pts_main.append(prev); _pts_main.append(cur); _col_main.append(c)
		prev = cur


func _draw_equation_entity(e: Dictionary, alpha: float, col_fg: Color, col_gd: Color) -> void:
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	var fs: int = int(e.get("font_size", 52))
	var sc: float = maxf(0.1, _eval_scalar(e, "scale", _shot_t, 1.0))
	var rot_deg: float = _eval_scalar(e, "rot_deg", _shot_t, 0.0)
	if float(e.get("_rot_i_t", -1.0)) >= 0.0:
		var ru: float = clampf((_shot_t - float(e["_rot_i_t"])) / 0.35, 0.0, 1.0)
		var base_b: float = float(e.get("_rot_i_base", 90.0))
		rot_deg = lerpf(base_b - 90.0, base_b, StudioTimingCurves.eval(ru, "ANTICIPATE_OVERSHOOT"))
	var tint: Color = (col_gd if bool(e.get("gold", false)) else col_fg)
	tint.a *= alpha

	if bool(e.get("_broken_active", false)):
		var bu: float = clampf((_shot_t - float(e.get("_broken_t0", 0.0))) / 0.45, 0.0, 1.0)
		var tok_txt: String = str(e.get("text", "1 + 1 = 2"))
		var toks: PackedStringArray = tok_txt.split(" ", false)
		var n: int = toks.size()
		var sp_px: float = float(fs) * 0.92 * sc
		for ti in range(n):
			var base_x: float = (-0.5 * float(n - 1) + float(ti)) * sp_px
			var spread: float = (float(ti) - float(n - 1) * 0.5) * 42.0 * StudioTimingCurves.eval(bu, "SNAP_OUT")
			var lift: float = -sin(bu * PI) * float(24 + (ti % 2) * 28)
			var rot_tok: float = (float(ti) - float(n - 1) * 0.5) * 0.18 * bu
			MathGlyphEngine.draw_glyph(self, toks[ti], pos + Vector2(base_x + spread, lift), int(round(fs * sc)), tint, false, Vector2.ONE, rot_tok)
		return

	# Rendu Typst SVG si en cache (netteté publication!) sinon MathGlyphEngine
	if e.has("typst"):
		var tex: ImageTexture = _get_svg_texture(str(e["typst"]), float(fs), "black" if _ink_invert > 0.5 else "white")
		if tex != null:
			var tsz: Vector2 = tex.get_size() * (sc / 2.2)
			draw_set_transform(pos, deg_to_rad(rot_deg), Vector2.ONE)
			draw_texture_rect(tex, Rect2(-tsz * 0.5, tsz), false, Color(1.0, 1.0, 1.0, alpha) if not bool(e.get("gold", false)) else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return

	var txt: String = str(e.get("text", ""))
	if not txt.is_empty():
		MathGlyphEngine.draw_glyph(self, txt, pos, int(round(fs * sc)), tint, bool(e.get("italic", false)), Vector2.ONE, deg_to_rad(rot_deg))


func _draw_living_rival(e: Dictionary, alpha: float, col_fg: Color) -> void:
	var pos: Vector2 = _eval_entity_pos(e, _shot_t)
	var body_g: String = str(e.get("glyph_body", "e"))
	var crown_g: String = str(e.get("glyph_crown", "iπ"))
	var sz: int = int(e.get("font_size", 96))
	var facing: float = _eval_scalar(e, "facing", _shot_t, -1.0)
	var mood: String = str(e.get("_mood", "IDLE"))
	var lt: float = _shot_t - float(e.get("_mood_t0", 0.0))

	var squash := Vector2.ONE
	var off := Vector2.ZERO
	var rot: float = 0.0
	var crown_off := Vector2.ZERO
	match mood:
		"IDLE":
			var br: float = sin(_shot_t * 3.2)
			squash = Vector2(1.0 - br * 0.04, 1.0 + br * 0.045)
			off = Vector2(0.0, -absf(br) * 3.0)
		"STARTLED":
			squash = Vector2(0.84, 1.22)
			off = Vector2(sin(_shot_t * 40.0) * 3.0, -14.0 * sin(clampf(lt * 3.0, 0.0, 1.0) * PI))
			rot = -0.14 * facing
		"HOP_FLEE":
			var ph: float = fposmod(lt * 3.4, 1.0)
			var arc: float = 4.0 * ph * (1.0 - ph)
			squash = Vector2(1.0 / sqrt(maxf(0.6, 1.0 - 0.22 * cos(ph * TAU))), sqrt(maxf(0.6, 1.0 - 0.22 * cos(ph * TAU))))
			off = Vector2(0.0, -arc * 42.0)
			rot = (0.14 - ph * 0.26) * facing
		"FIGHT_BOUNCE":
			var ph2: float = sin(lt * 9.0)
			squash = Vector2(1.0 + ph2 * 0.11, 1.0 - ph2 * 0.11)
			off = Vector2(0.0, -absf(ph2) * 16.0)
			rot = 0.12 * facing
		"EXHAUSTED_LIE":
			squash = Vector2(1.14, 0.84)
			rot = -0.72 * (1.0 if facing >= 0.0 else -1.0)
			off = Vector2(0.0, 2.0)
		"TRUCE_NOD":
			var nod: float = sin(lt * 4.2)
			squash = Vector2(1.0 + nod * 0.05, 1.0 - nod * 0.05)
			rot = (0.04 + nod * 0.14) * facing
		"HAPPY_CHIRP":
			var hop: float = absf(sin(lt * 6.5))
			squash = Vector2(1.0 - hop * 0.12, 1.0 + hop * 0.14)
			off = Vector2(0.0, -hop * 22.0)
			rot = sin(lt * 6.5) * 0.10
		"SHIVER_SCARED":
			squash = Vector2(1.06, 0.92)
			off = Vector2(sin(_shot_t * 48.0) * 3.5, 4.0)

	var col := Color(col_fg.r, col_fg.g, col_fg.b, col_fg.a * alpha)
	var body_c := pos + Vector2(0.0, -float(sz) * 0.36) + off
	if _ink_invert < 0.4 and TEX_GOLD_HALO != null:
		var hr: float = float(sz) * 0.85
		draw_texture_rect(TEX_GOLD_HALO, Rect2(body_c - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(0.95, 0.97, 1.0, 0.14 * alpha))

	# Corps 'e' toujours lisible à l'endroit (jamais de miroir 'ϑ'!)
	MathGlyphEngine.draw_glyph(self, body_g, body_c, sz, col, false, squash, rot)
	if not crown_g.is_empty():
		var csz: int = maxi(12, int(round(float(sz) * 0.45)))
		var b_px: Vector2 = MathGlyphEngine.measure(body_g, sz, false)
		var c_px: Vector2 = MathGlyphEngine.measure(crown_g, csz, false)
		var c_off := Vector2(b_px.x * 0.40 * squash.x + c_px.x * 0.45, -float(sz) * 0.38 * squash.y).rotated(rot)
		MathGlyphEngine.draw_glyph(self, crown_g, body_c + c_off + crown_off, csz, col, false, Vector2.ONE, rot * 0.55)

	# Gazouillis visuel (chirp rings)
	var chirp_t: float = float(e.get("_chirp_t", -10.0))
	if _shot_t >= chirp_t and _shot_t <= chirp_t + 0.42:
		var cu: float = clampf((_shot_t - chirp_t) / 0.42, 0.0, 1.0)
		var cp := body_c + Vector2(float(sz) * 0.48 * facing, -float(sz) * 0.25)
		for ri in range(2):
			var ru: float = clampf(cu - float(ri) * 0.18, 0.0, 1.0)
			if ru > 0.01:
				var arc_c: float = 0.0 if facing >= 0.0 else PI
				draw_arc(cp, 12.0 + ru * 34.0, arc_c - 0.55, arc_c + 0.55, 10, Color(col.r, col.g, col.b, (1.0 - ru) * 0.9), 2.2, true)
