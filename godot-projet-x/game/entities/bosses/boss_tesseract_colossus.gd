class_name BossTesseractColossus
extends BossBase

## Boss 4 (Sud — 3D k, Matrices & 4D w) : Le Colosse-Tesseract (ℝ⁴) — 540 PV.
## Golem de Cristal 4D : noyau d'hypercube facetté obsidienne-indigo + aura optique Blender,
## deux Poings-Cubes détachés flottants qui écrasent les plans k = -1 / 0 / +1,
## et un cadran diégétique d'alignement `w` directement gravé sur son torse en Phase 2 !
## Contres Maths : aligner w (`w LOCK! ℝ⁴`, ×1.6 dmg + stagger 1.8 s), [−]/[÷2] (`det(M) = 0!`), ×i.

var _rot_xw: float = 0.0
var _rot_yz: float = 0.0
var _sweep_k: int = 0
var _tele_t: float = 0.0
var _fire_t: float = 0.0
var _sweep_hit: bool = false
var _vertex_tele_t: float = 0.0
var _radial_tele_t: float = 0.0
var _was_w_locked: bool = false
var _lock_stagger_cd: float = 0.0
var _attack_idx: int = 0
var _tv := PackedVector2Array()


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "tesseract_colossus"
	boss_name = "LE COLOSSE-TESSERACT"
	boss_subtitle = "Gardien de la Quatrième Dimension"
	max_hp = 540
	radius = 108.0
	target_zoom = 0.54
	uses_w_slice = false
	hits_all_k_planes = true
	_tv.resize(16)


func reset_entity() -> void:
	_rot_xw = 0.0
	_rot_yz = 0.0
	_sweep_k = 0
	_tele_t = 0.0
	_fire_t = 0.0
	_sweep_hit = false
	_vertex_tele_t = 0.0
	_radial_tele_t = 0.0
	_was_w_locked = false
	_lock_stagger_cd = 0.0
	_attack_idx = 0
	uses_w_slice = false
	current_w = 0.0
	w_locked = false
	if _tv.size() != 16:
		_tv.resize(16)
	super.reset_entity()


func _cleanup_on_defeat() -> void:
	_tele_t = 0.0
	_fire_t = 0.0
	_vertex_tele_t = 0.0
	_radial_tele_t = 0.0


func _on_phase_entered(new_phase: int) -> void:
	_tele_t = 0.0
	_fire_t = 0.0
	_vertex_tele_t = 0.0
	_radial_tele_t = 0.0
	if new_phase == 2:
		uses_w_slice = true
		current_w = 0.0
		_was_w_locked = true
		_lock_stagger_cd = 2.0
		_emit_callout("w ∈ ℝ⁴", COL_CPLX, true, Vector2(0.0, -116.0))


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive and phase == 1 and get_hp_ratio() <= 0.55:
		_enter_phase(2)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "div2" or kind == "minus":
		_tele_t = 0.0
		_fire_t = 0.0
		_vertex_tele_t = 0.0
		_radial_tele_t = 0.0
		apply_stun(1.90)
		take_damage(84 if w_locked else 58, dir, true, true)
		_emit_callout("det(M) = 0!", COL_CPLX, true, Vector2(0.0, -110.0))
		if hub:
			hub.call("play_sfx", "invert", -2.2)
			hub.call("spawn_fx_ring", global_position, 22.0, 220.0, COL_CPLX, 0.48)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged:
		return false
	_rot_xw += PI * 0.5
	_tele_t = 0.0
	_vertex_tele_t = 0.0
	_radial_tele_t = 0.0
	apply_stun(1.05)
	take_damage(38, Vector2.ZERO, true, true)
	_emit_callout("×i ↻ 90°", COL_CPLX, false, Vector2(0.0, -104.0))
	if hub:
		hub.call("spawn_fx_ring", global_position, 18.0, 170.0, COL_CPLX, 0.38)
	return true


func _step_while_stunned(dt: float) -> void:
	_rot_xw += dt * 0.25
	_rot_yz += dt * 0.18
	if _lock_stagger_cd > 0.0:
		_lock_stagger_cd = maxf(0.0, _lock_stagger_cd - dt)


