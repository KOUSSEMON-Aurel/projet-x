class_name GameAudio
extends Node

## Audio Studio v2.0 de l'Atlas Vivant (100 % .ogg 48 kHz pré-rendus hors-ligne, 0 % coût synthèse CPU).
## - Crossfade continu des 7 couches de domaines piloté par MathField W(x, y) + Duel + Boss P1/P2 (10 boucles).
## - Pool de 24 AudioStreamPlayer SFX avec priorité aux voix libres (0 coupure de queue réverbérée),
##   sélecteur anti-répétition pour variations jump/dodge/parry, et cooldown anti-mitraillette 60 ms / 140 ms.
## - Spatialisation stricte : <= 240 px (0 dB) -> 760 px (-24 dB) -> > 760 px (muet).

const POOL_SIZE := 24
const SFX_COOLDOWN_MSEC := 60
const ENEMY_ATK_COOLDOWN_MSEC := 140
const SPATIAL_FULL_RADIUS := 240.0
const SPATIAL_MUTE_RADIUS := 760.0

const AMB_PATHS := {
	"origin": "res://game/audio/assets/amb_origin_void.ogg",
	"algebra": "res://game/audio/assets/amb_algebra_pulse.ogg",
	"analysis": "res://game/audio/assets/amb_analysis_wave.ogg",
	"polar": "res://game/audio/assets/amb_polar_harmonic.ogg",
	"dimensions": "res://game/audio/assets/amb_dimension_deep.ogg",
	"fractal": "res://game/audio/assets/amb_fractal_golden.ogg",
	"topology": "res://game/audio/assets/amb_topology_ether.ogg",
	"duel": "res://game/audio/assets/amb_duel_pulse.ogg",
	"boss": "res://game/audio/assets/music_boss_tension.ogg",
	"boss_p2": "res://game/audio/assets/music_boss_phase2.ogg",
}

const SFX_PATHS := {
	"foot": "res://game/audio/assets/sfx_foot_axis.ogg",
	"foot_axis": "res://game/audio/assets/sfx_foot_axis.ogg",
	"foot_curve": "res://game/audio/assets/sfx_foot_curve.ogg",
	"foot_polar": "res://game/audio/assets/sfx_foot_polar.ogg",
	"foot_4d": "res://game/audio/assets/sfx_foot_4d.ogg",
	"skid": "res://labo/assets/audio/sfx_skid_scrape.ogg",
	"jump": "res://game/audio/assets/sfx_jump_v1.ogg",
	"double_jump": "res://labo/assets/audio/sfx_double_jump_vec.ogg",
	"land": "res://labo/assets/audio/sfx_land_wave.ogg",
	"dodge": "res://game/audio/assets/sfx_dodge_v1.ogg",
	"strike": "res://game/audio/assets/sfx_strike_1.ogg",
	"strike_1": "res://game/audio/assets/sfx_strike_1.ogg",
	"strike_2": "res://game/audio/assets/sfx_strike_2.ogg",
	"strike_3": "res://game/audio/assets/sfx_strike_3.ogg",
	"parry": "res://game/audio/assets/sfx_parry_v1.ogg",
	"grab": "res://labo/assets/audio/sfx_piece_grab.ogg",
	"throw": "res://labo/assets/audio/sfx_piece_throw.ogg",
	"invert": "res://labo/assets/audio/sfx_minus_invert.ogg",
	"telegraph": "res://labo/assets/audio/sfx_reaper_telegraph.ogg",
	"fire": "res://labo/assets/audio/sfx_reaper_fire.ogg",
	"shatter": "res://labo/assets/audio/sfx_reaper_shatter.ogg",
	"hurt": "res://labo/assets/audio/sfx_hero_hurt.ogg",
	"vector_aim": "res://game/audio/assets/sfx_vector_aim.ogg",
	"vector_tp": "res://game/audio/assets/sfx_vector_tp.ogg",
	"gravity_flip": "res://game/audio/assets/sfx_gravity_flip.ogg",
	"k_shift": "res://game/audio/assets/sfx_k_shift.ogg",
	"complex_rot": "res://game/audio/assets/sfx_complex_rot.ogg",
	"w_slice": "res://game/audio/assets/sfx_w_slice.ogg",
	"asymptote_return": "res://game/audio/assets/sfx_asymptote_return.ogg",
	"axiom_wave": "res://game/audio/assets/sfx_axiom_wave.ogg",
	"pogo": "res://game/audio/assets/sfx_pogo_bounce.ogg",
	"heal_resonance": "res://game/audio/assets/sfx_heal_resonance.ogg",
	"heal_channel": "res://game/audio/assets/sfx_heal_channel.ogg",
	"altar_awake": "res://game/audio/assets/sfx_altar_awake.ogg",
	"beacon_lit": "res://game/audio/assets/sfx_beacon_lit.ogg",
	"gate_open": "res://game/audio/assets/sfx_gate_open.ogg",
	"boss_intro": "res://game/audio/assets/sfx_boss_intro.ogg",
	"boss_phase": "res://game/audio/assets/sfx_boss_phase.ogg",
	"shard_collect": "res://game/audio/assets/sfx_shard_collect.ogg",
	"portal_whoosh": "res://game/audio/assets/sfx_portal_whoosh.ogg",
	"stochastic_lock": "res://game/audio/assets/sfx_stochastic_lock.ogg",
	"note_0": "res://game/audio/assets/sfx_note_0.ogg",
	"note_1": "res://game/audio/assets/sfx_note_1.ogg",
	"note_2": "res://game/audio/assets/sfx_note_2.ogg",
	"note_3": "res://game/audio/assets/sfx_note_3.ogg",
	"note_4": "res://game/audio/assets/sfx_note_4.ogg",
	"annihilation_zero": "res://game/audio/assets/sfx_annihilation_zero.ogg",
	"impact_frame": "res://game/audio/assets/sfx_impact_frame.ogg",
	"formula_snap": "res://game/audio/assets/sfx_formula_snap.ogg",
	"chapter_chime": "res://game/audio/assets/sfx_chapter_chime.ogg",
	"rival_appear": "res://game/audio/assets/sfx_rival_appear.ogg",
}

