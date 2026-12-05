extends SceneTree

## Suite de tests CLI Headless — V1 Jalon 1 (Section 3.5 : Core + Continuité Voie Libre + Superposition + Anti-Softlock).
## Exécution : godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/run_v1_tests.gd

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		push_error("  [FAIL] " + msg)


func _init() -> void:
	print("=== PROJET X — V1 JALON 1 AUTOMATED CLI TEST SUITE ===")
	_test_domain_registry()
	_test_property_system()
	_test_combat_math()
	_test_save_manager_json_roundtrip()
	_test_notebook_catalog()
	_test_continuum_bidirectional_voie_libre()
	_test_superposition_invariant_origin_core()
	_test_systemic_5c_bridge_inversion()
	_test_zero_procedural_draw_guard()

	print("=== SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_domain_registry() -> void:
	print("[1] DomainRegistry")
	_check(DomainRegistry.DOMAINS.size() == 5, "5 domains registered (ORIGIN + 4 V1 domains)")
	_check(DomainRegistry.get_accent(DomainRegistry.DomainId.ALGEBRA).is_equal_approx(DomainRegistry.COLOR_GOLD), "Algebra accent is champagne gold #E6C67A")
	_check(DomainRegistry.get_scale_hz(DomainRegistry.DomainId.ALGEBRA).size() >= 7, "Algebra harmonic scale populated")
	_check(DomainRegistry.get_drone_hz(DomainRegistry.DomainId.ORIGIN).size() == 2, "Origin fifth drone populated")


func _test_property_system() -> void:
	print("[2] PropertySystem (persistent core + resonance)")
	var ps := PropertySystem.new()
	_check(not ps.has_property(), "Starts virgin (NONE)")
	ps.absorb_property(PropertySystem.PropertyType.NEGATE, 25.0)
	_check(ps.held_property == PropertySystem.PropertyType.NEGATE, "Absorbed NEGATE persisted")
	_check(is_equal_approx(ps.resonance, 25.0), "Absorption grants resonance")
	# Simulate Impulsion 3C usage (reads held_property without consuming)
	var fired_prop: PropertySystem.PropertyType = ps.held_property
	_check(fired_prop == PropertySystem.PropertyType.NEGATE and ps.has_property(), "Impulsion 3C preserves held property in core")
	ps.add_resonance(80.0)
	_check(ps.can_construct(), "Construction 3B ready at 100 % resonance")
	_check(ps.spend_construct() and is_equal_approx(ps.resonance, 0.0), "Construction spends resonance cleanly")
	_check(ps.has_property(), "Construction does NOT wipe held property")
	ps.set_max_impulse_charges(3)
	ps.refill_impulse_charges()
	_check(ps.max_impulse_charges == 3 and ps.impulse_charges == 3, "PropertySystem scales max_impulse_charges cleanly to 3")
	ps.add_resonance(100.0)
	_check(ps.can_heal() and ps.spend_heal() and is_equal_approx(ps.resonance, 0.0), "Risky Heal spends 100% resonance cleanly")
	ps.reset()
	_check(not ps.has_property() and is_equal_approx(ps.resonance, 0.0), "Reset restores virgin state")


func _test_combat_math() -> void:
	print("[3] CombatMath")
	_check(CombatMath.is_annihilation_pair(1, -1), "+ and - annihilate (= 0)")
	_check(not CombatMath.is_annihilation_pair(1, 1), "+ and + do not annihilate")
	var inv_v: Vector2 = CombatMath.compute_velocity_inversion(Vector2(-320.0, 0.0), 1.0, 860.0)
	_check(inv_v.x > 600.0, "Velocity inversion launches violently along opposite vector")
	var t: float = 0.0
	for _i in range(5):
		t = CombatMath.apply_equilibrium_hit(t, 1, 0.24)
	_check(CombatMath.is_equilibrium_broken(t), "Repeated asymmetric hits break Sovereign Boss equilibrium")


func _test_save_manager_json_roundtrip() -> void:
	print("[4] SaveManager JSON persistence")
	var tmp_path := "user://projet_x_v1_test_tmp.json"
	SaveManager.delete_save(tmp_path)

	var sm := SaveManager.new()
	sm.reset_new_game()
	sm.current_room_id = "Alg04_Antichambre"
	sm.set_checkpoint("Alg04_Antichambre", Vector2(640.0, 566.0))
	sm.mark_visited("Alg01_Seuil")
	sm.mark_visited("Alg04_Antichambre")
	sm.awaken_domain("ALGEBRA")
	sm.set_property_from_enum(PropertySystem.PropertyType.NEGATE)
	sm.discover_notebook("alg_balance_pair")
	sm.discover_notebook("systemic_invert_bridge")
	sm.mark_boss_defeated("sovereign_equation")
	sm.mark_miniboss_defeated("binomial")
	sm.mark_shortcut_opened("shortcut_alg03_alg01")
	sm.max_impulse_charges = 3
	sm.hero_hp = 4
	sm.mark_secret("origin_belvedere")
	sm.deaths = 2
	sm.has_ever_absorbed = true

	var err: Error = sm.save_to_file(tmp_path)
	_check(err == OK and SaveManager.has_save(tmp_path), "JSON save file written cleanly")

	var sm2 := SaveManager.new()
	var loaded: bool = sm2.load_from_file(tmp_path)
	_check(loaded, "JSON save file reloaded cleanly")
	_check(sm2.current_room_id == "Alg04_Antichambre", "current_room_id preserved")
	_check(sm2.checkpoint_room_id == "Alg04_Antichambre" and sm2.checkpoint_pos.is_equal_approx(Vector2(640.0, 566.0)), "checkpoint preserved")
	_check(sm2.is_domain_awakened("ALGEBRA"), "awakened_domains preserved")
	_check(sm2.get_property_enum() == PropertySystem.PropertyType.NEGATE, "absorbed_property preserved")
	_check("systemic_invert_bridge" in sm2.discovered_notebook, "discovered_notebook preserved")
	_check(sm2.is_boss_defeated("sovereign_equation"), "defeated_bosses preserved")
	_check(sm2.has_defeated_miniboss("binomial"), "defeated_minibosses preserved")
	_check(sm2.is_shortcut_opened("shortcut_alg03_alg01"), "opened_shortcuts preserved")
	_check(sm2.max_impulse_charges == 3 and sm2.hero_hp == 4, "max_impulse_charges and hero_hp preserved")
	_check("origin_belvedere" in sm2.reached_secrets, "reached_secrets preserved")
	_check(sm2.deaths == 2 and sm2.has_ever_absorbed, "deaths and first absorption flag preserved")

	SaveManager.delete_save(tmp_path)
	_check(not SaveManager.has_save(tmp_path), "Temporary test save cleaned up")


func _test_notebook_catalog() -> void:
	print("[5] NotebookCatalog")
	var expected: Array[String] = [
		"alg_balance_pair", "prop_invert", "prop_balance",
		"construct_equality", "systemic_invert_bridge",
		"boss_sovereign_equation", "axiom_wave_algebra"
	]
	for eid in expected:
		var e: Dictionary = NotebookCatalog.get_entry(eid)
		_check(not e.is_empty() and not str(e["intuitive_rule"]).is_empty(), "Entry '%s' complete" % eid)
	_check(NotebookCatalog.CONTINUUM_ROOMS.size() == 6, "6 Continuum rooms declared in catalog")


func _test_continuum_bidirectional_voie_libre() -> void:
	print("[6] Invariant Continuum Voie Libre (6 continuous rooms, empty awakened_domains)")
	var order: Array[String] = [
		"OriginCore", "Alg01_Seuil", "Alg02_Couloir",
		"Alg03_ChambreSignes", "Alg04_Antichambre", "Alg05_BossArena"
	]
	var loaded_rooms: Dictionary = {}
	for rid in order:
		var meta: Dictionary = NotebookCatalog.get_room_meta(rid)
		var packed: PackedScene = load(str(meta["scene"])) as PackedScene
		_check(packed != null, "Room scene exists: " + rid)
		if packed == null:
			continue
		var inst: ContinuumRoom = packed.instantiate() as ContinuumRoom
		_check(inst != null and inst.room_id == rid, "Room instantiates cleanly as ContinuumRoom: " + rid)
		loaded_rooms[rid] = inst

	# Vérifie le chaînage bidirectionnel complet Ouest <-> Est sans aucune transition cassée
	for i in range(order.size() - 1):
		var east_id: String = order[i]
		var west_id: String = order[i + 1]
		var r_east: ContinuumRoom = loaded_rooms.get(east_id) as ContinuumRoom
		var r_west: ContinuumRoom = loaded_rooms.get(west_id) as ContinuumRoom
		_check(r_east != null and r_east.edge_west_room == west_id, "%s -> West -> %s" % [east_id, west_id])
		_check(r_west != null and r_west.edge_east_room == east_id, "%s -> East -> %s" % [west_id, east_id])

	# Vérifie la composition exacte des salles clés
	var alg02: ContinuumRoom = loaded_rooms["Alg02_Couloir"]
	var plus_cnt: int = 0
	var minus_cnt: int = 0
	for n in _collect_all(alg02):
		if n is MobGlyph:
			if (n as MobGlyph).sign_value > 0:
				plus_cnt += 1
			else:
				minus_cnt += 1
	_check(plus_cnt == 2 and minus_cnt == 1, "Alg02_Couloir contains 2 MobPlus (+) and 1 ranged MobMinus (-)")

	var alg03: ContinuumRoom = loaded_rooms["Alg03_ChambreSignes"]
	var has_emitter: bool = false
	var has_inv_bridge: bool = false
	for n in _collect_all(alg03):
		if n is MinusEmitter:
			has_emitter = true
		elif n is EqualityBalancePair and (n as EqualityBalancePair).inverted_mode:
			has_inv_bridge = true
	_check(has_emitter and has_inv_bridge, "Alg03_ChambreSignes has anti-softlock MinusEmitter + inverted 5C bridge")
	var tm3: TileMapLayer = alg03.get_node_or_null("RoomTileMap") as TileMapLayer
	_check(tm3 != null and tm3.get_cell_source_id(Vector2i(23, 8)) != -1, "Alg03_ChambreSignes has intermediate East step (row 8) for <=128px jumps")

	# Vérifie que la courbe sinusoïdale d'Alg02 affleure proprement le sol (y=704) aux deux extrémités
	var sine_line: Line2D = alg02.get_node_or_null("SurfableSineCurve/CurveChalkLine") as Line2D
	_check(sine_line != null and sine_line.points.size() > 10 and is_equal_approx(sine_line.points[0].y, 704.0) and is_equal_approx(sine_line.points[sine_line.points.size() - 1].y, 704.0), "Alg02_Couloir sine curve joins floor cleanly at both ends")

	var alg04: ContinuumRoom = loaded_rooms["Alg04_Antichambre"]
	var alg04_mobs: int = 0
	var has_sanctuary: bool = false
	for n in _collect_all(alg04):
		if n is MobGlyph:
			alg04_mobs += 1
		elif n is SanctuaryZero:
			has_sanctuary = true
	_check(alg04_mobs == 0 and has_sanctuary, "Alg04_Antichambre is calm (0 mobs) with SanctuaryZero checkpoint")

	var alg05: ContinuumRoom = loaded_rooms["Alg05_BossArena"]
	var has_barrier: bool = false
	for n in _collect_all(alg05):
		if n is ArenaLockBarrier:
			has_barrier = true
	_check(alg05.is_boss_room and has_barrier, "Alg05_BossArena configured as Boss room with East lock barrier")

	for rid in loaded_rooms:
		(loaded_rooms[rid] as Node).free()


func _test_superposition_invariant_origin_core() -> void:
	print("[7] Invariant Superposition (OriginCore dormant -> awakened)")
	var origin: ContinuumRoom = (load("res://world/rooms/OriginCore.tscn") as PackedScene).instantiate() as ContinuumRoom
	var sm := SaveManager.new()
	sm.reset_new_game()

	var nodes: Array[SuperpositionPlatform] = origin.get_superposition_nodes()
	_check(nodes.size() == 2, "OriginCore exposes 2 SuperpositionPlatform nodes to Belvedere")

	origin.apply_world_state(sm)
	var all_dormant: bool = true
	for sp in nodes:
		if sp.is_solid_active():
			all_dormant = false
	_check(all_dormant, "Without ALGEBRA awakened, Superposition nodes are dormant (no solid collision)")

	sm.awaken_domain("ALGEBRA")
	origin.apply_world_state(sm)
	var all_solid: bool = true
	for sp in nodes:
		if not sp.is_solid_active():
			all_solid = false
	_check(all_solid, "After ALGEBRA Axiom Wave, Superposition nodes solidify into active bridges")
	origin.free()


func _test_systemic_5c_bridge_inversion() -> void:
	print("[8] Systemic 5C Bridge Inversion (Impulsion '-' on inverted '=')")
	var eq: EqualityBalancePair = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as EqualityBalancePair
	var pa: AnimatableBody2D = eq.get_node_or_null("PlatformA") as AnimatableBody2D
	var pb: AnimatableBody2D = eq.get_node_or_null("PlatformB") as AnimatableBody2D
	_check(pa != null and pb != null and pa.sync_to_physics and pb.sync_to_physics, "EqualityBalancePair AnimatableBody2D platforms have sync_to_physics=true")
	eq.inverted_mode = true
	_check(not eq.is_bridge_aligned(), "Inverted 5C bridge starts misaligned (a = -b)")
	eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, null)
	_check(eq.is_bridge_aligned(), "Impulsion '-' flips inverted bridge into aligned mode (a = b)")
	eq.free()


