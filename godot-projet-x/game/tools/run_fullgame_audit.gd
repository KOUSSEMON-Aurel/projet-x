extends SceneTree

## Lanceur CLI autonome pour les audits automatisés de Projet X v3.0 : Édition Indie & Animation vs. Math.
## Valide AUDIT_V3_PASS, AUDIT_V2_PASS, AUDIT_ANIMATIONS_PASS et AUDIT_ALL_PASS sans erreur ni fuite ObjectDB.
## Utilisation :
##   godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd
##   (ou directement : godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn -- --audit-all)


func _init() -> void:
	var packed := load("res://game/MainGame.tscn") as PackedScene
	if packed == null:
		push_error("run_fullgame_audit: impossible de charger res://game/MainGame.tscn")
		quit(1)
		return
	var inst := packed.instantiate() as MainGame
	inst._cli_mode = "audit"
	root.add_child(inst)
