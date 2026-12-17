class_name BossBase
extends EnemyBase

## Classe mère des 4 Boss majeurs + Épreuve de Synthèse Sud (arènes ouvertes sans murs).

const INTRO_DURATION := 1.10

var boss_name: String = ""
var boss_subtitle: String = ""
var seal_id: String = ""
var arena_center := Vector2.ZERO
var arena_radius: float = 580.0
var target_zoom: float = 0.60
var requires_seals: Array[String] = []
var engaged: bool = false
var defeated_permanently: bool = false
var phase: int = 1
var intro_timer: float = 0.0
var intro_seen: bool = false
var accent_color: Color = COL_AMBER
var geometry_ref: AtlasGeometry = null


func setup_boss(cfg: Dictionary) -> void:
	is_boss = true
	seal_id = str(cfg.get("seal_id", ""))
	arena_center = Vector2(float(cfg.get("x", 0.0)), float(cfg.get("y", 0.0)))
	arena_radius = float(cfg.get("arena_radius", 580.0))
	requires_seals.clear()
	for s in cfg.get("requires_seals", []):
		requires_seals.append(str(s))
	accent_color = MathField.domain_color(seal_id) if seal_id != "origin_final" else COL_GOLD
	setup_entity(str(cfg.get("id", "")), arena_center, int(cfg.get("k", 0)), cfg)


func can_unlock(gs: GameState) -> bool:
	if defeated_permanently:
		return false
	if gs != null and ((seal_id == "origin_final" and gs.final_boss_defeated) or (seal_id != "origin_final" and gs.has_seal(seal_id))):
		return false
	if requires_seals.is_empty():
		return true
	if gs == null:
		return false
	for s in requires_seals:
		if not gs.has_seal(s):
			return false
	return true


func reset_entity() -> void:
	engaged = false
	phase = 1
	intro_timer = 0.0
	super.reset_entity()
	cooldown = 1.0


func engage() -> void:
	if engaged or not alive:
		return
	engaged = true
	phase = 1
	intro_timer = INTRO_DURATION if not intro_seen else 0.0
	intro_seen = true
	cooldown = 0.75
	if hub:
		hub.call("on_boss_engaged", self)


func _tick_intro(dt: float) -> bool:
	if intro_timer > 0.0:
		intro_timer = maxf(0.0, intro_timer - dt)
		return true
	return false


func get_intro_progress() -> float:
	if intro_timer <= 0.0:
		return 1.0
	return clampf(1.0 - (intro_timer / INTRO_DURATION), 0.0, 1.0)


func get_hp_ratio() -> float:
	return clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)


func append_arena_extra_lines(_pts: PackedVector2Array, _cols: PackedColorArray) -> void:
	pass


func on_external_curve_inverted(_curve_id: String) -> void:
	pass


func _enter_phase(new_phase: int) -> void:
	if phase == new_phase:
		return
	phase = new_phase
	trigger_hitstop(0.11)
	if hub:
		hub.call("request_hitstop", 0.11)
		hub.call("spawn_fx_ring", global_position, 24.0, 260.0, COL_GOLD, 0.55)
		hub.call("play_sfx", "invert", -2.0)


func _on_defeated() -> void:
	if not alive:
		return
	alive = false
	engaged = false
	defeated_permanently = true
	visible = false
	if hub:
		hub.call("on_boss_defeated", self)
