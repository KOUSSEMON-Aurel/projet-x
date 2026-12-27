extends Node2D

## Chef d'orchestre Cinéma — Animation vs. Math (Édition Entité Astrolabe, 14m02s = 842.0 s).
## Horloge 100 % déterministe, seek instantané, modes :
##   - Interactif temps réel (Espace = Play/Pause, ←/→ = ±5 s, 1..9 = Chapitres, H = HUD, F11 = Plein écran)
##   - --qa-sheets : capture déterministe des 36 plans clés dans /tmp/avm_qa_frames/
##   - Movie Maker (--write-movie / --render-movie) : rendu fixe 30 FPS de 0.0 -> 842.0 s (25 260 frames)

const FILM_DURATION := 842.0
const MOVIE_FPS := 24.0

const ACT_STARTS := [
	0.0, 24.0, 72.0, 122.0, 180.0,
	235.0, 310.0, 362.0, 438.0, 510.0,
	585.0, 668.0, 715.0, 752.0, 808.0,
]

const ACT_TITLES := [
	"I. L'Éveil, 1 = 1 & 1 + 1 = 2",
	"II. Chaîne Continue → 100 & Contraction",
	"III. Soustraction & Naissance de e^(iπ)",
	"IV. Multiplication ×, Division & 6 ÷ 0",
	"V. Puissances, Hypercube 4D & √(-1) = i",
	"VI. Premier Duel : Lance i, Épées & Arc 2/3",
	"VII. Le Point •, Axes & Cercle Unité",
	"VIII. Grille, θ/r = π, cos/sin & Hélice 3D",
	"IX. Série de Taylor, Bouclier & Arène r+10",
	"X. Forge = f(•), Armée & Essaim Σ",
	"XI. Le Titan d'Euler & Super-Rayons",
	"XII. Singularité Whiteout, Sphère & Fissures √(-n)",
	"XIII. Silence, Trêve & e x i t",
	"XIV. Retour du Cercle & Hypersphère e^π = Σ",
	"XV. Les Constantes, ℵ Aleph & The + End",
]

# Les 36 timestamps exacts de 04_AUDIO_SYNC_ET_QA_REFERENCE.md
const QA_TIMESTAMPS := [
	# Planche 1 (Actes 1-3)
	5.0, 12.0, 37.0, 62.0, 100.0, 112.0,
	# Planche 2 (Actes 4-6)
	150.0, 162.0, 187.0, 225.0, 250.0, 295.0,
	# Planche 3 (Actes 7-9)
	325.0, 340.0, 375.0, 400.0, 425.0, 455.0,
	# Planche 4 (Actes 10-11)
	487.0, 500.0, 512.0, 550.0, 600.0, 637.0,
	# Planche 5 (Actes 12-13)
	662.0, 675.0, 687.0, 700.0, 712.0, 732.0,
	# Planche 6 (Actes 14-15)
	750.0, 762.0, 775.0, 787.0, 812.0, 828.0,
]

var director_time: float = 0.0
var is_playing: bool = true
var hud_visible: bool = true

var _mode_qa: bool = false
var _mode_movie: bool = false
var _qa_out_dir: String = "/tmp/avm_qa_frames"
var _qa_idx: int = 0
var _qa_wait_frames: int = 0
var _movie_frame: int = 0
var _movie_start_sec: float = 0.0
var _movie_end_sec: float = FILM_DURATION
var _movie_target_frames: int = 0
var _cli_skin_mode: int = AstrolabeCinemaActor.SkinMode.ASTROLABE_THICK

var _backdrop: VoidBackdrop = null
var _tone_sprite: Sprite2D = null
var _camera: CinemaCamera = null
var _circle: UnitCircleRig = null
var _back_canvas: Node2D = null
var _front_canvas: Node2D = null
var _hero: AstrolabeCinemaActor = null
var _euler: EulerLivingActor = null
var _titan: EulerTitanRig = null
var _constants: Array[EulerLivingActor] = []
var _audio: CinemaAudioSync = null

var _vector_stage := CinemaVectorStage.new()
var _physics := CinemaPhysicsWorld.new()
var _using_full_stage: bool = false

var _hud_layer: CanvasLayer = null
var _hud_panel: Control = null
var _hud_label: Label = null
var _hud_bar_fill: ColorRect = null

