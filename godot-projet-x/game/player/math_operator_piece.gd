class_name MathOperatorPiece
extends Node2D

## Opérateur mathématique manipulable unifié : 'minus' (−), 'plus' (+), 'mul2' (×2), 'div2' (÷2), 'equal' (=).
## Machine à états stricte (GROUNDED, HELD_AIMING, THROWN, RETURNING) — zéro demi-crochet orphelin, zéro crochet vide.

enum PieceState {
	GROUNDED,
	HELD_AIMING,
	THROWN,
	RETURNING,
}

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const THROW_SPEED := 1040.0

const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.78)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_ANA := Color(0.431, 0.839, 0.659, 0.98)
const COL_TRI := Color(0.431, 0.776, 0.902, 0.98)
const COL_DARK := Color(0.016, 0.022, 0.042, 0.96)

var id: String = ""
var kind: String = "minus" # minus, plus, mul2, div2, equal
var k_plane: int = 0
var piece_state: int = PieceState.GROUNDED
var home_anchor: Vector2 = Vector2.ZERO
var anchor_pos: Vector2 = Vector2.ZERO
var velocity_vec: Vector2 = Vector2.ZERO

var _carrier: Node2D = null
var _aim_dir: Vector2 = Vector2.RIGHT
var _throw_timer: float = 0.0
var _away_timer: float = 0.0
var _spin_angle: float = 0.0
var _show_grab_brackets: bool = false
var _time: float = 0.0
var _trail_pts := PackedVector2Array()

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _pts_thin := PackedVector2Array()
var _col_thin := PackedColorArray()
var _pts_fg := PackedVector2Array()
var _col_fg := PackedColorArray()
var _poly := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])


func setup(pid: String, pkind: String, pos: Vector2, pk: int) -> void:
	id = pid
	kind = pkind
	k_plane = pk
	home_anchor = pos
	anchor_pos = pos
	z_index = 11
	reset_to_home()


func get_symbol() -> String:
	match kind:
		"minus": return "−"
		"plus": return "+"
		"mul2": return "×2"
		"div2": return "÷2"
		"equal": return "="
		_: return "−"


func get_accent() -> Color:
	match kind:
		"minus": return COL_WHITE
		"mul2": return COL_GOLD
		"div2": return COL_TRI
		"equal": return COL_GOLD
		"plus": return COL_ANA
		_: return COL_WHITE


func reset_to_home() -> void:
	anchor_pos = home_anchor
	global_position = home_anchor
	piece_state = PieceState.GROUNDED
	velocity_vec = Vector2.ZERO
	_carrier = null
	_aim_dir = Vector2.RIGHT
	_show_grab_brackets = false
	_spin_angle = 0.0
	_away_timer = 0.0
	_trail_pts.clear()
	reset_physics_interpolation()
	queue_redraw()


func is_pickupable() -> bool:
	return piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING


func set_grab_prompt_visible(show_it: bool) -> void:
	var nxt: bool = show_it and (piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING)
	if nxt != _show_grab_brackets:
		_show_grab_brackets = nxt
		queue_redraw()


func grab(carrier: Node2D, aim_dir: Vector2) -> void:
	_carrier = carrier
	piece_state = PieceState.HELD_AIMING
	velocity_vec = Vector2.ZERO
	_show_grab_brackets = false
	_spin_angle = 0.0
	_away_timer = 0.0
	_trail_pts.clear()
	sync_locked(aim_dir)
	reset_physics_interpolation()
	queue_redraw()


func sync_locked(aim_dir: Vector2) -> void:
	_aim_dir = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else Vector2.RIGHT
	if is_instance_valid(_carrier) and _carrier.has_method("get_front_tip_global_position"):
		global_position = (_carrier.call("get_front_tip_global_position") as Vector2) + _aim_dir * 22.0


func launch(origin: Vector2, dir: Vector2, pk: int) -> void:
	_carrier = null
	k_plane = pk
	global_position = origin
	var nd: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	velocity_vec = nd * THROW_SPEED
	piece_state = PieceState.THROWN
	_show_grab_brackets = false
	_throw_timer = 1.25
	_away_timer = 0.0
	_trail_pts.clear()
	_trail_pts.append(origin)
	reset_physics_interpolation()
	queue_redraw()


