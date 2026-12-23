class_name PauseAndCarnet
extends Control

## Menu Pause + Contrôles 4 touches & Axiome Contextuel + Carnet de Terrain vectoriel (Tab) v3.0 :
## - I. VUE DE L'ATLAS : carte cartographique 7 domaines ((-6000,-2200)..(6200,2000)), halos de domaines,
##   géodésiques, 10 balises cliquables avec survol interactif, médaillon 5+1 Sceaux, 12 Fragments.
## - II. LOIS & POUVOIRS : guide anti-spoil des lois du repère local + Axiome Contextuel.
## - III. THÉORÈMES (X/12) : barre des 4 paliers (3/6/9/12) + grille 2 colonnes 6×2 sans aucun débordement.
## - IV. CHRONIQUE : chapitres du Théorème Brisé, Axiomes libérés, rencontres du Rival e & épigraphes.

signal resume_requested()
signal return_origin_requested()
signal volume_changed(vol: float)
signal free_mode_toggled(enabled: bool)
signal fullscreen_toggled()
signal fast_travel_requested(beacon_id: String, pos: Vector2, k: int)
signal open_labo_requested()
signal quit_requested()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const COL_BG := Color(0.014, 0.019, 0.038, 0.92)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.58, 0.68, 0.82, 0.86)
const COL_AMBER := Color(1.00, 0.42, 0.22, 0.96)
const COL_TOPO := Color(0.490, 0.910, 0.847, 0.96)

var game_state: GameState = null
var math_field: MathField = null
var manifest_ref: Dictionary = {}
var hero_pos: Vector2 = Vector2.ZERO

var mode: String = "" # "", "pause", "carnet", "controls"
var _carnet_tab: int = 0 # 0 = Atlas, 1 = Lois & Pouvoirs, 2 = Théorèmes, 3 = Chronique

var _pause_box: Control = null
var _controls_box: Control = null
var _carnet_box: Control = null
var _atlas_map: Control = null
var _laws_label: RichTextLabel = null
var _theorems_box: VBoxContainer = null
var _tier_bar: HBoxContainer = null
var _theorems_grid: GridContainer = null
var _chronicle_box: HBoxContainer = null
var _chronicle_left: VBoxContainer = null
var _chronicle_right: VBoxContainer = null
var _tab_btns: Array[Button] = []
var _theorems_btn: Button = null
var _chronicle_btn: Button = null
var _vol_label: Label = null
var _vol_slider: HSlider = null
var _free_mode_btn: Button = null
var _fullscreen_btn: Button = null
var _beacon_hit_spots: Array[Dictionary] = []
var _hovered_beacon_id: String = ""
var _hovered_beacon_label: String = ""
var _hovered_beacon_pos: Vector2 = Vector2.ZERO
var _tab_active_sb: StyleBoxFlat = null
var _tab_hover_sb: StyleBoxFlat = null
var _tab_normal_sb: StyleBoxEmpty = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_init_tab_styles()
	_build_ui()


