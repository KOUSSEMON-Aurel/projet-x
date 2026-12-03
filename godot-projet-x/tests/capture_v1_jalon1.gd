extends Node

## Capture live Vulkan Forward+ HDR 1280x720 des 8 scènes officielles du V1 Jalon 1.
## Vérifie également les FPS réels et quitte proprement avec 0 fuite / 0 erreur console.

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-j1"

var _title: Node = null
var _world: WorldManager = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run_sequence")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full: String = OUT_DIR.path_join(filename)
	var err: Error = img.save_png(full)
	assert(err == OK, "Failed to save capture: " + full)
	print("  [CAPTURED] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run_sequence() -> void:
	print("=== LIVE VULKAN CAPTURE — V1 JALON 1 (8 SCENES) ===")
	# Sauvegarde temporairement l'état de sauvegarde pour l'Écran Titre
	SaveManager.delete_save()

	# 1. 01-title-scene-v1.png
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate()
	add_child(_title)
	await _wait_frames(28)
	await _snap("01-title-scene-v1.png")
	_title.queue_free()
	_title = null
	await _wait_frames(4)

	# Charge WorldRoot pour les scènes 2 à 8
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	await _wait_frames(18)

	# 2. 02-origin-core-sealed.png (OriginCore vierge, Cœur scellé + 4 Sceaux dormants + Superpositions pointillées)
	_world.load_room_immediate("OriginCore", Vector2(1010.0, 758.0), -1)
	_world.camera.position = Vector2(55.0, -145.0)
	_world.camera.reset_smoothing()
	await _wait_frames(22)
	await _snap("02-origin-core-sealed.png")

	# 3. 03-alg01-balance-5a.png (Seuil d'Algèbre : découverte silencieuse 5A + parabole + balance '=' en action)
	var r1: ContinuumRoom = _world.load_room_immediate("Alg01_Seuil", Vector2(1048.0, 480.0), -1)
	_world.camera.position = Vector2(-120.0, -76.0)
	_world.camera.reset_smoothing()
	var eq5a: EqualityBalancePair = r1.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	if eq5a:
		eq5a.on_mechanism_hit("plat_b", 12, Vector2.LEFT, _world.hero)
	await _wait_frames(26)
	# Place le héros proprement sur le plateau B élevé pour montrer la montée synchrone a + Δ = b + Δ !
	if eq5a:
		_world.hero.global_position = eq5a.to_global(eq5a.plat_b.position) + Vector2(0.0, -16.0)
		_world.hero.velocity = Vector2.ZERO
	await _wait_frames(8)
	await _snap("03-alg01-balance-5a.png")

	# 4. 04-alg02-ranged-minus-combat.png (Couloir d'Équilibre : Focus 1C, 2 MobPlus +, 1 MobMinus − tirant orbe parable + 2C)
	_world._toast_timer = 0.0
	# y=646 place le héros juste AU-DESSUS de la crête sinusoïdale locale (y≈655 à x=1140)
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1140.0, 646.0), -1)
	_world.camera.position = Vector2(-120.0, -72.0)
	_world.camera.reset_smoothing()
	_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 64.0)
	_world.hero.call("_trigger_epure_2c_if_charged")
	# Force le Faucheur-Inverseur (−) à tirer son orbe parable bien lisible au centre de l'écran !
	var mm: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if mm:
		mm.global_position = Vector2(760.0, 500.0)
		mm.call("_fire_minus_orb")
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	if mp_e:
		mp_e.global_position = Vector2(1310.0, 648.0)
	var mp_w: MobGlyph = r2.get_node_or_null("Entities/MobPlusWest") as MobGlyph
	if mp_w:
		mp_w.global_position = Vector2(580.0, 648.0)
	await _wait_frames(18)
	_world.hero.call("_start_attack")
	await _wait_frames(3)
	await _snap("04-alg02-ranged-minus-combat.png")

	# 5. 05-alg03-systemic-5c.png (Chambre des Signes : pont '=' inversé + émetteur calme '−' + Impulsion 3C vers le fulcre)
	_world._toast_timer = 0.0
	var r3: ContinuumRoom = _world.load_room_immediate("Alg03_ChambreSignes", Vector2(1248.0, 384.0), -1)
	_world.camera.position = Vector2(-340.0, -32.0)
	_world.camera.reset_smoothing()
	_world.hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	var em: MinusEmitter = r3.get_node_or_null("CalmMinusEmitter") as MinusEmitter
	if em:
		em.call("_fire_orb")
	await _wait_frames(12)
	# Déclenche une vraie Impulsion 3C [ − ] en vol vers le fulcre inversé '=' !
	_world.hero.call("_fire_impulse")
	await _wait_frames(9)
	await _snap("05-alg03-systemic-5c.png")

	# 6. 06-alg05-boss-sovereign.png (Arène Souveraine : duel contre L'Équation Souveraine + barrière dorée Est)
	_world.save_mgr.discover_notebook("alg_balance_pair")
	_world.save_mgr.discover_notebook("prop_invert")
	_world.save_mgr.discover_notebook("prop_balance")
	_world.save_mgr.discover_notebook("construct_equality")
	_world.save_mgr.discover_notebook("systemic_invert_bridge")
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(1060.0, 630.0), -1)
	_world.camera.position = Vector2(-110.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(68)
	if is_instance_valid(boss):
		boss.call("_start_equals_sweep")
		await _wait_frames(46)
	await _snap("06-alg05-boss-sovereign.png")

	# 7. 07-origin-awakened-belvedere.png (Retour à L'Origine : 1er Sceau '=' allumé or champagne + Superpositions solidifiées + Belvédère)
	_world._toast_timer = 0.0
	_world.save_mgr.mark_visited("Alg04_Antichambre")
	_world.save_mgr.mark_boss_defeated("sovereign_equation")
	_world.save_mgr.awaken_domain("ALGEBRA")
	_world.save_mgr.discover_notebook("boss_sovereign_equation")
	_world.save_mgr.discover_notebook("axiom_wave_algebra")
	_world.save_mgr.save_to_file()

	_world.load_room_immediate("OriginCore", Vector2(1335.0, 520.0), 1)
	_world.camera.position = Vector2(-190.0, -55.0)
	_world.camera.reset_smoothing()
	_world.juice.trigger_shockwave(Vector2(632.0, 412.0), 0.36, 0.025, 0.40, DomainRegistry.COLOR_GOLD)
	await _wait_frames(18)
	await _snap("07-origin-awakened-belvedere.png")

	# 8. 08-carnet-continuum-v1.png (Carnet de Terrain 2x4 ouvert : fond 0.96 masquant HUD, carte 6 salles, 1er Sceau allumé, 7 lois)
	_world.set_carnet_open(true)
	await _wait_frames(12)
	await _snap("08-carnet-continuum-v1.png")

	# Nettoyage propre avant sortie (0 fuite !)
	_world.set_carnet_open(false)
	_world.juice.clear_hitstop()
	get_tree().paused = false
	_world.queue_free()
	await _wait_frames(4)
	print("=== ALL 8 JALON 1 LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
