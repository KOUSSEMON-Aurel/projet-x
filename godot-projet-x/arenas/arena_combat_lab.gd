class_name ArenaCombatLab
extends Node2D

## Sprint 1 : « L'Arène Pure » (1600x760 avec caméra fluide 1280x720).
## Zéro écran titre, zéro Carnet, zéro sauvegarde : du gameplay pur et immédiat.
## [F1] Vague de 2 mobs physiques (+ / −) · [F2] Lancer le Boss L'Équation Souveraine · [R] Réinitialiser.

const MOB_PLUS_SCENE: PackedScene = preload("res://entities/mobs/MobPlus.tscn")
const MOB_MINUS_SCENE: PackedScene = preload("res://entities/mobs/MobMinus.tscn")
const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@onready var hero: HeroController = $Entities/Hero
@onready var camera: Camera2D = $Entities/Hero/Camera2D
@onready var entities_layer: Node2D = $Entities
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect

# HUD minimaliste diégétique
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var status_banner: Label = $HudLayer/StatusBanner
@onready var pause_menu: Control = $HudLayer/PauseMenu

var _active_boss: BossSovereignEquation = null
var _hero_spawn: Vector2 = Vector2(360.0, 610.0)
var _banner_timer: float = 0.0
var _is_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Entities.process_mode = Node.PROCESS_MODE_PAUSABLE
	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	_wire_pause_menu_buttons()
	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(0.0, PropertySystem.MAX_RESONANCE)

	# Démarre avec 2 mobs prêts à droite de l'arène pour tester mouvement + courbe + combat immédiatement !
	call_deferred("spawn_mob_wave")


func _wire_pause_menu_buttons() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_mobs: Button = pause_menu.get_node_or_null("Card/Buttons/BtnMobs") as Button
	var btn_boss: Button = pause_menu.get_node_or_null("Card/Buttons/BtnBoss") as Button
	var btn_reset: Button = pause_menu.get_node_or_null("Card/Buttons/BtnReset") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_mobs:
		btn_mobs.pressed.connect(func() -> void:
			set_paused(false)
			spawn_mob_wave()
		)
	if btn_boss:
		btn_boss.pressed.connect(func() -> void:
			set_paused(false)
			spawn_boss()
		)
	if btn_reset:
		btn_reset.pressed.connect(func() -> void:
			set_paused(false)
			reset_arena()
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	_is_paused = paused
	get_tree().paused = paused
	pause_menu.visible = paused
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_menu"):
		set_paused(not _is_paused)
		return
	if _is_paused:
		return
	if Input.is_action_just_pressed("debug_spawn_mobs"):
		spawn_mob_wave()
	elif Input.is_action_just_pressed("debug_spawn_boss"):
		spawn_boss()
	elif Input.is_action_just_pressed("debug_reset"):
		reset_arena()
	elif Input.is_action_just_pressed("toggle_help"):
		var hint: Control = $HudLayer/ControlsHint
		hint.visible = not hint.visible

	if _banner_timer > 0.0:
		_banner_timer -= delta
		status_banner.modulate.a = clampf(_banner_timer * 1.4, 0.0, 1.0)
	else:
		status_banner.visible = false


func _clear_enemies() -> void:
	if is_instance_valid(_active_boss):
		_active_boss.queue_free()
		_active_boss = null
	boss_hud.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	for c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(c):
			c.queue_free()
	for p in get_tree().get_nodes_in_group("parryable"):
		if is_instance_valid(p) and p is MinusOrbProjectile:
			p.queue_free()


func spawn_mob_wave() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var m_plus: MobGlyph = MOB_PLUS_SCENE.instantiate() as MobGlyph
	var m_minus: MobGlyph = MOB_MINUS_SCENE.instantiate() as MobGlyph
	m_plus.juice = juice
	m_plus.hero = hero
	m_minus.juice = juice
	m_minus.hero = hero
	m_plus.global_position = Vector2(960.0, 560.0)
	m_minus.global_position = Vector2(1240.0, 560.0)
	m_plus.died.connect(_on_mob_died)
	m_minus.died.connect(_on_mob_died)
	entities_layer.add_child(m_plus)
	entities_layer.add_child(m_minus)
	_show_banner("VAGUE  +  /  −")


func spawn_boss() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var boss: BossSovereignEquation = BOSS_SCENE.instantiate() as BossSovereignEquation
	entities_layer.add_child(boss)
	_active_boss = boss
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	boss.boss_defeated.connect(_on_boss_defeated)
	boss_hud.visible = true
	boss.start_encounter(hero, juice)
	_show_banner("PHASE I  ·  ÉQUILIBRE")


func reset_arena() -> void:
	if juice:
		juice.clear_hitstop()
	_clear_enemies()
	hero.reset_hero(_hero_spawn)
	juice.set_combat_focus(false)
	spawn_mob_wave()


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_check_combat_focus_clear")


func _check_combat_focus_clear() -> void:
	var remaining: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			remaining += 1
	if remaining == 0 and not is_instance_valid(_active_boss):
		juice.set_combat_focus(false)


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _on_boss_defeated() -> void:
	_active_boss = null
	boss_hud.visible = false
	juice.set_combat_focus(false)
	_show_banner("ÉQUATION RÉSOLUE  =  0")


func _on_hero_died() -> void:
	_show_banner("RÉINITIALISATION...")
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(reset_arena)


func _show_banner(text: String) -> void:
	status_banner.text = text
	status_banner.visible = true
	status_banner.modulate.a = 1.0
	_banner_timer = 1.8
