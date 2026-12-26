class_name CinemaVFX
extends RefCounted

## Bibliothèque VFX cinématographiques haute lisibilité (esprit Animation vs. Math) :
##   - Éclats d'impact (starbursts, anneaux de choc, étincelles radiales, 1-2 frames flash)
##   - Arcs de vitesse / smears d'épée et de parade 90°
##   - Poussières de réception / dérapage au sol
##   - Ondes sonores visuelles ("chirps") autour de e^(iπ), φ, δ, ζ
##   - Rayons hélicoïdaux cos/i·sin & boucliers translucides du Cercle Unité
## 100 % déterministe (fonction pure de t).


static func draw_impact_burst(
	ci: CanvasItem,
	pos: Vector2,
	t: float,
	t_hit: float,
	dur: float = 0.28,
	radius: float = 68.0,
	col: Color = Color.WHITE,
	rays: int = 10,
	seed_val: float = 1.0
) -> void:
	if t < t_hit or t > t_hit + dur:
		return
	var u: float = clampf((t - t_hit) / maxf(0.01, dur), 0.0, 1.0)
	var ease_u: float = MathTokenActor.ease_out_cubic(u)
	var fade: float = (1.0 - u) * (1.0 - u * 0.4)

	# 1. Cœur flash bref sur les 2 premières frames
	if u < 0.26:
		var fu: float = 1.0 - u / 0.26
		ci.draw_circle(pos, radius * 0.36 * fu, Color(col.r, col.g, col.b, col.a * 0.92 * fu))

	# 2. Anneau de choc fin et net
	var ring_r: float = lerpf(radius * 0.18, radius * 1.15, ease_u)
	var ring_w: float = maxf(1.2, (1.0 - u) * 4.2)
	ci.draw_arc(pos, ring_r, 0.0, TAU, 36, Color(col.r, col.g, col.b, col.a * 0.85 * fade), ring_w, true)

	# 3. Rayons d'impact radiaux façon anime / Alan Becker
	for i in range(rays):
		var a: float = TAU * float(i) / float(rays) + MathTokenActor.hash11(float(i) * 11.3 + seed_val) * 0.35
		var d := Vector2(cos(a), sin(a))
		var r_len: float = radius * (0.55 + 0.55 * MathTokenActor.hash11(float(i) * 23.7 + seed_val))
		var p0 := pos + d * lerpf(radius * 0.08, r_len * 0.82, ease_u)
		var p1 := pos + d * lerpf(r_len * 0.42, r_len * 1.18, ease_u)
		var w: float = maxf(1.2, (1.0 - u) * (3.6 if i % 2 == 0 else 2.2))
		ci.draw_line(p0, p1, Color(col.r, col.g, col.b, col.a * fade), w, true)


static func draw_shockwave_ring(
	ci: CanvasItem,
	pos: Vector2,
	t: float,
	t_hit: float,
	dur: float = 0.45,
	r_max: float = 120.0,
	col: Color = Color.WHITE,
	width_max: float = 4.0
) -> void:
	if t < t_hit or t > t_hit + dur:
		return
	var u: float = clampf((t - t_hit) / maxf(0.01, dur), 0.0, 1.0)
	var r: float = lerpf(8.0, r_max, MathTokenActor.ease_out_cubic(u))
	var fade: float = pow(1.0 - u, 1.4)
	ci.draw_arc(pos, r, 0.0, TAU, 48, Color(col.r, col.g, col.b, col.a * fade), maxf(1.0, width_max * (1.0 - u * 0.7)), true)


static func draw_dust_puff(
	ci: CanvasItem,
	pos: Vector2,
	dir_x: float,
	t: float,
	t_hit: float,
	dur: float = 0.42,
	col: Color = Color(0.82, 0.85, 0.92, 0.55)
) -> void:
	if t < t_hit or t > t_hit + dur:
		return
	var u: float = clampf((t - t_hit) / maxf(0.01, dur), 0.0, 1.0)
	var eu: float = MathTokenActor.ease_out_cubic(u)
	var fade: float = (1.0 - u) * (1.0 - u * 0.3)
	for i in range(4):
		var fi: float = float(i)
		var ox: float = dir_x * (12.0 + fi * 16.0) * eu + (fi - 1.5) * 8.0 * eu
		var oy: float = -absf(sin(fi * 1.4 + 0.5)) * 18.0 * eu - 4.0
		var rad: float = lerpf(4.0, 14.0 - fi * 1.6, eu)
		ci.draw_arc(pos + Vector2(ox, oy), maxf(2.0, rad), 0.0, TAU, 14, Color(col.r, col.g, col.b, col.a * fade), 1.6, true)


