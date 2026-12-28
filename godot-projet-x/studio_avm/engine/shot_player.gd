extends Node2D

## ShotPlayer v3 — Scène cinéma pure Animation vs. Math :
##   - Sol horizon exact de /home/aurel/GAME/captures-cinema-avm/test1/ref_frames/ via
##     floor_gradient.gdshader (noir pur #000000 -> dégradé gris neutre RGB 32/32/32 sans bande,
##     ZERO ligne blanche, ZERO graduations, ZERO boîte bleue, ZERO reflet artificiel,
##     ZERO flash gris plein écran!).
##   - Proportions 3,4 têtes Alan Becker + 17 clips Becker + crossfade FK angulaire auto 0.12 s.

const FLOOR_SHADER := preload("res://studio_avm/engine/floor_gradient.gdshader")

var shot_path: String = "res://studio_avm/projects/j1_action_8s/shots/s01.json"
var _shot_data: Dictionary = {}
var _mode_movie: bool = false
var _fps: float = 24.0
var _duration_s: float = 8.0
var _total_frames: int = 192
var _ground_y: float = 565.0
var _show_floor: bool = true

var _clock := StudioLocalClock.new()
var _cam: StudioCamera2D = null
var _bg_layer: CanvasLayer = null
var _floor_rect: ColorRect = null
var _floor_mat: ShaderMaterial = null
var _math_world: Node2D = null
var _actors: Dictionary = {}
var _actor_cfgs: Dictionary = {}
var _live_poses: Dictionary = {}
var _actor_dist_px: Dictionary = {}
var _actor_prev_x: Dictionary = {}
var _events_fired: Dictionary = {}
var _events_list: Array = []

var _hud_layer: CanvasLayer = null
var _hud_label: Label = null
var _slow_mo: bool = false
var _play_accum: float = 0.0
var _cur_frame: int = 0
var _render_frame: int = 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_parse_cli()
	_build_base_nodes()
	_load_shot(shot_path)
	if _mode_movie:
		if _hud_layer != null:
			_hud_layer.visible = false
		_render_frame = 0
		_apply_frame(0, true)
	else:
		_apply_frame(0, true)


func _parse_cli() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	for a in args:
		var s: String = str(a)
		if s == "--render-movie" or s == "--write-movie":
			_mode_movie = true
		elif s.begins_with("--shot="):
			shot_path = s.substr("--shot=".length())
	if OS.has_feature("movie"):
		_mode_movie = true


func _build_base_nodes() -> void:
	_cam = StudioCamera2D.new()
	_cam.enabled = true
	add_child(_cam)

	# Couche arrière plein-écran : exact dégradé noir -> gris neutre test1 (0 banding)
	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -10
	_floor_mat = ShaderMaterial.new()
	_floor_mat.shader = FLOOR_SHADER
	_floor_rect = ColorRect.new()
	_floor_rect.position = Vector2.ZERO
	_floor_rect.size = Vector2(1280.0, 720.0)
	_floor_rect.color = Color.BLACK
	_floor_rect.material = _floor_mat
	_bg_layer.add_child(_floor_rect)
	add_child(_bg_layer)

	if ResourceLoader.exists("res://studio_avm/engine/math_world_2d.gd"):
		var mw_script = load("res://studio_avm/engine/math_world_2d.gd")
		if mw_script != null:
			_math_world = mw_script.new()
			_math_world.name = "MathWorld2D"
			_math_world.z_index = 4
			add_child(_math_world)
			if _math_world.has_method("set_actor_pose_lookup"):
				_math_world.call("set_actor_pose_lookup", Callable(self, "_get_actor_joint_world"))

	_hud_layer = CanvasLayer.new()
	_hud_label = Label.new()
	_hud_label.position = Vector2(18.0, 14.0)
	_hud_label.add_theme_font_size_override("font_size", 15)
	_hud_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96, 0.86))
	_hud_layer.add_child(_hud_label)
	add_child(_hud_layer)


func _get_actor_joint_world(actor_id: String, joint_name: String):
	if _live_poses.has(actor_id):
		var lp: Dictionary = _live_poses[actor_id]
		if lp.has(joint_name):
			return lp[joint_name]
		return lp.get("hand_R", null)
	if not _actors.has(actor_id):
		return null
	var p: Dictionary = (_actors[actor_id] as StudioRig2D).get_pose_world()
	if p.has(joint_name):
		return p[joint_name]
	return p.get("hand_R", null)


