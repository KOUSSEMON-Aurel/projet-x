extends Node

## Playtest live automatisé + capture des 5 écrans Vulkan HDR (1280x720) du Sprint 1.
## Lancé via : godot --path /home/aurel/GAME/godot-projet-x res://tests/CaptureRunner.tscn

const OUT_DIR := "/home/aurel/GAME/captures-godot-s1"

var arena: ArenaCombatLab


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	arena = (load("res://arenas/ArenaCombatLab.tscn") as PackedScene).instantiate() as ArenaCombatLab
	add_child(arena)
	call_deferred("_run_showcase")


func _snap(filename: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full_path: String = OUT_DIR + "/" + filename
	var err: Error = img.save_png(full_path)
	print("[CAPTURE] ", filename, " err=", err, " size=", img.get_size(), " fps=", Engine.get_frames_per_second())


func _run_showcase() -> void:
	# 1. Arène sculptée + Héros poised + courbe surfable + 2 mobs nus (+ / −)
	await get_tree().create_timer(0.55).timeout
	arena.hero.global_position = Vector2(455.0, 610.0)
	arena.hero.velocity = Vector2.ZERO
	await get_tree().create_timer(0.35).timeout
	await _snap("01-arena-hero-mobs.png")

	# 2. Héros en plein combo attack_3 + smear calligraphique + propriété '−' absorbée + épure 2C !
	arena.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
	arena.hero.global_position = Vector2(690.0, 560.0)
	arena.hero.velocity = Vector2(360.0, -60.0)
	arena.hero._combo_index = 2
	arena.hero._start_attack()
	await get_tree().create_timer(0.05).timeout
	await _snap("02-hero-slash-smear-2c.png")

	# 3. Construction '=' posée + Annihilation (= 0) + shockwave + particules or/craie !
	arena.hero.global_position = Vector2(560.0, 610.0)
	arena.hero.property_system.add_resonance(100.0)
	arena.hero._trigger_construction()
	await get_tree().create_timer(0.18).timeout
	var ann: AnnihilationZero = (load("res://entities/vfx/AnnihilationZero.tscn") as PackedScene).instantiate() as AnnihilationZero
	arena.entities_layer.add_child(ann)
	ann.trigger(Vector2(920.0, 540.0), arena.juice, arena.hero)
	await get_tree().create_timer(0.12).timeout
	await _snap("03-construction-and-annihilation.png")

	# 4. Boss L'Équation Souveraine — Formation complète (glyphes nus géants +x = −a et satellite 2)
	await get_tree().create_timer(0.45).timeout
	arena.hero.global_position = Vector2(520.0, 610.0)
	arena.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 45.0)
	arena.spawn_boss()
	await get_tree().create_timer(1.45).timeout
	await _snap("04-boss-sovereign-formation.png")

	# 5. Boss en action : Fauchage du '=' (deux barres lames) + Télégraphes + Combat actif !
	if is_instance_valid(arena._active_boss):
		arena._active_boss._start_equals_sweep()
		await get_tree().create_timer(0.32).timeout
		await _snap("05-boss-equals-sweep.png")

	print("=== PLAYTEST & 5 LIVE VULKAN CAPTURES COMPLETE ===")
	arena.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)
