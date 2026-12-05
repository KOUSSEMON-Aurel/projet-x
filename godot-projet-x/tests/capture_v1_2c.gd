extends Node

## Captures live Vulkan HD 1280x720 pour validation finale V1.2c (100 % Piste B 2D + Touche A -45%).

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-2c"

var _world: WorldManager = null


func _ready() -> void:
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
	print("  [CAPTURED V1.2c] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.2c (5 STILLS · 100% PISTE B 2D) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(14)

	# 1. 01-jump-pogo-2b.png : Alg02_Couloir — Héros 2D en pogo_down (f1 croissant inférieur) au-dessus du MobPlus
	_world._toast_timer = 0.0
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1020.0, 495.0), -1)
	_world.camera.position = Vector2(-80.0, -76.0)
	_world.camera.reset_smoothing()
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	if mp_e:
		mp_e.global_position = Vector2(1020.0, 622.0)
		mp_e.velocity = Vector2.ZERO
	_world.hero.set_physics_process(false)
	_world.hero.global_position = Vector2(1020.0, 502.0)
	_world.hero.velocity = Vector2(0.0, 220.0)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "pogo_down", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	_world.hero.reset_ink_ribbons()
	for _k in range(10):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("01-jump-pogo-2b.png")

	# 2. 02-parry-dash-2b.png : Alg02_Couloir — Parade 2D ferme + ParryGuard3A face à l'orbe du MobMinusRanged
	var mm: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if mm:
		mm.global_position = Vector2(690.0, 498.0)
		mm.call("_fire_minus_orb")
	await _wait_frames(10)
	_world.hero.global_position = Vector2(900.0, 652.0)
	_world.hero.velocity = Vector2.ZERO
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.parry_sprite.visible = true
	_world.hero.parry_sprite.scale = Vector2(0.36, 0.36)
	_world.hero.parry_sprite.modulate.a = 0.85
	_world.hero.call("_play_anim", "parry", true)
	_world.hero.anim_sprite.frame = 0
	_world.hero.reset_ink_ribbons()
	for _k in range(12):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("02-parry-dash-2b.png")
	_world.hero.parry_sprite.visible = false

	# 3. 03-combo-3hits-mobs-2b.png : Alg02_Couloir — Attack_3 natif 2D (déchirure blanche sur MobPlus + Epure2C discret)
	_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 72.0)
	_world.hero.epure_sprite.visible = true
	_world.hero.epure_sprite.modulate.a = 0.38
	_world.hero.epure_sprite.scale = Vector2(0.56, 0.56)
	_world.hero.global_position = Vector2(1070.0, 650.0)
	if is_instance_valid(mp_e):
		mp_e.global_position = Vector2(960.0, 622.0)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.velocity = Vector2(-240.0, 0.0)
	_world.hero.call("_play_anim", "attack_3", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	_world.hero.reset_ink_ribbons()
	for _k in range(10):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("03-combo-3hits-mobs-2b.png")
	_world.hero.epure_sprite.visible = false

	# 4. 04-boss-phase2-full-2b.png : Alg05_BossArena — Duel Boss Phase 2 (glyphes droits + Fauchage + Héros attack_2 2D)
	_world.hero.set_physics_process(true)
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
	_world.hero.set_physics_process(false)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "attack_2", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(2)
	await _snap("04-boss-phase2-full-2b.png")

	# 5. 05-dash-ribbons-origin-2b.png : OriginCore — Dash flèche d'encre + nouveaux rubans Touche A courts en S (-45 %) + InkWispsParticles
	_world.hero.set_physics_process(true)
	_world.load_room_immediate("OriginCore", Vector2(1060.0, 758.0), -1)
	_world.camera.position = Vector2(-120.0, -100.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(18)
	_world.hero.buffer_input_action("dash")
	await _wait_frames(4)
	await _snap("05-dash-ribbons-origin-2b.png")
	Input.action_release("move_left")

	# Nettoyage complet anti-fuite
	_world.juice.clear_hitstop()
	if _world.audio and _world.audio.has_method("stop_all_and_release"):
		_world.audio.stop_all_and_release()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await get_tree().create_timer(0.10, true, false, true).timeout
	await _wait_frames(3)
	print("=== ALL 5 V1.2c LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
