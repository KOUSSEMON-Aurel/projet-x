extends Node2D

## Labo 1 — Le Vide Noir Vivant + Caméra à Grands Zooms + Héros Blanc.
## Zéro décor gothique, zéro HDR Glow, zéro GPUParticles2D, zéro _draw(), 100 % GL Compatibility.

const FLOOR_MIN_X := -2400.0
const FLOOR_MAX_X := 3200.0
const FLOOR_POINTS := 161
const MID_STRING_POINTS := 81
const MAX_PULSES := 6
const WARMUP_SEC := 1.5

var _hero: LaboWhiteHero
var _cam: LaboCameraRig
var _floor_line: Line2D
var _floor_gold_line: Line2D
var _floor_base_xs: PackedFloat32Array = PackedFloat32Array()
var _mid_strings: Array[Dictionary] = []
var _pulses: Array[Dictionary] = []
var _ring_lines: Array[Dictionary] = []

var _perf_panel: PanelContainer
var _perf_label: Label
var _zoom_label: Label
var _show_perf: bool = false

var _frame_samples: PackedFloat32Array = PackedFloat32Array()
var _frame_cursor: int = 0
var _frame_filled: int = 0
var _last_usec: int = 0
var _elapsed_sec: float = 0.0
var _max_spike_post_warmup_ms: float = 0.0

var _bench_mode: bool = false
var _video_mode: bool = false
var _bench_finished: bool = false


func _ready() -> void:
	_frame_samples.resize(240)
	_last_usec = Time.get_ticks_usec()
	_init_pulse_pool()
	_build_sky_layer()
	_build_void_parallax()
	_build_playable_track()
	_wire_hero_and_camera()
	_build_hud()
	_parse_cli_flags()


func _init_pulse_pool() -> void:
	_pulses.clear()
	for _i in range(MAX_PULSES):
		_pulses.append({
			"active": false,
			"x": 0.0,
			"y": 0.0,
			"age": 0.0,
			"dur": 0.85,
			"speed": 640.0,
			"amp": 4.0,
			"band": 180.0,
		})


func _build_sky_layer() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "VoidSkyLayer"
	bg_layer.layer = -10
	add_child(bg_layer)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.52, 0.84, 1.0])
	grad.colors = PackedColorArray([
		Color(0.012, 0.016, 0.028, 1.0),
		Color(0.028, 0.044, 0.082, 1.0),
		Color(0.016, 0.022, 0.042, 1.0),
		Color(0.008, 0.010, 0.018, 1.0),
	])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 4
	gtex.height = 256
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)

	var tr := TextureRect.new()
	tr.name = "VoidGradient"
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture = gtex
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(tr)


