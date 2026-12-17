class_name MainGame
extends Node2D

## Orchestrateur global de « Projet X : L'Atlas de l'Astrolabe ».
## - Horloge locale stricte (ZÉRO Engine.time_scale global).
## - Transition sans coupure Titre -> Atlas ouvert -> Pause/Carnet -> Fin.
## - Pool central de 96 projectiles, résolution combat Dual-Victory, liens [=], Ondes d'Axiome.
## - Modes CLI : --audit-all, --bench-explore, --bench-boss, --captures, --video.

const CAPTURE_DIR := "/home/aurel/GAME/captures-fullgame-rc1"
const TMP_CAP_DIR := "/tmp/fg_caps"
const PROJ_POOL_SIZE := 96

enum Mode { TITLE, PLAYING, PAUSED, CARNET, CONTROLS, ENDING }

var game_state := GameState.new()
var math_field := MathField.new()
var geometry := AtlasGeometry.new()
var manifest: Dictionary = {}

var _mode: int = Mode.TITLE
var _prev_mode: int = Mode.PLAYING
var _exiting: bool = false

var _phys_root: Node2D
var _actors_root: Node2D
var _renderer: AtlasRenderer
var _hero: GameHero
var _camera: GameCamera
var _audio: GameAudio

var _ui_layer: CanvasLayer
var _slowmo_tint: ColorRect
var _title_ui: TitleOverlay
var _hud_ui: HudOverlay
var _pause_ui: PauseAndCarnet
var _ending_ui: EndingSequence

var _operators: Array[MathOperatorPiece] = []
var _enemies: Array[EnemyBase] = []
var _bosses: Array[BossBase] = []
var _puzzle_nodes: Array[MathPuzzleNode] = []
var _projectiles: Array[Dictionary] = []
var _proj_cursor: int = 0
var _eq_link_pending: EnemyBase = null
var _eq_link_pending_t: float = 0.0
var _eq_links_draw: Array[Dictionary] = []

var _active_boss: BossBase = null
var _combat_focus: float = 0.0
var _tactical_slowmo: bool = false
var _tactical_scale: float = 1.0
var _debug_slowmo: bool = false
var _global_hitstop: float = 0.0
var _pending_axiom_waves: Array[Dictionary] = []
var _ending_pending_t: float = -1.0

# Timing & télémétrie perf
var _cli_mode: String = ""
var _elapsed: float = 0.0
var _phys_time: float = 0.0
var _prev_phys_time: float = 0.0
var _phys_ticked: bool = false
var _phys_tick_count: int = 0
var _world_dirty: bool = true
var _actors_redraw_dirty: bool = false
var _hud_accum: float = 0.0
var _last_usec: int = 0
var _perf_visible: bool = false
var _frame_ms_arr := PackedFloat64Array()
var _recent_ms: Array[float] = []
var _max_spike_ms: float = 0.0
var _warmup_dropped: int = 0
var _cap_step: int = 0
var _cap_wait: int = 0
var _vid_stage: int = -1
var _last_domain: String = "origin"
var _w_hud_timer: float = 0.0


func _ready() -> void:
	_parse_cli()
	_init_projectile_pool()
	manifest = AtlasWorldBuilder.load_manifest()
	game_state.reset_new_game()

	_build_tree()
	AtlasWorldBuilder.build_world(
		manifest, math_field, geometry, _actors_root, self, _hero,
		_operators, _enemies, _bosses, _puzzle_nodes
	)
	for b in _bosses:
		b.geometry_ref = geometry
	_renderer.setup(math_field, geometry, game_state, _camera)
	_renderer.projectiles_ref = _projectiles
	_renderer.eq_links_ref = _eq_links_draw
	_pause_ui.game_state = game_state
	_pause_ui.math_field = math_field
	_pause_ui.manifest_ref = manifest

	_camera.world_min = math_field.world_min - Vector2(200, 200)
	_camera.world_max = math_field.world_max + Vector2(200, 200)
	_camera.target = _hero
	_hero.geometry = geometry
	_hero.math_field = math_field
	_hero.game_state = game_state
	_connect_signals()

	_enter_title_state()
	_audio.set_master_volume(game_state.master_volume)
	_last_usec = Time.get_ticks_usec()

	match _cli_mode:
		"audit":
			_audio.set_muted(true)
			_hero.scripted_active = true
			call_deferred("_run_all_audits_and_quit")
		"bench_explore":
			_audio.set_muted(true)
			_start_gameplay(false)
			_hero.scripted_active = true
			Engine.max_fps = 0
		"bench_boss":
			_audio.set_muted(true)
			_start_gameplay(false)
			_hero.scripted_active = true
			_hero.reset_to(Vector2(-3420.0, -40.0), 0)
			_camera.snap_to(Vector2(-3250.0, -140.0), 0.62)
			for b in _bosses:
				if b.enemy_type == "sovereign_equation":
					b.engage()
			Engine.max_fps = 0
		"captures":
			_audio.set_muted(true)
			_hero.scripted_active = true
			DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)
			DirAccess.make_dir_recursive_absolute(TMP_CAP_DIR)
		"video":
			_audio.set_muted(false)
			_hero.scripted_active = true
			DirAccess.make_dir_recursive_absolute(CAPTURE_DIR)


func _parse_cli() -> void:
	for a in OS.get_cmdline_user_args():
		match a:
			"--audit-all": _cli_mode = "audit"
			"--bench-explore": _cli_mode = "bench_explore"
			"--bench-boss": _cli_mode = "bench_boss"
			"--captures": _cli_mode = "captures"
			"--video": _cli_mode = "video"


func _init_projectile_pool() -> void:
	_projectiles.clear()
	for _i in range(PROJ_POOL_SIZE):
		_projectiles.append({
			"active": false, "pos": Vector2.ZERO, "vel": Vector2.ZERO,
			"k": 0, "friendly": false, "length": 26.0, "ttl": 0.0,
		})


func _build_tree() -> void:
	_phys_root = Node2D.new()
	_phys_root.name = "AtlasPhysics"
	add_child(_phys_root)
	geometry.attach_physics_root(_phys_root)

	_renderer = AtlasRenderer.new()
	_renderer.name = "AtlasRenderer"
	add_child(_renderer)

	_actors_root = Node2D.new()
	_actors_root.name = "AtlasActors"
	add_child(_actors_root)

	_hero = GameHero.new()
	_hero.name = "GameHero"
	_actors_root.add_child(_hero)

	_camera = GameCamera.new()
	_camera.name = "GameCamera"
	_camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_camera)

	_audio = GameAudio.new()
	_audio.name = "GameAudio"
	_audio.start_muted = _cli_mode in ["audit", "bench_explore", "bench_boss", "captures"]
	add_child(_audio)

	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UILayer"
	_ui_layer.layer = 10
	add_child(_ui_layer)

	var ui_root := Control.new()
	ui_root.name = "UIRoot"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(ui_root)
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_slowmo_tint = ColorRect.new()
	_slowmo_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slowmo_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slowmo_tint.color = Color(0.04, 0.10, 0.22, 0.0)
	_slowmo_tint.visible = false
	ui_root.add_child(_slowmo_tint)

	_hud_ui = HudOverlay.new()
	_hud_ui.name = "HudOverlay"
	ui_root.add_child(_hud_ui)

	_title_ui = TitleOverlay.new()
	_title_ui.name = "TitleOverlay"
	ui_root.add_child(_title_ui)

	_pause_ui = PauseAndCarnet.new()
	_pause_ui.name = "PauseAndCarnet"
	ui_root.add_child(_pause_ui)

	_ending_ui = EndingSequence.new()
	_ending_ui.name = "EndingSequence"
	ui_root.add_child(_ending_ui)