const SFX_VARIATIONS := {
	"jump": ["res://game/audio/assets/sfx_jump_v1.ogg", "res://game/audio/assets/sfx_jump_v2.ogg", "res://game/audio/assets/sfx_jump_v3.ogg"],
	"dodge": ["res://game/audio/assets/sfx_dodge_v1.ogg", "res://game/audio/assets/sfx_dodge_v2.ogg", "res://game/audio/assets/sfx_dodge_v3.ogg"],
	"parry": ["res://game/audio/assets/sfx_parry_v1.ogg", "res://game/audio/assets/sfx_parry_v2.ogg", "res://game/audio/assets/sfx_parry_v3.ogg"],
}

var _amb_players: Dictionary = {}
var _amb_gains: Dictionary = {}
var _sfx_streams: Dictionary = {}
var _sfx_var_pools: Dictionary = {}
var _last_var_idx: Dictionary = {}
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_last_msec: Dictionary = {}
var _enemy_atk_last_msec: Dictionary = {}
var _cursor: int = 0

var start_muted: bool = false
var _muted: bool = false
var _master_vol: float = 0.85
var _target_pitch: float = 1.0
var _silence_timer: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 202612
	for key in AMB_PATHS.keys():
		var path: String = str(AMB_PATHS[key])
		if not ResourceLoader.exists(path):
			continue
		var st := load(path) as AudioStream
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		var p := AudioStreamPlayer.new()
		p.name = "Amb_" + str(key)
		p.stream = st
		p.volume_db = -66.0
		p.bus = &"Ambience"
		add_child(p)
		_amb_players[key] = p
		_amb_gains[key] = 0.0
	for key in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path) as AudioStream
	for vkey in SFX_VARIATIONS.keys():
		var arr: Array[AudioStream] = []
		for vp in SFX_VARIATIONS[vkey]:
			if ResourceLoader.exists(str(vp)):
				arr.append(load(str(vp)) as AudioStream)
		if not arr.is_empty():
			_sfx_var_pools[vkey] = arr
	for i in range(POOL_SIZE):
		var sp := AudioStreamPlayer.new()
		sp.name = "Sfx_%d" % i
		sp.bus = &"SFX"
		add_child(sp)
		_sfx_pool.append(sp)
	_muted = start_muted
	if not _muted:
		for p in _amb_players.values():
			(p as AudioStreamPlayer).play()


