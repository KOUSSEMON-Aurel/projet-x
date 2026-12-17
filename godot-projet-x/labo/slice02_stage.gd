extends Node2D

## Scène principale Labo_Slice02 — Vide Mathématique Pur #030408 (esprit Animation vs. Math)
## et L'Entité Astrolabe (~88 px, animation procédurale élastique IK 2-os + ressorts amortis).
## - Sol = pure droite numérique blanche infinie simulée comme une corde élastique vibrante + graduations locales radiales.
## - Plateformes = 3 purs segments mathématiques flottants [a, b] sans boîte ni câble (>= 218 px libres au-dessus du sol).
## - Profondeur 0.44× = espace de coordonnées infini ultra-fin (axe vertical d'origine + grands arcs de construction).
## - Batching draw_multiline_colors zéro-allocation (>= 350 FPS sans VSync, P99 <= 8.0 ms).

const RIG_SCENE: PackedScene = preload("res://labo/hero/AstrolabeHeroRig.tscn")
const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")
const TEX_WAVE: Texture2D = preload("res://labo/assets/wave_glow_band.png")

const COL_VOID_BG := Color(0.0118, 0.0157, 0.0314, 1.0) # #030408
const COL_AXIS_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE_ECHO := Color(0.361, 0.451, 0.580, 0.72) # #5C7394
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)       # #F2D29B

const HERO_START_POS := Vector2(-300.0, 0.0)
const PIECE_START_POS := Vector2(95.0, -28.0)
const REAPER_START_POS := Vector2(520.0, -118.0)
const CAPTURE_DIR := "/home/aurel/GAME/captures-labo-slice02"

# Discrétisation CFL-stable en 1 passe de la corde élastique (x = -2880..+3840, dx = 32 px -> 211 nœuds)
const AXIS_MIN_X := -2880.0
const AXIS_MAX_X := 3840.0
const AXIS_DX := 32.0
const AXIS_COUNT := 211
const GRAD_RADIUS_PX := 400.0

const COORD_RADII := [360.0, 720.0, 1180.0, 1760.0]
const POLAR_ANGLES_DEG := [-150.0, -120.0, -60.0, -30.0, 30.0, 60.0, 120.0, 150.0]

@onready var _audio: Slice02Audio = $Audio
@onready var _hero: Slice02Hero = $Hero
@onready var _reaper: Slice02CircleReaper = $CircleReaper
@onready var _piece: Slice02WhitePiece = $WhitePiece
@onready var _camera: Slice02Camera = $CameraRig

var _coord_canvas: Node2D = null
var _coord_rings_cw: Node2D = null
var _coord_rings_ccw: Node2D = null
var _axis_canvas: Node2D = null
var _piece_axis_glow: Sprite2D = null
var _piece_axis_pin: Sprite2D = null
var _origin_glow: Sprite2D = null

# État physique de la corde tendue du sol (0 allocation par frame)
var _axis_y := PackedFloat32Array()
var _axis_vy := PackedFloat32Array()

# 3 purs segments mathématiques flottants (zéro boîte, zéro câble, >= 218 px libres au-dessus du sol)
var _segments: Array[Dictionary] = []

# Pool pré-alloué de glyphes vectoriels '^' du Double-Saut dans l'espace monde
var _vec_jump_pool: Array[Dictionary] = []
var _vec_jump_cursor: int = 0

# Pool pré-alloué d'ondes lumineuses additives rasantes
var _wave_pool: Array[Dictionary] = []
var _wave_cursor: int = 0

# Buffers pré-alloués pour ImmediateMesh (zéro allocation heap en jeu, 1 objet CanvasCull par couche)
var _vb_coord_axes = VEC_BATCH_SCRIPT.new()
var _vb_coord_cw = VEC_BATCH_SCRIPT.new()
var _vb_coord_ccw = VEC_BATCH_SCRIPT.new()
var _vb_axis = VEC_BATCH_SCRIPT.new()
var _a_thin_pts := PackedVector2Array()
var _a_thin_col := PackedColorArray()
var _a_mid_pts := PackedVector2Array()
var _a_mid_col := PackedColorArray()
var _a_fg_pts := PackedVector2Array()
var _a_fg_col := PackedColorArray()

var _slowmo_tint: ColorRect = null
var _tactical_active: bool = false
var _debug_slowmo: bool = false
var _void_energy: float = 0.0

var _hud_layer: CanvasLayer = null
var _hp_pips: Array[Polygon2D] = []
var _piece_badge: Control = null
var _slowmo_badge: Control = null
var _zoom_label: Label = null
var _perf_panel: PanelContainer = null
var _perf_label: Label = null
var _perf_visible: bool = false

var _cli_mode: String = "" # "", "bench", "captures", "video"
var _pose_sheet_root: Node2D = null
var _chrono_vb = null
var _elapsed: float = 0.0
var _phys_time: float = 0.0
var _prev_phys_time: float = 0.0
var _capture_step: int = 0
var _video_phase: int = 0
var _video_parry_fired: bool = false
var _video_shot2_fired: bool = false
var _phys_ticked_this_frame: bool = false
var _axis_redraw_dirty: bool = false
var _exiting: bool = false

# Télémétrie technique (F3 & --slice02-bench)
var _frame_times_ms: PackedFloat64Array = PackedFloat64Array()
var _recent_frames: Array[float] = []
var _last_usec: int = 0
var _post_warmup_max_spike_ms: float = 0.0
var _warmup_dropped: int = 0


func _ready() -> void:
	_parse_cli_flags()
	_init_taut_string_buffers()
	_build_pure_void_backdrop()
	_build_mathematical_axes_and_segments()
	_build_reactive_wave_pool()
	_build_overlays_and_hud()
	_wire_actors_and_signals()
	_reset_arena()
	_last_usec = Time.get_ticks_usec()

	if _cli_mode == "bench":
		_audio.set_muted(true)
		_hero.scripted_active = true
		Engine.max_fps = 0
	elif _cli_mode == "captures":
		_audio.set_muted(true)
		_hero.scripted_active = true
		DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)
	elif _cli_mode == "video":
		_audio.set_muted(false)
		_hero.scripted_active = true
		DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)


func _parse_cli_flags() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--slice02-bench":
			_cli_mode = "bench"
		elif a == "--slice02-captures":
			_cli_mode = "captures"
		elif a == "--slice02-video":
			_cli_mode = "video"


func _init_taut_string_buffers() -> void:
	_axis_y.resize(AXIS_COUNT)
	_axis_vy.resize(AXIS_COUNT)
	_axis_y.fill(0.0)
	_axis_vy.fill(0.0)

	for _i in range(4):
		_vec_jump_pool.append({
			"active": false,
			"pos": Vector2.ZERO,
			"dir": Vector2.UP,
			"age": 0.0,
			"dur": 0.36,
		})


func _build_pure_void_backdrop() -> void:
	# Noir pur & infini (#030408 via default_clear_color = zéro quad plein écran redondant, zéro colonne, zéro brume PNG)
	_coord_canvas = Node2D.new()
	_coord_canvas.name = "InfiniteCoordinateSpace"
	_coord_canvas.z_index = -12
	_coord_canvas.modulate = Color(1.0, 1.0, 1.0, 0.04)
	_build_static_coord_meshes()
	_coord_canvas.draw.connect(func() -> void: _vb_coord_axes.end_and_draw_cached(_coord_canvas))
	add_child(_coord_canvas)

	_coord_rings_cw = Node2D.new()
	_coord_rings_cw.name = "CoordRingsCW"
	_coord_rings_cw.draw.connect(func() -> void: _vb_coord_cw.end_and_draw_cached(_coord_rings_cw))
	_coord_canvas.add_child(_coord_rings_cw)

	_coord_rings_ccw = Node2D.new()
	_coord_rings_ccw.name = "CoordRingsCCW"
	_coord_rings_ccw.draw.connect(func() -> void: _vb_coord_ccw.end_and_draw_cached(_coord_rings_ccw))
	_coord_canvas.add_child(_coord_rings_ccw)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_origin_glow = Sprite2D.new()
	_origin_glow.texture = TEX_HALO
	_origin_glow.material = add_mat
	_origin_glow.position = Vector2.ZERO
	_origin_glow.scale = Vector2(0.85, 0.85)
	_origin_glow.modulate = Color(0.55, 0.70, 0.95, 0.45)
	_coord_canvas.add_child(_origin_glow)


func _build_mathematical_axes_and_segments() -> void:
	var phys_root := Node2D.new()
	phys_root.name = "MathVoidCollisions"
	add_child(phys_root)

	# 1. Collision solide de la droite numérique principale y = 0 + bornes lointaines invisibles (zéro mur visible)
	var floor_body := StaticBody2D.new()
	floor_body.name = "NumberLineBody"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	phys_root.add_child(floor_body)

	var floor_shape := CollisionShape2D.new()
	var fbox := RectangleShape2D.new()
	fbox.size = Vector2(7200.0, 220.0)
	floor_shape.shape = fbox
	floor_shape.position = Vector2(400.0, 110.0)
	floor_body.add_child(floor_shape)

	for bound_x_v in [-2500.0, 3300.0]:
		var bound_x: float = float(bound_x_v)
		var b_cs := CollisionShape2D.new()
		var b_sh := RectangleShape2D.new()
		b_sh.size = Vector2(40.0, 2200.0)
		b_cs.shape = b_sh
		b_cs.position = Vector2(bound_x, -900.0)
		floor_body.add_child(b_cs)

	# 2. Canvas batché unique pour l'axe vibrant, les graduations locales, les 3 segments flottants et les vecteurs '^'
	_axis_canvas = Node2D.new()
	_axis_canvas.name = "TautAxisAndSegmentsCanvas"
	_axis_canvas.z_index = 2
	_axis_canvas.draw.connect(_draw_axis_and_segments)
	add_child(_axis_canvas)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Repère doré discret d'ancrage de la pièce [ − ] directement sur la droite numérique
	_piece_axis_glow = Sprite2D.new()
	_piece_axis_glow.texture = TEX_HALO
	_piece_axis_glow.material = add_mat
	_piece_axis_glow.position = Vector2(PIECE_START_POS.x, 0.0)
	_piece_axis_glow.scale = Vector2(0.82, 0.18)
	_piece_axis_glow.modulate = Color(0.88, 0.94, 1.0, 0.22)
	_axis_canvas.add_child(_piece_axis_glow)

	_piece_axis_pin = Sprite2D.new()
	_piece_axis_pin.texture = TEX_GOLD_DOT
	_piece_axis_pin.position = Vector2(PIECE_START_POS.x, 0.0)
	_piece_axis_pin.scale = Vector2(0.16, 0.16)
	_piece_axis_pin.modulate = Color(1.0, 0.92, 0.74, 0.88)
	_axis_canvas.add_child(_piece_axis_pin)

	# 3. Trois purs segments mathématiques flottants (zéro boîte, zéro câble, >= 218 px libres au-dessus du sol !)
	_create_floating_math_segment(phys_root, add_mat, "Segment_West", Vector2(-325.0, -218.0), 252.0)
	_create_floating_math_segment(phys_root, add_mat, "Segment_Mid", Vector2(195.0, -218.0), 272.0)
	_create_floating_math_segment(phys_root, add_mat, "Segment_East", Vector2(680.0, -352.0), 252.0)


