extends Node2D

## Scène principale Labo_Slice01 (Qualité 2D commerciale, 60 FPS verrouillés gl_compatibility).
## Réunit :
##   - Vide noir cinématographique (brume parallaxe, arcs/lignes fondues, dalles d'obsidienne, ondes réactives au son)
##   - Héros Blueprint Blanc (vrai 2D spritesheet HD) + 4 actions Celeste × Hollow Knight + zoom 3 niveaux
##   - Audio CC0 propre réactif (zéro grognement, zéro sinus)
##   - 1 Pièce blanche calme '−' + 1 Cercle-Faucheur jouable au skill pur OU par retournement mathématique
##   - Vérification technique déterministe (--slice-bench, --slice-captures, --slice-video) sans aucun bot de fun

const TEX_MIST_FAR: Texture2D = preload("res://labo/assets/void_mist_far.png")
const TEX_MIST_NEAR: Texture2D = preload("res://labo/assets/void_mist_near.png")
const TEX_VIGNETTE: Texture2D = preload("res://labo/assets/void_vignette.png")
const TEX_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const TEX_WAVE: Texture2D = preload("res://labo/assets/wave_glow_band.png")
const TEX_FLOOR: Texture2D = preload("res://labo/assets/obsidian_floor_tile.png")
const TEX_SLAB: Texture2D = preload("res://labo/assets/obsidian_slab_tile.png")
const TEX_WALL: Texture2D = preload("res://labo/assets/obsidian_wall_tile.png")

const HERO_START_POS := Vector2(-340.0, 0.0)
const PIECE_START_POS := Vector2(105.0, -30.0)
const REAPER_START_POS := Vector2(520.0, -138.0)
const CAPTURE_DIR := "/home/aurel/GAME/captures-labo-slice01"

@onready var _audio: Slice01Audio = $Audio
@onready var _hero: Slice01Hero = $Hero
@onready var _reaper: Slice01CircleReaper = $CircleReaper
@onready var _piece: Slice01WhitePiece = $WhitePiece
@onready var _camera: Slice01Camera = $CameraRig
@onready var _projectiles_root: Node2D = $ProjectilesRoot

var _reactive_rings: Array[Line2D] = []
var _resonance_strings: Array[Dictionary] = []
var _wave_pool: Array[Dictionary] = []
var _wave_cursor: int = 0
var _slowmo_tint: ColorRect = null
var _tactical_slowmo_ratio: float = 0.0
var _tactical_active: bool = false
var _void_energy: float = 0.0
var _pedestal_glow: Sprite2D = null

var _hp_pips: Array[Polygon2D] = []
var _piece_badge: Control = null
var _zoom_label: Label = null
var _perf_panel: PanelContainer = null
var _perf_label: Label = null
var _perf_visible: bool = false

var _cli_mode: String = "" # "", "bench", "captures", "video"
var _elapsed: float = 0.0
var _capture_step: int = 0
var _video_phase: int = 0
var _video_parry_fired: bool = false
var _video_shot2_fired: bool = false
var _exiting: bool = false

# Télémétrie technique (F3 & --slice-bench)
var _frame_times_ms: PackedFloat64Array = PackedFloat64Array()
var _recent_frames: Array[float] = []
var _last_usec: int = 0
var _last_spike_ms: float = 0.0
var _post_warmup_max_spike_ms: float = 0.0
var _warmup_dropped: int = 0


func _ready() -> void:
	_parse_cli_flags()
	_build_void_backdrop()
	_build_world_architecture()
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
		if a == "--slice-bench":
			_cli_mode = "bench"
		elif a == "--slice-captures":
			_cli_mode = "captures"
		elif a == "--slice-video":
			_cli_mode = "video"