func set_muted(m: bool) -> void:
	_muted = m
	for key in _amb_players.keys():
		var ap: AudioStreamPlayer = _amb_players[key] as AudioStreamPlayer
		if _muted:
			ap.stop()
			_amb_gains[key] = 0.0
			ap.volume_db = -66.0
		elif not ap.playing:
			_amb_gains[key] = 0.0
			ap.volume_db = -66.0
			ap.play()
	if _muted:
		for sp in _sfx_pool:
			sp.stop()


func set_master_volume(v: float) -> void:
	_master_vol = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0005, _master_vol)))


func set_slowmo_scale(scale_val: float) -> void:
	_target_pitch = lerpf(0.76, 1.0, clampf((scale_val - 0.18) / 0.82, 0.0, 1.0))


func trigger_breath_silence(sec: float = 0.45) -> void:
	_silence_timer = maxf(_silence_timer, sec)


static func compute_spatial_attenuation_db(dist: float) -> float:
	if dist <= SPATIAL_FULL_RADIUS:
		return 0.0
	if dist > SPATIAL_MUTE_RADIUS:
		return -100.0
	return lerpf(0.0, -24.0, (dist - SPATIAL_FULL_RADIUS) / (SPATIAL_MUTE_RADIUS - SPATIAL_FULL_RADIUS))


func _acquire_sfx_player() -> AudioStreamPlayer:
	var n: int = _sfx_pool.size()
	for i in range(n):
		var idx: int = (_cursor + i) % n
		var cand: AudioStreamPlayer = _sfx_pool[idx]
		if not cand.playing:
			_cursor = (idx + 1) % n
			return cand
	var fallback: AudioStreamPlayer = _sfx_pool[_cursor]
	_cursor = (_cursor + 1) % n
	return fallback


func _pick_stream(key: String) -> AudioStream:
	if _sfx_var_pools.has(key):
		var pool: Array = _sfx_var_pools[key] as Array
		var sz: int = pool.size()
		if sz > 1:
			var prev_idx: int = int(_last_var_idx.get(key, -1))
			var pick: int = _rng.randi() % sz
			if pick == prev_idx:
				pick = (pick + 1 + (_rng.randi() % (sz - 1))) % sz
			_last_var_idx[key] = pick
			return pool[pick] as AudioStream
		return pool[0] as AudioStream
	return _sfx_streams[key] as AudioStream


func play_world_sfx(key: String, world_pos: Vector2, listener_pos: Vector2, base_db: float, pmin: float = 0.96, pmax: float = 1.04, is_standard_enemy: bool = true) -> void:
	if _muted or not _sfx_streams.has(key) or _sfx_pool.is_empty():
		return
	var dist: float = world_pos.distance_to(listener_pos)
	var atten_db: float = compute_spatial_attenuation_db(dist)
	if atten_db <= -90.0:
		return
	var final_db: float = base_db + atten_db
	if is_standard_enemy and (key == "telegraph" or key == "fire"):
		var now: int = Time.get_ticks_msec()
		var prev_e: int = int(_enemy_atk_last_msec.get(key, -9999))
		if now - prev_e < ENEMY_ATK_COOLDOWN_MSEC:
			return
		_enemy_atk_last_msec[key] = now
		final_db -= 3.5
		_sfx_last_msec[key] = now
		var sp: AudioStreamPlayer = _acquire_sfx_player()
		sp.stream = _pick_stream(key)
		sp.volume_db = final_db
		sp.pitch_scale = _rng.randf_range(pmin, pmax)
		sp.play()
		return
	play_sfx(key, final_db, pmin, pmax)


func play_sfx(key: String, db: float = -3.5, pmin: float = 0.96, pmax: float = 1.04) -> void:
	if _muted or not _sfx_streams.has(key) or _sfx_pool.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	var prev: int = int(_sfx_last_msec.get(key, -9999))
	var is_priority: bool = (
		key == "parry"
		or key == "axiom_wave"
		or key == "altar_awake"
		or key == "boss_intro"
		or key == "boss_phase"
		or key == "shard_collect"
		or key == "gate_open"
		or key == "beacon_lit"
		or key == "annihilation_zero"
		or key == "impact_frame"
		or key == "chapter_chime"
		or key == "rival_appear"
	)
	if now - prev < SFX_COOLDOWN_MSEC and not is_priority:
		return
	_sfx_last_msec[key] = now
	var sp: AudioStreamPlayer = _acquire_sfx_player()
	sp.stream = _pick_stream(key)
	sp.volume_db = db
	sp.pitch_scale = _rng.randf_range(pmin, pmax)
	sp.play()