var _g1: Acts01To05Foundations = Acts01To05Foundations.new()
var _g2: Acts06To09CircleTaylor = Acts06To09CircleTaylor.new()
var _g3: Acts10To12TitanWhiteout = Acts10To12TitanWhiteout.new()
var _g4: Acts13To15Reconciliation = Acts13To15Reconciliation.new()
var _active_group: ActBase = null
var _ctx: Dictionary = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	MathGlyphEngine.ensure_fonts()
	_parse_cli_modes()
	_build_stage()
	_build_hud()

	_ctx = {
		"backdrop": _backdrop,
		"camera": _camera,
		"circle": _circle,
		"hero": _hero,
		"euler": _euler,
		"titan": _titan,
		"constants": _constants,
	}

	if _mode_qa:
		hud_visible = false
		_hud_layer.visible = false
		_audio.set_audio_enabled(false)
		DirAccess.make_dir_recursive_absolute(_qa_out_dir)
		_qa_idx = 0
		_qa_wait_frames = 3
		seek_to(float(QA_TIMESTAMPS[0]))
	elif _mode_movie:
		hud_visible = false
		_hud_layer.visible = false
		_audio.set_audio_enabled(false)
		_movie_frame = 0
		_movie_target_frames = maxi(1, int(round((_movie_end_sec - _movie_start_sec) * MOVIE_FPS)))
		seek_to(_movie_start_sec)
	else:
		seek_to(director_time)
		_audio.sync_to(director_time, true, true)


func _parse_cli_modes() -> void:
	var all_args: PackedStringArray = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for i in range(all_args.size()):
		var a: String = str(all_args[i])
		if a == "--qa-sheets":
			_mode_qa = true
		elif a == "--render-movie" or a == "--write-movie":
			_mode_movie = true
		elif a.begins_with("--qa-dir="):
			_qa_out_dir = a.substr("--qa-dir=".length())
		elif a.begins_with("--seek="):
			director_time = clampf(float(a.substr("--seek=".length())), 0.0, FILM_DURATION)
		elif a.begins_with("--start-sec="):
			_movie_start_sec = clampf(float(a.substr("--start-sec=".length())), 0.0, FILM_DURATION)
		elif a.begins_with("--end-sec="):
			_movie_end_sec = clampf(float(a.substr("--end-sec=".length())), 0.0, FILM_DURATION)
		elif a == "--skin=original":
			_cli_skin_mode = AstrolabeCinemaActor.SkinMode.ORIGINAL_STICK
		elif a == "--skin=astrolabe":
			_cli_skin_mode = AstrolabeCinemaActor.SkinMode.ASTROLABE_THICK
	if OS.has_feature("movie"):
		_mode_movie = true


func _build_stage() -> void:
	# 1. Fond écran pur (#000000 + horizon gris doux ou Whiteout)
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "BackdropLayer"
	bg_layer.layer = -10
	add_child(bg_layer)

	_backdrop = VoidBackdrop.new()
	_backdrop.name = "VoidBackdrop"
	bg_layer.add_child(_backdrop)

	# 1b. Champ de luminance 80x45 bilinéaire GPU (mode vérité terrain 24 FPS complet)
	_tone_sprite = Sprite2D.new()
	_tone_sprite.name = "StageToneSprite"
	_tone_sprite.z_index = -5
	_tone_sprite.centered = false
	_tone_sprite.position = Vector2.ZERO
	_tone_sprite.scale = Vector2(16.0, 16.0)
	_tone_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tone_sprite.visible = false
	var tone_sh: Shader = load("res://cinema_avm/stage_tone_field.gdshader") as Shader
	if tone_sh != null:
		var tone_mat := ShaderMaterial.new()
		tone_mat.shader = tone_sh
		_tone_sprite.material = tone_mat
	add_child(_tone_sprite)

	# 2. Scène monde
	_circle = UnitCircleRig.new()
	_circle.name = "UnitCircleRig"
	_circle.z_index = 0
	add_child(_circle)

	_back_canvas = Node2D.new()
	_back_canvas.name = "StageBackCanvas"
	_back_canvas.z_index = 5
	_back_canvas.draw.connect(_on_draw_back)
	add_child(_back_canvas)

	_titan = EulerTitanRig.new()
	_titan.name = "EulerTitanRig"
	_titan.z_index = 8
	add_child(_titan)

	_euler = EulerLivingActor.new()
	_euler.name = "EulerLivingActor"
	_euler.z_index = 12
	add_child(_euler)

	for ci in range(3):
		var c_act := EulerLivingActor.new()
		c_act.name = "ConstantActor_%d" % ci
		c_act.z_index = 12
		c_act.visible = false
		add_child(c_act)
		_constants.append(c_act)

	_hero = AstrolabeCinemaActor.new()
	_hero.name = "AstrolabeCinemaActor"
	_hero.skin_mode = _cli_skin_mode
	_hero.z_index = 15
	add_child(_hero)

	_front_canvas = Node2D.new()
	_front_canvas.name = "StageFrontCanvas"
	_front_canvas.z_index = 20
	_front_canvas.draw.connect(_on_draw_front)
	add_child(_front_canvas)

	_camera = CinemaCamera.new()
	_camera.name = "CinemaCamera"
	add_child(_camera)

	_audio = CinemaAudioSync.new()
	_audio.name = "CinemaAudioSync"
	add_child(_audio)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "PlayerHudLayer"
	_hud_layer.layer = 10
	add_child(_hud_layer)

	_hud_panel = Control.new()
	_hud_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hud_panel.offset_top = -44.0
	_hud_panel.offset_bottom = 0.0
	_hud_layer.add_child(_hud_panel)

	var bg_rect := ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = Color(0.02, 0.024, 0.035, 0.72)
	_hud_panel.add_child(bg_rect)

	var track := ColorRect.new()
	track.position = Vector2(18.0, 6.0)
	track.size = Vector2(1244.0, 4.0)
	track.color = Color(1.0, 1.0, 1.0, 0.22)
	_hud_panel.add_child(track)

	_hud_bar_fill = ColorRect.new()
	_hud_bar_fill.position = Vector2(18.0, 6.0)
	_hud_bar_fill.size = Vector2(0.0, 4.0)
	_hud_bar_fill.color = Color(0.949, 0.824, 0.608, 0.95)
	_hud_panel.add_child(_hud_bar_fill)

	_hud_label = Label.new()
	_hud_label.position = Vector2(18.0, 15.0)
	_hud_label.size = Vector2(1244.0, 24.0)
	_hud_label.add_theme_font_size_override("font_size", 14)
	_hud_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98, 0.90))
	_hud_panel.add_child(_hud_label)


