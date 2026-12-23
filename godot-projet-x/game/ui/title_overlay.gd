class_name TitleOverlay
extends Control

## Écran Titre sans coupure flottant directement sur le vide mathématique vivant de l'Origine (0, 0).
## Cadre Indie v3.0 mettant en valeur l'Orrery lumineux derrière « PROJET X — L'ATLAS DE L'ASTROLABE ».
## Zéro chevauchement avec l'Astrolabe ni altar_k_shift ; CONTINUER auto-sélectionné si sauvegarde présente.

signal start_new_game()
signal continue_game()
signal open_controls()
signal quit_game()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)
const COL_SLATE := Color(0.62, 0.72, 0.86, 0.82)

var _ornament_node: Control = null
var _btn_continue: Button = null
var _btn_start: Button = null
var _btn_controls: Button = null
var _btn_quit: Button = null
var _hint_label: Label = null
var _tagline_label: Label = null
var _fading_out: bool = false
var _fade_t: float = 0.0
var _pulse_t: float = 0.0
var _active: bool = true
var _has_save: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	_ornament_node = Control.new()
	_ornament_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ornament_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ornament_node.draw.connect(_draw_title_ornaments)
	add_child(_ornament_node)

	var header := VBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 0
	header.offset_right = 0
	header.offset_top = 20
	header.offset_bottom = 152
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 3)
	add_child(header)

	var title := Label.new()
	title.text = "P R O J E T   X"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_TITLE)
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", COL_WHITE)
	header.add_child(title)

	var rule_spacer := Control.new()
	rule_spacer.custom_minimum_size = Vector2(0, 12)
	rule_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(rule_spacer)

	var sub := Label.new()
	sub.text = "L'ATLAS DE L'ASTROLABE   ·   LE THÉORÈME BRISÉ"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_TITLE)
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", COL_GOLD)
	header.add_child(sub)

	_tagline_label = Label.new()
	_tagline_label.text = "Six Axiomes déchirent le Vide — seul l'Inconnu peut rétablir X = 0"
	_tagline_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tagline_label.add_theme_font_override("font", FONT_TITLE)
	_tagline_label.add_theme_font_size_override("font_size", 12)
	_tagline_label.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.78))
	header.add_child(_tagline_label)

	# Bandeau de menu inférieur sobre (dégagé de l'Orrery central et au-dessus de toute zone basse)
	var menu_panel := PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	menu_panel.offset_left = -360
	menu_panel.offset_right = 360
	menu_panel.offset_top = -124
	menu_panel.offset_bottom = -74
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.012, 0.016, 0.032, 0.72)
	msb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.32)
	msb.border_width_top = 1
	msb.border_width_bottom = 1
	msb.set_corner_radius_all(4)
	msb.content_margin_left = 18
	msb.content_margin_right = 18
	msb.content_margin_top = 4
	msb.content_margin_bottom = 4
	menu_panel.add_theme_stylebox_override("panel", msb)
	add_child(menu_panel)

	var menu := HBoxContainer.new()
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 26)
	menu_panel.add_child(menu)

	_btn_continue = _make_button("CONTINUER")
	_btn_continue.pressed.connect(func() -> void: continue_game.emit())
	menu.add_child(_btn_continue)

	_btn_start = _make_button("NOUVELLE PARTIE")
	_btn_start.pressed.connect(func() -> void: start_new_game.emit())
	menu.add_child(_btn_start)

	_btn_controls = _make_button("CONTRÔLES")
	_btn_controls.pressed.connect(func() -> void: open_controls.emit())
	menu.add_child(_btn_controls)

	_btn_quit = _make_button("QUITTER")
	_btn_quit.pressed.connect(func() -> void: quit_game.emit())
	menu.add_child(_btn_quit)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_left = 0
	_hint_label.offset_right = 0
	_hint_label.offset_top = -54
	_hint_label.offset_bottom = -30
	_hint_label.text = "Appuyez sur NOUVELLE PARTIE ou bougez pour éveiller l'Atlas  ( Q / D · Stick G )"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", FONT_TITLE)
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.76))
	add_child(_hint_label)