func _build_void_parallax() -> void:
	var col_chalk_dim := Color(0.86, 0.90, 0.96, 0.16)
	var col_gold_dim := Color(0.90, 0.78, 0.48, 0.17)

	# Plan Lointain (effets d'échelle géante sur Grand Dézoom — épaisseur >= 2.0 px pour rester nette à 0.44×)
	var far_px := Parallax2D.new()
	far_px.name = "VoidFarParallax"
	far_px.scroll_scale = Vector2(0.16, 0.12)
	far_px.z_index = -30
	add_child(far_px)

	var apex := Vector2(420.0, -1420.0)
	for i in range(-8, 11):
		var ray := Line2D.new()
		ray.width = 1.8 if (i % 3 == 0) else 1.4
		ray.default_color = col_gold_dim if (i % 3 == 0) else Color(0.84, 0.89, 0.98, 0.095)
		ray.points = PackedVector2Array([apex, Vector2(float(i) * 580.0, 920.0)])
		far_px.add_child(ray)

	for vx in [-3600.0, -2400.0, -1200.0, 0.0, 1200.0, 2400.0, 3600.0]:
		var meridian := Line2D.new()
		meridian.width = 1.5
		meridian.default_color = Color(0.84, 0.89, 0.98, 0.105)
		meridian.points = PackedVector2Array([Vector2(vx, -1600.0), Vector2(vx, 900.0)])
		far_px.add_child(meridian)

	# 3 repères géométriques épurés géants dans le vide
	far_px.add_child(_make_circle_line(Vector2(-720.0, -340.0), 460.0, 72, 2.4, col_chalk_dim))
	far_px.add_child(_make_circle_line(Vector2(-720.0, -340.0), 275.0, 56, 1.8, col_gold_dim))
	far_px.add_child(_make_diamond_line(Vector2(620.0, -310.0), 390.0, 480.0, 2.2, col_gold_dim))
	far_px.add_child(_make_diamond_line(Vector2(620.0, -310.0), 240.0, 300.0, 1.6, col_chalk_dim))
	far_px.add_child(_make_circle_line(Vector2(1980.0, -380.0), 360.0, 64, 2.0, col_chalk_dim))

	# Plan Intermédiaire (lignes de perspective fines + 5 cordes harmoniques réactives)
	var mid_px := Parallax2D.new()
	mid_px.name = "VoidMidParallax"
	mid_px.scroll_scale = Vector2(0.38, 0.28)
	mid_px.z_index = -15
	add_child(mid_px)

	for mx in range(-3200, 4001, 480):
		var vline := Line2D.new()
		vline.width = 1.6 if (mx % 960 == 0) else 1.2
		vline.default_color = Color(0.86, 0.90, 0.97, 0.10 if (mx % 960 != 0) else 0.18)
		vline.points = PackedVector2Array([Vector2(float(mx), -1250.0), Vector2(float(mx), 680.0)])
		mid_px.add_child(vline)

	for my in [-88.0, -195.0, -325.0, -475.0, -640.0]:
		var s_line := Line2D.new()
		s_line.width = 1.6
		var base_c := Color(0.86, 0.91, 0.98, 0.16)
		s_line.default_color = base_c
		var pts := PackedVector2Array()
		var xs := PackedFloat32Array()
		for k in range(MID_STRING_POINTS):
			var u: float = float(k) / float(MID_STRING_POINTS - 1)
			var px: float = lerpf(-3000.0, 3600.0, u)
			xs.append(px)
			pts.append(Vector2(px, my))
		s_line.points = pts
		mid_px.add_child(s_line)
		_mid_strings.append({
			"line": s_line,
			"base_y": my,
			"xs": xs,
			"base_color": base_c,
		})


func _make_circle_line(center: Vector2, radius: float, segs: int, w: float, col: Color) -> Line2D:
	var l := Line2D.new()
	l.width = w
	l.default_color = col
	l.closed = true
	var pts := PackedVector2Array()
	for i in range(segs):
		var a: float = (float(i) / float(segs)) * TAU
		pts.append(center + Vector2(cos(a) * radius, sin(a) * radius))
	l.points = pts
	return l


func _make_diamond_line(center: Vector2, half_w: float, half_h: float, w: float, col: Color) -> Line2D:
	var l := Line2D.new()
	l.width = w
	l.default_color = col
	l.closed = true
	l.points = PackedVector2Array([
		center + Vector2(0.0, -half_h),
		center + Vector2(half_w, 0.0),
		center + Vector2(0.0, half_h),
		center + Vector2(-half_w, 0.0),
	])
	return l


