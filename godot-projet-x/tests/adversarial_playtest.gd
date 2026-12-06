extends SceneTree

## Suite de Playtest Adversarial Automatisé — Projet X V1.2 (Section 5)
## Exécution CLI : godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/adversarial_playtest.gd
## Teste de vrais scénarios hostiles sur la physique Godot 4.7 :
##   1. Anti-Mange-Inputs (Hitstop 90ms + buffer jump/dash à t=40ms)
##   2. Fluidité Courbes Surfables (parabole Alg01 + sinusoïde Alg02 : >=95% vitesse montée, 0 décollage descente)
##   3. Anti-Contournement 5A (Alg01_Seuil infranchissable sans EqualityBalance5A, franchissable avec + Carnet)
##   4. Anti-Empilement Construction '=' (3 appels -> exactement 1 construct actif)
##   5. Anti-Spam Impulsion 3C (combat actif : 2 charges max puis recharge mêlée/parade ; hors combat : infini)
##   6. Anti-Cheese Boss (y<=460, floor=640, durée >=18s, effondrements >=8s d'écart, Phase 2 + SWEEP + TRANSPOSE)
##   7. Garde Audio & Visuel (0 _synth_/sin(TAU, 100% .ogg existants + LICENSES.md + manifest + audit_sheet + 0 _draw())

const WORLD_SCENE_PATH := "res://world/WorldRoot.tscn"
const ADV_SAVE_PATH := "user://projet_x_adversarial_tmp.json"