func step_mix(delta: float, mf: MathField, duel_w: float, boss_w: float, boss_p2_w: float = 0.0) -> void:
	if _muted:
		return
	var dt: float = clampf(delta, 0.0, 0.1)
	if _silence_timer > 0.0:
		_silence_timer = maxf(0.0, _silence_timer - dt)
	var in_silence: bool = _silence_timer > 0.0
	var hush: float = 0.0 if in_silence else 1.0
	var explore_damp: float = clampf(1.0 - maxf(duel_w * 0.48, boss_w * 0.90), 0.10, 1.0) * hush

	# Attaque rapide vers le silence dramatique, retour lyrique doux pour zéro clic
	var rate: float = 1.0 - exp((-11.0 if in_silence else -2.2) * dt)
	var p_rate: float = 1.0 - exp(-10.0 * dt)

	var w_alg: float = mf.out_alg if mf else 0.06
	var w_ana: float = mf.out_ana if mf else 0.06
	var w_tri: float = mf.out_tri if mf else 0.06
	var w_dim: float = maxf(mf.out_dim, mf.out_cplx) if mf else 0.06
	var w_seq: float = mf.out_seq if mf else 0.06
	var w_topo: float = mf.out_topo if mf else 0.06

	# L'Origine domine chaleureusement au centre puis s'efface en fil d'Ariane discret dans les 6 domaines périphériques
	var periph_max: float = maxf(maxf(w_alg, w_ana), maxf(maxf(w_tri, w_dim), maxf(w_seq, w_topo)))
	var origin_w: float = lerpf(0.76, 0.18, clampf((periph_max - 0.34) / 0.56, 0.0, 1.0))

	_mix_one("origin", origin_w * explore_damp, rate, p_rate)
	_mix_one("algebra", w_alg * 0.80 * explore_damp, rate, p_rate)
	_mix_one("analysis", w_ana * 0.82 * explore_damp, rate, p_rate)
	_mix_one("polar", w_tri * 0.80 * explore_damp, rate, p_rate)
	_mix_one("dimensions", w_dim * 0.82 * explore_damp, rate, p_rate)
	_mix_one("fractal", w_seq * 0.82 * explore_damp, rate, p_rate)
	_mix_one("topology", w_topo * 0.82 * explore_damp, rate, p_rate)
	_mix_one("duel", duel_w * (1.0 - boss_w) * 0.42 * hush, rate, p_rate)
	_mix_one("boss", boss_w * 0.92 * hush, rate, p_rate)
	_mix_one("boss_p2", boss_w * clampf(boss_p2_w, 0.0, 1.0) * 0.66 * hush, rate, p_rate)


func _mix_one(key: String, target: float, rate: float, p_rate: float) -> void:
	if not _amb_players.has(key):
		return
	var ap: AudioStreamPlayer = _amb_players[key] as AudioStreamPlayer
	var g: float = lerpf(float(_amb_gains[key]), target, rate)
	_amb_gains[key] = g
	ap.volume_db = linear_to_db(maxf(0.0005, g))
	ap.pitch_scale = lerpf(ap.pitch_scale, _target_pitch, p_rate)


func stop_all_and_release() -> void:
	_muted = true
	for p in _amb_players.values():
		var ap := p as AudioStreamPlayer
		if is_instance_valid(ap):
			ap.stop()
			ap.stream = null
	_amb_players.clear()
	_amb_gains.clear()
	for sp in _sfx_pool:
		if is_instance_valid(sp):
			sp.stop()
			sp.stream = null
	_sfx_pool.clear()
	_sfx_streams.clear()
	_sfx_var_pools.clear()
	_last_var_idx.clear()
	_sfx_last_msec.clear()
	_enemy_atk_last_msec.clear()
