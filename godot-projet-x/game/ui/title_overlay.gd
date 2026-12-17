class_name TitleOverlay
extends Control

## Écran Titre sans coupure flottant directement sur le vide vivant de l'Origine (0, 0).
## Transition en fondu 0.55 s vers le contrôle immédiat (cliquer COMMENCER ou simplement bouger Q/D).

signal start_new_game()
signal continue_game()
signal open_controls()
signal quit_game()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoText-Regular.ttf")
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)
const COL_SLATE := Color(0.62, 0.72, 0.86, 0.82)

var _btn_continue: Button = null
var _btn_start: Button = null
var _btn_controls: Button = null
var _btn_quit: Button = null
var _fading_out: bool = false
var _fade_t: float = 0.0
var _active: bool = true


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var header := VBoxContainer.new()
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 0
	header.offset_right = 0
	header.offset_top = 34
	header.offset_bottom = 164
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 6)
	add_child(header)

	var title := Label.new()
	title.text = "P R O J E T   X"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", FONT_TITLE)
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", COL_WHITE)
	header.add_child(title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(220, 1)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.68)
	header.add_child(rule)

	var sub := Label.new()
	sub.text = "L'ATLAS DE L'ASTROLABE"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", FONT_TITLE)
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", COL_GOLD)
	header.add_child(sub)

	var menu := HBoxContainer.new()
	menu.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	menu.offset_left = 0
	menu.offset_right = 0
	menu.offset_top = -126
	menu.offset_bottom = -78
	menu.alignment = BoxContainer.ALIGNMENT_CENTER
	menu.add_theme_constant_override("separation", 30)
	add_child(menu)

	_btn_continue = _make_button("CONTINUER")
	_btn_continue.pressed.connect(func() -> void: continue_game.emit())
	menu.add_child(_btn_continue)

	_btn_start = _make_button("COMMENCER")
	_btn_start.pressed.connect(func() -> void: start_new_game.emit())
	menu.add_child(_btn_start)

	_btn_controls = _make_button("CONTRÔLES")
	_btn_controls.pressed.connect(func() -> void: open_controls.emit())
	menu.add_child(_btn_controls)

	_btn_quit = _make_button("QUITTER")
	_btn_quit.pressed.connect(func() -> void: quit_game.emit())
	menu.add_child(_btn_quit)

	var hint := Label.new()
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 0
	hint.offset_right = 0
	hint.offset_top = -56
	hint.offset_bottom = -32
	hint.text = "Appuyez sur COMMENCER ou bougez (Q / D / Stick G)"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.58))
	add_child(hint)


func _make_button(lbl: String) -> Button:
	var b := Button.new()
	b.text = lbl
	b.flat = true
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", FONT_TITLE)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", COL_SLATE)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.add_theme_color_override("font_focus_color", COL_WHITE)
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	var empty := StyleBoxEmpty.new()
	var focus_sb := StyleBoxFlat.new()
	focus_sb.bg_color = Color(0.08, 0.11, 0.18, 0.42)
	focus_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78)
	focus_sb.border_width_bottom = 1
	focus_sb.content_margin_left = 10
	focus_sb.content_margin_right = 10
	focus_sb.content_margin_top = 4
	focus_sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", empty)
	b.add_theme_stylebox_override("hover", focus_sb)
	b.add_theme_stylebox_override("focus", focus_sb)
	b.add_theme_stylebox_override("pressed", focus_sb)
	return b


func show_title(has_save: bool) -> void:
	_active = true
	_fading_out = false
	_fade_t = 0.0
	visible = true
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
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
