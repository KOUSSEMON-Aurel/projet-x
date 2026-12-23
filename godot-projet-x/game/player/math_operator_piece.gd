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
const TRAIL_MAX := 12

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
var _return_timer: float = 0.0
var _spin_angle: float = 0.0
var _show_grab_brackets: bool = false
var _grab_blend: float = 0.0
var _grab_snap_t: float = 0.0
var _settle_pulse: float = 0.0
var _mag_pull_active: bool = false
var _mag_pull_target := Vector2.ZERO
var _mag_pull_blend: float = 0.0
var _carry_mode: bool = false
var _time: float = 0.0
var _trail_buf := PackedVector2Array()
var _trail_head: int = 0
var _trail_count: int = 0

var _vbatch = VEC_BATCH_SCRIPT.new()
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
	if _trail_buf.size() != TRAIL_MAX:
		_trail_buf.resize(TRAIL_MAX)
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


func _clear_trail() -> void:
	_trail_head = 0
	_trail_count = 0


func _push_trail(pt: Vector2) -> void:
	if _trail_buf.size() != TRAIL_MAX:
		_trail_buf.resize(TRAIL_MAX)
	_trail_buf[_trail_head] = pt
	_trail_head = (_trail_head + 1) % TRAIL_MAX
	_trail_count = mini(TRAIL_MAX, _trail_count + 1)


func reset_to_home() -> void:
	anchor_pos = home_anchor
	global_position = home_anchor
	piece_state = PieceState.GROUNDED
	velocity_vec = Vector2.ZERO
	_carrier = null
	_aim_dir = Vector2.RIGHT
	_show_grab_brackets = false
	_grab_blend = 0.0
	_grab_snap_t = 0.0
	_settle_pulse = 0.0
	_mag_pull_active = false
	_mag_pull_blend = 0.0
	_carry_mode = false
	_spin_angle = 0.0
	_away_timer = 0.0
	_return_timer = 0.0
	_clear_trail()
	reset_physics_interpolation()
	queue_redraw()


func is_pickupable() -> bool:
	return piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING


func set_grab_prompt_visible(show_it: bool) -> void:
	var nxt: bool = show_it and (piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING)
	if nxt != _show_grab_brackets:
		_show_grab_brackets = nxt
		queue_redraw()


func set_magnetic_pull(active: bool, hero_tip_pos: Vector2 = Vector2.ZERO) -> void:
	var nxt: bool = active and is_pickupable()
	_mag_pull_active = nxt
	if nxt:
		_mag_pull_target = hero_tip_pos


func set_carry_mode(enabled: bool) -> void:
	if _carry_mode != enabled:
		_carry_mode = enabled
		if piece_state == PieceState.HELD_AIMING:
			queue_redraw()


func grab(carrier: Node2D, aim_dir: Vector2) -> void:
	_carrier = carrier
	piece_state = PieceState.HELD_AIMING
	velocity_vec = Vector2.ZERO
	_show_grab_brackets = false
	_grab_blend = 0.0
	_grab_snap_t = 1.0
	_settle_pulse = 0.0
	_mag_pull_active = false
	_mag_pull_blend = 0.0
	_carry_mode = false
	_spin_angle = 0.0
	_away_timer = 0.0
	_return_timer = 0.0
	_clear_trail()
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
	_grab_blend = 0.0
	_grab_snap_t = 0.0
	_mag_pull_active = false
	_mag_pull_blend = 0.0
	_carry_mode = false
	_throw_timer = 1.25
	_away_timer = 0.0
	_return_timer = 0.0
	_clear_trail()
	_push_trail(origin)
	reset_physics_interpolation()
	queue_redraw()


func bounce_or_drop(from_pos: Vector2, impulse_x: float = 0.0) -> void:
	_carrier = null
	global_position = from_pos
	piece_state = PieceState.RETURNING
	_show_grab_brackets = false
	_grab_blend = 0.0
	_grab_snap_t = 0.0
	_mag_pull_active = false
	_mag_pull_blend = 0.0
	_carry_mode = false
	_return_timer = 0.0
	velocity_vec = Vector2(impulse_x, -210.0)
	_clear_trail()
	queue_redraw()