func bounce_or_drop(from_pos: Vector2, impulse_x: float = 0.0) -> void:
	_carrier = null
	global_position = from_pos
	piece_state = PieceState.RETURNING
	_show_grab_brackets = false
	velocity_vec = Vector2(impulse_x, -210.0)
	_trail_pts.clear()
	queue_redraw()


func step_simulation(sim_delta: float, real_delta: float, hero_k: int, geo: AtlasGeometry) -> void:
	_time += real_delta
	var same_k: bool = (k_plane == hero_k) or (piece_state == PieceState.HELD_AIMING)
	modulate.a = 1.0 if same_k else 0.34

	match piece_state:
		PieceState.GROUNDED:
			global_position.y = anchor_pos.y + sin(_time * 2.3 + home_anchor.x * 0.01) * 2.4
			if absf(_spin_angle) > 0.002:
				_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-10.0 * real_delta))
				queue_redraw()
			elif _show_grab_brackets:
				queue_redraw()
			if anchor_pos.distance_squared_to(home_anchor) > 400.0:
				_away_timer += sim_delta
				if _away_timer >= 8.0:
					reset_to_home()
		PieceState.HELD_AIMING:
			_show_grab_brackets = false
			_spin_angle = 0.0
			queue_redraw()
		PieceState.THROWN:
			_show_grab_brackets = false
			_throw_timer -= sim_delta
			global_position += velocity_vec * sim_delta
			_spin_angle += sim_delta * 12.5
			_trail_pts.append(global_position)
			if _trail_pts.size() > 10:
				_trail_pts.remove_at(0)
			if _throw_timer <= 0.0:
				bounce_or_drop(global_position, signf(velocity_vec.x) * 110.0)
			queue_redraw()
		PieceState.RETURNING:
			_show_grab_brackets = false
			velocity_vec.y = minf(velocity_vec.y + 820.0 * sim_delta, 560.0)
			velocity_vec.x = move_toward(velocity_vec.x, 0.0, 380.0 * sim_delta)
			var prev_y: float = global_position.y
			global_position += velocity_vec * sim_delta
			_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-9.0 * sim_delta))
			# Retombe vers son foyer home_anchor ou sur une surface proche
			var settled := false
			if velocity_vec.y > 0.0 and geo != null:
				if geo.query_curve_ground(global_position + Vector2(0, 26), prev_y + 26, k_plane, 22.0):
					anchor_pos = geo.q_pos + Vector2(0, -28)
					settled = true
				else:
					var snapped := geo.snap_vector_arrival(global_position + Vector2(0, 26), k_plane, 16.0)
					if absf(snapped.y - (global_position.y + 26.0)) <= 16.0 and snapped != global_position + Vector2(0, 26):
						anchor_pos = snapped + Vector2(0, -28)
						settled = true
			if not settled and global_position.distance_to(home_anchor) > 950.0:
				reset_to_home()
				return
			if not settled and global_position.y > home_anchor.y + 380.0:
				reset_to_home()
				return
			if settled:
				global_position = anchor_pos
				velocity_vec = Vector2.ZERO
				piece_state = PieceState.GROUNDED
				_away_timer = 0.0
			queue_redraw()


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _draw_glyph(scale_m: float, ca: float, sa: float, col: Color) -> void:
	var rot := func(v: Vector2) -> Vector2:
		return Vector2((v.x * ca - v.y * sa) * scale_m, (v.x * sa + v.y * ca) * scale_m)
	match kind:
		"minus":
			_push(_pts_fg, _col_fg, rot.call(Vector2(-6.0, 0)), rot.call(Vector2(6.0, 0)), col)
		"plus":
			_push(_pts_fg, _col_fg, rot.call(Vector2(-5.5, 0)), rot.call(Vector2(5.5, 0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(0, -5.5)), rot.call(Vector2(0, 5.5)), col)
		"equal":
			_push(_pts_fg, _col_fg, rot.call(Vector2(-5.8, -2.6)), rot.call(Vector2(5.8, -2.6)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(-5.8, 2.6)), rot.call(Vector2(5.8, 2.6)), col)
		"mul2":
			# '×' à gauche + '2' à droite
			_push(_pts_fg, _col_fg, rot.call(Vector2(-6.8, -3.2)), rot.call(Vector2(-1.6, 3.2)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(-6.8, 3.2)), rot.call(Vector2(-1.6, -3.2)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, -3.4)), rot.call(Vector2(6.2, -3.4)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(6.2, -3.4)), rot.call(Vector2(6.2, 0.0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(6.2, 0.0)), rot.call(Vector2(1.2, 0.0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, 0.0)), rot.call(Vector2(1.2, 3.4)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, 3.4)), rot.call(Vector2(6.2, 3.4)), col)
		"div2":
			# '÷' barre + 2 points + '2'
			_push(_pts_fg, _col_fg, rot.call(Vector2(-7.0, 0.0)), rot.call(Vector2(-1.4, 0.0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(-4.2, -3.6)), rot.call(Vector2(-4.2, -2.4)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(-4.2, 2.4)), rot.call(Vector2(-4.2, 3.6)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, -3.4)), rot.call(Vector2(6.2, -3.4)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(6.2, -3.4)), rot.call(Vector2(6.2, 0.0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(6.2, 0.0)), rot.call(Vector2(1.2, 0.0)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, 0.0)), rot.call(Vector2(1.2, 3.4)), col)
			_push(_pts_fg, _col_fg, rot.call(Vector2(1.2, 3.4)), rot.call(Vector2(6.2, 3.4)), col)


