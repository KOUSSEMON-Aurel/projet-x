class_name HudOverlay
extends Control

## HUD progressif anti-spoil ultra-sobre v2.0 :
## - 4 à 6 losanges dorés facettés de vie + anneau circulaire de Résonance (haut-gauche)
## - Opérateur tenu + plan actif (k) + coordonnée 4D (w uniquement quand débloqué & pertinent) + zoom
## - Domaine actif + sceaux (affichés sans spoil dès qu'au moins 1 sceau ou ★ Topologie est acquis)
## - Ligne d'équilibre ultra-fine (2.2 px) en bas de l'écran UNIQUEMENT pendant un duel de Boss (zéro cadre RPG)
## - Bandeaux fluides d'Autel / Balise / Théorème / Boss Intro toujours nettoyés sans texte fantôme.

const FONT_MATH: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.58, 0.68, 0.82, 0.78)
const COL_AMBER := Color(1.00, 0.42, 0.22, 0.96)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.94)
const COL_TOPO := Color(0.490, 0.910, 0.847, 0.96)

var _hp: int = 4
var _max_hp: int = 4
var _resonance: float = 0.0
var _k_plane: int = 0
var _show_k: bool = false
var _w_value: float = 0.0
var _show_w: bool = false
var _held_symbol: String = ""
var _seals_count: int = 0
var _topo_star: bool = false
var _shards_count: int = 0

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
var _boss_intro_rule: ColorRect = null
var _boss_intro_t: float = 0.0
var _boss_intro_dur: float = 1.55

var _banner_box: PanelContainer = null
var _banner_style: StyleBoxFlat = null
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
	_domain_label.offset_left = -440
	_domain_label.offset_right = -28
	_domain_label.offset_top = 20
	_domain_label.offset_bottom = 46
	_domain_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_domain_label.add_theme_font_override("font", FONT_MATH)
	_domain_label.add_theme_font_size_override("font_size", 13)
	_domain_label.add_theme_color_override("font_color", Color.WHITE)
	_domain_label.modulate = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.78)
	add_child(_domain_label)

	_slowmo_label = Label.new()
	_slowmo_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_slowmo_label.offset_left = -220
	_slowmo_label.offset_right = -28
	_slowmo_label.offset_top = 50
	_slowmo_label.offset_bottom = 72
	_slowmo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_slowmo_label.text = "RALENTI 0.25× [F4]"
	_slowmo_label.visible = false
	_slowmo_label.add_theme_font_override("font", FONT_MATH)
	_slowmo_label.add_theme_font_size_override("font_size", 12)
	_slowmo_label.add_theme_color_override("font_color", COL_GOLD)
	add_child(_slowmo_label)

	_perf_panel = PanelContainer.new()
	_perf_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_perf_panel.offset_left = -248
	_perf_panel.offset_right = -20
	_perf_panel.offset_top = 74
	_perf_panel.offset_bottom = 164
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.016, 0.024, 0.048, 0.88)
	sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(8)
	_perf_panel.add_theme_stylebox_override("panel", sb)
	_perf_label = Label.new()
	_perf_label.add_theme_font_override("font", FONT_MATH)
	_perf_label.add_theme_font_size_override("font_size", 11)
	_perf_label.add_theme_color_override("font_color", COL_WHITE)
	_perf_panel.add_child(_perf_label)
	_perf_panel.visible = false
	add_child(_perf_panel)

	_boss_label = Label.new()
	_boss_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_boss_label.offset_left = 0
	_boss_label.offset_right = 0
	_boss_label.offset_top = -58
	_boss_label.offset_bottom = -34
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.add_theme_font_override("font", FONT_MATH)
	_boss_label.add_theme_font_size_override("font_size", 15)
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
	_hint_label.add_theme_font_override("font", FONT_MATH)
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.72))
	add_child(_hint_label)

	# Bandeau discret d'éveil d'Autel / Balise / Barrière / Théorème (bas-centre, zéro troncature)
	_banner_box = PanelContainer.new()
	_banner_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_banner_box.offset_left = -345
	_banner_box.offset_right = 345
	_banner_box.offset_top = -128
	_banner_box.offset_bottom = -60
	_banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_style = StyleBoxFlat.new()
	_banner_style.bg_color = Color(0.014, 0.020, 0.042, 0.86)
	_banner_style.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.74)
	_banner_style.border_width_top = 1
	_banner_style.border_width_bottom = 1
	_banner_style.border_width_left = 2
	_banner_style.border_width_right = 2
	_banner_style.set_corner_radius_all(3)
	_banner_style.content_margin_left = 16
	_banner_style.content_margin_right = 16
	_banner_style.content_margin_top = 8
	_banner_style.content_margin_bottom = 8
	_banner_box.add_theme_stylebox_override("panel", _banner_style)
	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 3)
	_banner_title = Label.new()
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title.add_theme_font_override("font", FONT_MATH)
	_banner_title.add_theme_font_size_override("font_size", 16)
	_banner_title.add_theme_color_override("font_color", COL_GOLD)
	bvb.add_child(_banner_title)
	_banner_desc = Label.new()
	_banner_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_desc.add_theme_font_override("font", FONT_MATH)
	_banner_desc.add_theme_font_size_override("font_size", 12)
	_banner_desc.add_theme_color_override("font_color", COL_WHITE)
	bvb.add_child(_banner_desc)
	_banner_box.add_child(bvb)
	_banner_box.visible = false
	add_child(_banner_box)

	# Bannière cinématique d'entrée de Boss (haut-centre dégagé, puis glisse proprement vers la ligne d'équilibre)
	_boss_intro_box = VBoxContainer.new()
	_boss_intro_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_boss_intro_box.offset_left = 0
	_boss_intro_box.offset_right = 0
	_boss_intro_box.offset_top = 78
	_boss_intro_box.offset_bottom = 186
	_boss_intro_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_intro_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_intro_box.add_theme_constant_override("separation", 5)
	_boss_intro_title = Label.new()
	_boss_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_title.add_theme_font_override("font", FONT_MATH)
	_boss_intro_title.add_theme_font_size_override("font_size", 34)
	_boss_intro_title.add_theme_color_override("font_color", COL_WHITE)
	_boss_intro_box.add_child(_boss_intro_title)
	_boss_intro_rule = ColorRect.new()
	_boss_intro_rule.custom_minimum_size = Vector2(260, 1)
	_boss_intro_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_intro_rule.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.88)
	_boss_intro_box.add_child(_boss_intro_rule)
	_boss_intro_sub = Label.new()
	_boss_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_sub.add_theme_font_override("font", FONT_MATH)
	_boss_intro_sub.add_theme_font_size_override("font_size", 15)
	_boss_intro_sub.add_theme_color_override("font_color", COL_GOLD)
	_boss_intro_box.add_child(_boss_intro_sub)
	_boss_intro_box.visible = false
	add_child(_boss_intro_box)


