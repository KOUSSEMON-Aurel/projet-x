class_name TheoremShard
extends Node2D

## Fragment de Théorème collectible (12 secrets répartis dans les 7 domaines).
## Rendu 100 % centralisé par AtlasRenderer.CentralBatchedMarkers (zéro draw call dédié).

var id: String = ""
var title: String = ""
var formula: String = ""
var desc: String = ""
var domain: String = "origin"
var k_plane: int = 0
var collected: bool = false
var central_batched: bool = true
var pulse_phase: float = 0.0


func setup(cfg: Dictionary) -> void:
	id = str(cfg.get("id", "shard"))
	title = str(cfg.get("title", "Théorème"))
	formula = str(cfg.get("formula", ""))
	desc = str(cfg.get("desc", ""))
	domain = str(cfg.get("domain", "origin"))
	global_position = Vector2(float(cfg.get("x", 0.0)), float(cfg.get("y", 0.0)))
	k_plane = clampi(int(cfg.get("k", 0)), -1, 1)
	pulse_phase = float(id.hash() & 255) * 0.024
	z_index = 4


func set_collected(val: bool) -> void:
	collected = val
	visible = not val