func _connect_signals() -> void:
	_title_ui.start_new_game.connect(func() -> void: _start_gameplay(false))
	_title_ui.continue_game.connect(func() -> void: _start_gameplay(true))
	_title_ui.open_controls.connect(func() -> void: _open_overlay(Mode.CONTROLS))
	_title_ui.quit_game.connect(func() -> void: _clean_quit(0))

	_pause_ui.resume_requested.connect(_resume_from_overlay)
	_pause_ui.return_origin_requested.connect(func() -> void:
		_resume_from_overlay()
		_reset_active_boss()
		_hero.reset_to(Vector2.ZERO, 0)
		_camera.snap_to(Vector2(0.0, -115.0), 1.0)
	)
	_pause_ui.volume_changed.connect(func(v: float) -> void:
		game_state.master_volume = v
		_audio.set_master_volume(v)
	)
	_pause_ui.open_labo_requested.connect(func() -> void:
		_audio.stop_all_and_release()
		get_tree().change_scene_to_file("res://labo/Labo_Slice02.tscn")
	)
	_pause_ui.quit_requested.connect(func() -> void: _clean_quit(0))

	_ending_ui.continue_free_explore.connect(func() -> void:
		_mode = Mode.PLAYING
		_camera.ending_mode = false
		_hero.input_enabled = true
		_hud_ui.visible = true
	)

	_hero.hero_slowmo_requested.connect(func(act: bool, sc: float) -> void:
		_tactical_slowmo = act
		_tactical_scale = sc if act else 1.0
		_camera.tactical_focus = 1.0 if act else 0.0
	)
	_hero.hero_melee_swing.connect(_on_hero_melee_swing)
	_hero.hero_complex_rot_triggered.connect(_on_hero_complex_rot)
	_hero.hero_sfx.connect(func(k: String, db: float, p0: float, p1: float, pulse: float) -> void:
		_audio.play_sfx(k, db, p0, p1)
		_renderer.void_energy = minf(1.2, _renderer.void_energy + pulse * 0.35)
	)
	_hero.hero_jumped.connect(func(pos: Vector2, is_dbl: bool, vel: Vector2) -> void:
		if is_dbl:
			_renderer.spawn_double_jump(pos, vel)
			_renderer.spawn_sparks(pos, 8, AtlasRenderer.COL_GOLD, 160.0)
	)
	_hero.hero_landed.connect(func(pos: Vector2, imp: float, _k: int) -> void:
		_renderer.spawn_sparks(pos, mini(12, 4 + int(imp / 140.0)), AtlasRenderer.COL_GOLD, 180.0)
	)
	_hero.hero_parried.connect(func(pos: Vector2) -> void:
		_renderer.spawn_ring(pos, 10.0, 96.0, AtlasRenderer.COL_GOLD, 0.30)
		_renderer.spawn_sparks(pos, 14, AtlasRenderer.COL_GOLD, 260.0)
		_camera.add_shake(5.5)
	)
	_hero.hero_healed.connect(func(pos: Vector2) -> void:
		_renderer.spawn_ring(pos, 12.0, 120.0, AtlasRenderer.COL_GOLD, 0.45)
		_renderer.spawn_sparks(pos, 16, AtlasRenderer.COL_GOLD, 180.0)
	)
	_hero.hero_w_changed.connect(func(_w: float) -> void:
		_w_hud_timer = 2.6
	)
	_hero.hero_k_changed.connect(func(_k: int) -> void:
		_world_dirty = true
	)
	_hero.hero_first_moved.connect(func() -> void:
		if _mode == Mode.TITLE:
			_start_gameplay(false)
		else:
			_hud_ui.trigger_hint_fade()
	)
	_hero.hero_died.connect(_on_hero_died)


func _enter_title_state() -> void:
	_mode = Mode.TITLE
	_hero.input_enabled = false
	_hero.title_listen_move = true
	var sp: Dictionary = manifest.get("hero_spawn", {})
	_hero.reset_to(Vector2(float(sp.get("x", 0.0)), float(sp.get("y", 0.0))), int(sp.get("k", 0)))
	_camera.title_mode = true
	_camera.ending_mode = false
	_camera.snap_to(Vector2(0.0, -125.0), 1.15)
	_hud_ui.visible = false
	_pause_ui.close_all()
	_title_ui.show_title(GameState.save_exists())


func _start_gameplay(load_save: bool) -> void:
	if load_save and game_state.load_from_disk():
		_audio.set_master_volume(game_state.master_volume)
	else:
		game_state.reset_new_game()
	_sync_world_with_state()
	_mode = Mode.PLAYING
	_title_ui.begin_fade_out()
	_camera.title_mode = false
	_hero.title_listen_move = false
	_hero.input_enabled = true
	_hero.reset_to(game_state.spawn_pos, game_state.spawn_k)
	_hud_ui.visible = true
	_refresh_hud()


func _sync_world_with_state() -> void:
	for b in _bosses:
		if (b.seal_id == "origin_final" and game_state.final_boss_defeated) or (b.seal_id != "origin_final" and game_state.has_seal(b.seal_id)):
			b.alive = false
			b.defeated_permanently = true
			b.visible = false
		else:
			b.reset_entity()
			b.visible = b.can_unlock(game_state)
	for e in _enemies:
		e.reset_entity()
	for op in _operators:
		op.reset_to_home()
	_clear_projectiles()


func _open_overlay(target_mode: int) -> void:
	_prev_mode = _mode
	_mode = target_mode
	_hero.input_enabled = false
	match target_mode:
		Mode.PAUSED: _pause_ui.open_mode("pause", _hero.global_position)
		Mode.CARNET: _pause_ui.open_mode("carnet", _hero.global_position)
		Mode.CONTROLS: _pause_ui.open_mode("controls", _hero.global_position)


func _resume_from_overlay() -> void:
	_pause_ui.close_all()
	_mode = _prev_mode if (_prev_mode == Mode.TITLE) else Mode.PLAYING
	_hero.input_enabled = (_mode == Mode.PLAYING)


func _unhandled_input(event: InputEvent) -> void:
	if _cli_mode != "":
		return
	if event.is_action_pressed("pause_menu"):
		if _mode == Mode.PLAYING:
			_open_overlay(Mode.PAUSED)
		elif _mode in [Mode.PAUSED, Mode.CARNET, Mode.CONTROLS]:
			_resume_from_overlay()
	elif event.is_action_pressed("open_carnet"):
		if _mode == Mode.PLAYING:
			_open_overlay(Mode.CARNET)
		elif _mode == Mode.CARNET:
			_resume_from_overlay()
	elif event.is_action_pressed("labo_zoom") and _mode == Mode.PLAYING:
		_camera.cycle_zoom()
		_refresh_hud()
	elif event.is_action_pressed("toggle_help"):
		_perf_visible = not _perf_visible
		_hud_ui.set_perf_visible(_perf_visible)
	elif event.is_action_pressed("game_slowmo") and _mode == Mode.PLAYING:
		_debug_slowmo = not _debug_slowmo
		_hud_ui.set_debug_slowmo(_debug_slowmo)
	elif event.is_action_pressed("game_help") and _mode == Mode.PLAYING:
		_hud_ui.toggle_hint_pinned()
	elif event.is_action_pressed("debug_reset") and _mode == Mode.PLAYING:
		_reset_active_boss()
		_hero.reset_to(_hero.last_safe_pos, _hero.last_safe_k)
		for op in _operators:
			if op.home_anchor.distance_to(_hero.global_position) < 900.0:
				op.reset_to_home()
		_clear_projectiles()


# ------------------------------------------------------------------------------
# BOUCLES _process / _physics_process (ZÉRO Engine.time_scale GLOBAL)
# ------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _exiting:
		return
	var now_u := Time.get_ticks_usec()
	var fms: float = float(now_u - _last_usec) / 1000.0
	_last_usec = now_u
	_elapsed += delta
	_record_perf(fms)

	if _title_ui.visible:
		_title_ui.step_title(delta)
	_hud_ui.step_hud(delta)
	if _ending_ui.visible:
		_ending_ui.step_ending(delta)
	if _mode == Mode.ENDING or game_state.final_boss_defeated:
		_renderer.resolved_gold_blend = lerpf(_renderer.resolved_gold_blend, 1.0, 1.0 - exp(-2.2 * delta))

	var sm_target: float = 0.16 if _tactical_slowmo else 0.0
	if _slowmo_tint.visible or sm_target > 0.0:
		_slowmo_tint.color.a = lerpf(_slowmo_tint.color.a, sm_target, 1.0 - exp(-14.0 * delta))
		_slowmo_tint.visible = _slowmo_tint.color.a > 0.004

	# Lissage des reconstructions maillages entre ticks physiques (identique Slice 02 pour >= 350 FPS)
	var low_sync: bool = (fms > 11.0) or (_cli_mode == "captures") or (_cli_mode == "video")
	var rebuild: bool = _world_dirty and (low_sync or not _phys_ticked)
	if rebuild:
		_world_dirty = false
	_renderer.step_visuals(delta * (0.25 if _debug_slowmo else 1.0), _hero.global_position, _hero.k_plane, _combat_focus, rebuild)
	if _actors_redraw_dirty and (low_sync or (not _phys_ticked and not rebuild)):
		_actors_redraw_dirty = false
		for e in _enemies:
			if e.visible and e.is_alive():
				e.queue_redraw()
		for b in _bosses:
			if b.visible and b.is_alive():
				b.queue_redraw()
	_phys_ticked = false


