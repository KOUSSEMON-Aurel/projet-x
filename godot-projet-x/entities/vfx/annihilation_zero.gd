class_name AnnihilationZero
extends Node2D

## Explosion d'Annulation (= 0) : deux signes opposés (+ et −) fusionnent en un '0' serif géant
## qui détone avec shader shockwave, repousse et blesse tout autour, et recharge fortement la Résonance.

var juice: ArenaJuice
var source_hero: Node = null


func trigger(world_pos: Vector2, arena_juice: ArenaJuice, hero_node: Node = null, exclude_node: Node = null) -> void:
	global_position = world_pos
	juice = arena_juice
	source_hero = hero_node

	var sprite: Sprite2D = $GlyphZero
	var glow: Sprite2D = $SoftGlow
	sprite.scale = Vector2(0.08, 0.08)
	# Blanc craie lumineux vif (> threshold 1.15) avec léger liseré champagne sur l'anneau — claque dans la shockwave !
	sprite.modulate = Color(1.34, 1.36, 1.40, 1.0)
	glow.scale = Vector2(0.24, 0.24)
	glow.modulate = Color(0.95, 0.88, 0.70, 0.52)

	if juice:
		juice.trigger_hitstop(0.115, sprite)
		juice.add_camera_shake(0.85, Vector2.UP)
		juice.trigger_shockwave(world_pos, 0.56, 0.072, 0.44, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), world_pos, "gold", Vector2.UP, 24)
		juice.spawn_particles(get_parent(), world_pos, "chalk", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_annihilation_zero()

	# Applique les dégâts + répulsion de zone à tous les ennemis dans le rayon d'Annulation
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if not is_instance_valid(e) or not (e is Node2D) or e == exclude_node:
			continue
		var dist: float = (e as Node2D).global_position.distance_to(world_pos)
		if dist <= CombatMath.ANNIHILATION_RADIUS:
			var push_dir: Vector2 = ((e as Node2D).global_position - world_pos).normalized()
			if push_dir.length_squared() < 0.01:
				push_dir = Vector2.UP
			if e.has_method("apply_annihilation_blast"):
				e.call("apply_annihilation_blast", CombatMath.ANNIHILATION_DAMAGE, push_dir * 640.0)

	if is_instance_valid(source_hero) and source_hero.has_method("grant_resonance"):
		source_hero.call("grant_resonance", CombatMath.ANNIHILATION_RESONANCE_BONUS)

	# Chorégraphie du '0' géant : surgissement net -> dilatation lumineuse -> dissolution
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2(0.46, 0.46), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(glow, "scale", Vector2(1.75, 1.75), 0.24).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2(0.64, 0.64), 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_property(glow, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
