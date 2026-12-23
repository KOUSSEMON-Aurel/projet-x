class_name MathEcosystem
extends RefCounted

## Écosystème vivant du Vide Mathématique (#030408) :
##   - 48 créatures géométriques passives (34 ancrées dans les 7 domaines + 14 recyclées autour de la caméra).
##   - 36 lignes de champ vectoriel (streamlines) guidées par le domaine actif & déviées par le souffle du héros.
##   - 55 poussières stellaires en parallaxe lointaine (0.08×) bouclées sans coupure (1.0× & 0.44×).
## ZÉRO allocation par frame : fill_lines() remplit deux PackedArray pré-alloués à 30 Hz.

const MAX_CREATURES := 48
const ANCHORED_CREATURES := 34
const MAX_STREAMLINES := 36
const MAX_STARDUST := 36

var _c_pos := PackedVector2Array()
var _c_home := PackedVector2Array()
var _c_vel := PackedVector2Array()
var _c_phase := PackedFloat32Array()
var _c_domain := PackedInt32Array() # 0=alg, 1=ana, 2=tri, 3=dim, 4=seq, 5=topo, 6=origin
var _c_sc := PackedFloat32Array()
var _c_col := PackedColorArray()
var _c_alpha := PackedFloat32Array()

var _s_pos := PackedVector2Array()
var _s_dir := PackedVector2Array()
var _s_len := PackedFloat32Array()
var _s_phase := PackedFloat32Array()
var _s_push := PackedVector2Array()

var _d_seed := PackedVector2Array() # coordonnées normalisées [-1, 1] pour bouclage 0.08× universel
var _d_size := PackedFloat32Array()
var _d_phase := PackedFloat32Array()

var _dom_cols: Array[Color] = [
	MathField.COL_ALG,
	MathField.COL_ANA,
	MathField.COL_TRI,
	MathField.COL_DIM,
	MathField.COL_SEQ,
	MathField.COL_TOPO,
	MathField.COL_ORIGIN,
]

var _time: float = 0.0
var _wind_pos := Vector2.ZERO
var _wind_dir := Vector2.RIGHT
var _wind_strength: float = 0.0
var _prev_hero_pos := Vector2.ZERO
var _hero_vel_est := Vector2.ZERO
var _has_prev_hero: bool = false
var _last_w_val: float = 0.0
var _last_k_val: int = 0
var _cur_dom_idx: int = 6
var west_guide_active: bool = false


