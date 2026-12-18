class_name EnemyTesseractSentinel
extends EnemyBase

## 5. Sentinelle-Tesseract (110 PV = double carré filaire imbriqué en rotation 4D, 4 arêtes or-ambre).
## Phase sur w ∈ [-0.6, +0.6] ; semi-intangible hors de sa tranche w ; tire des croix sur k=0 et k=-1.
## Contre : aligner le curseur 4D w (|w - current_w| <= 0.30) -> verrouillage (×1.6 dmg + stunnable).

var _base_w: float = 0.0
var _rot: float = 0.0
var _was_locked: bool = false


func _apply_config(cfg: Dictionary) -> void:
	enemy_type = "tesseract_sentinel"
	max_hp = 110
	radius = 46.0
	uses_w_slice = true
	_base_w = float(cfg.get("w_center", 0.3))


func reset_entity() -> void:
	_rot = 0.0
	_was_locked = false
	current_w = _base_w
	super.reset_entity()
	cooldown = 1.65


func _step_ai(dt: float, _same_k: bool) -> void:
	_rot += dt * (0.9 if w_locked else 1.55)
	if not w_locked:
		current_w = clampf(_base_w + sin(time_acc * 0.55) * 0.45, -0.8, 0.8)
	if w_locked and not _was_locked:
		_was_locked = true
		if hub:
			hub.call("spawn_fx_ring", global_position, 16.0, 74.0, COL_CPLX, 0.30)
	elif not w_locked:
		_was_locked = false

	global_position = spawn_pos + Vector2(sin(time_acc * 0.8) * 32.0, cos(time_acc * 1.1) * 18.0)
	if not is_instance_valid(hero_ref):
		return
	if hero_ref.get_center_global_position().distance_to(global_position) > 740.0:
		return
	cooldown -= dt
	if cooldown <= 0.0:
		cooldown = 2.15
		if hub:
			var target_k: int = 0 if (int(time_acc) % 2 == 0) else -1
			for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
				var d := Vector2(cos(ang), sin(ang))
				hub.call("spawn_projectile", global_position + d * 34.0, d * 500.0, target_k, false, 22.0)
			hub.call("play_world_sfx", "fire", global_position, -4.2)


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := _active_col(COL_CPLX.lerp(COL_AMBER, 0.48))
	var lit: int = clampi(int(ceil(float(hp) / 27.5)), 0, 4)
	var r_out: float = 34.0
	var r_in: float = 17.0 + sin(time_acc * 2.4) * 3.5
	var out_v: Array[Vector2] = []
	var in_v: Array[Vector2] = []
	for i in range(4):
		var ao: float = _rot + float(i) * PI * 0.5
		var ai: float = -_rot * 1.2 + float(i) * PI * 0.5 + 0.35
		out_v.append(Vector2(cos(ao), sin(ao)) * r_out)
		in_v.append(Vector2(cos(ai), sin(ai)) * r_in)
	for i in range(4):
		var c: Color = col if i < lit else COL_SCAR
		var tp: PackedVector2Array = _fg_pts if i < lit else _thin_pts
		var tc: PackedColorArray = _fg_col if i < lit else _thin_col
		_push(tp, tc, out_v[i], out_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, in_v[i], in_v[(i + 1) % 4], c)
		_push(_thin_pts, _thin_col, out_v[i], in_v[i], COL_GOLD if w_locked else c)
	if w_locked:
		_arc(_fg_pts, _fg_col, Vector2.ZERO, 48.0, 0.0, TAU, 20, COL_GOLD)
	_flush_batch(2.2)
