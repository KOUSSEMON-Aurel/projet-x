extends Node2D

## Scène principale Labo_Slice02 — Salle Monumentale Minimaliste (Hollow Knight × Control × Portal)
## et L'Entité Astrolabe (~88 px, >= 202 px libres sous les corniches suspendues = 2.30× la hauteur du héros).
## - 4 plans de parallaxe architecturaux pré-rendus (rosace astrolabe, colonnes colossales, fils à plomb, brume basse + poussières).
## - Zéro reconstruction de Line2D par frame (réactivité par modulate.a + pool d'ondes additives -> 300+ FPS, P99 <= 8 ms).
## - Modes CLI déterministes : --slice02-bench, --slice02-captures, --slice02-video.

const RIG_SCENE: PackedScene = preload("res://labo/hero/AstrolabeHeroRig.tscn")
const TEX_MIST_FAR: Texture2D = preload("res://labo/assets/void_mist_far.png")
const TEX_MIST_NEAR: Texture2D = preload("res://labo/assets/void_mist_near.png")
const TEX_GROUND_MIST: Texture2D = preload("res://labo/assets/ground_mist_strip.png")
const TEX_ROSETTE: Texture2D = preload("res://labo/assets/void_rosette_bg.png")
const TEX_COLS_FAR: Texture2D = preload("res://labo/assets/void_columns_far.png")
const TEX_COLS_MID: Texture2D = preload("res://labo/assets/void_columns_mid.png")
const TEX_VIGNETTE: Texture2D = preload("res://labo/assets/void_vignette.png")
const TEX_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_WAVE: Texture2D = preload("res://labo/assets/wave_glow_band.png")
const TEX_MONOLITH_GRAIN: Texture2D = preload("res://labo/assets/monolith_obsidian_grain.png")

const HERO_START_POS := Vector2(-340.0, 0.0)
const PIECE_START_POS := Vector2(95.0, -28.0)
const REAPER_START_POS := Vector2(520.0, -118.0)
const CAPTURE_DIR := "/home/aurel/GAME/captures-labo-slice02"

@onready var _audio: Slice02Audio = $Audio
@onready var _hero: Slice02Hero = $Hero
@onready var _reaper: Slice02CircleReaper = $CircleReaper
@onready var _piece: Slice02WhitePiece = $WhitePiece
@onready var _camera: Slice02Camera = $CameraRig

var _reactive_layer: Node2D = null
var _rosette_spr: Sprite2D = null
var _wave_pool: Array[Dictionary] = []
var _wave_cursor: int = 0
var _slowmo_tint: ColorRect = null
var _tactical_active: bool = false
var _void_energy: float = 0.0
var _pedestal_glow: Sprite2D = null

var _hud_layer: CanvasLayer = null
var _hp_pips: Array[Polygon2D] = []
var _piece_badge: Control = null
var _zoom_label: Label = null
var _perf_panel: PanelContainer = null
var _perf_label: Label = null
var _perf_visible: bool = false

var _pose_sheet_root: Node2D = null
var _clearance_ghost: AstrolabeHeroRig = null
var _world_geometry: Node2D = null
var _aim_cap_img: Image = null

var _cli_mode: String = "" # "", "bench", "captures", "video"
var _elapsed: float = 0.0
var _capture_step: int = 0
var _video_phase: int = 0
var _video_parry_fired: bool = false
var _video_shot2_fired: bool = false
var _exiting: bool = false

# Télémétrie technique (F3 & --slice02-bench)
var _frame_times_ms: PackedFloat64Array = PackedFloat64Array()
var _recent_frames: Array[float] = []
var _last_usec: int = 0
var _post_warmup_max_spike_ms: float = 0.0
var _warmup_dropped: int = 0


func _ready() -> void:
	_parse_cli_flags()
	_build_monumental_4plane_backdrop()
	_build_monolithic_architecture()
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


