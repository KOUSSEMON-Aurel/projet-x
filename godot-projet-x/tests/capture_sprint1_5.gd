extends Node

## Playtest live Sprint 1.5 + capture des 5 écrans Vulkan HDR (1280x720) exactement nommés selon la directive :
##   01-arena-idle-mobs.png
##   02-hero-combat-2c.png
##   03-annihilation-zero.png
##   04-boss-sovereign-titan.png
##   05-boss-attack-action.png

const OUT_DIR := "/home/aurel/GAME/captures-godot-s1-5"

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
	print("[CAPTURE 1.5] ", filename, " err=", err, " size=", img.get_size(), " fps=", Engine.get_frames_per_second())


func _run_showcase() -> void:
	# 1. Idle héros naturel + cape retombée souple + arène monolithique sans bord gauche coupé + mobs articulés
	await get_tree().create_timer(0.65).timeout
	arena.hero.global_position = Vector2(445.0, 610.0)
	arena.hero.velocity = Vector2.ZERO
	arena.hero._init_cape()
	await get_tree().create_timer(0.45).timeout
	await _snap("01-arena-idle-mobs.png")

	# 2. Combat 2C : Slash blanc craie pur + épure Algèbre champagne calibrée + cape en mouvement
	arena.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
	arena.hero.global_position = Vector2(685.0, 560.0)
	arena.hero.velocity = Vector2(365.0, -50.0)
	await get_tree().create_timer(0.10).timeout
	arena.hero._combo_index = 2
	arena.hero._start_attack()
	await get_tree().create_timer(0.045).timeout
	await _snap("02-hero-combat-2c.png")

	# 3. Annulation (= 0) : 0 serif blanc fin + shockwave circulaire + Construction '=' solide (zéro jaune fluo)
	arena.hero.global_position = Vector2(560.0, 610.0)
	arena.hero.velocity = Vector2.ZERO
	arena.hero.property_system.add_resonance(100.0)
	arena.hero._trigger_construction()
	await get_tree().create_timer(0.18).timeout
	var ann: AnnihilationZero = (load("res://entities/vfx/AnnihilationZero.tscn") as PackedScene).instantiate() as AnnihilationZero
	arena.entities_layer.add_child(ann)
	ann.trigger(Vector2(920.0, 530.0), arena.juice, arena.hero)
	await get_tree().create_timer(0.11).timeout
	await _snap("03-annihilation-zero.png")

	# 4. Boss Titan L'Équation Souveraine : cœur '=' mécanique + bras-gardiens +x/−a + couronne-dague 2
	await get_tree().create_timer(0.45).timeout
	arena.hero.global_position = Vector2(465.0, 610.0)
	arena.hero.velocity = Vector2.ZERO
	arena.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 48.0)
	arena.spawn_boss()
	await get_tree().create_timer(1.50).timeout
	await _snap("04-boss-sovereign-titan.png")

	# 5. Mise en scène dynamique du Fauchage du '=' : bras +x/−a écartés sous tension + lames effilées avec traînées lumineuses !
	if is_instance_valid(arena._active_boss):
		arena._active_boss._start_equals_sweep()
		await get_tree().create_timer(0.84).timeout
		await _snap("05-boss-attack-action.png")

	# 6. Vérification visuelle du Menu Pause & Commandes (Échap)
	arena.set_paused(true)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/06-pause-menu.png")
	arena.set_paused(false)

	print("=== SPRINT 1.5 PLAYTEST & 5 LIVE VULKAN CAPTURES COMPLETE ===")
	arena.queue_free()
	await get_tree().process_frame
	get_tree().quit(0)
