class_name AtlasRenderer
extends Node2D

## Rendu vectoriel batché & culled par frustum de l'Atlas ouvert (#030408).
## - 1 ImmediateMesh statique pour les géodésiques + repères d'Origine et des pôles (0 ms/frame).
## - 1 canvas GL_LINES pour le tissu ambiant local (<= 520 px du héros) piloté par MathField W(x, y).
## - 3 couches k ∈ {-1, 0, +1} interpolées (échelle, parallaxe ±14 px, opacité 1.0 vs 0.36).
## - 2 CanvasItem batchés pour tous les points/halos dorés des extrémités (draw_texture_rect).
## - 1 couche Projectiles centralisée + 1 couche FX (Ondes d'Axiome, '^', rappel asymptotique, '=' link, 4 Sceaux).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")
const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_SOFT_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")
const TEX_AMBER_HALO: Texture2D = preload("res://labo/assets/amber_halo.png")
const FONT_MATH: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")
const FONT_UI: Font = preload("res://assets/fonts/STIXTwoText-Regular.ttf")

const SCULPTURE_DEFS := [
	{"id": "origin", "path": "res://game/assets/optical/sculpture_origin_orrery.png", "world_pos": Vector2(0.0, -240.0), "size": 680.0, "alpha": 0.44, "rot_spd": 0.014},
	{"id": "algebra", "path": "res://game/assets/optical/sculpture_algebra_scales.png", "world_pos": Vector2(-3350.0, -240.0), "size": 700.0, "alpha": 0.34, "rot_spd": 0.008},
	{"id": "analysis", "path": "res://game/assets/optical/sculpture_analysis_aurora.png", "world_pos": Vector2(80.0, -1440.0), "size": 760.0, "alpha": 0.34, "rot_spd": 0.006},
	{"id": "polar", "path": "res://game/assets/optical/sculpture_polar_mandala.png", "world_pos": Vector2(3300.0, -240.0), "size": 720.0, "alpha": 0.36, "rot_spd": -0.015},
	{"id": "dimensions", "path": "res://game/assets/optical/sculpture_tesseract_crystal.png", "world_pos": Vector2(180.0, 1280.0), "size": 680.0, "alpha": 0.36, "rot_spd": 0.012},
	{"id": "fractal", "path": "res://game/assets/optical/sculpture_fibonacci_nebula.png", "world_pos": Vector2(-3040.0, 1060.0), "size": 720.0, "alpha": 0.34, "rot_spd": 0.010},
	{"id": "topology", "path": "res://game/assets/optical/sculpture_mobius_torus.png", "world_pos": Vector2(3180.0, -1420.0), "size": 720.0, "alpha": 0.36, "rot_spd": -0.012},
]

const VFX_TEX_PATHS := {
	"annihilation_zero": "res://game/assets/optical/vfx_annihilation_zero.png",
	"slash_crescent": "res://game/assets/optical/vfx_slash_crescent.png",
	"impact_star": "res://game/assets/optical/vfx_impact_star.png",
	"portal_vortex": "res://game/assets/optical/vfx_portal_vortex.png",
	"altar_sigil": "res://game/assets/optical/vfx_altar_sigil.png",
	"shard_crystal": "res://game/assets/optical/vfx_shard_crystal.png",
	"boss_aura": "res://game/assets/optical/vfx_boss_aura.png",
}

const PARALLAX_FORMULAS := [
	{"pos": Vector2(-340.0, -340.0), "text": "e^(iπ) + 1 = 0", "dom": "origin", "size": 22, "ph": 0.2},
	{"pos": Vector2(360.0, -300.0), "text": "X = 0", "dom": "origin", "size": 24, "ph": 1.4},
	{"pos": Vector2(-1520.0, -380.0), "text": "ax + b = c", "dom": "algebra", "size": 24, "ph": 2.1},
	{"pos": Vector2(-2850.0, -360.0), "text": "v⃗ = (x, y)", "dom": "algebra", "size": 22, "ph": 0.8},
	{"pos": Vector2(-4200.0, -420.0), "text": "det(A) = ad − bc", "dom": "algebra", "size": 21, "ph": 3.0},
	{"pos": Vector2(-380.0, -960.0), "text": "∫ f(x) dx", "dom": "analysis", "size": 28, "ph": 1.1},
	{"pos": Vector2(460.0, -1420.0), "text": "f′(x) = lim Δy/Δx", "dom": "analysis", "size": 20, "ph": 2.6},
	{"pos": Vector2(-240.0, -1720.0), "text": "F(b) − F(a)", "dom": "analysis", "size": 22, "ph": 0.4},
	{"pos": Vector2(1980.0, -420.0), "text": "i² = −1", "dom": "polar", "size": 26, "ph": 1.9},
	{"pos": Vector2(2880.0, -460.0), "text": "z = r · e^(iθ)", "dom": "polar", "size": 23, "ph": 0.7},
	{"pos": Vector2(4180.0, -360.0), "text": "cos²θ + sin²θ = 1", "dom": "polar", "size": 20, "ph": 2.9},
	{"pos": Vector2(-320.0, 740.0), "text": "k ∈ {−1, 0, +1}", "dom": "dimensions", "size": 22, "ph": 1.5},
	{"pos": Vector2(560.0, 1180.0), "text": "x′ = x / (d − w)", "dom": "dimensions", "size": 22, "ph": 3.4},
	{"pos": Vector2(-1940.0, 960.0), "text": "φ = (1 + √5) / 2", "dom": "fractal", "size": 24, "ph": 0.9},
	{"pos": Vector2(-3340.0, 880.0), "text": "Σ Fₙ", "dom": "fractal", "size": 30, "ph": 2.3},
	{"pos": Vector2(2360.0, -1240.0), "text": "χ(M) = 0", "dom": "topology", "size": 25, "ph": 1.7},
	{"pos": Vector2(3540.0, -1720.0), "text": "y = 1 / x", "dom": "topology", "size": 24, "ph": 0.5},
]

const PUZZLE_TETHERS := [
	{"pid": "puzzle_west_balance", "from": Vector2(-3260.0, -240.0), "to": Vector2(-3720.0, -200.0), "col": MathField.COL_ALG},
	{"pid": "puzzle_north_curve", "from": Vector2(50.0, -680.0), "to": Vector2(80.0, -1380.0), "col": MathField.COL_ANA},
	{"pid": "puzzle_east_optical", "from": Vector2(2880.0, -35.0), "to": Vector2(3280.0, -180.0), "col": MathField.COL_TRI},
	{"pid": "puzzle_south_4d", "from": Vector2(180.0, 1100.0), "to": Vector2(180.0, 1395.0), "col": MathField.COL_DIM},
	{"pid": "puzzle_fractal_fib", "from": Vector2(-3170.0, 860.0), "to": Vector2(-3180.0, 1220.0), "col": MathField.COL_SEQ},
	{"pid": "puzzle_topo_mobius", "from": Vector2(2980.0, -1360.0), "to": Vector2(3380.0, -1480.0), "col": MathField.COL_TOPO},
]

const COL_WHITE := Color(0.949, 0.965, 0.988, 0.98)  # #F2F6FC
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.82)  # #5C7394
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)   # #F2D29B
const COL_AMBER := Color(1.00, 0.369, 0.188, 0.96)   # #FF5E30
const COL_AMBER_HOT := Color(1.00, 0.678, 0.380, 1.0)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.94)

const GRAD_RADIUS_PX := 400.0
const FABRIC_RADIUS_PX := 520.0

var math_field: MathField = null
var geometry: AtlasGeometry = null
var game_state: GameState = null
var camera_ref: Camera2D = null

var hero_pos: Vector2 = Vector2.ZERO
var hero_k: int = 0
var combat_focus: float = 0.0 # 0 = explore, 1 = combat/boss (-45 % tissu arrière-plan)
var void_energy: float = 0.0
var resolved_gold_blend: float = 0.0 # 1.0 lors de la séquence de fin silencieuse
var active_boss_arena_pos := Vector2.ZERO
var active_boss_arena_r: float = 0.0
var active_boss_arena_arc: float = TAU
var active_boss_arena_col: Color = COL_AMBER

# Puzzles visuels (Optique Est double miroir 45° + Nœuds de résonance Nord)
var optical_emitter := Vector2(2420.0, -335.0)
var optical_receptor := Vector2(2880.0, -35.0)
var optical_mirror_id: String = "east_pivot_seg_1"
var optical_mirror_id_2: String = "east_pivot_seg_2"
var optical_solved: bool = false
var north_puzzle_solved: bool = false
var _fx_show_optical: bool = false
var _fx_show_north_pz: bool = false
var _fx_show_tethers: bool = false
var _fx_vis_rect := Rect2()
var _fx_slow_tick: int = 0
var ecosystem: MathEcosystem = null

# Rappel asymptotique visuel
var recall_active: bool = false
var recall_p0 := Vector2.ZERO
var recall_ctrl := Vector2.ZERO
var recall_p1 := Vector2.ZERO
var recall_u: float = 0.0

# Référence directe au pool projectiles de MainGame
var projectiles_ref: Array[Dictionary] = []
var eq_links_ref: Array[Dictionary] = []
var boss_extra_lines_pts := PackedVector2Array()
var boss_extra_lines_col := PackedColorArray()

var _time: float = 0.0
var _plane_alpha := PackedFloat32Array([0.36, 1.0, 0.36])
var _plane_scale := PackedFloat32Array([0.94, 1.0, 1.05])
var _plane_tint_w := PackedFloat32Array([0.0, 1.0, 0.0])

var _bg_static_node: Node2D
var _bg_parallax_node: Node2D
var _south_tesseract: Node2D
var _filaments_canvas: Node2D
var _bg_rings_cw: Node2D
var _bg_rings_ccw: Node2D
var _ambient_canvas: Node2D
var _plane_nodes: Array[Node2D] = []
var _plane_batches: Array = []
var _plane_axis_nodes: Array[Node2D] = []
var _plane_axis_batches: Array = []
var _plane_axis_thin_pts: Array[PackedVector2Array] = []
var _plane_axis_thin_col: Array[PackedColorArray] = []
var _plane_static_nodes: Array[Node2D] = []
var _plane_polar_batches: Array = []
var _plane_polar_nonempty: Array[bool] = [false, false, false]
var _plane_curve_nodes: Array[Node2D] = []
var _plane_curve_batches: Array = []
var _plane_curve_nonempty: Array[bool] = [false, false, false]
var _plane_curve_thin_pts: Array[PackedVector2Array] = []
var _plane_curve_thin_col: Array[PackedColorArray] = []
var _plane_thin_pts: Array[PackedVector2Array] = []
var _plane_thin_col: Array[PackedColorArray] = []
var _plane_last_cam: Array[Vector2] = [Vector2(99999, 99999), Vector2(99999, 99999), Vector2(99999, 99999)]
var _plane_last_zoom: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0, -1.0])
var _grad_canvas: Node2D
var _grad_pts := PackedVector2Array()
var _grad_col := PackedColorArray()
var _last_amb_pos := Vector2(99999, 99999)
var _last_grad_pos := Vector2(99999, 99999)
var _proj_was_nonempty: bool = true
var _fx_was_nonempty: bool = true
var _dots_canvas: Node2D
var _halos_canvas: Node2D
var _glow_canvas: Node2D
var _eco_canvas: Node2D
var _landmarks_canvas: Node2D
var _im_eco := ImmediateMesh.new()
var _eco_has_surf: bool = false
var _eco_pts := PackedVector2Array()
var _eco_col := PackedColorArray()
var _im_lm := ImmediateMesh.new()
var _lm_has_surf: bool = false
var _lm_pts := PackedVector2Array()
var _lm_col := PackedColorArray()
var _eco_tick: int = 0
var _eco_dt_accum: float = 0.0
var _glow_pos := PackedVector2Array()
var _glow_size := PackedFloat32Array()
var _glow_tex_idx := PackedInt32Array() # 0=soft, 1=gold, 2=amber
var _glow_col := PackedColorArray()
var _tess_proj := PackedVector2Array()
var _tess_pts := PackedVector2Array()
var _tess_col := PackedColorArray()
var _markers_canvas: Node2D
var _actors_canvas: Node2D
var _proj_canvas: Node2D
var _fx_canvas: Node2D
var _seals_canvas: Node2D
var _seals_inner_node: Node2D
var _seals_outer_node: Node2D
var _seals_orbit_node: Node2D
var _im_seals_inner := ImmediateMesh.new()
var _im_seals_outer := ImmediateMesh.new()
var _im_seals_orbit := ImmediateMesh.new()
var _seals_inner_has: bool = false
var _seals_outer_has: bool = false
var _seals_orbit_has: bool = false
var _last_seals_key: int = -1
var _im_markers_thin := ImmediateMesh.new()
var _markers_thin_has: bool = false
var _vb_markers = VEC_BATCH_SCRIPT.new()
var _markers_thin_pts := PackedVector2Array()
var _markers_thin_col := PackedColorArray()
var _markers_fg_pts := PackedVector2Array()
var _markers_fg_col := PackedColorArray()
var _im_actors_thin := ImmediateMesh.new()
var _actors_thin_has: bool = false
var _vb_actors = VEC_BATCH_SCRIPT.new()
var _actors_thin_pts := PackedVector2Array()
var _actors_thin_col := PackedColorArray()
var _actors_fg_pts := PackedVector2Array()
var _actors_fg_col := PackedColorArray()

var _im_bg := ImmediateMesh.new()
var _bg_has_surf: bool = false
var _im_parallax := ImmediateMesh.new()
var _parallax_has_surf: bool = false
var _im_tess := ImmediateMesh.new()
var _tess_has_surf: bool = false
var _im_filaments := ImmediateMesh.new()
var _filaments_has_surf: bool = false
var _last_seal_mask: int = -1
var _last_gold_blend: float = -1.0
var _last_par_alpha: float = -1.0
var _im_amb := ImmediateMesh.new()
var _amb_has_surf: bool = false
var _im_grad := ImmediateMesh.new()
var _grad_has_surf: bool = false
var _im_seals := ImmediateMesh.new()
var _seals_has_surf: bool = false
var _im_proj := ImmediateMesh.new()
var _proj_has_surf: bool = false
var _im_fx := ImmediateMesh.new()
var _fx_has_surf: bool = false
var _im_plane_thin: Array[ImmediateMesh] = []
var _plane_thin_has: Array[bool] = [false, false, false]
var _im_axis_thin: Array[ImmediateMesh] = []
var _axis_thin_has: Array[bool] = [false, false, false]
var _im_curve_thin: Array[ImmediateMesh] = []
var _curve_thin_has: Array[bool] = [false, false, false]
var _last_cam_xform := Vector2(99999, 99999)
var _last_bg_alpha: float = -1.0
var _fx_dt_accum: float = 0.0
var _im_bg_cw := ImmediateMesh.new()
var _im_bg_ccw := ImmediateMesh.new()
var _seals_tick: int = 0
var _vb_proj = VEC_BATCH_SCRIPT.new()
var _vb_fx = VEC_BATCH_SCRIPT.new()
var _vb_seals = VEC_BATCH_SCRIPT.new()

# Buffers de travail réutilisés (0 allocation heap)
var _tmp_mid_pts := PackedVector2Array()
var _tmp_mid_col := PackedColorArray()
var _tmp_fg_pts := PackedVector2Array()
var _tmp_fg_col := PackedColorArray()
var _amb_pts := PackedVector2Array()
var _amb_col := PackedColorArray()
var _proj_thin_pts := PackedVector2Array()
var _proj_thin_col := PackedColorArray()
var _proj_fg_pts := PackedVector2Array()
var _proj_fg_col := PackedColorArray()
var _fx_thin_pts := PackedVector2Array()
var _fx_thin_col := PackedColorArray()
var _fx_fg_pts := PackedVector2Array()
var _fx_fg_col := PackedColorArray()
var _dot_positions := PackedVector2Array()
var _dot_colors := PackedColorArray()
var _halo_positions := PackedVector2Array()
var _halo_colors := PackedColorArray()

# Pools FX pré-alloués
var _double_jumps: Array[Dictionary] = []
var _dj_cursor: int = 0
var _axiom_waves: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _spark_cursor: int = 0
var _rings: Array[Dictionary] = []
var _ring_cursor: int = 0
var _death_shards: Array[Dictionary] = []
var _shard_cursor: int = 0
var _surface_waves: Array[Dictionary] = []
var _wave_cursor: int = 0
var _shards_ref: Array = []
var _altars_ref: Array = []
var _beacons_ref: Array = []

# v3.0 — 3-Tier Visual Overhaul: Blender Optical Sculptures (Sprite2D), Pre-Warm, Diegetic Badges, Pooled VFX & Equation Popups
var _sculpture_sprite: Sprite2D
var _formulas_canvas: Node2D
var _prewarm_canvas: Node2D
var _world_badges_canvas: Node2D
var _opt_vfx_canvas: Node2D
var _popups_canvas: Node2D
var _impact_layer: CanvasLayer
var _impact_rect: ColorRect

var _sculpture_tex: Array[Texture2D] = []
var _active_sculpture_idx: int = -1
var _formulas_local_vis := Rect2()
var _formulas_wide_zoom: bool = false
var _formulas_last_cam := Vector2(99999, 99999)
var _prewarm_frames_left: int = 2
var _vfx_tex: Dictionary = {}

var _eq_popups: Array[Dictionary] = []
var _eq_popup_cursor: int = 0
var _opt_vfx: Array[Dictionary] = []
var _opt_vfx_cursor: int = 0
var _opt_vfx_seq: int = 0
var _opt_vfx_top := PackedInt32Array()
var _popups_was_nonempty: bool = false
var _opt_vfx_was_nonempty: bool = false
var _popups_dirty: bool = false
var _popups_tick: int = 0
var _title_clean_mode: bool = false
var _badges_dirty: bool = true
var _badges_last_cam := Vector2(99999, 99999)
var _badges_last_w: float = -99.0
var _badges_last_k: int = 99

var _prompt_visible: bool = false
var _prompt_pos := Vector2.ZERO
var _prompt_key: String = ""
var _prompt_action: String = ""
var _prompt_accent: Color = COL_GOLD

var _aim_prev_visible: bool = false
var _aim_prev_pos := Vector2.ZERO
var _aim_prev_text: String = ""
var _aim_prev_accent: Color = COL_GOLD

var _impact_timer: float = 0.0
var _impact_dur: float = 0.055
var _impact_col: Color = COL_GOLD

var _rescued_spirits: Array[Dictionary] = []
var _act0_blockade_active: bool = false
var _act0_blockade_pos := Vector2(360.0, -44.0)
var _act0_blockade_hp: float = 1.0
var _badges_vis_rect := Rect2()
var _badges_show_micro: bool = true


func setup(mf: MathField, geo: AtlasGeometry, gs: GameState, cam: Camera2D) -> void:
	math_field = mf
	geometry = geo
	game_state = gs
	camera_ref = cam
	_init_pools()
	reload_optical_assets()
	ecosystem = MathEcosystem.new()
	ecosystem.setup(math_field)
	_build_layers()
	_bake_static_atlas_backdrop()
	_bake_domain_parallax_signatures()
	_rebuild_origin_filaments(0, 0.0)
	_bake_static_polar_rings()


func reload_optical_assets() -> int:
	## Charge prudemment les 14 textures optiques Blender (7 sculptures + 7 VFX) si présentes.
	var loaded := 0
	_sculpture_tex.clear()
	_sculpture_tex.resize(SCULPTURE_DEFS.size())
	for i in range(SCULPTURE_DEFS.size()):
		var p: String = str(SCULPTURE_DEFS[i]["path"])
		if ResourceLoader.exists(p):
			var t: Texture2D = ResourceLoader.load(p) as Texture2D
			_sculpture_tex[i] = t
			if t != null:
				loaded += 1
		else:
			_sculpture_tex[i] = null
	_vfx_tex.clear()
	for k in VFX_TEX_PATHS.keys():
		var vp: String = str(VFX_TEX_PATHS[k])
		if ResourceLoader.exists(vp):
			var vt: Texture2D = ResourceLoader.load(vp) as Texture2D
			if vt != null:
				_vfx_tex[k] = vt
				loaded += 1
	return loaded


func get_loaded_optical_count() -> int:
	var c := 0
	for t in _sculpture_tex:
		if t != null:
			c += 1
	c += _vfx_tex.size()
	return c


func _init_pools() -> void:
	_double_jumps.clear()
	for _i in range(6):
		_double_jumps.append({"active": false, "pos": Vector2.ZERO, "dir": Vector2.UP, "age": 0.0, "dur": 0.36})
	_axiom_waves.clear()
	for _i in range(4):
		_axiom_waves.append({"active": false, "pos": Vector2.ZERO, "age": 0.0, "dur": 2.4, "max_r": 4600.0, "col": COL_GOLD})
	_sparks.clear()
	for _i in range(48):
		_sparks.append({"active": false, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "age": 0.0, "dur": 0.28, "col": COL_GOLD})
	_rings.clear()
	for _i in range(16):
		_rings.append({"active": false, "pos": Vector2.ZERO, "age": 0.0, "dur": 0.38, "r0": 8.0, "r1": 110.0, "col": COL_GOLD})
	_death_shards.clear()
	for _i in range(64):
		_death_shards.append({"active": false, "pos": Vector2.ZERO, "vel": Vector2.ZERO, "ang": 0.0, "vang": 0.0, "len": 12.0, "age": 0.0, "dur": 0.65, "col": COL_AMBER})
	_surface_waves.clear()
	for _i in range(8):
		_surface_waves.append({"active": false, "pos": Vector2.ZERO, "age": 0.0, "dur": 0.35, "col": COL_GOLD, "k": 0})
	_eq_popups.clear()
	for _i in range(24):
		_eq_popups.append({"active": false, "pos": Vector2.ZERO, "text": "", "col": COL_GOLD, "major": false, "age": 0.0, "dur": 0.95})
	_opt_vfx.clear()
	for _i in range(16):
		_opt_vfx.append({"active": false, "kind": "impact_star", "pos": Vector2.ZERO, "col": COL_GOLD, "scale": 1.0, "rot": 0.0, "age": 0.0, "dur": 0.35, "seq": 0})
	_tess_proj.resize(16)


