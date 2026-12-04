class_name ArenaJuice
extends Node

## Gestionnaire central du game feel (Patch 1.5b) :
## - Hitstop calibré en TEMPS RÉEL (wall-clock usec, indépendant de Engine.time_scale !)
## - Micro-vibration sur cible + trauma camera shake directionnel + lookahead borné à l'arène
## - Shader shockwave plein écran, flash blanc 2 frames lambda-safe (lié au nœud cible) et GPUParticles2D.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const TEX_CHALK_SHARD: Texture2D = preload("res://assets/sprites/vfx/particle_chalk_shard.png")
const TEX_INK_DROP: Texture2D = preload("res://assets/sprites/vfx/particle_ink_drop.png")
const TEX_SPARK_GOLD: Texture2D = preload("res://assets/sprites/vfx/particle_spark_gold.png")

var camera: Camera2D
var shockwave_rect: ColorRect
var bg_rect: ColorRect
var audio: MathAudioEngine

var _trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _hitstop_timer: float = 0.0
var _last_wall_usec: int = 0
var _shake_target: Node2D = null
var _shake_target_base_pos: Vector2 = Vector2.ZERO
var _shockwave_tween: Tween = null
var _impact_strength: float = 0.0
var _focus_target: float = 0.0
var _focus_current: float = 0.0
var _lookahead_offset: Vector2 = Vector2.ZERO
var room_size: Vector2 = Vector2(1600.0, 760.0)


func set_room_bounds(sz: Vector2) -> void:
	room_size = Vector2(maxf(1280.0, sz.x), maxf(720.0, sz.y))
	_lookahead_offset = Vector2.ZERO
	if is_instance_valid(camera):
		camera.offset = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	clear_hitstop()
	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	_shockwave_tween = null


func setup(cam: Camera2D, shock_rect: ColorRect, bg: ColorRect, audio_engine: MathAudioEngine) -> void:
	camera = cam
	shockwave_rect = shock_rect
	bg_rect = bg
	audio = audio_engine


func is_hitstop_active() -> bool:
	return _hitstop_timer > 0.0


func clear_hitstop() -> void:
	_hitstop_timer = 0.0
	Engine.time_scale = 1.0
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_shake_target = null


func _process(delta: float) -> void:
	# Temps réel wall-clock (insensible à Engine.time_scale = 0.03 -> 36 ms = exactement 36 ms !)
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_wall_usec) * 0.000001, 0.0, 0.1)
	_last_wall_usec = now_usec

	if get_tree().paused:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= real_delta
		if is_instance_valid(_shake_target):
			_shake_target.position = _shake_target_base_pos + Vector2(
				randf_range(-3.0, 3.0),
				randf_range(-2.4, 2.4)
			)
		if _hitstop_timer <= 0.0:
			clear_hitstop()

	# Trauma directional camera shake (calibré sur real_delta pour rester nerveux)
	if is_instance_valid(camera):
		if _trauma > 0.001:
			_trauma = maxf(0.0, _trauma - real_delta * 2.6)
			var sq: float = _trauma * _trauma
			var jitter := Vector2(
				randf_range(-1.0, 1.0) * 14.0 * sq,
				randf_range(-1.0, 1.0) * 14.0 * sq
			)
			var kick: Vector2 = _shake_dir * (11.0 * sq)
			var raw_off: Vector2 = _lookahead_offset + jitter + kick
			if room_size.x <= 1360.0:
				raw_off.x = jitter.x * 0.45
			else:
				var min_cam_x: float = 720.0
				var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
				if camera.global_position.x < min_cam_x:
					raw_off.x = maxf(0.0, raw_off.x)
				elif camera.global_position.x > max_cam_x:
					raw_off.x = minf(0.0, raw_off.x)
			camera.offset = raw_off
		else:
			camera.offset = camera.offset.lerp(_lookahead_offset, minf(1.0, delta * 10.0))

	_focus_current = lerpf(_focus_current, _focus_target, minf(1.0, real_delta * 2.2))
	_impact_strength = maxf(0.0, _impact_strength - real_delta * 1.9)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("focus_amount", _focus_current)
		mat.set_shader_parameter("impact_strength", _impact_strength)
		mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)


