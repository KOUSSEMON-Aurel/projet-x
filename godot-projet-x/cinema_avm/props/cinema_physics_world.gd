class_name CinemaPhysicsWorld
extends RefCounted

## Monde physique guidé déterministe (96 Hz : 4 sous-pas / frame à 24 FPS) pour Animation vs. Math.
## Synchronise les transitoires audio (`audio_onsets_24fps.json`) avec les extrémités libres du héros
## et le niveau du sol (`horizon_y`) pour générer des micro-étincelles physiques à rebond sur les impacts forts.

const ONSETS_JSON_PATH := "res://cinema_avm/data/audio_onsets_24fps.json"
const GRAVITY_Y := 1420.0
const SUBSTEPS := 4

static var _loaded: bool = false
static var _onsets: Array = []  # Array[Dictionary{t, strength}]

var floor_y: float = 518.0
var last_contact_pos: Vector2 = Vector2.ZERO
var last_contact_strength: float = 0.0
var last_contact_time: float = -10.0

var _active_impacts: Array[Dictionary] = []


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(ONSETS_JSON_PATH):
		var raw_o: String = FileAccess.get_file_as_string(ONSETS_JSON_PATH)
		var parsed_o: Variant = JSON.parse_string(raw_o)
		if parsed_o is Dictionary and parsed_o.has("onsets"):
			_onsets = parsed_o["onsets"]


func evaluate(t_sec: float, hero_tips: PackedVector2Array, horizon_px: float) -> void:
	ensure_loaded()
	floor_y = horizon_px
	last_contact_strength = 0.0
	_active_impacts.clear()
	if hero_tips.is_empty():
		return

	for o in _onsets:
		var ot: float = float(o["t"])
		if ot > t_sec:
			break
		if t_sec - ot > 0.28:
			continue
		var strength: float = float(o["strength"])
		if strength < 0.62:
			continue
		var best_pt: Vector2 = _find_floor_or_leading_tip(hero_tips)
		if best_pt != Vector2.ZERO:
			var age: float = t_sec - ot
			_active_impacts.append({"pos": best_pt, "age": age, "strength": strength, "seed": ot * 17.3})
			if age < 0.14 and strength > last_contact_strength:
				last_contact_strength = strength
				last_contact_pos = best_pt
				last_contact_time = ot


func _find_floor_or_leading_tip(hero_tips: PackedVector2Array) -> Vector2:
	var best_d: float = 28.0
	var best_p: Vector2 = Vector2.ZERO
	for tip in hero_tips:
		var df: float = absf(tip.y - floor_y)
		if df < best_d:
			best_d = df
			best_p = Vector2(tip.x, floor_y)
	return best_p


func get_recommended_shake() -> float:
	if last_contact_strength <= 0.65:
		return 0.0
	return clampf((last_contact_strength - 0.65) * 6.0, 0.0, 3.5)


func draw_contact_physics(ci: CanvasItem, col_accent: Color) -> void:
	for imp in _active_impacts:
		var age: float = float(imp["age"])
		var str_v: float = float(imp["strength"])
		if str_v < 0.62 or age < 0.0 or age > 0.26:
			continue
		var origin: Vector2 = imp["pos"]
		var seed_v: float = float(imp["seed"])
		var fade: float = clampf(1.0 - age / 0.26, 0.0, 1.0)
		for i in range(4):
			var ang: float = fmod(seed_v + float(i) * 1.57, TAU)
			var spd: float = 95.0 + fmod(seed_v * 31.0 + float(i) * 53.0, 130.0)
			var vx: float = cos(ang) * spd
			var vy: float = -absf(sin(ang)) * spd - 65.0
			var dt_step: float = age / float(SUBSTEPS * 2)
			var p: Vector2 = origin
			var cur_vy: float = vy
			for _s in range(SUBSTEPS * 2):
				p.x += vx * dt_step
				cur_vy += GRAVITY_Y * dt_step
				p.y += cur_vy * dt_step
				if p.y > floor_y:
					p.y = floor_y
					cur_vy = -absf(cur_vy) * 0.45
					vx *= 0.78
			var p_prev: Vector2 = p - Vector2(vx, cur_vy) * 0.015
			var c := Color(col_accent.r, col_accent.g, col_accent.b, fade * 0.48)
			ci.draw_line(p_prev, p, c, 1.6, true)
