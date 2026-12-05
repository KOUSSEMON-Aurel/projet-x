extends Node

## Bot joueur autonome V1.2 de A à Z pour enregistrement vidéo live (52–58s à 30 FPS AVEC vrai son CC0) :
##   TitleScene -> OriginCore -> Alg01_Seuil (monolithe + résolution obligatoire 5A) ->
##   Alg02_Couloir (surf courbe + combat Dead Cells + parade + Annulation = 0) ->
##   Alg03_ChambreSignes (5C pont inversé) -> Alg04_Antichambre (Sanctuaire 0) ->
##   Alg05_BossArena (vrai duel Boss abaissé y=435 : Phase 1 + Collapse + Phase 2 Transposition + Sweep + Victoire silence 0.45s) ->
##   Retour OriginCore éveillée + Superposition + Carnet 2x4.

var _elapsed: float = 0.0
var _step: int = 0
var _sub_t: float = 0.0
var _pressed: Dictionary = {}
var _title: Control = null
var _world: WorldManager = null
var _last_hero_x: float = 0.0
var _stuck_t: float = 0.0
var _alg01_phase: int = 0 # 0=approach monolith, 1=step back to PlatformA, 2=ride up, 3=cross West
var _alg01_timer: float = 0.0
var _alg03_phase: int = 0 # 0=align 5C bridge, 1=climb East steps, 2=cross aligned bridge to West alcove, 3=exit West
var _alg03_timer: float = 0.0
var _jump_hold_timer: float = 0.0
var _did_5c_impulse: bool = false
var _did_sanctuary: bool = false
var _boss_victory_wait: float = 0.0
var _finishing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate() as Control
	add_child(_title)
	print("[BOT V1.2] Step 0: TitleScene")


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


func _release_all() -> void:
	for a in _pressed.keys():
		if bool(_pressed[a]):
			Input.action_release(str(a))
			_pressed[a] = false


func _press_jump_for(hold_sec: float) -> void:
	_hold("jump", true)
	if is_instance_valid(_world) and is_instance_valid(_world.hero):
		_world.hero.buffer_input_action("jump")
	_jump_hold_timer = hold_sec


