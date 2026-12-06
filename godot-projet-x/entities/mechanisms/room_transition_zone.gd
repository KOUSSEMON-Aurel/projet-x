class_name RoomTransitionZone
extends Area2D

## Zone de transition continue 4 directions (Ouest / Est / Nord / Sud + paliers multiples du Puits Alg03).
## Zéro portail artificiel : franchir une ouverture nommée transfère vers `target_room_id:target_spawn_id`.

signal transition_requested(target_room_id: String, target_spawn_id: String, direction: String)

@export var exit_id: String = "exit_west"
@export var target_room_id: String = ""
@export var target_spawn_id: String = "default"
@export var direction: String = "west" # "west", "east", "north", "south"
@export var required_shortcut_id: String = ""
@export var required_miniboss_id: String = ""
@export var required_boss_id: String = ""

var is_unlocked: bool = true
var _triggered_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("transition_zones")
	body_entered.connect(_on_body_entered)


func set_unlocked(unlocked: bool) -> void:
	is_unlocked = unlocked


func _physics_process(delta: float) -> void:
	if _triggered_cooldown > 0.0:
		_triggered_cooldown = maxf(0.0, _triggered_cooldown - delta)
		return
	if not is_unlocked or target_room_id.is_empty():
		return
	for b in get_overlapping_bodies():
		if b is HeroController:
			_emit_transition()
			return


func _on_body_entered(body: Node) -> void:
	if _triggered_cooldown > 0.0 or not is_unlocked or target_room_id.is_empty():
		return
	if body is HeroController:
		_emit_transition()


func _emit_transition() -> void:
	_triggered_cooldown = 0.45
	transition_requested.emit(target_room_id, target_spawn_id, direction)