func _init_tab_styles() -> void:
	_tab_normal_sb = StyleBoxEmpty.new()
	_tab_normal_sb.content_margin_left = 12
	_tab_normal_sb.content_margin_right = 12
	_tab_normal_sb.content_margin_top = 5
	_tab_normal_sb.content_margin_bottom = 5

	_tab_hover_sb = StyleBoxFlat.new()
	_tab_hover_sb.bg_color = Color(0.08, 0.12, 0.20, 0.55)
	_tab_hover_sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.68)
	_tab_hover_sb.border_width_bottom = 1
	_tab_hover_sb.content_margin_left = 12
	_tab_hover_sb.content_margin_right = 12
	_tab_hover_sb.content_margin_top = 5
	_tab_hover_sb.content_margin_bottom = 5

	_tab_active_sb = StyleBoxFlat.new()
	_tab_active_sb.bg_color = Color(0.11, 0.14, 0.22, 0.68)
	_tab_active_sb.border_color = COL_GOLD
	_tab_active_sb.border_width_bottom = 2
	_tab_active_sb.content_margin_left = 12
	_tab_active_sb.content_margin_right = 12
	_tab_active_sb.content_margin_top = 5
	_tab_active_sb.content_margin_bottom = 5


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	# --- 1. PAUSE ---
	_pause_box = VBoxContainer.new()
	_pause_box.set_anchors_preset(Control.PRESET_CENTER)
	_pause_box.offset_left = -230; _pause_box.offset_right = 230
	_pause_box.offset_top = -235; _pause_box.offset_bottom = 235
	_pause_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_box.add_theme_constant_override("separation", 11)
	add_child(_pause_box)

	var pt := Label.new()
	pt.text = "P A U S E"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_override("font", FONT_TITLE)
	pt.add_theme_font_size_override("font_size", 32)
	pt.add_theme_color_override("font_color", COL_GOLD)
	_pause_box.add_child(pt)

	var prule := ColorRect.new()
	prule.custom_minimum_size = Vector2(160, 1)
	prule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	prule.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55)
	_pause_box.add_child(prule)

	_add_btn(_pause_box, "Reprendre", func() -> void: resume_requested.emit())
	_add_btn(_pause_box, "Carnet & Atlas  [Tab]", func() -> void: open_mode("carnet", hero_pos))
	_add_btn(_pause_box, "Contrôles", func() -> void: open_mode("controls", hero_pos))
	_add_btn(_pause_box, "Retour à l'Origine (point sûr)", func() -> void: return_origin_requested.emit())
	_free_mode_btn = _add_btn(_pause_box, "Mode Libre (Tout débloqué) : OFF", func() -> void:
		if game_state:
			var nv: bool = not game_state.free_mode_unlocked
			free_mode_toggled.emit(nv)
			_sync_free_mode_btn()
	)
	_fullscreen_btn = _add_btn(_pause_box, "Plein Écran [F11]", func() -> void:
		fullscreen_toggled.emit()
		sync_fullscreen_btn()
	)

	var vrow := HBoxContainer.new()
	vrow.alignment = BoxContainer.ALIGNMENT_CENTER
	vrow.add_theme_constant_override("separation", 12)
	_vol_label = Label.new()
	_vol_label.text = "Volume 85 %"
	_vol_label.custom_minimum_size = Vector2(108, 22)
	_vol_label.add_theme_font_override("font", FONT_TITLE)
	_vol_label.add_theme_font_size_override("font_size", 14)
	_vol_label.add_theme_color_override("font_color", COL_SLATE)
	vrow.add_child(_vol_label)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0; _vol_slider.max_value = 100.0; _vol_slider.step = 5.0; _vol_slider.value = 85.0
	_vol_slider.custom_minimum_size = Vector2(155, 22)
	_vol_slider.value_changed.connect(func(v: float) -> void:
		_vol_label.text = "Volume %d %%" % int(v)
		volume_changed.emit(v / 100.0)
	)
	vrow.add_child(_vol_slider)
	_pause_box.add_child(vrow)

	_add_btn(_pause_box, "Mode Labo_Slice02 (témoin)", func() -> void: open_labo_requested.emit())
	_add_btn(_pause_box, "Quitter", func() -> void: quit_requested.emit())

	# --- 2. CONTRÔLES (4 Actions de Base + Axiome Contextuel + Manette complète) ---
	_controls_box = VBoxContainer.new()
	_controls_box.set_anchors_preset(Control.PRESET_CENTER)
	_controls_box.offset_left = -430; _controls_box.offset_right = 430
	_controls_box.offset_top = -286; _controls_box.offset_bottom = 286
	_controls_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_controls_box.add_theme_constant_override("separation", 10)
	add_child(_controls_box)

	var ct := Label.new()
	ct.text = "C O N T R Ô L E S   ( AZERTY · QWERTY · MANETTE )"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_font_override("font", FONT_TITLE)
	ct.add_theme_font_size_override("font_size", 21)
	ct.add_theme_color_override("font_color", COL_GOLD)
	_controls_box.add_child(ct)

	var csub := Label.new()
	csub.text = "4 touches de base + [ R / Clic Molette / RB ] Axiome Contextuel — prise en main immédiate"
	csub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	csub.add_theme_font_override("font", FONT_TITLE)
	csub.add_theme_font_size_override("font_size", 12)
	csub.add_theme_color_override("font_color", COL_SLATE)
	_controls_box.add_child(csub)

	var cgrid := GridContainer.new()
	cgrid.columns = 3
	cgrid.add_theme_constant_override("h_separation", 28)
	cgrid.add_theme_constant_override("v_separation", 6)
	cgrid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var rows := [
		["CŒUR DU JEU (ESSENTIEL)", "CLAVIER / SOURIS", "MANETTE", true],
		["Déplacement & Visée", "Q / D  (A / D)  ·  Z / S  ·  Souris", "Stick G / D-Pad", false],
		["Saut / Double-Saut ^", "Espace  (S + Espace descendre)", "A (Croix)", false],
		["Esquive (i-frames)", "Shift", "B (Rond)", false],
		["Frappe / Combo 3 / Parade / Pogo", "Clic Gauche / J", "X (Carré)", false],
		["Saisir / Lancer Opérateur [ − ]", "Clic Droit / E  (tap ou maintien)", "LT / L2", false],
		["Axiome Contextuel (Pouvoir proche)", "R  /  Clic Molette", "RB / R1", false],
		["POUVOIRS DIRECTS & SYSTÈME", "CLAVIER / SOURIS", "MANETTE", true],
		["Inversion  j → −j", "G", "Y (Triangle)", false],
		["Vecteur Projection  v", "F  (maintenir → relâcher)", "RT / R2", false],
		["Glissement Plan  k  ·  Rotation  ×i", "C (B inverse)  ·  X", "RB (Axiome)  ·  L3", false],
		["Curseur 4D  w", "Molette  /  1 & 2", "D-Pad ↑ / ↓", false],
		["Soin Résonance  ·  Zoom Caméra", "H  ·  V", "R3  ·  LB / L1", false],
		["Carnet / Atlas  ·  Plein Écran", "Tab  ·  F11", "Select", false],
		["Perf · Ralenti · Reset sûr · Aide", "F3 · F4 · Shift+R · F1", "—", false],
	]
	for r in rows:
		var is_hdr: bool = bool(r[3])
		for ci in range(3):
			var l := Label.new()
			l.text = str(r[ci])
			l.add_theme_font_override("font", FONT_TITLE)
			l.add_theme_font_size_override("font_size", 12 if is_hdr else 13)
			var col: Color = COL_GOLD if is_hdr else (COL_WHITE if ci == 0 else (COL_GOLD.lerp(COL_WHITE, 0.55) if ci == 1 else COL_SLATE))
			l.add_theme_color_override("font_color", col)
			cgrid.add_child(l)
	_controls_box.add_child(cgrid)
	_add_btn(_controls_box, "Retour", func() -> void: resume_requested.emit())

	# --- 3. CARNET & ATLAS ---
	_carnet_box = VBoxContainer.new()
	_carnet_box.set_anchors_preset(Control.PRESET_CENTER)
	_carnet_box.offset_left = -464; _carnet_box.offset_right = 464
	_carnet_box.offset_top = -278; _carnet_box.offset_bottom = 278
	_carnet_box.add_theme_constant_override("separation", 10)
	add_child(_carnet_box)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 14)
	_carnet_box.add_child(tabs)
	_tab_btns.clear()
	_tab_btns.append(_add_btn(tabs, "I. ATLAS", func() -> void: set_carnet_tab(0)))
	_tab_btns.append(_add_btn(tabs, "II. LOIS & POUVOIRS", func() -> void: set_carnet_tab(1)))
	_theorems_btn = _add_btn(tabs, "III. THÉORÈMES (0/12)", func() -> void: set_carnet_tab(2))
	_tab_btns.append(_theorems_btn)
	_chronicle_btn = _add_btn(tabs, "IV. CHRONIQUE", func() -> void: set_carnet_tab(3))
	_tab_btns.append(_chronicle_btn)
	_add_btn(tabs, "Fermer [Tab]", func() -> void: resume_requested.emit())

	# Onglet 0 : Carte vectorielle 7 domaines
	_atlas_map = Control.new()
	_atlas_map.custom_minimum_size = Vector2(928, 464)
	_atlas_map.size = Vector2(928, 464)
	_atlas_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_atlas_map.draw.connect(_draw_atlas_schematic)
	_atlas_map.gui_input.connect(_on_atlas_map_input)
	_atlas_map.mouse_exited.connect(func() -> void:
		if not _hovered_beacon_id.is_empty():
			_hovered_beacon_id = ""
			_hovered_beacon_label = ""
			_atlas_map.mouse_default_cursor_shape = Control.CURSOR_ARROW
			_atlas_map.queue_redraw()
	)
	_carnet_box.add_child(_atlas_map)

	# Onglet 1 : Lois & Pouvoirs (avec STIXTwoMath-Regular)
	_laws_label = RichTextLabel.new()
	_laws_label.custom_minimum_size = Vector2(928, 464)
	_laws_label.bbcode_enabled = true
	_laws_label.scroll_active = false
	_laws_label.visible = false
	_laws_label.add_theme_font_override("normal_font", FONT_TITLE)
	_laws_label.add_theme_font_override("bold_font", FONT_TITLE)
	_laws_label.add_theme_font_size_override("normal_font_size", 14)
	_laws_label.add_theme_font_size_override("bold_font_size", 14)
	_laws_label.add_theme_color_override("default_color", COL_WHITE)
	_carnet_box.add_child(_laws_label)

	# Onglet 2 : Théorèmes (Paliers 3/6/9/12 + Grille 2 colonnes 6×2 sans aucun débordement)
	_theorems_box = VBoxContainer.new()
	_theorems_box.custom_minimum_size = Vector2(928, 464)
	_theorems_box.add_theme_constant_override("separation", 8)
	_theorems_box.visible = false
	_carnet_box.add_child(_theorems_box)

	_tier_bar = HBoxContainer.new()
	_tier_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_tier_bar.add_theme_constant_override("separation", 10)
	_theorems_box.add_child(_tier_bar)

	_theorems_grid = GridContainer.new()
	_theorems_grid.columns = 2
	_theorems_grid.add_theme_constant_override("h_separation", 10)
	_theorems_grid.add_theme_constant_override("v_separation", 6)
	_theorems_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_theorems_box.add_child(_theorems_grid)

	# Onglet 3 : IV. CHRONIQUE (Le Théorème Brisé, Axiomes libérés, Rival e, Équilibre — 0 débordement)
	_chronicle_box = HBoxContainer.new()
	_chronicle_box.custom_minimum_size = Vector2(928, 464)
	_chronicle_box.add_theme_constant_override("separation", 14)
	_chronicle_box.visible = false
	_carnet_box.add_child(_chronicle_box)

	_chronicle_left = VBoxContainer.new()
	_chronicle_left.custom_minimum_size = Vector2(512, 464)
	_chronicle_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chronicle_left.add_theme_constant_override("separation", 5)
	_chronicle_box.add_child(_chronicle_left)

	_chronicle_right = VBoxContainer.new()
	_chronicle_right.custom_minimum_size = Vector2(402, 464)
	_chronicle_right.add_theme_constant_override("separation", 10)
	_chronicle_box.add_child(_chronicle_right)

	_sync_tab_styles()


