class_name EndingSequence
extends Control

## Séquence de fin silencieuse après résolution de L'Hyper-Souverain.
## Toutes les lignes ambre-rouge se résolvent en or champagne, puis statistiques sobres & retour libre.

signal continue_free_explore()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoText-Regular.ttf")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.68, 0.78, 0.90, 0.85)

var active: bool = false
var _timer: float = 0.0
var _stats_lbl: Label = null
var _btn: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	modulate.a = 0.0
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -380; panel.offset_right = 380
	panel.offset_top = -262; panel.offset_bottom = -38
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.012, 0.016, 0.031, 0.80)
	sb.set_border_width_all(0)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0.012, 0.016, 0.031, 0.72)
	sb.shadow_size = 38
	sb.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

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
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", COL_WHITE)
	box.add_child(sub)

	_stats_lbl = Label.new()
	_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stats_lbl.add_theme_font_size_override("font_size", 14)
	_stats_lbl.add_theme_color_override("font_color", COL_SLATE)
	box.add_child(_stats_lbl)

	_btn = Button.new()
	_btn.text = "Continuer l'exploration libre"
	_btn.flat = true
	_btn.add_theme_font_override("font", FONT_TITLE)
	_btn.add_theme_font_size_override("font_size", 18)
	_btn.add_theme_color_override("font_color", COL_GOLD)
	_btn.add_theme_color_override("font_hover_color", COL_WHITE)
	_btn.pressed.connect(func() -> void:
		active = false
		visible = false
		continue_free_explore.emit()
	)
	box.add_child(_btn)


func begin_ending(gs: GameState) -> void:
	active = true
	_timer = 0.0
	visible = true
	modulate.a = 0.0
	var mins: int = int(gs.play_time_sec) / 60 if gs else 0
	var secs: int = int(gs.play_time_sec) % 60 if gs else 0
	_stats_lbl.text = "Durée %02d:%02d  ·  Sceaux %d/4  ·  Superpositions %d/4  ·  Parades %d" % [
		mins, secs,
		gs.broken_seals.size() if gs else 0,
		gs.activated_superpositions.size() if gs else 0,
		gs.parry_count if gs else 0,
	]


func step_ending(delta: float) -> void:
	if not active:
		return
	_timer += delta
	# 0.6 s de silence + 1.25 s d'ascension vers (0, -240) et allumage doré des géodésiques avant fondu
	if _timer > 1.85:
		modulate.a = clampf((_timer - 1.85) / 1.45, 0.0, 1.0)


func show_immediate_for_capture() -> void:
	_timer = 4.0
	visible = true
	modulate.a = 1.0
