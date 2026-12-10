class_name Slice01WhitePiece
extends Area2D

## Pièce blanche calme '−' posée sur une graduation du sol.
## Saisissable / détachable par le joueur (Clic D / E / LT) et lançable vers le Cercle-Faucheur
## pour inverser sa rotation et court-circuiter son tir.

signal piece_grabbed()
signal piece_hit_reaper(world_pos: Vector2)
signal piece_settled(world_pos: Vector2)

enum PieceState {
	SEATED,
	HELD,
	THROWN,
	DROPPED,
}

const THROW_SPEED := 980.0
const PIECE_TEX: Texture2D = preload("res://labo/assets/piece_minus_white.png")
const HALO_TEX: Texture2D = preload("res://labo/assets/soft_halo.png")

var piece_state: int = PieceState.SEATED
var anchor_pos: Vector2 = Vector2(140.0, -30.0)
var velocity_vec: Vector2 = Vector2.ZERO
var audio_ref: Slice01Audio = null
var _carrier: Node2D = null
var _throw_timer: float = 0.0
var _local_hitstop: float = 0.0

var _sprite: Sprite2D
var _halo: Sprite2D
var _brackets: Node2D
var _trail: Line2D
var _particles: CPUParticles2D
var _trail_pts: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	collision_layer = 16
	collision_mask = 4 | 1
	monitoring = true
	monitorable = false
	_build_visuals()
	body_entered.connect(_on_body_entered)
	reset_to_anchor(anchor_pos)


func _build_visuals() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := CircleShape2D.new()
		sh.radius = 24.0
		cs.shape = sh
		add_child(cs)

	_halo = Sprite2D.new()
	_halo.name = "CalmHalo"
	_halo.texture = HALO_TEX
	_halo.scale = Vector2(0.85, 0.85)
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.24)
	_halo.z_index = -1
	add_child(_halo)

	_sprite = Sprite2D.new()
	_sprite.name = "PieceSprite"
	_sprite.texture = PIECE_TEX
	_sprite.scale = Vector2(0.56, 0.56)
	add_child(_sprite)

	# Crochets discrets [ ] visibles quand le héros peut la saisir
	_brackets = Node2D.new()
	_brackets.name = "GrabBrackets"
	_brackets.visible = false
	for side in [-1.0, 1.0]:
		var l := Line2D.new()
		l.width = 1.6
		l.default_color = Color(0.95, 0.97, 1.0, 0.86)
		l.points = PackedVector2Array([
			Vector2(side * 24.0, -22.0),
			Vector2(side * 31.0, -22.0),
			Vector2(side * 31.0, 22.0),
			Vector2(side * 24.0, 22.0),
		])
		_brackets.add_child(l)
	add_child(_brackets)

	_trail = Line2D.new()
	_trail.name = "ThrowTrail"
	_trail.width = 3.2
	_trail.default_color = Color(0.94, 0.96, 1.0, 0.65)
	_trail.top_level = true
	_trail.z_index = -1
	_trail.visible = false
	add_child(_trail)

	_particles = CPUParticles2D.new()
	_particles.name = "ImpactParticles"
	_particles.emitting = false
	_particles.one_shot = true
	_particles.explosiveness = 0.95
	_particles.amount = 16
	_particles.lifetime = 0.42
	_particles.spread = 180.0
	_particles.initial_velocity_min = 60.0
	_particles.initial_velocity_max = 220.0
	_particles.scale_amount_min = 2.5
	_particles.scale_amount_max = 5.0
	_particles.color = Color(0.96, 0.97, 1.0, 0.92)
	add_child(_particles)


func reset_to_anchor(pos: Vector2) -> void:
	anchor_pos = pos
	global_position = pos
	piece_state = PieceState.SEATED
	velocity_vec = Vector2.ZERO
	_carrier = null
	_trail.visible = false
	_trail_pts.clear()
	_sprite.rotation = 0.0
	_sprite.scale = Vector2(0.56, 0.56)
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.24)
	reset_physics_interpolation()


func set_grab_prompt_visible(show_it: bool) -> void:
	if _brackets:
		_brackets.visible = show_it and (piece_state == PieceState.SEATED or piece_state == PieceState.DROPPED)


