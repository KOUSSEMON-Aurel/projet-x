class_name Slice02WhitePiece
extends Area2D

## Pièce mathématique calme '−' — Machine à états stricte et unique (zéro demi-crochet orphelin, zéro crochet vide).
## États :
##   - GROUNDED    : au sol sur son socle ; affiche [ ] symétriques UNIQUEMENT si le héros est à portée.
##   - HELD_AIMING : verrouillée au pixel près sur hand_tip_global_pos + dir * 22 px avec SES [ ] centrés dessus.
##   - THROWN      : en vol (zéro crochet [ ], zéro nœud résiduel).
##   - RETURNING   : retombée calme vers le sol (zéro crochet [ ]).

signal piece_grabbed()
signal piece_hit_reaper(world_pos: Vector2)
signal piece_settled(world_pos: Vector2)

enum PieceState {
	GROUNDED,
	HELD_AIMING,
	THROWN,
	RETURNING,
}

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_SOFT_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const THROW_SPEED := 1040.0

const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.78)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_DARK := Color(0.022, 0.028, 0.050, 0.95)

var piece_state: int = PieceState.GROUNDED
var anchor_pos: Vector2 = Vector2(95.0, -28.0)
var velocity_vec: Vector2 = Vector2.ZERO
var audio_ref: Slice02Audio = null

var _carrier: Slice02Hero = null
var _aim_dir: Vector2 = Vector2.RIGHT
var _throw_timer: float = 0.0
var _local_hitstop: float = 0.0
var _spin_angle: float = 0.0
var _show_grab_brackets: bool = false
var _time: float = 0.0

var _halo: Sprite2D
var _trail: Line2D
var _particles: CPUParticles2D
var _trail_pts: PackedVector2Array = PackedVector2Array()

# Buffers pré-alloués pour ImmediateMesh (0 allocation par frame, 1 seul objet CanvasCull)
var _vbatch = VEC_BATCH_SCRIPT.new()
var _pts_thin := PackedVector2Array()
var _col_thin := PackedColorArray()
var _pts_fg := PackedVector2Array()
var _col_fg := PackedColorArray()
var _poly_verts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func _ready() -> void:
	collision_layer = 16
	collision_mask = 4 | 1
	monitoring = true
	monitorable = false
	z_index = 10 # Strictement au-dessus du héros : les deux crochets [ ] restent toujours 100 % lisibles et symétriques !
	_build_nodes()
	body_entered.connect(_on_body_entered)
	reset_to_anchor(anchor_pos)


func _build_nodes() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := CircleShape2D.new()
		sh.radius = 20.0
		cs.shape = sh
		add_child(cs)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_halo = Sprite2D.new()
	_halo.name = "CalmHalo"
	_halo.texture = TEX_SOFT_HALO
	_halo.material = add_mat
	_halo.scale = Vector2(0.62, 0.62)
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	_halo.z_index = -1
	add_child(_halo)

	_trail = Line2D.new()
	_trail.name = "ThrowTrail"
	_trail.width = 2.4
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
	_particles.amount = 14
	_particles.lifetime = 0.40
	_particles.spread = 180.0
	_particles.initial_velocity_min = 60.0
	_particles.initial_velocity_max = 210.0
	_particles.scale_amount_min = 1.8
	_particles.scale_amount_max = 3.8
	_particles.color = Color(0.95, 0.86, 0.65, 0.94)
	add_child(_particles)


func reset_to_anchor(pos: Vector2) -> void:
	anchor_pos = pos
	global_position = pos
	piece_state = PieceState.GROUNDED
	velocity_vec = Vector2.ZERO
	_carrier = null
	_aim_dir = Vector2.RIGHT
	_show_grab_brackets = false
	_spin_angle = 0.0
	_trail.visible = false
	_trail_pts.clear()
	_trail.points = _trail_pts
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	reset_physics_interpolation()
	queue_redraw()


func set_grab_prompt_visible(show_it: bool) -> void:
	var next_val: bool = show_it and (piece_state == PieceState.GROUNDED)
	if next_val != _show_grab_brackets:
		_show_grab_brackets = next_val
		queue_redraw()


func is_pickupable() -> bool:
	return piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING


