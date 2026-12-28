class_name StudioLocalClock
extends RefCounted

## Horloge locale déterministe (zéro Engine.time_scale global).
## Gère hitstop, ralenti local et pas fixe 24 FPS pour rendu Movie Maker ou lecture temps réel.

var fps: float = 24.0
var shot_time: float = 0.0
var wall_time: float = 0.0
var frame_idx: int = 0
var local_time_scale: float = 1.0
var hitstop_timer: float = 0.0
var paused: bool = false


func reset(target_fps: float = 24.0) -> void:
	fps = maxf(1.0, target_fps)
	shot_time = 0.0
	wall_time = 0.0
	frame_idx = 0
	local_time_scale = 1.0
	hitstop_timer = 0.0
	paused = false


func trigger_hitstop(duration_s: float) -> void:
	hitstop_timer = maxf(hitstop_timer, maxf(0.0, duration_s))


func is_in_hitstop() -> bool:
	return hitstop_timer > 0.0001


func step_fixed(dt: float) -> float:
	## Avance l'horloge locale d'un pas dt.
	## Retourne 0.0 pendant un hitstop (les secousses caméra / flashs utilisent wall_time).
	if paused:
		return 0.0
	wall_time += dt
	frame_idx += 1
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - dt)
		return 0.0
	var sim_dt: float = dt * local_time_scale
	shot_time += sim_dt
	return sim_dt


func seek_time(t_s: float) -> void:
	shot_time = maxf(0.0, t_s)
	wall_time = shot_time
	frame_idx = int(round(shot_time * fps))
	hitstop_timer = 0.0