func _build_layers() -> void:
	_bg_static_node = Node2D.new()
	_bg_static_node.name = "AtlasStaticBackdrop"
	_bg_static_node.z_index = -14
	_bg_static_node.draw.connect(func() -> void:
		if _bg_has_surf:
			_bg_static_node.draw_mesh(_im_bg, null)
	)
	add_child(_bg_static_node)

	_bg_rings_cw = Node2D.new()
	_bg_rings_cw.position = Vector2(0.0, -240.0)
	_bg_rings_cw.draw.connect(func() -> void: _bg_rings_cw.draw_mesh(_im_bg_cw, null))
	_bg_static_node.add_child(_bg_rings_cw)

	_bg_rings_ccw = Node2D.new()
	_bg_rings_ccw.position = Vector2(0.0, -240.0)
	_bg_rings_ccw.draw.connect(func() -> void: _bg_rings_ccw.draw_mesh(_im_bg_ccw, null))
	_bg_static_node.add_child(_bg_rings_ccw)

	_bg_parallax_node = Node2D.new()
	_bg_parallax_node.name = "DomainParallaxSignatures"
	_bg_parallax_node.z_index = -13
	_bg_parallax_node.draw.connect(func() -> void:
		if _parallax_has_surf:
			_bg_parallax_node.draw_mesh(_im_parallax, null)
	)
	add_child(_bg_parallax_node)

	_south_tesseract = Node2D.new()
	_south_tesseract.name = "SouthDistantTesseract"
	_south_tesseract.position = Vector2(180.0, 1280.0) * 0.86
	_south_tesseract.draw.connect(func() -> void:
		if _tess_has_surf:
			_south_tesseract.draw_mesh(_im_tess, null)
	)
	_bg_parallax_node.add_child(_south_tesseract)

	_landmarks_canvas = Node2D.new()
	_landmarks_canvas.name = "DomainAnimatedLandmarks"
	_landmarks_canvas.z_index = 0
	_landmarks_canvas.draw.connect(func() -> void:
		if _lm_has_surf:
			_landmarks_canvas.draw_mesh(_im_lm, null)
	)
	_bg_parallax_node.add_child(_landmarks_canvas)

	var sc_mat := CanvasItemMaterial.new()
	sc_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sculpture_sprite = Sprite2D.new()
	_sculpture_sprite.name = "BlenderOpticalSculpture"
	_sculpture_sprite.material = sc_mat
	_sculpture_sprite.z_index = -1
	_sculpture_sprite.visible = false
	_bg_parallax_node.add_child(_sculpture_sprite)

	_formulas_canvas = Node2D.new()
	_formulas_canvas.name = "ParallaxMathFormulas"
	_formulas_canvas.z_index = -1
	_formulas_canvas.draw.connect(_draw_parallax_formulas)
	_bg_parallax_node.add_child(_formulas_canvas)

	_prewarm_canvas = Node2D.new()
	_prewarm_canvas.name = "OpticalTexturePrewarm"
	_prewarm_canvas.z_index = -15
	_prewarm_canvas.draw.connect(_draw_prewarm_textures)
	add_child(_prewarm_canvas)

	_eco_canvas = Node2D.new()
	_eco_canvas.name = "LivingMathEcosystem"
	_eco_canvas.z_index = -11
	_eco_canvas.draw.connect(func() -> void:
		if _eco_has_surf:
			_eco_canvas.draw_mesh(_im_eco, null)
	)
	add_child(_eco_canvas)

	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow_canvas = Node2D.new()
	_glow_canvas.name = "BatchedGlowLayer"
	_glow_canvas.material = glow_mat
	_glow_canvas.z_index = -9
	_glow_canvas.draw.connect(_draw_batched_glow_layer)
	add_child(_glow_canvas)

	_filaments_canvas = Node2D.new()
	_filaments_canvas.name = "OriginAxiomFilaments"
	_filaments_canvas.z_index = -11
	_filaments_canvas.draw.connect(func() -> void:
		if _filaments_has_surf:
			_filaments_canvas.draw_mesh(_im_filaments, null)
	)
	add_child(_filaments_canvas)

	_ambient_canvas = Node2D.new()
	_ambient_canvas.name = "LocalMathFabric"
	_ambient_canvas.z_index = -10
	_ambient_canvas.draw.connect(_draw_ambient_fabric)
	add_child(_ambient_canvas)

	_seals_canvas = Node2D.new()
	_seals_canvas.name = "OriginAxiomSeals"
	_seals_canvas.position = Vector2(0.0, -240.0)
	_seals_canvas.z_index = -4
	add_child(_seals_canvas)

	_seals_inner_node = Node2D.new()
	_seals_inner_node.draw.connect(func() -> void:
		if _seals_inner_has:
			_seals_inner_node.draw_mesh(_im_seals_inner, null)
	)
	_seals_canvas.add_child(_seals_inner_node)

	_seals_outer_node = Node2D.new()
	_seals_outer_node.draw.connect(func() -> void:
		if _seals_outer_has:
			_seals_outer_node.draw_mesh(_im_seals_outer, null)
	)
	_seals_canvas.add_child(_seals_outer_node)

	_seals_orbit_node = Node2D.new()
	_seals_orbit_node.draw.connect(func() -> void:
		if _seals_orbit_has:
			_seals_orbit_node.draw_mesh(_im_seals_orbit, null)
		_vb_seals.end_and_draw_cached(_seals_orbit_node)
	)
	_seals_canvas.add_child(_seals_orbit_node)

	var z_for_idx := [0, 2, 4]
	for idx in range(3):
		var pn := Node2D.new()
		pn.name = "PlaneK_%d" % (idx - 1)
		pn.z_index = int(z_for_idx[idx])
		var ci: int = idx
		pn.draw.connect(func() -> void: _draw_plane_cached(ci))
		add_child(pn)
		_plane_nodes.append(pn)
		_plane_batches.append(VEC_BATCH_SCRIPT.new())
		_plane_thin_pts.append(PackedVector2Array())
		_plane_thin_col.append(PackedColorArray())
		_im_plane_thin.append(ImmediateMesh.new())
		_im_axis_thin.append(ImmediateMesh.new())
		_im_curve_thin.append(ImmediateMesh.new())

		var apn := Node2D.new()
		apn.name = "AxisDynamic_%d" % (idx - 1)
		apn.draw.connect(func() -> void:
			if _axis_thin_has[ci]:
				apn.draw_mesh(_im_axis_thin[ci], null)
			_plane_axis_batches[ci].end_and_draw_cached(apn)
		)
		pn.add_child(apn)
		_plane_axis_nodes.append(apn)
		_plane_axis_batches.append(VEC_BATCH_SCRIPT.new())
		_plane_axis_thin_pts.append(PackedVector2Array())
		_plane_axis_thin_col.append(PackedColorArray())

		var spn := Node2D.new()
		spn.name = "PolarStatic_%d" % (idx - 1)
		spn.draw.connect(func() -> void: _plane_polar_batches[ci].end_and_draw_cached(_plane_static_nodes[ci]))
		pn.add_child(spn)
		_plane_static_nodes.append(spn)
		_plane_polar_batches.append(VEC_BATCH_SCRIPT.new())

		var cpn := Node2D.new()
		cpn.name = "CurveCached_%d" % (idx - 1)
		cpn.draw.connect(func() -> void:
			if _curve_thin_has[ci]:
				cpn.draw_mesh(_im_curve_thin[ci], null)
			_plane_curve_batches[ci].end_and_draw_cached(cpn)
		)
		pn.add_child(cpn)
		_plane_curve_nodes.append(cpn)
		_plane_curve_batches.append(VEC_BATCH_SCRIPT.new())
		_plane_curve_thin_pts.append(PackedVector2Array())
		_plane_curve_thin_col.append(PackedColorArray())

	_grad_canvas = Node2D.new()
	_grad_canvas.name = "LocalAxisGraduations"
	_grad_canvas.z_index = 3
	_grad_canvas.draw.connect(_draw_local_graduations)
	add_child(_grad_canvas)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halos_canvas = Node2D.new()
	_halos_canvas.name = "BatchedEndpointHalos"
	_halos_canvas.material = add_mat
	_halos_canvas.z_index = 3
	_halos_canvas.draw.connect(_draw_batched_halos)
	add_child(_halos_canvas)

	_dots_canvas = Node2D.new()
	_dots_canvas.name = "BatchedEndpointDots"
	_dots_canvas.z_index = 3
	_dots_canvas.draw.connect(_draw_batched_dots)
	add_child(_dots_canvas)

	_markers_canvas = Node2D.new()
	_markers_canvas.name = "CentralBatchedMarkers"
	_markers_canvas.z_index = 4
	_markers_canvas.draw.connect(func() -> void:
		if _markers_thin_has:
			_markers_canvas.draw_mesh(_im_markers_thin, null)
		_vb_markers.end_and_draw_cached(_markers_canvas)
	)
	add_child(_markers_canvas)

	_actors_canvas = Node2D.new()
	_actors_canvas.name = "CentralBatchedActors"
	_actors_canvas.z_index = 5
	_actors_canvas.draw.connect(func() -> void:
		if _actors_thin_has:
			_actors_canvas.draw_mesh(_im_actors_thin, null)
		_vb_actors.end_and_draw_cached(_actors_canvas)
	)
	add_child(_actors_canvas)

	_proj_canvas = Node2D.new()
	_proj_canvas.name = "CentralProjectiles"
	_proj_canvas.z_index = 8
	_proj_canvas.draw.connect(_draw_projectiles)
	add_child(_proj_canvas)

	_fx_canvas = Node2D.new()
	_fx_canvas.name = "CentralFX"
	_fx_canvas.z_index = 10
	_fx_canvas.draw.connect(_draw_fx)
	add_child(_fx_canvas)

	_world_badges_canvas = Node2D.new()
	_world_badges_canvas.name = "DiegeticWorldBadges"
	_world_badges_canvas.z_index = 6
	_world_badges_canvas.draw.connect(_draw_world_badges_and_spirits)
	add_child(_world_badges_canvas)

	var opt_add_mat := CanvasItemMaterial.new()
	opt_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_opt_vfx_canvas = Node2D.new()
	_opt_vfx_canvas.name = "PooledOpticalVFX"
	_opt_vfx_canvas.material = opt_add_mat
	_opt_vfx_canvas.z_index = 11
	_opt_vfx_canvas.visible = false
	_opt_vfx_canvas.draw.connect(_draw_optical_vfx)
	add_child(_opt_vfx_canvas)

	_popups_canvas = Node2D.new()
	_popups_canvas.name = "WorldEquationPopups"
	_popups_canvas.z_index = 12
	_popups_canvas.visible = false
	_popups_canvas.draw.connect(_draw_popups_and_prompts)
	add_child(_popups_canvas)

	_impact_layer = CanvasLayer.new()
	_impact_layer.name = "ImpactFlashLayer"
	_impact_layer.layer = 9
	add_child(_impact_layer)
	_impact_rect = ColorRect.new()
	_impact_rect.name = "ImpactFlashRect"
	_impact_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_rect.color = Color(1.0, 0.92, 0.72, 0.0)
	_impact_rect.visible = false
	_impact_layer.add_child(_impact_rect)


static func fill_line_mesh(im: ImmediateMesh, pts: PackedVector2Array, cols: PackedColorArray) -> bool:
	im.clear_surfaces()
	var n: int = mini(pts.size() >> 1, cols.size())
	if n <= 0:
		return false
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(n):
		im.surface_set_color(cols[i])
		im.surface_add_vertex_2d(pts[i * 2])
		im.surface_add_vertex_2d(pts[i * 2 + 1])
	im.surface_end()
	return true


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _append_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, rx: float, ry: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var prev := center + Vector2(cos(a0) * rx, sin(a0) * ry)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := center + Vector2(cos(a) * rx, sin(a) * ry)
		_push(pts, cols, prev, cur, c)
		prev = cur


func _bake_static_atlas_backdrop() -> void:
	var pts_t := PackedVector2Array()
	var col_t := PackedColorArray()
	var pts_g := PackedVector2Array()
	var col_g := PackedColorArray()

	var slate := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.82)
	var faint := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.40)

	# Grands axes cardinaux de l'Atlas infini v2.0 (12 200 × 4 200 px)
	_push(pts_t, col_t, Vector2(-6000, 0), Vector2(6200, 0), faint)
	_push(pts_t, col_t, Vector2(0, -2200), Vector2(0, 2000), slate)
	var tx_m: int = -5760
	while tx_m <= 5760:
		if tx_m != 0:
			var maj_x: bool = (tx_m % 1280) == 0
			var hh_x: float = 11.0 if maj_x else 5.0
			_push(pts_t, col_t, Vector2(float(tx_m), -hh_x), Vector2(float(tx_m), hh_x), COL_GOLD if maj_x else faint)
		tx_m += 640
	var ty: int = -2080
	while ty <= 1920:
		if ty != 0:
			var maj: bool = (ty % 640) == 0
			var hw: float = 10.0 if maj else 4.5
			_push(pts_t, col_t, Vector2(-hw, float(ty)), Vector2(hw, float(ty)), COL_GOLD if maj else faint)
		ty += 160

	# Les 4 géodésiques principales + 4 arcs hybrides (révélés au grand dézoom 0.44×)
	if math_field:
		for g in math_field.geodesics:
			var p0: Vector2 = g["p0"]
			var ctrl: Vector2 = g["c"]
			var p1: Vector2 = g["p1"]
			var dom: String = str(g["domain"])
			var is_main: bool = not dom.begins_with("hybrid_")
			var gc: Color = g["color"]
			var lc := Color(gc.r, gc.g, gc.b, 0.78 if is_main else 0.42)
			var steps: int = 28 if is_main else 22
			for i in range(steps):
				if not is_main and (i % 2 == 1):
					continue
				var u0: float = float(i) / float(steps)
				var u1: float = float(i + 1) / float(steps)
				var a: Vector2 = (1.0 - u0) * (1.0 - u0) * p0 + 2.0 * (1.0 - u0) * u0 * ctrl + u0 * u0 * p1
				var b: Vector2 = (1.0 - u1) * (1.0 - u1) * p0 + 2.0 * (1.0 - u1) * u1 * ctrl + u1 * u1 * p1
				if is_main:
					_push(pts_g, col_g, a, b, lc)
				else:
					_push(pts_t, col_t, a, b, lc)

		# Grands cercles de construction lointains autour de chaque pôle
		for p in math_field.poles:
			var pos: Vector2 = p["pos"]
			var acc: Color = p["accent"]
			var pc := Color(acc.r, acc.g, acc.b, 0.44)
			var rad: float = 420.0 if str(p["domain"]) == "origin" else 620.0
			for q in range(4):
				var q0: float = float(q) * PI * 0.5 + 0.14
				var q1: float = float(q + 1) * PI * 0.5 - 0.14
				_append_arc(pts_t, col_t, pos, rad, rad, q0, q1, 14, pc)
			_append_arc(pts_t, col_t, pos, rad * 1.45, rad * 1.45, 0.25, PI * 0.75, 10, Color(pc.r, pc.g, pc.b, 0.24))
			_append_arc(pts_t, col_t, pos, rad * 1.45, rad * 1.45, PI + 0.25, PI * 1.75, 10, Color(pc.r, pc.g, pc.b, 0.24))

	_im_bg.clear_surfaces()
	_im_bg.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(mini(pts_t.size() >> 1, col_t.size())):
		_im_bg.surface_set_color(col_t[i])
		_im_bg.surface_add_vertex_2d(pts_t[i * 2])
		_im_bg.surface_add_vertex_2d(pts_t[i * 2 + 1])
	for i in range(mini(pts_g.size() >> 1, col_g.size())):
		_im_bg.surface_set_color(col_g[i])
		_im_bg.surface_add_vertex_2d(pts_g[i * 2])
		_im_bg.surface_add_vertex_2d(pts_g[i * 2 + 1])
	_im_bg.surface_end()
	_bg_has_surf = true
	_bg_static_node.queue_redraw()

	_bake_origin_rings(_im_bg_cw, [340.0, 980.0, 1680.0], COL_SLATE)
	_bake_origin_rings(_im_bg_ccw, [620.0, 1320.0], COL_GOLD)


func _bake_domain_parallax_signatures() -> void:
	# Signatures architecturales vectorielles par domaine (ImmediateMesh pur, opacité 12-16 %, ZÉRO mur/boîte).
	# Placées à domain_center * 0.86 car _bg_parallax_node se déplace de cam_pos * 0.14.
	var pts := PackedVector2Array()
	var cols := PackedColorArray()

	# 1. ALGÈBRE (Ouest) : grandes balances monumentales & crochets [ ] or pâle (16-22 %)
	var wa := Vector2(-3350.0, -180.0) * 0.86
	var ca := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.22)
	var ca_dim := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.14)
	_push(pts, cols, wa + Vector2(0.0, -480.0), wa + Vector2(0.0, 280.0), ca)
	_push(pts, cols, wa + Vector2(-560.0, -240.0), wa + Vector2(560.0, -200.0), ca)
	for sx in [-1.0, 1.0]:
		var px: float = wa.x + float(sx) * 460.0
		var py: float = wa.y - (236.0 if sx < 0.0 else 204.0)
		_push(pts, cols, Vector2(px, py), Vector2(px - 110.0, py + 230.0), ca_dim)
		_push(pts, cols, Vector2(px, py), Vector2(px + 110.0, py + 230.0), ca_dim)
		_push(pts, cols, Vector2(px - 135.0, py + 230.0), Vector2(px + 135.0, py + 230.0), ca)
		var bx: float = wa.x + float(sx) * 820.0
		var dx: float = -float(sx) * 68.0
		_push(pts, cols, Vector2(bx + dx, wa.y - 440.0), Vector2(bx, wa.y - 440.0), ca)
		_push(pts, cols, Vector2(bx, wa.y - 440.0), Vector2(bx, wa.y + 340.0), ca)
		_push(pts, cols, Vector2(bx, wa.y + 340.0), Vector2(bx + dx, wa.y + 340.0), ca)
	_push(pts, cols, wa + Vector2(-62.0, -26.0), wa + Vector2(62.0, -26.0), ca)
	_push(pts, cols, wa + Vector2(-62.0, 26.0), wa + Vector2(62.0, 26.0), ca)

	# 2. ANALYSE (Nord) : faisceaux de courbes de niveau / dérivées émeraude douce
	var wn := Vector2(80.0, -1380.0) * 0.86
	var cn := Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.24)
	for li in range(7):
		var u_l: float = float(li) / 6.0 - 0.5
		var y_off: float = u_l * 520.0
		var amp: float = 110.0 + sin(u_l * 3.1) * 45.0
		var freq: float = 0.0028 + float(li % 3) * 0.0005
		var ph: float = float(li) * 0.65
		var lc := Color(cn.r, cn.g, cn.b, 0.24 - absf(u_l) * 0.10)
		var prev := Vector2(wn.x - 1080.0, wn.y + y_off + sin((-1080.0) * freq + ph) * amp)
		for si in range(1, 36):
			var x: float = lerpf(-1080.0, 1080.0, float(si) / 35.0)
			var cur := Vector2(wn.x + x, wn.y + y_off + sin(x * freq + ph) * amp)
			_push(pts, cols, prev, cur, lc)
			prev = cur
	for tx_v in [-640.0, -320.0, 0.0, 320.0, 640.0]:
		var tx: float = float(tx_v)
		_push(pts, cols, wn + Vector2(tx, -380.0), wn + Vector2(tx, 340.0), Color(cn.r, cn.g, cn.b, 0.07))

	# 3. POLAIRE (Est) : grands cercles trigonométriques & compas célestes cyan
	var wp := Vector2(3300.0, -180.0) * 0.86
	var cp := Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.24)
	var cp_dim := Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.14)
	for rad in [240.0, 410.0, 590.0, 780.0]:
		var r: float = float(rad)
		var rc: Color = cp if r < 600.0 else cp_dim
		for q in range(4):
			_append_arc(pts, cols, wp, r, r, float(q) * PI * 0.5 + 0.08, float(q + 1) * PI * 0.5 - 0.08, 16, rc)
	for ai in range(12):
		var a: float = float(ai) * (TAU / 12.0)
		var d := Vector2(cos(a), sin(a))
		_push(pts, cols, wp + d * 120.0, wp + d * 800.0, cp_dim if (ai % 3 != 0) else cp)
	_append_arc(pts, cols, wp + Vector2(-420.0, -310.0), 210.0, 210.0, 0.0, TAU, 32, cp_dim)

	# 4. 3D/4D (Sud) : grille de perspective profonde feuilletée indigo
	var ws := Vector2(180.0, 1280.0) * 0.86
	var cs := Color(MathField.COL_DIM.r, MathField.COL_DIM.g, MathField.COL_DIM.b, 0.24)
	var cs_dim := Color(MathField.COL_DIM.r, MathField.COL_DIM.g, MathField.COL_DIM.b, 0.14)
	for ri in range(8):
		var t: float = float(ri) / 7.0
		var y: float = lerpf(-380.0, 460.0, t * t)
		var hw: float = lerpf(280.0, 1180.0, t)
		_push(pts, cols, ws + Vector2(-hw, y), ws + Vector2(hw, y), cs if (ri % 2 == 0) else cs_dim)
	for ci in range(-6, 7):
		var u: float = float(ci) / 6.0
		_push(pts, cols, ws + Vector2(u * 280.0, -380.0), ws + Vector2(u * 1180.0, 460.0), cs_dim)

	# 5. FRACTALES (Sud-Ouest) : spirale logarithmique d'or + rectangles de Fibonacci gigognes corail-ambre
	var wf := Vector2(-2950.0, 1180.0) * 0.86
	var cf := Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.24)
	var cf_dim := Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.13)
	var prev_f := wf
	for fi in range(1, 58):
		var ang_f: float = float(fi) * 0.255
		var rad_f: float = 18.0 * exp(ang_f * 0.232)
		var cur_f := wf + Vector2(cos(ang_f), sin(ang_f)) * minf(rad_f, 760.0)
		_push(pts, cols, prev_f, cur_f, Color(cf.r, cf.g, cf.b, 0.24 - float(fi) * 0.0020))
		prev_f = cur_f
	# Rectangles dorés gigognes (proportions 1, 2, 3, 5, 8) en traits fins purs
	var fib_s: Array[float] = [68.0, 110.0, 178.0, 288.0, 466.0]
	for k_fi in range(fib_s.size()):
		var rh: float = fib_s[k_fi]
		var rw: float = rh * 1.618
		var rc_f := Color(cf_dim.r, cf_dim.g, cf_dim.b, 0.16 - float(k_fi) * 0.015)
		var ox: float = wf.x - rw * 0.5
		var oy: float = wf.y - rh * 0.5
		_push(pts, cols, Vector2(ox, oy), Vector2(ox + rw, oy), rc_f)
		_push(pts, cols, Vector2(ox + rw, oy), Vector2(ox + rw, oy + rh), rc_f)
		_push(pts, cols, Vector2(ox + rw, oy + rh), Vector2(ox, oy + rh), rc_f)
		_push(pts, cols, Vector2(ox, oy + rh), Vector2(ox, oy), rc_f)
		# Subdivision dorée interne
		_push(pts, cols, Vector2(ox + rh, oy), Vector2(ox + rh, oy + rh), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, rc_f.a * 0.72))

	# 6. TOPOLOGIE (Nord-Est) : asymptotes croisées + double hyperbole conjuguée + lemniscate turquoise
	var wt := Vector2(3200.0, -1320.0) * 0.86
	var ct := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.24)
	var ct_dim := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.13)
	# Grandes diagonales asymptotiques
	_push(pts, cols, wt + Vector2(-780.0, -450.0), wt + Vector2(780.0, 450.0), ct_dim)
	_push(pts, cols, wt + Vector2(-780.0, 450.0), wt + Vector2(780.0, -450.0), ct_dim)
	# 2 branches hyperboliques horizontales (x^2/a^2 - y^2/b^2 = 1)
	for sgn_i in range(2):
		var s_h: float = -1.0 if sgn_i == 0 else 1.0
		var prev_h := Vector2.ZERO
		for hi in range(25):
			var u_h: float = lerpf(-1.65, 1.65, float(hi) / 24.0)
			var ep_h: float = exp(u_h)
			var em_h: float = 1.0 / ep_h
			var hx: float = s_h * 210.0 * 0.5 * (ep_h + em_h)
			var hy: float = 122.0 * 0.5 * (ep_h - em_h)
			var cur_h := wt + Vector2(hx, hy)
			if hi > 0:
				_push(pts, cols, prev_h, cur_h, Color(ct.r, ct.g, ct.b, 0.20 * (1.0 - absf(u_h) * 0.28)))
			prev_h = cur_h
	# Lemniscate de fond
	for band_v in [-0.14, 0.0, 0.14]:
		var band: float = float(band_v)
		var prev_t := Vector2.ZERO
		for ti in range(49):
			var th: float = TAU * float(ti) / 48.0
			var denom: float = 1.0 + sin(th) * sin(th)
			var lx: float = (620.0 + band * 420.0) * cos(th) / denom
			var ly: float = (420.0 + band * 260.0) * sin(th) * cos(th) / denom
			var cur_t := wt + Vector2(lx, ly)
			if ti > 0:
				_push(pts, cols, prev_t, cur_t, ct if absf(band) < 0.001 else ct_dim)
			prev_t = cur_t

	_parallax_has_surf = fill_line_mesh(_im_parallax, pts, cols)
	_bg_parallax_node.queue_redraw()
	_update_south_tesseract(0.0)


func _update_south_tesseract(t: float) -> void:
	# Grand tesseract filaire 4D lointain en rotation double (répond au curseur w, ZÉRO allocation)
	var w_bias: float = geometry.w_value * 0.60 if geometry else 0.0
	var a_xw: float = t * 0.16 + w_bias
	var a_yz: float = t * 0.11 - w_bias * 0.35
	var cxw: float = cos(a_xw)
	var sxw: float = sin(a_xw)
	var cyz: float = cos(a_yz)
	var syz: float = sin(a_yz)
	if _tess_proj.size() != 16:
		_tess_proj.resize(16)
	for i in range(16):
		var x: float = -1.0 if (i & 1) == 0 else 1.0
		var y: float = -1.0 if (i & 2) == 0 else 1.0
		var z: float = -1.0 if (i & 4) == 0 else 1.0
		var w: float = -1.0 if (i & 8) == 0 else 1.0
		var nx: float = x * cxw - w * sxw
		var nw: float = x * sxw + w * cxw
		var ny: float = y * cyz - z * syz
		var nz: float = y * syz + z * cyz
		var k4: float = 2.4 / (3.2 - nw)
		var k3: float = 2.8 / (4.4 - nz * k4)
		_tess_proj[i] = Vector2(nx * k4 * k3 * 235.0, ny * k4 * k3 * 235.0)
	_tess_pts.clear()
	_tess_col.clear()
	var c_in := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.28)
	var c_out := Color(MathField.COL_DIM.r, MathField.COL_DIM.g, MathField.COL_DIM.b, 0.22)
	var c_ring := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.12)
	for i in range(16):
		for bit in range(4):
			var j: int = i | (1 << bit)
			if j != i:
				_push(_tess_pts, _tess_col, _tess_proj[i], _tess_proj[j], c_in if bit == 3 else c_out)
	# Cadre orbital 4D discret autour du tesseract
	var ra: float = t * 0.08
	_append_arc(_tess_pts, _tess_col, Vector2.ZERO, 330.0, 330.0, ra, ra + 2.2, 14, c_ring)
	_append_arc(_tess_pts, _tess_col, Vector2.ZERO, 330.0, 330.0, ra + PI, ra + PI + 2.2, 14, c_ring)
	_tess_has_surf = fill_line_mesh(_im_tess, _tess_pts, _tess_col)
	_south_tesseract.queue_redraw()


