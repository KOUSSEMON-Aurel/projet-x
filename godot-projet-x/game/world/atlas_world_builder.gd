class_name AtlasWorldBuilder
extends RefCounted

## Charge res://game/data/atlas_world_manifest.json et instancie tout l'Atlas ouvert continu.

const MANIFEST_PATH := "res://game/data/atlas_world_manifest.json"


static func load_manifest() -> Dictionary:
	if not FileAccess.file_exists(MANIFEST_PATH):
		push_error("AtlasWorldBuilder: manifeste introuvable : %s" % MANIFEST_PATH)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AtlasWorldBuilder: JSON invalide dans %s" % MANIFEST_PATH)
		return {}
	return parsed as Dictionary


static func build_world(
	manifest: Dictionary,
	math_field: MathField,
	geometry: AtlasGeometry,
	actors_root: Node2D,
	hub: Node,
	hero: GameHero,
	operators_out: Array[MathOperatorPiece],
	enemies_out: Array[EnemyBase],
	bosses_out: Array[BossBase],
	puzzle_nodes_out: Array[MathPuzzleNode],
	altars_out: Array[PowerAltarNode] = [],
	beacons_out: Array[AnchorBeacon] = [],
	gates_out: Array[AxiomGate] = [],
	shards_out: Array[TheoremShard] = []
) -> void:
	math_field.configure_from_manifest(manifest)

	for d in manifest.get("elastic_axes", []):
		geometry.add_elastic_axis(d)
	for d in manifest.get("floating_segments", []):
		geometry.add_floating_segment(d)
	for d in manifest.get("curve_rails_analysis", []):
		geometry.add_curve_rail(d)
	for d in manifest.get("polar_rings", []):
		geometry.add_polar_ring(d)
	for d in manifest.get("matrix_zones", []):
		geometry.add_matrix_zone(d)
	for d in manifest.get("hyper_slices_4d", []):
		geometry.add_hyper_slice(d)
	for d in manifest.get("fractal_steps", []):
		geometry.add_fractal_step(d)
	for d in manifest.get("topology_portals", []):
		geometry.add_topology_portal(d)
	for d in manifest.get("stochastic_segments", []):
		geometry.add_stochastic_segment(d)

	# Opérateurs manipulables (à l'Origine : UNIQUEMENT [−] depuis le manifeste ; [+] et [=] sont en Algèbre ; [=] final apparaît après les 5 Sceaux)
	for d in manifest.get("operators", []):
		var op := MathOperatorPiece.new()
		op.name = "Op_" + str(d.get("id", "op"))
		actors_root.add_child(op)
		op.setup(str(d.get("id", "")), str(d.get("kind", "minus")), Vector2(float(d.get("x", 0.0)), float(d.get("y", -28.0))), int(d.get("k", 0)))
		operators_out.append(op)

	# 5 Autels d'Éveil physiques (progression Metroidvania 1.0)
	for d in manifest.get("power_altars", []):
		var al := PowerAltarNode.new()
		al.name = "Altar_" + str(d.get("id", "a"))
		actors_root.add_child(al)
		al.setup(d)
		altars_out.append(al)

	# 10 Balises-Sanctuaires d'Ancrage (checkpoint + voyage rapide)
	for d in manifest.get("anchor_beacons", []):
		var bc := AnchorBeacon.new()
		bc.name = "Beacon_" + str(d.get("id", "b"))
		actors_root.add_child(bc)
		bc.setup(d)
		beacons_out.append(bc)

	# 6 Barrières d'Axiome (dissoutes par les 6 puzzles actifs)
	for d in manifest.get("axiom_gates", []):
		var gt := AxiomGate.new()
		gt.name = "Gate_" + str(d.get("id", "g"))
		actors_root.add_child(gt)
		gt.setup(d)
		gates_out.append(gt)

	# 12 Fragments de Théorème (secrets & paliers 3/6/9/12)
	for d in manifest.get("theorem_shards", []):
		var sh := TheoremShard.new()
		sh.name = "Shard_" + str(d.get("id", "sh"))
		actors_root.add_child(sh)
		sh.setup(d)
		shards_out.append(sh)

	# Bestiaire (7 archétypes diégétiques v2.0)
	for d in manifest.get("enemies", []):
		var etype: String = str(d.get("type", "circle_reaper"))
		var e: EnemyBase = null
		match etype:
			"circle_reaper": e = EnemyCircleReaper.new()
			"vector_lancer": e = EnemyVectorLancer.new()
			"prism_mirror": e = EnemyPrismMirror.new()
			"sequence_link": e = EnemySequenceLink.new()
			"tesseract_sentinel": e = EnemyTesseractSentinel.new()
			"fractal_echo": e = EnemyFractalEcho.new()
			"chaos_attractor": e = EnemyChaosAttractor.new()
			_: e = EnemyCircleReaper.new()
		e.name = "Mob_" + str(d.get("id", "m"))
		e.hub = hub
		e.hero_ref = hero
		actors_root.add_child(e)
		e.setup_entity(str(d.get("id", "")), Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))), int(d.get("k", 0)), d)
		enemies_out.append(e)

	# 6 Boss de Domaines + Boss Final L'Hyper-Souverain
	for d in manifest.get("bosses", []):
		var btype: String = str(d.get("type", ""))
		var b: BossBase = null
		match btype:
			"sovereign_equation": b = AtlasBossSovereignEquation.new()
			"integral_scythe": b = BossIntegralScythe.new()
			"harmonic_compass": b = BossHarmonicCompass.new()
			"tesseract_colossus": b = BossTesseractColossus.new()
			"recurrence_sigma": b = BossRecurrenceSigma.new()
			"asymptote_guardian": b = BossAsymptote.new()
			"south_synthesis_trial": b = BossTesseractColossus.new()
			"hyper_sovereign": b = BossHyperSovereign.new()
			_: continue
		b.name = "Boss_" + str(d.get("id", "b"))
		b.hub = hub
		b.hero_ref = hero
		actors_root.add_child(b)
		b.setup_boss(d)
		bosses_out.append(b)

	# Nœuds de Superposition
	for d in manifest.get("superposition_nodes", []):
		var pn := MathPuzzleNode.new()
		pn.name = "Sup_" + str(d.get("id", "s"))
		actors_root.add_child(pn)
		pn.setup(str(d.get("id", "")), Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))), str(d.get("requires_domain", "")), str(d.get("reward", "")))
		puzzle_nodes_out.append(pn)
