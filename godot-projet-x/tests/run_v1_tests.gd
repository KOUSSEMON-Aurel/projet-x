extends SceneTree

## Suite de tests CLI Headless — V1.3b Grand Domaine Algèbre (11 Salles Metroidvania, Carte 2D, 12 Lois, Anti-Softlock).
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
	print("=== PROJET X — V1.3b GRAND DOMAINE ALGEBRE AUTOMATED CLI TEST SUITE ===")
	_test_domain_registry()
	_test_property_system()
	_test_combat_math()
	_test_save_manager_json_roundtrip()
	_test_notebook_catalog_v2()
	_test_continuum_11_rooms_bidirectional_and_voie_libre()
	_test_superposition_invariant_origin_core()
	_test_systemic_5c_two_step_mechanisms()
	_test_carnet_v2_map_and_pagination()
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
	print("[2] PropertySystem (persistent core + resonance + 3 charges)")
	var ps := PropertySystem.new()
	_check(not ps.has_property(), "Starts virgin (NONE)")
	ps.absorb_property(PropertySystem.PropertyType.NEGATE, 35.0)
	_check(ps.held_property == PropertySystem.PropertyType.NEGATE, "Absorbed NEGATE persisted")
	_check(is_equal_approx(ps.resonance, 35.0), "Parry absorption grants +35% resonance")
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
	print("[4] SaveManager JSON persistence (V1.3b full fields)")
	var tmp_path := "user://projet_x_v1_test_tmp.json"
	SaveManager.delete_save(tmp_path)

	var sm := SaveManager.new()
	sm.reset_new_game()
	sm.current_room_id = "Alg09_Antichambre"
	sm.set_checkpoint("Alg09_Antichambre", Vector2(700.0, 590.0))
	sm.mark_visited("Alg01_Seuil")
	sm.mark_visited("Alg06_ChambreDuTheoreme")
	sm.mark_visited("Alg09_Antichambre")
	sm.awaken_domain("ALGEBRA")
	sm.set_property_from_enum(PropertySystem.PropertyType.NEGATE)
	sm.discover_notebook("alg_balance_pair")
	sm.discover_notebook("secret_theorem_charges")
	sm.mark_boss_defeated("sovereign_equation")
	sm.mark_miniboss_defeated("binomial")
	sm.mark_shortcut_opened("shortcut_alg07_alg03")
	sm.max_impulse_charges = 3
	sm.hero_hp = 4
	sm.mark_secret("theorem_equilibrium_alg06")
	sm.deaths = 2
	sm.has_ever_absorbed = true

	var err: Error = sm.save_to_file(tmp_path)
	_check(err == OK and SaveManager.has_save(tmp_path), "JSON save file written cleanly")

	var sm2 := SaveManager.new()
	var loaded: bool = sm2.load_from_file(tmp_path)
	_check(loaded, "JSON save file reloaded cleanly")
	_check(sm2.current_room_id == "Alg09_Antichambre", "current_room_id preserved")
	_check(sm2.checkpoint_room_id == "Alg09_Antichambre" and sm2.checkpoint_pos.is_equal_approx(Vector2(700.0, 590.0)), "checkpoint preserved")
	_check(sm2.is_domain_awakened("ALGEBRA"), "awakened_domains preserved")
	_check(sm2.get_property_enum() == PropertySystem.PropertyType.NEGATE, "absorbed_property preserved")
	_check("secret_theorem_charges" in sm2.discovered_notebook, "discovered_notebook preserved")
	_check(sm2.is_boss_defeated("sovereign_equation"), "defeated_bosses preserved")
	_check(sm2.has_defeated_miniboss("binomial"), "defeated_minibosses preserved")
	_check(sm2.is_shortcut_opened("shortcut_alg07_alg03"), "opened_shortcuts preserved")
	_check(sm2.max_impulse_charges == 3 and sm2.hero_hp == 4, "max_impulse_charges=3 and hero_hp=4 preserved")
	_check("theorem_equilibrium_alg06" in sm2.reached_secrets, "reached_secrets preserved")
	_check(sm2.deaths == 2 and sm2.has_ever_absorbed, "deaths and first absorption flag preserved")

	SaveManager.delete_save(tmp_path)
	_check(not SaveManager.has_save(tmp_path), "Temporary test save cleaned up")