func _add_btn(parent: Control, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.flat = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_TITLE)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", COL_SLATE)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.add_theme_color_override("font_focus_color", COL_WHITE)
	b.add_theme_stylebox_override("normal", _tab_normal_sb)
	b.add_theme_stylebox_override("hover", _tab_hover_sb)
	b.add_theme_stylebox_override("focus", _tab_hover_sb)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _sync_tab_styles() -> void:
	for i in range(_tab_btns.size()):
		var b: Button = _tab_btns[i]
		var is_act: bool = (i == _carnet_tab)
		b.add_theme_color_override("font_color", COL_GOLD if is_act else COL_SLATE)
		b.add_theme_stylebox_override("normal", _tab_active_sb if is_act else _tab_normal_sb)


func open_mode(new_mode: String, h_pos: Vector2 = Vector2.ZERO) -> void:
	mode = new_mode
	hero_pos = h_pos
	visible = not mode.is_empty()
	_pause_box.visible = (mode == "pause")
	_controls_box.visible = (mode == "controls")
	_carnet_box.visible = (mode == "carnet")
	_hovered_beacon_id = ""
	_hovered_beacon_label = ""
	if mode == "pause" and game_state:
		_vol_slider.set_value_no_signal(game_state.master_volume * 100.0)
		_vol_label.text = "Volume %d %%" % int(game_state.master_volume * 100.0)
		_sync_free_mode_btn()
		sync_fullscreen_btn()
	elif mode == "carnet":
		_sync_tab_styles()
		_refresh_laws_text()
		_refresh_theorems_ui()
		_refresh_chronicle_ui()
		if _theorems_btn:
			_theorems_btn.text = "III. THÉORÈMES (%d/12)" % (game_state.collected_shards.size() if game_state else 0)
		_atlas_map.queue_redraw()


func _sync_free_mode_btn() -> void:
	if _free_mode_btn == null or game_state == null:
		return
	_free_mode_btn.text = "Mode Libre (Tout débloqué) : %s" % ("ON" if game_state.free_mode_unlocked else "OFF")


func sync_fullscreen_btn() -> void:
	if _fullscreen_btn == null:
		return
	var cur := DisplayServer.window_get_mode()
	var is_fs: bool = (cur == DisplayServer.WINDOW_MODE_FULLSCREEN or cur == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	_fullscreen_btn.text = "Plein Écran [F11] : %s" % ("ON" if is_fs else "OFF")


func _on_atlas_map_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mp: Vector2 = (event as InputEventMouseMotion).position
		var found_id: String = ""
		var found_lbl: String = ""
		var found_pos: Vector2 = Vector2.ZERO
		for sp in _beacon_hit_spots:
			var bp: Vector2 = sp["map_pos"] as Vector2
			if mp.distance_to(bp) <= 20.0:
				found_id = str(sp["id"])
				found_lbl = str(sp["label"])
				found_pos = bp
				break
		if found_id != _hovered_beacon_id:
			_hovered_beacon_id = found_id
			_hovered_beacon_label = found_lbl
			_hovered_beacon_pos = found_pos
			_atlas_map.mouse_default_cursor_shape = Control.CURSOR_ARROW if found_id.is_empty() else Control.CURSOR_POINTING_HAND
			_atlas_map.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = (event as InputEventMouseButton).position
		for sp in _beacon_hit_spots:
			if mp.distance_to(sp["map_pos"] as Vector2) <= 20.0:
				fast_travel_requested.emit(str(sp["id"]), sp["world_pos"] as Vector2, int(sp["k"]))
				return


func close_all() -> void:
	open_mode("")


func set_carnet_tab(idx: int) -> void:
	_carnet_tab = clampi(idx, 0, 3)
	_sync_tab_styles()
	_atlas_map.visible = (_carnet_tab == 0)
	_laws_label.visible = (_carnet_tab == 1)
	if _theorems_box:
		_theorems_box.visible = (_carnet_tab == 2)
	if _chronicle_box:
		_chronicle_box.visible = (_carnet_tab == 3)
	if _carnet_tab == 0:
		_atlas_map.queue_redraw()
	elif _carnet_tab == 1:
		_refresh_laws_text()
	elif _carnet_tab == 2:
		_refresh_theorems_ui()
	else:
		_refresh_chronicle_ui()


func _refresh_theorems_ui() -> void:
	if _tier_bar == null or _theorems_grid == null:
		return
	for ch in _tier_bar.get_children():
		_tier_bar.remove_child(ch)
		ch.queue_free()
	for ch in _theorems_grid.get_children():
		_theorems_grid.remove_child(ch)
		ch.queue_free()

	var got: int = game_state.collected_shards.size() if game_state else 0
	if _theorems_btn:
		_theorems_btn.text = "III. THÉORÈMES (%d/12)" % got

	# 1. Barre des 4 paliers (3 / 6 / 9 / 12)
	var tiers := [
		[3, "3 / 12", "+1 PV max"],
		[6, "6 / 12", "Résonance +35 % · v +50 px"],
		[9, "9 / 12", "Double-Vecteur v"],
		[12, "12 / 12", "+1 PV · Aura d'Harmonie"],
	]
	for t in tiers:
		var req: int = int(t[0])
		var active: bool = got >= req
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.11, 0.10, 0.06, 0.84) if active else Color(0.024, 0.032, 0.058, 0.78)
		psb.border_color = COL_GOLD if active else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.34)
		psb.set_border_width_all(1)
		psb.border_width_bottom = 2 if active else 1
		psb.set_corner_radius_all(3)
		psb.content_margin_left = 10; psb.content_margin_right = 10
		psb.content_margin_top = 5; psb.content_margin_bottom = 5
		pill.add_theme_stylebox_override("panel", psb)

		var pvb := VBoxContainer.new()
		pvb.alignment = BoxContainer.ALIGNMENT_CENTER
		pvb.add_theme_constant_override("separation", 1)
		var tl := Label.new()
		tl.text = "%s  %s" % [("◆" if active else "◇"), str(t[1])]
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.add_theme_font_override("font", FONT_TITLE)
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", COL_GOLD if active else COL_SLATE)
		pvb.add_child(tl)
		var td := Label.new()
		td.text = str(t[2])
		td.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		td.add_theme_font_override("font", FONT_TITLE)
		td.add_theme_font_size_override("font_size", 11)
		td.add_theme_color_override("font_color", COL_WHITE if active else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.65))
		pvb.add_child(td)
		pill.add_child(pvb)
		_tier_bar.add_child(pill)

	# 2. Grille 2 colonnes × 6 lignes = 12 cartes Théorèmes (hauteur fixe 62 px -> 0 débordement !)
	for sh in manifest_ref.get("theorem_shards", []):
		var sid: String = str(sh.get("id", ""))
		var dom: String = str(sh.get("domain", "origin"))
		var found: bool = game_state != null and game_state.has_shard(sid)
		var dom_known: bool = game_state != null and game_state.discovered_domains.has(dom)
		var dom_col: Color = MathField.domain_color(dom)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(458, 60)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		if found:
			csb.bg_color = Color(0.026, 0.036, 0.068, 0.88)
			csb.border_color = Color(dom_col.r, dom_col.g, dom_col.b, 0.82)
			csb.border_width_left = 3
			csb.border_width_top = 1
			csb.border_width_right = 1
			csb.border_width_bottom = 1
		else:
			csb.bg_color = Color(0.018, 0.024, 0.044, 0.68)
			csb.border_color = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.24)
			csb.set_border_width_all(1)
		csb.set_corner_radius_all(3)
		csb.content_margin_left = 10; csb.content_margin_right = 10
		csb.content_margin_top = 6; csb.content_margin_bottom = 6
		card.add_theme_stylebox_override("panel", csb)

		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 3)
		card.add_child(cvb)

		if found:
			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 8)
			var title_lbl := Label.new()
			title_lbl.text = "◆ %s" % str(sh.get("title", ""))
			title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title_lbl.clip_text = true
			title_lbl.add_theme_font_override("font", FONT_TITLE)
			title_lbl.add_theme_font_size_override("font_size", 13)
			title_lbl.add_theme_color_override("font_color", COL_GOLD)
			top_row.add_child(title_lbl)

			var form_lbl := Label.new()
			form_lbl.text = str(sh.get("formula", ""))
			form_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			form_lbl.add_theme_font_override("font", FONT_TITLE)
			form_lbl.add_theme_font_size_override("font_size", 13)
			form_lbl.add_theme_color_override("font_color", dom_col)
			top_row.add_child(form_lbl)
			cvb.add_child(top_row)

			var desc_lbl := Label.new()
			desc_lbl.text = str(sh.get("desc", ""))
			desc_lbl.clip_text = true
			desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			desc_lbl.add_theme_font_override("font", FONT_TITLE)
			desc_lbl.add_theme_font_size_override("font_size", 11)
			desc_lbl.add_theme_color_override("font_color", Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.82))
			cvb.add_child(desc_lbl)
		else:
			var unk_lbl := Label.new()
			unk_lbl.text = "◇ Fragment non découvert"
			unk_lbl.add_theme_font_override("font", FONT_TITLE)
			unk_lbl.add_theme_font_size_override("font_size", 13)
			unk_lbl.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.56))
			cvb.add_child(unk_lbl)

			var hint_lbl := Label.new()
			hint_lbl.text = ("Secteur : %s" % MathField.domain_label(dom)) if dom_known else "Secteur inexploré de l'Atlas"
			hint_lbl.add_theme_font_override("font", FONT_TITLE)
			hint_lbl.add_theme_font_size_override("font_size", 11)
			hint_lbl.add_theme_color_override("font_color", Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42))
			cvb.add_child(hint_lbl)

		_theorems_grid.add_child(card)