func _rebuild_origin_filaments(seal_mask: int, gold_b: float) -> void:
	# 5 filaments d'Axiome majeurs + 6e filament optionnel Topologie (turquoise) depuis le Cœur (0, -240)
	var c0 := Vector2(0.0, -240.0)
	var defs := [
		[1, Vector2(-4500.0, -140.0), COL_GOLD],
		[2, Vector2(80.0, -1820.0), COL_GOLD],
		[4, Vector2(4600.0, -120.0), COL_GOLD],
		[8, Vector2(180.0, 1520.0), COL_GOLD],
		[16, Vector2(-3600.0, 1200.0), MathField.COL_SEQ],
		[32, Vector2(3800.0, -1580.0), MathField.COL_TOPO],
	]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for d in defs:
		var bit: int = int(d[0])
		var lit: bool = (seal_mask & bit) != 0 or gold_b > 0.15
		var dst: Vector2 = d[1]
		var target_c: Color = d[2]
		var dir: Vector2 = (dst - c0).normalized()
		var p_start: Vector2 = c0 + dir * 116.0
		var col: Color
		if lit:
			col = target_c.lerp(COL_WHITE, gold_b * 0.25)
			col.a = lerpf(0.56, 0.90, gold_b)
		else:
			col = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.16)
		_push(pts, cols, p_start, dst, col)
		if lit:
			var nrm := Vector2(-dir.y, dir.x) * 3.0
			_push(pts, cols, p_start + nrm, dst + nrm, Color(target_c.r, target_c.g, target_c.b, col.a * 0.30))
	_filaments_has_surf = fill_line_mesh(_im_filaments, pts, cols)
	_filaments_canvas.queue_redraw()


func _bake_origin_rings(im: ImmediateMesh, radii: Array, base_col: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for r_v in radii:
		var r: float = float(r_v)
		for q in range(4):
			var q0: float = float(q) * PI * 0.5 + 0.16
			var q1: float = float(q + 1) * PI * 0.5 - 0.16
			_append_arc(pts, cols, Vector2.ZERO, r, r, q0, q1, 14, Color(base_col.r, base_col.g, base_col.b, 0.78))
	fill_line_mesh(im, pts, cols)


func spawn_double_jump(pos: Vector2, launch_vel: Vector2) -> void:
	var slot: Dictionary = _double_jumps[_dj_cursor]
	_dj_cursor = (_dj_cursor + 1) % _double_jumps.size()
	slot["active"] = true
	slot["pos"] = pos
	slot["dir"] = Vector2(clampf(launch_vel.x * 0.00055, -0.35, 0.35), -1.0).normalized()
	slot["age"] = 0.0
	slot["dur"] = 0.36


func spawn_axiom_wave(pos: Vector2, col: Color = COL_GOLD, max_r: float = 4800.0) -> void:
	for w in _axiom_waves:
		if not bool(w["active"]):
			w["active"] = true
			w["pos"] = pos
			w["age"] = 0.0
			w["dur"] = 2.6
			w["max_r"] = max_r
			w["col"] = col
			void_energy = 1.35
			return
	var w0: Dictionary = _axiom_waves[0]
	w0["active"] = true
	w0["pos"] = pos
	w0["age"] = 0.0
	w0["col"] = col
	void_energy = 1.35


func spawn_ring(pos: Vector2, r0: float, r1: float, col: Color, dur: float = 0.36) -> void:
	var slot: Dictionary = _rings[_ring_cursor]
	_ring_cursor = (_ring_cursor + 1) % _rings.size()
	slot["active"] = true
	slot["pos"] = pos
	slot["r0"] = r0
	slot["r1"] = r1
	slot["col"] = col
	slot["age"] = 0.0
	slot["dur"] = dur


func spawn_sparks(pos: Vector2, count: int, col: Color, speed_max: float = 220.0) -> void:
	for i in range(count):
		var slot: Dictionary = _sparks[_spark_cursor]
		_spark_cursor = (_spark_cursor + 1) % _sparks.size()
		var ang: float = TAU * (float(i) + randf() * 0.65) / maxf(1.0, float(count))
		var spd: float = randf_range(speed_max * 0.32, speed_max)
		slot["active"] = true
		slot["pos"] = pos
		slot["vel"] = Vector2(cos(ang), sin(ang)) * spd
		slot["age"] = 0.0
		slot["dur"] = randf_range(0.18, 0.34)
		slot["col"] = col


func spawn_death_shards(pos: Vector2, col: Color, count: int = 12) -> void:
	for i in range(count):
		var slot: Dictionary = _death_shards[_shard_cursor]
		_shard_cursor = (_shard_cursor + 1) % _death_shards.size()
		var ang: float = TAU * (float(i) + randf() * 0.5) / maxf(1.0, float(count))
		var spd: float = randf_range(120.0, 390.0)
		slot["active"] = true
		slot["pos"] = pos
		slot["vel"] = Vector2(cos(ang), sin(ang)) * spd
		slot["ang"] = ang
		slot["vang"] = randf_range(-9.5, 9.5)
		slot["len"] = randf_range(9.0, 22.0)
		slot["age"] = 0.0
		slot["dur"] = randf_range(0.42, 0.72)
		slot["col"] = col


func spawn_surface_wave(pos: Vector2, col: Color, k: int) -> void:
	var slot: Dictionary = _surface_waves[_wave_cursor]
	_wave_cursor = (_wave_cursor + 1) % _surface_waves.size()
	slot["active"] = true
	slot["pos"] = pos
	slot["age"] = 0.0
	slot["dur"] = 0.35
	slot["col"] = col
	slot["k"] = k


func apply_wind_impulse(pos: Vector2, dir: Vector2, strength: float) -> void:
	if ecosystem:
		ecosystem.apply_wind_impulse(pos, dir, strength)


# ------------------------------------------------------------------------------
# v3.0 TIER-3 PUBLIC API (ÉQUATION POPUPS, OPTICAL VFX, PROMPTS, IMPACT FLASH, ESPRITS)
# ------------------------------------------------------------------------------
func spawn_equation_popup(world_pos: Vector2, popup_text: String, col: Color, major: bool = false) -> void:
	if _eq_popups.is_empty():
		return
	var slot: Dictionary = _eq_popups[_eq_popup_cursor]
	_eq_popup_cursor = (_eq_popup_cursor + 1) % _eq_popups.size()
	slot["active"] = true
	slot["pos"] = world_pos
	slot["text"] = popup_text
	slot["col"] = col
	slot["major"] = major
	slot["age"] = 0.0
	slot["dur"] = 1.35 if major else 0.95
	_popups_dirty = true


func spawn_optical_vfx(kind: String, world_pos: Vector2, col: Color, scale_mult: float = 1.0, rot: float = 0.0) -> void:
	if _opt_vfx.is_empty():
		return
	var slot: Dictionary = _opt_vfx[_opt_vfx_cursor]
	_opt_vfx_cursor = (_opt_vfx_cursor + 1) % _opt_vfx.size()
	_opt_vfx_seq += 1
	var dur: float = 0.34
	match kind:
		"annihilation_zero": dur = 0.58
		"slash_crescent": dur = 0.24
		"impact_star": dur = 0.28
		"portal_vortex": dur = 0.55
		"altar_sigil": dur = 0.72
		"shard_crystal": dur = 0.54
		"boss_aura": dur = 0.65
	slot["active"] = true
	slot["kind"] = kind
	slot["pos"] = world_pos
	slot["col"] = col
	slot["scale"] = maxf(0.2, scale_mult)
	slot["rot"] = rot
	slot["age"] = 0.0
	slot["dur"] = dur
	slot["seq"] = _opt_vfx_seq
	if is_instance_valid(_opt_vfx_canvas):
		_opt_vfx_canvas.visible = true
		_opt_vfx_canvas.queue_redraw()


func set_diegetic_prompt(is_vis: bool, world_pos: Vector2, key_label: String, action_label: String, accent: Color = Color(0.95, 0.82, 0.61)) -> void:
	if _prompt_visible == is_vis and (not is_vis or (_prompt_pos.distance_squared_to(world_pos) < 1.0 and _prompt_key == key_label and _prompt_action == action_label)):
		return
	_prompt_visible = is_vis
	_prompt_pos = world_pos
	_prompt_key = key_label
	_prompt_action = action_label
	_prompt_accent = accent
	_popups_dirty = true


func set_aim_preview(is_vis: bool, world_pos: Vector2, formula_text: String, accent: Color = Color(0.95, 0.82, 0.61)) -> void:
	if _aim_prev_visible == is_vis and (not is_vis or (_aim_prev_pos.distance_squared_to(world_pos) < 1.0 and _aim_prev_text == formula_text)):
		return
	_aim_prev_visible = is_vis
	_aim_prev_pos = world_pos
	_aim_prev_text = formula_text
	_aim_prev_accent = accent
	_popups_dirty = true


func trigger_impact_flash(col: Color, duration: float = 0.055) -> void:
	_impact_col = col
	_impact_dur = maxf(0.025, duration)
	_impact_timer = _impact_dur
	if is_instance_valid(_impact_rect):
		_impact_rect.color = Color(col.r, col.g, col.b, 0.24)
		_impact_rect.visible = true


func set_rescued_spirits(seals: Array[String], topo_mastered: bool) -> void:
	_rescued_spirits.clear()
	var map_defs := [
		{"seal": "algebra", "sym": "x", "col": MathField.COL_ALG, "r": 146.0, "spd": 0.42, "ph": 0.2},
		{"seal": "analysis", "sym": "∫", "col": MathField.COL_ANA, "r": 156.0, "spd": -0.36, "ph": 1.45},
		{"seal": "polar", "sym": "i", "col": MathField.COL_TRI, "r": 164.0, "spd": 0.48, "ph": 2.7},
		{"seal": "dimensions", "sym": "w", "col": MathField.COL_DIM, "r": 152.0, "spd": -0.34, "ph": 3.95},
		{"seal": "fractal", "sym": "φ", "col": MathField.COL_SEQ, "r": 170.0, "spd": 0.39, "ph": 5.15},
	]
	for md in map_defs:
		if seals.has(str(md["seal"])):
			_rescued_spirits.append(md)
	if topo_mastered:
		_rescued_spirits.append({"seal": "topology", "sym": "∞", "col": MathField.COL_TOPO, "r": 182.0, "spd": -0.45, "ph": 0.85})
	_badges_dirty = true


func set_act0_blockade(active: bool, pos: Vector2 = Vector2(360.0, -44.0), hp_ratio: float = 1.0) -> void:
	_act0_blockade_active = active
	_act0_blockade_pos = pos
	_act0_blockade_hp = clampf(hp_ratio, 0.0, 1.0)
	_badges_dirty = true


func set_title_clean_mode(enabled: bool) -> void:
	if _title_clean_mode == enabled:
		return
	_title_clean_mode = enabled
	_badges_dirty = true
	if enabled:
		_prompt_visible = false
		_aim_prev_visible = false
		_popups_dirty = true
		if is_instance_valid(_world_badges_canvas):
			_world_badges_canvas.visible = false
		if is_instance_valid(_popups_canvas):
			_popups_canvas.visible = false


func set_west_compass_stardust(active: bool) -> void:
	if ecosystem:
		ecosystem.west_guide_active = active


func step_visuals(delta: float, h_pos: Vector2, h_k: int, c_focus: float, rebuild_planes: bool) -> void:
	_time += delta
	hero_pos = h_pos
	hero_k = h_k
	combat_focus = lerpf(combat_focus, c_focus, 1.0 - exp(-5.0 * delta))
	void_energy = maxf(0.0, void_energy - delta * 1.9)

	# 2-frame impact flash (frame-accurate, zero cost when idle)
	if _impact_timer > 0.0:
		_impact_timer = maxf(0.0, _impact_timer - delta)
		if is_instance_valid(_impact_rect):
			if _impact_timer <= 0.0:
				_impact_rect.visible = false
			else:
				var iu: float = _impact_timer / _impact_dur
				_impact_rect.color = Color(_impact_col.r, _impact_col.g, _impact_col.b, 0.24 * iu * iu)
				_impact_rect.visible = true

	var cam_pos: Vector2 = camera_ref.global_position if is_instance_valid(camera_ref) else hero_pos
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var wide_u: float = clampf((1.08 - z_val) / 0.64, 0.0, 1.0)
	var focus_mult: float = lerpf(1.0, 0.55, combat_focus)

	# Pré-chauffage GL des 14 textures optiques sur les 2 premières frames (0 ms de pic en jeu)
	if _prewarm_frames_left > 0:
		_prewarm_frames_left -= 1
		if is_instance_valid(_prewarm_canvas):
			_prewarm_canvas.position = cam_pos
			_prewarm_canvas.visible = true
			_prewarm_canvas.queue_redraw()
	elif is_instance_valid(_prewarm_canvas) and _prewarm_canvas.visible:
		_prewarm_canvas.visible = false

	# Rotation pure GPU (0 redraw!) de la sculpture optique Blender active
	if is_instance_valid(_sculpture_sprite) and _sculpture_sprite.visible and _active_sculpture_idx >= 0:
		var sd_rot: Dictionary = SCULPTURE_DEFS[_active_sculpture_idx]
		_sculpture_sprite.rotation = _time * float(sd_rot["rot_spd"])

	if _bg_static_node:
		var a: float = (0.045 + wide_u * 0.34 + clampf(void_energy, 0.0, 1.0) * 0.09) * focus_mult
		a = lerpf(a, 0.86, resolved_gold_blend)
		if absf(a - _last_bg_alpha) > 0.004 or absf(resolved_gold_blend - _last_gold_blend) > 0.01:
			_last_bg_alpha = a
			var bg_tint: Color = Color.WHITE.lerp(COL_GOLD, resolved_gold_blend * 0.92)
			bg_tint.a = a
			_bg_static_node.modulate = bg_tint
		if rebuild_planes and (_seals_tick & 1) == 0:
			_bg_rings_cw.rotation += 0.00028
			_bg_rings_ccw.rotation -= 0.00024

	if _bg_parallax_node:
		var pa_a: float = lerpf(1.0, 0.50, combat_focus) * lerpf(1.0, 1.32, wide_u)
		if absf(pa_a - _last_par_alpha) > 0.005:
			_last_par_alpha = pa_a
			_bg_parallax_node.modulate = Color(1.0, 1.0, 1.0, minf(1.25, pa_a))
		if _last_cam_xform.distance_squared_to(cam_pos) > 0.25:
			_bg_parallax_node.position = cam_pos * 0.14
		var show_tess: bool = (cam_pos.y + (360.0 / z_val) > 220.0) and (absf(cam_pos.x - 180.0) < (640.0 / z_val) + 920.0)
		_south_tesseract.visible = show_tess

	if _filaments_canvas and rebuild_planes:
		var sm: int = 0
		if game_state:
			if game_state.has_seal("algebra"): sm |= 1
			if game_state.has_seal("analysis"): sm |= 2
			if game_state.has_seal("polar"): sm |= 4
			if game_state.has_seal("dimensions"): sm |= 8
			if game_state.has_seal("fractal"): sm |= 16
			if game_state.topology_mastered: sm |= 32
		if sm != _last_seal_mask or absf(resolved_gold_blend - _last_gold_blend) > 0.02:
			_last_seal_mask = sm
			_last_gold_blend = resolved_gold_blend
			_rebuild_origin_filaments(sm, resolved_gold_blend)

	# Interpolation fluide des 3 couches k ∈ {-1, 0, +1} (0.14 s) — écrit les transforms uniquement si changement
	var rate: float = 1.0 - exp(-20.0 * delta)
	var any_plane_anim := false
	var cam_moved: bool = _last_cam_xform.distance_squared_to(cam_pos) > 0.25
	for idx in range(3):
		var kv: int = idx - 1
		var is_act: bool = (kv == hero_k)
		var ta: float = 1.0 if is_act else 0.36
		var ts: float = 1.0 if is_act else (0.94 if kv < hero_k else 1.05)
		var tw: float = 1.0 if is_act else 0.0
		var diff_a: bool = absf(ta - _plane_alpha[idx]) > 0.004 or absf(tw - _plane_tint_w[idx]) > 0.004
		if diff_a:
			any_plane_anim = true
			_plane_alpha[idx] = lerpf(_plane_alpha[idx], ta, rate)
			_plane_scale[idx] = lerpf(_plane_scale[idx], ts, rate)
			_plane_tint_w[idx] = lerpf(_plane_tint_w[idx], tw, rate)
			var tint_c: Color = COL_SLATE.lerp(COL_WHITE, _plane_tint_w[idx])
			tint_c.a = _plane_alpha[idx]
			_plane_static_nodes[idx].modulate = tint_c
			_plane_curve_nodes[idx].modulate = tint_c
		if diff_a or cam_moved:
			var pn: Node2D = _plane_nodes[idx]
			var sc: float = _plane_scale[idx]
			var par_x: float = (0.0 if is_act else (-14.0 if kv < hero_k else 14.0)) * clampf(cam_pos.x / 2200.0, -1.0, 1.0)
			pn.scale = Vector2(sc, sc)
			pn.position = cam_pos * (1.0 - sc) + Vector2(par_x, 0.0)
			var tz: int = 2 if is_act else (0 if kv < hero_k else 4)
			if pn.z_index != tz:
				pn.z_index = tz
	if cam_moved:
		_last_cam_xform = cam_pos

	# Pools FX (accumule _fx_dt_accum pour avancer à vitesse réelle exacte uniquement sur rebuild_planes)
	_fx_dt_accum += delta
	if not rebuild_planes:
		return
	var fdt: float = _fx_dt_accum
	_fx_dt_accum = 0.0
	_seals_tick += 1
	var fhw: float = (640.0 / z_val) + 120.0
	var fhh: float = (360.0 / z_val) + 120.0
	_fx_vis_rect = Rect2(cam_pos - Vector2(fhw, fhh), Vector2(fhw * 2.0, fhh * 2.0))
	_fx_show_optical = (cam_pos.x + fhw > 2120.0 and cam_pos.x - fhw < 3080.0 and cam_pos.y + fhh > -420.0 and cam_pos.y - fhh < 60.0)
	_fx_show_north_pz = (cam_pos.x + fhw > -360.0 and cam_pos.x - fhw < 380.0 and cam_pos.y + fhh > -820.0 and cam_pos.y - fhh < -520.0)
	_fx_show_tethers = false
	for td in PUZZLE_TETHERS:
		var t_a: Vector2 = td["from"]
		var t_b: Vector2 = td["to"]
		var tx0: float = minf(t_a.x, t_b.x)
		var tx1: float = maxf(t_a.x, t_b.x)
		var ty0: float = minf(t_a.y, t_b.y)
		var ty1: float = maxf(t_a.y, t_b.y)
		if tx1 >= _fx_vis_rect.position.x and tx0 <= _fx_vis_rect.end.x and ty1 >= _fx_vis_rect.position.y and ty0 <= _fx_vis_rect.end.y:
			_fx_show_tethers = true
			break
	_fx_slow_tick += 1
	var any_static_fx: bool = _fx_show_optical or _fx_show_north_pz or _fx_show_tethers
	var fast_fx: bool = recall_active or active_boss_arena_r > 0.0 or not eq_links_ref.is_empty() or boss_extra_lines_pts.size() >= 2
	var fx_has_content: bool = fast_fx or any_static_fx
	var fx_dirty: bool = fast_fx or (any_static_fx and ((_fx_slow_tick & 7) == 0))
	for vj in _double_jumps:
		if bool(vj["active"]):
			vj["age"] = float(vj["age"]) + fdt
			if float(vj["age"]) >= float(vj["dur"]):
				vj["active"] = false
			fx_dirty = true
			fx_has_content = true
	for aw in _axiom_waves:
		if bool(aw["active"]):
			aw["age"] = float(aw["age"]) + fdt
			if float(aw["age"]) >= float(aw["dur"]):
				aw["active"] = false
			fx_dirty = true
			fx_has_content = true
	for rg in _rings:
		if bool(rg["active"]):
			rg["age"] = float(rg["age"]) + fdt
			if float(rg["age"]) >= float(rg["dur"]):
				rg["active"] = false
			fx_dirty = true
			fx_has_content = true
	for sp in _sparks:
		if bool(sp["active"]):
			sp["age"] = float(sp["age"]) + fdt
			if float(sp["age"]) >= float(sp["dur"]):
				sp["active"] = false
			else:
				sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * fdt
				sp["vel"] = (sp["vel"] as Vector2) * (1.0 - minf(0.9, fdt * 3.5))
			fx_dirty = true
			fx_has_content = true
	for ds in _death_shards:
		if bool(ds["active"]):
			ds["age"] = float(ds["age"]) + fdt
			if float(ds["age"]) >= float(ds["dur"]):
				ds["active"] = false
			else:
				ds["pos"] = (ds["pos"] as Vector2) + (ds["vel"] as Vector2) * fdt
				ds["vel"] = (ds["vel"] as Vector2) * (1.0 - minf(0.85, fdt * 2.8)) + Vector2(0.0, 260.0 * fdt)
				ds["ang"] = float(ds["ang"]) + float(ds["vang"]) * fdt
			fx_dirty = true
			fx_has_content = true
	for sw in _surface_waves:
		if bool(sw["active"]):
			sw["age"] = float(sw["age"]) + fdt
			if float(sw["age"]) >= float(sw["dur"]):
				sw["active"] = false
			fx_dirty = true
			fx_has_content = true

	var rebuilt_plane_this_tick: bool = false
	if rebuild_planes and geometry:
		var margin: float = 360.0 if z_val < 0.60 else 480.0
		var half_w: float = (640.0 / z_val) + margin
		var half_h: float = (360.0 / z_val) + margin
		var vis_rect := Rect2(cam_pos - Vector2(half_w, half_h), Vector2(half_w * 2.0, half_h * 2.0))
		var feather_w: float = clampf(0.92 / z_val, 0.78, 1.90)
		var dots_dirty := false
		var rebuilt_cam_shift := false
		var show_polar_sector: bool = (cam_pos.x + half_w > 1360.0)
		var show_curve_sector: bool = (cam_pos.y - half_h < 1120.0 and cam_pos.x + half_w > -3560.0 and cam_pos.x - half_w < 1920.0)
		var show_origin_rings: bool = (absf(cam_pos.x) - half_w < 1760.0 and absf(cam_pos.y + 240.0) - half_h < 1760.0)
		_bg_rings_cw.visible = show_origin_rings
		_bg_rings_ccw.visible = show_origin_rings
		# Parcourt d'abord le plan actif du héros pour ne reconstruire AU PLUS 1 plan par cam_shifted (zéro pic téléportation)
		var hero_idx: int = AtlasGeometry.k_to_idx(hero_k)
		for step_i in range(3):
			var idx: int = (hero_idx + step_i) % 3
			_plane_static_nodes[idx].visible = _plane_polar_nonempty[idx] and show_polar_sector
			_plane_curve_nodes[idx].visible = _plane_curve_nonempty[idx] and show_curve_sector
			if geometry.curves_dirty[idx]:
				geometry.curves_dirty[idx] = false
				_rebuild_plane_curves(idx, feather_w)
				_plane_curve_nodes[idx].queue_redraw()
				rebuilt_plane_this_tick = true
			var is_hero_p: bool = (idx == hero_idx)
			var cam_shifted: bool = _plane_last_cam[idx].distance_squared_to(cam_pos) > 48400.0 or absf(_plane_last_zoom[idx] - z_val) > 0.14
			var must_rebuild: bool = geometry.dirty_planes[idx] or any_plane_anim
			if must_rebuild or (cam_shifted and not rebuilt_cam_shift):
				rebuilt_cam_shift = true
				rebuilt_plane_this_tick = true
				geometry.dirty_planes[idx] = false
				geometry.axes_dirty[idx] = false
				_plane_last_cam[idx] = cam_pos
				_plane_last_zoom[idx] = z_val
				if is_hero_p:
					_dot_positions.clear()
					_dot_colors.clear()
					dots_dirty = true
				_rebuild_plane_mesh(idx, vis_rect, feather_w)
				_plane_nodes[idx].queue_redraw()
				_rebuild_plane_axes(idx, vis_rect, feather_w)
				_plane_axis_nodes[idx].queue_redraw()
			elif geometry.axes_dirty[idx]:
				geometry.axes_dirty[idx] = false
				_rebuild_plane_axes(idx, vis_rect, feather_w)
				_plane_axis_nodes[idx].queue_redraw()
				rebuilt_plane_this_tick = true
		if dots_dirty:
			_dots_canvas.queue_redraw()
		var show_micro: bool = z_val >= 0.56
		_grad_canvas.visible = show_micro
		_ambient_canvas.visible = show_micro
		_dots_canvas.visible = show_micro
		if show_micro and (_last_grad_pos.distance_squared_to(hero_pos) > 256.0 or any_plane_anim or dots_dirty):
			_last_grad_pos = hero_pos
			_grad_canvas.queue_redraw()
		if show_micro and not rebuilt_plane_this_tick and (_last_amb_pos.distance_squared_to(hero_pos) > 900.0 or void_energy > 0.05 or (math_field and (math_field.out_ana > 0.38 or math_field.out_seq > 0.45) and (_seals_tick & 3) == 0)):
			_last_amb_pos = hero_pos
			_ambient_canvas.queue_redraw()
		if vis_rect.grow(180.0).has_point(Vector2(0.0, -240.0)):
			_seals_canvas.visible = true
			var skey: int = _last_seal_mask | (64 if (game_state != null and game_state.all_core_seals_broken()) else 0) | (128 if (game_state != null and game_state.final_boss_defeated) else 0)
			if skey != _last_seals_key:
				_last_seals_key = skey
				_bake_origin_seals()
			_seals_inner_node.rotation = _time * 0.25
			_seals_outer_node.rotation = -_time * 0.16
			_seals_orbit_node.rotation = _time * 0.18
		else:
			_seals_canvas.visible = false
		var has_proj := false
		for p in projectiles_ref:
			if bool(p["active"]):
				has_proj = true
				break
		if has_proj or _proj_was_nonempty:
			_proj_was_nonempty = has_proj
			_proj_canvas.queue_redraw()
		if fx_dirty or (not fx_has_content and _fx_was_nonempty):
			_fx_was_nonempty = fx_has_content
			_fx_canvas.queue_redraw()

		# Step Tier-3 Equation Popups & Diegetic Prompts / Aim Preview (zero redraw when static!)
		_popups_tick += 1
		var popups_active := false
		var popups_expired := false
		for ep in _eq_popups:
			if bool(ep["active"]):
				ep["age"] = float(ep["age"]) + fdt
				if float(ep["age"]) >= float(ep["dur"]):
					ep["active"] = false
					popups_expired = true
				else:
					popups_active = true
		var need_popups: bool = (not _title_clean_mode) and (popups_active or _prompt_visible or _aim_prev_visible)
		var state_changed: bool = (need_popups != _popups_was_nonempty) or _popups_dirty or popups_expired
		var anim_redraw: bool = popups_active and ((_popups_tick & 1) == 0)
		if state_changed or anim_redraw:
			_popups_was_nonempty = need_popups
			_popups_dirty = false
			if is_instance_valid(_popups_canvas):
				_popups_canvas.visible = need_popups
				if need_popups:
					_popups_canvas.queue_redraw()

		# Step Tier-3 Pooled Blender Optical VFX (<= 4 quads drawn, zero work when idle)
		var vfx_active := false
		for ov in _opt_vfx:
			if bool(ov["active"]):
				ov["age"] = float(ov["age"]) + fdt
				if float(ov["age"]) >= float(ov["dur"]):
					ov["active"] = false
				else:
					vfx_active = true
		if vfx_active or _opt_vfx_was_nonempty:
			_opt_vfx_was_nonempty = vfx_active
			if is_instance_valid(_opt_vfx_canvas):
				_opt_vfx_canvas.visible = vfx_active
				if vfx_active:
					_opt_vfx_canvas.queue_redraw()

	if rebuilt_plane_this_tick:
		_badges_dirty = true

	# Écosystème vivant (15 Hz) + Badges/Spirits (dirty-driven) + Landmarks & Sculpture Sprite2D (7.5 Hz) + Halos (7.5 Hz) + Tesseract (7.5 Hz)
	# Anneau 8 phases strictement différé d'1 tick si un plan k a été reconstruit ce tick (P99 <= 8 ms).
	_eco_dt_accum += fdt
	if ecosystem and not rebuilt_plane_this_tick:
		_eco_tick += 1
		var eco_hw: float = (640.0 / z_val) + 180.0
		var eco_hh: float = (360.0 / z_val) + 140.0
		var eco_rect := Rect2(cam_pos - Vector2(eco_hw, eco_hh), Vector2(eco_hw * 2.0, eco_hh * 2.0))
		var phase_8: int = _eco_tick & 7
		if phase_8 == 0 or phase_8 == 4:
			var w_cur: float = geometry.w_value if geometry else 0.0
			ecosystem.step(_eco_dt_accum, hero_pos, math_field, hero_k, w_cur)
			_eco_dt_accum = 0.0
			var acc_c: Color = math_field.out_accent if math_field else COL_GOLD
			ecosystem.fill_lines(_eco_pts, _eco_col, cam_pos, eco_rect, acc_c, focus_mult, z_val >= 0.56)
			_eco_has_surf = fill_line_mesh(_im_eco, _eco_pts, _eco_col)
			_eco_canvas.queue_redraw()
		elif phase_8 == 1 or phase_8 == 6:
			if _title_clean_mode:
				if is_instance_valid(_world_badges_canvas) and _world_badges_canvas.visible:
					_world_badges_canvas.visible = false
			else:
				var w_b: float = geometry.w_value if geometry else 0.0
				var want_micro: bool = z_val >= 0.56
				var has_orig_spirits: bool = (not _rescued_spirits.is_empty()) and eco_rect.grow(260.0).has_point(Vector2(0.0, -240.0))
				var has_act0_vis: bool = _act0_blockade_active and eco_rect.grow(140.0).has_point(_act0_blockade_pos)
				var cam_b_moved: bool = _badges_last_cam.distance_squared_to(cam_pos) > 9216.0
				var need_b_redraw: bool = _badges_dirty or cam_b_moved or absf(w_b - _badges_last_w) > 0.005 or hero_k != _badges_last_k or (want_micro != _badges_show_micro) or has_orig_spirits or has_act0_vis
				if need_b_redraw:
					_badges_dirty = false
					_badges_last_cam = cam_pos
					_badges_last_w = w_b
					_badges_last_k = hero_k
					_badges_vis_rect = eco_rect
					_badges_show_micro = want_micro
					if is_instance_valid(_world_badges_canvas):
						_world_badges_canvas.visible = want_micro or has_orig_spirits or has_act0_vis
						if _world_badges_canvas.visible:
							_world_badges_canvas.queue_redraw()
		elif phase_8 == 2:
			var par_shift: Vector2 = cam_pos * 0.14
			var loc_vis := Rect2(eco_rect.position - par_shift, eco_rect.size)
			_rebuild_animated_landmarks(loc_vis)
			_update_visible_sculptures(loc_vis, z_val < 0.56, cam_pos)
		elif phase_8 == 5:
			_rebuild_glow_layer(eco_rect, focus_mult, z_val)
		elif phase_8 == 7:
			if _south_tesseract.visible:
				_update_south_tesseract(_time)


func _draw_plane_cached(idx: int) -> void:
	var pn: Node2D = _plane_nodes[idx]
	if _plane_thin_has[idx]:
		pn.draw_mesh(_im_plane_thin[idx], null)
	_plane_batches[idx].end_and_draw_cached(pn)


func _rebuild_plane_axes(idx: int, vis: Rect2, feather_w: float) -> void:
	var kv: int = idx - 1
	var is_act: bool = (kv == hero_k)
	var pa: float = _plane_alpha[idx]
	var tw: float = _plane_tint_w[idx]
	var base_line: Color = COL_SLATE.lerp(COL_WHITE, tw)
	base_line.a = pa
	var dom_acc: Color = math_field.out_accent if math_field else COL_GOLD
	var echo_line := Color(0.24, 0.40, 0.70, 0.56 * pa).lerp(Color(dom_acc.r, dom_acc.g, dom_acc.b, 0.56 * pa), 0.34)
	var deep_glow := Color(0.12, 0.26, 0.54, 0.28 * pa)

	var tpts: PackedVector2Array = _plane_axis_thin_pts[idx]
	var tcol: PackedColorArray = _plane_axis_thin_col[idx]
	tpts.clear()
	tcol.clear()
	_tmp_fg_pts.clear()
	_tmp_fg_col.clear()

	var vx0: float = vis.position.x
	var vx1: float = vis.end.x
	var vy0: float = vis.position.y
	var vy1: float = vis.end.y

	for ax in geometry.axes:
		if int(ax["k"]) != kv:
			continue
		var ax0: float = float(ax["x0"])
		var ax1: float = float(ax["x1"])
		var ay: float = float(ax["y"])
		if ax1 < vx0 or ax0 > vx1 or ay < vy0 or ay > vy1:
			continue
		var ya: PackedFloat32Array = ax["y_arr"]
		var cnt: int = int(ax["count"])
		var cl0: float = maxf(ax0, vx0)
		var cl1: float = minf(ax1, vx1)
		if float(ax["energy"]) < 0.008:
			_push(tpts, tcol, Vector2(cl0, ay + 2.3), Vector2(cl1, ay + 2.3), echo_line)
			if is_act:
				_push(tpts, tcol, Vector2(cl0, ay + 5.0), Vector2(cl1, ay + 5.0), deep_glow)
			_push(_tmp_fg_pts, _tmp_fg_col, Vector2(cl0, ay), Vector2(cl1, ay), base_line)
		else:
			var i0: int = clampi(int(floor((cl0 - ax0) / AtlasGeometry.AXIS_DX)), 0, cnt - 2)
			var i1: int = clampi(int(ceil((cl1 - ax0) / AtlasGeometry.AXIS_DX)), i0 + 1, cnt - 1)
			var ic: int = i0
			while ic < i1:
				var y0: float = ya[ic]
				var y1: float = ya[ic + 1]
				if absf(y0) < 0.05 and absf(y1) < 0.05:
					var rs: int = ic
					ic += 1
					while ic < i1 and absf(ya[ic + 1]) < 0.05:
						ic += 1
					var fx0: float = ax0 + float(rs) * AtlasGeometry.AXIS_DX
					var fx1: float = ax0 + float(ic) * AtlasGeometry.AXIS_DX
					_push(tpts, tcol, Vector2(fx0, ay + 2.3), Vector2(fx1, ay + 2.3), echo_line)
					if is_act:
						_push(tpts, tcol, Vector2(fx0, ay + 5.0), Vector2(fx1, ay + 5.0), deep_glow)
					_push(_tmp_fg_pts, _tmp_fg_col, Vector2(fx0, ay), Vector2(fx1, ay), base_line)
				else:
					var sx0: float = ax0 + float(ic) * AtlasGeometry.AXIS_DX
					var sx1: float = sx0 + AtlasGeometry.AXIS_DX
					_push(tpts, tcol, Vector2(sx0, ay + y0 * 1.18 + 2.3), Vector2(sx1, ay + y1 * 1.18 + 2.3), echo_line)
					if is_act:
						_push(tpts, tcol, Vector2(sx0, ay + y0 * 1.25 + 5.0), Vector2(sx1, ay + y1 * 1.25 + 5.0), deep_glow)
					_push(_tmp_fg_pts, _tmp_fg_col, Vector2(sx0, ay + y0), Vector2(sx1, ay + y1), base_line)
					ic += 1

		if bool(ax["allow_drop_through"]) and is_act:
			for gx_v in [-64.0, 0.0, 64.0]:
				var gx: float = float(gx_v)
				var dc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.34 + 0.14 * sin(_time * 2.4))
				_push(tpts, tcol, Vector2(gx - 8.0, ay + 10.0), Vector2(gx, ay + 18.0), dc)
				_push(tpts, tcol, Vector2(gx, ay + 18.0), Vector2(gx + 8.0, ay + 10.0), dc)

	_axis_thin_has[idx] = fill_line_mesh(_im_axis_thin[idx], tpts, tcol)
	var vb = _plane_axis_batches[idx]
	vb.begin()
	vb.add_lines(_tmp_fg_pts, _tmp_fg_col, 2.20 if is_act else 1.50, feather_w)
	vb.finalize_only()
	_plane_axis_nodes[idx].visible = _axis_thin_has[idx] or not _tmp_fg_pts.is_empty()


