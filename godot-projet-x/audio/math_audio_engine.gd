class_name MathAudioEngine
extends Node

## Moteur audio 100 % samples CC0 réels (res://assets/audio/sfx/*.ogg + ambience/*.ogg).
## ZÉRO synthèse sinusoïdale : mixage sur AudioBusLayout (Master Limiter, SFX Reverb 12 % wet, Ambience).
## Crossfade 1.2s entre L'Origine et Algèbre, ducking 0.45s sur victoire, cooldown 60 ms sur play_hit(),
## plafond de 2 voix ennemies simultanées et légère variation de pitch (0.95..1.05).

const SFX_VOICES: int = 10
const ENEMY_VOICES: int = 2
const HIT_COOLDOWN_MSEC: int = 85

const SFX_PATHS: Dictionary = {
	"slash_1": "res://assets/audio/sfx/slash_1.ogg",
	"slash_2": "res://assets/audio/sfx/slash_2.ogg",
	"slash_3": "res://assets/audio/sfx/slash_3.ogg",
	"hit_light": "res://assets/audio/sfx/hit_light.ogg",
	"hit_heavy": "res://assets/audio/sfx/hit_heavy.ogg",
	"pogo": "res://assets/audio/sfx/pogo.ogg",
	"dash": "res://assets/audio/sfx/dash.ogg",
	"parry_clang": "res://assets/audio/sfx/parry_clang.ogg",
	"impulse_cast": "res://assets/audio/sfx/impulse_cast.ogg",
	"wall_slam": "res://assets/audio/sfx/wall_slam.ogg",
	"annihilation_zero": "res://assets/audio/sfx/annihilation_zero.ogg",
	"construct_eq": "res://assets/audio/sfx/construct_eq.ogg",
	"boss_entry": "res://assets/audio/sfx/boss_entry.ogg",
	"boss_slam": "res://assets/audio/sfx/boss_slam.ogg",
	"boss_sweep": "res://assets/audio/sfx/boss_sweep.ogg",
	"boss_transpose": "res://assets/audio/sfx/boss_transpose.ogg",
	"boss_collapse": "res://assets/audio/sfx/boss_collapse.ogg",
	"victory_chord": "res://assets/audio/sfx/victory_chord.ogg",
	"mechanism_shift": "res://assets/audio/sfx/mechanism_shift.ogg",
	"sanctuary_heal": "res://assets/audio/sfx/sanctuary_heal.ogg",
	"secret_shard": "res://assets/audio/sfx/secret_shard.ogg",
	"armor_ricochet": "res://assets/audio/sfx/armor_ricochet.ogg",
	"polarity_flip": "res://assets/audio/sfx/polarity_flip.ogg",
	"split_2x": "res://assets/audio/sfx/split_2x.ogg",
	"heal_resonance": "res://assets/audio/sfx/heal_resonance.ogg",
	"boss_overload_neg": "res://assets/audio/sfx/boss_overload_neg.ogg",
}

const AMBIENCE_PATHS: Dictionary = {
	DomainRegistry.DomainId.ORIGIN: "res://assets/audio/ambience/origin_pad.ogg",
	DomainRegistry.DomainId.ALGEBRA: "res://assets/audio/ambience/algebra_pad.ogg",
}
const BOSS_LAYER_PATH: String = "res://assets/audio/ambience/boss_phase3_layer.ogg"

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _enemy_players: Array[AudioStreamPlayer] = []
var _enemy_idx: int = 0

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _boss_layer_player: AudioStreamPlayer
var _amb_active_is_a: bool = true
var _amb_base_db: float = -10.0
var _amb_tween: Tween = null
var _layer_tween: Tween = null
var _victory_tween: Tween = null
var _intensity_active: bool = false

var _domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA
var _streams: Dictionary = {}
var _last_hit_msec: int = 0