func _refresh_chronicle_ui() -> void:
	if _chronicle_left == null or _chronicle_right == null:
		return
	for ch in _chronicle_left.get_children():
		_chronicle_left.remove_child(ch)
		ch.queue_free()
	for ch in _chronicle_right.get_children():
		_chronicle_right.remove_child(ch)
		ch.queue_free()

	# --- COLONNE GAUCHE : Chapitres du Théorème Brisé ---
	var lh := Label.new()
	lh.text = "LE THÉORÈME BRISÉ  ·  CHRONIQUE DE L'ATLAS"
	lh.add_theme_font_override("font", FONT_TITLE)
	lh.add_theme_font_size_override("font_size", 13)
	lh.add_theme_color_override("font_color", COL_GOLD)
	_chronicle_left.add_child(lh)

	var act0_done: bool = game_state != null and game_state.act0_awakened
	var pro_lore: Dictionary = GameState.get_chapter_lore("origin" if act0_done else "prologue")
	_chronicle_left.add_child(_make_chronicle_card(
		"0. " + str(pro_lore.get("title", "L'Éveil de l'Inconnu")),
		"◆ 1 − 1 = 0" if act0_done else "◈ PROLOGUE",
		str(pro_lore.get("epigraph", "")),
		COL_GOLD if act0_done else COL_WHITE,
		true,
		54.0
	))

	var chapter_order: Array[String] = ["algebra", "analysis", "polar", "dimensions", "fractal", "topology"]
	for dom in chapter_order:
		var clore: Dictionary = GameState.get_chapter_lore(dom)
		var liberated: bool = false
		if game_state != null:
			liberated = game_state.topology_mastered if dom == "topology" else game_state.has_seal(dom)
		var discovered: bool = liberated or (game_state != null and (game_state.discovered_domains.has(dom) or game_state.has_seen_chapter(dom)))
		var dom_col: Color = MathField.domain_color(dom)
		var num_str: String = str(clore.get("numeral", ""))
		var title_str: String = "%s. %s" % [num_str, str(clore.get("title", dom.capitalize()))]
		var status_str: String = "◆ LIBÉRÉ" if liberated else ("◈ EXPLORÉ" if discovered else "◇ VOILÉ")
		var line_str: String = ""
		if liberated:
			var blore: Dictionary = GameState.get_boss_liberation_whisper(dom)
			line_str = str(blore.get("chronicle", clore.get("epigraph", "")))
		elif discovered:
			line_str = str(clore.get("epigraph", ""))
		else:
			line_str = "Axiome encore enfoui dans les profondeurs du Vide mathématique..."
		_chronicle_left.add_child(_make_chronicle_card(
			title_str, status_str, line_str,
			(COL_TOPO if dom == "topology" else COL_GOLD) if liberated else (dom_col if discovered else COL_SLATE),
			discovered,
			58.0
		))

	# --- COLONNE DROITE : Rival e (L'Ombre d'Euler) + Équilibre de l'Atlas ---
	var rh := Label.new()
	rh.text = "L'OMBRE D'EULER  ·  RENCONTRES DU RIVAL e"
	rh.add_theme_font_override("font", FONT_TITLE)
	rh.add_theme_font_size_override("font_size", 13)
	rh.add_theme_color_override("font_color", COL_GOLD)
	_chronicle_right.add_child(rh)

	var seen_rivals: int = game_state.rival_cameos_seen if game_state else 0
	for i in range(GameState.RIVAL_TAUNTS.size()):
		var unlocked_r: bool = i < seen_rivals
		var taunt: Dictionary = GameState.RIVAL_TAUNTS[i] as Dictionary
		var rcard := PanelContainer.new()
		rcard.custom_minimum_size = Vector2(400, 74)
		var rsb := StyleBoxFlat.new()
		if unlocked_r:
			rsb.bg_color = Color(0.028, 0.032, 0.062, 0.88)
			rsb.border_color = Color(0.784, 0.659, 0.941, 0.78)
			rsb.border_width_left = 3
			rsb.border_width_top = 1; rsb.border_width_right = 1; rsb.border_width_bottom = 1
		else:
			rsb.bg_color = Color(0.016, 0.022, 0.040, 0.64)
			rsb.border_color = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.22)
			rsb.set_border_width_all(1)
		rsb.set_corner_radius_all(3)
		rsb.content_margin_left = 10; rsb.content_margin_right = 10
		rsb.content_margin_top = 6; rsb.content_margin_bottom = 6
		rcard.add_theme_stylebox_override("panel", rsb)

		var rvb := VBoxContainer.new()
		rvb.alignment = BoxContainer.ALIGNMENT_CENTER
		rvb.add_theme_constant_override("separation", 3)
		rcard.add_child(rvb)

		var rtl := Label.new()
		rtl.text = ("◈ Rencontre %d  ·  e" % (i + 1)) if unlocked_r else ("◇ Rencontre %d  ·  Inconnue" % (i + 1))
		rtl.add_theme_font_override("font", FONT_TITLE)
		rtl.add_theme_font_size_override("font_size", 12)
		rtl.add_theme_color_override("font_color", Color(0.84, 0.74, 0.98, 0.96) if unlocked_r else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.52))
		rvb.add_child(rtl)

		var rql := Label.new()
		rql.text = str(taunt.get("line", "")) if unlocked_r else "Une silhouette mathématique observe ta progression depuis les courbes..."
		rql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rql.clip_text = true
		rql.custom_minimum_size = Vector2(376, 38)
		rql.add_theme_font_override("font", FONT_TITLE)
		rql.add_theme_font_size_override("font_size", 11)
		rql.add_theme_color_override("font_color", Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.86) if unlocked_r else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42))
		rvb.add_child(rql)
		_chronicle_right.add_child(rcard)

	# Encart inférieur droit : Esprits libérés & Épilogue
	var sum_card := PanelContainer.new()
	sum_card.custom_minimum_size = Vector2(400, 174)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.020, 0.028, 0.054, 0.88)
	ssb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45)
	ssb.set_border_width_all(1)
	ssb.border_width_top = 2
	ssb.set_corner_radius_all(3)
	ssb.content_margin_left = 12; ssb.content_margin_right = 12
	ssb.content_margin_top = 10; ssb.content_margin_bottom = 10
	sum_card.add_theme_stylebox_override("panel", ssb)

	var svb := VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 6)
	sum_card.add_child(svb)

	var sh := Label.new()
	sh.text = "ESPRITS DE L'ORRERY & ÉQUILIBRE"
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh.add_theme_font_override("font", FONT_TITLE)
	sh.add_theme_font_size_override("font_size", 12)
	sh.add_theme_color_override("font_color", COL_GOLD)
	svb.add_child(sh)

	var spirits_row := HBoxContainer.new()
	spirits_row.alignment = BoxContainer.ALIGNMENT_CENTER
	spirits_row.add_theme_constant_override("separation", 18)
	var sp_defs := [
		["algebra", "x"], ["analysis", "∫"], ["polar", "i"],
		["dimensions", "w"], ["fractal", "φ"], ["topology", "∞"],
	]
	for sd in sp_defs:
		var sdom: String = str(sd[0])
		var ssym: String = str(sd[1])
		var is_lib: bool = false
		if game_state != null:
			is_lib = game_state.topology_mastered if sdom == "topology" else game_state.has_seal(sdom)
		var sl := Label.new()
		sl.text = ssym
		sl.add_theme_font_override("font", FONT_TITLE)
		sl.add_theme_font_size_override("font_size", 22)
		var scol: Color = (COL_TOPO if sdom == "topology" else COL_GOLD) if is_lib else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.28)
		sl.add_theme_color_override("font_color", scol)
		spirits_row.add_child(sl)
	svb.add_child(spirits_row)

	var final_done: bool = game_state != null and game_state.final_boss_defeated
	var ready_final: bool = game_state != null and game_state.all_core_seals_broken()
	var ep_lbl := Label.new()
	if final_done:
		ep_lbl.text = "« X = 0 : L'Inconnu a rendu sa paix à l'Atlas vivant. »"
	elif ready_final:
		ep_lbl.text = "« Les cinq Sceaux brillent : l'Hyper-Souverain t'attend à l'Origine. »"
	else:
		ep_lbl.text = "« Libère les Axiomes pour rassembler les symboles autour de l'Orrery. »"
	ep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ep_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ep_lbl.custom_minimum_size = Vector2(372, 36)
	ep_lbl.add_theme_font_override("font", FONT_TITLE)
	ep_lbl.add_theme_font_size_override("font_size", 12)
	ep_lbl.add_theme_color_override("font_color", COL_GOLD if final_done else COL_WHITE)
	svb.add_child(ep_lbl)

	var st_lbl := Label.new()
	st_lbl.text = "Sceaux %d/5%s  ·  Théorèmes %d/12  ·  Balises %d/10" % [
		game_state.broken_seals.size() if game_state else 0,
		(" + ★" if (game_state and game_state.topology_mastered) else ""),
		game_state.collected_shards.size() if game_state else 0,
		game_state.lit_beacons.size() if game_state else 1,
	]
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	st_lbl.add_theme_font_override("font", FONT_TITLE)
	st_lbl.add_theme_font_size_override("font_size", 11)
	st_lbl.add_theme_color_override("font_color", COL_SLATE)
	svb.add_child(st_lbl)
	_chronicle_right.add_child(sum_card)