func _build_playable_track() -> void:
	var track := Node2D.new()
	track.name = "PlayableVoidTrack"
	add_child(track)

	# Remplissage abysse sous la piste principale
	var abyss := Polygon2D.new()
	abyss.name = "GroundAbyssFill"
	abyss.polygon = PackedVector2Array([
		Vector2(-4600.0, 0.0),
		Vector2(5600.0, 0.0),
		Vector2(5600.0, 1400.0),
		Vector2(-4600.0, 1400.0),
	])
	abyss.color = Color(0.009, 0.012, 0.022, 1.0)
	abyss.z_index = -4
	track.add_child(abyss)

	# Collision sol principal + murs de borne doux aux extrémités
	var floor_body := StaticBody2D.new()
	floor_body.name = "MainFloorBody"
	floor_body.collision_layer = 1
	var fcol := CollisionShape2D.new()
	var frect := RectangleShape2D.new()
	frect.size = Vector2(FLOOR_MAX_X - FLOOR_MIN_X, 90.0)
	fcol.shape = frect
	fcol.position = Vector2((FLOOR_MIN_X + FLOOR_MAX_X) * 0.5, 45.0)
	floor_body.add_child(fcol)

	for wall_x in [FLOOR_MIN_X + 30.0, FLOOR_MAX_X - 30.0]:
		var wcol := CollisionShape2D.new()
		var wrect := RectangleShape2D.new()
		wrect.size = Vector2(60.0, 900.0)
		wcol.shape = wrect
		wcol.position = Vector2(wall_x, -450.0)
		floor_body.add_child(wcol)
	track.add_child(floor_body)

	# Repères métriques fins sous la ligne de sol
	for tx in range(int(FLOOR_MIN_X), int(FLOOR_MAX_X) + 1, 180):
		var tick := Line2D.new()
		var is_major: bool = (tx % 720 == 0)
		tick.width = 1.4 if is_major else 1.0
		tick.default_color = Color(0.90, 0.78, 0.48, 0.34 if is_major else 0.14)
		tick.points = PackedVector2Array([Vector2(float(tx), 8.0), Vector2(float(tx), 32.0 if is_major else 18.0)])
		track.add_child(tick)

	# Ligne de sol réactive principale (blanc lumineux + fin écho doré)
	_floor_gold_line = Line2D.new()
	_floor_gold_line.name = "FloorGoldEcho"
	_floor_gold_line.width = 1.4
	_floor_gold_line.default_color = Color(0.902, 0.776, 0.478, 0.32)
	track.add_child(_floor_gold_line)

	_floor_line = Line2D.new()
	_floor_line.name = "FloorMainLine"
	_floor_line.width = 2.6
	_floor_line.default_color = Color(0.95, 0.97, 1.0, 0.94)
	var pts := PackedVector2Array()
	var gpts := PackedVector2Array()
	_floor_base_xs.clear()
	for i in range(FLOOR_POINTS):
		var u: float = float(i) / float(FLOOR_POINTS - 1)
		var px: float = lerpf(FLOOR_MIN_X, FLOOR_MAX_X, u)
		_floor_base_xs.append(px)
		pts.append(Vector2(px, 0.0))
		gpts.append(Vector2(px, 5.0))
	_floor_line.points = pts
	_floor_gold_line.points = gpts
	track.add_child(_floor_line)

	# 3 paliers épurés pour tester course + sauts verticaux + zooms
	_add_simple_palier(track, "PalierWest", Vector2(-560.0, -132.0), 300.0)
	_add_simple_palier(track, "PalierCenterEast", Vector2(430.0, -148.0), 340.0)
	_add_simple_palier(track, "PalierHighEast", Vector2(960.0, -280.0), 280.0)

	# Pool de 2 anneaux d'onde épurés au sol (zéro scaling de stroke -> trait fin 1.6 px garanti !)
	for idx in range(2):
		var ring := Line2D.new()
		ring.name = "PulseRing_%d" % idx
		ring.closed = true
		ring.width = 1.6
		ring.visible = false
		var rpts := PackedVector2Array()
		rpts.resize(36)
		ring.points = rpts
		track.add_child(ring)
		_ring_lines.append({"node": ring, "age": 10.0, "dur": 0.45, "center": Vector2.ZERO, "max_r": 95.0})