func update_stats(
	hp: int, max_hp: int, res: float,
	k_p: int, show_k: bool, w_v: float, show_w: bool,
	sym: String, zoom_lbl: String, dom_lbl: String, dom_col: Color,
	seals: int, topo_done: bool = false, shards_count: int = 0
) -> void:
	var want_col := Color(dom_col.r, dom_col.g, dom_col.b, 0.84)
	var col_changed: bool = absf(want_col.r - _last_dom_col.r) + absf(want_col.g - _last_dom_col.g) + absf(want_col.b - _last_dom_col.b) > 0.015
	var vec_changed: bool = (not _hud_vec_initialized) or (hp != _hp) or (max_hp != _max_hp) or (absf(res - _resonance) > 0.25) or col_changed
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
	_topo_star = topo_done
	_shards_count = shards_count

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

	# Anti-spoil progressif : n'affiche les compteurs Sceaux / Théorèmes qu'une fois découverts
	var dom_parts := PackedStringArray()
	dom_parts.append(dom_lbl)
	if _seals_count > 0 or _topo_star:
		dom_parts.append("%d/5%s" % [_seals_count, (" ★" if _topo_star else "")])
	if _shards_count > 0:
		dom_parts.append("◆ %d/12" % _shards_count)
	var new_dom: String = "  ·  ".join(dom_parts)
	if _domain_label.text != new_dom:
		_domain_label.text = new_dom
	if col_changed:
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
			_boss_intro_box.modulate.a = 0.0
	if changed:
		_draw_node.queue_redraw()


func show_boss_intro(bname: String, subtitle: String, col: Color = COL_GOLD) -> void:
	if _boss_intro_box == null:
		return
	# Coupe proprement tout bandeau toast actif pour éviter tout chevauchement
	_banner_t = 0.0
	_banner_is_altar = false
	if _banner_box:
		_banner_box.visible = false
		_banner_box.modulate.a = 0.0

	var accent: Color = col.lerp(COL_GOLD, 0.45)
	_boss_intro_title.text = bname
	_boss_intro_sub.text = subtitle
	_boss_intro_sub.add_theme_color_override("font_color", accent)
	if _boss_intro_rule:
		_boss_intro_rule.color = Color(accent.r, accent.g, accent.b, 0.88)
	_boss_intro_dur = 1.55
	_boss_intro_t = _boss_intro_dur
	_boss_intro_box.visible = true
	_boss_intro_box.modulate.a = 0.0
	_boss_intro_box.offset_top = 78
	_boss_intro_box.offset_bottom = 186
	_boss_label.visible = false
	_hint_label.visible = false