static func draw_slash_arc(
	ci: CanvasItem,
	center: Vector2,
	radius: float,
	a0: float,
	a1: float,
	t: float,
	t_hit: float,
	dur: float = 0.20,
	col: Color = Color.WHITE,
	thickness: float = 7.5
) -> void:
	if t < t_hit or t > t_hit + dur:
		return
	var u: float = clampf((t - t_hit) / maxf(0.01, dur), 0.0, 1.0)
	var fade: float = 1.0 - u * u
	var head_u: float = minf(1.0, u * 2.2)
	var tail_u: float = clampf((u - 0.18) / 0.82, 0.0, 1.0)
	if head_u <= tail_u + 0.02:
		return
	var segs: int = 16
	for s in range(segs):
		var f0: float = lerpf(tail_u, head_u, float(s) / float(segs))
		var f1: float = lerpf(tail_u, head_u, float(s + 1) / float(segs))
		var ang0: float = lerpf(a0, a1, f0)
		var ang1: float = lerpf(a0, a1, f1)
		var taper: float = sin(float(s + 1) / float(segs) * PI)
		var p0 := center + Vector2(cos(ang0), sin(ang0)) * radius
		var p1 := center + Vector2(cos(ang1), sin(ang1)) * radius
		ci.draw_line(p0, p1, Color(col.r, col.g, col.b, col.a * fade * (0.35 + 0.65 * taper)), maxf(1.2, thickness * taper * (1.0 - u * 0.45)), true)


static func draw_chirp_rings(
	ci: CanvasItem,
	pos: Vector2,
	t: float,
	t_chirp: float,
	dur: float = 0.36,
	facing: float = 1.0,
	col: Color = Color.WHITE
) -> void:
	## Petites ondes de voix musicales quand e^(iπ), φ, δ, ζ gazouillent !
	if t < t_chirp or t > t_chirp + dur:
		return
	var u: float = clampf((t - t_chirp) / maxf(0.01, dur), 0.0, 1.0)
	var base_a: float = -0.35 if facing >= 0.0 else (PI + 0.35)
	for k in range(2):
		var ku: float = clampf(u * 1.25 - float(k) * 0.22, 0.0, 1.0)
		if ku <= 0.01 or ku >= 0.99:
			continue
		var r: float = lerpf(16.0, 56.0, MathTokenActor.ease_out_cubic(ku))
		var fa: float = (1.0 - ku) * 0.82
		ci.draw_arc(pos, r, base_a - 0.55, base_a + 0.55, 14, Color(col.r, col.g, col.b, col.a * fa), 2.2, true)


static func draw_speed_lines(
	ci: CanvasItem,
	center: Vector2,
	dir: Vector2,
	t: float,
	intensity: float,
	span: float = 420.0,
	col: Color = Color.WHITE
) -> void:
	if intensity <= 0.01:
		return
	var d: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	var perp := Vector2(-d.y, d.x)
	for i in range(14):
		var fi: float = float(i)
		var off: float = (MathTokenActor.hash11(fi * 17.3) - 0.5) * span
		var ph: float = fposmod(t * 4.8 + MathTokenActor.hash11(fi * 9.7), 1.0)
		var dist: float = lerpf(-span * 0.9, span * 0.9, ph)
		var ln: float = 65.0 + MathTokenActor.hash11(fi * 29.1) * 140.0
		var p0 := center + perp * off + d * dist
		var p1 := p0 + d * ln
		var a: float = sin(ph * PI) * 0.38 * clampf(intensity, 0.0, 1.0)
		ci.draw_line(p0, p1, Color(col.r, col.g, col.b, col.a * a), 1.8, true)