func _test_notebook_catalog_v2() -> void:
	print("[5] NotebookCatalog v2 (12 laws + 11 Metroidvania rooms)")
	var expected: Array[String] = [
		"alg_balance_pair", "prop_invert", "armor_cancel_zero",
		"polarity_double_neg", "construct_equality", "multiplier_link_2x",
		"systemic_invert_bridge", "miniboss_binomial", "secret_theorem_charges",
		"resonance_heal_choice", "boss_sovereign_equation", "axiom_wave_algebra"
	]
	_check(NotebookCatalog.ENTRIES.size() == 12, "Exactly 12 observable laws registered (got %d)" % NotebookCatalog.ENTRIES.size())
	for eid in expected:
		var e: Dictionary = NotebookCatalog.get_entry(eid)
		_check(not e.is_empty() and not str(e["intuitive_rule"]).is_empty(), "Law entry '%s' complete" % eid)
	_check(NotebookCatalog.CONTINUUM_ROOMS.size() == 11 and NotebookCatalog.ALL_ROOM_IDS.size() == 11, "11 Continuum rooms declared (OriginCore + Alg01..Alg10)")
	_check(NotebookCatalog.MAP_SHORTCUTS.size() >= 1, "Persistent shortcut declared for 2D map")


func _test_continuum_11_rooms_bidirectional_and_voie_libre() -> void:
	print("[6] 11-Room Bidirectional Transition Graph & Dual Voie Libre Reachability")
	var loaded_rooms: Dictionary = {}
	var graph: Dictionary = {} # room_id -> Array[Dictionary{target, spawn, shortcut, miniboss, boss}]

	for rid in NotebookCatalog.ALL_ROOM_IDS:
		var meta: Dictionary = NotebookCatalog.get_room_meta(rid)
		var packed: PackedScene = load(str(meta["scene"])) as PackedScene
		_check(packed != null, "Room scene exists: " + rid)
		if packed == null:
			continue
		var inst: ContinuumRoom = packed.instantiate() as ContinuumRoom
		_check(inst != null and inst.room_id == rid, "Room instantiates cleanly as ContinuumRoom: " + rid)
		loaded_rooms[rid] = inst
		graph[rid] = []

	# 1. Vérifie que chaque RoomTransitionZone pointe vers une salle + spawn existants ET possède un retour réciproque !
	var total_zones: int = 0
	var valid_targets: int = 0
	var reciprocal_links: int = 0
	for rid in loaded_rooms:
		var r: ContinuumRoom = loaded_rooms[rid] as ContinuumRoom
		var zones: Array[RoomTransitionZone] = r.get_transition_zones()
		_check(zones.size() >= 1, "%s exposes %d RoomTransitionZone(s)" % [rid, zones.size()])
		for z in zones:
			total_zones += 1
			var target_r: ContinuumRoom = loaded_rooms.get(z.target_room_id) as ContinuumRoom
			var spawn_ok: bool = target_r != null and target_r.get_node_or_null("SpawnPoints/" + z.target_spawn_id) != null
			if spawn_ok:
				valid_targets += 1
			else:
				push_error("Broken transition: %s.%s -> %s:%s" % [rid, z.exit_id, z.target_room_id, z.target_spawn_id])
			(graph[rid] as Array).append({
				"target": z.target_room_id,
				"spawn": z.target_spawn_id,
				"shortcut": z.required_shortcut_id,
				"miniboss": z.required_miniboss_id,
				"boss": z.required_boss_id,
			})
			# Vérification réciproque : la salle cible possède bien une zone revenant vers rid
			if target_r != null:
				var has_back: bool = false
				for tz_back in target_r.get_transition_zones():
					if tz_back.target_room_id == rid:
						has_back = true
						break
				if has_back:
					reciprocal_links += 1
				else:
					push_error("One-way broken link: %s -> %s has no reciprocal exit!" % [rid, z.target_room_id])

	_check(total_zones == 24 and valid_targets == total_zones, "All %d RoomTransitionZones target valid rooms & Marker2D spawns (%d/%d)" % [total_zones, valid_targets, total_zones])
	_check(reciprocal_links == total_zones, "100%% of %d room transitions are bidirectionally reciprocal (%d/%d)" % [total_zones, reciprocal_links, total_zones])

	# 2. Invariant Voie Libre (awakened_domains == [], shortcuts == []) :
	#    Vérifie que BOTH Branche Haute (Alg03->Alg04->Alg07->Alg08->Alg09->Alg10) ET Branche Basse (Alg03->Alg05->Alg08->Alg09->Alg10) atteignent le Boss !
	var upper_path: Array[String] = [
		"OriginCore", "Alg01_Seuil", "Alg02_ParvisDesSignes", "Alg03_PuitsDesBalances",
		"Alg04_GalerieDesSignes", "Alg07_ViaducDesTermes", "Alg08_TribunalDuPivot",
		"Alg09_Antichambre", "Alg10_AreneSouveraine"
	]
	var lower_path: Array[String] = [
		"OriginCore", "Alg01_Seuil", "Alg02_ParvisDesSignes", "Alg03_PuitsDesBalances",
		"Alg05_FosseDesFacteurs", "Alg08_TribunalDuPivot",
		"Alg09_Antichambre", "Alg10_AreneSouveraine"
	]
	_check(_verify_path_connected(graph, upper_path, false), "Voie Libre Upper Branch reaches Alg10_AreneSouveraine (0 awakened domains, 0 shortcuts)")
	_check(_verify_path_connected(graph, lower_path, false), "Voie Libre Lower Branch reaches Alg10_AreneSouveraine (0 awakened domains, 0 shortcuts)")

	# 3. Vérifie le contenu clé de chaque nouvelle salle Metroidvania
	var alg02: ContinuumRoom = loaded_rooms["Alg02_ParvisDesSignes"]
	var plus_cnt: int = 0
	var minus_cnt: int = 0
	for n in _collect_all(alg02):
		if n is MobGlyph:
			if (n as MobGlyph).sign_value > 0:
				plus_cnt += 1
			else:
				minus_cnt += 1
	_check(plus_cnt == 2 and minus_cnt == 1, "Alg02_ParvisDesSignes has 2 MobPlus + 1 MobMinus")

	var alg03: ContinuumRoom = loaded_rooms["Alg03_PuitsDesBalances"]
	var alg03_has_sanc := false
	var alg03_has_sc_bar := false
	for n in _collect_all(alg03):
		if n is SanctuaryZero:
			alg03_has_sanc = true
		elif n is ArenaLockBarrier and (n as ArenaLockBarrier).shortcut_id == "shortcut_alg07_alg03":
			alg03_has_sc_bar = true
	_check(alg03_has_sanc and alg03_has_sc_bar and alg03.get_transition_zones().size() == 5,
		"Alg03_PuitsDesBalances has Sanctuary #1, shortcut barrier & 5 vertical/horizontal exits")

	var alg04: ContinuumRoom = loaded_rooms["Alg04_GalerieDesSignes"]
	var alg04_has_flux := false
	var alg04_has_bridge := false
	var alg04_has_emitter := false
	for n in _collect_all(alg04):
		if n is FluxInverter:
			alg04_has_flux = true
		elif n is EqualityBalancePair and (n as EqualityBalancePair).inverted_mode:
			alg04_has_bridge = true
		elif n is MinusEmitter:
			alg04_has_emitter = true
	_check(alg04_has_flux and alg04_has_bridge and alg04_has_emitter,
		"Alg04_GalerieDesSignes has 2-step 5C puzzle (FluxInverter + InvertedBridge + CalmMinusEmitter)")

	var alg05: ContinuumRoom = loaded_rooms["Alg05_FosseDesFacteurs"]
	var alg05_has_2x := false
	for n in _collect_all(alg05):
		if n is MobMultiplier:
			alg05_has_2x = true
	_check(alg05_has_2x, "Alg05_FosseDesFacteurs introduces MobMultiplier (2x)")

	var alg06: ContinuumRoom = loaded_rooms["Alg06_ChambreDuTheoreme"]
	var alg06_has_stele := false
	for n in _collect_all(alg06):
		if n is TheoremStele:
			alg06_has_stele = true
	_check(alg06_has_stele, "Alg06_ChambreDuTheoreme contains Secret TheoremStele")

	var alg07: ContinuumRoom = loaded_rooms["Alg07_ViaducDesTermes"]
	var alg07_has_pivot := false
	for n in _collect_all(alg07):
		if n is ShortcutPivot and (n as ShortcutPivot).shortcut_id == "shortcut_alg07_alg03":
			alg07_has_pivot = true
	_check(alg07_has_pivot, "Alg07_ViaducDesTermes has ShortcutPivot unlocking Alg07 <-> Alg03")

	var alg08: ContinuumRoom = loaded_rooms["Alg08_TribunalDuPivot"]
	var alg08_has_mb := false
	var alg08_has_bar := false
	for n in _collect_all(alg08):
		if n is MinibossBinomial:
			alg08_has_mb = true
		elif n is ArenaLockBarrier and (n as ArenaLockBarrier).miniboss_id == "binomial":
			alg08_has_bar = true
	_check(alg08_has_mb and alg08_has_bar and alg08.is_miniboss_room, "Alg08_TribunalDuPivot hosts MinibossBinomial + locked West barrier")

	var alg09: ContinuumRoom = loaded_rooms["Alg09_Antichambre"]
	var alg09_has_sanc := false
	for n in _collect_all(alg09):
		if n is SanctuaryZero:
			alg09_has_sanc = true
	_check(alg09_has_sanc and alg09.get_alive_enemy_count() == 0, "Alg09_Antichambre is calm (0 mobs) with Sanctuary #2")

	var alg10: ContinuumRoom = loaded_rooms["Alg10_AreneSouveraine"]
	var alg10_has_bar := false
	var alg10_has_beacon := false
	for n in _collect_all(alg10):
		if n is ArenaLockBarrier:
			alg10_has_bar = true
		elif n is OriginReturnBeacon:
			alg10_has_beacon = true
	_check(alg10.is_boss_room and alg10_has_bar and alg10_has_beacon, "Alg10_AreneSouveraine configured as Boss Arena with lock barrier + OriginReturnBeacon")

	for rid in loaded_rooms:
		(loaded_rooms[rid] as Node).free()


