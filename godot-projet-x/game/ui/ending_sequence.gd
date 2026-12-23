class_name EndingSequence
extends Control

## Séquence de fin cinématique en 3 temps après résolution de L'Hyper-Souverain (v3.0).
## - Haut 60 % habité par l'Orrery d'Origine rayonnant (sculpture Blender optionnelle + onde X = 0),
##   les 6 filaments de domaines embrasés en or/turquoise et les esprits libérés en orbite.
## - Épilogue poétique en 3 battements :
##   1. « Chaque équation a trouvé sa paix... »
##   2. « X  =  0 » (onde d'annihilation dorée)
##   3. « L'Atlas respire à nouveau. » + bilan final & « CONTINUER L'EXPLORATION ».

signal continue_free_explore()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const ORRERY_TEX_PATH := "res://game/assets/optical/sculpture_origin_orrery.png"
const ZERO_VFX_TEX_PATH := "res://game/assets/optical/vfx_annihilation_zero.png"

const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.68, 0.78, 0.90, 0.88)
const COL_TOPO := Color(0.490, 0.910, 0.847, 0.98)

const FILAMENT_SPECS := [
	{"sym": "x", "angle": PI, "col": Color(0.98, 0.56, 0.34, 0.90)},
	{"sym": "∫", "angle": -PI * 0.5, "col": Color(0.36, 0.88, 0.66, 0.90)},
	{"sym": "i", "angle": 0.0, "col": Color(0.94, 0.52, 0.76, 0.90)},
	{"sym": "w", "angle": PI * 0.5, "col": Color(0.76, 0.64, 0.96, 0.90)},
	{"sym": "φ", "angle": PI * 0.76, "col": Color(0.98, 0.74, 0.38, 0.90)},
	{"sym": "∞", "angle": -PI * 0.24, "col": Color(0.49, 0.91, 0.85, 0.95)},
]

var active: bool = false
var _timer: float = 0.0
var _stage_draw: Control = null
var _orrery_tex: Texture2D = null
var _zero_vfx_tex: Texture2D = null

var _beat1_lbl: Label = null
var _beat2_lbl: Label = null
var _beat3_lbl: Label = null
var _panel: PanelContainer = null
var _panel_sb: StyleBoxFlat = null
var _emblem_draw: Control = null
var _mastery_lbl: Label = null
var _stats_lbl: Label = null
var _btn: Button = null

