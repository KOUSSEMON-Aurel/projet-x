extends Node2D

## ShotPlayer — Lecteur déterministe de plans JSON (24 FPS) pour AvM Text-to-Animation Studio.
##   CLI :
##     --shot=<res:// or abs path to sXX.json>
##     --render-movie / --write-movie : mode Movie Maker déterministe (auto-quit en fin de plan)
##     --start-frame=N --end-frame=M  : sous-plage optionnelle
##     --dump-metrics=<path.json>     : journalise positions/checks par frame pour QA
##   Contrôles interactifs (hors Movie Maker) :
##     Espace : Play/Pause | , / . : Frame -1/+1 | S : Ralenti 0.25x | R : Rejouer

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const VOID_BG := Color(0.01176, 0.01569, 0.03137, 1.0)
const FLASH_BG := Color(0.97, 0.975, 0.99, 1.0)

var shot_path: String = "res://studio_avm/projects/j1_action_8s/shots/s01.json"
var _shot_data: Dictionary = {}
var _mode_movie: bool = false
var _fps: float = 24.0
var _duration_s: float = 8.0
var _total_frames: int = 192
var _ground_y: float = 544.0

var _clock := StudioLocalClock.new()
var _cam: StudioCamera2D = null
var _bg_rect: ColorRect = null
var _ground_node: Node2D = null
var _math_world: Node2D = null
var _actors: Dictionary = {}        # actor_id -> StudioRig2D
var _actor_cfgs: Dictionary = {}    # actor_id -> Dict config
var _raw_tracks_cache: Dictionary = {}
var _events_fired: Dictionary = {}
var _events_list: Array = []

var _hud_layer: CanvasLayer = null
var _hud_label: Label = null
var _slow_mo: bool = false
var _play_accum: float = 0.0
var _cur_frame: int = 0
var _render_frame: int = 0
var _dump_metrics_path: String = ""
var _metrics_log: Array = []

# Corde élastique du sol (ondes transversales amorties)
const GROUND_SAMPLES := 96
const GROUND_X0 := -640.0
const GROUND_X1 := 1920.0
var _g_y := PackedFloat32Array()
var _g_v := PackedFloat32Array()
var _g_batch = VEC_BATCH_SCRIPT.new()
var _g_pts := PackedVector2Array()
var _g_col := PackedColorArray()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_parse_cli()
	_init_ground_string()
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
		elif s.begins_with("--dump-metrics="):
			_dump_metrics_path = s.substr("--dump-metrics=".length())
	if OS.has_feature("movie"):
		_mode_movie = true


func _init_ground_string() -> void:
	_g_y.resize(GROUND_SAMPLES)
	_g_v.resize(GROUND_SAMPLES)
	for i in range(GROUND_SAMPLES):
		_g_y[i] = 0.0
		_g_v[i] = 0.0