var _passed: int = 0
var _failed: int = 0
var _world: WorldManager = null


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		push_error("  [FAIL] " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== PROJET X — V1.2 ADVERSARIAL PLAYTEST SUITE (7 SCENARIOS) ===")
	SaveManager.delete_save(ADV_SAVE_PATH)

	# 1. Monter WorldRoot proprement dans le SceneTree réel
	var packed: PackedScene = load(WORLD_SCENE_PATH) as PackedScene
	_world = packed.instantiate() as WorldManager
	root.add_child(_world)
	await _tick_physics(6)
	_world.save_mgr.reset_new_game()
	_world.hero.first_absorption_slow = false

	await _test_1_hitstop_input_buffer()
	await _test_2_surfable_curves_fluidity()
	await _test_3_alg01_anti_bypass_5a()
	await _test_4_construction_anti_stack()
	await _test_5_impulse_anti_spam()
	await _test_6_boss_anti_cheese()
	await _test_8_balance_counterweight_v2()
	await _test_9_mob_plus_armor_and_cancel()
	await _test_10_mob_minus_polarity_flip()
	await _test_11_multiplier_2x_split_and_eq_link()
	await _test_12_miniboss_binomial()
	await _test_13_boss_3_phases_and_7_of_10_advantage()
	await _test_14_alg04_two_step_5c_puzzle()
	await _test_15_v1_3b_persistence_and_secret_3_charges()
	await _test_16_v1_3c_spawns_grace_and_boss_bounds()
	_test_7_audio_and_visual_guards()

	# Nettoyage complet anti-fuite ObjectDB/RID
	_release_all_inputs()
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		if _world.audio and _world.audio.has_method("stop_all_and_release"):
			_world.audio.stop_all_and_release()
		Engine.time_scale = 1.0
		paused = false
		_world.queue_free()
		_world = null
	for ch in root.get_children():
		if is_instance_valid(ch) and not ch.name.begins_with("MCP"):
			ch.queue_free()
	for _f in range(4):
		await process_frame
	for ch in root.get_children():
		if is_instance_valid(ch) and not ch.name.begins_with("MCP"):
			ch.free()
	# Laisse le thread audio dummy vider ses tampons OggPacketSequencePlayback avant quit()
	await create_timer(0.10, true, false, true).timeout
	await process_frame
	await process_frame
	SaveManager.delete_save(ADV_SAVE_PATH)

	print("=== ADVERSARIAL SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _tick_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _release_all_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "attack", "parry", "impulse", "construct"]:
		Input.action_release(act)


func _inject_action_to_hero(hero: HeroController, action_name: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	hero._unhandled_input(ev)


# =============================================================================
# TEST 1 : ANTI-MANGE-INPUTS (HITSTOP 90 ms + BUFFER JUMP & DASH À t = 40 ms)
# =============================================================================
func _test_1_hitstop_input_buffer() -> void:
	print("[1] Anti-Mange-Inputs (Hitstop 90ms + Wall-Clock Input Buffer)")
	_release_all_inputs()
	_world.load_room_immediate("Alg09_Antichambre", Vector2(700.0, 630.0), 1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero
	_check(hero.is_on_floor(), "Hero settled cleanly on floor before hitstop jump test")

	# 1A. Test Jump pendant hitstop de 90 ms
	_world.juice.trigger_hitstop(0.090)
	var hitstop_engaged: bool = Engine.time_scale < 0.1
	_check(hitstop_engaged, "Hitstop engaged (time_scale=%.3f)" % Engine.time_scale)

	OS.delay_msec(40)
	_inject_action_to_hero(hero, "jump")

	# Attendre la fin du hitstop wall-clock (process_frame déclenche _process d'ArenaJuice)
	var guard_iters: int = 0
	while _world.juice.is_hitstop_active() and guard_iters < 60:
		OS.delay_msec(5)
		await process_frame
		guard_iters += 1
	_check(not _world.juice.is_hitstop_active() and Engine.time_scale >= 0.99, "Hitstop released cleanly via wall-clock timer")

	var jumped_in_2_frames: bool = false
	for _f in range(2):
		await physics_frame
		if hero.velocity.y < -300.0:
			jumped_in_2_frames = true
			break
	_check(jumped_in_2_frames, "Buffered 'jump' fired at t=40ms executed within 2 physics frames after hitstop (vy=%.1f)" % hero.velocity.y)

	# 1B. Test Dash pendant hitstop de 90 ms
	_world.load_room_immediate("Alg09_Antichambre", Vector2(560.0, 630.0), 1)
	await _tick_physics(10)
	hero._dash_cd_timer = 0.0
	_world.juice.trigger_hitstop(0.090)
	OS.delay_msec(40)
	_inject_action_to_hero(hero, "dash")

	guard_iters = 0
	while _world.juice.is_hitstop_active() and guard_iters < 60:
		OS.delay_msec(5)
		await process_frame
		guard_iters += 1

	var dashed_in_2_frames: bool = false
	for _f in range(2):
		await physics_frame
		if hero._dash_timer > 0.0 or absf(hero.velocity.x) > 550.0:
			dashed_in_2_frames = true
			break
	_check(dashed_in_2_frames, "Buffered 'dash' fired at t=40ms executed within 2 physics frames after hitstop (vx=%.1f)" % hero.velocity.x)


# =============================================================================
# TEST 2 : FLUIDITÉ COURBES SURFABLES (Alg01 Parabole + Alg02 Sinusoïde)
# =============================================================================
func _test_2_surfable_curves_fluidity() -> void:
	print("[2] Fluidite Courbes Surfables (Alg01 Parabola + Alg02 Sine Curve)")
	_release_all_inputs()
	var hero: HeroController = _world.hero

	# 2A. Parabole d'Alg01 (x = 1140..1520, sommet à x = 1330)
	_world.load_room_immediate("Alg01_Seuil", Vector2(1040.0, 694.0), 1)
	await _tick_physics(12)
	Input.action_press("move_right")

	var min_uphill_vx: float = 99999.0
	var max_downhill_vx: float = 0.0
	var uphill_samples: int = 0
	var downhill_samples: int = 0
	var downhill_airborne_frames: int = 0

	for _f in range(150):
		await physics_frame
		var hx: float = hero.global_position.x
		if hx >= 1160.0 and hx <= 1320.0:
			uphill_samples += 1
			min_uphill_vx = minf(min_uphill_vx, hero.velocity.x)
		elif hx >= 1350.0 and hx <= 1505.0:
			downhill_samples += 1
			max_downhill_vx = maxf(max_downhill_vx, hero.velocity.x)
			if not hero.is_on_floor():
				downhill_airborne_frames += 1
		if hx > 1550.0:
			break
	Input.action_release("move_right")

	_check(uphill_samples >= 8 and min_uphill_vx >= hero.move_speed * 0.95,
		"Alg01 Parabola uphill vx stays >=95%% move_speed (min=%.1f vs %.1f, n=%d)" % [min_uphill_vx, hero.move_speed * 0.95, uphill_samples])
	_check(downhill_samples >= 6 and downhill_airborne_frames == 0,
		"Alg01 Parabola downhill stays glued to curve (airborne_frames=%d, n=%d)" % [downhill_airborne_frames, downhill_samples])
	_check(max_downhill_vx >= hero.move_speed + 60.0,
		"Alg01 Parabola grants thrilling downhill boost (max_vx=%.1f vs base=%.1f)" % [max_downhill_vx, hero.move_speed])

	# 2B. Sinusoïde d'Alg02_ParvisDesSignes (x = 560..1440) — neutraliser les mobs pendant la mesure pure de pente
	_world.load_room_immediate("Alg02_ParvisDesSignes", Vector2(460.0, 698.0), 1)
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	await _tick_physics(12)
	Input.action_press("move_right")

	var sine_min_up_vx: float = 99999.0
	var sine_up_samples: int = 0
	var sine_down_samples: int = 0
	var sine_down_airborne: int = 0

	for _f in range(240):
		await physics_frame
		var hx: float = hero.global_position.x
		if hx >= 580.0 and hx <= 1425.0:
			var n: Vector2 = hero.get_floor_normal()
			if hero.is_on_floor() and n.x < -0.02:
				sine_up_samples += 1
				sine_min_up_vx = minf(sine_min_up_vx, hero.velocity.x)
			elif (hero.is_on_floor() and n.x > 0.02) or (not hero.is_on_floor()):
				sine_down_samples += 1
				if not hero.is_on_floor():
					sine_down_airborne += 1
		if hx > 1480.0:
			break
	Input.action_release("move_right")

	_check(sine_up_samples >= 10 and sine_min_up_vx >= hero.move_speed * 0.95,
		"Alg02 Sine curve uphill vx stays >=95%% move_speed (min=%.1f vs %.1f, n=%d)" % [sine_min_up_vx, hero.move_speed * 0.95, sine_up_samples])
	_check(sine_down_samples >= 10 and sine_down_airborne == 0,
		"Alg02 Sine curve downhill has 0 micro-liftoff frames (airborne=%d, n=%d)" % [sine_down_airborne, sine_down_samples])


# =============================================================================
# TEST 3 : ANTI-CONTOURNEMENT 5A (Alg01_Seuil)
# =============================================================================
func _test_3_alg01_anti_bypass_5a() -> void:
	print("[3] Anti-Contournement 5A (Alg01_Seuil non-bypassable monolith)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg01_Seuil", Vector2(1620.0, 694.0), -1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero

	# 3A. Joueur qui maintient uniquement move_left pendant 6s (360 frames à 60Hz) sans toucher EqualityBalance5A
	Input.action_press("move_left")
	for _f in range(360):
		await physics_frame
	Input.action_release("move_left")

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 450.0 and hero.global_position.x < 540.0,
		"Holding move_left for 6s without 5A passes smoothly under balance and is blocked squarely by MonolithWallAlg01 (room=%s, x=%.1f)" % [_world.current_room.room_id, hero.global_position.x])

	# 3B. Tentative de cheese par saut/wall-jump répété sans activer la balance
	Input.action_press("move_left")
	for f in range(120):
		if f % 14 == 0:
			_inject_action_to_hero(hero, "jump")
			Input.action_press("jump")
		elif f % 14 == 10:
			Input.action_release("jump")
		await physics_frame
	_release_all_inputs()

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 450.0,
		"Spamming jump/wall-jump against MonolithWallAlg01 overhang cannot bypass 5A (x=%.1f)" % hero.global_position.x)

	# 3C. Résolution légitime V1.3b : monter sur PlatformA (x=932), A descend / B (x=648) monte, sauter A -> B -> monolithe -> Ouest !
	var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	_check(eq != null, "EqualityBalance5A exists in Alg01_Seuil")
	Input.action_press("move_right")
	for _f in range(95):
		await physics_frame
		if hero.global_position.x >= 930.0:
			break
	Input.action_release("move_right")
	await _tick_physics(6)
	_inject_action_to_hero(hero, "jump")
	Input.action_press("jump")
	await _tick_physics(22)
	Input.action_release("jump")
	await _tick_physics(42)

	_check(eq._phase > 0.65 and eq.plat_a.position.y > eq.platform_a_base.y and eq.plat_b.position.y < eq.platform_b_base.y,
		"Counterweight 5A active on PlatformA (phase=%.2f, A_y=%.1f > %.1f, B_y=%.1f < %.1f)" % [eq._phase, eq.plat_a.position.y, eq.platform_a_base.y, eq.plat_b.position.y, eq.platform_b_base.y])
	_check("alg_balance_pair" in _world.save_mgr.discovered_notebook, "Activating EqualityBalance5A unlocks 'alg_balance_pair' in Carnet")

	# Saut 1 : s'avancer au bord Ouest de A (x<=872) puis sauter sur B élevé, puis Saut 2 : B -> MonolithWallAlg01 -> Ouest Alg02_ParvisDesSignes
	Input.action_press("move_left")
	var jumped_to_b: bool = false
	var landed_on_b: bool = false
	var jumped_over_mono: bool = false
	var jump_hold_frames: int = 0
	var crossed_monolith: bool = false
	var entered_alg02: bool = false
	for f in range(360):
		if jump_hold_frames > 0:
			jump_hold_frames -= 1
			if jump_hold_frames == 0:
				Input.action_release("jump")
		if not jumped_to_b and hero.global_position.x <= 872.0 and hero.is_on_floor():
			_inject_action_to_hero(hero, "jump")
			Input.action_press("jump")
			jump_hold_frames = 24
			jumped_to_b = true
		if jumped_to_b and not landed_on_b and hero.global_position.x <= 725.0 and hero.global_position.y <= 540.0 and hero.is_on_floor():
			landed_on_b = true
		if landed_on_b and not jumped_over_mono and hero.global_position.x <= 625.0 and hero.is_on_floor():
			_inject_action_to_hero(hero, "jump")
			Input.action_press("jump")
			jump_hold_frames = 24
			jumped_over_mono = true
		await physics_frame
		if _world.current_room.room_id == "Alg02_ParvisDesSignes":
			entered_alg02 = true
			crossed_monolith = true
			break
		if hero.global_position.x < 330.0:
			crossed_monolith = true
	Input.action_release("jump")
	Input.action_release("move_left")
	var tw_guard: int = 0
	while _world._is_transitioning and tw_guard < 40:
		await process_frame
		tw_guard += 1
	if _world.current_room.room_id == "Alg02_ParvisDesSignes":
		entered_alg02 = true

	_check(crossed_monolith and entered_alg02,
		"After activating 5A counterweight A->B, Hero smoothly crosses MonolithWallAlg01 and exits West into Alg02_ParvisDesSignes (room=%s, x=%.1f)" % [_world.current_room.room_id, hero.global_position.x])


# =============================================================================
# TEST 4 : ANTI-EMPILEMENT CONSTRUCTION '=' (MAX 1 ACTIVE)
# =============================================================================
func _test_4_construction_anti_stack() -> void:
	print("[4] Anti-Empilement Construction '=' (max 1 active construct)")
	_release_all_inputs()
	_world.load_room_immediate("Alg09_Antichambre", Vector2(700.0, 630.0), 1)
	await _tick_physics(6)
	var hero: HeroController = _world.hero

	for _i in range(3):
		hero.property_system.resonance = PropertySystem.MAX_RESONANCE
		hero._trigger_construction()
		await process_frame

	await process_frame
	var live_constructs: int = 0
	for c in get_nodes_in_group("constructs"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			live_constructs += 1
	_check(live_constructs == 1, "3 consecutive _trigger_construction() calls leave exactly 1 active construct (found=%d)" % live_constructs)


# =============================================================================
# TEST 5 : ANTI-SPAM IMPULSION 3C (2 CHARGES EN COMBAT, INFINI HORS COMBAT)
# =============================================================================
func _test_5_impulse_anti_spam() -> void:
	print("[5] Anti-Spam Impulsion 3C (2 combat charges + melee/parry recharge + infinite out of combat)")
	_release_all_inputs()
	var hero: HeroController = _world.hero

	# 5A. Combat actif dans Alg02_ParvisDesSignes (3 ennemis vivants)
	_world.load_room_immediate("Alg02_ParvisDesSignes", Vector2(1820.0, 694.0), -1)
	await _tick_physics(6)
	hero.property_system.set_max_impulse_charges(2)
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 0.0)
	hero.property_system.refill_impulse_charges()
	_check(hero._is_in_active_combat(), "Hero detects active combat in Alg02_ParvisDesSignes")

	var waves_before: int = _count_impulse_waves()
	var fired_count: int = 0
	for _i in range(5):
		hero._impulse_cd_timer = 0.0
		var before_c: int = hero.property_system.impulse_charges
		hero._fire_impulse()
		if hero.property_system.impulse_charges < before_c:
			fired_count += 1
	await process_frame
	var waves_spawned: int = _count_impulse_waves() - waves_before

	_check(fired_count == 2 and waves_spawned == 2 and hero.property_system.impulse_charges == 0,
		"In active combat, 5 rapid Impulsion attempts fire ONLY 2 waves (fired=%d, spawned=%d, charges=%d)" % [fired_count, waves_spawned, hero.property_system.impulse_charges])

	# Recharge par 2 coups mêlée = +1 charge
	hero.property_system.on_melee_hit_recharges_impulse()
	_check(hero.property_system.impulse_charges == 0, "1 melee hit does not yet restore a charge (needs 2)")
	hero.property_system.on_melee_hit_recharges_impulse()
	_check(hero.property_system.impulse_charges == 1, "2nd melee hit restores +1 Impulsion charge")

	# Recharge par 1 parade = +1 charge
	hero.property_system.on_parry_recharges_impulse()
	_check(hero.property_system.impulse_charges == 2, "1 successful parry restores +1 Impulsion charge (back to 2/2)")

	# 5B. Hors combat dans Alg09_Antichambre (0 ennemi) : Impulsion infinie pour les énigmes 5C !
	_world.load_room_immediate("Alg09_Antichambre", Vector2(700.0, 630.0), 1)
	await _tick_physics(6)
	_check(not hero._is_in_active_combat(), "Alg09_Antichambre recognized as out-of-combat")
	var ooc_waves_before: int = _count_impulse_waves()
	for _i in range(5):
		hero._impulse_cd_timer = 0.0
		hero._fire_impulse()
	await process_frame
	var ooc_spawned: int = _count_impulse_waves() - ooc_waves_before
	_check(ooc_spawned == 5, "Out of combat, all 5 Impulsions fire freely for puzzles (spawned=%d)" % ooc_spawned)


func _count_impulse_waves() -> int:
	var n: int = 0
	for c in _world.get_children():
		if c is ImpulseWave and is_instance_valid(c) and not c.is_queued_for_deletion():
			n += 1
	return n


# =============================================================================
# TEST 6 : ANTI-CHEESE BOSS (L'ÉQUATION SOUVERAINE DANS Alg05_BossArena)
# =============================================================================
func _test_6_boss_anti_cheese() -> void:
	print("[6] Anti-Cheese Boss (L'Equation Souveraine — reachability, >=18s, 8s collapse immunity, Phase 2)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1380.0, 630.0), -1)
	await _tick_physics(15)

	var boss: BossSovereignEquation = _world.current_room._active_boss if _world.current_room else null
	_check(is_instance_valid(boss), "BossSovereignEquation spawned cleanly in Alg10_AreneSouveraine")
	_check(not _world.room_banner.visible, "V1.3b Polish: Room banner killed immediately on Boss spawn (zero ghost text)")
	if not is_instance_valid(boss):
		return

	_check(boss.arena_center.y <= 460.0 and is_equal_approx(boss.floor_y, 640.0),
		"Boss lowered to reachable arena_center.y=%.1f (<=460) and aligned floor_y=%.1f (==640)" % [boss.arena_center.y, boss.floor_y])

	var hero: HeroController = _world.hero
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
	hero.property_system.refill_impulse_charges()

	var defeated: bool = false
	var max_phase: int = 1
	var saw_sweep: bool = false
	var saw_transpose: bool = false
	var recorded_collapses: Array[float] = []
	var fight_elapsed: float = 0.0
	var max_frames: int = 60 * 70 # 70 s max simulated

	boss.boss_defeated.connect(func() -> void: defeated = true)

	# Bot spammer agressif : poursuit les bras/cœur du boss, saute, attaque + spamme E (Impulsion) + F (Construction) + K (Parade)
	for f in range(max_frames):
		await physics_frame
		fight_elapsed += 1.0 / 60.0

		if defeated or not is_instance_valid(boss):
			defeated = true
			break

		max_phase = maxi(max_phase, boss.phase)
		if boss.did_sweep_active or boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE:
			saw_sweep = true
		if boss.did_transpose or boss.state == BossSovereignEquation.BossState.TRANSPOSE:
			saw_transpose = true
		recorded_collapses = boss.collapse_timestamps.duplicate()

		# Garde le bot vivant pour mesurer la vraie durée de combat maximale anti-cheese
		if hero.hp <= 2:
			hero.hp = hero.max_hp

		# Choisir la cible Boss la plus proche (TermLeft / TermRight / EqualsCore)
		var target_pos: Vector2 = boss.eq_center.global_position
		if boss.state != BossSovereignEquation.BossState.COLLAPSED:
			var dl: float = hero.global_position.distance_to(boss.term_left.global_position)
			var dr: float = hero.global_position.distance_to(boss.term_right.global_position)
			target_pos = boss.term_left.global_position if dl <= dr else boss.term_right.global_position

		var dx: float = target_pos.x - hero.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx < -48.0:
			Input.action_press("move_left")
		elif dx > 48.0:
			Input.action_press("move_right")

		# Saut vers le boss s'il est en l'air et proche
		if absf(dx) < 150.0 and target_pos.y < hero.global_position.y - 75.0 and hero.is_on_floor() and (f % 18 == 0):
			_inject_action_to_hero(hero, "jump")

		# Spamme Attaque, Impulsion (E), Construction (F), Parade (K sur charges parables)
		if absf(dx) < 165.0 and absf(target_pos.y - (hero.global_position.y - 35.0)) < 145.0:
			if f % 10 == 0:
				_inject_action_to_hero(hero, "attack")
		if f % 25 == 5:
			_inject_action_to_hero(hero, "impulse")
		if f % 35 == 12 and hero.property_system.can_construct():
			_inject_action_to_hero(hero, "construct")
		if boss.state == BossSovereignEquation.BossState.COMP_CHARGE and absf(dx) < 160.0 and (f % 12 == 0):
			_inject_action_to_hero(hero, "parry")

	_release_all_inputs()

	# Vérifier l'espacement minimum de 8.0 s entre deux effondrements consécutifs
	var min_collapse_gap: float = 999.0
	for i in range(1, recorded_collapses.size()):
		min_collapse_gap = minf(min_collapse_gap, recorded_collapses[i] - recorded_collapses[i - 1])

	_check(defeated, "Spammer bot was able to reach and defeat lowered Boss (elapsed=%.2fs)" % fight_elapsed)
	_check(fight_elapsed >= 18.0, "Boss fight resists spammer melt for >= 18.0s (elapsed=%.2fs)" % fight_elapsed)
	_check(min_collapse_gap >= 8.0, "Consecutive boss collapses separated by >= 8.0s (count=%d, min_gap=%.2fs)" % [recorded_collapses.size(), min_collapse_gap])
	_check(max_phase >= 2, "Boss reliably reached Phase >= 2 before death (max_phase=%d)" % max_phase)
	_check(saw_sweep and saw_transpose, "Boss executed BOTH SWEEP_ACTIVE (%s) and TRANSPOSE (%s) before death" % [str(saw_sweep), str(saw_transpose)])


# =============================================================================
# TEST 7 : GARDE AUDIO & VISUEL (LOIS PERMANENTES AGENTS.md)
# =============================================================================
func _test_7_audio_and_visual_guards() -> void:
	print("[7] Garde Audio & Visuel (0 synth, 100% CC0 .ogg, manifest/audit sheet, 0 _draw(), Dead Cells Hero)")
	var audio_src := FileAccess.get_file_as_string("res://audio/math_audio_engine.gd")
	var has_forbidden_audio: bool = (
		audio_src.contains("_synth_")
		or audio_src.contains("_pack_pcm16")
		or audio_src.contains("sin(TAU")
		or audio_src.contains("AudioStreamGenerator")
	)
	_check(not has_forbidden_audio, "math_audio_engine.gd contains ZERO sine synthesis (_synth_ / sin(TAU / AudioStreamGenerator)")

	# Extraire tous les chemins res://assets/audio/... référencés et vérifier leur présence sur disque
	var rx := RegEx.new()
	rx.compile("res://assets/audio/[A-Za-z0-9_./-]+\\.(?:ogg|wav)")
	var matches: Array[RegExMatch] = rx.search_all(audio_src)
	var missing_audio: Array[String] = []
	var checked_audio: Dictionary = {}
	for m in matches:
		var p: String = m.get_string()
		if not checked_audio.has(p):
			checked_audio[p] = true
			if not FileAccess.file_exists(p):
				missing_audio.append(p)
	_check(checked_audio.size() >= 18 and missing_audio.is_empty(),
		"All %d referenced CC0 audio files exist on disk (missing=%d)" % [checked_audio.size(), missing_audio.size()])

	_check(FileAccess.file_exists("res://assets/audio/LICENSES.md"), "res://assets/audio/LICENSES.md exists")
	_check(FileAccess.file_exists("res://AGENTS.md"), "res://AGENTS.md permanent laws exist")
	_check(FileAccess.file_exists("res://tools/asset_manifest.json"), "res://tools/asset_manifest.json exists")
	_check(FileAccess.file_exists("res://tools/audit_sheet_v1_2.png") and FileAccess.file_exists("res://tools/audit_sheet_v1_2.jpg"),
		"res://tools/audit_sheet_v1_2.png and .jpg exist")
	_check(FileAccess.file_exists("res://tools/check_2b_overlay_idle_run.png"),
		"res://tools/check_2b_overlay_idle_run.png Piste B overlay check exists")
	_check(FileAccess.file_exists("res://tools/check_2b_overlay_full_kit.png"),
		"res://tools/check_2b_overlay_full_kit.png full 12-state Piste B overlay exists")

	# Vérifier Hero.tscn : 100 % Piste B 2D sur les 12 états + Touche A + architecture 2B/2C + ZERO résidu 3D Blender
	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	var aspr: AnimatedSprite2D = hero_inst.get_node_or_null("RigRoot/VisualSquash/HeroSprite") as AnimatedSprite2D
	var old_skel: Node = hero_inst.get_node_or_null("RigRoot/Skeleton2D")
	var old_cape: Node = hero_inst.get_node_or_null("RigRoot/CapeLine")
	var ink_p: Node = hero_inst.get_node_or_null("InkWispsParticles")
	var ink_r1: Node = hero_inst.get_node_or_null("InkRibbonUpper")
	var ink_r2: Node = hero_inst.get_node_or_null("InkRibbonLower")
	var anim_count: int = aspr.sprite_frames.get_animation_names().size() if (aspr and aspr.sprite_frames) else 0
	var idle_cnt: int = aspr.sprite_frames.get_frame_count(&"idle") if (aspr and aspr.sprite_frames) else 0
	var run_cnt: int = aspr.sprite_frames.get_frame_count(&"run") if (aspr and aspr.sprite_frames) else 0
	var expected_piste_b := {
		"idle": ["hero_idle_strip.png", 4],
		"run": ["hero_run_strip.png", 6],
		"jump_rise": ["hero_jump_rise_strip.png", 2],
		"fall": ["hero_fall_strip.png", 2],
		"wall_slide": ["hero_wall_slide_strip.png", 1],
		"dash": ["hero_dash_strip.png", 1],
		"attack_1": ["hero_attack1_strip.png", 2],
		"attack_2": ["hero_attack2_strip.png", 2],
		"attack_3": ["hero_attack3_strip.png", 2],
		"pogo_down": ["hero_pogo_strip.png", 2],
		"parry": ["hero_parry_strip.png", 1],
		"hurt": ["hero_hurt_strip.png", 1],
	}
	var all_piste_b_valid: bool = (aspr != null and aspr.sprite_frames != null and anim_count == 12)
	if all_piste_b_valid:
		for aname in expected_piste_b.keys():
			var exp_info: Array = expected_piste_b[aname]
			var exp_path := "res://assets/sprites/hero_sheet/" + str(exp_info[0])
			var exp_cnt: int = int(exp_info[1])
			if not aspr.sprite_frames.has_animation(aname) or aspr.sprite_frames.get_frame_count(aname) != exp_cnt:
				all_piste_b_valid = false
				break
			for fi in range(exp_cnt):
				var tex: Texture2D = aspr.sprite_frames.get_frame_texture(aname, fi)
				if not (tex is AtlasTexture) or (tex as AtlasTexture).atlas == null or (tex as AtlasTexture).atlas.resource_path != exp_path:
					all_piste_b_valid = false
					break
	var legacy_3d_strips := [
		"res://assets/sprites/hero_sheet/hero_attack_1_strip.png",
		"res://assets/sprites/hero_sheet/hero_attack_2_strip.png",
		"res://assets/sprites/hero_sheet/hero_attack_3_strip.png",
		"res://assets/sprites/hero_sheet/hero_pogo_down_strip.png",
	]
	var legacy_leftover: int = 0
	for lp in legacy_3d_strips:
		if FileAccess.file_exists(lp):
			legacy_leftover += 1
	var has_dual_form: bool = hero_inst.get("frames_2b_pure") != null and hero_inst.has_method("set_hero_form")
	_check(all_piste_b_valid and legacy_leftover == 0 and ink_p != null and ink_r1 != null and ink_r2 != null and has_dual_form and old_skel == null and old_cape == null,
		"Hero.tscn uses 100%% Piste B 2D (anims=%d, idle=%df, run=%df, legacy_3d=%d) + Touche A + dual 2B/2C" % [anim_count, idle_cnt, run_cnt, legacy_leftover])
	hero_inst.free()

	# Zéro _draw() / draw_line() / draw_rect() & zéro Skeleton2D mort dans build_scenes.gd
	var bs_src := FileAccess.get_file_as_string("res://tools/build_scenes.gd")
	_check(not bs_src.contains("func _make_bone(") and not bs_src.contains("func _populate_hero_animations("),
		"Dead Skeleton2D functions removed cleanly from tools/build_scenes.gd")
	var bad_hits: Array[String] = []
	for d in ["res://entities", "res://world", "res://arenas", "res://ui"]:
		_scan_gd_for_draw(d, bad_hits)
	_check(bad_hits.is_empty(), "Zero _draw()/draw_line()/draw_rect() calls across entities/world/arenas/ui (hits=%d)" % bad_hits.size())


# =============================================================================
# TESTS V1.3a (PROFONDEUR TACTIQUE 7/10, NOUVEAUX ENNEMIS & BOSS 3 PHASES)
# =============================================================================
func _test_8_balance_counterweight_v2() -> void:
	print("[8] Balance Counterweight v2 (never elevator, A drops -> B rises)")
	_release_all_inputs()
	_world.load_room_immediate("Alg01_Seuil", Vector2(932.0, 540.0), -1)
	await _tick_physics(35)
	var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	_check(eq != null and eq.plat_a.position.y > eq.platform_a_base.y + 20.0 and eq.plat_b.position.y < eq.platform_b_base.y - 20.0,
		"Standing on PlatformA lowers A (y=%.1f) and raises B (y=%.1f) like a real counterweight" % [eq.plat_a.position.y, eq.plat_b.position.y])

	# Direct step on resting B (without weighting A) must sink B instead of rising!
	_world.load_room_immediate("Alg01_Seuil", Vector2(648.0, 540.0), 1)
	await _tick_physics(35)
	eq = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	_check(eq != null and eq.plat_b.position.y > eq.platform_b_base.y + 15.0,
		"Stepping directly on resting PlatformB sinks B (y=%.1f > %.1f, never an elevator)" % [eq.plat_b.position.y, eq.platform_b_base.y])


func _test_9_mob_plus_armor_and_cancel() -> void:
	print("[9] MobPlus Frontal Armor (40% melee) vs Back (100%) & Annulation =0 (>=60% HP)")
	_release_all_inputs()
	_world.load_room_immediate("Alg09_Antichambre", Vector2(460.0, 630.0), 1)
	await _tick_physics(6)
	var mob: MobGlyph = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as MobGlyph
	_world.current_room.add_child(mob)
	mob.juice = _world.juice
	mob.hero = _world.hero
	mob.global_position = Vector2(640.0, 630.0)
	mob.facing_dir = -1.0 # Face vers la gauche (où se trouve le héros)
	await _tick_physics(2)

	var hp_start: int = mob.hp
	mob.take_hero_hit(20, Vector2.RIGHT, _world.hero)
	var dmg_front: int = hp_start - mob.hp
	_check(mob.has_frontal_armor and dmg_front == 8, "Frontal melee on armored MobPlus deals 40%% dmg (%d/20)" % dmg_front)

	# Frappe dans le dos (héros placé à droite x=740 pendant que MobPlus regarde à gauche)
	_world.hero.global_position = Vector2(740.0, 630.0)
	var hp_mid: int = mob.hp
	mob.take_hero_hit(10, Vector2.LEFT, _world.hero)
	_check(hp_mid - mob.hp == 10, "Back melee bypasses armor and deals 100%% dmg (%d)" % (hp_mid - mob.hp))

	# Re-spawn MobPlus frais pour tester Annulation = 0 complète (>=60% PV + armure détruite)
	mob.queue_free()
	await process_frame
	var mob2: MobGlyph = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as MobGlyph
	_world.current_room.add_child(mob2)
	mob2.juice = _world.juice
	mob2.hero = _world.hero
	mob2.global_position = Vector2(640.0, 630.0)
	await _tick_physics(2)
	var hp2_before: int = mob2.hp
	mob2.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.RIGHT, _world.hero)
	await process_frame
	var hp2_lost_ratio: float = float(hp2_before - mob2.hp) / float(mob2.max_hp)
	_check(not mob2.has_frontal_armor and hp2_lost_ratio >= 0.60 and mob2.state == MobGlyph.State.STUNNED,
		"Impulsion '-' shatters MobPlus armor, removes %.0f%% HP, and stuns" % (hp2_lost_ratio * 100.0))
	mob2.queue_free()
	await process_frame


func _test_10_mob_minus_polarity_flip() -> void:
	print("[10] MobMinus Polarity Flip −(−x) = +x")
	_release_all_inputs()
	_world.load_room_immediate("Alg09_Antichambre", Vector2(460.0, 630.0), 1)
	await _tick_physics(6)
	var mob: MobGlyph = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as MobGlyph
	_world.current_room.add_child(mob)
	mob.juice = _world.juice
	mob.hero = _world.hero
	mob.global_position = Vector2(680.0, 520.0)
	await _tick_physics(2)

	mob.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.RIGHT, _world.hero)
	await _tick_physics(4)
	_check(mob.sign_value == 1 and mob.is_polarity_flipped and mob.state == MobGlyph.State.STUNNED,
		"Impulsion '-' flips MobMinus from -1 to +1 (flipped=%s, state=%d)" % [str(mob.is_polarity_flipped), mob.state])
	mob.queue_free()
	await process_frame


func _test_11_multiplier_2x_split_and_eq_link() -> void:
	print("[11] Le Multiplicateur (2x) Split <=60% HP & Construction '=' x1.5 Link")
	_release_all_inputs()
	_world.load_room_immediate("Alg09_Antichambre", Vector2(640.0, 630.0), 1)
	await _tick_physics(6)
	var hero: HeroController = _world.hero
	var mm: MobMultiplier = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as MobMultiplier
	_world.current_room.add_child(mm)
	mm.juice = _world.juice
	mm.hero = hero
	mm.global_position = Vector2(720.0, 630.0)
	var clones: Array[MobMultiplier] = []
	mm.split_occurred.connect(func(a: MobMultiplier, b: MobMultiplier) -> void:
		clones.append(a)
		clones.append(b)
	)
	await _tick_physics(2)

	mm.take_hero_hit(65, Vector2.RIGHT, hero) # 135 -> 70 (51.8% <= 60%)
	await _tick_physics(4)
	_check(clones.size() == 2 and is_instance_valid(clones[0]) and is_instance_valid(clones[1]) and clones[0].is_clone and clones[1].is_clone,
		"MobMultiplier 2x splits into 2 independent 'x' clones at <=60%% HP (clones=%d)" % clones.size())
	if clones.size() == 2:
		clones[0].global_position = Vector2(670.0, 630.0)
		clones[1].global_position = Vector2(790.0, 630.0)
		hero.global_position = Vector2(620.0, 630.0)
		hero.facing = 1
		hero.property_system.resonance = PropertySystem.MAX_RESONANCE
		hero._trigger_construction()
		await _tick_physics(3)
		var c0_hp_before: int = clones[0].hp
		var c1_hp_before: int = clones[1].hp
		var eq_node: ConstructionEquality = get_nodes_in_group("constructs")[0] as ConstructionEquality
		clones[0].take_hero_hit(12, Vector2.RIGHT, hero)
		eq_node.propagate_shared_damage(clones[0], 12)
		var c1_lost: int = c1_hp_before - clones[1].hp
		_check(c0_hp_before - clones[0].hp == 12 and c1_lost == 18,
			"Construction '=' links 2x clones and propagates x1.5 shared damage (12 -> %d)" % c1_lost)
		for cl in clones:
			if is_instance_valid(cl):
				cl.queue_free()
	await process_frame


func _test_12_miniboss_binomial() -> void:
	print("[12] Mini-Boss Le Binome (+x tied to -b): >25% Transfer + Defeat in Alg08_TribunalDuPivot")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(1580.0, 694.0), -1)
	await _tick_physics(8)
	var mb: MinibossBinomial = _world.current_room.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	var west_bar: ArenaLockBarrier = _world.current_room.get_node_or_null("WestMinibossBarrier") as ArenaLockBarrier
	_check(mb != null and west_bar != null and west_bar.is_locked, "MinibossBinomial active in Alg08_TribunalDuPivot with West barrier locked")
	if mb == null:
		return
	var mb_state := {"defeated": false, "transfers": 0}
	mb.energy_transferred.connect(func(_f: String, _t: String, _amt: int) -> void:
		mb_state["transfers"] = int(mb_state["transfers"]) + 1
	)
	mb.miniboss_defeated.connect(func() -> void:
		mb_state["defeated"] = true
	)
	await _tick_physics(2)

	# Blesse uniquement +x de 42 PV (>25% de 120 = 30) -> déclenche transfert 12 PV + enrage 4s
	mb.duelist_x.take_hero_hit(42, Vector2.RIGHT, _world.hero)
	await _tick_physics(4)
	_check(int(mb_state["transfers"]) >= 1 and mb.transfer_count >= 1 and mb.duelist_x.enraged_timer >= 3.0 and mb.duelist_b.hp == 108,
		"HP gap >25%% triggers energy transfer (transfers=%d, b_hp=%d, x_hp=%d, enrage=%.1fs)" % [int(mb_state["transfers"]), mb.duelist_b.hp, mb.duelist_x.hp, mb.duelist_x.enraged_timer])

	# Défaite propre équilibrée des deux duellistes -> déverrouille la barrière Ouest vers Alg09 !
	mb.duelist_x.take_shared_equality_damage(150)
	mb.duelist_b.take_shared_equality_damage(150)
	await _tick_physics(35)
	_check(bool(mb_state["defeated"]) and not west_bar.is_locked and _world.save_mgr.has_defeated_miniboss("binomial"),
		"Defeating Le Binome unlocks West barrier to Alg09 and saves miniboss_binomial")


func _test_13_boss_3_phases_and_7_of_10_advantage() -> void:
	print("[13] Boss 3 Phases + Tactical 7/10 Bot >= 1.8x faster than Pure Melee Bot")
	# --- RUN A : Pure Melee Bot (spams one arm -> Phase 1 shield sanction, no Impulsion cancel) ---
	var melee_res: Dictionary = await _run_boss_bot(false)
	# --- RUN B : Tactical 7/10 Bot (alternates arms, intentionally tests -(-) overload once in P2, parries + cancels + arms) ---
	var tact_res: Dictionary = await _run_boss_bot(true)

	var melee_t: float = float(melee_res["elapsed"])
	var tact_t: float = float(tact_res["elapsed"])
	var speedup: float = melee_t / maxf(0.1, tact_t)
	_check(bool(melee_res["defeated"]) and bool(melee_res["did_shield"]) and int(melee_res["max_phase"]) == 3,
		"Pure Melee bot wins cleanly via 3 phases with Phase 1 arm shield sanction (t=%.2fs)" % melee_t)
	_check(bool(tact_res["defeated"]) and bool(tact_res["did_overload"]) and bool(tact_res["did_cancel"]) and int(tact_res["max_phase"]) == 3,
		"Tactical 7/10 bot hits all 3 phases, P2 overload -(-)=+, and P2 Cancel =0 (t=%.2fs)" % tact_t)
	_check(speedup >= 2.15 and speedup <= 2.90 and tact_t >= 22.0 and tact_t <= 28.5,
		"V1.3c Calibration: Tactical 7/10 Boss duel in 22-28s band (%.2fx: tact=%.2fs vs melee=%.2fs)" % [speedup, tact_t, melee_t])
	_check(float(tact_res["max_p3_orbit_dx"]) >= 170.0 and float(tact_res["max_p3_orbit_dy"]) >= 112.0,
		"V1.3c Orbit: Phase 3 Isolation arm orbit cleanly clears '=' (dx=%.1fpx, dy=%.1fpx)" % [float(tact_res["max_p3_orbit_dx"]), float(tact_res["max_p3_orbit_dy"])])


func _run_boss_bot(tactical: bool) -> Dictionary:
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1380.0, 630.0), -1)
	await _tick_physics(15)
	var boss: BossSovereignEquation = _world.current_room._active_boss
	var hero: HeroController = _world.hero
	hero.property_system.set_max_impulse_charges(2)
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
	hero.property_system.refill_impulse_charges()

	var bot_state := {"defeated": false}
	var max_phase := 1
	var did_shield := false
	var did_overload := false
	var did_cancel := false
	var max_p3_orbit_dx := 0.0
	var max_p3_orbit_dy := 0.0
	var elapsed := 0.0
	var tested_overload := false
	boss.boss_defeated.connect(func() -> void: bot_state["defeated"] = true)

	for f in range(60 * 95):
		await physics_frame
		elapsed += 1.0 / 60.0
		if bool(bot_state["defeated"]) or not is_instance_valid(boss):
			bot_state["defeated"] = true
			break
		max_phase = maxi(max_phase, boss.phase)
		if boss.phase == 3 and boss.state == BossSovereignEquation.BossState.HOVER:
			max_p3_orbit_dx = maxf(max_p3_orbit_dx, absf(boss.term_left.position.x - boss.eq_center.position.x))
			max_p3_orbit_dy = maxf(max_p3_orbit_dy, absf(boss.term_left.position.y - boss.eq_center.position.y))
		did_shield = did_shield or boss.did_phase1_shield
		did_overload = did_overload or boss.did_phase2_overload
		did_cancel = did_cancel or boss.did_phase2_cancel_zero
		if hero.hp <= 2:
			hero.hp = hero.max_hp

		var target_part: Node2D = boss.eq_center
		if boss.state != BossSovereignEquation.BossState.COLLAPSED:
			if tactical:
				if boss.phase == 3:
					target_part = boss.eq_center
				elif boss.left_sign > 0:
					target_part = boss.term_left
				else:
					target_part = boss.term_right
			else:
				# Pure melee spams left arm first to trigger Phase 1 shield sanction
				target_part = boss.term_left if boss.phase == 1 else (boss.term_left if (f / 40) % 2 == 0 else boss.term_right)

		var dx: float = target_part.global_position.x - hero.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx < -46.0:
			Input.action_press("move_left")
		elif dx > 46.0:
			Input.action_press("move_right")
		if absf(dx) < 160.0 and target_part.global_position.y < hero.global_position.y - 75.0 and hero.is_on_floor() and (f % 16 == 0):
			_inject_action_to_hero(hero, "jump")

		if absf(dx) < 165.0 and absf(target_part.global_position.y - (hero.global_position.y - 35.0)) < 145.0:
			if f % (8 if tactical else 12) == 0:
				_inject_action_to_hero(hero, "attack")

		if tactical:
			if boss.phase == 2 and not tested_overload and boss.state == BossSovereignEquation.BossState.HOVER and boss._phase2_invuln_timer <= 0.0 and boss._impulse_hurt_cd <= 0.0 and hero.property_system.impulse_charges > 0:
				tested_overload = true
				var neg_part: Area2D = boss.term_right if boss.right_sign < 0 else boss.term_left
				var neg_side: int = 1 if neg_part == boss.term_right else -1
				if hero.property_system.spend_impulse_charge(true):
					hero._impulse_cd_timer = 0.35
					boss.handle_part_impulse(neg_part, neg_side, PropertySystem.PropertyType.NEGATE, hero)
			elif f % 26 == 4 and boss.state != BossSovereignEquation.BossState.TRANSPOSE and boss._phase2_invuln_timer <= 0.0 and hero._impulse_cd_timer <= 0.0 and hero.property_system.impulse_charges > 0:
				var pos_part: Area2D = boss.term_left if boss.left_sign > 0 else boss.term_right
				var pos_side: int = -1 if pos_part == boss.term_left else 1
				if boss.phase == 3:
					pos_part = boss.eq_bar_top
					pos_side = 0
				if hero.property_system.spend_impulse_charge(true):
					hero._impulse_cd_timer = 0.35
					boss.handle_part_impulse(pos_part, pos_side, PropertySystem.PropertyType.NEGATE, hero)
			if (boss.state == BossSovereignEquation.BossState.COMP_CHARGE or boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE) and (f % 16 == 0):
				_inject_action_to_hero(hero, "parry")

	_release_all_inputs()
	return {
		"defeated": bool(bot_state["defeated"]),
		"elapsed": elapsed,
		"max_phase": max_phase,
		"did_shield": did_shield,
		"did_overload": did_overload,
		"did_cancel": did_cancel,
		"max_p3_orbit_dx": max_p3_orbit_dx,
		"max_p3_orbit_dy": max_p3_orbit_dy,
	}


