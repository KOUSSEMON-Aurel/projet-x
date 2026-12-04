extends Node

## Court clip live Vulkan (14s @ 30 FPS + audio CC0) dédié à la validation Piste B (Idle 4f + Course 6f + Touche A)
## et aux 4 correctifs V1.2b (socle Titre, fond Algèbre relevé, arches sobres + HUD, zéro blocs gris Alg02).

var _t: float = 0.0
var _phase: int = 0
var _title: Control = null
var _world: WorldManager = null
var _finishing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate() as Control
	add_child(_title)


func _release_all() -> void:
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)


func _physics_process(delta: float) -> void:
	if _finishing:
		return
	_t += delta

	# 0.0 -> 2.4s : Écran Titre (Idle 4f + rubans/gouttes Godot + vrai socle obsidienne)
	if _phase == 0:
		if _t >= 2.4:
			if is_instance_valid(_title):
				_title.queue_free()
				_title = null
			WorldManager.pending_boot_mode = "new"
			_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
			add_child(_world)
			_world.hero.first_absorption_slow = false
			_world.load_room_immediate("OriginCore", Vector2(960.0, 758.0), -1)
			_phase = 1
	# 2.4 -> 7.0s : OriginCore (1.3s Idle 4f respirant + 3.3s Course 6f fluide gauche/droite montrant les volutes Godot !)
	elif _phase == 1:
		if _t < 3.7:
			_release_all()
		elif _t < 5.5:
			Input.action_release("move_right")
			Input.action_press("move_left")
		elif _t < 6.9:
			Input.action_release("move_left")
			Input.action_press("move_right")
		else:
			_release_all()
			_world.load_room_immediate("Alg01_Seuil", Vector2(1420.0, 630.0), -1)
			_phase = 2
	# 7.0 -> 10.6s : Alg01_Seuil (fond Algèbre relevé + surf parabole + course vers le monolithe affiné & balance '=')
	elif _phase == 2:
		if _t < 9.5:
			Input.action_press("move_left")
		elif _t < 10.6:
			Input.action_release("move_left")
		else:
			_release_all()
			var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1520.0, 694.0), -1)
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e):
					e.queue_free()
			_phase = 3
	# 10.6 -> 14.2s : Alg02_Couloir (course 6f sur la grande sinusoïde, zéro blocs gris, fond Algèbre lisible !)
	elif _phase == 3:
		if _t < 13.4:
			Input.action_press("move_left")
		elif _t < 14.2:
			Input.action_release("move_left")
		else:
			_finish()


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_release_all()
	set_physics_process(false)
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		Engine.time_scale = 1.0
		get_tree().paused = false
		_world.queue_free()
		_world = null
	for _i in range(5):
		await get_tree().process_frame
	print("=== V1.2b IDLE/RUN CLIP COMPLETE (%.1fs) ===" % _t)
	get_tree().quit(0)
