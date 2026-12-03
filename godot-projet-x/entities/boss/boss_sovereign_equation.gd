class_name BossSovereignEquation
extends Node2D

## BOSS PHYSIQUE : « L'ÉQUATION SOUVERAINE »
## Glyphes nus géants (+x, =, −a, et satellite 2) — ZÉRO boîte, ZÉRO cadre octogonal, ZÉRO tourelle immobile !
## 4 attaques physiques chorégraphiées :
##   1. Écrasement de Terme (Slam + doubles ondes de choc rasantes au sol)
##   2. Fauchage du '=' (les deux barres du '=' se séparent en lames balayant toute l'arène)
##   3. Charge de Compensation (déséquilibre -> charge rapide parable en Or pâle)
##   4. Phase 2 (<= 50 % PV) : Transposition Aérienne (+ <-> − par-dessus '=') + piqué du satellite '2'
##   + Effondrement physique vulnérable au sol (2.5s) dès qu'on brise l'équilibre ou pare une charge !

signal boss_hp_changed(hp: int, max_hp: int, phase: int)
signal equilibrium_changed(tilt: float)
signal boss_defeated()

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")
const TEX_PLUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_plus.png")
const TEX_MINUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_minus_gold.png")
const TEX_BAR: Texture2D = preload("res://assets/sprites/glyphs/glyph_equals_bar.png")

@export var max_hp: int = 260
@export var arena_center: Vector2 = Vector2(800.0, 320.0)
@export var floor_y: float = 610.0

enum BossState {
	ENTRY,
	HOVER,
	SLAM_RISE,
	SLAM_FALL,
	SWEEP_PREP,
	SWEEP_ACTIVE,
	COMP_PREP,
	COMP_CHARGE,
	TRANSPOSE,
	COLLAPSED,
	DEFEATED,
}

var hp: int = 260
var phase: int = 1
var tilt: float = 0.0 # [-1.0, +1.0]
var state: BossState = BossState.ENTRY
var juice: ArenaJuice
var hero: HeroController

var left_sign: int = 1   # +x en Phase 1, bascule à −x en Transposition
var right_sign: int = -1 # −a en Phase 1, bascule à +a en Transposition

var _timer: float = 0.0
var _attack_cycle: int = 0
var _active_term: Area2D = null
var _active_term_side: int = -1
var _slam_target_x: float = 800.0
var _charge_dir: float = -1.0
var _sat_active: bool = false
var _sat_vel: Vector2 = Vector2.ZERO
var _sat_dive_timer: float = 1.6
var _hit_cd: float = 0.0
var _sweep_waves: Array[Dictionary] = []

@onready var eq_center: Node2D = $EqualsCore
@onready var eq_bar_top: Area2D = $EqualsCore/EqBarTop
@onready var eq_bar_bot: Area2D = $EqualsCore/EqBarBottom
@onready var term_left: Area2D = $TermLeft
@onready var term_right: Area2D = $TermRight
@onready var sat_two: Area2D = $Satellite2
@onready var telegraph_line: Line2D = $TelegraphLine
@onready var telegraph_line_2: Line2D = $TelegraphLine2
@onready var anim_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	hp = max_hp
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	_wire_part(term_left, -1)
	_wire_part(term_right, 1)
	_wire_part(sat_two, 0)
	_wire_part(eq_bar_top, 0)
	_wire_part(eq_bar_bot, 0)
	_refresh_term_sign_sprites()


func _wire_part(area: Area2D, side: int) -> void:
	area.add_to_group("enemies")
	area.add_to_group("pogo_targets")
	area.set_meta("boss_side", side)
	area.set_script(preload("res://entities/boss/boss_part_proxy.gd"))
	area.call("bind_boss", self, side)


func start_encounter(target_hero: HeroController, arena_juice: ArenaJuice) -> void:
	hero = target_hero
	juice = arena_juice
	hp = max_hp
	phase = 1
	tilt = 0.0
	left_sign = 1
	right_sign = -1
	_sat_active = false
	_refresh_term_sign_sprites()
	boss_hp_changed.emit(hp, max_hp, phase)
	equilibrium_changed.emit(tilt)
	_begin_entry_choreography()