static func draw_helix_beam(
	ci: CanvasItem,
	p0: Vector2,
	p1: Vector2,
	t: float,
	width: float = 44.0,
	intensity: float = 1.0,
	col: Color = Color.WHITE
) -> void:
	## Super-rayon mathématique fidèle à Animation vs. Math (Acte 11) :
	## faisceau blanc translucide parcouru par deux sinusoïdes cos & i·sin !
	if intensity <= 0.01:
		return
	var d: Vector2 = p1 - p0
	var length: float = d.length()
	if length < 4.0:
		return
	var dir: Vector2 = d / length
	var perp := Vector2(-dir.y, dir.x)
	var a: float = clampf(intensity, 0.0, 1.0)

	# Enveloppe lumineuse douce
	ci.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.16 * a), width * 2.1, true)
	ci.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.38 * a), width * 1.05, true)
	ci.draw_line(p0, p1, Color(col.r, col.g, col.b, 0.95 * a), maxf(3.0, width * 0.24), true)

	# Deux ondes cos & sin entrelacées dans le rayon
	var segs: int = clampi(int(length / 18.0), 16, 80)
	var prev_a := p0
	var prev_b := p0
	for s in range(1, segs + 1):
		var u: float = float(s) / float(segs)
		var base_p: Vector2 = p0.lerp(p1, u)
		var env: float = minf(1.0, u * 8.0) * minf(1.0, (1.0 - u) * 8.0)
		var ph: float = u * length * 0.045 - t * 18.0
		var cur_a := base_p + perp * (sin(ph) * width * 0.52 * env)
		var cur_b := base_p + perp * (cos(ph) * width * 0.52 * env)
		ci.draw_line(prev_a, cur_a, Color(col.r, col.g, col.b, 0.92 * a), 2.4, true)
		ci.draw_line(prev_b, cur_b, Color(col.r, col.g, col.b, 0.65 * a), 1.8, true)
		prev_a = cur_a
		prev_b = cur_b


static func draw_oval_shield(
	ci: CanvasItem,
	pos: Vector2,
	aim_dir: Vector2,
	radius_y: float = 58.0,
	hit_flash: float = 0.0,
	col: Color = Color.WHITE
) -> void:
	## Bouclier géométrique translucide (tranche de cercle) bloquant les tirs de Taylor !
	var ang: float = aim_dir.angle()
	var rx: float = radius_y * 0.36
	var pts := PackedVector2Array()
	var segs: int = 28
	for i in range(segs + 1):
		var a: float = TAU * float(i) / float(segs)
		var lp := Vector2(cos(a) * rx, sin(a) * radius_y).rotated(ang)
		pts.append(pos + lp)
	ci.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.14 + 0.24 * clampf(hit_flash, 0.0, 1.0)))
	ci.draw_polyline(pts, Color(col.r, col.g, col.b, 0.88), 2.8 + hit_flash * 2.0, true)


static func draw_function_shot(
	ci: CanvasItem,
	p0: Vector2,
	p1: Vector2,
	prog: float,
	col: Color = Color.WHITE
) -> void:
	## Projectile '= f(•)' : point lumineux filant sur une ondelette vers sa cible + anneau '0' à l'impact !
	var u: float = clampf(prog, 0.0, 1.0)
	var d: Vector2 = p1 - p0
	var length: float = d.length()
	if length < 2.0:
		return
	var dir: Vector2 = d / length
	var perp := Vector2(-dir.y, dir.x)
	if u < 0.78:
		var fu: float = u / 0.78
		var head: Vector2 = p0.lerp(p1, fu)
		var tail: Vector2 = p0.lerp(p1, maxf(0.0, fu - 0.32))
		var prev := tail
		for k in range(1, 10):
			var ku: float = float(k) / 9.0
			var bp: Vector2 = tail.lerp(head, ku)
			var cur := bp + perp * sin(ku * TAU * 1.5 + fu * 12.0) * 6.0 * ku
			ci.draw_line(prev, cur, Color(col.r, col.g, col.b, 0.35 + 0.60 * ku), 2.2, true)
			prev = cur
		ci.draw_circle(head, 5.5, col)
	else:
		# Impact : transforme la cible en '0' entouré d'un anneau radar qui s'efface !
		var iu: float = (u - 0.78) / 0.22
		var fa: float = 1.0 - iu
		ci.draw_arc(p1, lerpf(10.0, 48.0, MathTokenActor.ease_out_cubic(iu)), 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.85 * fa), 2.2, true)
		MathGlyphEngine.draw_glyph(ci, "0", p1, 56, Color(col.r, col.g, col.b, fa), false, Vector2.ONE * lerpf(1.25, 0.85, iu))


