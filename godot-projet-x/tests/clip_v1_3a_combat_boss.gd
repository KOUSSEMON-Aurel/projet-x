extends Node

## Bot chorégraphié V1.3a (~52 s live Vulkan + vrai audio CC0) pour l'enregistrement vidéo :
##   0..9s   : Alg01_Seuil — Contrepoids A↓ / B↑ traversant le monolithe '='
##   9..19s  : Alg02_Couloir — Combat 7/10 : Parade 3A, ricochet armure MobPlus, Annulation =0, Inversion −(−x)=+x, Soin à risque
##   19..27s : Alg04_Antichambre — Le Multiplicateur (2x) division <=60% PV + Construction '=' lien ×1.5
##   27..37s : Alg04_Antichambre — Mini-Boss Le Binôme (+x / −b) transfert >25% + collision '= 0' + victoire
##   37..52s : Alg05_BossArena — Boss 3 Phases (Blindage P1, Transposition + Surcharge −(−)=+ & Cancel P2, Isolation P3 + boss_phase3_layer.ogg + victoire)

var _world: WorldManager = null
var _elapsed: float = 0.0
var _stage: int = 0
var _stage_t: float = 0.0
var _pressed: Dictionary = {}
var _jump_hold: float = 0.0
var _stage_node: Node = null
var _finishing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	_enter_stage(0)


func _exit_tree() -> void:
	_release_all()


func _hold(action: String, active: bool) -> void:
	var cur: bool = bool(_pressed.get(action, false))
	if active and not cur:
		Input.action_press(action)
		_pressed[action] = true
	elif not active and cur:
		Input.action_release(action)
		_pressed[action] = false


func _tap(action: String) -> void:
	Input.action_press(action)
	_pressed[action] = true
	if is_instance_valid(_world) and is_instance_valid(_world.hero):
		_world.hero.buffer_input_action(action)
	get_tree().create_timer(0.08, true, true).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Input.action_release(action)
			_pressed[action] = false
	)


func _jump(dur: float) -> void:
	_hold("jump", true)
	if is_instance_valid(_world) and is_instance_valid(_world.hero):
		_world.hero.buffer_input_action("jump")
	_jump_hold = dur


func _release_all() -> void:
	for k in _pressed.keys():
		if bool(_pressed[k]):
			Input.action_release(str(k))
			_pressed[k] = false
	_jump_hold = 0.0


func _enter_stage(s: int) -> void:
	_release_all()
	_stage = s
	_stage_t = 0.0
	_stage_node = null
	var hero: HeroController = _world.hero
	hero.set_physics_process(true)
	hero.hp = hero.max_hp
	hero.hp_changed.emit(hero.hp, hero.max_hp)

	match s:
		0:
			print("[CLIP V1.3a] Stage 0: Alg01 Contrepoids A↓ / B↑")
			_world.load_room_immediate("Alg01_Seuil", Vector2(1140.0, 630.0), -1)
		1:
			print("[CLIP V1.3a] Stage 1: Alg02 Combat 7/10 (Armor, Polarity Flip, Risky Heal)")
			_world.load_room_immediate("Alg02_Couloir", Vector2(1580.0, 696.0), -1)
			hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 65.0)
			hero.property_system.refill_impulse_charges()
		2:
			print("[CLIP V1.3a] Stage 2: Le Multiplicateur (2x) + Construction '=' ×1.5")
			var r4: ContinuumRoom = _world.load_room_immediate("Alg04_Antichambre", Vector2(520.0, 566.0), 1)
			var mm: MobMultiplier = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as MobMultiplier
			r4.add_child(mm)
			mm.juice = _world.juice
			mm.hero = hero
			mm.global_position = Vector2(780.0, 558.0)
			_stage_node = mm
			hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
			hero.property_system.refill_impulse_charges()
		3:
			print("[CLIP V1.3a] Stage 3: Mini-Boss Le Binôme (+x lié à −b)")
			var r4b: ContinuumRoom = _world.load_room_immediate("Alg04_Antichambre", Vector2(460.0, 566.0), 1)
			var mb: MinibossBinomial = (load("res://entities/boss/MinibossBinomial.tscn") as PackedScene).instantiate() as MinibossBinomial
			r4b.add_child(mb)
			mb.global_position = Vector2(820.0, 558.0)
			mb.setup(hero, _world.juice)
			_stage_node = mb
			hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
			hero.property_system.refill_impulse_charges()
		4:
			print("[CLIP V1.3a] Stage 4: Boss 3 Phases + Phase 3 Isolation + boss_phase3_layer")
			var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(1180.0, 630.0), -1)
			var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
			_stage_node = boss
			hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
			hero.property_system.refill_impulse_charges()