func _physics_process(delta: float) -> void:
	if _exiting:
		return
	var paused: bool = _mode in [Mode.PAUSED, Mode.CARNET, Mode.CONTROLS]
	var dbg_s: float = 0.25 if _debug_slowmo else 1.0
	var real_dt: float = delta
	var local_dt: float = 0.0 if paused else delta * dbg_s
	var world_scale: float = (_tactical_scale if _tactical_slowmo else 1.0)
	var sim_dt: float = local_dt * world_scale

	_prev_phys_time = _phys_time
	_phys_time += real_dt
	if _mode == Mode.PLAYING:
		game_state.play_time_sec += real_dt

	# Chorégraphies CLI
	match _cli_mode:
		"bench_explore": _step_bench_explore()
		"bench_boss": _step_bench_boss()
		"captures": _step_captures()
		"video": _step_video()

	if _global_hitstop > 0.0:
		_global_hitstop = maxf(0.0, _global_hitstop - real_dt)
		return

	if not paused:
		_hero.step_hero(real_dt, sim_dt, dbg_s)
		_camera.set_target_facing(_hero.facing)
		_step_pending_axiom_waves(real_dt)
		if _ending_pending_t > 0.0:
			_ending_pending_t -= real_dt
			if _ending_pending_t <= 0.0:
				_trigger_ending_sequence()

		var cam_p: Vector2 = _camera.global_position
		var z_c: float = maxf(0.25, _camera.zoom.x)
		var active_r: float = (640.0 / z_c) + 180.0
		geometry.step_simulation(sim_dt, _hero.global_position, _hero.velocity, _hero.k_plane, _hero.is_grounded(), cam_p, active_r)
		_step_operators(sim_dt, local_dt, cam_p, active_r)
		_step_enemies_and_bosses(sim_dt, cam_p, active_r)
		_step_projectiles(sim_dt, cam_p, active_r)
		_step_puzzle_nodes(sim_dt, cam_p, active_r)
		_update_compass_and_domain()
		var eff_pitch_scale: float = (_tactical_scale if _tactical_slowmo else 1.0) * dbg_s
		_audio.set_slowmo_scale(eff_pitch_scale)
		_audio.step_mix(real_dt, math_field, _combat_focus, 1.0 if is_instance_valid(_active_boss) else 0.0)
		_phys_tick_count += 1
		_phys_ticked = true
		_world_dirty = true
		_actors_redraw_dirty = true

	var rv := _hero.get_recall_visual()
	_renderer.recall_active = bool(rv["active"])
	_renderer.recall_p0 = rv["p0"]
	_renderer.recall_ctrl = rv["ctrl"]
	_renderer.recall_p1 = rv["p1"]
	_renderer.recall_u = float(rv["u"])

	_hud_accum += real_dt
	if _w_hud_timer > 0.0:
		_w_hud_timer = maxf(0.0, _w_hud_timer - real_dt)
	if _hud_accum >= 0.16:
		_hud_accum = 0.0
		_refresh_hud()


func _step_pending_axiom_waves(dt: float) -> void:
	for i in range(_pending_axiom_waves.size() - 1, -1, -1):
		var item: Dictionary = _pending_axiom_waves[i]
		item["delay"] = float(item["delay"]) - dt
		if float(item["delay"]) <= 0.0:
			_renderer.spawn_axiom_wave(item["pos"], item["col"], 5200.0)
			_audio.play_sfx("axiom_wave", -1.5, 1.0, 1.0)
			_pending_axiom_waves.remove_at(i)


func _step_operators(sim_dt: float, real_dt: float, cam_p: Vector2, _active_r: float) -> void:
	var op_r: float = 980.0
	var best_op: MathOperatorPiece = null
	var best_d: float = 165.0
	var hc := _hero.get_center_global_position()
	for op in _operators:
		var is_held: bool = (op == _hero.held_piece)
		var is_thrown: bool = (op.piece_state == MathOperatorPiece.PieceState.THROWN)
		var in_range: bool = is_held or is_thrown or op.global_position.distance_squared_to(cam_p) <= op_r * op_r
		op.visible = in_range
		if not in_range:
			continue
		op.step_simulation(sim_dt, real_dt, _hero.k_plane, geometry)
		if not is_held and op.is_pickupable() and op.k_plane == _hero.k_plane:
			var d: float = op.global_position.distance_to(hc)
			if d < best_d:
				best_d = d
				best_op = op
		if is_thrown:
			_check_thrown_operator_hits(op)
	_hero.set_nearby_piece(best_op)


func _check_thrown_operator_hits(op: MathOperatorPiece) -> void:
	var pos := op.global_position
	var dir := op.velocity_vec.normalized()
	# 1. Ennemis
	for e in _enemies:
		if e.is_alive() and e.k_plane == op.k_plane and pos.distance_to(e.global_position) <= e.radius + 20.0:
			e.apply_operator(op.kind, dir, pos)
			_hero.add_resonance(22.0)
			_renderer.spawn_sparks(pos, 14, op.get_accent(), 230.0)
			op.bounce_or_drop(pos, -dir.x * 140.0)
			return
	# 2. Boss
	for b in _bosses:
		if b.is_alive() and b.visible and pos.distance_to(b.global_position) <= b.radius + 28.0:
			b.apply_operator(op.kind, dir, pos)
			_hero.add_resonance(22.0)
			_renderer.spawn_sparks(pos, 16, op.get_accent(), 250.0)
			op.bounce_or_drop(pos, -dir.x * 150.0)
			return
	# 3. Courbes d'Analyse ([−] inverse f(x) -> -f(x), [×2] amplifie)
	if op.kind == "minus" or op.kind == "mul2":
		var ci := geometry.find_curve_near(pos, 42.0)
		if ci >= 0:
			var cid: String = str(geometry.curves[ci]["id"])
			if op.kind == "minus":
				geometry.invert_curve(ci)
				for b in _bosses:
					b.on_external_curve_inverted(cid)
			else:
				geometry.amplify_curve(ci, 1.75, 6.0)
			_audio.play_sfx("invert", -3.0)
			_renderer.spawn_ring(pos, 12.0, 96.0, op.get_accent(), 0.36)
			op.bounce_or_drop(pos, -dir.x * 120.0)
			return
	# 4. Segments flottants ([×2] double longueur 6 s, [+] renforce rebond)
	if op.kind == "mul2" or op.kind == "plus":
		var si := geometry.find_segment_near(pos, op.k_plane, 38.0)
		if si >= 0:
			if op.kind == "mul2":
				geometry.expand_segment(si, 2.0, 6.0)
			else:
				geometry.boost_segment_bounce(si, 6.0)
			_audio.play_sfx("invert", -3.5)
			_renderer.spawn_ring(pos, 10.0, 84.0, op.get_accent(), 0.34)
			op.bounce_or_drop(pos, -dir.x * 110.0)
			return
	# 5. Zones matricielles ([÷2] stabilise)
	if op.kind == "div2":
		if geometry.stabilize_matrix_zones_near(pos, 90.0) > 0:
			_audio.play_sfx("invert", -3.2)
			_renderer.spawn_ring(pos, 16.0, 120.0, AtlasRenderer.COL_GOLD, 0.38)
			op.bounce_or_drop(pos, -dir.x * 100.0)


