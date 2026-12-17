class_name BossHyperSovereign
extends BossBase

## Boss Final (Centre Origine — Synthèse & 4D) : L'Hyper-Souverain / L'Équation Totale (650 PV).
## Débloqué à (0, -240) une fois les 4 Sceaux d'Axiome brisés (auto-zoom 0.50×).
## Phase 1 (100→65 %) : Synthèse 2D (balayage '=' + salve sinusoïdale).
## Phase 2 (65→30 %)  : Rupture 3D k (nappes de rayons plein plan k=0 / k=-1 -> bascule C / RB) + lances déviables ×i.
## Phase 3 (30→0 %)   : Tranche 4D w & Résolution (tesseract oscillant sur w ; skill pur OU aligner w + lancer [−]/[=] !).

var _rot: float = 0.0
var _attack_idx: int = 0
var _sweep_k: int = 0
var _sweep_tele_t: float = 0.0
var _sweep_fire_t: float = 0.0
var _sweep_hit_done: bool = false


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "hyper_sovereign"
	boss_name = "L'HYPER-SOUVERAIN"
	boss_subtitle = "L'Équation Totale"
	max_hp = 650
	radius = 112.0
	target_zoom = 0.50


func reset_entity() -> void:
	_rot = 0.0
	_attack_idx = 0
	uses_w_slice = false
	current_w = 0.0
	_sweep_tele_t = 0.0
	_sweep_fire_t = 0.0
	super.reset_entity()


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	var dealt := super.take_damage(raw_dmg, from_dir, is_math, bypass_armor, propagate_link)
	if alive:
		var r := get_hp_ratio()
		if phase < 2 and r <= 0.65:
			_enter_phase(2)
		if phase < 3 and r <= 0.30:
			uses_w_slice = true
			_enter_phase(3)
	return dealt


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if (kind == "minus" or kind == "equal") and phase == 3 and w_locked:
		# Résolution finale de l'Équation !
		if hub:
			hub.call("spawn_fx_ring", global_position, 24.0, 520.0, COL_GOLD, 0.70)
			hub.call("play_sfx", "invert", -1.5)
		take_damage(999, dir, true, true)
		return true
	if kind == "minus" or kind == "equal":
		apply_stun(1.4)
		take_damage(68, dir, true, true)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func apply_complex_rotation(_center: Vector2) -> bool:
	if not alive or not engaged or phase < 2:
		return false
	take_damage(42, Vector2.ZERO, true, true)
	if hub:
		hub.call("spawn_fx_ring", global_position, 20.0, 180.0, COL_CPLX, 0.36)
	return true


func _step_ai(dt: float, _same_k: bool) -> void:
	_rot += dt * (0.7 + float(phase) * 0.45)
	global_position = arena_center + Vector2(sin(time_acc * 0.65) * 44.0, cos(time_acc * 0.95) * 20.0)
	if phase == 3 and not w_locked:
		current_w = sin(time_acc * 0.6) * 0.75
	if not engaged or not is_instance_valid(hero_ref):
		return
	if _tick_intro(dt):
		return

	if _sweep_tele_t > 0.0:
		_sweep_tele_t = maxf(0.0, _sweep_tele_t - dt)
		if _sweep_tele_t <= 0.0:
			_sweep_fire_t = 0.24
			_sweep_hit_done = false
			if hub:
				hub.call("play_sfx", "fire", -2.0)
		return
	if _sweep_fire_t > 0.0:
		_sweep_fire_t = maxf(0.0, _sweep_fire_t - dt)
		if not _sweep_hit_done and hero_ref.k_plane == _sweep_k and absf(hero_ref.global_position.y - (-60.0)) < 260.0 and hub:
			_sweep_hit_done = true
			hub.call("damage_hero", 1, Vector2(signf(hero_ref.global_position.x - arena_center.x) * 320.0, -220.0), _sweep_k)
		return

	cooldown -= dt
	if cooldown <= 0.0:
		_attack_idx += 1
		if phase >= 2 and _attack_idx % 2 == 0:
			_sweep_k = 0 if (_attack_idx % 4 == 0) else -1
			_sweep_tele_t = 0.62
			if hub:
				hub.call("play_sfx", "telegraph", -2.8)
			cooldown = 1.25
		else:
			if hub:
				var n_shots: int = 4 + phase * 2
				for i in range(n_shots):
					var a: float = _rot + TAU * float(i) / float(n_shots)
					var d := Vector2.from_angle(a)
					hub.call("spawn_projectile", global_position + d * 74.0, d * 560.0, 0, false, 30.0)
				hub.call("play_sfx", "fire", -2.8)
			cooldown = 1.05 if phase == 3 else 1.35