func _add_simple_palier(parent: Node2D, p_name: String, center: Vector2, width: float) -> void:
	var half_w: float = width * 0.5
	var body := StaticBody2D.new()
	body.name = p_name
	body.position = center
	body.collision_layer = 1

	var col := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width, 20.0)
	col.shape = sh
	col.position = Vector2(0.0, 10.0)
	body.add_child(col)

	var fill := Polygon2D.new()
	fill.polygon = PackedVector2Array([
		Vector2(-half_w, 0.0),
		Vector2(half_w, 0.0),
		Vector2(half_w, 20.0),
		Vector2(-half_w, 20.0),
	])
	fill.color = Color(0.022, 0.030, 0.052, 0.94)
	body.add_child(fill)

	var top_edge := Line2D.new()
	top_edge.width = 2.4
	top_edge.default_color = Color(0.95, 0.97, 1.0, 0.92)
	top_edge.points = PackedVector2Array([Vector2(-half_w, 0.0), Vector2(half_w, 0.0)])
	body.add_child(top_edge)

	var bot_trim := Line2D.new()
	bot_trim.width = 1.1
	bot_trim.default_color = Color(0.902, 0.776, 0.478, 0.38)
	bot_trim.points = PackedVector2Array([Vector2(-half_w + 10.0, 20.0), Vector2(half_w - 10.0, 20.0)])
	body.add_child(bot_trim)

	parent.add_child(body)


func _wire_hero_and_camera() -> void:
	_hero = get_node_or_null("Hero") as LaboWhiteHero
	if _hero == null:
		_hero = LaboWhiteHero.new()
		_hero.name = "Hero"
		_hero.position = Vector2(0.0, -4.0)
		add_child(_hero)

	_cam = get_node_or_null("CameraRig") as LaboCameraRig
	if _cam == null:
		_cam = LaboCameraRig.new()
		_cam.name = "CameraRig"
		_cam.target_path = NodePath("../Hero")
		add_child(_cam)

	_hero.hero_stepped.connect(_on_hero_stepped)
	_hero.hero_jumped.connect(_on_hero_jumped)
	_hero.hero_landed.connect(_on_hero_landed)
	_cam.zoom_mode_changed.connect(_on_zoom_mode_changed)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.name = "LaboHudLayer"
	hud.layer = 10
	add_child(hud)

	# Indicateur discret de mode zoom (haut gauche)
	_zoom_label = Label.new()
	_zoom_label.name = "ZoomModeLabel"
	_zoom_label.position = Vector2(20.0, 16.0)
	_zoom_label.text = "LABO 1 · ZOOM : NORMAL (1.00×)"
	_zoom_label.add_theme_font_size_override("font_size", 14)
	_zoom_label.add_theme_color_override("font_color", Color(0.902, 0.776, 0.478, 0.82))
	hud.add_child(_zoom_label)

	# Rappel discret en bas à gauche
	var hint := Label.new()
	hint.name = "ControlsHint"
	hint.position = Vector2(20.0, 686.0)
	hint.text = "Gauche / Droite : Courir   ·   Espace / A : Sauter   ·   Z / LB : Zoom (3 niveaux)   ·   F3 : Perf"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.56))
	hud.add_child(hint)

	# Compteur Perf F3 (haut droite)
	_perf_panel = PanelContainer.new()
	_perf_panel.name = "PerfOverlay"
	_perf_panel.position = Vector2(964.0, 14.0)
	_perf_panel.custom_minimum_size = Vector2(300.0, 96.0)
	_perf_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.028, 0.05, 0.84)
	sb.border_color = Color(0.902, 0.776, 0.478, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(10)
	_perf_panel.add_theme_stylebox_override("panel", sb)
	hud.add_child(_perf_panel)

	_perf_label = Label.new()
	_perf_label.name = "PerfText"
	_perf_label.add_theme_font_size_override("font_size", 13)
	_perf_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 0.95))
	_perf_panel.add_child(_perf_label)


func _on_hero_stepped(pos: Vector2) -> void:
	_spawn_pulse(pos, 2.6, 560.0, 0.55, 130.0)


func _on_hero_jumped(pos: Vector2) -> void:
	_spawn_pulse(pos, 5.2, 740.0, 0.80, 175.0)
	_trigger_ring(pos, 72.0, 0.36)