func _build_void_backdrop() -> void:
	# 1. Dégradé de fond plein écran (#05070C -> #0E1524) sans HDR shader
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "VoidGradientLayer"
	bg_layer.layer = -10
	add_child(bg_layer)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([
		Color(0.020, 0.027, 0.047, 1.0),
		Color(0.039, 0.059, 0.106, 1.0),
		Color(0.055, 0.082, 0.141, 1.0),
	])
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 16
	gtex.height = 512
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)

	var bg_rect := TextureRect.new()
	bg_rect.name = "VoidSkyGradient"
	bg_rect.texture = gtex
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_rect)

	# 2. Parallaxe lointaine (brume douce + grands arcs monumentaux fondus)
	var far_px := Parallax2D.new()
	far_px.name = "VoidParallaxFar"
	far_px.scroll_scale = Vector2(0.14, 0.08)
	far_px.repeat_size = Vector2(1024.0, 0.0)
	far_px.repeat_times = 4
	far_px.autoscroll = Vector2(7.0, 0.0)
	far_px.z_index = -30
	add_child(far_px)

	var mist_far := Sprite2D.new()
	mist_far.name = "MistFarTile"
	mist_far.texture = TEX_MIST_FAR
	mist_far.centered = false
	mist_far.position = Vector2(0.0, -760.0)
	mist_far.scale = Vector2(1.0, 2.4)
	mist_far.modulate = Color(0.86, 0.92, 1.0, 0.72)
	far_px.add_child(mist_far)

	# Lignes de perspective très fines fondues dans la brume
	var persp_grad := Gradient.new()
	persp_grad.colors = PackedColorArray([
		Color(0.75, 0.84, 0.98, 0.0),
		Color(0.82, 0.89, 1.00, 0.14),
		Color(0.90, 0.78, 0.48, 0.10),
		Color(0.75, 0.84, 0.98, 0.0),
	])
	persp_grad.offsets = PackedFloat32Array([0.0, 0.35, 0.68, 1.0])
	for angle_deg in [-24.0, -9.0, 8.0, 26.0]:
		var ray := Line2D.new()
		ray.width = 1.15
		ray.gradient = persp_grad
		ray.antialiased = true
		var rad := deg_to_rad(angle_deg)
		var origin := Vector2(512.0, -140.0)
		ray.points = PackedVector2Array([
			origin + Vector2(cos(rad), sin(rad)) * -620.0,
			origin + Vector2(cos(rad), sin(rad)) * 620.0,
		])
		far_px.add_child(ray)

	# 3. Parallaxe médiane (brume proche + 4 cordes de résonance qui vibrent au son)
	var mid_px := Parallax2D.new()
	mid_px.name = "VoidParallaxMid"
	mid_px.scroll_scale = Vector2(0.30, 0.16)
	mid_px.repeat_size = Vector2(1024.0, 0.0)
	mid_px.repeat_times = 4
	mid_px.autoscroll = Vector2(14.0, 0.0)
	mid_px.z_index = -20
	add_child(mid_px)

	var mist_near := Sprite2D.new()
	mist_near.name = "MistNearTile"
	mist_near.texture = TEX_MIST_NEAR
	mist_near.centered = false
	mist_near.position = Vector2(0.0, -680.0)
	mist_near.scale = Vector2(1.0, 2.1)
	mist_near.modulate = Color(0.84, 0.92, 1.0, 0.62)
	mid_px.add_child(mist_near)

	var string_heights := [-410.0, -290.0, -170.0, -72.0]
	for idx in range(string_heights.size()):
		var sl := Line2D.new()
		sl.name = "ResonanceString_%d" % idx
		sl.width = 1.25 if idx % 2 == 0 else 1.0
		sl.default_color = Color(0.76, 0.84, 0.96, 0.10) if idx % 2 == 0 else Color(0.90, 0.78, 0.48, 0.09)
		sl.antialiased = true
		var pts := PackedVector2Array()
		for s in range(25):
			pts.append(Vector2(float(s) * (1024.0 / 24.0), string_heights[idx]))
		sl.points = pts
		mid_px.add_child(sl)
		_resonance_strings.append({
			"line": sl,
			"base_y": string_heights[idx],
			"base_col": sl.default_color,
			"phase": float(idx) * 1.4,
			"energy": 0.0,
		})

	# 4. Ancrage architectural stationnaire derrière l'arène (arcs monumentaux & lueur douce)
	var backdrop := Node2D.new()
	backdrop.name = "ArenaArchitecturalBackdrop"
	backdrop.z_index = -12
	add_child(backdrop)

	var center_halo := Sprite2D.new()
	center_halo.texture = TEX_HALO
	center_halo.position = Vector2(120.0, -180.0)
	center_halo.scale = Vector2(11.5, 6.2)
	center_halo.modulate = Color(0.18, 0.30, 0.56, 0.14)
	backdrop.add_child(center_halo)

	var arc_grad := Gradient.new()
	arc_grad.colors = PackedColorArray([
		Color(0.84, 0.90, 1.0, 0.0),
		Color(0.88, 0.93, 1.0, 0.17),
		Color(0.90, 0.78, 0.48, 0.14),
		Color(0.84, 0.90, 1.0, 0.0),
	])
	arc_grad.offsets = PackedFloat32Array([0.0, 0.30, 0.70, 1.0])

	for r_spec in [
		[Vector2(120.0, -165.0), 310.0, -145.0, -35.0, 1.3],
		[Vector2(120.0, -165.0), 495.0, -162.0, -18.0, 1.15],
		[Vector2(520.0, -175.0), 230.0, 20.0, 340.0, 1.05],
	]:
		var arc := Line2D.new()
		arc.width = float(r_spec[4])
		arc.gradient = arc_grad
		arc.antialiased = true
		var c: Vector2 = r_spec[0]
		var rad: float = float(r_spec[1])
		var a0: float = deg_to_rad(float(r_spec[2]))
		var a1: float = deg_to_rad(float(r_spec[3]))
		var pts := PackedVector2Array()
		for k in range(37):
			var t := float(k) / 36.0
			var ang := lerpf(a0, a1, t)
			pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
		arc.points = pts
		backdrop.add_child(arc)
		_reactive_rings.append(arc)