func show_altar_banner(power_name: String, key_hint: String, desc: String, col: Color = COL_GOLD, dur: float = 4.0) -> void:
	if _banner_box == null:
		return
	var accent: Color = col.lerp(COL_GOLD, 0.42)
	_banner_title.text = "%s   [ %s ]" % [power_name, key_hint]
	_banner_title.add_theme_color_override("font_color", accent)
	if _banner_style:
		_banner_style.border_color = Color(accent.r, accent.g, accent.b, 0.78)
	_banner_desc.text = desc
	_banner_desc.visible = not desc.is_empty()
	_banner_dur = dur
	_banner_t = dur
	_banner_is_altar = true
	_banner_box.visible = true
	_banner_box.modulate.a = 0.0
	_banner_box.offset_top = -120
	_banner_box.offset_bottom = -52
	_hint_label.visible = false


func show_whisper(title: String, desc: String = "", col: Color = COL_GOLD, dur: float = 2.4) -> void:
	if _banner_box == null or (_banner_is_altar and _banner_t > 0.6):
		return
	var accent: Color = col.lerp(COL_GOLD, 0.30)
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", accent)
	if _banner_style:
		_banner_style.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	_banner_desc.text = desc
	_banner_desc.visible = not desc.is_empty()
	_banner_dur = dur
	_banner_t = dur
	_banner_is_altar = false
	_banner_box.visible = true
	_banner_box.modulate.a = 0.0
	_banner_box.offset_top = -120
	_banner_box.offset_bottom = -52
	_hint_label.visible = false


func hide_banners() -> void:
	_banner_t = 0.0
	_banner_is_altar = false
	_boss_intro_t = 0.0
	if _banner_box:
		_banner_box.visible = false
		_banner_box.modulate.a = 0.0
	if _boss_intro_box:
		_boss_intro_box.visible = false
		_boss_intro_box.modulate.a = 0.0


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
		var fi: float = clampf(elapsed / 0.24, 0.0, 1.0)
		var fo: float = clampf(_banner_t / 0.50, 0.0, 1.0)
		var ease_in: float = 1.0 - (1.0 - fi) * (1.0 - fi)
		_banner_box.modulate.a = minf(ease_in, fo)
		var y_slide: float = lerpf(8.0, 0.0, ease_in)
		_banner_box.offset_top = -128.0 + y_slide
		_banner_box.offset_bottom = -60.0 + y_slide
		if _banner_t <= 0.0:
			_banner_box.visible = false
			_banner_box.modulate.a = 0.0
			_banner_is_altar = false
	if _boss_intro_t > 0.0:
		_boss_intro_t = maxf(0.0, _boss_intro_t - delta)
		var elapsed: float = _boss_intro_dur - _boss_intro_t
		var fi: float = clampf(elapsed / 0.26, 0.0, 1.0)
		var fo: float = clampf(_boss_intro_t / 0.45, 0.0, 1.0)
		var a: float = minf(1.0 - (1.0 - fi) * (1.0 - fi), fo)
		_boss_intro_box.modulate.a = a
		var glide: float = clampf((elapsed - 1.05) / 0.50, 0.0, 1.0)
		var y_off: float = lerpf(-6.0, 0.0, fi) + lerpf(0.0, 480.0, glide * glide)
		_boss_intro_box.offset_top = 78.0 + y_off
		_boss_intro_box.offset_bottom = 186.0 + y_off
		if _boss_intro_t <= 0.35 and _boss_active:
			_boss_label.visible = true
		if _boss_intro_t <= 0.0:
			_boss_intro_box.visible = false
			_boss_intro_box.modulate.a = 0.0