func update_hero_tracking(hero_world_pos: Vector2, look_dir_x: float, delta: float) -> void:
	var raw_look_x: float = 0.0
	if room_size.x > 1360.0:
		raw_look_x = look_dir_x * 42.0
		var min_cam_x: float = 720.0
		var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
		if hero_world_pos.x < min_cam_x:
			raw_look_x = maxf(0.0, raw_look_x)
		elif hero_world_pos.x > max_cam_x:
			raw_look_x = minf(0.0, raw_look_x)
	var target_look := Vector2(raw_look_x, -12.0 if room_size.y > 740.0 else 0.0)
	_lookahead_offset = _lookahead_offset.lerp(target_look, minf(1.0, delta * 4.5))
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("hero_uv", Vector2(
			clampf(hero_world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(hero_world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func set_combat_focus(active: bool) -> void:
	_focus_target = 1.0 if active else 0.0


func trigger_hitstop(duration_sec: float, target_visual: Node2D = null) -> void:
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_hitstop_timer = maxf(_hitstop_timer, duration_sec)
	Engine.time_scale = 0.03
	if is_instance_valid(target_visual):
		_shake_target = target_visual
		_shake_target_base_pos = target_visual.position


func add_camera_shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if direction.length_squared() > 0.01:
		_shake_dir = direction.normalized()
	else:
		_shake_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()


func pulse_impact_grid(world_pos: Vector2, strength: float = 1.0) -> void:
	_impact_strength = clampf(maxf(_impact_strength, strength), 0.0, 1.0)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("impact_uv", Vector2(
			clampf(world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func trigger_shockwave(world_pos: Vector2, max_radius: float = 0.42, force: float = 0.055,
		duration: float = 0.36, tint: Color = DomainRegistry.COLOR_CHALK) -> void:
	pulse_impact_grid(world_pos, 1.0)
	if not is_instance_valid(shockwave_rect) or not (shockwave_rect.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = shockwave_rect.material as ShaderMaterial
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var screen_pos: Vector2 = vp.get_canvas_transform() * world_pos
	var vp_size: Vector2 = vp.get_visible_rect().size
	var uv_center := Vector2(
		clampf(screen_pos.x / maxf(1.0, vp_size.x), 0.05, 0.95),
		clampf(screen_pos.y / maxf(1.0, vp_size.y), 0.05, 0.95)
	)
	mat.set_shader_parameter("center", uv_center)
	mat.set_shader_parameter("ring_tint", tint)
	mat.set_shader_parameter("radius", 0.01)
	mat.set_shader_parameter("force", force)
	shockwave_rect.visible = true

	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	# Bind tween directly to shockwave_rect + use WeakRef (zero freed-lambda errors!)
	var weak_rect: WeakRef = weakref(shockwave_rect)
	_shockwave_tween = shockwave_rect.create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void:
		mat.set_shader_parameter("radius", r)
	, 0.01, max_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(f: float) -> void:
		mat.set_shader_parameter("force", f)
	, force, 0.0, duration).set_ease(Tween.EASE_IN)
	_shockwave_tween.chain().tween_callback(func() -> void:
		var sr: Variant = weak_rect.get_ref()
		if sr is CanvasItem:
			(sr as CanvasItem).visible = false
	)


static func ensure_flash_material(canvas_item: CanvasItem) -> ShaderMaterial:
	if canvas_item.material is ShaderMaterial:
		var existing: ShaderMaterial = canvas_item.material as ShaderMaterial
		if existing.shader == HIT_FLASH_SHADER:
			return existing
	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_amount", 0.0)
	canvas_item.material = mat
	return mat


func flash_node(canvas_item: CanvasItem, color: Color = DomainRegistry.COLOR_CHALK, duration: float = 0.065) -> void:
	if not is_instance_valid(canvas_item) or not canvas_item.is_inside_tree():
		return
	var mat: ShaderMaterial = ensure_flash_material(canvas_item)
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash_amount", 1.0)
	# Tween lié directement au canvas_item (s'autodétruit si la cible meurt -> ZÉRO Lambda capture freed!)
	var tw := canvas_item.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(mat, "shader_parameter/flash_amount", 0.0, 0.01)


func spawn_particles(parent: Node, world_pos: Vector2, kind: String, direction: Vector2 = Vector2.UP, count: int = 12) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := GPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.z_index = 25

	var mat := ParticleProcessMaterial.new()
	var dir_n: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.UP
	mat.direction = Vector3(dir_n.x, dir_n.y, 0.0)

	match kind:
		"chalk":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.38
			mat.spread = 48.0
			mat.initial_velocity_min = 160.0
			mat.initial_velocity_max = 420.0
			mat.gravity = Vector3(0.0, 680.0, 0.0)
			mat.scale_min = 0.14
			mat.scale_max = 0.28
			mat.color = Color(1.12, 1.15, 1.20, 1.0)
		"gold":
			p.texture = TEX_SPARK_GOLD
			p.lifetime = 0.48
			mat.spread = 180.0
			mat.initial_velocity_min = 90.0
			mat.initial_velocity_max = 320.0
			mat.gravity = Vector3(0.0, 120.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.34
			mat.color = Color(1.06, 0.95, 0.68, 1.0)
		"dust":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.28
			mat.spread = 75.0
			mat.initial_velocity_min = 50.0
			mat.initial_velocity_max = 150.0
			mat.gravity = Vector3(0.0, 260.0, 0.0)
			mat.scale_min = 0.09
			mat.scale_max = 0.17
			mat.color = Color(0.85, 0.89, 0.96, 0.65)
		_:
			p.texture = TEX_INK_DROP
			p.lifetime = 0.44
			mat.spread = 60.0
			mat.initial_velocity_min = 120.0
			mat.initial_velocity_max = 310.0
			mat.gravity = Vector3(0.0, 760.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.30
			mat.color = Color(0.95, 0.97, 1.0, 0.95)

	p.process_material = mat
	parent.add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(p.lifetime + 0.25)
	tw.tween_callback(p.queue_free)