func _build_base_nodes() -> void:
	_cam = StudioCamera2D.new()
	_cam.enabled = true
	add_child(_cam)

	_bg_rect = ColorRect.new()
	_bg_rect.position = Vector2(-2400.0, -1600.0)
	_bg_rect.size = Vector2(6080.0, 3920.0)
	_bg_rect.color = VOID_BG
	_bg_rect.z_index = -100
	add_child(_bg_rect)

	_ground_node = Node2D.new()
	_ground_node.name = "GroundAxis"
	_ground_node.z_index = 1
	_ground_node.draw.connect(_draw_ground_axis)
	add_child(_ground_node)

	# Hook dynamique vers StudioMathWorld2D (Jalon 2) si présent
	if ResourceLoader.exists("res://studio_avm/engine/math_world_2d.gd"):
		var mw_script = load("res://studio_avm/engine/math_world_2d.gd")
		if mw_script != null:
			_math_world = mw_script.new()
			_math_world.name = "MathWorld2D"
			_math_world.z_index = 2
			add_child(_math_world)

	_hud_layer = CanvasLayer.new()
	_hud_label = Label.new()
	_hud_label.position = Vector2(18.0, 14.0)
	_hud_label.add_theme_font_size_override("font_size", 15)
	_hud_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96, 0.86))
	_hud_layer.add_child(_hud_label)
	add_child(_hud_layer)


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
	_ground_y = float(_shot_data.get("ground_y", 544.0))
	_ground_node.visible = bool(_shot_data.get("show_ground", true))
	if _shot_data.has("bg_hex"):
		_bg_rect.color = Color.html(str(_shot_data["bg_hex"]))
	_clock.reset(_fps)

	# Custom poses éventuelles
	if _shot_data.has("custom_poses") and _shot_data["custom_poses"] is Dictionary:
		StudioPoseLibrary.apply_custom_poses(_shot_data["custom_poses"])

	# Nettoie anciens acteurs
	for aid in _actors.keys():
		(_actors[aid] as Node).queue_free()
	_actors.clear()
	_actor_cfgs.clear()

	var actors_arr: Array = _shot_data.get("actors", [])
	for ac in actors_arr:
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
		if ac.has("raw_track_file"):
			var rpath: String = str(ac["raw_track_file"])
			if not _raw_tracks_cache.has(rpath):
				var rf := FileAccess.open(rpath, FileAccess.READ)
				if rf != null:
					_raw_tracks_cache[rpath] = JSON.parse_string(rf.get_as_text())
					rf.close()

	_cam.configure_keys(_shot_data.get("camera", []))
	_events_list = (_shot_data.get("events", []) as Array).duplicate(true)
	_events_fired.clear()
	_metrics_log.clear()

	if _math_world != null and _math_world.has_method("load_entities"):
		var shot_dir: String = path.get_base_dir()
		_math_world.call("load_entities", _shot_data.get("entities", []), _shot_data.get("math_ops", []), _ground_y, shot_dir)


func _process(delta: float) -> void:
	if _mode_movie:
		if _render_frame >= _total_frames:
			if not _dump_metrics_path.is_empty():
				var out_f := FileAccess.open(_dump_metrics_path, FileAccess.WRITE)
				if out_f != null:
					out_f.store_string(JSON.stringify(_metrics_log))
					out_f.close()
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
			KEY_SPACE:
				_clock.paused = not _clock.paused
			KEY_S:
				_slow_mo = not _slow_mo
			KEY_R:
				_cur_frame = 0
				_events_fired.clear()
				_init_ground_string()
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


func _impulse_ground_wave(world_x: float, strength: float, radius_px: float = 95.0) -> void:
	for i in range(GROUND_SAMPLES):
		var u: float = float(i) / float(GROUND_SAMPLES - 1)
		var x: float = lerpf(GROUND_X0, GROUND_X1, u)
		var dist: float = absf(x - world_x)
		if dist < radius_px:
			var env: float = cos((dist / radius_px) * PI * 0.5)
			_g_v[i] += strength * env * env


func _step_ground_string(dt: float) -> void:
	if dt <= 0.00001:
		return
	var substeps: int = 3
	var sdt: float = dt / float(substeps)
	for _s in range(substeps):
		for i in range(1, GROUND_SAMPLES - 1):
			var lap: float = (_g_y[i - 1] + _g_y[i + 1] - 2.0 * _g_y[i])
			var acc: float = lap * 420.0 - _g_y[i] * 55.0 - _g_v[i] * 8.2
			_g_v[i] += acc * sdt
		for i in range(1, GROUND_SAMPLES - 1):
			_g_y[i] += _g_v[i] * sdt
	_g_y[0] = 0.0
	_g_y[GROUND_SAMPLES - 1] = 0.0