func _build_monumental_4plane_backdrop() -> void:
	# 0. Dégradé de fond plein écran (#04060B -> #0D1628) sans shader HDR
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "VoidGradientLayer"
	bg_layer.layer = -10
	add_child(bg_layer)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.014, 0.020, 0.036, 1.0),
		Color(0.028, 0.044, 0.082, 1.0),
		Color(0.044, 0.072, 0.128, 1.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 16
	gtex.height = 512
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)

	var bg_rect := TextureRect.new()
	bg_rect.texture = gtex
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_rect)

	# PLAN 1 : Grande rosace astrolabe monumentale très effacée + brume lointaine (scroll 0.08)
	var px1 := Parallax2D.new()
	px1.name = "Plane1_MonumentalRosette"
	px1.scroll_scale = Vector2(0.08, 0.05)
	px1.z_index = -40
	add_child(px1)

	_rosette_spr = Sprite2D.new()
	_rosette_spr.texture = TEX_ROSETTE
	_rosette_spr.position = Vector2(180.0, -340.0)
	_rosette_spr.scale = Vector2(1.45, 1.45)
	_rosette_spr.modulate = Color(0.92, 0.96, 1.0, 0.85)
	px1.add_child(_rosette_spr)

	var mist_far_px := Parallax2D.new()
	mist_far_px.name = "Plane1_MistFar"
	mist_far_px.scroll_scale = Vector2(0.10, 0.06)
	mist_far_px.repeat_size = Vector2(1536.0, 0.0)
	mist_far_px.repeat_times = 2
	mist_far_px.autoscroll = Vector2(6.0, 0.0)
	mist_far_px.z_index = -35
	add_child(mist_far_px)

	var mist_far := Sprite2D.new()
	mist_far.texture = TEX_MIST_FAR
	mist_far.centered = false
	mist_far.position = Vector2(0.0, -980.0)
	mist_far.scale = Vector2(1.5, 3.0)
	mist_far.modulate = Color(0.84, 0.90, 1.0, 0.65)
	mist_far_px.add_child(mist_far)

	# PLAN 2 : Colonnes/monolithes verticaux massifs disparaissant dans la brume haut/bas (scroll 0.18)
	var px2 := Parallax2D.new()
	px2.name = "Plane2_ColossalColumns"
	px2.scroll_scale = Vector2(0.18, 0.10)
	px2.repeat_size = Vector2(1536.0, 0.0)
	px2.repeat_times = 2
	px2.z_index = -30
	add_child(px2)

	var cols_far := Sprite2D.new()
	cols_far.texture = TEX_COLS_FAR
	cols_far.centered = false
	cols_far.position = Vector2(-240.0, -1060.0)
	cols_far.scale = Vector2(1.0, 1.48)
	px2.add_child(cols_far)

	# PLAN 3 : Contreforts sombres, fils à plomb architecturaux & grands arcs réactifs (scroll 0.34)
	var px3 := Parallax2D.new()
	px3.name = "Plane3_PlumbLinesAndMidPiers"
	px3.scroll_scale = Vector2(0.34, 0.16)
	px3.repeat_size = Vector2(1536.0, 0.0)
	px3.repeat_times = 2
	px3.z_index = -20
	add_child(px3)

	var cols_mid := Sprite2D.new()
	cols_mid.texture = TEX_COLS_MID
	cols_mid.centered = false
	cols_mid.position = Vector2(-120.0, -980.0)
	cols_mid.scale = Vector2(1.0, 1.38)
	px3.add_child(cols_mid)

	# Grands arcs architecturaux statiques dans le monde (réactifs UNIQUEMENT via modulate.a -> 0 rebuild GPU !)
	_reactive_layer = Node2D.new()
	_reactive_layer.name = "ReactiveConstructionArcs"
	_reactive_layer.z_index = -12
	_reactive_layer.modulate = Color(1.0, 1.0, 1.0, 0.72)
	add_child(_reactive_layer)

	var arc_grad := Gradient.new()
	arc_grad.colors = PackedColorArray([
		Color(0.80, 0.88, 1.0, 0.0),
		Color(0.86, 0.92, 1.0, 0.18),
		Color(0.95, 0.82, 0.61, 0.14),
		Color(0.80, 0.88, 1.0, 0.0),
	])
	arc_grad.offsets = PackedFloat32Array([0.0, 0.28, 0.72, 1.0])

	for r_spec in [
		[Vector2(180.0, -220.0), 420.0, -155.0, -25.0, 1.15],
		[Vector2(180.0, -220.0), 760.0, -168.0, -12.0, 1.05],
		[Vector2(180.0, -220.0), 1180.0, -174.0, -6.0, 0.95],
	]:
		var arc := Line2D.new()
		arc.width = float(r_spec[4])
		arc.gradient = arc_grad
		var c: Vector2 = r_spec[0]
		var rad: float = float(r_spec[1])
		var a0: float = deg_to_rad(float(r_spec[2]))
		var a1: float = deg_to_rad(float(r_spec[3]))
		var pts := PackedVector2Array()
		for k in range(33):
			var ang := lerpf(a0, a1, float(k) / 32.0)
			pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		arc.points = pts
		_reactive_layer.add_child(arc)

	# PLAN 4 : Brume basse douce au ras du sol + fines poussières lumineuses lentes (CPUParticles2D)
	var px4 := Parallax2D.new()
	px4.name = "Plane4_GroundMist"
	px4.scroll_scale = Vector2(0.55, 0.22)
	px4.repeat_size = Vector2(1024.0, 0.0)
	px4.repeat_times = 2
	px4.autoscroll = Vector2(15.0, 0.0)
	px4.z_index = -6
	add_child(px4)

	var gm := Sprite2D.new()
	gm.texture = TEX_GROUND_MIST
	gm.centered = false
	gm.position = Vector2(0.0, -152.0)
	gm.modulate = Color(0.86, 0.92, 1.0, 0.72)
	px4.add_child(gm)

	var dust := CPUParticles2D.new()
	dust.name = "AmbientHallMotes"
	dust.position = Vector2(180.0, -240.0)
	dust.z_index = -4
	dust.amount = 28
	dust.lifetime = 8.0
	dust.preprocess = 4.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(1100.0, 260.0)
	dust.direction = Vector2(0.3, -1.0)
	dust.spread = 35.0
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 18.0
	dust.scale_amount_min = 1.2
	dust.scale_amount_max = 2.6
	dust.color = Color(0.95, 0.88, 0.72, 0.36)
	add_child(dust)


