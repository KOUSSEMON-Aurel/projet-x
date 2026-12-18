class_name EnemyBase
extends Node2D

## Classe mère des anomalies géométriques & Boss (ZÉRO barre de vie UI flottante).
## L'intégrité est toujours lisible directement dans les arcs / arêtes / chevrons / maillons intacts.

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")

const COL_AMBER := Color(1.00, 0.369, 0.188, 0.98)
const COL_AMBER_HOT := Color(1.00, 0.678, 0.380, 1.0)
const COL_CRIMSON := Color(0.459, 0.180, 0.220, 0.78)
const COL_SCAR := Color(0.24, 0.28, 0.36, 0.22)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.62)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.96)
const COL_ANA := Color(0.431, 0.839, 0.659, 0.96)
const COL_TRI := Color(0.431, 0.776, 0.902, 0.96)
const COL_VOID := Color(0.014, 0.018, 0.036, 0.94)

var id: String = ""
var enemy_type: String = ""
var is_boss: bool = false
var hp: int = 100
var max_hp: int = 100
var k_plane: int = 0
var radius: float = 42.0
var spawn_pos := Vector2.ZERO
var velocity := Vector2.ZERO
var alive: bool = true

var state: String = "patrol"
var state_timer: float = 0.0
var cooldown: float = 1.1
var stun_timer: float = 0.0
var flash_timer: float = 0.0
var hitstop_timer: float = 0.0
var math_counter_flash: float = 0.0
var time_acc: float = 0.0
var armor_mult: float = 1.0

# 4D (utilisé par Sentinelle-Tesseract & Boss Final)
var uses_w_slice: bool = false
var current_w: float = 0.0
var w_locked: bool = false
var w_lock_alpha: float = 1.0

# Lien d'égalité [ = ]
var linked_partner: EnemyBase = null
var link_timer: float = 0.0

var hub: Node = null
var hero_ref: GameHero = null
var central_batched: bool = false

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func setup_entity(eid: String, pos: Vector2, pk: int, cfg: Dictionary) -> void:
	id = eid
	spawn_pos = pos
	global_position = pos
	k_plane = clampi(pk, -1, 1)
	z_index = 5
	_apply_config(cfg)
	central_batched = not is_boss
	reset_entity()


func _apply_config(_cfg: Dictionary) -> void:
	pass


func reset_entity() -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	alive = true
	visible = true
	state = "patrol"
	state_timer = 0.0
	cooldown = 1.1
	stun_timer = 0.0
	flash_timer = 0.0
	hitstop_timer = 0.0
	math_counter_flash = 0.0
	linked_partner = null
	link_timer = 0.0
	armor_mult = 1.0
	reset_physics_interpolation()
	if not central_batched:
		queue_redraw()


func is_alive() -> bool:
	return alive and hp > 0


func trigger_hitstop(sec: float) -> void:
	hitstop_timer = maxf(hitstop_timer, sec)


func can_be_hit_on_k(pk: int) -> bool:
	return alive and pk == k_plane


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	if not alive:
		return 0
	var mult: float = 1.0 if bypass_armor else armor_mult
	if uses_w_slice:
		mult *= (1.6 if w_locked else 0.38)
	var dmg: int = maxi(1, int(round(float(raw_dmg) * mult)))
	hp = maxi(0, hp - dmg)
	flash_timer = 0.14
	if is_math:
		math_counter_flash = 0.65
	if not is_boss:
		velocity += from_dir.normalized() * (140.0 if stun_timer > 0.0 else 75.0)
	trigger_hitstop(0.065 if is_math else 0.035)
	if hub:
		hub.call("on_enemy_damaged", self, dmg, is_math)

	# Transfert de dégâts du lien [ = ]
	if propagate_link and link_timer > 0.0 and is_instance_valid(linked_partner) and linked_partner.is_alive():
		linked_partner.take_damage(dmg, Vector2.ZERO, true, true, false)

	if hp <= 0:
		_on_defeated()
	if not central_batched:
		queue_redraw()
	return dmg


func apply_operator(kind: String, dir: Vector2, _hit_pos: Vector2) -> bool:
	## Retourne true si l'opérateur a un effet sur cette entité (surchargé pour les contres dédiés).
	if not alive:
		return false
	match kind:
		"minus":
			stun_timer = maxf(stun_timer, 1.1)
			take_damage(42, dir, true, true)
			if hub:
				if is_boss:
					hub.call("play_sfx", "invert", -3.0)
				else:
					hub.call("play_world_sfx", "invert", global_position, -3.0)
			return true
		"mul2":
			armor_mult = 1.35
			stun_timer = maxf(stun_timer, 0.7)
			take_damage(32, dir, true, true)
			return true
		"div2":
			armor_mult = maxf(1.2, armor_mult)
			take_damage(34, dir, true, true)
			return true
		"plus":
			take_damage(26, dir, true, false)
			return true
		"equal":
			if hub:
				hub.call("register_equal_link_hit", self)
			take_damage(18, dir, true, false)
			return true
	return false


func apply_complex_rotation(_center: Vector2) -> bool:
	return false


func apply_stun(sec: float) -> void:
	stun_timer = maxf(stun_timer, sec)
	state = "stunned"
	state_timer = stun_timer
	if not central_batched:
		queue_redraw()


func _on_defeated() -> void:
	if not alive:
		return
	alive = false
	visible = false
	linked_partner = null
	link_timer = 0.0
	if hub:
		hub.call("on_enemy_defeated", self)


func step_entity(sim_delta: float, hero_k: int, w_val: float, redraw_ok: bool) -> void:
	if not alive:
		return
	if link_timer > 0.0:
		link_timer = maxf(0.0, link_timer - sim_delta)
		if link_timer <= 0.0:
			linked_partner = null
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - sim_delta)
	if math_counter_flash > 0.0:
		math_counter_flash = maxf(0.0, math_counter_flash - sim_delta)
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - sim_delta)
		return

	time_acc += sim_delta
	if uses_w_slice:
		var dw: float = absf(w_val - current_w)
		w_locked = dw <= 0.30
		w_lock_alpha = 1.0 if w_locked else clampf(1.0 - (dw - 0.30) * 1.1, 0.24, 0.72)

	var same_k: bool = (k_plane == hero_k)
	modulate.a = (1.0 if same_k else 0.32) * (w_lock_alpha if uses_w_slice else 1.0)

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - sim_delta)
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * sim_delta))
		global_position += velocity * sim_delta
		if stun_timer <= 0.0:
			state = "patrol"
	else:
		_step_ai(sim_delta, same_k)

	if redraw_ok and not central_batched:
		queue_redraw()


func _step_ai(_dt: float, _same_k: bool) -> void:
	pass


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _arc(pts: PackedVector2Array, cols: PackedColorArray, c: Vector2, r: float, a0: float, a1: float, steps: int, col: Color) -> void:
	var prev := c + Vector2(cos(a0), sin(a0)) * r
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := c + Vector2(cos(a), sin(a)) * r
		_push(pts, cols, prev, cur, col)
		prev = cur


func _flush_batch(fg_w: float = 2.15) -> void:
	if central_batched:
		return
	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	_vbatch.begin()
	# Plafonne à 2.25 px (tente AA 12 sommets au lieu de 18) pour garder >= 350 FPS
	_vbatch.add_lines(_fg_pts, _fg_col, minf(fg_w, 2.25), 0.95)
	_vbatch.end_and_draw(self)


func _active_col(base: Color = COL_AMBER) -> Color:
	if flash_timer > 0.0:
		return COL_WHITE
	if stun_timer > 0.0 or math_counter_flash > 0.0:
		return COL_GOLD
	return base