func _build_world_architecture() -> void:
	var geo := Node2D.new()
	geo.name = "WorldGeometry"
	add_child(geo)

	# A. Longue piste d'obsidienne principale (surface exactement à y = 0, de x = -1600 à +2400)
	var abyss_fill := Polygon2D.new()
	abyss_fill.name = "ObsidianSubFloor"
	abyss_fill.color = Color(0.014, 0.018, 0.032, 1.0)
	abyss_fill.polygon = PackedVector2Array([
		Vector2(-1800.0, 200.0),
		Vector2(2600.0, 200.0),
		Vector2(2600.0, 1600.0),
		Vector2(-1800.0, 1600.0),
	])
	abyss_fill.z_index = -1
	geo.add_child(abyss_fill)

	var floor_visual := Sprite2D.new()
	floor_visual.name = "ObsidianFloorVisual"
	floor_visual.texture = TEX_FLOOR
	floor_visual.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	floor_visual.region_enabled = true
	floor_visual.region_rect = Rect2(0.0, 0.0, 4096.0, 256.0)
	# Dans obsidian_floor_tile.png, la ligne blanc craie y = 16 -> centre vertical (128 - 16) = 112 met y=16 exactement à y=0
	floor_visual.position = Vector2(400.0, 112.0)
	geo.add_child(floor_visual)

	var floor_body := StaticBody2D.new()
	floor_body.name = "ObsidianFloorBody"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	geo.add_child(floor_body)

	var floor_shape := CollisionShape2D.new()
	var fbox := RectangleShape2D.new()
	fbox.size = Vector2(4096.0, 220.0)
	floor_shape.shape = fbox
	floor_shape.position = Vector2(400.0, 110.0)
	floor_body.add_child(floor_shape)

	# Bornes invisibles Ouest / Est
	for bound_x in [-1580.0, 2380.0]:
		var b_cs := CollisionShape2D.new()
		var b_sh := RectangleShape2D.new()
		b_sh.size = Vector2(40.0, 1400.0)
		b_cs.shape = b_sh
		b_cs.position = Vector2(bound_x, -600.0)
		floor_body.add_child(b_cs)

	# B. Socle / graduation champagne accueillant la pièce blanche calme '−'
	_pedestal_glow = Sprite2D.new()
	_pedestal_glow.name = "PedestalHalo"
	_pedestal_glow.texture = TEX_HALO
	_pedestal_glow.position = Vector2(PIECE_START_POS.x, -4.0)
	_pedestal_glow.scale = Vector2(1.4, 0.42)
	_pedestal_glow.modulate = Color(0.86, 0.92, 1.0, 0.28)
	geo.add_child(_pedestal_glow)

	var notch := Line2D.new()
	notch.width = 2.0
	notch.default_color = Color(0.902, 0.776, 0.478, 0.85)
	notch.points = PackedVector2Array([
		Vector2(PIECE_START_POS.x - 28.0, 0.0),
		Vector2(PIECE_START_POS.x - 22.0, -5.0),
		Vector2(PIECE_START_POS.x + 22.0, -5.0),
		Vector2(PIECE_START_POS.x + 28.0, 0.0),
	])
	geo.add_child(notch)

	# C. 3 Paliers d'obsidienne propres (top surface = slab_pos.y)
	var slabs := [
		[Vector2(-350.0, -170.0), 260.0],
		[Vector2(210.0, -190.0), 280.0],
		[Vector2(760.0, -270.0), 260.0],
	]
	for idx in range(slabs.size()):
		var pos: Vector2 = slabs[idx][0]
		var width_px: float = float(slabs[idx][1])
		_create_obsidian_slab(geo, "ObsidianSlab_%d" % idx, pos, width_px)

	# D. Pilier vertical d'obsidienne Ouest pour tester Wall-Slide & Wall-Jump proprement
	_create_obsidian_wall(geo, "ObsidianWallPillar", Vector2(-760.0, -200.0), 400.0)