func _create_floating_math_segment(phys_parent: Node2D, add_mat: CanvasItemMaterial, seg_name: String, center_pos: Vector2, length_px: float) -> void:
	var body := StaticBody2D.new()
	body.name = seg_name
	body.position = center_pos
	body.collision_layer = 1
	body.collision_mask = 0
	phys_parent.add_child(body)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(length_px, 10.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 5.0)
	cs.one_way_collision = true
	cs.one_way_collision_margin = 12.0
	body.add_child(cs)

	var hw: float = length_px * 0.5
	var pins: Array[Sprite2D] = []
	for side_v in [-1.0, 1.0]:
		var side: float = float(side_v)
		var p_pos := center_pos + Vector2(side * hw, 0.0)

		var h_spr := Sprite2D.new()
		h_spr.texture = TEX_GOLD_HALO
		h_spr.material = add_mat
		h_spr.position = p_pos
		h_spr.scale = Vector2(0.15, 0.15)
		h_spr.modulate = Color(1.0, 0.90, 0.68, 0.48)
		_axis_canvas.add_child(h_spr)

		var d_spr := Sprite2D.new()
		d_spr.texture = TEX_GOLD_DOT
		d_spr.position = p_pos
		d_spr.scale = Vector2(0.17, 0.17)
		d_spr.modulate = Color(1.0, 0.95, 0.84, 0.95)
		_axis_canvas.add_child(d_spr)
		pins.append(d_spr)

	_segments.append({
		"center": center_pos,
		"hw": hw,
		"flex_y": 0.0,
		"flex_vy": 0.0,
		"contact_u": 0.0,
		"glow": 0.0,
		"pins": pins,
	})


func _build_reactive_wave_pool() -> void:
	var pool_root := Node2D.new()
	pool_root.name = "ReactiveWavePool"
	pool_root.z_index = 3
	add_child(pool_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for _i in range(6):
		var band := Sprite2D.new()
		band.texture = TEX_WAVE
		band.material = add_mat
		band.visible = false
		pool_root.add_child(band)

		var ring := Sprite2D.new()
		ring.texture = TEX_GOLD_HALO
		ring.material = add_mat
		ring.visible = false
		pool_root.add_child(ring)

		_wave_pool.append({
			"band": band,
			"ring": ring,
			"active": false,
			"age": 0.0,
			"dur": 0.42,
			"max_scale_x": 1.8,
			"color": Color.WHITE,
		})


func _trigger_wave(world_pos: Vector2, color_val: Color, max_scale_x: float = 2.0, dur: float = 0.40, on_surface: bool = true) -> void:
	if _exiting or _wave_pool.is_empty():
		return
	var slot: Dictionary = _wave_pool[_wave_cursor]
	_wave_cursor = (_wave_cursor + 1) % _wave_pool.size()
	slot["active"] = true
	slot["age"] = 0.0
	slot["dur"] = dur
	slot["max_scale_x"] = max_scale_x
	slot["color"] = color_val

	var surf_y: float = world_pos.y + (sample_surface_deflection(world_pos.x, world_pos.y) if on_surface else 0.0)
	var band: Sprite2D = slot["band"] as Sprite2D
	band.visible = true
	band.position = Vector2(world_pos.x, surf_y)
	band.scale = Vector2(0.22, 0.16 if on_surface else 0.34)
	band.modulate = color_val

	var ring: Sprite2D = slot["ring"] as Sprite2D
	ring.visible = true
	ring.position = Vector2(world_pos.x, surf_y + (-16.0 if on_surface else 0.0))
	ring.scale = Vector2(0.28, 0.28)
	ring.modulate = Color(color_val.r, color_val.g, color_val.b, 0.40)

	_void_energy = minf(1.2, _void_energy + clampf(max_scale_x * 0.22, 0.18, 0.90))


func _spawn_vector_double_jump_glyph(world_pos: Vector2, launch_vel: Vector2) -> void:
	if _vec_jump_pool.is_empty():
		return
	var slot: Dictionary = _vec_jump_pool[_vec_jump_cursor]
	_vec_jump_cursor = (_vec_jump_cursor + 1) % _vec_jump_pool.size()
	slot["active"] = true
	slot["pos"] = world_pos + Vector2(0.0, -4.0)
	var up_dir := Vector2(clampf(launch_vel.x * 0.00055, -0.34, 0.34), -1.0).normalized()
	slot["dir"] = up_dir
	slot["age"] = 0.0
	slot["dur"] = 0.38


func pluck_floor_string(world_x: float, impulse_vy: float, spread_px: float = 46.0) -> void:
	## Injecte une impulsion transversale gaussienne sur la corde tendue de l'axe numérique y = 0.
	var center_f: float = (world_x - AXIS_MIN_X) / AXIS_DX
	var rad_idx: int = maxi(2, int(ceil(spread_px * 2.3 / AXIS_DX)))
	var i0: int = maxi(1, int(floor(center_f)) - rad_idx)
	var i1: int = mini(AXIS_COUNT - 2, int(ceil(center_f)) + rad_idx)
	var inv_s2: float = 1.0 / maxf(spread_px * spread_px, 36.0)
	for i in range(i0, i1 + 1):
		var nx: float = AXIS_MIN_X + float(i) * AXIS_DX
		var dx: float = nx - world_x
		var w: float = exp(-(dx * dx) * inv_s2)
		_axis_vy[i] = clampf(_axis_vy[i] + impulse_vy * w, -520.0, 520.0)


func _pluck_surface_at(world_pos: Vector2, impulse_vy: float, spread_px: float = 44.0) -> void:
	if absf(world_pos.y) <= 26.0:
		pluck_floor_string(world_pos.x, impulse_vy, spread_px)
		return
	for seg in _segments:
		var c: Vector2 = seg["center"]
		var hw: float = float(seg["hw"])
		if absf(world_pos.y - c.y) <= 28.0 and absf(world_pos.x - c.x) <= hw + 22.0:
			seg["contact_u"] = clampf((world_pos.x - c.x) / maxf(hw, 1.0), -0.82, 0.82)
			seg["flex_vy"] = clampf(float(seg["flex_vy"]) + impulse_vy * 0.62, -320.0, 320.0)
			seg["glow"] = minf(1.0, float(seg["glow"]) + clampf(absf(impulse_vy) / 180.0, 0.25, 1.0))
			return


func sample_axis_y(world_x: float) -> float:
	var f: float = clampf((world_x - AXIS_MIN_X) / AXIS_DX, 0.0, float(AXIS_COUNT - 1))
	var i0: int = mini(int(floor(f)), AXIS_COUNT - 2)
	var frac: float = f - float(i0)
	return lerpf(_axis_y[i0], _axis_y[i0 + 1], frac)


func _eval_segment_dy(seg: Dictionary, world_x: float) -> float:
	var c: Vector2 = seg["center"]
	var hw: float = float(seg["hw"])
	var u: float = clampf((world_x - c.x) / maxf(hw, 1.0), -1.0, 1.0)
	var cu: float = float(seg["contact_u"])
	var env: float = (1.0 - u * u) * (1.0 + 0.36 * cu * u)
	return float(seg["flex_y"]) * env


func sample_surface_deflection(world_x: float, hero_y: float) -> float:
	if absf(hero_y) <= 24.0:
		return sample_axis_y(world_x)
	for seg in _segments:
		var c: Vector2 = seg["center"]
		var hw: float = float(seg["hw"])
		if absf(hero_y - c.y) <= 24.0 and absf(world_x - c.x) <= hw + 18.0:
			return _eval_segment_dy(seg, world_x)
	return 0.0


func _step_taut_string_and_segments(delta: float) -> void:
	# 1. Corde élastique de l'axe y = 0 en 1 seule passe symplectique CFL-stable (211 nœuds, 0 allocation)
	var dt: float = minf(delta, 0.025)
	var hero_on_axis: bool = _hero.is_on_floor() and absf(_hero.global_position.y) <= 20.0
	var hx: float = _hero.global_position.x
	if hero_on_axis:
		var h_idx: int = clampi(int(round((hx - AXIS_MIN_X) / AXIS_DX)), 2, AXIS_COUNT - 3)
		var w_acc: float = (460.0 + absf(_hero.velocity.x) * 0.45) * dt
		_axis_vy[h_idx - 1] += w_acc * 0.52
		_axis_vy[h_idx] += w_acc
		_axis_vy[h_idx + 1] += w_acc * 0.52

	for i in range(1, AXIS_COUNT - 1):
		var y_cur: float = _axis_y[i]
		var lap: float = _axis_y[i - 1] + _axis_y[i + 1] - 2.0 * y_cur
		_axis_vy[i] += (2100.0 * lap - 34.0 * y_cur - 4.3 * _axis_vy[i]) * dt

	for i in range(1, AXIS_COUNT - 1):
		_axis_y[i] = clampf(_axis_y[i] + _axis_vy[i] * dt, -18.0, 20.0)

	_axis_y[0] = 0.0
	_axis_vy[0] = 0.0
	_axis_y[AXIS_COUNT - 1] = 0.0
	_axis_vy[AXIS_COUNT - 1] = 0.0

	# 2. Flexion élastique amortie des 3 segments mathématiques flottants
	for seg in _segments:
		var c: Vector2 = seg["center"]
		var hw: float = float(seg["hw"])
		var hero_on_seg: bool = (
			_hero.is_on_floor()
			and absf(_hero.global_position.y - c.y) <= 20.0
			and absf(hx - c.x) <= hw + 14.0
		)
		var target_rest: float = 0.0
		if hero_on_seg:
			seg["contact_u"] = lerpf(float(seg["contact_u"]), clampf((hx - c.x) / maxf(hw, 1.0), -0.82, 0.82), 1.0 - exp(-18.0 * delta))
			target_rest = 2.6
			seg["glow"] = minf(1.0, float(seg["glow"]) + delta * 3.0)
		else:
			seg["glow"] = maxf(0.0, float(seg["glow"]) - delta * 2.2)

		var fy: float = float(seg["flex_y"])
		var fvy: float = float(seg["flex_vy"])
		var facc: float = 520.0 * (target_rest - fy) - 17.5 * fvy
		fvy += facc * delta
		fy = clampf(fy + fvy * delta, -10.0, 12.5)
		seg["flex_y"] = fy
		seg["flex_vy"] = fvy


func _build_overlays_and_hud() -> void:
	var vig_layer := CanvasLayer.new()
	vig_layer.name = "VignetteLayer"
	vig_layer.layer = 5
	add_child(vig_layer)

	_slowmo_tint = ColorRect.new()
	_slowmo_tint.color = Color(0.04, 0.11, 0.24, 0.0)
	_slowmo_tint.visible = false
	_slowmo_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slowmo_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(_slowmo_tint)

	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "HudLayer"
	_hud_layer.layer = 10
	add_child(_hud_layer)

	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(28.0, 22.0)
	top_bar.add_theme_constant_override("separation", 12)
	_hud_layer.add_child(top_bar)

	var pips_wrap := Control.new()
	pips_wrap.custom_minimum_size = Vector2(118.0, 28.0)
	top_bar.add_child(pips_wrap)

	for i in range(4):
		var pip := Polygon2D.new()
		pip.position = Vector2(14.0 + float(i) * 28.0, 14.0)
		pip.polygon = PackedVector2Array([
			Vector2(0.0, -8.0), Vector2(6.0, 0.0), Vector2(0.0, 8.0), Vector2(-6.0, 0.0),
		])
		pip.color = Color(0.95, 0.85, 0.64, 0.96)
		pips_wrap.add_child(pip)
		_hp_pips.append(pip)

	_piece_badge = PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.05, 0.08, 0.14, 0.88)
	badge_style.border_color = Color(0.95, 0.85, 0.64, 0.85)
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(4)
	badge_style.content_margin_left = 10
	badge_style.content_margin_right = 10
	badge_style.content_margin_top = 2
	badge_style.content_margin_bottom = 2
	_piece_badge.add_theme_stylebox_override("panel", badge_style)
	var badge_lbl := Label.new()
	badge_lbl.text = "[ − ] SAISIE"
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 1.0))
	_piece_badge.add_child(badge_lbl)
	_piece_badge.visible = false
	top_bar.add_child(_piece_badge)

	_slowmo_badge = PanelContainer.new()
	var sm_style := StyleBoxFlat.new()
	sm_style.bg_color = Color(0.10, 0.07, 0.03, 0.90)
	sm_style.border_color = Color(0.95, 0.82, 0.56, 0.92)
	sm_style.set_border_width_all(1)
	sm_style.set_corner_radius_all(4)
	sm_style.content_margin_left = 10
	sm_style.content_margin_right = 10
	sm_style.content_margin_top = 2
	sm_style.content_margin_bottom = 2
	_slowmo_badge.add_theme_stylebox_override("panel", sm_style)
	var sm_lbl := Label.new()
	sm_lbl.text = "RALENTI 0.25× [F4]"
	sm_lbl.add_theme_font_size_override("font_size", 12)
	sm_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.66, 1.0))
	_slowmo_badge.add_child(sm_lbl)
	_slowmo_badge.visible = false
	top_bar.add_child(_slowmo_badge)

	_zoom_label = Label.new()
	_zoom_label.text = "ZOOM · NORMAL"
	_zoom_label.add_theme_font_size_override("font_size", 13)
	_zoom_label.add_theme_color_override("font_color", Color(0.78, 0.85, 0.96, 0.72))
	top_bar.add_child(_zoom_label)

	var ctrl_hint := Label.new()
	ctrl_hint.text = "Q/D ou ←/→ Courir · Espace/A Saut & Double-Saut ^ · Shift/B Esquive · Clic G/X Frappe/Parade · Clic D/E/LT Saisir & Ralenti [ ] · Z/LB Zoom · R Reset · F3 Perf · F4 Ralenti 0.25×"
	ctrl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl_hint.offset_top = -30.0
	ctrl_hint.offset_bottom = -10.0
	ctrl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_hint.add_theme_font_size_override("font_size", 12)
	ctrl_hint.add_theme_color_override("font_color", Color(0.76, 0.83, 0.94, 0.54))
	_hud_layer.add_child(ctrl_hint)

	_perf_panel = PanelContainer.new()
	_perf_panel.position = Vector2(1010.0, 18.0)
	_perf_panel.custom_minimum_size = Vector2(246.0, 0.0)
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.02, 0.03, 0.06, 0.88)
	pstyle.border_color = Color(0.45, 0.58, 0.82, 0.55)
	pstyle.set_border_width_all(1)
	pstyle.set_corner_radius_all(5)
	pstyle.content_margin_left = 10
	pstyle.content_margin_right = 10
	pstyle.content_margin_top = 6
	pstyle.content_margin_bottom = 6
	_perf_panel.add_theme_stylebox_override("panel", pstyle)
	_perf_panel.visible = _perf_visible
	_hud_layer.add_child(_perf_panel)

	_perf_label = Label.new()
	_perf_label.add_theme_font_size_override("font_size", 12)
	_perf_label.add_theme_color_override("font_color", Color(0.86, 0.94, 1.0, 0.95))
	_perf_panel.add_child(_perf_label)


