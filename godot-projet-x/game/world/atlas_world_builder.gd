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
	puzzle_nodes_out: Array[MathPuzzleNode]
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

	# Opérateurs manipulables
	for d in manifest.get("operators", []):
		var op := MathOperatorPiece.new()
		op.name = "Op_" + str(d.get("id", "op"))
		actors_root.add_child(op)
		op.setup(str(d.get("id", "")), str(d.get("kind", "minus")), Vector2(float(d.get("x", 0.0)), float(d.get("y", -28.0))), int(d.get("k", 0)))
		operators_out.append(op)

	# Ajoute 1 opérateur [ + ] discret à l'Origine Ouest et 1 [ = ] près de l'arène Finale pour couvrir les 5 opérateurs
	var op_plus := MathOperatorPiece.new()
	op_plus.name = "Op_origin_plus"
	actors_root.add_child(op_plus)
	op_plus.setup("op_origin_plus", "plus", Vector2(-340.0, -28.0), 0)
	operators_out.append(op_plus)

	var op_final_eq := MathOperatorPiece.new()
	op_final_eq.name = "Op_origin_equal"
	actors_root.add_child(op_final_eq)
	op_final_eq.setup("op_origin_equal", "equal", Vector2(-180.0, -246.0), 0)
	operators_out.append(op_final_eq)

	# Bestiaire (5 archétypes diégétiques)
	for d in manifest.get("enemies", []):
		var etype: String = str(d.get("type", "circle_reaper"))
		var e: EnemyBase = null
		match etype:
			"circle_reaper": e = EnemyCircleReaper.new()
			"vector_lancer": e = EnemyVectorLancer.new()
			"prism_mirror": e = EnemyPrismMirror.new()
			"sequence_link": e = EnemySequenceLink.new()
			"tesseract_sentinel": e = EnemyTesseractSentinel.new()
			_: e = EnemyCircleReaper.new()
		e.name = "Mob_" + str(d.get("id", "m"))
		e.hub = hub
		e.hero_ref = hero
		actors_root.add_child(e)
		e.setup_entity(str(d.get("id", "")), Vector2(float(d.get("x", 0.0)), float(d.get("y", 0.0))), int(d.get("k", 0)), d)
		enemies_out.append(e)

	# 4 Boss majeurs + Épreuve de Synthèse Sud (4e Sceau)
	for d in manifest.get("bosses", []):
		var btype: String = str(d.get("type", ""))
		var b: BossBase = null
		match btype:
			"sovereign_equation": b = AtlasBossSovereignEquation.new()
			"integral_scythe": b = BossIntegralScythe.new()
			"harmonic_compass": b = BossHarmonicCompass.new()
			"south_synthesis_trial": b = BossSouthTrial.new()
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