func step_simulation(sim_delta: float, real_delta: float, hero_k: int, geo: AtlasGeometry) -> void:
	_time += real_delta
	var same_k: bool = (k_plane == hero_k) or (piece_state == PieceState.HELD_AIMING)
	modulate.a = 1.0 if same_k else 0.34
	var needs_redraw: bool = false
	if _settle_pulse > 0.0:
		_settle_pulse = maxf(0.0, _settle_pulse - real_delta * 4.2)
		needs_redraw = true
	if _grab_snap_t > 0.0:
		_grab_snap_t = maxf(0.0, _grab_snap_t - real_delta * 7.5)
		needs_redraw = true

	match piece_state:
		PieceState.GROUNDED:
			var mag_tgt: float = 1.0 if _mag_pull_active else 0.0
			if absf(_mag_pull_blend - mag_tgt) > 0.005:
				_mag_pull_blend = lerpf(_mag_pull_blend, mag_tgt, 1.0 - exp(-14.0 * real_delta))
				if _mag_pull_blend < 0.01 and mag_tgt == 0.0:
					_mag_pull_blend = 0.0
				needs_redraw = true
			elif _mag_pull_active:
				needs_redraw = true
			var bob_y: float = sin(_time * 2.3 + home_anchor.x * 0.01) * 2.4
			var pull_off := Vector2.ZERO
			if _mag_pull_blend > 0.01:
				var to_hero: Vector2 = _mag_pull_target - anchor_pos
				if to_hero.length_squared() > 4.0:
					pull_off = to_hero.normalized() * (6.0 * _mag_pull_blend)
			global_position = Vector2(anchor_pos.x + pull_off.x, anchor_pos.y + bob_y + pull_off.y)
			var tgt_gb: float = 1.0 if _show_grab_brackets else 0.0
			if absf(_grab_blend - tgt_gb) > 0.005:
				_grab_blend = lerpf(_grab_blend, tgt_gb, 1.0 - exp(-18.0 * real_delta))
				if _grab_blend < 0.01 and tgt_gb == 0.0:
					_grab_blend = 0.0
				needs_redraw = true
			elif _show_grab_brackets:
				needs_redraw = true
			if absf(_spin_angle) > 0.002:
				_spin_angle = lerpf(_spin_angle, 0.0, 1.0 - exp(-10.0 * real_delta))
				needs_redraw = true
			if anchor_pos.distance_squared_to(home_anchor) > 400.0:
				_away_timer += sim_delta
				if _away_timer >= 6.8:
					needs_redraw = true
				if _away_timer >= 8.0:
					reset_to_home()
					_settle_pulse = 1.0
					return
			if needs_redraw:
				queue_redraw()
		PieceState.HELD_AIMING:
			_show_grab_brackets = false
			_grab_blend = 0.0
			_spin_angle = 0.0
			if not is_instance_valid(_carrier):
				bounce_or_drop(global_position, 0.0)
				return
			queue_redraw()
		PieceState.THROWN:
			_show_grab_brackets = false
			_grab_blend = 0.0
			_throw_timer -= sim_delta
			global_position += velocity_vec * sim_delta
			_spin_angle += sim_delta * 12.5
			_push_trail(global_position)
			if _throw_timer <= 0.0:
				bounce_or_drop(global_position, signf(velocity_vec.x) * 110.0)
			queue_redraw()
		PieceState.RETURNING:
			_return_timer += sim_delta
			var tgt_gb_r: float = 1.0 if _show_grab_brackets else 0.0
			_grab_blend = lerpf(_grab_blend, tgt_gb_r, 1.0 - exp(-18.0 * real_delta))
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
			if not settled and (_return_timer >= 4.5 or global_position.distance_to(home_anchor) > 950.0 or global_position.y > home_anchor.y + 380.0):
				reset_to_home()
				_settle_pulse = 1.0
				return
			if settled:
				global_position = anchor_pos
				velocity_vec = Vector2.ZERO
				piece_state = PieceState.GROUNDED
				_away_timer = 0.0
				_return_timer = 0.0
				_settle_pulse = 0.85
			queue_redraw()


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _rot_v(vx: float, vy: float, scale_m: float, ca: float, sa: float) -> Vector2:
	return Vector2((vx * ca - vy * sa) * scale_m, (vx * sa + vy * ca) * scale_m)