func _on_hero_landed(pos: Vector2, impact_speed: float) -> void:
	var amp: float = clampf(impact_speed / 95.0, 3.5, 8.0)
	_spawn_pulse(pos, amp, 820.0, 0.95, 210.0)
	_trigger_ring(pos, 108.0, 0.46)
	_cam.on_hero_landed(impact_speed)


func _on_zoom_mode_changed(mode_label: String, target_zoom: float) -> void:
	if _zoom_label:
		_zoom_label.text = "LABO 1 · ZOOM : %s (%.2f×)" % [mode_label, target_zoom]


func _spawn_pulse(pos: Vector2, amp: float, speed: float, dur: float, band: float) -> void:
	var best_idx: int = 0
	var oldest_age: float = -1.0
	for i in range(MAX_PULSES):
		var p: Dictionary = _pulses[i]
		if not bool(p["active"]):
			best_idx = i
			break
		if float(p["age"]) > oldest_age:
			oldest_age = float(p["age"])
			best_idx = i
	var slot: Dictionary = _pulses[best_idx]
	slot["active"] = true
	slot["x"] = pos.x
	slot["y"] = pos.y
	slot["age"] = 0.0
	slot["dur"] = dur
	slot["speed"] = speed
	slot["amp"] = amp
	slot["band"] = band


func _trigger_ring(pos: Vector2, max_r: float, dur: float) -> void:
	var target: Dictionary = _ring_lines[0] if float(_ring_lines[0]["age"]) >= float(_ring_lines[1]["age"]) else _ring_lines[1]
	target["age"] = 0.0
	target["dur"] = dur
	target["center"] = pos
	target["max_r"] = max_r
	var node: Line2D = target["node"] as Line2D
	node.position = pos
	node.scale = Vector2.ONE
	_set_ring_radius(node, 10.0)
	node.visible = true


func _set_ring_radius(node: Line2D, rad: float) -> void:
	var pts: PackedVector2Array = node.points
	for j in range(pts.size()):
		var a: float = (float(j) / float(pts.size())) * TAU
		pts[j] = Vector2(cos(a) * rad, sin(a) * rad * 0.24)
	node.points = pts


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_F3:
			_show_perf = not _show_perf
			if _perf_panel:
				_perf_panel.visible = _show_perf


func _process(delta: float) -> void:
	_record_frame_timing()
	_elapsed_sec += delta
	_update_pulses_and_lines(delta)
	_update_perf_label()


func _record_frame_timing() -> void:
	var now_usec: int = Time.get_ticks_usec()
	var dt_ms: float = float(now_usec - _last_usec) * 0.001
	_last_usec = now_usec
	if dt_ms <= 0.0 or dt_ms > 500.0:
		return
	_frame_samples[_frame_cursor] = dt_ms
	_frame_cursor = (_frame_cursor + 1) % _frame_samples.size()
	_frame_filled = mini(_frame_filled + 1, _frame_samples.size())
	if _elapsed_sec >= WARMUP_SEC:
		_max_spike_post_warmup_ms = maxf(_max_spike_post_warmup_ms, dt_ms)


func _compute_perf_metrics() -> Dictionary:
	var n: int = _frame_filled
	if n <= 0:
		return {"avg": 16.6, "p99": 16.6, "fps": Engine.get_frames_per_second()}
	var arr: Array[float] = []
	arr.resize(n)
	var sum_ms: float = 0.0
	for i in range(n):
		var v: float = _frame_samples[i]
		arr[i] = v
		sum_ms += v
	arr.sort()
	var p99_idx: int = clampi(int(ceil(float(n) * 0.99)) - 1, 0, n - 1)
	return {
		"avg": sum_ms / float(n),
		"p99": arr[p99_idx],
		"fps": Engine.get_frames_per_second(),
	}