func _make_chronicle_card(title: String, badge: String, line: String, accent: Color, active: bool, min_h: float) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(510, min_h)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	if active:
		csb.bg_color = Color(0.024, 0.034, 0.064, 0.88)
		csb.border_color = Color(accent.r, accent.g, accent.b, 0.78)
		csb.border_width_left = 3
		csb.border_width_top = 1; csb.border_width_right = 1; csb.border_width_bottom = 1
	else:
		csb.bg_color = Color(0.016, 0.022, 0.042, 0.64)
		csb.border_color = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.22)
		csb.set_border_width_all(1)
	csb.set_corner_radius_all(3)
	csb.content_margin_left = 10; csb.content_margin_right = 10
	csb.content_margin_top = 5; csb.content_margin_bottom = 5
	card.add_theme_stylebox_override("panel", csb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	var tl := Label.new()
	tl.text = title
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.clip_text = true
	tl.add_theme_font_override("font", FONT_TITLE)
	tl.add_theme_font_size_override("font_size", 13)
	tl.add_theme_color_override("font_color", accent if active else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.56))
	top.add_child(tl)

	var bl := Label.new()
	bl.text = badge
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bl.add_theme_font_override("font", FONT_TITLE)
	bl.add_theme_font_size_override("font_size", 11)
	bl.add_theme_color_override("font_color", accent if active else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.44))
	top.add_child(bl)
	vb.add_child(top)

	var dl := Label.new()
	dl.text = line
	dl.clip_text = true
	dl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dl.add_theme_font_override("font", FONT_TITLE)
	dl.add_theme_font_size_override("font_size", 11)
	dl.add_theme_color_override("font_color", Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.84) if active else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42))
	vb.add_child(dl)
	return card