func _rebuild_plane_mesh(idx: int, vis: Rect2, feather_w: float) -> void:
	var kv: int = idx - 1
	var is_act: bool = (kv == hero_k)
	var pa: float = _plane_alpha[idx]
	var tw: float = _plane_tint_w[idx]
	var base_line: Color = COL_SLATE.lerp(COL_WHITE, tw)
	base_line.a = pa
	var gold_line: Color = COL_SLATE.lerp(COL_GOLD, tw)
	gold_line.a = pa * 0.94
	var dom_acc_m: Color = math_field.out_accent if math_field else COL_GOLD
	var echo_line := Color(0.24, 0.40, 0.70, 0.56 * pa).lerp(Color(dom_acc_m.r, dom_acc_m.g, dom_acc_m.b, 0.56 * pa), 0.34)
	var deep_glow_m := Color(0.12, 0.26, 0.54, 0.28 * pa)

	var tpts: PackedVector2Array = _plane_thin_pts[idx]
	var tcol: PackedColorArray = _plane_thin_col[idx]
	tpts.clear()
	tcol.clear()
	_tmp_mid_pts.clear()
	_tmp_mid_col.clear()
	_tmp_fg_pts.clear()
	_tmp_fg_col.clear()

	var vx0: float = vis.position.x
	var vx1: float = vis.end.x
	var vy0: float = vis.position.y
	var vy1: float = vis.end.y

	# 2. Purs segments mathématiques flottants [a, b] + Miroirs optiques 45° (×i)
	for s in geometry.segments:
		if int(s["k"]) != kv:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		if c.x + hw < vx0 or c.x - hw > vx1 or c.y + hw < vy0 or c.y - hw > vy1:
			continue
		var sid: String = str(s["id"])
		var pa_ang: float = float(s["pivot_angle"])
		var is_opt_mirror: bool = bool(s["pivotable_i"]) and (sid == optical_mirror_id or sid == optical_mirror_id_2)
		if is_opt_mirror:
			# Véritable miroir optique diagonal à 45° (pivotable par ×i de -45° '/' vers +45° '\')
			var m_ang: float = -PI * 0.25 + pa_ang
			var m_dir := Vector2(cos(m_ang), sin(m_ang))
			var m_nrm := Vector2(-m_dir.y, m_dir.x)
			var ml: float = 56.0
			var mp_l: Vector2 = c - m_dir * ml
			var mp_r: Vector2 = c + m_dir * ml
			var aligned: bool = absf(sin(pa_ang)) > 0.65
			var m_face_c: Color = COL_GOLD.lerp(COL_WHITE, 0.45) if aligned else COL_WHITE.lerp(MathField.COL_TRI, 0.32)
			m_face_c.a = pa
			var m_bevel_c: Color = COL_GOLD if aligned else MathField.COL_TRI
			m_bevel_c.a = 0.88 * pa
			var m_back_c := Color(0.28, 0.42, 0.68, 0.68 * pa)
			# Face réfléchissante lumineuse + biseau optique cyan/or + dos prismatique hachuré
			_push(_tmp_fg_pts, _tmp_fg_col, mp_l, mp_r, m_face_c)
			_push(_tmp_mid_pts, _tmp_mid_col, mp_l + m_nrm * 3.8, mp_r + m_nrm * 3.8, m_bevel_c)
			_push(tpts, tcol, mp_l + m_nrm * 8.5, mp_r + m_nrm * 8.5, m_back_c)
			_push(_tmp_mid_pts, _tmp_mid_col, mp_l, mp_l + m_nrm * 8.5, m_bevel_c)
			_push(_tmp_mid_pts, _tmp_mid_col, mp_r, mp_r + m_nrm * 8.5, m_bevel_c)
			for hi in range(-2, 3):
				var hp_m: Vector2 = c + m_dir * (float(hi) * 20.0)
				_push(tpts, tcol, hp_m + m_nrm * 3.8, hp_m + m_nrm * 11.5 - m_dir * 6.0, m_back_c)
			# Pivot central losange + arcs rotatifs ×i
			var pc_c: Color = COL_GOLD if aligned else COL_CPLX
			pc_c.a = 0.92 * pa
			_push(_tmp_mid_pts, _tmp_mid_col, c + Vector2(0, -7), c + Vector2(7, 0), pc_c)
			_push(_tmp_mid_pts, _tmp_mid_col, c + Vector2(7, 0), c + Vector2(0, 7), pc_c)
			_push(_tmp_mid_pts, _tmp_mid_col, c + Vector2(0, 7), c + Vector2(-7, 0), pc_c)
			_push(_tmp_mid_pts, _tmp_mid_col, c + Vector2(-7, 0), c + Vector2(0, -7), pc_c)
			_append_arc(tpts, tcol, c, 20.0, 20.0, 0.25, PI * 0.85, 8, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.82 * pa))
			_append_arc(tpts, tcol, c, 20.0, 20.0, PI + 0.25, PI * 1.85, 8, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.82 * pa))
			if is_act:
				_dot_positions.append(mp_l)
				_dot_colors.append(m_bevel_c)
				_dot_positions.append(mp_r)
				_dot_colors.append(m_bevel_c)
			continue

		var dir := Vector2(cos(pa_ang), sin(pa_ang))
		var nrm := Vector2(-dir.y, dir.x)
		var p_l: Vector2 = c - dir * hw
		var p_r: Vector2 = c + dir * hw
		var glow_b: float = float(s["glow"])
		var stag: String = str(s["tag"])
		var lc: Color = base_line
		var seg_echo: Color = echo_line
		if float(s["expand_timer"]) > 0.0:
			lc = COL_WHITE.lerp(COL_GOLD, 0.42)
			lc.a = pa
			seg_echo = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.62 * pa)
		elif float(s["boost_bounce"]) > 0.0:
			lc = COL_WHITE.lerp(MathField.COL_ANA, 0.45)
			lc.a = pa
			seg_echo = Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.58 * pa)
		elif stag == "topo_lead":
			lc = COL_WHITE.lerp(MathField.COL_TOPO, 0.36)
			lc.a = pa
			seg_echo = Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.60 * pa)
		elif stag == "expandable_x2":
			seg_echo = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.52 * pa)
		if absf(float(s["flex_y"])) < 0.05:
			_push(tpts, tcol, p_l + nrm * 2.3, p_r + nrm * 2.3, seg_echo)
			if is_act:
				_push(tpts, tcol, p_l + nrm * 4.8, p_r + nrm * 4.8, deep_glow_m)
			_push(_tmp_fg_pts, _tmp_fg_col, p_l, p_r, lc)
		else:
			var prev_p: Vector2 = p_l
			var fy: float = float(s["flex_y"])
			var cu: float = float(s["contact_u"])
			for si in range(1, 9):
				var u: float = lerpf(-1.0, 1.0, float(si) / 8.0)
				var defl: float = fy * (1.0 - u * u) * (1.0 + 0.36 * cu * u)
				var cur_p: Vector2 = c + dir * (u * hw) + nrm * defl
				_push(tpts, tcol, prev_p + nrm * 2.3, cur_p + nrm * 2.3, seg_echo)
				if is_act:
					_push(tpts, tcol, prev_p + nrm * 4.8, cur_p + nrm * 4.8, deep_glow_m)
				_push(_tmp_fg_pts, _tmp_fg_col, prev_p, cur_p, lc)
				prev_p = cur_p

		# Bornes fines [ ] + marqueur pivotable ×i / extensible ×2 / guide topologique
		var bc := Color(gold_line.r, gold_line.g, gold_line.b, minf(1.0, gold_line.a * (0.85 + glow_b * 0.2)))
		for sv in [-1.0, 1.0]:
			var ep: Vector2 = c + dir * (float(sv) * hw)
			var inw: Vector2 = -dir * (float(sv) * 4.5)
			_push(_tmp_mid_pts, _tmp_mid_col, ep + inw - nrm * 4.5, ep - nrm * 4.5, bc)
			_push(_tmp_mid_pts, _tmp_mid_col, ep - nrm * 4.5, ep + nrm * 4.5, bc)
			_push(_tmp_mid_pts, _tmp_mid_col, ep + nrm * 4.5, ep + inw + nrm * 4.5, bc)
			if is_act:
				_dot_positions.append(ep)
				_dot_colors.append(bc)
		if bool(s["pivotable_i"]):
			_append_arc(tpts, tcol, c, 12.0, 12.0, 0.2, PI * 0.85, 6, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.85 * pa))
			_append_arc(tpts, tcol, c, 12.0, 12.0, PI + 0.2, PI * 1.85, 6, Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.85 * pa))
		elif stag == "expandable_x2" and float(s["expand_timer"]) <= 0.0:
			var dc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.64 * pa)
			_push(tpts, tcol, p_l - dir * 10.0, p_l - dir * 26.0, dc)
			_push(tpts, tcol, p_r + dir * 10.0, p_r + dir * 26.0, dc)
		elif stag == "topo_lead" and is_act:
			var tc_l := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.56 * pa)
			_push(tpts, tcol, c + Vector2(-6.0, -10.0), c + Vector2(0.0, -18.0), tc_l)
			_push(tpts, tcol, c + Vector2(6.0, -10.0), c + Vector2(0.0, -18.0), tc_l)

	# 2b. Liens '=' de balance entre segments liés
	if is_act:
		for i in range(geometry.segments.size()):
			var sa: Dictionary = geometry.segments[i]
			if int(sa["k"]) != kv:
				continue
			var grp: String = str(sa["linked_eq_group"])
			if grp.is_empty():
				continue
			for j in range(i + 1, geometry.segments.size()):
				var sb: Dictionary = geometry.segments[j]
				if str(sb["linked_eq_group"]) == grp:
					var ca: Vector2 = sa["center"]
					var cb: Vector2 = sb["center"]
					if maxf(ca.x, cb.x) >= vx0 and minf(ca.x, cb.x) <= vx1:
						var mid: Vector2 = (ca + cb) * 0.5
						var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.52 * pa)
						_push(tpts, tcol, Vector2(ca.x + float(sa["hw"]), ca.y), Vector2(cb.x - float(sb["hw"]), cb.y), gc)
						_push(_tmp_mid_pts, _tmp_mid_col, mid + Vector2(-9, -3.5), mid + Vector2(9, -3.5), COL_GOLD)
						_push(_tmp_mid_pts, _tmp_mid_col, mid + Vector2(-9, 3.5), mid + Vector2(9, 3.5), COL_GOLD)

	# 3 & 4. Courbes et anneaux polaires sont en caches statiques dédiés (_plane_curve_batches / _plane_polar_batches) !

	# 5. Coupes 4D (HyperSlice4D)
	for hs in geometry.hyper_slices:
		if int(hs["k"]) != kv:
			continue
		var cx: float = float(hs["cx"])
		var cy: float = float(hs["cy"])
		var bw: float = float(hs["base_width"])
		if cx + bw < vx0 or cx - bw > vx1 or cy + 40.0 < vy0 or cy - 40.0 > vy1:
			continue
		var cur_w: float = float(hs["cur_width"])
		var al: float = float(hs["alpha"])
		var bcx: float = float(hs["base_cx"])
		# Silhouette fantôme pointillée de l'enveloppe 4D maximale
		var gcol := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.24 * pa)
		_push(tpts, tcol, Vector2(bcx - bw * 0.5, cy), Vector2(bcx + bw * 0.5, cy), gcol)
		if cur_w >= 6.0:
			var hw4: float = cur_w * 0.5
			var sc4: Color = COL_CPLX.lerp(COL_WHITE, al)
			sc4.a = clampf(0.28 + al * 0.72, 0.0, 1.0) * pa
			var pl := Vector2(cx - hw4, cy)
			var pr4 := Vector2(cx + hw4, cy)
			_push(_tmp_fg_pts, _tmp_fg_col, pl, pr4, sc4)
			# Losange d'hypercoupe aux bornes
			for ep in [pl, pr4]:
				var e: Vector2 = ep
				_push(_tmp_mid_pts, _tmp_mid_col, e + Vector2(0, -5), e + Vector2(4, 0), sc4)
				_push(_tmp_mid_pts, _tmp_mid_col, e + Vector2(4, 0), e + Vector2(0, 5), sc4)
				_push(_tmp_mid_pts, _tmp_mid_col, e + Vector2(0, 5), e + Vector2(-4, 0), sc4)
				_push(_tmp_mid_pts, _tmp_mid_col, e + Vector2(-4, 0), e + Vector2(0, -5), sc4)

	# 5b. Marches fractales Fibonacci (corail-ambre doré)
	for fs in geometry.fractal_steps:
		if int(fs["k"]) != kv:
			continue
		var cx: float = float(fs["cx"])
		var cy: float = float(fs["cy"])
		var hw: float = float(fs["hw"])
		if cx + hw < vx0 or cx - hw > vx1 or cy + 40.0 < vy0 or cy - 40.0 > vy1:
			continue
		var is_lit: bool = bool(fs["lit"])
		var fc: Color = MathField.COL_SEQ.lerp(COL_GOLD, 0.35 + float(fs["glow"]) * 0.4) if is_lit else Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.25)
		fc.a = (0.96 if is_lit else 0.28) * pa
		var pl := Vector2(cx - hw, cy)
		var pr_f := Vector2(cx + hw, cy)
		if is_lit:
			_push(_tmp_fg_pts, _tmp_fg_col, pl, pr_f, fc)
			_push(tpts, tcol, pl + Vector2(0, 3), pr_f + Vector2(0, 3), Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.38 * pa))
			# Repère de section dorée 1/φ sur la marche allumée
			var phi_x: float = lerpf(pl.x, pr_f.x, 0.618)
			_push(_tmp_mid_pts, _tmp_mid_col, Vector2(phi_x, cy - 4.0), Vector2(phi_x, cy + 4.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.86 * pa))
		else:
			var dx_f: float = pl.x
			while dx_f < pr_f.x - 10.0:
				_push(tpts, tcol, Vector2(dx_f, cy), Vector2(minf(pr_f.x, dx_f + 16.0), cy), fc)
				dx_f += 28.0
		# Petits crochets verticaux Fibonacci à gauche/droite
		_push(_tmp_mid_pts, _tmp_mid_col, pl + Vector2(0, -5), pl + Vector2(0, 5), fc)
		_push(_tmp_mid_pts, _tmp_mid_col, pr_f + Vector2(0, -5), pr_f + Vector2(0, 5), fc)

	# 5c. Segments stochastiques verrouillés (solides 3.5 s ; l'état probabiliste animé est dessiné à 20 Hz dans CentralBatchedMarkers)
	for st in geometry.stochastic_segments:
		if int(st["k"]) != kv or not bool(st["locked"]):
			continue
		var cx_s: float = float(st["cx"])
		var cy_s: float = float(st["cy"])
		var hw_s: float = float(st["hw"])
		if cx_s + hw_s < vx0 or cx_s - hw_s > vx1 or cy_s + 40.0 < vy0 or cy_s - 40.0 > vy1:
			continue
		var lcol := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.96 * pa).lerp(COL_WHITE, 0.55)
		var lpl := Vector2(cx_s - hw_s, cy_s)
		var lpr := Vector2(cx_s + hw_s, cy_s)
		_push(_tmp_fg_pts, _tmp_fg_col, lpl, lpr, lcol)
		_push(tpts, tcol, lpl + Vector2(0, 3.0), lpr + Vector2(0, 3.0), Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.46 * pa))
		_push(_tmp_mid_pts, _tmp_mid_col, lpl + Vector2(0, -5.0), lpl + Vector2(0, 5.0), lcol)
		_push(_tmp_mid_pts, _tmp_mid_col, lpr + Vector2(0, -5.0), lpr + Vector2(0, 5.0), lcol)

	# 6. Zones matricielles (4 crochets fins [ ] + grille cisaillée subtile sur k=0)
	if kv == 0:
		for mz in geometry.matrix_zones:
			var mc: Vector2 = mz["center"]
			var mhs: Vector2 = mz["size"] * 0.5
			if mc.x + mhs.x < vx0 or mc.x - mhs.x > vx1 or mc.y + mhs.y < vy0 or mc.y - mhs.y > vy1:
				continue
			var stab: bool = bool(mz["stabilized"])
			var shx: float = float(mz["cur_shear_x"])
			var mc_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55) if stab else Color(MathField.COL_DIM.r, MathField.COL_DIM.g, MathField.COL_DIM.b, 0.58)
			var arm: float = 22.0
			for sx in [-1.0, 1.0]:
				var bx: float = mc.x + float(sx) * mhs.x
				var dx_in: float = -float(sx) * arm
				_push(_tmp_mid_pts, _tmp_mid_col, Vector2(bx + dx_in, mc.y - mhs.y), Vector2(bx, mc.y - mhs.y), mc_col)
				_push(_tmp_mid_pts, _tmp_mid_col, Vector2(bx, mc.y - mhs.y), Vector2(bx, mc.y + mhs.y), mc_col)
				_push(_tmp_mid_pts, _tmp_mid_col, Vector2(bx, mc.y + mhs.y), Vector2(bx + dx_in, mc.y + mhs.y), mc_col)
			# Lignes cisaillées discrètes intérieures
			var g_col := Color(mc_col.r, mc_col.g, mc_col.b, 0.16)
			for gi in range(-2, 3):
				var lx: float = mc.x + float(gi) * (mhs.x * 0.36)
				_push(tpts, tcol, Vector2(lx - shx * mhs.y, mc.y - mhs.y * 0.85), Vector2(lx + shx * mhs.y, mc.y + mhs.y * 0.85), g_col)

	var vb = _plane_batches[idx]
	vb.begin()
	if not is_act:
		tpts.append_array(_tmp_mid_pts)
		tcol.append_array(_tmp_mid_col)
		tpts.append_array(_tmp_fg_pts)
		tcol.append_array(_tmp_fg_col)
		_plane_thin_has[idx] = fill_line_mesh(_im_plane_thin[idx], tpts, tcol)
	elif vis.size.x > 2600.0:
		tpts.append_array(_tmp_mid_pts)
		tcol.append_array(_tmp_mid_col)
		_plane_thin_has[idx] = fill_line_mesh(_im_plane_thin[idx], tpts, tcol)
		vb.add_lines(_tmp_fg_pts, _tmp_fg_col, 2.20, feather_w)
		vb.finalize_only()
	else:
		_plane_thin_has[idx] = fill_line_mesh(_im_plane_thin[idx], tpts, tcol)
		vb.add_lines(_tmp_mid_pts, _tmp_mid_col, 1.45, feather_w)
		vb.add_lines(_tmp_fg_pts, _tmp_fg_col, 2.20, feather_w)
		vb.finalize_only()