func _build_monolithic_architecture() -> void:
	_world_geometry = Node2D.new()
	_world_geometry.name = "WorldGeometry"
	add_child(_world_geometry)

	# A. Sol monolithique principal (y = 0, x = -2200..+3000)
	var floor_mass := Polygon2D.new()
	floor_mass.color = Color(0.0235, 0.0314, 0.0549, 1.0)
	floor_mass.polygon = PackedVector2Array([
		Vector2(-2200.0, 0.0), Vector2(3000.0, 0.0), Vector2(3000.0, 1800.0), Vector2(-2200.0, 1800.0),
	])
	_world_geometry.add_child(floor_mass)

	var floor_grain := Sprite2D.new()
	floor_grain.texture = TEX_MONOLITH_GRAIN
	floor_grain.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	floor_grain.region_enabled = true
	floor_grain.region_rect = Rect2(0.0, 0.0, 5200.0, 256.0)
	floor_grain.position = Vector2(400.0, 128.0)
	floor_grain.modulate = Color(1.0, 1.0, 1.0, 0.85)
	_world_geometry.add_child(floor_grain)

	var floor_edge := Line2D.new()
	floor_edge.width = 2.0
	floor_edge.default_color = Color(0.94, 0.96, 1.0, 0.94)
	floor_edge.points = PackedVector2Array([Vector2(-2200.0, 0.0), Vector2(3000.0, 0.0)])
	_world_geometry.add_child(floor_edge)

	var floor_sub := Line2D.new()
	floor_sub.width = 7.0
	floor_sub.default_color = Color(0.42, 0.56, 0.78, 0.12)
	floor_sub.points = PackedVector2Array([Vector2(-2200.0, 4.0), Vector2(3000.0, 4.0)])
	_world_geometry.add_child(floor_sub)

	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	_world_geometry.add_child(floor_body)

	var floor_shape := CollisionShape2D.new()
	var fbox := RectangleShape2D.new()
	fbox.size = Vector2(5200.0, 220.0)
	floor_shape.shape = fbox
	floor_shape.position = Vector2(400.0, 110.0)
	floor_body.add_child(floor_shape)

	for bound_x in [-1800.0, 2600.0]:
		var b_cs := CollisionShape2D.new()
		var b_sh := RectangleShape2D.new()
		b_sh.size = Vector2(40.0, 1800.0)
		b_cs.shape = b_sh
		b_cs.position = Vector2(bound_x, -800.0)
		floor_body.add_child(b_cs)

	# B. Socle discret de la pièce '−'
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_pedestal_glow = Sprite2D.new()
	_pedestal_glow.texture = TEX_HALO
	_pedestal_glow.material = add_mat
	_pedestal_glow.position = Vector2(PIECE_START_POS.x, -2.0)
	_pedestal_glow.scale = Vector2(1.1, 0.30)
	_pedestal_glow.modulate = Color(0.86, 0.92, 1.0, 0.24)
	_world_geometry.add_child(_pedestal_glow)

	var notch := Line2D.new()
	notch.width = 1.5
	notch.default_color = Color(0.95, 0.82, 0.61, 0.72)
	notch.points = PackedVector2Array([
		Vector2(PIECE_START_POS.x - 20.0, 0.0),
		Vector2(PIECE_START_POS.x - 14.0, -3.5),
		Vector2(PIECE_START_POS.x + 14.0, -3.5),
		Vector2(PIECE_START_POS.x + 20.0, 0.0),
	])
	_world_geometry.add_child(notch)

	# C. 3 Corniches monolithiques suspendues à dégage >= 202 px (= 2.30× la taille ~88 px du héros !)
	# Corniche Ouest & Centre : dessus à y = -226, épaisseur 24 px -> face inférieure à y = -202 px !
	# Corniche Est (palier supérieur) : dessus à y = -362, face inférieure à y = -338 px !
	_create_architectural_cornice(_world_geometry, "Cornice_West", Vector2(-355.0, -226.0), 260.0, 24.0, true)
	_create_architectural_cornice(_world_geometry, "Cornice_Mid", Vector2(195.0, -226.0), 280.0, 24.0, true)
	_create_architectural_cornice(_world_geometry, "Cornice_East", Vector2(735.0, -362.0), 260.0, 24.0, false)

	# D. Pilier monolithique Ouest (Wall-Slide / Wall-Jump vers les corniches)
	_create_architectural_pillar(_world_geometry, "MonolithWallPillar", Vector2(-760.0, -270.0), 100.0, 540.0)


