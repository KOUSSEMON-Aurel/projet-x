class_name PauseAndCarnet
extends Control

## Menu Pause + Contrôles + Carnet de Terrain vectoriel (Tab) avec Vue Schématique de l'Atlas en direct.

signal resume_requested()
signal return_origin_requested()
signal volume_changed(vol: float)
signal free_mode_toggled(enabled: bool)
signal fullscreen_toggled()
signal fast_travel_requested(beacon_id: String, pos: Vector2, k: int)
signal open_labo_requested()
signal quit_requested()

const FONT_TITLE: Font = preload("res://assets/fonts/STIXTwoText-Regular.ttf")
const COL_BG := Color(0.016, 0.022, 0.044, 0.90)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.58, 0.68, 0.82, 0.86)
const COL_AMBER := Color(1.00, 0.42, 0.22, 0.96)

var game_state: GameState = null
var math_field: MathField = null
var manifest_ref: Dictionary = {}
var hero_pos: Vector2 = Vector2.ZERO

var mode: String = "" # "", "pause", "carnet", "controls"
var _carnet_tab: int = 0 # 0 = Atlas, 1 = Lois & Pouvoirs

var _pause_box: Control = null
var _controls_box: Control = null
var _carnet_box: Control = null
var _atlas_map: Control = null
var _laws_label: RichTextLabel = null
var _vol_label: Label = null
var _vol_slider: HSlider = null
var _free_mode_btn: Button = null
var _fullscreen_btn: Button = null
var _beacon_hit_spots: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = COL_BG
	add_child(bg)

	# --- 1. PAUSE ---
	_pause_box = VBoxContainer.new()
	_pause_box.set_anchors_preset(Control.PRESET_CENTER)
	_pause_box.offset_left = -220; _pause_box.offset_right = 220
	_pause_box.offset_top = -225; _pause_box.offset_bottom = 225
	_pause_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_box.add_theme_constant_override("separation", 12)
	add_child(_pause_box)

	var pt := Label.new()
	pt.text = "P A U S E"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_override("font", FONT_TITLE)
	pt.add_theme_font_size_override("font_size", 32)
	pt.add_theme_color_override("font_color", COL_GOLD)
	_pause_box.add_child(pt)

	_add_btn(_pause_box, "Reprendre", func() -> void: resume_requested.emit())
	_add_btn(_pause_box, "Carnet & Atlas  [Tab]", func() -> void: open_mode("carnet"))
	_add_btn(_pause_box, "Contrôles", func() -> void: open_mode("controls"))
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
	_vol_label.custom_minimum_size = Vector2(105, 22)
	_vol_label.add_theme_font_size_override("font_size", 14)
	_vol_label.add_theme_color_override("font_color", COL_SLATE)
	vrow.add_child(_vol_label)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0; _vol_slider.max_value = 100.0; _vol_slider.step = 5.0; _vol_slider.value = 85.0
	_vol_slider.custom_minimum_size = Vector2(150, 22)
	_vol_slider.value_changed.connect(func(v: float) -> void:
		_vol_label.text = "Volume %d %%" % int(v)
		volume_changed.emit(v / 100.0)
	)
	vrow.add_child(_vol_slider)
	_pause_box.add_child(vrow)

	_add_btn(_pause_box, "Mode Labo_Slice02 (témoin)", func() -> void: open_labo_requested.emit())
	_add_btn(_pause_box, "Quitter", func() -> void: quit_requested.emit())

	# --- 2. CONTRÔLES ---
	_controls_box = VBoxContainer.new()
	_controls_box.set_anchors_preset(Control.PRESET_CENTER)
	_controls_box.offset_left = -360; _controls_box.offset_right = 360
	_controls_box.offset_top = -245; _controls_box.offset_bottom = 245
	_controls_box.add_theme_constant_override("separation", 10)
	add_child(_controls_box)

	var ct := Label.new()
	ct.text = "C O N T R Ô L E S   (AZERTY / QWERTY / MANETTE)"
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ct.add_theme_font_override("font", FONT_TITLE)
	ct.add_theme_font_size_override("font_size", 22)
	ct.add_theme_color_override("font_color", COL_GOLD)
	_controls_box.add_child(ct)

	var cl := Label.new()
	cl.text = (
		"Déplacement            :  Q / D (A / D) ou ← / →    |  Stick G / D-Pad\n"
		+ "Haut / Bas / Visée     :  Z / S (W / S) / Souris    |  Stick G\n"
		+ "Saut / Double-Saut ^   :  Espace                    |  A (Croix)\n"
		+ "Descendre (Origine)    :  S + Espace (ou Plan k)    |  Bas + A\n"
		+ "Esquive (i-frames)     :  Shift                     |  B (Rond)\n"
		+ "Frappe / Parade / Pogo :  Clic Gauche / J           |  X (Carré)\n"
		+ "Saisir Opérateur [ ]   :  Clic Droit / E (maintien) |  LT / L2\n"
		+ "Inverser j (j → −j)    :  G                         |  Y (Triangle)\n"
		+ "Vecteur Projection v   :  F (maintenir → relâcher)  |  RT / R2\n"
		+ "Glissement Plan k      :  C (B sens inverse)        |  RB / R1\n"
		+ "Rotation Complexe ×i   :  X                         |  L3\n"
		+ "Curseur 4D w           :  Molette / 1 & 2 / A & T   |  —\n"
		+ "Soin Résonance         :  H                         |  R3\n"
		+ "Zoom Caméra (3 modes)  :  V / Clic Molette          |  LB / L1\n"
		+ "Carnet / Atlas         :  Tab                       |  Select\n"
		+ "Plein Écran            :  F11 (ou menu Pause)       |  —\n"
		+ "Debug Perf / Ralenti   :  F3 / F4 · R Reset · F1 Aide"
	)
	cl.add_theme_font_size_override("font_size", 14)
	cl.add_theme_color_override("font_color", COL_WHITE)
	_controls_box.add_child(cl)
	_add_btn(_controls_box, "Retour", func() -> void: resume_requested.emit())

	# --- 3. CARNET & ATLAS ---
	_carnet_box = VBoxContainer.new()
	_carnet_box.set_anchors_preset(Control.PRESET_CENTER)
	_carnet_box.offset_left = -460; _carnet_box.offset_right = 460
	_carnet_box.offset_top = -275; _carnet_box.offset_bottom = 275
	_carnet_box.add_theme_constant_override("separation", 10)
	add_child(_carnet_box)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 30)
	_carnet_box.add_child(tabs)
	_add_btn(tabs, "I. VUE DE L'ATLAS", func() -> void: set_carnet_tab(0))
	_add_btn(tabs, "II. LOIS & POUVOIRS", func() -> void: set_carnet_tab(1))
	_add_btn(tabs, "Fermer [Tab]", func() -> void: resume_requested.emit())

	_atlas_map = Control.new()
	_atlas_map.custom_minimum_size = Vector2(920, 460)
	_atlas_map.size = Vector2(920, 460)
	_atlas_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_atlas_map.draw.connect(_draw_atlas_schematic)
	_atlas_map.gui_input.connect(_on_atlas_map_input)
	_carnet_box.add_child(_atlas_map)

	_laws_label = RichTextLabel.new()
	_laws_label.custom_minimum_size = Vector2(900, 440)
	_laws_label.bbcode_enabled = true
	_laws_label.visible = false
	_laws_label.add_theme_font_size_override("normal_font_size", 15)
	_carnet_box.add_child(_laws_label)