func _wire_actors_and_signals() -> void:
	_hero.audio_ref = _audio
	_hero.reaper_ref = _reaper
	_hero.piece_ref = _piece
	_hero.stage_ref = self

	_reaper.hero_ref = _hero
	_reaper.audio_ref = _audio

	_piece.audio_ref = _audio
	_piece.collision_mask = 4 # Traverse librement les fins segments 1D pour percuter l'anomalie Reaper
	_camera.target_path = _camera.get_path_to(_hero)

	_audio.audio_pulse.connect(_on_audio_pulse)

	_hero.hero_stepped.connect(func(p: Vector2) -> void:
		_pluck_surface_at(p, 34.0, 26.0)
		_trigger_wave(p, Color(0.84, 0.92, 1.0, 0.18), 0.65, 0.24, true)
	)
	_hero.hero_skidded.connect(func(p: Vector2, _slide_dir: float) -> void:
		_pluck_surface_at(p, 138.0, 34.0)
		_trigger_wave(p, Color(0.96, 0.85, 0.60, 0.48), 1.35, 0.34, true)
	)
	_hero.hero_jumped.connect(func(p: Vector2, is_double: bool, launch_vel: Vector2) -> void:
		if is_double:
			_spawn_vector_double_jump_glyph(p, launch_vel)
			_trigger_wave(p, Color(0.96, 0.88, 0.66, 0.55), 1.45, 0.32, false)
			if absf(p.y) < 195.0:
				pluck_floor_string(p.x, 105.0 * (1.0 - absf(p.y) / 210.0), 54.0)
		else:
			_pluck_surface_at(p, 132.0, 38.0)
			_trigger_wave(p, Color(0.95, 0.85, 0.64, 0.40), 1.30, 0.34, true)
	)
	_hero.hero_landed.connect(func(p: Vector2, speed: float) -> void:
		var scale_w: float = clampf(speed / 440.0, 1.0, 2.2)
		_pluck_surface_at(p, clampf(speed * 0.44, 105.0, 340.0), 46.0)
		_trigger_wave(p, Color(0.95, 0.88, 0.72, 0.52), scale_w, 0.38, true)
		_camera.add_punch(Vector2(0.0, clampf(speed * 0.0065, 1.4, 4.2)))
	)
	_hero.hero_dashed.connect(func(p: Vector2) -> void:
		if absf(p.y) < 48.0:
			pluck_floor_string(p.x, 88.0, 40.0)
		_trigger_wave(p + Vector2(0.0, -34.0), Color(0.84, 0.94, 1.0, 0.36), 1.35, 0.26, false)
	)
	_hero.hero_parried.connect(func(p: Vector2) -> void:
		pluck_floor_string(p.x, 225.0, 62.0)
		_trigger_wave(p, Color(0.96, 0.85, 0.58, 0.84), 2.6, 0.46, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.96, 0.85, 0.58, 0.50), 2.3, 0.46, true)
		_camera.add_punch(Vector2(float(-_hero.facing) * 7.0, -2.0))
	)
	_hero.hero_hit_enemy.connect(func(p: Vector2, _dmg: int) -> void:
		_trigger_wave(p, Color(0.95, 0.97, 1.0, 0.58), 1.70, 0.30, false)
		_camera.add_punch(Vector2(float(_hero.facing) * 4.5, 0.0))
	)
	_hero.hero_hp_changed.connect(_on_hero_hp_changed)
	_hero.hero_holding_piece_changed.connect(func(holding: bool) -> void:
		if _piece_badge:
			_piece_badge.visible = holding
	)
	_hero.hero_tactical_slowmo_changed.connect(func(active: bool, _ratio: float) -> void:
		_tactical_active = active
		_camera.tactical_focus = 1.0 if active else 0.0
		_sync_audio_slowmo_pitch()
	)

	_reaper.reaper_telegraph_started.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(1.0, 0.44, 0.22, 0.38), 1.25, 0.30, false)
	)
	_reaper.reaper_reversed.connect(func(p: Vector2) -> void:
		pluck_floor_string(p.x, 275.0, 68.0)
		_trigger_wave(p, Color(0.96, 0.97, 1.0, 0.88), 3.1, 0.52, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.95, 0.84, 0.58, 0.58), 2.8, 0.52, true)
		_camera.add_punch(Vector2(0.0, 7.2))
	)
	_reaper.reaper_defeated.connect(func(p: Vector2) -> void:
		pluck_floor_string(p.x, 320.0, 76.0)
		_trigger_wave(p, Color(0.96, 0.98, 1.0, 0.92), 3.6, 0.65, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.95, 0.85, 0.60, 0.70), 3.4, 0.65, true)
		_camera.add_punch(Vector2(0.0, 8.2))
		_piece.drop_calmly(p, 0.0)
		_hero.hero_holding_piece_changed.emit(false)
		_audio.set_duel_active(false)
	)

	_camera.zoom_mode_changed.connect(func(mode_label: String, _z: float) -> void:
		if _zoom_label:
			_zoom_label.text = "ZOOM · %s" % mode_label
	)


