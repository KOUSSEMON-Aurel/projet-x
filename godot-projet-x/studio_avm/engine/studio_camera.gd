class_name StudioCamera2D
extends Camera2D

## Caméra cinéma déterministe :
##   - Keyframes pos / zoom avec courbes StudioTimingCurves
##   - Punch directionnel & secousse amortie (horloge wall_time -> vit pendant le hitstop!)
##   - Contrôle du flash N&B d'impact (`impact_flash` 0..1)

var base_pos := Vector2(640.0, 360.0)
var base_zoom: float = 1.0
var impact_flash: float = 0.0

var _punch_off := Vector2.ZERO
var _punch_vel := Vector2.ZERO
var _trauma: float = 0.0
var _shake_phase: float = 0.0
var _keys: Array = []


func configure_keys(keys: Array) -> void:
	_keys = keys.duplicate(true)
	_keys.sort_custom(func(a, b) -> bool: return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))


func reset() -> void:
	_punch_off = Vector2.ZERO
	_punch_vel = Vector2.ZERO
	_trauma = 0.0
	_shake_phase = 0.0
	impact_flash = 0.0
	position = Vector2(640.0, 360.0)
	zoom = Vector2.ONE


func trigger_punch(impulse: Vector2, trauma_add: float = 0.45) -> void:
	_punch_vel += impulse
	_trauma = clampf(_trauma + trauma_add, 0.0, 1.0)


func trigger_flash(intensity: float = 1.0) -> void:
	impact_flash = maxf(impact_flash, clampf(intensity, 0.0, 1.0))


func evaluate(shot_t: float, wall_dt: float, follow_targets: Dictionary = {}) -> void:
	if _keys.is_empty():
		base_pos = Vector2(640.0, 360.0)
		base_zoom = 1.0
	elif _keys.size() == 1 or shot_t <= float(_keys[0].get("t", 0.0)):
		var k0: Dictionary = _keys[0]
		base_pos = _resolve_cam_pos(k0, follow_targets)
		base_zoom = maxf(0.25, float(k0.get("zoom", 1.0)))
	elif shot_t >= float(_keys[_keys.size() - 1].get("t", 0.0)):
		var kl: Dictionary = _keys[_keys.size() - 1]
		base_pos = _resolve_cam_pos(kl, follow_targets)
		base_zoom = maxf(0.25, float(kl.get("zoom", 1.0)))
	else:
		for i in range(_keys.size() - 1):
			var ka: Dictionary = _keys[i]
			var kb: Dictionary = _keys[i + 1]
			var ta: float = float(ka.get("t", 0.0))
			var tb: float = float(kb.get("t", ta + 0.001))
			if shot_t >= ta and shot_t <= tb:
				var u_lin: float = clampf((shot_t - ta) / maxf(0.0001, tb - ta), 0.0, 1.0)
				var u: float = StudioTimingCurves.eval(u_lin, str(kb.get("curve", "SMOOTH")))
				var pa: Vector2 = _resolve_cam_pos(ka, follow_targets)
				var pb: Vector2 = _resolve_cam_pos(kb, follow_targets)
				base_pos = pa.lerp(pb, u)
				base_zoom = maxf(0.25, lerpf(float(ka.get("zoom", 1.0)), float(kb.get("zoom", 1.0)), u))
				break

	if wall_dt > 0.00001:
		# Ressort amorti sur punch caméra
		var k_sp: float = 180.0
		var damp: float = 18.0
		var acc: Vector2 = -k_sp * _punch_off - damp * _punch_vel
		_punch_vel += acc * wall_dt
		_punch_off += _punch_vel * wall_dt
		_trauma = maxf(0.0, _trauma - wall_dt * 2.4)
		_shake_phase += wall_dt * 62.0
		impact_flash = maxf(0.0, impact_flash - wall_dt * 12.0)

	var shake_mag: float = _trauma * _trauma * 14.0
	var shake := Vector2(sin(_shake_phase * 1.13), cos(_shake_phase * 1.71)) * shake_mag
	position = base_pos + _punch_off + shake
	zoom = Vector2(base_zoom, base_zoom)


func _resolve_cam_pos(k: Dictionary, follow_targets: Dictionary) -> Vector2:
	if k.has("follow") and follow_targets.has(str(k["follow"])):
		var off_arr: Array = k.get("offset", [0.0, -70.0])
		return (follow_targets[str(k["follow"])] as Vector2) + Vector2(float(off_arr[0]), float(off_arr[1]))
	var p_arr: Array = k.get("pos", [640.0, 360.0])
	return Vector2(float(p_arr[0]), float(p_arr[1]))
