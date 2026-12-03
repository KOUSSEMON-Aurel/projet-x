class_name ArenaJuice
extends Node

## Gestionnaire central du game feel : hitstop avec micro-vibration, trauma camera shake directionnel,
## shader shockwave plein écran, flash blanc 2 frames sur cible et éclats GPUParticles2D.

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
var _shake_target: Node2D = null
var _shake_target_base_pos: Vector2 = Vector2.ZERO
var _shockwave_tween: Tween = null
var _impact_strength: float = 0.0
var _focus_target: float = 0.0
var _focus_current: float = 0.0
var _lookahead_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(cam: Camera2D, shock_rect: ColorRect, bg: ColorRect, audio_engine: MathAudioEngine) -> void:
	camera = cam
	shockwave_rect = shock_rect
	bg_rect = bg
	audio = audio_engine


func _process(delta: float) -> void:
	# Hitstop réel (Engine.time_scale = 0.02 pendant 35-120ms) + micro-vibration cible
	if _hitstop_timer > 0.0:
		_hitstop_timer -= delta
		if is_instance_valid(_shake_target):
			_shake_target.position = _shake_target_base_pos + Vector2(
				randf_range(-3.2, 3.2),
				randf_range(-2.6, 2.6)
			)
		if _hitstop_timer <= 0.0:
			Engine.time_scale = 1.0
			if is_instance_valid(_shake_target):
				_shake_target.position = _shake_target_base_pos
			_shake_target = null

	# Trauma directional camera shake
	if is_instance_valid(camera):
		if _trauma > 0.001:
			_trauma = maxf(0.0, _trauma - delta * 2.4)
			var sq: float = _trauma * _trauma
			var jitter := Vector2(
				randf_range(-1.0, 1.0) * 14.0 * sq,
				randf_range(-1.0, 1.0) * 14.0 * sq
			)
			var kick: Vector2 = _shake_dir * (11.0 * sq)
			var raw_off: Vector2 = _lookahead_offset + jitter + kick
			if camera.global_position.x < 740.0:
				raw_off.x = maxf(0.0, raw_off.x)
			elif camera.global_position.x > 860.0:
				raw_off.x = minf(0.0, raw_off.x)
			camera.offset = raw_off
		else:
			camera.offset = camera.offset.lerp(_lookahead_offset, minf(1.0, delta * 10.0))

	# Smooth background focus transition + impact grid ripple decay
	_focus_current = lerpf(_focus_current, _focus_target, minf(1.0, delta * 2.2))
	_impact_strength = maxf(0.0, _impact_strength - delta * 1.9)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("focus_amount", _focus_current)
		mat.set_shader_parameter("impact_strength", _impact_strength)
		mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)


func update_hero_tracking(hero_world_pos: Vector2, look_dir_x: float, delta: float) -> void:
	var raw_look_x: float = look_dir_x * 42.0
	# Ne jamais laisser le lookahead/shake tirer la caméra hors des murs d'arène (x=64..1536)
	if hero_world_pos.x < 740.0:
		raw_look_x = maxf(0.0, raw_look_x)
	elif hero_world_pos.x > 860.0:
		raw_look_x = minf(0.0, raw_look_x)
	var target_look := Vector2(raw_look_x, -14.0)
	_lookahead_offset = _lookahead_offset.lerp(target_look, minf(1.0, delta * 4.5))
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("hero_uv", Vector2(
			clampf(hero_world_pos.x / 1600.0, 0.0, 1.0),
			clampf(hero_world_pos.y / 760.0, 0.0, 1.0)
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
			clampf(world_pos.x / 1600.0, 0.0, 1.0),
			clampf(world_pos.y / 760.0, 0.0, 1.0)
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
	_shockwave_tween = create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void:
		mat.set_shader_parameter("radius", r)
	, 0.01, max_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(f: float) -> void:
		mat.set_shader_parameter("force", f)
	, force, 0.0, duration).set_ease(Tween.EASE_IN)
	_shockwave_tween.chain().tween_callback(func() -> void:
		shockwave_rect.visible = false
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
	if not is_instance_valid(canvas_item):
		return
	var mat: ShaderMaterial = ensure_flash_material(canvas_item)
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash_amount", 1.0)
	var tw := create_tween()
	tw.tween_interval(duration)
	tw.tween_callback(func() -> void:
		if is_instance_valid(canvas_item) and canvas_item.material is ShaderMaterial:
			(canvas_item.material as ShaderMaterial).set_shader_parameter("flash_amount", 0.0)
	)


func spawn_particles(parent: Node, world_pos: Vector2, kind: String, direction: Vector2 = Vector2.UP, count: int = 12) -> void:
	if not is_instance_valid(parent):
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
			mat.color = Color(1.15, 1.18, 1.25, 1.0)
		"gold":
			p.texture = TEX_SPARK_GOLD
			p.lifetime = 0.48
			mat.spread = 180.0
			mat.initial_velocity_min = 90.0
			mat.initial_velocity_max = 320.0
			mat.gravity = Vector3(0.0, 120.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.34
			mat.color = Color(1.25, 1.08, 0.65, 1.0)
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
			# Organic ink drops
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