func _bake_static_polar_rings() -> void:
	if geometry == null:
		return
	for idx in range(3):
		var kv: int = idx - 1
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var ring_col := COL_WHITE.lerp(MathField.COL_TRI, 0.30)
		var segs: int = 36
		for pr in geometry.polar_rings:
			if int(pr["k"]) != kv:
				continue
			var pc: Vector2 = pr["center"]
			var r: float = float(pr["radius"])
			for i in range(segs):
				var a0: float = TAU * float(i) / float(segs)
				var a1: float = TAU * float(i + 1) / float(segs)
				if geometry._angle_in_ring_gap(pr, (a0 + a1) * 0.5):
					continue
				_push(pts, cols, pc + Vector2(cos(a0), sin(a0)) * r, pc + Vector2(cos(a1), sin(a1)) * r, ring_col)
			_append_arc(pts, cols, pc, 9.0, 9.0, 0.0, TAU, 10, COL_GOLD)
		var vb = _plane_polar_batches[idx]
		vb.begin()
		vb.add_lines(pts, cols, 2.20, 1.05)
		vb.finalize_only()
		var init_tint: Color = COL_SLATE.lerp(COL_WHITE, _plane_tint_w[idx])
		init_tint.a = _plane_alpha[idx]
		_plane_polar_nonempty[idx] = pts.size() >= 2
		_plane_static_nodes[idx].modulate = init_tint
		_plane_static_nodes[idx].visible = _plane_polar_nonempty[idx]
		_plane_static_nodes[idx].queue_redraw()


func _rebuild_plane_curves(idx: int, feather_w: float) -> void:
	var kv: int = idx - 1
	var tpts: PackedVector2Array = _plane_curve_thin_pts[idx]
	var tcol: PackedColorArray = _plane_curve_thin_col[idx]
	tpts.clear()
	tcol.clear()
	_tmp_fg_pts.clear()
	_tmp_fg_col.clear()
	var echo_c := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.34)
	for c in geometry.curves:
		if int(c["k"]) != kv:
			continue
		var pts: PackedVector2Array = c["pts"]
		var ana_tint: Color = COL_WHITE.lerp(MathField.COL_ANA, 0.30)
		if float(c["invert_flash"]) > 0.0:
			ana_tint = ana_tint.lerp(COL_GOLD, float(c["invert_flash"]) * 0.7)
		var n_pts: int = pts.size()
		for i in range(n_pts - 1):
			_push(tpts, tcol, pts[i] + Vector2(0, 2.4), pts[i + 1] + Vector2(0, 2.4), echo_c)
			_push(_tmp_fg_pts, _tmp_fg_col, pts[i], pts[i + 1], ana_tint)
		if bool(c["invertible"]):
			var fp: Vector2 = pts[n_pts >> 1]
			_append_arc(tpts, tcol, fp, 11.0, 11.0, 0.0, TAU, 10, Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.80))
		var hp: float = float(c["hatch_progress"])
		if hp > 0.01:
			var hdir: float = float(c["hatch_dir"])
			var hcol := Color(COL_AMBER.r, COL_AMBER.g, COL_AMBER.b, 0.32 + hp * 0.55) if hdir > 0.0 else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.42 + hp * 0.50)
			var hlen: float = 190.0 * hp * hdir
			var max_i: int = int(ceil(float(n_pts - 1) * minf(1.0, hp * 1.15)))
			for i in range(0, max_i, 2):
				var p: Vector2 = pts[i]
				_push(tpts, tcol, p, p + Vector2(0.0, hlen), hcol)
	_curve_thin_has[idx] = fill_line_mesh(_im_curve_thin[idx], tpts, tcol)
	var vb = _plane_curve_batches[idx]
	vb.begin()
	vb.add_lines(_tmp_fg_pts, _tmp_fg_col, 2.20, feather_w)
	vb.finalize_only()
	var ct: Color = COL_SLATE.lerp(COL_WHITE, _plane_tint_w[idx])
	ct.a = _plane_alpha[idx]
	_plane_curve_nonempty[idx] = _tmp_fg_pts.size() >= 2
	_plane_curve_nodes[idx].modulate = ct
	_plane_curve_nodes[idx].visible = _plane_curve_nonempty[idx]


func _draw_local_graduations() -> void:
	if geometry == null:
		return
	_grad_pts.clear()
	_grad_col.clear()
	var r2: float = GRAD_RADIUS_PX * GRAD_RADIUS_PX
	var inv_r: float = 1.0 / GRAD_RADIUS_PX
	for ax in geometry.axes:
		if int(ax["k"]) != hero_k:
			continue
		var ay: float = float(ax["y"])
		var dy_h: float = (ay - hero_pos.y) * 0.55
		if dy_h * dy_h > r2:
			continue
		var ax0: float = float(ax["x0"])
		var ax1: float = float(ax["x1"])
		if hero_pos.x + GRAD_RADIUS_PX < ax0 or hero_pos.x - GRAD_RADIUS_PX > ax1:
			continue
		var ya: PackedFloat32Array = ax["y_arr"]
		var cnt: int = int(ax["count"])
		var tmin: int = int(floor(maxf(ax0, hero_pos.x - GRAD_RADIUS_PX) / 32.0)) * 32
		var tmax: int = int(ceil(minf(ax1, hero_pos.x + GRAD_RADIUS_PX) / 32.0)) * 32
		var txi: int = tmin
		while txi <= tmax:
			var tx: float = float(txi)
			var dx: float = tx - hero_pos.x
			var d2: float = dx * dx + dy_h * dy_h
			if d2 < r2:
				var u: float = 1.0 - sqrt(d2) * inv_r
				var fo: float = u * u
				var is_maj: bool = (txi % 320) == 0
				var is_med: bool = (txi % 160) == 0
				var hh: float = 9.0 if is_maj else (5.5 if is_med else 3.0)
				var tidx: int = clampi(int((tx - ax0) / AtlasGeometry.AXIS_DX), 0, cnt - 1)
				var ty: float = ay + ya[tidx]
				var tc: Color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90 * fo) if is_maj else (Color(0.84, 0.91, 0.99, 0.72 * fo).lerp(math_field.out_accent if math_field else COL_WHITE, 0.42) if is_med else Color(0.76, 0.84, 0.96, 0.44 * fo))
				_push(_grad_pts, _grad_col, Vector2(tx, ty - hh), Vector2(tx, ty + hh), tc)
			txi += 32
	_grad_has_surf = fill_line_mesh(_im_grad, _grad_pts, _grad_col)
	if _grad_has_surf:
		_grad_canvas.draw_mesh(_im_grad, null)


func _draw_ambient_fabric() -> void:
	if math_field == null:
		return
	_amb_pts.clear()
	_amb_col.clear()
	math_field.sample_into(hero_pos)
	var fm: float = lerpf(1.0, 0.55, combat_focus) * (1.0 + void_energy * 0.35)
	var r: float = FABRIC_RADIUS_PX

	# Algèbre : subtiles croix cartésiennes dans un rayon de 520 px
	var wa: float = math_field.out_alg * 0.14 * fm
	if wa > 0.015:
		var step: float = 144.0
		var r2: float = r * r
		var inv_r: float = 1.0 / r
		var gx0: float = floor((hero_pos.x - r) / step) * step
		var gy0: float = floor((hero_pos.y - r) / step) * step
		var gx: float = gx0
		while gx <= hero_pos.x + r:
			var dx: float = gx - hero_pos.x
			var gy: float = gy0
			while gy <= hero_pos.y + r:
				var dy: float = gy - hero_pos.y
				var d2: float = dx * dx + dy * dy
				if d2 < r2:
					var u: float = 1.0 - sqrt(d2) * inv_r
					var c := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, wa * u * u)
					_push(_amb_pts, _amb_col, Vector2(gx - 5.0, gy), Vector2(gx + 5.0, gy), c)
					_push(_amb_pts, _amb_col, Vector2(gx, gy - 5.0), Vector2(gx, gy + 5.0), c)
				gy += step
			gx += step

	# Analyse : 2 fines ondes émeraude fantômes
	var wn: float = math_field.out_ana * 0.16 * fm
	if wn > 0.025:
		var c_an := Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, wn)
		var prev := Vector2(hero_pos.x - r, hero_pos.y - 120.0 + sin((hero_pos.x - r) * 0.006 + _time * 0.5) * 38.0)
		for i in range(1, 20):
			var u: float = float(i) / 19.0
			var x: float = lerpf(hero_pos.x - r, hero_pos.x + r, u)
			var y: float = hero_pos.y - 120.0 + sin(x * 0.006 + _time * 0.5) * 38.0
			var cur := Vector2(x, y)
			_push(_amb_pts, _amb_col, prev, cur, Color(c_an.r, c_an.g, c_an.b, wn * sin(u * PI)))
			prev = cur

	# Trigo / Polaire : 2 arcs concentriques cyan autour du héros
	var wt: float = math_field.out_tri * 0.15 * fm
	if wt > 0.025:
		var c_tr := Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, wt)
		_append_arc(_amb_pts, _amb_col, hero_pos + Vector2(0, -40), 210.0, 210.0, _time * 0.12, _time * 0.12 + 2.1, 14, c_tr)
		_append_arc(_amb_pts, _amb_col, hero_pos + Vector2(0, -40), 310.0, 310.0, -_time * 0.09 + PI, -_time * 0.09 + PI + 2.0, 14, Color(c_tr.r, c_tr.g, c_tr.b, wt * 0.65))

	# 3D/4D : subtils losanges en perspective
	var wd: float = maxf(math_field.out_dim, math_field.out_cplx) * 0.14 * fm
	if wd > 0.025:
		var c_dm := Color(MathField.COL_CPLX.r, MathField.COL_CPLX.g, MathField.COL_CPLX.b, wd)
		var off: float = geometry.w_value * 36.0 if geometry else 0.0
		var cr: float = 175.0
		var hc := hero_pos + Vector2(off, -40.0)
		_push(_amb_pts, _amb_col, hc + Vector2(0, -cr), hc + Vector2(cr, 0), c_dm)
		_push(_amb_pts, _amb_col, hc + Vector2(cr, 0), hc + Vector2(0, cr), c_dm)
		_push(_amb_pts, _amb_col, hc + Vector2(0, cr), hc + Vector2(-cr, 0), c_dm)
		_push(_amb_pts, _amb_col, hc + Vector2(-cr, 0), hc + Vector2(0, -cr), c_dm)

	# Suites & Fractales (SW) : subtil arc de spirale dorée corail-ambre autour du héros
	var wsq: float = math_field.out_seq * 0.15 * fm
	if wsq > 0.028:
		var c_sq := Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, wsq)
		var sc_o := hero_pos + Vector2(0.0, -44.0)
		var prev_sq := sc_o + Vector2(cos(_time * 0.20) * 52.0, sin(_time * 0.20) * 52.0)
		for si in range(1, 17):
			var a_sq: float = _time * 0.20 + float(si) * 0.34
			var r_sq: float = 52.0 * exp(float(si) * 0.095)
			var cur_sq := sc_o + Vector2(cos(a_sq) * r_sq, sin(a_sq) * r_sq)
			_push(_amb_pts, _amb_col, prev_sq, cur_sq, Color(c_sq.r, c_sq.g, c_sq.b, wsq * (1.0 - float(si) * 0.045)))
			prev_sq = cur_sq

	# Topologie & Chaos (NE) : subtiles branches hyperboliques asymptotiques turquoise
	var wtp: float = math_field.out_topo * 0.15 * fm
	if wtp > 0.028:
		var c_tp := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, wtp)
		var tc_o := hero_pos + Vector2(0.0, -44.0)
		for sgn_i in range(2):
			var sa: float = -1.0 if sgn_i == 0 else 1.0
			var prev_tp := Vector2.ZERO
			for ti in range(11):
				var ut: float = lerpf(-1.2, 1.2, float(ti) / 10.0)
				var ep_t: float = exp(ut)
				var em_t: float = 1.0 / ep_t
				var pt_tp := tc_o + Vector2(sa * 125.0 * 0.5 * (ep_t + em_t), 78.0 * 0.5 * (ep_t - em_t))
				if ti > 0:
					_push(_amb_pts, _amb_col, prev_tp, pt_tp, Color(c_tp.r, c_tp.g, c_tp.b, wtp * (1.0 - absf(ut) * 0.45)))
				prev_tp = pt_tp

	_amb_has_surf = fill_line_mesh(_im_amb, _amb_pts, _amb_col)
	if _amb_has_surf:
		_ambient_canvas.draw_mesh(_im_amb, null)


func _bake_origin_seals() -> void:
	var all_open: bool = game_state != null and game_state.all_core_seals_broken()
	var final_done: bool = game_state != null and game_state.final_boss_defeated
	var ring_c: Color = COL_GOLD if (all_open or final_done) else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.44)

	var pts_in := PackedVector2Array()
	var col_in := PackedColorArray()
	_append_arc(pts_in, col_in, Vector2.ZERO, 74.0, 74.0, 0.0, PI * 0.85, 16, ring_c)
	_append_arc(pts_in, col_in, Vector2.ZERO, 74.0, 74.0, PI, PI * 1.85, 16, ring_c)
	# 4 fins repères cardinaux de l'astrolabe intérieur
	var tick_c := Color(ring_c.r, ring_c.g, ring_c.b, ring_c.a * 0.72)
	for ci in range(4):
		var ca: float = float(ci) * PI * 0.5
		var cd := Vector2(cos(ca), sin(ca))
		_push(pts_in, col_in, cd * 66.0, cd * 82.0, tick_c)
	_seals_inner_has = fill_line_mesh(_im_seals_inner, pts_in, col_in)
	_seals_inner_node.queue_redraw()

	var pts_out := PackedVector2Array()
	var col_out := PackedColorArray()
	_append_arc(pts_out, col_out, Vector2.ZERO, 108.0, 108.0, 0.0, TAU, 32, Color(ring_c.r, ring_c.g, ring_c.b, 0.28))
	_seals_outer_has = fill_line_mesh(_im_seals_outer, pts_out, col_out)
	_seals_outer_node.queue_redraw()

	var pts_t := PackedVector2Array()
	var col_t := PackedColorArray()
	var pts_g := PackedVector2Array()
	var col_g := PackedColorArray()
	# Pentagone régulier parfait (72° exacts entre les 5 Sceaux des Boss de Domaines)
	var seal_ids: Array[String] = ["analysis", "polar", "dimensions", "fractal", "algebra"]
	var seal_cols: Array[Color] = [
		MathField.COL_ANA,
		MathField.COL_TRI,
		MathField.COL_DIM,
		MathField.COL_SEQ,
		MathField.COL_ALG,
	]
	var seal_pts := PackedVector2Array()
	var seal_lit_arr: Array[bool] = []
	seal_pts.resize(5)
	for si in range(5):
		var sid: String = seal_ids[si]
		var ang: float = -PI * 0.5 + float(si) * (TAU / 5.0)
		var lit: bool = (game_state != null and game_state.has_seal(sid)) or final_done
		seal_lit_arr.append(lit)
		var base_sc: Color = seal_cols[si]
		var sc: Color = COL_GOLD if lit else Color(base_sc.r, base_sc.g, base_sc.b, 0.42)
		var sp: Vector2 = Vector2(cos(ang), sin(ang)) * 108.0
		seal_pts[si] = sp
		var sr: float = 11.5 if lit else 8.0
		var target_pts: PackedVector2Array = pts_g if lit else pts_t
		var target_col: PackedColorArray = col_g if lit else col_t
		_push(target_pts, target_col, sp + Vector2(0, -sr), sp + Vector2(sr * 0.82, 0), sc)
		_push(target_pts, target_col, sp + Vector2(sr * 0.82, 0), sp + Vector2(0, sr), sc)
		_push(target_pts, target_col, sp + Vector2(0, sr), sp + Vector2(-sr * 0.82, 0), sc)
		_push(target_pts, target_col, sp + Vector2(-sr * 0.82, 0), sp + Vector2(0, -sr), sc)
		if lit:
			_push(pts_t, col_t, Vector2(cos(ang), sin(ang)) * 24.0, sp - Vector2(cos(ang), sin(ang)) * sr, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.44))

	# Cordes du pentagone inscrit reliant les 5 Sceaux
	for si in range(5):
		var sj: int = (si + 1) % 5
		var both_lit: bool = seal_lit_arr[si] and seal_lit_arr[sj]
		var chord_c: Color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.48 if all_open else 0.36) if both_lit else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.16)
		var d_ch: Vector2 = (seal_pts[sj] - seal_pts[si]).normalized()
		_push(pts_t, col_t, seal_pts[si] + d_ch * 13.0, seal_pts[sj] - d_ch * 13.0, chord_c)

	# 6e Sceau optionnel Topologie (turquoise) à -45° NE sur l'orbite externe (r = 132 px)
	var topo_lit: bool = game_state != null and game_state.topology_mastered
	var ta: float = -PI * 0.25
	var tp_s: Vector2 = Vector2(cos(ta), sin(ta)) * 132.0
	var tc_s: Color = MathField.COL_TOPO if topo_lit else Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.34)
	var tr_s: float = 10.5 if topo_lit else 6.8
	var t_pts: PackedVector2Array = pts_g if topo_lit else pts_t
	var t_col: PackedColorArray = col_g if topo_lit else col_t
	_append_arc(t_pts, t_col, tp_s, tr_s, tr_s, 0.0, TAU, 12, tc_s)
	_push(t_pts, t_col, tp_s + Vector2(-tr_s * 0.55, -tr_s * 0.35), tp_s + Vector2(tr_s * 0.55, tr_s * 0.35), tc_s)
	_push(t_pts, t_col, tp_s + Vector2(-tr_s * 0.55, tr_s * 0.35), tp_s + Vector2(tr_s * 0.55, -tr_s * 0.35), tc_s)
	if topo_lit:
		_push(pts_t, col_t, Vector2(cos(ta), sin(ta)) * 74.0, tp_s - Vector2(cos(ta), sin(ta)) * tr_s, Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.56))

	if all_open or final_done:
		var pulse: float = 16.0
		var cc: Color = COL_GOLD if final_done else COL_AMBER_HOT.lerp(COL_GOLD, 0.55)
		_push(pts_g, col_g, Vector2(0, -pulse), Vector2(pulse, 0), cc)
		_push(pts_g, col_g, Vector2(pulse, 0), Vector2(0, pulse), cc)
		_push(pts_g, col_g, Vector2(0, pulse), Vector2(-pulse, 0), cc)
		_push(pts_g, col_g, Vector2(-pulse, 0), Vector2(0, -pulse), cc)

	_seals_orbit_has = fill_line_mesh(_im_seals_orbit, pts_t, col_t)
	_vb_seals.begin()
	_vb_seals.add_lines(pts_g, col_g, 2.0, 0.95)
	_vb_seals.finalize_only()
	_seals_orbit_node.queue_redraw()