var _seals_broken: int = 5
var _topo_done: bool = false
var _shards_got: int = 0
var _is_100: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	modulate.a = 0.0
	if ResourceLoader.exists(ORRERY_TEX_PATH):
		_orrery_tex = load(ORRERY_TEX_PATH) as Texture2D
	if ResourceLoader.exists(ZERO_VFX_TEX_PATH):
		_zero_vfx_tex = load(ZERO_VFX_TEX_PATH) as Texture2D

	# Toile cinématique plein écran : Orrery incandescent, 6 filaments, esprits libérés et halo X = 0
	_stage_draw = Control.new()
	_stage_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_draw.draw.connect(_draw_ending_stage)
	add_child(_stage_draw)

	# --- ÉPILOGUE EN 3 BATTEMENTS (haut-centre lumineux, zéro vide noir !) ---
	var epilogue_box := VBoxContainer.new()
	epilogue_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	epilogue_box.offset_left = 0
	epilogue_box.offset_right = 0
	epilogue_box.offset_top = 36
	epilogue_box.offset_bottom = 418
	epilogue_box.alignment = BoxContainer.ALIGNMENT_CENTER
	epilogue_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	epilogue_box.add_theme_constant_override("separation", 14)
	add_child(epilogue_box)

	_beat1_lbl = Label.new()
	_beat1_lbl.text = "« Chaque équation a trouvé sa paix... »"
	_beat1_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beat1_lbl.add_theme_font_override("font", FONT_TITLE)
	_beat1_lbl.add_theme_font_size_override("font_size", 21)
	_beat1_lbl.add_theme_color_override("font_color", Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.96))
	_beat1_lbl.add_theme_color_override("font_outline_color", Color(0.008, 0.012, 0.028, 0.90))
	_beat1_lbl.add_theme_color_override("font_shadow_color", Color(0.004, 0.008, 0.020, 0.92))
	_beat1_lbl.add_theme_constant_override("outline_size", 3)
	_beat1_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_beat1_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_beat1_lbl.modulate.a = 0.0
	epilogue_box.add_child(_beat1_lbl)

	_beat2_lbl = Label.new()
	_beat2_lbl.text = "X  =  0"
	_beat2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beat2_lbl.add_theme_font_override("font", FONT_TITLE)
	_beat2_lbl.add_theme_font_size_override("font_size", 62)
	_beat2_lbl.add_theme_color_override("font_color", COL_GOLD)
	_beat2_lbl.add_theme_color_override("font_outline_color", Color(0.008, 0.012, 0.028, 0.92))
	_beat2_lbl.add_theme_color_override("font_shadow_color", Color(0.004, 0.008, 0.020, 0.95))
	_beat2_lbl.add_theme_constant_override("outline_size", 5)
	_beat2_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_beat2_lbl.add_theme_constant_override("shadow_offset_y", 3)
	_beat2_lbl.modulate.a = 0.0
	epilogue_box.add_child(_beat2_lbl)

	_beat3_lbl = Label.new()
	_beat3_lbl.text = "L'Atlas respire à nouveau."
	_beat3_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_beat3_lbl.add_theme_font_override("font", FONT_TITLE)
	_beat3_lbl.add_theme_font_size_override("font_size", 20)
	_beat3_lbl.add_theme_color_override("font_color", COL_WHITE)
	_beat3_lbl.add_theme_color_override("font_outline_color", Color(0.008, 0.012, 0.028, 0.92))
	_beat3_lbl.add_theme_color_override("font_shadow_color", Color(0.004, 0.008, 0.020, 0.95))
	_beat3_lbl.add_theme_constant_override("outline_size", 4)
	_beat3_lbl.add_theme_constant_override("shadow_offset_x", 0)
	_beat3_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_beat3_lbl.modulate.a = 0.0
	epilogue_box.add_child(_beat3_lbl)

	# --- CARTOUCHE INFÉRIEURE SOBRE (Emblème + Bilan + Continuer l'exploration) ---
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.offset_left = -400
	_panel.offset_right = 400
	_panel.offset_top = -248
	_panel.offset_bottom = -28
	_panel.modulate.a = 0.0
	_panel_sb = StyleBoxFlat.new()
	_panel_sb.bg_color = Color(0.011, 0.015, 0.030, 0.84)
	_panel_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.48)
	_panel_sb.set_border_width_all(1)
	_panel_sb.set_corner_radius_all(14)
	_panel_sb.shadow_color = Color(0.008, 0.012, 0.024, 0.78)
	_panel_sb.shadow_size = 32
	_panel_sb.content_margin_left = 26
	_panel_sb.content_margin_right = 26
	_panel_sb.content_margin_top = 14
	_panel_sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", _panel_sb)
	add_child(_panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)

	_emblem_draw = Control.new()
	_emblem_draw.custom_minimum_size = Vector2(240, 52)
	_emblem_draw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem_draw.draw.connect(_draw_finale_emblem)
	box.add_child(_emblem_draw)

	var sub := Label.new()
	sub.text = "L'INCONNU ÉTAIT LE POINT D'ÉQUILIBRE DE L'ATLAS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_TITLE)
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", COL_WHITE)
	box.add_child(sub)

	_mastery_lbl = Label.new()
	_mastery_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mastery_lbl.add_theme_font_override("font", FONT_TITLE)
	_mastery_lbl.add_theme_font_size_override("font_size", 13)
	_mastery_lbl.add_theme_color_override("font_color", COL_TOPO)
	_mastery_lbl.visible = false
	box.add_child(_mastery_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_override("font", FONT_TITLE)
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", COL_SLATE)
	box.add_child(_stats_lbl)

	_btn = Button.new()
	_btn.text = "CONTINUER L'EXPLORATION"
	_btn.flat = true
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn.add_theme_font_override("font", FONT_TITLE)
	_btn.add_theme_font_size_override("font_size", 16)
	_btn.add_theme_color_override("font_color", COL_GOLD)
	_btn.add_theme_color_override("font_hover_color", COL_WHITE)
	_btn.add_theme_color_override("font_focus_color", COL_WHITE)
	var b_empty := StyleBoxEmpty.new()
	b_empty.content_margin_left = 16; b_empty.content_margin_right = 16
	b_empty.content_margin_top = 5; b_empty.content_margin_bottom = 5
	var b_hov := StyleBoxFlat.new()
	b_hov.bg_color = Color(0.08, 0.12, 0.20, 0.56)
	b_hov.border_color = COL_GOLD
	b_hov.border_width_bottom = 2
	b_hov.content_margin_left = 16; b_hov.content_margin_right = 16
	b_hov.content_margin_top = 5; b_hov.content_margin_bottom = 5
	_btn.add_theme_stylebox_override("normal", b_empty)
	_btn.add_theme_stylebox_override("hover", b_hov)
	_btn.add_theme_stylebox_override("focus", b_hov)
	_btn.pressed.connect(func() -> void:
		active = false
		visible = false
		continue_free_explore.emit()
	)
	box.add_child(_btn)


func _draw_ending_stage() -> void:
	var sz: Vector2 = _stage_draw.size
	if sz.x < 100.0 or sz.y < 100.0:
		return
	var cx: float = sz.x * 0.5
	var cy: float = sz.y * 0.34
	var center := Vector2(cx, cy)
	var t: float = _timer
	var bloom: float = clampf((t - 0.5) / 2.4, 0.0, 1.0)
	var ignite: float = clampf((t - 1.6) / 1.8, 0.0, 1.0)
	var primary: Color = COL_TOPO.lerp(COL_GOLD, 0.55) if _is_100 else COL_GOLD

	# Voile doux supérieur permettant au monde vivant de respirer sans zone noire morte
	_stage_draw.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.010, 0.014, 0.028, 0.48 * bloom), true)

	# 1. Sculpture optique Blender Origin Orrery (atténuée pour 100 % de contraste sous les 3 battements)
	if _orrery_tex != null:
		var breath: float = 1.0 + 0.025 * sin(t * 1.1)
		var side: float = minf(sz.x, sz.y) * 0.62 * breath
		var rect := Rect2(center - Vector2(side * 0.5, side * 0.5), Vector2(side, side))
		_stage_draw.draw_texture_rect(_orrery_tex, rect, false, Color(1.0, 0.94, 0.80, 0.25 * bloom))

	# 2. Onde optique Blender vfx_annihilation_zero au 2e battement (X = 0)
	if _zero_vfx_tex != null and ignite > 0.01:
		var pulse_z: float = 0.86 + 0.14 * sin(t * 1.6)
		var z_side: float = minf(sz.x, sz.y) * 0.54 * (0.85 + 0.18 * ignite) * pulse_z
		var z_rect := Rect2(center - Vector2(z_side * 0.5, z_side * 0.5), Vector2(z_side, z_side))
		_stage_draw.draw_texture_rect(_zero_vfx_tex, z_rect, false, Color(primary.r, primary.g, primary.b, 0.18 * ignite))

	# Discret voile sombre concentrique derrière les 3 lignes poétiques pour une lisibilité irréprochable
	_stage_draw.draw_circle(center, 128.0, Color(0.008, 0.012, 0.026, 0.42 * bloom))
	_stage_draw.draw_circle(center, 82.0, Color(0.008, 0.012, 0.026, 0.34 * bloom))

	# 3. 6 filaments lumineux des domaines convergeant vers l'Orrery d'Origine
	var ray_len: float = minf(sz.x * 0.44, 520.0)
	for i in range(FILAMENT_SPECS.size()):
		var spec: Dictionary = FILAMENT_SPECS[i]
		var ang: float = float(spec["angle"])
		var dir := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-dir.y, dir.x)
		var col_raw: Color = spec["col"] as Color
		var is_lit: bool = (i < _seals_broken) or (i == 5 and _topo_done)
		var fcol: Color = col_raw.lerp(COL_GOLD, 0.62 * ignite) if is_lit else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.26)
		var p_outer := center + dir * ray_len
		var p_ctrl := center + dir * (ray_len * 0.52) + perp * (sin(t * 0.9 + float(i) * 1.1) * 28.0)
		var prev := center + dir * 64.0
		var steps: int = 14
		var u_max: float = clampf(bloom * 1.25 - float(i) * 0.06, 0.0, 1.0)
		if u_max > 0.02:
			for s in range(1, steps + 1):
				var u: float = (float(s) / float(steps)) * u_max
				var q := (1.0 - u) * (1.0 - u) * (center + dir * 64.0) + 2.0 * (1.0 - u) * u * p_ctrl + u * u * p_outer
				var fade_edge: float = (1.0 - u * 0.72) * (0.68 if is_lit else 0.24)
				_stage_draw.draw_line(prev, q, Color(fcol.r, fcol.g, fcol.b, fade_edge * 0.30), 5.0, true)
				_stage_draw.draw_line(prev, q, Color(fcol.r, fcol.g, fcol.b, fade_edge), 1.5, true)
				prev = q

		# Orbe de l'esprit libéré gravitant autour de l'Orrery
		if is_lit and ignite > 0.05:
			var orb_a: float = ang + t * 0.32
			var orb_r: float = 138.0 + (18.0 if i == 5 else 0.0) + 6.0 * sin(t * 1.7 + float(i))
			var op := center + Vector2(cos(orb_a), sin(orb_a)) * orb_r
			var scol: Color = COL_TOPO if i == 5 else COL_GOLD
			_stage_draw.draw_circle(op, 14.0, Color(scol.r, scol.g, scol.b, 0.12 * ignite))
			_stage_draw.draw_arc(op, 11.5, 0.0, TAU, 18, Color(scol.r, scol.g, scol.b, 0.65 * ignite), 1.1, true)
			_stage_draw.draw_string(FONT_TITLE, op + Vector2(-12.0, 5.0), str(spec["sym"]), HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.92 * ignite))

	# 4. Cercles célestes d'Astrolabe & graduations tournant doucement autour de X = 0
	var r1: float = 96.0 + 4.0 * sin(t * 1.2)
	var r2: float = 168.0
	_stage_draw.draw_arc(center, r1, 0.0, TAU, 56, Color(primary.r, primary.g, primary.b, 0.42 * bloom), 1.4, true)
	_stage_draw.draw_arc(center, r2, t * 0.14, t * 0.14 + TAU * 0.82, 64, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.22 * bloom), 1.0, true)
	for k in range(12):
		var ta: float = float(k) * TAU / 12.0 + t * 0.08
		var dv := Vector2(cos(ta), sin(ta))
		var inner_l: float = r1 - 4.0 if (k % 3 == 0) else r1 - 2.0
		var outer_l: float = r1 + 6.0 if (k % 3 == 0) else r1 + 3.0
		_stage_draw.draw_line(center + dv * inner_l, center + dv * outer_l, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45 * bloom), 1.1, true)


