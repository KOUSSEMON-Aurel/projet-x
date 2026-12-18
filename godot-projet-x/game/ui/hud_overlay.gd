class_name HudOverlay
extends Control

## HUD ultra-sobre :
## - 4 à 6 losanges dorés de vie + mini-anneau circulaire de Résonance (haut-gauche)
## - Opérateur tenu + plan actif (k) + coordonnée 4D (w uniquement quand pertinent) + zoom
## - Badges discrets RALENTI 0.25× [F4] et panneau perf [F3]
## - Ligne d'équilibre ultra-fine (2 px) en bas de l'écran UNIQUEMENT pendant un duel de Boss (zéro cadre RPG)
## - Discrète légende de commandes au départ qui s'efface en fondu dès le premier mouvement (rappelable via F1).

const FONT_MATH: Font = preload("res://assets/fonts/STIXTwoText-Regular.ttf")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.58, 0.68, 0.82, 0.78)
const COL_AMBER := Color(1.00, 0.42, 0.22, 0.96)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.94)

var _hp: int = 4
var _max_hp: int = 4
var _resonance: float = 0.0
var _k_plane: int = 0
var _show_k: bool = false
var _w_value: float = 0.0
var _show_w: bool = false
var _held_symbol: String = ""
var _seals_count: int = 0

var _draw_node: Control = null
var _meta_label: Label = null
var _domain_label: Label = null
var _slowmo_label: Label = null
var _perf_panel: PanelContainer = null
var _perf_label: Label = null
var _hint_label: Label = null
var _hint_alpha: float = 1.0
var _hint_fading: bool = false
var _hint_pinned: bool = false

var _boss_active: bool = false
var _boss_name: String = ""
var _boss_ratio: float = 1.0
var _boss_label: Label = null
var _last_dom_col := Color(-1.0, -1.0, -1.0, -1.0)
var _hud_vec_initialized: bool = false

var _boss_intro_box: VBoxContainer = null
var _boss_intro_title: Label = null
var _boss_intro_sub: Label = null
var _boss_intro_t: float = 0.0
var _boss_intro_dur: float = 1.55

