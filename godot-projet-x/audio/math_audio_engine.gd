class_name MathAudioEngine
extends Node

## Synthétiseur audio harmonique doux quantifié sur la gamme du domaine actif (7C).
## Zéro bip brut : enveloppes veloutées (sinus + harmoniques douces) + nappe ambiante + silence 0.45s sur victoire.

const SAMPLE_RATE: int = 22050
const POLY_VOICES: int = 10
const HIT_COOLDOWN_MSEC: int = 60

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _drone_player: AudioStreamPlayer
var _drone_base_db: float = -24.0
var _domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA
var _cache: Dictionary = {}
var _last_hit_msec: int = 0


func _ready() -> void:
	for i in range(POLY_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_voices.append(p)

	_drone_player = AudioStreamPlayer.new()
	_drone_player.bus = "Master"
	_drone_player.volume_db = _drone_base_db
	add_child(_drone_player)
	_start_ambient_drone()


func _exit_tree() -> void:
	for v in _voices:
		if is_instance_valid(v):
			v.stop()
			v.stream = null
	if is_instance_valid(_drone_player):
		_drone_player.stop()
		_drone_player.stream = null
	_cache.clear()


func _start_ambient_drone() -> void:
	var freqs: PackedFloat32Array = DomainRegistry.get_drone_hz(_domain)
	var stream := _synth_drone_loop(freqs, 4.0)
	_drone_player.stream = stream
	_drone_player.play()


func set_domain(new_domain: DomainRegistry.DomainId) -> void:
	if new_domain == _domain:
		return
	_domain = new_domain
	_cache.clear()
	if is_instance_valid(_drone_player):
		_start_ambient_drone()


func _play_stream(stream: AudioStreamWAV, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if _voices.is_empty():
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _get_cached(key: String, builder: Callable) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = builder.call()
	return _cache[key]


func play_slash(combo_step: int) -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var note_hz: float = scale_hz[clampi(combo_step, 0, scale_hz.size() - 1)]
	var s := _get_cached("slash_%d" % combo_step, func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(note_hz, 0.14 + combo_step * 0.03)
	)
	_play_stream(s, -8.5, randf_range(0.97, 1.03))


func play_hit(heavy: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hit_msec < HIT_COOLDOWN_MSEC:
		return
	_last_hit_msec = now
	var s := _get_cached("hit_%s" % str(heavy), func() -> AudioStreamWAV:
		return _synth_impact(145.0 if heavy else 210.0, 0.16 if heavy else 0.10, heavy)
	)
	_play_stream(s, -5.0 if heavy else -8.0, randf_range(0.95, 1.05))


func play_pogo() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("pogo", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[4], scale_hz[6]], 0.22, 0.008)
	)
	_play_stream(s, -7.5, randf_range(0.99, 1.03))


func play_dash() -> void:
	var s := _get_cached("dash", func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(310.0, 0.12)
	)
	_play_stream(s, -11.0, randf_range(0.94, 1.06))


func play_parry_absorb() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("parry_absorb", func() -> AudioStreamWAV:
		var n: int = scale_hz.size()
		return _synth_chord([scale_hz[0], scale_hz[mini(3, n - 1)], scale_hz[mini(5, n - 1)], scale_hz[mini(7, n - 1)]], 0.55, 0.005)
	)
	_play_stream(s, -4.5, 1.0)


func play_impulse_invert() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("impulse_invert", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[5], scale_hz[1], 0.24)
	)
	_play_stream(s, -5.5, 1.0)


func play_wall_slam() -> void:
	var s := _get_cached("wall_slam", func() -> AudioStreamWAV:
		return _synth_impact(92.0, 0.28, true)
	)
	_play_stream(s, -3.5, randf_range(0.96, 1.02))


func play_annihilation_zero() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("annihilation_zero", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[0], scale_hz[3], scale_hz[5]], 0.72)
	)
	_play_stream(s, -3.0, 1.0)


func play_construct_equals() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("construct_equals", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[5]], 0.42, 0.012)
	)
	_play_stream(s, -6.0, 1.0)


func play_boss_entry() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_entry", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[3] * 0.5, scale_hz[0]], 0.85)
	)
	_play_stream(s, -3.5, 1.0)


func play_boss_slam() -> void:
	var s := _get_cached("boss_slam", func() -> AudioStreamWAV:
		return _synth_impact(78.0, 0.34, true)
	)
	_play_stream(s, -2.5, 1.0)


func play_boss_sweep() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_sweep", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[1], scale_hz[5], 0.35)
	)
	_play_stream(s, -6.5, 1.0)


