class_name Slice02WhitePiece
extends Area2D

## Pièce mathématique calme '−' (famille visuelle vectorielle-optique Astrolabe).
## - Losange blanc brisé + écho bleu-ardoise #5C7394 + barre '−' lumineuse à points dorés.
## - Crochets symétriques [ ] strictement conditionnés (bug du demi-crochet bloqué définitivement corrigé).
## - En Aim_Hold, flotte proprement juste devant le point focal doré avant du héros.

signal piece_grabbed()
signal piece_hit_reaper(world_pos: Vector2)
signal piece_settled(world_pos: Vector2)

enum PieceState {
	SEATED,
	HELD,
	THROWN,
	DROPPED,
}

const TEX_SOFT_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const THROW_SPEED := 1020.0

const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.78)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.96)
const COL_DARK := Color(0.024, 0.031, 0.055, 0.94)

var piece_state: int = PieceState.SEATED
var anchor_pos: Vector2 = Vector2(90.0, -34.0)
var velocity_vec: Vector2 = Vector2.ZERO
var audio_ref: Slice02Audio = null

var _carrier: Slice02Hero = null
var _throw_timer: float = 0.0
var _local_hitstop: float = 0.0
var _spin_angle: float = 0.0
var _show_grab_brackets: bool = false
var _time: float = 0.0

var _halo: Sprite2D
var _trail: Line2D
var _particles: CPUParticles2D
var _trail_pts: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	collision_layer = 16
	collision_mask = 4 | 1
	monitoring = true
	monitorable = false
	z_index = 4
	_build_nodes()
	body_entered.connect(_on_body_entered)
	reset_to_anchor(anchor_pos)


func _build_nodes() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := CircleShape2D.new()
		sh.radius = 22.0
		cs.shape = sh
		add_child(cs)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_halo = Sprite2D.new()
	_halo.name = "CalmHalo"
	_halo.texture = TEX_SOFT_HALO
	_halo.material = add_mat
	_halo.scale = Vector2(0.76, 0.76)
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	_halo.z_index = -1
	add_child(_halo)

	_trail = Line2D.new()
	_trail.name = "ThrowTrail"
	_trail.width = 2.6
	_trail.default_color = Color(0.95, 0.97, 1.0, 0.72)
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
	_particles.initial_velocity_min = 65.0
	_particles.initial_velocity_max = 225.0
	_particles.scale_amount_min = 2.0
	_particles.scale_amount_max = 4.2
	_particles.color = Color(0.95, 0.86, 0.65, 0.94)
	add_child(_particles)


func reset_to_anchor(pos: Vector2) -> void:
	anchor_pos = pos
	global_position = pos
	piece_state = PieceState.SEATED
	velocity_vec = Vector2.ZERO
	_carrier = null
	_show_grab_brackets = false
	_spin_angle = 0.0
	_trail.visible = false
	_trail_pts.clear()
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	reset_physics_interpolation()
	queue_redraw()


func set_grab_prompt_visible(show_it: bool) -> void:
	var next_val: bool = show_it and (piece_state == PieceState.SEATED or piece_state == PieceState.DROPPED)
	if next_val != _show_grab_brackets:
		_show_grab_brackets = next_val
		queue_redraw()


func is_pickupable() -> bool:
	return piece_state == PieceState.SEATED or piece_state == PieceState.DROPPED


func grab(carrier: Slice02Hero) -> void:
	_carrier = carrier
	piece_state = PieceState.HELD
	velocity_vec = Vector2.ZERO
	_show_grab_brackets = false
	_trail.visible = false
	_trail_pts.clear()
	_halo.modulate = Color(0.95, 0.85, 0.62, 0.40)
	if audio_ref:
		audio_ref.play_sfx("grab", -4.0, 0.98, 1.04, 0.30, "white")
	piece_grabbed.emit()
	queue_redraw()


func launch(origin: Vector2, dir: Vector2) -> void:
	_carrier = null
	global_position = origin
	var ndir: Vector2 = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	velocity_vec = ndir * THROW_SPEED
	piece_state = PieceState.THROWN
	_show_grab_brackets = false
	_throw_timer = 1.4
	_trail_pts.clear()
	_trail.visible = true
	_halo.modulate = Color(0.96, 0.98, 1.0, 0.56)
	reset_physics_interpolation()
	if audio_ref:
		audio_ref.play_sfx("throw", -3.0, 0.97, 1.04, 0.44, "gold")
	queue_redraw()


func drop_calmly(from_pos: Vector2, impulse_x: float = 0.0) -> void:
	_carrier = null
	global_position = from_pos
	piece_state = PieceState.DROPPED
	_show_grab_brackets = false
	velocity_vec = Vector2(impulse_x, -260.0)
	_trail.visible = false
	_trail_pts.clear()
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	reset_physics_interpolation()
	queue_redraw()


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop = maxf(_local_hitstop, sec)