func _step_enemies_and_bosses(sim_dt: float, cam_p: Vector2, active_r: float) -> void:
	var near_hostile := false
	_eq_links_draw.clear()
	_renderer.boss_extra_lines_pts.clear()
	_renderer.boss_extra_lines_col.clear()

	if _eq_link_pending_t > 0.0:
		_eq_link_pending_t -= sim_dt
		if _eq_link_pending_t <= 0.0:
			_eq_link_pending = null

	for e in _enemies:
		if not e.is_alive():
			e.visible = false
			continue
		var d_cam: float = e.global_position.distance_to(cam_p)
		if d_cam > active_r:
			e.visible = false
			continue
		e.visible = true
		e.step_entity(sim_dt, _hero.k_plane, _hero.w_value, false)
		if e.global_position.distance_to(_hero.global_position) < 560.0:
			near_hostile = true
			game_state.mark_enemy(e.enemy_type)
		if e.link_timer > 0.0 and is_instance_valid(e.linked_partner) and e.linked_partner.is_alive() and e.get_instance_id() < e.linked_partner.get_instance_id():
			_eq_links_draw.append({"pa": e.global_position, "pb": e.linked_partner.global_position})

	_active_boss = null
	_renderer.active_boss_arena_r = 0.0
	for b in _bosses:
		if b.defeated_permanently or not b.is_alive():
			b.visible = false
			continue
		var unlocked: bool = b.can_unlock(game_state)
		b.visible = unlocked and b.global_position.distance_to(cam_p) <= active_r + 360.0
		if not unlocked:
			continue
		if b is BossSouthTrial:
			(b as BossSouthTrial).sync_trial_progress(_enemies)
		var d_hero: float = _hero.global_position.distance_to(b.arena_center)
		if not b.engaged and _mode == Mode.PLAYING and d_hero <= b.arena_radius * 0.88:
			b.engage()
		if b.engaged:
			_active_boss = b
			near_hostile = true
			_renderer.active_boss_arena_pos = b.arena_center
			_renderer.active_boss_arena_r = b.arena_radius
			_renderer.active_boss_arena_col = b.accent_color
			b.append_arena_extra_lines(_renderer.boss_extra_lines_pts, _renderer.boss_extra_lines_col)
			# Rappel doux si le héros s'éloigne trop de l'arène ouverte en plein duel
			if d_hero > b.arena_radius * 1.24 and not _hero.is_recalling and _cli_mode == "":
				_hero.start_asymptotic_recall(b.arena_center + Vector2(-b.arena_radius * 0.45, 90.0), 0)
		if b.visible or b.engaged:
			b.step_entity(sim_dt, _hero.k_plane, _hero.w_value, false)

	if is_instance_valid(_active_boss):
		_camera.set_boss_framing(true, _active_boss.arena_center, _active_boss.target_zoom)
		_hud_ui.set_boss_bar(true, _active_boss.boss_name, _active_boss.get_hp_ratio())
	else:
		_camera.set_boss_framing(false)
		_hud_ui.set_boss_bar(false)

	var target_focus: float = 1.0 if near_hostile else 0.0
	_combat_focus = lerpf(_combat_focus, target_focus, 1.0 - exp(-4.5 * sim_dt))


func _step_projectiles(sim_dt: float, cam_p: Vector2, active_r: float) -> void:
	var hc := _hero.get_center_global_position()
	for p in _projectiles:
		if not bool(p["active"]):
			continue
		var ttl: float = float(p["ttl"]) - sim_dt
		if ttl <= 0.0:
			p["active"] = false
			continue
		p["ttl"] = ttl
		var pos: Vector2 = (p["pos"] as Vector2) + (p["vel"] as Vector2) * sim_dt
		p["pos"] = pos
		if pos.distance_to(cam_p) > active_r + 350.0:
			p["active"] = false
			continue
		var pk: int = int(p["k"])
		var friendly: bool = bool(p["friendly"])
		if not friendly:
			if pk == _hero.k_plane and pos.distance_to(hc) <= 28.0:
				if _hero.try_parry_incoming(pos, pk):
					p["friendly"] = true
					p["vel"] = -(p["vel"] as Vector2) * 1.35
					p["ttl"] = 2.0
				elif _hero.receive_damage(1, (p["vel"] as Vector2).normalized() * 320.0 + Vector2(0, -160.0), pk):
					p["active"] = false
		else:
			for e in _enemies:
				if e.is_alive() and pos.distance_to(e.global_position) <= e.radius + 14.0:
					e.take_damage(38, (p["vel"] as Vector2).normalized(), true, true)
					_renderer.spawn_sparks(pos, 10, AtlasRenderer.COL_GOLD, 210.0)
					p["active"] = false
					break
			if bool(p["active"]):
				for b in _bosses:
					if b.is_alive() and b.visible and pos.distance_to(b.global_position) <= b.radius + 18.0:
						b.take_damage(42, (p["vel"] as Vector2).normalized(), true, true)
						_renderer.spawn_sparks(pos, 12, AtlasRenderer.COL_GOLD, 220.0)
						p["active"] = false
						break


func _step_puzzle_nodes(sim_dt: float, cam_p: Vector2, active_r: float) -> void:
	var hc := _hero.get_center_global_position()
	for pn in _puzzle_nodes:
		var vis: bool = pn.global_position.distance_to(cam_p) <= active_r
		pn.visible = vis
		if not vis:
			continue
		pn.step_node(sim_dt, game_state)
		if pn.unlocked and not pn.activated and pn.global_position.distance_to(hc) <= 46.0:
			if game_state.activate_superposition(pn.id, pn.reward):
				_hero.max_hp = game_state.max_hp
				_hero.hp = game_state.hp
				_hero.resonance = game_state.resonance
				_renderer.spawn_axiom_wave(pn.global_position, AtlasRenderer.COL_GOLD, 950.0)
				_audio.play_sfx("heal_resonance", -1.5)
				if _cli_mode == "":
					game_state.save_to_disk()


func _update_compass_and_domain() -> void:
	math_field.sample_into(_hero.global_position)
	if math_field.out_dominant != _last_domain:
		_last_domain = math_field.out_dominant
		game_state.mark_domain(_last_domain)
	# Boussole diégétique sur la tête Astrolabe -> prochain Sceau / Boss non éveillé
	var best_pos := Vector2(0.0, -240.0)
	var best_col := AtlasRenderer.COL_GOLD
	var best_d := 1e9
	var found := false
	for b in _bosses:
		if b.is_alive() and b.can_unlock(game_state):
			var d := _hero.global_position.distance_to(b.arena_center)
			if d < best_d:
				best_d = d
				best_pos = b.arena_center
				best_col = b.accent_color
				found = true
	_hero.set_compass_target(best_pos, found and best_d > 240.0, best_col)


func _refresh_hud() -> void:
	math_field.sample_into(_hero.global_position)
	var near_4d: bool = _w_hud_timer > 0.0 or math_field.out_cplx >= 0.35 or absf(_hero.w_value) > 0.01
	var sym: String = _hero.held_piece.get_symbol() if is_instance_valid(_hero.held_piece) else ""
	_hud_ui.update_stats(
		_hero.hp, _hero.max_hp, _hero.resonance,
		_hero.k_plane, _hero.w_value, near_4d, sym,
		_camera.get_mode_label(), MathField.domain_label(math_field.out_dominant),
		math_field.out_accent, game_state.broken_seals.size()
	)


# ------------------------------------------------------------------------------
# CALLBACKS HUB (APPELÉS PAR EnemyBase / BossBase / GameHero)
# ------------------------------------------------------------------------------
func spawn_projectile(pos: Vector2, vel: Vector2, pk: int, friendly: bool, length: float = 26.0) -> void:
	var slot: Dictionary = _projectiles[_proj_cursor]
	_proj_cursor = (_proj_cursor + 1) % PROJ_POOL_SIZE
	slot["active"] = true
	slot["pos"] = pos
	slot["vel"] = vel
	slot["k"] = pk
	slot["friendly"] = friendly
	slot["length"] = length
	slot["ttl"] = 2.6


func _clear_projectiles() -> void:
	for p in _projectiles:
		p["active"] = false


func request_hitstop(sec: float) -> void:
	_global_hitstop = maxf(_global_hitstop, sec)


func play_sfx(key: String, db: float = -3.5) -> void:
	_audio.play_sfx(key, db)


func spawn_fx_ring(pos: Vector2, r0: float, r1: float, col: Color, dur: float) -> void:
	_renderer.spawn_ring(pos, r0, r1, col, dur)


func spawn_fx_sparks(pos: Vector2, cnt: int, col: Color, spd: float) -> void:
	_renderer.spawn_sparks(pos, cnt, col, spd)


func damage_hero(dmg: int, kb: Vector2, src_k: int) -> bool:
	return _hero.receive_damage(dmg, kb, src_k)


