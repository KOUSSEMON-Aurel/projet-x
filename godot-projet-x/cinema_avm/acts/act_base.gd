class_name ActBase
extends RefCounted

## Interface de base pour les groupes d'actes du film Animation vs. Math — Édition Astrolabe.
## Stage en coordonnées écran 1280x720 1:1 avec la piste Mocap 24 FPS GPU-trackée d'Astrolabe.

var stage_ctx: Dictionary = {}


func reset_actors(ctx: Dictionary, t: float = 0.0) -> void:
	var hero: AstrolabeCinemaActor = ctx["hero"]
	var euler: EulerLivingActor = ctx["euler"]
	var titan: EulerTitanRig = ctx["titan"]
	var circle: UnitCircleRig = ctx["circle"]
	var bg: VoidBackdrop = ctx["backdrop"]
	var cam: CinemaCamera = ctx["camera"]
	var consts: Array = ctx["constants"]

	bg.reset_state()
	bg.anim_time = t
	cam.set_screen_shake(0.0)

	# Pilote Astrolabe directement depuis la piste Mocap 24 FPS (coordonnées écran exactes 1280x720)
	hero.position = Vector2.ZERO
	hero.rotation = 0.0
	hero.scale = Vector2.ONE
	hero.evaluate_mocap(t)

	# Synchronise par défaut l'horizon du sol avec la télémétrie exacte mesurée sur le plan
	bg.floor_horizon_ratio = clampf(hero.horizon_y / 720.0, 0.56, 0.88)

	euler.visible = false
	euler.actor_alpha = 1.0
	euler.ink_invert = 0.0
	euler.aura_glow = 0.0
	euler.rotation = 0.0
	euler.scale = Vector2.ONE
	euler.chirp_t_hit = -10.0
	euler.set_character("e", "iπ", 114)

	titan.visible = false
	titan.titan_alpha = 1.0
	titan.ink_invert = 0.0
	titan.position = Vector2(640.0, 620.0)
	titan.rotation = 0.0
	titan.titan_scale = 1.0
	titan.show_crowd = true
	titan.roar_intensity = 0.0
	titan.charge_beam = 0.0
	titan.integral_sweep_u = 0.0

	circle.visible = false
	circle.circle_alpha = 1.0
	circle.rotation = 0.0
	circle.line_width = 2.8
	circle.grid_cell_px = 44.0
	circle.grid_alpha = 0.0
	circle.draw_progress = 1.0
	circle.radius_angle = 0.0
	circle.show_radians_count = 0
	circle.show_ortho_waves = 0.0
	circle.show_helix_3d = 0.0
	circle.helix_phase = 0.0
	circle.helix_perspective = 1.0
	circle.show_dashed_wheel = false
	circle.wheel_grip_angle = 0.0
	circle.show_trig_triangle = false
	circle.show_axes_labels = true
	circle.show_radius = true

	for c_node in consts:
		(c_node as Node2D).visible = false


func evaluate(_t: float, _ctx: Dictionary) -> void:
	pass


func draw_back(_ci: CanvasItem, _t: float, _ctx: Dictionary) -> void:
	pass


func draw_front(_ci: CanvasItem, _t: float, _ctx: Dictionary) -> void:
	pass
