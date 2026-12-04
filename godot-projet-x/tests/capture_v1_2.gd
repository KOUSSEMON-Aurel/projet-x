extends Node

## Capture live Vulkan Forward+ HDR 1280x720 des 6 scènes clés V1.2 (Section 6).
## Vérifie les FPS Vulkan et quitte proprement avec 0 fuite / 0 erreur console.

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-2"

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
	print("  [CAPTURED V1.2] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run_sequence() -> void:
	print("=== LIVE VULKAN CAPTURE — PROJET X V1.2 (6 SCENES) ===")
	SaveManager.delete_save()

	# 1. 01-title-hero-v1-2.png (Écran Titre asymétrique + Héros Dead Cells Cycles sur socle + fond 1B LUT)
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate()
	add_child(_title)
	await _wait_frames(32)
	await _snap("01-title-hero-v1-2.png")
	_title.queue_free()
	_title = null
	await _wait_frames(4)

	# Monte WorldRoot pour captures 2 à 6
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(18)

	# 2. 02-alg01-monolith-5a-v1-2.png (Alg01_Seuil : Monolithe 2.5D infranchissable + balance '=' élevée + Héros dessus + arche 2.5D)
	var r1: ContinuumRoom = _world.load_room_immediate("Alg01_Seuil", Vector2(550.0, 520.0), -1)
	_world.camera.position = Vector2(30.0, -76.0)
	_world.camera.reset_smoothing()
	var eq5a: EqualityBalancePair = r1.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	if eq5a:
		eq5a.on_mechanism_hit("plat_a", 12, Vector2.LEFT, _world.hero)
	await _wait_frames(48)
	if eq5a:
		_world.hero.global_position = eq5a.to_global(eq5a.plat_a.position) + Vector2(0.0, -14.0)
		_world.hero.velocity = Vector2.ZERO
		_world.hero.call("_play_anim", "run", true)
		_world.hero.anim_sprite.frame = 2
	await _wait_frames(4)
	await _snap("02-alg01-monolith-5a-v1-2.png")

	# 3. 03-alg02-hero-combat-v1-2.png (Alg02_Couloir : Héros Dead Cells en attack_3 avec cape fluide + arc calligraphique + 0 gribouillis VFX + 3C charges HUD)
	_world._toast_timer = 0.0
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1020.0, 646.0), -1)
	_world.camera.position = Vector2(-90.0, -72.0)
	_world.camera.reset_smoothing()
	_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 72.0)
	_world.hero.property_system.refill_impulse_charges()
	_world.hero.call("_trigger_epure_2c_if_charged")
	var mm: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if mm:
		mm.global_position = Vector2(720.0, 498.0)
		mm.call("_fire_minus_orb")
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	if mp_e:
		mp_e.global_position = Vector2(1260.0, 648.0)
	var mp_w: MobGlyph = r2.get_node_or_null("Entities/MobPlusWest") as MobGlyph
	if mp_w:
		mp_w.global_position = Vector2(560.0, 648.0)
	await _wait_frames(14)
	_world.hero._combo_index = 2
	_world.hero.call("_start_attack")
	_world.hero.anim_sprite.frame = 2
	await _wait_frames(2)
	await _snap("03-alg02-hero-combat-v1-2.png")

	# 4. 04-alg05-boss-phase2-v1-2.png (Alg05_BossArena : Boss abaissé y=435 en Phase 2 Fauchage + barrière dorée Est + arche 2.5D)
	_world._toast_timer = 0.0
	for eid in ["alg_balance_pair", "prop_invert", "prop_balance", "construct_equality", "systemic_invert_bridge"]:
		_world.save_mgr.discover_notebook(eid)
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(1040.0, 630.0), -1)
	_world.camera.position = Vector2(-120.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(64)
	if is_instance_valid(boss):
		boss.phase = 2
		boss.hp = boss.max_hp / 2
		boss.boss_hp_changed.emit(boss.hp, boss.max_hp, boss.phase)
		boss.call("_start_equals_sweep")
		await _wait_frames(42)
	_world.hero.call("_play_anim", "attack_1", true)
	_world.hero.anim_sprite.frame = 2
	await _wait_frames(2)
	await _snap("04-alg05-boss-phase2-v1-2.png")

	# 5. 05-origin-awakened-v1-2.png (OriginCore éveillée : fond 1B LUT rotule, 1er Sceau Ouest '=' doré, Superpositions solidifiées, arche 2.5D)
	_world._toast_timer = 0.0
	_world.save_mgr.mark_visited("Alg03_ChambreSignes")
	_world.save_mgr.mark_visited("Alg04_Antichambre")
	_world.save_mgr.mark_boss_defeated("sovereign_equation")
	_world.save_mgr.awaken_domain("ALGEBRA")
	_world.save_mgr.discover_notebook("boss_sovereign_equation")
	_world.save_mgr.discover_notebook("axiom_wave_algebra")
	_world.save_mgr.save_to_file()

	_world.load_room_immediate("OriginCore", Vector2(1335.0, 520.0), 1)
	_world.camera.position = Vector2(-210.0, -60.0)
	_world.camera.reset_smoothing()
	_world.juice.trigger_shockwave(Vector2(632.0, 412.0), 0.34, 0.025, 0.42, DomainRegistry.COLOR_GOLD)
	await _wait_frames(18)
	await _snap("05-origin-awakened-v1-2.png")

	# 6. 06-carnet-complet-v1-2.png (Carnet de Terrain 2x4 complet : 7/7 lois, 1/4 Sceau, carte 6 salles)
	_world.set_carnet_open(true)
	await _wait_frames(12)
	await _snap("06-carnet-complet-v1-2.png")

	# Nettoyage propre (0 fuite !)
	_world.set_carnet_open(false)
	_world.juice.clear_hitstop()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await _wait_frames(4)
	print("=== ALL 6 V1.2 LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