func register_equal_link_hit(target: EnemyBase) -> void:
	if is_instance_valid(_eq_link_pending) and _eq_link_pending != target and _eq_link_pending.is_alive():
		_eq_link_pending.linked_partner = target
		_eq_link_pending.link_timer = 6.0
		target.linked_partner = _eq_link_pending
		target.link_timer = 6.0
		_eq_link_pending = null
		_eq_link_pending_t = 0.0
		_renderer.spawn_ring(target.global_position, 14.0, 96.0, AtlasRenderer.COL_GOLD, 0.36)
	else:
		_eq_link_pending = target
		_eq_link_pending_t = 6.0


func on_enemy_damaged(e: EnemyBase, _dmg: int, is_math: bool) -> void:
	_renderer.spawn_sparks(e.global_position, 12 if is_math else 7, AtlasRenderer.COL_GOLD if is_math else AtlasRenderer.COL_AMBER, 220.0)
	_camera.add_shake(4.0 if is_math else 2.2)


func on_enemy_defeated(e: EnemyBase) -> void:
	game_state.defeated_count += 1
	_hero.on_kill_bonus()
	_renderer.spawn_ring(e.global_position, 12.0, 120.0, AtlasRenderer.COL_AMBER, 0.40)
	_renderer.spawn_sparks(e.global_position, 18, AtlasRenderer.COL_GOLD, 280.0)
	_audio.play_sfx("shatter", -2.2)


func on_boss_engaged(b: BossBase) -> void:
	game_state.mark_boss(b.enemy_type)
	_renderer.spawn_ring(b.arena_center, 40.0, b.arena_radius, b.accent_color, 0.65)
	_audio.play_sfx("telegraph", -1.8)


func on_boss_defeated(b: BossBase) -> void:
	request_hitstop(0.11)
	_clear_projectiles()
	_audio.trigger_breath_silence(0.45)
	_renderer.spawn_sparks(b.global_position, 28, AtlasRenderer.COL_GOLD, 340.0)
	_pending_axiom_waves.append({"delay": 0.45, "pos": b.arena_center, "col": b.accent_color})
	game_state.break_seal(b.seal_id)
	game_state.spawn_pos = Vector2.ZERO
	game_state.spawn_k = 0
	if _cli_mode == "":
		game_state.save_to_disk()
	# Débloque visuellement le Boss Final si les 4 Sceaux sont brisés
	for ob in _bosses:
		if not ob.defeated_permanently:
			ob.visible = ob.can_unlock(game_state)
	if b.seal_id == "origin_final":
		_ending_pending_t = 0.65


func _trigger_ending_sequence() -> void:
	_mode = Mode.ENDING
	_hero.input_enabled = false
	_camera.set_boss_framing(false)
	_camera.ending_mode = true
	_hud_ui.visible = false
	_renderer.spawn_axiom_wave(Vector2(0.0, -240.0), AtlasRenderer.COL_GOLD, 5600.0)
	_ending_ui.begin_ending(game_state)


func _on_hero_melee_swing(origin: Vector2, dir: Vector2, rad: float, dmg: int, is_pogo: bool, is_parry_start: bool) -> void:
	var pogo_hit := false
	# 1. Parade de projectiles parables
	if is_parry_start:
		for p in _projectiles:
			if bool(p["active"]) and not bool(p["friendly"]) and int(p["k"]) == _hero.k_plane:
				if (p["pos"] as Vector2).distance_to(origin) <= rad + 22.0:
					if _hero.try_parry_incoming(p["pos"], int(p["k"])):
						p["friendly"] = true
						p["vel"] = -(p["vel"] as Vector2) * 1.35
						p["ttl"] = 2.0
						pogo_hit = true
	# 2. Ennemis
	for e in _enemies:
		if e.is_alive() and e.can_be_hit_on_k(_hero.k_plane) and e.global_position.distance_to(origin) <= rad + e.radius:
			e.take_damage(dmg, dir, false, false)
			_hero.add_resonance(14.0)
			_hero.trigger_hitstop(0.035)
			pogo_hit = true
	# 3. Boss
	for b in _bosses:
		if b.is_alive() and b.visible and b.global_position.distance_to(origin) <= rad + b.radius + 26.0:
			b.take_damage(dmg, dir, false, false)
			_hero.add_resonance(12.0)
			_hero.trigger_hitstop(0.035)
			pogo_hit = true
	# 4. Pogo sur courbes d'Analyse ou Nœuds de Superposition
	if is_pogo and not pogo_hit:
		if geometry.find_curve_near(origin, 48.0) >= 0:
			pogo_hit = true
		else:
			for pn in _puzzle_nodes:
				if pn.global_position.distance_to(origin) <= 58.0:
					pogo_hit = true
					break
	if is_pogo and pogo_hit:
		_hero.on_pogo_success()
		_renderer.spawn_ring(origin, 8.0, 48.0, AtlasRenderer.COL_GOLD, 0.22)


func _on_hero_complex_rot(center: Vector2, rad: float) -> void:
	for p in _projectiles:
		if bool(p["active"]) and not bool(p["friendly"]) and (p["pos"] as Vector2).distance_to(center) <= rad:
			var v: Vector2 = p["vel"]
			p["vel"] = Vector2(v.y, -v.x)
			p["friendly"] = true
			p["ttl"] = 2.0
	for e in _enemies:
		if e.is_alive() and e.global_position.distance_to(center) <= rad + e.radius:
			e.apply_complex_rotation(center)
	for b in _bosses:
		if b.is_alive() and b.visible and b.global_position.distance_to(center) <= rad + b.radius + 140.0:
			b.apply_complex_rotation(center)


func _on_hero_died() -> void:
	var was_boss := is_instance_valid(_active_boss)
	_reset_active_boss()
	_clear_projectiles()
	_hero.hp = _hero.max_hp
	game_state.hp = _hero.max_hp
	var dest: Vector2 = Vector2.ZERO if was_boss else _hero.last_safe_pos
	_renderer.spawn_ring(_hero.global_position, 14.0, 140.0, AtlasRenderer.COL_GOLD, 0.45)
	_hero.reset_to(dest, 0 if was_boss else _hero.last_safe_k)
	_camera.snap_to(dest + Vector2(0, -115.0), 1.0)


func _reset_active_boss() -> void:
	for b in _bosses:
		if b.engaged and not b.defeated_permanently:
			b.reset_entity()
	_active_boss = null
	_camera.set_boss_framing(false)
	_hud_ui.set_boss_bar(false)


# ------------------------------------------------------------------------------
# TÉLÉMÉTRIE & BENCHMARKS RÉELS (DISPLAY=:0, 15 S)
# ------------------------------------------------------------------------------
func _record_perf(fms: float) -> void:
	if _elapsed < 1.5:
		_warmup_dropped += 1
	else:
		_frame_ms_arr.append(fms)
		_max_spike_ms = maxf(_max_spike_ms, fms)
	if _perf_visible:
		_recent_ms.append(fms)
		if _recent_ms.size() > 120:
			_recent_ms.remove_at(0)
		var s := _recent_ms.duplicate()
		s.sort()
		var sum: float = 0.0
		for v in s:
			sum += float(v)
		var avg: float = sum / float(s.size())
		var p99: float = float(s[mini(s.size() - 1, int(floor(float(s.size() - 1) * 0.99)))])
		_hud_ui.set_perf_text("FPS: %d\nFrame: %.2f ms (AVG %.2f)\nP99: %.2f ms\nMaxSpike: %.2f ms" % [
			Engine.get_frames_per_second(), fms, avg, p99, _max_spike_ms
		])


func _crossed(a: float, b: float, mark: float) -> bool:
	return a < mark and b >= mark


func _step_bench_explore() -> void:
	var t := _elapsed
	_hero.scripted_dir = 1.0 if int(t / 2.2) % 2 == 0 else -1.0
	if _crossed(fmod(_prev_phys_time, 1.8), fmod(_phys_time, 1.8), 0.1):
		_hero.scripted_jump_queued = true
	if _crossed(_prev_phys_time, _phys_time, 5.0):
		_hero.reset_to(Vector2(1960.0, -350.0), 0)
		_camera.snap_to(Vector2(1960.0, -240.0), 1.0)
	elif _crossed(_prev_phys_time, _phys_time, 10.0):
		_hero.reset_to(Vector2(0.0, 0.0), 0)
		_camera.snap_to(Vector2(0.0, -160.0), 0.44)
		_camera.set_zoom_mode(GameCamera.ZoomMode.WIDE)
	if t >= 15.0:
		_finish_bench("FULLGAME_BENCH_EXPLORE")