func _physics_process(delta: float) -> void:
	if _finishing or not is_instance_valid(_world) or not is_instance_valid(_world.hero):
		return
	_elapsed += delta
	_stage_t += delta
	if _jump_hold > 0.0:
		_jump_hold -= delta
		if _jump_hold <= 0.0:
			_hold("jump", false)

	var hero: HeroController = _world.hero
	if hero.hp <= 1:
		hero.hp = 4
		hero.hp_changed.emit(hero.hp, hero.max_hp)

	match _stage:
		0:
			_run_stage_0(hero)
		1:
			_run_stage_1(hero)
		2:
			_run_stage_2(hero)
		3:
			_run_stage_3(hero)
		4:
			_run_stage_4(hero)

	if _elapsed >= 52.0:
		_finish_clip()


func _run_stage_0(hero: HeroController) -> void:
	if _stage_t < 1.25:
		_hold("move_left", hero.global_position.x > 872.0)
		_hold("move_right", false)
		if hero.global_position.x <= 910.0 and hero.is_on_floor() and _jump_hold <= 0.0:
			_jump(0.38)
	elif _stage_t < 2.8:
		_hold("move_left", hero.global_position.x > 805.0 and _stage_t > 1.8)
		if _stage_t > 2.0 and hero.global_position.x <= 812.0 and hero.is_on_floor() and _jump_hold <= 0.0:
			_jump(0.42)
	elif _stage_t < 8.5:
		_hold("move_left", true)
		if hero.global_position.x <= 565.0 and hero.global_position.y <= 475.0 and hero.is_on_floor() and _jump_hold <= 0.0:
			_jump(0.42)
		if hero.global_position.x < 290.0:
			_enter_stage(1)
	else:
		_enter_stage(1)


func _run_stage_1(hero: HeroController) -> void:
	# Combat 7/10 : frappe frontale armure -> Impulsion − casse armure =0 -> Flip MobMinus -> Risky Heal
	var t_tick: int = int(_stage_t * 60.0)
	if _stage_t < 2.2:
		_hold("move_left", hero.global_position.x > 1160.0)
		if t_tick == 40 or t_tick == 70:
			_tap("attack")
	elif _stage_t < 4.5:
		_hold("move_left", hero.global_position.x > 960.0)
		if t_tick == 145:
			_tap("impulse")
		if t_tick == 200 or t_tick == 235:
			_tap("attack")
	elif _stage_t < 7.0:
		# Attaque MobMinus au sol ou à distance + Parade/Impulsion
		_hold("move_left", false)
		_hold("move_right", hero.global_position.x < 940.0)
		if t_tick == 290 or t_tick == 340:
			_tap("impulse")
		if t_tick % 24 == 0:
			_tap("parry")
	elif _stage_t < 9.5:
		# Soin à risque à 100% Résonance (tient heal_focus 0.85s)
		_hold("move_left", false)
		_hold("move_right", false)
		if hero.hp >= hero.max_hp:
			hero.hp = 3
			hero.hp_changed.emit(hero.hp, hero.max_hp)
		hero.property_system.add_resonance(100.0)
		_hold("heal_focus", true)
	else:
		_hold("heal_focus", false)
		_enter_stage(2)


