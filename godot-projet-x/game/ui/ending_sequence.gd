class_name EndingSequence
extends Control

## Séquence de fin silencieuse après résolution de L'Hyper-Souverain.
## Toutes les lignes ambre-rouge se résolvent en or champagne, avec variante Or & Turquoise
## célébrant la Maîtrise 100 % (5/5 Sceaux + ★ Topologie + 12/12 Théorèmes).

signal continue_free_explore()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.68, 0.78, 0.90, 0.88)
const COL_TOPO := Color(0.490, 0.910, 0.847, 0.98)

var active: bool = false
var _timer: float = 0.0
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

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -410
	panel.offset_right = 410
	panel.offset_top = -328
	panel.offset_bottom = -34
	_panel_sb = StyleBoxFlat.new()
	_panel_sb.bg_color = Color(0.011, 0.015, 0.030, 0.84)
	_panel_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45)
	_panel_sb.set_border_width_all(1)
	_panel_sb.set_corner_radius_all(18)
	_panel_sb.shadow_color = Color(0.010, 0.014, 0.028, 0.78)
	_panel_sb.shadow_size = 36
	_panel_sb.content_margin_left = 26
	_panel_sb.content_margin_right = 26
	_panel_sb.content_margin_top = 18
	_panel_sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", _panel_sb)
	add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)

	_emblem_draw = Control.new()
	_emblem_draw.custom_minimum_size = Vector2(220, 56)
	_emblem_draw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_emblem_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem_draw.draw.connect(_draw_finale_emblem)
	box.add_child(_emblem_draw)

	var t := Label.new()
	t.text = "X  =  0"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_override("font", FONT_TITLE)
	t.add_theme_font_size_override("font_size", 46)
	t.add_theme_color_override("font_color", COL_GOLD)
	box.add_child(t)

	var sub := Label.new()
	sub.text = "L'INCONNU ÉTAIT LE POINT D'ÉQUILIBRE DE L'ATLAS"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_TITLE)
	sub.add_theme_font_size_override("font_size", 15)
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
	_btn.text = "Continuer l'exploration libre"
	_btn.flat = true
	_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_btn.add_theme_font_override("font", FONT_TITLE)
	_btn.add_theme_font_size_override("font_size", 17)
	_btn.add_theme_color_override("font_color", COL_GOLD)
	_btn.add_theme_color_override("font_hover_color", COL_WHITE)
	var b_empty := StyleBoxEmpty.new()
	b_empty.content_margin_left = 14; b_empty.content_margin_right = 14
	b_empty.content_margin_top = 4; b_empty.content_margin_bottom = 4
	var b_hov := StyleBoxFlat.new()
	b_hov.bg_color = Color(0.08, 0.12, 0.20, 0.52)
	b_hov.border_color = COL_GOLD
	b_hov.border_width_bottom = 1
	b_hov.content_margin_left = 14; b_hov.content_margin_right = 14
	b_hov.content_margin_top = 4; b_hov.content_margin_bottom = 4
	_btn.add_theme_stylebox_override("normal", b_empty)
	_btn.add_theme_stylebox_override("hover", b_hov)
	_btn.add_theme_stylebox_override("focus", b_hov)
	_btn.pressed.connect(func() -> void:
		active = false
		visible = false
		continue_free_explore.emit()
	)
	box.add_child(_btn)


func _draw_finale_emblem() -> void:
	var sz: Vector2 = _emblem_draw.size
	var c := Vector2(sz.x * 0.5, sz.y * 0.5)
	var r: float = 19.0
	var primary: Color = COL_GOLD
	var aura_col: Color = COL_TOPO if _topo_done else COL_GOLD

	# Filets horizontaux encadrant l'emblème
	_emblem_draw.draw_line(Vector2(6.0, c.y), Vector2(c.x - 36.0, c.y), Color(aura_col.r, aura_col.g, aura_col.b, 0.35), 1.0, true)
	_emblem_draw.draw_line(Vector2(c.x + 36.0, c.y), Vector2(sz.x - 6.0, c.y), Color(aura_col.r, aura_col.g, aura_col.b, 0.35), 1.0, true)

	# Couronne extérieure des 12 Théorèmes + Orbe Topologique Turquoise
	if _topo_done:
		_emblem_draw.draw_arc(c, r + 7.0, 0.0, TAU, 36, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.78), 1.3, true)
	if _shards_got > 0:
		for i in range(mini(12, _shards_got)):
			var a: float = -PI * 0.5 + float(i) * TAU / 12.0
			var p := c + Vector2(cos(a), sin(a)) * (r + 7.0)
			_emblem_draw.draw_circle(p, 1.8, COL_TOPO if (_is_100 and (i % 2 == 1)) else COL_GOLD)

	# Pentagone des 5 Sceaux résolus en or champagne
	var pts: Array[Vector2] = []
	for i in range(5):
		var a: float = -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	for i in range(5):
		_emblem_draw.draw_line(pts[i], pts[(i + 1) % 5], Color(primary.r, primary.g, primary.b, 0.78), 1.3, true)
		if i < _seals_broken:
			_emblem_draw.draw_line(c, pts[i], Color(primary.r, primary.g, primary.b, 0.40), 1.0, true)
			_emblem_draw.draw_circle(pts[i], 3.0, primary)
		else:
			_emblem_draw.draw_arc(pts[i], 2.5, 0.0, TAU, 10, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.45), 1.0, true)

	# Noyau d'équilibre central
	var core_r: float = 4.5
	var dpoly := PackedVector2Array([
		c + Vector2(0.0, -core_r), c + Vector2(core_r, 0.0),
		c + Vector2(0.0, core_r), c + Vector2(-core_r, 0.0),
	])
	_emblem_draw.draw_colored_polygon(dpoly, COL_TOPO if _is_100 else COL_GOLD)
	_emblem_draw.draw_circle(c, 1.8, COL_WHITE)


func begin_ending(gs: GameState) -> void:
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
			_panel_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.42)
	if _emblem_draw:
		_emblem_draw.queue_redraw()


func step_ending(delta: float) -> void:
	if not active:
		return
	_timer += delta
	# 0.6 s de silence + 1.25 s d'ascension vers (0, -240) et allumage doré des géodésiques avant fondu
	if _timer > 1.85:
		var u: float = clampf((_timer - 1.85) / 1.45, 0.0, 1.0)
		modulate.a = 1.0 - (1.0 - u) * (1.0 - u)


func show_immediate_for_capture() -> void:
	_timer = 4.0
	visible = true
	modulate.a = 1.0
	if _emblem_draw:
		_emblem_draw.queue_redraw()
