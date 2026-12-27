class_name CinemaAudioSync
extends Node

## Lecteur audio synchronisé sur director_time (seek exact en temps réel).
## Désactivé en mode --qa-sheets / Movie Maker (le muxing final 48 kHz est fait via FFmpeg).

const LOCAL_REF_OGG_PATH := "res://cinema_avm/audio/avm_ref_local_only.ogg"
const MASTER_OGG_PATH := "res://cinema_avm/audio/avm_master_14m02.ogg"

var _player: AudioStreamPlayer = null
var _loaded: bool = false
var _enabled: bool = true


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "MasterSoundtrackPlayer"
	add_child(_player)


func _ensure_stream_loaded() -> void:
	if _loaded or _player == null:
		return
	var chosen_path: String = LOCAL_REF_OGG_PATH if ResourceLoader.exists(LOCAL_REF_OGG_PATH) else MASTER_OGG_PATH
	if ResourceLoader.exists(chosen_path):
		var stream: AudioStream = load(chosen_path) as AudioStream
		if stream != null:
			_player.stream = stream
			_loaded = true


func _exit_tree() -> void:
	if _player != null:
		_player.stop()
		_player.stream = null
	_loaded = false


func set_audio_enabled(enabled: bool) -> void:
	_enabled = enabled
	if not _enabled and _player != null:
		_player.stop()
		_player.stream = null
		_loaded = false


func sync_to(director_time: float, is_playing: bool, force_seek: bool = false) -> void:
	if not _enabled or _player == null:
		return
	_ensure_stream_loaded()
	if not _loaded:
		return
	if not is_playing:
		if _player.playing:
			_player.stream_paused = true
		return
	if _player.stream_paused:
		_player.stream_paused = false
	if not _player.playing:
		_player.play(clampf(director_time, 0.0, 841.9))
		return
	var cur_pos: float = _player.get_playback_position()
	if force_seek or absf(cur_pos - director_time) > 0.18:
		_player.seek(clampf(director_time, 0.0, 841.9))


func get_accurate_playback_time() -> float:
	if not _enabled or not _loaded or _player == null:
		return -1.0
	if not _player.playing or _player.stream_paused:
		return -1.0
	var mix_dt: float = maxf(0.0, AudioServer.get_time_since_last_mix())
	return clampf(_player.get_playback_position() + mix_dt, 0.0, 842.0)