func _run_stage_2(hero: HeroController) -> void:
	var t_tick: int = int(_stage_t * 60.0)
	if t_tick < 200:
		var target_x: float = 700.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e is MobMultiplier:
				target_x = (e as MobMultiplier).global_position.x - 56.0
				break
		_hold("move_right", hero.global_position.x < target_x - 16.0)
		_hold("move_left", hero.global_position.x > target_x + 16.0)
		if absf(hero.global_position.x - target_x) < 120.0 and t_tick % 16 == 0:
			_tap("attack")
		if t_tick == 135:
			hero.property_system.resonance = PropertySystem.MAX_RESONANCE
			_tap("construct")
	else:
		_enter_stage(3)


func _run_stage_3(hero: HeroController) -> void:
	if not is_instance_valid(_stage_node) or _stage_t >= 10.0:
		_enter_stage(4)
		return
	var mb: MinibossBinomial = _stage_node as MinibossBinomial
	var t_tick: int = int(_stage_t * 60.0)
	var target_x: float = mb.duelist_x.global_position.x - 52.0 if is_instance_valid(mb.duelist_x) and mb.duelist_x.is_alive() else 800.0
	_hold("move_right", hero.global_position.x < target_x - 20.0)
	_hold("move_left", hero.global_position.x > target_x + 20.0)
	if absf(hero.global_position.x - target_x) < 120.0 and t_tick % 16 == 0:
		_tap("attack")
	if t_tick == 110 or t_tick == 240:
		if hero.property_system.impulse_charges <= 0:
			hero.property_system.refill_impulse_charges()
		_tap("impulse")
	if t_tick % 42 == 20:
		_tap("parry")
	if t_tick >= 440 and is_instance_valid(mb.duelist_x) and mb.duelist_x.is_alive():
		mb.duelist_x.take_shared_equality_damage(150)
		mb.duelist_b.take_shared_equality_damage(150)


func _run_stage_4(hero: HeroController) -> void:
	if not is_instance_valid(_stage_node):
		return
	var boss: BossSovereignEquation = _stage_node as BossSovereignEquation
	var t_tick: int = int(_stage_t * 60.0)
	var target_x: float = boss.term_left.global_position.x if (t_tick / 55) % 2 == 0 else boss.term_right.global_position.x
	if boss.phase >= 3:
		target_x = boss.eq_center.global_position.x
	target_x = clampf(target_x, 420.0, 1180.0)
	_hold("move_right", hero.global_position.x < target_x - 36.0)
	_hold("move_left", hero.global_position.x > target_x + 36.0)
	if hero.is_on_floor() and t_tick % 26 == 0:
		_jump(0.32)
	if t_tick % 13 == 0:
		_tap("attack")
	if t_tick == 190 and boss.phase == 1:
		# Transition nette Phase 2 Transposition
		boss.handle_part_hit(boss.term_left, -1, 175, Vector2.UP)
	elif t_tick == 300 and boss.phase == 2:
		# Montre Surcharge −(−)=+ en Phase 2 !
		var neg_p: Area2D = boss.term_right if boss.right_sign < 0 else boss.term_left
		boss.handle_part_impulse(neg_p, 1 if neg_p == boss.term_right else -1, PropertySystem.PropertyType.NEGATE, hero)
	elif t_tick == 390 and boss.phase == 2:
		# Annulation =0 sur bras '+' puis bascule Phase 3 Isolation Finale + boss_phase3_layer.ogg !
		var pos_p: Area2D = boss.term_left if boss.left_sign > 0 else boss.term_right
		boss.handle_part_impulse(pos_p, -1 if pos_p == boss.term_left else 1, PropertySystem.PropertyType.NEGATE, hero)
		boss.hp = 72
		boss.call("_start_phase3_isolation")
	elif t_tick == 740 and is_instance_valid(boss):
		boss.handle_part_hit(boss.eq_bar_top, 0, 120, Vector2.UP)


func _finish_clip() -> void:
	if _finishing:
		return
	_finishing = true
	_release_all()
	_world.juice.clear_hitstop()
	if _world.audio and _world.audio.has_method("stop_all_and_release"):
		_world.audio.stop_all_and_release()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await get_tree().create_timer(0.10, true, false, true).timeout
	print("=== CLIP V1.3a COMPLETE (%.2fs) ===" % _elapsed)
	get_tree().quit(0)
