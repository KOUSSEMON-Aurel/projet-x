class_name MinibossBinomial
extends Node2D

## Mini-Boss « Le Binôme » (+x lié à −b) — Profondeur Tactique V1.3a :
##   - Duo chorégraphié relié par un fil d'égalité '='.
##   - Si |hp_x − hp_b| dépasse 25 % du max_hp, le plus sain transfère 12 PV au plus faible
##     et les deux s'enragent pendant 4,0 s !
##   - Contre-jeu : Combat équilibré, Collision '= 0' (Impulsion −), ou Construction '='.
##   - Vaincre Le Binôme déverrouille la suite et valide l'entrée Carnet `miniboss_binomial`.

signal miniboss_defeated()
signal energy_transferred(from_side: String, to_side: String, amount: int)

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")

var juice: ArenaJuice = null
var hero: HeroController = null
var transfer_count: int = 0
var collision_zero_count: int = 0

var _transfer_cd: float = 0.0
var _defeated: bool = false

@onready var duelist_x: BinomialDuelist = $DuelistX
@onready var duelist_b: BinomialDuelist = $DuelistB
@onready var balance_link: Line2D = $BalanceLinkLine


func _ready() -> void:
	if duelist_x and duelist_b:
		duelist_x.partner = duelist_b
		duelist_b.partner = duelist_x
		duelist_x.duelist_hit.connect(_on_duelist_hit)
		duelist_b.duelist_hit.connect(_on_duelist_hit)
		duelist_x.duelist_launched_collision.connect(_on_duelists_collided)
		duelist_b.duelist_launched_collision.connect(_on_duelists_collided)
		duelist_x.duelist_defeated.connect(_on_duelist_defeated)
		duelist_b.duelist_defeated.connect(_on_duelist_defeated)


func _exit_tree() -> void:
	if juice and juice.audio:
		juice.audio.set_intensity_layer(false)


func setup(target_hero: HeroController, arena_juice: ArenaJuice) -> void:
	hero = target_hero
	juice = arena_juice
	if duelist_x:
		duelist_x.hero = target_hero
		duelist_x.juice = arena_juice
		duelist_x.reset_engage_grace()
	if duelist_b:
		duelist_b.hero = target_hero
		duelist_b.juice = arena_juice
		duelist_b.reset_engage_grace()


func _physics_process(delta: float) -> void:
	if _defeated:
		return
	_transfer_cd = maxf(0.0, _transfer_cd - delta)
	_update_balance_link()


func _update_balance_link() -> void:
	if balance_link == null:
		return
	if not is_instance_valid(duelist_x) or not is_instance_valid(duelist_b) or not duelist_x.is_alive() or not duelist_b.is_alive():
		balance_link.visible = false
		return
	balance_link.visible = true
	balance_link.clear_points()
	var px: Vector2 = to_local(duelist_x.global_position)
	var pb: Vector2 = to_local(duelist_b.global_position)
	var mid: Vector2 = (px + pb) * 0.5 + Vector2(0.0, -18.0)
	balance_link.add_point(px)
	balance_link.add_point(mid)
	balance_link.add_point(pb)
	var diff_ratio: float = absf(float(duelist_x.hp - duelist_b.hp)) / float(maxi(1, duelist_x.max_hp))
	balance_link.default_color = Color(0.98, 0.80, 0.42, 0.88) if diff_ratio > 0.20 else Color(0.90, 0.94, 1.0, 0.58)
	balance_link.width = 4.2 if diff_ratio > 0.20 else 2.6


func _on_duelist_hit(_duelist: BinomialDuelist, _dmg: int) -> void:
	check_imbalance_transfer()


func check_imbalance_transfer() -> bool:
	if _defeated or _transfer_cd > 0.0:
		return false
	if not is_instance_valid(duelist_x) or not is_instance_valid(duelist_b):
		return false
	if not duelist_x.is_alive() or not duelist_b.is_alive():
		return false
	var diff_ratio: float = absf(float(duelist_x.hp - duelist_b.hp)) / float(maxi(1, duelist_x.max_hp))
	if diff_ratio <= 0.25:
		return false

	_transfer_cd = 1.6
	var strong: BinomialDuelist = duelist_x if duelist_x.hp > duelist_b.hp else duelist_b
	var weak: BinomialDuelist = duelist_b if strong == duelist_x else duelist_x
	var amount: int = 12
	strong.receive_energy_transfer(-amount)
	weak.receive_energy_transfer(amount)
	duelist_x.set_enraged(4.0)
	duelist_b.set_enraged(4.0)
	transfer_count += 1

	var from_s: String = strong.term_id
	var to_s: String = weak.term_id
	energy_transferred.emit(from_s, to_s, amount)

	if juice:
		juice.add_camera_shake(0.38, Vector2.UP)
		juice.trigger_shockwave((strong.global_position + weak.global_position) * 0.5, 0.42, 0.044, 0.34, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), weak.global_position, "gold", Vector2.UP, 16)
		if juice.audio:
			juice.audio.play_boss_transpose()
	return true


func _on_duelists_collided(a: BinomialDuelist, b: BinomialDuelist) -> void:
	if _defeated or not a.is_alive() or not b.is_alive():
		return
	collision_zero_count += 1
	a.state = BinomialDuelist.State.STUNNED
	a._state_timer = 1.2
	b.state = BinomialDuelist.State.STUNNED
	b._state_timer = 1.2
	var mid: Vector2 = (a.global_position + b.global_position) * 0.5
	var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
	if get_parent():
		get_parent().add_child(burst)
		burst.trigger(mid, juice, hero, null)
	# L'impact '= 0' inflige les deux gros dégâts simultanément -> respecte l'équilibre !
	a.take_shared_equality_damage(42)
	b.take_shared_equality_damage(42)


func _on_duelist_defeated(_d: BinomialDuelist) -> void:
	if _defeated:
		return
	var x_alive: bool = is_instance_valid(duelist_x) and duelist_x.is_alive()
	var b_alive: bool = is_instance_valid(duelist_b) and duelist_b.is_alive()
	if x_alive or b_alive:
		if juice and juice.audio:
			juice.audio.set_intensity_layer(true)
		return
	_defeated = true
	if juice and juice.audio:
		juice.audio.set_intensity_layer(false)
		juice.audio.play_boss_collapse()
	miniboss_defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(queue_free)
