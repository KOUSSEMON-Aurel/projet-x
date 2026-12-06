extends Node

## Playthrough live Vulkan complet V1.3b — Grand Domaine Algèbre 10 Salles (~66.5 s exactes à 30 FPS via --write-movie + Audio CC0) :
## Utilise _wait_sec() sur process_frame (delta fixe 1/30 s en Movie Maker) -> timing exact même quand CarnetOverlay met en pause !
##   Acte 1 (0–7.5 s)   : OriginCore -> Alg01_Seuil (parabole + vraie balance à contrepoids A↓ / B↑)
##   Acte 2 (7.5–14.0s) : Alg02_ParvisDesSignes (ricochet armure + vs Annulation =0 + double négation −(−x)=+x)
##   Acte 3 (14.0–21.0s): Alg03_PuitsDesBalances (puits vertical + Sanctuaire 0 #1 + barrière raccourci + escalade)
##   Acte 4 (21.0–28.5s): Alg04_GalerieDesSignes (énigme 5C 2 temps : FluxInverter '−' + InvertedBridge5C)
##   Acte 5 (28.5–34.0s): Alg06_ChambreDuTheoreme (Stèle Secrète -> 3e charge d'Impulsion ◆ ◆ ◆ sur HUD)
##   Acte 6 (34.0–40.5s): Alg05_FosseDesFacteurs (2x split en x + x + Construction '=' dégâts partagés ×1,5)
##   Acte 7 (40.5–46.0s): Alg07_ViaducDesTermes (traversée + Pivot-Raccourci '=' -> barrière Alg07↔Alg03 brisée)
##   Acte 8 (46.0–53.0s): Alg08_TribunalDuPivot (Mini-Boss Le Binôme silhouettes affinées + collision =0 + défaite)
##   Acte 9 (53.0–62.5s): Alg10_AreneSouveraine (Boss 3 Phases, zéro bannière fantôme, orbite P3 190 px lisible, victoire)
##   Acte 10 (62.5–69s) : Carnet de Terrain v2 (Carte 2D multi-strates + pagination Page 1 -> Page 2 des 12 lois)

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
	print("=== V1.3b GRAND ALGEBRA PLAYTHROUGH RECORDING START (~68s TARGET) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	await _wait_sec(0.5)

	var hero: HeroController = _world.hero
	hero.first_absorption_slow = false
	hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	hero.property_system.refill_impulse_charges()

	# --- ACTE 1 (~7.2 s) : OriginCore -> Alg01_Seuil (Parabole + Vrai Contrepoids A↓ / B↑) ---
	_world.load_room_immediate("OriginCore", Vector2(560.0, 758.0), -1)
	await _wait_sec(0.8)
	Input.action_press("move_left")
	await _wait_sec(1.1)
	Input.action_release("move_left")

	_world.load_room_immediate("Alg01_Seuil", Vector2(1540.0, 694.0), -1)
	await _wait_sec(0.4)
	Input.action_press("move_left")
	var t_run: float = 0.0
	while t_run < 1.9 and hero.global_position.x > 935.0:
		await get_tree().process_frame
		t_run += get_process_delta_time()
	Input.action_release("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.38)
	Input.action_release("jump")
	await _wait_sec(0.85) # A s'enfonce sous le poids, B s'élève !
	Input.action_press("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.42)
	Input.action_release("jump")
	await _wait_sec(0.55)
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.42)
	Input.action_release("jump")
	await _wait_sec(0.75)
	_release_all()

	# --- ACTE 2 (~6.4 s) : Alg02_ParvisDesSignes (Armure 40% ricochet -> Annulation =0 + Double Négation −(−x)=+x) ---
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_ParvisDesSignes", Vector2(1540.0, 694.0), -1)
	await _wait_sec(0.6)
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	var mm_r: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if is_instance_valid(mp_e):
		mp_e.global_position = Vector2(1380.0, 648.0)
		mp_e.facing_dir = 1.0
	Input.action_press("move_left")
	await _wait_sec(0.48)
	Input.action_release("move_left")
	_inject(hero, "attack") # Ricochet 40% sur armure frontale !
	await _wait_sec(0.75)
	_inject(hero, "impulse") # Impulsion − -> Annulation = 0 !
	await _wait_sec(1.15)
	if is_instance_valid(mm_r):
		mm_r.global_position = Vector2(1140.0, 560.0)
	Input.action_press("move_left")
	await _wait_sec(0.65)
	Input.action_release("move_left")
	_inject(hero, "impulse") # Impulsion − sur MobMinus -> −(−x) = +x !
	await _wait_sec(1.25)
	Input.action_press("move_left")
	await _wait_sec(1.0)
	_release_all()

	# --- ACTE 3 (~7.0 s) : Alg03_PuitsDesBalances (Puits vertical + Sanctuaire 0 #1 + Barrière raccourci + Escalade) ---
	_world.load_room_immediate("Alg03_PuitsDesBalances", Vector2(1340.0, 758.0), -1)
	hero.hp = 3
	hero.hp_changed.emit(hero.hp, hero.max_hp)
	await _wait_sec(0.8)
	Input.action_press("move_left")
	await _wait_sec(1.25) # Passe au Sanctuaire 0 #1 -> soin 5 PV + save !
	Input.action_release("move_left")
	await _wait_sec(1.10) # Admire le Sanctuaire et la barrière raccourci à gauche
	Input.action_press("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.40)
	Input.action_release("jump")
	await _wait_sec(0.75)
	Input.action_release("move_left")
	Input.action_press("move_right")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.40)
	Input.action_release("jump")
	await _wait_sec(0.85)
	Input.action_release("move_right")
	Input.action_press("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.40)
	Input.action_release("jump")
	await _wait_sec(0.90)
	_release_all()

	# --- ACTE 4 (~7.2 s) : Alg04_GalerieDesSignes (Énigme 5C 2 temps : FluxInverter '−' + InvertedBridge5C) ---
	var r4: ContinuumRoom = _world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1390.0, 566.0), -1)
	await _wait_sec(0.75)
	# Montre la répulsion du FluxInverter actif
	Input.action_press("move_left")
	await _wait_sec(1.10)
	Input.action_release("move_left")
	await _wait_sec(0.35)
	# Temps 1 : Impulsion − neutralise FluxInverter5C !
	_inject(hero, "impulse")
	await _wait_sec(1.10)
	# Avance vers le bord Ouest et résout Temps 2 : InvertedBridge5C !
	Input.action_press("move_left")
	var t_g: float = 0.0
	while t_g < 1.3 and hero.global_position.x > 1095.0:
		await get_tree().process_frame
		t_g += get_process_delta_time()
	Input.action_release("move_left")
	var bridge: EqualityBalancePair = r4.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
	_inject(hero, "impulse")
	await _wait_sec(0.45)
	if is_instance_valid(bridge) and bridge.inverted_mode:
		bridge.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, hero)
	await _wait_sec(1.05)
	Input.action_press("move_left")
	_inject(hero, "jump")
	Input.action_press("jump")
	await _wait_sec(0.40)
	Input.action_release("jump")
	await _wait_sec(0.90)
	_release_all()

	# --- ACTE 5 (~5.5 s) : Alg06_ChambreDuTheoreme (Salle Secrète -> Stèle 3e Charge ◆ ◆ ◆) ---
	var r6: ContinuumRoom = _world.load_room_immediate("Alg06_ChambreDuTheoreme", Vector2(1130.0, 374.0), 1)
	await _wait_sec(0.85)
	Input.action_press("move_right")
	await _wait_sec(1.10)
	Input.action_release("move_right")
	var stele: TheoremStele = r6.get_node_or_null("TheoremStele") as TheoremStele
	if is_instance_valid(stele) and not stele.is_claimed:
		stele.call("_claim", hero)
	await _wait_sec(2.40) # Laisse le spectateur lire la Stèle + les 3 losanges champagne ◆ ◆ ◆ sur le HUD !
	Input.action_press("move_left")
	await _wait_sec(0.95)
	_release_all()

	# --- ACTE 6 (~6.4 s) : Alg05_FosseDesFacteurs (2x split en x + x + Construction '=' ×1,5) ---
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_FosseDesFacteurs", Vector2(780.0, 758.0), 1)
	await _wait_sec(0.75)
	var m2x: MobMultiplier = r5.get_node_or_null("Entities/MobMultiplier2xCenter") as MobMultiplier
	var clones: Array[MobMultiplier] = []
	if is_instance_valid(m2x):
		m2x.global_position = Vector2(960.0, 704.0)
		m2x.split_occurred.connect(func(a: MobMultiplier, b: MobMultiplier) -> void:
			clones.append(a)
			clones.append(b)
		)
	Input.action_press("move_right")
	await _wait_sec(0.42)
	Input.action_release("move_right")
	_inject(hero, "attack")
	if is_instance_valid(m2x):
		m2x.take_hero_hit(65, Vector2.RIGHT, hero)
	await _wait_sec(1.25) # Split spectaculaire 2x -> x + x !
	hero.property_system.resonance = PropertySystem.MAX_RESONANCE
	_inject(hero, "construct") # Construction '=' relie les 2 clones !
	await _wait_sec(1.15)
	_inject(hero, "attack")
	if clones.size() == 2 and is_instance_valid(clones[0]):
		clones[0].take_hero_hit(34, Vector2.RIGHT, hero)
		for c in get_tree().get_nodes_in_group("constructs"):
			if is_instance_valid(c) and c.has_method("propagate_shared_damage"):
				c.call("propagate_shared_damage", clones[0], 34)
	await _wait_sec(1.50)
	Input.action_press("move_left")
	await _wait_sec(1.10)
	_release_all()

	# --- ACTE 7 (~5.4 s) : Alg07_ViaducDesTermes (Pivot-Raccourci '=' déverrouille Alg07 ↔ Alg03) ---
	var r7: ContinuumRoom = _world.load_room_immediate("Alg07_ViaducDesTermes", Vector2(1820.0, 758.0), 1)
	await _wait_sec(0.85)
	Input.action_press("move_right")
	await _wait_sec(0.70)
	Input.action_release("move_right")
	_inject(hero, "attack")
	var piv: ShortcutPivot = r7.get_node_or_null("ShortcutPivotAlg07") as ShortcutPivot
	if is_instance_valid(piv) and not piv.is_opened:
		piv.take_hero_hit(15, Vector2.RIGHT, hero)
	await _wait_sec(1.55) # Barrière dorée brisée + toast RACCOURCI DÉVERROUILLÉ !
	Input.action_press("move_right")
	await _wait_sec(1.30)
	_release_all()
	await _wait_sec(0.80)

	# --- ACTE 8 (~6.8 s) : Alg08_TribunalDuPivot (Mini-Boss Le Binôme silhouettes affinées + collision =0 + défaite) ---
	var r8: ContinuumRoom = _world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(720.0, 694.0), 1)
	await _wait_sec(0.85)
	var mb: MinibossBinomial = r8.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	if is_instance_valid(mb):
		mb.duelist_x.global_position = Vector2(920.0, 600.0)
		mb.duelist_b.global_position = Vector2(1140.0, 570.0)
	Input.action_press("move_right")
	await _wait_sec(0.65)
	Input.action_release("move_right")
	_inject(hero, "attack")
	await _wait_sec(1.10)
	if is_instance_valid(mb) and is_instance_valid(mb.duelist_x) and is_instance_valid(mb.duelist_b):
		mb.call("_on_duelists_collided", mb.duelist_x, mb.duelist_b) # Choc = 0 !
	await _wait_sec(1.60)
	if is_instance_valid(mb):
		if is_instance_valid(mb.duelist_x):
			mb.duelist_x.take_shared_equality_damage(130)
		if is_instance_valid(mb.duelist_b):
			mb.duelist_b.take_shared_equality_damage(130)
	await _wait_sec(2.10) # Défaite + ouverture barrière Ouest !
	_release_all()

	# --- ACTE 9 (~9.5 s) : Alg10_AreneSouveraine (Boss 3 Phases, zéro bannière fantôme, orbite P3 190 px, victoire) ---
	var r10: ContinuumRoom = _world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1280.0, 630.0), -1)
	await _wait_sec(1.45) # Entrée monumentale du Boss (zéro bannière fantôme !)
	var boss: BossSovereignEquation = r10._active_boss
	if is_instance_valid(boss):
		Input.action_press("move_left")
		await _wait_sec(0.60)
		Input.action_release("move_left")
		_inject(hero, "attack")
		await _wait_sec(0.70)
		# Phase 2 Transposition + Annulation =0
		boss.hp = int(float(boss.max_hp) * 0.56)
		boss.call("_start_phase2_transposition")
		await _wait_sec(1.55)
		boss._phase2_invuln_timer = 0.0
		boss._impulse_hurt_cd = 0.0
		var pos_arm: Area2D = boss.term_left if boss.left_sign > 0 else boss.term_right
		var pos_side: int = -1 if pos_arm == boss.term_left else 1
		boss.handle_part_impulse(pos_arm, pos_side, PropertySystem.PropertyType.NEGATE, hero)
		await _wait_sec(1.15)
		# Phase 3 Isolation Finale (orbite élargie 190 px derrière '=' parfaitement lisible !)
		boss.hp = int(float(boss.max_hp) * 0.18)
		boss.call("_start_phase3_isolation")
		await _wait_sec(2.35)
		# Coup de grâce -> Onde d'Axiome + Balise 0 active !
		boss._boss_hurt_cd = 0.0
		boss.hp = 10
		boss.handle_part_hit(boss.eq_bar_top, 0, 20, Vector2.LEFT)
		await _wait_sec(2.00)

	# --- ACTE 10 (~6.5 s) : Carnet de Terrain v2 (Carte 2D complète + Page 1 -> Page 2 des 12 lois) ---
	for rid in NotebookCatalog.ALL_ROOM_IDS:
		_world.save_mgr.mark_visited(rid)
	for e in NotebookCatalog.ENTRIES:
		_world.save_mgr.discover_notebook(str(e["id"]))
	_world.save_mgr.current_room_id = "Alg10_AreneSouveraine"
	_world.set_carnet_open(true)
	await _wait_sec(3.2) # Page 1 (Carte 2D complète + lois 1..6)
	_world.carnet_overlay.set_page(1)
	await _wait_sec(3.0) # Page 2 (Carte 2D complète + lois 7..12)
	_world.set_carnet_open(false)
	await _wait_sec(0.35)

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
	print("=== V1.3b GRAND ALGEBRA PLAYTHROUGH RECORDING COMPLETE ===")
	get_tree().quit(0)
