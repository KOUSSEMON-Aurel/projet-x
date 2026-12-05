class_name WorldManager
extends Node2D

## Gestionnaire du Continuum V1 Jalon 1 :
##   - Charge bord-à-bord les 6 salles continues (OriginCore ↔ Alg01..Alg05) sans aucun portail.
##   - Conserve l'état persistant du héros (PV, Résonance, propriété stockée).
##   - Pilote la sauvegarde JSON, le Carnet de Terrain 2x3/2x4, le Menu Pause, l'audio 7C et l'Onde d'Axiome.

static var pending_boot_mode: String = "new" # "new" ou "continue"

@onready var room_slot: Node2D = $CurrentRoomSlot
@onready var hero: HeroController = $Hero
@onready var camera: Camera2D = $Hero/Camera2D
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect
@onready var transition_rect: ColorRect = $TransitionLayer/FadeRect

# HUD minimaliste diégétique (masqué lorsque le Carnet est ouvert)
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var impulse_charges_lbl: Label = $HudLayer/TopLeft/ImpulseCharges
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var room_banner: Label = $HudLayer/RoomBanner
@onready var carnet_toast: Label = $HudLayer/CarnetToast

# Overlays propres (Carnet + Pause + Commandes)
@onready var carnet_overlay: CarnetOverlay = $OverlayLayer/CarnetOverlay
@onready var pause_menu: Control = $OverlayLayer/PauseMenu
@onready var controls_panel: Control = $OverlayLayer/ControlsPanel

var save_mgr: SaveManager = SaveManager.new()
var current_room: ContinuumRoom = null
var _is_transitioning: bool = false
var _is_paused: bool = false
var _carnet_open: bool = false
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _edge_grace_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$CurrentRoomSlot.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Hero.process_mode = Node.PROCESS_MODE_PAUSABLE

	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_absorbed.connect(_on_hero_property_absorbed)
	hero.equality_constructed.connect(_on_hero_equality_constructed)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)
	hero.property_system.impulse_charges_changed.connect(_on_impulse_charges_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	controls_panel.visible = false
	carnet_overlay.visible = false
	carnet_toast.visible = false
	transition_rect.color.a = 0.0

	_wire_pause_menu()
	carnet_overlay.closed.connect(_on_carnet_closed)

	# Démarrage selon choix Écran Titre (Continuer vs Nouvelle Équation)
	if pending_boot_mode == "continue" and save_mgr.load_from_file():
		hero.first_absorption_slow = not save_mgr.has_ever_absorbed
		hero.property_system.set_max_impulse_charges(save_mgr.max_impulse_charges)
		hero.property_system.set_held_property(save_mgr.get_property_enum())
		hero.hp = clampi(save_mgr.hero_hp, 1, hero.max_hp)
		load_room_immediate(save_mgr.current_room_id, save_mgr.checkpoint_pos if save_mgr.current_room_id == save_mgr.checkpoint_room_id else Vector2.ZERO)
	else:
		save_mgr.reset_new_game()
		hero.first_absorption_slow = true
		hero.property_system.set_max_impulse_charges(2)
		hero.property_system.reset()
		hero.hp = hero.max_hp
		save_mgr.save_to_file()
		load_room_immediate("OriginCore", Vector2.ZERO)

	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(hero.property_system.resonance, PropertySystem.MAX_RESONANCE)
	_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)