func _load_shot(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("ShotPlayer: cannot open shot %s" % path)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("ShotPlayer: invalid JSON in %s" % path)
		return
	_shot_data = parsed
	_fps = maxf(1.0, float(_shot_data.get("fps", 24.0)))
	_duration_s = maxf(0.1, float(_shot_data.get("duration_s", 5.0)))
	_total_frames = int(round(_duration_s * _fps))
	_ground_y = float(_shot_data.get("ground_y", 565.0))
	_show_floor = bool(_shot_data.get("show_floor", bool(_shot_data.get("show_ground", true))))
	_floor_mat.set_shader_parameter("enabled", 1.0 if _show_floor else 0.0)
	_floor_mat.set_shader_parameter("floor_peak_gray", float(_shot_data.get("floor_peak_gray", 0.125)))
	_clock.reset(_fps)

	if _shot_data.has("custom_poses") and _shot_data["custom_poses"] is Dictionary:
		StudioPoseLibrary.apply_custom_poses(_shot_data["custom_poses"])

	for aid in _actors.keys():
		(_actors[aid] as Node).queue_free()
	_actors.clear()
	_actor_cfgs.clear()
	_actor_dist_px.clear()
	_actor_prev_x.clear()

	for ac in _shot_data.get("actors", []):
		if not (ac is Dictionary):
			continue
		var aid: String = str(ac.get("id", "actor"))
		var rig := StudioRig2D.new()
		rig.actor_id = aid
		rig.visual_style = str(ac.get("style", "astrolabe"))
		if ac.has("accent_hex"):
			rig.accent_color = Color.html(str(ac["accent_hex"]))
		rig.stroke_scale = float(ac.get("stroke_scale", 1.0))
		rig.enable_secondary_spring = bool(ac.get("secondary_spring", true))
		rig.z_index = int(ac.get("z_index", 10))
		add_child(rig)
		_actors[aid] = rig
		_actor_cfgs[aid] = ac
		_actor_dist_px[aid] = 0.0
		_actor_prev_x[aid] = NAN

	_cam.configure_keys(_shot_data.get("camera", []))
	_events_list = (_shot_data.get("events", []) as Array).duplicate(true)
	_events_fired.clear()

	if _math_world != null and _math_world.has_method("load_entities"):
		_math_world.call("load_entities", _shot_data.get("entities", []), _shot_data.get("math_ops", []), _ground_y, path.get_base_dir())


func _process(delta: float) -> void:
	if _mode_movie:
		if _render_frame >= _total_frames:
			print("STUDIO_SHOT_RENDER_DONE frames=%d shot=%s" % [_render_frame, shot_path])
			get_tree().quit(0)
			return
		_apply_frame(_render_frame, _render_frame == 0)
		_render_frame += 1
		return

	if not _clock.paused:
		var spd: float = 0.25 if _slow_mo else 1.0
		_play_accum += delta * spd
		var step: float = 1.0 / _fps
		while _play_accum >= step:
			_play_accum -= step
			_cur_frame = (_cur_frame + 1) % maxi(1, _total_frames)
			_apply_frame(_cur_frame, _cur_frame == 0)


func _unhandled_input(event: InputEvent) -> void:
	if _mode_movie:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: _clock.paused = not _clock.paused
			KEY_S: _slow_mo = not _slow_mo
			KEY_R:
				_cur_frame = 0
				_events_fired.clear()
				_apply_frame(0, true)
			KEY_COMMA:
				_clock.paused = true
				_cur_frame = maxi(0, _cur_frame - 1)
				_apply_frame(_cur_frame, true)
			KEY_PERIOD:
				_clock.paused = true
				_cur_frame = mini(_total_frames - 1, _cur_frame + 1)
				_apply_frame(_cur_frame, true)
	_update_hud()


func _apply_frame(f_idx: int, force_reset: bool) -> void:
	var dt_wall: float = 1.0 / _fps
	var sim_dt: float = dt_wall
	if force_reset:
		_clock.seek_time(float(f_idx) / _fps)
		_events_fired.clear()
		_cam.reset()
		for aid in _actor_dist_px.keys():
			_actor_dist_px[aid] = 0.0
			_actor_prev_x[aid] = NAN
		sim_dt = 0.0
	else:
		sim_dt = _clock.step_fixed(dt_wall)

	var t_s: float = _clock.shot_time
	for ei in range(_events_list.size()):
		if _events_fired.has(ei):
			continue
		var ev: Dictionary = _events_list[ei]
		if t_s >= float(ev.get("t", 0.0)) - 0.0005:
			_events_fired[ei] = true
			_fire_event(ev)

	if _math_world != null and _math_world.has_method("evaluate"):
		_math_world.call("evaluate", t_s, sim_dt, _cam.zoom.x, 0.0)

	var follow_targets: Dictionary = {}
	var lookup := Callable(self, "_world_lookup")

	for aid in _actors.keys():
		var rig: StudioRig2D = _actors[aid]
		var ac: Dictionary = _actor_cfgs[aid]
		var root_info: Dictionary = _eval_root(ac, t_s)
		var root_pos: Vector2 = root_info["pos"]
		var facing: float = float(root_info["facing"])
		var scale_f: float = float(ac.get("scale", 1.0))
		var vel_px_s: float = float(root_info["vel_mag"])

		var prev_x: float = float(_actor_prev_x.get(aid, NAN))
		if not is_nan(prev_x) and sim_dt > 0.0001:
			_actor_dist_px[aid] = float(_actor_dist_px[aid]) + absf(root_pos.x - prev_x)
		_actor_prev_x[aid] = root_pos.x

		var local_pose: Dictionary = _eval_actor_segments(ac, t_s, float(_actor_dist_px[aid]))
		var world_pose: Dictionary = StudioPoseLibrary.to_world_pose(local_pose, root_pos, facing, scale_f)
		_live_poses[aid] = world_pose

		var active_cs: Array = []
		var locked_keys: Array = []
		for c in ac.get("constraints", []):
			if not (c is Dictionary):
				continue
			if t_s >= float(c.get("t0", 0.0)) - 0.0005 and t_s <= float(c.get("t1", _duration_s)) + 0.0005:
				active_cs.append(c)
				var ctype: String = str(c.get("type", ""))
				if ctype == "pin_foot_L": locked_keys.append("foot_L")
				elif ctype == "pin_foot_R": locked_keys.append("foot_R")
				elif ctype == "ik_hand_L": locked_keys.append("hand_L")
				elif ctype == "ik_hand_R": locked_keys.append("hand_R")
				elif ctype == "two_hand_grip":
					locked_keys.append("hand_L"); locked_keys.append("hand_R")
				elif ctype == "look_at": locked_keys.append("head_c")

		if not active_cs.is_empty():
			world_pose = StudioIKConstraints.apply_constraints(world_pose, active_cs, lookup, facing, scale_f)

		if force_reset:
			rig.reset_dynamics()
		rig.set_pose_world(world_pose, sim_dt, facing, scale_f, locked_keys, vel_px_s)
		_live_poses[aid] = rig.get_pose_world()
		follow_targets[aid] = world_pose["hip"]

	_cam.evaluate(t_s, dt_wall, follow_targets)
	# Projette _ground_y dans l'espace écran [0..1] pour que le sol test1 suive la caméra!
	var ground_screen_y: float = 360.0 + (_ground_y - _cam.position.y) * _cam.zoom.y
	_floor_mat.set_shader_parameter("horizon_uv_y", clampf(ground_screen_y / 720.0, 0.20, 0.96))

	# Redraw MathWorld2D pour que les armes attachées suivent _live_poses SANS effacer _ang_delta!
	if _math_world != null:
		_math_world.queue_redraw()
	_update_hud()


func _fire_event(ev: Dictionary) -> void:
	var etype: String = str(ev.get("type", ""))
	match etype:
		"hitstop":
			_clock.trigger_hitstop(float(ev.get("duration_s", 0.08)))
		"camera_punch":
			var imp: Array = ev.get("impulse", [0.0, 0.0])
			_cam.trigger_punch(Vector2(float(imp[0]), float(imp[1])), float(ev.get("trauma", 0.40)))
		"math_op", "rival_mood", "sparks", "clash_sparks", "shock_ring":
			if _math_world != null and _math_world.has_method("trigger_event"):
				_math_world.call("trigger_event", ev)


func _world_lookup(ref: String) -> Vector2:
	if ref.begins_with("ground:"):
		return Vector2(float(ref.substr("ground:".length())), _ground_y)
	if _math_world != null and _math_world.has_method("get_handle_world"):
		var p = _math_world.call("get_handle_world", ref)
		if p is Vector2:
			return p
	if _actors.has(ref):
		return (_actors[ref] as StudioRig2D).get_pose_world().get("hip", Vector2(640.0, 360.0))
	return Vector2(INF, INF)


func _eval_root(ac: Dictionary, t_s: float) -> Dictionary:
	var keys: Array = ac.get("root_keys", [])
	if keys.is_empty():
		return {"pos": Vector2(640.0, _ground_y), "facing": 1.0, "vel_mag": 0.0}
	var pos := Vector2(640.0, _ground_y)
	var facing: float = float(keys[0].get("facing", 1.0))
	var vel_mag: float = 0.0

	if keys.size() == 1 or t_s <= float(keys[0].get("t", 0.0)):
		return {"pos": Vector2(float(keys[0]["pos"][0]), float(keys[0]["pos"][1])), "facing": facing, "vel_mag": 0.0}
	var last: Dictionary = keys[keys.size() - 1]
	if t_s >= float(last.get("t", 0.0)):
		return {"pos": Vector2(float(last["pos"][0]), float(last["pos"][1])), "facing": float(last.get("facing", facing)), "vel_mag": 0.0}

	for i in range(keys.size() - 1):
		var ka: Dictionary = keys[i]; var kb: Dictionary = keys[i + 1]
		var ta: float = float(ka.get("t", 0.0)); var tb: float = float(kb.get("t", ta + 0.001))
		if t_s >= ta and t_s <= tb:
			var dt_seg: float = maxf(0.0001, tb - ta)
			var u_lin: float = clampf((t_s - ta) / dt_seg, 0.0, 1.0)
			var u: float = StudioTimingCurves.eval(u_lin, str(kb.get("curve", "SMOOTH")))
			var pa := Vector2(float(ka["pos"][0]), float(ka["pos"][1]))
			var pb := Vector2(float(kb["pos"][0]), float(kb["pos"][1]))
			pos = pa.lerp(pb, u)
			var arc_h: float = float(kb.get("arc_height", 0.0))
			if absf(arc_h) > 0.01:
				pos.y -= 4.0 * u_lin * (1.0 - u_lin) * arc_h
			facing = float(ka.get("facing", facing))
			if u_lin >= 0.999 or bool(kb.get("turn_at_start", false)):
				facing = float(kb.get("facing", facing))
			vel_mag = pa.distance_to(pb) / dt_seg
			if absf(arc_h) > 0.01:
				vel_mag = maxf(vel_mag, absf(arc_h) * 2.5)
			break
	return {"pos": pos, "facing": facing, "vel_mag": vel_mag}


func _eval_segment_pose(s: Dictionary, t_s: float, dist_px: float) -> Dictionary:
	var t0: float = float(s.get("t0", 0.0))
	var t1: float = float(s.get("t1", t0 + 0.001))
	var kind: String = str(s.get("kind", "pose"))
	var u: float = clampf((t_s - t0) / maxf(0.0001, t1 - t0), 0.0, 1.0)
	var u_c: float = StudioTimingCurves.eval(u, str(s.get("curve", "SMOOTH")))
	match kind:
		"primitive":
			var params: Dictionary = (s.get("params", {}) as Dictionary).duplicate(true)
			params["u"] = u
			if not params.has("dist_px"):
				params["dist_px"] = dist_px
			return StudioPoseLibrary.eval_primitive(str(s.get("name", "idle_breathe")), t_s - t0, params)
		"pose":
			return StudioPoseLibrary.get_pose(str(s.get("name", "idle_ready")))
		"pose_blend":
			return StudioPoseLibrary.blend_poses(
				StudioPoseLibrary.get_pose(str(s.get("from", "idle_ready"))),
				StudioPoseLibrary.get_pose(str(s.get("to", "idle_ready"))),
				u_c, 0.24
			)
		_:
			return StudioPoseLibrary.get_pose("idle_ready")


func _eval_actor_segments(ac: Dictionary, t_s: float, dist_px: float) -> Dictionary:
	var segs: Array = ac.get("segments", [])
	for si in range(segs.size()):
		var s: Dictionary = segs[si]
		var t0: float = float(s.get("t0", 0.0))
		var t1: float = float(s.get("t1", t0 + 0.001))
		if t_s >= t0 - 0.0005 and t_s <= t1 + 0.0005:
			var cur_p: Dictionary = _eval_segment_pose(s, t_s, dist_px)
			var xfade_s: float = float(s.get("blend_in", 0.12))
			if si > 0 and not bool(s.get("hard_cut", false)) and xfade_s > 0.001 and (t_s - t0) < xfade_s:
				var prev_seg: Dictionary = segs[si - 1]
				var prev_end_p: Dictionary = _eval_segment_pose(prev_seg, float(prev_seg.get("t1", t0)), dist_px)
				var u_xf: float = StudioTimingCurves.eval(clampf((t_s - t0) / xfade_s, 0.0, 1.0), "SMOOTH")
				return StudioPoseLibrary.blend_poses(prev_end_p, cur_p, u_xf, 0.22)
			return cur_p
	return StudioPoseLibrary.eval_primitive("idle_breathe", t_s)


func _update_hud() -> void:
	if _hud_label == null or _mode_movie:
		return
	var st: String = "PAUSE" if _clock.paused else ("0.25x" if _slow_mo else "PLAY")
	_hud_label.text = "%s | f %03d/%03d (%.2fs) | %s | Espace: Play  ,/.: Pas  S: 0.25x  R: Reset" % [
		str(_shot_data.get("id", "shot")), _cur_frame, _total_frames, float(_cur_frame) / _fps, st
	]