func _draw() -> void:
	_pts_thin.clear()
	_col_thin.clear()
	_pts_fg.clear()
	_col_fg.clear()

	# Traînée en vol
	if piece_state == PieceState.THROWN and _trail_pts.size() >= 2:
		var acc := get_accent()
		for i in range(_trail_pts.size() - 1):
			var u: float = float(i + 1) / float(_trail_pts.size())
			_push(_pts_thin, _col_thin, _trail_pts[i] - global_position, _trail_pts[i + 1] - global_position, Color(acc.r, acc.g, acc.b, u * 0.72))

	var is_held := (piece_state == PieceState.HELD_AIMING)
	var sm: float = 0.78 if is_held else 0.94
	var r: float = 16.5 * sm
	var ca: float = cos(_spin_angle)
	var sa: float = sin(_spin_angle)
	_poly[0] = Vector2(r * sa, -r * ca)
	_poly[1] = Vector2(r * 0.84 * ca, r * 0.84 * sa)
	_poly[2] = Vector2(-r * sa, r * ca)
	_poly[3] = Vector2(-r * 0.84 * ca, -r * 0.84 * sa)
	draw_colored_polygon(_poly, COL_DARK)

	var acc_c := get_accent()
	var echo_off := Vector2(-2.0, 1.3)
	for i in range(4):
		var a: Vector2 = _poly[i]
		var b: Vector2 = _poly[(i + 1) % 4]
		_push(_pts_thin, _col_thin, a + echo_off, b + echo_off, COL_SLATE)
		_push(_pts_fg, _col_fg, a.lerp(b, 0.14), a.lerp(b, 0.86), acc_c)

	_draw_glyph(sm, ca, sa, COL_WHITE)

	if _show_grab_brackets and piece_state != PieceState.THROWN:
		var bx: float = 22.0 + sin(_time * 4.5) * 1.6
		var by: float = 15.5
		for sv in [-1.0, 1.0]:
			var s: float = float(sv)
			_push(_pts_thin, _col_thin, Vector2(s * (bx - 5.0), -by), Vector2(s * bx, -by), COL_WHITE)
			_push(_pts_thin, _col_thin, Vector2(s * bx, -by), Vector2(s * bx, by), COL_WHITE)
			_push(_pts_thin, _col_thin, Vector2(s * bx, by), Vector2(s * (bx - 5.0), by), COL_WHITE)
	elif is_held:
		var dir: Vector2 = _aim_dir.normalized()
		var perp := Vector2(-dir.y, dir.x)
		for sv in [-1.0, 1.0]:
			var s: float = float(sv)
			var edge: Vector2 = dir * (s * 16.0)
			_push(_pts_thin, _col_thin, edge - dir * (s * 4.2) - perp * 12.0, edge - perp * 12.0, COL_GOLD)
			_push(_pts_thin, _col_thin, edge - perp * 12.0, edge + perp * 12.0, COL_GOLD)
			_push(_pts_thin, _col_thin, edge + perp * 12.0, edge - dir * (s * 4.2) + perp * 12.0, COL_GOLD)

	if AtlasRenderer.fill_line_mesh(_im_thin, _pts_thin, _col_thin):
		draw_mesh(_im_thin, null)
	_vbatch.begin()
	_vbatch.add_lines(_pts_fg, _col_fg, 2.0, 0.90)
	_vbatch.end_and_draw(self)