func _begin_entry_choreography() -> void:
	state = BossState.ENTRY
	_timer = 1.25
	eq_center.position = arena_center + Vector2(0.0, -340.0)
	eq_bar_top.position = Vector2(0.0, -24.0)
	eq_bar_bot.position = Vector2(0.0, 24.0)
	term_left.position = Vector2(80.0, 240.0)
	term_right.position = Vector2(1520.0, 240.0)
	sat_two.position = Vector2(800.0, -140.0)
	sat_two.visible = true

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(eq_center, "position", arena_center, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(term_left, "position", arena_center + Vector2(-235.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(term_right, "position", arena_center + Vector2(235.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(sat_two, "position", arena_center + Vector2(0.0, -142.0), 0.92).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.chain().tween_callback(func() -> void:
		if juice:
			juice.add_camera_shake(0.68, Vector2.DOWN)
			juice.trigger_shockwave(arena_center, 0.52, 0.055, 0.42, DomainRegistry.COLOR_GOLD)
			juice.spawn_particles(get_parent(), arena_center, "chalk", Vector2.UP, 24)
			juice.spawn_particles(get_parent(), arena_center, "gold", Vector2.UP, 16)
			if juice.audio:
				juice.audio.play_boss_entry()
		state = BossState.HOVER
		_timer = 0.75
	)


func _physics_process(delta: float) -> void:
	if state == BossState.DEFEATED:
		return
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_update_ground_shockwaves(delta)

	if state == BossState.ENTRY:
		return

	_timer -= delta
	if state != BossState.COLLAPSED:
		tilt = CombatMath.decay_equilibrium(tilt, 0.14, delta)
		equilibrium_changed.emit(tilt)
		eq_center.rotation = lerpf(eq_center.rotation, tilt * 0.44, delta * 8.0)

	match state:
		BossState.HOVER:
			_process_hover(delta)
		BossState.SLAM_RISE:
			_process_slam_rise(delta)
		BossState.SLAM_FALL:
			_process_slam_fall(delta)
		BossState.SWEEP_PREP:
			_process_sweep_prep(delta)
		BossState.SWEEP_ACTIVE:
			_process_sweep_active(delta)
		BossState.COMP_PREP:
			_process_comp_prep(delta)
		BossState.COMP_CHARGE:
			_process_comp_charge(delta)
		BossState.TRANSPOSE:
			pass
		BossState.COLLAPSED:
			_process_collapsed(delta)

	if phase >= 2 and state != BossState.COLLAPSED and state != BossState.TRANSPOSE:
		_process_satellite_harass(delta)
	elif state != BossState.COLLAPSED:
		var orbit_t: float = Time.get_ticks_msec() * 0.0028
		sat_two.position = sat_two.position.lerp(
			eq_center.position + Vector2(cos(orbit_t) * 65.0, -138.0 + sin(orbit_t * 2.0) * 14.0),
			delta * 5.0
		)

	_check_hero_contact()


func _process_hover(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.003
	var bob: float = sin(t) * 16.0
	var tilt_y: float = tilt * 68.0
	eq_center.position = eq_center.position.lerp(arena_center + Vector2(0.0, bob * 0.6), delta * 4.5)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	term_left.position = term_left.position.lerp(arena_center + Vector2(-240.0, bob - tilt_y), delta * 5.0)
	term_right.position = term_right.position.lerp(arena_center + Vector2(240.0, -bob + tilt_y), delta * 5.0)
	term_left.scale = term_left.scale.lerp(Vector2.ONE, delta * 8.0)
	term_right.scale = term_right.scale.lerp(Vector2.ONE, delta * 8.0)

	if _timer <= 0.0:
		_choose_next_attack()


func _choose_next_attack() -> void:
	# Si déséquilibre fort -> attaque de Compensation immédiate !
	if absf(tilt) >= 0.55:
		_start_compensation_charge(1 if tilt < 0.0 else -1)
		return

	var idx: int = _attack_cycle % (4 if phase >= 2 else 3)
	_attack_cycle += 1
	match idx:
		0:
			_start_term_slam()
		1:
			_start_equals_sweep()
		2:
			_start_compensation_charge(1 if randf() > 0.5 else -1)
		_:
			_start_phase2_transposition()


# --- ATTAQUE 1 : ÉCRASEMENT DE TERME (SLAM + DOUBLE ONDE RASANTE) ---

func _start_term_slam() -> void:
	state = BossState.SLAM_RISE
	_timer = 0.52
	_active_term_side = -1 if (_attack_cycle % 2 == 0) else 1
	_active_term = term_left if _active_term_side < 0 else term_right
	_slam_target_x = clampf(hero.global_position.x if is_instance_valid(hero) else 800.0, 200.0, 1400.0)
	telegraph_line.visible = true


func _process_slam_rise(delta: float) -> void:
	if is_instance_valid(hero) and _timer > 0.22:
		_slam_target_x = lerpf(_slam_target_x, clampf(hero.global_position.x, 190.0, 1410.0), delta * 5.2)
	var rise_pos := Vector2(_slam_target_x, 148.0)
	_active_term.position = _active_term.position.lerp(rise_pos, delta * 9.0)
	# Étirement vertical d'anticipation (squash & stretch vivant)
	_active_term.scale = _active_term.scale.lerp(Vector2(0.84, 1.24), delta * 10.0)

	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(_slam_target_x, 180.0))
	telegraph_line.add_point(Vector2(_slam_target_x, floor_y + 22.0))
	telegraph_line.modulate = Color(1.1, 0.96, 0.62, 0.45 + 0.35 * sin(Time.get_ticks_msec() * 0.035))

	if _timer <= 0.0:
		state = BossState.SLAM_FALL
		_timer = 0.65
		telegraph_line.visible = false


func _process_slam_fall(delta: float) -> void:
	if _active_term.position.y < floor_y - 26.0:
		_active_term.position.y = minf(floor_y - 26.0, _active_term.position.y + 1580.0 * delta)
		_active_term.scale = Vector2(0.82, 1.32)
		if _active_term.position.y >= floor_y - 26.5:
			# IMPACT AU SOL !
			_active_term.scale = Vector2(1.42, 0.66)
			_spawn_ground_shockwave(_active_term.position.x, -1.0)
			_spawn_ground_shockwave(_active_term.position.x, 1.0)
			if juice:
				juice.add_camera_shake(0.72, Vector2.DOWN)
				juice.trigger_shockwave(_active_term.position + Vector2(0.0, 26.0), 0.40, 0.045, 0.32, DomainRegistry.COLOR_CHALK)
				juice.spawn_particles(get_parent(), _active_term.position + Vector2(0.0, 24.0), "chalk", Vector2.UP, 22)
				if juice.audio:
					juice.audio.play_boss_slam()
	else:
		_active_term.scale = _active_term.scale.lerp(Vector2.ONE, delta * 9.0)
		if _timer <= 0.0:
			state = BossState.HOVER
			_timer = 0.72


func _spawn_ground_shockwave(origin_x: float, dir_x: float) -> void:
	var wave_node := Area2D.new()
	wave_node.position = Vector2(origin_x + dir_x * 46.0, floor_y + 2.0)
	wave_node.add_to_group("pogo_targets")
	var spr := Sprite2D.new()
	spr.texture = TEX_BAR
	spr.scale = Vector2(0.24, 0.34)
	spr.modulate = Color(1.30, 1.16, 0.74, 1.0)
	wave_node.add_child(spr)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(96.0, 28.0)
	cs.shape = rect
	wave_node.add_child(cs)
	add_child(wave_node)
	_sweep_waves.append({"node": wave_node, "vx": dir_x * 580.0, "life": 1.7})


func _update_ground_shockwaves(delta: float) -> void:
	for i in range(_sweep_waves.size() - 1, -1, -1):
		var d: Dictionary = _sweep_waves[i]
		var n: Area2D = d["node"]
		d["life"] = float(d["life"]) - delta
		if not is_instance_valid(n) or float(d["life"]) <= 0.0 or n.position.x < 70.0 or n.position.x > 1530.0:
			if is_instance_valid(n):
				n.queue_free()
			_sweep_waves.remove_at(i)
			continue
		n.position.x += float(d["vx"]) * delta
		if is_instance_valid(hero) and _hit_cd <= 0.0:
			if absf(hero.global_position.x - n.global_position.x) < 56.0 and absf((hero.global_position.y - 22.0) - n.global_position.y) < 34.0:
				_hit_cd = 0.7
				hero.receive_enemy_hit(1, Vector2(signf(float(d["vx"])) * 320.0, -240.0), n)


# --- ATTAQUE 2 : FAUCHAGE DU '=' (DEUX LAMES GÉANTES BALAYANT L'ARÈNE) ---

func _start_equals_sweep() -> void:
	state = BossState.SWEEP_PREP
	_timer = 0.50
	telegraph_line.visible = true
	telegraph_line_2.visible = true
	# Barre basse (rasante au sol -> saut ou pogo) + Barre moyenne (dash i-frames ou s'accroupir/sauter)
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(100.0, floor_y - 12.0))
	telegraph_line.add_point(Vector2(1500.0, floor_y - 12.0))
	telegraph_line_2.clear_points()
	telegraph_line_2.add_point(Vector2(100.0, floor_y - 135.0))
	telegraph_line_2.add_point(Vector2(1500.0, floor_y - 135.0))
	if juice and juice.audio:
		juice.audio.play_boss_sweep()


func _process_sweep_prep(delta: float) -> void:
	eq_center.rotation = lerpf(eq_center.rotation, 0.0, delta * 12.0)
	# Les deux barres s'écartent vers les côtés opposés de l'arène en se transformant en lames
	eq_bar_bot.global_position = eq_bar_bot.global_position.lerp(Vector2(160.0, floor_y - 12.0), delta * 10.0)
	eq_bar_top.global_position = eq_bar_top.global_position.lerp(Vector2(1440.0, floor_y - 135.0), delta * 10.0)
	eq_bar_bot.scale = eq_bar_bot.scale.lerp(Vector2(1.45, 0.85), delta * 10.0)
	eq_bar_top.scale = eq_bar_top.scale.lerp(Vector2(1.45, 0.85), delta * 10.0)
	if _timer <= 0.0:
		state = BossState.SWEEP_ACTIVE
		_timer = 1.15
		telegraph_line.visible = false
		telegraph_line_2.visible = false
		if juice:
			juice.add_camera_shake(0.35, Vector2.RIGHT)


func _process_sweep_active(delta: float) -> void:
	eq_bar_bot.global_position.x += 1160.0 * delta
	eq_bar_top.global_position.x -= 1160.0 * delta
	if _timer <= 0.0:
		eq_bar_bot.scale = Vector2.ONE
		eq_bar_top.scale = Vector2.ONE
		state = BossState.HOVER
		_timer = 0.78


# --- ATTAQUE 3 : CHARGE DE COMPENSATION (ÉQUILIBRE — PARABLE EN OR PÂLE !) ---

func _start_compensation_charge(side: int) -> void:
	state = BossState.COMP_PREP
	_timer = 0.48
	_active_term_side = side
	_active_term = term_left if side < 0 else term_right
	var hero_x: float = hero.global_position.x if is_instance_valid(hero) else 800.0
	_charge_dir = 1.0 if hero_x >= _active_term.global_position.x else -1.0
	if not _active_term.is_in_group("parryable"):
		_active_term.add_to_group("parryable")
	telegraph_line.visible = true


func _process_comp_prep(delta: float) -> void:
	var target_y: float = clampf(hero.global_position.y - 30.0 if is_instance_valid(hero) else floor_y - 42.0, 280.0, floor_y - 38.0)
	var windup_x: float = 210.0 if _charge_dir > 0.0 else 1390.0
	_active_term.position = _active_term.position.lerp(Vector2(windup_x, target_y), delta * 8.0)
	_active_term.scale = _active_term.scale.lerp(Vector2(1.24, 0.80), delta * 10.0)
	_active_term.modulate = Color(1.38, 1.22, 0.72, 1.0) # Lueur Or pâle parryable !

	telegraph_line.clear_points()
	telegraph_line.add_point(_active_term.position)
	telegraph_line.add_point(Vector2(1420.0 if _charge_dir > 0.0 else 180.0, _active_term.position.y))
	if _timer <= 0.0:
		state = BossState.COMP_CHARGE
		_timer = 0.88
		telegraph_line.visible = false
		if juice and juice.audio:
			juice.audio.play_boss_sweep()


func _process_comp_charge(delta: float) -> void:
	_active_term.position.x += _charge_dir * 920.0 * delta
	if _active_term.position.x < 130.0 or _active_term.position.x > 1470.0 or _timer <= 0.0:
		if _active_term.is_in_group("parryable"):
			_active_term.remove_from_group("parryable")
		_active_term.modulate = Color.WHITE
		_active_term.scale = Vector2.ONE
		tilt *= 0.35
		state = BossState.HOVER
		_timer = 0.78


# --- PHASE 2 : TRANSPOSITION AÉRIENNE (+ <-> − AU-DESSUS DU '=') & SATELLITE '2' ---

func _start_phase2_transposition() -> void:
	state = BossState.TRANSPOSE
	_timer = 1.15
	if not term_left.is_in_group("parryable"):
		term_left.add_to_group("parryable")
	if not term_right.is_in_group("parryable"):
		term_right.add_to_group("parryable")

	if juice and juice.audio:
		juice.audio.play_boss_transpose()

	var p_left: Vector2 = arena_center + Vector2(-240.0, 0.0)
	var p_right: Vector2 = arena_center + Vector2(240.0, 0.0)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_method(func(u: float) -> void:
		var arc_h: float = sin(u * PI) * 235.0
		term_left.position = p_left.lerp(p_right, u) + Vector2(0.0, -arc_h)
		term_right.position = p_right.lerp(p_left, u) + Vector2(0.0, arc_h * 0.65)
	, 0.0, 1.0, 0.86).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.chain().tween_callback(func() -> void:
		# Inversion physique des signes au sommet de la transposition !
		left_sign = -left_sign
		right_sign = -right_sign
		_refresh_term_sign_sprites()
		term_left.position = p_left
		term_right.position = p_right
		if term_left.is_in_group("parryable"):
			term_left.remove_from_group("parryable")
		if term_right.is_in_group("parryable"):
			term_right.remove_from_group("parryable")
		if juice:
			juice.trigger_shockwave(arena_center, 0.45, 0.048, 0.34, DomainRegistry.COLOR_GOLD)
			juice.add_camera_shake(0.45, Vector2.UP)
			juice.spawn_particles(get_parent(), term_left.global_position, "gold", Vector2.UP, 12)
			juice.spawn_particles(get_parent(), term_right.global_position, "gold", Vector2.UP, 12)
		if state == BossState.TRANSPOSE:
			state = BossState.HOVER
			_timer = 0.68
	)


func _process_satellite_harass(delta: float) -> void:
	_sat_dive_timer -= delta
	if not _sat_active:
		var t: float = Time.get_ticks_msec() * 0.0045
		sat_two.position = sat_two.position.lerp(arena_center + Vector2(cos(t) * 280.0, -180.0 + sin(t * 2.0) * 35.0), delta * 4.0)
		if _sat_dive_timer <= 0.0 and is_instance_valid(hero):
			_sat_active = true
			_sat_dive_timer = 1.15
			var to_h: Vector2 = (hero.global_position + Vector2(0.0, -28.0) - sat_two.global_position).normalized()
			_sat_vel = to_h * 590.0
			if not sat_two.is_in_group("parryable"):
				sat_two.add_to_group("parryable")
	else:
		sat_two.position += _sat_vel * delta
		sat_two.rotation += delta * 6.5
		if _sat_dive_timer <= 0.0 or sat_two.position.y > floor_y - 20.0 or sat_two.position.x < 100.0 or sat_two.position.x > 1500.0:
			_sat_active = false
			_sat_dive_timer = 2.6
			sat_two.rotation = 0.0
			if sat_two.is_in_group("parryable"):
				sat_two.remove_from_group("parryable")


# --- EFFONDREMENT VULNÉRABLE AU SOL (2.5s — RÉCOMPENSE DU SKILL !) ---

func _trigger_collapse() -> void:
	if state == BossState.COLLAPSED or state == BossState.DEFEATED:
		return
	state = BossState.COLLAPSED
	_timer = 2.5
	tilt = 0.0
	equilibrium_changed.emit(tilt)
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	for p in [term_left, term_right, sat_two]:
		if p.is_in_group("parryable"):
			p.remove_from_group("parryable")
		p.modulate = Color.WHITE

	if juice:
		juice.trigger_hitstop(0.11, eq_center)
		juice.add_camera_shake(0.80, Vector2.DOWN)
		juice.trigger_shockwave(eq_center.global_position, 0.55, 0.065, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 24)
		if juice.audio:
			juice.audio.play_boss_collapse()


func _process_collapsed(delta: float) -> void:
	eq_center.position = eq_center.position.lerp(Vector2(arena_center.x, floor_y - 42.0), delta * 7.5)
	eq_center.rotation = lerpf(eq_center.rotation, 0.28, delta * 6.0)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	term_left.position = term_left.position.lerp(Vector2(arena_center.x - 195.0, floor_y - 36.0), delta * 7.5)
	term_right.position = term_right.position.lerp(Vector2(arena_center.x + 195.0, floor_y - 36.0), delta * 7.5)
	sat_two.position = sat_two.position.lerp(Vector2(arena_center.x, floor_y - 108.0), delta * 7.0)

	if _timer <= 0.0:
		state = BossState.HOVER
		_timer = 0.65


# --- RÉCEPTION DES COUPS, PARADES 3A ET IMPULSIONS 3C ---

func handle_part_hit(part: Area2D, side: int, damage: int, hit_dir: Vector2) -> void:
	if state == BossState.DEFEATED or state == BossState.ENTRY:
		return
	var mult: float = 1.45 if state == BossState.COLLAPSED else 1.0
	var final_dmg: int = int(roundf(float(damage) * mult))
	hp = maxi(0, hp - final_dmg)
	boss_hp_changed.emit(hp, max_hp, phase)

	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), part.global_position, "chalk", hit_dir, 10)

	# Bascule d'équilibre quand on frappe un côté (+x ou −a)
	if side != 0 and state != BossState.COLLAPSED:
		tilt = CombatMath.apply_equilibrium_hit(tilt, side, 0.24)
		equilibrium_changed.emit(tilt)
		if CombatMath.is_equilibrium_broken(tilt):
			_trigger_collapse()

	# Transition Phase 2 à 50 % PV
	if phase == 1 and hp <= max_hp / 2 and hp > 0:
		phase = 2
		boss_hp_changed.emit(hp, max_hp, phase)
		_start_phase2_transposition()

	if hp <= 0:
		_trigger_defeat()


func handle_part_parried(part: Area2D, _side: int) -> void:
	# Parer une charge de compensation, une transposition ou un piqué du '2' effondre immédiatement le boss !
	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_GOLD, 0.12)
	_trigger_collapse()


func handle_part_impulse(part: Area2D, side: int, prop: PropertySystem.PropertyType, hero_node: Node) -> void:
	if state == BossState.DEFEATED:
		return
	if prop == PropertySystem.PropertyType.NEGATE:
		var part_sign: int = left_sign if side < 0 else (right_sign if side > 0 else 1)
		if part_sign > 0 or part == sat_two:
			# Annulation (= 0) sur un terme '+' ou le satellite '2' !
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(part.global_position, juice, hero_node)
			handle_part_hit(part, side, 34, Vector2.UP)
			if state == BossState.COMP_CHARGE:
				_trigger_collapse()
		else:
			handle_part_hit(part, side, 20, Vector2.UP)
			_trigger_collapse()
	elif prop == PropertySystem.PropertyType.EQUAL:
		# '=' contre-bascule instantanément l'équilibre et brise le boss !
		handle_part_hit(part, side, 24, Vector2.UP)
		_trigger_collapse()


func _check_hero_contact() -> void:
	if not is_instance_valid(hero) or _hit_cd > 0.0 or state == BossState.COLLAPSED or state == BossState.ENTRY:
		return
	var hero_center: Vector2 = hero.global_position + Vector2(0.0, -28.0)
	var danger_parts: Array[Area2D] = []
	if state == BossState.SLAM_FALL and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	elif state == BossState.SWEEP_ACTIVE:
		danger_parts.append(eq_bar_top)
		danger_parts.append(eq_bar_bot)
	elif state == BossState.COMP_CHARGE and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	if _sat_active:
		danger_parts.append(sat_two)

	for p in danger_parts:
		var rad: float = 95.0 if (p == eq_bar_top or p == eq_bar_bot) else 66.0
		var dy_lim: float = 34.0 if (p == eq_bar_top or p == eq_bar_bot) else 68.0
		if absf(hero_center.x - p.global_position.x) < rad and absf(hero_center.y - p.global_position.y) < dy_lim:
			_hit_cd = 0.72
			var kb_x: float = 1.0 if hero_center.x >= p.global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_x * 360.0, -260.0), p)
			return


func _refresh_term_sign_sprites() -> void:
	var ls: Sprite2D = term_left.get_node_or_null("SignSprite") as Sprite2D
	var rs: Sprite2D = term_right.get_node_or_null("SignSprite") as Sprite2D
	if ls:
		ls.texture = TEX_PLUS if left_sign > 0 else TEX_MINUS
	if rs:
		rs.texture = TEX_PLUS if right_sign > 0 else TEX_MINUS


func _trigger_defeat() -> void:
	state = BossState.DEFEATED
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	for d in _sweep_waves:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_sweep_waves.clear()

	if juice:
		juice.trigger_shockwave(eq_center.global_position, 0.72, 0.08, 0.55, DomainRegistry.COLOR_GOLD)
		juice.add_camera_shake(0.90, Vector2.UP)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 36)
		juice.spawn_particles(get_parent(), term_left.global_position, "chalk", Vector2.UP, 20)
		juice.spawn_particles(get_parent(), term_right.global_position, "chalk", Vector2.UP, 20)
		if juice.audio:
			juice.audio.play_victory_climax()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		boss_defeated.emit()
		queue_free()
	)
