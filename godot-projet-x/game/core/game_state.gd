class_name GameState
extends RefCounted

## État persistant de « Projet X : L'Atlas Vivant » v3.0 (user://projet_x_save.json).
## Rétro-compatible v1, v2 & v3 : préserve les bonus de Superposition, des 5+1 Sceaux, des 12 Fragments et de la Chronique.

const DEFAULT_SAVE_PATH := "user://projet_x_save.json"
const ALL_SEALS := ["algebra", "analysis", "polar", "dimensions", "fractal"]

# --- CHRONIQUE DU THÉORÈME BRISÉ (Poétique, minimaliste, zéro mur de texte) ---
const CHAPTER_LORE := {
	"prologue": {
		"numeral": "0",
		"domain": "origin",
		"title": "L'Éveil de l'Inconnu",
		"header": "PROLOGUE · L'ORIGINE (0, 0)",
		"whisper": "L'Atlas s'est fracturé. Six Axiomes déchirent le Vide. Tu es X — l'Inconnu qui rendra son équilibre au monde.",
		"epigraph": "À l'Origine, un seul signe demeure : [ − ]. Par lui, ce qui excède redevient zéro.",
	},
	"origin": {
		"numeral": "0",
		"domain": "origin",
		"title": "L'Origine Éveillée",
		"header": "CHAPITRE I · LE THÉORÈME BRISÉ",
		"whisper": "1 − 1 = 0. L'Orrery s'éveille — suis l'aiguille dorée vers l'Ouest, où l'Algèbre gronde.",
		"epigraph": "L'Équation Totale a brisé le compas céleste ; cinq Sceaux et un pli oublié retiennent son souffle.",
	},
	"algebra": {
		"numeral": "I",
		"domain": "algebra",
		"title": "Les Cordes d'Algèbre",
		"header": "CHAPITRE I · ALGÈBRE (OUEST)",
		"whisper": "Ici chaque balance pèse un déséquilibre. Renverse le signe, et le plafond devient chemin.",
		"epigraph": "L'Équation Souveraine refuse de s'annuler ; elle frappe l'axe jusqu'à rompre l'égalité.",
	},
	"analysis": {
		"numeral": "II",
		"domain": "analysis",
		"title": "Les Crêtes d'Analyse",
		"header": "CHAPITRE II · ANALYSE (NORD)",
		"whisper": "Les courbes respirent en vagues infinies. Surfe leur pente et projette ton vecteur dans l'abîme.",
		"epigraph": "La Faux Intégrale accumule sans relâche ; seule une inversion de signe vide son aire.",
	},
	"polar": {
		"numeral": "III",
		"domain": "polar",
		"title": "L'Orbite Polaire",
		"header": "CHAPITRE III · POLAIRE (EST)",
		"whisper": "Tout ici tourne autour d'un centre invisible. Multiplie par i : un quart de tour ouvre la lumière.",
		"epigraph": "Le Compas Harmonique trace des cercles parfaits pour enfermer le temps dans son orbite.",
	},
	"dimensions": {
		"numeral": "IV",
		"domain": "dimensions",
		"title": "Les Feuillets 3D & 4D",
		"header": "CHAPITRE IV · DIMENSIONS (SUD)",
		"whisper": "Sous l'Origine, l'espace se feuillette en plans parallèles. Aligne w pour figer l'ombre d'un hypercube.",
		"epigraph": "Le Colosse-Tesseract projette son ombre sur trois mondes ; l'accord juste révèle son cœur.",
	},
	"fractal": {
		"numeral": "V",
		"domain": "fractal",
		"title": "L'Écho des Fractales",
		"header": "CHAPITRE V · SUITES & FRACTALES (SUD-OUEST)",
		"whisper": "Chaque pas appelle le suivant selon le nombre d'or. Scinde la récurrence avant qu'elle ne dévore le Vide.",
		"epigraph": "La Récurrence Σ s'engendre elle-même sans fin ; seul un diviseur brise sa boucle.",
	},
	"topology": {
		"numeral": "VI",
		"domain": "topology",
		"title": "Le Pli de Möbius",
		"header": "CHAPITRE VI · TOPOLOGIE & CHAOS (NORD-EST)",
		"whisper": "Un domaine oublié où l'endroit rejoint l'envers. Observe le hasard pour le rendre solide.",
		"epigraph": "L'Asymptote frôle l'équilibre sans jamais le toucher ; une parade exacte franchit la limite.",
	},
	"finale": {
		"numeral": "Ω",
		"domain": "origin",
		"title": "L'Harmonie de Zéro",
		"header": "ÉPILOGUE · X = 0",
		"whisper": "Chaque Axiome a rejoint l'Origine. L'Hyper-Souverain t'attend là où tout a commencé.",
		"epigraph": "e^(iπ) + 1 = 0 : dans le silence doré, l'Inconnu devient l'équilibre du monde.",
	},
}