func setup(_math_field: MathField) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 202607

	_c_pos.resize(MAX_CREATURES)
	_c_home.resize(MAX_CREATURES)
	_c_vel.resize(MAX_CREATURES)
	_c_phase.resize(MAX_CREATURES)
	_c_domain.resize(MAX_CREATURES)
	_c_sc.resize(MAX_CREATURES)
	_c_col.resize(MAX_CREATURES)
	_c_alpha.resize(MAX_CREATURES)

	var dom_centers: Array[Vector2] = [
		Vector2(-2950.0, -180.0), # 0: Algèbre (lucioles de coordonnées dorées)
		Vector2(80.0, -1240.0),   # 1: Analyse (papillons de Lissajous émeraude)
		Vector2(2900.0, -240.0),  # 2: Polaire (micro-satellites orbitaux cyan)
		Vector2(180.0, 1140.0),   # 3: 3D/4D (micro-cubes & polyèdres indigo)
		Vector2(-2760.0, 1080.0), # 4: Fractales (éclats de Koch corail-or)
		Vector2(2920.0, -1380.0), # 5: Topologie (anneaux de phase / lemniscates turquoise)
		Vector2(0.0, -210.0),     # 6: Origine (lucioles ivoire calmes)
	]

	for i in range(ANCHORED_CREATURES):
		var di: int = i % dom_centers.size()
		var ctr: Vector2 = dom_centers[di]
		var spread_x: float = 1120.0 if di < 6 else 520.0
		var spread_y: float = 460.0 if di < 6 else 260.0
		var p := ctr + Vector2(rng.randf_range(-spread_x, spread_x), rng.randf_range(-spread_y, spread_y))
		_c_home[i] = p
		_c_pos[i] = p
		_c_vel[i] = Vector2.ZERO
		_c_phase[i] = rng.randf_range(0.0, TAU)
		_c_domain[i] = di
		_c_sc[i] = rng.randf_range(0.76, 1.32)
		var base_a: float = rng.randf_range(0.42, 0.72)
		_c_alpha[i] = base_a
		var c: Color = _dom_cols[di]
		_c_col[i] = Color(c.r, c.g, c.b, base_a)

	# 14 créatures locales recyclées dynamiquement autour du héros selon le domaine courant
	for i in range(ANCHORED_CREATURES, MAX_CREATURES):
		var p := Vector2(rng.randf_range(-780.0, 780.0), rng.randf_range(-440.0, 440.0))
		_c_home[i] = p
		_c_pos[i] = p
		_c_vel[i] = Vector2.ZERO
		_c_phase[i] = rng.randf_range(0.0, TAU)
		_c_domain[i] = 6
		_c_sc[i] = rng.randf_range(0.72, 1.24)
		var base_a: float = rng.randf_range(0.38, 0.66)
		_c_alpha[i] = base_a
		var c0: Color = MathField.COL_ORIGIN
		_c_col[i] = Color(c0.r, c0.g, c0.b, base_a)

	_s_pos.resize(MAX_STREAMLINES)
	_s_dir.resize(MAX_STREAMLINES)
	_s_len.resize(MAX_STREAMLINES)
	_s_phase.resize(MAX_STREAMLINES)
	_s_push.resize(MAX_STREAMLINES)
	for i in range(MAX_STREAMLINES):
		var ang: float = rng.randf_range(-0.30, 0.30)
		_s_pos[i] = Vector2(rng.randf_range(-820.0, 820.0), rng.randf_range(-480.0, 480.0))
		_s_dir[i] = Vector2(cos(ang), sin(ang))
		_s_len[i] = rng.randf_range(34.0, 84.0)
		_s_phase[i] = rng.randf_range(0.0, TAU)
		_s_push[i] = Vector2.ZERO

	_d_seed.resize(MAX_STARDUST)
	_d_size.resize(MAX_STARDUST)
	_d_phase.resize(MAX_STARDUST)
	for i in range(MAX_STARDUST):
		_d_seed[i] = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
		_d_size[i] = rng.randf_range(1.2, 2.9)
		_d_phase[i] = rng.randf_range(0.0, TAU)


func apply_wind_impulse(pos: Vector2, dir: Vector2, strength: float) -> void:
	_wind_pos = pos
	_wind_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	_wind_strength = maxf(_wind_strength, clampf(strength, 0.1, 2.4))


func _field_flow_dir(pos: Vector2, dom_idx: int) -> Vector2:
	match dom_idx:
		0: # Algèbre : flux horizontal tendu le long de la droite réelle
			return Vector2(1.0, sin(pos.x * 0.003 + _time * 0.7) * 0.14).normalized()
		1: # Analyse : courant ondulatoire sinusoïdal
			return Vector2(1.0, cos(pos.x * 0.0065 + _time * 0.9) * 0.52).normalized()
		2: # Polaire : dérive circulaire tangentielle douce autour du pôle Est
			var rel := pos - Vector2(3300.0, -240.0)
			if rel.length_squared() > 1600.0:
				return Vector2(-rel.y, rel.x).normalized()
			return Vector2(cos(_time * 0.5), sin(_time * 0.5))
		3: # 3D/4D : flux vertical fuyant et léger glissement latéral selon w
			return Vector2(sin(pos.y * 0.004 + _last_w_val * 2.2) * 0.32, 0.94).normalized()
		4: # Suites & Fractales : spirale dorée douce autour du pôle SW
			var rel_f := pos - Vector2(-2950.0, 1100.0)
			if rel_f.length_squared() > 2500.0:
				var tang := Vector2(-rel_f.y, rel_f.x).normalized()
				var rad_in := -rel_f.normalized()
				return (tang * 0.82 + rad_in * 0.34).normalized()
			return Vector2(0.8, -0.6)
		5: # Topologie : courant hyperbolique asymptotique (selle)
			var rel_t := pos - Vector2(3200.0, -1420.0)
			var sx: float = 1.0 if rel_t.x >= 0.0 else -1.0
			var sy: float = -1.0 if rel_t.y >= 0.0 else 1.0
			return Vector2(sx * 0.84, sy * 0.54).normalized()
		_: # Origine : brise elliptique sereine
			var rel_o := pos - Vector2(0.0, -240.0)
			if rel_o.length_squared() > 6400.0:
				return Vector2(-rel_o.y, rel_o.x * 0.55).normalized()
			return Vector2(1.0, -0.10).normalized()