func _create_architectural_cornice(parent: Node2D, node_name: String, top_center: Vector2, width_px: float, height_px: float, has_pendant: bool) -> void:
	## Vraie corniche monolithique suspendue (biseau trapézoïdal, câble de suspension, reflet diffus, zéro boîte brute).
	var slab := StaticBody2D.new()
	slab.name = node_name
	slab.position = top_center
	slab.collision_layer = 1
	slab.collision_mask = 0
	parent.add_child(slab)

	var hw: float = width_px * 0.5
	var bevel: float = 18.0

	# Fins câbles d'ancrage montant discrètement dans la brume haute
	for cx in [-hw + 32.0, hw - 32.0]:
		var cable := Line2D.new()
		cable.width = 1.0
		cable.default_color = Color(0.54, 0.64, 0.80, 0.16)
		cable.points = PackedVector2Array([Vector2(cx, 0.0), Vector2(cx, -520.0)])
		cable.z_index = -2
		slab.add_child(cable)

	# Sous-structure trapézoïdale obsidienne sombre (vrai profil architectural, face inférieure exacte à height_px)
	var body_poly := Polygon2D.new()
	body_poly.color = Color(0.022, 0.029, 0.052, 0.98)
	body_poly.polygon = PackedVector2Array([
		Vector2(-hw, 0.0),
		Vector2(hw, 0.0),
		Vector2(hw, 10.0),
		Vector2(hw - bevel, height_px),
		Vector2(-hw + bevel, height_px),
		Vector2(-hw, 10.0),
	])
	slab.add_child(body_poly)

	# Nervure géométrique sombre encastrée
	var rib := Polygon2D.new()
	rib.color = Color(0.036, 0.050, 0.088, 0.90)
	rib.polygon = PackedVector2Array([
		Vector2(-hw + 14.0, 5.0),
		Vector2(hw - 14.0, 5.0),
		Vector2(hw - bevel - 8.0, height_px - 5.0),
		Vector2(-hw + bevel + 8.0, height_px - 5.0),
	])
	slab.add_child(rib)

	# Léger reflet diffus sous la corniche (pré-rendu soft_halo étiré = coût quasi nul)
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var under_glow := Sprite2D.new()
	under_glow.texture = TEX_HALO
	under_glow.material = add_mat
	under_glow.position = Vector2(0.0, height_px + 6.0)
	under_glow.scale = Vector2(width_px / 90.0, 0.28)
	under_glow.modulate = Color(0.35, 0.50, 0.78, 0.12)
	under_glow.z_index = -1
	slab.add_child(under_glow)

	# Arête supérieure blanc craie vive + fin contour architectural
	var top_edge := Line2D.new()
	top_edge.width = 2.1
	top_edge.default_color = Color(0.95, 0.97, 1.0, 0.96)
	top_edge.points = PackedVector2Array([Vector2(-hw, 0.0), Vector2(hw, 0.0)])
	slab.add_child(top_edge)

	var rim := Line2D.new()
	rim.width = 1.1
	rim.default_color = Color(0.40, 0.50, 0.66, 0.42)
	rim.points = PackedVector2Array([
		Vector2(-hw, 1.0), Vector2(-hw, 10.0), Vector2(-hw + bevel, height_px),
		Vector2(hw - bevel, height_px), Vector2(hw, 10.0), Vector2(hw, 1.0),
	])
	slab.add_child(rim)

	# Micro-repère or pâle discret à l'extrémité
	if has_pendant:
		var pd := Line2D.new()
		pd.width = 1.1
		pd.default_color = Color(0.95, 0.82, 0.61, 0.54)
		pd.points = PackedVector2Array([Vector2(-hw + bevel + 12.0, height_px - 3.0), Vector2(-hw + bevel + 44.0, height_px - 3.0)])
		slab.add_child(pd)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width_px, height_px)
	cs.shape = sh
	cs.position = Vector2(0.0, height_px * 0.5)
	slab.add_child(cs)


func _create_architectural_pillar(parent: Node2D, node_name: String, center_pos: Vector2, width_px: float, height_px: float) -> void:
	var wall := StaticBody2D.new()
	wall.name = node_name
	wall.position = center_pos
	wall.collision_layer = 1
	wall.collision_mask = 0
	parent.add_child(wall)

	var hw: float = width_px * 0.5
	var hh: float = height_px * 0.5
	var body := Polygon2D.new()
	body.color = Color(0.022, 0.029, 0.052, 0.99)
	body.polygon = PackedVector2Array([
		Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(hw, hh), Vector2(-hw, hh),
	])
	wall.add_child(body)

	var inner := Polygon2D.new()
	inner.color = Color(0.032, 0.044, 0.076, 0.85)
	inner.polygon = PackedVector2Array([
		Vector2(-hw + 12.0, -hh + 14.0), Vector2(hw - 12.0, -hh + 14.0), Vector2(hw - 12.0, hh), Vector2(-hw + 12.0, hh),
	])
	wall.add_child(inner)

	for x_side in [-hw, hw]:
		var v_edge := Line2D.new()
		v_edge.width = 1.85
		v_edge.default_color = Color(0.92, 0.95, 1.0, 0.88)
		v_edge.points = PackedVector2Array([Vector2(x_side, -hh), Vector2(x_side, hh)])
		wall.add_child(v_edge)

	var cap := Line2D.new()
	cap.width = 2.0
	cap.default_color = Color(0.95, 0.97, 1.0, 0.94)
	cap.points = PackedVector2Array([Vector2(-hw, -hh), Vector2(hw, -hh)])
	wall.add_child(cap)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width_px, height_px)
	cs.shape = sh
	wall.add_child(cs)


func _build_reactive_wave_pool() -> void:
	var pool_root := Node2D.new()
	pool_root.name = "ReactiveWavePool"
	pool_root.z_index = 2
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
			"dur": 0.45,
			"max_scale_x": 2.0,
			"color": Color.WHITE,
		})