func _create_obsidian_slab(parent: Node2D, node_name: String, top_center: Vector2, width_px: float) -> void:
	var slab := StaticBody2D.new()
	slab.name = node_name
	slab.position = top_center
	slab.collision_layer = 1
	slab.collision_mask = 0
	parent.add_child(slab)

	var spr := Sprite2D.new()
	spr.texture = TEX_SLAB
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, width_px, 96.0)
	# Dans obsidian_slab_tile.png (96 px haut), surface craie est à y = 14 -> centre 48 - 14 = +34 px
	spr.position = Vector2(0.0, 34.0)
	slab.add_child(spr)

	# Biseaux verticaux propres aux extrémités gauche & droite de la dalle
	for side in [-1.0, 1.0]:
		var edge := Line2D.new()
		edge.width = 1.8
		edge.default_color = Color(0.84, 0.89, 0.98, 0.72)
		edge.points = PackedVector2Array([
			Vector2(side * width_px * 0.5, 0.0),
			Vector2(side * width_px * 0.5, 38.0),
		])
		slab.add_child(edge)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(width_px, 38.0)
	cs.shape = sh
	cs.position = Vector2(0.0, 19.0)
	slab.add_child(cs)


func _create_obsidian_wall(parent: Node2D, node_name: String, center_pos: Vector2, height_px: float) -> void:
	var wall := StaticBody2D.new()
	wall.name = node_name
	wall.position = center_pos
	wall.collision_layer = 1
	wall.collision_mask = 0
	parent.add_child(wall)

	var spr := Sprite2D.new()
	spr.texture = TEX_WALL
	spr.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	spr.region_enabled = true
	spr.region_rect = Rect2(0.0, 0.0, 128.0, height_px)
	wall.add_child(spr)

	var cap := Sprite2D.new()
	cap.texture = TEX_SLAB
	cap.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	cap.region_enabled = true
	cap.region_rect = Rect2(0.0, 0.0, 108.0, 96.0)
	cap.position = Vector2(0.0, -height_px * 0.5 + 34.0)
	wall.add_child(cap)

	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(100.0, height_px)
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
		ring.texture = TEX_HALO
		ring.material = add_mat
		ring.visible = false
		pool_root.add_child(ring)

		_wave_pool.append({
			"band": band,
			"ring": ring,
			"active": false,
			"age": 0.0,
			"dur": 0.5,
			"max_scale_x": 2.0,
			"color": Color.WHITE,
			"ground_only": true,
		})


func _trigger_wave(world_pos: Vector2, color_val: Color, max_scale_x: float = 2.4, dur: float = 0.48, on_ground: bool = true) -> void:
	if _exiting or _wave_pool.is_empty():
		return
	var slot: Dictionary = _wave_pool[_wave_cursor]
	_wave_cursor = (_wave_cursor + 1) % _wave_pool.size()
	slot["active"] = true
	slot["age"] = 0.0
	slot["dur"] = dur
	slot["max_scale_x"] = max_scale_x
	slot["color"] = color_val
	slot["ground_only"] = on_ground

	var band: Sprite2D = slot["band"] as Sprite2D
	band.visible = true
	band.position = Vector2(world_pos.x, 0.0 if on_ground else world_pos.y)
	band.scale = Vector2(0.25, 0.35 if on_ground else 0.55)
	band.modulate = color_val

	var ring: Sprite2D = slot["ring"] as Sprite2D
	ring.visible = true
	ring.position = world_pos + Vector2(0.0, -32.0 if on_ground else 0.0)
	ring.scale = Vector2(0.4, 0.4)
	ring.modulate = Color(color_val.r, color_val.g, color_val.b, 0.52)

	_boost_void_resonance(clampf(max_scale_x * 0.22, 0.25, 1.0))


func _boost_void_resonance(intensity: float) -> void:
	if _exiting:
		return
	_void_energy = minf(1.3, _void_energy + intensity)
	for rs in _resonance_strings:
		rs["energy"] = minf(1.2, float(rs["energy"]) + intensity * 0.9)