func play_boss_transpose() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_transpose", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[2], scale_hz[4], scale_hz[6]], 0.36, 0.01)
	)
	_play_stream(s, -5.5, 1.0)


func play_boss_collapse() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_collapse", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[4], scale_hz[0] * 0.5, 0.48)
	)
	_play_stream(s, -4.0, 1.0)


func play_victory_climax() -> void:
	## Coupe la nappe ambiante pour 0.45s de silence absolu avant l'accord résolutif.
	if _drone_player:
		var tw := create_tween()
		tw.tween_property(_drone_player, "volume_db", -70.0, 0.06)
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
			var s := _get_cached("victory_chord", func() -> AudioStreamWAV:
				var n: int = scale_hz.size()
				return _synth_chord([scale_hz[0], scale_hz[mini(2, n - 1)], scale_hz[mini(3, n - 1)], scale_hz[mini(5, n - 1)], scale_hz[mini(7, n - 1)]], 1.4, 0.04)
			)
			_play_stream(s, -3.5, 1.0)
		)
		tw.tween_interval(1.2)
		tw.tween_property(_drone_player, "volume_db", _drone_base_db, 1.6)


func play_mechanism_shift() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("mech_shift", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[4]], 0.30, 0.015)
	)
	_play_stream(s, -8.5, randf_range(0.98, 1.03))


func play_sanctuary_heal() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("sanctuary_heal", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[4], scale_hz[6]], 0.95, 0.03)
	)
	_play_stream(s, -5.0, 1.0)


func play_secret_shard() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("secret_shard", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[1], scale_hz[3], scale_hz[5], scale_hz[6]], 1.1, 0.02)
	)
	_play_stream(s, -4.5, 1.0)


# --- Soft PCM builders (16-bit mono WAV, smooth envelopes, zero harsh clipping) ---

func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_drone_loop(freqs: PackedFloat32Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var slow_breath: float = 0.85 + 0.15 * sin(TAU * t / duration)
		var val: float = 0.0
		for f_raw in freqs:
			# Snap frequency to exact integer cycles over duration for seamless zero-click loop
			var f: float = roundf(f_raw * duration) / duration
			val += sin(TAU * f * t) * 0.34
			val += sin(TAU * f * 2.0 * t) * 0.08
		out[i] = val * slow_breath * 0.55
	return _pack_pcm16(out, true)


func _synth_chord(freqs: Array, duration: float, attack: float = 0.01) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_cnt: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / maxf(0.001, attack)) * exp(-t * (4.2 / duration))
		var val: float = 0.0
		for f in freqs:
			var ff: float = float(f)
			val += sin(TAU * ff * t) * 0.72 + sin(TAU * ff * 2.0 * t) * 0.18 * exp(-t * 8.0)
		out[i] = val * inv_cnt * env * 0.85
	return _pack_pcm16(out, false)


func _synth_whoosh_pluck(note_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * minf(1.0, t / duration)) * exp(-t * 10.0)
		# Soft low-passed brush ink air + gentle muted pluck
		var noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.16)
		var tone: float = sin(TAU * note_hz * t) * 0.35 * exp(-t * 18.0)
		out[i] = (lp * 0.52 + tone) * env * 0.85
	return _pack_pcm16(out, false)


func _synth_impact(base_hz: float, duration: float, heavy: bool) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var pitch_drop: float = base_hz * (0.45 + 1.15 * exp(-t * 28.0))
		phase += TAU * pitch_drop / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.003) * exp(-t * (5.5 / duration))
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25 if heavy else 0.38)
		var thud: float = sin(phase) * 0.78 + lp * (0.34 if heavy else 0.26) * exp(-t * 34.0)
		out[i] = clampf(thud * env * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)


func _synth_sweep(start_hz: float, end_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var f: float = lerpf(start_hz, end_hz, u * u)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.012) * exp(-u * 3.4)
		out[i] = (sin(phase) * 0.68 + sin(phase * 2.0) * 0.16) * env * 0.8
	return _pack_pcm16(out, false)


func _synth_annihilation(freqs: Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase_sub: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var sub_f: float = lerpf(115.0, 48.0, minf(1.0, t * 4.0))
		phase_sub += TAU * sub_f / float(SAMPLE_RATE)
		var sub_env: float = exp(-t * 5.2)
		var chord_env: float = minf(1.0, t / 0.015) * exp(-u * 3.6)
		var chord_val: float = 0.0
		for f in freqs:
			chord_val += sin(TAU * float(f) * t)
		chord_val /= maxf(1.0, float(freqs.size()))
		out[i] = clampf((sin(phase_sub) * 0.55 * sub_env + chord_val * 0.55 * chord_env) * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)