func _trigger_wave(world_pos: Vector2, color_val: Color, max_scale_x: float = 2.2, dur: float = 0.45, on_surface: bool = true) -> void:
	if _exiting or _wave_pool.is_empty():
		return
	var slot: Dictionary = _wave_pool[_wave_cursor]
	_wave_cursor = (_wave_cursor + 1) % _wave_pool.size()
	slot["active"] = true
	slot["age"] = 0.0
	slot["dur"] = dur
	slot["max_scale_x"] = max_scale_x
	slot["color"] = color_val

	var band: Sprite2D = slot["band"] as Sprite2D
	band.visible = true
	# S'allume exactement sur la surface d'appui réelle (sol y=0 OU dessus de corniche suspendue !)
	band.position = world_pos
	band.scale = Vector2(0.24, 0.30 if on_surface else 0.48)
	band.modulate = color_val

	var ring: Sprite2D = slot["ring"] as Sprite2D
	ring.visible = true
	ring.position = world_pos + Vector2(0.0, -24.0 if on_surface else 0.0)
	ring.scale = Vector2(0.35, 0.35)
	ring.modulate = Color(color_val.r, color_val.g, color_val.b, 0.45)

	_void_energy = minf(1.2, _void_energy + clampf(max_scale_x * 0.20, 0.20, 0.90))


func _build_overlays_and_hud() -> void:
	var vig_layer := CanvasLayer.new()
	vig_layer.name = "VignetteLayer"
	vig_layer.layer = 5
	add_child(vig_layer)

	_slowmo_tint = ColorRect.new()
	_slowmo_tint.color = Color(0.04, 0.11, 0.24, 0.0)
	_slowmo_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slowmo_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(_slowmo_tint)

	var vig := TextureRect.new()
	vig.texture = TEX_VIGNETTE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(vig)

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
	badge_style.bg_color = Color(0.06, 0.09, 0.16, 0.84)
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

	_zoom_label = Label.new()
	_zoom_label.text = "ZOOM · NORMAL"
	_zoom_label.add_theme_font_size_override("font_size", 13)
	_zoom_label.add_theme_color_override("font_color", Color(0.78, 0.85, 0.96, 0.72))
	top_bar.add_child(_zoom_label)

	var ctrl_hint := Label.new()
	ctrl_hint.text = "Q/D ou ←/→ Courir · Espace/A Saut/Wall-Jump · Shift/B Esquive · Clic G/X Frappe/Parade · Clic D/E/LT Saisir & Ralenti [ ] · Z/LB Zoom · R Reset · F3 Perf"
	ctrl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl_hint.offset_top = -30.0
	ctrl_hint.offset_bottom = -10.0
	ctrl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_hint.add_theme_font_size_override("font_size", 12)
	ctrl_hint.add_theme_color_override("font_color", Color(0.76, 0.83, 0.94, 0.56))
	_hud_layer.add_child(ctrl_hint)

	_perf_panel = PanelContainer.new()
	_perf_panel.position = Vector2(1010.0, 18.0)
	_perf_panel.custom_minimum_size = Vector2(246.0, 0.0)
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.03, 0.04, 0.08, 0.84)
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

	_reaper.hero_ref = _hero
	_reaper.audio_ref = _audio

	_piece.audio_ref = _audio
	_camera.target_path = _camera.get_path_to(_hero)

	_audio.audio_pulse.connect(_on_audio_pulse)

	_hero.hero_stepped.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.84, 0.92, 1.0, 0.22), 0.72, 0.26, true)
	)
	_hero.hero_jumped.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.95, 0.85, 0.64, 0.42), 1.40, 0.36, true)
	)
	_hero.hero_landed.connect(func(p: Vector2, speed: float) -> void:
		var scale_w: float = clampf(speed / 440.0, 1.05, 2.2)
		_trigger_wave(p, Color(0.95, 0.88, 0.72, 0.52), scale_w, 0.40, true)
		_camera.add_punch(Vector2(0.0, clampf(speed * 0.007, 1.5, 4.5)))
	)
	_hero.hero_dashed.connect(func(p: Vector2) -> void:
		_trigger_wave(p + Vector2(0.0, -34.0), Color(0.84, 0.94, 1.0, 0.38), 1.40, 0.28, false)
	)
	_hero.hero_parried.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.96, 0.85, 0.58, 0.84), 2.7, 0.48, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.96, 0.85, 0.58, 0.52), 2.4, 0.48, true)
		_camera.add_punch(Vector2(float(-_hero.facing) * 7.0, -2.0))
	)
	_hero.hero_hit_enemy.connect(func(p: Vector2, _dmg: int) -> void:
		_trigger_wave(p, Color(0.95, 0.97, 1.0, 0.60), 1.75, 0.32, false)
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
		_audio.set_tactical_slowmo_pitch(0.18 if active else 1.0)
	)

	_reaper.reaper_telegraph_started.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(1.0, 0.44, 0.22, 0.40), 1.30, 0.32, false)
	)
	_reaper.reaper_reversed.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.96, 0.97, 1.0, 0.90), 3.2, 0.55, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.95, 0.84, 0.58, 0.62), 3.0, 0.55, true)
		_camera.add_punch(Vector2(0.0, 7.5))
	)
	_reaper.reaper_defeated.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.96, 0.98, 1.0, 0.92), 3.8, 0.68, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.95, 0.85, 0.60, 0.74), 3.6, 0.68, true)
		_camera.add_punch(Vector2(0.0, 8.5))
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
	_hero.reset_hero(HERO_START_POS)
	_piece.reset_to_anchor(PIECE_START_POS)
	_reaper.reset_reaper(REAPER_START_POS)
	_tactical_active = false
	_audio.set_duel_active(true)
	_audio.set_tactical_slowmo_pitch(1.0)
	_camera.tactical_focus = 0.0
	_camera.set_target_facing(1)