func _rebuild_animated_landmarks(local_vis: Rect2) -> void:
	# 7 Monuments animés en parallaxe profonde (repère local _bg_parallax_node = world * 0.86,
	# opacité 12–24 % modulée automatiquement par _bg_parallax_node selon combat_focus et dézoom 0.44×).
	_lm_pts.clear()
	_lm_col.clear()

	# 1. ORIGINE (0, -240) : Astrolabe céleste armillaire à 3 anneaux lents + méridien précessif
	var p_orig := Vector2(0.0, -240.0) * 0.86
	if local_vis.grow(560.0).has_point(p_orig):
		var c_o_gold := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.17)
		var c_o_slate := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.16)
		var a_o1: float = _time * 0.08
		var a_o2: float = -_time * 0.11
		for k_o in range(3):
			var ao: float = a_o1 + float(k_o) * (TAU / 3.0)
			_append_arc(_lm_pts, _lm_col, p_orig, 255.0, 255.0, ao, ao + 1.48, 12, c_o_gold)
		for k_o2 in range(4):
			var ao2: float = a_o2 + float(k_o2) * (PI * 0.5)
			_append_arc(_lm_pts, _lm_col, p_orig, 385.0, 385.0, ao2, ao2 + 0.92, 10, c_o_slate)
		# Méridien elliptique en lente précession 3D
		var tilt_o: float = 0.34 + sin(_time * 0.14) * 0.12
		_append_arc(_lm_pts, _lm_col, p_orig, 315.0, 315.0 * tilt_o, a_o1, a_o1 + TAU, 26, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.12))

	# 2. ALGÈBRE (Ouest) : Grande balance cosmique oscillante + plateaux suspendus + vecteurs de base
	var p_alg := Vector2(-3350.0, -280.0) * 0.86
	if local_vis.grow(560.0).has_point(p_alg):
		var tilt: float = sin(_time * 0.62) * 0.135
		var dx: float = cos(tilt) * 340.0
		var dy: float = sin(tilt) * 340.0
		var ca := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.24)
		var ca_dim := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.15)
		var p_l: Vector2 = p_alg + Vector2(-dx, -dy)
		var p_r: Vector2 = p_alg + Vector2(dx, dy)
		_push(_lm_pts, _lm_col, p_l, p_r, ca)
		var pan_ly: float = p_l.y + 128.0
		_push(_lm_pts, _lm_col, p_l, Vector2(p_l.x - 62.0, pan_ly), ca_dim)
		_push(_lm_pts, _lm_col, p_l, Vector2(p_l.x + 62.0, pan_ly), ca_dim)
		_push(_lm_pts, _lm_col, Vector2(p_l.x - 84.0, pan_ly), Vector2(p_l.x + 84.0, pan_ly), ca)
		var pan_ry: float = p_r.y + 128.0
		_push(_lm_pts, _lm_col, p_r, Vector2(p_r.x - 62.0, pan_ry), ca_dim)
		_push(_lm_pts, _lm_col, p_r, Vector2(p_r.x + 62.0, pan_ry), ca_dim)
		_push(_lm_pts, _lm_col, Vector2(p_r.x - 84.0, pan_ry), Vector2(p_r.x + 84.0, pan_ry), ca)
		# Vecteurs unitaires orthogonaux (e1, e2) oscillant au pivot
		var bv: float = _time * 0.22
		var e1 := Vector2(cos(bv), sin(bv)) * 82.0
		var e2 := Vector2(-e1.y, e1.x)
		_push(_lm_pts, _lm_col, p_alg, p_alg + e1, ca_dim)
		_push(_lm_pts, _lm_col, p_alg, p_alg + e2, ca_dim)

	# 3. ANALYSE (Nord) : Ondes harmoniques de Riemann respirantes + rectangles d'intégrale + tangente dorée
	var p_ana := Vector2(80.0, -1480.0) * 0.86
	if local_vis.grow(640.0).has_point(p_ana):
		var cn := Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.24)
		var cn_dim := Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.13)
		var ph_a: float = _time * 0.95
		var prev_a := p_ana + Vector2(-540.0, sin(-540.0 * 0.011 + ph_a) * 58.0)
		var prev_d := p_ana + Vector2(-540.0, cos(-540.0 * 0.011 + ph_a) * 34.0 + 72.0)
		for i in range(1, 27):
			var u: float = float(i) / 26.0
			var x: float = lerpf(-540.0, 540.0, u)
			var env: float = sin(u * PI)
			var y1: float = sin(x * 0.011 + ph_a) * 58.0 * (0.45 + 0.55 * env)
			var y2: float = cos(x * 0.011 + ph_a) * 34.0 * (0.45 + 0.55 * env) + 72.0
			var cur_a := p_ana + Vector2(x, y1)
			var cur_d := p_ana + Vector2(x, y2)
			_push(_lm_pts, _lm_col, prev_a, cur_a, cn)
			_push(_lm_pts, _lm_col, prev_d, cur_d, cn_dim)
			prev_a = cur_a
			prev_d = cur_d
		# 9 tranches verticales de Riemann sous la courbe principale
		for ri in range(-4, 5):
			var rx: float = float(ri) * 78.0
			var ry: float = sin(rx * 0.011 + ph_a) * 54.0
			_push(_lm_pts, _lm_col, p_ana + Vector2(rx, 0.0), p_ana + Vector2(rx, ry), cn_dim)
		# Tangente dorée glissant le long de la sinusoïde
		var tx_g: float = sin(_time * 0.36) * 320.0
		var ty_g: float = sin(tx_g * 0.011 + ph_a) * 54.0
		var slope_g: float = cos(tx_g * 0.011 + ph_a) * 54.0 * 0.011
		var tdir := Vector2(1.0, slope_g).normalized() * 115.0
		var tg_c := p_ana + Vector2(tx_g, ty_g)
		var c_tg := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.24)
		_push(_lm_pts, _lm_col, tg_c - tdir, tg_c + tdir, c_tg)

	# 4. POLAIRE (Est) : Mandala polaire en contre-rotation + rosace 3 pétales + aiguille cos/sin
	var p_pol := Vector2(3300.0, -240.0) * 0.86
	if local_vis.grow(600.0).has_point(p_pol):
		var cp := Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.24)
		var cp_dim := Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.14)
		for k in range(3):
			var a0: float = _time * 0.18 + float(k) * (TAU / 3.0)
			_append_arc(_lm_pts, _lm_col, p_pol, 310.0, 310.0, a0, a0 + 1.42, 12, cp)
		for k in range(2):
			var a1: float = -_time * 0.25 + float(k) * PI
			_append_arc(_lm_pts, _lm_col, p_pol, 215.0, 215.0, a1, a1 + 1.95, 12, cp)
		# Rosace harmonique r = 148 * cos(3θ)
		var prev_r := Vector2.ZERO
		for ri in range(37):
			var th: float = TAU * float(ri) / 36.0
			var rr: float = 148.0 * cos(3.0 * th + _time * 0.28)
			var cur_r := p_pol + Vector2(cos(th) * rr, sin(th) * rr)
			if ri > 0:
				_push(_lm_pts, _lm_col, prev_r, cur_r, cp_dim)
			prev_r = cur_r
		# Aiguille astronomique dorée + projections cos/sin sur les axes
		var ha: float = _time * 0.34
		var hand := Vector2(cos(ha), sin(ha)) * 280.0
		var c_hand := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.23)
		_push(_lm_pts, _lm_col, p_pol, p_pol + hand, c_hand)
		_push(_lm_pts, _lm_col, p_pol + hand, p_pol + Vector2(hand.x, 0.0), cp_dim)
		_push(_lm_pts, _lm_col, p_pol + hand, p_pol + Vector2(0.0, hand.y), cp_dim)

	# 5. SUD (3D/4D) : Tesseract rotatif géré par _south_tesseract (zéro doublon)

	# 6. FRACTALES (Sud-Ouest) : Canopée Sierpinski profondeur 2 + arc de pulsation dorée Fibonacci
	var p_fr := Vector2(-3080.0, 1020.0) * 0.86
	if local_vis.grow(540.0).has_point(p_fr):
		var pulse_f: float = 0.5 + 0.5 * sin(_time * 1.3)
		var cf := Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.18 + 0.07 * pulse_f)
		var cf_in := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.16 + 0.06 * pulse_f)
		var r_f: float = 235.0 + sin(_time * 0.65) * 14.0
		var rot_f: float = sin(_time * 0.18) * 0.10
		var v0 := p_fr + Vector2.from_angle(-PI * 0.5 + rot_f) * r_f
		var v1 := p_fr + Vector2.from_angle(-PI * 0.5 + rot_f + 2.0944) * r_f
		var v2 := p_fr + Vector2.from_angle(-PI * 0.5 + rot_f + 4.1888) * r_f
		_push(_lm_pts, _lm_col, v0, v1, cf); _push(_lm_pts, _lm_col, v1, v2, cf); _push(_lm_pts, _lm_col, v2, v0, cf)
		var m01 := (v0 + v1) * 0.5; var m12 := (v1 + v2) * 0.5; var m20 := (v2 + v0) * 0.5
		_push(_lm_pts, _lm_col, m01, m12, cf_in); _push(_lm_pts, _lm_col, m12, m20, cf_in); _push(_lm_pts, _lm_col, m20, m01, cf_in)
		# Niveau 2 : 3 sous-triangles fractals aux sommets (zéro allocation)
		_push_mid_tri(v0, m01, m20, cf)
		_push_mid_tri(m01, v1, m12, cf)
		_push_mid_tri(m20, m12, v2, cf)
		# Arc doré de phase orbitant la canopée
		var fa0: float = _time * 0.28
		_append_arc(_lm_pts, _lm_col, p_fr, r_f * 1.16, r_f * 1.16, fa0, fa0 + 1.618, 12, cf_in)

	# 7. TOPOLOGIE (Nord-Est) : Véritable Ruban de Möbius 3D filaire en torsion lente turquoise-argent
	var p_tp := Vector2(3180.0, -1440.0) * 0.86
	if local_vis.grow(560.0).has_point(p_tp):
		var ct := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.25)
		var ct_mid := Color(0.86, 0.94, 0.98, 0.16)
		var ct_rib := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, 0.14)
		var yaw: float = _time * 0.24
		var pitch: float = 0.44 + sin(_time * 0.19) * 0.14
		var cy: float = cos(yaw); var sy: float = sin(yaw)
		var cp_p: float = cos(pitch); var sp_p: float = sin(pitch)
		var mob_r: float = 215.0
		var mob_w: float = 68.0
		var prev_top := Vector2.ZERO
		var prev_mid := Vector2.ZERO
		var prev_bot := Vector2.ZERO
		for mi in range(25):
			var u_m: float = TAU * float(mi) / 24.0
			var cu: float = cos(u_m); var su: float = sin(u_m)
			var ch: float = cos(u_m * 0.5); var sh: float = sin(u_m * 0.5)
			# Bord v = +1, centre v = 0, bord v = -1
			var cur_top := Vector2.ZERO
			var cur_mid := Vector2.ZERO
			var cur_bot := Vector2.ZERO
			for vi in range(3):
				var vv: float = -1.0 + float(vi)
				var rad_m: float = mob_r + vv * mob_w * ch
				var x3: float = rad_m * cu
				var y3: float = rad_m * su
				var z3: float = vv * mob_w * sh
				# Rotation yaw (Y/X) puis pitch (Y/Z)
				var rx3: float = x3 * cy - z3 * sy
				var rz3: float = x3 * sy + z3 * cy
				var ry3: float = y3 * cp_p - rz3 * sp_p
				var pz3: float = y3 * sp_p + rz3 * cp_p
				var persp: float = 680.0 / maxf(240.0, 680.0 - pz3 * 0.45)
				var pt2 := p_tp + Vector2(rx3 * persp, ry3 * persp)
				if vi == 0: cur_bot = pt2
				elif vi == 1: cur_mid = pt2
				else: cur_top = pt2
			if mi > 0:
				_push(_lm_pts, _lm_col, prev_top, cur_top, ct)
				_push(_lm_pts, _lm_col, prev_mid, cur_mid, ct_mid)
				_push(_lm_pts, _lm_col, prev_bot, cur_bot, ct)
			if (mi & 1) == 0 and mi < 24:
				_push(_lm_pts, _lm_col, cur_bot, cur_top, ct_rib)
			prev_top = cur_top
			prev_mid = cur_mid
			prev_bot = cur_bot

	_lm_has_surf = fill_line_mesh(_im_lm, _lm_pts, _lm_col)
	_landmarks_canvas.queue_redraw()


func _push_mid_tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var n0: Vector2 = (a + b) * 0.5
	var n1: Vector2 = (b + c) * 0.5
	var n2: Vector2 = (c + a) * 0.5
	_push(_lm_pts, _lm_col, n0, n1, col)
	_push(_lm_pts, _lm_col, n1, n2, col)
	_push(_lm_pts, _lm_col, n2, n0, col)


func force_refresh_ambient() -> void:
	## Rafraîchissement immédiat (utilisé par --captures / --video après un snap caméra, jamais en bench/jeu normal).
	var cam_pos: Vector2 = camera_ref.global_position if is_instance_valid(camera_ref) else hero_pos
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var focus_mult: float = lerpf(1.0, 0.55, combat_focus)
	var eco_hw: float = (640.0 / z_val) + 180.0
	var eco_hh: float = (360.0 / z_val) + 140.0
	var eco_rect := Rect2(cam_pos - Vector2(eco_hw, eco_hh), Vector2(eco_hw * 2.0, eco_hh * 2.0))
	var par_shift: Vector2 = cam_pos * 0.14
	if _bg_parallax_node:
		_bg_parallax_node.position = par_shift
	if ecosystem:
		var w_cur: float = geometry.w_value if geometry else 0.0
		ecosystem.step(0.016, hero_pos, math_field, hero_k, w_cur)
		_eco_dt_accum = 0.0
		var acc_c: Color = math_field.out_accent if math_field else COL_GOLD
		ecosystem.fill_lines(_eco_pts, _eco_col, cam_pos, eco_rect, acc_c, focus_mult, z_val >= 0.56)
		_eco_has_surf = fill_line_mesh(_im_eco, _eco_pts, _eco_col)
		_eco_canvas.queue_redraw()
	var loc_vis := Rect2(eco_rect.position - par_shift, eco_rect.size)
	_rebuild_animated_landmarks(loc_vis)
	_formulas_last_cam = Vector2(99999, 99999)
	_update_visible_sculptures(loc_vis, z_val < 0.56, cam_pos)
	_rebuild_glow_layer(eco_rect, focus_mult, z_val)
	_badges_vis_rect = eco_rect
	_badges_show_micro = z_val >= 0.56
	_badges_dirty = false
	_badges_last_cam = cam_pos
	_badges_last_w = geometry.w_value if geometry else 0.0
	_badges_last_k = hero_k
	if is_instance_valid(_world_badges_canvas):
		_world_badges_canvas.visible = (not _title_clean_mode) and (_badges_show_micro or (not _rescued_spirits.is_empty()) or _act0_blockade_active)
		if _world_badges_canvas.visible:
			_world_badges_canvas.queue_redraw()
	if is_instance_valid(_popups_canvas) and _popups_canvas.visible:
		_popups_canvas.queue_redraw()
	if is_instance_valid(_opt_vfx_canvas) and _opt_vfx_canvas.visible:
		_opt_vfx_canvas.queue_redraw()
	if _south_tesseract and _south_tesseract.visible:
		_update_south_tesseract(_time)


func _push_glow(pos: Vector2, size_px: float, tex_idx: int, col: Color) -> void:
	if _glow_pos.size() >= 6:
		return
	_glow_pos.append(pos)
	_glow_size.append(size_px)
	_glow_tex_idx.append(tex_idx)
	_glow_col.append(col)


func _rebuild_glow_layer(vis: Rect2, focus_mult: float, z_val: float = 1.0) -> void:
	_glow_pos.clear()
	_glow_size.clear()
	_glow_tex_idx.clear()
	_glow_col.clear()

	# Au grand dézoom (< 0.56×), zéro overdraw additif lourd : uniquement le Cœur de l'Origine <= 220 px
	var orig_c := Vector2(0.0, -240.0)
	var orig_added: bool = false
	if vis.grow(180.0).has_point(orig_c):
		var all_b: bool = game_state != null and game_state.all_core_seals_broken()
		var ga_o: float = (0.20 if all_b else 0.14) * focus_mult
		_push_glow(orig_c, 220.0 if all_b else 190.0, 1, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, ga_o))
		orig_added = true

	if z_val < 0.56:
		var has_g_wide: bool = not _glow_pos.is_empty()
		if has_g_wide or _glow_canvas.visible:
			_glow_canvas.visible = has_g_wide
			_glow_canvas.queue_redraw()
		return

	# 1. Cœur de Boss actif (<= 160 px)
	if active_boss_arena_r > 10.0 and vis.grow(160.0).has_point(active_boss_arena_pos):
		var bc_a: Color = active_boss_arena_col.lerp(COL_GOLD, resolved_gold_blend)
		_push_glow(active_boss_arena_pos, 160.0, 2, Color(bc_a.r, bc_a.g, bc_a.b, 0.12))

	# 2. Autels d'Éveil non réclamés (<= 84 px)
	for al in _altars_ref:
		if _glow_pos.size() >= 6:
			break
		if is_instance_valid(al) and al.visible and not al.claimed:
			var ap: Vector2 = al.global_position + Vector2(0.0, -56.0)
			if vis.grow(90.0).has_point(ap):
				var alc: Color = al.accent.lerp(COL_GOLD, 0.55)
				_push_glow(ap, 84.0, 1, Color(alc.r, alc.g, alc.b, 0.18 * focus_mult))

	# 3. Balises-Sanctuaires allumées (<= 72 px)
	for bc in _beacons_ref:
		if _glow_pos.size() >= 6:
			break
		if is_instance_valid(bc) and bc.visible and bc.is_lit:
			var bp: Vector2 = bc.global_position + Vector2(0.0, -64.0 if bc.id == "beacon_origin" else -96.0)
			if vis.grow(80.0).has_point(bp):
				_push_glow(bp, 72.0 if bc.is_active else 60.0, 1, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, (0.20 if bc.is_active else 0.14) * focus_mult))

	# 4. Fragments de Théorème non collectés (<= 54 px)
	for sh in _shards_ref:
		if _glow_pos.size() >= 6:
			break
		if is_instance_valid(sh) and not sh.collected and vis.grow(64.0).has_point(sh.global_position):
			_push_glow(sh.global_position, 54.0, 1, Color(1.0, 0.90, 0.65, 0.22))

	# 5. Portails de Möbius (<= 78 px) & Pôles polaires (<= 56 px)
	if geometry and _glow_pos.size() < 6:
		for tp in geometry.topology_portals:
			if _glow_pos.size() >= 6:
				break
			var tpos: Vector2 = tp["pos"]
			if vis.grow(80.0).has_point(tpos):
				var tp_a: float = (0.19 + float(tp["pulse"]) * 0.08) if int(tp["k"]) == hero_k else 0.08
				_push_glow(tpos, 78.0, 0, Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, tp_a))
		for pr in geometry.polar_rings:
			if _glow_pos.size() >= 6:
				break
			var pc: Vector2 = pr["center"]
			if vis.grow(70.0).has_point(pc):
				var pk_a: float = 0.16 if int(pr["k"]) == hero_k else 0.07
				_push_glow(pc, 56.0, 0, Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, pk_a * focus_mult))

	# 6. Pôle de domaine le plus proche uniquement (1 max, <= 260 px)
	if math_field and _glow_pos.size() < 6:
		var cam_c: Vector2 = vis.get_center()
		var best_d2: float = 1e18
		var best_p: Dictionary = {}
		for p in math_field.poles:
			var dom: String = str(p["domain"])
			if orig_added and dom == "origin":
				continue
			var wp: Vector2 = p["pos"]
			if not vis.grow(240.0).has_point(wp):
				continue
			var d2: float = wp.distance_squared_to(cam_c)
			if d2 < best_d2:
				best_d2 = d2
				best_p = p
		if not best_p.is_empty():
			var ac: Color = best_p["accent"]
			var bdom: String = str(best_p["domain"])
			var ti: int = 1 if (bdom == "origin" or bdom == "algebra") else 0
			_push_glow(best_p["pos"], 220.0 if bdom == "origin" else 256.0, ti, Color(ac.r, ac.g, ac.b, 0.12 * focus_mult))

	var has_g: bool = not _glow_pos.is_empty()
	if has_g or _glow_canvas.visible:
		_glow_canvas.visible = has_g
		_glow_canvas.queue_redraw()


func _draw_batched_glow_layer() -> void:
	var n: int = _glow_pos.size()
	for i in range(n):
		var ti: int = _glow_tex_idx[i]
		var tex: Texture2D = TEX_GOLD_HALO if ti == 1 else (TEX_AMBER_HALO if ti == 2 else TEX_SOFT_HALO)
		var sz_f: float = _glow_size[i]
		var sz := Vector2(sz_f, sz_f)
		_glow_canvas.draw_texture_rect(tex, Rect2(_glow_pos[i] - sz * 0.5, sz), false, _glow_col[i])


func _draw_batched_halos() -> void:
	if _halo_positions.is_empty():
		return
	var sz: Vector2 = TEX_GOLD_HALO.get_size() * 0.16
	for i in range(_halo_positions.size()):
		_halos_canvas.draw_texture_rect(TEX_GOLD_HALO, Rect2(_halo_positions[i] - sz * 0.5, sz), false, _halo_colors[i])


func _draw_batched_dots() -> void:
	if _dot_positions.is_empty():
		return
	var sz: Vector2 = TEX_GOLD_DOT.get_size() * 0.14
	for i in range(_dot_positions.size()):
		_dots_canvas.draw_texture_rect(TEX_GOLD_DOT, Rect2(_dot_positions[i] - sz * 0.5, sz), false, _dot_colors[i])


func _draw_projectiles() -> void:
	_proj_thin_pts.clear()
	_proj_thin_col.clear()
	_proj_fg_pts.clear()
	_proj_fg_col.clear()
	for p in projectiles_ref:
		if not bool(p["active"]):
			continue
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		var pk: int = int(p["k"])
		var friendly: bool = bool(p["friendly"])
		var same_k: bool = (pk == hero_k)
		var dir: Vector2 = vel.normalized() if vel.length_squared() > 1.0 else Vector2.RIGHT
		var perp := Vector2(-dir.y, dir.x)
		var is_curved: bool = absf(float(p["curve_rate"])) > 0.05
		var base_hostile: Color = COL_AMBER.lerp(MathField.COL_TOPO, 0.44) if is_curved else COL_AMBER
		var col: Color = COL_GOLD if friendly else (base_hostile.lerp(COL_GOLD, resolved_gold_blend))
		if not same_k:
			col = COL_SLATE
			col.a = 0.34
		var l_len: float = float(p["length"])
		var head: Vector2 = pos + dir * (l_len * 0.5)
		var tail: Vector2 = pos - dir * (l_len * 0.5)
		_push(_proj_fg_pts, _proj_fg_col, tail, head, col)
		_push(_proj_thin_pts, _proj_thin_col, head - dir * 7.0 + perp * 4.5, head, COL_WHITE if (friendly and same_k) else col)
		_push(_proj_thin_pts, _proj_thin_col, head - dir * 7.0 - perp * 4.5, head, COL_WHITE if (friendly and same_k) else col)

	_proj_has_surf = fill_line_mesh(_im_proj, _proj_thin_pts, _proj_thin_col)
	if _proj_has_surf:
		_proj_canvas.draw_mesh(_im_proj, null)
	_vb_proj.begin()
	_vb_proj.add_lines(_proj_fg_pts, _proj_fg_col, 2.4, 0.95)
	_vb_proj.end_and_draw(_proj_canvas)