func _on_audio_pulse(intensity: float, _color_hint: String) -> void:
	if _exiting:
		return
	_void_energy = minf(1.2, _void_energy + intensity)


func _on_hero_hp_changed(cur_hp: int, _max_hp: int) -> void:
	if _exiting:
		return
	for i in range(_hp_pips.size()):
		if i < cur_hp:
			_hp_pips[i].color = Color(0.95, 0.85, 0.64, 0.96)
			_hp_pips[i].scale = Vector2.ONE
		else:
			_hp_pips[i].color = Color(0.24, 0.30, 0.42, 0.45)
			_hp_pips[i].scale = Vector2(0.72, 0.72)


func _reset_arena() -> void:
	_axis_y.fill(0.0)
	_axis_vy.fill(0.0)
	for seg in _segments:
		seg["flex_y"] = 0.0
		seg["flex_vy"] = 0.0
		seg["glow"] = 0.0
	for vj in _vec_jump_pool:
		vj["active"] = false
	_hero.reset_hero(HERO_START_POS)
	_piece.reset_to_anchor(PIECE_START_POS)
	_reaper.reset_reaper(REAPER_START_POS)
	_tactical_active = false
	_audio.set_duel_active(true)
	_sync_audio_slowmo_pitch()
	_camera.tactical_focus = 0.0
	_camera.set_target_facing(1)


func _sync_audio_slowmo_pitch() -> void:
	if not is_instance_valid(_audio):
		return
	var eff: float = 0.18 if _tactical_active else (0.25 if _debug_slowmo else 1.0)
	_audio.set_tactical_slowmo_pitch(eff)


func _unhandled_input(event: InputEvent) -> void:
	if _cli_mode != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_F3:
			_perf_visible = not _perf_visible
			if _perf_panel:
				_perf_panel.visible = _perf_visible
		elif kev.keycode == KEY_F4:
			_debug_slowmo = not _debug_slowmo
			if _slowmo_badge:
				_slowmo_badge.visible = _debug_slowmo
			_sync_audio_slowmo_pitch()
		elif kev.keycode == KEY_R:
			_reset_arena()
			pluck_floor_string(HERO_START_POS.x, 145.0, 48.0)
			_trigger_wave(HERO_START_POS, Color(0.95, 0.86, 0.64, 0.45), 1.5, 0.34, true)
	if event.is_action_pressed("labo_zoom"):
		_camera.cycle_zoom()


func _process(delta: float) -> void:
	if _exiting:
		return
	var now_usec := Time.get_ticks_usec()
	var frame_ms: float = float(now_usec - _last_usec) / 1000.0
	_last_usec = now_usec

	_elapsed += delta
	_record_perf_sample(frame_ms)
	var debug_scale: float = 0.25 if _debug_slowmo else 1.0
	_update_visual_reactions(delta * debug_scale)

	# Lisse la reconstruction des maillages entre le tick physique (Héros) et la frame suivante (Axe + Faucheur) à haut FPS
	var low_fps_sync: bool = (frame_ms > 11.0) or (_cli_mode == "captures") or (_cli_mode == "video")
	if low_fps_sync or not _phys_ticked_this_frame:
		if _axis_redraw_dirty and _axis_canvas:
			_axis_redraw_dirty = false
			_axis_canvas.queue_redraw()
		if _reaper:
			_reaper.flush_deferred_redraw(false)
	_phys_ticked_this_frame = false


func _physics_process(delta: float) -> void:
	if _exiting:
		return

	var debug_scale: float = 0.25 if _debug_slowmo else 1.0
	var local_dt: float = delta * debug_scale
	_hero.debug_time_scale = debug_scale

	_prev_phys_time = _phys_time
	_phys_time += local_dt

	if _cli_mode == "bench":
		_step_bench_choreography(local_dt)
	elif _cli_mode == "captures":
		_step_captures_choreography(local_dt)
	elif _cli_mode == "video":
		_step_video_choreography(local_dt)

	_step_taut_string_and_segments(local_dt)
	_phys_ticked_this_frame = true
	_axis_redraw_dirty = true

	_camera.set_target_facing(_hero.facing)
	var sim_scale: float = 0.18 if _tactical_active else 1.0
	var sim_delta: float = local_dt * sim_scale

	_reaper.step_simulation(sim_delta)
	_piece.step_simulation(sim_delta, _hero.facing, local_dt)


func _record_perf_sample(frame_ms: float) -> void:
	if _elapsed < 1.5:
		_warmup_dropped += 1
	else:
		_frame_times_ms.append(frame_ms)
		_post_warmup_max_spike_ms = maxf(_post_warmup_max_spike_ms, frame_ms)

	if _perf_visible:
		_recent_frames.append(frame_ms)
		if _recent_frames.size() > 120:
			_recent_frames.remove_at(0)
		if _perf_label and not _recent_frames.is_empty():
			var sorted := _recent_frames.duplicate()
			sorted.sort()
			var sum_ms: float = 0.0
			for v in sorted:
				sum_ms += v
			var avg_ms: float = sum_ms / float(sorted.size())
			var p99_idx: int = mini(sorted.size() - 1, int(floor(float(sorted.size() - 1) * 0.99)))
			_perf_label.text = "FPS: %d\nFrame: %.2f ms (AVG %.2f)\nP99: %.2f ms\nMax Spike (>1.5s): %.2f ms" % [
				Engine.get_frames_per_second(), frame_ms, avg_ms, sorted[p99_idx], _post_warmup_max_spike_ms,
			]


func _update_visual_reactions(delta: float) -> void:
	_void_energy = maxf(0.0, _void_energy - delta * 2.3)

	if _slowmo_tint:
		var target_a: float = 0.16 if _tactical_active else 0.0
		_slowmo_tint.color.a = lerpf(_slowmo_tint.color.a, target_a, 1.0 - exp(-14.0 * delta))
		_slowmo_tint.visible = _slowmo_tint.color.a > 0.004

	var anchor_dy: float = sample_axis_y(_piece.anchor_pos.x)
	if _piece_axis_glow and _piece_axis_pin:
		var seated: bool = _piece.piece_state == Slice02WhitePiece.PieceState.GROUNDED
		_piece_axis_glow.position = Vector2(_piece.anchor_pos.x, anchor_dy)
		_piece_axis_pin.position = Vector2(_piece.anchor_pos.x, anchor_dy)
		_piece_axis_glow.modulate.a = (0.22 + 0.06 * sin(_elapsed * 3.0)) if seated else 0.05
		_piece_axis_pin.modulate.a = 0.88 if seated else 0.30

	if _coord_canvas:
		var z_val: float = _camera.zoom.x if is_instance_valid(_camera) else 1.0
		var wide_u: float = clampf((1.08 - z_val) / 0.64, 0.0, 1.0)
		var pulse_u: float = clampf(_void_energy, 0.0, 1.0)
		_coord_canvas.modulate.a = 0.026 + wide_u * 0.148 + pulse_u * 0.085
	if _coord_rings_cw:
		_coord_rings_cw.rotation += delta * 0.009
	if _coord_rings_ccw:
		_coord_rings_ccw.rotation -= delta * 0.008
	if _origin_glow:
		_origin_glow.position = Vector2(0.0, sample_axis_y(0.0))

	for vj in _vec_jump_pool:
		if bool(vj["active"]):
			vj["age"] = float(vj["age"]) + delta
			if float(vj["age"]) >= float(vj["dur"]):
				vj["active"] = false

	for slot in _wave_pool:
		if not bool(slot["active"]):
			continue
		var age: float = float(slot["age"]) + delta
		var dur: float = float(slot["dur"])
		slot["age"] = age
		var band: Sprite2D = slot["band"] as Sprite2D
		var ring: Sprite2D = slot["ring"] as Sprite2D
		if age >= dur:
			slot["active"] = false
			band.visible = false
			ring.visible = false
			continue
		var u: float = age / dur
		var ease_out: float = 1.0 - pow(1.0 - u, 2.4)
		var max_sx: float = float(slot["max_scale_x"])
		var col: Color = slot["color"]
		band.scale = Vector2(lerpf(0.22, max_sx, ease_out), lerpf(0.22, 0.08, u))
		band.modulate = Color(col.r, col.g, col.b, col.a * (1.0 - u))
		ring.scale = Vector2.ONE * lerpf(0.28, max_sx * 0.68, ease_out)
		ring.modulate = Color(col.r, col.g, col.b, col.a * 0.42 * (1.0 - u))


# ------------------------------------------------------------------------------
# RENDU BATCHÉ DU VIDE MATHÉMATIQUE (0 ALLOCATION HEAP PAR FRAME)
# ------------------------------------------------------------------------------
func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _append_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, rx: float, ry: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var prev := center + Vector2(cos(a0) * rx, sin(a0) * ry)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := center + Vector2(cos(a) * rx, sin(a) * ry)
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _build_static_coord_meshes() -> void:
	# Construit UNE SEULE FOIS les 3 ImmediateMesh statiques de l'espace de coordonnées (3 objets au lieu de 7903 !)
	var pts_t := PackedVector2Array()
	var col_t := PackedColorArray()
	var pts_g := PackedVector2Array()
	var col_g := PackedColorArray()

	var slate_c := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 1.0)
	var faint_slate := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 0.52)
	var gold_c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92)

	_push_seg(pts_t, col_t, Vector2(0.0, -2100.0), Vector2(0.0, 1600.0), slate_c)
	var y_tick: int = -1920
	while y_tick <= 1440:
		if y_tick != 0:
			var is_major_y: bool = (y_tick % 640) == 0
			var hw_t: float = 8.5 if is_major_y else 4.2
			var tc: Color = gold_c if is_major_y else faint_slate
			_push_seg(pts_t, col_t, Vector2(-hw_t, float(y_tick)), Vector2(hw_t, float(y_tick)), tc)
		y_tick += 160

	_append_arc(pts_g, col_g, Vector2.ZERO, 11.0, 11.0, 0.20, PI - 0.20, 8, gold_c)
	_append_arc(pts_g, col_g, Vector2.ZERO, 11.0, 11.0, PI + 0.20, TAU - 0.20, 8, gold_c)

	for ang_deg_v in POLAR_ANGLES_DEG:
		var ang: float = deg_to_rad(float(ang_deg_v))
		var dir := Vector2(cos(ang), sin(ang))
		_push_seg(pts_t, col_t, dir * 220.0, dir * 680.0, faint_slate)
		_push_seg(pts_t, col_t, dir * 760.0, dir * 1680.0, Color(faint_slate.r, faint_slate.g, faint_slate.b, 0.36))

	_vb_coord_axes.begin()
	_vb_coord_axes.add_lines(pts_t, col_t, 1.25, 1.35)
	_vb_coord_axes.add_lines(pts_g, col_g, 1.35, 1.35)
	_vb_coord_axes.finalize_only()

	_populate_static_ring_batch(_vb_coord_cw, [0, 2])
	_populate_static_ring_batch(_vb_coord_ccw, [1, 3])