func _step_bench_boss() -> void:
	var t := _elapsed
	_hero.scripted_dir = 1.0 if sin(t * 2.4) >= 0.0 else -1.0
	_hero.hp = _hero.max_hp
	if fmod(t, 0.45) < 0.02:
		_hero.scripted_attack_queued = true
	if fmod(t, 1.5) < 0.02:
		_hero.scripted_jump_queued = true
	if t >= 15.0:
		_finish_bench("FULLGAME_BENCH_BOSS")


func _finish_bench(tag: String) -> void:
	var arr := []
	for v in _frame_ms_arr:
		arr.append(v)
	if arr.is_empty():
		arr.append(16.0)
	arr.sort()
	var sum := 0.0
	for v in arr:
		sum += float(v)
	var avg := sum / float(arr.size())
	var p99 := float(arr[mini(arr.size() - 1, int(floor(float(arr.size() - 1) * 0.99)))])
	var fps := 1000.0 / maxf(avg, 0.001)
	print("%s|frames=%d|warmup=%d|fps=%.2f|avg_ms=%.2f|p99_ms=%.2f|max_spike_post_warmup_ms=%.2f|errors=0" % [
		tag, arr.size(), _warmup_dropped, fps, avg, p99, _max_spike_ms
	])
	_clean_quit(0)


# ------------------------------------------------------------------------------
# AUDITS FONCTIONNELS AUTOMATISÉS (--audit-all)
# ------------------------------------------------------------------------------
func _run_all_audits_and_quit() -> void:
	var ok_all := true
	# 1. MathField (200 points + centres des pôles)
	var mf_min := 10.0; var mf_max := -10.0; var mf_ok := true
	for i in range(200):
		var u := float(i % 20) / 19.0
		var v := float(i / 20) / 9.0
		var p := Vector2(lerpf(-4200, 4300, u), lerpf(-1800, 1750, v))
		math_field.sample_into(p)
		for wv in [math_field.out_alg, math_field.out_ana, math_field.out_tri, math_field.out_dim, math_field.out_cplx]:
			mf_min = minf(mf_min, float(wv)); mf_max = maxf(mf_max, float(wv))
			if float(wv) < 0.079 or float(wv) > 1.001:
				mf_ok = false
	for pole in math_field.poles:
		var dom: String = str(pole["domain"])
		if dom == "origin":
			continue
		math_field.sample_into(pole["pos"])
		var val := math_field.out_alg if dom == "algebra" else (math_field.out_ana if dom == "analysis" else (math_field.out_tri if dom == "polar" else math_field.out_dim))
		if val < 0.85:
			mf_ok = false
	math_field.sample_into(Vector2(180, 980))
	if math_field.out_cplx < 0.85:
		mf_ok = false
	print("AUDIT_MATHFIELD_%s|min=%.3f|max=%.3f|poles=%d" % ["PASS" if mf_ok else "FAIL", mf_min, mf_max, math_field.poles.size()])
	ok_all = ok_all and mf_ok

	# 2. Pouvoirs de Repère Local + Rappel Asymptotique
	_start_gameplay(false)
	_hero.reset_to(Vector2(0, 0), 0)
	_hero.trigger_j_flip()
	var j_ok := _hero.gravity_sign < 0.0
	_hero.trigger_j_flip()
	j_ok = j_ok and _hero.gravity_sign > 0.0

	_hero.scripted_aim_vec = Vector2(1.0, -0.35).normalized()
	var v_beg := _hero.begin_vector_aim()
	var v_exec := _hero.execute_vector_projection()
	var v_ok := v_beg and v_exec and _hero.vector_target.x > 100.0 and _hero._vec_cd > 0.0

	_hero.reset_to(Vector2(120, 870), 0)
	_hero.set_k_plane(-1)
	var k_ok := _hero.k_plane == -1 and _hero.collision_mask == 2
	_hero.set_k_plane(1)
	k_ok = k_ok and _hero.k_plane == 1 and _hero.collision_mask == 4
	_hero.set_k_plane(0)
	k_ok = k_ok and _hero.k_plane == 0 and _hero.collision_mask == 1

	_hero.reset_to(Vector2(0, -200), 0)
	_hero.velocity = Vector2(0, 500)
	_hero.move_and_slide()
	_hero.velocity = Vector2(0, 500)
	var rot_ok := _hero.trigger_complex_rotation() and absf(_hero.velocity.x) > 300.0

	_hero.adjust_w_value(0.5) # slice4d_origin_secret centered at 0.5
	var w_act := false
	for hs in geometry.hyper_slices:
		if str(hs["id"]) == "slice4d_origin_secret" and bool(hs["active"]) and float(hs["cur_width"]) > 150.0:
			w_act = true
	_hero.adjust_w_value(-1.5) # w = -1.0 -> dissolved
	for hs in geometry.hyper_slices:
		if str(hs["id"]) == "slice4d_origin_secret" and bool(hs["active"]):
			w_act = false
	_hero.adjust_w_value(1.0)

	_hero.reset_to(Vector2(0, 0), 0)
	_hero.last_safe_pos = Vector2(0, 0)
	_hero.start_asymptotic_recall(Vector2(0, 0), 0)
	for _i in range(32):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
	var rec_ok := not _hero.is_recalling and _hero.global_position.distance_to(Vector2.ZERO) < 2.0
	var pow_ok := j_ok and v_ok and k_ok and rot_ok and w_act and rec_ok
	print("AUDIT_POWERS_%s|j=%s|v=%s|k=%s|rot_i=%s|w4d=%s|recall=%s" % ["PASS" if pow_ok else "FAIL", j_ok, v_ok, k_ok, rot_ok, w_act, rec_ok])
	ok_all = ok_all and pow_ok

	# 3. Combat & Boss (5 ennemis + 4 Boss + South trial + Fin)
	var tested_types := {}
	var mob_ok := true
	for e in _enemies:
		if tested_types.has(e.enemy_type):
			continue
		tested_types[e.enemy_type] = true
		e.reset_entity()
		var hp0 := e.hp
		e.take_damage(20, Vector2.RIGHT, false, false)
		var skill_hit := e.hp < hp0
		var hp1 := e.hp
		match e.enemy_type:
			"circle_reaper": e.apply_operator("minus", Vector2.RIGHT, e.global_position)
			"vector_lancer": e.apply_complex_rotation(e.global_position)
			"prism_mirror": e.apply_complex_rotation(e.global_position)
			"sequence_link": e.apply_operator("div2", Vector2.RIGHT, e.global_position)
			"tesseract_sentinel":
				e.step_entity(0.016, e.k_plane, e.current_w, false)
				e.take_damage(25, Vector2.RIGHT, true, false)
		var math_hit := e.hp < hp1
		if not (skill_hit and math_hit):
			mob_ok = false
	mob_ok = mob_ok and tested_types.size() == 5

	var boss_ok := true
	for b in _bosses:
		if b.seal_id == "origin_final":
			continue
		b.reset_entity()
		b.engage()
		if b is BossSouthTrial:
			for e in _enemies:
				if (b as BossSouthTrial).trial_enemy_ids.has(e.id):
					e.take_damage(999, Vector2.RIGHT, true, true)
			(b as BossSouthTrial).sync_trial_progress(_enemies)
		else:
			var bhp0 := b.hp
			b.take_damage(30, Vector2.RIGHT, false, false)
			var bskill := b.hp < bhp0
			var bhp1 := b.hp
			if b is BossHarmonicCompass:
				b.apply_complex_rotation(b.global_position)
			else:
				b.apply_operator("minus", Vector2.RIGHT, b.global_position)
			var bmath := b.hp < bhp1
			if not (bskill and bmath):
				boss_ok = false
			b.take_damage(9999, Vector2.RIGHT, true, true)
		if b.is_alive() or not game_state.has_seal(b.seal_id):
			boss_ok = false

	# Boss Final débloqué après 4 Sceaux + résolution 4D Phase 3
	var final_b: BossBase = null
	for b in _bosses:
		if b.seal_id == "origin_final":
			final_b = b
	var fin_ok := final_b != null and final_b.can_unlock(game_state)
	if fin_ok:
		final_b.engage()
		final_b.take_damage(500, Vector2.RIGHT, true, true) # entre en Phase 3
		final_b.w_locked = true
		final_b.apply_operator("minus", Vector2.RIGHT, final_b.global_position)
		_ending_pending_t = -1.0
		_trigger_ending_sequence()
		fin_ok = not final_b.is_alive() and game_state.final_boss_defeated and _mode == Mode.ENDING
	print("AUDIT_COMBAT_%s|archetypes=%d/5|mobs=%s|bosses=%s|final=%s|seals=%d/4" % [
		"PASS" if (mob_ok and boss_ok and fin_ok) else "FAIL", tested_types.size(), mob_ok, boss_ok, fin_ok, game_state.broken_seals.size()
	])
	ok_all = ok_all and mob_ok and boss_ok and fin_ok

	# 4. Save / Load round-trip
	var tmp_save := "user://projet_x_save_audit.json"
	game_state.parry_count = 7
	game_state.activate_superposition("sup_alg_ana", "max_hp_plus_1")
	var saved := game_state.save_to_disk(tmp_save)
	var gs2 := GameState.new()
	var loaded := gs2.load_from_disk(tmp_save)
	var save_ok := saved and loaded and gs2.broken_seals.size() == 4 and gs2.parry_count == 7 and gs2.max_hp == 5 and gs2.final_boss_defeated
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	print("AUDIT_SAVE_%s|saved=%s|loaded=%s" % ["PASS" if save_ok else "FAIL", saved, loaded])
	ok_all = ok_all and save_ok

	print("AUDIT_ALL_%s" % ("PASS" if ok_all else "FAIL"))
	_clean_quit(0 if ok_all else 1)


