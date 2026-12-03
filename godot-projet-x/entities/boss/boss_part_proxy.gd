class_name BossPartProxy
extends Area2D

## Relais d'impacts/parades/impulsions pour chaque glyphe nu articulé de L'Équation Souveraine.

var boss: BossSovereignEquation
var side: int = 0


func bind_boss(owner_boss: BossSovereignEquation, part_side: int) -> void:
	boss = owner_boss
	side = part_side


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, hit_dir)


func take_shared_equality_damage(damage: int) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, Vector2.UP)


func get_absorbable_property() -> PropertySystem.PropertyType:
	if side == 0:
		return PropertySystem.PropertyType.EQUAL
	return PropertySystem.PropertyType.NEGATE


func on_parried(_hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_parried(self, side)


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_impulse(self, side, prop, hero_node)


func apply_annihilation_blast(damage: int, _kb: Vector2) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, Vector2.UP)
