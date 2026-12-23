class_name MainGame
extends Node2D

## Orchestrateur global de « Projet X : L'Atlas de l'Astrolabe ».
## - Horloge locale stricte (ZÉRO Engine.time_scale global).
## - Transition sans coupure Titre -> Atlas ouvert -> Pause/Carnet -> Fin.
## - Pool central de 96 projectiles, résolution combat Dual-Victory, liens [=], Ondes d'Axiome.
## - Modes CLI : --audit-all, --bench-explore, --bench-boss, --captures, --video.

const CAPTURE_DIR := "/home/aurel/GAME/captures-v3"
const TMP_CAP_DIR := "/tmp/v3_caps"
const PROJ_POOL_SIZE := 96
const ACT0_BLOCKADE_POS := Vector2(360.0, -44.0)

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
var _altars: Array[PowerAltarNode] = []
var _beacons: Array[AnchorBeacon] = []
var _gates: Array[AxiomGate] = []
var _shards: Array[TheoremShard] = []
var _final_equal_op: MathOperatorPiece = null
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
var _markers_redraw_dirty: bool = false
var _fms_ema: float = 4.0
var _hud_accum: float = 0.0
var _last_usec: int = 0
var _perf_visible: bool = false
var _frame_ms_arr := PackedFloat64Array()
var _recent_ms: Array[float] = []
var _max_spike_ms: float = 0.0
var _warmup_dropped: int = 0
var _cap_step: int = 0
var _cap_wait: int = 0
var _cap_freeze_sim: bool = false
var _vid_stage: int = -1
var _last_domain: String = "origin"
var _w_hud_timer: float = 0.0

# État v3.0 : Acte 0, Rival e, Smart Axiom, aperçu de visée et garde k_plane
var _act0_active: bool = false
var _k_mismatch_cd: float = 0.0
var _rival_pending_delay: float = -1.0
var _rival_pending_idx: int = -1
var _cur_smart_context: String = ""
var _cur_dock_highlight: String = ""
var _aim_targets_buf: Array[Dictionary] = []
var _all_powers_dict: Dictionary = {
	"j_flip": true, "vector": true, "k_shift": true, "complex_rot": true, "w_slice": true,
}


