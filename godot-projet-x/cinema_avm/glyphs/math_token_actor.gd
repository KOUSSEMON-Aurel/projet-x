class_name MathTokenActor
extends RefCounted

## Utilitaires déterministes d'animation 12 principes (anticipation, easing cubique/back,
## trajectoires paraboliques, pistes keyframes fluides, squash & stretch, bruit déterministe).


static func step_24fps(t: float, on_twos: bool = false) -> float:
	var rate: float = 12.0 if on_twos else 24.0
	return floor(t * rate) / rate


static func clamp01(x: float) -> float:
	return clampf(x, 0.0, 1.0)


static func seg(t: float, t0: float, t1: float) -> float:
	if t1 <= t0:
		return 1.0 if t >= t0 else 0.0
	return clampf((t - t0) / (t1 - t0), 0.0, 1.0)


static func ease_out_cubic(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


static func ease_in_cubic(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return x * x * x


static func ease_in_out_cubic(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return 4.0 * x * x * x if x < 0.5 else 1.0 - pow(-2.0 * x + 2.0, 3.0) * 0.5


static func ease_out_back(u: float, overshoot: float = 1.70158) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	var c3: float = overshoot + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + overshoot * pow(x - 1.0, 2.0)


static func ease_out_elastic(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	if x <= 0.0 or x >= 1.0:
		return x
	return pow(2.0, -10.0 * x) * sin((x * 10.0 - 0.75) * (TAU / 3.0)) + 1.0


static func ease_out_expo(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return 1.0 if x >= 1.0 else 1.0 - pow(2.0, -10.0 * x)


static func smoothstep(u: float) -> float:
	var x: float = clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


static func kf_float(t: float, keys: Array) -> float:
	## Interpolation cubique fluide sur une piste de keyframes [[t0, v0], [t1, v1], ...].
	if keys.is_empty():
		return 0.0
	if t <= float(keys[0][0]):
		return float(keys[0][1])
	var last_i: int = keys.size() - 1
	if t >= float(keys[last_i][0]):
		return float(keys[last_i][1])
	for i in range(last_i):
		var t0: float = float(keys[i][0])
		var t1: float = float(keys[i + 1][0])
		if t >= t0 and t <= t1:
			var u: float = ease_in_out_cubic(seg(t, t0, t1))
			return lerpf(float(keys[i][1]), float(keys[i + 1][1]), u)
	return float(keys[last_i][1])


static func kf_vec2(t: float, keys: Array) -> Vector2:
	## Interpolation cubique fluide Vector2 sur [[t0, Vector2], [t1, Vector2], ...].
	if keys.is_empty():
		return Vector2.ZERO
	if t <= float(keys[0][0]):
		return keys[0][1]
	var last_i: int = keys.size() - 1
	if t >= float(keys[last_i][0]):
		return keys[last_i][1]
	for i in range(last_i):
		var t0: float = float(keys[i][0])
		var t1: float = float(keys[i + 1][0])
		if t >= t0 and t <= t1:
			var u: float = ease_in_out_cubic(seg(t, t0, t1))
			return (keys[i][1] as Vector2).lerp(keys[i + 1][1] as Vector2, u)
	return keys[last_i][1]


static func arc_pos(p0: Vector2, p1: Vector2, u: float, peak_height: float = 80.0) -> Vector2:
	## Trajectoire parabolique naturelle (saut, lancer de symbole, bond).
	var x: float = clampf(u, 0.0, 1.0)
	var base: Vector2 = p0.lerp(p1, x)
	base.y -= 4.0 * x * (1.0 - x) * peak_height
	return base


static func hop_pos(x0: float, x1: float, y_ground: float, t: float, t0: float, t1: float, hops: int = 4, hop_h: float = 52.0) -> Vector2:
	## Locomotion par bonds paraboliques (e^(iπ), φ, δ, ζ).
	var u: float = seg(t, t0, t1)
	var px: float = lerpf(x0, x1, u)
	if u <= 0.0 or u >= 1.0:
		return Vector2(px, y_ground)
	var ph: float = fposmod(u * float(maxi(1, hops)), 1.0)
	var py: float = y_ground - 4.0 * ph * (1.0 - ph) * hop_h
	return Vector2(px, py)


static func pop_scale(t: float, t_spawn: float, dur: float = 0.22) -> Vector2:
	## Apparition punchy avec léger squash & stretch overshoot (esprit Alan Becker).
	if t < t_spawn:
		return Vector2.ZERO
	var u: float = seg(t, t_spawn, t_spawn + dur)
	var s: float = ease_out_back(u, 1.9)
	var sq: float = sin(u * PI) * 0.14
	return Vector2(maxf(0.0, s * (1.0 + sq)), maxf(0.0, s * (1.0 - sq * 0.7)))


static func pulse_bump(t: float, t_hit: float, dur: float = 0.18, amp: float = 0.22) -> Vector2:
	if t < t_hit or t > t_hit + dur:
		return Vector2.ONE
	var u: float = (t - t_hit) / dur
	var env: float = sin(u * PI) * (1.0 - u * 0.35)
	return Vector2(1.0 + env * amp, 1.0 - env * amp * 0.65)


static func hash11(p: float) -> float:
	var s: float = sin(p * 127.1 + 311.7) * 43758.5453123
	return s - floor(s)


static func hash2(seed_val: float) -> Vector2:
	return Vector2(hash11(seed_val) * 2.0 - 1.0, hash11(seed_val + 41.37) * 2.0 - 1.0)


static func jitter_vec(t: float, freq: float, amp: float, seed_off: float = 0.0) -> Vector2:
	var k: float = floor(t * freq)
	return hash2(k * 1.37 + seed_off) * amp


static func rotate_3d(p3: Vector3, yaw: float, pitch: float) -> Vector3:
	var cy: float = cos(yaw)
	var sy: float = sin(yaw)
	var cp: float = cos(pitch)
	var sp: float = sin(pitch)
	var rx: float = p3.x * cy - p3.z * sy
	var rz: float = p3.x * sy + p3.z * cy
	var ry: float = p3.y * cp - rz * sp
	var rz2: float = p3.y * sp + rz * cp
	return Vector3(rx, ry, rz2)
