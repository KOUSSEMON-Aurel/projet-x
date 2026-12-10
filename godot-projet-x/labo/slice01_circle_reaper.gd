class_name Slice01CircleReaper
extends CharacterBody2D

## Mob actif « Cercle-Faucheur » (Labo_Slice01) :
## - Anneau d'obsidienne incrusté ambre/rouge en rotation continue + cœur + satellite orbital.
## - Télégraphie nettement pendant 0.45 s un tir droit sur sa tangente.
## - Vaincu au pur skill Souls-like (esquive + parade/renvoi + coups secs) OU retourné via la pièce blanche '−'
##   qui inverse sa rotation et court-circuite sa décharge contre lui.
## - Simulation locale uniquement (`step_simulation(sim_delta)` + hitstop local sans modifier Engine.time_scale).

signal reaper_damaged(new_hp: int, max_hp: int, world_pos: Vector2, is_crit: bool)
signal reaper_reversed(world_pos: Vector2)
signal reaper_defeated(world_pos: Vector2)
signal reaper_telegraph_started(world_pos: Vector2)
signal reaper_fired(world_pos: Vector2)

enum ReaperState {
	PATROL,
	TELEGRAPH,
	RECOVER,
	STUNNED,
	DEFEATED,
}

const TEX_RING: Texture2D = preload("res://labo/assets/reaper_ring.png")
const TEX_CORE: Texture2D = preload("res://labo/assets/reaper_core.png")
const TEX_ORB: Texture2D = preload("res://labo/assets/reaper_orb.png")
const TEX_LANCE: Texture2D = preload("res://labo/assets/reaper_lance.png")
const TEX_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")

const MAX_HP := 100
const ORBIT_RADIUS := 74.0
const LANCE_SPEED := 700.0
const TELEGRAPH_DURATION := 0.45

var hp: int = MAX_HP
var state: int = ReaperState.PATROL
var spawn_anchor: Vector2 = Vector2(520.0, -175.0)
var hero_ref: Node2D = null
var audio_ref: Slice01Audio = null

var _ang_vel: float = 2.8
var _orbit_angle: float = 0.0
var _target_angle: float = 0.0
var _tangent_dir: Vector2 = Vector2.LEFT
var _state_timer: float = 0.0
var _fire_cd: float = 1.15
var _local_hitstop: float = 0.0
var _flash_timer: float = 0.0
var _reversal_tint_timer: float = 0.0
var _patrol_phase: float = 0.0

var _ring_spr: Sprite2D
var _core_spr: Sprite2D
var _halo_spr: Sprite2D
var _orb_spr: Sprite2D
var _telegraph_line: Line2D
var _hp_segments: Array[Polygon2D] = []
var _hp_bar_root: Node2D
var _death_particles: CPUParticles2D
var _lances: Array[Dictionary] = []


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_build_visuals()
	reset_reaper(spawn_anchor)


