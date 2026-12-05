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
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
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
	_world.load_room_immediate("Alg04_Antichambre", Vector2(520.0, 566.0), 1)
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

	# 2A. Parabole d'Alg01 (x = 1070..1410, sommet à x = 1240)
	_world.load_room_immediate("Alg01_Seuil", Vector2(960.0, 636.0), 1)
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
		if hx >= 1095.0 and hx <= 1235.0:
			uphill_samples += 1
			min_uphill_vx = minf(min_uphill_vx, hero.velocity.x)
		elif hx >= 1265.0 and hx <= 1410.0:
			downhill_samples += 1
			max_downhill_vx = maxf(max_downhill_vx, hero.velocity.x)
			if not hero.is_on_floor():
				downhill_airborne_frames += 1
		if hx > 1460.0:
			break
	Input.action_release("move_right")

	_check(uphill_samples >= 8 and min_uphill_vx >= hero.move_speed * 0.95,
		"Alg01 Parabola uphill vx stays >=95%% move_speed (min=%.1f vs %.1f, n=%d)" % [min_uphill_vx, hero.move_speed * 0.95, uphill_samples])
	_check(downhill_samples >= 6 and downhill_airborne_frames == 0,
		"Alg01 Parabola downhill stays glued to curve (airborne_frames=%d, n=%d)" % [downhill_airborne_frames, downhill_samples])
	_check(max_downhill_vx >= hero.move_speed + 60.0,
		"Alg01 Parabola grants thrilling downhill boost (max_vx=%.1f vs base=%.1f)" % [max_downhill_vx, hero.move_speed])

	# 2B. Sinusoïde d'Alg02 (x = 520..1400) — neutraliser les mobs pendant la mesure pure de pente
	_world.load_room_immediate("Alg02_Couloir", Vector2(440.0, 698.0), 1)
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
		if hx >= 540.0 and hx <= 1385.0:
			var n: Vector2 = hero.get_floor_normal()
			if hero.is_on_floor() and n.x < -0.02:
				sine_up_samples += 1
				sine_min_up_vx = minf(sine_min_up_vx, hero.velocity.x)
			elif (hero.is_on_floor() and n.x > 0.02) or (not hero.is_on_floor()):
				sine_down_samples += 1
				if not hero.is_on_floor():
					sine_down_airborne += 1
		if hx > 1440.0:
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
	_world.load_room_immediate("Alg01_Seuil", Vector2(1460.0, 630.0), -1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero

	# 3A. Joueur qui maintient uniquement move_left pendant 6s (360 frames à 60Hz) sans toucher EqualityBalance5A
	Input.action_press("move_left")
	for _f in range(360):
		await physics_frame
	Input.action_release("move_left")

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 390.0 and hero.global_position.x < 480.0,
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

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 390.0,
		"Spamming jump/wall-jump against MonolithWallAlg01 overhang cannot bypass 5A (x=%.1f)" % hero.global_position.x)

	# 3C. Résolution légitime : monter sur PlatformA (x=550, y=527), laisser la balance s'élever, franchir le monolithe vers l'Ouest !
	var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	_check(eq != null, "EqualityBalance5A exists in Alg01_Seuil")
	# Se placer sous PlatformA et sauter dessus
	Input.action_press("move_right")
	for _f in range(55):
		await physics_frame
		if hero.global_position.x >= 550.0:
			break
	Input.action_release("move_right")
	await _tick_physics(6)
	_inject_action_to_hero(hero, "jump")
	Input.action_press("jump")
	await _tick_physics(22)
	Input.action_release("jump")
	# Attendre l'élévation fluide des deux plateaux au-dessus du monolithe (y=375 < 392)
	await _tick_physics(65)

	_check(eq._phase > 0.75, "Stepping on EqualityBalance5A raises both linked platforms (phase=%.2f)" % eq._phase)
	_check("alg_balance_pair" in _world.save_mgr.discovered_notebook, "Activating EqualityBalance5A unlocks 'alg_balance_pair' in Carnet")

	# Traverser à gauche par-dessus MonolithWallAlg01 jusqu'à la sortie Ouest (transition vers Alg02_Couloir)
	Input.action_press("move_left")
	var crossed_monolith: bool = false
	var entered_alg02: bool = false
	for f in range(200):
		if f == 2:
			_inject_action_to_hero(hero, "jump")
		await physics_frame
		if _world.current_room.room_id == "Alg02_Couloir":
			entered_alg02 = true
			crossed_monolith = true
			break
		if hero.global_position.x < 280.0:
			crossed_monolith = true
	Input.action_release("move_left")
	# Attendre fin de tween de transition si en cours
	var tw_guard: int = 0
	while _world._is_transitioning and tw_guard < 40:
		await process_frame
		tw_guard += 1
	if _world.current_room.room_id == "Alg02_Couloir":
		entered_alg02 = true

	_check(crossed_monolith and entered_alg02,
		"After activating 5A balance, Hero smoothly crosses MonolithWallAlg01 and exits West into Alg02_Couloir (room=%s, x=%.1f)" % [_world.current_room.room_id, hero.global_position.x])


# =============================================================================
# TEST 4 : ANTI-EMPILEMENT CONSTRUCTION '=' (MAX 1 ACTIVE)
# =============================================================================
func _test_4_construction_anti_stack() -> void:
	print("[4] Anti-Empilement Construction '=' (max 1 active construct)")
	_release_all_inputs()
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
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

	# 5A. Combat actif dans Alg02_Couloir (3 ennemis vivants)
	_world.load_room_immediate("Alg02_Couloir", Vector2(1740.0, 694.0), -1)
	await _tick_physics(6)
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 0.0)
	hero.property_system.refill_impulse_charges()
	_check(hero._is_in_active_combat(), "Hero detects active combat in Alg02_Couloir")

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

	# 5B. Hors combat dans Alg04_Antichambre (0 ennemi) : Impulsion infinie pour les énigmes 5C !
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
	await _tick_physics(6)
	_check(not hero._is_in_active_combat(), "Alg04_Antichambre recognized as out-of-combat")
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
	_world.load_room_immediate("Alg05_BossArena", Vector2(1260.0, 630.0), -1)
	await _tick_physics(15)

	var boss: BossSovereignEquation = _world.current_room._active_boss if _world.current_room else null
	_check(is_instance_valid(boss), "BossSovereignEquation spawned cleanly in Alg05_BossArena")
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
	_check(max_phase == 2, "Boss reliably reached Phase 2 before death (max_phase=%d)" % max_phase)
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

	# Zéro _draw() / draw_line() / draw_rect()
	var bad_hits: Array[String] = []
	for d in ["res://entities", "res://world", "res://arenas", "res://ui"]:
		_scan_gd_for_draw(d, bad_hits)
	_check(bad_hits.is_empty(), "Zero _draw()/draw_line()/draw_rect() calls across entities/world/arenas/ui (hits=%d)" % bad_hits.size())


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
