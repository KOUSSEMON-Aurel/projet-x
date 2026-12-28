extends Node2D

## Éditeur Interactif de Poses Studio (hérité de Test1PoseEditor.tscn).
## Permet de retoucher à la souris les 12 poignées canoniques d'une pose de base_poses.json
## (ou d'exporter un override JSON pour un épisode), sans aucun glissement de coordonnées.
##   Clic G drag : Déplacer une poignée
##   F           : Zoom 2.5x centré sur le rig
##   Clic D drag : Panoramique
##   X / Z       : Permuter Bras G<->D / Jambes G<->D
##   S           : Sauvegarder la pose courante dans res://studio_avm/poses/custom_export.json
##   [ / ]       : Pose précédente / suivante

const SAVE_PATH := "res://studio_avm/poses/custom_export.json"
const HANDLE_COLORS := [
	Color(1.0, 0.85, 0.30), # head_c
	Color(1.0, 0.85, 0.30), # neck
	Color(1.0, 0.85, 0.30), # mid_spine
	Color(1.0, 0.85, 0.30), # hip
	Color(0.0, 0.90, 1.0),  # el_L
	Color(0.0, 0.90, 1.0),  # hand_L
	Color(1.0, 0.22, 0.58), # el_R
	Color(1.0, 0.22, 0.58), # hand_R
	Color(0.0, 0.90, 1.0),  # kn_L
	Color(0.0, 0.90, 1.0),  # foot_L
	Color(1.0, 0.22, 0.58), # kn_R
	Color(1.0, 0.22, 0.58), # foot_R
]

var _cam: Camera2D = null
var _rig: StudioRig2D = null
var _hud: Label = null
var _handles_node: Node2D = null
var _pose_names := PackedStringArray()
var _pose_idx: int = 0
var _local_pose: Dictionary = {}
var _drag_idx: int = -1
var _panning: bool = false
var _pan_last := Vector2.ZERO
var _zoomed: bool = false
var _root_world := Vector2(640.0, 565.0)
var _scale_f: float = 1.25


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	StudioPoseLibrary.ensure_loaded()
	_pose_names = StudioPoseLibrary.get_pose_names()

	var bg := ColorRect.new()
	bg.position = Vector2(-2000.0, -1500.0)
	bg.size = Vector2(5280.0, 3720.0)
	bg.color = Color(0.012, 0.016, 0.031, 1.0)
	bg.z_index = -10
	add_child(bg)

	_cam = Camera2D.new()
	_cam.position = Vector2(640.0, 400.0)
	_cam.enabled = true
	add_child(_cam)

	_rig = StudioRig2D.new()
	_rig.enable_secondary_spring = false
	_rig.z_index = 5
	add_child(_rig)

	_handles_node = Node2D.new()
	_handles_node.z_index = 20
	_handles_node.draw.connect(_draw_handles)
	add_child(_handles_node)

	var layer := CanvasLayer.new()
	_hud = Label.new()
	_hud.position = Vector2(18.0, 14.0)
	_hud.add_theme_font_size_override("font_size", 15)
	_hud.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.92))
	layer.add_child(_hud)
	add_child(layer)

	if not _pose_names.is_empty():
		_load_pose(_pose_names[0])


func _load_pose(pname: String) -> void:
	_local_pose = StudioPoseLibrary.get_pose(pname)
	_refresh_rig()


func _refresh_rig() -> void:
	var wp: Dictionary = StudioPoseLibrary.to_world_pose(_local_pose, _root_world, 1.0, _scale_f)
	_rig.set_pose_world(wp, 0.0, 1.0, _scale_f, StudioPoseLibrary.POINT_KEYS, 0.0)
	_handles_node.queue_redraw()
	if _hud != null and not _pose_names.is_empty():
		_hud.text = "StudioPoseEditor | [%d/%d] %s | Drag: Poignée  [ / ]: Pose  X/Z: L<->R  F: Zoom  S: Export JSON" % [
			_pose_idx + 1, _pose_names.size(), _pose_names[_pose_idx]
		]


