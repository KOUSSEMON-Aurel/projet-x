class_name GameState
extends RefCounted

## État persistant de « Projet X : L'Atlas de l'Astrolabe » (user://projet_x_save.json).

const DEFAULT_SAVE_PATH := "user://projet_x_save.json"
const ALL_SEALS := ["algebra", "analysis", "polar", "dimensions"]

var version: int = 1
var spawn_pos: Vector2 = Vector2.ZERO
var spawn_k: int = 0
var hp: int = 4
var max_hp: int = 4
var resonance: float = 0.0
var resonance_rate_mult: float = 1.0
var vector_range_bonus: float = 0.0

var broken_seals: Array[String] = []
var final_boss_defeated: bool = false
var activated_superpositions: Array[String] = []
var discovered_domains: Array[String] = ["origin"]
var encountered_enemies: Array[String] = []
var encountered_bosses: Array[String] = []
var solved_puzzles: Array[String] = []

# Tous les pouvoirs de base sont utilisables dès le départ en RC1 (Latent -> Éveillé après Boss).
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
	spawn_pos = Vector2.ZERO
	spawn_k = 0
	hp = 4
	max_hp = 4
	resonance = 0.0
	resonance_rate_mult = 1.0
	vector_range_bonus = 0.0
	broken_seals.clear()
	final_boss_defeated = false
	activated_superpositions.clear()
	discovered_domains = ["origin"]
	encountered_enemies.clear()
	encountered_bosses.clear()
	solved_puzzles.clear()
	for k in awakened_powers.keys():
		awakened_powers[k] = false
	play_time_sec = 0.0
	parry_count = 0
	defeated_count = 0


func has_seal(seal_id: String) -> bool:
	return broken_seals.has(seal_id)


func all_four_seals_broken() -> bool:
	for s in ALL_SEALS:
		if not broken_seals.has(s):
			return false
	return true


func break_seal(seal_id: String) -> bool:
	if seal_id == "origin_final":
		var was := final_boss_defeated
		final_boss_defeated = true
		awakened_powers["w_slice"] = true
		return not was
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
	return true


func activate_superposition(node_id: String, reward: String) -> bool:
	if activated_superpositions.has(node_id):
		return false
	activated_superpositions.append(node_id)
	match reward:
		"max_hp_plus_1":
			max_hp = mini(6, max_hp + 1)
			hp = max_hp
		"resonance_boost":
			resonance_rate_mult = maxf(resonance_rate_mult, 1.38)
			resonance = 100.0
		"vector_range_boost":
			vector_range_bonus = maxf(vector_range_bonus, 68.0)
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


func mark_puzzle(pid: String) -> void:
	if not pid.is_empty() and not solved_puzzles.has(pid):
		solved_puzzles.append(pid)


func is_power_awakened(key: String) -> bool:
	return bool(awakened_powers.get(key, false))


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
		"broken_seals": broken_seals.duplicate(),
		"final_boss_defeated": final_boss_defeated,
		"activated_superpositions": activated_superpositions.duplicate(),
		"discovered_domains": discovered_domains.duplicate(),
		"encountered_enemies": encountered_enemies.duplicate(),
		"encountered_bosses": encountered_bosses.duplicate(),
		"solved_puzzles": solved_puzzles.duplicate(),
		"awakened_powers": awakened_powers.duplicate(),
		"play_time_sec": play_time_sec,
		"parry_count": parry_count,
		"defeated_count": defeated_count,
		"master_volume": master_volume,
	}


func from_dict(d: Dictionary) -> bool:
	if typeof(d) != TYPE_DICTIONARY or int(d.get("version", 0)) != version:
		return false
	reset_new_game()
	spawn_pos = Vector2(float(d.get("spawn_x", 0.0)), float(d.get("spawn_y", 0.0)))
	spawn_k = clampi(int(d.get("spawn_k", 0)), -1, 1)
	max_hp = clampi(int(d.get("max_hp", 4)), 4, 6)
	hp = clampi(int(d.get("hp", max_hp)), 1, max_hp)
	resonance = clampf(float(d.get("resonance", 0.0)), 0.0, 100.0)
	resonance_rate_mult = clampf(float(d.get("resonance_rate_mult", 1.0)), 1.0, 2.0)
	vector_range_bonus = clampf(float(d.get("vector_range_bonus", 0.0)), 0.0, 200.0)
	_copy_str_arr(d.get("broken_seals", []), broken_seals)
	final_boss_defeated = bool(d.get("final_boss_defeated", false))
	_copy_str_arr(d.get("activated_superpositions", []), activated_superpositions)
	_copy_str_arr(d.get("discovered_domains", []), discovered_domains)
	if not discovered_domains.has("origin"):
		discovered_domains.append("origin")
	_copy_str_arr(d.get("encountered_enemies", []), encountered_enemies)
	_copy_str_arr(d.get("encountered_bosses", []), encountered_bosses)
	_copy_str_arr(d.get("solved_puzzles", []), solved_puzzles)
	var ap: Variant = d.get("awakened_powers", {})
	if typeof(ap) == TYPE_DICTIONARY:
		for k in awakened_powers.keys():
			awakened_powers[k] = bool((ap as Dictionary).get(k, false))
	play_time_sec = maxf(0.0, float(d.get("play_time_sec", 0.0)))
	parry_count = maxi(0, int(d.get("parry_count", 0)))
	defeated_count = maxi(0, int(d.get("defeated_count", 0)))
	master_volume = clampf(float(d.get("master_volume", 0.85)), 0.0, 1.0)
	return true


func _copy_str_arr(src: Variant, dst: Array[String]) -> void:
	dst.clear()
	if typeof(src) == TYPE_ARRAY:
		for v in (src as Array):
			dst.append(str(v))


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