func step(dt: float, hero_pos: Vector2, math_field: MathField = null, hero_k: int = 0, w_val: float = 0.0) -> void:
	var sdt: float = clampf(dt, 0.0, 0.08)
	_time += sdt
	_wind_strength = maxf(0.0, _wind_strength - sdt * 2.3)
	_last_w_val = w_val
	_last_k_val = hero_k

	if math_field:
		_cur_dom_idx = MathField.domain_index(math_field.out_dominant)
	var target_dom_col: Color = _dom_cols[_cur_dom_idx]

	var teleported := false
	if _has_prev_hero and sdt > 0.0001:
		var dhp := hero_pos - _prev_hero_pos
		if dhp.length_squared() > 90000.0:
			teleported = true
			_hero_vel_est = Vector2.ZERO
		else:
			_hero_vel_est = _hero_vel_est.lerp(dhp / sdt, minf(1.0, sdt * 10.0))
	_prev_hero_pos = hero_pos
	_has_prev_hero = true
	var hero_speed_sq: float = _hero_vel_est.length_squared()

	# 1. 48 créatures passives (34 mondiales + 14 locales recyclées autour du héros)
	var col_blend: float = minf(1.0, sdt * 2.2)
	for i in range(MAX_CREATURES):
		var home: Vector2 = _c_home[i]
		if i >= ANCHORED_CREATURES:
			var rel_h: Vector2 = home - hero_pos
			var wrapped := false
			if teleported:
				home = hero_pos + Vector2(wrapf(rel_h.x, -820.0, 820.0), wrapf(rel_h.y, -460.0, 460.0))
				wrapped = true
			else:
				if rel_h.x > 840.0:
					home.x -= 1680.0; wrapped = true
				elif rel_h.x < -840.0:
					home.x += 1680.0; wrapped = true
				if rel_h.y > 480.0:
					home.y -= 960.0; wrapped = true
				elif rel_h.y < -480.0:
					home.y += 960.0; wrapped = true
			if wrapped:
				_c_home[i] = home
				_c_pos[i] = home
				_c_vel[i] = Vector2.ZERO
				_c_domain[i] = _cur_dom_idx
				var nc := Color(target_dom_col.r, target_dom_col.g, target_dom_col.b, _c_alpha[i])
				_c_col[i] = nc
			else:
				# Transition douce de couleur si le héros traverse une frontière de domaine
				var cc_cur: Color = _c_col[i]
				var cc_tgt := Color(target_dom_col.r, target_dom_col.g, target_dom_col.b, _c_alpha[i])
				_c_col[i] = cc_cur.lerp(cc_tgt, col_blend)
				if _c_domain[i] != _cur_dom_idx and rel_h.length_squared() > 360000.0:
					_c_domain[i] = _cur_dom_idx

		var ph: float = _c_phase[i]
		var di: int = _c_domain[i]
		var tgt := home
		match di:
			0: tgt += Vector2(sin(_time * 0.65 + ph) * 38.0, cos(_time * 1.1 + ph) * 18.0)
			1: tgt += Vector2(cos(_time * 0.92 + ph) * 66.0, sin(_time * 1.84 + ph) * 28.0)
			2: tgt += Vector2(cos(_time * 1.05 + ph) * 52.0, sin(_time * 1.05 + ph) * 52.0)
			3: tgt += Vector2(sin(_time * 0.48 + ph) * 28.0 + _last_w_val * 22.0, cos(_time * 0.58 + ph) * 34.0)
			4: tgt += Vector2(cos(_time * 0.82 + ph) * 46.0, sin(_time * 1.32 + ph) * 34.0)
			5: tgt += Vector2(sin(_time * 1.18 + ph) * 60.0, cos(_time * 0.74 + ph) * 38.0)
			_: tgt += Vector2(sin(_time * 0.36 + ph) * 24.0, cos(_time * 0.44 + ph) * 18.0)

		var cur: Vector2 = _c_pos[i]
		var vel: Vector2 = _c_vel[i]
		var d_hero: Vector2 = cur - hero_pos
		var d_hero_sq: float = d_hero.length_squared()
		if d_hero_sq < 28900.0 and d_hero_sq > 1.0:
			var dn: Vector2 = d_hero / sqrt(d_hero_sq)
			var wake_boost: float = 1.0 + clampf(sqrt(hero_speed_sq) / 420.0, 0.0, 1.4)
			vel += dn * (155.0 * wake_boost * sdt)
			if hero_speed_sq > 12000.0:
				var perp := Vector2(-_hero_vel_est.y, _hero_vel_est.x).normalized()
				var side_s: float = 1.0 if d_hero.dot(perp) >= 0.0 else -1.0
				vel += perp * (side_s * 95.0 * sdt)
		if _wind_strength > 0.05:
			var dw: Vector2 = cur - _wind_pos
			var dw_sq: float = dw.length_squared()
			if dw_sq < 90000.0:
				var falloff: float = 1.0 - sqrt(dw_sq) / 300.0
				vel += _wind_dir * (240.0 * _wind_strength * falloff * sdt)
		vel += ((tgt - cur) * 2.4 - vel * 2.6) * sdt
		_c_pos[i] = cur + vel * sdt
		_c_vel[i] = vel

	# 2. 36 streamlines locales guidées par le champ vectoriel du domaine actif
	var dir_blend: float = minf(1.0, sdt * 2.8)
	for i in range(MAX_STREAMLINES):
		var sp: Vector2 = _s_pos[i]
		var rel: Vector2 = sp - hero_pos
		if teleported:
			sp = hero_pos + Vector2(wrapf(rel.x, -780.0, 780.0), wrapf(rel.y, -460.0, 460.0))
			_s_push[i] = Vector2.ZERO
			_s_dir[i] = _field_flow_dir(sp, _cur_dom_idx)
		else:
			if rel.x > 820.0: sp.x -= 1640.0
			elif rel.x < -820.0: sp.x += 1640.0
			if rel.y > 490.0: sp.y -= 980.0
			elif rel.y < -490.0: sp.y += 980.0
		var flow: Vector2 = _field_flow_dir(sp, _cur_dom_idx)
		var cur_dir: Vector2 = _s_dir[i].lerp(flow, dir_blend).normalized()
		_s_dir[i] = cur_dir

		var push: Vector2 = _s_push[i]
		if _wind_strength > 0.05:
			var dw_s: Vector2 = sp - _wind_pos
			var dw_s_sq: float = dw_s.length_squared()
			if dw_s_sq < 144400.0:
				var f_s: float = 1.0 - sqrt(dw_s_sq) / 380.0
				push += _wind_dir * (145.0 * _wind_strength * f_s * sdt)
		elif hero_speed_sq > 22500.0:
			var dh_s: Vector2 = sp - hero_pos
			if dh_s.length_squared() < 32400.0:
				push += _hero_vel_est.normalized() * (42.0 * sdt)
		push = push.lerp(Vector2.ZERO, minf(1.0, sdt * 3.2))
		_s_push[i] = push
		_s_pos[i] = sp + (cur_dir * 28.0 + push) * sdt


