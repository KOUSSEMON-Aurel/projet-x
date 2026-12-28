class_name StudioSecondOrderVec2
extends RefCounted

## Dynamique du 2nd ordre (t3ssel8r) inconditionnellement stable pour dt = 1/24 s.
## Paramètres :
##   f = fréquence naturelle (Hz) — réactivité
##   z = amortissement (0..1 sous-amorti / rebond, 1 critique, >1 sur-amorti)
##   r = réponse initiale (0 lisse, 1 réactif, >1 anticipation/overshoot)

var _xp := Vector2.ZERO
var _y := Vector2.ZERO
var _yd := Vector2.ZERO
var _k1: float = 0.0
var _k2: float = 0.0
var _k3: float = 0.0
var _initialized: bool = false


func _init(f: float = 4.2, z: float = 0.65, r: float = 1.2) -> void:
	configure(f, z, r)


func configure(f: float, z: float, r: float) -> void:
	var sf: float = maxf(0.1, f)
	_k1 = z / (PI * sf)
	_k2 = 1.0 / ((TAU * sf) * (TAU * sf))
	_k3 = r * z / (TAU * sf)


func reset(pos: Vector2) -> void:
	_xp = pos
	_y = pos
	_yd = Vector2.ZERO
	_initialized = true


func update(dt: float, target: Vector2) -> Vector2:
	if not _initialized or dt <= 0.00001:
		reset(target)
		return _y
	var xd: Vector2 = (target - _xp) / dt
	_xp = target
	var k2_stable: float = maxf(_k2, maxf(dt * dt * 0.5 + dt * _k1 * 0.5, dt * _k1))
	_y = _y + dt * _yd
	_yd = _yd + dt * (target + _k3 * xd - _y - _k1 * _yd) / k2_stable
	return _y


func get_value() -> Vector2:
	return _y