func _step_ai(dt: float, _same_k: bool) -> void:
	if _lock_stagger_cd > 0.0:
		_lock_stagger_cd = maxf(0.0, _lock_stagger_cd - dt)
	_rot_xw += dt * (0.65 if phase == 1 else (0.95 if w_locked else 1.32))
	_rot_yz += dt * (0.48 if phase == 1 else (0.72 if w_locked else 0.96))

	if phase >= 2:
		uses_w_slice = true
		if not w_locked:
			var s_w: float = sin(time_acc * 0.52)
			current_w = clampf((s_w * 0.72) if absf(s_w) > 0.24 else 0.0, -0.72, 0.72)
		if w_locked and not _was_w_locked:
			_was_w_locked = true
			_emit_callout("w LOCK! ℝ⁴", COL_GOLD, true, Vector2(0.0, -118.0))
			if hub:
				hub.call("spawn_fx_ring", global_position, 24.0, 240.0, COL_GOLD, 0.48)
				hub.call("play_sfx", "stochastic_lock", -2.2)
			if _lock_stagger_cd <= 0.0 and time_acc > 0.35:
				_lock_stagger_cd = 5.5
				_tele_t = 0.0
				_vertex_tele_t = 0.0
				_radial_tele_t = 0.0
				apply_stun(1.80)
				return
		elif not w_locked:
			_was_w_locked = false

	global_position = arena_center + Vector2(sin(time_acc * 0.65) * 60.0, -55.0 + cos(time_acc * 0.95) * 24.0)
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt) or _tick_phase_grace(dt):
		return

	if _tele_t > 0.0:
		_tele_t = maxf(0.0, _tele_t - dt)
		if _tele_t <= 0.0:
			_fire_t = 0.24
			_sweep_hit = false
			squash_vel += 1.6
			if hub:
				hub.call("play_sfx", "fire", -2.2)
		return
	if _fire_t > 0.0:
		_fire_t = maxf(0.0, _fire_t - dt)
		if not _sweep_hit and hero_ref.k_plane == _sweep_k and absf(hero_ref.global_position.y - arena_center.y) < 220.0 and hub:
			_sweep_hit = true
			hub.call("damage_hero", 1, Vector2(signf(hero_ref.global_position.x - arena_center.x) * 300.0, -200.0), _sweep_k)
		return

	if _vertex_tele_t > 0.0:
		_vertex_tele_t = maxf(0.0, _vertex_tele_t - dt)
		if _vertex_tele_t <= 0.0:
			squash_vel += 1.4
			if hub:
				var pk: int = hero_ref.k_plane
				for i in range(4):
					var ox: float = lerpf(-300.0, 300.0, float(i) / 3.0)
					var sp := Vector2(arena_center.x + ox, arena_center.y - 250.0)
					var aim: Vector2 = (hero_ref.get_center_global_position() - sp).normalized()
					var fall_dir: Vector2 = Vector2(aim.x * 0.35, 1.0).normalized()
					hub.call("spawn_projectile", sp, fall_dir * (520.0 if phase == 2 else 460.0), pk, false, 34.0)
				hub.call("play_sfx", "fire", -2.6)
			cooldown = 1.22 if phase == 2 else 1.55
		return

	if _radial_tele_t > 0.0:
		_radial_tele_t = maxf(0.0, _radial_tele_t - dt)
		if _radial_tele_t <= 0.0:
			squash_vel += 1.6
			if hub:
				var n: int = 8 if phase == 2 else 6
				for i in range(n):
					var a: float = _rot_xw + TAU * float(i) / float(n)
					var d := Vector2.from_angle(a)
					hub.call("spawn_projectile", global_position + d * 68.0, d * 500.0, hero_ref.k_plane, false, 28.0)
				hub.call("play_sfx", "fire", -2.8)
			cooldown = 1.25 if phase == 2 else 1.62
		return

	cooldown -= dt
	if cooldown <= 0.0:
		_attack_idx += 1
		var mode: int = _attack_idx % 3
		if mode == 0:
			_sweep_k = 0 if ((_attack_idx % 6) == 0) else -1
			_tele_t = 0.68
			if hub:
				hub.call("play_sfx", "telegraph", -3.0)
			cooldown = 1.25 if phase == 2 else 1.55
		elif mode == 1:
			_vertex_tele_t = 0.50
			if hub:
				hub.call("play_sfx", "telegraph", -3.2)
		else:
			_radial_tele_t = 0.46
			if hub:
				hub.call("play_sfx", "telegraph", -3.2)


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	if _tele_t > 0.0 or _fire_t > 0.0:
		var firing := _fire_t > 0.0
		var c := COL_AMBER if _sweep_k == 0 else COL_CPLX
		c.a = 0.96 if firing else (0.38 + 0.44 * sin(time_acc * 22.0))
		for gi in range(5):
			var gy: float = -160.0 + float(gi) * 80.0
			_push(pts, cols, Vector2(arena_center.x - 520.0, arena_center.y + gy), Vector2(arena_center.x + 520.0, arena_center.y + gy), c)
		var bc := COL_GOLD if firing else c
		for si in range(2):
			var sx: float = -500.0 if si == 0 else 500.0
			_push(pts, cols, Vector2(arena_center.x + sx, arena_center.y - 180.0), Vector2(arena_center.x + sx, arena_center.y + 180.0), bc)

	if _vertex_tele_t > 0.0:
		var vu: float = 1.0 - clampf(_vertex_tele_t / 0.50, 0.0, 1.0)
		var vc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.38 + vu * 0.62)
		for i in range(4):
			var ox: float = lerpf(-300.0, 300.0, float(i) / 3.0)
			var sp := Vector2(arena_center.x + ox, arena_center.y - 250.0)
			_push_diamond(pts, cols, sp, 14.0, 14.0, vc)
			_push(pts, cols, sp + Vector2(0.0, 16.0), sp + Vector2(0.0, lerpf(60.0, 340.0, vu)), Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, vc.a * 0.72))