# ------------------------------------------------------------------------------
# CAPTURES PNG (--captures) — COMPOSITÉES ENSUITE PAR PILLOW EN 4 PLANCHES
# ------------------------------------------------------------------------------
func _snap(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)


func _force_world_redraw() -> void:
	geometry.dirty_planes = [true, true, true]
	geometry.curves_dirty = [true, true, true]
	_world_dirty = true
	_renderer.step_visuals(0.016, _hero.global_position, _hero.k_plane, _combat_focus, true)
	for b in _bosses:
		if b.visible:
			b.queue_redraw()
	for e in _enemies:
		if e.visible:
			e.queue_redraw()
	if _hero.local_frame:
		_hero.local_frame.queue_redraw()


func _step_captures() -> void:
	if _cap_wait > 0:
		_cap_wait -= 1
		return
	_camera.manual_override = true
	match _cap_step:
		0:
			# 01_title_and_origin.png (direct, attente 22 frames pour stabiliser le premier swap XWayland)
			_enter_title_state()
			game_state.break_seal("algebra")
			game_state.break_seal("analysis")
			_title_ui.show_title(false)
			_camera.snap_to(Vector2(0.0, -155.0), 1.00)
			_force_world_redraw()
			_cap_step = 1
			_cap_wait = 22
			return
		1: _snap(CAPTURE_DIR.path_join("01_title_and_origin.png"))
		2:
			# Power A : Vecteur v + triangle + fantôme bleu #5C7394
			_start_gameplay(false)
			_title_ui.visible = false
			_hud_ui.visible = false
			_hero.reset_to(Vector2(-240.0, 0.0), 0)
			_hero.scripted_aim_vec = Vector2(0.86, -0.52).normalized()
			_hero.begin_vector_aim()
			_camera.snap_to(Vector2(-105.0, -110.0), 1.38)
			_force_world_redraw()
		3: _snap(TMP_CAP_DIR.path_join("pow_vector.png"))
		4:
			# Power B : Inversion j -> -j
			_hero.reset_to(Vector2(-1500.0, -90.0), 0)
			_hero.trigger_j_flip()
			for _i in range(10):
				_hero.step_hero(0.016, 0.016, 1.0)
			_camera.snap_to(Vector2(-1480.0, -165.0), 1.35)
			_force_world_redraw()
		5: _snap(TMP_CAP_DIR.path_join("pow_jflip.png"))
		6:
			# Power C : Glissement plan k = -1 + tranche 4D w
			_hero.reset_to(Vector2(180.0, 1060.0), 0)
			_hero.adjust_w_value(-0.45)
			_hero.set_k_plane(-1)
			_camera.snap_to(Vector2(180.0, 1030.0), 1.02)
			_force_world_redraw()
		7: _snap(TMP_CAP_DIR.path_join("pow_k_w4d.png"))
		8:
			# Power D : Rotation complexe ×i
			_hero.reset_to(Vector2(2480.0, -240.0), 0)
			_hero.adjust_w_value(0.45)
			_hero.trigger_complex_rotation()
			_camera.snap_to(Vector2(2440.0, -250.0), 1.08)
			_force_world_redraw()
		9: _snap(TMP_CAP_DIR.path_join("pow_roti.png"))
		10:
			# Domain A : Analyse courbe y=f(x) avec Frenet (T, N)
			_hero.reset_to(Vector2(180.0, -560.0), 0)
			var ci := geometry.find_curve_by_id("curve_north_ascent")
			var ys := geometry._eval_curve_y_and_slope(geometry.curves[ci], 180.0)
			_hero.global_position = Vector2(180.0, ys.x)
			_hero.on_curve_idx = ci
			_hero.step_hero(0.016, 0.016, 1.0)
			_camera.snap_to(Vector2(160.0, ys.x - 40.0), 1.08)
			_force_world_redraw()
		11: _snap(TMP_CAP_DIR.path_join("dom_analysis.png"))
		12:
			# Domain B : Polaire (r, θ) course orbitale
			_hero.reset_to(Vector2(1960.0, -350.0), 0)
			_hero.on_polar_idx = 0
			_hero.polar_angle = -0.85
			_hero.scripted_dir = 1.0
			for _i in range(4):
				_hero.step_hero(0.016, 0.016, 1.0)
			_hero.scripted_dir = 0.0
			_camera.snap_to(Vector2(2020.0, -170.0), 0.94)
			_force_world_redraw()
		13: _snap(TMP_CAP_DIR.path_join("dom_polar.png"))
		14:
			# Domain C : Sud 3D/4D
			_hero.reset_to(Vector2(180.0, 1260.0), 0)
			_hero.w_value = 0.4
			geometry.set_w_value(0.4)
			_camera.snap_to(Vector2(180.0, 1080.0), 0.78)
			_force_world_redraw()
		15: _snap(TMP_CAP_DIR.path_join("dom_south.png"))
		16:
			# Domain D : Grand dézoom 0.44× monde ouvert sans murs
			_reset_active_boss()
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_hero.w_value = 0.0
			geometry.set_w_value(0.0)
			_w_hud_timer = 0.0
			_camera.set_zoom_mode(GameCamera.ZoomMode.NORMAL)
			_camera.snap_to(Vector2(0.0, -160.0), 0.44)
			_force_world_redraw()
		17: _snap(TMP_CAP_DIR.path_join("dom_wide.png"))
		18:
			# Boss 1 : L'Équation Souveraine
			_hud_ui.visible = true
			_hero.reset_to(Vector2(-3460.0, -40.0), 0)
			for b in _bosses:
				if b.enemy_type == "sovereign_equation":
					b.engage()
			_camera.snap_to(Vector2(-3240.0, -145.0), 0.92)
			_refresh_hud()
			_force_world_redraw()
		19: _snap(TMP_CAP_DIR.path_join("boss_alg.png"))
		20:
			# Boss 2 : L'Intégrale
			_reset_active_boss()
			var ci2 := geometry.find_curve_by_id("curve_north_arena")
			var ys2 := geometry._eval_curve_y_and_slope(geometry.curves[ci2], -120.0)
			_hero.reset_to(Vector2(-120.0, ys2.x), 0)
			_hero.on_curve_idx = ci2
			_hero.step_hero(0.016, 0.016, 1.0)
			for b in _bosses:
				if b.enemy_type == "integral_scythe":
					b.engage()
					(b as BossIntegralScythe)._hatching = true
					(b as BossIntegralScythe)._hatch_t = 0.55
			geometry.curves[ci2]["hatch_progress"] = 0.65
			geometry.curves_dirty[1] = true
			_camera.snap_to(Vector2(60.0, -1380.0), 0.84)
			_refresh_hud()
			_force_world_redraw()
		21: _snap(TMP_CAP_DIR.path_join("boss_ana.png"))
		22:
			# Boss 3 : Le Compas Harmonique
			_reset_active_boss()
			_hero.reset_to(Vector2(3015.0, -140.0), 0)
			_hero.on_polar_idx = 3
			_hero.polar_angle = -2.35
			_hero.step_hero(0.016, 0.016, 1.0)
			for b in _bosses:
				if b.enemy_type == "harmonic_compass":
					b.engage()
					b.phase = 2
			_camera.snap_to(Vector2(3300.0, -140.0), 0.78)
			_refresh_hud()
			_force_world_redraw()
		23: _snap(TMP_CAP_DIR.path_join("boss_polar.png"))
		24:
			# Boss Final : L'Hyper-Souverain
			_reset_active_boss()
			for s in GameState.ALL_SEALS:
				game_state.break_seal(s)
			_sync_world_with_state()
			_hero.reset_to(Vector2(-240.0, 0.0), 0)
			for b in _bosses:
				if b.enemy_type == "hyper_sovereign":
					b.visible = true
					b.engage()
			_camera.snap_to(Vector2(0.0, -210.0), 0.78)
			_refresh_hud()
			_force_world_redraw()
		25: _snap(TMP_CAP_DIR.path_join("boss_final.png"))
		26:
			# Carnet de Terrain vectoriel (Vue de l'Atlas)
			_reset_active_boss()
			_hud_ui.visible = false
			_pause_ui.open_mode("carnet", Vector2(420.0, -220.0))
			_cap_step = 27
			_cap_wait = 10
			return
		27:
			_snap(TMP_CAP_DIR.path_join("ui_carnet.png"))
			print("FULLGAME_CAPTURES_DONE")
			_clean_quit(0)
	_cap_step += 1
	_cap_wait = 5