func _add_btn(parent: Control, txt: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.flat = true
	b.add_theme_font_override("font", FONT_TITLE)
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", COL_SLATE)
	b.add_theme_color_override("font_hover_color", COL_GOLD)
	b.add_theme_color_override("font_focus_color", COL_WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.20, 0.55)
	sb.border_color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.80)
	sb.border_width_bottom = 1
	sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 4; sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("focus", sb)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func open_mode(new_mode: String, h_pos: Vector2 = Vector2.ZERO) -> void:
	mode = new_mode
	hero_pos = h_pos
	visible = not mode.is_empty()
	_pause_box.visible = (mode == "pause")
	_controls_box.visible = (mode == "controls")
	_carnet_box.visible = (mode == "carnet")
	if mode == "pause" and game_state:
		_vol_slider.set_value_no_signal(game_state.master_volume * 100.0)
		_vol_label.text = "Volume %d %%" % int(game_state.master_volume * 100.0)
		_sync_free_mode_btn()
		sync_fullscreen_btn()
	elif mode == "carnet":
		_refresh_laws_text()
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp: Vector2 = (event as InputEventMouseButton).position
		for sp in _beacon_hit_spots:
			if mp.distance_to(sp["map_pos"] as Vector2) <= 20.0:
				fast_travel_requested.emit(str(sp["id"]), sp["world_pos"] as Vector2, int(sp["k"]))
				return


func close_all() -> void:
	open_mode("")


func set_carnet_tab(idx: int) -> void:
	_carnet_tab = idx
	_atlas_map.visible = (idx == 0)
	_laws_label.visible = (idx == 1)
	if idx == 0:
		_atlas_map.queue_redraw()
	else:
		_refresh_laws_text()


