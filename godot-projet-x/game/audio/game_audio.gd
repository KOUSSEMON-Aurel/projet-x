class_name GameAudio
extends Node

## Audio complet de l'Atlas ouvert (100 % .ogg 48 kHz pré-rendus hors-ligne, 0 % coût synthèse CPU).
## - Crossfade continu des 5 couches d'ambiance piloté par MathField W(x, y) + Duel + Boss.
## - Pool de 16 AudioStreamPlayer SFX avec cooldown anti-mitraillette 60 ms par clé.

const POOL_SIZE := 16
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
	"duel": "res://game/audio/assets/amb_duel_pulse.ogg",
	"boss": "res://game/audio/assets/music_boss_tension.ogg",
	"boss_p2": "res://game/audio/assets/music_boss_phase2.ogg",
}

const SFX_PATHS := {
	"foot": "res://labo/assets/audio/sfx_foot_point.ogg",
	"skid": "res://labo/assets/audio/sfx_skid_scrape.ogg",
	"jump": "res://labo/assets/audio/sfx_jump_launch.ogg",
	"double_jump": "res://labo/assets/audio/sfx_double_jump_vec.ogg",
	"land": "res://labo/assets/audio/sfx_land_wave.ogg",
	"dodge": "res://labo/assets/audio/sfx_dodge_whoosh.ogg",
	"strike": "res://labo/assets/audio/sfx_strike_dry.ogg",
	"parry": "res://labo/assets/audio/sfx_parry_fifth.ogg",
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
	"altar_awake": "res://game/audio/assets/sfx_altar_awake.ogg",
	"beacon_lit": "res://game/audio/assets/sfx_beacon_lit.ogg",
	"gate_open": "res://game/audio/assets/sfx_gate_open.ogg",
	"boss_intro": "res://game/audio/assets/sfx_boss_intro.ogg",
}

var _amb_players: Dictionary = {}
var _amb_gains: Dictionary = {}
var _sfx_streams: Dictionary = {}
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
		p.volume_db = -60.0
		p.bus = &"Ambience"
		add_child(p)
		_amb_players[key] = p
		_amb_gains[key] = 0.0
	for key in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path) as AudioStream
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
	for p in _amb_players.values():
		var ap := p as AudioStreamPlayer
		if _muted:
			ap.stop()
		elif not ap.playing:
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
		# Émet directement dans le pool après contrôle 140 ms dédié
		_sfx_last_msec[key] = now
		var sp: AudioStreamPlayer = _sfx_pool[_cursor]
		_cursor = (_cursor + 1) % _sfx_pool.size()
		sp.stream = _sfx_streams[key]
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
	if now - prev < SFX_COOLDOWN_MSEC and key != "parry" and key != "axiom_wave" and key != "altar_awake" and key != "boss_intro":
		return
	_sfx_last_msec[key] = now
	var sp: AudioStreamPlayer = _sfx_pool[_cursor]
	_cursor = (_cursor + 1) % _sfx_pool.size()
	sp.stream = _sfx_streams[key]
	sp.volume_db = db
	sp.pitch_scale = _rng.randf_range(pmin, pmax)
	sp.play()


func step_mix(delta: float, mf: MathField, duel_w: float, boss_w: float, boss_p2_w: float = 0.0) -> void:
	if _muted:
		return
	if _silence_timer > 0.0:
		_silence_timer = maxf(0.0, _silence_timer - delta)
	var hush: float = 0.0 if _silence_timer > 0.0 else 1.0
	var explore_damp: float = clampf(1.0 - maxf(duel_w * 0.55, boss_w * 0.88), 0.12, 1.0) * hush

	var rate: float = 1.0 - exp(-2.4 * delta)
	var p_rate: float = 1.0 - exp(-10.0 * delta)
	_mix_one("origin", 0.48 * explore_damp, rate, p_rate)
	_mix_one("algebra", (mf.out_alg if mf else 0.08) * 0.48 * explore_damp, rate, p_rate)
	_mix_one("analysis", (mf.out_ana if mf else 0.08) * 0.50 * explore_damp, rate, p_rate)
	_mix_one("polar", (mf.out_tri if mf else 0.08) * 0.48 * explore_damp, rate, p_rate)
	_mix_one("dimensions", (maxf(mf.out_dim, mf.out_cplx) if mf else 0.08) * 0.50 * explore_damp, rate, p_rate)
	_mix_one("duel", duel_w * (1.0 - boss_w) * 0.34 * hush, rate, p_rate)
	_mix_one("boss", boss_w * 0.44 * hush, rate, p_rate)
	_mix_one("boss_p2", boss_w * clampf(boss_p2_w, 0.0, 1.0) * 0.36 * hush, rate, p_rate)


func _mix_one(key: String, target: float, rate: float, p_rate: float) -> void:
	if not _amb_players.has(key):
		return
	var ap: AudioStreamPlayer = _amb_players[key]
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
