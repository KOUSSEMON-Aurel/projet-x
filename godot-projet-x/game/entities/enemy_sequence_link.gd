class_name EnemySequenceLink
extends EnemyBase

## 4. Maillon-Suite (105 PV = chaîne articulée de 3 glyphes reliés 1 — 2 — 3, 35 PV chacun).
## Ondule en vague et envoie des impulsions rythmiques espacées.
## Contre : [ ÷2 ] scinde la chaîne instantanément, retire l'armure et détruit 1 maillon (45 dmg + stun).

var _split_broken: bool = false
var _burst_left: int = 0
var _burst_cd: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "sequence_link"
	max_hp = 105
	radius = 48.0


func reset_entity() -> void:
	_split_broken = false
	_burst_left = 0
	_burst_cd = 0.0
	super.reset_entity()
	armor_mult = 0.72
	cooldown = 1.6


func apply_operator(kind: String, dir: Vector2, hit_pos: Vector2) -> bool:
	if kind == "div2":
		_split_broken = true
		armor_mult = 1.15
		apply_stun(1.5)
		take_damage(45, dir, true, true)
		if hub:
			hub.call("play_world_sfx", "invert", global_position, -2.8)
			hub.call("spawn_fx_ring", global_position, 14.0, 96.0, COL_TRI, 0.36)
		return true
	return super.apply_operator(kind, dir, hit_pos)


func _step_ai(dt: float, same_k: bool) -> void:
	global_position = spawn_pos + Vector2(sin(time_acc * 1.1) * 55.0, cos(time_acc * 2.0) * 18.0)
	if not is_instance_valid(hero_ref) or not same_k:
		return
	var to_h := hero_ref.get_center_global_position() - global_position
	if to_h.length() > 700.0:
		return
	if _burst_left > 0:
		_burst_cd -= dt
		if _burst_cd <= 0.0:
			_burst_left -= 1
			_burst_cd = 0.22
			if hub:
				var d := to_h.normalized()
				hub.call("spawn_projectile", global_position + d * 24.0, d * 560.0, k_plane, false, 20.0)
				hub.call("play_world_sfx", "fire", global_position, -5.2)
		return
	cooldown -= dt
	if cooldown <= 0.0:
		var links: int = clampi(int(ceil(float(hp) / 35.0)), 1, 3)
		_burst_left = 1 if _split_broken else links
		_burst_cd = 0.42
		cooldown = 2.1
		if hub:
			hub.call("play_world_sfx", "telegraph", global_position, -5.0)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_AMBER)
	var lit: int = clampi(int(ceil(float(hp) / 35.0)), 0, 3)
	var nodes: Array[Vector2] = []
	for i in range(3):
		var ox: float = (float(i) - 1.0) * (46.0 if _split_broken else 34.0)
		var oy: float = sin(time_acc * 3.2 + float(i) * 1.15) * 12.0
		nodes.append(Vector2(ox, oy))
	if not _split_broken:
		for i in range(2):
			var lc: Color = COL_GOLD if (i + 1 < lit) else COL_SCAR
			_push(_thin_pts, _thin_col, nodes[i], nodes[i + 1], lc)
	for i in range(3):
		var p: Vector2 = nodes[i]
		var r: float = 12.0 + float(i) * 2.5
		var c: Color = col if i < lit else COL_SCAR
		var tp: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var tc: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(tp, tc, p + Vector2(-r, -r), p + Vector2(r, -r), c)
		_push(tp, tc, p + Vector2(r, -r), p + Vector2(r, r), c)
		_push(tp, tc, p + Vector2(r, r), p + Vector2(-r, r), c)
		_push(tp, tc, p + Vector2(-r, r), p + Vector2(-r, -r), c)
		# Petits traits 1, 2, 3 à l'intérieur
		if i < lit:
			for b in range(i + 1):
				var bx: float = p.x + (float(b) - float(i) * 0.5) * 5.0
				_push(_thin_pts, _thin_col, Vector2(bx, p.y - 4.5), Vector2(bx, p.y + 4.5), COL_WHITE)
	_flush_batch(2.1)