func _wire_pause_menu() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_carnet: Button = pause_menu.get_node_or_null("Card/Buttons/BtnCarnet") as Button
	var btn_controls: Button = pause_menu.get_node_or_null("Card/Buttons/BtnControls") as Button
	var btn_title: Button = pause_menu.get_node_or_null("Card/Buttons/BtnTitle") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	var btn_ctrl_back: Button = controls_panel.get_node_or_null("Card/BtnCloseControls") as Button

	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_carnet:
		btn_carnet.pressed.connect(func() -> void:
			set_paused(false)
			set_carnet_open(true)
		)
	if btn_controls:
		btn_controls.pressed.connect(func() -> void:
			pause_menu.visible = false
			controls_panel.visible = true
			if btn_ctrl_back:
				btn_ctrl_back.grab_focus()
		)
	if btn_ctrl_back:
		btn_ctrl_back.pressed.connect(func() -> void:
			controls_panel.visible = false
			pause_menu.visible = true
			if btn_resume:
				btn_resume.grab_focus()
		)
	if btn_title:
		btn_title.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://ui/TitleScene.tscn")
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_is_paused = paused
	if paused and _carnet_open:
		_carnet_open = false
		carnet_overlay.visible = false
	controls_panel.visible = false
	pause_menu.visible = paused
	get_tree().paused = paused or _carnet_open
	hud_layer.visible = not _carnet_open
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func set_carnet_open(open: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_carnet_open = open
	if open:
		_is_paused = false
		pause_menu.visible = false
		controls_panel.visible = false
		carnet_overlay.refresh_from_save(save_mgr)
		carnet_overlay.visible = true
	else:
		carnet_overlay.visible = false
	# Règle Section 3.4 : le Carnet masque COMPLÈTEMENT le HUD et la barre du boss lorsqu'il est ouvert !
	hud_layer.visible = not open
	get_tree().paused = _is_paused or _carnet_open


func _on_carnet_closed() -> void:
	set_carnet_open(false)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("open_carnet") and not _is_transitioning:
		set_carnet_open(not _carnet_open)
		return

	if Input.is_action_just_pressed("pause_menu") and not _is_transitioning:
		if _carnet_open:
			set_carnet_open(false)
		elif controls_panel.visible:
			controls_panel.visible = false
			pause_menu.visible = true
		else:
			set_paused(not _is_paused)
		return

	if _banner_timer > 0.0:
		_banner_timer -= delta
		room_banner.visible = true
		room_banner.modulate.a = clampf(_banner_timer * 1.1, 0.0, 1.0)
	else:
		room_banner.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		carnet_toast.visible = true
		carnet_toast.modulate.a = clampf(_toast_timer * 1.2, 0.0, 1.0)
	else:
		carnet_toast.visible = false


func _physics_process(delta: float) -> void:
	if _is_transitioning or _is_paused or _carnet_open or current_room == null:
		return
	if _edge_grace_timer > 0.0:
		_edge_grace_timer -= delta
		return

	# Détection de transition bord-à-bord continue (ZÉRO portail)
	if not current_room.edge_west_room.is_empty() and hero.global_position.x <= 34.0:
		transition_to_room(current_room.edge_west_room, "east")
	elif not current_room.edge_east_room.is_empty() and hero.global_position.x >= current_room.room_size.x - 34.0:
		transition_to_room(current_room.edge_east_room, "west")


func transition_to_room(target_room_id: String, entered_from_side: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if juice:
		juice.clear_hitstop()

	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
		var spawn: Vector2 = meta["spawn_default"]
		var face: int = 1
		if entered_from_side == "east":
			spawn = meta["spawn_from_east"]
			face = -1
		elif entered_from_side == "west":
			spawn = meta["spawn_from_west"]
			face = 1
		load_room_immediate(target_room_id, spawn, face)
		_save_current_progress()
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func load_room_immediate(target_room_id: String, spawn_override: Vector2 = Vector2.ZERO, face_dir: int = 0) -> ContinuumRoom:
	if juice:
		juice.clear_hitstop()

	# Nettoyage propre des projectiles / constructions flottants
	for grp in ["constructs", "parryable"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n) and (n is MinusOrbProjectile or n is ConstructionEquality):
				n.queue_free()

	if is_instance_valid(current_room):
		current_room.queue_free()
		current_room = null

	boss_hud.visible = false

	var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
	var scene_res: PackedScene = load(str(meta["scene"])) as PackedScene
	var inst: ContinuumRoom = scene_res.instantiate() as ContinuumRoom
	room_slot.add_child(inst)
	current_room = inst

	save_mgr.current_room_id = target_room_id
	save_mgr.mark_visited(target_room_id)

	# Connexion des événements de salle
	current_room.mob_count_changed.connect(_on_room_mob_count_changed)
	current_room.mechanism_discovered.connect(_on_mechanism_discovered)
	current_room.checkpoint_reached.connect(_on_checkpoint_reached)
	current_room.secret_reached.connect(_on_secret_reached)
	current_room.boss_spawned.connect(_on_room_boss_spawned)
	current_room.boss_victory_triggered.connect(_on_boss_victory_axiom_wave)

	var spawn_pos: Vector2 = spawn_override if spawn_override != Vector2.ZERO else (meta["spawn_default"] as Vector2)
	hero.place_in_room(spawn_pos, face_dir)
	var ml: int = 64 if current_room.has_west_wall else 0
	var mr: int = 74 if current_room.has_east_wall else 0
	hero.set_camera_limits(current_room.room_size, ml, mr)
	juice.set_room_bounds(current_room.room_size)
	audio.set_domain(current_room.domain_id)
	hero.property_system.refill_impulse_charges()

	current_room.configure_room(hero, juice, save_mgr)
	juice.set_combat_focus(current_room.auto_combat_focus and current_room.get_alive_enemy_count() > 0)
	if not current_room.is_boss_room:
		_show_room_banner(current_room.room_title)
	return current_room


func _on_room_mob_count_changed(remaining: int) -> void:
	if remaining <= 0:
		juice.set_combat_focus(false)


func _on_mechanism_discovered(entry_id: String) -> void:
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
		_save_current_progress()


func _on_checkpoint_reached(room_id: String, pos: Vector2) -> void:
	save_mgr.set_checkpoint(room_id, pos)
	_save_current_progress()
	_show_carnet_toast("0  ·  ÉQUILIBRE SAUVEGARDÉ")


func _on_secret_reached(secret_id: String) -> void:
	if save_mgr.mark_secret(secret_id):
		_save_current_progress()
		_show_room_banner("BELVÉDÈRE D'ORIGINE  ·  ÉCLAT RECUEILLI")


func _on_room_boss_spawned(boss: BossSovereignEquation) -> void:
	juice.set_combat_focus(true)
	boss_hud.visible = true
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	_on_boss_hp_changed(boss.hp, boss.max_hp, boss.phase)
	_on_boss_eq_changed(0.0)


func _on_boss_victory_axiom_wave() -> void:
	boss_hud.visible = false
	juice.set_combat_focus(false)
	save_mgr.mark_boss_defeated("sovereign_equation")
	save_mgr.awaken_domain("ALGEBRA")
	save_mgr.discover_notebook("boss_sovereign_equation")
	save_mgr.discover_notebook("axiom_wave_algebra")
	_save_current_progress()
	_show_room_banner("ONDE D'AXIOME  ·  ALGÈBRE ÉVEILLÉE")
	_show_carnet_toast("1er SCEAU ÉVEILLÉ  ·  RETOUR À L'ORIGINE")


func _on_hero_property_absorbed(prop: PropertySystem.PropertyType) -> void:
	save_mgr.has_ever_absorbed = true
	save_mgr.set_property_from_enum(prop)
	var entry_id: String = "prop_invert" if prop == PropertySystem.PropertyType.NEGATE else "prop_balance"
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
	_save_current_progress()


func _on_hero_equality_constructed() -> void:
	if save_mgr.discover_notebook("construct_equality"):
		_show_carnet_toast("CARNET  ·  Construction =")
		_save_current_progress()


func _on_hero_died() -> void:
	if _is_transitioning:
		return
	if juice:
		juice.clear_hitstop()
	save_mgr.deaths += 1
	_save_current_progress()
	_show_room_banner("RETOUR AU PIVOT...")
	_is_transitioning = true
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(transition_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		hero.heal_full()
		load_room_immediate(save_mgr.checkpoint_room_id, save_mgr.checkpoint_pos)
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func _save_current_progress() -> void:
	save_mgr.set_property_from_enum(hero.property_system.held_property)
	save_mgr.max_impulse_charges = hero.property_system.max_impulse_charges
	save_mgr.hero_hp = hero.hp
	save_mgr.save_to_file()


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	save_mgr.hero_hp = cur
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = false
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = true
			_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)


func _on_impulse_charges_changed(cur: int, maximum: int) -> void:
	if impulse_charges_lbl == null:
		return
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	impulse_charges_lbl.text = "IMPULSION  " + pips.strip_edges()


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _show_room_banner(text: String) -> void:
	room_banner.text = text
	room_banner.visible = true
	room_banner.modulate.a = 1.0
	_banner_timer = 2.1


func _show_carnet_toast(text: String) -> void:
	carnet_toast.text = text
	carnet_toast.visible = true
	carnet_toast.modulate.a = 1.0
	_toast_timer = 2.4