func _get_act_index(t: float) -> int:
	var idx: int = 0
	for i in range(ACT_STARTS.size()):
		if t >= float(ACT_STARTS[i]):
			idx = i
	return idx


func seek_to(t_sec: float) -> void:
	director_time = clampf(t_sec, 0.0, FILM_DURATION)
	_using_full_stage = CinemaVectorStage.has_frame_for_time(director_time)
	if _using_full_stage:
		_backdrop.visible = false
		_circle.visible = false
		_euler.visible = false
		_titan.visible = false
		for c_node in _constants:
			c_node.visible = false
		_hero.position = Vector2.ZERO
		_hero.rotation = 0.0
		_hero.scale = Vector2.ONE
		_hero.evaluate_mocap(director_time)
		_vector_stage.update_for_time(director_time, _tone_sprite)
		_physics.evaluate(director_time, _hero.get_all_tips_screen(), _hero.horizon_y)
		_camera.set_screen_shake(0.0)
		_camera.apply_immediate(director_time)
		_back_canvas.queue_redraw()
		_front_canvas.queue_redraw()
		_update_hud()
		return

	_backdrop.visible = true
	if _tone_sprite != null:
		_tone_sprite.visible = false
	if director_time < 235.0:
		_active_group = _g1
	elif director_time < 510.0:
		_active_group = _g2
	elif director_time < 715.0:
		_active_group = _g3
	else:
		_active_group = _g4

	_active_group.evaluate(director_time, _ctx)
	_camera.apply_immediate(director_time)
	_backdrop.queue_redraw()
	_back_canvas.queue_redraw()
	_front_canvas.queue_redraw()
	_update_hud()


func _update_hud() -> void:
	if _hud_layer == null or not _hud_layer.visible:
		return
	var act_i: int = _get_act_index(director_time)
	var m: int = int(director_time) / 60
	var s: int = int(director_time) % 60
	var state_str: String = "PLAY" if is_playing else "PAUSE"
	var skin_str: String = "ORIGINAL 1:1" if (_hero != null and _hero.skin_mode == AstrolabeCinemaActor.SkinMode.ORIGINAL_STICK) else "ASTROLABE"
	_hud_label.text = "[%s | %s]  %02d:%02d / 14:02  —  %s    |    Espace: Pause · ←/→: ±5s · T: Skin · 1..9: Actes · H: HUD" % [
		state_str, skin_str, m, s, str(ACT_TITLES[act_i])
	]
	_hud_bar_fill.size.x = 1244.0 * clampf(director_time / FILM_DURATION, 0.0, 1.0)


func _on_draw_back() -> void:
	if _using_full_stage:
		_vector_stage.draw_to(_back_canvas)
		return
	if _active_group != null:
		_active_group.draw_back(_back_canvas, director_time, _ctx)