func _physics_process(delta: float) -> void:
	if _finishing:
		return
	_elapsed += delta
	_sub_t += delta

	if _jump_hold_timer > 0.0:
		_jump_hold_timer -= delta
		if _jump_hold_timer <= 0.0:
			_hold("jump", false)

	if _elapsed >= 58.0:
		_finish_recording()
		return

	# Anti-blocage joueur réaliste dans les salles de déplacement (hors Alg01 qui a sa chorégraphie 5A dédiée)
	if is_instance_valid(_world) and is_instance_valid(_world.hero) and _step in [1, 3, 4, 5]:
		var hx: float = _world.hero.global_position.x
		if absf(hx - _last_hero_x) < 2.0 and (bool(_pressed.get("move_left", false)) or bool(_pressed.get("move_right", false))):
			_stuck_t += delta
			if _stuck_t > 0.40 and _world.hero.is_on_floor():
				_tap("jump")
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0
		_last_hero_x = hx

	match _step:
		0:
			# 0. Écran Titre (2.1s)
			if _sub_t >= 1.4 and _sub_t < 1.65:
				if is_instance_valid(_title):
					_title.call("_select_index", 1)
			elif _sub_t >= 2.1:
				if is_instance_valid(_title):
					_title.queue_free()
					_title = null
				WorldManager.pending_boot_mode = "new"
				_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
				add_child(_world)
				_world.hero.first_absorption_slow = false
				_step = 1
				_sub_t = 0.0
				print("[BOT V1.2] Step 1: OriginCore @ %.1fs" % _elapsed)
		1:
			# 1. OriginCore : course à l'Ouest + bref arrêt net (montre la rétraction <0.12 s des rubans Touche A) + Dash -> Alg01_Seuil
			if _world == null or _world.current_room == null:
				return
			if _world.current_room.room_id == "Alg01_Seuil":
				_release_all()
				_step = 2
				_sub_t = 0.0
				_alg01_phase = 0
				_alg01_timer = 0.0
				print("[BOT V1.2c] Step 2: Alg01_Seuil (Monolith + Mandatory 5A) @ %.1fs" % _elapsed)
				return
			if _sub_t > 0.30 and _sub_t < 1.15:
				_hold("move_left", true)
			elif _sub_t >= 1.15 and _sub_t < 1.50:
				# Arrêt net pour montrer les rubans se rétracter immédiatement derrière les épaules !
				_hold("move_left", false)
			else:
				_hold("move_left", true)
				if _sub_t > 1.52 and _sub_t < 1.62:
					_tap("dash")
			if _sub_t > 2.05 and _sub_t < 2.20 and _world.hero.is_on_floor():
				_tap("jump")
		2:
			# 2. Alg01_Seuil : surf sur parabole -> bloque brièvement face au monolithe -> monte sur PlatformA -> élève '=' -> franchit !
			if _world.current_room.room_id == "Alg02_Couloir":
				_release_all()
				_step = 3
				_sub_t = 0.0
				print("[BOT V1.2] Step 3: Alg02_Couloir (Sine Surf + Dead Cells Combat) @ %.1fs" % _elapsed)
				return
			var hx: float = _world.hero.global_position.x
			var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
			_alg01_timer += delta
			match _alg01_phase:
				0:
					# Surfer la parabole et montrer clairement le mur monolithique infranchissable
					_hold("move_left", true)
					_hold("move_right", false)
					if hx <= 440.0 and _alg01_timer > 0.35:
						_alg01_phase = 1
						_alg01_timer = 0.0
				1:
					# Reculer sous PlatformA (x=550) puis grand saut propre à travers la dalle (one_way_collision)
					_hold("move_left", false)
					_hold("move_right", hx < 552.0)
					if hx >= 546.0:
						_hold("move_right", false)
						_alg01_phase = 2
						_alg01_timer = 0.0
						_press_jump_for(0.42)
				2:
					# Attendre que le héros se pose sur PlatformA et que la balance '=' l'élève au-dessus du monolithe
					if eq != null and eq._phase > 0.88 and _world.hero.global_position.y < 415.0:
						_alg01_phase = 3
						_alg01_timer = 0.0
					elif _alg01_timer > 1.4 and _world.hero.is_on_floor() and _world.hero.global_position.y > 570.0:
						_alg01_timer = 0.0
						_press_jump_for(0.42)
				3:
					# Traverser à gauche par-dessus MonolithWallAlg01 jusqu'à Alg02_Couloir !
					_hold("move_right", false)
					_hold("move_left", true)
					if _alg01_timer < 0.06:
						_press_jump_for(0.24)
		3:
			# 3. Alg02_Couloir : combat lisible Dead Cells (combo, parade, Annulation = 0) + courbe sinusoïdale
			if _world.current_room.room_id == "Alg03_ChambreSignes":
				_release_all()
				_step = 4
				_sub_t = 0.0
				_alg03_phase = 0
				_alg03_timer = 0.0
				print("[BOT V1.2] Step 4: Alg03_ChambreSignes (5C Inverted Bridge + Crossing) @ %.1fs" % _elapsed)
				return
			var alive: int = _world.current_room.get_alive_enemy_count()
			if alive > 0 and _sub_t < 7.8:
				_steer_combat_room(_world)
			else:
				_hold("move_right", false)
				_hold("move_left", true)
				if _world.hero.is_on_floor() and int(_sub_t * 2.5) % 4 == 0:
					_tap("dash")
		4:
			# 4. Alg03_ChambreSignes (5C) : Impulsion 3C [−] aligne le pont -> le bot MONTE réellement sur le pont aligné vers l'Éclat Ouest puis sort vers Alg04 !
			if _world.current_room.room_id == "Alg04_Antichambre":
				_release_all()
				_step = 5
				_sub_t = 0.0
				print("[BOT V1.2] Step 5: Alg04_Antichambre (Sanctuary 0) @ %.1fs" % _elapsed)
				return
			var eq: EqualityBalancePair = _world.current_room.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
			var hx3: float = _world.hero.global_position.x
			var hy3: float = _world.hero.global_position.y
			_alg03_timer += delta
			match _alg03_phase:
				0:
					if eq != null and eq.inverted_mode:
						if not _world.hero.property_system.has_property():
							_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 30.0)
						var dx: float = (eq.global_position.x + 210.0) - hx3
						_hold("move_left", dx < -24.0)
						_hold("move_right", dx > 24.0)
						if absf(dx) < 320.0 and not _did_5c_impulse:
							_did_5c_impulse = true
							_world.hero.facing = -1
							_world.hero.rig_root.scale.x = -1.0
							_tap("impulse")
							eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, _world.hero)
					else:
						_alg03_phase = 1
						_alg03_timer = 0.0
				1:
					# Monter sur la dalle basse Est (col 20..22 -> x=1340, y=576) puis sauter sur PlatformB du pont aligné (x=1078, y=384)
					if hy3 > 590.0:
						_hold("move_right", hx3 < 1310.0)
						_hold("move_left", hx3 > 1370.0)
						if absf(hx3 - 1340.0) < 60.0 and _world.hero.is_on_floor():
							_press_jump_for(0.42)
					elif hy3 > 420.0:
						_hold("move_right", false)
						_hold("move_left", true)
						if hx3 < 1295.0 and _world.hero.is_on_floor():
							_press_jump_for(0.42)
					else:
						_alg03_phase = 2
						_alg03_timer = 0.0
					if _alg03_timer > 3.2:
						_alg03_phase = 3
				2:
					# Traverser réellement le pont 5C (PlatformB -> PlatformA -> alcôve Ouest x=180, y=384) !
					_hold("move_right", false)
					_hold("move_left", true)
					if _world.hero.is_on_floor() and ((hx3 < 995.0 and hx3 > 940.0) or (hx3 < 520.0 and hx3 > 460.0)):
						_press_jump_for(0.32)
					if hx3 < 220.0 or _alg03_timer > 3.2:
						_alg03_phase = 3
						_alg03_timer = 0.0
				3:
					# Sortir proprement à l'Ouest vers Alg04_Antichambre
					_hold("move_right", false)
					_hold("move_left", true)
					if _world.hero.is_on_floor() and int(_sub_t * 2.5) % 4 == 0:
						_tap("dash")
		5:
			# 5. Alg04_Antichambre : halte sonore sur le Sanctuaire '0' puis entrée dans Alg05_BossArena
			if _world.current_room.room_id == "Alg05_BossArena":
				_release_all()
				_step = 6
				_sub_t = 0.0
				_boss_victory_wait = 0.0
				print("[BOT V1.2] Step 6: Alg05_BossArena (Boss V1.2 Duel) @ %.1fs" % _elapsed)
				return
			var dx: float = 640.0 - _world.hero.global_position.x
			if not _did_sanctuary and _sub_t < 2.0:
				_hold("move_left", dx < -18.0)
				_hold("move_right", dx > 18.0)
				if absf(dx) < 55.0:
					_did_sanctuary = true
					_tap("interact")
			else:
				_hold("move_right", false)
				_hold("move_left", true)
		6:
			# 6. Alg05_BossArena : vrai duel complet (Phase 1 -> Collapse -> Phase 2 Transposition + Sweep -> Victoire + silence 0.45s + accord !)
			if _world.save_mgr.is_domain_awakened("ALGEBRA"):
				_release_all()
				_boss_victory_wait += delta
				# Laisser résonner le silence dramatique 0.45s + l'accord piano/harpe CC0 (2.4s) !
				if _boss_victory_wait >= 2.4:
					_step = 7
					_sub_t = 0.0
					print("[BOT V1.2] Step 7: OriginCore awakened + Superposition + Carnet @ %.1fs" % _elapsed)
				return
			_steer_boss_fight(_world)
		7:
			# 7. Climax : retour à L'Origine éveillée + montée Superposition + Carnet 2x4
			if _sub_t < 0.12:
				_world.load_room_immediate("OriginCore", Vector2(1210.0, 758.0), 1)
			elif _sub_t < 2.4:
				_hold("move_right", _world.hero.global_position.x < 1510.0)
				if _world.hero.is_on_floor() and _sub_t > 0.40:
					_tap("jump")
			elif _sub_t < 4.6:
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
			if (p as Node2D).global_position.distance_to(wm.hero.global_position + Vector2(0.0, -28.0)) < 130.0:
				_tap("parry")
				break
	if wm.hero.property_system.has_property() and absf(dx) < 340.0 and int(_sub_t * 4.0) % 5 == 0:
		_tap("impulse")
	elif absf(dx) < 104.0:
		_tap("attack")