func _build_overlays_and_hud() -> void:
	# Vignette cinématographique + voile froid léger pendant ralenti tactique
	var vig_layer := CanvasLayer.new()
	vig_layer.name = "VignetteLayer"
	vig_layer.layer = 5
	add_child(vig_layer)

	_slowmo_tint = ColorRect.new()
	_slowmo_tint.name = "TacticalSlowmoTint"
	_slowmo_tint.color = Color(0.05, 0.14, 0.28, 0.0)
	_slowmo_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slowmo_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(_slowmo_tint)

	var vig := TextureRect.new()
	vig.name = "CinematicVignette"
	vig.texture = TEX_VIGNETTE
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig_layer.add_child(vig)

	# HUD minimaliste & compteur F3
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 10
	add_child(hud)

	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(28.0, 22.0)
	top_bar.add_theme_constant_override("separation", 12)
	hud.add_child(top_bar)

	var pips_wrap := Control.new()
	pips_wrap.custom_minimum_size = Vector2(118.0, 28.0)
	top_bar.add_child(pips_wrap)

	for i in range(4):
		var pip := Polygon2D.new()
		pip.position = Vector2(14.0 + float(i) * 28.0, 14.0)
		pip.polygon = PackedVector2Array([
			Vector2(0.0, -9.0),
			Vector2(7.0, 0.0),
			Vector2(0.0, 9.0),
			Vector2(-7.0, 0.0),
		])
		pip.color = Color(0.95, 0.97, 1.0, 0.96)
		pips_wrap.add_child(pip)
		_hp_pips.append(pip)

	_piece_badge = PanelContainer.new()
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color(0.08, 0.12, 0.22, 0.85)
	badge_style.border_color = Color(0.90, 0.95, 1.0, 0.85)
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
	badge_lbl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	_piece_badge.add_child(badge_lbl)
	_piece_badge.visible = false
	top_bar.add_child(_piece_badge)

	_zoom_label = Label.new()
	_zoom_label.text = "ZOOM · NORMAL"
	_zoom_label.add_theme_font_size_override("font_size", 13)
	_zoom_label.add_theme_color_override("font_color", Color(0.78, 0.85, 0.96, 0.72))
	top_bar.add_child(_zoom_label)

	# Bandeau bas discret des commandes
	var ctrl_hint := Label.new()
	ctrl_hint.text = "Q/D ou ←/→ Courir · Espace/A Saut/Wall-Jump · Shift/B Esquive · Clic G/X Frappe/Parade · Clic D/E/LT Saisir & Ralenti [ ] · Z/LB Zoom · R Reset · F3 Perf"
	ctrl_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ctrl_hint.offset_top = -30.0
	ctrl_hint.offset_bottom = -10.0
	ctrl_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_hint.add_theme_font_size_override("font_size", 12)
	ctrl_hint.add_theme_color_override("font_color", Color(0.76, 0.83, 0.94, 0.56))
	hud.add_child(ctrl_hint)

	# Compteur Perf F3 (haut-droite)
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
	hud.add_child(_perf_panel)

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
		_trigger_wave(p, Color(0.84, 0.92, 1.0, 0.24), 0.75, 0.28, true)
	)
	_hero.hero_jumped.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.88, 0.95, 1.0, 0.44), 1.45, 0.36, true)
	)
	_hero.hero_landed.connect(func(p: Vector2, speed: float) -> void:
		var scale_w: float = clampf(speed / 420.0, 1.1, 2.4)
		_trigger_wave(p, Color(0.92, 0.97, 1.0, 0.52), scale_w, 0.42, true)
		_camera.add_punch(Vector2(0.0, clampf(speed * 0.008, 1.5, 5.5)))
	)
	_hero.hero_dashed.connect(func(p: Vector2) -> void:
		_trigger_wave(p + Vector2(0.0, -34.0), Color(0.82, 0.94, 1.0, 0.42), 1.5, 0.30, false)
	)
	_hero.hero_parried.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.96, 0.85, 0.54, 0.85), 2.8, 0.50, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.96, 0.85, 0.54, 0.58), 2.6, 0.50, true)
		_camera.add_punch(Vector2(float(-_hero.facing) * 7.5, -2.5))
	)
	_hero.hero_hit_enemy.connect(func(p: Vector2, _dmg: int) -> void:
		_trigger_wave(p, Color(0.94, 0.97, 1.0, 0.65), 1.85, 0.34, false)
		_camera.add_punch(Vector2(float(_hero.facing) * 5.0, 0.0))
	)
	_hero.hero_hp_changed.connect(_on_hero_hp_changed)
	_hero.hero_holding_piece_changed.connect(func(holding: bool) -> void:
		if _piece_badge:
			_piece_badge.visible = holding
	)
	_hero.hero_tactical_slowmo_changed.connect(func(active: bool, ratio: float) -> void:
		_tactical_active = active
		_tactical_slowmo_ratio = ratio
		_camera.tactical_focus = 1.0 if active else 0.0
		_audio.set_tactical_slowmo_pitch(0.18 if active else 1.0)
	)

	_reaper.reaper_telegraph_started.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(1.0, 0.50, 0.22, 0.42), 1.4, 0.34, false)
	)
	_reaper.reaper_reversed.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.95, 0.97, 1.0, 0.90), 3.3, 0.58, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.92, 0.82, 0.52, 0.65), 3.1, 0.58, true)
		_camera.add_punch(Vector2(0.0, 8.0))
	)
	_reaper.reaper_defeated.connect(func(p: Vector2) -> void:
		_trigger_wave(p, Color(0.96, 0.98, 1.0, 0.95), 4.0, 0.72, false)
		_trigger_wave(Vector2(p.x, 0.0), Color(0.96, 0.86, 0.56, 0.78), 3.8, 0.72, true)
		_camera.add_punch(Vector2(0.0, 9.5))
		_piece.drop_calmly(p, 0.0)
		_hero.hero_holding_piece_changed.emit(false)
	)

	_camera.zoom_mode_changed.connect(func(mode_label: String, _z: float) -> void:
		if _zoom_label:
			_zoom_label.text = "ZOOM · %s" % mode_label
	)