const ALTAR_WHISPERS := {
	"j_flip": {
		"header": "AXIOME ÉVEILLÉ · INVERSION j → −j",
		"line": "« Le haut n'est qu'une convention. Inverse ton repère et marche sous les axes. »",
		"trial_hint": "Essaie j → −j sous l'axe supérieur juste au-dessus de l'Autel.",
	},
	"vector": {
		"header": "AXIOME ÉVEILLÉ · VECTEUR v",
		"line": "« Trace ta trajectoire dans le ralenti du Vide ; l'élan obéit à qui sait le viser. »",
		"trial_hint": "Maintiens F (ou R en contexte) pour projeter l'Astrolabe vers le ciel.",
	},
	"complex_rot": {
		"header": "AXIOME ÉVEILLÉ · ROTATION ×i",
		"line": "« Un quart de tour imaginaire détourne l'élan, les lames et les miroirs de lumière. »",
		"trial_hint": "Fais pivoter le miroir voisin de 90° avec X (ou R).",
	},
	"k_shift": {
		"header": "AXIOME ÉVEILLÉ · PLAN k ∈ {−1, 0, +1}",
		"line": "« L'Atlas respire sur trois feuillets. Glisse d'un plan à l'autre comme une ombre. »",
		"trial_hint": "Change de feuillet avec C (ou R) pour rejoindre les segments parallèles.",
	},
	"w_slice": {
		"header": "AXIOME ÉVEILLÉ · CURSEUR 4D w",
		"line": "« Au-delà de l'espace s'ouvre la quatrième coordonnée. Aligne la coupe pour solidifier l'invisible. »",
		"trial_hint": "Ajuste w (Molette · 1/2 · D-Pad ↑/↓) jusqu'au repère lumineux.",
	},
}