func grab(carrier: Slice02Hero) -> void:
	_carrier = carrier
	piece_state = PieceState.HELD_AIMING
	velocity_vec = Vector2.ZERO
	_show_grab_brackets = false
	_trail.visible = false
	_trail_pts.clear()
	_trail.points = _trail_pts
	_spin_angle = 0.0
	_halo.modulate = Color(0.95, 0.85, 0.62, 0.42)
	_sync_locked_to_carrier()
	reset_physics_interpolation()
	if audio_ref:
		audio_ref.play_sfx("grab", -4.0, 0.98, 1.04, 0.28, "white")
	piece_grabbed.emit()
	queue_redraw()


func lock_for_showcase(world_pos: Vector2, aim_dir: Vector2) -> void:
	## Verrouillage propre pour planches de contrôle (01_hero_astrolabe_poses.png).
	_carrier = null
	piece_state = PieceState.HELD_AIMING
	_aim_dir = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	_spin_angle = 0.0
	_show_grab_brackets = false
	global_position = world_pos
	reset_physics_interpolation()
	queue_redraw()


func launch(origin: Vector2, dir: Vector2) -> void:
	_carrier = null
	global_position = origin
	var ndir: Vector2 = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	velocity_vec = ndir * THROW_SPEED
	piece_state = PieceState.THROWN
	_show_grab_brackets = false
	_throw_timer = 1.35
	_trail_pts.clear()
	_trail.visible = true
	_halo.modulate = Color(0.96, 0.98, 1.0, 0.56)
	reset_physics_interpolation()
	if audio_ref:
		audio_ref.play_sfx("throw", -3.0, 0.97, 1.04, 0.40, "gold")
	queue_redraw()


func drop_calmly(from_pos: Vector2, impulse_x: float = 0.0) -> void:
	_carrier = null
	global_position = from_pos
	piece_state = PieceState.RETURNING
	_show_grab_brackets = false
	velocity_vec = Vector2(impulse_x, -240.0)
	_trail.visible = false
	_trail_pts.clear()
	_trail.points = _trail_pts
	_halo.modulate = Color(0.88, 0.94, 1.0, 0.28)
	reset_physics_interpolation()
	queue_redraw()


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop = maxf(_local_hitstop, sec)


func _sync_locked_to_carrier() -> void:
	if not is_instance_valid(_carrier):
		return
	_aim_dir = _carrier.aim_direction.normalized() if _carrier.aim_direction.length_squared() > 0.001 else Vector2(float(_carrier.facing), 0.0)
	# VERROUILLAGE STRICT au pixel près devant le point focal doré avant (zéro retard de lerp, zéro crochet vide !)
	global_position = _carrier.get_front_tip_global_position() + _aim_dir * 22.0


