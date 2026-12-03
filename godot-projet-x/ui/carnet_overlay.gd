class_name CarnetOverlay
extends Control

## Carnet de Terrain Voie A (Tab / M / Select) :
##   - Fond très opaque (0.95) masquant complètement le HUD et la barre de boss.
##   - En haut : carte nommée du Continuum (6 salles Ouest -> Est, losange blanc sur la salle actuelle, 4 Sceaux).
##   - En dessous : grille propre 2x4 (4 + 3 cartes centrées) sans débordement avec mini-diagrammes vectoriels animés
##     (100 % Node2D/Line2D/Sprite2D — ZÉRO _draw() !), titre champagne, règle intuitive 1 ligne et note mathématique italique.

signal closed()

var _diagram_holders: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_collect_diagrams()
	var btn_close: Button = get_node_or_null("Header/BtnCloseCarnet") as Button
	if btn_close:
		btn_close.pressed.connect(func() -> void: closed.emit())


func _collect_diagrams() -> void:
	_diagram_holders.clear()
	var cards_root: Node = get_node_or_null("CardsContainer")
	if cards_root == null:
		return
	for card in cards_root.get_children():
		var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D
		if diag:
			_diagram_holders.append({
				"kind": str(card.get_meta("diagram_kind", "")),
				"node": diag,
			})


func refresh_from_save(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return

	# 1. Mise à jour de la carte nommée du Continuum (6 salles)
	var map_root: Node = get_node_or_null("MapBand/MapNodes")
	if map_root:
		for room_id in NotebookCatalog.MAP_ORDER_WEST_TO_EAST:
			var slot: Control = map_root.get_node_or_null("Node_" + room_id) as Control
			if slot == null:
				continue
			var visited: bool = room_id in save_mgr.visited_rooms
			var is_current: bool = room_id == save_mgr.current_room_id
			var dot: ColorRect = slot.get_node_or_null("Dot") as ColorRect
			var diamond: Label = slot.get_node_or_null("CurrentDiamond") as Label
			var lbl: Label = slot.get_node_or_null("RoomLabel") as Label
			if dot:
				if is_current:
					dot.color = DomainRegistry.COLOR_CHALK
				elif visited:
					dot.color = DomainRegistry.COLOR_GOLD
				else:
					dot.color = Color(0.28, 0.33, 0.44, 0.55)
			if diamond:
				diamond.visible = is_current
			if lbl:
				if is_current:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
				elif visited:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				else:
					lbl.add_theme_color_override("font_color", Color(0.54, 0.59, 0.70, 0.52))

	# 2. Mise à jour des 4 Sceaux
	var alg_lit: bool = save_mgr.is_domain_awakened("ALGEBRA")
	var seal_w: Label = get_node_or_null("MapBand/SealsRow/SealAlg") as Label
	if seal_w:
		seal_w.text = "◆ = Algèbre" if alg_lit else "◇ = Algèbre"
		seal_w.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if alg_lit else Color(0.55, 0.60, 0.70, 0.55))

	# 3. Mise à jour des 7 cartes du Carnet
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


func _process(_delta: float) -> void:
	if not visible:
		return
	var t: float = Time.get_ticks_msec() * 0.0028
	for item in _diagram_holders:
		var kind: String = str(item["kind"])
		var d: Node2D = item["node"] as Node2D
		if not is_instance_valid(d):
			continue
		match kind:
			"balance":
				var a: Node2D = d.get_node_or_null("PlatA") as Node2D
				var b: Node2D = d.get_node_or_null("PlatB") as Node2D
				var dy: float = sin(t * 1.4) * 7.5
				if a:
					a.position.y = 4.0 + dy
				if b:
					b.position.y = 4.0 + dy
			"invert":
				var orb: Node2D = d.get_node_or_null("Orb") as Node2D
				if orb:
					orb.position.x = sin(t * 1.9) * 24.0
					orb.rotation = t * 2.5
			"equals":
				var ring: Node2D = d.get_node_or_null("Ring") as Node2D
				if ring:
					ring.rotation = t * 1.1
			"construct":
				var bar: Node2D = d.get_node_or_null("Bar") as Node2D
				var dot: Node2D = d.get_node_or_null("BounceDot") as Node2D
				if bar:
					bar.scale.x = 0.20 + 0.02 * sin(t * 2.0)
				if dot:
					dot.position.y = -14.0 - absf(sin(t * 2.4)) * 12.0
			"bridge":
				var la: Node2D = d.get_node_or_null("PlatA") as Node2D
				var lb: Node2D = d.get_node_or_null("PlatB") as Node2D
				var align: float = 0.5 + 0.5 * sin(t * 1.3)
				if la:
					la.position.y = lerpf(10.0, -2.0, align)
				if lb:
					lb.position.y = lerpf(-12.0, -2.0, align)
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