func _apply_frame(f_idx: int, force_reset: bool) -> void:
	var dt_wall: float = 1.0 / _fps
	var sim_dt: float = dt_wall
	if force_reset:
		_clock.seek_time(float(f_idx) / _fps)
		_events_fired.clear()
		_cam.reset()
		_init_ground_string()
		sim_dt = 0.0
	else:
		sim_dt = _clock.step_fixed(dt_wall)

	var t_s: float = _clock.shot_time
	# Traite les événements discrets (sur temps shot_time franchi)
	for ei in range(_events_list.size()):
		if _events_fired.has(ei):
			continue
		var ev: Dictionary = _events_list[ei]
		if t_s >= float(ev.get("t", 0.0)) - 0.0005:
			_events_fired[ei] = true
			_fire_event(ev)

	_step_ground_string(dt_wall)

	var follow_targets: Dictionary = {}
	var actor_xs: Array[float] = []
	var inv_f: float = clampf(_cam.impact_flash, 0.0, 1.0)
	var base_bg: Color = Color.html(str(_shot_data["bg_hex"])) if _shot_data.has("bg_hex") else VOID_BG
	_bg_rect.color = base_bg.lerp(FLASH_BG, inv_f)

	# Mise à jour MathWorld2D avant résolution IK pour poignées/rails exacts
	if _math_world != null and _math_world.has_method("evaluate"):
		_math_world.call("evaluate", t_s, sim_dt, _cam.zoom.x, inv_f)

	var lookup := Callable(self, "_world_lookup")

	for aid in _actors.keys():
		var rig: StudioRig2D = _actors[aid]
		var ac: Dictionary = _actor_cfgs[aid]
		var root_info: Dictionary = _eval_root(ac, t_s)
		var root_pos: Vector2 = root_info["pos"]
		var facing: float = float(root_info["facing"])
		var scale_f: float = float(ac.get("scale", 0.72))
		var vel_px_s: float = float(root_info["vel_mag"])

		var local_pose: Dictionary = _eval_actor_segments(ac, t_s)
		var world_pose: Dictionary = StudioPoseLibrary.to_world_pose(local_pose, root_pos, facing, scale_f)

		# Contraintes actives pour cet acteur
		var active_cs: Array = []
		var locked_keys: Array = []
		for c in ac.get("constraints", []):
			if not (c is Dictionary):
				continue
			var ct0: float = float(c.get("t0", 0.0))
			var ct1: float = float(c.get("t1", _duration_s))
			if t_s >= ct0 - 0.0005 and t_s <= ct1 + 0.0005:
				active_cs.append(c)
				var ctype: String = str(c.get("type", ""))
				if ctype == "pin_foot_L":
					locked_keys.append("foot_L")
				elif ctype == "pin_foot_R":
					locked_keys.append("foot_R")
				elif ctype == "ik_hand_L":
					locked_keys.append("hand_L")
				elif ctype == "ik_hand_R":
					locked_keys.append("hand_R")
				elif ctype == "two_hand_grip":
					locked_keys.append("hand_L"); locked_keys.append("hand_R")
				elif ctype == "look_at":
					locked_keys.append("head_c")

		if not active_cs.is_empty():
			world_pose = StudioIKConstraints.apply_constraints(world_pose, active_cs, lookup, facing, scale_f)

		# Smear arcs actifs pour cet acteur
		var smears: Array = []
		for sm in ac.get("smears", []):
			if not (sm is Dictionary):
				continue
			var st0: float = float(sm.get("t0", 0.0))
			var st1: float = float(sm.get("t1", st0 + 0.05))
			if t_s >= st0 - 0.0005 and t_s <= st1 + 0.0005:
				smears.append(_build_smear_dict(sm, world_pose, facing, scale_f))
		world_pose["smear_arcs"] = smears

		rig.ink_invert = inv_f
		if force_reset:
			rig.reset_dynamics()
		rig.set_pose_world(world_pose, sim_dt, facing, scale_f, locked_keys, vel_px_s)
		follow_targets[aid] = world_pose["hip"]
		actor_xs.append(world_pose["hip"].x)

		if not _dump_metrics_path.is_empty():
			_metrics_log.append({
				"frame": f_idx,
				"t": snappedf(t_s, 0.001),
				"actor": aid,
				"head_c": [snappedf(world_pose["head_c"].x, 0.01), snappedf(world_pose["head_c"].y, 0.01)],
				"hip": [snappedf(world_pose["hip"].x, 0.01), snappedf(world_pose["hip"].y, 0.01)],
				"foot_L": [snappedf(world_pose["foot_L"].x, 0.01), snappedf(world_pose["foot_L"].y, 0.01)],
				"foot_R": [snappedf(world_pose["foot_R"].x, 0.01), snappedf(world_pose["foot_R"].y, 0.01)],
				"hand_R": [snappedf(world_pose["hand_R"].x, 0.01), snappedf(world_pose["hand_R"].y, 0.01)],
			})

	_cam.evaluate(t_s, dt_wall, follow_targets)
	if _math_world != null and _math_world.has_method("evaluate"):
		_math_world.call("evaluate", t_s, 0.0, _cam.zoom.x, inv_f)
	if _math_world != null and _math_world.has_method("set_actor_focus_xs"):
		_math_world.call("set_actor_focus_xs", actor_xs)
	_ground_node.queue_redraw()
	_update_hud()