func _refresh_laws_text() -> void:
	var tag := func(k: String, hint: String) -> String:
		if game_state and game_state.is_power_awakened(k):
			return "[color=#F2D29B][ÉVEILLÉ][/color]"
		if game_state and game_state.is_power_unlocked(k):
			return "[color=#6ED6A8][ACQUIS][/color]"
		return "[color=#6A7B94][VERROUILLÉ — %s][/color]" % hint
	_laws_label.text = (
		"[color=#F2D29B]LOIS DU REPÈRE LOCAL[/color]  —  Appuie sur [color=#F2D29B]R / Clic Molette / RB[/color] près d'une surface pour l'Axiome Contextuel.\n\n"
		+ "• [color=#E6ECF5]Opérateurs  [ − ] [ + ] [ ×2 ] [ ÷2 ] [ = ][/color]   (Clic D / E : tap ou maintien)   %s\n" % tag.call("operator", "Origine")
		+ "   [color=#A5B8D0]Inverse polarité & courbes, double un segment, scinde une suite, ou lie deux anomalies.[/color]\n\n"
		+ "• [color=#E6ECF5]Inversion  j → −j[/color]   (G / Y)   %s\n" % tag.call("j_flip", "Autel Ouest · Algèbre")
		+ "   [color=#A5B8D0]Retourne le vecteur vertical local pour marcher et sauter au plafond (rappel sûr au-delà de 520 px).[/color]\n\n"
		+ "• [color=#E6ECF5]Vecteur Projection  v = Δx·i + Δy·j[/color]   (F / RT)   %s\n" % tag.call("vector", "Autel Nord · Analyse")
		+ "   [color=#A5B8D0]Ouvre le repère en ralenti 0.22× et projette l'Astrolabe vers le fantôme bleu (reset sur parade/kill/pogo).[/color]\n\n"
		+ "• [color=#E6ECF5]Rotation Complexe  ×i  (90°)[/color]   (X / L3)   %s\n" % tag.call("complex_rot", "Autel Est · Polaire")
		+ "   [color=#A5B8D0]Pivote de 90° les miroirs optiques, la vitesse aérienne, les projectiles et les boucliers-miroirs.[/color]\n\n"
		+ "• [color=#E6ECF5]Glissement Plan  k ∈ {−1, 0, +1}[/color]   (C / B · RB Axiome)   %s\n" % tag.call("k_shift", "Autel Sud · Descente")
		+ "   [color=#A5B8D0]Traverse les feuillets parallèles pour franchir les gouffres ou esquiver les tirs d'un autre plan.[/color]\n\n"
		+ "• [color=#E6ECF5]Curseur 4D  w ∈ [−1, +1][/color]   (Molette / 1 & 2 · D-Pad ↑/↓)   %s\n" % tag.call("w_slice", "Autel Sud · Cœur")
		+ "   [color=#A5B8D0]Fait glisser la coupe 2D des hyper-plateformes et verrouille les Sentinelles-Tesseract (dégâts ×1.6).[/color]\n\n"
		+ "[color=#8FA6C4]Sceaux : %d / 5%s   ·   Balises : %d / 10   ·   Puzzles : %d / 6   ·   Théorèmes : %d / 12   ·   Parades : %d[/color]" % [
			game_state.broken_seals.size() if game_state else 0,
			("  + ★ Topologie" if (game_state and game_state.topology_mastered) else ""),
			game_state.lit_beacons.size() if game_state else 1,
			game_state.solved_puzzles.size() if game_state else 0,
			game_state.collected_shards.size() if game_state else 0,
			game_state.parry_count if game_state else 0,
		]
	)


func _world_to_map(wp: Vector2) -> Vector2:
	var sz: Vector2 = _atlas_map.size
	var wmin := Vector2(-6000.0, -2200.0)
	var wmax := Vector2(6200.0, 2000.0)
	var u: float = clampf((wp.x - wmin.x) / (wmax.x - wmin.x), 0.0, 1.0)
	var v: float = clampf((wp.y - wmin.y) / (wmax.y - wmin.y), 0.0, 1.0)
	return Vector2(lerpf(48.0, sz.x - 48.0, u), lerpf(36.0, sz.y - 48.0, v))