func _draw_handles() -> void:
	_handles_node.draw_line(Vector2(240.0, _root_world.y), Vector2(1040.0, _root_world.y), Color(1.0, 1.0, 1.0, 0.45), 1.8, true)
	var wp: Dictionary = _rig.get_pose_world()
	if wp.is_empty():
		return
	var r_dot: float = 5.5 / maxf(0.5, _cam.zoom.x)
	for i in range(StudioPoseLibrary.POINT_KEYS.size()):
		var k: String = StudioPoseLibrary.POINT_KEYS[i]
		var pt: Vector2 = wp[k]
		_handles_node.draw_circle(pt, r_dot + 1.4 / maxf(0.5, _cam.zoom.x), Color(0, 0, 0, 0.85))
		_handles_node.draw_circle(pt, r_dot, Color.WHITE if i == _drag_idx else HANDLE_COLORS[i])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var mp: Vector2 = get_global_mouse_position()
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag_idx = _pick_handle(mp)
			else:
				_drag_idx = -1
			_handles_node.queue_redraw()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_panning = mb.pressed
			_pan_last = mb.position
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _panning:
			_cam.position -= (mm.position - _pan_last) / maxf(0.25, _cam.zoom.x)
			_pan_last = mm.position
		elif _drag_idx >= 0:
			var mp: Vector2 = get_global_mouse_position()
			var k: String = StudioPoseLibrary.POINT_KEYS[_drag_idx]
			_local_pose[k] = (mp - _root_world) / _scale_f
			_refresh_rig()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_BRACKETLEFT:
				_pose_idx = (_pose_idx - 1 + _pose_names.size()) % maxi(1, _pose_names.size())
				_load_pose(_pose_names[_pose_idx])
			KEY_BRACKETRIGHT:
				_pose_idx = (_pose_idx + 1) % maxi(1, _pose_names.size())
				_load_pose(_pose_names[_pose_idx])
			KEY_X:
				var te = _local_pose["el_L"]; _local_pose["el_L"] = _local_pose["el_R"]; _local_pose["el_R"] = te
				var th = _local_pose["hand_L"]; _local_pose["hand_L"] = _local_pose["hand_R"]; _local_pose["hand_R"] = th
				_refresh_rig()
			KEY_Z:
				var tk = _local_pose["kn_L"]; _local_pose["kn_L"] = _local_pose["kn_R"]; _local_pose["kn_R"] = tk
				var tf = _local_pose["foot_L"]; _local_pose["foot_L"] = _local_pose["foot_R"]; _local_pose["foot_R"] = tf
				_refresh_rig()
			KEY_F:
				_zoomed = not _zoomed
				_cam.zoom = Vector2(2.2, 2.2) if _zoomed else Vector2.ONE
				_cam.position = Vector2(640.0, 410.0)
				_handles_node.queue_redraw()
			KEY_S:
				_save_pose()


func _pick_handle(world_pos: Vector2) -> int:
	var wp: Dictionary = _rig.get_pose_world()
	var best_i: int = -1
	var best_d: float = 18.0 / maxf(0.5, _cam.zoom.x)
	for i in range(StudioPoseLibrary.POINT_KEYS.size()):
		var k: String = StudioPoseLibrary.POINT_KEYS[i]
		var d: float = world_pos.distance_to(wp[k])
		if d < best_d:
			best_d = d
			best_i = i
	return best_i


func _save_pose() -> void:
	if _pose_names.is_empty():
		return
	var pname: String = _pose_names[_pose_idx]
	var out: Dictionary = {}
	for k in StudioPoseLibrary.POINT_KEYS:
		var v: Vector2 = _local_pose[k]
		out[k] = [snappedf(v.x, 0.1), snappedf(v.y, 0.1)]
	out["head_rx"] = float(_local_pose.get("head_rx", 32.0))
	out["head_ry"] = float(_local_pose.get("head_ry", 32.0))
	out["head_tilt"] = snappedf(float(_local_pose.get("head_tilt", 0.0)), 0.001)
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({pname: out}, "  "))
		f.close()
		_hud.text = "SAVED %s -> %s" % [pname, SAVE_PATH]
