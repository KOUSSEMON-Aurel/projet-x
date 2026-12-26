class_name EulerLivingActor
extends Node2D

## Personnage vivant e^(iπ) + constantes vivantes finales (φ, δ, ζ).
## Fidèle à Animation vs. Math (refs 01:40, 04:10, 12:12, 12:42, 13:32) :
##   - 'e' mathématique toujours lisible à l'endroit (ZÉRO miroir 'ϑ' !),
##     exprimant sa direction par l'inclinaison du corps, l'arc des bonds et les ondes de gazouillis,
##     avec sa couronne exposant 'iπ' nichée proprement en haut à droite de 'e' !
##   - Squash & stretch fluide, bonds paraboliques, frissons, gazouillis visuels (chirp rings).

enum Mood {
	IDLE = 0,
	STARTLED = 1,
	HOP_FLEE = 2,
	PINNED = 3,
	FIGHT_BOUNCE = 4,
	TAYLOR_MORPH = 5,
	EXHAUSTED_LIE = 6,
	TRUCE_NOD = 7,
	TUMBLE = 8,
	HAPPY_CHIRP = 9,
	SHIVER_SCARED = 10,
}

var glyph_body: String = "e"
var glyph_crown: String = "iπ"
var font_size: int = 112
var facing: float = 1.0
var actor_alpha: float = 1.0
var ink_invert: float = 0.0
var aura_glow: float = 0.0
var chirp_t_hit: float = -10.0   # Si t dans [chirp_t_hit, chirp_t_hit + 0.36], dessine des ondes de gazouillis !

var _squash := Vector2.ONE
var _body_rot: float = 0.0
var _body_off := Vector2.ZERO
var _crown_off := Vector2.ZERO
var _crown_rot: float = 0.0
var _taylor_u: float = 0.0
var _anim_t: float = 0.0


func set_character(body: String, crown: String, size_px: int = 112) -> void:
	glyph_body = body
	glyph_crown = crown
	font_size = size_px


func set_mood(mood: int, t_anim: float, facing_dir: float = 1.0, param: float = 0.0) -> void:
	facing = 1.0 if facing_dir >= 0.0 else -1.0
	var t: float = t_anim
	_anim_t = t
	_squash = Vector2.ONE
	_body_rot = 0.0
	_body_off = Vector2.ZERO
	_crown_off = Vector2.ZERO
	_crown_rot = 0.0
	_taylor_u = 0.0

	match mood:
		Mood.IDLE:
			var b: float = sin(t * 3.1)
			_squash = Vector2(1.0 - b * 0.04, 1.0 + b * 0.045)
			_body_off = Vector2(0.0, -absf(b) * 2.5)
			_crown_off = Vector2(0.0, -sin(t * 3.1 - 0.45) * 3.5)
			_crown_rot = sin(t * 2.2) * 0.04
		Mood.STARTLED:
			var j: Vector2 = MathTokenActor.jitter_vec(t, 28.0, 3.8 * (1.0 - clampf(param, 0.0, 1.0) * 0.5), 3.1)
			_squash = Vector2(0.84, 1.22)
			_body_off = Vector2(0.0, -18.0 * sin(clampf(param, 0.0, 1.0) * PI)) + j
			_body_rot = -0.14 * facing
			_crown_off = Vector2(2.0, -12.0)
			_crown_rot = -0.18 * facing
		Mood.HOP_FLEE:
			var ph: float = fposmod(t * 3.8, 1.0)
			var arc: float = 4.0 * ph * (1.0 - ph)
			var sq: float = 1.0 - 0.24 * cos(ph * TAU)
			_squash = Vector2(1.0 / sqrt(maxf(0.55, sq)), sqrt(maxf(0.55, sq)))
			_body_off = Vector2(0.0, -arc * 48.0)
			_body_rot = (0.16 - ph * 0.30) * facing
			_crown_off = Vector2(-4.0 * facing, -arc * 7.0 + 2.0)
			_crown_rot = -0.12 * facing
		Mood.PINNED:
			var struggle: float = sin(t * 28.0)
			_squash = Vector2(1.24 + struggle * 0.06, 0.66 - struggle * 0.05)
			_body_rot = -0.38 * facing + struggle * 0.08
			_body_off = Vector2(struggle * 3.5, 16.0)
			_crown_off = Vector2(4.0 + struggle * 3.0, 10.0)
			_crown_rot = 0.22 * struggle
		Mood.FIGHT_BOUNCE:
			var ph: float = sin(t * 9.5)
			_squash = Vector2(1.0 + ph * 0.11, 1.0 - ph * 0.11)
			_body_off = Vector2(0.0, -absf(ph) * 16.0)
			_body_rot = 0.12 * facing
			_crown_off = Vector2(0.0, -5.0 + ph * 4.0)
		Mood.TAYLOR_MORPH:
			_taylor_u = clampf(param, 0.0, 1.0)
			var p: float = sin(t * 14.0) * 0.06
			_squash = Vector2(1.0 + p, 1.0 - p)
			_body_off = Vector2(0.0, -10.0 * _taylor_u)
		Mood.EXHAUSTED_LIE:
			var br: float = sin(t * 1.9) * 0.03
			_squash = Vector2(1.12 + br, 0.84 - br)
			_body_rot = -1.10 * facing
			_body_off = Vector2(0.0, 18.0)
			_crown_off = Vector2(-6.0, 14.0)
			_crown_rot = -0.45 * facing
		Mood.TRUCE_NOD:
			var nod: float = sin(t * 3.6) * clampf(param, 0.0, 1.0)
			_squash = Vector2(1.0 + nod * 0.05, 1.0 - nod * 0.05)
			_body_rot = (0.05 + nod * 0.14) * facing
			_body_off = Vector2(0.0, nod * 3.5)
			_crown_off = Vector2(nod * 3.0, nod * 4.0)
			_crown_rot = nod * 0.10 * facing
		Mood.TUMBLE:
			_body_rot = param
			_squash = Vector2(0.96, 1.04)
			_crown_off = Vector2(sin(param) * 5.0, cos(param) * 5.0)
			_crown_rot = param * 0.55
		Mood.HAPPY_CHIRP:
			var hop: float = absf(sin(t * 6.8))
			_squash = Vector2(1.0 - hop * 0.12, 1.0 + hop * 0.14)
			_body_off = Vector2(0.0, -hop * 20.0)
			_body_rot = sin(t * 6.8) * 0.10
			_crown_off = Vector2(0.0, -hop * 6.0)
		Mood.SHIVER_SCARED:
			var j: Vector2 = MathTokenActor.jitter_vec(t, 36.0, 3.2, 7.9)
			_squash = Vector2(1.06, 0.92)
			_body_off = Vector2(0.0, 4.0) + j
			_crown_off = j * 0.7

	queue_redraw()