func _draw_glyph(scale_m: float, ca: float, sa: float, col: Color) -> void:
	match kind:
		"minus":
			_push(_pts_fg, _col_fg, _rot_v(-6.0, 0.0, scale_m, ca, sa), _rot_v(6.0, 0.0, scale_m, ca, sa), col)
		"plus":
			_push(_pts_fg, _col_fg, _rot_v(-5.5, 0.0, scale_m, ca, sa), _rot_v(5.5, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(0.0, -5.5, scale_m, ca, sa), _rot_v(0.0, 5.5, scale_m, ca, sa), col)
		"equal":
			_push(_pts_fg, _col_fg, _rot_v(-5.8, -2.6, scale_m, ca, sa), _rot_v(5.8, -2.6, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(-5.8, 2.6, scale_m, ca, sa), _rot_v(5.8, 2.6, scale_m, ca, sa), col)
		"mul2":
			# '×' à gauche + '2' à droite
			_push(_pts_fg, _col_fg, _rot_v(-6.8, -3.2, scale_m, ca, sa), _rot_v(-1.6, 3.2, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(-6.8, 3.2, scale_m, ca, sa), _rot_v(-1.6, -3.2, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, -3.4, scale_m, ca, sa), _rot_v(6.2, -3.4, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(6.2, -3.4, scale_m, ca, sa), _rot_v(6.2, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(6.2, 0.0, scale_m, ca, sa), _rot_v(1.2, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, 0.0, scale_m, ca, sa), _rot_v(1.2, 3.4, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, 3.4, scale_m, ca, sa), _rot_v(6.2, 3.4, scale_m, ca, sa), col)
		"div2":
			# '÷' barre + 2 points + '2'
			_push(_pts_fg, _col_fg, _rot_v(-7.0, 0.0, scale_m, ca, sa), _rot_v(-1.4, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(-4.2, -3.6, scale_m, ca, sa), _rot_v(-4.2, -2.4, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(-4.2, 2.4, scale_m, ca, sa), _rot_v(-4.2, 3.6, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, -3.4, scale_m, ca, sa), _rot_v(6.2, -3.4, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(6.2, -3.4, scale_m, ca, sa), _rot_v(6.2, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(6.2, 0.0, scale_m, ca, sa), _rot_v(1.2, 0.0, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, 0.0, scale_m, ca, sa), _rot_v(1.2, 3.4, scale_m, ca, sa), col)
			_push(_pts_fg, _col_fg, _rot_v(1.2, 3.4, scale_m, ca, sa), _rot_v(6.2, 3.4, scale_m, ca, sa), col)


func _draw() -> void:
	_pts_thin.clear()
	_col_thin.clear()
	_pts_fg.clear()
	_col_fg.clear()

	var acc_c := get_accent()
	# Traînée bicouche en vol (ring-buffer zéro allocation)
	if piece_state == PieceState.THROWN and _trail_count >= 2:
		var start_idx: int = (_trail_head - _trail_count + TRAIL_MAX) % TRAIL_MAX
		for i in range(_trail_count - 1):
			var i0: int = (start_idx + i) % TRAIL_MAX
			var i1: int = (start_idx + i + 1) % TRAIL_MAX
			var u: float = float(i + 1) / float(_trail_count)
			var p0: Vector2 = _trail_buf[i0] - global_position
			var p1: Vector2 = _trail_buf[i1] - global_position
			_push(_pts_thin, _col_thin, p0, p1, Color(acc_c.r, acc_c.g, acc_c.b, u * 0.78))
			if i >= _trail_count - 5:
				_push(_pts_fg, _col_fg, p0, p1, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, u * 0.50))

	var is_held: bool = (piece_state == PieceState.HELD_AIMING)
	var snap_scale: float = 1.0 + _grab_snap_t * 0.14
	var sm: float = (0.78 * snap_scale) if is_held else (0.94 + _settle_pulse * 0.08)
	var r: float = 16.5 * sm
	var ca: float = cos(_spin_angle)
	var sa: float = sin(_spin_angle)
	_poly[0] = Vector2(r * sa, -r * ca)
	_poly[1] = Vector2(r * 0.84 * ca, r * 0.84 * sa)
	_poly[2] = Vector2(-r * sa, r * ca)
	_poly[3] = Vector2(-r * 0.84 * ca, -r * 0.84 * sa)
	draw_colored_polygon(_poly, COL_DARK)

	var edge_col: Color = acc_c.lerp(COL_GOLD, _settle_pulse * 0.75)
	var echo_off := Vector2(-2.0, 1.3)
	for i in range(4):
		var a: Vector2 = _poly[i]
		var b: Vector2 = _poly[(i + 1) % 4]
		_push(_pts_thin, _col_thin, a + echo_off, b + echo_off, COL_SLATE)
		_push(_pts_fg, _col_fg, a.lerp(b, 0.14), a.lerp(b, 0.86), edge_col)

	_draw_glyph(sm, ca, sa, COL_WHITE)

	# Impulsion d'ancrage au retour sur une surface ou au foyer
	if _settle_pulse > 0.02:
		var sr: float = lerpf(16.0, 29.0, 1.0 - _settle_pulse)
		var sc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, _settle_pulse * 0.78)
		_push(_pts_thin, _col_thin, Vector2(0.0, -sr), Vector2(sr * 0.84, 0.0), sc)
		_push(_pts_thin, _col_thin, Vector2(sr * 0.84, 0.0), Vector2(0.0, sr), sc)
		_push(_pts_thin, _col_thin, Vector2(0.0, sr), Vector2(-sr * 0.84, 0.0), sc)
		_push(_pts_thin, _col_thin, Vector2(-sr * 0.84, 0.0), Vector2(0.0, -sr), sc)

	# Crochets d'alignement [ ] strictement liés aux états GROUNDED / RETURNING (zéro crochet orphelin)
	if _grab_blend > 0.02 and (piece_state == PieceState.GROUNDED or piece_state == PieceState.RETURNING):
		var bx: float = lerpf(27.5, 21.5, _grab_blend) + sin(_time * 4.5) * 1.3 * _grab_blend
		var by: float = 15.5
		var bc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.94 * _grab_blend)
		var bg := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.76 * _grab_blend)
		for sv in [-1.0, 1.0]:
			var s: float = float(sv)
			_push(_pts_thin, _col_thin, Vector2(s * (bx - 5.2), -by), Vector2(s * bx, -by), bc)
			_push(_pts_thin, _col_thin, Vector2(s * bx, -by), Vector2(s * bx, by), bc)
			_push(_pts_thin, _col_thin, Vector2(s * bx, by), Vector2(s * (bx - 5.2), by), bc)
			# Micro-graduation dorée médiane d'alignement
			_push(_pts_thin, _col_thin, Vector2(s * bx, 0.0), Vector2(s * (bx + 3.2), 0.0), bg)
		# Anneau magnétique subtil quand dans le rayon de saisie (210 px)
		if _mag_pull_blend > 0.04:
			var mr: float = 25.5 + sin(_time * 5.2) * 2.0
			var mc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.44 * _mag_pull_blend)
			for mi in range(8):
				var ma0: float = _time * 1.2 + float(mi) * (TAU / 8.0)
				var ma1: float = ma0 + (TAU / 16.0)
				_push(_pts_thin, _col_thin, Vector2(cos(ma0), sin(ma0)) * mr, Vector2(cos(ma1), sin(ma1)) * mr, mc)
	elif is_held:
		var dir: Vector2 = _aim_dir.normalized() if _aim_dir.length_squared() > 0.001 else Vector2.RIGHT
		var perp := Vector2(-dir.y, dir.x)
		var b_span: float = (15.0 if _carry_mode else 16.6) + _grab_snap_t * 4.5
		var b_half_h: float = 12.2
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.96)
		var wc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.78)
		for sv in [-1.0, 1.0]:
			var s: float = float(sv)
			var edge: Vector2 = dir * (s * b_span)
			_push(_pts_thin, _col_thin, edge - dir * (s * 4.4) - perp * b_half_h, edge - perp * b_half_h, gc)
			_push(_pts_thin, _col_thin, edge - perp * b_half_h, edge + perp * b_half_h, gc)
			_push(_pts_thin, _col_thin, edge + perp * b_half_h, edge - dir * (s * 4.4) + perp * b_half_h, gc)
		# Petit chevron directionnel devant le crochet avant
		var fwd_tip: Vector2 = dir * (b_span + 5.6)
		_push(_pts_thin, _col_thin, dir * (b_span + 1.0) - perp * 3.6, fwd_tip, wc)
		_push(_pts_thin, _col_thin, dir * (b_span + 1.0) + perp * 3.6, fwd_tip, wc)
		# 4 graduations orbitales subtiles en rotation lente autour de la pièce tenue
		var orb_spd: float = 1.35 if _carry_mode else 2.4
		var orb_r0: float = 19.5 if _carry_mode else 21.0
		for ti in range(4):
			var oa: float = _time * orb_spd + float(ti) * (PI * 0.5)
			var od := Vector2(cos(oa), sin(oa))
			_push(_pts_thin, _col_thin, od * orb_r0, od * (orb_r0 + 3.6), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.50 if _carry_mode else 0.78))

	_vbatch.begin()
	_vbatch.add_lines(_pts_thin, _col_thin, 1.0, 0.70)
	_vbatch.add_lines(_pts_fg, _col_fg, 2.0, 0.90)
	_vbatch.end_and_draw(self)
