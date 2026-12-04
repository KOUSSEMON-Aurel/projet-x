extends Node

## Captures live Vulkan HD 1280x720 pour validation V1.2b (Piste B 2D Idle/Run + Touche A + 4 correctifs).

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-2b"

var _title: Node = null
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
	img.save_png(full)
	print("  [CAPTURED V1.2b] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.2b (5 STILLS) ===")
	SaveManager.delete_save()

	# 1. TitleScene : Héros 2B Piste B Idle + rubans/particules Godot + vrai socle obsidienne sculpté
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate()
	add_child(_title)
	await _wait_frames(34)
	await _snap("01-title-v1-2b-plinth.png")
	_title.queue_free()
	_title = null
	await _wait_frames(4)

	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(14)

	# 2. OriginCore : Héros 2B Piste B en course (Run 6f) + volutes/gouttes Godot filant derrière + arche sobre + HUD propre
	_world.load_room_immediate("OriginCore", Vector2(760.0, 758.0), -1)
	_world.camera.position = Vector2(-120.0, -110.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(22)
	await _snap("02-origin-idle-run-2b.png")
	Input.action_release("move_left")

	# 3. Alg01_Seuil : Fond Algèbre relevé (balance céleste lisible) + Monolithe affiné + arche sobre + HUD AU-DESSUS
	var r1: ContinuumRoom = _world.load_room_immediate("Alg01_Seuil", Vector2(550.0, 520.0), -1)
	_world.camera.position = Vector2(20.0, -76.0)
	_world.camera.reset_smoothing()
	var eq5a: EqualityBalancePair = r1.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	if eq5a:
		eq5a.on_mechanism_hit("plat_a", 12, Vector2.LEFT, _world.hero)
	await _wait_frames(46)
	if eq5a:
		_world.hero.global_position = eq5a.to_global(eq5a.plat_a.position) + Vector2(0.0, -14.0)
		_world.hero.velocity = Vector2(-360.0, 0.0)
		_world.hero.call("_play_anim", "run", true)
		_world.hero.anim_sprite.frame = 3
		for _k in range(10):
			_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("03-alg01-lifted-bg-monolith.png")

	# 4. Alg02_Couloir : 0 bloc gris empilé + fond Algèbre lisible + Héros 2B Piste B en pleine course sur sinusoïde
	_world._toast_timer = 0.0
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1280.0, 694.0), -1)
	_world.camera.position = Vector2(-180.0, -72.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(26)
	await _snap("04-alg02-clean-run-no-gray-blocks.png")
	Input.action_release("move_left")

	# 5. Alg05_BossArena : Boss en pleine TRANSPOSE -> glyphes '+x' et '−a' strictement DROITS à l'endroit !
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(960.0, 630.0), -1)
	_world.camera.position = Vector2(-80.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(64)
	if is_instance_valid(boss):
		boss.call("_start_phase2_transposition")
		await _wait_frames(24)
	await _snap("05-alg05-boss-transpose-upright.png")

	# Nettoyage propre
	_world.juice.clear_hitstop()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await _wait_frames(5)
	print("=== ALL 5 V1.2b LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
