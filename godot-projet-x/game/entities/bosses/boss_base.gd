class_name BossBase
extends EnemyBase

## Classe mère des 6 Boss de Domaines + Boss Final L'Hyper-Souverain (arènes ouvertes sans murs).
## ZÉRO barre de vie UI flottante : l'intégrité, les phases et les ouvertures sont diégétiques.

const INTRO_DURATION := 1.10
const PHASE_BREATH_DURATION := 0.65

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
var phase_grace_t: float = 0.0
var accent_color: Color = COL_AMBER
var geometry_ref: AtlasGeometry = null
var hits_all_k_planes: bool = false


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
	phase_grace_t = 0.0
	super.reset_entity()
	cooldown = 1.05


func engage() -> void:
	if engaged or not alive:
		return
	engaged = true
	phase = 1
	phase_grace_t = 0.0
	intro_timer = INTRO_DURATION if not intro_seen else 0.0
	intro_seen = true
	cooldown = 0.80
	if hub:
		hub.call("on_boss_engaged", self)


func _tick_intro(dt: float) -> bool:
	if intro_timer > 0.0:
		intro_timer = maxf(0.0, intro_timer - dt)
		return true
	return false


func _tick_phase_grace(dt: float) -> bool:
	## Brève respiration lisible après un changement de phase (zéro coup gratuit en sortie de hitstop).
	if phase_grace_t > 0.0:
		phase_grace_t = maxf(0.0, phase_grace_t - dt)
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


func _on_phase_entered(_new_phase: int) -> void:
	pass


func _enter_phase(new_phase: int) -> void:
	if phase == new_phase:
		return
	phase = new_phase
	phase_grace_t = PHASE_BREATH_DURATION
	state = "patrol"
	_clear_telegraph()
	windup_off = Vector2.ZERO
	cooldown = maxf(cooldown, 0.55)
	squash_vel += 2.2
	_on_phase_entered(new_phase)
	trigger_hitstop(0.11)
	if hub:
		hub.call("request_hitstop", 0.11)
		hub.call("spawn_fx_ring", global_position, 24.0, 290.0, COL_GOLD, 0.58)
		hub.call("spawn_fx_ring", global_position, 18.0, 185.0, accent_color, 0.44)
		hub.call("play_sfx", "boss_phase", -1.8)


func _draw_phase_pulse(base_r: float) -> void:
	if phase_grace_t <= 0.0:
		return
	var u: float = 1.0 - clampf(phase_grace_t / PHASE_BREATH_DURATION, 0.0, 1.0)
	var r: float = lerpf(base_r * 0.72, base_r * 1.72, u)
	var a: float = (1.0 - u) * 0.94
	_arc_glow_fg(Vector2.ZERO, r, 0.0, TAU, 24, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a), 0.34)
	_arc(_thin_pts, _thin_col, Vector2.ZERO, r * 0.84, 0.0, TAU, 20, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, a * 0.68))


func _draw_integrity_ring(ring_r: float, segments: int, col_lit: Color) -> void:
	## Anneau d'intégrité diégétique segmenté autour du noyau (remplace toute barre de vie UI).
	var lit: int = clampi(int(ceil(get_hp_ratio() * float(segments))), 0, segments)
	var step: float = TAU / float(segments)
	var gap: float = 0.095
	for i in range(segments):
		var a0: float = -PI * 0.5 + float(i) * step + gap
		var a1: float = -PI * 0.5 + float(i + 1) * step - gap
		if i < lit:
			_arc_glow_fg(Vector2.ZERO, ring_r, a0, a1, 5, col_lit, 0.22)
		else:
			_arc(_thin_pts, _thin_col, Vector2.ZERO, ring_r, a0, a1, 4, COL_SCAR)


func _cleanup_on_defeat() -> void:
	pass


func _on_defeated() -> void:
	if not alive:
		return
	alive = false
	engaged = false
	defeated_permanently = true
	visible = false
	phase_grace_t = 0.0
	_clear_telegraph()
	windup_off = Vector2.ZERO
	linked_partner = null
	link_timer = 0.0
	_cleanup_on_defeat()
	if hub:
		hub.call("on_boss_defeated", self)