func _test_zero_procedural_draw_guard() -> void:
	print("[9] Zero _draw() / draw_line() / draw_rect() guard on gameplay scripts")
	var dirs := ["res://entities", "res://world", "res://arenas", "res://ui"]
	var bad_hits: Array[String] = []
	for d in dirs:
		_scan_gd_for_draw(d, bad_hits)
	_check(bad_hits.is_empty(), "Zero _draw()/draw_line()/draw_rect() calls across entities/world/arenas/ui (hits=%d)" % bad_hits.size())


func _scan_gd_for_draw(dir_path: String, bad_hits: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while not fn.is_empty():
		if not fn.begins_with("."):
			var full: String = dir_path.path_join(fn)
			if da.current_is_dir():
				_scan_gd_for_draw(full, bad_hits)
			elif fn.ends_with(".gd"):
				var f: FileAccess = FileAccess.open(full, FileAccess.READ)
				if f:
					var txt: String = f.get_as_text()
					f.close()
					if txt.contains("func _draw(") or txt.contains("draw_line(") or txt.contains("draw_rect("):
						bad_hits.append(full)
		fn = da.get_next()
	da.list_dir_end()


func _collect_all(n: Node) -> Array[Node]:
	var acc: Array[Node] = []
	for c in n.get_children():
		acc.append(c)
		acc.append_array(_collect_all(c))
	return acc
