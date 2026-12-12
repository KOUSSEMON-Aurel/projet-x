class_name Slice02Audio
extends Node

## Audio sec, minimaliste et tactile (esprit Animation vs. Math, .ogg 48 kHz = 0 % coût synthèse CPU).
## - Exploration : quasi-silence habillé d'un souffle sub-grave très discret (zéro orgue, zéro piano).
## - Combat : tension basse minimaliste et très espacée (zéro « toc-toc » répétitif), priorité totale aux SFX tactiles.

signal audio_pulse(intensity: float, color_hint: String)

const STREAM_EXPLORE: AudioStream = preload("res://labo/assets/audio/explore_void_ambience.ogg")
const STREAM_DUEL: AudioStream = preload("res://labo/assets/audio/duel_math_loop.ogg")

const SFX_MAP := {
	"foot": preload("res://labo/assets/audio/sfx_foot_point.ogg"),
	"skid": preload("res://labo/assets/audio/sfx_skid_scrape.ogg"),
	"jump": preload("res://labo/assets/audio/sfx_jump_launch.ogg"),
	"double_jump": preload("res://labo/assets/audio/sfx_double_jump_vec.ogg"),
	"land": preload("res://labo/assets/audio/sfx_land_wave.ogg"),
	"dodge": preload("res://labo/assets/audio/sfx_dodge_whoosh.ogg"),
	"strike": preload("res://labo/assets/audio/sfx_strike_dry.ogg"),
	"parry": preload("res://labo/assets/audio/sfx_parry_fifth.ogg"),
	"grab": preload("res://labo/assets/audio/sfx_piece_grab.ogg"),
	"throw": preload("res://labo/assets/audio/sfx_piece_throw.ogg"),
	"invert": preload("res://labo/assets/audio/sfx_minus_invert.ogg"),
	"telegraph": preload("res://labo/assets/audio/sfx_reaper_telegraph.ogg"),
	"fire": preload("res://labo/assets/audio/sfx_reaper_fire.ogg"),
	"shatter": preload("res://labo/assets/audio/sfx_reaper_shatter.ogg"),
	"hurt": preload("res://labo/assets/audio/sfx_hero_hurt.ogg"),
}

const POOL_SIZE := 12

var _explore_player: AudioStreamPlayer
var _duel_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0

var _muted: bool = false
var _duel_weight: float = 1.0
var _target_duel_weight: float = 1.0
var _target_pitch: float = 1.0
var _swell_clock: float = 0.0
var _last_swell_idx: int = -1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 202603
	_explore_player = AudioStreamPlayer.new()
	_explore_player.name = "SubBreathExplore"
	_explore_player.stream = _enable_loop(STREAM_EXPLORE)
	_explore_player.volume_db = -14.0
	add_child(_explore_player)

	_duel_player = AudioStreamPlayer.new()
	_duel_player.name = "MinimalDuelTension"
	_duel_player.stream = _enable_loop(STREAM_DUEL)
	_duel_player.volume_db = -9.5
	add_child(_duel_player)

	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxSlot_%d" % i
		add_child(p)
		_sfx_pool.append(p)

	_explore_player.play()
	_duel_player.play()


func _enable_loop(st: AudioStream) -> AudioStream:
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	return st


func set_muted(mute: bool) -> void:
	_muted = mute
	if _muted:
		_explore_player.stop()
		_duel_player.stop()
		for p in _sfx_pool:
			p.stop()
	else:
		if not _explore_player.playing:
			_explore_player.play()
		if not _duel_player.playing:
			_duel_player.play()


func set_duel_active(active: bool) -> void:
	_target_duel_weight = 1.0 if active else 0.0


func set_tactical_slowmo_pitch(slowmo_ratio: float) -> void:
	_target_pitch = lerpf(0.74, 1.0, clampf((slowmo_ratio - 0.18) / 0.82, 0.0, 1.0))


func play_sfx(key: String, db: float = -4.0, p_min: float = 0.96, p_max: float = 1.04, pulse_amp: float = 0.0, pulse_col: String = "white") -> void:
	if pulse_amp > 0.0:
		audio_pulse.emit(pulse_amp, pulse_col)
	if _muted or not SFX_MAP.has(key):
		return
	var p: AudioStreamPlayer = _sfx_pool[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	p.stream = SFX_MAP[key]
	p.volume_db = db
	p.pitch_scale = _rng.randf_range(p_min, p_max)
	p.play()


func _process(delta: float) -> void:
	if _muted:
		return
	_duel_weight = lerpf(_duel_weight, _target_duel_weight, 1.0 - exp(-2.4 * delta))
	var exp_gain: float = lerpf(0.22, 0.08, _duel_weight)
	var duel_gain: float = lerpf(0.0, 0.34, _duel_weight)
	_explore_player.volume_db = linear_to_db(maxf(exp_gain, 0.0005))
	_duel_player.volume_db = linear_to_db(maxf(duel_gain, 0.0005))

	var cur_pitch: float = lerpf(_duel_player.pitch_scale, _target_pitch, 1.0 - exp(-12.0 * delta))
	_duel_player.pitch_scale = cur_pitch
	_explore_player.pitch_scale = lerpf(0.86, 1.0, (cur_pitch - 0.74) / 0.26)

	# Impulsion espacée toutes les 4.0 s calée sur la houle sismique basse du duel
	_swell_clock += delta * cur_pitch
	if _duel_weight > 0.25:
		var sw_idx: int = int(floor(_swell_clock / 4.0))
		if sw_idx != _last_swell_idx:
			_last_swell_idx = sw_idx
			audio_pulse.emit(0.22 * _duel_weight, "white")


func stop_all_and_release() -> void:
	_muted = true
	set_process(false)
	if is_instance_valid(_explore_player):
		_explore_player.stop()
		_explore_player.stream = null
	if is_instance_valid(_duel_player):
		_duel_player.stop()
		_duel_player.stream = null
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_sfx_pool.clear()
