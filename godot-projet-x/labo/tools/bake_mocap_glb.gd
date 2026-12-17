extends SceneTree

## Extracteur headless Godot 4 pour clips Mixamo / Blender (.glb / .fbx).
## Parcourt `res://labo/mocap_raw/`, échantillonne le premier AnimationPlayer + Skeleton3D
## de chaque `.glb` / `.fbx` à 60 Hz et écrit `<nom>.mocap3d.json`, prêt pour `bake_mocap_2d.py`.
##
## Usage :
##   godot --headless --path godot-projet-x -s res://labo/tools/bake_mocap_glb.gd
##   python3 godot-projet-x/labo/tools/bake_mocap_2d.py

const RAW_DIR := "res://labo/mocap_raw"
const SAMPLE_FPS := 60.0


func _initialize() -> void:
	var dir := DirAccess.open(RAW_DIR)
	if dir == null:
		push_error("Dossier introuvable : %s" % RAW_DIR)
		quit(1)
		return

	var exported := 0
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		var low := fname.to_lower()
		if not dir.current_is_dir() and (low.ends_with(".glb") or low.ends_with(".gltf") or low.ends_with(".fbx")):
			if _export_file(RAW_DIR.path_join(fname), fname.get_basename().to_lower()):
				exported += 1
		fname = dir.get_next()
	dir.list_dir_end()

	print("MOCAP_GLB_EXPORT_DONE|count=%d" % exported)
	quit(0)


func _find_first_of(node: Node, cls_name: String) -> Node:
	if node.is_class(cls_name):
		return node
	for c in node.get_children():
		var hit := _find_first_of(c, cls_name)
		if hit != null:
			return hit
	return null


func _export_file(res_path: String, stem: String) -> bool:
	var packed := ResourceLoader.load(res_path)
	if packed == null or not (packed is PackedScene):
		push_warning("Impossible d'importer %s (lancez d'abord godot --headless --import --quit)" % res_path)
		return false

	var inst := (packed as PackedScene).instantiate()
	var skel := _find_first_of(inst, "Skeleton3D") as Skeleton3D
	var anim_p := _find_first_of(inst, "AnimationPlayer") as AnimationPlayer
	if skel == null or anim_p == null:
		push_warning("%s : Skeleton3D ou AnimationPlayer absent" % res_path)
		inst.free()
		return false

	var anim_list := anim_p.get_animation_list()
	if anim_list.is_empty():
		push_warning("%s : aucune animation trouvée" % res_path)
		inst.free()
		return false

	var anim_name: StringName = anim_list[0]
	for a in anim_list:
		if str(a).to_lower() != "reset":
			anim_name = a
			break
	var anim := anim_p.get_animation(anim_name)
	var dur: float = maxf(0.05, anim.length)
	var n_frames: int = maxi(2, int(round(dur * SAMPLE_FPS)) + 1)

	get_root().add_child(inst)
	anim_p.play(anim_name)
	var bone_count := skel.get_bone_count()
	var frames_out: Array = []
	for i in range(n_frames):
		var t: float = clampf(float(i) / SAMPLE_FPS, 0.0, dur)
		anim_p.seek(t, true, true)
		var fdict: Dictionary = {}
		for bi in range(bone_count):
			var bname := skel.get_bone_name(bi)
			var gp := skel.get_bone_global_pose(bi).origin
			fdict[bname] = [snappedf(gp.x, 0.0001), snappedf(gp.y, 0.0001), snappedf(gp.z, 0.0001)]
		frames_out.append(fdict)

	var out_path := RAW_DIR.path_join("%s.mocap3d.json" % stem)
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	if f == null:
		push_error("Impossible d'écrire %s" % out_path)
		inst.queue_free()
		return false
	f.store_string(JSON.stringify({"fps": SAMPLE_FPS, "source": res_path.get_file(), "frames": frames_out}))
	f.close()
	print("  [GLB->3D] %s (%d frames, %.2fs)" % [out_path, n_frames, dur])
	inst.queue_free()
	return true