const BOSS_LIBERATION_WHISPERS := {
	"algebra": {
		"header": "SCEAU D'ALGÈBRE LIBÉRÉ · 0 = 0",
		"line": "La balance retrouve son repos. L'esprit « x » rejoint le cœur de l'Origine.",
		"spirit_symbol": "x",
		"chronicle": "L'Équation Souveraine s'est apaisée en un zéro parfait ; le premier filament d'or relie l'Ouest à l'Origine.",
	},
	"analysis": {
		"header": "SCEAU D'ANALYSE LIBÉRÉ · ∫ = 0",
		"line": "La faux se dissout en aurore émeraude. L'esprit « ∫ » regagne l'Orrery.",
		"spirit_symbol": "∫",
		"chronicle": "La Faux Intégrale a relâché ses courbes ; le vent du Nord chante à nouveau sur l'Atlas.",
	},
	"polar": {
		"header": "SCEAU POLAIRE LIBÉRÉ · e^(iπ)",
		"line": "Le compas cesse de fendre le cercle. L'esprit « i » s'élève vers l'Origine.",
		"spirit_symbol": "i",
		"chronicle": "Le Compas Harmonique a rendu son orbite ; la lumière de l'Est tourne en paix.",
	},
	"dimensions": {
		"header": "SCEAU 4D LIBÉRÉ · ℝ⁴ ALIGNÉ",
		"line": "Les quatre dimensions se replient en cristal pur. L'esprit « w » remonte des profondeurs.",
		"spirit_symbol": "w",
		"chronicle": "Le Colosse-Tesseract s'est aligné sur tous les plans ; les feuillets du Sud vibrent à l'unisson.",
	},
	"fractal": {
		"header": "SCEAU FRACTAL LIBÉRÉ · φ APPAISÉ",
		"line": "La spirale dorée referme son écho. L'esprit « φ » illumine le Sud-Ouest.",
		"spirit_symbol": "φ",
		"chronicle": "La Récurrence Σ a trouvé son terme fini ; la harpe de Fibonacci résonne jusqu'à l'Origine.",
	},
	"topology": {
		"header": "AXIOME OUBLIÉ LIBÉRÉ · ★ MÖBIUS",
		"line": "L'asymptote rejoint enfin sa limite. L'esprit turquoise « ∞ » couronne l'Atlas.",
		"spirit_symbol": "∞",
		"chronicle": "L'Asymptote a cédé sous une parade exacte ; le sixième filament turquoise enlace l'Orrery.",
	},
	"origin_final": {
		"header": "HARMONIE RESTAURÉE · X = 0",
		"line": "Toutes les équations se taisent dans l'or. L'Atlas respire à nouveau.",
		"spirit_symbol": "0",
		"chronicle": "L'Hyper-Souverain s'est résolu en X = 0 : l'Inconnu était le point d'équilibre du monde.",
	},
}

const RIVAL_TAUNTS := [
	{
		"header": "L'OMBRE D'EULER · e",
		"line": "« Tu crois annuler un monde entier avec un simple [ − ] ? Voyons si ta trace survit aux courbes. »",
		"chronicle": "Première apparition de e, L'Ombre d'Euler : un astrolabe rival qui doute qu'un Inconnu puisse recoller l'Atlas.",
	},
	{
		"header": "L'OMBRE D'EULER · e",
		"line": "« Trois Axiomes déjà... Peut-être que e^(iπ) + 1 avait besoin d'un X pour redevenir silence. »",
		"chronicle": "Seconde apparition de e : face aux Sceaux brisés, le Rival observe désormais ton équilibre avec respect.",
	},
	{
		"header": "L'OMBRE D'EULER · e",
		"line": "« L'Origine brûle d'or. Achève l'Équation Totale, Inconnu — je garderai la limite. »",
		"chronicle": "Dernier salut de e avant l'Hyper-Souverain : l'Ombre s'efface pour laisser X résoudre le zéro final.",
	},
]

var version: int = 3
var spawn_pos: Vector2 = Vector2.ZERO
var spawn_k: int = 0
var hp: int = 4
var max_hp: int = 4
var resonance: float = 0.0
var resonance_rate_mult: float = 1.0
var vector_range_bonus: float = 0.0

var broken_seals: Array[String] = []
var topology_mastered: bool = false
var collected_shards: Array[String] = []
var double_vector_unlocked: bool = false
var harmony_aura_unlocked: bool = false
var _shard_hp_bonus: int = 0
var _sup_hp_bonus: int = 0
var _sup_res_mult: float = 1.0
var _sup_vec_bonus: float = 0.0
var final_boss_defeated: bool = false
var activated_superpositions: Array[String] = []
var discovered_domains: Array[String] = ["origin"]
var encountered_enemies: Array[String] = []
var encountered_bosses: Array[String] = []
var solved_puzzles: Array[String] = []
var lit_beacons: Array[String] = ["beacon_origin"]
var active_beacon_id: String = "beacon_origin"
var free_mode_unlocked: bool = false

# État narratif v3.0 (Acte 0, Chapitres, Rival e, Chronique)
var act0_awakened: bool = false
var seen_chapters: Array[String] = []
var rival_cameos_seen: int = 0
var story_entries: Array[String] = []