func _refresh_laws_text() -> void:
	var tag := func(k: String, hint: String) -> String:
		if game_state and game_state.is_power_awakened(k):
			return "[color=#F2D29B][ÉVEILLÉ][/color]"
		if game_state and game_state.is_power_unlocked(k):
			return "[color=#6ED6A8][ACQUIS][/color]"
		return "[color=#6A7B94][VERROUILLÉ — %s][/color]" % hint
	_laws_label.text = (
		"\n[color=#F2D29B]LOIS DU REPÈRE LOCAL[/color] — Éveille les 5 Autels dans l'Atlas ouvert (ou active le Mode Libre en Pause).\n\n"
		+ "• [b]Opérateurs  [ − ] [ + ] [ ×2 ] [ ÷2 ] [ = ][/b]  (Clic D / E)  %s\n" % tag.call("operator", "Origine")
		+ "   Inverse polarité & courbes, double un segment, scinde une suite, ou lie deux ennemis.\n\n"
		+ "• [b]Inversion  j → −j[/b]  (G / Y)  %s\n" % tag.call("j_flip", "Autel Ouest · Algèbre")
		+ "   Retourne le vecteur vertical local pendant 3.0 s (rappel automatique en sécurité au-delà de 520 px).\n\n"
		+ "• [b]Vecteur Projection  v = Δx·i + Δy·j[/b]  (F / RT)  %s\n" % tag.call("vector", "Autel Nord · Analyse")
		+ "   Ouvre le repère local en ralenti 0.22× et projette l'Astrolabe vers le fantôme bleu (reset sur parade/kill).\n\n"
		+ "• [b]Rotation Complexe  ×i  (90°)[/b]  (X / L3)  %s\n" % tag.call("complex_rot", "Autel Est · Polaire")
		+ "   Pivote de 90° les miroirs optiques, la vitesse aérienne, les projectiles et les boucliers-miroirs.\n\n"
		+ "• [b]Glissement Plan  k ∈ {−1, 0, +1}[/b]  (C / RB)  %s\n" % tag.call("k_shift", "Autel Sud · Descente")
		+ "   Traverse les feuillets parallèles pour franchir les gouffres ou esquiver les rayons d'un autre plan.\n\n"
		+ "• [b]Curseur 4D  w ∈ [−1, +1][/b]  (Molette / 1 & 2)  %s\n" % tag.call("w_slice", "Autel Sud · Cœur")
		+ "   Fait glisser la coupe 2D des hyper-plateformes et verrouille les Sentinelles-Tesseract (dégâts ×1.6).\n\n"
		+ "[color=#8FA6C4]Sceaux : %d / 4   ·   Balises : %d / 6   ·   Puzzles : %d / 4   ·   Superpositions : %d / 4   ·   Parades : %d[/color]" % [
			game_state.broken_seals.size() if game_state else 0,
			game_state.lit_beacons.size() if game_state else 1,
			game_state.solved_puzzles.size() if game_state else 0,
			game_state.activated_superpositions.size() if game_state else 0,
			game_state.parry_count if game_state else 0,
		]
	)


func _world_to_map(wp: Vector2) -> Vector2:
	var sz := _atlas_map.size
	var wmin := Vector2(-3500.0, -1600.0)
	var wmax := Vector2(3500.0, 1400.0)
	var u: float = clampf((wp.x - wmin.x) / (wmax.x - wmin.x), 0.0, 1.0)
	var v: float = clampf((wp.y - wmin.y) / (wmax.y - wmin.y), 0.0, 1.0)
	return Vector2(lerpf(52.0, sz.x - 52.0, u), lerpf(38.0, sz.y - 46.0, v))