func _draw_finale_emblem() -> void:
	var sz: Vector2 = _emblem_draw.size
	var c := Vector2(sz.x * 0.5, sz.y * 0.5)
	var r: float = 18.0
	var primary: Color = COL_GOLD
	var aura_col: Color = COL_TOPO if _topo_done else COL_GOLD

	# Filets horizontaux encadrant l'emblème
	_emblem_draw.draw_line(Vector2(6.0, c.y), Vector2(c.x - 36.0, c.y), Color(aura_col.r, aura_col.g, aura_col.b, 0.38), 1.0, true)
	_emblem_draw.draw_line(Vector2(c.x + 36.0, c.y), Vector2(sz.x - 6.0, c.y), Color(aura_col.r, aura_col.g, aura_col.b, 0.38), 1.0, true)

	# Couronne extérieure des 12 Théorèmes + Orbe Topologique Turquoise
	if _topo_done:
		_emblem_draw.draw_arc(c, r + 6.5, 0.0, TAU, 36, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.80), 1.3, true)
	if _shards_got > 0:
		for i in range(mini(12, _shards_got)):
			var a: float = -PI * 0.5 + float(i) * TAU / 12.0
			var p := c + Vector2(cos(a), sin(a)) * (r + 6.5)
			_emblem_draw.draw_circle(p, 1.8, COL_TOPO if (_is_100 and (i % 2 == 1)) else COL_GOLD)

	# Pentagone des 5 Sceaux résolus en or champagne
	var pts: Array[Vector2] = []
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in range(5):
		_emblem_draw.draw_line(pts[i], pts[(i + 1) % 5], Color(primary.r, primary.g, primary.b, 0.78), 1.3, true)
		if i < _seals_broken:
			_emblem_draw.draw_line(c, pts[i], Color(primary.r, primary.g, primary.b, 0.42), 1.0, true)
			_emblem_draw.draw_circle(pts[i], 3.0, primary)
		else:
			_emblem_draw.draw_arc(pts[i], 2.5, 0.0, TAU, 10, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.45), 1.0, true)

	# Noyau d'équilibre central
	var core_r: float = 4.4
	var dpoly := PackedVector2Array([
		c + Vector2(0.0, -core_r), c + Vector2(core_r, 0.0),
		c + Vector2(0.0, core_r), c + Vector2(-core_r, 0.0),
	])
	_emblem_draw.draw_colored_polygon(dpoly, COL_TOPO if _is_100 else COL_GOLD)
	_emblem_draw.draw_circle(c, 1.8, COL_WHITE)