func _fire_event(ev: Dictionary) -> void:
	var etype: String = str(ev.get("type", ""))
	match etype:
		"hitstop":
			_clock.trigger_hitstop(float(ev.get("duration_s", 0.08)))
		"impact_flash":
			_cam.trigger_flash(float(ev.get("intensity", 1.0)))
		"camera_punch":
			var imp: Array = ev.get("impulse", [0.0, 0.0])
			_cam.trigger_punch(Vector2(float(imp[0]), float(imp[1])), float(ev.get("trauma", 0.45)))
		"ground_wave":
			_impulse_ground_wave(float(ev.get("x", 640.0)), float(ev.get("strength", 280.0)), float(ev.get("radius", 110.0)))
		"math_op":
			if _math_world != null and _math_world.has_method("trigger_event"):
				_math_world.call("trigger_event", ev)
		"rival_mood":
			if _math_world != null and _math_world.has_method("trigger_event"):
				_math_world.call("trigger_event", ev)


func _world_lookup(ref: String) -> Vector2:
	if ref.begins_with("ground:"):
		var gx: float = float(ref.substr("ground:".length()))
		return Vector2(gx, _ground_y)
	if _math_world != null and _math_world.has_method("get_handle_world"):
		var p = _math_world.call("get_handle_world", ref)
		if p is Vector2:
			return p
	if _actors.has(ref):
		var pose: Dictionary = (_actors[ref] as StudioRig2D).get_pose_world()
		return pose.get("hip", Vector2(640.0, 360.0))
	return Vector2(INF, INF)


func _eval_root(ac: Dictionary, t_s: float) -> Dictionary:
	var keys: Array = ac.get("root_keys", [])
	if keys.is_empty():
		return {"pos": Vector2(640.0, _ground_y), "facing": 1.0, "vel_mag": 0.0}
	var pos := Vector2(640.0, _ground_y)
	var facing: float = float(keys[0].get("facing", 1.0))
	var vel_mag: float = 0.0

	if keys.size() == 1 or t_s <= float(keys[0].get("t", 0.0)):
		var pa: Array = keys[0].get("pos", [640.0, _ground_y])
		return {"pos": Vector2(float(pa[0]), float(pa[1])), "facing": facing, "vel_mag": 0.0}

	var last: Dictionary = keys[keys.size() - 1]
	if t_s >= float(last.get("t", 0.0)):
		var pl: Array = last.get("pos", [640.0, _ground_y])
		return {"pos": Vector2(float(pl[0]), float(pl[1])), "facing": float(last.get("facing", facing)), "vel_mag": 0.0}

	for i in range(keys.size() - 1):
		var ka: Dictionary = keys[i]
		var kb: Dictionary = keys[i + 1]
		var ta: float = float(ka.get("t", 0.0))
		var tb: float = float(kb.get("t", ta + 0.001))
		if t_s >= ta and t_s <= tb:
			var dt_seg: float = maxf(0.0001, tb - ta)
			var u_lin: float = clampf((t_s - ta) / dt_seg, 0.0, 1.0)
			var u: float = StudioTimingCurves.eval(u_lin, str(kb.get("curve", "SMOOTH")))
			var pa_arr: Array = ka.get("pos", [640.0, _ground_y])
			var pb_arr: Array = kb.get("pos", [640.0, _ground_y])
			var pa := Vector2(float(pa_arr[0]), float(pa_arr[1]))
			var pb := Vector2(float(pb_arr[0]), float(pb_arr[1]))
			pos = pa.lerp(pb, u)
			# Arc parabolique optionnel pour sauts
			var arc_h: float = float(kb.get("arc_height", 0.0))
			if absf(arc_h) > 0.01:
				pos.y -= 4.0 * u_lin * (1.0 - u_lin) * arc_h
			facing = float(ka.get("facing", facing))
			if u_lin >= 0.999 and kb.has("facing"):
				facing = float(kb["facing"])
			elif kb.get("turn_at_start", false):
				facing = float(kb.get("facing", facing))
			vel_mag = pa.distance_to(pb) / dt_seg
			if absf(arc_h) > 0.01:
				vel_mag = maxf(vel_mag, absf(arc_h) * 2.5)
			break
	return {"pos": pos, "facing": facing, "vel_mag": vel_mag}


