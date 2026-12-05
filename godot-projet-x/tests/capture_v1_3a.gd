extends Node

## Captures live Vulkan HD 1280x720 pour validation visuelle V1.3a (5 captures locales dans captures-godot-v1-3a/).

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-3a"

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
	print("  [CAPTURED V1.3a] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.3a (5 STILLS) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(14)

	# 1. Alg01 Contrepoids v2 (Héros pèse sur A ↓ tandis que B ↑ s'élève devant MonolithWallAlg01)
	_world._toast_timer = 0.0
	var r1: ContinuumRoom = _world.load_room_immediate("Alg01_Seuil", Vector2(872.0, 500.0), -1)
	_world.camera.position = Vector2(-120.0, -76.0)
	_world.camera.reset_smoothing()
	for _i in range(44):
		await get_tree().physics_frame
	var eq1: EqualityBalancePair = r1.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	if eq1:
		print("  [1] Alg01 phase=%.2f A_y=%.1f B_y=%.1f" % [eq1._phase, eq1.plat_a.position.y, eq1.plat_b.position.y])
	await _wait_frames(3)
	await _snap("01_alg01_counterweight.png")

	# 2. MobPlus blindé (ArmorPlate visible) + Annulation =0 / MobMinus inversé '+'
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(900.0, 650.0), 1)
	_world.camera.position = Vector2(0.0, -70.0)
	_world.camera.reset_smoothing()
	var mp_w: MobGlyph = r2.get_node_or_null("Entities/MobPlusWest") as MobGlyph
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	var mm_r: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if mp_w:
		mp_w.global_position = Vector2(1045.0, 622.0)
		mp_w.facing_dir = -1.0
		mp_w.has_frontal_armor = true
		mp_w.call("_update_visual_tint")
	if mp_e:
		mp_e.global_position = Vector2(1240.0, 622.0)
	if mm_r:
		mm_r.global_position = Vector2(1170.0, 560.0)
		mm_r.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.RIGHT, _world.hero)
	await _wait_frames(6)
	var burst_sc: PackedScene = load("res://entities/vfx/AnnihilationZero.tscn") as PackedScene
	var burst: AnnihilationZero = burst_sc.instantiate() as AnnihilationZero
	r2.add_child(burst)
	burst.trigger(Vector2(1005.0, 598.0), _world.juice, _world.hero, null)
	_world.hero.set_physics_process(false)
	_world.hero.facing = 1
	_world.hero.rig_root.scale.x = 1.0
	_world.hero.call("_play_anim", "attack_2", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(6)
	await _snap("02_mob_plus_armor_cancel.png")

	# 3. Le Multiplicateur (2x) dédoublé en 2 clones 'x' reliés par Construction '='
	_world.hero.set_physics_process(true)
	var r4: ContinuumRoom = _world.load_room_immediate("Alg04_Antichambre", Vector2(560.0, 566.0), 1)
	_world.camera.position = Vector2(110.0, -70.0)
	_world.camera.reset_smoothing()
	var mm2x: MobMultiplier = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as MobMultiplier
	r4.add_child(mm2x)
	mm2x.juice = _world.juice
	mm2x.hero = _world.hero
	mm2x.global_position = Vector2(780.0, 558.0)
	var clones: Array[MobMultiplier] = []
	mm2x.split_occurred.connect(func(a: MobMultiplier, b: MobMultiplier) -> void:
		clones.append(a)
		clones.append(b)
	)
	await _wait_frames(4)
	mm2x.take_hero_hit(65, Vector2.RIGHT, _world.hero)
	await _wait_frames(10)
	if clones.size() == 2:
		clones[0].set_physics_process(false)
		clones[1].set_physics_process(false)
		clones[0].global_position = Vector2(695.0, 548.0)
		clones[1].global_position = Vector2(905.0, 548.0)
	_world.hero.property_system.resonance = PropertySystem.MAX_RESONANCE
	_world.hero.call("_trigger_construction")
	for c in get_tree().get_nodes_in_group("constructs"):
		if c is ConstructionEquality:
			(c as ConstructionEquality).global_position = Vector2(800.0, 520.0)
			(c as ConstructionEquality).call("_refresh_enemy_links")
	_world.hero.set_physics_process(false)
	await _wait_frames(8)
	await _snap("03_multiplier_2x_split_eq.png")
	for cl in clones:
		if is_instance_valid(cl):
			cl.queue_free()

	# 4. Mini-Boss Le Binôme (+x lié à −b) + fil d'équilibre tendu
	_world.hero.set_physics_process(true)
	for c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(c):
			c.queue_free()
	var r4b: ContinuumRoom = _world.load_room_immediate("Alg04_Antichambre", Vector2(460.0, 566.0), 1)
	_world.camera.position = Vector2(140.0, -70.0)
	_world.camera.reset_smoothing()
	var mb: MinibossBinomial = (load("res://entities/boss/MinibossBinomial.tscn") as PackedScene).instantiate() as MinibossBinomial
	r4b.add_child(mb)
	mb.global_position = Vector2(800.0, 558.0)
	mb.setup(_world.hero, _world.juice)
	await _wait_frames(6)
	mb.duelist_x.set_physics_process(false)
	mb.duelist_b.set_physics_process(false)
	mb.duelist_x.global_position = Vector2(680.0, 548.0)
	mb.duelist_b.global_position = Vector2(960.0, 528.0)
	mb.duelist_x.take_hero_hit(40, Vector2.RIGHT, _world.hero)
	mb.call("_update_balance_link")
	_world.hero.set_physics_process(false)
	_world.hero.global_position = Vector2(530.0, 566.0)
	_world.hero.facing = 1
	_world.hero.rig_root.scale.x = 1.0
	_world.hero.call("_play_anim", "parry", true)
	await _wait_frames(8)
	await _snap("04_miniboss_binomial.png")

	# 5. Boss Phase 3 Isolation Finale (orbite serrée autour de '=' exposé + HUD)
	_world.hero.set_physics_process(true)
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(1020.0, 630.0), -1)
	_world.camera.position = Vector2(-110.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(62)
	if is_instance_valid(boss):
		boss.hp = 68
		boss.phase = 2
		boss.call("_start_phase3_isolation")
		boss._timer = 2.5
		for _f in range(30):
			await get_tree().physics_frame
	_world.hero.set_physics_process(false)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "attack_3", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(4)
	await _snap("05_boss_phase3_isolation.png")

	# Teardown propre sans fuite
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
	print("=== ALL 5 V1.3a LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