func is_pickupable() -> bool:
	return piece_state == PieceState.SEATED or piece_state == PieceState.DROPPED


func grab(carrier: Node2D) -> void:
	_carrier = carrier
	piece_state = PieceState.HELD
	velocity_vec = Vector2.ZERO
	_brackets.visible = false
	_trail.visible = false
	_halo.modulate = Color(0.90, 0.80, 0.50, 0.36)
	if audio_ref:
		audio_ref.play_sfx("mechanism_shift", -5.5, 0.98, 1.04, 0.32, "white")
	piece_grabbed.emit()


func launch(origin: Vector2, dir: Vector2) -> void:
	_carrier = null
	global_position = origin
	var ndir: Vector2 = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	velocity_vec = ndir * THROW_SPEED
	piece_state = PieceState.THROWN
	_throw_timer = 1.4
	_trail_pts.clear()
	_trail.visible = true
	_halo.modulate = Color(0.96, 0.98, 1.0, 0.52)
	reset_physics_interpolation()
	if audio_ref:
		audio_ref.play_sfx("impulse_cast", -3.0, 0.97, 1.04, 0.45, "gold")


func drop_calmly(from_pos: Vector2, impulse_x: float = 0.0) -> void:
	_carrier = null
	global_position = from_pos
	piece_state = PieceState.DROPPED
	velocity_vec = Vector2(impulse_x, -260.0)
	_trail.visible = false
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.26)
	reset_physics_interpolation()


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop = maxf(_local_hitstop, sec)


func step_simulation(sim_delta: float, carrier_facing: int, real_delta: float = -1.0) -> void:
	if _local_hitstop > 0.0:
		_local_hitstop = maxf(0.0, _local_hitstop - sim_delta)
		return

	var follow_dt: float = real_delta if real_delta > 0.0 else sim_delta
	var t: float = float(Time.get_ticks_msec()) * 0.001
	match piece_state:
		PieceState.SEATED:
			global_position.y = anchor_pos.y + sin(t * 2.2) * 3.0
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, 1.0 - exp(-10.0 * sim_delta))
		PieceState.HELD:
			if is_instance_valid(_carrier):
				var shoulder := _carrier.global_position + Vector2(-float(carrier_facing) * 34.0, -96.0 + sin(t * 4.5) * 3.5)
				global_position = global_position.lerp(shoulder, 1.0 - exp(-26.0 * follow_dt))
				_sprite.rotation = sin(t * 3.0) * 0.10
		PieceState.THROWN:
			_throw_timer -= sim_delta
			global_position += velocity_vec * sim_delta
			_sprite.rotation += sim_delta * 14.0
			_trail_pts.append(global_position)
			if _trail_pts.size() > 14:
				_trail_pts.remove_at(0)
			_trail.points = _trail_pts
			if _throw_timer <= 0.0 or global_position.y > -20.0:
				global_position.y = minf(global_position.y, -30.0)
				drop_calmly(global_position, signf(velocity_vec.x) * 140.0)
		PieceState.DROPPED:
			velocity_vec.y = minf(velocity_vec.y + 980.0 * sim_delta, 620.0)
			velocity_vec.x = move_toward(velocity_vec.x, 0.0, 420.0 * sim_delta)
			global_position += velocity_vec * sim_delta
			_sprite.rotation = lerpf(_sprite.rotation, 0.0, 1.0 - exp(-9.0 * sim_delta))
			if global_position.y >= -30.0:
				global_position.y = -30.0
				anchor_pos = global_position
				velocity_vec = Vector2.ZERO
				piece_state = PieceState.SEATED
				piece_settled.emit(global_position)


func _on_body_entered(body: Node) -> void:
	if piece_state != PieceState.THROWN:
		return
	if body.has_method("apply_minus_reversal"):
		var hit_pos: Vector2 = global_position
		_particles.restart()
		_particles.emitting = true
		body.call("apply_minus_reversal", velocity_vec.normalized(), hit_pos)
		piece_hit_reaper.emit(hit_pos)
		drop_calmly(hit_pos - velocity_vec.normalized() * 34.0, -signf(velocity_vec.x) * 190.0)
	elif body is StaticBody2D:
		global_position.y = minf(global_position.y, -32.0)
		drop_calmly(global_position, -signf(velocity_vec.x) * 120.0)
