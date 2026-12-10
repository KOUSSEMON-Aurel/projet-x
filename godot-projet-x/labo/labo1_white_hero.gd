class_name LaboWhiteHero
extends CharacterBody2D

## Labo 1 — Héros Blanc Lumineux (course + saut fluides uniquement, zéro héritage V1, zéro _draw(), CPUParticles2D uniquement).

signal hero_stepped(world_pos: Vector2)
signal hero_jumped(world_pos: Vector2)
signal hero_landed(world_pos: Vector2, impact_speed: float)

const MOVE_SPEED := 410.0
const GROUND_ACCEL := 3200.0
const GROUND_DECEL := 3500.0
const AIR_ACCEL := 2200.0
const AIR_DECEL := 1450.0
const JUMP_VELOCITY := -650.0
const GRAVITY_UP := 1520.0
const GRAVITY_DOWN := 1980.0
const APEX_GRAVITY_MULT := 0.68
const APEX_VEL_THRESHOLD := 95.0
const MAX_FALL_SPEED := 1050.0
const COYOTE_TIME := 0.11
const JUMP_BUFFER_TIME := 0.11

var facing: int = 1
var scripted_active: bool = false
var scripted_dir: float = 0.0
var scripted_jump_held: bool = false
var scripted_jump_queued: bool = false

var _coyote_timer: float = 0.0
var _jump_buf_timer: float = 0.0
var _was_on_floor: bool = true
var _last_vy: float = 0.0
var _prev_physics_pos: Vector2 = Vector2.ZERO
var _run_phase: float = 0.0
var _step_half_cycle: int = 0
var _squash: Vector2 = Vector2.ONE

var _facing_root: Node2D
var _visual_rig: Node2D
var _torso_pivot: Node2D
var _head_pivot: Node2D
var _leg_front: Node2D
var _shin_front: Node2D
var _leg_back: Node2D
var _shin_back: Node2D
var _arm_front: Node2D
var _arm_back: Node2D
var _particles_dust: CPUParticles2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 14.0
	floor_constant_speed = true
	_prev_physics_pos = global_position
	_ensure_collision()
	_build_visual_rig()


func get_interpolated_origin() -> Vector2:
	return _prev_physics_pos.lerp(global_position, Engine.get_physics_interpolation_fraction())