var _banner_box: PanelContainer = null
var _banner_title: Label = null
var _banner_desc: Label = null
var _banner_t: float = 0.0
var _banner_dur: float = 4.0
var _banner_is_altar: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_draw_node = Control.new()
	_draw_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_node.draw.connect(_draw_hud_vectors)
	add_child(_draw_node)

	_meta_label = Label.new()
	_meta_label.position = Vector2(28, 52)
	_meta_label.add_theme_font_override("font", FONT_MATH)
	_meta_label.add_theme_font_size_override("font_size", 12)
	_meta_label.add_theme_color_override("font_color", COL_SLATE)
	add_child(_meta_label)

	_domain_label = Label.new()
	_domain_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_domain_label.offset_left = -360
	_domain_label.offset_right = -28
	_domain_label.offset_top = 22
	_domain_label.offset_bottom = 48
	_domain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_domain_label.add_theme_font_override("font", FONT_MATH)
	_domain_label.add_theme_font_size_override("font_size", 13)
	_domain_label.add_theme_color_override("font_color", Color.WHITE)
	_domain_label.modulate = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.72)
	add_child(_domain_label)

	_slowmo_label = Label.new()
	_slowmo_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_slowmo_label.offset_left = -220
	_slowmo_label.offset_right = -28
	_slowmo_label.offset_top = 48
	_slowmo_label.offset_bottom = 70
	_slowmo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slowmo_label.text = "RALENTI 0.25× [F4]"
	_slowmo_label.visible = false
	_slowmo_label.add_theme_font_size_override("font_size", 12)
	_slowmo_label.add_theme_color_override("font_color", COL_GOLD)
	add_child(_slowmo_label)

	_perf_panel = PanelContainer.new()
	_perf_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_perf_panel.offset_left = -245
	_perf_panel.offset_right = -20
	_perf_panel.offset_top = 74
	_perf_panel.offset_bottom = 162
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.06, 0.86)
	sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	_perf_panel.add_theme_stylebox_override("panel", sb)
	_perf_label = Label.new()
	_perf_label.add_theme_font_size_override("font_size", 11)
	_perf_label.add_theme_color_override("font_color", COL_WHITE)
	_perf_panel.add_child(_perf_label)
	_perf_panel.visible = false
	add_child(_perf_panel)

	_boss_label = Label.new()
	_boss_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_boss_label.offset_left = 0
	_boss_label.offset_right = 0
	_boss_label.offset_top = -56
	_boss_label.offset_bottom = -34
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_override("font", FONT_MATH)
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", COL_GOLD)
	_boss_label.visible = false
	add_child(_boss_label)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_left = 20
	_hint_label.offset_right = -20
	_hint_label.offset_top = -28
	_hint_label.offset_bottom = -8
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.text = "Q/D Bouger · Espace Saut/^ · Shift Esquive · Clic G/J Frappe/Parade · Clic D/E Saisir [ − ] · V Zoom · Tab Carnet · F1 Aide"
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.72))
	add_child(_hint_label)

	# Bandeau discret d'éveil d'Autel / Balise / Barrière (bas-centre, 4 s)
	_banner_box = PanelContainer.new()
	_banner_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_banner_box.offset_left = -310; _banner_box.offset_right = 310
	_banner_box.offset_top = -124; _banner_box.offset_bottom = -58
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.015, 0.022, 0.044, 0.82)
	bsb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72)
	bsb.border_width_top = 1
	bsb.border_width_bottom = 1
	bsb.set_content_margin_all(8)
	_banner_box.add_theme_stylebox_override("panel", bsb)
	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 2)
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_override("font", FONT_MATH)
	_banner_title.add_theme_font_size_override("font_size", 17)
	_banner_title.add_theme_color_override("font_color", COL_GOLD)
	bvb.add_child(_banner_title)
	_banner_desc = Label.new()
	_banner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_desc.add_theme_font_size_override("font_size", 12)
	_banner_desc.add_theme_color_override("font_color", COL_WHITE)
	bvb.add_child(_banner_desc)
	_banner_box.add_child(bvb)
	_banner_box.visible = false
	add_child(_banner_box)

	# Bannière cinématique d'entrée de Boss (haut-centre dégagé au-dessus du Boss, puis glisse vers le bas)
	_boss_intro_box = VBoxContainer.new()
	_boss_intro_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_intro_box.offset_left = 0; _boss_intro_box.offset_right = 0
	_boss_intro_box.offset_top = 82; _boss_intro_box.offset_bottom = 186
	_boss_intro_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_intro_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_box.add_theme_constant_override("separation", 5)
	_boss_intro_title = Label.new()
	_boss_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_title.add_theme_font_override("font", FONT_MATH)
	_boss_intro_title.add_theme_font_size_override("font_size", 34)
	_boss_intro_title.add_theme_color_override("font_color", COL_WHITE)
	_boss_intro_box.add_child(_boss_intro_title)
	var brule := ColorRect.new()
	brule.custom_minimum_size = Vector2(240, 1)
	brule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	brule.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.85)
	_boss_intro_box.add_child(brule)
	_boss_intro_sub = Label.new()
	_boss_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_sub.add_theme_font_override("font", FONT_MATH)
	_boss_intro_sub.add_theme_font_size_override("font_size", 15)
	_boss_intro_sub.add_theme_color_override("font_color", COL_GOLD)
	_boss_intro_box.add_child(_boss_intro_sub)
	_boss_intro_box.visible = false
	add_child(_boss_intro_box)