func _build_visuals() -> void:
	if get_node_or_null("CollisionShape2D") == null:
		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := CircleShape2D.new()
		sh.radius = 52.0
		cs.shape = sh
		add_child(cs)

	_halo_spr = Sprite2D.new()
	_halo_spr.name = "ReaperHalo"
	_halo_spr.texture = TEX_HALO
	_halo_spr.scale = Vector2(2.2, 2.2)
	_halo_spr.modulate = Color(1.0, 0.36, 0.16, 0.24)
	_halo_spr.z_index = -2
	add_child(_halo_spr)

	_ring_spr = Sprite2D.new()
	_ring_spr.name = "RingSprite"
	_ring_spr.texture = TEX_RING
	_ring_spr.scale = Vector2(0.56, 0.56)
	add_child(_ring_spr)

	_core_spr = Sprite2D.new()
	_core_spr.name = "CoreSprite"
	_core_spr.texture = TEX_CORE
	_core_spr.scale = Vector2(0.56, 0.56)
	add_child(_core_spr)

	_orb_spr = Sprite2D.new()
	_orb_spr.name = "OrbitalPoint"
	_orb_spr.texture = TEX_ORB
	_orb_spr.scale = Vector2(0.62, 0.62)
	_orb_spr.position = Vector2(ORBIT_RADIUS, 0.0)
	add_child(_orb_spr)

	_telegraph_line = Line2D.new()
	_telegraph_line.name = "TangentTelegraph"
	_telegraph_line.width = 2.4
	_telegraph_line.visible = false
	_telegraph_line.top_level = true
	_telegraph_line.z_index = 2
	add_child(_telegraph_line)

	# Barre de vie fine diégétique au-dessus du mob (visible dès le 1er coup ou en combat)
	_hp_bar_root = Node2D.new()
	_hp_bar_root.name = "DiegeticHpBar"
	_hp_bar_root.position = Vector2(0.0, -84.0)
	add_child(_hp_bar_root)
	_hp_segments.clear()
	for i in range(4):
		var seg := Polygon2D.new()
		var x0: float = -36.0 + float(i) * 19.0
		seg.polygon = PackedVector2Array([
			Vector2(x0, -2.5),
			Vector2(x0 + 15.0, -2.5),
			Vector2(x0 + 15.0, 2.5),
			Vector2(x0, 2.5),
		])
		seg.color = Color(1.0, 0.44, 0.22, 0.88)
		_hp_bar_root.add_child(seg)
		_hp_segments.append(seg)

	_death_particles = CPUParticles2D.new()
	_death_particles.name = "DeathBurst"
	_death_particles.emitting = false
	_death_particles.one_shot = true
	_death_particles.explosiveness = 0.94
	_death_particles.amount = 28
	_death_particles.lifetime = 0.58
	_death_particles.spread = 180.0
	_death_particles.initial_velocity_min = 90.0
	_death_particles.initial_velocity_max = 320.0
	_death_particles.scale_amount_min = 3.0
	_death_particles.scale_amount_max = 6.5
	_death_particles.color = Color(1.0, 0.56, 0.24, 0.95)
	add_child(_death_particles)


func reset_reaper(anchor: Vector2) -> void:
	spawn_anchor = anchor
	global_position = anchor
	velocity = Vector2.ZERO
	hp = MAX_HP
	state = ReaperState.PATROL
	_ang_vel = 2.8
	_orbit_angle = 0.0
	_fire_cd = 1.05
	_local_hitstop = 0.0
	_flash_timer = 0.0
	_reversal_tint_timer = 0.0
	visible = true
	_ring_spr.visible = true
	_core_spr.visible = true
	_orb_spr.visible = true
	_halo_spr.visible = true
	_hp_bar_root.visible = true
	_telegraph_line.visible = false
	_set_collision_enabled(true)
	clear_all_lances()
	_refresh_hp_segments()
	reset_physics_interpolation()


func _set_collision_enabled(enabled: bool) -> void:
	var cs := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs:
		cs.set_deferred("disabled", not enabled)


func clear_all_lances() -> void:
	for d in _lances:
		var spr: Node = d.get("node", null) as Node
		if is_instance_valid(spr):
			spr.queue_free()
	_lances.clear()


func is_alive() -> bool:
	return state != ReaperState.DEFEATED and hp > 0


func trigger_local_hitstop(sec: float) -> void:
	_local_hitstop = maxf(_local_hitstop, sec)


func _refresh_hp_segments() -> void:
	var ratio: float = clampf(float(hp) / float(MAX_HP), 0.0, 1.0)
	var lit_count: int = int(ceil(ratio * 4.0))
	for i in range(_hp_segments.size()):
		if i < lit_count:
			_hp_segments[i].color = Color(0.95, 0.96, 1.0, 0.92) if _reversal_tint_timer > 0.0 else Color(1.0, 0.44, 0.22, 0.90)
		else:
			_hp_segments[i].color = Color(0.14, 0.16, 0.24, 0.45)


