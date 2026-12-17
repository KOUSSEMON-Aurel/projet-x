class_name BossSouthTrial
extends BossBase

## Nœud d'Axiome Sud : Épreuve de Synthèse multi-anomalies (1 Tesseract + 1 Prisme + 1 Maillon-Suite sur k & w).
## Vaincre les anomalies du foyer Sud brise le 4e Sceau d'Axiome (dimensions).

var trial_enemy_ids := ["mob_south_tess_1", "mob_south_prism_k", "mob_south_seq_2"]
var _rot: float = 0.0


func _apply_config(_cfg: Dictionary) -> void:
	enemy_type = "south_synthesis_trial"
	boss_name = "SYNTHÈSE 3D / 4D"
	boss_subtitle = "Nœud des Plans k & w"
	max_hp = 3
	radius = 64.0
	target_zoom = 0.66


func sync_trial_progress(enemies: Array[EnemyBase]) -> void:
	if not alive:
		return
	var rem := 0
	for e in enemies:
		if trial_enemy_ids.has(e.id) and e.is_alive():
			rem += 1
	hp = rem
	if rem <= 0 and engaged:
		_on_defeated()


func _step_ai(dt: float, _same_k: bool) -> void:
	_rot += dt * 1.1
	global_position = arena_center + Vector2(0, sin(time_acc * 1.5) * 10.0)
	_tick_intro(dt)


func take_damage(_raw_dmg: int, _from_dir: Vector2, _is_math: bool = false, _bypass_armor: bool = false, _propagate_link: bool = true) -> int:
	# L'obélisque central est alimenté par les 3 anomalies du Sud ; un coup direct renvoie une étincelle d'indice
	if hub:
		hub.call("spawn_fx_ring", global_position, 14.0, 90.0, COL_CPLX, 0.30)
	return 0


func _draw() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var col := COL_CPLX if engaged else COL_SLATE
	for i in range(3):
		var a := _rot + float(i) * (TAU / 3.0)
		var p := Vector2.from_angle(a) * 44.0
		var c: Color = COL_AMBER if i < hp else COL_GOLD
		_arc(_fg_pts, _fg_col, p, 9.0, 0.0, TAU, 10, c)
		_push(_thin_pts, _thin_col, Vector2.ZERO, p, col)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, 56.0, 0.0, TAU, 24, col)
	_flush_batch(2.0)