func update_stats(hp: int, max_hp: int, res: float, k_p: int, show_k: bool, w_v: float, show_w: bool, sym: String, zoom_lbl: String, dom_lbl: String, dom_col: Color, seals: int) -> void:
	var vec_changed: bool = (not _hud_vec_initialized) or (hp != _hp) or (max_hp != _max_hp) or (absf(res - _resonance) > 0.25)
	_hud_vec_initialized = true
	_hp = hp
	_max_hp = max_hp
	_resonance = res
	_k_plane = k_p
	_show_k = show_k
	_w_value = w_v
	_show_w = show_w
	_held_symbol = sym
	_seals_count = seals

	var parts := PackedStringArray()
	if _show_k:
		parts.append("k = %d" % _k_plane)
	if _show_w:
		parts.append("w = %+.2f" % _w_value)
	parts.append(zoom_lbl)
	if not _held_symbol.is_empty():
		parts.append("[ %s ]" % _held_symbol)
	var new_meta: String = "  ·  ".join(parts)
	if _meta_label.text != new_meta:
		_meta_label.text = new_meta
	var new_dom: String = "%s  ·  %d/4" % [dom_lbl, _seals_count]
	if _domain_label.text != new_dom:
		_domain_label.text = new_dom
	var want_col := Color(dom_col.r, dom_col.g, dom_col.b, 0.80)
	if absf(want_col.r - _last_dom_col.r) + absf(want_col.g - _last_dom_col.g) + absf(want_col.b - _last_dom_col.b) > 0.015:
		_last_dom_col = want_col
		_domain_label.modulate = want_col
	if vec_changed:
		_draw_node.queue_redraw()


func get_meta_text() -> String:
	return _meta_label.text if _meta_label else ""


func set_boss_bar(active: bool, bname: String = "", ratio: float = 1.0) -> void:
	if not active and not _boss_active:
		return
	var nr: float = clampf(ratio, 0.0, 1.0)
	var changed: bool = (active != _boss_active) or (active and absf(nr - _boss_ratio) > 0.002)
	_boss_active = active
	_boss_name = bname
	_boss_ratio = nr
	_boss_label.visible = active and _boss_intro_t <= 0.35
	if active:
		if _boss_label.text != bname:
			_boss_label.text = bname
		_hint_label.visible = false
	else:
		_boss_intro_t = 0.0
		if _boss_intro_box:
			_boss_intro_box.visible = false
	if changed:
		_draw_node.queue_redraw()


func show_boss_intro(bname: String, subtitle: String, col: Color = COL_GOLD) -> void:
	if _boss_intro_box == null:
		return
	_boss_intro_title.text = bname
	_boss_intro_sub.text = subtitle
	_boss_intro_sub.add_theme_color_override("font_color", col.lerp(COL_GOLD, 0.55))
	_boss_intro_dur = 1.55
	_boss_intro_t = _boss_intro_dur
	_boss_intro_box.visible = true
	_boss_intro_box.modulate.a = 0.0
	_boss_intro_box.offset_top = 82
	_boss_intro_box.offset_bottom = 186
	_boss_label.visible = false
	_hint_label.visible = false


func show_altar_banner(power_name: String, key_hint: String, desc: String, col: Color = COL_GOLD, dur: float = 4.0) -> void:
	if _banner_box == null:
		return
	_banner_title.text = "%s   [ %s ]" % [power_name, key_hint]
	_banner_title.add_theme_color_override("font_color", col.lerp(COL_GOLD, 0.55))
	_banner_desc.text = desc
	_banner_desc.visible = not desc.is_empty()
	_banner_dur = dur
	_banner_t = dur
	_banner_is_altar = true
	_banner_box.visible = true
	_banner_box.modulate.a = 0.0
	_hint_label.visible = false


func show_whisper(title: String, desc: String = "", col: Color = COL_GOLD, dur: float = 2.4) -> void:
	if _banner_box == null or (_banner_is_altar and _banner_t > 0.6):
		return
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", col)
	_banner_desc.text = desc
	_banner_desc.visible = not desc.is_empty()
	_banner_dur = dur
	_banner_t = dur
	_banner_is_altar = false
	_banner_box.visible = true
	_banner_box.modulate.a = 0.0
	_hint_label.visible = false


func hide_banners() -> void:
	_banner_t = 0.0
	_boss_intro_t = 0.0
	if _banner_box:
		_banner_box.visible = false
	if _boss_intro_box:
		_boss_intro_box.visible = false


func set_debug_slowmo(active: bool) -> void:
	_slowmo_label.visible = active


func set_perf_visible(v: bool) -> void:
	_perf_panel.visible = v


func set_perf_text(txt: String) -> void:
	if _perf_panel.visible:
		_perf_label.text = txt


func trigger_hint_fade() -> void:
	if not _hint_pinned:
		_hint_fading = true