# =============================================================================
# TESTS V1.3b : ÉNIGME 2 TEMPS Alg04 + PERSISTANCE COMPLÈTE METROIDVANIA
# =============================================================================
func _test_14_alg04_two_step_5c_puzzle() -> void:
	print("[14] Alg04_GalerieDesSignes Two-Step 5C Puzzle (FluxInverter + InvertedBridge)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1380.0, 566.0), -1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero
	# V1.3c Anti-contournement bas : impossible de passer sous FluxInverter5C depuis le couloir bas Est !
	hero.place_in_room(Vector2(1500.0, 694.0), -1)
	await _tick_physics(4)
	Input.action_press("move_left")
	await _tick_physics(60)
	Input.action_release("move_left")
	_check(hero.global_position.x >= 1330.0, "V1.3c Alg04: lower masonry pier blocks East->West bypass under FluxInverter (x=%.1f >= 1330)" % hero.global_position.x)

	# V1.3c Anti-softlock Ouest : depuis la fosse Ouest (x=1040, y=694), un simple saut remonte sur row 9 (y<=584) !
	hero.place_in_room(Vector2(1040.0, 694.0), 1)
	await _tick_physics(4)
	Input.action_press("move_right")
	_inject_action_to_hero(hero, "jump")
	Input.action_press("jump")
	await _tick_physics(22)
	Input.action_release("jump")
	await _tick_physics(16)
	Input.action_release("move_right")
	_check(hero.global_position.y <= 584.0, "V1.3c Alg04: West pit preserves easy jump return to gallery y<=584 (y=%.1f)" % hero.global_position.y)

	_world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1380.0, 566.0), -1)
	await _wait_if_needed()
	await _tick_physics(6)
	var flux: FluxInverter = _world.current_room.get_node_or_null("FluxInverter5C") as FluxInverter
	var bridge: EqualityBalancePair = _world.current_room.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
	_check(flux != null and flux.is_repelling and bridge != null and bridge.inverted_mode,
		"Alg04 starts with active FluxInverter and misaligned InvertedBridge5C")

	# Tentative de forcer le passage à l'Ouest contre le FluxInverter actif -> repoussé à l'Est !
	Input.action_press("move_left")
	await _tick_physics(45)
	Input.action_release("move_left")
	_check(hero.global_position.x > 1180.0, "Active FluxInverter repels hero East and blocks brute-force crossing (x=%.1f)" % hero.global_position.x)

	# Temps 1 : Impulsion '-' sur FluxInverter -> polarité inversée !
	hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	flux.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, hero)
	await _tick_physics(4)
	_check(not flux.is_repelling, "Step 1 solved: Impulsion '-' neutralizes FluxInverter")

	# Temps 2 : Impulsion '-' sur InvertedBridge5C -> pont aligné + Carnet !
	bridge.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, hero)
	await _tick_physics(4)
	_check(bridge.is_bridge_aligned() and "systemic_invert_bridge" in _world.save_mgr.discovered_notebook,
		"Step 2 solved: Impulsion '-' aligns InvertedBridge5C & unlocks 'systemic_invert_bridge'")


