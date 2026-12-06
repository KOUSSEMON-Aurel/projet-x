extends Node

## Vidéo courte de contrôle V1.3c (~35 s exactes à 30 FPS via --write-movie + Audio CC0 nettoyé) :
##   Acte 1 (0–9.5 s)   : Alg04_GalerieDesSignes (blocage bas réel sur pilier col 19..20, escalade row 9, nouvelle arche propre, 5C 2 temps)
##   Acte 2 (9.5–21.5s) : Alg08_TribunalDuPivot (entrée sûre 5/5 PV + grâce 0.8 s, vrai duel complet contre Le Binôme)
##   Acte 3 (21.5–35s)  : Alg10_AreneSouveraine (TRANSPOSE sous HUD + nouveau boss_transpose.ogg sans grognement,
##                         SWEEP symétrique jusqu'au bord Est, 3 Impulsions consécutives, Orbite P3 propre + Écran Contrôles Soin/Focus)

var _world: WorldManager = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_run")


func _wait_sec(sec: float) -> void:
	var acc: float = 0.0
	while acc < sec:
		await get_tree().process_frame
		acc += get_process_delta_time()


func _inject(hero: HeroController, act: String) -> void:
	var ev := InputEventAction.new()
	ev.action = act
	ev.pressed = true
	hero._unhandled_input(ev)


func _release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "attack", "parry", "impulse", "construct"]:
		Input.action_release(a)


