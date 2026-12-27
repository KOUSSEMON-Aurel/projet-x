extends Node2D

## Mini-Éditeur de Poses Clés 11-Points & Exporteur Movie Maker Déterministe (Test 1).
## Raccourcis interactifs :
##   E         : Activer / désactiver l'édition souris (glisser les 11 poignées)
##   Espace    : Play / Pause (24 FPS)
##   S         : Basculer Ralenti 0.25x (6 FPS) / Normal (24 FPS)
##   , / .     : Frame précédente / suivante (pas à pas exact)
##   O         : Pelure d'oignon (t-1 rouge / t+1 vert)
##   1 / 2 / 3 : Mode visuel (1=Superposé Cyan/Magenta, 2=Astrolabe Fixe, 3=Stickman Orange Fixe)
##   C         : Basculer séquence COMBAT / DUEL (hold-out) / HARD / CALM
##   F         : Zoom 2.5x centré sur le héros (confort souris sur petits plans!)
##   Clic D    : Panoramique caméra quand le zoom F est actif
##   R         : Basculer piste Brute (0 pin) / Corrigée (pins)
##   X / Z     : Permuter Bras G↔D / Jambes G↔D (épingle & sauvegarde auto)
##   P         : Épingler la frame courante dans correction_pins.json (sauvegarde immédiate)
##   Suppr/Ret : Retirer le pin de la frame courante (revenir au brut)
##   T         : Remettre le chronomètre humain à 00:00
##   Molette   : Ajuster le rayon de la tête quand E est actif

const LAB_DIR := "res://cinema_avm/test1_rig_lab"
const REF_DIR_DEFAULT := "/home/aurel/GAME/captures-cinema-avm/test1/ref_frames"
const FPS := 24.0
const CLIP_ORDER := ["combat", "duel", "hard", "calm"]

var clip_name: String = "combat"    # "combat", "duel" (hold-out vierge), "hard" ou "calm"
var track_kind: String = "raw"      # "raw" (passe brute + pins souris live) ou "pinned"
var viz_mode: int = FixedCurvedRig.VizMode.SUPERPOSED_LR
var edit_mode: bool = true
var is_playing: bool = false
var slow_mo: bool = false
var focus_zoom: bool = false
var cur_frame: int = 0
var _play_accum: float = 0.0
var _session_elapsed_s: float = 0.0
var _drag_moved: bool = false
var _panning: bool = false
var _pan_offset: Vector2 = Vector2.ZERO

var _mode_movie: bool = false
var _movie_frame: int = 0
var _movie_frames_total: int = 120
var _ref_base_dir: String = REF_DIR_DEFAULT

var _tracks_data: Dictionary = {}   # {"combat": [...], "duel": [...], "calm": [...], "hard": [...]}
var _pins_data: Dictionary = {"combat": {}, "duel": {}, "calm": {}, "hard": {}}

var _cam: Camera2D = null
var _bg_rect: ColorRect = null
var _ref_sprite: Sprite2D = null
var _rig: FixedCurvedRig = null
var _hud_layer: CanvasLayer = null
var _hud_label: Label = null

var _dragging_idx: int = -1
var _ref_tex_cache: Dictionary = {} # key "clip_frame" -> ImageTexture


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_parse_cli()
	_build_scene()
	_load_data()
	if _mode_movie:
		_hud_layer.visible = false
		edit_mode = false
		is_playing = false
		_movie_frame = 0
		_apply_frame(0)
	else:
		_apply_frame(cur_frame)


func _parse_cli() -> void:
	var all_args: PackedStringArray = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for a in all_args:
		var s: String = str(a)
		if s == "--render-movie" or s == "--write-movie":
			_mode_movie = true
		elif s.begins_with("--clip="):
			clip_name = s.substr("--clip=".length())
		elif s.begins_with("--track="):
			track_kind = s.substr("--track=".length())
		elif s.begins_with("--viz="):
			var vm: String = s.substr("--viz=".length())
			if vm == "superposed":
				viz_mode = FixedCurvedRig.VizMode.SUPERPOSED_LR
			elif vm == "astrolabe":
				viz_mode = FixedCurvedRig.VizMode.ASTROLABE_FIXED
			elif vm == "original":
				viz_mode = FixedCurvedRig.VizMode.ORIGINAL_FIXED
		elif s.begins_with("--ref-dir="):
			_ref_base_dir = s.substr("--ref-dir=".length())
	if OS.has_feature("movie"):
		_mode_movie = true