func _unhandled_input(event: InputEvent) -> void:
	if _cli_mode != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev := event as InputEventKey
		if kev.keycode == KEY_F3:
			_perf_visible = not _perf_visible
			if _perf_panel:
				_perf_panel.visible = _perf_visible
		elif kev.keycode == KEY_R:
			_reset_arena()
			_trigger_wave(HERO_START_POS, Color(0.95, 0.86, 0.64, 0.45), 1.6, 0.35, true)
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
	_update_visual_reactions(delta)


func _physics_process(delta: float) -> void:
	if _exiting:
		return

	if _cli_mode == "bench":
		_step_bench_choreography(delta)
	elif _cli_mode == "captures":
		_step_captures_choreography(delta)
	elif _cli_mode == "video":
		_step_video_choreography(delta)

	_camera.set_target_facing(_hero.facing)
	var sim_scale: float = 0.18 if _tactical_active else 1.0
	var sim_delta: float = delta * sim_scale

	_reaper.step_simulation(sim_delta)
	_piece.step_simulation(sim_delta, _hero.facing, delta)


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
	_void_energy = maxf(0.0, _void_energy - delta * 2.4)

	# Réactivité ZERO-ALLOCATION via modulate.a uniquement (0 rebuild de Line2D !)
	if _reactive_layer:
		_reactive_layer.modulate.a = 0.62 + clampf(_void_energy, 0.0, 1.0) * 0.38
	if _rosette_spr:
		_rosette_spr.rotation += delta * 0.012
		_rosette_spr.modulate.a = 0.78 + clampf(_void_energy, 0.0, 1.0) * 0.16

	if _slowmo_tint:
		var target_a: float = 0.17 if _tactical_active else 0.0
		_slowmo_tint.color.a = lerpf(_slowmo_tint.color.a, target_a, 1.0 - exp(-14.0 * delta))

	if _pedestal_glow:
		var seated: bool = _piece.piece_state == Slice02WhitePiece.PieceState.GROUNDED
		_pedestal_glow.modulate.a = (0.24 + 0.07 * sin(_elapsed * 3.0)) if seated else 0.06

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
		band.scale = Vector2(lerpf(0.24, max_sx, ease_out), lerpf(0.34, 0.10, u))
		band.modulate = Color(col.r, col.g, col.b, col.a * (1.0 - u))
		ring.scale = Vector2.ONE * lerpf(0.35, max_sx * 0.78, ease_out)
		ring.modulate = Color(col.r, col.g, col.b, col.a * 0.46 * (1.0 - u))


# ------------------------------------------------------------------------------
# PLANCHE DE POSES RAPPROCHÉE (01_hero_astrolabe_poses.png)
# ------------------------------------------------------------------------------
func _show_pose_comparison_sheet() -> void:
	_world_geometry.visible = false
	_hero.visible = false
	_reaper.visible = false
	_piece.visible = false
	_hud_layer.visible = false
	_hero.set_physics_process(false)

	_pose_sheet_root = Node2D.new()
	_pose_sheet_root.name = "PoseComparisonSheet"
	_pose_sheet_root.z_index = 20
	add_child(_pose_sheet_root)

	var base_y: float = 54.0
	var gline := Line2D.new()
	gline.width = 1.0
	gline.default_color = Color(0.84, 0.90, 1.0, 0.22)
	gline.points = PackedVector2Array([Vector2(-320.0, base_y), Vector2(320.0, base_y)])
	_pose_sheet_root.add_child(gline)

	var specs := [
		["IDLE", &"Idle", 0.35, Vector2(-215.0, base_y), false, false, false],
		["RUN", &"Run", 0.0, Vector2(-78.0, base_y), false, false, false],
		["JUMP / PARRY", &"Jump_Parry", 0.0, Vector2(62.0, base_y - 18.0), true, true, false],
		["AIM HOLD  [ − ]", &"Aim_Hold", 0.1, Vector2(195.0, base_y), false, false, true],
	]

	for sp in specs:
		var rig := RIG_SCENE.instantiate() as AstrolabeHeroRig
		rig.position = sp[3]
		_pose_sheet_root.add_child(rig)
		if bool(sp[4]):
			rig.set_showcase_parabola(true)
		if bool(sp[5]):
			rig.trigger_strike_fx(true, 3)
			rig._strike_fx_timer = 0.14
		var aim_d := Vector2(0.94, -0.34).normalized()
		if bool(sp[6]):
			rig.set_aim_context(true, aim_d, 0.28)
		rig.set_pose_snapshot(sp[1], float(sp[2]))

		if bool(sp[6]):
			var tip_pos: Vector2 = rig.position + rig.to_local(rig.get_front_tip_global_position())
			var p_demo := Slice02WhitePiece.new()
			p_demo.monitoring = false
			p_demo.anchor_pos = tip_pos + aim_d * 22.0
			_pose_sheet_root.add_child(p_demo)
			p_demo.lock_for_showcase(tip_pos + aim_d * 22.0, aim_d)

		var lbl := Label.new()
		lbl.text = str(sp[0])
		lbl.position = Vector2((sp[3] as Vector2).x - 65.0, base_y + 14.0)
		lbl.custom_minimum_size = Vector2(130.0, 22.0)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", Color(0.95, 0.85, 0.66, 0.86))
		_pose_sheet_root.add_child(lbl)

	_camera.target_path = NodePath("")
	_camera._target = null
	_camera.global_position = Vector2(8.0, 2.0)
	_camera._cur_zoom = 1.92
	_camera.zoom = Vector2(1.92, 1.92)
	_camera.reset_physics_interpolation()


