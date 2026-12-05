class_name ContinuumRoom
extends Node2D

## Salle continue du Continuum (zéro portail, transitions bord-à-bord fluides).
## Relie automatiquement ses entités (mobs, mécanismes 5A/5C, sanctuaire, superposition, boss) au WorldManager.

signal mob_count_changed(remaining: int)
signal mechanism_discovered(entry_id: String)
signal checkpoint_reached(room_id: String, pos: Vector2)
signal secret_reached(secret_id: String)
signal boss_spawned(boss: BossSovereignEquation)
signal boss_victory_triggered()

const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@export var room_id: String = "OriginCore"
@export var room_title: String = "L'ORIGINE"
@export var room_size: Vector2 = Vector2(1800.0, 900.0)
@export var domain_id: DomainRegistry.DomainId = DomainRegistry.DomainId.ORIGIN
@export var edge_west_room: String = ""
@export var edge_east_room: String = ""
@export var auto_combat_focus: bool = false
@export var has_west_wall: bool = true
@export var has_east_wall: bool = true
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

	var entities_root: Node = get_node_or_null("Entities")
	if entities_root == null:
		entities_root = self

	# 1. Mobs de salle
	for child in _find_all_children(self):
		if child is MobGlyph:
			var m := child as MobGlyph
			m.juice = juice
			m.hero = hero
			if not m.died.is_connected(_on_mob_died):
				m.died.connect(_on_mob_died)
		elif child is MobMultiplier:
			var mm := child as MobMultiplier
			mm.juice = juice
			mm.hero = hero
			if not mm.died.is_connected(_on_any_enemy_died):
				mm.died.connect(_on_any_enemy_died)
			if not mm.split_occurred.is_connected(_on_multiplier_split):
				mm.split_occurred.connect(_on_multiplier_split)
		elif child is MinibossBinomial:
			var mb := child as MinibossBinomial
			mb.setup(hero, juice)
			if not mb.miniboss_defeated.is_connected(_on_miniboss_binomial_defeated):
				mb.miniboss_defeated.connect(_on_miniboss_binomial_defeated)
		elif child is EqualityBalancePair:
			var eq := child as EqualityBalancePair
			eq.juice = juice
			if not eq.balance_activated.is_connected(_on_balance_activated):
				eq.balance_activated.connect(_on_balance_activated)
			# Si déjà résolu dans la sauvegarde pour Alg03, on peut garder résolu ou rejouable ; par défaut actif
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

	# 2. En Arène Souveraine, verrouille la barrière et lance le duel si non vaincu
	if is_boss_room and save_mgr != null:
		var defeated: bool = save_mgr.is_boss_defeated("sovereign_equation")
		_set_barriers_locked(not defeated, false)
		if not defeated:
			call_deferred("_start_boss_encounter")


func apply_world_state(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	var alg_awakened: bool = save_mgr.is_domain_awakened("ALGEBRA")

	# Solidification des Nœuds de Superposition (6B)
	for sp in get_superposition_nodes():
		sp.apply_awakened_state(save_mgr.is_domain_awakened(sp.required_domain))

	# Sceau Ouest & conduit lumineux dans OriginCore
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

	# Lueur douce du Cœur scellé qui s'anime quand le 1er Sceau est éveillé
	var core_glow: CanvasItem = get_node_or_null("OriginMonument/CoreAwakenedGlow") as CanvasItem
	if core_glow:
		core_glow.visible = alg_awakened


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
	_set_barriers_locked(false, true)
	boss_victory_triggered.emit()


func _set_barriers_locked(locked: bool, play_vfx: bool) -> void:
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			(n as ArenaLockBarrier).set_locked(locked, play_vfx)


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_emit_mob_count")


func _on_any_enemy_died(_mob: Node) -> void:
	call_deferred("_emit_mob_count")


func _on_multiplier_split(clone_a: MobMultiplier, clone_b: MobMultiplier) -> void:
	for c in [clone_a, clone_b]:
		if is_instance_valid(c) and not c.died.is_connected(_on_any_enemy_died):
			c.died.connect(_on_any_enemy_died)
	call_deferred("_emit_mob_count")


func _on_miniboss_binomial_defeated() -> void:
	if _save_mgr:
		_save_mgr.mark_miniboss_defeated("binomial")
		_save_mgr.save_to_file()
	_set_barriers_locked(false, true)
	mechanism_discovered.emit("miniboss_binomial")
	call_deferred("_emit_mob_count")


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