func _ready() -> void:
	var sfx_bus: StringName = &"SFX" if AudioServer.get_bus_index(&"SFX") != -1 else &"Master"
	var amb_bus: StringName = &"Ambience" if AudioServer.get_bus_index(&"Ambience") != -1 else &"Master"

	for _i in range(SFX_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus
		add_child(p)
		_sfx_players.append(p)

	for _j in range(ENEMY_VOICES):
		var ep := AudioStreamPlayer.new()
		ep.bus = sfx_bus
		add_child(ep)
		_enemy_players.append(ep)

	_amb_a = AudioStreamPlayer.new()
	_amb_a.bus = amb_bus
	_amb_a.volume_db = _amb_base_db
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.bus = amb_bus
	_amb_b.volume_db = -60.0
	add_child(_amb_b)

	_boss_layer_player = AudioStreamPlayer.new()
	_boss_layer_player.bus = amb_bus
	_boss_layer_player.volume_db = -60.0
	add_child(_boss_layer_player)

	_preload_all_streams()
	_start_initial_ambience()


func _exit_tree() -> void:
	stop_all_and_release()


func stop_all_and_release() -> void:
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	if _layer_tween and _layer_tween.is_valid():
		_layer_tween.kill()
	if _victory_tween and _victory_tween.is_valid():
		_victory_tween.kill()
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for ep in _enemy_players:
		if is_instance_valid(ep):
			ep.stop()
			ep.stream = null
	if is_instance_valid(_amb_a):
		_amb_a.stop()
		_amb_a.stream = null
	if is_instance_valid(_amb_b):
		_amb_b.stop()
		_amb_b.stream = null
	if is_instance_valid(_boss_layer_player):
		_boss_layer_player.stop()
		_boss_layer_player.stream = null
	_streams.clear()


func _preload_all_streams() -> void:
	for k in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[k])
		if ResourceLoader.exists(path):
			_streams[k] = load(path)
	for dom_id in AMBIENCE_PATHS.keys():
		var apath: String = str(AMBIENCE_PATHS[dom_id])
		if ResourceLoader.exists(apath):
			var st: AudioStream = load(apath) as AudioStream
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
			_streams["amb_" + str(dom_id)] = st
	if ResourceLoader.exists(BOSS_LAYER_PATH):
		var lst: AudioStream = load(BOSS_LAYER_PATH) as AudioStream
		if lst is AudioStreamOggVorbis:
			(lst as AudioStreamOggVorbis).loop = true
		_streams["amb_boss_layer"] = lst


func _get_ambience_stream(dom_id: DomainRegistry.DomainId) -> AudioStream:
	var key: String = "amb_" + str(dom_id)
	if _streams.has(key):
		return _streams[key] as AudioStream
	return _streams.get("amb_" + str(DomainRegistry.DomainId.ALGEBRA), null) as AudioStream


func _start_initial_ambience() -> void:
	var st: AudioStream = _get_ambience_stream(_domain)
	if st == null or not is_instance_valid(_amb_a):
		return
	_amb_a.stream = st
	_amb_a.volume_db = _amb_base_db
	_amb_a.play()
	_amb_active_is_a = true


func set_domain(new_domain: DomainRegistry.DomainId) -> void:
	if new_domain == _domain:
		return
	_domain = new_domain
	var next_st: AudioStream = _get_ambience_stream(_domain)
	if next_st == null:
		return
	var cur_p: AudioStreamPlayer = _amb_a if _amb_active_is_a else _amb_b
	var nxt_p: AudioStreamPlayer = _amb_b if _amb_active_is_a else _amb_a
	if not is_instance_valid(cur_p) or not is_instance_valid(nxt_p):
		return
	_amb_active_is_a = not _amb_active_is_a
	nxt_p.stream = next_st
	nxt_p.volume_db = -55.0
	nxt_p.play()

	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.set_parallel(true)
	_amb_tween.tween_property(nxt_p, "volume_db", _amb_base_db, 1.2).set_ease(Tween.EASE_OUT)
	_amb_tween.tween_property(cur_p, "volume_db", -58.0, 1.2).set_ease(Tween.EASE_IN)
	_amb_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(cur_p):
			cur_p.stop()
	)


func _play_sfx(key: String, volume_db: float = -4.0, pitch_min: float = 0.96, pitch_max: float = 1.04, is_enemy: bool = false) -> void:
	var st: AudioStream = _streams.get(key, null) as AudioStream
	if st == null:
		return
	var p: AudioStreamPlayer = null
	if is_enemy and not _enemy_players.is_empty():
		p = _enemy_players[_enemy_idx]
		_enemy_idx = (_enemy_idx + 1) % _enemy_players.size()
	elif not _sfx_players.is_empty():
		p = _sfx_players[_sfx_idx]
		_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	if not is_instance_valid(p):
		return
	p.stop()
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	p.play()


func play_slash(combo_step: int) -> void:
	var key: String = "slash_%d" % clampi(combo_step + 1, 1, 3)
	_play_sfx(key, -6.5, 0.96, 1.05, false)