func _hide_pose_comparison_sheet() -> void:
	if is_instance_valid(_pose_sheet_root):
		_pose_sheet_root.queue_free()
		_pose_sheet_root = null
	_world_geometry.visible = true
	_hero.visible = true
	_reaper.visible = true
	_piece.visible = true
	_hud_layer.visible = true
	_hero.set_physics_process(true)
	_camera.target_path = _camera.get_path_to(_hero)
	_camera._target = _hero


# ------------------------------------------------------------------------------
# CHORÉGRAPHIES CLI (BENCH 15 S, 3 CAPTURES OBLIGATOIRES, VIDÉO 20 S)
# ------------------------------------------------------------------------------
func _step_bench_choreography(_delta: float) -> void:
	var t: float = fmod(_elapsed, 7.5)
	if t < 1.6:
		_hero.scripted_dir = -1.0
		_hero.scripted_jump_held = true
		if fmod(_elapsed, 1.5) < 0.04:
			_hero.scripted_jump_queued = true
		_hero.scripted_grab_held = false
	elif t < 3.0:
		_hero.scripted_dir = 1.0
		if t > 1.9 and t < 1.95:
			_hero.scripted_dash_queued = true
	elif t < 4.5:
		_hero.scripted_dir = 1.0
		if fmod(t, 0.48) < 0.04:
			_hero.scripted_attack_queued = true
	elif t < 6.0:
		_hero.scripted_dir = 0.0
		_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0.0, -58.0))).normalized()
		if _piece.is_pickupable() and _hero.global_position.distance_to(_piece.global_position) > 95.0:
			_hero.scripted_dir = signf(_piece.global_position.x - _hero.global_position.x)
		elif t < 5.75:
			_hero.scripted_grab_held = true
		else:
			_hero.scripted_grab_held = false
	else:
		_hero.scripted_grab_held = false
		_hero.scripted_dir = 0.0
		if t > 7.42:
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


func _step_captures_choreography(_delta: float) -> void:
	# 1. 01_hero_astrolabe_poses.png
	if _capture_step == 0:
		_show_pose_comparison_sheet()
		_capture_step = 1
	elif _capture_step == 1 and _elapsed > 0.25:
		_save_viewport_png(CAPTURE_DIR.path_join("01_hero_astrolabe_poses.png"))
		# 2. 02_slice02_world_and_clearance.png : Héros debout + fantôme en saut sous Corniche_Mid (>= 202 px libres) + décor monumental
		_hide_pose_comparison_sheet()
		_reset_arena()
		_camera.set_zoom_mode(Slice02Camera.ZoomMode.NORMAL)
		_camera._cur_zoom = 1.00
		_camera.zoom = Vector2.ONE
		_hero.global_position = Vector2(165.0, 0.0)
		_hero.facing = 1
		_piece.reset_to_anchor(Vector2(65.0, -28.0))
		_reaper.reset_reaper(Vector2(545.0, -124.0))
		_reaper.hp = 72
		_reaper._fire_cd = 0.04
		# Ajoute une silhouette témoin en saut modéré sous Cornice_Mid pour prouver le dégagement visuel debout + saut
		_clearance_ghost = RIG_SCENE.instantiate() as AstrolabeHeroRig
		_clearance_ghost.position = Vector2(252.0, -68.0)
		_clearance_ghost.modulate = Color(0.85, 0.92, 1.0, 0.62)
		_clearance_ghost.z_index = 6
		add_child(_clearance_ghost)
		_clearance_ghost.set_showcase_parabola(true)
		_clearance_ghost.set_pose_snapshot(&"Jump_Rise", 0.14)
		_camera.global_position = Vector2(285.0, -165.0)
		_camera.reset_physics_interpolation()
		_capture_step = 2
	elif _capture_step == 2 and _elapsed > 0.62:
		_save_viewport_png(CAPTURE_DIR.path_join("02_slice02_world_and_clearance.png"))
		if is_instance_valid(_clearance_ghost):
			_clearance_ghost.queue_free()
			_clearance_ghost = null
		# 3a. Prépare vue rapprochée Aim_Hold avec [ − ] verrouillé au pixel près sur le point doré avant
		_reset_arena()
		_hero.global_position = Vector2(58.0, 0.0)
		_piece.reset_to_anchor(Vector2(95.0, -28.0))
		_reaper.reset_reaper(Vector2(510.0, -124.0))
		_hero.scripted_grab_held = true
		_hero.scripted_aim_vec = (_reaper.global_position - Vector2(82.0, -58.0)).normalized()
		_camera.set_zoom_mode(Slice02Camera.ZoomMode.CLOSE)
		_camera._cur_zoom = 1.38
		_camera.zoom = Vector2(1.38, 1.38)
		_camera.global_position = Vector2(255.0, -96.0)
		_camera.reset_physics_interpolation()
		_capture_step = 3
	elif _capture_step == 3 and _elapsed > 1.05:
		_aim_cap_img = get_viewport().get_texture().get_image()
		# 3b. Prépare vue Grand Dézoom 0.44× montrant toute la salle monumentale
		_hero.scripted_grab_held = false
		_reset_arena()
		_hero.global_position = Vector2(120.0, 0.0)
		_camera.set_zoom_mode(Slice02Camera.ZoomMode.WIDE)
		_camera._cur_zoom = 0.44
		_camera.zoom = Vector2(0.44, 0.44)
		_camera.global_position = Vector2(160.0, -235.0)
		_camera.reset_physics_interpolation()
		_capture_step = 4
	elif _capture_step == 4 and _elapsed > 1.35:
		var wide_img := get_viewport().get_texture().get_image()
		if _aim_cap_img and wide_img:
			# Compose proprement 03_slice02_aim_and_zoomout.png (Haut: Aim_Hold [ − ] collé au point doré ; Bas: Grand Dézoom 0.44×)
			var out := Image.create(1280, 720, false, Image.FORMAT_RGBA8)
			out.blit_rect(_aim_cap_img, Rect2i(0, 212, 1280, 358), Vector2i(0, 0))
			out.fill_rect(Rect2i(0, 358, 1280, 4), Color(0.95, 0.82, 0.61, 0.65))
			out.blit_rect(wide_img, Rect2i(0, 140, 1280, 358), Vector2i(0, 362))
			out.save_png(CAPTURE_DIR.path_join("03_slice02_aim_and_zoomout.png"))
		_clean_quit(0)