func _build_scene() -> void:
	_cam = Camera2D.new()
	_cam.position = Vector2(640.0, 360.0)
	_cam.zoom = Vector2.ONE
	_cam.enabled = true
	add_child(_cam)

	_bg_rect = ColorRect.new()
	_bg_rect.position = Vector2.ZERO
	_bg_rect.size = Vector2(1280.0, 720.0)
	_bg_rect.color = Color.BLACK
	_bg_rect.z_index = -10
	add_child(_bg_rect)

	_ref_sprite = Sprite2D.new()
	_ref_sprite.centered = false
	_ref_sprite.position = Vector2.ZERO
	_ref_sprite.z_index = 0
	add_child(_ref_sprite)

	_rig = FixedCurvedRig.new()
	_rig.z_index = 10
	_rig.viz_mode = viz_mode
	add_child(_rig)

	_hud_layer = CanvasLayer.new()
	_hud_layer.layer = 20
	add_child(_hud_layer)

	var bar := ColorRect.new()
	bar.position = Vector2(0.0, 684.0)
	bar.size = Vector2(1280.0, 36.0)
	bar.color = Color(0.03, 0.04, 0.06, 0.85)
	_hud_layer.add_child(bar)

	_hud_label = Label.new()
	_hud_label.position = Vector2(12.0, 691.0)
	_hud_label.size = Vector2(1256.0, 24.0)
	_hud_label.add_theme_font_size_override("font_size", 14)
	_hud_label.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0, 0.95))
	_hud_layer.add_child(_hud_label)


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var txt: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	return parsed as Dictionary if parsed is Dictionary else {}


func _load_data() -> void:
	var track_file: String = "%s/tracks_%s.json" % [LAB_DIR, track_kind]
	_tracks_data = _load_json_dict(track_file)
	if _tracks_data.is_empty() or not _tracks_data.has(clip_name):
		var raw_d: Dictionary = _load_json_dict("%s/tracks_raw.json" % LAB_DIR)
		if _tracks_data.is_empty():
			_tracks_data = raw_d
		elif raw_d.has(clip_name):
			_tracks_data[clip_name] = raw_d[clip_name]
	var pins_loaded: Dictionary = _load_json_dict("%s/correction_pins.json" % LAB_DIR)
	for ck in CLIP_ORDER:
		if pins_loaded.has(ck) and pins_loaded[ck] is Dictionary:
			_pins_data[ck] = pins_loaded[ck]
		elif not _pins_data.has(ck):
			_pins_data[ck] = {}


func _save_pins() -> void:
	var f: FileAccess = FileAccess.open("%s/correction_pins.json" % LAB_DIR, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_pins_data, "  "))
		f.close()


func _get_ref_texture(clip: String, fi: int) -> Texture2D:
	var key: String = "%s_%03d" % [clip, fi]
	if _ref_tex_cache.has(key):
		return _ref_tex_cache[key] as Texture2D
	var fp: String = "%s/%s/f_%03d.png" % [_ref_base_dir, clip, fi]
	if not FileAccess.file_exists(fp):
		return null
	var img: Image = Image.load_from_file(fp)
	if img == null:
		return null
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	# Garde un petit cache LRU borné à 24 textures (zéro surcharge RAM)
	if _ref_tex_cache.size() >= 24:
		_ref_tex_cache.clear()
	_ref_tex_cache[key] = tex
	return tex


func _get_clip_frames() -> Array:
	if _tracks_data.has(clip_name) and _tracks_data[clip_name] is Array:
		return _tracks_data[clip_name]
	return []