# Progression Metroidvania : les 5 pouvoirs de Repère Local sont verrouillés au départ (sauf Mode Libre).
var unlocked_powers: Dictionary = {
	"j_flip": false,
	"vector": false,
	"k_shift": false,
	"complex_rot": false,
	"w_slice": false,
}

# Pouvoirs éveillés (amélioration post-Boss).
var awakened_powers: Dictionary = {
	"operator": false,
	"j_flip": false,
	"vector": false,
	"k_shift": false,
	"complex_rot": false,
	"w_slice": false,
}

var play_time_sec: float = 0.0
var parry_count: int = 0
var defeated_count: int = 0
var master_volume: float = 0.85


func reset_new_game() -> void:
	version = 3
	spawn_pos = Vector2.ZERO
	spawn_k = 0
	hp = 4
	max_hp = 4
	resonance = 0.0
	resonance_rate_mult = 1.0
	vector_range_bonus = 0.0
	broken_seals.clear()
	topology_mastered = false
	collected_shards.clear()
	double_vector_unlocked = false
	harmony_aura_unlocked = false
	_shard_hp_bonus = 0
	_sup_hp_bonus = 0
	_sup_res_mult = 1.0
	_sup_vec_bonus = 0.0
	final_boss_defeated = false
	activated_superpositions.clear()
	discovered_domains = ["origin"]
	encountered_enemies.clear()
	encountered_bosses.clear()
	solved_puzzles.clear()
	lit_beacons = ["beacon_origin"]
	active_beacon_id = "beacon_origin"
	act0_awakened = false
	seen_chapters.clear()
	rival_cameos_seen = 0
	story_entries.clear()
	for k in unlocked_powers.keys():
		unlocked_powers[k] = false
	for k in awakened_powers.keys():
		awakened_powers[k] = false
	play_time_sec = 0.0
	parry_count = 0
	defeated_count = 0


func has_seal(seal_id: String) -> bool:
	return broken_seals.has(seal_id)


func all_core_seals_broken() -> bool:
	for s in ALL_SEALS:
		if not broken_seals.has(s):
			return false
	return true


func all_four_seals_broken() -> bool:
	return all_core_seals_broken()


func is_100_percent_mastered() -> bool:
	return all_core_seals_broken() and topology_mastered and collected_shards.size() >= 12


func get_shard_tier() -> int:
	var n: int = collected_shards.size()
	if n >= 12:
		return 4
	if n >= 9:
		return 3
	if n >= 6:
		return 2
	if n >= 3:
		return 1
	return 0


func break_seal(seal_id: String) -> bool:
	if seal_id == "origin_final":
		var was := final_boss_defeated
		final_boss_defeated = true
		awakened_powers["w_slice"] = true
		return not was
	if seal_id == "topology":
		var was_t := topology_mastered
		topology_mastered = true
		awakened_powers["vector"] = true
		return not was_t
	if not ALL_SEALS.has(seal_id) or broken_seals.has(seal_id):
		return false
	broken_seals.append(seal_id)
	match seal_id:
		"algebra":
			awakened_powers["operator"] = true
			awakened_powers["j_flip"] = true
		"analysis":
			awakened_powers["vector"] = true
		"polar":
			awakened_powers["complex_rot"] = true
		"dimensions":
			awakened_powers["k_shift"] = true
			awakened_powers["w_slice"] = true
		"fractal":
			awakened_powers["operator"] = true
	_recompute_shard_bonuses()
	return true


func collect_shard(shard_id: String) -> bool:
	if shard_id.is_empty() or collected_shards.has(shard_id):
		return false
	collected_shards.append(shard_id)
	_recompute_shard_bonuses()
	hp = max_hp if (collected_shards.size() == 3 or collected_shards.size() == 12) else mini(max_hp, hp)
	return true


func has_shard(shard_id: String) -> bool:
	return collected_shards.has(shard_id)