func _ensure_collision() -> void:
	if get_node_or_null("CollisionShape2D") != null:
		return
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.position = Vector2(0.0, -37.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 74.0
	col.shape = cap
	add_child(col)


func _build_visual_rig() -> void:
	if get_node_or_null("FacingRoot") != null:
		_facing_root = get_node("FacingRoot")
		_visual_rig = _facing_root.get_node("VisualRig")
		_torso_pivot = _visual_rig.get_node("TorsoPivot")
		_head_pivot = _torso_pivot.get_node("HeadPivot")
		_leg_front = _torso_pivot.get_node("LegFront")
		_shin_front = _leg_front.get_node("ShinFront")
		_leg_back = _torso_pivot.get_node("LegBack")
		_shin_back = _leg_back.get_node("ShinBack")
		_arm_front = _torso_pivot.get_node("ArmFront")
		_arm_back = _torso_pivot.get_node("ArmBack")
		_particles_dust = get_node_or_null("FootParticles") as CPUParticles2D
		return

	var col_white := Color(0.955, 0.972, 1.0, 1.0)
	var col_back := Color(0.68, 0.74, 0.85, 1.0)
	var col_dark := Color(0.055, 0.075, 0.125, 1.0)
	var col_gold := Color(0.902, 0.776, 0.478, 1.0)

	_facing_root = Node2D.new()
	_facing_root.name = "FacingRoot"
	add_child(_facing_root)

	_visual_rig = Node2D.new()
	_visual_rig.name = "VisualRig"
	_facing_root.add_child(_visual_rig)

	_torso_pivot = Node2D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector2(0.0, -33.0)
	_visual_rig.add_child(_torso_pivot)

	# Jambe arrière (articulations arrondies -> aucun coin carré visible en mouvement)
	_leg_back = _make_limb_joint("LegBack", Vector2(-1.5, 2.5), _make_capsule_poly(3.8, 15.5, 4.5, 2.8), col_back, -1)
	_shin_back = _make_limb_joint("ShinBack", Vector2(0.0, 15.5), PackedVector2Array([
		Vector2(-2.6, -1.5), Vector2(0.0, -3.2), Vector2(2.6, -1.5),
		Vector2(2.0, 14.5), Vector2(5.2, 16.0), Vector2(5.2, 17.5), Vector2(-2.2, 17.5), Vector2(-2.6, 14.5)
	]), col_back, -1)
	_leg_back.add_child(_shin_back)
	_torso_pivot.add_child(_leg_back)

	# Bras arrière
	_arm_back = _make_limb_joint("ArmBack", Vector2(-2.5, -20.5), _make_capsule_poly(2.8, 22.5, 3.2, 2.0), col_back, -1)
	_torso_pivot.add_child(_arm_back)

	# Torse sculpté épuré (silhouette blanche élancée + léger liseré sombre + fine ligne champagne)
	var torso := Polygon2D.new()
	torso.name = "TorsoPoly"
	torso.polygon = PackedVector2Array([
		Vector2(-6.0, -25.0),
		Vector2(6.5, -25.0),
		Vector2(9.8, -19.5),
		Vector2(7.0, -5.0),
		Vector2(5.6, 5.0),
		Vector2(-5.4, 5.0),
		Vector2(-6.5, -5.0),
		Vector2(-9.2, -19.5),
	])
	torso.color = col_white
	_torso_pivot.add_child(torso)

	var chest_seam := Polygon2D.new()
	chest_seam.name = "ChestSeam"
	chest_seam.polygon = PackedVector2Array([
		Vector2(0.0, -20.5),
		Vector2(3.0, -14.5),
		Vector2(0.0, -7.0),
		Vector2(-3.0, -14.5),
	])
	chest_seam.color = col_dark
	_torso_pivot.add_child(chest_seam)

	var gold_axis := Line2D.new()
	gold_axis.name = "GoldCoreFacet"
	gold_axis.points = PackedVector2Array([
		Vector2(0.0, -19.5),
		Vector2(2.4, -14.5),
		Vector2(0.0, -7.8),
		Vector2(-2.4, -14.5),
	])
	gold_axis.closed = true
	gold_axis.width = 1.3
	gold_axis.default_color = col_gold
	_torso_pivot.add_child(gold_axis)

	# Jambe avant
	_leg_front = _make_limb_joint("LegFront", Vector2(1.5, 2.5), _make_capsule_poly(4.0, 15.5, 4.8, 3.0), col_white, 1)
	_shin_front = _make_limb_joint("ShinFront", Vector2(0.0, 15.5), PackedVector2Array([
		Vector2(-2.8, -1.5), Vector2(0.0, -3.2), Vector2(2.8, -1.5),
		Vector2(2.2, 14.5), Vector2(5.6, 16.0), Vector2(5.6, 17.5), Vector2(-2.4, 17.5), Vector2(-2.8, 14.5)
	]), col_white, 1)
	_leg_front.add_child(_shin_front)
	_torso_pivot.add_child(_leg_front)

	# Bras avant
	_arm_front = _make_limb_joint("ArmFront", Vector2(3.0, -20.5), _make_capsule_poly(3.0, 23.0, 3.4, 2.1), col_white, 2)
	_torso_pivot.add_child(_arm_front)

	# Tête en losange lumineux creux + halo CPU très léger
	_head_pivot = Node2D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector2(1.5, -39.0)
	_torso_pivot.add_child(_head_pivot)

	var halo := Sprite2D.new()
	halo.name = "HeadHalo"
	halo.texture = _create_radial_glow_tex(64)
	halo.scale = Vector2(1.15, 1.35)
	halo.modulate = Color(0.95, 0.92, 0.80, 0.34)
	halo.z_index = -2
	_head_pivot.add_child(halo)

	var head_outer := Polygon2D.new()
	head_outer.name = "DiamondOuter"
	head_outer.polygon = PackedVector2Array([
		Vector2(0.0, -16.5),
		Vector2(11.5, 0.0),
		Vector2(0.0, 16.5),
		Vector2(-11.5, 0.0),
	])
	head_outer.color = col_white
	_head_pivot.add_child(head_outer)

	var head_inner := Polygon2D.new()
	head_inner.name = "DiamondHollow"
	head_inner.polygon = PackedVector2Array([
		Vector2(0.0, -10.5),
		Vector2(6.8, 0.0),
		Vector2(0.0, 10.5),
		Vector2(-6.8, 0.0),
	])
	head_inner.color = col_dark
	_head_pivot.add_child(head_inner)

	var head_gold := Line2D.new()
	head_gold.name = "DiamondGoldTrim"
	head_gold.points = PackedVector2Array([
		Vector2(0.0, -10.5),
		Vector2(6.8, 0.0),
		Vector2(0.0, 10.5),
		Vector2(-6.8, 0.0),
	])
	head_gold.closed = true
	head_gold.width = 1.4
	head_gold.default_color = Color(0.902, 0.776, 0.478, 0.82)
	_head_pivot.add_child(head_gold)

	# Particules CPUParticles2D légères (zéro GPUParticles2D!)
	_particles_dust = CPUParticles2D.new()
	_particles_dust.name = "FootParticles"
	_particles_dust.position = Vector2(0.0, -2.0)
	_particles_dust.emitting = false
	_particles_dust.one_shot = true
	_particles_dust.explosiveness = 0.92
	_particles_dust.amount = 12
	_particles_dust.lifetime = 0.36
	_particles_dust.direction = Vector2(0.0, -1.0)
	_particles_dust.spread = 82.0
	_particles_dust.initial_velocity_min = 45.0
	_particles_dust.initial_velocity_max = 155.0
	_particles_dust.gravity = Vector2(0.0, 260.0)
	_particles_dust.scale_amount_min = 2.0
	_particles_dust.scale_amount_max = 4.2
	_particles_dust.color = Color(0.95, 0.96, 1.0, 0.85)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.95, 0.96, 1.0, 0.85))
	grad.set_color(1, Color(0.90, 0.78, 0.48, 0.0))
	_particles_dust.color_ramp = grad
	add_child(_particles_dust)