func _on_draw_front() -> void:
	if _using_full_stage:
		if _hero != null and _hero.skin_mode == AstrolabeCinemaActor.SkinMode.ASTROLABE_THICK and _hero.ink_invert < 0.5:
			_physics.draw_contact_physics(_front_canvas, Color(0.949, 0.824, 0.608, 1.0))
		return
	if _active_group != null:
		_active_group.draw_front(_front_canvas, director_time, _ctx)


func _process(delta: float) -> void:
	if _mode_qa:
		_step_qa_capture()
		return

	if _mode_movie:
		if _movie_frame >= _movie_target_frames:
			get_tree().quit(0)
			return
		var t_frame: float = _movie_start_sec + float(_movie_frame) / MOVIE_FPS
		seek_to(minf(t_frame, FILM_DURATION))
		_movie_frame += 1
		if _movie_frame >= _movie_target_frames:
			print("AVM_MOVIE_RENDER_DONE frames=%d start=%.2f end=%.2f" % [_movie_frame, _movie_start_sec, _movie_end_sec])
			get_tree().quit(0)
		return

	if is_playing:
		var used_audio_clock: bool = false
		if _audio != null and _audio.has_method("get_accurate_playback_time"):
			var p: Variant = _audio.get("_player")
			if p is AudioStreamPlayer and (p as AudioStreamPlayer).playing and not (p as AudioStreamPlayer).stream_paused:
				var audio_t: float = float(_audio.call("get_accurate_playback_time"))
				if audio_t >= 0.0:
					if audio_t > director_time:
						director_time = minf(audio_t, FILM_DURATION)
					used_audio_clock = true
		if not used_audio_clock:
			director_time += minf(delta, 0.05)
		if director_time >= FILM_DURATION:
			director_time = FILM_DURATION
			is_playing = false
		seek_to(director_time)
		_audio.sync_to(director_time, is_playing, false)


func _step_qa_capture() -> void:
	if _qa_idx >= QA_TIMESTAMPS.size():
		print("AVM_QA_FRAMES_DONE count=%d dir=%s" % [QA_TIMESTAMPS.size(), _qa_out_dir])
		get_tree().quit(0)
		return
	if _qa_wait_frames > 0:
		_qa_wait_frames -= 1
		return
	var img: Image = get_viewport().get_texture().get_image()
	var out_path: String = "%s/qa_%02d.png" % [_qa_out_dir, _qa_idx]
	img.save_png(out_path)
	_qa_idx += 1
	if _qa_idx < QA_TIMESTAMPS.size():
		seek_to(float(QA_TIMESTAMPS[_qa_idx]))
		_qa_wait_frames = 2
	else:
		print("AVM_QA_FRAMES_DONE count=%d dir=%s" % [QA_TIMESTAMPS.size(), _qa_out_dir])
		get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if _mode_qa or _mode_movie:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.keycode
		if kc == KEY_SPACE:
			is_playing = not is_playing
			_audio.sync_to(director_time, is_playing, true)
			_update_hud()
		elif kc == KEY_RIGHT:
			seek_to(director_time + 5.0)
			_audio.sync_to(director_time, is_playing, true)
		elif kc == KEY_LEFT:
			seek_to(director_time - 5.0)
			_audio.sync_to(director_time, is_playing, true)
		elif kc == KEY_H:
			hud_visible = not hud_visible
			_hud_layer.visible = hud_visible
		elif kc == KEY_T:
			if _hero != null:
				_hero.skin_mode = AstrolabeCinemaActor.SkinMode.ORIGINAL_STICK if _hero.skin_mode == AstrolabeCinemaActor.SkinMode.ASTROLABE_THICK else AstrolabeCinemaActor.SkinMode.ASTROLABE_THICK
				_hero.queue_redraw()
				_front_canvas.queue_redraw()
				_update_hud()
		elif kc == KEY_F11:
			var cur_mode: int = DisplayServer.window_get_mode()
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if cur_mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif kc == KEY_R:
			seek_to(0.0)
			is_playing = true
			_audio.sync_to(0.0, true, true)
		elif kc >= KEY_1 and kc <= KEY_9:
			var jump_map := [0.0, 24.0, 72.0, 122.0, 180.0, 310.0, 438.0, 585.0, 715.0]
			seek_to(float(jump_map[kc - KEY_1]))
			_audio.sync_to(director_time, is_playing, true)
		elif kc == KEY_0:
			seek_to(752.0)
			_audio.sync_to(director_time, is_playing, true)