func _recompute_shard_bonuses() -> void:
	var n: int = collected_shards.size()
	_shard_hp_bonus = (1 if n >= 3 else 0) + (1 if n >= 12 else 0)
	max_hp = clampi(4 + _sup_hp_bonus + _shard_hp_bonus, 4, 6)
	var seal_res: float = 1.25 if broken_seals.has("fractal") else 1.0
	var shard_res: float = 1.35 if n >= 6 else 1.0
	resonance_rate_mult = maxf(maxf(_sup_res_mult, seal_res), shard_res)
	vector_range_bonus = maxf(_sup_vec_bonus, 50.0 if n >= 6 else 0.0)
	double_vector_unlocked = n >= 9
	harmony_aura_unlocked = n >= 12


func _infer_superposition_bonuses() -> void:
	var hp_b: int = 0
	var res_b: float = 1.0
	var vec_b: float = 0.0
	for sid in activated_superpositions:
		if sid == "sup_alg_ana" or sid == "sup_dim_alg":
			hp_b = mini(2, hp_b + 1)
		elif sid == "sup_ana_tri":
			res_b = maxf(res_b, 1.38)
		elif sid == "sup_tri_dim":
			vec_b = maxf(vec_b, 68.0)
	_sup_hp_bonus = maxi(_sup_hp_bonus, hp_b)
	_sup_res_mult = maxf(_sup_res_mult, res_b)
	_sup_vec_bonus = maxf(_sup_vec_bonus, vec_b)


func activate_superposition(node_id: String, reward: String) -> bool:
	if activated_superpositions.has(node_id):
		return false
	activated_superpositions.append(node_id)
	match reward:
		"max_hp_plus_1":
			_sup_hp_bonus = mini(2, _sup_hp_bonus + 1)
			_recompute_shard_bonuses()
			hp = max_hp
		"resonance_boost":
			_sup_res_mult = maxf(_sup_res_mult, 1.38)
			_recompute_shard_bonuses()
			resonance = 100.0
		"vector_range_boost":
			_sup_vec_bonus = maxf(_sup_vec_bonus, 68.0)
			_recompute_shard_bonuses()
	return true


func mark_domain(domain: String) -> bool:
	if domain.is_empty() or discovered_domains.has(domain):
		return false
	discovered_domains.append(domain)
	return true


func mark_enemy(etype: String) -> void:
	if not etype.is_empty() and not encountered_enemies.has(etype):
		encountered_enemies.append(etype)


func mark_boss(btype: String) -> void:
	if not btype.is_empty() and not encountered_bosses.has(btype):
		encountered_bosses.append(btype)


func mark_puzzle(pid: String) -> bool:
	if pid.is_empty() or solved_puzzles.has(pid):
		return false
	solved_puzzles.append(pid)
	return true


func is_puzzle_solved(pid: String) -> bool:
	return solved_puzzles.has(pid)


func is_power_unlocked(key: String) -> bool:
	if key == "operator":
		return true
	if free_mode_unlocked:
		return true
	return bool(unlocked_powers.get(key, false))


func unlock_power(key: String) -> bool:
	if not unlocked_powers.has(key) or bool(unlocked_powers[key]):
		return false
	unlocked_powers[key] = true
	return true


func light_beacon(bid: String, pos: Vector2, k: int) -> bool:
	var is_new: bool = not lit_beacons.has(bid)
	if is_new and not bid.is_empty():
		lit_beacons.append(bid)
	active_beacon_id = bid
	spawn_pos = pos
	spawn_k = clampi(k, -1, 1)
	return is_new


func is_beacon_lit(bid: String) -> bool:
	return lit_beacons.has(bid)


func is_power_awakened(key: String) -> bool:
	return bool(awakened_powers.get(key, false))


func mark_chapter_seen(chapter_id: String) -> bool:
	if chapter_id.is_empty() or seen_chapters.has(chapter_id):
		return false
	seen_chapters.append(chapter_id)
	add_story_entry("chapter:" + chapter_id)
	return true