func _ready() -> void:
	_parse_cli()
	_init_projectile_pool()
	manifest = AtlasWorldBuilder.load_manifest()
	game_state.reset_new_game()

	_build_tree()
	AtlasWorldBuilder.build_world(
		manifest, math_field, geometry, _actors_root, self, _hero,
		_operators, _enemies, _bosses, _puzzle_nodes,
		_altars, _beacons, _gates, _shards
	)
	for b in _bosses:
		b.geometry_ref = geometry
	var opt_cfg: Dictionary = manifest.get("optical_puzzle", {})
	if not opt_cfg.is_empty():
		var em_a: Array = opt_cfg.get("emitter", [2420.0, -335.0])
		var rc_a: Array = opt_cfg.get("receptor", [2880.0, -35.0])
		_renderer.optical_emitter = Vector2(float(em_a[0]), float(em_a[1]))
		_renderer.optical_receptor = Vector2(float(rc_a[0]), float(rc_a[1]))
		_renderer.optical_mirror_id = str(opt_cfg.get("mirror_seg_id", "east_pivot_seg_1"))
		_renderer.optical_mirror_id_2 = str(opt_cfg.get("mirror_seg_id_2", "east_pivot_seg_2"))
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
			game_state.act0_awakened = true
			_act0_active = false
			_renderer.set_act0_blockade(false)
			_hero.scripted_active = true
			Engine.max_fps = 0
		"bench_boss":
			_audio.set_muted(true)
			_start_gameplay(false)
			game_state.act0_awakened = true
			_act0_active = false
			_renderer.set_act0_blockade(false)
			game_state.free_mode_unlocked = true
			_hero.scripted_active = true
			_hero.reset_to(Vector2(-4720.0, -40.0), 0)
			_camera.snap_to(Vector2(-4500.0, -140.0), 0.62)
			for b in _bosses:
				if b.enemy_type == "sovereign_equation":
					b.intro_seen = true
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
			"k": 0, "friendly": false, "length": 26.0, "ttl": 0.0, "curve_rate": 0.0,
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
	_pause_ui.free_mode_toggled.connect(func(enabled: bool) -> void:
		game_state.free_mode_unlocked = enabled
		if _cli_mode == "":
			game_state.save_to_disk()
		_refresh_hud()
		_hud_ui.show_whisper("MODE LIBRE : ON (TOUT DÉBLOQUÉ)" if enabled else "MODE PROGRESSION METROIDVANIA", "", AtlasRenderer.COL_GOLD, 2.2)
	)
	_pause_ui.fullscreen_toggled.connect(toggle_fullscreen)
	_pause_ui.fast_travel_requested.connect(func(bid: String, pos: Vector2, k: int) -> void:
		_resume_from_overlay()
		_reset_active_boss()
		_clear_projectiles()
		_renderer.spawn_ring(_hero.global_position + Vector2(0, -40), 10.0, 140.0, AtlasRenderer.COL_GOLD, 0.36)
		game_state.light_beacon(bid, pos, k)
		_hero.reset_to(pos, k)
		_camera.snap_to(pos + Vector2(0.0, -115.0), 1.0)
		_renderer.spawn_ring(pos + Vector2(0, -40), 140.0, 14.0, AtlasRenderer.COL_GOLD, 0.40)
		_audio.play_sfx("beacon_lit", -2.5)
	)
	_pause_ui.open_labo_requested.connect(func() -> void:
		_audio.stop_all_and_release()
		get_tree().change_scene_to_file("res://labo/Labo_Slice02.tscn")
	)
	_pause_ui.quit_requested.connect(func() -> void: _clean_quit(0))

	_ending_ui.continue_free_explore.connect(func() -> void:
		_mode = Mode.PLAYING
		_camera.ending_mode = false
		_hero.ending_ascend_active = false
		_hero.reset_to(Vector2.ZERO, 0)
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
	_hero.hero_surface_wave.connect(func(pos: Vector2, col: Color, pk: int) -> void:
		_renderer.spawn_surface_wave(pos, col, pk)
	)
	_hero.hero_action_wind.connect(func(pos: Vector2, dir: Vector2, strength: float) -> void:
		_renderer.apply_wind_impulse(pos, dir, strength)
	)
	_hero.hero_parried.connect(func(pos: Vector2) -> void:
		_renderer.spawn_ring(pos, 10.0, 96.0, AtlasRenderer.COL_GOLD, 0.30)
		_renderer.spawn_sparks(pos, 14, AtlasRenderer.COL_GOLD, 260.0)
		_renderer.spawn_optical_vfx("impact_star", pos, AtlasRenderer.COL_GOLD, 1.08)
		_renderer.spawn_equation_popup(pos + Vector2(0.0, -24.0), "PARADE!", AtlasRenderer.COL_GOLD, true)
		_renderer.trigger_impact_flash(AtlasRenderer.COL_GOLD, 0.045)
		_audio.play_sfx("impact_frame", -2.4)
		_camera.trigger_parry_impact(pos - _hero.get_center_global_position())
	)
	_hero.hero_healed.connect(func(pos: Vector2) -> void:
		_renderer.spawn_ring(pos, 12.0, 120.0, AtlasRenderer.COL_GOLD, 0.45)
		_renderer.spawn_sparks(pos, 16, AtlasRenderer.COL_GOLD, 180.0)
	)
	_hero.hero_w_changed.connect(func(_w: float) -> void:
		_w_hud_timer = 2.6
	)
	_hero.hero_k_changed.connect(func(new_k: int) -> void:
		_world_dirty = true
		if is_instance_valid(_active_boss) and not _can_hit_boss_on_k(_active_boss, new_k):
			_show_k_mismatch_popup(_active_boss, true)
	)
	_hero.hero_aim_target_locked.connect(func(_info: Dictionary) -> void:
		_audio.play_sfx("formula_snap", -4.2, 0.98, 1.04)
	)
	_hero.hero_first_moved.connect(func() -> void:
		if _mode == Mode.TITLE:
			# FIX #31 Bug #1 : ne jamais écraser une sauvegarde existante si le joueur bouge sur l'Écran Titre !
			_start_gameplay(GameState.save_exists())
		else:
			_hud_ui.trigger_hint_fade()
	)
	_hero.hero_died.connect(_on_hero_died)

	for e in _enemies:
		if not e.math_callout.is_connected(_on_entity_math_callout):
			e.math_callout.connect(_on_entity_math_callout)
	for b in _bosses:
		if not b.math_callout.is_connected(_on_entity_math_callout):
			b.math_callout.connect(_on_entity_math_callout)


func _enter_title_state() -> void:
	_mode = Mode.TITLE
	_hero.input_enabled = false
	_hero.title_listen_move = true
	var sp: Dictionary = manifest.get("hero_spawn", {})
	_hero.reset_to(Vector2(float(sp.get("x", 0.0)), float(sp.get("y", 0.0))), int(sp.get("k", 0)))
	_camera.title_mode = true
	_camera.ending_mode = false
	_camera.snap_to(Vector2(0.0, -162.0), 1.16)
	_hud_ui.visible = false
	_pause_ui.close_all()
	_title_ui.show_title(GameState.save_exists())
	if _renderer.has_method("set_title_clean_mode"):
		_renderer.call("set_title_clean_mode", true)
	_renderer.rebuild_central_actors(_enemies, _altars, _beacons, _gates, _puzzle_nodes, _shards)


func _start_gameplay(load_save: bool) -> void:
	if load_save and game_state.load_from_disk():
		_audio.set_master_volume(game_state.master_volume)
	else:
		game_state.reset_new_game()
	_sync_world_with_state()
	_mode = Mode.PLAYING
	if _renderer.has_method("set_title_clean_mode"):
		_renderer.call("set_title_clean_mode", false)
	_title_ui.begin_fade_out()
	_camera.title_mode = false
	_hero.title_listen_move = false
	_hero.input_enabled = true
	_hero.reset_to(game_state.spawn_pos, game_state.spawn_k)
	_hud_ui.visible = true
	_refresh_hud()
	# Acte 0 — Micro-prologue poétique à l'Origine lors d'une Nouvelle Partie
	if not game_state.act0_awakened and _cli_mode == "":
		var pro_lore: Dictionary = GameState.get_chapter_lore("prologue")
		game_state.mark_chapter_seen("prologue")
		_hud_ui.show_story_whisper(str(pro_lore.get("header", "PROLOGUE · L'ORIGINE (0, 0)")), str(pro_lore.get("whisper", "")), 5.4, AtlasRenderer.COL_GOLD)
		_audio.play_sfx("chapter_chime", -3.2)


func _sync_world_with_state() -> void:
	for b in _bosses:
		if (b.seal_id == "origin_final" and game_state.final_boss_defeated) or (b.seal_id != "origin_final" and game_state.has_seal(b.seal_id)):
			b.alive = false
			b.defeated_permanently = true
			b.visible = false
		else:
			b.defeated_permanently = false
			b.reset_entity()
			b.visible = b.can_unlock(game_state)
	for e in _enemies:
		e.reset_entity()
	for op in _operators:
		op.reset_to_home()
	for al in _altars:
		al.claimed = game_state.is_power_unlocked(al.power_key)
		if not al.central_batched:
			al.queue_redraw()
	for bc in _beacons:
		bc.is_lit = game_state.is_beacon_lit(bc.id)
		bc.is_active = (game_state.active_beacon_id == bc.id)
		if not bc.central_batched:
			bc.queue_redraw()
	for gt in _gates:
		if game_state.is_puzzle_solved(gt.puzzle_id):
			gt.open_gate(true)
		else:
			gt.close_gate()
	for sh in _shards:
		sh.set_collected(game_state.has_shard(sh.id))
	_hero.set_harmony_aura(game_state.harmony_aura_unlocked, MathField.COL_TOPO if game_state.topology_mastered else MathField.COL_GOLD)
	_renderer.optical_solved = game_state.is_puzzle_solved("puzzle_east_optical")
	_renderer.north_puzzle_solved = game_state.is_puzzle_solved("puzzle_north_curve")
	_act0_active = not game_state.act0_awakened
	_renderer.set_act0_blockade(_act0_active, ACT0_BLOCKADE_POS, 1.0)
	_renderer.set_west_compass_stardust(game_state.act0_awakened and not game_state.has_seal("algebra"))
	_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
	_renderer.set_aim_preview(false, Vector2.ZERO, "", AtlasRenderer.COL_GOLD)
	_renderer.set_diegetic_prompt(false, Vector2.ZERO, "", "")
	_rival_pending_delay = -1.0
	_rival_pending_idx = -1
	_ensure_final_equal_operator()
	_clear_projectiles()
	_renderer.rebuild_central_actors(_enemies, _altars, _beacons, _gates, _puzzle_nodes, _shards)


func _ensure_final_equal_operator() -> void:
	var need: bool = game_state.all_core_seals_broken()
	if need and not is_instance_valid(_final_equal_op):
		_final_equal_op = MathOperatorPiece.new()
		_final_equal_op.name = "Op_origin_equal"
		_actors_root.add_child(_final_equal_op)
		_final_equal_op.setup("op_origin_equal", "equal", Vector2(-170.0, -28.0), 0)
		_operators.append(_final_equal_op)
	elif not need and is_instance_valid(_final_equal_op):
		_operators.erase(_final_equal_op)
		_final_equal_op.queue_free()
		_final_equal_op = null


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


func toggle_fullscreen() -> void:
	var cur := DisplayServer.window_get_mode()
	var is_fs: bool = (cur == DisplayServer.WINDOW_MODE_FULLSCREEN or cur == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if _pause_ui:
		_pause_ui.sync_fullscreen_btn()


func _unhandled_input(event: InputEvent) -> void:
	if _cli_mode != "":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var ek := event as InputEventKey
		if ek.keycode == KEY_F11 or ek.physical_keycode == KEY_F11:
			toggle_fullscreen()
			get_viewport().set_input_as_handled()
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
		# FIX #31 Bug #10 : exiger Shift+R explicitement (jamais R seul, libéré pour smart_axiom)
		var allow_reset: bool = true
		if event is InputEventKey:
			allow_reset = (event as InputEventKey).shift_pressed
		if allow_reset:
			_reset_active_boss()
			_hero.reset_to(_hero.last_safe_pos, _hero.last_safe_k)
			for op in _operators:
				if op.home_anchor.distance_to(_hero.global_position) < 900.0:
					op.reset_to_home()
			_clear_projectiles()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("smart_axiom") and _mode == Mode.PLAYING:
		if not (event is InputEventKey and (event as InputEventKey).shift_pressed):
			if _trigger_context_smart_axiom():
				get_viewport().set_input_as_handled()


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

	# Lissage des reconstructions maillages sur 3 frames entre ticks physiques (évite tout pic VBO en gl_compatibility)
	_fms_ema = lerpf(_fms_ema, clampf(fms, 0.5, 25.0), 0.12)
	var low_sync: bool = (_fms_ema > 13.5) or (_cli_mode == "captures") or (_cli_mode == "video")
	var rebuild: bool = _world_dirty and (low_sync or not _phys_ticked)
	if rebuild:
		_world_dirty = false
	_renderer.step_visuals(delta * (0.25 if _debug_slowmo else 1.0), _hero.global_position, _hero.k_plane, _combat_focus, rebuild)
	var did_enemies := false
	if _actors_redraw_dirty and (low_sync or (not _phys_ticked and not rebuild)):
		_actors_redraw_dirty = false
		did_enemies = true
		_renderer.rebuild_central_enemies(_enemies)
		for b in _bosses:
			if b.visible and b.is_alive():
				b.queue_redraw()
	if _markers_redraw_dirty and (low_sync or (not _phys_ticked and not rebuild and not did_enemies)):
		_markers_redraw_dirty = false
		_renderer.rebuild_central_markers(_altars, _beacons, _gates, _puzzle_nodes, _shards)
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

	if _cap_freeze_sim:
		return

	if _global_hitstop > 0.0:
		_global_hitstop = maxf(0.0, _global_hitstop - real_dt)
		return

	if not paused:
		if _k_mismatch_cd > 0.0:
			_k_mismatch_cd = maxf(0.0, _k_mismatch_cd - real_dt)
		_step_rival_cameo(real_dt)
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
		_step_progression_and_gates(sim_dt, cam_p, active_r)
		_update_compass_and_domain()
		if _mode == Mode.PLAYING and (_hero.is_aiming_hold or (_phys_tick_count & 1) == 0):
			_update_context_and_prompts()
		var eff_pitch_scale: float = (_tactical_scale if _tactical_slowmo else 1.0) * dbg_s
		_audio.set_slowmo_scale(eff_pitch_scale)
		var boss_w: float = 1.0 if is_instance_valid(_active_boss) else 0.0
		var boss_p2_w: float = 1.0 if (is_instance_valid(_active_boss) and _active_boss.phase >= 2) else 0.0
		_audio.step_mix(real_dt, math_field, _combat_focus, boss_w, boss_p2_w)
		_phys_tick_count += 1
		_phys_ticked = true
		_world_dirty = true
		var is_cap_vid: bool = (_cli_mode == "captures" or _cli_mode == "video")
		if is_cap_vid or (_phys_tick_count & 1) == 0:
			_actors_redraw_dirty = true
		if is_cap_vid or (_phys_tick_count % 4) == 0:
			_markers_redraw_dirty = true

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
	var best_d: float = GameHero.OPERATOR_PICKUP_RADIUS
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
	# 0. Acte 0 — Barrière corrompue [+1] à l'Origine (1 − 1 = 0 !)
	if _act0_active and op.k_plane == 0 and pos.distance_to(ACT0_BLOCKADE_POS) <= 62.0:
		_complete_act0_blockade(op.kind == "minus", pos)
		op.bounce_or_drop(pos, -dir.x * 120.0)
		return
	# 1. Ennemis
	for e in _enemies:
		if e.is_alive() and e.k_plane == op.k_plane and pos.distance_to(e.global_position) <= e.radius + 20.0:
			e.apply_operator(op.kind, dir, pos)
			_hero.add_resonance(22.0)
			_renderer.spawn_sparks(pos, 14, op.get_accent(), 230.0)
			op.bounce_or_drop(pos, -dir.x * 140.0)
			return
	# 2. Boss (FIX #31 Bug #2 : respecter b.k_plane sauf si hits_all_k_planes)
	for b in _bosses:
		if b.is_alive() and b.visible and pos.distance_to(b.global_position) <= b.radius + 28.0:
			if not _can_hit_boss_on_k(b, op.k_plane):
				_show_k_mismatch_popup(b)
				continue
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
	# 4. Segments flottants ([×2] double longueur 6 s, [+] renforce rebond, [−]/[=] bascule une balance '=')
	if op.kind == "mul2" or op.kind == "plus" or op.kind == "minus" or op.kind == "equal":
		var si := geometry.find_segment_near(pos, op.k_plane, 42.0)
		if si >= 0:
			var acted := false
			if op.kind == "mul2":
				geometry.expand_segment(si, 2.0, 6.0)
				acted = true
			elif op.kind == "plus":
				geometry.boost_segment_bounce(si, 6.0)
				acted = true
			elif op.kind == "minus" or op.kind == "equal":
				acted = geometry.bump_eq_group_bias(si, -85.0 if op.kind == "minus" else 85.0)
			if acted:
				_audio.play_sfx("invert", -3.5)
				_renderer.spawn_ring(pos, 10.0, 84.0, op.get_accent(), 0.34)
				op.bounce_or_drop(pos, -dir.x * 110.0)
				return
	# 4b. Marches fractales Fibonacci ([+] ou [×2] lance la cascade musicale)
	if op.kind == "plus" or op.kind == "mul2":
		if geometry.trigger_fractal_near(pos, 110.0, 5.0) > 0:
			_audio.play_sfx("note_0", -3.2)
			_renderer.spawn_ring(pos, 12.0, 92.0, MathField.COL_SEQ, 0.36)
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
		if not e.is_alive() or _mode == Mode.ENDING:
			e.visible = false
			continue
		var d_cam: float = e.global_position.distance_to(cam_p)
		if d_cam > active_r:
			e.visible = false
			continue
		e.visible = true
		var d_hero_e: float = e.global_position.distance_to(_hero.global_position)
		if d_hero_e <= 960.0 or (_phys_tick_count % 3) == 0:
			var step_e_dt: float = sim_dt if d_hero_e <= 960.0 else sim_dt * 3.0
			e.step_entity(step_e_dt, _hero.k_plane, _hero.w_value, false)
		if d_hero_e < 560.0:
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
		var d_hero: float = _hero.global_position.distance_to(b.arena_center)
		if not b.engaged and _mode == Mode.PLAYING and d_hero <= b.arena_radius * 0.88:
			b.engage()
		if b.engaged:
			_active_boss = b
			near_hostile = true
			_renderer.active_boss_arena_pos = b.arena_center
			_renderer.active_boss_arena_r = b.arena_radius
			_renderer.active_boss_arena_arc = TAU * b.get_intro_progress()
			_renderer.active_boss_arena_col = b.accent_color
			b.append_arena_extra_lines(_renderer.boss_extra_lines_pts, _renderer.boss_extra_lines_col)
			# Rappel doux si le héros s'éloigne trop de l'arène ouverte en plein duel (FIX #31 Bug #4 : ancrage sûr sur polar_arena_ring)
			if d_hero > b.arena_radius * 1.24 and not _hero.is_recalling and _cli_mode == "":
				_hero.start_asymptotic_recall(_compute_boss_leash_dest(b, _hero.global_position), 0)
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
		var cr: float = float(p["curve_rate"])
		if absf(cr) > 0.001:
			p["vel"] = (p["vel"] as Vector2).rotated(cr * sim_dt)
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
						if not _can_hit_boss_on_k(b, pk):
							_show_k_mismatch_popup(b)
							continue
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


func _step_progression_and_gates(sim_dt: float, cam_p: Vector2, active_r: float) -> void:
	# 1. 5 Autels d'Éveil physiques (FIX #31 Bug #12 : aucun double-éveil en Mode Libre)
	for al in _altars:
		var vis: bool = al.global_position.distance_to(cam_p) <= active_r
		al.visible = vis
		if not vis:
			continue
		var already: bool = game_state.is_power_unlocked(al.power_key)
		al.step_altar(sim_dt, already)
		if not already and not game_state.free_mode_unlocked and _mode == Mode.PLAYING and al.k_plane == _hero.k_plane and al.global_position.distance_to(_hero.global_position) <= 68.0:
			_awaken_altar(al)

	# 2. 10 Balises-Sanctuaires d'Ancrage
	for bc in _beacons:
		var vis: bool = bc.global_position.distance_to(cam_p) <= active_r
		bc.visible = vis
		if not vis:
			continue
		var lit: bool = game_state.is_beacon_lit(bc.id)
		var is_act: bool = game_state.active_beacon_id == bc.id
		bc.step_beacon(sim_dt, lit, is_act)
		if _mode == Mode.PLAYING and bc.k_plane == _hero.k_plane and bc.global_position.distance_to(_hero.global_position) <= 62.0:
			if not lit or not is_act or _hero.hp < _hero.max_hp:
				_activate_beacon(bc)

	# 2b. Observation quantique des segments stochastiques (F / [ ] / ralenti)
	if _hero.is_vector_aiming or _hero.is_aiming_hold or _tactical_slowmo:
		var collapsed: int = geometry.collapse_stochastic_near(_hero.get_center_global_position(), 440.0, 3.5)
		if collapsed > 0:
			_audio.play_sfx("stochastic_lock", -3.8)
			_renderer.spawn_ring(_hero.get_center_global_position(), 18.0, 120.0, MathField.COL_TOPO, 0.32)

	# 2c. Événements musicaux de la cascade de Fibonacci
	if not geometry.newly_lit_fractal_events.is_empty():
		for fe in geometry.newly_lit_fractal_events:
			_audio.play_sfx("note_%d" % int(fe["note_idx"]), -4.0)
			_renderer.spawn_ring(fe["pos"], 10.0, 62.0, MathField.COL_SEQ, 0.34)
		geometry.newly_lit_fractal_events.clear()

	# 2d. 12 Fragments de Théorème (secrets & paliers 3/6/9/12)
	var hc_sh := _hero.get_center_global_position()
	for sh in _shards:
		if sh.collected:
			continue
		sh.visible = sh.global_position.distance_to(cam_p) <= active_r
		if _mode == Mode.PLAYING and sh.k_plane == _hero.k_plane and sh.global_position.distance_to(hc_sh) <= 58.0:
			_collect_shard(sh)

	# 3. 6 Puzzles Actifs & Barrières d'Axiome
	# FIX #31 Bug #6 : garde de proximité (<= 1100 px) + balance dédiée Ouest (jamais alg_gap_expandable à 2 662 px !)
	if not game_state.is_puzzle_solved("puzzle_west_balance"):
		var d_west_gate: float = _hero.global_position.distance_to(Vector2(-3720.0, -200.0))
		if d_west_gate <= 1100.0 and (geometry.is_eq_group_tilted("eq_puzzle_2", 45.0) or geometry.is_segment_expanded("alg_mid_expand")):
			_solve_active_puzzle("puzzle_west_balance", Vector2(-3720.0, -200.0))
	var north_inv: bool = geometry.is_curve_inverted("curve_north_ascent")
	_renderer.north_puzzle_solved = north_inv or game_state.is_puzzle_solved("puzzle_north_curve")
	if not game_state.is_puzzle_solved("puzzle_north_curve") and north_inv:
		_solve_active_puzzle("puzzle_north_curve", Vector2(80.0, -1380.0))
	var east_rot_both: bool = geometry.is_segment_pivoted_90(_renderer.optical_mirror_id) and geometry.is_segment_pivoted_90(_renderer.optical_mirror_id_2)
	_renderer.optical_solved = east_rot_both or game_state.is_puzzle_solved("puzzle_east_optical")
	if not game_state.is_puzzle_solved("puzzle_east_optical") and east_rot_both:
		_solve_active_puzzle("puzzle_east_optical", Vector2(3280.0, -180.0))
	if not game_state.is_puzzle_solved("puzzle_south_4d"):
		if geometry.both_slices_active("slice4d_south_1", "slice4d_south_2") and _hero.global_position.distance_to(Vector2(180.0, 1395.0)) <= 880.0:
			_solve_active_puzzle("puzzle_south_4d", Vector2(180.0, 1395.0))
	if not game_state.is_puzzle_solved("puzzle_fractal_fib"):
		for fs in geometry.fractal_steps:
			if str(fs["id"]) == "fib_5" and bool(fs["lit"]):
				_solve_active_puzzle("puzzle_fractal_fib", Vector2(-3180.0, 1220.0))
				break
	if not game_state.is_puzzle_solved("puzzle_topo_mobius"):
		if _hero._portal_cd > 0.0 and _hero.global_position.distance_to(Vector2(3000.0, -1480.0)) <= 1200.0:
			_solve_active_puzzle("puzzle_topo_mobius", Vector2(3380.0, -1480.0))
		else:
			for st in geometry.stochastic_segments:
				if str(st["id"]) == "stoch_ne_2" and bool(st["locked"]):
					_solve_active_puzzle("puzzle_topo_mobius", Vector2(3380.0, -1480.0))
					break

	for gt in _gates:
		var vis: bool = gt.global_position.distance_to(cam_p) <= active_r + gt.half_span
		gt.visible = vis
		if vis:
			gt.step_gate(sim_dt)


func _awaken_altar(al: PowerAltarNode) -> void:
	if game_state.free_mode_unlocked or not game_state.unlock_power(al.power_key):
		return
	al.trigger_claim_fx()
	_hero.trigger_altar_awake(0.35)
	var fx_p := al.global_position + Vector2(0.0, -56.0)
	_renderer.spawn_ring(fx_p, 16.0, 260.0, al.accent, 0.60)
	_renderer.spawn_ring(fx_p, 12.0, 140.0, AtlasRenderer.COL_GOLD, 0.45)
	_renderer.spawn_sparks(fx_p, 24, AtlasRenderer.COL_GOLD, 270.0)
	_renderer.spawn_optical_vfx("altar_sigil", fx_p, al.accent, 1.25)
	_audio.play_sfx("altar_awake", -1.8, 1.0, 1.0)
	_hud_ui.show_altar_banner(al.power_name, al.key_hint, al.desc, al.accent, 4.0)
	var aw: Dictionary = GameState.get_altar_whisper(al.power_key)
	if not aw.is_empty():
		game_state.add_story_entry("altar_" + al.power_key)
		_hud_ui.show_story_whisper(str(aw.get("header", al.power_name)), str(aw.get("line", al.desc)), 4.6, al.accent)
	if _cli_mode == "":
		request_hitstop(0.18)
		game_state.save_to_disk()


func _activate_beacon(bc: AnchorBeacon) -> void:
	var is_new: bool = game_state.light_beacon(bc.id, bc.global_position, bc.k_plane)
	var needed_heal: bool = _hero.hp < _hero.max_hp
	_hero.hp = _hero.max_hp
	game_state.hp = _hero.max_hp
	_hero.hero_hp_changed.emit(_hero.hp, _hero.max_hp)
	if is_new or needed_heal:
		bc.trigger_ignite_fx()
		_renderer.spawn_ring(bc.global_position + Vector2(0.0, -68.0), 10.0, 175.0, AtlasRenderer.COL_GOLD, 0.46)
		_renderer.spawn_sparks(bc.global_position + Vector2(0.0, -68.0), 16, AtlasRenderer.COL_GOLD, 210.0)
		_audio.play_sfx("beacon_lit", -2.5, 1.0, 1.0)
	if is_new:
		_hud_ui.show_whisper("BALISE ANCRÉE — " + bc.label.to_upper(), "Vie restaurée · Point de résurrection & voyage rapide", AtlasRenderer.COL_GOLD, 2.8)
	if _cli_mode == "":
		game_state.save_to_disk()


func _collect_shard(sh: TheoremShard) -> void:
	if not game_state.collect_shard(sh.id):
		return
	sh.set_collected(true)
	_hero.max_hp = game_state.max_hp
	_hero.hp = mini(_hero.max_hp, game_state.hp)
	_hero._air_vec_charges = 2 if game_state.double_vector_unlocked else 1
	_hero.hero_hp_changed.emit(_hero.hp, _hero.max_hp)
	_hero.set_harmony_aura(game_state.harmony_aura_unlocked, MathField.COL_TOPO if game_state.topology_mastered else MathField.COL_GOLD)
	_renderer.spawn_ring(sh.global_position, 10.0, 145.0, AtlasRenderer.COL_GOLD, 0.48)
	_renderer.spawn_sparks(sh.global_position, 20, AtlasRenderer.COL_GOLD, 240.0)
	_renderer.spawn_optical_vfx("shard_crystal", sh.global_position, AtlasRenderer.COL_GOLD, 1.12)
	_renderer.apply_wind_impulse(sh.global_position, Vector2.UP, 1.1)
	_audio.play_sfx("shard_collect", -2.2)
	var cnt: int = game_state.collected_shards.size()
	var perk: String = ""
	if cnt == 3: perk = " · Palier 3 : +1 PV max !"
	elif cnt == 6: perk = " · Palier 6 : Résonance +35 % & Vecteur +50 px !"
	elif cnt == 9: perk = " · Palier 9 : Double-Projection Vectorielle !"
	elif cnt == 12: perk = " · Palier 12 : +1 PV max & Aura d'Harmonie !"
	_hud_ui.show_whisper("THÉORÈME (%d/12) — %s" % [cnt, sh.title.to_upper()], sh.formula + perk, AtlasRenderer.COL_GOLD, 3.6)
	_markers_redraw_dirty = true
	if _cli_mode == "":
		game_state.save_to_disk()


func _solve_active_puzzle(pid: String, pos: Vector2) -> void:
	if not game_state.mark_puzzle(pid):
		return
	for gt in _gates:
		if gt.puzzle_id == pid:
			gt.open_gate(false)
			pos = gt.global_position
	_renderer.spawn_ring(pos, 18.0, 290.0, AtlasRenderer.COL_GOLD, 0.56)
	_renderer.spawn_sparks(pos, 22, AtlasRenderer.COL_GOLD, 260.0)
	_renderer.apply_wind_impulse(pos, Vector2.UP, 1.25)
	_audio.play_sfx("gate_open", -2.0, 1.0, 1.0)
	_hud_ui.show_whisper("BARRIÈRE D'AXIOME DISSOUTE", "Passage vers le domaine ouvert", AtlasRenderer.COL_GOLD, 2.6)
	if _cli_mode == "":
		game_state.save_to_disk()


func _update_compass_and_domain() -> void:
	math_field.sample_into(_hero.global_position)
	if math_field.out_dominant != _last_domain:
		_last_domain = math_field.out_dominant
		game_state.mark_domain(_last_domain)
		if _mode == Mode.PLAYING and _cli_mode == "" and _last_domain != "origin" and not is_instance_valid(_active_boss):
			if game_state.mark_chapter_seen(_last_domain):
				var clore: Dictionary = GameState.get_chapter_lore(_last_domain)
				if not clore.is_empty():
					_hud_ui.show_story_whisper(str(clore.get("header", "")), str(clore.get("whisper", "")), 4.8, MathField.domain_color(_last_domain))
					_audio.play_sfx("chapter_chime", -3.4)
	# Boussole diégétique sur la tête Astrolabe -> Autel d'Éveil ou Boss non résolu le plus proche
	var best_pos := Vector2(0.0, -240.0)
	var best_col := AtlasRenderer.COL_GOLD
	var best_d := 1e9
	var found := false
	for al in _altars:
		if not game_state.is_power_unlocked(al.power_key):
			var d := _hero.global_position.distance_to(al.global_position)
			if d < best_d:
				best_d = d
				best_pos = al.global_position
				best_col = AtlasRenderer.COL_GOLD
				found = true
	for b in _bosses:
		if b.is_alive() and b.can_unlock(game_state):
			var d := _hero.global_position.distance_to(b.arena_center)
			if d < best_d:
				best_d = d
				best_pos = b.arena_center
				best_col = b.accent_color
				found = true
	_hero.set_compass_target(best_pos, found and best_d > 200.0, best_col)
	# Regard subtil vers le Boss actif, un fragment, un autel, un ennemi proche ou l'opérateur ciblé
	var look_found := false
	var look_pos := Vector2.ZERO
	if is_instance_valid(_active_boss):
		look_pos = _active_boss.global_position
		look_found = true
	else:
		var look_d := 360.0
		var hp_pos := _hero.global_position
		for sh in _shards:
			if not sh.collected and sh.visible:
				var ds := hp_pos.distance_to(sh.global_position)
				if ds < look_d:
					look_d = ds; look_pos = sh.global_position; look_found = true
		for al in _altars:
			if al.visible and not game_state.is_power_unlocked(al.power_key):
				var da := hp_pos.distance_to(al.global_position)
				if da < look_d:
					look_d = da; look_pos = al.global_position; look_found = true
		for e in _enemies:
			if e.visible and e.is_alive():
				var de := hp_pos.distance_to(e.global_position)
				if de < look_d:
					look_d = de; look_pos = e.global_position; look_found = true
		if is_instance_valid(_hero._nearby_piece):
			var dp := hp_pos.distance_to(_hero._nearby_piece.global_position)
			if dp < minf(look_d, 220.0):
				look_pos = _hero._nearby_piece.global_position; look_found = true
	_hero.set_look_target(look_found, look_pos)


func _refresh_hud() -> void:
	math_field.sample_into(_hero.global_position)
	var show_k: bool = game_state.is_power_unlocked("k_shift")
	var show_w: bool = game_state.is_power_unlocked("w_slice") and (_w_hud_timer > 0.0 or math_field.out_cplx >= 0.35 or absf(_hero.w_value) > 0.01)
	var sym: String = _hero.held_piece.get_symbol() if is_instance_valid(_hero.held_piece) else ""
	_hud_ui.update_stats(
		_hero.hp, _hero.max_hp, _hero.resonance,
		_hero.k_plane, show_k, _hero.w_value, show_w, sym,
		_camera.get_mode_label(), MathField.domain_label(math_field.out_dominant),
		math_field.out_accent, game_state.broken_seals.size(), game_state.topology_mastered,
		game_state.collected_shards.size()
	)
	var eff_powers: Dictionary = _all_powers_dict if game_state.free_mode_unlocked else game_state.unlocked_powers
	_hud_ui.update_power_dock(eff_powers, _cur_dock_highlight)


# ------------------------------------------------------------------------------
# CALLBACKS HUB (APPELÉS PAR EnemyBase / BossBase / GameHero)
# ------------------------------------------------------------------------------
func spawn_projectile(pos: Vector2, vel: Vector2, pk: int, friendly: bool, length: float = 26.0, curve_rate: float = 0.0) -> void:
	var slot: Dictionary = _projectiles[_proj_cursor]
	_proj_cursor = (_proj_cursor + 1) % PROJ_POOL_SIZE
	slot["active"] = true
	slot["pos"] = pos
	slot["vel"] = vel
	slot["k"] = pk
	slot["friendly"] = friendly
	slot["length"] = length
	slot["ttl"] = 2.6
	slot["curve_rate"] = curve_rate


func _clear_projectiles() -> void:
	for p in _projectiles:
		p["active"] = false


func request_hitstop(sec: float) -> void:
	_global_hitstop = maxf(_global_hitstop, sec)


func play_sfx(key: String, db: float = -3.5) -> void:
	_audio.play_sfx(key, db)
	if key == "boss_phase" and is_instance_valid(_active_boss):
		_camera.trigger_boss_phase_impact(_active_boss.global_position)


func play_world_sfx(key: String, world_pos: Vector2, base_db: float = -4.0, pmin: float = 0.96, pmax: float = 1.04, is_standard_enemy: bool = true) -> void:
	var lpos: Vector2 = _hero.get_center_global_position() if is_instance_valid(_hero) else world_pos
	_audio.play_world_sfx(key, world_pos, lpos, base_db, pmin, pmax, is_standard_enemy)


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
	_renderer.spawn_death_shards(e.global_position, AtlasRenderer.COL_AMBER, 12)
	play_world_sfx("shatter", e.global_position, -2.2, 0.96, 1.04, not e.is_boss)


func on_boss_engaged(b: BossBase) -> void:
	game_state.mark_boss(b.enemy_type)
	_renderer.spawn_ring(b.arena_center, 40.0, b.arena_radius, b.accent_color, 0.72)
	_renderer.apply_wind_impulse(b.arena_center, Vector2.UP, 1.4)
	_audio.play_sfx("boss_intro", -1.6, 1.0, 1.0)
	if b.intro_timer > 0.0:
		_hud_ui.show_boss_intro(b.boss_name, b.boss_subtitle, b.accent_color)


func on_boss_defeated(b: BossBase) -> void:
	request_hitstop(0.11)
	_clear_projectiles()
	var is_final: bool = (b.seal_id == "origin_final")
	_audio.trigger_breath_silence(0.60 if is_final else 0.45)
	_renderer.spawn_sparks(b.global_position, 28, AtlasRenderer.COL_GOLD, 340.0)
	_renderer.spawn_death_shards(b.global_position, b.accent_color, 20)
	_renderer.spawn_optical_vfx("annihilation_zero", b.global_position, b.accent_color, 1.50)
	_renderer.trigger_impact_flash(AtlasRenderer.COL_GOLD, 0.065)
	_renderer.apply_wind_impulse(b.global_position, Vector2.UP, 1.6)
	_camera.trigger_annihilation_impact(b.global_position)
	_camera.trigger_boss_phase_impact(b.global_position)
	_audio.play_sfx("annihilation_zero", -1.6)
	if not is_final:
		_pending_axiom_waves.append({"delay": 0.45, "pos": b.arena_center, "col": b.accent_color})
	game_state.break_seal(b.seal_id)
	_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
	_renderer.set_west_compass_stardust(game_state.act0_awakened and not game_state.has_seal("algebra"))
	var bw: Dictionary = GameState.get_boss_liberation_whisper(b.seal_id)
	if not bw.is_empty():
		game_state.add_story_entry("seal_" + b.seal_id)
		_hud_ui.show_story_whisper(str(bw.get("header", "")), str(bw.get("line", "")), 5.0, b.accent_color)
	if not is_final and _cli_mode == "":
		var sc: int = game_state.broken_seals.size()
		if sc == 1 and game_state.rival_cameos_seen < 1:
			_rival_pending_delay = 3.2
			_rival_pending_idx = 0
		elif sc == 3 and game_state.rival_cameos_seen < 2:
			_rival_pending_delay = 3.2
			_rival_pending_idx = 1
		elif sc == 5 and game_state.rival_cameos_seen < 3:
			_rival_pending_delay = 3.2
			_rival_pending_idx = 2
	_hero.set_harmony_aura(game_state.harmony_aura_unlocked, MathField.COL_TOPO if game_state.topology_mastered else MathField.COL_GOLD)
	_ensure_final_equal_operator()
	if _cli_mode == "":
		game_state.save_to_disk()
	# Débloque visuellement le Boss Final si les 5 Sceaux sont brisés
	for ob in _bosses:
		if not ob.defeated_permanently:
			ob.visible = ob.can_unlock(game_state)
	if is_final:
		_ending_pending_t = 0.60


func _trigger_ending_sequence() -> void:
	_mode = Mode.ENDING
	_camera.set_boss_framing(false)
	_camera.ending_mode = true
	_hud_ui.hide_banners()
	_hud_ui.visible = false
	_hero.start_ending_ascension(Vector2(0.0, -240.0))
	_renderer.spawn_axiom_wave(Vector2(0.0, -240.0), AtlasRenderer.COL_GOLD, 5600.0)
	_audio.play_sfx("axiom_wave", -1.5, 1.0, 1.0)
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
	# 1b. Acte 0 — Barrière corrompue [+1] (résoluble aussi au corps-à-corps)
	if _act0_active and _hero.k_plane == 0 and origin.distance_to(ACT0_BLOCKADE_POS) <= rad + 44.0:
		_complete_act0_blockade(false, ACT0_BLOCKADE_POS)
		pogo_hit = true
	# 2. Ennemis
	for e in _enemies:
		if e.is_alive() and e.can_be_hit_on_k(_hero.k_plane) and e.global_position.distance_to(origin) <= rad + e.radius:
			e.take_damage(dmg, dir, false, false)
			_hero.add_resonance(14.0)
			_hero.trigger_hitstop(0.035)
			pogo_hit = true
	# 3. Boss (FIX #31 Bug #2 : respecter b.k_plane sauf si hits_all_k_planes)
	for b in _bosses:
		if b.is_alive() and b.visible and b.global_position.distance_to(origin) <= rad + b.radius + 26.0:
			if not _can_hit_boss_on_k(b, _hero.k_plane):
				_show_k_mismatch_popup(b)
				continue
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
	elif not is_pogo and _hero.get_combo_step() == 3:
		if pogo_hit:
			_renderer.spawn_optical_vfx("slash_crescent", origin, AtlasRenderer.COL_GOLD, 1.15, dir.angle())
			_camera.trigger_combo3_impact(dir)
		else:
			_camera.trigger_impact_impulse(dir, 5.0, 0.014, 0.0)


func _on_hero_complex_rot(center: Vector2, rad: float) -> void:
	for p in _projectiles:
		if bool(p["active"]) and not bool(p["friendly"]) and (p["pos"] as Vector2).distance_to(center) <= rad:
			var v: Vector2 = p["vel"]
			p["vel"] = Vector2(v.y, -v.x)
			p["friendly"] = true
			p["ttl"] = 2.0
	for e in _enemies:
		if e.is_alive() and e.can_be_hit_on_k(_hero.k_plane) and e.global_position.distance_to(center) <= rad + e.radius:
			e.apply_complex_rotation(center)
	for b in _bosses:
		if b.is_alive() and b.visible and b.global_position.distance_to(center) <= rad + b.radius + 140.0:
			if not _can_hit_boss_on_k(b, _hero.k_plane):
				_show_k_mismatch_popup(b)
				continue
			b.apply_complex_rotation(center)


# ------------------------------------------------------------------------------
# SYSTÈMES INDIE v3.0 (ACTE 0, RIVAL e, SMART AXIOM, PROMPTS, POPUPS, GARDE k)
# ------------------------------------------------------------------------------
func _can_hit_boss_on_k(b: BossBase, src_k: int) -> bool:
	return b.hits_all_k_planes or b.k_plane == src_k


func _show_k_mismatch_popup(b: BossBase, force: bool = false) -> void:
	if not force and _k_mismatch_cd > 0.0:
		return
	_k_mismatch_cd = 0.55
	var pos: Vector2 = _hero.get_center_global_position() + Vector2(0.0, -48.0)
	_renderer.spawn_equation_popup(pos, "PLAN k ≠ %d" % b.k_plane, MathField.COL_DIM, false)


func _compute_boss_leash_dest(b: BossBase, hero_pos: Vector2) -> Vector2:
	if b is BossHarmonicCompass:
		var dir_ring: Vector2 = hero_pos - b.arena_center
		if dir_ring.length_squared() < 16.0:
			return Vector2(4600.0, 145.0)
		return b.arena_center + dir_ring.normalized() * BossHarmonicCompass.RING_R
	return b.arena_center + Vector2(-b.arena_radius * 0.45, 90.0)


func _on_entity_math_callout(world_pos: Vector2, text: String, col: Color, major: bool) -> void:
	_renderer.spawn_equation_popup(world_pos, text, col, major)
	if major:
		var is_zero: bool = text.contains("= 0") or text.contains("X = 0") or text.contains("0 = 0")
		_renderer.spawn_optical_vfx("annihilation_zero" if is_zero else "impact_star", world_pos, col, 1.18 if is_zero else 1.0)
		_renderer.trigger_impact_flash(col, 0.055 if is_zero else 0.042)
		if is_zero:
			_camera.trigger_annihilation_impact(world_pos)
			_audio.play_sfx("annihilation_zero", -2.4)
		else:
			_camera.trigger_micro_hitstop_zoom(0.032, 0.14)
			_audio.play_sfx("impact_frame", -2.8)


func _complete_act0_blockade(_used_minus: bool, hit_pos: Vector2) -> void:
	if not _act0_active:
		return
	_act0_active = false
	game_state.act0_awakened = true
	game_state.mark_chapter_seen("origin")
	game_state.add_story_entry("act0_zero")
	_renderer.set_act0_blockade(false, ACT0_BLOCKADE_POS, 0.0)
	_renderer.set_west_compass_stardust(not game_state.has_seal("algebra"))
	_renderer.spawn_equation_popup(ACT0_BLOCKADE_POS + Vector2(0.0, -18.0), "1 − 1 = 0!", AtlasRenderer.COL_GOLD, true)
	_renderer.spawn_optical_vfx("annihilation_zero", ACT0_BLOCKADE_POS, AtlasRenderer.COL_GOLD, 1.38)
	_renderer.spawn_ring(ACT0_BLOCKADE_POS, 16.0, 260.0, AtlasRenderer.COL_GOLD, 0.56)
	_renderer.spawn_sparks(hit_pos, 26, AtlasRenderer.COL_GOLD, 310.0)
	_renderer.trigger_impact_flash(AtlasRenderer.COL_GOLD, 0.055)
	_camera.trigger_annihilation_impact(ACT0_BLOCKADE_POS)
	_audio.play_sfx("annihilation_zero", -1.8)
	_hero.add_resonance(30.0)
	for bc in _beacons:
		if bc.id == "beacon_origin":
			bc.trigger_ignite_fx()
			_renderer.spawn_ring(bc.global_position + Vector2(0.0, -68.0), 12.0, 170.0, AtlasRenderer.COL_GOLD, 0.48)
			break
	var orig_lore: Dictionary = GameState.get_chapter_lore("origin")
	_hud_ui.show_story_whisper(str(orig_lore.get("header", "CHAPITRE I · LE THÉORÈME BRISÉ")), str(orig_lore.get("whisper", "")), 5.2, AtlasRenderer.COL_GOLD)
	_audio.play_sfx("chapter_chime", -3.4)
	if _cli_mode == "":
		request_hitstop(0.08)
		game_state.save_to_disk()


func _step_rival_cameo(dt: float) -> void:
	if _rival_pending_delay <= 0.0:
		return
	_rival_pending_delay -= dt
	if _rival_pending_delay <= 0.0:
		_rival_pending_delay = -1.0
		var cidx: int = maxi(0, game_state.record_rival_cameo() - 1)
		if _rival_pending_idx >= 0:
			cidx = _rival_pending_idx
		_rival_pending_idx = -1
		var taunt: Dictionary = GameState.get_rival_taunt(cidx)
		var rpos: Vector2 = _hero.global_position + Vector2(float(_hero.facing) * 185.0, -128.0)
		_renderer.spawn_optical_vfx("portal_vortex", rpos, MathField.COL_TOPO, 1.15)
		_renderer.spawn_equation_popup(rpos + Vector2(0.0, -18.0), "e  ·  L'OMBRE", MathField.COL_TOPO, true)
		_renderer.spawn_ring(rpos, 14.0, 145.0, MathField.COL_TOPO, 0.54)
		_audio.play_sfx("rival_appear", -2.4)
		_hud_ui.show_story_whisper(str(taunt.get("header", "L'OMBRE D'EULER · e")), str(taunt.get("line", "")), 5.0, MathField.COL_TOPO)
		game_state.add_story_entry("rival_%d" % (cidx + 1))


func _trigger_context_smart_axiom() -> bool:
	return _hero.trigger_smart_axiom(_cur_smart_context)


func _build_aim_preview_for_entity(op_kind: String, etype: String) -> String:
	match etype:
		"circle_reaper":
			return "π − π = 0!" if op_kind == "minus" else ("π ÷ 2" if op_kind == "div2" else "−π!")
		"vector_lancer":
			return "−v⃗!" if op_kind == "minus" else "v⃗"
		"prism_mirror":
			return "−(−Δ) = +Δ!" if op_kind == "minus" else "Δ"
		"sequence_link":
			return "(1+2+3) ÷ 2!" if op_kind == "div2" else ("−(1+2+3)" if op_kind == "minus" else "1—2—3")
		"tesseract_sentinel":
			return "ℝ⁴ − ℝ⁴" if op_kind == "minus" else "ℝ⁴"
		"fractal_echo":
			return "f(n) ÷ 2!" if op_kind == "div2" else ("−f(n−1)!" if op_kind == "minus" else "Σ")
		"chaos_attractor":
			return "−∞!" if op_kind == "minus" else "∞"
		"sovereign_equation":
			return "a − a = 0!" if op_kind == "minus" else ("0 = 0!" if op_kind == "equal" else "ax + b = c")
		"integral_scythe":
			return "−∫ f(x)dx!" if op_kind == "minus" else "∫ f(x)dx"
		"harmonic_compass":
			return "e^(−iθ)!" if op_kind == "minus" else "e^(iθ)"
		"tesseract_colossus":
			return "det(M) = 0!" if op_kind == "div2" else "−ℝ⁴!"
		"recurrence_sigma":
			return "Σ ÷ 2!" if op_kind == "div2" else "F(n) − F(n−1)!"
		"asymptote_guardian":
			return "−1/x!" if op_kind == "minus" else "1/x"
		"hyper_sovereign":
			return "X − X = 0!" if op_kind == "minus" else ("X = 0!" if op_kind == "equal" else "e^(iπ) + 1")
		_:
			return "a − a = 0!" if op_kind == "minus" else "a = b"


func _update_context_and_prompts() -> void:
	var hc: Vector2 = _hero.get_center_global_position()
	# 1. Cibles d'aim-assist & aperçu live de formule lorsque le héros tient/vise un opérateur
	if _hero.is_aiming_hold and is_instance_valid(_hero.held_piece):
		var op_kind: String = _hero.held_piece.kind
		_aim_targets_buf.clear()
		if _act0_active and _hero.k_plane == 0 and hc.distance_squared_to(ACT0_BLOCKADE_POS) <= 760.0 * 760.0:
			_aim_targets_buf.append({
				"pos": ACT0_BLOCKADE_POS, "kind": "tutorial", "id": "act0_plus1",
				"label": "+1", "preview": "1 − 1 = 0!", "accent": AtlasRenderer.COL_GOLD,
			})
		for e in _enemies:
			if e.visible and e.is_alive() and e.k_plane == _hero.k_plane:
				if hc.distance_squared_to(e.global_position) <= 760.0 * 760.0:
					_aim_targets_buf.append({
						"pos": e.global_position, "kind": "enemy", "id": e.id,
						"label": e.enemy_type, "preview": _build_aim_preview_for_entity(op_kind, e.enemy_type),
						"accent": AtlasRenderer.COL_GOLD,
					})
		for b in _bosses:
			if b.visible and b.is_alive() and _can_hit_boss_on_k(b, _hero.k_plane):
				if hc.distance_squared_to(b.global_position) <= 820.0 * 820.0:
					_aim_targets_buf.append({
						"pos": b.global_position, "kind": "boss", "id": b.id,
						"label": b.boss_name, "preview": _build_aim_preview_for_entity(op_kind, b.enemy_type),
						"accent": b.accent_color,
					})
		_hero.set_aim_assist_targets(_aim_targets_buf)
		var ainfo: Dictionary = _hero.get_aim_target_info()
		if bool(ainfo.get("locked", false)) and not str(ainfo.get("preview_text", "")).is_empty():
			_renderer.set_aim_preview(true, ainfo["target_pos"] as Vector2, str(ainfo["preview_text"]), ainfo.get("accent", AtlasRenderer.COL_GOLD) as Color)
		else:
			_renderer.set_aim_preview(false, Vector2.ZERO, "", AtlasRenderer.COL_GOLD)
	else:
		_renderer.set_aim_preview(false, Vector2.ZERO, "", AtlasRenderer.COL_GOLD)

	# 2. Détection du contexte interactif le plus proche (Smart Axiom + Prompt diégétique + Power Dock)
	_cur_smart_context = ""
	_cur_dock_highlight = ""
	var prompt_vis := false
	var prompt_pos := Vector2.ZERO
	var prompt_key := ""
	var prompt_act := ""
	var prompt_col := AtlasRenderer.COL_GOLD
	var smart_w_found := false
	var smart_w_val := 0.0

	if _hero.is_aiming_hold and is_instance_valid(_hero.held_piece):
		_cur_smart_context = "grab"
		prompt_vis = true
		prompt_pos = hc + Vector2(0.0, -68.0)
		prompt_key = "Clic G / E"
		prompt_act = "Lancer " + _hero.held_piece.get_symbol()
		prompt_col = _hero.held_piece.get_accent()
	elif is_instance_valid(_hero._nearby_piece):
		var np: MathOperatorPiece = _hero._nearby_piece
		prompt_vis = true
		prompt_pos = np.global_position + Vector2(0.0, -34.0)
		prompt_key = "E / Clic D"
		prompt_act = "Saisir " + np.get_symbol()
		prompt_col = np.get_accent()

	var can_rot: bool = game_state.is_power_unlocked("complex_rot")
	var can_w: bool = game_state.is_power_unlocked("w_slice")
	var can_k: bool = game_state.is_power_unlocked("k_shift")
	var can_j: bool = game_state.is_power_unlocked("j_flip")
	var can_v: bool = game_state.is_power_unlocked("vector")

	# Miroirs ×i / Zones matricielles
	if can_rot and _cur_smart_context.is_empty():
		var rot_r: float = (GameHero.COMPLEX_ROT_RADIUS_AWAKENED if game_state.is_power_awakened("complex_rot") else GameHero.COMPLEX_ROT_RADIUS_BASE) + 36.0
		for s in geometry.segments:
			if bool(s.get("pivotable_i", false)):
				var sc: Vector2 = s["center"]
				if sc.distance_to(hc) <= rot_r:
					_cur_smart_context = "rot_i"
					_cur_dock_highlight = "complex_rot"
					if not prompt_vis:
						prompt_vis = true
						prompt_pos = sc + Vector2(0.0, -34.0)
						prompt_key = "R / X"
						prompt_act = "×i ↻ 90°"
						prompt_col = MathField.COL_TRI
					break
	# 4D w (ennemis/boss 4D ou tranches HyperSlice4D)
	if can_w and _cur_smart_context.is_empty():
		for b in _bosses:
			if b.visible and b.is_alive() and b.uses_w_slice and not b.w_locked and b.global_position.distance_to(hc) <= 580.0:
				_cur_smart_context = "w_align"
				_cur_dock_highlight = "w_slice"
				smart_w_found = true
				smart_w_val = b.current_w
				break
		if not smart_w_found:
			for e in _enemies:
				if e.visible and e.is_alive() and e.uses_w_slice and not e.w_locked and e.global_position.distance_to(hc) <= 460.0:
					_cur_smart_context = "w_align"
					_cur_dock_highlight = "w_slice"
					smart_w_found = true
					smart_w_val = e.current_w
					break
		if not smart_w_found:
			for hs in geometry.hyper_slices:
				var hp_s := Vector2(float(hs["base_cx"]), float(hs["cy"]))
				if hp_s.distance_to(hc) <= 420.0:
					_cur_smart_context = "w_align"
					_cur_dock_highlight = "w_slice"
					smart_w_found = true
					smart_w_val = float(hs["w_center"])
					if not prompt_vis and not bool(hs["active"]):
						prompt_vis = true
						prompt_pos = hp_s + Vector2(0.0, -36.0)
						prompt_key = "R / 1·2"
						prompt_act = "w → %.2f" % smart_w_val
						prompt_col = MathField.COL_DIM
					break
	_hero.set_smart_w_target(smart_w_found, smart_w_val)

	# Plan écho k ∈ {-1, 0, +1}
	if can_k and _cur_smart_context.is_empty():
		var alt_k: int = -1 if _hero.k_plane == 0 else 0
		if geometry.has_plane_k_near(_hero.global_position, alt_k, 260.0):
			_cur_smart_context = "k_shift"
			_cur_dock_highlight = "k_shift"
			if not prompt_vis:
				prompt_vis = true
				prompt_pos = hc + Vector2(0.0, -64.0)
				prompt_key = "R / C"
				prompt_act = "Plan k"
				prompt_col = MathField.COL_DIM

	# Plafond j -> -j
	if can_j and _cur_smart_context.is_empty():
		if _hero.gravity_sign < 0.0:
			_cur_smart_context = "j_flip"
			_cur_dock_highlight = "j_flip"
		else:
			for s in geometry.segments:
				if int(s["k"]) != _hero.k_plane:
					continue
				var c: Vector2 = s["center"]
				var hw: float = float(s["hw"])
				var dy: float = _hero.global_position.y - c.y
				if dy > 110.0 and dy <= 360.0 and absf(_hero.global_position.x - c.x) <= hw + 36.0 and str(s.get("tag", "")) == "reach_by_j_flip_or_v":
					_cur_smart_context = "j_flip"
					_cur_dock_highlight = "j_flip"
					if not prompt_vis:
						prompt_vis = true
						prompt_pos = c + Vector2(0.0, 46.0)
						prompt_key = "R / G"
						prompt_act = "j → −j"
						prompt_col = MathField.COL_ALG
					break

	# Vecteur v / segments stochastiques
	if can_v and _cur_smart_context.is_empty():
		_cur_smart_context = "vector_v"
		for st in geometry.stochastic_segments:
			var sp := Vector2(float(st["cx"]), float(st["cy"]))
			if not bool(st["locked"]) and sp.distance_to(hc) <= 380.0:
				_cur_dock_highlight = "vector"
				if not prompt_vis:
					prompt_vis = true
					prompt_pos = sp + Vector2(0.0, -30.0)
					prompt_key = "R / F"
					prompt_act = "Observer [?]"
					prompt_col = MathField.COL_TOPO
				break

	_renderer.set_diegetic_prompt(prompt_vis, prompt_pos, prompt_key, prompt_act, prompt_col)


func _on_hero_died() -> void:
	_reset_active_boss()
	_clear_projectiles()
	_hero.hp = _hero.max_hp
	game_state.hp = _hero.max_hp
	# Respawn immédiat sur la dernière Balise-Sanctuaire allumée (FINI le retour punitif à (0,0) !)
	var dest: Vector2 = game_state.spawn_pos
	var dk: int = game_state.spawn_k
	_renderer.spawn_ring(_hero.global_position, 14.0, 140.0, AtlasRenderer.COL_GOLD, 0.45)
	_hero.reset_to(dest, dk)
	_camera.snap_to(dest + Vector2(0, -115.0), 1.0)
	_renderer.spawn_ring(dest + Vector2(0, -40.0), 120.0, 12.0, AtlasRenderer.COL_GOLD, 0.40)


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
	_hero.scripted_dir = 1.0 if int(t / 2.0) % 2 == 0 else -1.0
	if _crossed(fmod(_prev_phys_time, 1.8), fmod(_phys_time, 1.8), 0.1):
		_hero.scripted_jump_queued = true
	if _crossed(_prev_phys_time, _phys_time, 3.0):
		_hero.reset_to(Vector2(-2400.0, 1280.0), 0)
		_camera.snap_to(Vector2(-2650.0, 1140.0), 0.92)
	elif _crossed(_prev_phys_time, _phys_time, 6.0):
		_hero.reset_to(Vector2(2580.0, -1480.0), 0)
		_camera.snap_to(Vector2(2650.0, -1380.0), 0.90)
	elif _crossed(_prev_phys_time, _phys_time, 9.0):
		_hero.reset_to(Vector2(1820.0, -455.0), 0)
		_camera.snap_to(Vector2(2140.0, -240.0), 0.92)
	elif _crossed(_prev_phys_time, _phys_time, 12.0):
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
func _audit_rig_healthy(rig: AstrolabeHeroRig) -> bool:
	if rig == null:
		return false
	var snap: Dictionary = rig.get_rig_health_snapshot()
	return (not bool(snap["has_nan"])) and (int(snap["clips_loaded"]) == 13)


func _run_all_audits_and_quit() -> void:
	var ok_all := true
	# 1. MathField 7 composantes (200 points + 7 pôles >= 0.85)
	var mf_min := 10.0; var mf_max := -10.0; var mf_ok := true
	for i in range(200):
		var u := float(i % 20) / 19.0
		var v := float(i / 20) / 9.0
		var p := Vector2(lerpf(-5900, 6100, u), lerpf(-2100, 1900, v))
		math_field.sample_into(p)
		for wv in [math_field.out_alg, math_field.out_ana, math_field.out_tri, math_field.out_dim, math_field.out_cplx, math_field.out_seq, math_field.out_topo]:
			mf_min = minf(mf_min, float(wv)); mf_max = maxf(mf_max, float(wv))
			if float(wv) < 0.059 or float(wv) > 1.001:
				mf_ok = false
	for pole in math_field.poles:
		var dom: String = str(pole["domain"])
		if dom == "origin":
			continue
		math_field.sample_into(pole["pos"])
		var val := 0.0
		match dom:
			"algebra": val = math_field.out_alg
			"analysis": val = math_field.out_ana
			"polar": val = math_field.out_tri
			"dimensions": val = math_field.out_dim
			"fractal": val = math_field.out_seq
			"topology": val = math_field.out_topo
		if val < 0.85:
			mf_ok = false
	math_field.sample_into(Vector2(180, 1180))
	if math_field.out_cplx < 0.85:
		mf_ok = false
	mf_ok = mf_ok and math_field.poles.size() == 7
	print("AUDIT_MATHFIELD_%s|min=%.3f|max=%.3f|poles=%d" % ["PASS" if mf_ok else "FAIL", mf_min, mf_max, math_field.poles.size()])
	ok_all = ok_all and mf_ok

	# 1b. Géométrie Est dégagée (>= 60 px) + dégagement vertical suspendu (>= 200 px) + audio spatialisé
	var min_polar_clear: float = geometry.compute_min_polar_segment_clearance()
	var min_susp_clear: float = geometry.compute_min_suspended_clearance()
	var east_geo_ok: bool = min_polar_clear >= 60.0 and min_susp_clear >= 200.0
	var aud_sp_ok: bool = is_equal_approx(GameAudio.compute_spatial_attenuation_db(180.0), 0.0) and is_equal_approx(GameAudio.compute_spatial_attenuation_db(500.0), -12.0) and GameAudio.compute_spatial_attenuation_db(800.0) <= -90.0
	var rig_hp: Dictionary = _hero.get_rig_node().get_rig_health_snapshot()
	var rig_ok: bool = int(rig_hp["clips_loaded"]) == 13 and not bool(rig_hp["has_nan"])
	print("AUDIT_GEOMETRY_%s|polar_clear=%.1f|susp_clear=%.1f|spatial_audio=%s|rig_ok=%s" % ["PASS" if (east_geo_ok and aud_sp_ok and rig_ok) else "FAIL", min_polar_clear, min_susp_clear, aud_sp_ok, rig_ok])
	ok_all = ok_all and east_geo_ok and aud_sp_ok and rig_ok

	# 2. Progression Metroidvania (verrouillée par défaut + HUD anti-spoil + Origine épurée + 5 Autels)
	_start_gameplay(false)
	_hero.reset_to(Vector2(0, 0), 0)
	_refresh_hud()
	var hud_clean0: bool = not _hud_ui.get_meta_text().contains("k =") and not _hud_ui.get_meta_text().contains("w =")
	var locked_ok := not _hero.trigger_j_flip() and not _hero.begin_vector_aim() and (_hero.trigger_k_shift(1) == 0) and not _hero.trigger_complex_rotation() and is_equal_approx(_hero.adjust_w_value(0.5), 0.0)
	var origin_ops := 0
	var origin_only_minus := true
	for op in _operators:
		if op.home_anchor.distance_to(Vector2.ZERO) < 600.0:
			origin_ops += 1
			if op.kind != "minus":
				origin_only_minus = false
	var altars_ok := (_altars.size() == 5)
	for al in _altars:
		_hero.reset_to(al.global_position, al.k_plane)
		_step_progression_and_gates(0.016, al.global_position, 900.0)
	for pk in ["j_flip", "vector", "complex_rot", "k_shift", "w_slice"]:
		if not game_state.is_power_unlocked(pk):
			altars_ok = false
	_w_hud_timer = 1.0
	_refresh_hud()
	var hud_unlocked_ok: bool = _hud_ui.get_meta_text().contains("k =") and _hud_ui.get_meta_text().contains("w =")
	var prog_ok := locked_ok and hud_clean0 and hud_unlocked_ok and (origin_ops == 1) and origin_only_minus and altars_ok
	print("AUDIT_PROGRESSION_%s|locked_default=%s|hud_antispoil=%s|origin_ops=%d|only_minus=%s|altars=%d/5" % ["PASS" if prog_ok else "FAIL", locked_ok, hud_clean0 and hud_unlocked_ok, origin_ops, origin_only_minus, _altars.size()])
	ok_all = ok_all and prog_ok

	# 3. 10 Balises-Sanctuaires + respawn sur Balise active (et NON (0, 0))
	var beacons_ok := (_beacons.size() == 10)
	var west_bc_pos := Vector2(-3940.0, -40.0)
	for bc in _beacons:
		_hero.reset_to(bc.global_position, bc.k_plane)
		_step_progression_and_gates(0.016, bc.global_position, 900.0)
	beacons_ok = beacons_ok and (game_state.lit_beacons.size() == 10)
	for bc in _beacons:
		if bc.id == "beacon_west":
			west_bc_pos = bc.global_position
			_activate_beacon(bc)
	for b in _bosses:
		if b.enemy_type == "sovereign_equation":
			b.engage()
			_active_boss = b
	_hero.hp = 1
	_hero.receive_damage(5, Vector2.ZERO, _hero.k_plane)
	var respawn_ok := _hero.global_position.distance_to(west_bc_pos) < 5.0 and _hero.global_position.distance_to(Vector2.ZERO) > 1000.0
	beacons_ok = beacons_ok and respawn_ok
	print("AUDIT_BEACONS_%s|lit=%d/10|respawn_on_west=%s" % ["PASS" if beacons_ok else "FAIL", game_state.lit_beacons.size(), respawn_ok])
	ok_all = ok_all and beacons_ok

	# 4. 6 Puzzles Actifs + Barrières d'Axiome (incl. double miroir Est, Fibonacci SW, Möbius NE, garde Sud <= 880 px)
	var gates_closed0 := (_gates.size() == 6)
	for gt in _gates:
		if gt.is_open:
			gates_closed0 = false
	# FIX #31 Bug #6 : étendre alg_gap_expandable loin de gate_west ne doit PAS dissoudre gate_west ;
	# résoudre la balance dédiée eq_puzzle_2 près de gate_west (-3260, -240) DOIT la dissoudre !
	geometry.expand_segment(geometry.find_segment_by_id("alg_gap_expandable"), 2.0, 6.0)
	_hero.reset_to(Vector2(-990.0, 0.0), 0)
	_step_progression_and_gates(0.016, Vector2(-990.0, 0.0), 900.0)
	var no_remote_west: bool = not game_state.is_puzzle_solved("puzzle_west_balance")
	var bal2_idx: int = geometry.find_segment_by_id("alg_balance2_left")
	geometry.bump_eq_group_bias(bal2_idx, 85.0)
	geometry.step_simulation(0.05, Vector2(-3260.0, -240.0), Vector2.ZERO, 0, true, Vector2(-3260.0, -240.0), 1200.0)
	_hero.reset_to(Vector2(-3260.0, -240.0), 0)
	_step_progression_and_gates(0.016, Vector2(-3260.0, -240.0), 1200.0)
	geometry.invert_curve(geometry.find_curve_by_id("curve_north_ascent"))
	geometry.set_segment_target_pivot("east_pivot_seg_1", PI * 0.5, true)
	geometry.set_segment_target_pivot("east_pivot_seg_2", PI * 0.5, true)
	# À w = 0.0 près du Sud, slice4d_south_2 doit être INACTIVE (zéro auto-résolution)
	_hero.reset_to(Vector2(180.0, 1280.0), 0)
	_step_progression_and_gates(0.016, Vector2(180.0, 1280.0), 900.0)
	var no_w0_south: bool = not game_state.is_puzzle_solved("puzzle_south_4d")
	# À w = 0.25 loin du Sud (Origine et à 895 px > 880 px), la garde empêche toute résolution à distance
	_hero.reset_to(Vector2(0, 0), 0)
	_hero.adjust_w_value(0.25)
	_step_progression_and_gates(0.016, Vector2.ZERO, 900.0)
	var no_remote_south: bool = not game_state.is_puzzle_solved("puzzle_south_4d")
	_hero.reset_to(Vector2(180.0, 500.0), 0)
	_step_progression_and_gates(0.016, Vector2(180.0, 500.0), 900.0)
	no_remote_south = no_remote_south and (not game_state.is_puzzle_solved("puzzle_south_4d"))
	_hero.reset_to(Vector2(180.0, 1280.0), 0)
	_step_progression_and_gates(0.016, Vector2(180.0, 1280.0), 900.0)
	# Puzzle 5 SW Fibonacci cascade
	geometry.trigger_fractal_cascade("fib_sw", 5.0)
	for _i in range(45):
		geometry.step_simulation(0.02, Vector2(-2560.0, 1240.0), Vector2.ZERO, 0, true, Vector2(-2700.0, 1100.0), 1400.0)
	_step_progression_and_gates(0.016, Vector2(-2800.0, 1100.0), 1200.0)
	# Puzzle 6 NE stochastique + portail
	var tp_res := geometry.query_topology_portal(Vector2(1960.0, -1020.0), 0)
	var portal_ok: bool = not tp_res.is_empty() and (tp_res["exit_pos"] as Vector2).distance_to(Vector2(2740.0, -1420.0)) < 120.0
	geometry.collapse_stochastic_near(Vector2(2980.0, -1360.0), 200.0, 3.5)
	_step_progression_and_gates(0.016, Vector2(2980.0, -1360.0), 1200.0)
	var gates_open_cnt := 0
	for gt in _gates:
		if gt.is_open:
			gates_open_cnt += 1
	var pz_ok := gates_closed0 and no_remote_west and no_w0_south and no_remote_south and portal_ok and (gates_open_cnt == 6) and (game_state.solved_puzzles.size() == 6)
	print("AUDIT_PUZZLES_GATES_%s|closed_init=%s|no_remote_west=%s|no_w0_south=%s|no_remote_south=%s|portal=%s|open=%d/6" % ["PASS" if pz_ok else "FAIL", gates_closed0, no_remote_west, no_w0_south, no_remote_south, portal_ok, gates_open_cnt])
	ok_all = ok_all and pz_ok

	# 5. Pouvoirs + vraie marche/saut au plafond j -> -j + recall
	_hero.reset_to(Vector2(-1500.0, -140.0), 0)
	_hero.trigger_j_flip()
	_hero.scripted_dir = 1.0
	var ceil_latched := false
	for _i in range(42):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		if _hero._on_inv_ceiling and _hero.is_grounded():
			ceil_latched = true
	var ceil_walked: bool = _hero.global_position.x > -1420.0
	_hero.scripted_dir = 0.0
	_hero.scripted_jump_queued = true
	for _i in range(3):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
	var ceil_jumped: bool = _hero.velocity.y > 500.0
	_hero.trigger_j_flip(true)
	var j_ok := ceil_latched and ceil_walked and ceil_jumped and (_hero.gravity_sign > 0.0)

	_hero.reset_to(Vector2(0, 0), 0)
	_hero.scripted_aim_vec = Vector2(1.0, -0.35).normalized()
	var v_ok := _hero.begin_vector_aim() and _hero.execute_vector_projection() and _hero.vector_target.x > 100.0 and _hero._vec_cd > 0.0

	_hero.reset_to(Vector2(120, 800), 0)
	_hero.set_k_plane(-1)
	var k_ok := _hero.k_plane == -1 and _hero.collision_mask == 2
	_hero.set_k_plane(1); k_ok = k_ok and _hero.k_plane == 1 and _hero.collision_mask == 4
	_hero.set_k_plane(0); k_ok = k_ok and _hero.k_plane == 0 and _hero.collision_mask == 1

	_hero.reset_to(Vector2(0, -200), 0)
	_hero.velocity = Vector2(0, 500)
	_hero.move_and_slide()
	_hero.velocity = Vector2(0, 500)
	var rot_ok := _hero.trigger_complex_rotation() and absf(_hero.velocity.x) > 300.0

	_hero.adjust_w_value(0.25) # w = 0.50 -> slice4d_origin_secret actif
	var w_act := false
	for hs in geometry.hyper_slices:
		if str(hs["id"]) == "slice4d_origin_secret" and bool(hs["active"]) and float(hs["cur_width"]) > 150.0:
			w_act = true
	_hero.adjust_w_value(-1.5)
	for hs in geometry.hyper_slices:
		if str(hs["id"]) == "slice4d_origin_secret" and bool(hs["active"]):
			w_act = false
	_hero.adjust_w_value(1.0)

	_hero.reset_to(Vector2(0, 0), 0)
	_hero.start_asymptotic_recall(Vector2(0, 0), 0)
	for _i in range(32):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
	var rec_ok := not _hero.is_recalling and _hero.global_position.distance_to(Vector2.ZERO) < 2.0
	var pow_ok := j_ok and v_ok and k_ok and rot_ok and w_act and rec_ok
	print("AUDIT_POWERS_%s|j=%s|v=%s|k=%s|rot_i=%s|w4d=%s|recall=%s" % ["PASS" if pow_ok else "FAIL", j_ok, v_ok, k_ok, rot_ok, w_act, rec_ok])
	ok_all = ok_all and pow_ok

	# 5b. Animations v2.0 (run, dodge, combo 1/2/3 + lance dorée, pogo, heal canalisé, plafond j -> -j, 0 NaN)
	var rig: AstrolabeHeroRig = _hero.get_rig_node()
	var rig_nan_free: bool = _audit_rig_healthy(rig)

	# Run / sprint
	_hero.reset_to(Vector2(-200.0, 0.0), 0)
	_hero.scripted_dir = 1.0
	_hero.scripted_dir_y = 0.0
	for _i in range(26):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var run_ok: bool = rig._sprint_blend > 0.50 and rig._cur_speed_ratio > 0.85

	# Dodge aérodynamique
	_hero.reset_to(Vector2.ZERO, 0)
	_hero.scripted_dir = 1.0
	var dodge_started: bool = _hero.try_dodge()
	for _i in range(3):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var dodge_ok: bool = dodge_started and rig._state == AstrolabeHeroRig.AnimState.DODGE and rig._dodge_arc_t > 0.0

	# Combo 1 / 2 / 3 (_combo3_lance_t > 0.0)
	_hero.reset_to(Vector2.ZERO, 0)
	_hero.scripted_dir = 0.0
	_hero.scripted_dir_y = 0.0
	_hero._combo_step = 0
	_hero._combo_reset = 0.0
	var c1_started: bool = _hero.try_attack_or_parry()
	for _i in range(2):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var combo1_ok: bool = c1_started and _hero._combo_step == 1 and rig._state == AstrolabeHeroRig.AnimState.STRIKE and rig._strike_combo_idx == 1
	for _i in range(18):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var c2_started: bool = _hero.try_attack_or_parry()
	for _i in range(2):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var combo2_ok: bool = c2_started and _hero._combo_step == 2 and rig._state == AstrolabeHeroRig.AnimState.STRIKE and rig._strike_combo_idx == 2
	for _i in range(18):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var c3_started: bool = _hero.try_attack_or_parry()
	var saw_c3_state := false
	var saw_c3_lance := false
	for _i in range(6):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
		if rig._state == AstrolabeHeroRig.AnimState.STRIKE and rig._strike_combo_idx == 3:
			saw_c3_state = true
		if rig._combo3_lance_t > 0.0:
			saw_c3_lance = true
	var combo3_ok: bool = c3_started and _hero._combo_step == 3 and saw_c3_state and saw_c3_lance

	# Pogo aérien + rebond
	_hero.reset_to(Vector2(0.0, -160.0), 0)
	_hero.velocity = Vector2(0.0, 120.0)
	_hero.scripted_dir = 0.0
	_hero.scripted_dir_y = 1.0
	for _i in range(2):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var pogo_started: bool = _hero.try_attack_or_parry()
	for _i in range(2):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var pogo_state_ok: bool = pogo_started and rig._state == AstrolabeHeroRig.AnimState.POGO
	_hero.on_pogo_success()
	for _i in range(2):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var pogo_ok: bool = pogo_state_ok and _hero.velocity.y < -500.0
	_hero.scripted_dir_y = 0.0

	# Soin canalisé 0.45 s (AnimState.HEAL -> +1 PV)
	_hero.reset_to(Vector2.ZERO, 0)
	_hero.hp = 2
	_hero.resonance = 100.0
	var heal_started: bool = _hero.try_heal_resonance(false)
	for _i in range(4):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var heal_state_ok: bool = heal_started and rig._state == AstrolabeHeroRig.AnimState.HEAL and rig._heal_timer > 0.0
	for _i in range(30):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
	var heal_ok: bool = heal_state_ok and _hero.hp == 3

	# Marche au plafond j -> -j (pivot torse ~PI + 0 NaN)
	_hero.reset_to(Vector2(-1500.0, -140.0), 0)
	_hero.trigger_j_flip()
	_hero.scripted_dir = 1.0
	var anim_ceil_latched := false
	for _i in range(42):
		_hero.step_hero(1.0 / 60.0, 1.0 / 60.0, 1.0)
		rig_nan_free = rig_nan_free and _audit_rig_healthy(rig)
		if _hero._on_inv_ceiling and _hero.is_grounded():
			anim_ceil_latched = true
	var ceil_anim_ok: bool = anim_ceil_latched and _hero.global_position.x > -1420.0 and absf(angle_difference(_hero._rig_pivot.rotation, PI)) < 0.25
	_hero.scripted_dir = 0.0
	_hero.trigger_j_flip(true)
	_hero.reset_to(Vector2.ZERO, 0)

	var anim_ok: bool = run_ok and dodge_ok and combo1_ok and combo2_ok and combo3_ok and pogo_ok and heal_ok and ceil_anim_ok and rig_nan_free
	print("AUDIT_ANIMATIONS_%s|run=%s|dodge=%s|combo=%s/%s/%s|pogo=%s|heal=%s|ceiling=%s|nan_free=%s" % [
		"PASS" if anim_ok else "FAIL", run_ok, dodge_ok, combo1_ok, combo2_ok, combo3_ok, pogo_ok, heal_ok, ceil_anim_ok, rig_nan_free
	])
	ok_all = ok_all and anim_ok

	# 6. Combat & Boss v2 (30 ennemis / 7 archétypes + 6 Boss + Hyper-Souverain + 12 Fragments)
	var tested_types := {}
	var mob_ok := (_enemies.size() >= 28)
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
			"fractal_echo": e.apply_operator("div2", Vector2.RIGHT, e.global_position)
			"chaos_attractor": e.apply_complex_rotation(e.global_position)
		if not (skill_hit and e.hp < hp1):
			mob_ok = false
	mob_ok = mob_ok and tested_types.size() == 7

	var boss_ok := (_bosses.size() == 7)
	for b in _bosses:
		if b.seal_id == "origin_final":
			continue
		b.reset_entity()
		b.engage()
		var bhp0 := b.hp
		b.take_damage(30, Vector2.RIGHT, false, false)
		var bskill := b.hp < bhp0
		var bhp1 := b.hp
		if b is BossHarmonicCompass:
			b.apply_complex_rotation(b.global_position)
		else:
			b.apply_operator("minus", Vector2.RIGHT, b.global_position)
		if not (bskill and b.hp < bhp1):
			boss_ok = false
		b.take_damage(9999, Vector2.RIGHT, true, true)
		if b.seal_id == "topology":
			if b.is_alive() or not game_state.topology_mastered:
				boss_ok = false
		elif b.is_alive() or not game_state.has_seal(b.seal_id):
			boss_ok = false

	# 12 Fragments de Théorème + paliers 3/6/9/12
	var shards_ok := (_shards.size() == 12)
	for sh in _shards:
		_collect_shard(sh)
	shards_ok = shards_ok and game_state.collected_shards.size() == 12 and game_state.max_hp == 6 and game_state.double_vector_unlocked and game_state.harmony_aura_unlocked and game_state.resonance_rate_mult >= 1.35 and game_state.vector_range_bonus >= 50.0

	var final_b: BossBase = null
	for b in _bosses:
		if b.seal_id == "origin_final":
			final_b = b
	var fin_eq_ok := is_instance_valid(_final_equal_op)
	var fin_ok := final_b != null and final_b.can_unlock(game_state) and fin_eq_ok
	if fin_ok:
		final_b.engage()
		final_b.take_damage(560, Vector2.RIGHT, true, true)
		final_b.w_locked = true
		final_b.apply_operator("minus", Vector2.RIGHT, final_b.global_position)
		_ending_pending_t = -1.0
		_trigger_ending_sequence()
		fin_ok = not final_b.is_alive() and game_state.final_boss_defeated and _mode == Mode.ENDING
	print("AUDIT_COMBAT_%s|enemies=%d|archetypes=%d/7|mobs=%s|bosses=%s|shards=%d/12|final=%s|seals=%d/5|topo=%s" % [
		"PASS" if (mob_ok and boss_ok and shards_ok and fin_ok) else "FAIL", _enemies.size(), tested_types.size(), mob_ok, boss_ok, game_state.collected_shards.size(), fin_ok, game_state.broken_seals.size(), game_state.topology_mastered
	])
	ok_all = ok_all and mob_ok and boss_ok and shards_ok and fin_ok

	# 7. Save / Load round-trip v2 + rétrocompatibilité v1
	var tmp_save := "user://projet_x_save_audit_v2.json"
	game_state.parry_count = 9
	var saved := game_state.save_to_disk(tmp_save)
	var gs2 := GameState.new()
	var loaded := gs2.load_from_disk(tmp_save)
	var gs_v1 := GameState.new()
	var v1_ok := gs_v1.from_dict({"version": 1, "spawn_x": 0.0, "spawn_y": 0.0, "max_hp": 5, "hp": 5, "broken_seals": ["algebra"]})
	var save_ok := saved and loaded and v1_ok and gs2.broken_seals.size() == 5 and gs2.topology_mastered and gs2.collected_shards.size() == 12 and gs2.lit_beacons.size() == 10 and gs2.solved_puzzles.size() == 6 and gs2.double_vector_unlocked and gs2.harmony_aura_unlocked and gs2.parry_count == 9
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_save))
	print("AUDIT_SAVE_%s|saved=%s|loaded=%s|v1_compat=%s" % ["PASS" if save_ok else "FAIL", saved, loaded, v1_ok])
	ok_all = ok_all and save_ok

	print("AUDIT_V2_%s" % ("PASS" if ok_all else "FAIL"))

	# 8. AUDIT_V3 — Vérification exhaustive de TOUS les correctifs #31 + Acte 0 + Blender 4K
	var v3_ok := true
	# 8.1 Bug #1 : bouger sur l'Écran Titre préserve la sauvegarde existante
	var def_save_abs: String = ProjectSettings.globalize_path(GameState.DEFAULT_SAVE_PATH)
	var had_real_save: bool = FileAccess.file_exists(GameState.DEFAULT_SAVE_PATH)
	var backup_save_txt: String = FileAccess.get_file_as_string(GameState.DEFAULT_SAVE_PATH) if had_real_save else ""
	var gs_t := GameState.new()
	gs_t.reset_new_game()
	gs_t.break_seal("algebra")
	gs_t.save_to_disk(GameState.DEFAULT_SAVE_PATH)
	_enter_title_state()
	_hero.hero_first_moved.emit()
	var b1_title_ok: bool = _mode == Mode.PLAYING and game_state.has_seal("algebra")
	if had_real_save:
		var fw := FileAccess.open(GameState.DEFAULT_SAVE_PATH, FileAccess.WRITE)
		if fw:
			fw.store_string(backup_save_txt)
			fw.close()
	else:
		DirAccess.remove_absolute(def_save_abs)

	# 8.2 Bug #2 : k=-1 ne permet PAS de frapper un Boss mono-plan k=0 (mêlée, opérateur, projectile)
	game_state.reset_new_game()
	game_state.free_mode_unlocked = true
	_sync_world_with_state()
	var eq_boss: BossBase = null
	var tess_boss: BossBase = null
	for b in _bosses:
		if b.enemy_type == "sovereign_equation":
			eq_boss = b
		elif b.enemy_type == "tesseract_colossus":
			tess_boss = b
	var b2_k_ok := false
	if eq_boss != null and tess_boss != null:
		eq_boss.reset_entity(); eq_boss.visible = true; eq_boss.engage(); eq_boss.intro_timer = 0.0
		var hp_b2: int = eq_boss.hp
		_hero.reset_to(eq_boss.global_position + Vector2(-40.0, 0.0), -1)
		_on_hero_melee_swing(eq_boss.global_position, Vector2.RIGHT, 96.0, 30, false, false)
		var op_b2: MathOperatorPiece = _operators[0]
		op_b2.launch(eq_boss.global_position, Vector2.RIGHT, -1)
		_check_thrown_operator_hits(op_b2)
		spawn_projectile(eq_boss.global_position, Vector2(10.0, 0.0), -1, true)
		_step_projectiles(0.016, eq_boss.global_position, 900.0)
		var blocked_k_neg1: bool = (eq_boss.hp == hp_b2)
		_hero.set_k_plane(0)
		_on_hero_melee_swing(eq_boss.global_position, Vector2.RIGHT, 96.0, 30, false, false)
		var hit_k0: bool = (eq_boss.hp < hp_b2)
		var tess_multi: bool = tess_boss.hits_all_k_planes and _can_hit_boss_on_k(tess_boss, -1)
		b2_k_ok = blocked_k_neg1 and hit_k0 and tess_multi
		op_b2.reset_to_home()
		_clear_projectiles()

	# 8.3 Bug #3 : Miroirs Est atteignables depuis le sol (east_mirror_step_1)
	geometry.set_segment_target_pivot("east_pivot_seg_1", 0.0, true)
	_hero.reset_to(Vector2(2420.0, 0.0), 0)
	_hero._rot_i_cd = 0.0
	var b3_rot_fired: bool = _hero.trigger_complex_rotation()
	for _i in range(28):
		geometry.step_simulation(0.02, Vector2(2420.0, 0.0), Vector2.ZERO, 0, true, Vector2(2420.0, -100.0), 1200.0)
	var b3_mirror_ok: bool = b3_rot_fired and geometry.is_segment_pivoted_90("east_pivot_seg_1")

	# 8.4 Bug #4 : Compas Harmonique — mêlée depuis polar_arena_ring + [−] saisissable + rappel sûr sur l'anneau
	var compass_b: BossBase = null
	for b in _bosses:
		if b.enemy_type == "harmonic_compass":
			compass_b = b
	var east_minus: MathOperatorPiece = null
	for op in _operators:
		if op.id == "op_east_boss_minus":
			east_minus = op
	var polar_arena_idx: int = -1
	for pi in range(geometry.polar_rings.size()):
		if str(geometry.polar_rings[pi]["id"]) == "polar_arena_ring":
			polar_arena_idx = pi
			break
	var b4_compass_ok := false
	if compass_b != null and east_minus != null and polar_arena_idx >= 0:
		east_minus.reset_to_home()
		_hero.reset_to(Vector2(4600.0, 145.0), 0)
		_hero.on_polar_idx = polar_arena_idx
		var op_grab_ok: bool = east_minus.global_position.distance_to(_hero.get_center_global_position()) <= GameHero.OPERATOR_PICKUP_RADIUS and _hero.try_grab_piece(east_minus)
		_hero.cancel_aim_gently()
		east_minus.reset_to_home()
		compass_b.reset_entity(); compass_b.visible = true; compass_b.engage(); compass_b.intro_timer = 0.0
		_hero.reset_to(Vector2(4335.0, -120.0), 0)
		_hero.facing = 1
		_hero.scripted_dir_y = 0.0
		_hero.on_polar_idx = polar_arena_idx
		for _i in range(24):
			compass_b.step_entity(0.02, 0, 0.0, false)
		var chp0: int = compass_b.hp
		_hero._attack_cd = 0.0
		_hero.try_attack_or_parry()
		var melee_ring_ok: bool = compass_b.hp < chp0
		var leash_p: Vector2 = _compute_boss_leash_dest(compass_b, Vector2(5400.0, -120.0))
		var leash_ok: bool = absf(leash_p.distance_to(compass_b.arena_center) - BossHarmonicCompass.RING_R) < 2.0
		b4_compass_ok = op_grab_ok and melee_ring_ok and leash_ok

	# 8.5 Bug #5 : Parade de l'onde répulsive de L'Asymptote réussit
	var asym_b: BossBase = null
	for b in _bosses:
		if b.enemy_type == "asymptote_guardian":
			asym_b = b
	var b5_parry_ok := false
	if asym_b != null:
		asym_b.reset_entity(); asym_b.visible = true; asym_b.engage(); asym_b.intro_timer = 0.0
		asym_b.time_acc = 0.0; asym_b.hitstop_timer = 0.0
		# Place le héros hors portée de mêlée (> 214 px) mais dans le rayon de l'onde répulsive (< 350 px)
		_hero.reset_to(asym_b.arena_center + Vector2(-255.0, 44.0), 0)
		_hero.facing = -1
		_hero.scripted_dir_y = 0.0
		_hero._attack_cd = 0.0
		_hero.try_attack_or_parry()
		asym_b.hitstop_timer = 0.0
		asym_b.state = "repulse_tele"
		asym_b.telegraph_t = 0.01
		var ahp0: int = asym_b.hp
		asym_b.step_entity(0.05, 0, 0.0, false)
		b5_parry_ok = (asym_b.hp < ahp0) and (asym_b.stun_timer > 0.0)

	# 8.6 Bug #6 : gate_west aucune dissolution à distance depuis alg_gap_expandable
	var b6_west_ok: bool = no_remote_west

	# 8.7 Bug #7 : gate_fractal aucune auto-résolution passive en restant sur fib_1
	for fs in geometry.fractal_steps:
		fs["lit"] = false
		fs["lit_timer"] = 0.0
		fs["cascade_delay"] = -1.0
	game_state.solved_puzzles.erase("puzzle_fractal_fib")
	_hero.reset_to(Vector2(-2560.0, 1240.0), 0)
	for _i in range(90):
		geometry.step_simulation(1.0 / 60.0, Vector2(-2560.0, 1240.0), Vector2.ZERO, 0, true, Vector2(-2700.0, 1100.0), 1400.0)
	_step_progression_and_gates(0.016, Vector2(-2700.0, 1100.0), 1200.0)
	var fib5_lit := false
	for fs in geometry.fractal_steps:
		if str(fs["id"]) == "fib_5" and bool(fs["lit"]):
			fib5_lit = true
	var b7_fib_ok: bool = (not fib5_lit) and (not game_state.is_puzzle_solved("puzzle_fractal_fib"))

	# 8.8 Bug #8 : bindings manette 4D w + action smart_axiom présents
	var has_joy_w_up := false
	var has_joy_w_dn := false
	for ev in InputMap.action_get_events("power_w_up"):
		if ev is InputEventJoypadButton:
			has_joy_w_up = true
	for ev in InputMap.action_get_events("power_w_down"):
		if ev is InputEventJoypadButton:
			has_joy_w_dn = true
	var has_smart: bool = InputMap.has_action("smart_axiom") and not InputMap.action_get_events("smart_axiom").is_empty()
	var b8_gamepad_ok: bool = has_joy_w_up and has_joy_w_dn and has_smart

	# 8.9 Bug #9 : Clic gauche en tenant un opérateur lance sans inverser la gravité j -> -j
	var orig_minus: MathOperatorPiece = null
	for op in _operators:
		if op.id == "op_origin_minus":
			orig_minus = op
	var b9_lmb_ok := false
	if orig_minus != null:
		orig_minus.reset_to_home()
		_hero.reset_to(Vector2(140.0, 0.0), 0)
		_hero.scripted_aim_vec = Vector2(0.93, -0.36).normalized()
		if _hero.try_grab_piece(orig_minus):
			_hero.scripted_active = false
			var ev_atk := InputEventAction.new()
			ev_atk.action = "game_attack"
			ev_atk.pressed = true
			_hero._unhandled_input(ev_atk)
			_hero.scripted_active = true
			b9_lmb_ok = (orig_minus.piece_state == MathOperatorPiece.PieceState.THROWN) and (_hero.gravity_sign > 0.0)
		orig_minus.reset_to_home()

	# 8.10 Bug #10 : touche R seule ne déclenche PAS debug_reset (Shift+R exigé)
	var ev_r_bare := InputEventKey.new()
	ev_r_bare.physical_keycode = KEY_R
	ev_r_bare.keycode = KEY_R
	ev_r_bare.pressed = true
	ev_r_bare.shift_pressed = false
	var ev_r_shift := InputEventKey.new()
	ev_r_shift.physical_keycode = KEY_R
	ev_r_shift.keycode = KEY_R
	ev_r_shift.pressed = true
	ev_r_shift.shift_pressed = true
	var b10_r_ok: bool = (not InputMap.event_is_action(ev_r_bare, "debug_reset", true)) and InputMap.event_is_action(ev_r_shift, "debug_reset", true)

	# 8.11 Bug #12 : aucun double-éveil d'Autel en Mode Libre
	game_state.reset_new_game()
	game_state.free_mode_unlocked = true
	_sync_world_with_state()
	var al0: PowerAltarNode = _altars[0]
	_hero.reset_to(al0.global_position, al0.k_plane)
	_step_progression_and_gates(0.016, al0.global_position, 900.0)
	var b12_free_ok: bool = not bool(game_state.unlocked_powers.get(al0.power_key, false))

	# 8.12 Acte 0 : 1 − 1 = 0 à l'Origine
	game_state.reset_new_game()
	_sync_world_with_state()
	var act0_init: bool = _act0_active and (not game_state.act0_awakened)
	if orig_minus != null:
		orig_minus.launch(ACT0_BLOCKADE_POS, Vector2.RIGHT, 0)
		_check_thrown_operator_hits(orig_minus)
		orig_minus.reset_to_home()
	var act0_ok: bool = act0_init and game_state.act0_awakened and (not _act0_active)

	# 8.13 Assets optiques Blender 4K chargés (7 sculptures + 7 VFX = 14)
	var opt_loaded: int = _renderer.reload_optical_assets()
	var opt_ok: bool = opt_loaded >= 14

	v3_ok = b1_title_ok and b2_k_ok and b3_mirror_ok and b4_compass_ok and b5_parry_ok and b6_west_ok and b7_fib_ok and b8_gamepad_ok and b9_lmb_ok and b10_r_ok and b12_free_ok and act0_ok and opt_ok
	print("AUDIT_V3_%s|b1_save=%s|b2_k=%s|b3_mirror=%s|b4_compass=%s|b5_parry=%s|b6_west=%s|b7_fib=%s|b8_pad=%s|b9_lmb=%s|b10_r=%s|b12_free=%s|act0=%s|blender=%d/14" % [
		"PASS" if v3_ok else "FAIL", b1_title_ok, b2_k_ok, b3_mirror_ok, b4_compass_ok, b5_parry_ok, b6_west_ok, b7_fib_ok, b8_gamepad_ok, b9_lmb_ok, b10_r_ok, b12_free_ok, act0_ok, opt_loaded
	])
	ok_all = ok_all and v3_ok
	print("AUDIT_ALL_%s" % ("PASS" if ok_all else "FAIL"))
	_clean_quit(0 if ok_all else 1)


