class_name SaveManager
extends RefCounted

## Gestionnaire de sauvegarde locale JSON (user://projet_x_v1_save.json).
## Logique 100 % pure et testable en headless CLI.

const DEFAULT_SAVE_PATH: String = "user://projet_x_v1_save.json"
const SCHEMA_VERSION: int = 2

var version: int = SCHEMA_VERSION
var current_room_id: String = "OriginCore"
var checkpoint_room_id: String = "OriginCore"
var checkpoint_pos: Vector2 = Vector2(900.0, 740.0)
var visited_rooms: Array[String] = ["OriginCore"]
var awakened_domains: Array[String] = []
var absorbed_property: String = "NONE"
var discovered_notebook: Array[String] = []
var defeated_bosses: Array[String] = []
var defeated_minibosses: Array[String] = []
var opened_shortcuts: Array[String] = []
var reached_secrets: Array[String] = []
var deaths: int = 0
var has_ever_absorbed: bool = false
var max_impulse_charges: int = 2
var hero_hp: int = 5


func reset_new_game() -> void:
	version = SCHEMA_VERSION
	current_room_id = "OriginCore"
	checkpoint_room_id = "OriginCore"
	checkpoint_pos = Vector2(900.0, 740.0)
	visited_rooms = ["OriginCore"]
	awakened_domains = []
	absorbed_property = "NONE"
	discovered_notebook = []
	defeated_bosses = []
	defeated_minibosses = []
	opened_shortcuts = []
	reached_secrets = []
	deaths = 0
	has_ever_absorbed = false
	max_impulse_charges = 2
	hero_hp = 5


func mark_shortcut_opened(shortcut_id: String) -> bool:
	if shortcut_id.is_empty() or shortcut_id in opened_shortcuts:
		return false
	opened_shortcuts.append(shortcut_id)
	return true


func is_shortcut_opened(shortcut_id: String) -> bool:
	return shortcut_id in opened_shortcuts


func mark_miniboss_defeated(miniboss_id: String) -> bool:
	if miniboss_id.is_empty() or miniboss_id in defeated_minibosses:
		return false
	defeated_minibosses.append(miniboss_id)
	return true


func has_defeated_miniboss(miniboss_id: String) -> bool:
	return miniboss_id in defeated_minibosses


func mark_visited(room_id: String) -> void:
	if not room_id.is_empty() and not (room_id in visited_rooms):
		visited_rooms.append(room_id)


func discover_notebook(entry_id: String) -> bool:
	if entry_id.is_empty() or entry_id in discovered_notebook:
		return false
	discovered_notebook.append(entry_id)
	return true


func awaken_domain(domain_key: String) -> bool:
	if domain_key.is_empty() or domain_key in awakened_domains:
		return false
	awakened_domains.append(domain_key)
	return true


func is_domain_awakened(domain_key: String) -> bool:
	return domain_key in awakened_domains


func mark_boss_defeated(boss_id: String) -> void:
	if not boss_id.is_empty() and not (boss_id in defeated_bosses):
		defeated_bosses.append(boss_id)


func is_boss_defeated(boss_id: String) -> bool:
	return boss_id in defeated_bosses


func mark_secret(secret_id: String) -> bool:
	if secret_id.is_empty() or secret_id in reached_secrets:
		return false
	reached_secrets.append(secret_id)
	return true


func set_checkpoint(room_id: String, pos: Vector2) -> void:
	checkpoint_room_id = room_id
	checkpoint_pos = pos


func set_property_from_enum(prop: PropertySystem.PropertyType) -> void:
	match prop:
		PropertySystem.PropertyType.NEGATE:
			absorbed_property = "NEGATE"
		PropertySystem.PropertyType.EQUAL:
			absorbed_property = "EQUAL"
		_:
			absorbed_property = "NONE"


func get_property_enum() -> PropertySystem.PropertyType:
	match absorbed_property:
		"NEGATE":
			return PropertySystem.PropertyType.NEGATE
		"EQUAL":
			return PropertySystem.PropertyType.EQUAL
		_:
			return PropertySystem.PropertyType.NONE


func to_dict() -> Dictionary:
	return {
		"version": version,
		"current_room_id": current_room_id,
		"checkpoint_room_id": checkpoint_room_id,
		"checkpoint_pos": {"x": checkpoint_pos.x, "y": checkpoint_pos.y},
		"visited_rooms": visited_rooms.duplicate(),
		"awakened_domains": awakened_domains.duplicate(),
		"absorbed_property": absorbed_property,
		"discovered_notebook": discovered_notebook.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"defeated_minibosses": defeated_minibosses.duplicate(),
		"opened_shortcuts": opened_shortcuts.duplicate(),
		"reached_secrets": reached_secrets.duplicate(),
		"deaths": deaths,
		"has_ever_absorbed": has_ever_absorbed,
		"max_impulse_charges": max_impulse_charges,
		"hero_hp": hero_hp,
	}


func from_dict(data: Dictionary) -> void:
	reset_new_game()
	version = int(data.get("version", SCHEMA_VERSION))
	current_room_id = str(data.get("current_room_id", "OriginCore"))
	checkpoint_room_id = str(data.get("checkpoint_room_id", "OriginCore"))
	var cp: Variant = data.get("checkpoint_pos", {"x": 900.0, "y": 740.0})
	if cp is Dictionary:
		checkpoint_pos = Vector2(float(cp.get("x", 900.0)), float(cp.get("y", 740.0)))
	visited_rooms = _to_string_array(data.get("visited_rooms", ["OriginCore"]))
	if visited_rooms.is_empty():
		visited_rooms = ["OriginCore"]
	awakened_domains = _to_string_array(data.get("awakened_domains", []))
	absorbed_property = str(data.get("absorbed_property", "NONE"))
	discovered_notebook = _to_string_array(data.get("discovered_notebook", []))
	defeated_bosses = _to_string_array(data.get("defeated_bosses", []))
	defeated_minibosses = _to_string_array(data.get("defeated_minibosses", []))
	opened_shortcuts = _to_string_array(data.get("opened_shortcuts", []))
	reached_secrets = _to_string_array(data.get("reached_secrets", []))
	deaths = int(data.get("deaths", 0))
	has_ever_absorbed = bool(data.get("has_ever_absorbed", false))
	max_impulse_charges = maxi(2, int(data.get("max_impulse_charges", 2)))
	hero_hp = clampi(int(data.get("hero_hp", 5)), 1, 5)


func _to_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item in raw:
			out.append(str(item))
	return out


func save_to_file(path: String = DEFAULT_SAVE_PATH) -> Error:
	var json_str: String = JSON.stringify(to_dict(), "\t")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(json_str)
	f.close()
	return OK


func load_from_file(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	from_dict(parsed as Dictionary)
	return true


static func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