func _draw() -> void:
	_clear_draw_buffers()
	var use_xform: bool = _begin_draw_xform()
	var col := _active_col(MathField.COL_DIM.lerp(COL_CPLX, 0.52))
	var gcol := COL_GOLD if (flash_frames_left <= 0 and w_locked) else (COL_WHITE if flash_frames_left > 0 else col)
	var look := _get_look_dir_local()

	# 0. Aura optique Blender + cœur cristal 4D derrière le Golem
	_draw_optical_aura(Vector2.ZERO, 360.0, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.36 if phase == 1 else 0.50), time_acc * 0.14)
	_draw_optical_aura(Vector2.ZERO, 210.0, Color(gcol.r, gcol.g, gcol.b, 0.24), -time_acc * 0.20, TEX_TESSERACT_CRYSTAL)

	# 1. Coque solide obsidienne-indigo du Golem 4D
	_draw_filled_reg_poly(Vector2.ZERO, 86.0, 8, _rot_xw * 0.25, COL_OBSIDIAN)
	_draw_filled_diamond(Vector2(0.0, -10.0), 54.0, 58.0, Color(0.08, 0.06, 0.16, 0.92))

	# 2. Projection perspective 4D -> 3D -> 2D dans le buffer pré-alloué _tv (0 allocation)
	var cxw := cos(_rot_xw)
	var sxw := sin(_rot_xw)
	var cyz := cos(_rot_yz)
	var syz := sin(_rot_yz)
	var scale_pulse: float = 100.0 * (lerpf(1.0, 0.86, 1.0 - _radial_tele_t / 0.46) if _radial_tele_t > 0.0 else 1.0)
	for i in range(16):
		var x: float = -1.0 if (i & 1) == 0 else 1.0
		var y: float = -1.0 if (i & 2) == 0 else 1.0
		var z: float = -1.0 if (i & 4) == 0 else 1.0
		var w: float = -1.0 if (i & 8) == 0 else 1.0
		var nx: float = x * cxw - w * sxw
		var nw: float = x * sxw + w * cxw
		var ny: float = y * cyz - z * syz
		var nz: float = y * syz + z * cyz
		var k4: float = 2.2 / (3.1 - nw)
		var k3: float = 2.6 / (4.1 - nz * k4)
		_tv[i] = Vector2(nx * k4 * k3 * scale_pulse, ny * k4 * k3 * scale_pulse)

	for i in range(16):
		for bit in range(4):
			var j: int = i | (1 << bit)
			if j != i:
				if bit == 3:
					_push_glow_fg(_tv[i], _tv[j], gcol, 0.30)
				else:
					_push(_thin_pts, _thin_col, _tv[i], _tv[j], col)

	# 3. Deux Poings-Cubes détachés massifs (s'élèvent puis écrasent les plans k !)
	var fist_lift: float = 0.0
	if _tele_t > 0.0:
		fist_lift = -54.0 * (1.0 - clampf(_tele_t / 0.68, 0.0, 1.0))
	elif _fire_t > 0.0:
		fist_lift = 62.0 * (_fire_t / 0.24)
	elif _vertex_tele_t > 0.0:
		fist_lift = -42.0 * sin((1.0 - _vertex_tele_t / 0.50) * PI)
	for fi in range(2):
		var sx: float = -1.0 if fi == 0 else 1.0
		var fc := Vector2(sx * 154.0, 12.0 + sin(time_acc * 2.2 + float(fi) * PI) * 14.0 + fist_lift)
		var fist_c: Color = (COL_AMBER_HOT if _sweep_k == 0 else COL_CPLX) if (_tele_t > 0.0 or _fire_t > 0.0) else gcol
		# Cube 3D isométrique solide pour chaque poing
		_draw_filled_quad(fc + Vector2(-28.0, -24.0), fc + Vector2(28.0, -24.0), fc + Vector2(28.0, 28.0), fc + Vector2(-28.0, 28.0), COL_OBSIDIAN)
		_draw_filled_quad(fc + Vector2(-28.0, -24.0), fc + Vector2(-12.0, -38.0), fc + Vector2(40.0, -38.0), fc + Vector2(28.0, -24.0), Color(0.11, 0.09, 0.22, 0.92))
		_push_glow_fg(fc + Vector2(-28.0, -24.0), fc + Vector2(28.0, -24.0), fist_c, 0.32)
		_push_glow_fg(fc + Vector2(28.0, -24.0), fc + Vector2(28.0, 28.0), fist_c, 0.32)
		_push_glow_fg(fc + Vector2(28.0, 28.0), fc + Vector2(-28.0, 28.0), fist_c, 0.32)
		_push_glow_fg(fc + Vector2(-28.0, 28.0), fc + Vector2(-28.0, -24.0), fist_c, 0.32)
		_push(_thin_pts, _thin_col, fc + Vector2(-28.0, -24.0), fc + Vector2(-12.0, -38.0), fist_c)
		_push(_thin_pts, _thin_col, fc + Vector2(28.0, -24.0), fc + Vector2(40.0, -38.0), fist_c)
		_push(_thin_pts, _thin_col, fc + Vector2(-12.0, -38.0), fc + Vector2(40.0, -38.0), COL_WHITE)
		# Lien magnétique en pointillés entre torse et poings
		_push_dashed(_thin_pts, _thin_col, Vector2(sx * 76.0, 0.0), fc + Vector2(-sx * 32.0, 0.0), 9.0, 8.0, Color(fist_c.r, fist_c.g, fist_c.b, 0.45))

	if _radial_tele_t > 0.0:
		var ru: float = 1.0 - clampf(_radial_tele_t / 0.46, 0.0, 1.0)
		var rc := Color(COL_AMBER_HOT.r, COL_AMBER_HOT.g, COL_AMBER_HOT.b, 0.42 + ru * 0.58)
		var n: int = 8 if phase == 2 else 6
		for i in range(n):
			var a: float = _rot_xw + TAU * float(i) / float(n)
			var d := Vector2.from_angle(a)
			_push_glow_fg(d * 68.0, d * lerpf(96.0, 198.0, ru), rc, 0.28)

	if w_locked:
		_arc_glow_fg(Vector2.ZERO, 132.0, 0.0, TAU, 28, COL_GOLD, 0.34)
		for i in range(4):
			var a: float = float(i) * PI * 0.5
			var cd := Vector2(cos(a), sin(a))
			_push_glow_fg(cd * 122.0, cd * 142.0, COL_WHITE, 0.28)

	# 8 segments d'intégrité diégétiques (zéro barre UI)
	_draw_integrity_ring(114.0, 8, gcol)
	_draw_phase_pulse(126.0)
	_draw_stun_crown(140.0)
	_flush_batch_v3(2.9, 6.6)

	# 4. Grand œil de cristal 4D + glyphe ℝ⁴ + cadran diégétique `w` directement sur son torse en Phase 2 !
	var angry: float = 0.85 if (_tele_t > 0.0 or _radial_tele_t > 0.0 or _vertex_tele_t > 0.0) else 0.30
	_draw_avm_eyes(Vector2(0.0, -24.0), 0.0, 13.0, COL_GOLD if w_locked else COL_CPLX, look, angry, true)
	if uses_w_slice:
		_draw_w_alignment_bar(Vector2(0.0, 34.0), 52.0, _last_hero_w)
	else:
		_draw_glyph_centered(Vector2(0.0, 32.0), "ℝ⁴", 24, COL_WHITE)

	_end_draw_xform(use_xform)