func _test_15_v1_3b_persistence_and_secret_3_charges() -> void:
	print("[15] V1.3b Full JSON Persistence (Shortcut Alg07<->Alg03 + Secret 3rd Charge + Miniboss + Carnet v2)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.hero.property_system.set_max_impulse_charges(2)
	_world.hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)

	# 1. Ouvrir le raccourci depuis Alg07_ViaducDesTermes
	_world.load_room_immediate("Alg07_ViaducDesTermes", Vector2(1980.0, 758.0), 1)
	await _tick_physics(8)
	var piv: ShortcutPivot = _world.current_room.get_node_or_null("ShortcutPivotAlg07") as ShortcutPivot
	var bar7: ArenaLockBarrier = _world.current_room.get_node_or_null("ShortcutBarrierViaduct") as ArenaLockBarrier
	_check(piv != null and bar7 != null and bar7.is_locked, "Alg07 shortcut barrier starts locked before pivot activation")
	piv.take_hero_hit(15, Vector2.RIGHT, _world.hero)
	await _tick_physics(4)
	_check(not bar7.is_locked and _world.save_mgr.is_shortcut_opened("shortcut_alg07_alg03"),
		"Activating ShortcutPivotAlg07 unlocks viaduct barrier and saves shortcut_alg07_alg03")

	# 2. Obtenir le Théorème Secret dans Alg06_ChambreDuTheoreme (max_impulse_charges 2 -> 3 + 3 losanges HUD !)
	_world.load_room_immediate("Alg06_ChambreDuTheoreme", Vector2(1344.0, 360.0), 1)
	await _tick_physics(10)
	_check(_world.hero.property_system.max_impulse_charges == 3 and _world.save_mgr.max_impulse_charges == 3,
		"Claiming TheoremStele in Alg06 permanently upgrades max_impulse_charges to 3")
	_check(_world.impulse_charges_lbl.text.count("◆") == 3 and "secret_theorem_charges" in _world.save_mgr.discovered_notebook,
		"HUD displays 3 champagne impulse diamonds ('%s') & Carnet records secret_theorem_charges" % _world.impulse_charges_lbl.text)

	# 3. Marquer Le Binôme vaincu, sauvegarder sur disque, recharger dans un SaveManager vierge et re-vérifier Alg03 + Carnet v2 !
	_world.save_mgr.mark_miniboss_defeated("binomial")
	_world.save_mgr.save_to_file(ADV_SAVE_PATH)

	var reloaded := SaveManager.new()
	_check(reloaded.load_from_file(ADV_SAVE_PATH), "V1.3b state reloaded cleanly from JSON file")
	_world.save_mgr = reloaded
	_world.hero.property_system.set_max_impulse_charges(reloaded.max_impulse_charges)
	_world.hero.property_system.refill_impulse_charges()

	_world.load_room_immediate("Alg03_PuitsDesBalances", Vector2(960.0, 758.0), -1)
	await _tick_physics(8)
	var bar3: ArenaLockBarrier = _world.current_room.get_node_or_null("ShortcutBarrierAlg07") as ArenaLockBarrier
	var tz_sc: RoomTransitionZone = _world.current_room.get_node_or_null("Transitions/ExitWestMid") as RoomTransitionZone
	_check(bar3 != null and not bar3.is_locked and tz_sc != null and tz_sc.is_unlocked,
		"After JSON reload, Alg03 shortcut barrier is permanently unlocked and ExitWestMid is open")

	_world.set_carnet_open(true)
	await process_frame
	var sec_map_node: Control = _world.carnet_overlay.get_node_or_null("MapBand/MapNodes/Node_Alg06_ChambreDuTheoreme") as Control
	var sc_solid: CanvasItem = _world.carnet_overlay.get_node_or_null("MapBand/ShortcutsLayer/Solid_shortcut_alg07_alg03") as CanvasItem
	_check(sec_map_node != null and sec_map_node.visible and sc_solid != null and sc_solid.visible and not _world.hud_layer.visible,
		"Carnet v2 restores secret room, solid champagne shortcut on 2D map, and masks HUD cleanly")
	_world.set_carnet_open(false)


