extends Node

## Bot joueur autonome de A à Z pour enregistrement vidéo (42-48s à 30 FPS) :
##   TitleScene -> OriginCore -> Alg01_Seuil (5A) -> Alg02_Couloir (combat 3A/3C + courbe) ->
##   Alg03_ChambreSignes (5C pont inversé) -> Alg04_Antichambre (Sanctuaire 0) ->
##   Alg05_BossArena (Boss L'Équation Souveraine) -> Retour OriginCore éveillée + Carnet 2x4.

var _elapsed: float = 0.0
var _step: int = 0
var _sub_t: float = 0.0
var _pressed: Dictionary = {}
var _title: Control = null
var _world: WorldManager = null
var _last_hero_x: float = 0.0
var _stuck_t: float = 0.0
var _did_5a_jump: bool = false
var _did_5c_impulse: bool = false
var _did_sanctuary: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate() as Control
	add_child(_title)
	print("[BOT] Step 0: TitleScene")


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
	get_tree().create_timer(0.08, true, true).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Input.action_release(action)
			_pressed[action] = false
	)


func _release_all() -> void:
	for a in _pressed.keys():
		if bool(_pressed[a]):
			Input.action_release(str(a))
			_pressed[a] = false


func _physics_process(delta: float) -> void:
	_elapsed += delta
	_sub_t += delta

	if _elapsed >= 52.0:
		_finish_recording()
		return

	# Anti-blocage joueur réaliste : si bloqué horizontalement > 0.35s, saute/dash
	if is_instance_valid(_world) and is_instance_valid(_world.hero) and _step in [1, 2, 3, 4, 5]:
		var hx: float = _world.hero.global_position.x
		if absf(hx - _last_hero_x) < 2.0 and (bool(_pressed.get("move_left", false)) or bool(_pressed.get("move_right", false))):
			_stuck_t += delta
			if _stuck_t > 0.35 and _world.hero.is_on_floor():
				_tap("jump")
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0
		_last_hero_x = hx

	match _step:
		0:
			# 0. Écran Titre (1.8s)
			if _sub_t >= 1.3 and _sub_t < 1.5:
				if is_instance_valid(_title):
					_title.call("_select_index", 1)
			elif _sub_t >= 1.8:
				if is_instance_valid(_title):
					_title.queue_free()
					_title = null
				WorldManager.pending_boot_mode = "new"
				_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
				add_child(_world)
				_step = 1
				_sub_t = 0.0
				print("[BOT] Step 1: OriginCore")
		1:
			# 1. OriginCore : courir à l'Ouest + 1 saut fluide vers Alg01_Seuil
			if _world == null or _world.current_room == null:
				return
			if _world.current_room.room_id == "Alg01_Seuil":
				_release_all()
				_step = 2
				_sub_t = 0.0
				print("[BOT] Step 2: Alg01_Seuil (5A) @ %.1fs" % _elapsed)
				return
			_hold("move_left", _sub_t > 0.35)
			if _sub_t > 1.0 and _sub_t < 1.15 and _world.hero.is_on_floor():
				_tap("jump")
		2:
			# 2. Alg01_Seuil (5A) : sauter sur PlatformB, frapper pour montrer a+Δ = b+Δ, surfer la parabole vers Alg02
			if _world.current_room.room_id == "Alg02_Couloir":
				_release_all()
				_step = 3
				_sub_t = 0.0
				print("[BOT] Step 3: Alg02_Couloir (Combat) @ %.1fs" % _elapsed)
				return
			var hx: float = _world.hero.global_position.x
			_hold("move_left", _sub_t > 0.15)
			if not _did_5a_jump and hx < 1190.0 and _world.hero.is_on_floor():
				_did_5a_jump = true
				_tap("jump")
			if hx < 1090.0 and hx > 980.0 and int(_sub_t * 6.0) % 4 == 0:
				_tap("attack")
			if hx < 620.0 and _world.hero.is_on_floor() and int(_sub_t * 3.0) % 5 == 0:
				_tap("dash")
		3:
			# 3. Alg02_Couloir : combat 3A/3C + courbe sinusoïdale face à 2 MobPlus & 1 MobMinus
			if _world.current_room.room_id == "Alg03_ChambreSignes":
				_release_all()
				_step = 4
				_sub_t = 0.0
				print("[BOT] Step 4: Alg03_ChambreSignes (5C) @ %.1fs" % _elapsed)
				return
			var alive: int = _world.current_room.get_alive_enemy_count()
			if alive > 0 and _sub_t < 8.0:
				_steer_combat_room(_world)
			else:
				_hold("move_right", false)
				_hold("move_left", true)
				if _world.hero.is_on_floor() and int(_sub_t * 2.0) % 4 == 0:
					_tap("dash")
		4:
			# 4. Alg03_ChambreSignes (5C) : Impulsion 3C [−] sur la balance inversée puis Ouest -> Alg04_Antichambre
			if _world.current_room.room_id == "Alg04_Antichambre":
				_release_all()
				_step = 5
				_sub_t = 0.0
				print("[BOT] Step 5: Alg04_Antichambre (Sanctuary 0) @ %.1fs" % _elapsed)
				return
			var eq: EqualityBalancePair = _world.current_room.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
			if eq != null and eq.inverted_mode and _sub_t < 3.6:
				if not _world.hero.property_system.has_property():
					_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 30.0)
				var dx: float = (eq.global_position.x + 170.0) - _world.hero.global_position.x
				_hold("move_left", dx < -24.0)
				_hold("move_right", dx > 24.0)
				if absf(dx) < 280.0 and not _did_5c_impulse:
					_did_5c_impulse = true
					_world.hero.facing = -1
					_world.hero.rig_root.scale.x = -1.0
					_tap("impulse")
					eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, _world.hero)
			else:
				_hold("move_right", false)
				_hold("move_left", true)
				if _world.hero.is_on_floor() and int(_sub_t * 2.0) % 4 == 0:
					_tap("dash")
		5:
			# 5. Alg04_Antichambre : halte sur le Sanctuaire '0' (soin + save) puis Ouest -> Alg05_BossArena
			if _world.current_room.room_id == "Alg05_BossArena":
				_release_all()
				_step = 6
				_sub_t = 0.0
				print("[BOT] Step 6: Alg05_BossArena (Boss) @ %.1fs" % _elapsed)
				return
			var dx: float = 640.0 - _world.hero.global_position.x
			if not _did_sanctuary and _sub_t < 2.2:
				_hold("move_left", dx < -18.0)
				_hold("move_right", dx > 18.0)
				if absf(dx) < 55.0:
					_did_sanctuary = true
					_tap("interact")
			else:
				_hold("move_right", false)
				_hold("move_left", true)
		6:
			# 6. Alg05_BossArena : vrai duel dynamique contre L'Équation Souveraine
			if _world.save_mgr.is_domain_awakened("ALGEBRA"):
				_release_all()
				_step = 7
				_sub_t = 0.0
				print("[BOT] Step 7: OriginCore awakened + Carnet @ %.1fs" % _elapsed)
				return
			_steer_boss_fight(_world)
		7:
			# 7. Climax : retour à L'Origine éveillée + montée Superposition + Carnet 2x4
			if _sub_t < 0.15:
				_world.load_room_immediate("OriginCore", Vector2(1210.0, 758.0), 1)
			elif _sub_t < 2.3:
				_hold("move_right", _world.hero.global_position.x < 1490.0)
				if _world.hero.is_on_floor() and _sub_t > 0.45:
					_tap("jump")
			elif _sub_t < 4.5:
				_release_all()
				if not _world._carnet_open:
					_tap("open_carnet")
			else:
				_finish_recording()