func _draw_fx() -> void:
	_fx_thin_pts.clear()
	_fx_thin_col.clear()
	_fx_fg_pts.clear()
	_fx_fg_col.clear()

	# Cercle d'arène de Boss ouvert (tracé progressif 0..TAU pendant l'intro, zéro mur!)
	if active_boss_arena_r > 10.0 and active_boss_arena_arc > 0.02:
		var ac: Color = active_boss_arena_col.lerp(COL_GOLD, resolved_gold_blend)
		ac.a = 0.34 + 0.09 * sin(_time * 2.5)
		var segs_a: int = maxi(8, int(ceil(64.0 * (active_boss_arena_arc / TAU))))
		_append_arc(_fx_thin_pts, _fx_thin_col, active_boss_arena_pos, active_boss_arena_r, active_boss_arena_r, -PI * 0.5, -PI * 0.5 + active_boss_arena_arc, segs_a, ac)
		if active_boss_arena_arc < TAU - 0.05:
			var tip_a: float = -PI * 0.5 + active_boss_arena_arc
			var tip_p: Vector2 = active_boss_arena_pos + Vector2(cos(tip_a), sin(tip_a)) * active_boss_arena_r
			_append_arc(_fx_fg_pts, _fx_fg_col, tip_p, 9.0, 9.0, 0.0, TAU, 10, COL_GOLD)
		else:
			for ci_a in range(4):
				var ad: Vector2 = Vector2.from_angle(float(ci_a) * PI * 0.5)
				_push(_fx_thin_pts, _fx_thin_col, active_boss_arena_pos + ad * (active_boss_arena_r - 10.0), active_boss_arena_pos + ad * (active_boss_arena_r + 10.0), ac)

	# Puzzle Optique Est double miroir 45° (vraie réflexion optique R = D - 2*(D·N)*N)
	if geometry:
		if _fx_show_optical:
			var em: Vector2 = optical_emitter
			var rec: Vector2 = optical_receptor
			var mir1: Vector2 = geometry.get_segment_center(optical_mirror_id)
			var mir2: Vector2 = geometry.get_segment_center(optical_mirror_id_2)
			if mir1 == Vector2.ZERO: mir1 = Vector2(2420.0, -165.0)
			if mir2 == Vector2.ZERO: mir2 = Vector2(2880.0, -165.0)
			var ang1: float = geometry.get_segment_pivot_angle(optical_mirror_id)
			var ang2: float = geometry.get_segment_pivot_angle(optical_mirror_id_2)
			var p1_ok: bool = geometry.is_segment_pivoted_90(optical_mirror_id)
			var p2_ok: bool = geometry.is_segment_pivoted_90(optical_mirror_id_2)
			var b_col: Color = COL_GOLD if optical_solved else MathField.COL_TRI
			var b_glow := Color(b_col.r, b_col.g, b_col.b, 0.44 + 0.16 * sin(_time * 5.0))

			# Prisme émetteur orienté vers le miroir 1
			var d1: Vector2 = (mir1 - em).normalized()
			var p1_perp := Vector2(-d1.y, d1.x)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(0, -11), em + Vector2(11, 0), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(11, 0), em + Vector2(0, 11), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(0, 11), em + Vector2(-11, 0), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(-11, 0), em + Vector2(0, -11), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em, mir1, b_col)
			_push(_fx_thin_pts, _fx_thin_col, em + p1_perp * 3.0, mir1 + p1_perp * 3.0, b_glow)
			_push(_fx_thin_pts, _fx_thin_col, em - p1_perp * 3.0, mir1 - p1_perp * 3.0, b_glow)
			var ch_p1: Vector2 = em.lerp(mir1, fmod(_time * 1.25, 1.0))
			_push(_fx_thin_pts, _fx_thin_col, ch_p1 - d1 * 7.0 + p1_perp * 5.0, ch_p1, COL_WHITE)
			_push(_fx_thin_pts, _fx_thin_col, ch_p1 - d1 * 7.0 - p1_perp * 5.0, ch_p1, COL_WHITE)

			# Réflexion exacte sur le plan miroir 1 (angle = -45° + pivot_angle)
			var m1_ang: float = -PI * 0.25 + ang1
			var n1 := Vector2(-sin(m1_ang), cos(m1_ang))
			var r1: Vector2 = (d1 - 2.0 * d1.dot(n1) * n1).normalized()
			var to_m2: Vector2 = (mir2 - mir1).normalized()
			if p1_ok and r1.dot(to_m2) > 0.88:
				var m_col: Color = COL_GOLD if optical_solved else MathField.COL_TRI
				var p2_perp := Vector2(-to_m2.y, to_m2.x)
				_append_arc(_fx_fg_pts, _fx_fg_col, mir1, 8.0, 8.0, 0.0, TAU, 10, COL_GOLD)
				_push(_fx_fg_pts, _fx_fg_col, mir1, mir2, m_col)
				_push(_fx_thin_pts, _fx_thin_col, mir1 + p2_perp * 3.0, mir2 + p2_perp * 3.0, b_glow)
				_push(_fx_thin_pts, _fx_thin_col, mir1 - p2_perp * 3.0, mir2 - p2_perp * 3.0, b_glow)
				var ch_p2: Vector2 = mir1.lerp(mir2, fmod(_time * 1.10 + 0.35, 1.0))
				_push(_fx_thin_pts, _fx_thin_col, ch_p2 - to_m2 * 7.0 + p2_perp * 5.0, ch_p2, COL_WHITE)
				_push(_fx_thin_pts, _fx_thin_col, ch_p2 - to_m2 * 7.0 - p2_perp * 5.0, ch_p2, COL_WHITE)

				# Réflexion exacte sur le plan miroir 2 (angle = -45° + pivot_angle)
				var m2_ang: float = -PI * 0.25 + ang2
				var n2 := Vector2(-sin(m2_ang), cos(m2_ang))
				var r2: Vector2 = (to_m2 - 2.0 * to_m2.dot(n2) * n2).normalized()
				var to_rec: Vector2 = (rec - mir2).normalized()
				if p2_ok and r2.dot(to_rec) > 0.88:
					var p3_perp := Vector2(-to_rec.y, to_rec.x)
					_append_arc(_fx_fg_pts, _fx_fg_col, mir2, 8.0, 8.0, 0.0, TAU, 10, COL_GOLD)
					_push(_fx_fg_pts, _fx_fg_col, mir2, rec, COL_GOLD)
					_push(_fx_thin_pts, _fx_thin_col, mir2 + p3_perp * 3.0, rec + p3_perp * 3.0, b_glow)
					_push(_fx_thin_pts, _fx_thin_col, mir2 - p3_perp * 3.0, rec - p3_perp * 3.0, b_glow)
					var ch_p3: Vector2 = mir2.lerp(rec, fmod(_time * 1.35 + 0.65, 1.0))
					_push(_fx_thin_pts, _fx_thin_col, ch_p3 - to_rec * 7.0 + p3_perp * 5.0, ch_p3, COL_WHITE)
					_push(_fx_thin_pts, _fx_thin_col, ch_p3 - to_rec * 7.0 - p3_perp * 5.0, ch_p3, COL_WHITE)
					var rr_opt: float = 15.0 + sin(_time * 4.0) * 2.2
					_append_arc(_fx_fg_pts, _fx_fg_col, rec, rr_opt, rr_opt, 0.0, TAU, 16, COL_GOLD)
					_append_arc(_fx_thin_pts, _fx_thin_col, rec, rr_opt + 9.0, rr_opt + 9.0, 0.0, TAU, 16, b_glow)
				else:
					var miss2: Vector2 = mir2 + r2 * 165.0
					_push(_fx_fg_pts, _fx_fg_col, mir2, miss2, Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.65))
					_append_arc(_fx_thin_pts, _fx_thin_col, rec, 13.0, 13.0, 0.0, TAU, 14, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.78))
			else:
				var miss1: Vector2 = mir1 + r1 * 185.0
				_push(_fx_fg_pts, _fx_fg_col, mir1, miss1, Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.65))
				_append_arc(_fx_thin_pts, _fx_thin_col, rec, 13.0, 13.0, 0.0, TAU, 14, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.78))

		# Filaments lumineux Puzzle -> Barrière d'Axiome (guidage diégétique + pulsation à la résolution)
		if _fx_show_tethers:
			for td in PUZZLE_TETHERS:
				var pa_t: Vector2 = td["from"]
				var pb_t: Vector2 = td["to"]
				if maxf(pa_t.x, pb_t.x) < _fx_vis_rect.position.x or minf(pa_t.x, pb_t.x) > _fx_vis_rect.end.x or maxf(pa_t.y, pb_t.y) < _fx_vis_rect.position.y or minf(pa_t.y, pb_t.y) > _fx_vis_rect.end.y:
					continue
				var pid_t: String = str(td["pid"])
				var solved_t: bool = game_state != null and game_state.is_puzzle_solved(pid_t)
				var base_tc: Color = COL_GOLD if solved_t else (td["col"] as Color)
				var t_len: float = pa_t.distance_to(pb_t)
				if t_len < 10.0:
					continue
				var t_dir: Vector2 = (pb_t - pa_t) / t_len
				var dash_s: float = 42.0
				var cur_s: float = fmod(_time * (85.0 if solved_t else 32.0), dash_s)
				var line_c := Color(base_tc.r, base_tc.g, base_tc.b, 0.52 if solved_t else 0.24)
				while cur_s < t_len:
					var e_s: float = minf(t_len, cur_s + 12.0)
					_push(_fx_thin_pts, _fx_thin_col, pa_t + t_dir * cur_s, pa_t + t_dir * e_s, line_c)
					cur_s += dash_s
				# Impulsion voyageuse mécanisme -> barrière
				var pulse_u: float = fmod(_time * (0.95 if solved_t else 0.36), 1.0)
				var pulse_p: Vector2 = pa_t.lerp(pb_t, pulse_u)
				var p_col := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.88 if solved_t else 0.50)
				_push(_fx_fg_pts if solved_t else _fx_thin_pts, _fx_fg_col if solved_t else _fx_thin_col, pulse_p - t_dir * 14.0, pulse_p + t_dir * 8.0, p_col)

		# Puzzle Nord : 2 nœuds de résonance qui s'alignent sur curve_north_ascent inversée
		if _fx_show_north_pz:
			var c_idx: int = geometry.find_curve_by_id("curve_north_ascent")
			if c_idx >= 0:
				var c: Dictionary = geometry.curves[c_idx]
				var x0: float = float(c["x0"])
				var by: float = float(c["base_y"])
				var bamp: float = float(c["base_amp"])
				var freq: float = float(c["freq"])
				var nc: Color = COL_GOLD if north_puzzle_solved else Color(MathField.COL_ANA.r, MathField.COL_ANA.g, MathField.COL_ANA.b, 0.55 + 0.2 * sin(_time * 3.2))
				for rx in [-260.0, 280.0]:
					var ry: float = by - bamp * sin((float(rx) - x0) * freq)
					var rp := Vector2(float(rx), ry)
					var rr: float = 14.0 if north_puzzle_solved else 11.0
					_append_arc(_fx_fg_pts if north_puzzle_solved else _fx_thin_pts, _fx_fg_col if north_puzzle_solved else _fx_thin_col, rp, rr, rr, 0.0, TAU, 14, nc)
					_push(_fx_thin_pts, _fx_thin_col, rp + Vector2(-6, 0), rp + Vector2(6, 0), nc)
					_push(_fx_thin_pts, _fx_thin_col, rp + Vector2(0, -6), rp + Vector2(0, 6), nc)

	# Lignes extra des Boss (axes-miroirs, rayons plein plan k)
	var ec: int = mini(boss_extra_lines_pts.size() / 2, boss_extra_lines_col.size())
	for i in range(ec):
		_push(_fx_fg_pts, _fx_fg_col, boss_extra_lines_pts[i * 2], boss_extra_lines_pts[i * 2 + 1], boss_extra_lines_col[i])

	# Liens d'égalité [ = ] entre deux entités
	for lk in eq_links_ref:
		var pa: Vector2 = lk["pa"]
		var pb: Vector2 = lk["pb"]
		var mid: Vector2 = (pa + pb) * 0.5
		_push(_fx_thin_pts, _fx_thin_col, pa, pb, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.72))
		_push(_fx_fg_pts, _fx_fg_col, mid + Vector2(-8, -3), mid + Vector2(8, -3), COL_GOLD)
		_push(_fx_fg_pts, _fx_fg_col, mid + Vector2(-8, 3), mid + Vector2(8, 3), COL_GOLD)

	# Courbe de rappel asymptotique
	if recall_active:
		var prev: Vector2 = recall_p0
		for i in range(1, 18):
			var u: float = float(i) / 17.0
			var cur: Vector2 = (1.0 - u) * (1.0 - u) * recall_p0 + 2.0 * (1.0 - u) * u * recall_ctrl + u * u * recall_p1
			var rc: Color = COL_SLATE.lerp(COL_GOLD, u)
			rc.a = (1.0 - absf(u - recall_u) * 0.6) * 0.90
			_push(_fx_fg_pts, _fx_fg_col, prev, cur, rc)
			prev = cur

	# Double-sauts '^'
	for vj in _double_jumps:
		if not bool(vj["active"]):
			continue
		var u: float = float(vj["age"]) / float(vj["dur"])
		var fade: float = (1.0 - u) * (1.0 - u)
		var vp: Vector2 = vj["pos"]
		var vd: Vector2 = vj["dir"]
		var vp2 := Vector2(-vd.y, vd.x)
		var sw: float = lerpf(16.0, 26.0, u)
		var apex: Vector2 = vp + vd * lerpf(6.0, 12.0, u)
		_push(_fx_fg_pts, _fx_fg_col, apex - vd * 14.0 - vp2 * sw, apex, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade))
		_push(_fx_fg_pts, _fx_fg_col, apex, apex - vd * 14.0 + vp2 * sw, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade))
		_push(_fx_thin_pts, _fx_thin_col, apex - vd * 19.0, apex - vd * 4.0, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, fade * 0.85))

	# Ondes d'Axiome géantes
	for aw in _axiom_waves:
		if not bool(aw["active"]):
			continue
		var u: float = float(aw["age"]) / float(aw["dur"])
		var eu: float = 1.0 - pow(1.0 - u, 2.6)
		var rad: float = lerpf(24.0, float(aw["max_r"]), eu)
		var fade: float = (1.0 - u) * (1.0 - u)
		var col: Color = aw["col"]
		_append_arc(_fx_fg_pts, _fx_fg_col, aw["pos"], rad, rad, 0.0, TAU, 48, Color(col.r, col.g, col.b, fade * 0.92))
		_append_arc(_fx_thin_pts, _fx_thin_col, aw["pos"], rad * 0.88, rad * 0.88, 0.0, TAU, 36, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, fade * 0.65))

	# Anneaux d'impact/parade/soin/×i
	for rg in _rings:
		if not bool(rg["active"]):
			continue
		var u: float = float(rg["age"]) / float(rg["dur"])
		var rad: float = lerpf(float(rg["r0"]), float(rg["r1"]), 1.0 - pow(1.0 - u, 2.2))
		var fade: float = 1.0 - u
		var col: Color = rg["col"]
		_append_arc(_fx_fg_pts, _fx_fg_col, rg["pos"], rad, rad, 0.0, TAU, 24, Color(col.r, col.g, col.b, fade * 0.88))

	# Étincelles
	for sp in _sparks:
		if not bool(sp["active"]):
			continue
		var u: float = float(sp["age"]) / float(sp["dur"])
		var p: Vector2 = sp["pos"]
		var v: Vector2 = sp["vel"]
		var c: Color = sp["col"]
		c.a = 1.0 - u
		_push(_fx_thin_pts, _fx_thin_col, p, p - v.normalized() * lerpf(8.0, 2.5, u), c)

	# DeathShardsPool (64 segments tournoyants sur élimination ennemie/boss)
	for ds in _death_shards:
		if not bool(ds["active"]):
			continue
		var u: float = float(ds["age"]) / float(ds["dur"])
		var p: Vector2 = ds["pos"]
		var dir := Vector2(cos(float(ds["ang"])), sin(float(ds["ang"])))
		var hl: float = float(ds["len"]) * 0.5 * (1.0 - u * 0.45)
		var dc: Color = ds["col"]
		dc.a = (1.0 - u) * 0.96
		_push(_fx_fg_pts, _fx_fg_col, p - dir * hl, p + dir * hl, dc)

	# Ondes tactiles de surface à l'atterrissage (8 max, 0.35 s)
	for sw in _surface_waves:
		if not bool(sw["active"]):
			continue
		var u: float = float(sw["age"]) / float(sw["dur"])
		var p: Vector2 = sw["pos"]
		var wc: Color = sw["col"]
		wc.a = (1.0 - u) * 0.85
		var span: float = lerpf(14.0, 145.0, 1.0 - pow(1.0 - u, 2.4))
		_push(_fx_fg_pts, _fx_fg_col, p + Vector2(-span, 0.0), p + Vector2(-span * 0.45, 0.0), wc)
		_push(_fx_fg_pts, _fx_fg_col, p + Vector2(span * 0.45, 0.0), p + Vector2(span, 0.0), wc)
		_push(_fx_thin_pts, _fx_thin_col, p + Vector2(-span, -3.5), p + Vector2(-span * 0.65, 0.0), wc)
		_push(_fx_thin_pts, _fx_thin_col, p + Vector2(span, -3.5), p + Vector2(span * 0.65, 0.0), wc)

	_fx_has_surf = fill_line_mesh(_im_fx, _fx_thin_pts, _fx_thin_col)
	if _fx_has_surf:
		_fx_canvas.draw_mesh(_im_fx, null)
	_vb_fx.begin()
	_vb_fx.add_lines(_fx_fg_pts, _fx_fg_col, 2.1, 0.95)
	_vb_fx.end_and_draw(_fx_canvas)


func _append_offset_lines(dst_pts: PackedVector2Array, dst_col: PackedColorArray, src_pts: PackedVector2Array, src_col: PackedColorArray, off: Vector2, alpha_mult: float = 1.0) -> void:
	var n: int = mini(src_pts.size() >> 1, src_col.size())
	if n <= 0:
		return
	if absf(alpha_mult - 1.0) < 0.005:
		for i in range(n):
			dst_pts.append(src_pts[i * 2] + off)
			dst_pts.append(src_pts[i * 2 + 1] + off)
			dst_col.append(src_col[i])
	else:
		for i in range(n):
			dst_pts.append(src_pts[i * 2] + off)
			dst_pts.append(src_pts[i * 2 + 1] + off)
			var c: Color = src_col[i]
			c.a *= alpha_mult
			dst_col.append(c)


func rebuild_central_markers(altars: Array, beacons: Array, gates: Array, pnodes: Array, shards: Array = []) -> void:
	if _markers_canvas == null:
		return
	_altars_ref = altars
	_beacons_ref = beacons
	_shards_ref = shards
	_markers_thin_pts.clear()
	_markers_thin_col.clear()
	_markers_fg_pts.clear()
	_markers_fg_col.clear()
	var cam_pos: Vector2 = camera_ref.global_position if is_instance_valid(camera_ref) else hero_pos
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var m_hw: float = (640.0 / z_val) + 260.0
	var m_hh: float = (360.0 / z_val) + 240.0
	var m_vis := Rect2(cam_pos - Vector2(m_hw, m_hh), Vector2(m_hw * 2.0, m_hh * 2.0))
	var wide_lines: bool = z_val < 0.56
	var fg_dst_pts: PackedVector2Array = _markers_thin_pts if wide_lines else _markers_fg_pts
	var fg_dst_col: PackedColorArray = _markers_thin_col if wide_lines else _markers_fg_col

	# Portails de Topologie (double arche turquoise Möbius + chevron de sortie)
	if geometry:
		for tp in geometry.topology_portals:
			var pp: Vector2 = tp["pos"]
			if not m_vis.has_point(pp):
				continue
			var pr: float = float(tp["radius"])
			var pl: float = float(tp["pulse"])
			var tc: Color = MathField.COL_TOPO.lerp(COL_WHITE, pl * 0.55)
			tc.a = (0.94 if int(tp["k"]) == hero_k else 0.34)
			var a0: float = _time * 1.4
			_append_arc(fg_dst_pts, fg_dst_col, pp, pr * 0.72, pr, a0, a0 + 2.2, 10, tc)
			_append_arc(fg_dst_pts, fg_dst_col, pp, pr * 0.72, pr, a0 + PI, a0 + PI + 2.2, 10, tc)
			var gc_p := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, tc.a * 0.85)
			_append_arc(_markers_thin_pts, _markers_thin_col, pp, pr * 0.44, pr * 0.66, -a0 * 1.4, -a0 * 1.4 + 3.8, 10, gc_p)
			# Chevron directionnel discret indiquant l'axe de jaillissement conservé
			var edir: Vector2 = tp["exit_dir"]
			var eperp := Vector2(-edir.y, edir.x)
			var tip_e: Vector2 = pp + edir * (pr * 0.88)
			_push(_markers_thin_pts, _markers_thin_col, tip_e - edir * 10.0 + eperp * 6.0, tip_e, gc_p)
			_push(_markers_thin_pts, _markers_thin_col, tip_e - edir * 10.0 - eperp * 6.0, tip_e, gc_p)

		# Segments stochastiques non verrouillés (onde probabiliste vivante à 20 Hz, 0 rebuild PlaneK)
		for st in geometry.stochastic_segments:
			if bool(st["locked"]):
				continue
			var cx_s: float = float(st["cx"])
			var cy_s: float = float(st["cy"])
			var hw_s: float = float(st["hw"])
			if cx_s + hw_s < m_vis.position.x or cx_s - hw_s > m_vis.end.x or cy_s + 40.0 < m_vis.position.y or cy_s - 40.0 > m_vis.end.y:
				continue
			var sa_k: float = 0.50 if int(st["k"]) == hero_k else 0.22
			var tc_s := Color(MathField.COL_TOPO.r, MathField.COL_TOPO.g, MathField.COL_TOPO.b, sa_k)
			var tc_g := Color(0.88, 0.96, 1.0, sa_k * 0.42)
			var ph_s: float = float(st["jitter_phase"]) + _time * 8.5
			var x_s: float = cx_s - hw_s
			var seg_i: int = 0
			while x_s < cx_s + hw_s - 8.0:
				var j_y: float = sin(ph_s + float(seg_i) * 1.9) * 4.2
				var x_next: float = minf(cx_s + hw_s, x_s + 18.0)
				_push(_markers_thin_pts, _markers_thin_col, Vector2(x_s, cy_s + j_y), Vector2(x_next, cy_s - j_y * 0.65), tc_s)
				_push(_markers_thin_pts, _markers_thin_col, Vector2(x_s, cy_s - j_y * 0.5), Vector2(x_next, cy_s + j_y * 0.45), tc_g)
				x_s += 28.0
				seg_i += 1

	# 12 Fragments de Théorème (polyèdres dorés en rotation lente)
	for sh in shards:
		if sh.collected or not sh.visible:
			continue
		var sp: Vector2 = sh.global_position
		var ph: float = _time * 1.7 + float(sh.pulse_phase)
		var sc: Color = COL_GOLD.lerp(MathField.domain_color(str(sh.domain)), 0.25)
		sc.a = 0.96 if int(sh.k_plane) == hero_k else 0.36
		var rx: float = 11.0 + sin(ph * 1.3) * 2.5
		var ry: float = 14.0
		var v0 := sp + Vector2(sin(ph) * 4.0, -ry)
		var v1 := sp + Vector2(rx, sin(ph) * 2.0)
		var v2 := sp + Vector2(-sin(ph) * 4.0, ry)
		var v3 := sp + Vector2(-rx, -sin(ph) * 2.0)
		_push(fg_dst_pts, fg_dst_col, v0, v1, sc); _push(fg_dst_pts, fg_dst_col, v1, v2, sc)
		_push(fg_dst_pts, fg_dst_col, v2, v3, sc); _push(fg_dst_pts, fg_dst_col, v3, v0, sc)
		_push(_markers_thin_pts, _markers_thin_col, v0, v2, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, sc.a * 0.65))
		_push(_markers_thin_pts, _markers_thin_col, v1, v3, Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, sc.a * 0.65))

	for bc in beacons:
		if bc.visible and bc.central_batched:
			bc.build_lines()
			_append_offset_lines(_markers_thin_pts, _markers_thin_col, bc._thin_pts, bc._thin_col, bc.global_position)
			_append_offset_lines(fg_dst_pts, fg_dst_col, bc._fg_pts, bc._fg_col, bc.global_position)
	for al in altars:
		if al.visible and al.central_batched:
			al.build_lines()
			_append_offset_lines(_markers_thin_pts, _markers_thin_col, al._thin_pts, al._thin_col, al.global_position)
			_append_offset_lines(fg_dst_pts, fg_dst_col, al._fg_pts, al._fg_col, al.global_position)
	for pn in pnodes:
		if pn.visible and pn.central_batched:
			pn.build_lines()
			_append_offset_lines(_markers_thin_pts, _markers_thin_col, pn._thin_pts, pn._thin_col, pn.global_position)
			_append_offset_lines(fg_dst_pts, fg_dst_col, pn._fg_pts, pn._fg_col, pn.global_position)
	for gt in gates:
		if gt.visible and gt.central_batched and gt._open_blend < 0.999:
			gt.build_lines()
			_append_offset_lines(_markers_thin_pts, _markers_thin_col, gt._thin_pts, gt._thin_col, gt.global_position)
			_append_offset_lines(fg_dst_pts, fg_dst_col, gt._fg_pts, gt._fg_col, gt.global_position)

	_markers_thin_has = fill_line_mesh(_im_markers_thin, _markers_thin_pts, _markers_thin_col)
	_vb_markers.begin()
	if not wide_lines and not _markers_fg_pts.is_empty():
		var feather_w: float = clampf(0.92 / z_val, 0.78, 1.85)
		_vb_markers.add_lines(_markers_fg_pts, _markers_fg_col, 2.10, feather_w)
		_vb_markers.finalize_only()
	_markers_canvas.visible = _markers_thin_has or not _markers_fg_pts.is_empty()
	_markers_canvas.queue_redraw()


func rebuild_central_enemies(enemies: Array) -> void:
	if _actors_canvas == null:
		return
	var any_vis: bool = false
	for e in enemies:
		if e.visible and e.is_alive() and e.central_batched:
			any_vis = true
			break
	if not any_vis:
		if _actors_canvas.visible or _actors_thin_has:
			_im_actors_thin.clear_surfaces()
			_actors_thin_has = false
			_vb_actors.begin()
			_actors_canvas.visible = false
			_actors_canvas.queue_redraw()
		return

	_actors_thin_pts.clear()
	_actors_thin_col.clear()
	_actors_fg_pts.clear()
	_actors_fg_col.clear()
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var wide_lines: bool = z_val < 0.56
	var fg_dst_pts: PackedVector2Array = _actors_thin_pts if wide_lines else _actors_fg_pts
	var fg_dst_col: PackedColorArray = _actors_thin_col if wide_lines else _actors_fg_col

	for e in enemies:
		if e.visible and e.is_alive() and e.central_batched:
			e._draw()
			var am: float = e.modulate.a
			var off: Vector2 = e.global_position + e.get_visual_offset()
			var sx: float = e.get_visual_scale_x()
			var sy: float = e.get_visual_scale_y()
			if absf(sx - 1.0) < 0.01 and absf(sy - 1.0) < 0.01:
				_append_offset_lines(_actors_thin_pts, _actors_thin_col, e._thin_pts, e._thin_col, off, am)
				_append_offset_lines(fg_dst_pts, fg_dst_col, e._fg_pts, e._fg_col, off, am)
			else:
				for i in range(mini(e._thin_pts.size() >> 1, e._thin_col.size())):
					var a: Vector2 = e._thin_pts[i * 2]
					var b: Vector2 = e._thin_pts[i * 2 + 1]
					_actors_thin_pts.append(off + Vector2(a.x * sx, a.y * sy))
					_actors_thin_pts.append(off + Vector2(b.x * sx, b.y * sy))
					var c: Color = e._thin_col[i]; c.a *= am
					_actors_thin_col.append(c)
				for i in range(mini(e._fg_pts.size() >> 1, e._fg_col.size())):
					var a2: Vector2 = e._fg_pts[i * 2]
					var b2: Vector2 = e._fg_pts[i * 2 + 1]
					fg_dst_pts.append(off + Vector2(a2.x * sx, a2.y * sy))
					fg_dst_pts.append(off + Vector2(b2.x * sx, b2.y * sy))
					var c2: Color = e._fg_col[i]; c2.a *= am
					fg_dst_col.append(c2)

	_actors_thin_has = fill_line_mesh(_im_actors_thin, _actors_thin_pts, _actors_thin_col)
	_vb_actors.begin()
	if not wide_lines and not _actors_fg_pts.is_empty():
		var feather_w: float = clampf(0.92 / z_val, 0.78, 1.85)
		_vb_actors.add_lines(_actors_fg_pts, _actors_fg_col, 2.20, feather_w)
		_vb_actors.finalize_only()
	_actors_canvas.visible = _actors_thin_has or not _actors_fg_pts.is_empty()
	_actors_canvas.queue_redraw()


func rebuild_central_actors(enemies: Array, altars: Array, beacons: Array, gates: Array, pnodes: Array, shards: Array = []) -> void:
	rebuild_central_markers(altars, beacons, gates, pnodes, shards)
	rebuild_central_enemies(enemies)