func _wait_if_needed() -> void:
	await process_frame


func _test_16_v1_3c_spawns_grace_and_boss_bounds() -> void:
	print("[16] V1.3c Spawn Floor Safety (11 Rooms) + Miniboss 0.8s Grace + Boss 1800px Symmetry & 0.45s Impulse CD")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()

	# 1. Vérifier que CHAQUE SpawnPoint des 11 salles a du sol solide dessous et ne tombe dans aucune TransitionZone
	var bad_spawns: Array[String] = []
	var checked_spawns: int = 0
	for rid in NotebookCatalog.ALL_ROOM_IDS:
		var rm: ContinuumRoom = _world.load_room_immediate(rid, Vector2(400.0, 400.0), 1)
		await _tick_physics(3)
		var sp_root: Node = rm.get_node_or_null("SpawnPoints")
		var zones: Array[RoomTransitionZone] = rm.get_transition_zones()
		var space := rm.get_world_2d().direct_space_state
		if sp_root:
			for ch in sp_root.get_children():
				if ch is Node2D:
					checked_spawns += 1
					var spos: Vector2 = (ch as Node2D).position
					var ray_q := PhysicsRayQueryParameters2D.create(spos - Vector2(0.0, 12.0), Vector2(spos.x, rm.room_size.y + 40.0), 1)
					var hit: Dictionary = space.intersect_ray(ray_q)
					if hit.is_empty():
						bad_spawns.append("%s.%s (no floor below %s)" % [rid, ch.name, str(spos)])
						continue
					var hit_y: float = (hit["position"] as Vector2).y
					if ch.name != "from_north" and (hit_y - spos.y) > 48.0:
						bad_spawns.append("%s.%s (drop %.1fpx > 48px to floor %.1f)" % [rid, ch.name, hit_y - spos.y, hit_y])
					for z in zones:
						var z_cs: CollisionShape2D = z.get_node_or_null("CollisionShape2D") as CollisionShape2D
						if z_cs and z_cs.shape is RectangleShape2D:
							var half: Vector2 = (z_cs.shape as RectangleShape2D).size * 0.5
							var z_rect := Rect2(z.position - half, half * 2.0)
							if absf(spos.x - z.position.x) < half.x + 8.0 and spos.y <= z.position.y + half.y and hit_y >= z.position.y - half.y:
								bad_spawns.append("%s.%s overlaps Exit zone %s" % [rid, ch.name, z.name])
	_check(checked_spawns >= 28 and bad_spawns.is_empty(),
		"All %d room SpawnPoints across 11 rooms sit over solid floor with zero Exit overlap (bad=%s)" % [checked_spawns, str(bad_spawns)])

	# 2. Vérifier la grâce de 0.80s sur Le Binôme (0 dégât à l'entrée même proche)
	_world.save_mgr.reset_new_game()
	var r8: ContinuumRoom = _world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(1640.0, 694.0), -1)
	var mb: MinibossBinomial = r8.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	var hero: HeroController = _world.hero
	hero.hp = hero.max_hp
	if mb and mb.duelist_x:
		hero.global_position = mb.duelist_x.global_position + Vector2(12.0, 0.0)
	await _tick_physics(32) # ~0.53s < 0.80s grace
	_check(hero.hp == hero.max_hp and mb != null and mb.duelist_x._engage_timer > 0.0,
		"Alg08 Miniboss 0.8s grace prevents instant contact damage on spawn (hp=%d/%d)" % [hero.hp, hero.max_hp])
	await _tick_physics(25) # passe au-delà de 0.80s
	_check(mb.duelist_x._engage_timer <= 0.0, "Miniboss DuelistX engages cleanly once 0.8s grace elapses")

	# 3. Vérifier Alg10 1800px symétrie Est (>=1650px), arc TRANSPOSE <=120px & 3 Impulsions à 0.50s sans perte
	_world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1590.0, 630.0), -1)
	await _tick_physics(85) # Laisse ENTRY (1.25s) se terminer proprement
	var boss: BossSovereignEquation = _world.current_room._active_boss
	_check(boss != null and boss.arena_half_width >= 790.0 and is_equal_approx(boss.arena_center.x, 900.0),
		"Alg10 Boss configured symmetrically (center.x=%.1f, half_width=%.1f)" % [boss.arena_center.x if boss else 0.0, boss.arena_half_width if boss else 0.0])

	boss.state = BossSovereignEquation.BossState.HOVER
	boss._timer = 2.0
	boss._start_equals_sweep()
	var max_bot_x := 0.0
	for _f in range(135):
		await physics_frame
		max_bot_x = maxf(max_bot_x, boss.eq_bar_bot.global_position.x)
	_check(max_bot_x >= 1650.0, "Boss SWEEP_ACTIVE reaches symmetric East arena barrier x=%.1f >= 1650" % max_bot_x)

	# Arc TRANSPOSE sous le HUD Boss (arc vertical <= 125px)
	boss.phase = 2
	boss.call("_start_phase2_transposition")
	var min_arc_y := 9999.0
	for _f in range(60):
		await physics_frame
		min_arc_y = minf(min_arc_y, boss.term_left.position.y)
	_check(min_arc_y >= boss.arena_center.y - 125.0,
		"TRANSPOSE top arc stays safely below Boss HUD (min_y=%.1f >= %.1f)" % [min_arc_y, boss.arena_center.y - 125.0])

	# 3 Impulsions consécutives espacées de 0.50s (avec _impulse_hurt_cd == 0.45 -> zéro impulsion avalée !)
	boss._phase2_invuln_timer = 0.0
	boss._impulse_hurt_cd = 0.0
	boss.state = BossSovereignEquation.BossState.HOVER
	boss._timer = 4.0
	hero.property_system.set_max_impulse_charges(3)
	hero.property_system.refill_impulse_charges()
	var hp_start: int = boss.hp
	for k in range(3):
		var pos_arm: Area2D = boss.term_left if boss.left_sign > 0 else boss.term_right
		var pos_side: int = -1 if pos_arm == boss.term_left else 1
		boss.handle_part_impulse(pos_arm, pos_side, PropertySystem.PropertyType.NEGATE, hero)
		await _tick_physics(32)
	_check(hp_start - boss.hp >= 27,
		"All 3 Impulsions spaced cleanly register against Boss (_impulse_hurt_cd=0.45, dmg=%d)" % (hp_start - boss.hp))


func _scan_gd_for_draw(dir_path: String, bad_hits: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while not fn.is_empty():
		if not fn.begins_with("."):
			var full: String = dir_path.path_join(fn)
			if da.current_is_dir():
				_scan_gd_for_draw(full, bad_hits)
			elif fn.ends_with(".gd"):
				var txt: String = FileAccess.get_file_as_string(full)
				if txt.contains("func _draw(") or txt.contains("draw_line(") or txt.contains("draw_rect("):
					bad_hits.append(full)
		fn = da.get_next()
	da.list_dir_end()