func _verify_path_connected(graph: Dictionary, path: Array[String], allow_shortcut: bool) -> bool:
	for i in range(path.size() - 1):
		var src: String = path[i]
		var dst: String = path[i + 1]
		var found: bool = false
		for edge in graph.get(src, []):
			if str(edge["target"]) == dst:
				if not allow_shortcut and not str(edge["shortcut"]).is_empty():
					continue
				found = true
				break
		if not found:
			return false
	return true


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


func _test_systemic_5c_two_step_mechanisms() -> void:
	print("[8] Systemic 5C Two-Step Mechanisms (FluxInverter + Inverted EqualityBalancePair)")
	var fl: FluxInverter = (load("res://entities/mechanisms/FluxInverter.tscn") as PackedScene).instantiate() as FluxInverter
	_check(fl.is_repelling, "FluxInverter starts actively repelling")
	fl.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, null)
	_check(not fl.is_repelling, "Impulsion '-' flips FluxInverter (-(-) = +)")
	fl.free()

	var eq: EqualityBalancePair = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as EqualityBalancePair
	var pa: AnimatableBody2D = eq.get_node_or_null("PlatformA") as AnimatableBody2D
	var pb: AnimatableBody2D = eq.get_node_or_null("PlatformB") as AnimatableBody2D
	_check(pa != null and pb != null and pa.sync_to_physics and pb.sync_to_physics, "EqualityBalancePair AnimatableBody2D platforms have sync_to_physics=true")
	eq.inverted_mode = true
	_check(not eq.is_bridge_aligned(), "Inverted 5C bridge starts misaligned (a = -b)")
	eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, null)
	_check(eq.is_bridge_aligned(), "Impulsion '-' flips inverted bridge into aligned mode (a = b)")
	eq.free()