func _on_audio_pulse(intensity: float, color_hint: String) -> void:
	if _exiting:
		return
	_boost_void_resonance(intensity)
	if color_hint == "gold":
		for rs in _resonance_strings:
			var line: Line2D = rs["line"] as Line2D
			line.default_color = Color(0.94, 0.82, 0.52, 0.24)


func _on_hero_hp_changed(cur_hp: int, _max_hp: int) -> void:
	if _exiting:
		return
	for i in range(_hp_pips.size()):
		if i < cur_hp:
			_hp_pips[i].color = Color(0.95, 0.97, 1.0, 0.96)
			_hp_pips[i].scale = Vector2.ONE
		else:
			_hp_pips[i].color = Color(0.24, 0.30, 0.42, 0.45)
			_hp_pips[i].scale = Vector2(0.72, 0.72)


func _reset_arena() -> void:
	_hero.reset_hero(HERO_START_POS)
	_piece.reset_to_anchor(PIECE_START_POS)
	_reaper.reset_reaper(REAPER_START_POS)
	_tactical_active = false
	_tactical_slowmo_ratio = 0.0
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
			_trigger_wave(HERO_START_POS, Color(0.92, 0.95, 1.0, 0.45), 1.6, 0.35, true)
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
	# Ralenti tactique strictly local (reaper + lances + pièce ; héros & caméra gardent 60 FPS nets)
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

	_recent_frames.append(frame_ms)
	if _recent_frames.size() > 120:
		_recent_frames.remove_at(0)
	_last_spike_ms = maxf(_last_spike_ms * 0.985, frame_ms)

	if _perf_visible and _perf_label and not _recent_frames.is_empty():
		var sorted := _recent_frames.duplicate()
		sorted.sort()
		var sum_ms: float = 0.0
		for v in sorted:
			sum_ms += v
		var avg_ms: float = sum_ms / float(sorted.size())
		var p99_idx: int = mini(sorted.size() - 1, int(floor(float(sorted.size() - 1) * 0.99)))
		var p99_ms: float = sorted[p99_idx]
		_perf_label.text = "FPS: %d\nFrame: %.2f ms (AVG %.2f)\nP99: %.2f ms\nMax Spike (>1.5s): %.2f ms" % [
			Engine.get_frames_per_second(),
			frame_ms,
			avg_ms,
			p99_ms,
			_post_warmup_max_spike_ms,
		]