func toggle_hint_pinned() -> void:
	_hint_pinned = not _hint_pinned
	_hint_fading = false
	_hint_alpha = 1.0 if _hint_pinned else 0.0
	_hint_label.visible = _hint_alpha > 0.01
	_hint_label.modulate.a = _hint_alpha


func step_hud(delta: float) -> void:
	if _hint_fading and not _hint_pinned:
		_hint_alpha = maxf(0.0, _hint_alpha - delta * 0.45)
		_hint_label.modulate.a = _hint_alpha
		if _hint_alpha <= 0.01:
			_hint_label.visible = false
			_hint_fading = false
	if _banner_t > 0.0:
		_banner_t = maxf(0.0, _banner_t - delta)
		var elapsed: float = _banner_dur - _banner_t
		var a: float = minf(clampf(elapsed / 0.25, 0.0, 1.0), clampf(_banner_t / 0.55, 0.0, 1.0))
		_banner_box.modulate.a = a
		if _banner_t <= 0.0:
			_banner_box.visible = false
			_banner_is_altar = false
	if _boss_intro_t > 0.0:
		_boss_intro_t = maxf(0.0, _boss_intro_t - delta)
		var elapsed: float = _boss_intro_dur - _boss_intro_t
		var a: float = minf(clampf(elapsed / 0.25, 0.0, 1.0), clampf(_boss_intro_t / 0.45, 0.0, 1.0))
		_boss_intro_box.modulate.a = a
		var glide: float = clampf((elapsed - 1.05) / 0.50, 0.0, 1.0)
		var y_off: float = lerpf(0.0, 480.0, glide * glide)
		_boss_intro_box.offset_top = 82.0 + y_off
		_boss_intro_box.offset_bottom = 186.0 + y_off
		if _boss_intro_t <= 0.35 and _boss_active:
			_boss_label.visible = true
		if _boss_intro_t <= 0.0:
			_boss_intro_box.visible = false


func _draw_hud_vectors() -> void:
	# 1. Losanges dorés de vie (4 à 6)
	for i in range(_max_hp):
		var c := Vector2(36.0 + float(i) * 24.0, 32.0)
		var filled := i < _hp
		var col := COL_GOLD if filled else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.36)
		var r: float = 8.0
		var poly := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r * 0.72, 0), c + Vector2(0, r), c + Vector2(-r * 0.72, 0)])
		if filled:
			_draw_node.draw_colored_polygon(poly, col)
		else:
			poly.append(poly[0])
			_draw_node.draw_polyline(poly, col, 1.3, true)

	# 2. Mini-anneau circulaire de Résonance à droite des PV (plein = soin H prêt !)
	var rc := Vector2(36.0 + float(_max_hp) * 24.0 + 14.0, 32.0)
	_draw_node.draw_arc(rc, 9.5, 0.0, TAU, 20, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.32), 1.4, true)
	var u: float = clampf(_resonance / 100.0, 0.0, 1.0)
	if u > 0.01:
		var rcol := COL_WHITE if u >= 0.999 else COL_GOLD
		_draw_node.draw_arc(rc, 9.5, -PI * 0.5, -PI * 0.5 + TAU * u, 20, rcol, 2.2, true)
		if u >= 0.999:
			_draw_node.draw_circle(rc, 2.8, COL_GOLD)

	# 3. Ligne d'équilibre ultra-fine (2 px) du Boss tout en bas de l'écran (zéro cadre RPG)
	if _boss_active:
		var vp_sz := get_viewport_rect().size
		var half_w: float = minf(360.0, vp_sz.x * 0.32)
		var cx: float = vp_sz.x * 0.5
		var y: float = vp_sz.y - 26.0
		_draw_node.draw_line(Vector2(cx - half_w, y), Vector2(cx + half_w, y), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.28), 1.5, true)
		var cur_hw: float = half_w * _boss_ratio
		_draw_node.draw_line(Vector2(cx - cur_hw, y), Vector2(cx + cur_hw, y), COL_AMBER.lerp(COL_GOLD, 0.32), 2.2, true)
		_draw_node.draw_circle(Vector2(cx - cur_hw, y), 2.5, COL_GOLD)
		_draw_node.draw_circle(Vector2(cx + cur_hw, y), 2.5, COL_GOLD)
