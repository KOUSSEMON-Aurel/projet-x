class_name ConstructionEquality
extends StaticBody2D

## Construction 3B (Algèbre, à 100 % Résonance) :
## Pose instantanément une grande barre '=' solide et lumineuse qui :
## 1) Sert de plateforme / tremplin de pogo bounce
## 2) Renvoie les projectiles ennemis
## 3) Relie deux ennemis proches par un fil lumineux '=' pour partager 50 % des dégâts !

var lifetime: float = 9.0
var juice: ArenaJuice
var linked_enemies: Array[Node2D] = []

@onready var bar_top: Sprite2D = $BarTop
@onready var bar_bot: Sprite2D = $BarBottom
@onready var link_line: Line2D = $LinkLine
@onready var reflect_area: Area2D = $ReflectArea


func _ready() -> void:
	add_to_group("pogo_targets")
	add_to_group("constructs")
	reflect_area.area_entered.connect(_on_reflect_area_entered)
	scale = Vector2(0.12, 1.35)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_refresh_enemy_links()


func _process(delta: float) -> void:
	lifetime -= delta
	_refresh_enemy_links()

	# Respiration subtile de la lueur HDR
	var pulse: float = 1.15 + 0.15 * sin(Time.get_ticks_msec() * 0.008)
	bar_top.modulate = Color(pulse, pulse * 0.96, pulse * 0.85, clampf(lifetime * 1.4, 0.0, 1.0))
	bar_bot.modulate = Color(pulse * 0.96, pulse * 0.88, pulse * 0.65, clampf(lifetime * 1.4, 0.0, 1.0))

	if lifetime <= 0.0:
		queue_free()


func _refresh_enemy_links() -> void:
	linked_enemies.clear()
	var candidates: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node is Node2D:
			var n2d := node as Node2D
			if n2d.global_position.distance_to(global_position) <= 360.0:
				candidates.append(n2d)
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position)
	)
	if candidates.size() >= 2:
		linked_enemies = [candidates[0], candidates[1]]
		link_line.visible = true
		link_line.clear_points()
		link_line.add_point(to_local(candidates[0].global_position))
		link_line.add_point(Vector2.ZERO)
		link_line.add_point(to_local(candidates[1].global_position))
	else:
		link_line.visible = false


func propagate_shared_damage(hit_enemy: Node2D, damage: int) -> void:
	if linked_enemies.size() < 2 or not (hit_enemy in linked_enemies):
		return
	var other: Node2D = linked_enemies[1] if linked_enemies[0] == hit_enemy else linked_enemies[0]
	if is_instance_valid(other) and other.has_method("take_shared_equality_damage"):
		var mult: float = 1.5 if (hit_enemy is MobMultiplier or other is MobMultiplier) else 0.55
		other.call("take_shared_equality_damage", maxi(4, int(roundf(float(damage) * mult))))
		if juice:
			juice.spawn_particles(get_parent(), other.global_position, "gold", Vector2.UP, 6)


func on_pogo_hit() -> void:
	# Rebond élastique visuel de la barre '=' lors d'un pogo bounce
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 0.82), 0.06)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _on_reflect_area_entered(area: Area2D) -> void:
	if area.has_method("reflect_from_equality"):
		area.call("reflect_from_equality", global_position)
		if juice:
			juice.spawn_particles(get_parent(), area.global_position, "gold", Vector2.UP, 10)
			if juice.audio:
				juice.audio.play_parry_absorb()