func step_simulation(sim_delta: float) -> void:
	_update_lances(sim_delta)
	if state == ReaperState.DEFEATED:
		return

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - sim_delta)
	if _reversal_tint_timer > 0.0:
		_reversal_tint_timer = maxf(0.0, _reversal_tint_timer - sim_delta)
	_update_visual_tint(sim_delta)

	if _local_hitstop > 0.0:
		_local_hitstop = maxf(0.0, _local_hitstop - sim_delta)
		return

	_patrol_phase += sim_delta
	match state:
		ReaperState.PATROL:
			_orbit_angle += _ang_vel * sim_delta
			_ring_spr.rotation += _ang_vel * 0.85 * sim_delta
			_fire_cd -= sim_delta
			var patrol_target := spawn_anchor + Vector2(sin(_patrol_phase * 1.15) * 95.0, cos(_patrol_phase * 1.8) * 32.0)
			if is_instance_valid(hero_ref):
				var hero_dx: float = clampf(hero_ref.global_position.x - spawn_anchor.x, -180.0, 180.0)
				patrol_target.x = spawn_anchor.x + hero_dx * 0.25 + sin(_patrol_phase * 1.3) * 85.0
			velocity = (patrol_target - global_position) * 4.0
			move_and_slide()
			_update_orb_position()
			if _fire_cd <= 0.0 and is_instance_valid(hero_ref):
				_begin_telegraph()

		ReaperState.TELEGRAPH:
			_state_timer -= sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * sim_delta))
			move_and_slide()
			var spin_sgn: float = 1.0 if _ang_vel >= 0.0 else -1.0
			var progress: float = 1.0 - clampf(_state_timer / TELEGRAPH_DURATION, 0.0, 1.0)
			_ring_spr.rotation += _ang_vel * (1.2 + progress * 1.5) * sim_delta
			# Aligne la tangente exactement vers le héros pendant les 0.16 premières s, puis verrouille la ligne de tir !
			if progress < 0.36 and is_instance_valid(hero_ref):
				var aim := (hero_ref.global_position + Vector2(0.0, -48.0) - global_position).normalized()
				_target_angle = aim.angle() - spin_sgn * PI * 0.5
				_orbit_angle = lerp_angle(_orbit_angle, _target_angle, 1.0 - exp(-22.0 * sim_delta))
				_tangent_dir = Vector2(-sin(_orbit_angle) * spin_sgn, cos(_orbit_angle) * spin_sgn).normalized()
			else:
				_orbit_angle = lerp_angle(_orbit_angle, _target_angle, 1.0 - exp(-24.0 * sim_delta))
			_update_orb_position()
			_update_telegraph_ray(progress)
			if _state_timer <= 0.0:
				_fire_tangent_lance()

		ReaperState.RECOVER:
			_state_timer -= sim_delta
			_orbit_angle += _ang_vel * sim_delta
			_ring_spr.rotation += _ang_vel * 0.85 * sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * sim_delta))
			move_and_slide()
			_update_orb_position()
			if _state_timer <= 0.0:
				state = ReaperState.PATROL
				_fire_cd = 1.25

		ReaperState.STUNNED:
			_state_timer -= sim_delta
			_orbit_angle += _ang_vel * 0.35 * sim_delta
			_ring_spr.rotation += _ang_vel * 0.35 * sim_delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * sim_delta))
			move_and_slide()
			_update_orb_position()
			if _state_timer <= 0.0:
				_ang_vel = 2.8 if _ang_vel >= 0.0 else 2.8 # Reprend sa rotation nominale après disjonction
				state = ReaperState.PATROL
				_fire_cd = 0.85


func _update_orb_position() -> void:
	_orb_spr.position = Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
	_core_spr.rotation = sin(_patrol_phase * 2.4) * 0.14


func _begin_telegraph() -> void:
	state = ReaperState.TELEGRAPH
	_state_timer = TELEGRAPH_DURATION
	var spin_sgn: float = 1.0 if _ang_vel >= 0.0 else -1.0
	var aim := (hero_ref.global_position + Vector2(0.0, -48.0) - global_position).normalized()
	_target_angle = aim.angle() - spin_sgn * PI * 0.5
	_tangent_dir = aim
	_telegraph_line.visible = true
	if audio_ref:
		audio_ref.play_sfx("pogo", -7.5, 1.12, 1.20, 0.25, "amber")
	reaper_telegraph_started.emit(_orb_spr.global_position)