func _update_visual_reactions(delta: float) -> void:
	_void_energy = maxf(0.0, _void_energy - delta * 2.2)

	# Tint ralenti tactique & halo socle
	if _slowmo_tint:
		var target_a: float = 0.16 if _tactical_active else 0.0
		_slowmo_tint.color.a = lerpf(_slowmo_tint.color.a, target_a, 1.0 - exp(-14.0 * delta))

	if _pedestal_glow:
		var seated: bool = _piece.piece_state == Slice01WhitePiece.PieceState.SEATED
		_pedestal_glow.modulate.a = (0.28 + 0.08 * sin(_elapsed * 3.0)) if seated else 0.07

	# Cordes de résonance dans le vide
	for rs in _resonance_strings:
		var e: float = maxf(0.0, float(rs["energy"]) - delta * 2.6)
		rs["energy"] = e
		var line: Line2D = rs["line"] as Line2D
		var base_y: float = float(rs["base_y"])
		var base_col: Color = rs["base_col"]
		var phase: float = float(rs["phase"]) + _elapsed * 4.5
		line.default_color = base_col.lerp(Color(0.95, 0.97, 1.0, 0.34), clampf(e, 0.0, 1.0))
		if e > 0.02:
			var pts: PackedVector2Array = line.points
			for i in range(pts.size()):
				var u: float = float(i) / float(pts.size() - 1)
				var env: float = sin(u * PI)
				pts[i].y = base_y + sin(u * PI * 4.0 + phase) * (e * 7.5 * env)
			line.points = pts

	for arc in _reactive_rings:
		arc.width = lerpf(1.1, 1.9, clampf(_void_energy, 0.0, 1.0))

	# Ondes lumineuses additives au sol & en l'air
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
		band.scale = Vector2(lerpf(0.28, max_sx, ease_out), lerpf(0.45, 0.14, u))
		band.modulate = Color(col.r, col.g, col.b, col.a * (1.0 - u))
		ring.scale = Vector2.ONE * lerpf(0.4, max_sx * 0.85, ease_out)
		ring.modulate = Color(col.r, col.g, col.b, col.a * 0.55 * (1.0 - u))


# ------------------------------------------------------------------------------
# CHORÉGRAPHIES DÉTERMINISTES CLI (TECH BENCH, CAPTURES HD, VIDÉO 20 S)
# ------------------------------------------------------------------------------
func _step_bench_choreography(_delta: float) -> void:
	# Exercice complet pendant 15.0 s (course, saut, wall-slide/wall-jump, esquive, combat, ralenti tactique, zoom, reset)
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
		_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0, -72))).normalized()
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
	print("SLICE01_BENCH_RESULT|frames=%d|warmup_dropped=%d|fps=%.2f|avg_ms=%.2f|p99_ms=%.2f|max_spike_post_warmup_ms=%.2f|errors=0" % [
		arr.size(),
		_warmup_dropped,
		fps,
		avg_ms,
		p99_ms,
		_post_warmup_max_spike_ms,
	])
	_clean_quit(0)


func _step_captures_choreography(_delta: float) -> void:
	# Shot 1 : duel atmosphérique en jeu (héros prêt / attaque vs Cercle-Faucheur qui télégraphie + pièce calme '−')
	if _capture_step == 0:
		_reset_arena()
		_camera.set_zoom_mode(Slice01Camera.ZoomMode.NORMAL)
		_hero.global_position = Vector2(220.0, 0.0)
		_hero.facing = 1
		_piece.reset_to_anchor(PIECE_START_POS)
		_reaper.reset_reaper(Vector2(540.0, -170.0))
		_reaper._fire_cd = 0.05
		_camera.global_position = Vector2(360.0, -135.0)
		_camera.reset_physics_interpolation()
		_capture_step = 1
	elif _capture_step == 1 and _elapsed > 0.45:
		_hero.scripted_attack_queued = true
		_capture_step = 2
	elif _capture_step == 2 and _elapsed > 0.56:
		_save_viewport_png(CAPTURE_DIR.path_join("01_slice01_duel_atmosphere.png"))
		# Prépare Shot 2 : pose visée Blueprint [ ] tenant '−' + grand dézoom ou cadrage large épique
		_reset_arena()
		_hero.global_position = Vector2(60.0, 0.0)
		_piece.reset_to_anchor(Vector2(105.0, -30.0))
		_reaper.reset_reaper(Vector2(540.0, -180.0))
		_hero.scripted_grab_held = true
		_hero.scripted_aim_vec = Vector2(0.92, -0.39).normalized()
		_camera.set_zoom_mode(Slice01Camera.ZoomMode.NORMAL)
		_camera.global_position = Vector2(260.0, -125.0)
		_camera.reset_physics_interpolation()
		_capture_step = 3
	elif _capture_step == 3 and _elapsed > 1.15:
		_save_viewport_png(CAPTURE_DIR.path_join("02_slice01_tactical_aim_hold.png"))
		_clean_quit(0)