func _draw_atlas_schematic() -> void:
	var sz := _atlas_map.size
	_atlas_map.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.012, 0.016, 0.032, 0.96), true)
	_atlas_map.draw_rect(Rect2(Vector2.ZERO, sz), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42), false, 1.2)

	# Géodésiques
	if math_field:
		for g in math_field.geodesics:
			var p0: Vector2 = g["p0"]; var c: Vector2 = g["c"]; var p1: Vector2 = g["p1"]
			var col: Color = g["color"]
			col.a = 0.48
			var prev := _world_to_map(p0)
			for i in range(1, 16):
				var u: float = float(i) / 15.0
				var cur := _world_to_map((1 - u) * (1 - u) * p0 + 2 * (1 - u) * u * c + u * u * p1)
				_atlas_map.draw_line(prev, cur, col, 1.5, true)
				prev = cur

	# 1. Axes, courbes, anneaux polaires
	for ax in manifest_ref.get("elastic_axes", []):
		_atlas_map.draw_line(_world_to_map(Vector2(float(ax["x0"]), float(ax["y"]))), _world_to_map(Vector2(float(ax["x1"]), float(ax["y"]))), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.78), 2.2, true)
	for cr in manifest_ref.get("curve_rails_analysis", []):
		var x0: float = float(cr["x0"]); var x1: float = float(cr["x1"]); var by: float = float(cr["base_y"])
		var amp: float = float(cr["amp"]); var fq: float = float(cr.get("freq", 0.005)); var typ: String = str(cr.get("type", "sine"))
		var pprev := Vector2.ZERO
		for i in range(17):
			var u: float = float(i) / 16.0
			var x: float = lerpf(x0, x1, u)
			var y: float = by + (amp * (1.0 - (u * 2.0 - 1.0) * (u * 2.0 - 1.0)) if typ == "parabola" else amp * sin((x - x0) * fq))
			var mp := _world_to_map(Vector2(x, y))
			if i > 0:
				_atlas_map.draw_line(pprev, mp, MathField.COL_ANA, 1.8, true)
			pprev = mp
	for pr in manifest_ref.get("polar_rings", []):
		var mp := _world_to_map(Vector2(float(pr["cx"]), float(pr["cy"])))
		_atlas_map.draw_arc(mp, float(pr["radius"]) * 0.088, 0.0, TAU, 24, MathField.COL_TRI, 1.6, true)
	for sn in manifest_ref.get("superposition_nodes", []):
		var mp := _world_to_map(Vector2(float(sn["x"]), float(sn["y"])))
		var act := game_state != null and game_state.activated_superpositions.has(str(sn["id"]))
		_atlas_map.draw_circle(mp, 4.5, COL_GOLD if act else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.65))

	# 5 Autels d'Éveil
	for al in manifest_ref.get("power_altars", []):
		var mp := _world_to_map(Vector2(float(al["x"]), float(al["y"])))
		var pkey: String = str(al.get("power", ""))
		var done: bool = game_state != null and game_state.is_power_unlocked(pkey)
		var ac := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.45) if done else COL_GOLD
		_atlas_map.draw_rect(Rect2(mp - Vector2(4, 4), Vector2(8, 8)), ac, false, 1.4)

	# 6 Balises-Sanctuaires (cliquables pour voyage rapide quand allumées !)
	_beacon_hit_spots.clear()
	for bc in manifest_ref.get("anchor_beacons", []):
		var bid: String = str(bc.get("id", ""))
		var wp := Vector2(float(bc["x"]), float(bc["y"]))
		var mp := _world_to_map(wp)
		var lit: bool = game_state != null and game_state.is_beacon_lit(bid)
		if lit:
			var r: float = 6.5
			var poly := PackedVector2Array([mp + Vector2(0, -r), mp + Vector2(r * 0.8, 0), mp + Vector2(0, r), mp + Vector2(-r * 0.8, 0)])
			_atlas_map.draw_colored_polygon(poly, COL_GOLD)
			_atlas_map.draw_arc(mp, 11.5, 0.0, TAU, 16, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55), 1.1, true)
			_beacon_hit_spots.append({"id": bid, "map_pos": mp, "world_pos": wp, "k": int(bc.get("k", 0))})
		else:
			_atlas_map.draw_circle(mp, 3.0, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.55))

	# 4 Pôles / Sceaux + Origine (coordonnées resserrées 1.0)
	var labels := [
		["L'ORIGINE", Vector2(0, -240), COL_WHITE, game_state != null and game_state.final_boss_defeated, 26.0],
		["ALGÈBRE · =", Vector2(-2760, -140), MathField.COL_ALG, game_state != null and game_state.has_seal("algebra"), 30.0],
		["ANALYSE · ∫", Vector2(80, -1320), MathField.COL_ANA, game_state != null and game_state.has_seal("analysis"), -22.0],
		["POLAIRE · (r,θ)", Vector2(2860, -120), MathField.COL_TRI, game_state != null and game_state.has_seal("polar"), 38.0],
		["3D k / 4D w", Vector2(180, 1080), MathField.COL_DIM, game_state != null and game_state.has_seal("dimensions"), 28.0],
	]
	for lb in labels:
		var mp := _world_to_map(lb[1])
		var lit: bool = bool(lb[3])
		var col: Color = COL_GOLD if lit else (lb[2] as Color)
		_atlas_map.draw_arc(mp, 11.0, 0.0, TAU, 20, col, 2.0, true)
		if lit:
			_atlas_map.draw_circle(mp, 4.5, COL_GOLD)
		_atlas_map.draw_string(FONT_TITLE, mp + Vector2(-56, float(lb[4])), str(lb[0]), HORIZONTAL_ALIGNMENT_CENTER, 112, 12, col)

	# Légende discrète de voyage rapide
	_atlas_map.draw_string(FONT_TITLE, Vector2(18, sz.y - 12), "◆ Balise allumée (cliquer pour voyager)    □ Autel d'Éveil    ○ Sceau d'Axiome", HORIZONTAL_ALIGNMENT_LEFT, sz.x - 36, 11, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.78))

	# Position du héros
	var hp_m := _world_to_map(hero_pos)
	_atlas_map.draw_circle(hp_m, 5.5, COL_WHITE)
	_atlas_map.draw_arc(hp_m, 9.5, 0.0, TAU, 16, COL_GOLD, 1.5, true)