func _update_telegraph_ray(progress: float) -> void:
	var start_pos: Vector2 = _orb_spr.global_position
	var end_pos: Vector2 = start_pos + _tangent_dir * 720.0
	_telegraph_line.points = PackedVector2Array([start_pos, end_pos])
	_telegraph_line.width = lerpf(4.8, 1.8, progress)
	_telegraph_line.default_color = Color(1.0, 0.42 + progress * 0.45, 0.20 + progress * 0.35, 0.24 + progress * 0.68)


func _fire_tangent_lance() -> void:
	_telegraph_line.visible = false
	state = ReaperState.RECOVER
	_state_timer = 0.52

	var spr := Sprite2D.new()
	spr.texture = TEX_LANCE
	spr.global_position = _orb_spr.global_position
	spr.rotation = _tangent_dir.angle()
	spr.scale = Vector2(0.86, 0.86)
	spr.modulate = Color(1.0, 0.52, 0.26, 1.0)
	spr.z_index = 4
	get_parent().add_child(spr)

	_lances.append({
		"node": spr,
		"vel": _tangent_dir * LANCE_SPEED,
		"life": 2.4,
		"reflected": false,
	})
	if audio_ref:
		audio_ref.play_sfx("slash_2", -4.5, 0.92, 1.02, 0.35, "amber")
	reaper_fired.emit(_orb_spr.global_position)


func _update_lances(sim_delta: float) -> void:
	for i in range(_lances.size() - 1, -1, -1):
		var d: Dictionary = _lances[i]
		var spr: Sprite2D = d["node"] as Sprite2D
		if not is_instance_valid(spr):
			_lances.remove_at(i)
			continue
		d["life"] = float(d["life"]) - sim_delta
		var vel: Vector2 = d["vel"]
		spr.global_position += vel * sim_delta

		var removed := false
		if bool(d["reflected"]):
			# Lance renvoyée par parade : touche le Cercle-Faucheur !
			if is_alive() and spr.global_position.distance_to(global_position) <= 68.0:
				_take_damage(45, true, vel.normalized(), spr.global_position)
				if state != ReaperState.DEFEATED:
					state = ReaperState.STUNNED
					_state_timer = 0.90
				spr.queue_free()
				_lances.remove_at(i)
				removed = true
		else:
			# Lance ennemie : vérifier Parade ou impact Héros !
			if is_instance_valid(hero_ref):
				var hero_center: Vector2 = hero_ref.global_position + Vector2(0.0, -48.0)
				if hero_ref.has_method("try_parry_incoming") and hero_ref.call("try_parry_incoming", spr.global_position):
					d["reflected"] = true
					var ret_dir: Vector2 = (global_position - spr.global_position).normalized() if is_alive() else -vel.normalized()
					d["vel"] = ret_dir * (LANCE_SPEED * 1.55)
					d["life"] = 1.6
					spr.rotation = ret_dir.angle()
					spr.modulate = Color(0.98, 0.95, 0.72, 1.0)
					spr.scale = Vector2(1.05, 1.05)
					continue
				if spr.global_position.distance_to(hero_center) <= 34.0:
					if hero_ref.has_method("receive_enemy_hit"):
						var hit_accepted: bool = bool(hero_ref.call("receive_enemy_hit", 1, Vector2(signf(vel.x) * 320.0, -210.0), spr.global_position))
						if hit_accepted:
							spr.queue_free()
							_lances.remove_at(i)
							removed = true

		if not removed and (float(d["life"]) <= 0.0 or spr.global_position.y >= -6.0):
			spr.queue_free()
			_lances.remove_at(i)


func take_melee_hit(dmg: int, hit_dir: Vector2, hit_pos: Vector2) -> void:
	if not is_alive():
		return
	velocity += Vector2(hit_dir.x * 260.0, hit_dir.y * 120.0)
	trigger_local_hitstop(0.055)
	_take_damage(dmg, false, hit_dir, hit_pos)