func _update_perf_label() -> void:
	if not _show_perf or _perf_label == null:
		return
	var m: Dictionary = _compute_perf_metrics()
	var current_ms: float = _frame_samples[(_frame_cursor - 1 + _frame_samples.size()) % _frame_samples.size()]
	var cpu_ms: float = (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_perf_label.text = (
		"FPS : %.0f   (Frame : %.2f ms  |  CPU : %.2f ms)\n"
		+ "AVG : %.2f ms  |  P99 : %.2f ms\n"
		+ "MAX SPIKE (>1.5s) : %.2f ms\n"
		+ "ZOOM : %s (%.2f×)"
	) % [
		m["fps"],
		current_ms,
		cpu_ms,
		float(m["avg"]),
		float(m["p99"]),
		_max_spike_post_warmup_ms,
		_cam.get_mode_label(),
		_cam.get_target_zoom_value(),
	]


func _update_pulses_and_lines(delta: float) -> void:
	var has_active_pulse: bool = false
	for p in _pulses:
		if bool(p["active"]):
			p["age"] = float(p["age"]) + delta
			if float(p["age"]) >= float(p["dur"]):
				p["active"] = false
			else:
				has_active_pulse = true

	# Anneaux sol épurés (trait fin constant 1.6 px)
	for r in _ring_lines:
		var node: Line2D = r["node"] as Line2D
		var dur: float = float(r["dur"])
		if float(r["age"]) < dur:
			r["age"] = float(r["age"]) + delta
			var u: float = clampf(float(r["age"]) / dur, 0.0, 1.0)
			var rad: float = lerpf(10.0, float(r["max_r"]), 1.0 - pow(1.0 - u, 2.4))
			_set_ring_radius(node, rad)
			node.default_color = Color(0.92, 0.82, 0.56, (1.0 - u) * 0.72)
			if u >= 1.0:
				node.visible = false

	# Déformation légère de la ligne de sol sous les ondes
	var pts: PackedVector2Array = _floor_line.points
	var gpts: PackedVector2Array = _floor_gold_line.points
	var total_bg_energy: float = 0.0
	for i in range(FLOOR_POINTS):
		var px: float = _floor_base_xs[i]
		var dy: float = 0.0
		if has_active_pulse:
			for p in _pulses:
				if not bool(p["active"]) or absf(float(p["y"])) > 180.0:
					continue
				var age: float = float(p["age"])
				var front: float = age * float(p["speed"])
				var dist: float = absf(px - float(p["x"]))
				var band: float = float(p["band"])
				var delta_front: float = dist - front
				if absf(delta_front) < band:
					var env: float = cos((delta_front / band) * PI * 0.5)
					var fade: float = (1.0 - age / float(p["dur"]))
					dy += -float(p["amp"]) * env * env * fade
		pts[i].y = dy
		gpts[i].y = 5.0 - dy * 0.6
	_floor_line.points = pts
	_floor_gold_line.points = gpts

	# Vibration / réactivité fine des lignes du fond intermédiaire
	for p in _pulses:
		if bool(p["active"]):
			total_bg_energy += (1.0 - float(p["age"]) / float(p["dur"])) * (float(p["amp"]) / 8.0)
	total_bg_energy = clampf(total_bg_energy, 0.0, 1.0)
	var time_s: float = float(Time.get_ticks_msec()) * 0.001

	for s_idx in range(_mid_strings.size()):
		var entry: Dictionary = _mid_strings[s_idx]
		var sline: Line2D = entry["line"] as Line2D
		var base_y: float = float(entry["base_y"])
		var xs: PackedFloat32Array = entry["xs"]
		var spts: PackedVector2Array = sline.points
		if total_bg_energy > 0.01:
			for k in range(MID_STRING_POINTS):
				var px: float = xs[k] * 0.38 # espace approximatif dans le parallaxe
				var wave: float = sin(px * 0.0085 + time_s * 7.5 + float(s_idx) * 1.1)
				spts[k].y = base_y + wave * total_bg_energy * 4.5
			sline.points = spts
		else:
			for k in range(MID_STRING_POINTS):
				spts[k].y = base_y
			sline.points = spts
		var bc: Color = entry["base_color"]
		sline.default_color = bc.lerp(Color(0.902, 0.776, 0.478, 0.28), total_bg_energy * 0.65)


func _parse_cli_flags() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a in args:
		if a == "--labo-bench":
			_bench_mode = true
		elif a == "--labo-video":
			_video_mode = true
	if _bench_mode:
		_show_perf = true
		_perf_panel.visible = true
		call_deferred("_run_technical_bench_15s")
	elif _video_mode:
		_show_perf = false
		_perf_panel.visible = false
		call_deferred("_run_capture_sequence_12s")


func _run_technical_bench_15s() -> void:
	if _bench_finished:
		return
	_hero.scripted_active = true
	print("=== LABO 1 TECHNICAL BENCH START (15.0s, NON-HEADLESS GL_COMPATIBILITY) ===")
	var elapsed: float = 0.0
	var next_jump_t: float = 0.8
	var zoom_idx: int = 0
	var next_zoom_t: float = 3.0
	while elapsed < 15.0:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
		# Aller-retour technique sur la piste pour exercer physique, particules et parallaxe
		_hero.scripted_dir = 1.0 if int(elapsed / 3.5) % 2 == 0 else -1.0
		_hero.scripted_jump_held = fmod(elapsed, 2.2) < 0.45
		if elapsed >= next_jump_t:
			_hero.queue_scripted_jump()
			next_jump_t += 2.2
		if elapsed >= next_zoom_t:
			zoom_idx = (zoom_idx + 1) % 3
			_cam.set_zoom_mode(zoom_idx)
			next_zoom_t += 3.5
	_hero.scripted_dir = 0.0
	_hero.scripted_jump_held = false
	_bench_finished = true

	var m: Dictionary = _compute_perf_metrics()
	var os_drv: String = OS.get_name() + " / " + str(RenderingServer.get_video_adapter_name())
	var cpu_ms: float = (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	print("LABO1_BENCH_RESULT|fps=%.1f|avg_ms=%.2f|p99_ms=%.2f|max_spike_post_warmup_ms=%.2f|cpu_ms=%.2f|adapter=%s" % [
		float(m["fps"]), float(m["avg"]), float(m["p99"]), _max_spike_post_warmup_ms, cpu_ms, os_drv
	])
	get_tree().quit(0)


func _run_capture_sequence_12s() -> void:
	_hero.scripted_active = true
	print("=== LABO 1 VERIFICATION VIDEO SEQUENCE START (12.0s) ===")
	var acc: float = 0.0
	var jump_marks := [0.9, 3.0, 5.8, 8.6]
	var next_j: int = 0
	var did_close := false
	var did_wide := false
	var did_normal := false
	while acc < 12.0:
		await get_tree().process_frame
		acc += get_process_delta_time()
		if acc < 4.8:
			_hero.scripted_dir = 1.0
		elif acc < 8.6:
			_hero.scripted_dir = -1.0
		elif acc < 10.6:
			_hero.scripted_dir = 1.0
		else:
			_hero.scripted_dir = 0.0
		if next_j < jump_marks.size() and acc >= jump_marks[next_j]:
			_hero.queue_scripted_jump()
			_hero.scripted_jump_held = true
			next_j += 1
		if acc > 1.35 and acc < 2.8:
			_hero.scripted_jump_held = false
		elif acc > 3.45 and acc < 5.6:
			_hero.scripted_jump_held = false
		elif acc > 6.25 and acc < 8.4:
			_hero.scripted_jump_held = false
		elif acc > 9.05:
			_hero.scripted_jump_held = false

		if not did_close and acc >= 3.2:
			did_close = true
			_cam.set_zoom_mode(LaboCameraRig.ZoomMode.CLOSE)
		elif not did_wide and acc >= 6.2:
			did_wide = true
			_cam.set_zoom_mode(LaboCameraRig.ZoomMode.WIDE)
		elif not did_normal and acc >= 9.8:
			did_normal = true
			_cam.set_zoom_mode(LaboCameraRig.ZoomMode.NORMAL)

	print("=== LABO 1 VERIFICATION VIDEO SEQUENCE COMPLETE ===")
	get_tree().quit(0)