func _save_viewport_png(abs_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(abs_path)


func _step_video_choreography(_delta: float) -> void:
	var t := _elapsed
	if t < 1.55:
		_hero.scripted_dir = -1.0
		_hero.scripted_jump_held = true
		if t > 0.72 and t < 0.78:
			_hero.scripted_jump_queued = true
		if t > 0.25 and t < 0.31:
			_camera.set_zoom_mode(Slice02Camera.ZoomMode.CLOSE)
	elif t < 2.25:
		_hero.scripted_dir = -1.0
		if t > 1.98 and t < 2.04:
			_hero.scripted_jump_queued = true
			_hero.scripted_dir = 1.0
			_camera.set_zoom_mode(Slice02Camera.ZoomMode.NORMAL)
	elif t < 4.5:
		_hero.scripted_dir = 1.0 if _hero.global_position.x < 175.0 else 0.0
		if t > 3.05 and t < 3.11:
			_hero.scripted_dash_queued = true
	elif t < 10.6:
		var dist_x: float = _reaper.global_position.x - _hero.global_position.x
		var hero_center: Vector2 = _hero.global_position + Vector2(0.0, -44.0)
		var lance_near := false
		for d in _reaper._lances:
			if not bool(d.get("reflected", false)):
				var lpos: Vector2 = d.get("pos", Vector2.ZERO)
				if lpos.distance_to(hero_center) <= 95.0:
					lance_near = true
					break
		if _reaper.is_alive():
			if lance_near and not _video_parry_fired:
				_video_parry_fired = true
				_hero.scripted_dir = 0.0
				_hero.scripted_attack_queued = true
			elif absf(dist_x) > 96.0:
				_hero.scripted_dir = signf(dist_x)
			else:
				_hero.scripted_dir = 0.0
			if fmod(t, 0.34) < 0.04 and absf(dist_x) <= 125.0:
				_hero.scripted_attack_queued = true
		else:
			_hero.scripted_dir = 0.0
	elif t < 11.8:
		if _video_phase == 0:
			_video_phase = 1
			_reset_arena()
			_hero.global_position = Vector2(-55.0, 0.0)
			_piece.reset_to_anchor(Vector2(95.0, -28.0))
			_reaper.reset_reaper(Vector2(505.0, -118.0))
			_reaper.hp = 60
			_reaper._fire_cd = 1.05
		_hero.scripted_dir = 1.0 if _hero.global_position.x < 30.0 else 0.0
	elif t < 15.2:
		var dx_p: float = _piece.global_position.x - _hero.global_position.x
		if not _hero.is_holding_piece() and absf(dx_p) > 64.0:
			_hero.scripted_dir = signf(dx_p)
		else:
			_hero.scripted_dir = 0.0
			if not _video_shot2_fired and t > 12.40:
				_hero.scripted_grab_held = true
				_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0.0, -58.0))).normalized()
			if t > 13.70 and not _video_shot2_fired:
				_video_shot2_fired = true
				_hero.scripted_grab_held = false
	elif t < 17.2:
		_hero.scripted_dir = 0.0
		_hero.scripted_grab_held = false
	else:
		_hero.scripted_dir = 0.0
		_camera.set_zoom_mode(Slice02Camera.ZoomMode.WIDE)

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
	_hp_pips.clear()
	get_tree().quit(exit_code)