func _apply_frame(fi: int) -> void:
	var frames: Array = _get_clip_frames()
	var n_max: int = maxi(1, frames.size())
	cur_frame = clampi(fi, 0, n_max - 1)
	_rig.viz_mode = viz_mode
	_rig.ring_phase = (float(cur_frame) / FPS) * 1.15

	# Affiche la frame vidéo de référence uniquement en mode SUPERPOSED_LR
	if viz_mode == FixedCurvedRig.VizMode.SUPERPOSED_LR:
		var tex: Texture2D = _get_ref_texture(clip_name, cur_frame)
		_ref_sprite.texture = tex
		_ref_sprite.visible = tex != null
		_ref_sprite.modulate = Color(0.56, 0.56, 0.56, 1.0)
	else:
		_ref_sprite.visible = false

	var clip_pins: Dictionary = _pins_data.get(clip_name, {})
	var fkey: String = str(cur_frame)
	# En mode Movie Maker --track=raw, on n'injecte jamais de pins ; en mode éditeur interactif, les pins souris s'affichent immédiatement !
	var show_pin: bool = (not (_mode_movie and track_kind == "raw")) and clip_pins.has(fkey)
	_rig.is_pinned_frame = show_pin
	if show_pin and clip_pins[fkey] is Dictionary:
		_rig.from_dict(clip_pins[fkey])
	elif cur_frame < frames.size() and frames[cur_frame] is Dictionary:
		_rig.from_dict(frames[cur_frame])

	_rig.onion_prev = frames[cur_frame - 1] if (cur_frame > 0 and cur_frame - 1 < frames.size()) else {}
	_rig.onion_next = frames[cur_frame + 1] if (cur_frame + 1 < frames.size()) else {}
	_rig.queue_redraw()
	_update_camera()
	_update_hud()


func _update_camera() -> void:
	if _cam == null:
		return
	if _mode_movie or not focus_zoom:
		_cam.position = Vector2(640.0, 360.0)
		_cam.zoom = Vector2.ONE
	else:
		var ctr: Vector2 = _rig.head_c.lerp(_rig.p_hip, 0.45) + _pan_offset
		_cam.position = Vector2(clampf(ctr.x, 120.0, 1160.0), clampf(ctr.y, 90.0, 630.0))
		_cam.zoom = Vector2(2.5, 2.5)


func _update_hud() -> void:
	if _hud_label == null or not _hud_layer.visible:
		return
	var vnames := ["SUPERPOSÉ L/R", "ASTROLABE FIXE", "ORIGINAL FIXE"]
	var pin_tag: String = " [PIN]" if _rig.is_pinned_frame else ""
	var hold_tag: String = " [HOLD]" if _rig.is_hold_frame else ""
	var zoom_tag: String = " [ZOOM 2.5x]" if focus_zoom else ""
	var ed_tag: String = "EDIT:ON" if edit_mode else "EDIT:OFF"
	var clip_pins: Dictionary = _pins_data.get(clip_name, {})
	var mins: int = int(_session_elapsed_s) / 60
	var secs: int = int(_session_elapsed_s) % 60
	_hud_label.text = "[%s | %s] f=%03d/119%s%s%s | Chrono %02d:%02d (T:0) | Pins:%d | %s | F:Zoom · ,/.:Pas · Glisser/X/Z:Pin · Suppr:Annul · S:0.25x · C:Clip" % [
		clip_name.to_upper(), vnames[viz_mode], cur_frame, pin_tag, hold_tag, zoom_tag, mins, secs, clip_pins.size(), ed_tag
	]


func _pin_current_frame() -> void:
	var cp: Dictionary = _pins_data.get(clip_name, {})
	cp[str(cur_frame)] = _rig.to_dict()
	_pins_data[clip_name] = cp
	_save_pins()
	_rig.is_pinned_frame = true
	_update_hud()


func _unpin_current_frame() -> void:
	var cp: Dictionary = _pins_data.get(clip_name, {})
	if cp.erase(str(cur_frame)):
		_pins_data[clip_name] = cp
		_save_pins()
		_apply_frame(cur_frame)


func _process(delta: float) -> void:
	if _mode_movie:
		if _movie_frame >= _movie_frames_total:
			print("TEST1_MOVIE_DONE clip=%s track=%s viz=%d frames=%d" % [clip_name, track_kind, viz_mode, _movie_frame])
			get_tree().quit(0)
			return
		_apply_frame(_movie_frame)
		_movie_frame += 1
		return

	var prev_sec: int = int(_session_elapsed_s)
	_session_elapsed_s += delta
	if int(_session_elapsed_s) != prev_sec:
		_update_hud()

	if is_playing:
		var rate: float = 6.0 if slow_mo else FPS
		_play_accum += delta * rate
		if _play_accum >= 1.0:
			var adv: int = int(floor(_play_accum))
			_play_accum -= float(adv)
			_apply_frame((cur_frame + adv) % maxi(1, _get_clip_frames().size()))