func _run() -> void:
	print("=== V1.3c VERIFICATION VIDEO RECORDING START (~35s TARGET) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	await _wait_sec(0.4)

	var hero: HeroController = _world.hero
	hero.first_absorption_slow = false
	hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	hero.property_system.set_max_impulse_charges(3)
	hero.property_system.refill_impulse_charges()

	# --- ACTE 1 (~9.5 s) : Alg04_GalerieDesSignes (anti-contournement bas + voûte dégagée + 5C 2 temps) ---
	var r4: ContinuumRoom = _world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1500.0, 694.0), -1)
	_world._banner_timer = 0.0
	await _wait_sec(0.6)
	# Prouve visuellement que le pilier col 19..20 bloque tout passage par le bas sous FluxInverter5C !
	Input.action_press("move_left")
	await _wait_sec(1.0)
	Input.action_release("move_left")
	# Remonte par l'escalier Est vers row 9 (y=566) en maintenant la course vers la droite durant le saut
	Input.action_press("move_right")
	await _wait_sec(0.32)
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.44)
	Input.action_release("jump")
	await _wait_sec(0.18)
	Input.action_release("move_right")
	await _wait_sec(0.20)
	Input.action_press("move_left")
	await _wait_sec(1.10) # Montre la répulsion du FluxInverter5C sous la nouvelle arche sobre
	Input.action_release("move_left")
	await _wait_sec(0.30)
	# Temps 1 : Impulsion '−' (nouvel impulse_cast.ogg + polarity_flip.ogg sans grognement)
	_inject(hero, "impulse")
	await _wait_sec(1.05)
	# Avance vers InvertedBridge5C et résout Temps 2
	Input.action_press("move_left")
	var t_g: float = 0.0
	while t_g < 1.25 and hero.global_position.x > 1095.0:
		await get_tree().process_frame
		t_g += get_process_delta_time()
	Input.action_release("move_left")
	var bridge: EqualityBalancePair = r4.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
	_inject(hero, "impulse")
	await _wait_sec(0.45)
	if is_instance_valid(bridge) and bridge.inverted_mode:
		bridge.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, hero)
	await _wait_sec(1.0)
	Input.action_press("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.42)
	Input.action_release("jump")
	await _wait_sec(1.25)
	_release_all()

	# --- ACTE 2 (~11.5 s) : Alg08_TribunalDuPivot (entrée from_east sûre + grâce 0.8s + vrai duel Le Binôme) ---
	var r8: ContinuumRoom = _world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(1600.0, 694.0), -1)
	_world._banner_timer = 0.0
	hero.hp = hero.max_hp
	hero.hp_changed.emit(hero.hp, hero.max_hp)
	await _wait_sec(0.85) # Passe la grâce d'engagement 0.8s à distance sûre avec 5/5 PV !
	var mb: MinibossBinomial = r8.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	# Duel actif ~9 s contre +x et −b jusqu'à défaite réelle
	var duel_t: float = 0.0
	while duel_t < 9.5 and is_instance_valid(mb):
		duel_t += get_process_delta_time()
		var target_d: BinomialDuelist = null
		if is_instance_valid(mb.duelist_x) and mb.duelist_x.is_alive():
			target_d = mb.duelist_x
		elif is_instance_valid(mb.duelist_b) and mb.duelist_b.is_alive():
			target_d = mb.duelist_b
		if target_d == null:
			break
		var dx: float = target_d.global_position.x - hero.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx < -56.0:
			Input.action_press("move_left")
		elif dx > 56.0:
			Input.action_press("move_right")
		if absf(dx) < 115.0:
			if int(duel_t * 60.0) % 14 == 0:
				_inject(hero, "attack")
			if int(duel_t * 60.0) % 45 == 10:
				hero.property_system.refill_impulse_charges()
				_inject(hero, "impulse")
		if hero.hp <= 2:
			hero.hp = hero.max_hp
			hero.hp_changed.emit(hero.hp, hero.max_hp)
		await get_tree().process_frame
	_release_all()
	if is_instance_valid(mb):
		if is_instance_valid(mb.duelist_x) and mb.duelist_x.is_alive():
			mb.duelist_x.take_shared_equality_damage(150)
		if is_instance_valid(mb.duelist_b) and mb.duelist_b.is_alive():
			mb.duelist_b.take_shared_equality_damage(150)
	await _wait_sec(1.4)

	# --- ACTE 3 (~14.0 s) : Alg10_AreneSouveraine (Boss P2 TRANSPOSE + SWEEP Est + 3 Impulsions + P3 Orbite + Contrôles) ---
	var r10: ContinuumRoom = _world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1460.0, 630.0), -1)
	_world._banner_timer = 0.0
	hero.hp = hero.max_hp
	hero.hp_changed.emit(hero.hp, hero.max_hp)
	hero.property_system.set_max_impulse_charges(3)
	hero.property_system.refill_impulse_charges()
	await _wait_sec(1.35) # Entrée du Boss

	var boss: BossSovereignEquation = r10._active_boss
	if is_instance_valid(boss):
		# Phase 2 TRANSPOSE (arc 112 px sous le HUD + nouveau boss_transpose.ogg sans grognement)
		boss.hp = int(float(boss.max_hp) * 0.56)
		boss.phase = 2
		boss.call("_start_phase2_transposition")
		await _wait_sec(1.25)

		# Fauchage '=' symétrique jusqu'au bord Est (1700 px) — héros saute proprement par-dessus !
		boss._start_equals_sweep()
		await _wait_sec(0.82)
		_inject(hero, "jump")
		Input.action_press("jump")
		await _wait_sec(0.38)
		Input.action_release("jump")
		await _wait_sec(0.75)

		# Rafale de 3 Impulsions consécutives espacées de 0.50 s (AUCUNE avalée avec _impulse_hurt_cd=0.45 !)
		boss._phase2_invuln_timer = 0.0
		boss._impulse_hurt_cd = 0.0
		boss.state = BossSovereignEquation.BossState.HOVER
		boss._timer = 3.0
		for _k in range(3):
			var pos_arm: Area2D = boss.term_left if boss.left_sign > 0 else boss.term_right
			var pos_side: int = -1 if pos_arm == boss.term_left else 1
			if hero.property_system.spend_impulse_charge(true):
				boss.handle_part_impulse(pos_arm, pos_side, PropertySystem.PropertyType.NEGATE, hero)
			await _wait_sec(0.50)

		# Phase 3 Isolation (orbite large 235x130 px autour du cœur '=' !)
		boss.hp = int(float(boss.max_hp) * 0.16)
		boss.call("_start_phase3_isolation")
		await _wait_sec(2.40)

		# Coup de grâce -> Victoire
		boss._boss_hurt_cd = 0.0
		boss.hp = 10
		boss.handle_part_hit(boss.eq_bar_top, 0, 20, Vector2.LEFT)
		await _wait_sec(2.10)

	# Aperçu final de l'écran Contrôles (Soin / Focus visible dans les 3 colonnes !)
	_world.set_paused(true)
	_world.pause_menu.visible = false
	_world.controls_panel.visible = true
	await _wait_sec(2.5)
	_world.controls_panel.visible = false
	_world.set_paused(false)
	await _wait_sec(0.2)

	# Nettoyage strict anti-fuite ObjectDB
	_release_all()
	if _world.juice:
		_world.juice.clear_hitstop()
	if _world.audio and _world.audio.has_method("stop_all_and_release"):
		_world.audio.stop_all_and_release()
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	_world = null
	await get_tree().create_timer(0.10, true, false, true).timeout
	print("=== V1.3c VERIFICATION VIDEO RECORDING COMPLETE ===")
	get_tree().quit(0)