func apply_minus_reversal(dir: Vector2, hit_pos: Vector2) -> void:
	if not is_alive():
		return
	# Inversion de rotation + disjonction immédiate des tirs en vol !
	_ang_vel = -7.8
	_reversal_tint_timer = 1.35
	_telegraph_line.visible = false
	state = ReaperState.STUNNED
	_state_timer = 1.35
	velocity = Vector2(dir.x * 240.0, -80.0)
	trigger_local_hitstop(0.065)

	# Renvoie ou détruit les projectiles actifs contre le Faucheur
	for d in _lances:
		if not bool(d["reflected"]):
			var spr: Sprite2D = d["node"] as Sprite2D
			if is_instance_valid(spr):
				d["reflected"] = true
				var ret_dir: Vector2 = (global_position - spr.global_position).normalized()
				d["vel"] = ret_dir * (LANCE_SPEED * 1.4)
				spr.rotation = ret_dir.angle()
				spr.modulate = Color(0.95, 0.97, 1.0, 1.0)

	if audio_ref:
		audio_ref.play_sfx("polarity_flip", -2.5, 0.98, 1.04, 0.72, "gold")
		audio_ref.play_sfx("annihilation_zero", -3.0, 0.98, 1.02, 0.85, "white")
	reaper_reversed.emit(global_position)
	_take_damage(65, true, dir, hit_pos)


func _take_damage(dmg: int, is_crit: bool, _dir: Vector2, hit_pos: Vector2) -> void:
	hp = maxi(0, hp - dmg)
	_flash_timer = 0.14
	_refresh_hp_segments()
	if audio_ref:
		if is_crit:
			audio_ref.play_sfx("hit_heavy", -3.0, 0.95, 1.02, 0.65, "gold")
		else:
			audio_ref.play_sfx("hit_light", -4.5, 0.94, 1.06, 0.35, "amber")
	reaper_damaged.emit(hp, MAX_HP, hit_pos, is_crit)
	if hp <= 0:
		_trigger_defeat()


func _trigger_defeat() -> void:
	state = ReaperState.DEFEATED
	_telegraph_line.visible = false
	_set_collision_enabled(false)
	_ring_spr.visible = false
	_core_spr.visible = false
	_orb_spr.visible = false
	_halo_spr.visible = false
	_hp_bar_root.visible = false
	clear_all_lances()
	_death_particles.restart()
	_death_particles.emitting = true
	if audio_ref:
		audio_ref.play_sfx("annihilation_zero", -2.0, 0.95, 1.02, 0.95, "gold")
	reaper_defeated.emit(global_position)


func _update_visual_tint(sim_delta: float) -> void:
	if _flash_timer > 0.0:
		_ring_spr.modulate = Color(1.0, 0.98, 0.92, 1.0)
		_core_spr.modulate = Color(1.0, 0.98, 0.92, 1.0)
	elif _reversal_tint_timer > 0.0:
		_ring_spr.modulate = Color(0.85, 0.94, 1.0, 1.0)
		_core_spr.modulate = Color(0.92, 0.85, 0.60, 1.0)
		_halo_spr.modulate = Color(0.86, 0.93, 1.0, 0.36)
	elif state == ReaperState.TELEGRAPH:
		_ring_spr.modulate = Color(1.0, 0.72, 0.54, 1.0)
		_core_spr.modulate = Color(1.0, 0.84, 0.70, 1.0)
		_halo_spr.modulate = Color(1.0, 0.34, 0.16, 0.38)
	else:
		_ring_spr.modulate = _ring_spr.modulate.lerp(Color.WHITE, 1.0 - exp(-10.0 * sim_delta))
		_core_spr.modulate = _core_spr.modulate.lerp(Color.WHITE, 1.0 - exp(-10.0 * sim_delta))
		_halo_spr.modulate = Color(1.0, 0.36, 0.16, 0.24)