func step_simulation(sim_delta: float, carrier_facing: int, real_delta: float = -1.0) -> void:
	if _local_hitstop > 0.0:
		_local_hitstop = maxf(0.0, _local_hitstop - sim_delta)
		return

	var follow_dt: float = real_delta if real_delta > 0.0 else sim_delta
	_time += follow_dt

	match piece_state:
		PieceState.SEATED:
			global_position.y = anchor_pos.y + sin(_time * 2.2) * 3.0
			_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-10.0 * sim_delta))
		PieceState.HELD:
			_show_grab_brackets = false
			if is_instance_valid(_carrier):
				if _carrier.is_aiming_hold:
					# Flotte proprement directement devant le point focal doré avant du héros !
					var target_aim: Vector2 = _carrier.get_front_tip_global_position() + _carrier.aim_direction * 28.0
					global_position = global_position.lerp(target_aim, 1.0 - exp(-36.0 * follow_dt))
					_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-18.0 * follow_dt))
				else:
					var shoulder: Vector2 = _carrier.global_position + Vector2(-float(carrier_facing) * 32.0, -96.0 + sin(_time * 4.0) * 3.5)
					global_position = global_position.lerp(shoulder, 1.0 - exp(-22.0 * follow_dt))
					_spin_angle = sin(_time * 2.8) * 0.12
		PieceState.THROWN:
			_show_grab_brackets = false
			_throw_timer -= sim_delta
			global_position += velocity_vec * sim_delta
			_spin_angle += sim_delta * 13.0
			_trail_pts.append(global_position)
			if _trail_pts.size() > 14:
				_trail_pts.remove_at(0)
			_trail.points = _trail_pts
			if _throw_timer <= 0.0 or global_position.y > -20.0:
				global_position.y = minf(global_position.y, -34.0)
				drop_calmly(global_position, signf(velocity_vec.x) * 140.0)
		PieceState.DROPPED:
			velocity_vec.y = minf(velocity_vec.y + 980.0 * sim_delta, 620.0)
			velocity_vec.x = move_toward(velocity_vec.x, 0.0, 420.0 * sim_delta)
			global_position += velocity_vec * sim_delta
			_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-9.0 * sim_delta))
			if global_position.y >= -34.0:
				global_position.y = -34.0
				anchor_pos = global_position
				velocity_vec = Vector2.ZERO
				piece_state = PieceState.SEATED
				piece_settled.emit(global_position)

	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if piece_state != PieceState.THROWN:
		return
	if body is Slice02CircleReaper:
		var reaper := body as Slice02CircleReaper
		if reaper.is_alive():
			var hit_pos := global_position
			var dir := velocity_vec.normalized()
			reaper.apply_minus_reversal(dir, hit_pos)
			_particles.restart()
			_particles.emitting = true
			piece_hit_reaper.emit(hit_pos)
			drop_calmly(hit_pos, -dir.x * 165.0)
	elif body is StaticBody2D:
		drop_calmly(global_position - velocity_vec.normalized() * 14.0, -signf(velocity_vec.x) * 120.0)


func _draw() -> void:
	var scale_mult: float = 0.76 if piece_state == PieceState.HELD else 1.0
	var r: float = 17.5 * scale_mult

	# Losange intérieur sombre + écho bleu-ardoise + arêtes blanches brisées (style Astrolabe)
	var verts := PackedVector2Array([
		Vector2(0.0, -r).rotated(_spin_angle),
		Vector2(r * 0.78, 0.0).rotated(_spin_angle),
		Vector2(0.0, r).rotated(_spin_angle),
		Vector2(-r * 0.78, 0.0).rotated(_spin_angle),
	])
	draw_colored_polygon(verts, COL_DARK)

	var echo_off := Vector2(-2.6, 1.6)
	for i in range(4):
		var a: Vector2 = verts[i]
		var b: Vector2 = verts[(i + 1) % 4]
		draw_line(a + echo_off, b + echo_off, COL_SLATE, 1.35, true)
		# Arête principale brisée (léger vide près des sommets)
		var p0: Vector2 = a.lerp(b, 0.12)
		var p1: Vector2 = a.lerp(b, 0.88)
		draw_line(p0, p1, COL_WHITE, 2.0, true)
		# Micro-point doré aux 4 sommets du losange
		draw_circle(a, 1.6 * scale_mult, COL_GOLD)

	# Signe '−' blanc lumineux central terminé par deux micro-points dorés
	var bar_half: float = 6.5 * scale_mult
	var b_l := Vector2(-bar_half, 0.0).rotated(_spin_angle)
	var b_r := Vector2(bar_half, 0.0).rotated(_spin_angle)
	draw_line(b_l, b_r, COL_WHITE, 2.4 * scale_mult, true)
	draw_circle(b_l, 1.6 * scale_mult, COL_GOLD)
	draw_circle(b_r, 1.6 * scale_mult, COL_GOLD)

	# Crochets symétriques [ ] UNIQUEMENT quand au sol & saisissable (zéro demi-crochet bloqué !)
	if _show_grab_brackets and (piece_state == PieceState.SEATED or piece_state == PieceState.DROPPED):
		var breathe: float = sin(_time * 4.5) * 2.2
		var bx: float = 25.0 + breathe
		var by: float = 18.0
		var b_col := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.86)
		for side in [-1.0, 1.0]:
			var pts := PackedVector2Array([
				Vector2(side * (bx - 6.0), -by),
				Vector2(side * bx, -by),
				Vector2(side * bx, by),
				Vector2(side * (bx - 6.0), by),
			])
			draw_polyline(pts, b_col, 1.55, true)