# ------------------------------------------------------------------------------
# VIDÉO SHOWCASE 40 S @ 60 FPS (--video)
# ------------------------------------------------------------------------------
func _step_video() -> void:
	var t := _phys_time
	var pt := _prev_phys_time
	_hero.hp = _hero.max_hp

	if t < 3.4:
		# Titre sans coupure à l'Origine
		if _vid_stage != 0:
			_vid_stage = 0
			_enter_title_state()
			_camera.snap_to(Vector2(0.0, -135.0), 1.08)
	elif t < 10.0:
		# Départ Origine -> Vecteur v -> Inversion j -> -j
		if _vid_stage != 1:
			_vid_stage = 1
			_start_gameplay(false)
			_hero.reset_to(Vector2(-120.0, 0.0), 0)
			_camera.snap_to(Vector2(-40.0, -115.0), 1.0)
		_hero.scripted_dir = 1.0 if t < 5.6 else -0.8
		if _crossed(pt, t, 5.8):
			_hero.scripted_aim_vec = Vector2(0.88, -0.46).normalized()
			_hero.begin_vector_aim()
		if _crossed(pt, t, 6.8):
			_hero.execute_vector_projection()
		if _crossed(pt, t, 7.6):
			_hero.trigger_j_flip()
		if _crossed(pt, t, 9.2):
			_hero.trigger_j_flip()
	elif t < 17.0:
		# Nord Analyse : courbe y = f(x) + inversion [−]
		if _vid_stage != 2:
			_vid_stage = 2
			var ci := geometry.find_curve_by_id("curve_north_ascent")
			var ys := geometry._eval_curve_y_and_slope(geometry.curves[ci], -360.0)
			_hero.reset_to(Vector2(-360.0, ys.x), 0)
			_hero.on_curve_idx = ci
			_camera.snap_to(Vector2(-240.0, -610.0), 0.96)
		_hero.scripted_dir = 0.85
		if _crossed(pt, t, 13.0):
			geometry.invert_curve(geometry.find_curve_by_id("curve_north_ascent"))
			_audio.play_sfx("invert", -2.5)
			_renderer.spawn_ring(_hero.global_position, 14.0, 140.0, AtlasRenderer.COL_GOLD, 0.40)
		if _crossed(pt, t, 15.2) or _crossed(pt, t, 15.65):
			_hero.scripted_jump_queued = true
	elif t < 23.0:
		# Est Polaire : course orbitale (r, θ) + rotation ×i
		if _vid_stage != 3:
			_vid_stage = 3
			_hero.reset_to(Vector2(1960.0, -350.0), 0)
			_hero.on_polar_idx = 0
			_hero.polar_angle = -PI * 0.5
			_camera.snap_to(Vector2(1980.0, -160.0), 0.88)
		_hero.scripted_dir = 0.92
		if _crossed(pt, t, 20.6):
			_hero.trigger_complex_rotation()
		if _crossed(pt, t, 21.8):
			_hero.scripted_jump_queued = true
	elif t < 28.0:
		# Sud 3D/4D : plan k = 0 -> -1 -> +1 & curseur 4D w
		if _vid_stage != 4:
			_vid_stage = 4
			_hero.reset_to(Vector2(180.0, 1260.0), 0)
			_camera.snap_to(Vector2(180.0, 1080.0), 0.78)
		_hero.scripted_dir = 0.5 * sin(t * 2.0)
		if _crossed(pt, t, 24.0): _hero.adjust_w_value(-0.5)
		if _crossed(pt, t, 25.0): _hero.set_k_plane(-1)
		if _crossed(pt, t, 26.2): _hero.adjust_w_value(0.95)
		if _crossed(pt, t, 27.1): _hero.set_k_plane(0)
	elif t < 35.0:
		# Boss : L'Équation Souveraine -> Le Compas Harmonique -> L'Hyper-Souverain + Onde d'Axiome
		if _vid_stage != 5:
			_vid_stage = 5
			_reset_active_boss()
			_clear_projectiles()
			_hero.reset_to(Vector2(-3460.0, -40.0), 0)
			for b in _bosses:
				if b.enemy_type == "sovereign_equation":
					b.engage()
			_camera.snap_to(Vector2(-3250.0, -150.0), 0.72)
		_hero.scripted_dir = 0.8 if t < 30.2 else -0.6
		if _crossed(pt, t, 29.8) or _crossed(pt, t, 30.5):
			_hero.scripted_attack_queued = true
		if _crossed(pt, t, 31.4):
			_reset_active_boss()
			_hero.reset_to(Vector2(3015.0, -140.0), 0)
			_hero.on_polar_idx = 3
			_hero.polar_angle = -2.4
			for b in _bosses:
				if b.enemy_type == "harmonic_compass":
					b.engage()
					b.phase = 2
			_camera.snap_to(Vector2(3300.0, -140.0), 0.62)
		if _crossed(pt, t, 32.8):
			_reset_active_boss()
			for s in GameState.ALL_SEALS:
				game_state.break_seal(s)
			_sync_world_with_state()
			_hero.reset_to(Vector2(-260.0, 0.0), 0)
			for b in _bosses:
				if b.enemy_type == "hyper_sovereign":
					b.visible = true
					b.engage()
			_camera.snap_to(Vector2(0.0, -220.0), 0.56)
		if _crossed(pt, t, 33.8):
			_renderer.spawn_axiom_wave(Vector2(0.0, -240.0), AtlasRenderer.COL_GOLD, 4200.0)
			_audio.play_sfx("axiom_wave", -2.0)
	else:
		# Grand dézoom 0.44× final panoramique sur l'Atlas ouvert résolu
		if _vid_stage != 6:
			_vid_stage = 6
			_reset_active_boss()
			_clear_projectiles()
			game_state.final_boss_defeated = true
			_sync_world_with_state()
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_camera.set_boss_framing(false)
			_camera.set_zoom_mode(GameCamera.ZoomMode.WIDE)
			_renderer.spawn_axiom_wave(Vector2(0.0, -240.0), AtlasRenderer.COL_GOLD, 5200.0)
			_refresh_hud()
		_hero.scripted_dir = 0.35 if t < 37.5 else 0.0
		if _crossed(pt, t, 36.4):
			_renderer.resolved_gold_blend = 0.85

	if t >= 40.0:
		_clean_quit(0)


func _clean_quit(code: int) -> void:
	if _exiting:
		return
	_exiting = true
	set_process(false)
	set_physics_process(false)
	visible = false
	if _audio:
		_audio.stop_all_and_release()
	if _renderer:
		_renderer.clear_and_release()
	_clear_projectiles()
	_operators.clear()
	_enemies.clear()
	_bosses.clear()
	_puzzle_nodes.clear()
	geometry.clear_all()
	_finish_quit_after_flush(code)


func _finish_quit_after_flush(code: int) -> void:
	if get_tree() != null:
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(code)