func play_hit(heavy: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hit_msec < HIT_COOLDOWN_MSEC:
		return
	_last_hit_msec = now
	# V1.2b : timbre adouci (pitch légèrement plus grave/organique sur enchaînements rapides)
	_play_sfx("hit_heavy" if heavy else "hit_light", -4.2 if heavy else -6.5, 0.88, 0.99, false)


func play_pogo() -> void:
	_play_sfx("pogo", -5.5, 0.97, 1.05, false)


func play_dash() -> void:
	_play_sfx("dash", -7.5, 0.94, 1.06, false)


func play_parry_absorb() -> void:
	_play_sfx("parry_clang", -2.5, 0.98, 1.03, false)


func play_impulse_invert() -> void:
	_play_sfx("impulse_cast", -4.0, 0.96, 1.04, false)


func play_wall_slam() -> void:
	_play_sfx("wall_slam", -2.0, 0.95, 1.03, true)


func play_annihilation_zero() -> void:
	_play_sfx("annihilation_zero", -2.0, 0.98, 1.02, false)


func play_construct_equals() -> void:
	_play_sfx("construct_eq", -4.5, 0.97, 1.03, false)


func play_boss_entry() -> void:
	_play_sfx("boss_entry", -2.0, 0.98, 1.02, true)


func play_boss_slam() -> void:
	_play_sfx("boss_slam", -1.5, 0.95, 1.03, true)


func play_boss_sweep() -> void:
	_play_sfx("boss_sweep", -4.5, 0.96, 1.04, true)


func play_boss_transpose() -> void:
	_play_sfx("boss_transpose", -3.5, 0.97, 1.03, true)


func play_boss_collapse() -> void:
	_play_sfx("boss_collapse", -2.0, 0.96, 1.02, true)


func play_mechanism_shift() -> void:
	_play_sfx("mechanism_shift", -6.5, 0.96, 1.04, false)


func play_sanctuary_heal() -> void:
	_play_sfx("sanctuary_heal", -4.0, 0.99, 1.02, false)


func play_secret_shard() -> void:
	_play_sfx("secret_shard", -3.5, 0.99, 1.02, false)


func play_armor_ricochet() -> void:
	_play_sfx("armor_ricochet", -2.5, 0.96, 1.05, true)


func play_polarity_flip() -> void:
	_play_sfx("polarity_flip", -2.5, 0.98, 1.04, false)


func play_split_2x() -> void:
	_play_sfx("split_2x", -2.0, 0.97, 1.03, true)


func play_heal_resonance() -> void:
	_play_sfx("heal_resonance", -3.0, 0.99, 1.02, false)


func play_boss_overload_neg() -> void:
	_play_sfx("boss_overload_neg", -1.5, 0.96, 1.03, true)


func set_intensity_layer(active: bool) -> void:
	if _intensity_active == active or not is_instance_valid(_boss_layer_player):
		return
	_intensity_active = active
	if _layer_tween and _layer_tween.is_valid():
		_layer_tween.kill()
	_layer_tween = create_tween()
	if active:
		var lst: AudioStream = _streams.get("amb_boss_layer", null) as AudioStream
		if lst == null:
			return
		_boss_layer_player.stream = lst
		_boss_layer_player.volume_db = -52.0
		_boss_layer_player.play()
		_layer_tween.tween_property(_boss_layer_player, "volume_db", -11.5, 0.9).set_ease(Tween.EASE_OUT)
	else:
		_layer_tween.tween_property(_boss_layer_player, "volume_db", -58.0, 0.7).set_ease(Tween.EASE_IN)
		_layer_tween.tween_callback(func() -> void:
			if is_instance_valid(_boss_layer_player):
				_boss_layer_player.stop()
		)


func play_victory_climax() -> void:
	## Coupe la nappe ambiante pendant 0.45 s de silence absolu puis joue l'accord acoustique résolutif.
	var active_amb: AudioStreamPlayer = _amb_a if _amb_active_is_a else _amb_b
	if not is_instance_valid(active_amb):
		_play_sfx("victory_chord", -2.5, 1.0, 1.0, false)
		return
	if _victory_tween and _victory_tween.is_valid():
		_victory_tween.kill()
	_victory_tween = create_tween()
	_victory_tween.tween_property(active_amb, "volume_db", -72.0, 0.06)
	_victory_tween.tween_interval(0.45)
	_victory_tween.tween_callback(func() -> void:
		_play_sfx("victory_chord", -2.5, 1.0, 1.0, false)
	)
	_victory_tween.tween_interval(1.6)
	_victory_tween.tween_property(active_amb, "volume_db", _amb_base_db, 1.8)
