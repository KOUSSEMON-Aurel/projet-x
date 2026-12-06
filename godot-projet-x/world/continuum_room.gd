class_name ContinuumRoom
extends Node2D

## Salle continue du Continuum (V1.3b : 4 directions + paliers multiples du Puits Alg03).
## Relie automatiquement ses entités (mobs, mécanismes 5A/5C, raccourcis, théorème secret, mini-boss, boss)
## au WorldManager sans aucun portail artificiel.

signal mob_count_changed(remaining: int)
signal mechanism_discovered(entry_id: String)
signal checkpoint_reached(room_id: String, pos: Vector2)
signal secret_reached(secret_id: String)
signal shortcut_opened(shortcut_id: String)
signal theorem_claimed(secret_id: String, notebook_entry_id: String)
signal transition_requested(target_room_id: String, target_spawn_id: String, direction: String)
signal return_to_origin_requested()
signal boss_spawned(boss: BossSovereignEquation)
signal boss_victory_triggered()

const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@export var room_id: String = "OriginCore"
@export var room_title: String = "L'ORIGINE"
@export var room_size: Vector2 = Vector2(1800.0, 900.0)
@export var domain_id: DomainRegistry.DomainId = DomainRegistry.DomainId.ORIGIN
@export var edge_west_room: String = ""
@export var edge_east_room: String = ""
@export var edge_north_room: String = ""
@export var edge_south_room: String = ""
@export var auto_combat_focus: bool = false
@export var has_west_wall: bool = true
@export var has_east_wall: bool = true
@export var is_miniboss_room: bool = false
@export var miniboss_id: String = ""
@export var is_boss_room: bool = false

var _hero: HeroController = null
var _juice: ArenaJuice = null
var _save_mgr: SaveManager = null
var _boss_started: bool = false
var _active_boss: BossSovereignEquation = null


func configure_room(hero: HeroController, juice: ArenaJuice, save_mgr: SaveManager) -> void:
	_hero = hero
	_juice = juice
	_save_mgr = save_mgr

	for child in _find_all_children(self):
		if child is MobGlyph:
			var m := child as MobGlyph
			m.juice = juice
			m.hero = hero
			if not m.died.is_connected(_on_mob_died):
				m.died.connect(_on_mob_died)
			if not m.law_observed.is_connected(_on_law_observed):
				m.law_observed.connect(_on_law_observed)
		elif child is MobMultiplier:
			var mm := child as MobMultiplier
			mm.juice = juice
			mm.hero = hero
			if not mm.died.is_connected(_on_any_enemy_died):
				mm.died.connect(_on_any_enemy_died)
			if not mm.split_occurred.is_connected(_on_multiplier_split):
				mm.split_occurred.connect(_on_multiplier_split)
			if not mm.law_observed.is_connected(_on_law_observed):
				mm.law_observed.connect(_on_law_observed)
		elif child is MinibossBinomial:
			var mb := child as MinibossBinomial
			if save_mgr and save_mgr.has_defeated_miniboss("binomial"):
				mb.queue_free()
			else:
				mb.setup(hero, juice)
				if not mb.miniboss_defeated.is_connected(_on_miniboss_binomial_defeated):
					mb.miniboss_defeated.connect(_on_miniboss_binomial_defeated)
		elif child is EqualityBalancePair:
			var eq := child as EqualityBalancePair
			eq.juice = juice
			if not eq.balance_activated.is_connected(_on_balance_activated):
				eq.balance_activated.connect(_on_balance_activated)
		elif child is FluxInverter:
			var fl := child as FluxInverter
			fl.juice = juice
			if not fl.flux_neutralized.is_connected(_on_flux_neutralized):
				fl.flux_neutralized.connect(_on_flux_neutralized)
		elif child is ShortcutPivot:
			var sp := child as ShortcutPivot
			sp.juice = juice
			if save_mgr:
				sp.set_already_opened(save_mgr.is_shortcut_opened(sp.shortcut_id))
			if not sp.shortcut_activated.is_connected(_on_shortcut_activated):
				sp.shortcut_activated.connect(_on_shortcut_activated)
		elif child is TheoremStele:
			var ts := child as TheoremStele
			ts.juice = juice
			if save_mgr:
				ts.set_already_claimed(ts.secret_id in save_mgr.reached_secrets or save_mgr.max_impulse_charges >= 3)
			if not ts.theorem_claimed.is_connected(_on_theorem_claimed):
				ts.theorem_claimed.connect(_on_theorem_claimed)
		elif child is OriginReturnBeacon:
			var ob := child as OriginReturnBeacon
			ob.juice = juice
			if not ob.return_to_origin_requested.is_connected(_on_return_beacon_triggered):
				ob.return_to_origin_requested.connect(_on_return_beacon_triggered)
		elif child is RoomTransitionZone:
			var tz := child as RoomTransitionZone
			if not tz.transition_requested.is_connected(_on_zone_transition_requested):
				tz.transition_requested.connect(_on_zone_transition_requested)
		elif child is SanctuaryZero:
			var sz := child as SanctuaryZero
			sz.juice = juice
			if not sz.sanctuary_activated.is_connected(_on_sanctuary_activated):
				sz.sanctuary_activated.connect(_on_sanctuary_activated)
		elif child is BelvedereShard:
			var bs := child as BelvedereShard
			bs.juice = juice
			if save_mgr:
				bs.set_already_collected(bs.secret_id in save_mgr.reached_secrets)
			if not bs.secret_collected.is_connected(_on_secret_collected):
				bs.secret_collected.connect(_on_secret_collected)
		elif child is MinusEmitter:
			var em := child as MinusEmitter
			em.juice = juice
			em.hero = hero
		elif child is ArenaLockBarrier:
			var bar := child as ArenaLockBarrier
			bar.juice = juice

	apply_world_state(save_mgr)

	# En Arène Souveraine, lance le duel si non vaincu
	if is_boss_room and save_mgr != null:
		var defeated: bool = save_mgr.is_boss_defeated("sovereign_equation")
		if not defeated:
			call_deferred("_start_boss_encounter")