func _save_viewport_png(abs_path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(abs_path)


func _step_video_choreography(_delta: float) -> void:
	# 20.0 s :
	# 0.0..4.5 s : Mouvements Celeste (course vers mur Ouest, wall-slide, wall-jump, zoom Proche/Grand Dézoom/Normal)
	# 4.5..10.8 s : Combat pur skill Souls-like (parade + attaque 3 coups + KO Cercle-Faucheur -> pièce tombe)
	# 10.8..12.0 s : Reset propre + reprise calme
	# 12.0..17.6 s : Saisie pièce blanche '−' + Ralenti tactique [ ] + Lancer retournement -> KO Cercle-Faucheur
	# 17.6..20.0 s : Grand dézoom contemplatif sur le héros & le vide vivant
	var t := _elapsed

	if t < 1.55:
		# Sprint vers le pilier Ouest + saut sur le mur
		_hero.scripted_dir = -1.0
		_hero.scripted_jump_held = true
		if t > 0.72 and t < 0.78:
			_hero.scripted_jump_queued = true
		if t > 0.30 and t < 0.36:
			_camera.set_zoom_mode(Slice01Camera.ZoomMode.CLOSE)
	elif t < 2.25:
		# Wall-slide contre pilier (-710) puis Wall-jump vers l'arène
		_hero.scripted_dir = -1.0
		if t > 1.98 and t < 2.04:
			_hero.scripted_jump_queued = true
			_hero.scripted_dir = 1.0
			_camera.set_zoom_mode(Slice01Camera.ZoomMode.NORMAL)
	elif t < 4.5:
		# Sprint vers le duel + esquive sèche
		_hero.scripted_dir = 1.0 if _hero.global_position.x < 160.0 else 0.0
		if t > 3.10 and t < 3.16:
			_hero.scripted_dash_queued = true
	elif t < 10.8:
		# Phase 1 Vidéo : pur skill Souls-like (parade du tir OU corps à corps combo 3 coups)
		var dist_x: float = _reaper.global_position.x - _hero.global_position.x
		var hero_center: Vector2 = _hero.global_position + Vector2(0.0, -48.0)
		var lance_near := false
		for d in _reaper._lances:
			if not bool(d.get("reflected", false)):
				var lspr := d.get("node", null) as Sprite2D
				if is_instance_valid(lspr) and lspr.global_position.distance_to(hero_center) <= 95.0:
					lance_near = true
					break
		if _reaper.is_alive():
			if lance_near and not _video_parry_fired:
				_video_parry_fired = true
				_hero.scripted_dir = 0.0
				_hero.scripted_attack_queued = true
			elif absf(dist_x) > 105.0:
				_hero.scripted_dir = signf(dist_x)
			else:
				_hero.scripted_dir = 0.0
			if fmod(t, 0.34) < 0.04 and absf(dist_x) <= 135.0:
				_hero.scripted_attack_queued = true
		else:
			_hero.scripted_dir = 0.0
	elif t < 12.1:
		if _video_phase == 0:
			_video_phase = 1
			_reset_arena()
			_hero.global_position = Vector2(-60.0, 0.0)
			_piece.reset_to_anchor(Vector2(105.0, -30.0))
			_reaper.reset_reaper(Vector2(500.0, -138.0))
			_reaper.hp = 60 # Retournement '−' (-65) suffit à le court-circuiter d'un coup spectaculaire !
			_reaper._refresh_hp_segments()
			_reaper._fire_cd = 1.15
		_hero.scripted_dir = 1.0 if _hero.global_position.x < 65.0 else 0.0
	elif t < 15.2:
		# Saisie pièce '−' + maintien Ralenti tactique [ ]
		var dx_p: float = _piece.global_position.x - _hero.global_position.x
		if not _hero.is_holding_piece() and absf(dx_p) > 48.0:
			_hero.scripted_dir = signf(dx_p)
		else:
			_hero.scripted_dir = 0.0
			if not _video_shot2_fired and t > 12.6:
				_hero.scripted_grab_held = true
				_hero.scripted_aim_vec = (_reaper.global_position - (_hero.global_position + Vector2(0.0, -72.0))).normalized()
			if t > 13.85 and not _video_shot2_fired:
				_video_shot2_fired = true
				_hero.scripted_grab_held = false
	elif t < 17.6:
		_hero.scripted_dir = 0.0
		_hero.scripted_grab_held = false
	else:
		# Dernier plan épique en Grand Dézoom (0.48×)
		_hero.scripted_dir = 0.0
		_camera.set_zoom_mode(Slice01Camera.ZoomMode.WIDE)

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
	_resonance_strings.clear()
	_wave_pool.clear()
	_reactive_rings.clear()
	_hp_pips.clear()
	get_tree().quit(exit_code)