func begin_ending(gs: GameState) -> void:
	if _orrery_tex == null and ResourceLoader.exists(ORRERY_TEX_PATH):
		_orrery_tex = load(ORRERY_TEX_PATH) as Texture2D
	if _zero_vfx_tex == null and ResourceLoader.exists(ZERO_VFX_TEX_PATH):
		_zero_vfx_tex = load(ZERO_VFX_TEX_PATH) as Texture2D
	active = true
	_timer = 0.0
	visible = true
	modulate.a = 0.0
	var mins: int = int(gs.play_time_sec) / 60 if gs else 0
	var secs: int = int(gs.play_time_sec) % 60 if gs else 0
	_seals_broken = gs.broken_seals.size() if gs else 0
	_topo_done = gs != null and gs.topology_mastered
	_shards_got = gs.collected_shards.size() if gs else 0
	_is_100 = gs != null and gs.is_100_percent_mastered()

	_stats_lbl.text = "Durée %02d:%02d  ·  Sceaux %d/5%s  ·  Théorèmes %d/12  ·  Parades %d" % [
		mins, secs,
		_seals_broken,
		(" + ★" if _topo_done else ""),
		_shards_got,
		gs.parry_count if gs else 0,
	]
	if _is_100:
		_mastery_lbl.text = "★   HARMONIE TOTALE  ·  5 SCEAUX, TOPOLOGIE & 12 THÉORÈMES RÉSOLUS   ★"
		_mastery_lbl.add_theme_color_override("font_color", COL_TOPO)
		_mastery_lbl.visible = true
		_stats_lbl.add_theme_color_override("font_color", COL_TOPO.lerp(COL_GOLD, 0.32))
		if _panel_sb:
			_panel_sb.border_color = Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.72)
	elif _topo_done:
		_mastery_lbl.text = "★   MAÎTRISE TOPOLOGIQUE ACCOMPLIE   ★"
		_mastery_lbl.add_theme_color_override("font_color", COL_TOPO)
		_mastery_lbl.visible = true
		_stats_lbl.add_theme_color_override("font_color", COL_SLATE)
		if _panel_sb:
			_panel_sb.border_color = Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.56)
	elif _shards_got >= 12:
		_mastery_lbl.text = "◆   LES 12 THÉORÈMES DE L'ATLAS RÉUNIS   ◆"
		_mastery_lbl.add_theme_color_override("font_color", COL_GOLD)
		_mastery_lbl.visible = true
		_stats_lbl.add_theme_color_override("font_color", COL_GOLD)
		if _panel_sb:
			_panel_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65)
	else:
		_mastery_lbl.visible = false
		_stats_lbl.add_theme_color_override("font_color", COL_SLATE)
		if _panel_sb:
			_panel_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45)

	_apply_beats_for_time(0.0)
	if _emblem_draw:
		_emblem_draw.queue_redraw()
	if _stage_draw:
		_stage_draw.queue_redraw()