func append_arena_extra_lines(pts: PackedVector2Array, cols: PackedColorArray) -> void:
	if not alive or not engaged:
		return
	if _sweep_tele_t > 0.0 or _sweep_fire_t > 0.0:
		var firing := _sweep_fire_t > 0.0
		var c := COL_AMBER if (_sweep_k == 0) else COL_CPLX
		c.a = 0.96 if firing else (0.36 + 0.42 * sin(time_acc * 24.0))
		for gy in [-260.0, -195.0, -130.0, -65.0, 0.0, 65.0, 125.0]:
			pts.append(Vector2(arena_center.x - 760.0, float(gy)))
			pts.append(Vector2(arena_center.x + 760.0, float(gy)))
			cols.append(c)
		# Crochets d'alerte latéraux plein-plan k
		var bc := COL_GOLD if firing else c
		for sx in [-720.0, 720.0]:
			pts.append(Vector2(arena_center.x + float(sx), -260.0))
			pts.append(Vector2(arena_center.x + float(sx), 125.0))
			cols.append(bc)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER if phase < 3 else COL_CPLX)
	var gcol := COL_GOLD if flash_timer <= 0.0 else COL_WHITE

	# Grand astrolabe/hypercube monumental (blanc, or, ambre-rouge)
	var r_out: float = 96.0
	var r_in: float = 50.0 + sin(time_acc * 2.5) * 8.0
	var ov: Array[Vector2] = []
	var iv: Array[Vector2] = []
	for i in range(4):
		ov.append(Vector2.from_angle(_rot + float(i) * PI * 0.5) * r_out)
		iv.append(Vector2.from_angle(-_rot * 1.15 + float(i) * PI * 0.5 + 0.3) * r_in)
	for i in range(4):
		_push(_fg_pts, _fg_col, ov[i], ov[(i + 1) % 4], COL_WHITE if phase == 3 else col)
		_push(_fg_pts, _fg_col, iv[i], iv[(i + 1) % 4], gcol)
		_push(_thin_pts, _thin_col, ov[i], iv[i], col)

	# 2 anneaux brisés concentriques
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 126.0, _rot * 0.5, _rot * 0.5 + 2.4, 18, gcol)
	_arc(_fg_pts, _fg_col, Vector2.ZERO, 126.0, _rot * 0.5 + PI, _rot * 0.5 + PI + 2.4, 18, gcol)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 148.0, -_rot * 0.4, -_rot * 0.4 + TAU, 32, Color(col.r, col.g, col.b, 0.42))

	# Symbole '=' au cœur
	_push(_fg_pts, _fg_col, Vector2(-18, -6), Vector2(18, -6), gcol)
	_push(_fg_pts, _fg_col, Vector2(-18, 6), Vector2(18, 6), gcol)

	if phase == 3 and w_locked:
		_arc(_fg_pts, _fg_col, Vector2.ZERO, 162.0, 0.0, TAU, 32, COL_GOLD)
		_arc(_thin_pts, _thin_col, Vector2.ZERO, 184.0, 0.0, TAU, 32, COL_WHITE)
	elif phase == 3:
		# Vrai tesseract filaire 4D oscillant autour du cœur en Phase 3
		var aw: float = time_acc * 0.95 + current_w * 1.4
		var cw := cos(aw); var sw := sin(aw)
		var tv := PackedVector2Array()
		tv.resize(16)
		for i in range(16):
			var x: float = -1.0 if (i & 1) == 0 else 1.0
			var y: float = -1.0 if (i & 2) == 0 else 1.0
			var z: float = -1.0 if (i & 4) == 0 else 1.0
			var w: float = -1.0 if (i & 8) == 0 else 1.0
			var nx: float = x * cw - w * sw
			var nw: float = x * sw + w * cw
			var k4: float = 2.2 / (3.0 - nw)
			tv[i] = Vector2((nx + z * 0.28) * k4 * 82.0, (y - z * 0.22) * k4 * 82.0)
		for i in range(16):
			for bit in range(4):
				var j: int = i | (1 << bit)
				if j != i:
					_push(_thin_pts, _thin_col, tv[i], tv[j], Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.58 if bit == 3 else 0.36))

	_flush_batch(2.25)