func _draw_atlas_schematic() -> void:
	var sz: Vector2 = _atlas_map.size
	# Fond vide mathématique pur + double cadre cartographique
	_atlas_map.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.010, 0.014, 0.028, 0.97), true)
	_atlas_map.draw_rect(Rect2(Vector2.ZERO, sz), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.44), false, 1.2)
	_atlas_map.draw_rect(Rect2(Vector2(4, 4), sz - Vector2(8, 8)), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.14), false, 1.0)

	# 0. Grille cartographique de coordonnées (pas 1000 px monde) + axes d'Origine
	var grid_col := Color(0.45, 0.56, 0.72, 0.075)
	for gx in range(-5000, 6001, 1000):
		var a := _world_to_map(Vector2(float(gx), -2200.0))
		var b := _world_to_map(Vector2(float(gx), 2000.0))
		_atlas_map.draw_line(a, b, Color(0.55, 0.68, 0.85, 0.16) if gx == 0 else grid_col, 1.0, false)
	for gy in range(-2000, 2001, 1000):
		var a := _world_to_map(Vector2(-6000.0, float(gy)))
		var b := _world_to_map(Vector2(6200.0, float(gy)))
		_atlas_map.draw_line(a, b, Color(0.55, 0.68, 0.85, 0.16) if gy == 0 else grid_col, 1.0, false)

	# 0b. Halos chromatiques des 7 domaines (nœuds lumineux doux)
	if math_field:
		for pole in math_field.poles:
			var pm := _world_to_map(pole["pos"] as Vector2)
			var pcol: Color = pole["accent"] as Color
			var pr: float = float(pole["radius"]) * 0.052
			_atlas_map.draw_circle(pm, pr * 1.45, Color(pcol.r, pcol.g, pcol.b, 0.032))
			_atlas_map.draw_circle(pm, pr * 0.96, Color(pcol.r, pcol.g, pcol.b, 0.050))
			_atlas_map.draw_circle(pm, pr * 0.50, Color(pcol.r, pcol.g, pcol.b, 0.072))
			_atlas_map.draw_arc(pm, pr * 0.96, 0.0, TAU, 36, Color(pcol.r, pcol.g, pcol.b, 0.16), 1.0, true)

	# 1. Géodésiques des 7 domaines (brillent en or champagne quand le sceau du domaine est brisé)
	if math_field:
		for g in math_field.geodesics:
			var p0: Vector2 = g["p0"]
			var c: Vector2 = g["c"]
			var p1: Vector2 = g["p1"]
			var gdom: String = str(g.get("domain", ""))
			var is_hybrid: bool = gdom.begins_with("hybrid_")
			var sealed_lit: bool = false
			if game_state and not is_hybrid:
				sealed_lit = game_state.topology_mastered if gdom == "topology" else game_state.has_seal(gdom)
			var col: Color = (COL_TOPO if gdom == "topology" else COL_GOLD) if sealed_lit else (g["color"] as Color)
			col.a = 0.68 if sealed_lit else (0.30 if is_hybrid else 0.48)
			var lw: float = 1.9 if sealed_lit else (1.1 if is_hybrid else 1.5)
			var prev := _world_to_map(p0)
			for i in range(1, 21):
				var u: float = float(i) / 20.0
				var cur := _world_to_map((1.0 - u) * (1.0 - u) * p0 + 2.0 * (1.0 - u) * u * c + u * u * p1)
				_atlas_map.draw_line(prev, cur, col, lw, true)
				prev = cur

	# 2. Géométrie schématique (segments flottants discrets, axes élastiques, courbes, anneaux, 4D, fractales, portails, barrières)
	for fs_seg in manifest_ref.get("floating_segments", []):
		var seg_k: int = int(fs_seg.get("k", 0))
		var seg_col := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.36 if seg_k == 0 else 0.22)
		_atlas_map.draw_line(
			_world_to_map(Vector2(float(fs_seg["x0"]), float(fs_seg["y"]))),
			_world_to_map(Vector2(float(fs_seg["x1"]), float(fs_seg["y"]))),
			seg_col, 1.1, true
		)
	for ax in manifest_ref.get("elastic_axes", []):
		_atlas_map.draw_line(
			_world_to_map(Vector2(float(ax["x0"]), float(ax["y"]))),
			_world_to_map(Vector2(float(ax["x1"]), float(ax["y"]))),
			Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.82), 2.1, true
		)
	for cr in manifest_ref.get("curve_rails_analysis", []):
		var x0: float = float(cr["x0"]); var x1: float = float(cr["x1"]); var by: float = float(cr["base_y"])
		var amp: float = float(cr["amp"]); var fq: float = float(cr.get("freq", 0.005)); var typ: String = str(cr.get("type", "sine"))
		var pprev := Vector2.ZERO
		for i in range(19):
			var u: float = float(i) / 18.0
			var x: float = lerpf(x0, x1, u)
			var y: float = by + (amp * (1.0 - (u * 2.0 - 1.0) * (u * 2.0 - 1.0)) if typ == "parabola" else amp * sin((x - x0) * fq))
			var mp := _world_to_map(Vector2(x, y))
			if i > 0:
				_atlas_map.draw_line(pprev, mp, MathField.COL_ANA, 1.8, true)
			pprev = mp
	for pr in manifest_ref.get("polar_rings", []):
		var mp := _world_to_map(Vector2(float(pr["cx"]), float(pr["cy"])))
		_atlas_map.draw_arc(mp, float(pr["radius"]) * 0.060, 0.0, TAU, 26, MathField.COL_TRI, 1.5, true)
	for hs in manifest_ref.get("hyper_slices_4d", []):
		var mp := _world_to_map(Vector2(float(hs["cx"]), float(hs["cy"])))
		_atlas_map.draw_rect(Rect2(mp - Vector2(4.0, 1.2), Vector2(8.0, 2.4)), Color(MathField.COL_CPLX.r, MathField.COL_CPLX.g, MathField.COL_CPLX.b, 0.72), true)
	for fs in manifest_ref.get("fractal_steps", []):
		var mp := _world_to_map(Vector2(float(fs["cx"]), float(fs["cy"])))
		_atlas_map.draw_rect(Rect2(mp - Vector2(3.5, 1.5), Vector2(7.0, 3.0)), MathField.COL_SEQ, true)

	# Portails de Möbius + liens de paires
	var portals_by_id: Dictionary = {}
	for tp in manifest_ref.get("topology_portals", []):
		portals_by_id[str(tp["id"])] = _world_to_map(Vector2(float(tp["x"]), float(tp["y"])))
	for tp in manifest_ref.get("topology_portals", []):
		var tid: String = str(tp["id"])
		var pid: String = str(tp.get("pair_id", ""))
		var mp: Vector2 = portals_by_id[tid]
		if portals_by_id.has(pid) and tid < pid:
			_atlas_map.draw_dashed_line(mp, portals_by_id[pid] as Vector2, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.45), 1.1, 4.0)
		_atlas_map.draw_arc(mp, 5.2, 0.0, TAU, 14, COL_TOPO, 1.4, true)
		_atlas_map.draw_circle(mp, 1.8, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.78))

	# Barrières d'Axiome (ambre fermées / trait discret doré si dissoutes)
	for gt in manifest_ref.get("axiom_gates", []):
		var mp := _world_to_map(Vector2(float(gt["x"]), float(gt["y"])))
		var solved: bool = game_state != null and game_state.is_puzzle_solved(str(gt.get("puzzle_id", "")))
		var horiz: bool = bool(gt.get("horizontal", false))
		var half_l: float = 9.0
		var dv := Vector2(half_l, 0.0) if horiz else Vector2(0.0, half_l)
		if not solved:
			_atlas_map.draw_line(mp - dv, mp + dv, Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.78), 2.0, true)

	# Nœuds de Superposition
	for sn in manifest_ref.get("superposition_nodes", []):
		var mp := _world_to_map(Vector2(float(sn["x"]), float(sn["y"])))
		var act: bool = game_state != null and game_state.activated_superpositions.has(str(sn["id"]))
		_atlas_map.draw_circle(mp, 4.0, COL_GOLD if act else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.55))

	# 12 Fragments de Théorème (anti-spoil : non collectés visibles discrètement seulement si le domaine est découvert)
	for sh in manifest_ref.get("theorem_shards", []):
		var mp := _world_to_map(Vector2(float(sh["x"]), float(sh["y"])))
		var sid: String = str(sh["id"])
		var sdom: String = str(sh.get("domain", "origin"))
		var got: bool = game_state != null and game_state.has_shard(sid)
		if got:
			_atlas_map.draw_circle(mp, 6.2, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.20))
			var spoly := PackedVector2Array([
				mp + Vector2(0.0, -3.8), mp + Vector2(3.8, 0.0),
				mp + Vector2(0.0, 3.8), mp + Vector2(-3.8, 0.0),
			])
			_atlas_map.draw_colored_polygon(spoly, COL_GOLD)
		elif game_state != null and game_state.discovered_domains.has(sdom):
			var spoly := PackedVector2Array([
				mp + Vector2(0.0, -3.2), mp + Vector2(3.2, 0.0),
				mp + Vector2(0.0, 3.2), mp + Vector2(-3.2, 0.0), mp + Vector2(0.0, -3.2),
			])
			_atlas_map.draw_polyline(spoly, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.42), 1.0, true)

	# 5 Autels d'Éveil
	for al in manifest_ref.get("power_altars", []):
		var mp := _world_to_map(Vector2(float(al["x"]), float(al["y"])))
		var pkey: String = str(al.get("power", ""))
		var done: bool = game_state != null and game_state.is_power_unlocked(pkey)
		var ac: Color = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42) if done else COL_GOLD
		_atlas_map.draw_rect(Rect2(mp - Vector2(4.0, 4.0), Vector2(8.0, 8.0)), ac, false, 1.4)

	# 10 Balises-Sanctuaires (cliquables avec survol interactif quand allumées !)
	_beacon_hit_spots.clear()
	for bc in manifest_ref.get("anchor_beacons", []):
		var bid: String = str(bc.get("id", ""))
		var blbl: String = str(bc.get("label", bid))
		var wp := Vector2(float(bc["x"]), float(bc["y"]))
		var mp := _world_to_map(wp)
		var lit: bool = game_state != null and game_state.is_beacon_lit(bid)
		if lit:
			var is_hov: bool = (bid == _hovered_beacon_id)
			var r: float = 7.4 if is_hov else 6.2
			var poly := PackedVector2Array([
				mp + Vector2(0.0, -r), mp + Vector2(r * 0.78, 0.0),
				mp + Vector2(0.0, r), mp + Vector2(-r * 0.78, 0.0),
			])
			_atlas_map.draw_colored_polygon(poly, COL_WHITE if is_hov else COL_GOLD)
			_atlas_map.draw_circle(mp, 2.0, COL_GOLD if is_hov else COL_WHITE)
			_atlas_map.draw_arc(mp, 14.5 if is_hov else 11.0, 0.0, TAU, 20, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92 if is_hov else 0.50), 1.6 if is_hov else 1.1, true)
			_beacon_hit_spots.append({"id": bid, "label": blbl, "map_pos": mp, "world_pos": wp, "k": int(bc.get("k", 0))})
		else:
			_atlas_map.draw_circle(mp, 2.8, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.48))

	# 7 Pôles / Sceaux + Libellés sans chevauchement (vérifiés aux coordonnées exactes 928×464)
	var labels := [
		["L'ORIGINE", Vector2(0, -240), COL_WHITE, game_state != null and game_state.final_boss_defeated, 0.0, 42.0],
		["ALGÈBRE · =", Vector2(-4500, -140), MathField.COL_ALG, game_state != null and game_state.has_seal("algebra"), 0.0, 30.0],
		["ANALYSE · ∫", Vector2(80, -1820), MathField.COL_ANA, game_state != null and game_state.has_seal("analysis"), 0.0, -16.0],
		["POLAIRE · (r,θ)", Vector2(4600, -120), MathField.COL_TRI, game_state != null and game_state.has_seal("polar"), 0.0, 34.0],
		["3D k / 4D w", Vector2(180, 1520), MathField.COL_DIM, game_state != null and game_state.has_seal("dimensions"), 0.0, 26.0],
		["FRACTALES · Σ", Vector2(-3600, 1200), MathField.COL_SEQ, game_state != null and game_state.has_seal("fractal"), 0.0, 28.0],
		["TOPOLOGIE · ∞", Vector2(3800, -1580), MathField.COL_TOPO, game_state != null and game_state.topology_mastered, -16.0, -16.0],
	]
	for lb in labels:
		var mp := _world_to_map(lb[1] as Vector2)
		var lit: bool = bool(lb[3])
		var is_topo: bool = str(lb[0]).begins_with("TOPOLOGIE")
		var col: Color = (COL_TOPO if is_topo else COL_GOLD) if lit else (lb[2] as Color)
		_atlas_map.draw_arc(mp, 10.5, 0.0, TAU, 24, col, 2.0, true)
		if lit:
			_atlas_map.draw_circle(mp, 4.2, col)
			_atlas_map.draw_arc(mp, 14.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.32), 1.0, true)
		var off_x: float = float(lb[4])
		var off_y: float = float(lb[5])
		_atlas_map.draw_string(FONT_TITLE, mp + Vector2(-64.0 + off_x, off_y), str(lb[0]), HORIZONTAL_ALIGNMENT_CENTER, 128, 11, col)

	# Médaillon 5+1 Sceaux en haut à gauche (espace vide garanti)
	_draw_seals_medallion()

	# Position du héros (Astrolabe lumineux)
	var hp_m := _world_to_map(hero_pos)
	_atlas_map.draw_circle(hp_m, 4.8, COL_WHITE)
	_atlas_map.draw_arc(hp_m, 9.2, 0.0, TAU, 20, COL_GOLD, 1.5, true)
	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var dv := Vector2(cos(ang), sin(ang))
		_atlas_map.draw_line(hp_m + dv * 9.2, hp_m + dv * 13.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78), 1.1, true)

	# Infobulle interactive de la balise survolée
	if not _hovered_beacon_id.is_empty():
		var tip_txt: String = "◆ %s  ·  Cliquer pour voyager" % _hovered_beacon_label
		var tw: float = maxf(210.0, float(tip_txt.length()) * 6.8 + 20.0)
		var th: float = 24.0
		var tx: float = clampf(_hovered_beacon_pos.x - tw * 0.5, 14.0, sz.x - tw - 14.0)
		var ty: float = _hovered_beacon_pos.y - 36.0
		if ty < 14.0:
			ty = _hovered_beacon_pos.y + 18.0
		_atlas_map.draw_rect(Rect2(Vector2(tx, ty), Vector2(tw, th)), Color(0.014, 0.022, 0.044, 0.94), true)
		_atlas_map.draw_rect(Rect2(Vector2(tx, ty), Vector2(tw, th)), COL_GOLD, false, 1.1)
		_atlas_map.draw_string(FONT_TITLE, Vector2(tx, ty + 16.0), tip_txt, HORIZONTAL_ALIGNMENT_CENTER, tw, 11, COL_GOLD)

	# Légende inférieure nette (STIXTwoMath -> tous les symboles natifs)
	_atlas_map.draw_line(Vector2(16.0, sz.y - 28.0), Vector2(sz.x - 16.0, sz.y - 28.0), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.22), 1.0, false)
	_atlas_map.draw_string(
		FONT_TITLE, Vector2(18, sz.y - 10),
		"◈ Balise allumée (cliquer pour voyager)    ·    □ Autel d'Éveil    ·    ◆ Théorème    ·    ○ Sceau    ·    ★ Topologie",
		HORIZONTAL_ALIGNMENT_CENTER, sz.x - 36, 11, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.84)
	)


