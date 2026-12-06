extends Node

## Captures live Vulkan HD 1280x720 pour validation visuelle V1.3b (6 captures locales dans captures-godot-v1-3b/) :
##   1. 01_alg03_vertical_shaft_sanctuary.png
##   2. 02_alg04_two_step_5c_puzzle.png
##   3. 03_alg05_fosse_2x.png
##   4. 04_alg06_theorem_stele_3charges.png
##   5. 05_alg08_miniboss_binomial.png
##   6. 06_carnet_v2_map_2d.png

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-3b"

var _world: WorldManager = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full: String = OUT_DIR.path_join(filename)
	var err: Error = img.save_png(full)
	assert(err == OK, "Failed to save capture: " + full)
	print("  [CAPTURED V1.3b] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.3b GRAND DOMAINE ALGEBRE (6 STILLS) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	_world.hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	await _wait_frames(14)

	# 1. Alg03 Puits Vertical + Sanctuaire 0 #1 + Barrière raccourci visible à gauche
	var _r3: ContinuumRoom = _world.load_room_immediate("Alg03_PuitsDesBalances", Vector2(840.0, 758.0), -1)
	_world.camera.position = Vector2(-120.0, -78.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	await _wait_frames(18)
	await _snap("01_alg03_vertical_shaft_sanctuary.png")

	# 2. Alg04 Galerie des Signes — Énigme 5C en 2 temps (FluxInverter '−' + InvertedBridge5C a = −b)
	var r4: ContinuumRoom = _world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1290.0, 566.0), -1)
	_world.camera.position = Vector2(-240.0, -40.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	_world.hero.set_physics_process(false)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "parry", true)
	await _wait_frames(16)
	# Projette une onde d'Impulsion '-' vers FluxInverter5C pour la composition visuelle 5C
	var flux: FluxInverter = r4.get_node_or_null("FluxInverter5C") as FluxInverter
	if flux:
		_world.juice.spawn_particles(r4, flux.global_position + Vector2(60.0, -24.0), "gold", Vector2.RIGHT, 14)
	await _wait_frames(6)
	await _snap("02_alg04_two_step_5c_puzzle.png")

	# 3. Alg05 Fosse des Facteurs (2x dédoublé en x + x reliés par Construction '=')
	_world.hero.set_physics_process(true)
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_FosseDesFacteurs", Vector2(760.0, 758.0), 1)
	_world.camera.position = Vector2(180.0, -90.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	var m2x: MobMultiplier = r5.get_node_or_null("Entities/MobMultiplier2xCenter") as MobMultiplier
	var clones: Array[MobMultiplier] = []
	if m2x:
		m2x.split_occurred.connect(func(a: MobMultiplier, b: MobMultiplier) -> void:
			clones.append(a)
			clones.append(b)
		)
		await _wait_frames(4)
		m2x.take_hero_hit(65, Vector2.RIGHT, _world.hero)
		await _wait_frames(12)
	if clones.size() == 2:
		clones[0].set_physics_process(false)
		clones[1].set_physics_process(false)
		clones[0].global_position = Vector2(890.0, 704.0)
		clones[1].global_position = Vector2(1110.0, 704.0)
	_world.hero.property_system.resonance = PropertySystem.MAX_RESONANCE
	_world.hero.call("_trigger_construction")
	for c in get_tree().get_nodes_in_group("constructs"):
		if c is ConstructionEquality:
			(c as ConstructionEquality).global_position = Vector2(1000.0, 680.0)
			(c as ConstructionEquality).call("_refresh_enemy_links")
	_world.hero.set_physics_process(false)
	_world.hero.facing = 1
	_world.hero.rig_root.scale.x = 1.0
	_world.hero.call("_play_anim", "attack_2", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(8)
	await _snap("03_alg05_fosse_2x.png")

	# 4. Alg06 Chambre du Théorème — Stèle secrète + 3e charge d'Impulsion (◆ ◆ ◆ sur HUD)
	_world.hero.set_physics_process(true)
	var _r6: ContinuumRoom = _world.load_room_immediate("Alg06_ChambreDuTheoreme", Vector2(1260.0, 374.0), 1)
	_world.camera.position = Vector2(-60.0, -30.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	await _wait_frames(10)
	var stele: TheoremStele = _r6.get_node_or_null("TheoremStele") as TheoremStele
	if stele:
		stele.call("_claim", _world.hero)
	await _wait_frames(12)
	_world._banner_timer = 0.0
	await _snap("04_alg06_theorem_stele_3charges.png")

	# 5. Alg08 Tribunal du Pivot — Mini-Boss Le Binôme (+x / −b silhouettes affinées + fil '=')
	var r8: ContinuumRoom = _world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(760.0, 694.0), 1)
	_world.camera.position = Vector2(140.0, -82.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	var mb: MinibossBinomial = r8.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	if mb:
		mb.duelist_x.set_physics_process(false)
		mb.duelist_b.set_physics_process(false)
		mb.duelist_x.global_position = Vector2(930.0, 595.0)
		mb.duelist_b.global_position = Vector2(1140.0, 565.0)
		mb.call("_update_balance_link")
	_world.hero.set_physics_process(false)
	_world.hero.facing = 1
	_world.hero.rig_root.scale.x = 1.0
	_world.hero.call("_play_anim", "attack_1", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(8)
	await _snap("05_alg08_miniboss_binomial.png")

	# 6. Carnet de Terrain v2 — Carte 2D Multi-Strates complète (11 salles, raccourci ouvert or, secret ★, 1er Sceau, 12 lois)
	for rid in NotebookCatalog.ALL_ROOM_IDS:
		_world.save_mgr.mark_visited(rid)
	for e in NotebookCatalog.ENTRIES:
		_world.save_mgr.discover_notebook(str(e["id"]))
	_world.save_mgr.mark_shortcut_opened("shortcut_alg07_alg03")
	_world.save_mgr.mark_miniboss_defeated("binomial")
	_world.save_mgr.mark_boss_defeated("sovereign_equation")
	_world.save_mgr.awaken_domain("ALGEBRA")
	_world.save_mgr.current_room_id = "Alg03_PuitsDesBalances"
	_world.set_carnet_open(true)
	await _wait_frames(10)
	await _snap("06_carnet_v2_map_2d.png")
	_world.set_carnet_open(false)

	# Nettoyage strict anti-fuite ObjectDB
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
	await _wait_frames(4)
	print("=== ALL 6 V1.3b VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