func _apply_beats_for_time(t: float) -> void:
	# Enveloppe globale : 0.45 s de souffle puis révélation progressive des 3 battements poétiques
	var master_u: float = clampf((t - 0.35) / 0.90, 0.0, 1.0)
	modulate.a = 1.0 - (1.0 - master_u) * (1.0 - master_u)

	# Battement 1 (0.75 s) : « Chaque équation a trouvé sa paix... »
	var b1: float = clampf((t - 0.75) / 1.05, 0.0, 1.0)
	if _beat1_lbl:
		_beat1_lbl.modulate.a = 1.0 - (1.0 - b1) * (1.0 - b1)

	# Battement 2 (2.05 s) : « X  =  0 » incandescent
	var b2: float = clampf((t - 2.05) / 1.00, 0.0, 1.0)
	if _beat2_lbl:
		_beat2_lbl.modulate.a = 1.0 - (1.0 - b2) * (1.0 - b2)

	# Battement 3 (3.25 s) : « L'Atlas respire à nouveau. » + cartouche bilan
	var b3: float = clampf((t - 3.25) / 1.05, 0.0, 1.0)
	var ease3: float = 1.0 - (1.0 - b3) * (1.0 - b3)
	if _beat3_lbl:
		_beat3_lbl.modulate.a = ease3
	if _panel:
		_panel.modulate.a = ease3


func step_ending(delta: float) -> void:
	if not active:
		return
	_timer += delta
	_apply_beats_for_time(_timer)
	if _stage_draw:
		_stage_draw.queue_redraw()


func show_immediate_for_capture() -> void:
	_timer = 5.5
	visible = true
	_apply_beats_for_time(_timer)
	modulate.a = 1.0
	if _emblem_draw:
		_emblem_draw.queue_redraw()
	if _stage_draw:
		_stage_draw.queue_redraw()