func _draw_seals_medallion() -> void:
	var box := Rect2(Vector2(14.0, 12.0), Vector2(194.0, 68.0))
	_atlas_map.draw_rect(box, Color(0.016, 0.024, 0.048, 0.84), true)
	_atlas_map.draw_rect(box, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.36), false, 1.0)

	var pc := Vector2(46.0, 46.0)
	var pr: float = 17.0
	var seal_order := [
		["analysis", MathField.COL_ANA],
		["polar", MathField.COL_TRI],
		["dimensions", MathField.COL_DIM],
		["fractal", MathField.COL_SEQ],
		["algebra", MathField.COL_ALG],
	]
	var pts: Array[Vector2] = []
	for i in range(5):
		var ang: float = -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(pc + Vector2(cos(ang), sin(ang)) * pr)
	for i in range(5):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 5]
		_atlas_map.draw_line(a, b, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.34), 1.0, true)
	for i in range(5):
		var sid: String = str(seal_order[i][0])
		var dcol: Color = seal_order[i][1] as Color
		var broken: bool = game_state != null and game_state.has_seal(sid)
		if broken:
			_atlas_map.draw_line(pc, pts[i], Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.48), 1.0, true)
			_atlas_map.draw_circle(pts[i], 3.4, COL_GOLD)
		else:
			_atlas_map.draw_arc(pts[i], 2.8, 0.0, TAU, 10, Color(dcol.r, dcol.g, dcol.b, 0.55), 1.1, true)
	var topo_lit: bool = game_state != null and game_state.topology_mastered
	if topo_lit:
		_atlas_map.draw_arc(pc, pr + 5.0, 0.0, TAU, 24, Color(COL_TOPO.r, COL_TOPO.g, COL_TOPO.b, 0.72), 1.1, true)
		_atlas_map.draw_circle(pc, 3.0, COL_TOPO)
	else:
		_atlas_map.draw_circle(pc, 2.0, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.45))

	var s_cnt: int = game_state.broken_seals.size() if game_state else 0
	var b_cnt: int = game_state.lit_beacons.size() if game_state else 1
	var t_cnt: int = game_state.collected_shards.size() if game_state else 0
	_atlas_map.draw_string(FONT_TITLE, Vector2(78.0, 31.0), "SCEAUX  %d / 5%s" % [s_cnt, (" + ★" if topo_lit else "")], HORIZONTAL_ALIGNMENT_LEFT, 124, 11, COL_TOPO if topo_lit else COL_GOLD)
	_atlas_map.draw_string(FONT_TITLE, Vector2(78.0, 48.0), "BALISES  %d / 10" % b_cnt, HORIZONTAL_ALIGNMENT_LEFT, 124, 11, COL_WHITE)
	_atlas_map.draw_string(FONT_TITLE, Vector2(78.0, 65.0), "THÉORÈMES  %d / 12" % t_cnt, HORIZONTAL_ALIGNMENT_LEFT, 124, 11, COL_GOLD if t_cnt >= 12 else COL_SLATE)