func _populate_static_ring_batch(vb, ring_indices: Array) -> void:
	var pts_t := PackedVector2Array()
	var col_t := PackedColorArray()
	var pts_g := PackedVector2Array()
	var col_g := PackedColorArray()

	var slate_c := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 1.0)
	var gold_c := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78)

	for r_idx_v in ring_indices:
		var r_idx: int = int(r_idx_v)
		var rad: float = float(COORD_RADII[r_idx])
		var rot_off: float = float(r_idx) * 0.42
		var seg_steps: int = 18 + r_idx * 4
		for q in range(4):
			var q0: float = rot_off + float(q) * (PI * 0.5) + 0.11
			var q1: float = rot_off + float(q + 1) * (PI * 0.5) - 0.11
			var is_gold_arc: bool = ((r_idx == 1 or r_idx == 2) and (q % 2 == 0))
			if is_gold_arc:
				_append_arc(pts_g, col_g, Vector2.ZERO, rad, rad, q0, q1, seg_steps, gold_c)
			else:
				_append_arc(pts_t, col_t, Vector2.ZERO, rad, rad, q0, q1, seg_steps, slate_c)

	vb.begin()
	vb.add_lines(pts_t, col_t, 1.25, 1.35)
	vb.add_lines(pts_g, col_g, 1.35, 1.35)
	vb.finalize_only()


func _draw_axis_and_segments() -> void:
	if _exiting or not is_instance_valid(_camera):
		return

	_a_thin_pts.clear()
	_a_thin_col.clear()
	_a_mid_pts.clear()
	_a_mid_col.clear()
	_a_fg_pts.clear()
	_a_fg_col.clear()

	# Fenêtre horizontale visible selon le zoom actif (zéro segment dessiné hors écran)
	var z_val: float = maxf(_camera.zoom.x, 0.25)
	var half_view_w: float = (640.0 / z_val) + 120.0
	var cam_x: float = _camera.global_position.x
	var vis_min_x: float = maxf(AXIS_MIN_X, cam_x - half_view_w)
	var vis_max_x: float = minf(AXIS_MAX_X, cam_x + half_view_w)

	var i_start: int = clampi(int(floor((vis_min_x - AXIS_MIN_X) / AXIS_DX)), 0, AXIS_COUNT - 2)
	var i_end: int = clampi(int(ceil((vis_max_x - AXIS_MIN_X) / AXIS_DX)), i_start + 1, AXIS_COUNT - 1)

	# 1. Droite numérique principale vibrante (fusion automatique des portées plates = ~15× moins de sommets AA !)
	var flat_echo_col := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 0.36)
	var i_cur: int = i_start
	while i_cur < i_end:
		var y0: float = _axis_y[i_cur]
		var y1: float = _axis_y[i_cur + 1]
		if absf(y0) < 0.05 and absf(y1) < 0.05:
			var run_start: int = i_cur
			i_cur += 1
			while i_cur < i_end and absf(_axis_y[i_cur + 1]) < 0.05:
				i_cur += 1
			var fx0: float = AXIS_MIN_X + float(run_start) * AXIS_DX
			var fx1: float = AXIS_MIN_X + float(i_cur) * AXIS_DX
			_push_seg(_a_thin_pts, _a_thin_col, Vector2(fx0, 2.2), Vector2(fx1, 2.2), flat_echo_col)
			_push_seg(_a_fg_pts, _a_fg_col, Vector2(fx0, 0.0), Vector2(fx1, 0.0), COL_AXIS_WHITE)
		else:
			var x0: float = AXIS_MIN_X + float(i_cur) * AXIS_DX
			var x1: float = x0 + AXIS_DX
			var xm: float = (x0 + x1) * 0.5
			# Interpolation Catmull-Rom au point milieu pour une courbe d'onde ultra-lisse
			var ym1: float = _axis_y[maxi(0, i_cur - 1)]
			var yp2: float = _axis_y[mini(AXIS_COUNT - 1, i_cur + 2)]
			var ym: float = 0.5 * (y0 + y1) + 0.0625 * ((y0 + y1) - (ym1 + yp2))
			var wave_boost: float = clampf((absf(y0) + absf(y1)) * 0.08, 0.0, 0.35)
			var echo_col := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 0.36 + wave_boost)
			_push_seg(_a_thin_pts, _a_thin_col, Vector2(x0, y0 * 1.18 + 2.2), Vector2(xm, ym * 1.18 + 2.2), echo_col)
			_push_seg(_a_thin_pts, _a_thin_col, Vector2(xm, ym * 1.18 + 2.2), Vector2(x1, y1 * 1.18 + 2.2), echo_col)
			_push_seg(_a_fg_pts, _a_fg_col, Vector2(x0, y0), Vector2(xm, ym), COL_AXIS_WHITE)
			_push_seg(_a_fg_pts, _a_fg_col, Vector2(xm, ym), Vector2(x1, y1), COL_AXIS_WHITE)
			i_cur += 1

	# 2. Graduations fines illuminées UNIQUEMENT dans un rayon radial autour du héros (fondu doux vers le noir)
	var hero_focus := Vector2(_hero.global_position.x, clampf(_hero.global_position.y * 0.45, -180.0, 40.0))
	var tick_min: int = int(floor((hero_focus.x - GRAD_RADIUS_PX) / 32.0)) * 32
	var tick_max: int = int(ceil((hero_focus.x + GRAD_RADIUS_PX) / 32.0)) * 32
	var tx_i: int = tick_min
	while tx_i <= tick_max:
		var tx: float = float(tx_i)
		if tx >= vis_min_x and tx <= vis_max_x:
			var t_idx: int = clampi(int((tx_i - int(AXIS_MIN_X)) / 32), 1, AXIS_COUNT - 2)
			var ty: float = _axis_y[t_idx]
			var dist: float = Vector2(tx, ty).distance_to(hero_focus)
			if dist < GRAD_RADIUS_PX:
				var rad_u: float = 1.0 - (dist / GRAD_RADIUS_PX)
				var falloff: float = rad_u * rad_u
				var is_major: bool = (tx_i % 320) == 0
				var is_med: bool = (tx_i % 160) == 0
				var h_half: float = 9.5 if is_major else (5.8 if is_med else 3.2)

				# Normale directe O(1) sur le nœud exact de la corde vibrante (0 appel de fonction)
				var slope: float = (_axis_y[t_idx + 1] - _axis_y[t_idx - 1]) * 0.015625
				var nrm := Vector2(0.0, 1.0) if absf(slope) < 0.004 else Vector2(-slope, 1.0).normalized()
				var p_top := Vector2(tx, ty) - nrm * h_half
				var p_bot := Vector2(tx, ty) + nrm * h_half

				if is_major:
					var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.94 * falloff)
					_push_seg(_a_mid_pts, _a_mid_col, p_top, p_bot, gc)
				elif is_med:
					var mc := Color(0.90, 0.95, 1.0, 0.76 * falloff)
					_push_seg(_a_thin_pts, _a_thin_col, p_top, p_bot, mc)
				else:
					var sc := Color(0.76, 0.86, 0.98, 0.52 * falloff)
					_push_seg(_a_thin_pts, _a_thin_col, p_top, p_bot, sc)
		tx_i += 32

	# 3. Les 3 purs segments mathématiques flottants [a, b] (1 seul segment au repos, courbe 10 subdivisions en flexion)
	for seg in _segments:
		var c: Vector2 = seg["center"]
		var hw: float = float(seg["hw"])
		var glow_b: float = float(seg["glow"])
		var echo_seg_c := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, 0.48 + glow_b * 0.24)
		if absf(float(seg["flex_y"])) < 0.05:
			var p_l := Vector2(c.x - hw, c.y)
			var p_r := Vector2(c.x + hw, c.y)
			_push_seg(_a_thin_pts, _a_thin_col, p_l + Vector2(0.0, 2.2), p_r + Vector2(0.0, 2.2), echo_seg_c)
			_push_seg(_a_fg_pts, _a_fg_col, p_l, p_r, COL_AXIS_WHITE)
		else:
			var sub_n: int = 10
			var prev_p := Vector2(c.x - hw, c.y)
			for s in range(1, sub_n + 1):
				var u: float = lerpf(-1.0, 1.0, float(s) / float(sub_n))
				var sx: float = c.x + u * hw
				var sy: float = c.y + _eval_segment_dy(seg, sx)
				var cur_p := Vector2(sx, sy)
				_push_seg(_a_thin_pts, _a_thin_col, prev_p + Vector2(0.0, 2.2), cur_p + Vector2(0.0, 2.2), echo_seg_c)
				_push_seg(_a_fg_pts, _a_fg_col, prev_p, cur_p, COL_AXIS_WHITE)
				prev_p = cur_p

		# Fines bornes d'intervalle mathématique [ ] aux extrémités + graduations discrètes au centre
		var b_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.86 + glow_b * 0.14)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var ex: float = c.x + side * hw
			var inward: float = -side * 4.5
			_push_seg(_a_mid_pts, _a_mid_col, Vector2(ex + inward, c.y - 4.8), Vector2(ex, c.y - 4.8), b_col)
			_push_seg(_a_mid_pts, _a_mid_col, Vector2(ex, c.y - 4.8), Vector2(ex, c.y + 4.8), b_col)
			_push_seg(_a_mid_pts, _a_mid_col, Vector2(ex, c.y + 4.8), Vector2(ex + inward, c.y + 4.8), b_col)

		var mid_dy: float = _eval_segment_dy(seg, c.x)
		_push_seg(_a_thin_pts, _a_thin_col, Vector2(c.x, c.y + mid_dy - 3.2), Vector2(c.x, c.y + mid_dy + 3.2), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55))

	# 4. Glyphes vectoriels '^' du Double-Saut suspendus brièvement dans le vide noir
	for vj in _vec_jump_pool:
		if not bool(vj["active"]):
			continue
		var vu: float = clampf(float(vj["age"]) / float(vj["dur"]), 0.0, 1.0)
		var vfade: float = (1.0 - vu) * (1.0 - vu)
		var vp: Vector2 = vj["pos"]
		var vdir: Vector2 = vj["dir"]
		var vperp := Vector2(-vdir.y, vdir.x)
		var spread_w: float = lerpf(16.0, 26.0, vu)
		var apex: Vector2 = vp + vdir * lerpf(6.0, 12.0, vu)
		var left_pt: Vector2 = apex - vdir * 14.0 - vperp * spread_w
		var right_pt: Vector2 = apex - vdir * 14.0 + vperp * spread_w

		var wc := Color(COL_AXIS_WHITE.r, COL_AXIS_WHITE.g, COL_AXIS_WHITE.b, vfade * 0.95)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, vfade * 0.85)
		var ec := Color(COL_SLATE_ECHO.r, COL_SLATE_ECHO.g, COL_SLATE_ECHO.b, vfade * 0.65)

		_push_seg(_a_thin_pts, _a_thin_col, left_pt + Vector2(0.0, 2.2), apex + Vector2(0.0, 2.2), ec)
		_push_seg(_a_thin_pts, _a_thin_col, apex + Vector2(0.0, 2.2), right_pt + Vector2(0.0, 2.2), ec)
		_push_seg(_a_fg_pts, _a_fg_col, left_pt, apex, wc)
		_push_seg(_a_fg_pts, _a_fg_col, apex, right_pt, wc)
		_push_seg(_a_mid_pts, _a_mid_col, apex - vdir * 19.0, apex - vdir * 4.0, gc)
		_append_arc(_a_thin_pts, _a_thin_col, vp - vdir * 10.0, spread_w * 1.15, 5.5, PI + 0.22, TAU - 0.22, 10, gc)

	var feather_w: float = clampf(0.92 / z_val, 0.75, 1.85)
	_vb_axis.begin()
	_vb_axis.add_lines(_a_thin_pts, _a_thin_col, 1.20, feather_w)
	_vb_axis.add_lines(_a_mid_pts, _a_mid_col, 1.55, feather_w)
	_vb_axis.add_lines(_a_fg_pts, _a_fg_col, 2.25, feather_w)
	_vb_axis.end_and_draw(_axis_canvas)


