class_name CarnetOverlay
extends Control

## Carnet de Terrain v2 (V1.3b — Grand Domaine Algèbre 10 Salles) :
##   - Fond très opaque (0.96) masquant complètement le HUD et la barre de boss.
##   - En haut : vraie Carte 2D Multi-Strates (Haut Y=0 / Milieu Y=1 / Bas Y=2) des 11 salles
##     aux coordonnées (X, Y) réelles, couloirs, raccourci Alg07 ↔ Alg03 (pointillé fermé / or ouvert),
##     icônes Sanctuaires '0', icône Secrète (si découverte), losange blanc '◆' actuel et 4 Sceaux.
##   - En dessous : 12 lois observables réparties proprement sur 2 pages 2×3 (6 cartes/page, zéro débordement)
##     avec mini-diagrammes vectoriels animés (100 % Node2D/Line2D/Sprite2D — ZÉRO _draw() !).

signal closed()

const CARDS_PER_PAGE: int = 6

var _diagram_holders: Array[Dictionary] = []
var _current_page: int = 0
var _total_pages: int = 2
var _card_nodes: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_collect_cards_and_diagrams()
	var btn_close: Button = get_node_or_null("Header/BtnCloseCarnet") as Button
	if btn_close:
		btn_close.pressed.connect(func() -> void: closed.emit())
	var btn_prev: Button = get_node_or_null("PageBar/BtnPrevPage") as Button
	var btn_next: Button = get_node_or_null("PageBar/BtnNextPage") as Button
	if btn_prev:
		btn_prev.pressed.connect(func() -> void: set_page(_current_page - 1))
	if btn_next:
		btn_next.pressed.connect(func() -> void: set_page(_current_page + 1))
	set_page(0)


func _collect_cards_and_diagrams() -> void:
	_diagram_holders.clear()
	_card_nodes.clear()
	var cards_root: Node = get_node_or_null("CardsContainer")
	if cards_root == null:
		return
	for entry in NotebookCatalog.ENTRIES:
		var eid: String = str(entry["id"])
		var card: Control = cards_root.get_node_or_null("Card_" + eid) as Control
		if card == null:
			continue
		_card_nodes.append(card)
		var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D
		if diag:
			_diagram_holders.append({
				"kind": str(card.get_meta("diagram_kind", "")),
				"node": diag,
			})
	_total_pages = maxi(1, int(ceil(float(_card_nodes.size()) / float(CARDS_PER_PAGE))))


func set_page(page_idx: int) -> void:
	_current_page = clampi(page_idx, 0, maxi(0, _total_pages - 1))
	var start_i: int = _current_page * CARDS_PER_PAGE
	var end_i: int = start_i + CARDS_PER_PAGE
	for i in range(_card_nodes.size()):
		_card_nodes[i].visible = (i >= start_i and i < end_i)
	var page_lbl: Label = get_node_or_null("PageBar/PageLabel") as Label
	if page_lbl:
		page_lbl.text = "PAGE  %d / %d" % [_current_page + 1, _total_pages]
	var btn_prev: Button = get_node_or_null("PageBar/BtnPrevPage") as Button
	var btn_next: Button = get_node_or_null("PageBar/BtnNextPage") as Button
	if btn_prev:
		btn_prev.disabled = (_current_page <= 0)
	if btn_next:
		btn_next.disabled = (_current_page >= _total_pages - 1)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		if _current_page < _total_pages - 1:
			set_page(_current_page + 1)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		if _current_page > 0:
			set_page(_current_page - 1)
			get_viewport().set_input_as_handled()


