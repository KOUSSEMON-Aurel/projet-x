extends Node

## Captures live Vulkan HD 1280x720 pour validation visuelle V1.3c (4 PNG ciblés dans captures-godot-v1-3c/) :
##   1. 01_alg04_clean_arch.png         (Plafond Alg04 dégagé, arche/linteau sobre + pilier anti-contournement bas + FluxInverter5C)
##   2. 02_alg08_safe_spawn_hud.png     (Alg08 distance sûre, HUD alpha 0.88 sans dalle blanche derrière, Le Binôme prêt)
##   3. 03_alg10_transpose_below_hud.png (TRANSPOSE arc <=112 px nettement sous le titre/barre du Boss)
##   4. 04_alg10_phase3_clean_orbit.png  (Phase 3 Isolation orbite elliptique 235x130 px propre sans chevaucher '=')

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-3c"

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
	print("  [CAPTURED V1.3c] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.3c (4 TARGETED STILLS) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	_world.hero.property_system.set_held_property(PropertySystem.PropertyType.NEGATE)
	await _wait_frames(14)

	# 1. Alg04 — Voûte/linteau sobre, pilier bas anti-contournement, FluxInverter5C & InvertedBridge5C
	var r4: ContinuumRoom = _world.load_room_immediate("Alg04_GalerieDesSignes", Vector2(1420.0, 566.0), -1)
	_world.camera.position = Vector2(-240.0, -70.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	_world.hero.set_physics_process(false)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "parry", true)
	var flux: FluxInverter = r4.get_node_or_null("FluxInverter5C") as FluxInverter
	if flux:
		_world.juice.spawn_particles(r4, flux.global_position + Vector2(60.0, -24.0), "gold", Vector2.RIGHT, 14)
	await _wait_frames(18)
	await _snap("01_alg04_clean_arch.png")

	# 2. Alg08 — Spawn sûr, cartouche HUD alpha 0.88 sans dalle blanche derrière, Le Binôme engagé sans contact immédiat
	_world.hero.set_physics_process(true)
	var r8: ContinuumRoom = _world.load_room_immediate("Alg08_TribunalDuPivot", Vector2(740.0, 694.0), 1)
	_world.camera.position = Vector2(120.0, -82.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	var mb: MinibossBinomial = r8.get_node_or_null("Entities/MinibossBinomial") as MinibossBinomial
	if mb:
		mb.duelist_x.set_physics_process(false)
		mb.duelist_b.set_physics_process(false)
		mb.duelist_x.global_position = Vector2(960.0, 600.0)
		mb.duelist_b.global_position = Vector2(1180.0, 568.0)
		mb.call("_update_balance_link")
	_world.hero.set_physics_process(false)
	_world.hero.hp = _world.hero.max_hp
	_world.hero.hp_changed.emit(_world.hero.hp, _world.hero.max_hp)
	_world.hero.facing = 1
	_world.hero.rig_root.scale.x = 1.0
	_world.hero.call("_play_anim", "idle", true)
	await _wait_frames(14)
	await _snap("02_alg08_safe_spawn_hud.png")

	# 3. Alg10 — Pic de l'arc TRANSPOSE sous le bandeau Boss HUD
	_world.hero.set_physics_process(true)
	var r10: ContinuumRoom = _world.load_room_immediate("Alg10_AreneSouveraine", Vector2(1380.0, 630.0), -1)
	_world.camera.position = Vector2(-480.0, -140.0)
	_world.camera.reset_smoothing()
	_world._banner_timer = 0.0
	_world._toast_timer = 0.0
	await _wait_frames(85) # Termine l'entrée monumentale proprement
	var boss: BossSovereignEquation = r10._active_boss
	if is_instance_valid(boss):
		boss.hp = int(float(boss.max_hp) * 0.56)
		boss.phase = 2
		boss.call("_start_phase2_transposition")
		# Attend ~0.43 s (pic sin(u*PI) == 1.0) pour capturer '−x' à son apogée sous le HUD
		await _wait_frames(26)
	await _snap("03_alg10_transpose_below_hud.png")

	# 4. Alg10 — Orbite Phase 3 Isolation propre (235x130 px autour du cœur '=' au-dessus de la parabole)
	if is_instance_valid(boss):
		boss.hp = int(float(boss.max_hp) * 0.16)
		boss.call("_start_phase3_isolation")
		boss._timer = 4.0
		# Attend ~0.40 s en HOVER Phase 3 pour capturer l'orbite diagonale/verticale large (angle = PI + 0.88)
		await _wait_frames(24)
	await _snap("04_alg10_phase3_clean_orbit.png")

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
	print("=== ALL 4 V1.3c VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