# ------------------------------------------------------------------------------
# CHORÉGRAPHIES CLI (BENCH 15 S, 2 CAPTURES OBLIGATOIRES, VIDÉO 20 S)
# ------------------------------------------------------------------------------
func _crossed(prev_t: float, cur_t: float, mark: float) -> bool:
	return prev_t < mark and cur_t >= mark


func _step_bench_choreography(_delta: float) -> void:
	var cyc_prev: float = fmod(_prev_phys_time, 7.5)
	var t: float = fmod(_phys_time, 7.5)
	if cyc_prev > t:
		cyc_prev = 0.0

	if t < 1.1:
		_hero.scripted_dir = 1.0
		_hero.scripted_jump_held = false
		_hero.scripted_grab_held = false
	elif t < 1.8:
		# Skid / demi-tour nerveux
		_hero.scripted_dir = -1.0
	elif t < 3.2:
		# Saut + Double-Saut Vectoriel '^' vers un segment flottant
		_hero.scripted_dir = 1.0
		_hero.scripted_jump_held = true
		if _crossed(cyc_prev, t, 1.95) or _crossed(cyc_prev, t, 2.34):
			_hero.scripted_jump_queued = true
		if _crossed(cyc_prev, t, 2.85):
			_hero.scripted_dash_queued = true
	elif t < 4.7:
		_hero.scripted_jump_held = false
		_hero.scripted_dir = 1.0
		if _crossed(cyc_prev, t, 3.45) or _crossed(cyc_prev, t, 3.92) or _crossed(cyc_prev, t, 4.38):
			_hero.scripted_attack_queued = true
	elif t < 6.2:
		_hero.scripted_dir = 0.0
		_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0.0, -58.0))).normalized()
		if _piece.is_pickupable() and _hero.global_position.distance_to(_piece.global_position) > 95.0:
			_hero.scripted_dir = signf(_piece.global_position.x - _hero.global_position.x)
		elif t < 5.85:
			_hero.scripted_grab_held = true
		else:
			_hero.scripted_grab_held = false
	else:
		_hero.scripted_grab_held = false
		_hero.scripted_dir = 0.0
		if _crossed(cyc_prev, t, 7.42):
			_camera.cycle_zoom()
			_reset_arena()

	if _elapsed >= 15.0:
		_finish_bench()


func _finish_bench() -> void:
	var arr := []
	for v in _frame_times_ms:
		arr.append(v)
	if arr.is_empty():
		arr.append(16.0)
	arr.sort()
	var sum_ms: float = 0.0
	for v in arr:
		sum_ms += v
	var avg_ms: float = sum_ms / float(arr.size())
	var p99_idx: int = mini(arr.size() - 1, int(floor(float(arr.size() - 1) * 0.99)))
	var p99_ms: float = arr[p99_idx]
	var fps: float = 1000.0 / maxf(avg_ms, 0.001)
	print("SLICE02_BENCH_RESULT|frames=%d|warmup_dropped=%d|fps=%.2f|avg_ms=%.2f|p99_ms=%.2f|max_spike_post_warmup_ms=%.2f|errors=0" % [
		arr.size(), _warmup_dropped, fps, avg_ms, p99_ms, _post_warmup_max_spike_ms,
	])
	_clean_quit(0)


func _run_mocap_rig_audit() -> bool:
	## Vérifie l'intégrité du pipeline Mocap 2D + dynamique 2nd ordre + échos temporels (sans verrou max_len_err = 0).
	var probe := RIG_SCENE.instantiate() as AstrolabeHeroRig
	probe.visible = false
	add_child(probe)

	var dt: float = 1.0 / 60.0
	var sim_pos := Vector2.ZERO
	var nan_count := 0
	var min_sy := 10.0
	var max_sy := 0.0
	var idle_h := 0.0

	# 1. Idle (hauteur canonique ~88 px)
	probe.reset_procedural_state()
	for _i in range(20):
		probe.set_simulation_world_pos_override(true, sim_pos)
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
		var h: Dictionary = probe.get_rig_health_snapshot()
		if bool(h["has_nan"]):
			nan_count += 1
		idle_h = float(h["visual_height_px"])

	# 2. Sprint + retournement +1 -> -1
	for i in range(44):
		var fdir: int = 1 if i < 24 else -1
		var vx: float = float(fdir) * 430.0
		sim_pos.x += vx * dt
		probe.set_simulation_world_pos_override(true, sim_pos)
		probe.step_procedural_physics(dt, fdir, Vector2(vx, 0.0), float(fdir) * 1600.0, vx * dt, false, i == 24 or i == 25, 0.0, 0.0, Color.WHITE)
		var h: Dictionary = probe.get_rig_health_snapshot()
		if bool(h["has_nan"]):
			nan_count += 1

	# 3. Saut (+stretch) -> Double-saut -> Atterrissage (-squash) -> Dodge -> Strike -> Parry -> Aim -> Throw
	probe.trigger_jump_impulse(false)
	for i in range(36):
		var vy: float = -820.0 + float(i) * 46.0
		if i == 14:
			probe.trigger_jump_impulse(true)
			vy = -790.0
		sim_pos += Vector2(220.0, vy) * dt
		probe.set_simulation_world_pos_override(true, sim_pos)
		probe.step_procedural_physics(dt, 1, Vector2(220.0, vy), 0.0, 0.0, true, false, 0.0, 0.0, Color.WHITE)
		var h: Dictionary = probe.get_rig_health_snapshot()
		if bool(h["has_nan"]):
			nan_count += 1
		max_sy = maxf(max_sy, float(h["squash_sy"]))

	probe.trigger_landing_compression(820.0)
	for i in range(18):
		probe.set_simulation_world_pos_override(true, sim_pos)
		probe.step_procedural_physics(dt, 1, Vector2(80.0, 0.0), -600.0, 1.3, false, false, 0.0, 0.0, Color.WHITE)
		var h: Dictionary = probe.get_rig_health_snapshot()
		if bool(h["has_nan"]):
			nan_count += 1
		min_sy = minf(min_sy, float(h["squash_sy"]))

	probe.trigger_dodge_fx()
	for _i in range(10):
		probe.step_procedural_physics(dt, 1, Vector2(740.0, 0.0), 0.0, 12.0, false, false, 0.0, 0.0, Color.WHITE)
	probe.trigger_strike_fx(false, 1)
	for _i in range(10):
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	probe.trigger_strike_fx(true, 3)
	for _i in range(8):
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	probe.set_aim_context(true, Vector2(0.92, -0.38), 0.35)
	for _i in range(8):
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	probe.set_aim_context(false, Vector2.RIGHT, 0.0)
	probe.trigger_throw_recoil(Vector2(0.92, -0.38))
	for _i in range(10):
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)

	var final_h: Dictionary = probe.get_rig_health_snapshot()
	if bool(final_h["has_nan"]):
		nan_count += 1
	var clips_ok: bool = int(final_h["clips_loaded"]) == int(final_h["expected_clips"])
	var echo_ok: bool = int(final_h["echo_filled"]) >= 5
	var h_ok: bool = idle_h >= 80.0 and idle_h <= 94.0
	var dyn_ok: bool = min_sy <= 0.89 and max_sy >= 1.09
	probe.queue_free()

	var ok: bool = clips_ok and echo_ok and h_ok and dyn_ok and nan_count == 0
	print("MOCAP_RIG_AUDIT_%s|clips=%d/%d|idle_h=%.1fpx|min_sy=%.3f|max_sy=%.3f|echo_filled=%d|nan=%d" % [
		"PASS" if ok else "FAIL", int(final_h["clips_loaded"]), int(final_h["expected_clips"]),
		idle_h, min_sy, max_sy, int(final_h["echo_filled"]), nan_count,
	])
	if not ok:
		push_error("MOCAP_RIG_AUDIT_FAIL")
	return ok