func _draw_hud_vectors() -> void:
	var vp_sz: Vector2 = get_viewport_rect().size

	# 1. Losanges dorés facettés de vie (4 à 6)
	for i in range(_max_hp):
		var c := Vector2(36.0 + float(i) * 24.0, 32.0)
		var filled: bool = i < _hp
		var r: float = 8.2
		var poly := PackedVector2Array([
			c + Vector2(0.0, -r), c + Vector2(r * 0.72, 0.0),
			c + Vector2(0.0, r), c + Vector2(-r * 0.72, 0.0),
		])
		if filled:
			# Léger halo d'or puis prisme champagne & cœur ivoire
			var halo_r: float = r + 2.4
			var hpoly := PackedVector2Array([
				c + Vector2(0.0, -halo_r), c + Vector2(halo_r * 0.72, 0.0),
				c + Vector2(0.0, halo_r), c + Vector2(-halo_r * 0.72, 0.0),
			])
			_draw_node.draw_colored_polygon(hpoly, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.16))
			_draw_node.draw_colored_polygon(poly, COL_GOLD)
			var ir: float = r * 0.38
			var ipoly := PackedVector2Array([
				c + Vector2(0.0, -ir), c + Vector2(ir * 0.72, 0.0),
				c + Vector2(0.0, ir), c + Vector2(-ir * 0.72, 0.0),
			])
			_draw_node.draw_colored_polygon(ipoly, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.72))
		else:
			poly.append(poly[0])
			_draw_node.draw_polyline(poly, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42), 1.3, true)
			_draw_node.draw_circle(c, 1.3, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.30))

	# 2. Mini-anneau circulaire de Résonance à droite des PV (plein = soin H prêt !)
	var rc := Vector2(36.0 + float(_max_hp) * 24.0 + 16.0, 32.0)
	_draw_node.draw_arc(rc, 9.6, 0.0, TAU, 28, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.30), 1.3, true)
	# 4 discrets repères cardinaux
	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dv := Vector2(cos(ang), sin(ang))
		_draw_node.draw_line(rc + dv * 8.2, rc + dv * 11.0, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.34), 1.0, true)
	var u: float = clampf(_resonance / 100.0, 0.0, 1.0)
	if u > 0.01:
		var ready_heal: bool = u >= 0.999
		var rcol: Color = COL_WHITE if ready_heal else COL_GOLD
		_draw_node.draw_arc(rc, 9.6, -PI * 0.5, -PI * 0.5 + TAU * u, 28, rcol, 2.2, true)
		if ready_heal:
			_draw_node.draw_arc(rc, 13.0, 0.0, TAU, 28, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.34), 1.0, true)
			var dr: float = 3.6
			var dpoly := PackedVector2Array([
				rc + Vector2(0.0, -dr), rc + Vector2(dr, 0.0),
				rc + Vector2(0.0, dr), rc + Vector2(-dr, 0.0),
			])
			_draw_node.draw_colored_polygon(dpoly, COL_GOLD)

	# 2b. Délicat filet d'accent chromatique sous le nom du domaine (haut-droite)
	if _last_dom_col.r >= 0.0:
		var line_y: float = 46.5
		var line_r: float = vp_sz.x - 28.0
		var line_l: float = line_r - 128.0
		_draw_node.draw_line(
			Vector2(line_l, line_y), Vector2(line_r, line_y),
			Color(_last_dom_col.r, _last_dom_col.g, _last_dom_col.b, 0.34), 1.2, true
		)
		_draw_node.draw_circle(Vector2(line_r, line_y), 1.8, Color(_last_dom_col.r, _last_dom_col.g, _last_dom_col.b, 0.72))

	# 3. Ligne d'équilibre ultra-fine (2.2 px) du Boss tout en bas de l'écran (zéro cadre RPG)
	if _boss_active:
		var half_w: float = minf(368.0, vp_sz.x * 0.32)
		var cx: float = vp_sz.x * 0.5
		var y: float = vp_sz.y - 26.0
		_draw_node.draw_line(Vector2(cx - half_w, y), Vector2(cx + half_w, y), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.26), 1.4, true)
		# Repère d'équilibre central X = 0
		_draw_node.draw_line(Vector2(cx, y - 4.0), Vector2(cx, y + 4.0), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42), 1.1, true)
		var cur_hw: float = half_w * _boss_ratio
		var bar_col: Color = COL_AMBER.lerp(COL_GOLD, 0.34)
		_draw_node.draw_line(Vector2(cx - cur_hw, y), Vector2(cx + cur_hw, y), Color(bar_col.r, bar_col.g, bar_col.b, 0.18), 5.5, true)
		_draw_node.draw_line(Vector2(cx - cur_hw, y), Vector2(cx + cur_hw, y), bar_col, 2.2, true)
		for sx in [-1.0, 1.0]:
			var ep := Vector2(cx + sx * cur_hw, y)
			var tip := PackedVector2Array([
				ep + Vector2(0.0, -3.2), ep + Vector2(3.2, 0.0),
				ep + Vector2(0.0, 3.2), ep + Vector2(-3.2, 0.0),
			])
			_draw_node.draw_colored_polygon(tip, COL_GOLD)
