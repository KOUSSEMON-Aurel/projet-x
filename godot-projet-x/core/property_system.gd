class_name PropertySystem
extends RefCounted

## État pur du noyau losange du héros (Parade/Absorption 3A, Impulsion 3C à charges anti-spam, Construction 3B).

enum PropertyType {
	NONE,
	NEGATE, # − (Inversion de vecteur vitesse / Annulation = 0)
	EQUAL,  # = (Propagation / Stabilisation d'équilibre)
}

signal property_changed(new_prop: PropertyType)
signal resonance_changed(value: float, max_value: float)
signal impulse_charges_changed(current: int, maximum: int)

const MAX_RESONANCE: float = 100.0
const CONSTRUCT_COST: float = 100.0
const HEAL_COST: float = 100.0
const HEAL_AMOUNT: int = 2
const MAX_IMPULSE_CHARGES: int = 2
const MELEE_HITS_PER_CHARGE: int = 2

var max_impulse_charges: int = MAX_IMPULSE_CHARGES
var held_property: PropertyType = PropertyType.NONE
var resonance: float = 0.0
var impulse_charges: int = MAX_IMPULSE_CHARGES
var _melee_hit_counter: int = 0
var active_domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA


func set_max_impulse_charges(val: int) -> void:
	max_impulse_charges = maxi(2, val)
	impulse_charges = mini(impulse_charges, max_impulse_charges)
	impulse_charges_changed.emit(impulse_charges, max_impulse_charges)


func absorb_property(prop: PropertyType, bonus_resonance: float = 35.0) -> void:
	if prop == PropertyType.NONE:
		return
	held_property = prop
	property_changed.emit(held_property)
	add_resonance(bonus_resonance)
	on_parry_recharges_impulse()


func set_held_property(prop: PropertyType) -> void:
	held_property = prop
	if prop != PropertyType.NONE:
		impulse_charges = max_impulse_charges
		impulse_charges_changed.emit(impulse_charges, max_impulse_charges)
	property_changed.emit(held_property)


func has_property() -> bool:
	return held_property != PropertyType.NONE


func can_fire_impulse(in_active_combat: bool) -> bool:
	if not has_property():
		return false
	if in_active_combat:
		return impulse_charges > 0
	return true


func spend_impulse_charge(in_active_combat: bool) -> bool:
	if not can_fire_impulse(in_active_combat):
		return false
	if in_active_combat:
		impulse_charges = maxi(0, impulse_charges - 1)
		impulse_charges_changed.emit(impulse_charges, max_impulse_charges)
	return true


func on_melee_hit_recharges_impulse() -> void:
	if impulse_charges >= max_impulse_charges:
		_melee_hit_counter = 0
		return
	_melee_hit_counter += 1
	if _melee_hit_counter >= MELEE_HITS_PER_CHARGE:
		_melee_hit_counter = 0
		impulse_charges = mini(max_impulse_charges, impulse_charges + 1)
		impulse_charges_changed.emit(impulse_charges, max_impulse_charges)


func on_parry_recharges_impulse() -> void:
	var prev: int = impulse_charges
	impulse_charges = mini(max_impulse_charges, impulse_charges + 1)
	if impulse_charges != prev:
		impulse_charges_changed.emit(impulse_charges, max_impulse_charges)


func refill_impulse_charges() -> void:
	impulse_charges = max_impulse_charges
	_melee_hit_counter = 0
	impulse_charges_changed.emit(impulse_charges, max_impulse_charges)


func consume_property() -> PropertyType:
	var prop: PropertyType = held_property
	if held_property != PropertyType.NONE:
		held_property = PropertyType.NONE
		property_changed.emit(held_property)
	return prop


func add_resonance(amount: float) -> void:
	var next_val: float = clampf(resonance + amount, 0.0, MAX_RESONANCE)
	if not is_equal_approx(next_val, resonance):
		resonance = next_val
		resonance_changed.emit(resonance, MAX_RESONANCE)


func can_construct() -> bool:
	return resonance >= CONSTRUCT_COST - 0.01


func spend_construct() -> bool:
	if not can_construct():
		return false
	resonance = 0.0
	resonance_changed.emit(resonance, MAX_RESONANCE)
	return true


func can_heal() -> bool:
	return resonance >= HEAL_COST - 0.01


func spend_heal() -> bool:
	if not can_heal():
		return false
	resonance = 0.0
	resonance_changed.emit(resonance, MAX_RESONANCE)
	return true


func reset() -> void:
	held_property = PropertyType.NONE
	resonance = 0.0
	impulse_charges = max_impulse_charges
	_melee_hit_counter = 0
	property_changed.emit(held_property)
	resonance_changed.emit(resonance, MAX_RESONANCE)
	impulse_charges_changed.emit(impulse_charges, max_impulse_charges)


static func property_symbol(prop: PropertyType) -> String:
	match prop:
		PropertySystem.PropertyType.NEGATE:
			return "−"
		PropertySystem.PropertyType.EQUAL:
			return "="
		_:
			return ""