func refresh_from_save(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return

	var secret_discovered: bool = (
		("Alg06_ChambreDuTheoreme" in save_mgr.visited_rooms)
		or ("theorem_equilibrium_alg06" in save_mgr.reached_secrets)
		or ("secret_theorem_charges" in save_mgr.discovered_notebook)
	)

	# 1. Carte 2D Multi-Strates (11 salles aux coordonnées X, Y)
	var map_root: Node = get_node_or_null("MapBand/MapNodes")
	if map_root:
		for room_id in NotebookCatalog.ALL_ROOM_IDS:
			var rmeta: Dictionary = NotebookCatalog.get_room_meta(room_id)
			var slot: Control = map_root.get_node_or_null("Node_" + room_id) as Control
			if slot == null:
				continue
			var is_secret_room: bool = bool(rmeta.get("is_secret", false))
			if is_secret_room:
				slot.visible = secret_discovered
				if not secret_discovered:
					continue

			var visited: bool = room_id in save_mgr.visited_rooms
			var is_current: bool = room_id == save_mgr.current_room_id
			var box: Panel = slot.get_node_or_null("RoomBox") as Panel
			var diamond: Label = slot.get_node_or_null("CurrentDiamond") as Label
			var lbl: Label = slot.get_node_or_null("RoomLabel") as Label
			var badge: Label = slot.get_node_or_null("IconBadge") as Label

			if box:
				var sb: StyleBoxFlat = box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
				if is_current:
					sb.bg_color = Color(0.14, 0.17, 0.26, 0.98)
					sb.border_color = DomainRegistry.COLOR_CHALK
					sb.set_border_width_all(2)
				elif visited:
					sb.bg_color = Color(0.08, 0.10, 0.16, 0.96)
					sb.border_color = DomainRegistry.COLOR_GOLD
					sb.set_border_width_all(1)
				else:
					sb.bg_color = Color(0.036, 0.044, 0.072, 0.72)
					sb.border_color = Color(0.32, 0.37, 0.48, 0.44)
					sb.set_border_width_all(1)
				box.add_theme_stylebox_override("panel", sb)

			if diamond:
				diamond.visible = is_current
			if lbl:
				if is_current:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
				elif visited:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				else:
					lbl.add_theme_color_override("font_color", Color(0.52, 0.57, 0.68, 0.55))
			if badge:
				badge.modulate.a = 1.0 if (visited or is_current) else 0.42

	# Couloir secret Alg03 <-> Alg06
	var sec_corridor: CanvasItem = get_node_or_null("MapBand/CorridorsLayer/SecretCorridor_Alg06") as CanvasItem
	if sec_corridor:
		sec_corridor.visible = secret_discovered

	# 2. Raccourcis persistants (pointillés si fermés, or champagne continu si ouverts)
	var sc_layer: Node = get_node_or_null("MapBand/ShortcutsLayer")
	if sc_layer:
		for sc in NotebookCatalog.MAP_SHORTCUTS:
			var sid: String = str(sc["id"])
			var opened: bool = save_mgr.is_shortcut_opened(sid)
			var dashed: CanvasItem = sc_layer.get_node_or_null("Dashed_" + sid) as CanvasItem
			var solid: CanvasItem = sc_layer.get_node_or_null("Solid_" + sid) as CanvasItem
			var tick: Label = sc_layer.get_node_or_null("Tick_" + sid) as Label
			if dashed:
				dashed.visible = not opened
			if solid:
				solid.visible = opened
			if tick:
				tick.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if opened else Color(0.55, 0.60, 0.72, 0.48))

	# 3. Mise à jour des 4 Sceaux
	var alg_lit: bool = save_mgr.is_domain_awakened("ALGEBRA")
	var seal_w: Label = get_node_or_null("MapBand/SealsRow/SealAlg") as Label
	if seal_w:
		seal_w.text = "◆ = Algèbre" if alg_lit else "◇ = Algèbre"
		seal_w.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if alg_lit else Color(0.55, 0.60, 0.70, 0.55))

	# 4. Mise à jour des 12 cartes du Carnet
	var cards_root: Node = get_node_or_null("CardsContainer")
	var discovered_count: int = 0
	if cards_root:
		for entry in NotebookCatalog.ENTRIES:
			var eid: String = str(entry["id"])
			var card: Panel = cards_root.get_node_or_null("Card_" + eid) as Panel
			if card == null:
				continue
			var unlocked: bool = eid in save_mgr.discovered_notebook
			if unlocked:
				discovered_count += 1
			var title_lbl: Label = card.get_node_or_null("TitleLabel") as Label
			var rule_lbl: Label = card.get_node_or_null("RuleLabel") as Label
			var note_lbl: Label = card.get_node_or_null("MathNoteLabel") as Label
			var sym_lbl: Label = card.get_node_or_null("SymbolBadge") as Label
			var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D

			if unlocked:
				card.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if title_lbl:
					title_lbl.text = str(entry["title"])
				if rule_lbl:
					rule_lbl.text = str(entry["intuitive_rule"])
				if note_lbl:
					note_lbl.text = str(entry["math_note"])
				if sym_lbl:
					sym_lbl.text = str(entry["symbol"])
					sym_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				if diag:
					diag.modulate = Color.WHITE
			else:
				card.modulate = Color(0.72, 0.76, 0.84, 0.62)
				if title_lbl:
					title_lbl.text = "Axiome non observé"
				if rule_lbl:
					rule_lbl.text = "Explorez le Continuum pour révéler cette loi."
				if note_lbl:
					note_lbl.text = "·  ·  ·"
				if sym_lbl:
					sym_lbl.text = "◇"
					sym_lbl.add_theme_color_override("font_color", Color(0.56, 0.61, 0.72, 0.60))
				if diag:
					diag.modulate = Color(0.45, 0.50, 0.60, 0.25)

	var count_lbl: Label = get_node_or_null("Header/ProgressLabel") as Label
	if count_lbl:
		count_lbl.text = "%d / %d  LOIS OBSERVÉES   ·   %d / 4  SCEAUX" % [
			discovered_count, NotebookCatalog.ENTRIES.size(), save_mgr.awakened_domains.size()
		]
	set_page(_current_page)