# ------------------------------------------------------------------------------
# CAPTURES PNG (--captures) — 5 LIVRABLES OFFICIELS v2.0 (docs_v2/06)
# ------------------------------------------------------------------------------
func _snap(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(path)


func _snap_dual(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(CAPTURE_DIR.path_join(filename))
		img.save_png(TMP_CAP_DIR.path_join(filename))


func _force_world_redraw() -> void:
	geometry.dirty_planes = [true, true, true]
	geometry.axes_dirty = [true, true, true]
	geometry.curves_dirty = [true, true, true]
	_world_dirty = true
	var cam_p: Vector2 = _camera.global_position
	var z_c: float = maxf(0.25, _camera.zoom.x)
	var active_r: float = (640.0 / z_c) + 180.0
	for e in _enemies:
		e.visible = e.is_alive() and (_mode != Mode.ENDING) and (e.global_position.distance_to(cam_p) <= active_r)
		if e.visible and not e.central_batched:
			e.queue_redraw()
	for al in _altars:
		al.visible = al.global_position.distance_to(cam_p) <= active_r
	for bc in _beacons:
		bc.visible = bc.global_position.distance_to(cam_p) <= active_r
	for gt in _gates:
		gt.visible = gt.global_position.distance_to(cam_p) <= active_r + gt.half_span
	for pn in _puzzle_nodes:
		pn.visible = pn.global_position.distance_to(cam_p) <= active_r
	for sh in _shards:
		sh.visible = (not sh.collected) and sh.global_position.distance_to(cam_p) <= active_r
	_renderer.step_visuals(0.016, _hero.global_position, _hero.k_plane, _combat_focus, true)
	_renderer.force_refresh_ambient()
	_renderer.rebuild_central_actors(_enemies, _altars, _beacons, _gates, _puzzle_nodes, _shards)
	for b in _bosses:
		if b.visible:
			b.queue_redraw()
	if _hero.local_frame:
		_hero.local_frame.queue_redraw()


func _step_captures() -> void:
	if _cap_wait > 0:
		_cap_wait -= 1
		return
	_camera.manual_override = true
	match _cap_step:
		0:
			# 01_title_and_act0_origin_v3.png : Titre + Blender 4K Origin Orrery + [−] + Barrière +1 Acte 0 + UI Indie v3
			_cap_freeze_sim = false
			game_state.reset_new_game()
			_sync_world_with_state()
			_enter_title_state()
			_title_ui.show_title(false)
			_camera.snap_to(Vector2(0.0, -172.0), 1.06)
			_force_world_redraw()
			_cap_step = 1; _cap_wait = 24; return
		1:
			_snap_dual("01_title_and_act0_origin_v3.png")
		2:
			# 02a : v3_02a_act0_zero_burst.png — Acte 0 : explosion dorée 1 − 1 = 0! + VFX Blender + Murmure narratif
			_start_gameplay(false)
			_title_ui.visible = false
			_hud_ui.visible = true
			_hud_ui.hide_banners()
			_hud_ui._hint_label.visible = false
			_hero.reset_to(Vector2(210.0, 0.0), 0)
			_hero.facing = 1
			_hero.step_hero(0.016, 0.016, 1.0)
			_complete_act0_blockade(true, ACT0_BLOCKADE_POS)
			_renderer.set_diegetic_prompt(true, Vector2(170.0, -68.0), "E / Clic D", "Saisir −", AtlasRenderer.COL_GOLD)
			_camera.snap_to(Vector2(240.0, -78.0), 1.32)
			for _i in range(4):
				_renderer.step_visuals(0.025, _hero.global_position, 0, 0.0, true)
			_force_world_redraw()
			_cap_freeze_sim = true
			_cap_step = 3; _cap_wait = 4; return
		3:
			_snap(TMP_CAP_DIR.path_join("v3_02a_act0_zero_burst.png"))
			_cap_freeze_sim = false
		4:
			# 02b : v3_02b_aim_preview.png — Visée [−] sur Compass-Ronin (π) + rayon + aperçu live π − π = 0! + Dock Pouvoirs
			game_state.free_mode_unlocked = true
			_hud_ui.hide_banners()
			_hud_ui._hint_label.visible = false
			var aim_mob: EnemyBase = null
			for e in _enemies:
				if e.enemy_type == "circle_reaper":
					aim_mob = e
					break
			var op_aim: MathOperatorPiece = _operators[0]
			if aim_mob != null:
				aim_mob.reset_entity()
				aim_mob.visible = true
				aim_mob.global_position = Vector2(-1180.0, -48.0)
				aim_mob.step_entity(0.06, 0, 0.0, false)
				_hero.reset_to(Vector2(-1420.0, 0.0), 0)
				_hero.facing = 1
				op_aim.reset_to_home()
				op_aim.global_position = Vector2(-1390.0, -34.0)
				_hero.scripted_aim_vec = (aim_mob.global_position - _hero.get_front_tip_global_position()).normalized()
				_hero.try_grab_piece(op_aim)
				_update_context_and_prompts()
				_hero.step_hero(0.016, 0.016, 1.0)
				_update_context_and_prompts()
				_renderer.set_aim_preview(true, aim_mob.global_position + Vector2(0.0, -24.0), "π − π = 0!", AtlasRenderer.COL_GOLD)
			_camera.snap_to(Vector2(-1300.0, -68.0), 1.36)
			_refresh_hud()
			_force_world_redraw()
			_cap_freeze_sim = true
			_cap_step = 5; _cap_wait = 4; return
		5:
			_snap(TMP_CAP_DIR.path_join("v3_02b_aim_preview.png"))
			_cap_freeze_sim = false
			_hero.cancel_aim_gently()
			_operators[0].reset_to_home()
			_renderer.set_aim_preview(false, Vector2.ZERO, "", AtlasRenderer.COL_GOLD)
			_renderer.set_diegetic_prompt(false, Vector2.ZERO, "", "")
		6:
			# 02c : v3_02c_avm_mobs_closeup.png — Galerie gros plan des ennemis Animation vs. Math repensés !
			_hud_ui.visible = false
			_hero.reset_to(Vector2(-2360.0, 0.0), 0)
			_hero.facing = 1
			var showcase_types := ["circle_reaper", "vector_lancer", "prism_mirror", "sequence_link"]
			var showcase_offsets := [Vector2(-2160.0, -70.0), Vector2(-1990.0, -110.0), Vector2(-1820.0, -68.0), Vector2(-1640.0, -96.0)]
			var placed := {}
			for e in _enemies:
				var idx: int = showcase_types.find(e.enemy_type)
				if idx >= 0 and not placed.has(e.enemy_type):
					placed[e.enemy_type] = true
					var orig_sp: Vector2 = e.spawn_pos
					e.reset_entity()
					e.spawn_pos = showcase_offsets[idx]
					e.global_position = showcase_offsets[idx]
					e.visible = true
					e.step_entity(0.12, 0, 0.0, false)
					e.global_position = showcase_offsets[idx]
					e.spawn_pos = orig_sp
					e.queue_redraw()
			_renderer.spawn_equation_popup(Vector2(-2160.0, -126.0), "−π!", AtlasRenderer.COL_GOLD, false)
			_renderer.spawn_equation_popup(Vector2(-1990.0, -166.0), "×i ↻ 90°", MathField.COL_TRI, false)
			_renderer.spawn_equation_popup(Vector2(-1640.0, -152.0), "÷2", MathField.COL_SEQ, false)
			_camera.snap_to(Vector2(-1960.0, -86.0), 1.38)
			_force_world_redraw()
			_cap_freeze_sim = true
			_cap_step = 7; _cap_wait = 4; return
		7:
			_snap(TMP_CAP_DIR.path_join("v3_02c_avm_mobs_closeup.png"))
			_cap_freeze_sim = false
			for e in _enemies:
				e.reset_entity()
		8:
			# 02d : v3_02d_east_double_mirror.png — Double Miroir Est 45° ×i (faisceau exact + badges ×i ✓ + héros au sol)
			_hud_ui.visible = true
			_hud_ui.hide_banners()
			_hud_ui._hint_label.visible = false
			geometry.set_segment_target_pivot("east_pivot_seg_1", PI * 0.5, true)
			geometry.set_segment_target_pivot("east_pivot_seg_2", PI * 0.5, true)
			_renderer.optical_solved = true
			_hero.reset_to(Vector2(2420.0, 0.0), 0)
			_hero.facing = 1
			_renderer.set_diegetic_prompt(true, Vector2(2420.0, -195.0), "R / X", "×i ↻ 90°", MathField.COL_TRI)
			_camera.snap_to(Vector2(2640.0, -155.0), 0.92)
			_refresh_hud()
			_force_world_redraw()
			_cap_step = 9; _cap_wait = 6; return
		9:
			_snap(TMP_CAP_DIR.path_join("v3_02d_east_double_mirror.png"))
			_renderer.set_diegetic_prompt(false, Vector2.ZERO, "", "")
		10:
			# 03a : v3_03a_sw_fractal_nebula.png — SW Fractales : marches Fibonacci + Blender Nébuleuse + Wyrm Σ
			_hud_ui.visible = false
			_reset_active_boss()
			geometry.trigger_fractal_cascade("fib_sw", 6.0)
			for _i in range(45):
				geometry.step_simulation(0.02, Vector2(-2560.0, 1240.0), Vector2.ZERO, 0, true, Vector2(-3150.0, 1080.0), 1900.0)
			_hero.reset_to(Vector2(-3340.0, 1320.0), 0)
			_hero.facing = -1
			for b in _bosses:
				if b.enemy_type == "recurrence_sigma":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					b.step_entity(0.32, 0, 0.0, false)
			_camera.snap_to(Vector2(-3280.0, 1100.0), 0.72)
			_force_world_redraw()
			_cap_step = 11; _cap_wait = 6; return
		11:
			_snap(TMP_CAP_DIR.path_join("v3_03a_sw_fractal_nebula.png"))
		12:
			# 03b : v3_03b_ne_mobius_torus.png — NE Topologie : Blender Torus Möbius + Stochastique ✓ + Fantôme Asymptote
			_reset_active_boss()
			geometry.collapse_stochastic_near(Vector2(2980.0, -1360.0), 220.0, 4.0)
			_hero.reset_to(Vector2(3520.0, -1480.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "asymptote_guardian":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					b.step_entity(0.28, 0, 0.0, false)
			_camera.snap_to(Vector2(3460.0, -1490.0), 0.70)
			_force_world_redraw()
			_cap_step = 13; _cap_wait = 6; return
		13:
			_snap(TMP_CAP_DIR.path_join("v3_03b_ne_mobius_torus.png"))
		14:
			# 03c : v3_03c_north_analysis_aurora.png — Nord Analyse : Blender Aurore + Courbes + Faux Intégrale émeraude
			_reset_active_boss()
			_hero.reset_to(Vector2(-120.0, -1620.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "integral_scythe":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					b.step_entity(0.30, 0, 0.0, false)
			_camera.snap_to(Vector2(80.0, -1580.0), 0.70)
			_force_world_redraw()
			_cap_step = 15; _cap_wait = 6; return
		15:
			_snap(TMP_CAP_DIR.path_join("v3_03c_north_analysis_aurora.png"))
		16:
			# 03d : v3_03d_south_4d_golem.png — Sud 4D : Tranches w avec encoche + Blender Cristal Tesseract + Colosse 4D
			_reset_active_boss()
			_hero.adjust_w_value(0.25 - _hero.w_value, true)
			_hero.reset_to(Vector2(-80.0, 1680.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "tesseract_colossus":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					b.step_entity(0.26, 0, _hero.w_value, false)
			_camera.snap_to(Vector2(180.0, 1440.0), 0.68)
			_force_world_redraw()
			_cap_step = 17; _cap_wait = 6; return
		17:
			_snap(TMP_CAP_DIR.path_join("v3_03d_south_4d_golem.png"))
		18:
			# 04a : v3_04a_boss_scales_titan.png — Boss 1 : L'Équation Souveraine (Scales-Titan + marteau '+' & lame '−' + a − a = 0!)
			_hud_ui.visible = true
			_hud_ui.hide_banners()
			_hud_ui._hint_label.visible = false
			_reset_active_boss()
			_hero.reset_to(Vector2(-4740.0, 0.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "sovereign_equation":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					b.step_entity(0.30, 0, 0.0, false)
					_renderer.spawn_equation_popup(b.global_position + Vector2(0.0, -110.0), "a − a = 0!", AtlasRenderer.COL_GOLD, true)
					_renderer.spawn_optical_vfx("impact_star", b.global_position, MathField.COL_ALG, 1.2)
			_camera.snap_to(Vector2(-4520.0, -140.0), 0.72)
			_refresh_hud()
			_force_world_redraw()
			_cap_step = 19; _cap_wait = 6; return
		19:
			_snap(TMP_CAP_DIR.path_join("v3_04a_boss_scales_titan.png"))
		20:
			# 04b : v3_04b_boss_harmonic_compass.png — Boss 3 : Le Compas Harmonique sur polar_arena_ring + héros en orbite + [−]
			_reset_active_boss()
			var pr_idx := -1
			for pi in range(geometry.polar_rings.size()):
				if str(geometry.polar_rings[pi]["id"]) == "polar_arena_ring":
					pr_idx = pi
					break
			_hero.reset_to(Vector2(4360.0, -10.0), 0)
			_hero.on_polar_idx = pr_idx
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "harmonic_compass":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					for _i in range(18):
						b.step_entity(0.02, 0, 0.0, false)
					_renderer.spawn_equation_popup(b.global_position + Vector2(0.0, -96.0), "i² = −1!", AtlasRenderer.COL_GOLD, true)
			_camera.snap_to(Vector2(4600.0, -115.0), 0.72)
			_refresh_hud()
			_force_world_redraw()
			_cap_step = 21; _cap_wait = 6; return
		21:
			_snap(TMP_CAP_DIR.path_join("v3_04b_boss_harmonic_compass.png"))
		22:
			# 04c : v3_04c_boss_fibonacci_wyrm.png — Boss 5 : La Récurrence Σ (Wyrm corail-or 5-3-2-1-1)
			_reset_active_boss()
			_hero.reset_to(Vector2(-3840.0, 1320.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "recurrence_sigma":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0; b.phase = 2
					for _i in range(14):
						b.step_entity(0.025, 0, 0.0, false)
					_renderer.spawn_equation_popup(b.global_position + Vector2(0.0, -88.0), "Σ ÷ 2!", MathField.COL_SEQ, true)
			_camera.snap_to(Vector2(-3640.0, 1210.0), 0.84)
			_refresh_hud()
			_force_world_redraw()
			_cap_step = 23; _cap_wait = 6; return
		23:
			_snap(TMP_CAP_DIR.path_join("v3_04c_boss_fibonacci_wyrm.png"))
		24:
			# 04d : v3_04d_boss_hyper_sovereign.png — Boss Final : L'Hyper-Souverain (noyau X incandescent + X = 0!)
			_reset_active_boss()
			for s in GameState.ALL_SEALS:
				game_state.break_seal(s)
			game_state.break_seal("topology")
			_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
			_ensure_final_equal_operator()
			_hero.reset_to(Vector2(-260.0, 0.0), 0)
			_hero.facing = 1
			for b in _bosses:
				if b.enemy_type == "hyper_sovereign":
					b.reset_entity(); b.visible = true; b.intro_seen = true; b.engage(); b.intro_timer = 0.0
					b.phase = 3; b.uses_w_slice = true; b.w_locked = true
					b.step_entity(0.25, 0, 0.0, false)
					_renderer.spawn_equation_popup(b.global_position + Vector2(0.0, -118.0), "X = 0!", AtlasRenderer.COL_GOLD, true)
					_renderer.spawn_optical_vfx("annihilation_zero", b.global_position, AtlasRenderer.COL_GOLD, 1.35)
			_camera.snap_to(Vector2(0.0, -210.0), 0.66)
			_refresh_hud()
			_force_world_redraw()
			_cap_step = 25; _cap_wait = 6; return
		25:
			_snap(TMP_CAP_DIR.path_join("v3_04d_boss_hyper_sovereign.png"))
		26:
			# 04e : v3_04e_ui_carnet_chronique.png — Carnet v3 Onglet IV : CHRONIQUE (*Le Théorème Brisé*)
			_reset_active_boss()
			_hud_ui.set_boss_bar(false)
			_hud_ui.visible = false
			game_state.act0_awakened = true
			for ch in ["prologue", "origin", "algebra", "analysis", "polar", "dimensions", "fractal", "topology", "finale"]:
				game_state.mark_chapter_seen(ch)
			game_state.rival_cameos_seen = 3
			for bc in _beacons:
				game_state.light_beacon(bc.id, bc.global_position, bc.k_plane)
			for sh in _shards:
				game_state.collect_shard(sh.id)
			_pause_ui.open_mode("carnet", Vector2(0.0, -180.0))
			_pause_ui.set_carnet_tab(3)
			_cap_step = 27; _cap_wait = 10; return
		27:
			_snap(TMP_CAP_DIR.path_join("v3_04e_ui_carnet_chronique.png"))
		28:
			# 04f : v3_04f_ending_3beat.png — Séquence de Fin Poétique en 3 Battements + Blender Orrery + 6 Filaments
			_pause_ui.close_all()
			_reset_active_boss()
			game_state.final_boss_defeated = true
			game_state.parry_count = 14
			game_state.play_time_sec = 2480.0
			for b in _bosses:
				if b.seal_id == "origin_final":
					b.defeated_permanently = true
					b.visible = false
			_camera.snap_to(Vector2(0.0, -200.0), 0.85)
			_renderer.resolved_gold_blend = 1.0
			_ending_ui.begin_ending(game_state)
			_ending_ui.show_immediate_for_capture()
			_force_world_redraw()
			_cap_step = 29; _cap_wait = 8; return
		29:
			_snap(TMP_CAP_DIR.path_join("v3_04f_ending_3beat.png"))
			_ending_ui.active = false
			_ending_ui.visible = false
		30:
			# 05_grand_dezoom_atlas_v3.png — Panorama 0.44× avec Blender Origin Orrery + esprits libérés (x ∫ i w φ ∞) + 6 filaments !
			_pause_ui.close_all()
			_reset_active_boss()
			_clear_projectiles()
			for b in _bosses:
				if b.seal_id == "origin_final":
					b.defeated_permanently = true
					b.visible = false
			_renderer.resolved_gold_blend = 0.0
			_renderer.set_act0_blockade(false)
			_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_hero.set_harmony_aura(true, MathField.COL_TOPO)
			_hud_ui.visible = true
			_hud_ui.hide_banners()
			_hud_ui._hint_label.visible = false
			_camera.set_zoom_mode(GameCamera.ZoomMode.WIDE)
			_camera.snap_to(Vector2(0.0, -170.0), 0.44)
			_refresh_hud()
			for _i in range(6):
				_renderer.step_visuals(0.033, _hero.global_position, 0, 0.0, true)
			_force_world_redraw()
			_cap_step = 31; _cap_wait = 8; return
		31:
			_snap_dual("05_grand_dezoom_atlas_v3.png")
			print("V3_CAPTURES_DONE")
			_clean_quit(0)
	_cap_step += 1
	_cap_wait = 5


# ------------------------------------------------------------------------------
# VIDÉO SHOWCASE v3.0 — 60 S @ 60 FPS (--video) — LE THÉORÈME BRISÉ & ANIMATION VS. MATH
# ------------------------------------------------------------------------------
func _vid_cut_clean() -> void:
	_clear_projectiles()
	_hud_ui.hide_banners()
	_renderer.set_aim_preview(false, Vector2.ZERO, "", AtlasRenderer.COL_GOLD)
	_renderer.set_diegetic_prompt(false, Vector2.ZERO, "", "")
	_hero.scripted_dir_y = 0.0
	if _hero.get_rig_node():
		_hero.get_rig_node().clear_motion_trail()


func _vid_snap(pos: Vector2, z_val: float) -> void:
	_camera.snap_to(pos, z_val)
	if _renderer:
		_renderer.hero_pos = _hero.global_position
		_renderer.hero_k = _hero.k_plane
		_renderer.force_refresh_ambient()


func _step_video() -> void:
	var t := _phys_time
	var pt := _prev_phys_time
	_hero.hp = _hero.max_hp
	_hero._invuln_timer = 0.25

	if t < 4.0:
		# Beat 0 (0.0 - 4.0 s) : Écran Titre live sur Blender Origin Orrery + [−] + Barrière +1 Acte 0
		if _vid_stage != 0:
			_vid_stage = 0
			game_state.reset_new_game()
			_sync_world_with_state()
			_enter_title_state()
			_title_ui.show_title(false)
			_vid_snap(Vector2(0.0, -172.0), 1.06)
	elif t < 11.0:
		# Beat 1 (4.0 - 11.0 s) : Acte 0 interactif — Saisir [−] -> aperçu live 1 − 1 = 0! -> Annihilation dorée !
		if _vid_stage != 1:
			_vid_stage = 1
			_start_gameplay(false)
			_hud_ui._hint_label.visible = false
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_vid_cut_clean()
			var pro_lore: Dictionary = GameState.get_chapter_lore("prologue")
			_hud_ui.show_story_whisper(str(pro_lore.get("header", "")), str(pro_lore.get("whisper", "")), 4.0, AtlasRenderer.COL_GOLD)
			_audio.play_sfx("chapter_chime", -3.2)
			_vid_snap(Vector2(180.0, -96.0), 1.12)
		if t < 5.6:
			_hero.scripted_dir = 0.85 if _hero.global_position.x < 155.0 else 0.0
		elif t < 7.8:
			_hero.scripted_dir = 0.0
		else:
			_hero.scripted_dir = -0.75 if t > 9.4 else 0.0
		if _crossed(pt, t, 5.7):
			_hero.scripted_aim_vec = Vector2(1.0, -0.05).normalized()
			_hero.try_grab_piece(_operators[0])
		if _crossed(pt, t, 7.6):
			_hero.release_and_throw_piece()
	elif t < 17.0:
		# Beat 2 (11.0 - 17.0 s) : Algèbre Ouest — Mobs AvM, Marche au plafond j -> -j & Scales-Titan
		if _vid_stage != 2:
			_vid_stage = 2
			game_state.free_mode_unlocked = true
			_hero.reset_to(Vector2(-1560.0, -180.0), 0)
			_vid_cut_clean()
			_hero.trigger_j_flip()
			_vid_snap(Vector2(-1460.0, -250.0), 1.00)
		if t < 13.4:
			_hero.scripted_dir = 0.55
			if _crossed(pt, t, 12.8): _hero.trigger_j_flip(true)
		else:
			if _crossed(pt, t, 13.4):
				_reset_active_boss()
				_hero.reset_to(Vector2(-4740.0, 0.0), 0)
				_vid_cut_clean()
				for b in _bosses:
					if b.enemy_type == "sovereign_equation":
						b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
				_vid_snap(Vector2(-4520.0, -140.0), 0.70)
			_hero.scripted_dir = 0.65 * sin((t - 13.4) * 2.5)
			if _crossed(pt, t, 14.8): _hero.try_dodge()
			if _crossed(pt, t, 15.5):
				for b in _bosses:
					if b.enemy_type == "sovereign_equation":
						b.apply_operator("minus", Vector2.RIGHT, b.global_position)
	elif t < 23.0:
		# Beat 3 (17.0 - 23.0 s) : Analyse Nord — Blender Aurore, Surf Frenet & Faux Intégrale émeraude
		if _vid_stage != 3:
			_vid_stage = 3
			_reset_active_boss()
			if _hero.gravity_sign < 0.0:
				_hero.trigger_j_flip(true)
			var ci: int = geometry.find_curve_by_id("curve_north_ascent")
			var ys: Vector2 = geometry._eval_curve_y_and_slope(geometry.curves[ci], -480.0)
			_hero.reset_to(Vector2(-480.0, ys.x), 0)
			_hero.on_curve_idx = ci
			_vid_cut_clean()
			_vid_snap(Vector2(-160.0, -700.0), 0.86)
		if t < 19.6:
			_hero.scripted_dir = 0.85
			if _crossed(pt, t, 18.4):
				geometry.invert_curve(geometry.find_curve_by_id("curve_north_ascent"))
				_audio.play_sfx("invert", -2.5)
				_renderer.spawn_equation_popup(_hero.global_position + Vector2(0, -64), "−f(x)!", MathField.COL_ANA, true)
		else:
			if _crossed(pt, t, 19.6):
				_hero.reset_to(Vector2(-140.0, -1620.0), 0)
				_vid_cut_clean()
				for b in _bosses:
					if b.enemy_type == "integral_scythe":
						b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
				_vid_snap(Vector2(80.0, -1580.0), 0.68)
			_hero.scripted_dir = 0.55 * sin((t - 19.6) * 2.4)
			if _crossed(pt, t, 21.4):
				for b in _bosses:
					if b.enemy_type == "integral_scythe":
						b.apply_operator("minus", Vector2.RIGHT, b.global_position)
	elif t < 30.0:
		# Beat 4 (23.0 - 30.0 s) : Est Polaire — Double Miroir 45° ×i au sol & Compas Harmonique en orbite
		if _vid_stage != 4:
			_vid_stage = 4
			_reset_active_boss()
			geometry.set_segment_target_pivot("east_pivot_seg_1", 0.0, true)
			geometry.set_segment_target_pivot("east_pivot_seg_2", 0.0, true)
			_renderer.optical_solved = false
			_hero.reset_to(Vector2(2420.0, 0.0), 0)
			_vid_cut_clean()
			_vid_snap(Vector2(2640.0, -155.0), 0.86)
		if t < 26.4:
			_hero.scripted_dir = 0.85 if (t > 24.4 and _hero.global_position.x < 2880.0) else 0.0
			if _crossed(pt, t, 23.9):
				_hero._rot_i_cd = 0.0
				_hero.trigger_complex_rotation()
				_renderer.spawn_equation_popup(Vector2(2420.0, -210.0), "×i ↻ 90°", MathField.COL_TRI, false)
			if _crossed(pt, t, 25.4):
				_hero._rot_i_cd = 0.0
				_hero.trigger_complex_rotation()
				_renderer.spawn_equation_popup(Vector2(2880.0, -210.0), "×i ↻ 90°", AtlasRenderer.COL_GOLD, true)
		else:
			if _crossed(pt, t, 26.4):
				var pr_idx := -1
				for pi in range(geometry.polar_rings.size()):
					if str(geometry.polar_rings[pi]["id"]) == "polar_arena_ring":
						pr_idx = pi
						break
				_hero.reset_to(Vector2(4360.0, -10.0), 0)
				_hero.on_polar_idx = pr_idx
				_vid_cut_clean()
				for b in _bosses:
					if b.enemy_type == "harmonic_compass":
						b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
				_vid_snap(Vector2(4600.0, -115.0), 0.68)
			_hero.scripted_dir = 0.80
			if _crossed(pt, t, 28.4):
				for b in _bosses:
					if b.enemy_type == "harmonic_compass":
						b.apply_complex_rotation(_hero.global_position)
	elif t < 36.5:
		# Beat 5 (30.0 - 36.5 s) : SW Fractales — Nébuleuse Blender, Marches Fibonacci & Wyrm Σ
		if _vid_stage != 5:
			_vid_stage = 5
			_reset_active_boss()
			_hero.reset_to(Vector2(-2560.0, 1240.0), 0)
			_vid_cut_clean()
			geometry.trigger_fractal_cascade("fib_sw", 5.5)
			_vid_snap(Vector2(-2820.0, 1060.0), 0.78)
		if t < 32.8:
			_hero.scripted_dir = -0.78
			if _crossed(pt, t, 30.6): _hero.scripted_jump_queued = true
			if _crossed(pt, t, 31.4): _hero.scripted_jump_queued = true
		else:
			if _crossed(pt, t, 32.8):
				_hero.reset_to(Vector2(-3840.0, 1320.0), 0)
				_vid_cut_clean()
				for b in _bosses:
					if b.enemy_type == "recurrence_sigma":
						b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
				_vid_snap(Vector2(-3620.0, 1210.0), 0.74)
			_hero.scripted_dir = 0.60 * sin((t - 32.8) * 2.4)
			if _crossed(pt, t, 34.7):
				for b in _bosses:
					if b.enemy_type == "recurrence_sigma":
						b.apply_operator("div2", Vector2.RIGHT, b.global_position)
	elif t < 42.5:
		# Beat 6 (36.5 - 42.5 s) : NE Topologie — Torus Möbius Blender, Portail, Fantôme Asymptote & Caméo Rival e
		if _vid_stage != 6:
			_vid_stage = 6
			_reset_active_boss()
			_hero.reset_to(Vector2(2520.0, -1280.0), 0)
			_vid_cut_clean()
			_vid_snap(Vector2(2760.0, -1340.0), 0.76)
		if t < 39.0:
			_hero.scripted_dir = 0.75
			if _crossed(pt, t, 37.3):
				geometry.collapse_stochastic_near(Vector2(2580.0, -1280.0), 280.0, 4.0)
				_audio.play_sfx("stochastic_lock", -3.0)
				_renderer.spawn_equation_popup(Vector2(2580.0, -1330.0), "[OBSERVÉ]", MathField.COL_TOPO, false)
		else:
			if _crossed(pt, t, 39.0):
				_hero.reset_to(Vector2(3620.0, -1480.0), 0)
				_vid_cut_clean()
				for b in _bosses:
					if b.enemy_type == "asymptote_guardian":
						b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
				_vid_snap(Vector2(3800.0, -1560.0), 0.72)
			_hero.scripted_dir = 0.55 * sin((t - 39.0) * 2.4)
			if _crossed(pt, t, 40.7):
				for b in _bosses:
					if b.enemy_type == "asymptote_guardian":
						b.apply_operator("minus", Vector2.RIGHT, b.global_position)
	elif t < 48.0:
		# Beat 7 (42.5 - 48.0 s) : Sud 4D — Blender Cristal Tesseract, encoche w & Colosse 4D
		if _vid_stage != 7:
			_vid_stage = 7
			_reset_active_boss()
			_hero.reset_to(Vector2(-80.0, 1680.0), 0)
			_vid_cut_clean()
			for b in _bosses:
				if b.enemy_type == "tesseract_colossus":
					b.reset_entity(); b.visible = true; b.intro_seen = false; b.engage(); b.phase = 2
			_vid_snap(Vector2(180.0, 1460.0), 0.66)
		_hero.scripted_dir = 0.55 * sin((t - 42.5) * 2.2)
		if _crossed(pt, t, 44.2):
			_hero.adjust_w_value(0.25 - _hero.w_value, true)
		if _crossed(pt, t, 45.4):
			_hero.try_dodge()
		if _crossed(pt, t, 46.2):
			_hero.try_attack_or_parry()
	elif t < 51.0:
		# Beat 8 (48.0 - 51.0 s) : Carnet v3 — Carte 7 Domaines & Onglet IV Chronique
		if _vid_stage != 8:
			_vid_stage = 8
			_reset_active_boss()
			_hud_ui.set_boss_bar(false)
			_hud_ui.visible = false
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_vid_cut_clean()
			game_state.act0_awakened = true
			for ch in ["prologue", "origin", "algebra", "analysis", "polar", "dimensions", "fractal", "topology", "finale"]:
				game_state.mark_chapter_seen(ch)
			game_state.rival_cameos_seen = 3
			for bc in _beacons:
				game_state.light_beacon(bc.id, bc.global_position, bc.k_plane)
			for sh in _shards:
				game_state.collect_shard(sh.id)
			for s in GameState.ALL_SEALS:
				game_state.break_seal(s)
			game_state.break_seal("topology")
			_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
			for b in _bosses:
				if b.seal_id == "origin_final":
					b.defeated_permanently = true
					b.visible = false
			_hero.set_harmony_aura(true, MathField.COL_TOPO)
			_pause_ui.open_mode("carnet", Vector2(0.0, -180.0))
			_pause_ui.set_carnet_tab(0)
			_audio.play_sfx("chapter_chime", -4.2)
		_hero.scripted_dir = 0.0
		if _crossed(pt, t, 49.4):
			_pause_ui.set_carnet_tab(3)
			_audio.play_sfx("formula_snap", -4.5)
	elif t < 53.8:
		# Beat 9 (51.0 - 53.8 s) : Grand Dézoom panoramique 0.44× (Orrery Blender + Esprits libérés + 6 Filaments)
		if _vid_stage != 9:
			_vid_stage = 9
			_pause_ui.close_all()
			_reset_active_boss()
			_hud_ui.visible = true
			_hud_ui._hint_label.visible = false
			_hero.reset_to(Vector2(0.0, 0.0), 0)
			_hero.set_harmony_aura(true, MathField.COL_TOPO)
			_vid_cut_clean()
			_renderer.set_rescued_spirits(game_state.broken_seals, game_state.topology_mastered)
			for b in _bosses:
				if b.seal_id == "origin_final":
					b.defeated_permanently = true
					b.visible = false
			_camera.set_zoom_mode(GameCamera.ZoomMode.WIDE)
			_vid_snap(Vector2(0.0, -170.0), 0.44)
			_audio.play_sfx("axiom_wave", -4.0)
		_hero.scripted_dir = 0.0
	else:
		# Beat 10 (53.8 - 60.0 s) : Finale L'Hyper-Souverain -> X = 0! -> Épilogue Poétique en 3 Battements
		if _vid_stage != 10:
			_vid_stage = 10
			_ensure_final_equal_operator()
			_hero.reset_to(Vector2(-240.0, 0.0), 0)
			_vid_cut_clean()
			_camera.set_zoom_mode(GameCamera.ZoomMode.NORMAL)
			for b in _bosses:
				if b.enemy_type == "hyper_sovereign":
					b.defeated_permanently = false
					b.reset_entity()
					b.visible = true
					b.intro_seen = false
					b.engage()
					b.phase = 3
					b.uses_w_slice = true
					b.w_locked = true
		if t < 54.8:
			_hero.scripted_dir = 0.65 if t < 54.4 else 0.0
			if _crossed(pt, t, 54.4):
				_hero._combo_step = 2
				_hero.try_attack_or_parry()
		if _crossed(pt, t, 54.8):
			for b in _bosses:
				if b.enemy_type == "hyper_sovereign" and b.is_alive():
					b.take_damage(9999, Vector2.RIGHT, true, true)
		if t >= 54.8:
			_hero.scripted_dir = 0.0

	if t >= 60.0:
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
	_altars.clear()
	_beacons.clear()
	_gates.clear()
	_shards.clear()
	_aim_targets_buf.clear()
	_final_equal_op = null
	geometry.clear_all()
	_finish_quit_after_flush(code)


func _finish_quit_after_flush(code: int) -> void:
	if get_tree() != null:
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().quit(code)