func _unhandled_input(event: InputEvent) -> void:
	if _mode_movie:
		return
	if event is InputEventKey and event.pressed:
		var kc: int = event.keycode
		if kc == KEY_SPACE:
			is_playing = not is_playing
		elif kc == KEY_COMMA or kc == KEY_LEFT:
			is_playing = false
			_apply_frame(cur_frame - 1)
		elif kc == KEY_PERIOD or kc == KEY_RIGHT:
			is_playing = false
			_apply_frame(cur_frame + 1)
		elif kc == KEY_E:
			edit_mode = not edit_mode
			_update_hud()
		elif kc == KEY_F:
			focus_zoom = not focus_zoom
			_pan_offset = Vector2.ZERO
			_update_camera()
			_update_hud()
		elif kc == KEY_S:
			slow_mo = not slow_mo
			_update_hud()
		elif kc == KEY_O:
			_rig.show_onion = not _rig.show_onion
			_rig.queue_redraw()
		elif kc == KEY_1:
			viz_mode = FixedCurvedRig.VizMode.SUPERPOSED_LR
			_apply_frame(cur_frame)
		elif kc == KEY_2:
			viz_mode = FixedCurvedRig.VizMode.ASTROLABE_FIXED
			_apply_frame(cur_frame)
		elif kc == KEY_3:
			viz_mode = FixedCurvedRig.VizMode.ORIGINAL_FIXED
			_apply_frame(cur_frame)
		elif kc == KEY_C:
			var ci: int = CLIP_ORDER.find(clip_name)
			clip_name = CLIP_ORDER[(ci + 1) % CLIP_ORDER.size()]
			_load_data()
			_apply_frame(0)
		elif kc == KEY_T:
			_session_elapsed_s = 0.0
			_update_hud()
		elif kc == KEY_R:
			track_kind = "raw" if track_kind == "pinned" else "pinned"
			_load_data()
			_apply_frame(cur_frame)
		elif kc == KEY_X and edit_mode:
			_rig.swap_arms_lr()
			_pin_current_frame()
		elif kc == KEY_Z and edit_mode:
			_rig.swap_legs_lr()
			_pin_current_frame()
		elif kc == KEY_P and edit_mode:
			_pin_current_frame()
		elif (kc == KEY_BACKSPACE or kc == KEY_DELETE) and edit_mode:
			_unpin_current_frame()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and focus_zoom:
			_panning = mb.pressed
		elif edit_mode and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var mpos: Vector2 = get_global_mouse_position()
				var best_i: int = -1
				var best_d: float = 18.0 / maxf(1.0, _cam.zoom.x)
				var hs: PackedVector2Array = _rig.get_handle_positions()
				for i in range(hs.size()):
					var d: float = hs[i].distance_to(mpos)
					if d < best_d:
						best_d = d
						best_i = i
				_dragging_idx = best_i
				_drag_moved = false
				_rig.selected_handle = best_i
				_rig.queue_redraw()
			else:
				if _dragging_idx >= 0 and _drag_moved:
					_pin_current_frame()
				_dragging_idx = -1
				_drag_moved = false
		elif edit_mode and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_rig.head_rx += 1.0; _rig.head_ry += 1.0; _rig.queue_redraw()
			_pin_current_frame()
		elif edit_mode and mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_rig.head_rx = maxf(4.0, _rig.head_rx - 1.0); _rig.head_ry = maxf(4.0, _rig.head_ry - 1.0); _rig.queue_redraw()
			_pin_current_frame()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _panning and focus_zoom:
			_pan_offset -= mm.relative / maxf(1.0, _cam.zoom.x)
			_update_camera()
		elif edit_mode and _dragging_idx >= 0:
			_drag_moved = true
			_rig.set_handle_position(_dragging_idx, get_global_mouse_position())