func _draw() -> void:
	if actor_alpha <= 0.005:
		return
	var col: Color = Color.WHITE.lerp(Color(0.05, 0.06, 0.08, 1.0), clampf(ink_invert, 0.0, 1.0))
	col.a *= clampf(actor_alpha, 0.0, 1.0)

	if aura_glow > 0.01 and ink_invert < 0.5:
		var halo_tex: Texture2D = preload("res://labo/assets/soft_halo.png")
		var r: float = float(font_size) * 0.92
		var hc := Vector2(0.0, -float(font_size) * 0.38) + _body_off
		draw_texture_rect(halo_tex, Rect2(hc - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, Color(1.0, 1.0, 1.0, clampf(aura_glow, 0.0, 1.0) * 0.20 * actor_alpha))

	var base_y: float = -float(font_size) * 0.38
	var body_center := Vector2(0.0, base_y) + _body_off

	if _taylor_u > 0.02:
		var e_a: float = clampf(1.0 - _taylor_u * 1.4, 0.0, 1.0)
		var sig_a: float = clampf((_taylor_u - 0.15) / 0.85, 0.0, 1.0)
		if e_a > 0.01:
			MathGlyphEngine.draw_glyph(self, glyph_body, body_center, font_size, Color(col.r, col.g, col.b, col.a * e_a), true, Vector2(_squash.x, _squash.y), _body_rot)
		if sig_a > 0.01:
			var s_sc: float = MathTokenActor.ease_out_back(sig_a, 1.4)
			MathGlyphEngine.draw_sigma_series(self, body_center + Vector2(20.0, -18.0), int(round(float(font_size) * 1.45)), "n=0", "∞", "(iπ)ⁿ", "n!", Color(col.r, col.g, col.b, col.a * sig_a), s_sc, 0.0)
		return

	# Corps 'e' toujours lisible à l'endroit (jamais inversé en 'ϑ' !) ou φ / δ / ζ
	var use_it: bool = (glyph_body == "e")
	MathGlyphEngine.draw_glyph(self, glyph_body, body_center, font_size, col, use_it, _squash, _body_rot)

	# Couronne exposant (ex: 'iπ', 'xiπ') mesurée et nichée proprement en haut à droite de 'e'
	if not glyph_crown.is_empty():
		var crown_sz: int = maxi(10, int(round(float(font_size) * 0.46)))
		var body_sz_px: Vector2 = MathGlyphEngine.measure(glyph_body, font_size, use_it)
		var crown_sz_px: Vector2 = MathGlyphEngine.measure(glyph_crown, crown_sz, false)
		var anchor_local := Vector2(
			body_sz_px.x * 0.43 * _squash.x + crown_sz_px.x * 0.45,
			-float(font_size) * 0.39 * _squash.y
		).rotated(_body_rot)
		var crown_pos := body_center + anchor_local + _crown_off
		MathGlyphEngine.draw_glyph(self, glyph_crown, crown_pos, crown_sz, col, false, Vector2.ONE, _body_rot * 0.55 + _crown_rot)

	# Ondes de gazouillis visuelles (chirp rings)
	if _anim_t >= chirp_t_hit and _anim_t <= chirp_t_hit + 0.36:
		CinemaVFX.draw_chirp_rings(self, body_center + Vector2(float(font_size) * 0.42 * facing, -float(font_size) * 0.25), _anim_t, chirp_t_hit, 0.36, facing, col)