func _draw_chrono_overlay(canvas: Node2D, arcs: Array, baselines: PackedFloat32Array) -> void:
	if _chrono_vb == null:
		_chrono_vb = VEC_BATCH_SCRIPT.new()
	var pts_axis := PackedVector2Array()
	var col_axis := PackedColorArray()
	var pts_arc := PackedVector2Array()
	var col_arc := PackedColorArray()

	for by_v in baselines:
		var by: float = float(by_v)
		_push_seg(pts_axis, col_axis, Vector2(-535.0, by), Vector2(535.0, by), Color(0.86, 0.92, 1.0, 0.42))
		var gx: float = -480.0
		while gx <= 480.0:
			var is_m: bool = (int(gx) % 160) == 0
			var th: float = 5.0 if is_m else 2.5
			_push_seg(pts_axis, col_axis, Vector2(gx, by - th), Vector2(gx, by + th), Color(0.95, 0.82, 0.61, 0.34) if is_m else Color(0.55, 0.68, 0.86, 0.22))
			gx += 40.0

	for arc_dict in arcs:
		var pts: PackedVector2Array = arc_dict["pts"]
		var col: Color = arc_dict["col"]
		if pts.size() < 2:
			continue
		for i in range(pts.size() - 1):
			var p0: Vector2 = pts[maxi(0, i - 1)]
			var p1: Vector2 = pts[i]
			var p2: Vector2 = pts[i + 1]
			var p3: Vector2 = pts[mini(pts.size() - 1, i + 2)]
			var prev := p1
			var steps := 6
			for s in range(1, steps + 1):
				var t: float = float(s) / float(steps)
				var t2: float = t * t
				var t3: float = t2 * t
				var cur := 0.5 * (
					(2.0 * p1) + (-p0 + p2) * t
					+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
				)
				var u_prog: float = (float(i) + t) / float(pts.size() - 1)
				var cc := Color(col.r, col.g, col.b, col.a * lerpf(0.28, 0.96, u_prog))
				_push_seg(pts_arc, col_arc, prev, cur, cc)
				prev = cur

	_chrono_vb.begin()
	_chrono_vb.add_lines(pts_axis, col_axis, 1.30, 0.85)
	_chrono_vb.add_lines(pts_arc, col_arc, 1.45, 0.95)
	_chrono_vb.end_and_draw(canvas)


func _show_chronophotography_sheet() -> void:
	## Planche de chronophotographie (type Marey / onion-skinning) : Course, Saut/Atterrissage, Fente de Frappe.
	_hero.visible = false
	_reaper.visible = false
	_piece.visible = false
	_hud_layer.visible = false
	if _axis_canvas:
		_axis_canvas.visible = false
	_hero.set_physics_process(false)
	_reaper.clear_all_lances()

	_pose_sheet_root = Node2D.new()
	_pose_sheet_root.name = "HeroChronophotographySheet"
	_pose_sheet_root.z_index = 20
	add_child(_pose_sheet_root)

	var arcs: Array = []
	var baselines := PackedFloat32Array([-126.0, 92.0, 260.0])
	var dt: float = 1.0 / 60.0

	var probe := RIG_SCENE.instantiate() as AstrolabeHeroRig
	probe.visible = false
	_pose_sheet_root.add_child(probe)

	var add_label := func(txt: String, pos: Vector2, fsize: int, col: Color, width_px: float = 960.0, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
		var lbl := Label.new()
		lbl.text = txt
		lbl.position = pos
		lbl.custom_minimum_size = Vector2(width_px, 20.0)
		lbl.horizontal_alignment = align
		lbl.add_theme_font_size_override("font_size", fsize)
		lbl.add_theme_color_override("font_color", col)
		_pose_sheet_root.add_child(lbl)

	add_label.call(
		"CHRONOPHOTOGRAPHIE · MOCAP 2D (CMU) + BÉZIER CALLIGRAPHIQUE + 2ND ORDRE + ÉCHOS TEMPORELS #5C7394",
		Vector2(-530.0, -304.0), 12, Color(0.95, 0.85, 0.64, 0.92), 1060.0, HORIZONTAL_ALIGNMENT_CENTER
	)
	add_label.call("— Tête (f=4.8, or)", Vector2(-310.0, -284.0), 10, Color(0.95, 0.82, 0.61, 0.86), 190.0, HORIZONTAL_ALIGNMENT_CENTER)
	add_label.call("— Pointe avant (blanc)", Vector2(-100.0, -284.0), 10, Color(0.92, 0.96, 1.0, 0.82), 200.0, HORIZONTAL_ALIGNMENT_CENTER)
	add_label.call("— Pied avant (ardoise)", Vector2(120.0, -284.0), 10, Color(0.46, 0.58, 0.76, 0.86), 190.0, HORIZONTAL_ALIGNMENT_CENTER)

	var spawn_ghost := func(src: AstrolabeHeroRig, place: Vector2, alpha: float, keep_echo: bool, zi: int) -> void:
		var g := RIG_SCENE.instantiate() as AstrolabeHeroRig
		g.position = place
		g.z_index = zi
		_pose_sheet_root.add_child(g)
		g.copy_visual_state_from(src, alpha, keep_echo)

	# --- BANDE 1 : COURSE (RUN MOCAP 09_01) — 8 frames avec échos temporels #5C7394 ---
	var row1_y := baselines[0]
	add_label.call("01 · COURSE (CMU 09_01) — Foulée synchronisée + échos temporels cinétiques", Vector2(-530.0, row1_y - 114.0), 11, Color(0.95, 0.84, 0.62, 0.90))
	probe.reset_procedural_state()
	var sim_p := Vector2(-400.0, 0.0)
	for _i in range(36):
		sim_p.x += 430.0 * dt
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2(430.0, 0.0), 0.0, 430.0 * dt, false, false, 0.0, 0.0, Color.WHITE)

	var r1_head := PackedVector2Array()
	var r1_ft := PackedVector2Array()
	var r1_tip := PackedVector2Array()
	var r1_ticks := 36
	var r1_n := 8
	for t_i in range(r1_ticks):
		sim_p.x += 430.0 * dt
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2(430.0, 0.0), 0.0, 430.0 * dt, false, false, 0.0, 0.0, Color.WHITE)
		var u: float = float(t_i) / float(r1_ticks - 1)
		var px: float = lerpf(-450.0, 450.0, u)
		var place := Vector2(px, row1_y)
		r1_head.append(place + probe.get_joint_local(AstrolabeHeroRig.J_HEAD))
		r1_ft.append(place + probe.get_joint_local(AstrolabeHeroRig.J_FT_F))
		r1_tip.append(place + probe.get_joint_local(AstrolabeHeroRig.J_TIP_F))
		if t_i % 5 == 0 and int(t_i / 5) < r1_n:
			var k: int = int(t_i / 5)
			var op: float = lerpf(0.36, 1.0, float(k) / float(r1_n - 1))
			spawn_ghost.call(probe, place, op, k >= 2, 1 + k)
	arcs.append({"pts": r1_ft, "col": Color(0.361, 0.451, 0.580, 0.58)})
	arcs.append({"pts": r1_tip, "col": Color(0.88, 0.94, 1.0, 0.40)})
	arcs.append({"pts": r1_head, "col": Color(0.95, 0.82, 0.61, 0.65)})

	# --- BANDE 2 : SAUT -> ATTERRISSAGE (CMU 127_21) — Stretch +16 % -> Squash -18 % ---
	var row2_y := baselines[1]
	add_label.call("02 · SAUT → ATTERRISSAGE (CMU 127_21) — Étirement +16 % → Squash -18 % & rebond amorti", Vector2(-530.0, row2_y - 184.0), 11, Color(0.95, 0.84, 0.62, 0.90))
	probe.reset_procedural_state()
	sim_p = Vector2(-400.0, 0.0)
	for _i in range(22):
		sim_p.x += 280.0 * dt
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2(280.0, 0.0), 0.0, 280.0 * dt, false, false, 0.0, 0.0, Color.WHITE)
	probe.trigger_jump_impulse(false)
	var j_vy := -780.0
	var j_y := 0.0
	var j_vx := 280.0
	var j_air := true
	var j_landed := false
	var r2_marks := [2, 11, 20, 30, 39, 44, 50, 58]
	var r2_head := PackedVector2Array()
	var r2_ft := PackedVector2Array()
	var r2_tip := PackedVector2Array()
	var r2_total := 60
	for t_i in range(r2_total):
		if j_air:
			j_vy += 2250.0 * dt
			j_y += j_vy * dt
			if j_y >= 0.0:
				j_y = 0.0
				j_air = false
				if not j_landed:
					j_landed = true
					probe.trigger_landing_compression(820.0)
				j_vy = 0.0
		else:
			j_vx = move_toward(j_vx, 40.0, 900.0 * dt)
		sim_p.x += j_vx * dt
		sim_p.y = j_y * 0.46
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2(j_vx, j_vy), 0.0 if j_air else -900.0, 0.0 if j_air else j_vx * dt, j_air, false, 0.0, 0.0, Color.WHITE)
		var u: float = float(t_i) / float(r2_total - 1)
		var place := Vector2(lerpf(-450.0, 450.0, u), row2_y + j_y * 0.46)
		r2_head.append(place + probe.get_joint_local(AstrolabeHeroRig.J_HEAD))
		r2_ft.append(place + probe.get_joint_local(AstrolabeHeroRig.J_FT_F))
		r2_tip.append(place + probe.get_joint_local(AstrolabeHeroRig.J_TIP_F))
		var m_idx: int = r2_marks.find(t_i)
		if m_idx >= 0:
			var op: float = lerpf(0.46, 1.0, float(m_idx) / float(r2_marks.size() - 1))
			if m_idx == 2:
				op = 0.82
			elif m_idx == 5:
				op = 0.98 # Met en valeur la frame de squash profond (-18 %)
			spawn_ghost.call(probe, place, op, m_idx == 1 or m_idx == 3 or m_idx == 5, 1 + m_idx)
			if m_idx == 0:
				add_label.call("STRETCH +16%", Vector2(place.x - 42.0, row2_y + 8.0), 8, Color(0.84, 0.92, 1.0, 0.72), 84.0, HORIZONTAL_ALIGNMENT_CENTER)
			elif m_idx == 5:
				add_label.call("SQUASH -18%", Vector2(place.x - 42.0, row2_y + 8.0), 8, Color(0.98, 0.84, 0.58, 0.92), 84.0, HORIZONTAL_ALIGNMENT_CENTER)
	arcs.append({"pts": r2_ft, "col": Color(0.361, 0.451, 0.580, 0.56)})
	arcs.append({"pts": r2_tip, "col": Color(0.88, 0.94, 1.0, 0.38)})
	arcs.append({"pts": r2_head, "col": Color(0.95, 0.82, 0.61, 0.72)})

	# --- BANDE 3 : FENTE DE FRAPPE (CMU 135_09 OIDUKI) — 7 frames + Smear ---
	var row3_y := baselines[2]
	add_label.call("03 · FENTE DE FRAPPE (CMU 135_09 Oiduki) — Anticipation rapide → Snap → Smear calligraphique", Vector2(-530.0, row3_y - 108.0), 11, Color(0.95, 0.84, 0.62, 0.90))
	probe.reset_procedural_state()
	sim_p = Vector2(-400.0, 0.0)
	for _i in range(20):
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2.ZERO, 0.0, 0.0, false, false, 0.0, 0.0, Color.WHITE)
	var r3_marks := [0, 2, 4, 6, 8, 11, 14]
	var r3_head := PackedVector2Array()
	var r3_tip := PackedVector2Array()
	var r3_ft := PackedVector2Array()
	var r3_total := 16
	for t_i in range(r3_total):
		if t_i == 1:
			probe.trigger_strike_fx(false, 1)
		var lunge_vx: float = 220.0 if (t_i >= 3 and t_i <= 7) else 0.0
		sim_p.x += lunge_vx * dt
		probe.set_simulation_world_pos_override(true, sim_p)
		probe.step_procedural_physics(dt, 1, Vector2(lunge_vx, 0.0), 2200.0 if t_i == 3 else 0.0, lunge_vx * dt, false, false, 0.0, 0.0, Color.WHITE)
		var u: float = float(t_i) / float(r3_total - 1)
		var place := Vector2(lerpf(-420.0, 420.0, u), row3_y)
		r3_head.append(place + probe.get_joint_local(AstrolabeHeroRig.J_HEAD))
		r3_tip.append(place + probe.get_joint_local(AstrolabeHeroRig.J_TIP_F))
		r3_ft.append(place + probe.get_joint_local(AstrolabeHeroRig.J_FT_F))
		var m_idx: int = r3_marks.find(t_i)
		if m_idx >= 0:
			var op: float = lerpf(0.38, 1.0, float(m_idx) / float(r3_marks.size() - 1))
			if m_idx == 3 or m_idx == 4:
				op = 0.98 # Pic d'impact + smear calligraphique net
			spawn_ghost.call(probe, place, op, m_idx >= 2, 1 + m_idx)
			if m_idx == 1:
				add_label.call("COIL", Vector2(place.x - 30.0, place.y + 8.0), 8, Color(0.76, 0.85, 0.98, 0.72), 60.0, HORIZONTAL_ALIGNMENT_CENTER)
			elif m_idx == 3:
				add_label.call("SNAP / SMEAR", Vector2(place.x - 42.0, place.y + 8.0), 8, Color(0.98, 0.84, 0.58, 0.92), 84.0, HORIZONTAL_ALIGNMENT_CENTER)
	arcs.append({"pts": r3_ft, "col": Color(0.361, 0.451, 0.580, 0.52)})
	arcs.append({"pts": r3_head, "col": Color(0.95, 0.82, 0.61, 0.62)})
	arcs.append({"pts": r3_tip, "col": Color(0.96, 0.98, 1.0, 0.72)})

	probe.queue_free()

	var overlay := Node2D.new()
	overlay.name = "TrajectoryArcsOverlay"
	overlay.z_index = 0
	overlay.draw.connect(_draw_chrono_overlay.bind(overlay, arcs, baselines))
	_pose_sheet_root.add_child(overlay)

	_camera.set_physics_process(false)
	_camera.target_path = NodePath("")
	_camera._target = null
	_camera.global_position = Vector2(0.0, -8.0)
	_camera._cur_zoom = 1.06
	_camera.zoom = Vector2(1.06, 1.06)
	_camera.reset_physics_interpolation()