# ------------------------------------------------------------------------------
# v3.0 DRAW CALLBACKS (TIER 1 SCULPTURE SPRITE2D + FORMULAS, TIER 2 BADGES/4D/SPIRITS, TIER 3 VFX/POPUPS)
# ------------------------------------------------------------------------------
func _draw_prewarm_textures() -> void:
	# Upload GL 1×1 invisible des 14 textures optiques pendant le warmup (0 pic téléportation)
	var x_off: float = -32.0
	for tex in _sculpture_tex:
		if tex != null:
			_prewarm_canvas.draw_texture_rect(tex, Rect2(Vector2(x_off, -4.0), Vector2(4.0, 4.0)), false, Color(1.0, 1.0, 1.0, 0.01))
			x_off += 4.0
	for k in _vfx_tex.keys():
		var vt: Texture2D = _vfx_tex[k] as Texture2D
		if vt != null:
			_prewarm_canvas.draw_texture_rect(vt, Rect2(Vector2(x_off, -4.0), Vector2(4.0, 4.0)), false, Color(1.0, 1.0, 1.0, 0.01))
			x_off += 4.0


func _update_visible_sculptures(local_vis: Rect2, is_wide: bool, cam_pos: Vector2) -> void:
	# Sélectionne AU PLUS 1 sculpture optique Blender visible (Sprite2D pur, 0 queue_redraw!)
	var vis_center: Vector2 = local_vis.get_center()
	var best_i: int = -1
	var best_d2: float = 1e18
	for i in range(SCULPTURE_DEFS.size()):
		if i >= _sculpture_tex.size() or _sculpture_tex[i] == null:
			continue
		var sd: Dictionary = SCULPTURE_DEFS[i]
		var lpos: Vector2 = (sd["world_pos"] as Vector2) * 0.86
		var rad: float = float(sd["size"]) * 0.55
		if not local_vis.grow(rad).has_point(lpos):
			continue
		if i == 0 and is_wide:
			best_i = 0
			break
		var d2: float = lpos.distance_squared_to(vis_center)
		if d2 < best_d2:
			best_i = i
			best_d2 = d2

	_active_sculpture_idx = best_i
	if is_instance_valid(_sculpture_sprite):
		if best_i >= 0:
			var sd_b: Dictionary = SCULPTURE_DEFS[best_i]
			var tex: Texture2D = _sculpture_tex[best_i]
			var lpos_b: Vector2 = (sd_b["world_pos"] as Vector2) * 0.86
			var sz_f: float = float(sd_b["size"])
			var alpha: float = float(sd_b["alpha"]) * 0.82
			if best_i == 0:
				var seal_boost: float = float(game_state.broken_seals.size()) * 0.035 if game_state else 0.0
				alpha = clampf(0.34 + seal_boost, 0.28, 0.56)
				alpha = lerpf(alpha, 0.82, resolved_gold_blend)
				sz_f *= lerpf(1.0, 1.18, resolved_gold_blend)
			var tw_px: float = maxf(1.0, float(tex.get_width()))
			var sc_f: float = sz_f / tw_px
			if _sculpture_sprite.texture != tex:
				_sculpture_sprite.texture = tex
			_sculpture_sprite.position = lpos_b
			_sculpture_sprite.scale = Vector2(sc_f, sc_f)
			_sculpture_sprite.rotation = _time * float(sd_b["rot_spd"])
			_sculpture_sprite.modulate = Color(1.0, 1.0, 1.0, alpha)
			_sculpture_sprite.visible = true
		else:
			_sculpture_sprite.visible = false

	# Formules calligraphiques : redessinées UNIQUEMENT si la caméra a bougé > 180 px ou changement de mode dézoom
	var need_form: bool = _formulas_last_cam.distance_squared_to(cam_pos) > 32400.0 or (is_wide != _formulas_wide_zoom)
	if need_form:
		_formulas_last_cam = cam_pos
		_formulas_local_vis = local_vis
		_formulas_wide_zoom = is_wide
		if is_instance_valid(_formulas_canvas):
			_formulas_canvas.visible = not is_wide
			if not is_wide:
				_formulas_canvas.queue_redraw()


func _draw_parallax_formulas() -> void:
	# Tier 1B : Formules mathématiques calligraphiques statiques en parallaxe profonde (0 rebuild périodique)
	if _formulas_wide_zoom:
		return
	var grow_vis: Rect2 = _formulas_local_vis.grow(160.0)
	for fd in PARALLAX_FORMULAS:
		var fp: Vector2 = (fd["pos"] as Vector2) * 0.86
		if not grow_vis.has_point(fp):
			continue
		var fc: Color = MathField.domain_color(str(fd["dom"]))
		_formulas_canvas.draw_string(FONT_MATH, fp, str(fd["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, int(fd["size"]), Color(fc.r, fc.g, fc.b, 0.13))


func _draw_badge_pill(canvas: Node2D, center: Vector2, txt: String, accent: Color, fsize: int = 13) -> void:
	var tsz: Vector2 = FONT_MATH.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
	var pad := Vector2(8.0, 4.0)
	var box_sz := tsz + pad * 2.0
	var rect := Rect2(center - box_sz * 0.5, box_sz)
	canvas.draw_rect(rect, Color(0.018, 0.026, 0.052, 0.84), true)
	canvas.draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.85), false, 1.2)
	canvas.draw_string(FONT_MATH, Vector2(rect.position.x + pad.x, center.y + tsz.y * 0.30), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, COL_WHITE.lerp(accent, 0.25))


func _draw_world_badges_and_spirits() -> void:
	if geometry and _badges_show_micro:
		var vis: Rect2 = _badges_vis_rect

		# 1. Badges diégétiques sur les segments interactifs (×2, ×i, j→−j)
		for s in geometry.segments:
			if int(s["k"]) != hero_k:
				continue
			var c: Vector2 = s["center"]
			if not vis.has_point(c):
				continue
			var stag: String = str(s["tag"])
			if bool(s["pivotable_i"]):
				var aligned: bool = absf(sin(float(s["pivot_angle"]))) > 0.65
				var bc: Color = COL_GOLD if aligned else COL_CPLX
				_draw_badge_pill(_world_badges_canvas, c + Vector2(0.0, -56.0), "×i ✓" if aligned else "×i ↻", bc, 14)
			elif stag == "expandable_x2" and float(s["expand_timer"]) <= 0.0:
				_draw_badge_pill(_world_badges_canvas, c + Vector2(0.0, 20.0), "×2", COL_GOLD, 13)
			elif stag == "reach_by_j_flip_or_v":
				_draw_badge_pill(_world_badges_canvas, c + Vector2(0.0, 22.0), "j → −j", MathField.COL_ALG, 13)

		# 2. Encoche d'alignement 4D w en direct sous chaque HyperSlice4D
		var cur_w: float = geometry.w_value
		for hs in geometry.hyper_slices:
			if int(hs["k"]) != hero_k:
				continue
			var hpos := Vector2(float(hs["base_cx"]), float(hs["cy"]))
			if not vis.grow(80.0).has_point(hpos):
				continue
			var wc: float = float(hs["w_center"])
			var whs: float = float(hs["w_half_span"])
			var is_act_hs: bool = bool(hs["active"])
			var bar_y: float = hpos.y + 18.0
			var bar_hw: float = 42.0
			var bx0: float = hpos.x - bar_hw
			var bx1: float = hpos.x + bar_hw
			# Rail de fond w ∈ [-1, +1]
			_world_badges_canvas.draw_line(Vector2(bx0, bar_y), Vector2(bx1, bar_y), Color(0.28, 0.34, 0.50, 0.68), 2.0)
			# Fenêtre active [wc - whs, wc + whs]
			var win_x0: float = hpos.x + clampf(wc - whs, -1.0, 1.0) * bar_hw
			var win_x1: float = hpos.x + clampf(wc + whs, -1.0, 1.0) * bar_hw
			var win_c: Color = COL_GOLD if is_act_hs else COL_CPLX
			_world_badges_canvas.draw_line(Vector2(win_x0, bar_y), Vector2(win_x1, bar_y), Color(win_c.r, win_c.g, win_c.b, 0.85), 4.0)
			# Encoche cible w_center
			var tx: float = hpos.x + clampf(wc, -1.0, 1.0) * bar_hw
			_world_badges_canvas.draw_line(Vector2(tx, bar_y - 6.0), Vector2(tx, bar_y + 6.0), COL_WHITE, 1.6)
			# Aiguille w actuelle du joueur
			var px: float = hpos.x + clampf(cur_w, -1.0, 1.0) * bar_hw
			var needle_c: Color = COL_GOLD if is_act_hs else Color(0.95, 0.45, 0.30, 0.95)
			_world_badges_canvas.draw_circle(Vector2(px, bar_y), 3.6, needle_c)
			_world_badges_canvas.draw_string(FONT_MATH, Vector2(bx1 + 6.0, bar_y + 4.0), "w", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(win_c.r, win_c.g, win_c.b, 0.88))

		# 3. Chiffres de Fibonacci (1, 1, 2, 3, 5) sur les marches fractales SW
		for fs in geometry.fractal_steps:
			if int(fs["k"]) != hero_k:
				continue
			var fpos := Vector2(float(fs["cx"]), float(fs["cy"]))
			if not vis.has_point(fpos):
				continue
			var is_lit_f: bool = bool(fs["lit"])
			var fc: Color = COL_GOLD if is_lit_f else Color(MathField.COL_SEQ.r, MathField.COL_SEQ.g, MathField.COL_SEQ.b, 0.56)
			_world_badges_canvas.draw_string(FONT_MATH, fpos + Vector2(-5.0, 20.0), str(int(fs["fib_val"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, fc)

		# 4. Badges quantiques [?] / [✓] sur les segments stochastiques NE
		for st in geometry.stochastic_segments:
			if int(st["k"]) != hero_k:
				continue
			var spos := Vector2(float(st["cx"]), float(st["cy"]))
			if not vis.has_point(spos):
				continue
			var locked_s: bool = bool(st["locked"])
			_draw_badge_pill(_world_badges_canvas, spos + Vector2(0.0, 18.0), "✓" if locked_s else "?", COL_GOLD if locked_s else MathField.COL_TOPO, 13)

	# 5. Acte 0 — Barrière corrompue [+1] expressive style Animation vs. Math près de [−]
	if _act0_blockade_active and _badges_vis_rect.grow(140.0).has_point(_act0_blockade_pos):
		var bp: Vector2 = _act0_blockade_pos + Vector2(0.0, sin(_time * 3.4) * 4.0)
		var pulse_b: float = 0.5 + 0.5 * sin(_time * 6.0)
		var col_b: Color = COL_AMBER.lerp(COL_AMBER_HOT, pulse_b * 0.5)
		# Corps obsidienne + aura cramoisie + barre verticale subtile
		var oct := PackedVector2Array([
			bp + Vector2(-24, -34), bp + Vector2(24, -34), bp + Vector2(34, -18),
			bp + Vector2(34, 18), bp + Vector2(24, 34), bp + Vector2(-24, 34),
			bp + Vector2(-34, 18), bp + Vector2(-34, -18)
		])
		_world_badges_canvas.draw_colored_polygon(oct, Color(0.04, 0.02, 0.05, 0.92))
		for oi in range(oct.size()):
			_world_badges_canvas.draw_line(oct[oi], oct[(oi + 1) % oct.size()], col_b, 2.4)
		# Filaments énergétiques verticaux de blocage (0 mur opaque)
		_world_badges_canvas.draw_line(bp + Vector2(0, -110), bp + Vector2(0, -38), Color(col_b.r, col_b.g, col_b.b, 0.45), 1.6)
		_world_badges_canvas.draw_line(bp + Vector2(0, 38), bp + Vector2(0, 44), Color(col_b.r, col_b.g, col_b.b, 0.55), 1.6)
		# Yeux plissés expressifs AvM au-dessus du +1
		_world_badges_canvas.draw_line(bp + Vector2(-12, -16), bp + Vector2(-4, -12), COL_WHITE, 2.2)
		_world_badges_canvas.draw_line(bp + Vector2(12, -16), bp + Vector2(4, -12), COL_WHITE, 2.2)
		# Symbole massif '+1'
		var t1_sz: Vector2 = FONT_MATH.get_string_size("+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
		_world_badges_canvas.draw_string(FONT_MATH, bp + Vector2(-t1_sz.x * 0.5, 16.0), "+1", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, COL_WHITE.lerp(COL_AMBER_HOT, 0.30))

	# 6. Esprits symboliques libérés (x, ∫, i, w, φ, ∞) orbitant joyeusement autour de l'Orrery d'Origine
	if not _rescued_spirits.is_empty():
		var orig_c := Vector2(0.0, -240.0)
		if _badges_vis_rect.grow(260.0).has_point(orig_c):
			for sp_d in _rescued_spirits:
				var ang_s: float = _time * float(sp_d["spd"]) + float(sp_d["ph"])
				var rad_s: float = float(sp_d["r"]) + sin(_time * 1.9 + float(sp_d["ph"])) * 8.0
				var spos := orig_c + Vector2(cos(ang_s) * rad_s, sin(ang_s) * rad_s * 0.86)
				var scol: Color = sp_d["col"]
				var sym_s: String = str(sp_d["sym"])
				_world_badges_canvas.draw_arc(spos, 15.0, 0.0, TAU, 18, Color(scol.r, scol.g, scol.b, 0.55), 1.6)
				_world_badges_canvas.draw_circle(spos, 11.0, Color(0.02, 0.03, 0.06, 0.72))
				var ssz: Vector2 = FONT_MATH.get_string_size(sym_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
				_world_badges_canvas.draw_string(FONT_MATH, spos + Vector2(-ssz.x * 0.5, ssz.y * 0.30), sym_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, COL_WHITE.lerp(scol, 0.45))


func _draw_optical_vfx() -> void:
	# Dessine au plus 4 quads VFX optiques Blender les plus récents (0 allocation heap + fallback vectoriel)
	_opt_vfx_top.clear()
	for _k in range(4):
		var best_idx: int = -1
		var best_seq: int = -1
		for i in range(_opt_vfx.size()):
			if not bool(_opt_vfx[i]["active"]):
				continue
			var already := false
			for j in range(_opt_vfx_top.size()):
				if _opt_vfx_top[j] == i:
					already = true
					break
			if already:
				continue
			var sq: int = int(_opt_vfx[i]["seq"])
			if sq > best_seq:
				best_seq = sq
				best_idx = i
		if best_idx < 0:
			break
		_opt_vfx_top.append(best_idx)

	for ti in range(_opt_vfx_top.size()):
		var ov: Dictionary = _opt_vfx[_opt_vfx_top[ti]]
		var u: float = clampf(float(ov["age"]) / maxf(0.01, float(ov["dur"])), 0.0, 1.0)
		var kind: String = str(ov["kind"])
		var pos: Vector2 = ov["pos"]
		var col: Color = ov["col"]
		var sm: float = float(ov["scale"])
		var rot_v: float = float(ov["rot"])
		var base_sz: float = 150.0
		var grow_s: float = lerpf(0.45, 1.25, 1.0 - pow(1.0 - u, 2.2))
		var spin: float = 0.0
		match kind:
			"annihilation_zero":
				base_sz = 270.0
				grow_s = lerpf(0.28, 1.38, 1.0 - pow(1.0 - u, 2.6))
				spin = u * 0.85
			"slash_crescent":
				base_sz = 155.0
				grow_s = lerpf(0.75, 1.18, u)
			"impact_star":
				base_sz = 145.0
				grow_s = lerpf(0.40, 1.22, 1.0 - pow(1.0 - u, 3.0))
				spin = u * 0.5
			"portal_vortex":
				base_sz = 185.0
				grow_s = lerpf(0.65, 1.15, sin(u * PI))
				spin = u * 2.4
			"altar_sigil":
				base_sz = 245.0
				grow_s = lerpf(0.45, 1.25, 1.0 - pow(1.0 - u, 2.0))
				spin = u * 0.65
			"shard_crystal":
				base_sz = 165.0
				grow_s = lerpf(0.45, 1.25, u)
			"boss_aura":
				base_sz = 310.0
				grow_s = lerpf(0.70, 1.20, u)
		var alpha: float = (1.0 - u * u) * 0.92
		var tex: Texture2D = _vfx_tex.get(kind, null) as Texture2D
		if tex != null:
			var dsz: float = base_sz * sm * grow_s
			var sz_v := Vector2(dsz, dsz)
			_opt_vfx_canvas.draw_set_transform(pos, rot_v + spin, Vector2.ONE)
			_opt_vfx_canvas.draw_texture_rect(tex, Rect2(-sz_v * 0.5, sz_v), false, Color(col.r, col.g, col.b, alpha))
		else:
			# Fallback vectoriel lumineux si texture non encore importée
			var fr: float = base_sz * 0.35 * sm * grow_s
			_opt_vfx_canvas.draw_set_transform(pos, rot_v + spin, Vector2.ONE)
			_opt_vfx_canvas.draw_arc(Vector2.ZERO, fr, 0.0, TAU, 20, Color(col.r, col.g, col.b, alpha), 2.4)
			_opt_vfx_canvas.draw_line(Vector2(-fr, 0), Vector2(fr, 0), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, alpha * 0.7), 1.8)
			_opt_vfx_canvas.draw_line(Vector2(0, -fr), Vector2(0, fr), Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, alpha * 0.7), 1.8)
	_opt_vfx_canvas.draw_set_transform(Vector2.ZERO)


func _draw_popups_and_prompts() -> void:
	# 1. Floating World Equation Popups (style Alan Becker Animation vs. Math)
	for ep in _eq_popups:
		if not bool(ep["active"]):
			continue
		var u: float = clampf(float(ep["age"]) / maxf(0.01, float(ep["dur"])), 0.0, 1.0)
		var major: bool = bool(ep["major"])
		var txt: String = str(ep["text"])
		var col: Color = ep["col"]
		var rise: float = lerpf(0.0, -56.0 if major else -40.0, 1.0 - pow(1.0 - u, 2.2))
		var sc: float = 1.0
		if u < 0.14:
			sc = lerpf(0.55, 1.26 if major else 1.16, u / 0.14)
		elif u < 0.28:
			sc = lerpf(1.26 if major else 1.16, 1.0, (u - 0.14) / 0.14)
		var alpha: float = 1.0 if u < 0.62 else clampf(1.0 - (u - 0.62) / 0.38, 0.0, 1.0)
		var fsize: int = 28 if major else 20
		var pos: Vector2 = (ep["pos"] as Vector2) + Vector2(0.0, rise)
		var tsz: Vector2 = FONT_MATH.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize)
		_popups_canvas.draw_set_transform(pos, 0.0, Vector2(sc, sc))
		var org := Vector2(-tsz.x * 0.5, tsz.y * 0.30)
		var sh_c := Color(0.012, 0.016, 0.032, alpha * 0.92)
		_popups_canvas.draw_string(FONT_MATH, org + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, sh_c)
		_popups_canvas.draw_string(FONT_MATH, org, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(col.r, col.g, col.b, alpha))
		if major:
			var uw: float = tsz.x * 0.56 * (1.0 - u * 0.25)
			_popups_canvas.draw_line(Vector2(-uw, tsz.y * 0.48), Vector2(uw, tsz.y * 0.48), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.85), 2.0)
	_popups_canvas.draw_set_transform(Vector2.ZERO)

	# 2. Live Aim Formula Preview pill (au-dessus de la cible visée avec [−] / [+] / [=])
	if _aim_prev_visible and not _aim_prev_text.is_empty():
		var ap: Vector2 = _aim_prev_pos + Vector2(0.0, -34.0)
		var fsz_a: int = 18
		var asz: Vector2 = FONT_MATH.get_string_size(_aim_prev_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz_a)
		var box_w: float = asz.x + 22.0
		var box_h: float = asz.y + 10.0
		var rect_a := Rect2(ap - Vector2(box_w * 0.5, box_h * 0.5), Vector2(box_w, box_h))
		_popups_canvas.draw_rect(rect_a, Color(0.016, 0.024, 0.052, 0.90), true)
		_popups_canvas.draw_rect(rect_a, Color(_aim_prev_accent.r, _aim_prev_accent.g, _aim_prev_accent.b, 0.95), false, 1.6)
		_popups_canvas.draw_string(FONT_MATH, Vector2(rect_a.position.x + 11.0, ap.y + asz.y * 0.28), _aim_prev_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz_a, COL_WHITE)
		# Petit chevron pointant vers la cible
		var tip_y: float = rect_a.end.y
		_popups_canvas.draw_line(Vector2(ap.x - 5.0, tip_y), Vector2(ap.x, tip_y + 6.0), _aim_prev_accent, 1.6)
		_popups_canvas.draw_line(Vector2(ap.x + 5.0, tip_y), Vector2(ap.x, tip_y + 6.0), _aim_prev_accent, 1.6)

	# 3. Clean Diegetic Floating Keycap Pill Prompt ([E] Saisir −, [R] ×i ↻ 90°, etc.)
	if _prompt_visible and (not _prompt_key.is_empty() or not _prompt_action.is_empty()):
		var pp: Vector2 = _prompt_pos
		var ksz: Vector2 = FONT_MATH.get_string_size(_prompt_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var acsz: Vector2 = FONT_UI.get_string_size(_prompt_action, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var cap_w: float = maxf(22.0, ksz.x + 10.0)
		var cap_h: float = 20.0
		var total_w: float = cap_w + (acsz.x + 16.0 if not _prompt_action.is_empty() else 10.0)
		var total_h: float = 28.0
		var prect := Rect2(pp - Vector2(total_w * 0.5, total_h * 0.5), Vector2(total_w, total_h))
		_popups_canvas.draw_rect(prect, Color(0.018, 0.026, 0.054, 0.88), true)
		_popups_canvas.draw_rect(prect, Color(_prompt_accent.r, _prompt_accent.g, _prompt_accent.b, 0.80), false, 1.3)
		var krect := Rect2(Vector2(prect.position.x + 5.0, pp.y - cap_h * 0.5), Vector2(cap_w, cap_h))
		_popups_canvas.draw_rect(krect, Color(_prompt_accent.r, _prompt_accent.g, _prompt_accent.b, 0.22), true)
		_popups_canvas.draw_rect(krect, Color(_prompt_accent.r, _prompt_accent.g, _prompt_accent.b, 0.95), false, 1.2)
		_popups_canvas.draw_string(FONT_MATH, Vector2(krect.position.x + (cap_w - ksz.x) * 0.5, pp.y + ksz.y * 0.30), _prompt_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_WHITE)
		if not _prompt_action.is_empty():
			_popups_canvas.draw_string(FONT_UI, Vector2(krect.end.x + 7.0, pp.y + acsz.y * 0.30), _prompt_action, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, COL_WHITE.lerp(_prompt_accent, 0.22))


func clear_and_release() -> void:
	visible = false
	if is_instance_valid(_markers_canvas): _markers_canvas.visible = false
	if is_instance_valid(_actors_canvas): _actors_canvas.visible = false
	if is_instance_valid(_bg_static_node): _bg_static_node.visible = false
	if is_instance_valid(_bg_parallax_node): _bg_parallax_node.visible = false
	if is_instance_valid(_sculpture_sprite):
		_sculpture_sprite.visible = false
		_sculpture_sprite.texture = null
	if is_instance_valid(_formulas_canvas): _formulas_canvas.visible = false
	if is_instance_valid(_prewarm_canvas): _prewarm_canvas.visible = false
	if is_instance_valid(_south_tesseract): _south_tesseract.visible = false
	if is_instance_valid(_landmarks_canvas): _landmarks_canvas.visible = false
	if is_instance_valid(_eco_canvas): _eco_canvas.visible = false
	if is_instance_valid(_glow_canvas): _glow_canvas.visible = false
	if is_instance_valid(_filaments_canvas): _filaments_canvas.visible = false
	if is_instance_valid(_ambient_canvas): _ambient_canvas.visible = false
	if is_instance_valid(_grad_canvas): _grad_canvas.visible = false
	if is_instance_valid(_seals_canvas): _seals_canvas.visible = false
	if is_instance_valid(_proj_canvas): _proj_canvas.visible = false
	if is_instance_valid(_fx_canvas): _fx_canvas.visible = false
	if is_instance_valid(_world_badges_canvas): _world_badges_canvas.visible = false
	if is_instance_valid(_opt_vfx_canvas): _opt_vfx_canvas.visible = false
	if is_instance_valid(_popups_canvas): _popups_canvas.visible = false
	if is_instance_valid(_impact_rect): _impact_rect.visible = false
	if is_instance_valid(_dots_canvas): _dots_canvas.visible = false
	if is_instance_valid(_halos_canvas): _halos_canvas.visible = false
	for pn in _plane_nodes:
		if is_instance_valid(pn):
			pn.visible = false
	_double_jumps.clear()
	_axiom_waves.clear()
	_sparks.clear()
	_rings.clear()
	_death_shards.clear()
	_surface_waves.clear()
	_eq_popups.clear()
	_opt_vfx.clear()
	_rescued_spirits.clear()
	_sculpture_tex.clear()
	_active_sculpture_idx = -1
	_vfx_tex.clear()
	_glow_pos.clear()
	_glow_size.clear()
	_glow_tex_idx.clear()
	_glow_col.clear()
	_tess_pts.clear()
	_tess_col.clear()
	_shards_ref = []
	_altars_ref = []
	_beacons_ref = []
	projectiles_ref = []
	eq_links_ref = []
