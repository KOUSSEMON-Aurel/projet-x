class_name PropertySystem
extends RefCounted

## État pur du noyau losange du héros (Parade/Absorption 3A, Impulsion 3C, Construction 3B).

enum PropertyType {
	NONE,
	NEGATE, # − (Inversion de vecteur vitesse / Annulation = 0)
	EQUAL,  # = (Propagation / Stabilisation d'équilibre)
}

signal property_changed(new_prop: PropertyType)
signal resonance_changed(value: float, max_value: float)

const MAX_RESONANCE: float = 100.0
const CONSTRUCT_COST: float = 100.0

var held_property: PropertyType = PropertyType.NONE
var resonance: float = 0.0
var active_domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA


func absorb_property(prop: PropertyType, bonus_resonance: float = 22.0) -> void:
	if prop == PropertyType.NONE:
		return
	held_property = prop
	property_changed.emit(held_property)
	add_resonance(bonus_resonance)


func set_held_property(prop: PropertyType) -> void:
	held_property = prop
	property_changed.emit(held_property)


func has_property() -> bool:
	return held_property != PropertyType.NONE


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


func reset() -> void:
	held_property = PropertyType.NONE
	resonance = 0.0
	property_changed.emit(held_property)
	resonance_changed.emit(resonance, MAX_RESONANCE)


static func property_symbol(prop: PropertyType) -> String:
	match prop:
		PropertyType.NEGATE:
			return "−"
		PropertyType.EQUAL:
			return "="
		_:
			return ""