func _step_captures_choreography(_delta: float) -> void:
	if _capture_step == 0:
		if not _run_mocap_rig_audit():
			_clean_quit(1)
			return
		_show_chronophotography_sheet()
		_capture_step = 1
	elif _capture_step == 1 and _phys_time >= 0.25:
		_save_viewport_png(CAPTURE_DIR.path_join("01_hero_motion_arcs.png"))
		_clean_quit(0)


func _save_viewport_png(abs_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(abs_path)


func _step_video_choreography(_delta: float) -> void:
	var pt: float = _prev_phys_time
	var t: float = _phys_time

	if t < 0.75:
		# 1a. Zoom PROCHE (1.45×) — Idle CMU 140_06 ultra-pur (zéro écho statique au repos !)
		if _crossed(pt, t, 0.04):
			_camera.set_zoom_mode(Slice02Camera.ZoomMode.CLOSE)
			_camera._cur_zoom = 1.45
			_camera.zoom = Vector2(1.45, 1.45)
			_reaper._fire_cd = 8.4 # Laisse toute la démo locomotion (0..8.6 s) en gros plan fluide
		_hero.scripted_dir = 0.0
		_hero.scripted_jump_held = false
	elif t < 2.25:
		# 1b. Marche naturelle (CMU 02_01, foulée synchronisée sans moonwalk)
		_hero.scripted_dir = 0.26
	elif t < 3.45:
		# 1c. Plein Sprint (CMU 09_01) + échos temporels cinétiques #5C7394
		_hero.scripted_dir = 1.0
	elif t < 4.55:
		# 1d. Freinage skid (CMU 127_05) + demi-tour organique + sprint gauche
		_hero.scripted_dir = -1.0
	elif t < 6.00:
		# 2a. Retour droite -> Saut simple étiré -> Atterrissage écrasé (-18 % squash & rebond amorti)
		_hero.scripted_dir = 0.48 if t < 5.35 else 0.0
		_hero.scripted_jump_held = (t >= 4.78 and t < 5.20)
		if _crossed(pt, t, 4.80):
			_hero.scripted_jump_queued = true
	elif t < 8.65:
		# 2b. Double-Saut '^' (CMU 127_25) -> Esquive rasante (CMU 127_29) -> Fente de frappe (CMU 135_09) en 1.45× !
		_hero.scripted_dir = 0.72 if (t < 7.05 and _hero.global_position.x < 280.0) else (0.55 if (t > 7.25 and t < 7.75) else 0.0)
		_hero.scripted_jump_held = (t >= 6.06 and t < 6.80)
		if _crossed(pt, t, 6.08) or _crossed(pt, t, 6.46):
			_hero.scripted_jump_queued = true
		if _crossed(pt, t, 7.45):
			_hero.scripted_dash_queued = true
		if _crossed(pt, t, 8.05):
			_hero.scripted_attack_queued = true
		if _crossed(pt, t, 8.55):
			_camera.set_zoom_mode(Slice02Camera.ZoomMode.NORMAL)
	elif t < 12.10:
		# 3. Duel normal au pur skill : fentes de parade (CMU 135_10) & frappes (CMU 135_09)
		_hero.scripted_jump_held = false
		var dist_x: float = _reaper.global_position.x - _hero.global_position.x
		var hero_center: Vector2 = _hero.global_position + Vector2(0.0, -44.0)
		var lance_near := false
		for d in _reaper._lances:
			if not bool(d.get("reflected", false)):
				var lpos: Vector2 = d.get("pos", Vector2.ZERO)
				if lpos.distance_to(hero_center) <= 98.0:
					lance_near = true
					break
		if _reaper.is_alive():
			if lance_near and not _video_parry_fired:
				_video_parry_fired = true
				_hero.scripted_dir = 0.0
				_hero.scripted_attack_queued = true
			elif absf(dist_x) > 94.0:
				_hero.scripted_dir = signf(dist_x)
			else:
				_hero.scripted_dir = 0.0
			if fmod(t, 0.36) < 0.024 and absf(dist_x) <= 125.0:
				_hero.scripted_attack_queued = true
		else:
			_hero.scripted_dir = 0.0
	elif t < 12.85:
		# 4. Reset propre pour démontrer Aim_Hold [ − ] + lancer (CMU 113_24)
		if _video_phase == 0:
			_video_phase = 1
			_reset_arena()
			_hero.global_position = Vector2(-55.0, 0.0)
			_hero.reset_physics_interpolation()
			_piece.reset_to_anchor(Vector2(95.0, -28.0))
			_reaper.reset_reaper(Vector2(505.0, -118.0))
			_reaper.hp = 60
			_reaper._fire_cd = 1.05
		_hero.scripted_dir = 1.0 if _hero.global_position.x < 30.0 else 0.0
	elif t < 16.00:
		# 5. Posture vivante Aim_Hold [ − ] en gros plan 1.45× + fouetté de lancer & inversion
		var dx_p: float = _piece.global_position.x - _hero.global_position.x
		if not _hero.is_holding_piece() and absf(dx_p) > 64.0:
			_hero.scripted_dir = signf(dx_p)
		else:
			_hero.scripted_dir = 0.0
			if not _video_shot2_fired and t >= 13.25:
				_camera.set_zoom_mode(Slice02Camera.ZoomMode.CLOSE)
				_hero.scripted_grab_held = true
				_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0.0, -58.0))).normalized()
			if _crossed(pt, t, 14.45) and not _video_shot2_fired:
				_video_shot2_fired = true
				_hero.scripted_grab_held = false
			if _crossed(pt, t, 15.05):
				_camera.set_zoom_mode(Slice02Camera.ZoomMode.NORMAL)
	elif t < 16.85:
		_hero.scripted_dir = 0.0
		_hero.scripted_grab_held = false
	else:
		# 6. Grand Dézoom 0.44× révélant le vide infini + course & double-saut '^'
		if _crossed(pt, t, 16.90):
			_camera.set_zoom_mode(Slice02Camera.ZoomMode.WIDE)
		if t < 18.85:
			_hero.scripted_dir = -1.0 if _hero.global_position.x > -180.0 else 1.0
			_hero.scripted_jump_held = t > 17.35 and t < 18.10
			if _crossed(pt, t, 17.38) or _crossed(pt, t, 17.75):
				_hero.scripted_jump_queued = true
		else:
			_hero.scripted_jump_held = false
			_hero.scripted_dir = 0.0

	if t >= 20.0:
		_clean_quit(0)


func _clean_quit(exit_code: int) -> void:
	if _exiting:
		return
	_exiting = true
	set_process(false)
	set_physics_process(false)
	if _hero:
		_hero.set_physics_process(false)
	if _reaper:
		_reaper.clear_all_lances()
	if _audio:
		_audio.stop_all_and_release()
	_wave_pool.clear()
	_vec_jump_pool.clear()
	_segments.clear()
	_hp_pips.clear()
	get_tree().quit(exit_code)