func apply_world_state(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	var alg_awakened: bool = save_mgr.is_domain_awakened("ALGEBRA")

	# 1. Solidification des Nœuds de Superposition (6B)
	for sp in get_superposition_nodes():
		sp.apply_awakened_state(save_mgr.is_domain_awakened(sp.required_domain))

	# 2. Barrières de verrouillage (Raccourci, Mini-Boss, Boss)
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			var locked: bool = false
			if not bar.shortcut_id.is_empty():
				locked = not save_mgr.is_shortcut_opened(bar.shortcut_id)
			elif not bar.miniboss_id.is_empty():
				locked = not save_mgr.has_defeated_miniboss(bar.miniboss_id)
			elif not bar.boss_id.is_empty():
				locked = not save_mgr.is_boss_defeated(bar.boss_id)
			elif is_boss_room:
				locked = not save_mgr.is_boss_defeated("sovereign_equation")
			elif is_miniboss_room and not miniboss_id.is_empty():
				locked = not save_mgr.has_defeated_miniboss(miniboss_id)
			bar.set_locked(locked, false)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			var unlocked: bool = true
			if not tz.required_shortcut_id.is_empty():
				unlocked = unlocked and save_mgr.is_shortcut_opened(tz.required_shortcut_id)
			if not tz.required_miniboss_id.is_empty():
				unlocked = unlocked and save_mgr.has_defeated_miniboss(tz.required_miniboss_id)
			if not tz.required_boss_id.is_empty():
				unlocked = unlocked and save_mgr.is_boss_defeated(tz.required_boss_id)
			tz.set_unlocked(unlocked)
		elif n is ShortcutPivot:
			var piv := n as ShortcutPivot
			piv.set_already_opened(save_mgr.is_shortcut_opened(piv.shortcut_id))
		elif n is TheoremStele:
			var ts := n as TheoremStele
			ts.set_already_claimed(ts.secret_id in save_mgr.reached_secrets or save_mgr.max_impulse_charges >= 3)
		elif n is OriginReturnBeacon:
			(n as OriginReturnBeacon).set_beacon_active(save_mgr.is_boss_defeated("sovereign_equation"), false)

	# 3. Sceau Ouest & conduit lumineux dans OriginCore
	var seal_west: CanvasItem = get_node_or_null("OriginMonument/SealWest") as CanvasItem
	var seal_west_glow: CanvasItem = get_node_or_null("OriginMonument/SealWestGlow") as CanvasItem
	var conduit_west: Line2D = get_node_or_null("OriginMonument/ConduitWest") as Line2D
	if seal_west:
		seal_west.modulate = Color(1.12, 1.04, 0.84, 1.0) if alg_awakened else Color(0.50, 0.54, 0.64, 0.45)
	if seal_west_glow:
		seal_west_glow.visible = alg_awakened
	if conduit_west:
		conduit_west.default_color = Color(0.92, 0.80, 0.50, 0.88) if alg_awakened else Color(0.55, 0.60, 0.72, 0.16)
		conduit_west.width = 4.2 if alg_awakened else 1.8

	var core_glow: CanvasItem = get_node_or_null("OriginMonument/CoreAwakenedGlow") as CanvasItem
	if core_glow:
		core_glow.visible = alg_awakened


func get_spawn_position(spawn_id: String) -> Vector2:
	var sp_root: Node = get_node_or_null("SpawnPoints")
	if sp_root:
		if not spawn_id.is_empty():
			var marker: Node2D = sp_root.get_node_or_null(spawn_id) as Node2D
			if marker:
				return marker.position
		var fallback: Node2D = sp_root.get_node_or_null("default") as Node2D
		if fallback:
			return fallback.position
	return Vector2.ZERO


func get_transition_zones() -> Array[RoomTransitionZone]:
	var out: Array[RoomTransitionZone] = []
	for n in _find_all_children(self):
		if n is RoomTransitionZone:
			out.append(n as RoomTransitionZone)
	return out


func get_superposition_nodes() -> Array[SuperpositionPlatform]:
	var out: Array[SuperpositionPlatform] = []
	for n in _find_all_children(self):
		if n is SuperpositionPlatform:
			out.append(n as SuperpositionPlatform)
	return out


func get_alive_enemy_count() -> int:
	var count: int = 0
	for n in _find_all_children(self):
		if (n is MobGlyph or n is MobMultiplier) and is_instance_valid(n) and not n.is_queued_for_deletion():
			count += 1
		elif n is BinomialDuelist and is_instance_valid(n) and (n as BinomialDuelist).is_alive():
			count += 1
	if is_instance_valid(_active_boss) and not _active_boss.is_queued_for_deletion():
		count += 1
	return count


func force_start_boss_for_capture() -> BossSovereignEquation:
	if not is_instance_valid(_active_boss):
		_start_boss_encounter()
	return _active_boss


func _start_boss_encounter() -> void:
	if _boss_started or not is_instance_valid(_hero):
		return
	_boss_started = true
	var boss: BossSovereignEquation = BOSS_SCENE.instantiate() as BossSovereignEquation
	boss.arena_center = Vector2(room_size.x * 0.5, 435.0)
	boss.arena_half_width = maxf(680.0, room_size.x * 0.5 - 94.0)
	boss.floor_y = 640.0
	var holder: Node = get_node_or_null("Entities")
	if holder == null:
		holder = self
	holder.add_child(boss)
	_active_boss = boss
	boss.boss_defeated.connect(_on_boss_defeated)
	boss_spawned.emit(boss)
	boss.start_encounter(_hero, _juice)


func _on_boss_defeated() -> void:
	_active_boss = null
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			if bar.boss_id == "sovereign_equation" or (is_boss_room and bar.shortcut_id.is_empty() and bar.miniboss_id.is_empty()):
				bar.set_locked(false, true)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			if tz.required_boss_id == "sovereign_equation":
				tz.set_unlocked(true)
		elif n is OriginReturnBeacon:
			(n as OriginReturnBeacon).set_beacon_active(true, true)
	boss_victory_triggered.emit()


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_emit_mob_count")


func _on_any_enemy_died(_mob: Node) -> void:
	call_deferred("_emit_mob_count")


func _on_law_observed(entry_id: String) -> void:
	mechanism_discovered.emit(entry_id)


func _on_multiplier_split(clone_a: MobMultiplier, clone_b: MobMultiplier) -> void:
	for c in [clone_a, clone_b]:
		if is_instance_valid(c):
			if not c.died.is_connected(_on_any_enemy_died):
				c.died.connect(_on_any_enemy_died)
			if not c.law_observed.is_connected(_on_law_observed):
				c.law_observed.connect(_on_law_observed)
	call_deferred("_emit_mob_count")


func _on_miniboss_binomial_defeated() -> void:
	if _save_mgr:
		_save_mgr.mark_miniboss_defeated("binomial")
		_save_mgr.save_to_file()
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			if bar.miniboss_id == "binomial" or (is_miniboss_room and bar.shortcut_id.is_empty()):
				bar.set_locked(false, true)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			if tz.required_miniboss_id == "binomial":
				tz.set_unlocked(true)
	mechanism_discovered.emit("miniboss_binomial")
	call_deferred("_emit_mob_count")


func _on_shortcut_activated(sid: String) -> void:
	for n in _find_all_children(self):
		if n is ArenaLockBarrier and (n as ArenaLockBarrier).shortcut_id == sid:
			(n as ArenaLockBarrier).set_locked(false, true)
		elif n is RoomTransitionZone and (n as RoomTransitionZone).required_shortcut_id == sid:
			(n as RoomTransitionZone).set_unlocked(true)
	shortcut_opened.emit(sid)


func _on_theorem_claimed(sid: String, entry_id: String) -> void:
	theorem_claimed.emit(sid, entry_id)


func _on_flux_neutralized() -> void:
	mechanism_discovered.emit("polarity_double_neg")


func _on_zone_transition_requested(target_room_id: String, target_spawn_id: String, direction: String) -> void:
	transition_requested.emit(target_room_id, target_spawn_id, direction)


func _on_return_beacon_triggered() -> void:
	return_to_origin_requested.emit()


func _emit_mob_count() -> void:
	mob_count_changed.emit(get_alive_enemy_count())


func _on_balance_activated(solved_inverted: bool) -> void:
	if solved_inverted:
		mechanism_discovered.emit("systemic_invert_bridge")
	else:
		mechanism_discovered.emit("alg_balance_pair")


func _on_sanctuary_activated(pos: Vector2) -> void:
	checkpoint_reached.emit(room_id, pos)


func _on_secret_collected(secret_id: String) -> void:
	secret_reached.emit(secret_id)


func _find_all_children(node: Node) -> Array[Node]:
	var acc: Array[Node] = []
	for c in node.get_children():
		acc.append(c)
		acc.append_array(_find_all_children(c))
	return acc
