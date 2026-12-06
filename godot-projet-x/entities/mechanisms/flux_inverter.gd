class_name FluxInverter
extends Area2D

## Inverseur de Flux '−' (Alg04_GalerieDesSignes — Temps 1 de l'énigme systémique 5C en 2 temps).
## Tant qu'il est actif (`is_repelling == true`), son champ horizontal repousse violemment le héros
## vers l'Est, rendant le passage infranchissable en course/dash.
## Envoyer une Impulsion 3C [ − ] sur le pylône inverse sa polarité (−(−) = +), coupe le souffle
## et ouvre un courant doux vers l'Ouest !

signal flux_neutralized()

@export var push_dir_x: float = 1.0 # +1.0 = repousse vers l'Est (bloque avancée Ouest)
@export var push_force: float = 1080.0
@export var field_length: float = 280.0
@export var field_height: float = 220.0

var juice: ArenaJuice = null
var is_repelling: bool = true

@onready var pylon_sprite: Sprite2D = $PylonSprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var field_area: Area2D = $FluxFieldArea
@onready var field_line_top: Line2D = $FluxLineTop
@onready var field_line_mid: Line2D = $FluxLineMid
@onready var field_line_bot: Line2D = $FluxLineBot


func _init() -> void:
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	_configure_field_geometry()
	_refresh_visuals()


func _configure_field_geometry() -> void:
	var dir: float = signf(push_dir_x) if absf(push_dir_x) > 0.1 else 1.0
	if field_area:
		var center_y: float = 56.0 - field_height * 0.5
		field_area.position = Vector2(dir * field_length * 0.5, center_y)
		var cs: CollisionShape2D = field_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs and cs.shape is RectangleShape2D:
			var r: RectangleShape2D = (cs.shape as RectangleShape2D).duplicate() as RectangleShape2D
			r.size = Vector2(field_length, field_height)
			cs.shape = r
	var xs: Array[float] = [dir * 18.0, dir * (field_length * 0.5), dir * field_length]
	var ys: Array = [-220.0, -115.0, -18.0] if field_height >= 360.0 else [-82.0, -24.0, 34.0]
	for pair in [[field_line_top, ys[0]], [field_line_mid, ys[1]], [field_line_bot, ys[2]]]:
		var l: Line2D = pair[0]
		var ly: float = pair[1]
		if l:
			l.clear_points()
			for x in xs:
				l.add_point(Vector2(x, ly))


func _physics_process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.008
	if is_repelling:
		if field_line_top:
			field_line_top.modulate.a = 0.42 + sin(t) * 0.18
		if field_line_mid:
			field_line_mid.modulate.a = 0.62 + cos(t * 1.2) * 0.18
		if field_line_bot:
			field_line_bot.modulate.a = 0.42 + sin(t + 1.4) * 0.18
		if field_area:
			for b in field_area.get_overlapping_bodies():
				if b is HeroController:
					var h := b as HeroController
					# Annule toute avancée contre le flux '−' (y compris dash !) et repousse fermement
					var dir: float = signf(push_dir_x) if absf(push_dir_x) > 0.1 else 1.0
					if signf(h.velocity.x) == -dir:
						h.velocity.x = dir * 240.0
					h.velocity.x = clampf(h.velocity.x + dir * push_force * delta * 3.8, -680.0, 680.0)
					if juice and randf() < 0.25:
						juice.spawn_particles(get_parent(), h.global_position + Vector2(0.0, -32.0), "gold", Vector2(dir, -0.1), 2)
	else:
		for l in [field_line_top, field_line_mid, field_line_bot]:
			if l:
				l.modulate.a = 0.16 + sin(t * 0.5) * 0.05


func take_hero_hit(_damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	# La mêlée pure rebondit sur le pylône tant que la polarité n'est pas inversée par Impulsion '−' !
	if is_repelling and juice:
		juice.add_camera_shake(0.18, Vector2(push_dir_x, 0.0))
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2(push_dir_x, -0.2), 8)
		if juice.audio:
			juice.audio.play_armor_ricochet()


func on_mechanism_hit(_part_id: String, damage: int, hit_dir: Vector2, hero_node: Node) -> void:
	take_hero_hit(damage, hit_dir, hero_node)


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE and is_repelling:
		neutralize_flux()


func neutralize_flux() -> void:
	if not is_repelling:
		return
	is_repelling = false
	_refresh_visuals()
	flux_neutralized.emit()
	if juice:
		juice.trigger_hitstop(0.065, pylon_sprite)
		juice.add_camera_shake(0.38, Vector2(-push_dir_x, -0.2))
		juice.trigger_shockwave(global_position, 0.44, 0.044, 0.34, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.UP, 22)
		if juice.audio:
			juice.audio.play_polarity_flip()


func _refresh_visuals() -> void:
	if pylon_sprite:
		pylon_sprite.modulate = Color(1.06, 0.94, 0.72, 1.0) if is_repelling else Color(0.92, 0.96, 1.04, 0.88)
	if glow_sprite:
		glow_sprite.modulate = Color(0.94, 0.78, 0.46, 0.52) if is_repelling else Color(0.88, 0.94, 1.0, 0.34)
	var col: Color = Color(0.94, 0.80, 0.48, 0.72) if is_repelling else Color(0.88, 0.94, 1.0, 0.28)
	for l in [field_line_top, field_line_mid, field_line_bot]:
		if l:
			l.default_color = col
			l.width = 3.2 if is_repelling else 1.8