static func draw_asymptote_laser_beam(
	ci: CanvasItem,
	origin: Vector2,
	dir: Vector2,
	beam_len: float,
	t: float,
	intensity: float,
	asymptote_xs: PackedFloat32Array = PackedFloat32Array(),
	col: Color = Color.WHITE
) -> void:
	## Rayon laser blanc horizontal '= f(∞)' traversant des asymptotes verticales et des '0' étirés (ref 09:30, ref_570).
	if intensity <= 0.01 or col.a <= 0.004:
		return
	var a: float = clampf(intensity, 0.0, 1.0)
	var d: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	var end_p: Vector2 = origin + d * beam_len

	# 1. Halo radial doux au point d'émission
	var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
	var hr: float = 135.0 * (0.65 + 0.35 * a)
	ci.draw_texture_rect(halo_tex, Rect2(origin - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(col.r, col.g, col.b, 0.42 * a))

	# 2. Enveloppe lumineuse du faisceau + cœur blanc pur
	var flicker: float = 0.92 + 0.08 * sin(t * 42.0)
	ci.draw_line(origin, end_p, Color(col.r, col.g, col.b, 0.14 * a), 88.0 * a, true)
	ci.draw_line(origin, end_p, Color(col.r, col.g, col.b, 0.36 * a), 38.0 * a * flicker, true)
	ci.draw_line(origin, end_p, Color(col.r, col.g, col.b, 0.98 * a), 16.0 * a * flicker, true)

	# 3. Asymptotes verticales + '0' étirés le long du faisceau
	var xs: PackedFloat32Array = asymptote_xs
	if xs.is_empty():
		xs = PackedFloat32Array([725.0, 825.0, 915.0, 1005.0, 1075.0, 1140.0, 1195.0, 1245.0])
	for i in range(xs.size()):
		var bx: float = float(xs[i])
		var tilt_dx: float = -18.0
		ci.draw_line(Vector2(bx - tilt_dx, -10.0), Vector2(bx + tilt_dx, 730.0), Color(col.r, col.g, col.b, 0.18 * a), 14.0, true)
		ci.draw_line(Vector2(bx - tilt_dx, -10.0), Vector2(bx + tilt_dx, 730.0), Color(col.r, col.g, col.b, 0.92 * a), 3.0, true)
		var u_x: float = clampf((bx - origin.x) / maxf(1.0, end_p.x - origin.x), 0.0, 1.0)
		var cross_y: float = lerpf(origin.y, end_p.y, u_x)
		MathGlyphEngine.draw_glyph(ci, "0", Vector2(bx, cross_y), 76, Color(col.r, col.g, col.b, 0.92 * a), false, Vector2(0.84, 2.05))


static func draw_whiteout_blast(
	ci: CanvasItem,
	origin: Vector2,
	t: float,
	intensity: float,
	col: Color = Color.WHITE
) -> void:
	## Souffle d'explosion concentrique + rayons radiaux pour les transitions de clímax (11:08 / 11:22).
	if intensity <= 0.01 or col.a <= 0.004:
		return
	var u: float = clampf(intensity, 0.0, 1.0)
	var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
	var hr: float = lerpf(90.0, 620.0, MathTokenActor.ease_out_cubic(u))
	ci.draw_texture_rect(halo_tex, Rect2(origin - Vector2(hr, hr), Vector2(hr * 2.0, hr * 2.0)), false, Color(col.r, col.g, col.b, (1.0 - u * 0.35) * 0.85))
	for i in range(18):
		var a: float = TAU * float(i) / 18.0 + sin(t * 2.0 + float(i)) * 0.04
		var d := Vector2(cos(a), sin(a))
		var len_r: float = lerpf(60.0, 960.0, u) * (0.65 + 0.35 * MathTokenActor.hash11(float(i) * 19.1))
		ci.draw_line(origin + d * (24.0 * u), origin + d * len_r, Color(col.r, col.g, col.b, (1.0 - u * 0.45) * 0.72), lerpf(8.0, 2.2, u), true)