func fill_lines(
	pts_out: PackedVector2Array,
	col_out: PackedColorArray,
	cam_pos: Vector2,
	vis_rect: Rect2,
	accent: Color,
	focus_mult: float,
	include_streamlines: bool = true
) -> void:
	pts_out.clear()
	col_out.clear()

	# A. 36 poussières stellaires en parallaxe 0.08× (1 éclat diagonal net par étoile -> -67 % sommets)
	var half_x: float = maxf(760.0, vis_rect.size.x * 0.52)
	var half_y: float = maxf(440.0, vis_rect.size.y * 0.52)
	var par_x: float = cam_pos.x * 0.08
	var par_y: float = cam_pos.y * 0.08
	var base_star := Color(0.80, 0.87, 0.98, 1.0).lerp(accent, 0.22)
	for i in range(MAX_STARDUST):
		var sd: Vector2 = _d_seed[i]
		var rx: float = wrapf(sd.x * half_x - par_x, -half_x, half_x)
		var ry: float = wrapf(sd.y * half_y - par_y, -half_y, half_y)
		var wp := Vector2(cam_pos.x + rx, cam_pos.y + ry)
		var tw: float = 0.52 + 0.48 * sin(_time * 1.05 + _d_phase[i])
		var r: float = _d_size[i] * (0.78 + 0.22 * tw)
		var a: float = (0.12 + 0.14 * tw) * focus_mult
		var c := Color(base_star.r, base_star.g, base_star.b, a)
		pts_out.append(Vector2(wp.x - r, wp.y - r)); pts_out.append(Vector2(wp.x + r, wp.y + r)); col_out.append(c)

	# A2. Poussière stellaire dorée de boussole vers l'Ouest (après Acte 0 -> Autel 1 Algèbre)
	if west_guide_active and vis_rect.end.x > -1220.0 and vis_rect.position.x < 120.0 and vis_rect.end.y > -160.0 and vis_rect.position.y < 80.0:
		for wi in range(10):
			var u_w: float = fmod(_time * 0.24 + float(wi) * 0.10, 1.0)
			var wx: float = lerpf(-24.0, -1160.0, u_w)
			var wy: float = -48.0 + sin(u_w * TAU * 2.0 + float(wi) * 0.7) * 18.0
			var wpos := Vector2(wx, wy)
			if not vis_rect.has_point(wpos):
				continue
			var env: float = sin(u_w * PI)
			var wc := Color(MathField.COL_GOLD.r, MathField.COL_GOLD.g, MathField.COL_GOLD.b, (0.28 + 0.54 * env) * focus_mult)
			# Petit chevron doré pointé vers l'Ouest + traînée lumineuse
			pts_out.append(wpos + Vector2(6.0, -4.5)); pts_out.append(wpos); col_out.append(wc)
			pts_out.append(wpos + Vector2(6.0, 4.5)); pts_out.append(wpos); col_out.append(wc)
			pts_out.append(wpos + Vector2(4.0, 0.0)); pts_out.append(wpos + Vector2(18.0, 0.0)); col_out.append(Color(wc.r, wc.g, wc.b, wc.a * 0.55))

	# B. 36 streamlines locales (opacité 6–13 % + micro-flèches directionnelles ; ignorées au grand dézoom)
	if include_streamlines:
		var s_base_a: float = 0.135 * focus_mult
		var s_r2: float = 780.0 * 780.0
		var inv_sr: float = 1.0 / 780.0
		for i in range(MAX_STREAMLINES):
			var sp: Vector2 = _s_pos[i]
			if not vis_rect.has_point(sp):
				continue
			var d2: float = sp.distance_squared_to(cam_pos)
			if d2 > s_r2:
				continue
			var edge_f: float = clampf(1.0 - sqrt(d2) * inv_sr, 0.0, 1.0)
			var push_v: Vector2 = _s_push[i]
			var sd_v: Vector2 = (_s_dir[i] + push_v * 0.018).normalized()
			var hl: float = _s_len[i] * 0.5
			var pulse: float = 0.52 + 0.48 * sin(_time * 1.5 + _s_phase[i])
			var boost: float = 1.0 + clampf(push_v.length() * 0.015, 0.0, 0.85)
			var sc := Color(accent.r, accent.g, accent.b, minf(0.24, s_base_a * pulse * edge_f * boost))
			var p0: Vector2 = sp - sd_v * hl
			var p1: Vector2 = sp + sd_v * hl
			pts_out.append(p0); pts_out.append(p1); col_out.append(sc)
			if (i & 1) == 0:
				var perp := Vector2(-sd_v.y, sd_v.x)
				var ah := p1 - sd_v * 5.0
				pts_out.append(p1); pts_out.append(ah + perp * 2.6); col_out.append(sc)
				pts_out.append(p1); pts_out.append(ah - perp * 2.6); col_out.append(sc)

	# C. 48 créatures géométriques passives culled par frustum
	var phase_4d_a: float = 0.72 + 0.28 * cos(_last_w_val * PI + float(_last_k_val) * 0.9)
	for i in range(MAX_CREATURES):
		var cp: Vector2 = _c_pos[i]
		if not vis_rect.has_point(cp):
			continue
		var di: int = _c_domain[i]
		var r: float = 6.8 * _c_sc[i]
		var cc: Color = _c_col[i]
		cc.a *= focus_mult
		if di == 3:
			cc.a *= phase_4d_a
		var ph: float = _time * 1.55 + _c_phase[i]
		match di:
			0, 6: # Luciole de Coordonnées (losange + micro-croix interne scintillante)
				var rx: float = r * 0.74
				pts_out.append(cp + Vector2(0.0, -r)); pts_out.append(cp + Vector2(rx, 0.0)); col_out.append(cc)
				pts_out.append(cp + Vector2(rx, 0.0)); pts_out.append(cp + Vector2(0.0, r)); col_out.append(cc)
				pts_out.append(cp + Vector2(0.0, r)); pts_out.append(cp + Vector2(-rx, 0.0)); col_out.append(cc)
				pts_out.append(cp + Vector2(-rx, 0.0)); pts_out.append(cp + Vector2(0.0, -r)); col_out.append(cc)
				var c_in := Color(1.0, 0.97, 0.88, cc.a * (0.45 + 0.45 * sin(ph * 1.8)))
				var ir: float = r * 0.36
				pts_out.append(cp + Vector2(-ir, 0.0)); pts_out.append(cp + Vector2(ir, 0.0)); col_out.append(c_in)
				pts_out.append(cp + Vector2(0.0, -ir)); pts_out.append(cp + Vector2(0.0, ir)); col_out.append(c_in)
			1: # Papillon de Lissajous (vrai « 8 » harmonique battant des ailes)
				var flap: float = 0.65 + 0.35 * sin(ph * 2.6)
				var wx: float = r * 1.45
				var wy: float = r * 0.95 * flap
				var l0 := cp + Vector2(-wx, -wy * 0.55)
				var l1 := cp + Vector2(-wx * 0.48, wy * 0.85)
				var r0 := cp + Vector2(wx, -wy * 0.55)
				var r1 := cp + Vector2(wx * 0.48, wy * 0.85)
				pts_out.append(cp); pts_out.append(l0); col_out.append(cc)
				pts_out.append(l0); pts_out.append(l1); col_out.append(cc)
				pts_out.append(l1); pts_out.append(cp); col_out.append(cc)
				pts_out.append(cp); pts_out.append(r0); col_out.append(cc)
				pts_out.append(r0); pts_out.append(r1); col_out.append(cc)
				pts_out.append(r1); pts_out.append(cp); col_out.append(cc)
			2: # Micro-Satellites Orbitaux (paire en orbite elliptique cyan-blanc)
				var oa := Vector2(cos(ph * 1.45) * r * 1.25, sin(ph * 1.45) * r * 0.72)
				var c_dim := Color(cc.r, cc.g, cc.b, cc.a * 0.45)
				var e0 := cp + Vector2(r * 1.25, 0.0)
				var e1 := cp + Vector2(0.0, r * 0.72)
				var e2 := cp + Vector2(-r * 1.25, 0.0)
				var e3 := cp + Vector2(0.0, -r * 0.72)
				pts_out.append(e0); pts_out.append(e1); col_out.append(c_dim)
				pts_out.append(e1); pts_out.append(e2); col_out.append(c_dim)
				pts_out.append(e2); pts_out.append(e3); col_out.append(c_dim)
				pts_out.append(e3); pts_out.append(e0); col_out.append(c_dim)
				var sa: Vector2 = cp + oa
				var sb: Vector2 = cp - oa
				var cw := Color(0.95, 0.98, 1.0, cc.a)
				pts_out.append(sa + Vector2(-2.2, 0.0)); pts_out.append(sa + Vector2(2.2, 0.0)); col_out.append(cw)
				pts_out.append(sb + Vector2(-2.2, 0.0)); pts_out.append(sb + Vector2(2.2, 0.0)); col_out.append(cc)
			3: # Micro-Cube / Polyèdre 4D (cadre double filaire tournant)
				var a1: float = ph * 0.65 + _last_w_val * 1.2
				var r_in: float = r * (0.48 + 0.18 * sin(ph))
				var p0 := cp + Vector2.from_angle(a1) * r
				var p1 := cp + Vector2.from_angle(a1 + PI * 0.5) * r
				var p2 := cp + Vector2.from_angle(a1 + PI) * r
				var p3 := cp + Vector2.from_angle(a1 + PI * 1.5) * r
				pts_out.append(p0); pts_out.append(p1); col_out.append(cc)
				pts_out.append(p1); pts_out.append(p2); col_out.append(cc)
				pts_out.append(p2); pts_out.append(p3); col_out.append(cc)
				pts_out.append(p3); pts_out.append(p0); col_out.append(cc)
				var c4 := Color(MathField.COL_CPLX.r, MathField.COL_CPLX.g, MathField.COL_CPLX.b, cc.a * 0.78)
				var q0 := cp + Vector2.from_angle(-a1) * r_in
				var q2 := cp + Vector2.from_angle(-a1 + PI) * r_in
				pts_out.append(p0); pts_out.append(q0); col_out.append(c4)
				pts_out.append(p2); pts_out.append(q2); col_out.append(c4)
			4: # Éclat de Koch / Triangle fractal se dédoublant
				var split: float = maxf(0.0, sin(ph * 0.85)) * r * 0.35
				var v0 := cp + Vector2.from_angle(ph * 0.55) * r
				var v1 := cp + Vector2.from_angle(ph * 0.55 + 2.094) * r
				var v2 := cp + Vector2.from_angle(ph * 0.55 + 4.188) * r
				pts_out.append(v0); pts_out.append(v1); col_out.append(cc)
				pts_out.append(v1); pts_out.append(v2); col_out.append(cc)
				pts_out.append(v2); pts_out.append(v0); col_out.append(cc)
				if split > 0.4:
					var cg := Color(MathField.COL_GOLD.r, MathField.COL_GOLD.g, MathField.COL_GOLD.b, cc.a * 0.80)
					var m0 := (v0 + v1) * 0.5 + (v0 - cp).normalized() * split
					var m1 := (v1 + v2) * 0.5 + (v1 - cp).normalized() * split
					var m2 := (v2 + v0) * 0.5 + (v2 - cp).normalized() * split
					pts_out.append(m0); pts_out.append(m1); col_out.append(cg)
					pts_out.append(m1); pts_out.append(m2); col_out.append(cg)
					pts_out.append(m2); pts_out.append(m0); col_out.append(cg)
			_: # Anneau de Phase / Ruban de Möbius ∞ miniature
				var tw_y: float = sin(ph * 1.2) * (r * 0.42)
				var l0 := cp + Vector2(-r * 1.22, tw_y)
				var l1 := cp + Vector2(r * 1.22, -tw_y)
				var top := cp + Vector2(0.0, -r * 0.48)
				var bot := cp + Vector2(0.0, r * 0.48)
				pts_out.append(l0); pts_out.append(top); col_out.append(cc)
				pts_out.append(top); pts_out.append(l1); col_out.append(cc)
				pts_out.append(l1); pts_out.append(bot); col_out.append(cc)
				pts_out.append(bot); pts_out.append(l0); col_out.append(cc)
				pts_out.append(top); pts_out.append(bot); col_out.append(Color(0.94, 0.98, 1.0, cc.a * 0.52))