func _eval_actor_segments(ac: Dictionary, t_s: float) -> Dictionary:
	var segs: Array = ac.get("segments", [])
	for s in segs:
		if not (s is Dictionary):
			continue
		var t0: float = float(s.get("t0", 0.0))
		var t1: float = float(s.get("t1", t0 + 0.001))
		if t_s >= t0 - 0.0005 and t_s <= t1 + 0.0005:
			var kind: String = str(s.get("kind", "pose"))
			var u: float = clampf((t_s - t0) / maxf(0.0001, t1 - t0), 0.0, 1.0)
			var u_curved: float = StudioTimingCurves.eval(u, str(s.get("curve", "SMOOTH")))
			var p: Dictionary
			match kind:
				"primitive":
					var params: Dictionary = (s.get("params", {}) as Dictionary).duplicate(true)
					params["u"] = u
					p = StudioPoseLibrary.eval_primitive(str(s.get("name", "idle_breathe")), t_s - t0, params)
				"pose":
					p = StudioPoseLibrary.get_pose(str(s.get("name", "idle_ready")))
				"pose_blend":
					var pa: Dictionary = StudioPoseLibrary.get_pose(str(s.get("from", "idle_ready")))
					var pb: Dictionary = StudioPoseLibrary.get_pose(str(s.get("to", "idle_ready")))
					p = StudioPoseLibrary.blend_poses(pa, pb, u_curved)
				"raw_track":
					p = _eval_raw_track_local(ac, s, t_s - t0)
				_:
					p = StudioPoseLibrary.get_pose("idle_ready")
			# Blend entrant optionnel pour transitions soyeuses entre segments
			var b_in: float = float(s.get("blend_in", 0.0))
			if b_in > 0.001 and (t_s - t0) < b_in and s.has("blend_from_pose"):
				var prev_p: Dictionary = StudioPoseLibrary.get_pose(str(s["blend_from_pose"]))
				p = StudioPoseLibrary.blend_poses(prev_p, p, clampf((t_s - t0) / b_in, 0.0, 1.0))
			return p
	return StudioPoseLibrary.eval_primitive("idle_breathe", t_s)


func _eval_raw_track_local(ac: Dictionary, seg: Dictionary, local_t: float) -> Dictionary:
	var rpath: String = str(ac.get("raw_track_file", ""))
	if not _raw_tracks_cache.has(rpath):
		return StudioPoseLibrary.get_pose("idle_ready")
	var data = _raw_tracks_cache[rpath]
	var clip_key: String = str(seg.get("clip", "calm"))
	if not (data is Dictionary) or not data.has(clip_key):
		return StudioPoseLibrary.get_pose("idle_ready")
	var frames: Array = data[clip_key]
	if frames.is_empty():
		return StudioPoseLibrary.get_pose("idle_ready")
	var fidx: int = clampi(int(round(local_t * 24.0)) + int(seg.get("start_frame", 0)), 0, frames.size() - 1)
	var f: Dictionary = frames[fidx]
	var hip_arr: Array = f.get("hip", [640.0, 440.0])
	var foot_l_y: float = float((f.get("foot_L", [0, 540]) as Array)[1])
	var foot_r_y: float = float((f.get("foot_R", [0, 540]) as Array)[1])
	var origin := Vector2(float(hip_arr[0]), maxf(foot_l_y, foot_r_y))
	var sc_inv: float = 1.0 / maxf(0.2, float(ac.get("scale", 0.72)))
	var out: Dictionary = {
		"head_rx": float(f.get("head_rx", 20.0)) * sc_inv,
		"head_ry": float(f.get("head_ry", 20.0)) * sc_inv,
		"head_tilt": float(f.get("head_tilt", 0.0)),
		"head_c": (Vector2(float(f.get("head_cx", origin.x)), float(f.get("head_cy", origin.y - 120.0))) - origin) * sc_inv,
		"smear_arcs": [],
	}
	for k in StudioPoseLibrary.POINT_KEYS:
		if k == "head_c":
			continue
		var a: Array = f.get(k, [origin.x, origin.y])
		out[k] = (Vector2(float(a[0]), float(a[1])) - origin) * sc_inv
	return out


