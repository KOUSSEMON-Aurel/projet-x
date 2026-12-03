extends SceneTree

## Tests unitaires headless de la couche pure core/ (DomainRegistry, PropertySystem, CombatMath).

func _init() -> void:
	print("=== RUNNING HEADLESS CORE UNIT TESTS ===")
	_test_domain_registry()
	_test_property_system()
	_test_combat_math()
	print("=== ALL CORE TESTS PASSED (100%) ===")
	quit(0)


func _test_domain_registry() -> void:
	var accent: Color = DomainRegistry.get_accent(DomainRegistry.DomainId.ALGEBRA)
	assert(accent.is_equal_approx(DomainRegistry.COLOR_GOLD), "Algebra accent must be Pale Gold #E6C67A")
	var scale: PackedFloat32Array = DomainRegistry.get_scale_hz(DomainRegistry.DomainId.ALGEBRA)
	assert(scale.size() >= 7, "Algebra scale must contain at least 7 notes")
	assert(absf(DomainRegistry.midi_to_hz(69.0) - 440.0) < 0.01, "A4 MIDI 69 must equal 440 Hz")
	print("  [PASS] DomainRegistry")


func _test_property_system() -> void:
	var ps := PropertySystem.new()
	assert(not ps.has_property(), "Starts virgin")
	assert(not ps.can_construct(), "Cannot construct at 0 resonance")

	ps.absorb_property(PropertySystem.PropertyType.NEGATE, 30.0)
	assert(ps.has_property(), "Should hold NEGATE after 3A absorb")
	assert(ps.held_property == PropertySystem.PropertyType.NEGATE, "Held property must be NEGATE")
	assert(is_equal_approx(ps.resonance, 30.0), "Resonance must increment on absorb")

	# Patch 1.5b: Property stays persistent across Impulsion uses until replaced by another absorb!
	assert(ps.held_property == PropertySystem.PropertyType.NEGATE, "Property persists until replaced")
	ps.absorb_property(PropertySystem.PropertyType.EQUAL, 20.0)
	assert(ps.held_property == PropertySystem.PropertyType.EQUAL, "New absorption replaces held property")

	ps.add_resonance(60.0)
	assert(ps.can_construct(), "Can construct at 100 resonance")
	assert(ps.spend_construct(), "spend_construct returns true")
	assert(is_equal_approx(ps.resonance, 0.0), "Resonance resets to 0 after 3B construct")
	print("  [PASS] PropertySystem")


func _test_combat_math() -> void:
	assert(CombatMath.is_annihilation_pair(1, -1), "+ and - must annihilate (= 0)")
	assert(CombatMath.is_annihilation_pair(-1, 1), "- and + must annihilate (= 0)")
	assert(not CombatMath.is_annihilation_pair(1, 1), "+ and + must not annihilate")
	assert(not CombatMath.is_annihilation_pair(-1, -1), "- and - must not annihilate")

	var inv: Vector2 = CombatMath.compute_velocity_inversion(Vector2(-520.0, 0.0), 1.0, 780.0)
	assert(inv.x >= 780.0, "Inverting leftward charge must hurl enemy strongly rightward")
	assert(inv.y < 0.0, "Inverted launch should pop slightly airborne for dramatic wall-slam")

	var tilt: float = 0.0
	for _i in range(5):
		tilt = CombatMath.apply_equilibrium_hit(tilt, -1, 0.24)
	assert(CombatMath.is_equilibrium_broken(tilt), "Repeated one-sided hits must break Sovereign equilibrium")
	print("  [PASS] CombatMath")