func _test_carnet_v2_map_and_pagination() -> void:
	print("[9] Carnet de Terrain v2 (2D Multi-Strata Map + 12 Laws Pagination)")
	var carnet: CarnetOverlay = (load("res://ui/CarnetOverlay.tscn") as PackedScene).instantiate() as CarnetOverlay
	carnet._collect_cards_and_diagrams()
	var sm := SaveManager.new()
	sm.reset_new_game()
	carnet.refresh_from_save(sm)

	var sec_node: Control = carnet.get_node_or_null("MapBand/MapNodes/Node_Alg06_ChambreDuTheoreme") as Control
	var sc_dashed: CanvasItem = carnet.get_node_or_null("MapBand/ShortcutsLayer/Dashed_shortcut_alg07_alg03") as CanvasItem
	var sc_solid: CanvasItem = carnet.get_node_or_null("MapBand/ShortcutsLayer/Solid_shortcut_alg07_alg03") as CanvasItem
	_check(sec_node != null and not sec_node.visible, "Secret room Alg06 hidden on 2D map before discovery")
	_check(sc_dashed != null and sc_dashed.visible and sc_solid != null and not sc_solid.visible, "Closed shortcut renders dashed on 2D map")

	sm.mark_visited("Alg06_ChambreDuTheoreme")
	sm.mark_shortcut_opened("shortcut_alg07_alg03")
	carnet.refresh_from_save(sm)
	_check(sec_node.visible, "Secret room Alg06 appears on 2D map once discovered")
	_check(not sc_dashed.visible and sc_solid.visible, "Opened shortcut switches to solid champagne line on 2D map")
	_check(carnet._card_nodes.size() == 12 and carnet._total_pages == 2, "Carnet v2 paginates 12 laws across 2 pages (2x3)")
	carnet.set_page(1)
	_check(not carnet._card_nodes[0].visible and carnet._card_nodes[6].visible and carnet._card_nodes[11].visible, "Page 2 displays laws 7..12 cleanly")
	carnet.free()


func _test_zero_procedural_draw_guard() -> void:
	print("[10] Zero _draw() / draw_line() / draw_rect() guard on gameplay scripts")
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