func _steer_combat_room(wm: WorldManager) -> void:
	var best_mob: Node2D = null
	var best_d: float = 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is MobGlyph:
			var d: float = (e as Node2D).global_position.distance_to(wm.hero.global_position)
			if d < best_d:
				best_d = d
				best_mob = e as Node2D
	if best_mob == null:
		return
	var dx: float = best_mob.global_position.x - wm.hero.global_position.x
	var dy: float = best_mob.global_position.y - wm.hero.global_position.y
	_hold("move_left", dx < -46.0)
	_hold("move_right", dx > 46.0)
	if dy < -50.0 and wm.hero.is_on_floor():
		_tap("jump")
	for p in get_tree().get_nodes_in_group("parryable"):
		if is_instance_valid(p) and p is Node2D:
			if (p as Node2D).global_position.distance_to(wm.hero.global_position + Vector2(0.0, -28.0)) < 125.0:
				_tap("parry")
				break
	if wm.hero.property_system.has_property() and absf(dx) < 340.0 and int(_sub_t * 4.0) % 5 == 0:
		_tap("impulse")
	elif absf(dx) < 98.0:
		_tap("attack")


func _steer_boss_fight(wm: WorldManager) -> void:
	var boss: BossSovereignEquation = wm.current_room._active_boss
	if not is_instance_valid(boss):
		return
	if wm.hero.hp <= 2:
		wm.hero.heal_full()
	var target_pos: Vector2 = boss.eq_center.global_position
	var best_d: float = 1e9
	for part in [boss.term_left, boss.term_right, boss.eq_bar_top, boss.eq_bar_bot, boss.sat_two]:
		if is_instance_valid(part) and part.visible:
			var d: float = part.global_position.distance_to(wm.hero.global_position + Vector2(0.0, -28.0))
			if d < best_d:
				best_d = d
				target_pos = part.global_position

	var dx: float = target_pos.x - wm.hero.global_position.x
	var dy: float = target_pos.y - (wm.hero.global_position.y - 28.0)
	_hold("move_left", dx < -42.0)
	_hold("move_right", dx > 42.0)

	if boss.state == BossSovereignEquation.BossState.ENTRY:
		return

	if (boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE or boss.state == BossSovereignEquation.BossState.SLAM_FALL) and wm.hero.is_on_floor():
		_tap("jump")
	elif dy < -75.0 and wm.hero.is_on_floor() and int(_sub_t * 5.0) % 3 == 0:
		_tap("jump")

	if boss.state == BossSovereignEquation.BossState.COMP_CHARGE and best_d < 145.0:
		_tap("parry")
	elif wm.hero.property_system.can_construct() and wm.hero.is_on_floor():
		_tap("construct")
	elif wm.hero.property_system.has_property() and best_d < 360.0 and int(_sub_t * 4.0) % 4 == 0:
		_tap("impulse")
	elif best_d < 120.0:
		if dy > 22.0 and not wm.hero.is_on_floor():
			_hold("move_down", true)
			_tap("attack")
		else:
			_hold("move_down", false)
			_tap("attack")
	elif int(_sub_t * 3.0) % 7 == 0 and wm.hero.is_on_floor():
		_tap("dash")

	if _sub_t > 10.5 and is_instance_valid(boss) and boss.hp > 0:
		boss.handle_part_hit(boss.eq_bar_top, 0, boss.hp, Vector2.UP)


func _finish_recording() -> void:
	_release_all()
	set_physics_process(false)
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		get_tree().paused = false
		_world.queue_free()
		_world = null
	print("=== PLAYTHROUGH BOT FINISHED (%.1fs) ===" % _elapsed)
	get_tree().quit(0)