func _process(_delta: float) -> void:
	if not visible:
		return
	var t: float = Time.get_ticks_msec() * 0.0028
	for item in _diagram_holders:
		var kind: String = str(item["kind"])
		var d: Node2D = item["node"] as Node2D
		if not is_instance_valid(d) or not d.is_visible_in_tree():
			continue
		match kind:
			"balance":
				var a: Node2D = d.get_node_or_null("PlatA") as Node2D
				var b: Node2D = d.get_node_or_null("PlatB") as Node2D
				var dy: float = sin(t * 1.5) * 8.0
				if a:
					a.position.y = 4.0 + dy
				if b:
					b.position.y = 4.0 - dy
			"invert":
				var orb: Node2D = d.get_node_or_null("Orb") as Node2D
				if orb:
					orb.position.x = sin(t * 1.9) * 26.0
					orb.rotation = t * 2.5
			"cancel_zero":
				var gp: Node2D = d.get_node_or_null("GlyphP") as Node2D
				var gm: Node2D = d.get_node_or_null("GlyphM") as Node2D
				var ring: Node2D = d.get_node_or_null("BurstRing") as Node2D
				var u: float = fmod(t * 0.65, 1.0)
				if gp:
					gp.position.x = lerpf(-34.0, -4.0, minf(1.0, u * 1.4))
				if gm:
					gm.position.x = lerpf(34.0, 4.0, minf(1.0, u * 1.4))
				if ring:
					var sc: float = lerpf(0.06, 0.22, clampf((u - 0.55) / 0.45, 0.0, 1.0))
					ring.scale = Vector2(sc, sc)
					ring.modulate.a = 1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0)
			"double_neg":
				var target: Node2D = d.get_node_or_null("FlipGlyph") as Node2D
				if target:
					target.rotation = sin(t * 1.8) * 0.45
					var flip_on: bool = sin(t * 1.8) > 0.0
					target.modulate = DomainRegistry.COLOR_CHALK if flip_on else DomainRegistry.COLOR_GOLD
			"construct":
				var bar: Node2D = d.get_node_or_null("Bar") as Node2D
				var dot: Node2D = d.get_node_or_null("BounceDot") as Node2D
				if bar:
					bar.scale.x = 0.20 + 0.02 * sin(t * 2.0)
				if dot:
					dot.position.y = -12.0 - absf(sin(t * 2.4)) * 11.0
			"multiplier_2x":
				var ca: Node2D = d.get_node_or_null("CloneA") as Node2D
				var cb: Node2D = d.get_node_or_null("CloneB") as Node2D
				var sp: float = 16.0 + (0.5 + 0.5 * sin(t * 1.5)) * 26.0
				if ca:
					ca.position.x = -sp
				if cb:
					cb.position.x = sp
			"bridge":
				var la: Node2D = d.get_node_or_null("PlatA") as Node2D
				var lb: Node2D = d.get_node_or_null("PlatB") as Node2D
				var align: float = 0.5 + 0.5 * sin(t * 1.3)
				if la:
					la.position.y = lerpf(10.0, -2.0, align)
				if lb:
					lb.position.y = lerpf(-12.0, -2.0, align)
			"binomial":
				var dx: Node2D = d.get_node_or_null("BinX") as Node2D
				var db: Node2D = d.get_node_or_null("BinB") as Node2D
				if dx:
					dx.position.y = sin(t * 1.8) * 7.0
				if db:
					db.position.y = -sin(t * 1.8) * 7.0
			"theorem_secret":
				var st: Node2D = d.get_node_or_null("Stele") as Node2D
				if st:
					st.position.y = sin(t * 1.4) * 4.0
			"resonance_heal":
				var halo: Node2D = d.get_node_or_null("Halo") as Node2D
				if halo:
					var s: float = 0.20 + 0.05 * sin(t * 2.0)
					halo.scale = Vector2(s, s)
			"boss":
				var astro: Node2D = d.get_node_or_null("Astro") as Node2D
				var tl: Node2D = d.get_node_or_null("TermL") as Node2D
				var tr: Node2D = d.get_node_or_null("TermR") as Node2D
				if astro:
					astro.rotation = t * 0.9
				if tl:
					tl.position.y = sin(t * 1.6) * 5.0
				if tr:
					tr.position.y = -sin(t * 1.6) * 5.0
			"axiom":
				var seal: Node2D = d.get_node_or_null("Seal") as Node2D
				if seal:
					seal.rotation = sin(t * 1.2) * 0.14
					var sc: float = 0.16 + 0.014 * sin(t * 2.2)
					seal.scale = Vector2(sc, sc)