func _make_capsule_poly(top_r: float, length: float, _cap_w: float, bot_r: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(-top_r * 0.72, -top_r * 0.65),
		Vector2(0.0, -top_r),
		Vector2(top_r * 0.72, -top_r * 0.65),
		Vector2(top_r, 0.0),
		Vector2(bot_r, length),
		Vector2(bot_r * 0.65, length + bot_r * 0.7),
		Vector2(-bot_r * 0.65, length + bot_r * 0.7),
		Vector2(-bot_r, length),
		Vector2(-top_r, 0.0),
	])


func _make_limb_joint(node_name: String, joint_pos: Vector2, poly: PackedVector2Array, col: Color, z_ord: int) -> Node2D:
	var joint := Node2D.new()
	joint.name = node_name
	joint.position = joint_pos
	joint.z_index = z_ord
	var p := Polygon2D.new()
	p.polygon = poly
	p.color = col
	joint.add_child(p)
	return joint


func _create_radial_glow_tex(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2(float(sz) * 0.5, float(sz) * 0.5)
	var max_r: float = float(sz) * 0.5
	for y in range(sz):
		for x in range(sz):
			var d: float = Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(center) / max_r
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	return ImageTexture.create_from_image(img)


func _unhandled_input(event: InputEvent) -> void:
	if scripted_active:
		return
	if event.is_action_pressed("jump"):
		_jump_buf_timer = JUMP_BUFFER_TIME
	elif event.is_action_released("jump") and velocity.y < -120.0:
		velocity.y *= 0.50


func queue_scripted_jump() -> void:
	scripted_jump_queued = true


func _physics_process(delta: float) -> void:
	_prev_physics_pos = global_position
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		var impact: float = maxf(120.0, _last_vy)
		var sq_amt: float = clampf(impact / 900.0, 0.12, 0.30)
		_squash = Vector2(1.0 + sq_amt * 0.85, 1.0 - sq_amt)
		if _particles_dust:
			_particles_dust.restart()
			_particles_dust.emitting = true
		hero_landed.emit(global_position, impact)
	_was_on_floor = on_floor_now

	if on_floor_now:
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if scripted_jump_queued:
		_jump_buf_timer = JUMP_BUFFER_TIME
		scripted_jump_queued = false
	else:
		_jump_buf_timer = maxf(0.0, _jump_buf_timer - delta)

	var dir_x: float = scripted_dir if scripted_active else Input.get_axis("move_left", "move_right")
	if absf(dir_x) > 0.12:
		facing = 1 if dir_x > 0.0 else -1

	if on_floor_now:
		if absf(dir_x) > 0.08:
			velocity.x = move_toward(velocity.x, dir_x * MOVE_SPEED, GROUND_ACCEL * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, GROUND_DECEL * delta)
	else:
		if absf(dir_x) > 0.08:
			velocity.x = move_toward(velocity.x, dir_x * MOVE_SPEED, AIR_ACCEL * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, AIR_DECEL * delta)

	if _jump_buf_timer > 0.0 and _coyote_timer > 0.0:
		_jump_buf_timer = 0.0
		_coyote_timer = 0.0
		floor_snap_length = 0.0
		velocity.y = JUMP_VELOCITY
		_squash = Vector2(0.84, 1.22)
		if _particles_dust:
			_particles_dust.restart()
			_particles_dust.emitting = true
		hero_jumped.emit(global_position)
	elif on_floor_now:
		floor_snap_length = 14.0

	if not on_floor_now:
		var holding_jump: bool = scripted_jump_held if scripted_active else Input.is_action_pressed("jump")
		var grav: float = GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
		if absf(velocity.y) < APEX_VEL_THRESHOLD and holding_jump:
			grav *= APEX_GRAVITY_MULT
		velocity.y = minf(velocity.y + grav * delta, MAX_FALL_SPEED)

	_last_vy = velocity.y
	move_and_slide()

	if is_on_floor() and absf(velocity.x) > 95.0:
		_run_phase += delta * (absf(velocity.x) / MOVE_SPEED) * 14.5
		var half_idx: int = int(floor(_run_phase / PI))
		if half_idx != _step_half_cycle:
			_step_half_cycle = half_idx
			hero_stepped.emit(global_position)


func _process(delta: float) -> void:
	_facing_root.scale.x = float(facing)
	_squash = _squash.lerp(Vector2.ONE, 1.0 - exp(-15.0 * delta))
	_visual_rig.scale = _squash

	var t: float = float(Time.get_ticks_msec()) * 0.001
	var speed_norm: float = clampf(absf(velocity.x) / MOVE_SPEED, 0.0, 1.0)
	var k: float = 1.0 - exp(-18.0 * delta)

	if not is_on_floor():
		if velocity.y < -40.0:
			# Montée agile
			_torso_pivot.position.y = lerpf(_torso_pivot.position.y, -34.0, k)
			_torso_pivot.rotation = lerpf(_torso_pivot.rotation, 0.10, k)
			_head_pivot.rotation = lerpf(_head_pivot.rotation, -0.04, k)
			_leg_front.rotation = lerpf(_leg_front.rotation, -0.45, k)
			_shin_front.rotation = lerpf(_shin_front.rotation, 0.72, k)
			_leg_back.rotation = lerpf(_leg_back.rotation, 0.35, k)
			_shin_back.rotation = lerpf(_shin_back.rotation, 0.42, k)
			_arm_front.rotation = lerpf(_arm_front.rotation, -0.82, k)
			_arm_back.rotation = lerpf(_arm_back.rotation, 0.64, k)
		else:
			# Descente tendue
			_torso_pivot.position.y = lerpf(_torso_pivot.position.y, -33.0, k)
			_torso_pivot.rotation = lerpf(_torso_pivot.rotation, -0.05, k)
			_head_pivot.rotation = lerpf(_head_pivot.rotation, 0.08, k)
			_leg_front.rotation = lerpf(_leg_front.rotation, -0.22, k)
			_shin_front.rotation = lerpf(_shin_front.rotation, 0.25, k)
			_leg_back.rotation = lerpf(_leg_back.rotation, 0.34, k)
			_shin_back.rotation = lerpf(_shin_back.rotation, 0.38, k)
			_arm_front.rotation = lerpf(_arm_front.rotation, -1.22, k)
			_arm_back.rotation = lerpf(_arm_back.rotation, 1.08, k)
	elif speed_norm > 0.14:
		var s: float = sin(_run_phase)
		var c: float = cos(_run_phase)
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, -32.0 + absf(c) * -3.5, k)
		_torso_pivot.rotation = lerpf(_torso_pivot.rotation, 0.20 * speed_norm, k)
		_head_pivot.position.y = -39.0 + sin(_run_phase * 2.0) * 1.1
		_head_pivot.rotation = lerpf(_head_pivot.rotation, -0.08 * speed_norm, k)
		_leg_front.rotation = s * 0.78 * speed_norm
		_shin_front.rotation = maxf(0.08, -c * 0.85)
		_leg_back.rotation = -s * 0.78 * speed_norm
		_shin_back.rotation = maxf(0.08, c * 0.85)
		_arm_front.rotation = -s * 0.86 * speed_norm
		_arm_back.rotation = s * 0.86 * speed_norm
	else:
		# Idle respiratoire épuré
		var breath: float = sin(t * 2.6)
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, -33.0 + breath * 1.2, k)
		_torso_pivot.rotation = lerpf(_torso_pivot.rotation, 0.02 + breath * 0.015, k)
		_head_pivot.position.y = lerpf(_head_pivot.position.y, -39.5 + sin(t * 2.6 - 0.5) * 1.4, k)
		_head_pivot.rotation = lerpf(_head_pivot.rotation, 0.04 * cos(t * 1.7), k)
		_leg_front.rotation = lerpf(_leg_front.rotation, -0.14, k)
		_shin_front.rotation = lerpf(_shin_front.rotation, 0.12, k)
		_leg_back.rotation = lerpf(_leg_back.rotation, 0.18, k)
		_shin_back.rotation = lerpf(_shin_back.rotation, 0.08, k)
		_arm_front.rotation = lerpf(_arm_front.rotation, -0.06 + breath * 0.04, k)
		_arm_back.rotation = lerpf(_arm_back.rotation, 0.12 - breath * 0.04, k)