func has_seen_chapter(chapter_id: String) -> bool:
	return seen_chapters.has(chapter_id)


func add_story_entry(entry_id: String) -> bool:
	if entry_id.is_empty() or story_entries.has(entry_id):
		return false
	story_entries.append(entry_id)
	return true


func record_rival_cameo() -> int:
	rival_cameos_seen = mini(RIVAL_TAUNTS.size(), rival_cameos_seen + 1)
	add_story_entry("rival:%d" % rival_cameos_seen)
	return rival_cameos_seen


static func get_chapter_lore(chapter_id: String) -> Dictionary:
	if CHAPTER_LORE.has(chapter_id):
		return CHAPTER_LORE[chapter_id] as Dictionary
	return CHAPTER_LORE["prologue"] as Dictionary


static func get_altar_whisper(power_key: String) -> Dictionary:
	if ALTAR_WHISPERS.has(power_key):
		return ALTAR_WHISPERS[power_key] as Dictionary
	return {}


static func get_boss_liberation_whisper(seal_id: String) -> Dictionary:
	if BOSS_LIBERATION_WHISPERS.has(seal_id):
		return BOSS_LIBERATION_WHISPERS[seal_id] as Dictionary
	return {}


static func get_rival_taunt(cameo_index: int) -> Dictionary:
	if RIVAL_TAUNTS.is_empty():
		return {}
	var idx: int = clampi(cameo_index, 0, RIVAL_TAUNTS.size() - 1)
	return RIVAL_TAUNTS[idx] as Dictionary


func to_dict() -> Dictionary:
	return {
		"version": version,
		"spawn_x": spawn_pos.x,
		"spawn_y": spawn_pos.y,
		"spawn_k": spawn_k,
		"hp": hp,
		"max_hp": max_hp,
		"resonance": resonance,
		"resonance_rate_mult": resonance_rate_mult,
		"vector_range_bonus": vector_range_bonus,
		"sup_hp_bonus": _sup_hp_bonus,
		"sup_res_mult": _sup_res_mult,
		"sup_vec_bonus": _sup_vec_bonus,
		"broken_seals": broken_seals.duplicate(),
		"topology_mastered": topology_mastered,
		"collected_shards": collected_shards.duplicate(),
		"final_boss_defeated": final_boss_defeated,
		"activated_superpositions": activated_superpositions.duplicate(),
		"discovered_domains": discovered_domains.duplicate(),
		"encountered_enemies": encountered_enemies.duplicate(),
		"encountered_bosses": encountered_bosses.duplicate(),
		"solved_puzzles": solved_puzzles.duplicate(),
		"lit_beacons": lit_beacons.duplicate(),
		"active_beacon_id": active_beacon_id,
		"free_mode_unlocked": free_mode_unlocked,
		"act0_awakened": act0_awakened,
		"seen_chapters": seen_chapters.duplicate(),
		"rival_cameos_seen": rival_cameos_seen,
		"story_entries": story_entries.duplicate(),
		"unlocked_powers": unlocked_powers.duplicate(),
		"awakened_powers": awakened_powers.duplicate(),
		"play_time_sec": play_time_sec,
		"parry_count": parry_count,
		"defeated_count": defeated_count,
		"master_volume": master_volume,
	}