func _draw_title_ornaments() -> void:
	var sz: Vector2 = _ornament_node.size
	if sz.x < 100.0 or sz.y < 100.0:
		return
	var cx: float = sz.x * 0.5
	var ry: float = 98.0
	var hw: float = 216.0
	var phi_x: float = hw / 1.6180339

	# Filet d'or effilé sous PROJET X avec repères au nombre d'or et losange central
	_ornament_node.draw_line(Vector2(cx - hw, ry), Vector2(cx - 10.0, ry), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.36), 1.0, true)
	_ornament_node.draw_line(Vector2(cx + 10.0, ry), Vector2(cx + hw, ry), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.36), 1.0, true)
	_ornament_node.draw_line(Vector2(cx - phi_x, ry), Vector2(cx - 10.0, ry), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 1.2, true)
	_ornament_node.draw_line(Vector2(cx + 10.0, ry), Vector2(cx + phi_x, ry), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 1.2, true)
	# Graduations φ
	for sx in [-1.0, 1.0]:
		var gx: float = cx + sx * phi_x
		_ornament_node.draw_line(Vector2(gx, ry - 3.0), Vector2(gx, ry + 3.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.65), 1.1, true)
		var ex: float = cx + sx * hw
		_ornament_node.draw_circle(Vector2(ex, ry), 1.6, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.50))
	# Losange doré central
	var d_poly := PackedVector2Array([
		Vector2(cx, ry - 4.2), Vector2(cx + 4.2, ry),
		Vector2(cx, ry + 4.2), Vector2(cx - 4.2, ry),
	])
	_ornament_node.draw_colored_polygon(d_poly, COL_GOLD)

	# 4 discrets repères d'angles d'astrolabe aux coins de l'écran (gravure fine sans cadre)
	var m: float = 24.0
	var arm: float = 14.0
	var tick_col := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.24)
	var dot_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.42)
	var corners := [
		[Vector2(m, m), Vector2(1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(sz.x - m, m), Vector2(-1.0, 0.0), Vector2(0.0, 1.0)],
		[Vector2(m, sz.y - m), Vector2(1.0, 0.0), Vector2(0.0, -1.0)],
		[Vector2(sz.x - m, sz.y - m), Vector2(-1.0, 0.0), Vector2(0.0, -1.0)],
	]
	for c in corners:
		var p: Vector2 = c[0]
		var dx: Vector2 = c[1]
		var dy: Vector2 = c[2]
		_ornament_node.draw_line(p, p + dx * arm, tick_col, 1.0, true)
		_ornament_node.draw_line(p, p + dy * arm, tick_col, 1.0, true)
		_ornament_node.draw_circle(p, 1.6, dot_col)


func _make_button(lbl: String) -> Button:
	var b := Button.new()
	b.text = lbl
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_TITLE)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", COL_SLATE)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.add_theme_color_override("font_focus_color", COL_WHITE)
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 12
	empty.content_margin_right = 12
	empty.content_margin_top = 5
	empty.content_margin_bottom = 5
	var focus_sb := StyleBoxFlat.new()
	focus_sb.bg_color = Color(0.06, 0.09, 0.16, 0.48)
	focus_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.85)
	focus_sb.border_width_bottom = 2
	focus_sb.border_width_top = 1
	focus_sb.corner_radius_top_left = 2
	focus_sb.corner_radius_top_right = 2
	focus_sb.content_margin_left = 12
	focus_sb.content_margin_right = 12
	focus_sb.content_margin_top = 5
	focus_sb.content_margin_bottom = 5
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", focus_sb)
	b.add_theme_stylebox_override("focus", focus_sb)
	b.add_theme_stylebox_override("pressed", focus_sb)
	return b


func show_title(has_save: bool) -> void:
	_active = true
	_has_save = has_save
	_fading_out = false
	_fade_t = 0.0
	_pulse_t = 0.0
	visible = true
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _ornament_node:
		_ornament_node.queue_redraw()
	if _btn_start:
		_btn_start.text = "NOUVELLE PARTIE"
	if _hint_label:
		_hint_label.text = (
			"Appuyez sur CONTINUER ou bougez pour reprendre  ( Q / D · Stick G )"
			if has_save else
			"Appuyez sur NOUVELLE PARTIE ou bougez pour éveiller l'Atlas  ( Q / D · Stick G )"
		)
	if _btn_continue:
		_btn_continue.visible = has_save
		if has_save:
			_btn_continue.grab_focus()
		elif _btn_start:
			_btn_start.grab_focus()


func begin_fade_out() -> void:
	if not _active or _fading_out:
		return
	_fading_out = true
	_fade_t = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func step_title(delta: float) -> void:
	if _fading_out:
		_fade_t += delta
		var u: float = clampf(_fade_t / 0.55, 0.0, 1.0)
		modulate.a = 1.0 - u * u
		if u >= 1.0:
			_fading_out = false
			_active = false
			visible = false
	elif _active and _hint_label:
		_pulse_t += delta
		_hint_label.modulate.a = 0.64 + 0.24 * sin(_pulse_t * 2.1)
