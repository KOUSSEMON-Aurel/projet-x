class_name Slice01Audio
extends Node

## Audio 100 % CC0 propre pour Labo_Slice01 (zéro sinus, zéro grognement).
## Émet `audio_pulse(intensity, color_hint)` pour faire vibrer les ondes du sol et du fond noir.

signal audio_pulse(intensity: float, color_hint: String)

const SFX_MAP := {
	"slash_1": "res://assets/audio/sfx/slash_1.ogg",
	"slash_2": "res://assets/audio/sfx/slash_2.ogg",
	"slash_3": "res://assets/audio/sfx/slash_3.ogg",
	"hit_light": "res://assets/audio/sfx/hit_light.ogg",
	"hit_heavy": "res://assets/audio/sfx/hit_heavy.ogg",
	"dash": "res://assets/audio/sfx/dash.ogg",
	"parry_clang": "res://assets/audio/sfx/parry_clang.ogg",
	"impulse_cast": "res://assets/audio/sfx/impulse_cast.ogg",
	"polarity_flip": "res://assets/audio/sfx/polarity_flip.ogg",
	"annihilation_zero": "res://assets/audio/sfx/annihilation_zero.ogg",
	"mechanism_shift": "res://assets/audio/sfx/mechanism_shift.ogg",
	"pogo": "res://assets/audio/sfx/pogo.ogg",
}
const AMB_PATH := "res://assets/audio/ambience/algebra_pad.ogg"

var _players: Array[AudioStreamPlayer] = []
var _idx: int = 0
var _amb_player: AudioStreamPlayer
var _streams: Dictionary = {}
var _amb_stream: AudioStream = null
var _muted: bool = false


func _ready() -> void:
	var sfx_bus: StringName = &"SFX" if AudioServer.get_bus_index(&"SFX") != -1 else &"Master"
	var amb_bus: StringName = &"Ambience" if AudioServer.get_bus_index(&"Ambience") != -1 else &"Master"

	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus
		add_child(p)
		_players.append(p)

	_amb_player = AudioStreamPlayer.new()
	_amb_player.bus = amb_bus
	_amb_player.volume_db = -14.5
	add_child(_amb_player)

	for k in SFX_MAP:
		var st: AudioStream = load(str(SFX_MAP[k])) as AudioStream
		if st:
			_streams[k] = st
	_amb_stream = load(AMB_PATH) as AudioStream
	if _amb_stream is AudioStreamOggVorbis:
		(_amb_stream as AudioStreamOggVorbis).loop = true
	if _amb_stream and not _muted:
		_amb_player.stream = _amb_stream
		_amb_player.play()


func set_muted(mute: bool) -> void:
	_muted = mute
	if _muted and is_instance_valid(_amb_player):
		_amb_player.stop()


func set_tactical_slowmo_pitch(slowmo_ratio: float) -> void:
	if is_instance_valid(_amb_player) and _amb_player.playing:
		# Légère baisse de fréquence musicale durant le ralenti tactique (caméra et framerate inchangés)
		_amb_player.pitch_scale = lerpf(0.84, 1.0, clampf(slowmo_ratio, 0.0, 1.0))


func play_sfx(key: String, db: float = -4.0, p_min: float = 0.96, p_max: float = 1.04, pulse_amp: float = 0.0, pulse_col: String = "white") -> void:
	if pulse_amp > 0.0:
		audio_pulse.emit(pulse_amp, pulse_col)
	if _muted or not _streams.has(key) or _players.is_empty():
		return
	var p: AudioStreamPlayer = _players[_idx]
	_idx = (_idx + 1) % _players.size()
	if not is_instance_valid(p):
		return
	p.stop()
	p.stream = _streams[key] as AudioStream
	p.volume_db = db
	p.pitch_scale = randf_range(p_min, p_max)
	p.play()


func stop_all_and_release() -> void:
	if is_instance_valid(_amb_player):
		_amb_player.stop()
		_amb_player.stream = null
	for p in _players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_players.clear()
	_streams.clear()
	_amb_stream = null
