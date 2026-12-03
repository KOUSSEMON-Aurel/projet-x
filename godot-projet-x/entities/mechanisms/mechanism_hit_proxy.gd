class_name MechanismHitProxy
extends Area2D

## Relais générique de coups mêlée, d'Impulsion 3C et de projectiles renvoyés vers un mécanisme ancêtre.

@export var part_id: String = "fulcrum"


func _find_handler(method_name: String) -> Node:
	var cur: Node = get_parent()
	for _i in range(4):
		if cur == null:
			return null
		if cur.has_method(method_name):
			return cur
		cur = cur.get_parent()
	return null


func take_hero_hit(damage: int, hit_dir: Vector2, hero_node: Node) -> void:
	var target: Node = _find_handler("on_mechanism_hit")
	if target:
		target.call("on_mechanism_hit", part_id, damage, hit_dir, hero_node)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	var target: Node = _find_handler("apply_impulse_property")
	if target:
		target.call("apply_impulse_property", prop, dir, hero_node)