func from_dict(d: Dictionary) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	var dv: int = int(d.get("version", 0))
	if dv < 1 or dv > 3:
		return false
	reset_new_game()
	spawn_pos = Vector2(float(d.get("spawn_x", 0.0)), float(d.get("spawn_y", 0.0)))
	spawn_k = clampi(int(d.get("spawn_k", 0)), -1, 1)
	resonance = clampf(float(d.get("resonance", 0.0)), 0.0, 100.0)
	var saved_max_hp: int = clampi(int(d.get("max_hp", 4)), 4, 6)
	var saved_res_mult: float = clampf(float(d.get("resonance_rate_mult", 1.0)), 1.0, 2.0)
	var saved_vec_bonus: float = clampf(float(d.get("vector_range_bonus", 0.0)), 0.0, 200.0)

	_copy_str_arr(d.get("broken_seals", []), broken_seals)
	topology_mastered = bool(d.get("topology_mastered", false))
	_copy_str_arr(d.get("collected_shards", []), collected_shards)
	final_boss_defeated = bool(d.get("final_boss_defeated", false))
	_copy_str_arr(d.get("activated_superpositions", []), activated_superpositions)

	_sup_hp_bonus = clampi(int(d.get("sup_hp_bonus", 0)), 0, 2)
	_sup_res_mult = clampf(float(d.get("sup_res_mult", 1.0)), 1.0, 2.0)
	_sup_vec_bonus = clampf(float(d.get("sup_vec_bonus", 0.0)), 0.0, 200.0)
	_infer_superposition_bonuses()
	_recompute_shard_bonuses()

	# Préserve toute progression v1 ou v2 sans écrasement de bonus légitimes
	max_hp = clampi(maxi(max_hp, saved_max_hp), 4, 6)
	resonance_rate_mult = clampf(maxf(resonance_rate_mult, saved_res_mult), 1.0, 2.0)
	vector_range_bonus = clampf(maxf(vector_range_bonus, saved_vec_bonus), 0.0, 200.0)
	hp = clampi(int(d.get("hp", max_hp)), 1, max_hp)

	_copy_str_arr(d.get("discovered_domains", []), discovered_domains)
	if not discovered_domains.has("origin"):
		discovered_domains.append("origin")
	_copy_str_arr(d.get("encountered_enemies", []), encountered_enemies)
	_copy_str_arr(d.get("encountered_bosses", []), encountered_bosses)
	_copy_str_arr(d.get("solved_puzzles", []), solved_puzzles)
	if d.has("lit_beacons"):
		_copy_str_arr(d.get("lit_beacons", []), lit_beacons)
		if not lit_beacons.has("beacon_origin"):
			lit_beacons.append("beacon_origin")
	active_beacon_id = str(d.get("active_beacon_id", "beacon_origin"))
	free_mode_unlocked = bool(d.get("free_mode_unlocked", false))
	if d.has("act0_awakened"):
		act0_awakened = bool(d.get("act0_awakened", false))
	else:
		act0_awakened = not broken_seals.is_empty()
	_copy_str_arr(d.get("seen_chapters", []), seen_chapters)
	rival_cameos_seen = clampi(int(d.get("rival_cameos_seen", 0)), 0, RIVAL_TAUNTS.size())
	_copy_str_arr(d.get("story_entries", []), story_entries)
	var up: Variant = d.get("unlocked_powers", {})
	if typeof(up) == TYPE_DICTIONARY:
		for k in unlocked_powers.keys():
			unlocked_powers[k] = bool((up as Dictionary).get(k, false))
	var ap: Variant = d.get("awakened_powers", {})
	if typeof(ap) == TYPE_DICTIONARY:
		for k in awakened_powers.keys():
			awakened_powers[k] = bool((ap as Dictionary).get(k, false))
	play_time_sec = maxf(0.0, float(d.get("play_time_sec", 0.0)))
	parry_count = maxi(0, int(d.get("parry_count", 0)))
	defeated_count = maxi(0, int(d.get("defeated_count", 0)))
	master_volume = clampf(float(d.get("master_volume", 0.85)), 0.0, 1.0)
	version = 3
	return true


func _copy_str_arr(src: Variant, dst: Array[String]) -> void:
	dst.clear()
	if typeof(src) == TYPE_ARRAY:
		for v in (src as Array):
			var s: String = str(v)
			if not s.is_empty() and not dst.has(s):
				dst.append(s)


func save_to_disk(path: String = DEFAULT_SAVE_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	return true


func load_from_disk(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	return from_dict(parsed as Dictionary)


static func save_exists(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)