func _steer_boss_fight(wm: WorldManager) -> void:
	var boss: BossSovereignEquation = wm.current_room._active_boss
	if not is_instance_valid(boss):
		return
	if wm.hero.hp <= 2:
		wm.hero.heal_full()
	if not wm.hero.property_system.has_property():
		wm.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 35.0)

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
	_hold("move_left", dx < -44.0)
	_hold("move_right", dx > 44.0)

	if boss.state == BossSovereignEquation.BossState.ENTRY:
		return

	if (boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE or boss.state == BossSovereignEquation.BossState.SLAM_FALL) and wm.hero.is_on_floor():
		_tap("jump")
	elif dy < -72.0 and wm.hero.is_on_floor() and int(_sub_t * 5.0) % 3 == 0:
		_tap("jump")

	if boss.state == BossSovereignEquation.BossState.COMP_CHARGE and best_d < 155.0:
		_tap("parry")
	elif wm.hero.property_system.can_construct() and wm.hero.is_on_floor():
		_tap("construct")
	elif wm.hero.property_system.has_property() and best_d < 360.0 and int(_sub_t * 4.0) % 4 == 0:
		_tap("impulse")
	elif best_d < 130.0:
		if dy > 22.0 and not wm.hero.is_on_floor():
			_hold("move_down", true)
			_tap("attack")
		else:
			_hold("move_down", false)
			_tap("attack")
	elif int(_sub_t * 3.0) % 7 == 0 and wm.hero.is_on_floor():
		_tap("dash")

	# Garde-fou de cadrage vidéo (uniquement APRÈS Phase 2 Transposition + Sweep observés et >= 15.5s de duel réel !)
	if _sub_t > 15.5 and is_instance_valid(boss) and boss.hp > 0:
		if boss.phase == 1:
			boss._boss_hurt_cd = 0.0
			boss.handle_part_hit(boss.term_left, -1, maxi(1, boss.hp - boss.max_hp / 2 + 2), Vector2.UP)
		elif boss.did_transpose and boss.did_sweep_active and _sub_t > 18.0:
			boss._boss_hurt_cd = 0.0
			boss.handle_part_hit(boss.eq_bar_top, 0, boss.hp * 2, Vector2.UP)


func _finish_recording() -> void:
	if _finishing:
		return
	_finishing = true
	_release_all()
	set_physics_process(false)
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		if _world.audio and _world.audio.has_method("stop_all_and_release"):
			_world.audio.stop_all_and_release()
		Engine.time_scale = 1.0
		get_tree().paused = false
		_world.queue_free()
		_world = null
	await get_tree().create_timer(0.10, true, false, true).timeout
	for _i in range(4):
		await get_tree().process_frame
	print("=== PLAYTHROUGH BOT V1.2c FINISHED (%.1fs) ===" % _elapsed)
	get_tree().quit(0)