func step_simulation(sim_delta: float, _carrier_facing: int, real_delta: float = -1.0) -> void:
	if _local_hitstop > 0.0:
		_local_hitstop = maxf(0.0, _local_hitstop - sim_delta)
		return

	var follow_dt: float = real_delta if real_delta > 0.0 else sim_delta
	_time += follow_dt

	match piece_state:
		PieceState.GROUNDED:
			global_position.y = anchor_pos.y + sin(_time * 2.2) * 2.4
			if absf(_spin_angle) > 0.002:
				_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-10.0 * sim_delta))
				queue_redraw()
			elif _show_grab_brackets:
				queue_redraw()
			return
		PieceState.HELD_AIMING:
			_show_grab_brackets = false
			if is_instance_valid(_carrier) and _carrier.is_aiming_hold:
				_sync_locked_to_carrier()
				_spin_angle = 0.0
			else:
				drop_calmly(global_position, 0.0)
		PieceState.THROWN:
			_show_grab_brackets = false
			_throw_timer -= sim_delta
			global_position += velocity_vec * sim_delta
			_spin_angle += sim_delta * 13.0
			_trail_pts.append(global_position)
			if _trail_pts.size() > 12:
				_trail_pts.remove_at(0)
			_trail.points = _trail_pts
			if _throw_timer <= 0.0 or global_position.y > -18.0:
				global_position.y = minf(global_position.y, -28.0)
				drop_calmly(global_position, signf(velocity_vec.x) * 130.0)
		PieceState.RETURNING:
			_show_grab_brackets = false
			velocity_vec.y = minf(velocity_vec.y + 980.0 * sim_delta, 620.0)
			velocity_vec.x = move_toward(velocity_vec.x, 0.0, 420.0 * sim_delta)
			global_position += velocity_vec * sim_delta
			_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-9.0 * sim_delta))
			if global_position.y >= -28.0:
				global_position.y = -28.0
				anchor_pos = global_position
				velocity_vec = Vector2.ZERO
				piece_state = PieceState.GROUNDED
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
			drop_calmly(hit_pos, -dir.x * 150.0)
	elif body is StaticBody2D:
		drop_calmly(global_position - velocity_vec.normalized() * 14.0, -signf(velocity_vec.x) * 115.0)


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _draw() -> void:
	_pts_thin.clear()
	_col_thin.clear()
	_pts_fg.clear()
	_col_fg.clear()

	var is_held := (piece_state == PieceState.HELD_AIMING)
	var scale_mult: float = 0.72 if is_held else 0.88
	var r: float = 15.5 * scale_mult

	var ca: float = cos(_spin_angle)
	var sa: float = sin(_spin_angle)
	_poly_verts[0] = Vector2(0.0 * ca - (-r) * sa, 0.0 * sa + (-r) * ca)
	_poly_verts[1] = Vector2((r * 0.78) * ca, (r * 0.78) * sa)
	_poly_verts[2] = Vector2(-r * sa, r * ca)
	_poly_verts[3] = Vector2((-r * 0.78) * ca, (-r * 0.78) * sa)
	draw_colored_polygon(_poly_verts, COL_DARK)

	var echo_off := Vector2(-2.2, 1.3)
	for i in range(4):
		var a: Vector2 = _poly_verts[i]
		var b: Vector2 = _poly_verts[(i + 1) % 4]
		_push(_pts_thin, _col_thin, a + echo_off, b + echo_off, COL_SLATE)
		_push(_pts_fg, _col_fg, a.lerp(b, 0.14), a.lerp(b, 0.86), COL_WHITE)

	# Barre '−' centrale
	var bh: float = 5.6 * scale_mult
	var b_l := Vector2(-bh * ca, -bh * sa)
	var b_r := Vector2(bh * ca, bh * sa)
	_push(_pts_fg, _col_fg, b_l, b_r, COL_WHITE)

	# Crochets [ ] strictement régis par la machine à états :
	# 1) GROUNDED à portée : [ ] symétriques verticaux centrés sur le losange
	# 2) HELD_AIMING       : [ ] symétriques orientés sur _aim_dir, verrouillés sur le losange
	# 3) THROWN/RETURNING  : JAMAIS de crochets !
	if piece_state == PieceState.GROUNDED and _show_grab_brackets:
		var bx: float = 21.0 + sin(_time * 4.5) * 1.6
		var by: float = 15.0
		var bc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.94)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var p0 := Vector2(side * (bx - 4.8), -by)
			var p1 := Vector2(side * bx, -by)
			var p2 := Vector2(side * bx, by)
			var p3 := Vector2(side * (bx - 4.8), by)
			_push(_pts_fg, _col_fg, p0, p1, COL_DARK)
			_push(_pts_fg, _col_fg, p1, p2, COL_DARK)
			_push(_pts_fg, _col_fg, p2, p3, COL_DARK)
			_push(_pts_thin, _col_thin, p0, p1, bc)
			_push(_pts_thin, _col_thin, p1, p2, bc)
			_push(_pts_thin, _col_thin, p2, p3, bc)
	elif is_held:
		var dir: Vector2 = _aim_dir.normalized()
		var perp: Vector2 = dir.orthogonal()
		var bc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.94)
		for side_v in [-1.0, 1.0]:
			var side: float = float(side_v)
			var edge: Vector2 = dir * (side * 14.5)
			var p0: Vector2 = edge - dir * (side * 4.2) - perp * 11.5
			var p1: Vector2 = edge - perp * 11.5
			var p2: Vector2 = edge + perp * 11.5
			var p3: Vector2 = edge - dir * (side * 4.2) + perp * 11.5
			_push(_pts_thin, _col_thin, p0, p1, bc)
			_push(_pts_thin, _col_thin, p1, p2, bc)
			_push(_pts_thin, _col_thin, p2, p3, bc)

	_vbatch.begin()
	_vbatch.add_lines(_pts_fg, _col_fg, 2.20)
	_vbatch.add_lines(_pts_thin, _col_thin, 1.45)
	_vbatch.end_and_draw(self)