func _build_smear_dict(sm: Dictionary, world_pose: Dictionary, facing: float, scale_f: float) -> Dictionary:
	var fs: float = 1.0 if facing >= 0.0 else -1.0
	var anchor: Vector2 = world_pose.get(str(sm.get("anchor", "hand_R")), world_pose["hand_R"])
	var off_f: Array = sm.get("from_off", [-40.0, -35.0])
	var off_c: Array = sm.get("ctrl_off", [28.0, -14.0])
	var off_t: Array = sm.get("to_off", [32.0, 26.0])
	return {
		"from_pt": anchor + Vector2(float(off_f[0]) * fs * scale_f, float(off_f[1]) * scale_f),
		"ctrl_pt": anchor + Vector2(float(off_c[0]) * fs * scale_f, float(off_c[1]) * scale_f),
		"to_pt": anchor + Vector2(float(off_t[0]) * fs * scale_f, float(off_t[1]) * scale_f),
		"width": float(sm.get("width", 22.0)) * scale_f,
	}


func _draw_ground_axis() -> void:
	_g_pts.clear(); _g_col.clear()
	var inv_f: float = clampf(_cam.impact_flash, 0.0, 1.0)
	var line_base: Color = Color(0.95, 0.97, 1.0, 0.88).lerp(Color(0.05, 0.06, 0.09, 0.92), inv_f)
	var tick_col: Color = Color(0.95, 0.97, 1.0, 1.0).lerp(Color(0.05, 0.06, 0.09, 1.0), inv_f)

	var actor_xs: Array[float] = []
	for aid in _actors.keys():
		var pose: Dictionary = (_actors[aid] as StudioRig2D).get_pose_world()
		if pose.has("hip"):
			actor_xs.append(pose["hip"].x)

	# Ligne principale ondulante
	var prev := Vector2(GROUND_X0, _ground_y + _g_y[0])
	for i in range(1, GROUND_SAMPLES):
		var u: float = float(i) / float(GROUND_SAMPLES - 1)
		var x: float = lerpf(GROUND_X0, GROUND_X1, u)
		var cur := Vector2(x, _ground_y + _g_y[i])
		_g_pts.append(prev); _g_pts.append(cur); _g_col.append(line_base)
		prev = cur

	# Graduations fines illuminées radialement autour des acteurs
	var tick_step: float = 64.0
	var gx: float = floorf(GROUND_X0 / tick_step) * tick_step
	while gx <= GROUND_X1:
		var best_d: float = 9999.0
		for ax in actor_xs:
			best_d = minf(best_d, absf(gx - ax))
		var glow: float = clampf(1.0 - best_d / 360.0, 0.06, 0.72)
		var idx: int = clampi(int(round(((gx - GROUND_X0) / (GROUND_X1 - GROUND_X0)) * float(GROUND_SAMPLES - 1))), 0, GROUND_SAMPLES - 1)
		var gy: float = _ground_y + _g_y[idx]
		var major: bool = fmod(absf(gx), 256.0) < 1.0
		var th: float = 11.0 if major else 5.5
		_g_pts.append(Vector2(gx, gy - th * 0.45))
		_g_pts.append(Vector2(gx, gy + th))
		_g_col.append(Color(tick_col.r, tick_col.g, tick_col.b, glow))
		gx += tick_step

	var w_line: float = maxf(1.8, 2.2 / maxf(0.35, _cam.zoom.x))
	_g_batch.begin()
	_g_batch.add_lines(_g_pts, _g_col, w_line, 0.9)
	_g_batch.end_and_draw(_ground_node)


func _update_hud() -> void:
	if _hud_label == null or _mode_movie:
		return
	var st: String = "PAUSE" if _clock.paused else ("0.25x" if _slow_mo else "PLAY")
	_hud_label.text = "%s | f %03d/%03d (%.2fs) | %s | Espace: Play  ,/.: Pas  S: 0.25x  R: Reset" % [
		str(_shot_data.get("id", "shot")), _cur_frame, _total_frames, float(_cur_frame) / _fps, st
	]
