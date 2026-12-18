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

# Puzzles visuels (Optique Est + Nœuds de résonance Nord)
var optical_emitter := Vector2(1900.0, -250.0)
var optical_receptor := Vector2(2070.0, -70.0)
var optical_mirror_id: String = "east_pivot_seg_1"
var optical_solved: bool = false
var north_puzzle_solved: bool = false
var _fx_show_optical: bool = false
var _fx_show_north_pz: bool = false
var _fx_slow_tick: int = 0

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


func setup(mf: MathField, geo: AtlasGeometry, gs: GameState, cam: Camera2D) -> void:
	math_field = mf
	geometry = geo
	game_state = gs
	camera_ref = cam
	_init_pools()
	_build_layers()
	_bake_static_atlas_backdrop()
	_bake_domain_parallax_signatures()
	_rebuild_origin_filaments(0, 0.0)
	_bake_static_polar_rings()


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
	_south_tesseract.position = Vector2(180.0, 880.0) * 0.86
	_south_tesseract.draw.connect(func() -> void:
		if _tess_has_surf:
			_south_tesseract.draw_mesh(_im_tess, null)
	)
	_bg_parallax_node.add_child(_south_tesseract)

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

	# Grands axes cardinaux de l'Atlas infini
	_push(pts_t, col_t, Vector2(-4600, 0), Vector2(4700, 0), faint)
	_push(pts_t, col_t, Vector2(0, -2100), Vector2(0, 2000), slate)
	var ty: int = -1920
	while ty <= 1760:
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
	var wa := Vector2(-1950.0, -180.0) * 0.86
	var ca := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.22)
	var ca_dim := Color(MathField.COL_ALG.r, MathField.COL_ALG.g, MathField.COL_ALG.b, 0.14)
	_push(pts, cols, wa + Vector2(0.0, -460.0), wa + Vector2(0.0, 280.0), ca)
	_push(pts, cols, wa + Vector2(-520.0, -240.0), wa + Vector2(520.0, -200.0), ca)
	for sx in [-1.0, 1.0]:
		var px: float = wa.x + float(sx) * 440.0
		var py: float = wa.y - (236.0 if sx < 0.0 else 204.0)
		_push(pts, cols, Vector2(px, py), Vector2(px - 110.0, py + 230.0), ca_dim)
		_push(pts, cols, Vector2(px, py), Vector2(px + 110.0, py + 230.0), ca_dim)
		_push(pts, cols, Vector2(px - 135.0, py + 230.0), Vector2(px + 135.0, py + 230.0), ca)
		# Grands crochets matriciels monumentaux [ ]
		var bx: float = wa.x + float(sx) * 760.0
		var dx: float = -float(sx) * 68.0
		_push(pts, cols, Vector2(bx + dx, wa.y - 420.0), Vector2(bx, wa.y - 420.0), ca)
		_push(pts, cols, Vector2(bx, wa.y - 420.0), Vector2(bx, wa.y + 320.0), ca)
		_push(pts, cols, Vector2(bx, wa.y + 320.0), Vector2(bx + dx, wa.y + 320.0), ca)
	# Symbole '=' monumental discret au centre
	_push(pts, cols, wa + Vector2(-62.0, -26.0), wa + Vector2(62.0, -26.0), ca)
	_push(pts, cols, wa + Vector2(-62.0, 26.0), wa + Vector2(62.0, 26.0), ca)

	# 2. ANALYSE (Nord) : faisceaux de courbes de niveau / dérivées émeraude douce (18-24 %)
	var wn := Vector2(80.0, -1040.0) * 0.86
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
	for tx in [-640.0, -320.0, 0.0, 320.0, 640.0]:
		_push(pts, cols, wn + Vector2(tx, -380.0), wn + Vector2(tx, 340.0), Color(cn.r, cn.g, cn.b, 0.06))

	# 3. POLAIRE (Est) : grands cercles trigonométriques & compas célestes cyan (18-24 %)
	var wp := Vector2(2180.0, -160.0) * 0.86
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
	# Compas secondaire au-dessus
	_append_arc(pts, cols, wp + Vector2(-420.0, -310.0), 210.0, 210.0, 0.0, TAU, 32, cp_dim)

	# 4. 3D/4D (Sud) : grille de perspective profonde feuilletée indigo (18-24 %)
	var ws := Vector2(180.0, 880.0) * 0.86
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

	_parallax_has_surf = fill_line_mesh(_im_parallax, pts, cols)
	_bg_parallax_node.queue_redraw()
	_update_south_tesseract(0.0)


func _update_south_tesseract(t: float) -> void:
	# Grand tesseract filaire 4D lointain en rotation lente indigo/lavande (15 %)
	var a_xw: float = t * 0.16
	var a_yz: float = t * 0.11
	var cxw := cos(a_xw); var sxw := sin(a_xw)
	var cyz := cos(a_yz); var syz := sin(a_yz)
	var proj := PackedVector2Array()
	proj.resize(16)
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
		proj[i] = Vector2(nx * k4 * k3 * 220.0, ny * k4 * k3 * 220.0)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var c_in := Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.28)
	var c_out := Color(MathField.COL_DIM.r, MathField.COL_DIM.g, MathField.COL_DIM.b, 0.24)
	for i in range(16):
		for bit in range(4):
			var j: int = i | (1 << bit)
			if j != i:
				_push(pts, cols, proj[i], proj[j], c_in if bit == 3 else c_out)
	_tess_has_surf = fill_line_mesh(_im_tess, pts, cols)
	_south_tesseract.queue_redraw()


func _rebuild_origin_filaments(seal_mask: int, gold_b: float) -> void:
	# 4 filaments d'Axiome très fins partant du Cœur (0, -240) vers les 4 directions
	var c0 := Vector2(0.0, -240.0)
	var defs := [
		[1, Vector2(-2760.0, -140.0)],
		[2, Vector2(80.0, -1320.0)],
		[4, Vector2(2860.0, -120.0)],
		[8, Vector2(180.0, 1080.0)],
	]
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for d in defs:
		var lit: bool = (seal_mask & int(d[0])) != 0 or gold_b > 0.15
		var dst: Vector2 = d[1]
		var dir: Vector2 = (dst - c0).normalized()
		var p_start: Vector2 = c0 + dir * 112.0
		var col: Color
		if lit:
			col = COL_GOLD.lerp(COL_WHITE, gold_b * 0.30)
			col.a = lerpf(0.52, 0.88, gold_b)
		else:
			col = Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.18)
		_push(pts, cols, p_start, dst, col)
		if lit:
			# Second brin très fin parallèle
			var nrm := Vector2(-dir.y, dir.x) * 3.0
			_push(pts, cols, p_start + nrm, dst + nrm, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, col.a * 0.32))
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


func step_visuals(delta: float, h_pos: Vector2, h_k: int, c_focus: float, rebuild_planes: bool) -> void:
	_time += delta
	hero_pos = h_pos
	hero_k = h_k
	combat_focus = lerpf(combat_focus, c_focus, 1.0 - exp(-5.0 * delta))
	void_energy = maxf(0.0, void_energy - delta * 1.9)

	var cam_pos: Vector2 = camera_ref.global_position if is_instance_valid(camera_ref) else hero_pos
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var wide_u: float = clampf((1.08 - z_val) / 0.64, 0.0, 1.0)
	var focus_mult: float = lerpf(1.0, 0.55, combat_focus)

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
		var pa_a: float = lerpf(1.0, 0.50, combat_focus) * lerpf(1.0, 1.35, wide_u)
		if absf(pa_a - _last_par_alpha) > 0.005:
			_last_par_alpha = pa_a
			_bg_parallax_node.modulate = Color(1.0, 1.0, 1.0, minf(1.2, pa_a))
		if _last_cam_xform.distance_squared_to(cam_pos) > 0.25:
			_bg_parallax_node.position = cam_pos * 0.14
		var show_tess: bool = (cam_pos.y + (360.0 / z_val) > 220.0)
		_south_tesseract.visible = show_tess
		if show_tess and rebuild_planes and (_seals_tick & 1) == 0:
			_update_south_tesseract(_time)

	if _filaments_canvas and rebuild_planes:
		var sm: int = 0
		if game_state:
			if game_state.has_seal("algebra"): sm |= 1
			if game_state.has_seal("analysis"): sm |= 2
			if game_state.has_seal("polar"): sm |= 4
			if game_state.has_seal("dimensions"): sm |= 8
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
	var fhw: float = (640.0 / z_val) + 80.0
	var fhh: float = (360.0 / z_val) + 80.0
	_fx_show_optical = (cam_pos.x + fhw > 1860.0 and cam_pos.x - fhw < 2280.0 and cam_pos.y + fhh > -290.0 and cam_pos.y - fhh < -30.0)
	_fx_show_north_pz = (cam_pos.x + fhw > -300.0 and cam_pos.x - fhw < 320.0 and cam_pos.y + fhh > -800.0 and cam_pos.y - fhh < -540.0)
	_fx_slow_tick += 1
	var any_static_fx: bool = _fx_show_optical or _fx_show_north_pz
	var fast_fx: bool = recall_active or active_boss_arena_r > 0.0 or not eq_links_ref.is_empty() or boss_extra_lines_pts.size() >= 2
	var fx_has_content: bool = fast_fx or any_static_fx
	var fx_dirty: bool = fast_fx or (any_static_fx and ((_fx_slow_tick & 1) == 0))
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

	if rebuild_planes and geometry:
		var margin: float = 360.0 if z_val < 0.60 else 480.0
		var half_w: float = (640.0 / z_val) + margin
		var half_h: float = (360.0 / z_val) + margin
		var vis_rect := Rect2(cam_pos - Vector2(half_w, half_h), Vector2(half_w * 2.0, half_h * 2.0))
		var feather_w: float = clampf(0.92 / z_val, 0.78, 1.90)
		var dots_dirty := false
		var rebuilt_inactive := 0
		var show_polar_sector: bool = (cam_pos.x + half_w > 1380.0)
		var show_curve_sector: bool = (cam_pos.y - half_h < -35.0 and cam_pos.x + half_w > -1360.0 and cam_pos.x - half_w < 1660.0)
		var show_origin_rings: bool = (absf(cam_pos.x) - half_w < 1720.0 and absf(cam_pos.y + 240.0) - half_h < 1720.0)
		_bg_rings_cw.visible = show_origin_rings
		_bg_rings_ccw.visible = show_origin_rings
		for idx in range(3):
			_plane_static_nodes[idx].visible = _plane_polar_nonempty[idx] and show_polar_sector
			_plane_curve_nodes[idx].visible = _plane_curve_nonempty[idx] and show_curve_sector
			if geometry.curves_dirty[idx]:
				geometry.curves_dirty[idx] = false
				_rebuild_plane_curves(idx, feather_w)
				_plane_curve_nodes[idx].queue_redraw()
			var is_hero_p: bool = (idx - 1 == hero_k)
			var cam_shifted: bool = _plane_last_cam[idx].distance_squared_to(cam_pos) > 48400.0 or absf(_plane_last_zoom[idx] - z_val) > 0.14
			if geometry.dirty_planes[idx] or any_plane_anim or (cam_shifted and (is_hero_p or rebuilt_inactive < 1)):
				if not is_hero_p and cam_shifted and not geometry.dirty_planes[idx] and not any_plane_anim:
					rebuilt_inactive += 1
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
		if dots_dirty:
			_dots_canvas.queue_redraw()
		var show_micro: bool = z_val >= 0.56
		_grad_canvas.visible = show_micro
		_ambient_canvas.visible = show_micro
		_dots_canvas.visible = show_micro
		if show_micro and (_last_grad_pos.distance_squared_to(hero_pos) > 81.0 or any_plane_anim or dots_dirty):
			_last_grad_pos = hero_pos
			_grad_canvas.queue_redraw()
		if show_micro and (_last_amb_pos.distance_squared_to(hero_pos) > 400.0 or void_energy > 0.05 or (math_field and math_field.out_ana > 0.35 and (_seals_tick & 1) == 0)):
			_last_amb_pos = hero_pos
			_ambient_canvas.queue_redraw()
		if vis_rect.grow(180.0).has_point(Vector2(0.0, -240.0)):
			_seals_canvas.visible = true
			var skey: int = _last_seal_mask | (16 if (game_state != null and game_state.all_four_seals_broken()) else 0) | (32 if (game_state != null and game_state.final_boss_defeated) else 0)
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
	var echo_line := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.36 * pa)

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
			_push(tpts, tcol, Vector2(cl0, ay + 2.2), Vector2(cl1, ay + 2.2), echo_line)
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
					_push(tpts, tcol, Vector2(fx0, ay + 2.2), Vector2(fx1, ay + 2.2), echo_line)
					_push(_tmp_fg_pts, _tmp_fg_col, Vector2(fx0, ay), Vector2(fx1, ay), base_line)
				else:
					var sx0: float = ax0 + float(ic) * AtlasGeometry.AXIS_DX
					var sx1: float = sx0 + AtlasGeometry.AXIS_DX
					_push(tpts, tcol, Vector2(sx0, ay + y0 * 1.18 + 2.2), Vector2(sx1, ay + y1 * 1.18 + 2.2), echo_line)
					_push(_tmp_fg_pts, _tmp_fg_col, Vector2(sx0, ay + y0), Vector2(sx1, ay + y1), base_line)
					ic += 1

		if bool(ax["allow_drop_through"]) and is_act:
			for gx in [-64.0, 0.0, 64.0]:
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
	gold_line.a = pa * 0.90
	var echo_line := Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.36 * pa)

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

	# 2. Purs segments mathématiques flottants [a, b]
	for s in geometry.segments:
		if int(s["k"]) != kv:
			continue
		var c: Vector2 = s["center"]
		var hw: float = float(s["hw"])
		if c.x + hw < vx0 or c.x - hw > vx1 or c.y + hw < vy0 or c.y - hw > vy1:
			continue
		var pa_ang: float = float(s["pivot_angle"])
		var dir := Vector2(cos(pa_ang), sin(pa_ang))
		var nrm := Vector2(-dir.y, dir.x)
		var p_l: Vector2 = c - dir * hw
		var p_r: Vector2 = c + dir * hw
		var glow_b: float = float(s["glow"])
		var lc: Color = base_line
		if float(s["expand_timer"]) > 0.0:
			lc = COL_WHITE.lerp(COL_GOLD, 0.42)
			lc.a = pa
		elif float(s["boost_bounce"]) > 0.0:
			lc = COL_WHITE.lerp(MathField.COL_ANA, 0.45)
			lc.a = pa
		if absf(float(s["flex_y"])) < 0.05:
			_push(tpts, tcol, p_l + nrm * 2.2, p_r + nrm * 2.2, echo_line)
			_push(_tmp_fg_pts, _tmp_fg_col, p_l, p_r, lc)
		else:
			var prev_p: Vector2 = p_l
			var fy: float = float(s["flex_y"])
			var cu: float = float(s["contact_u"])
			for si in range(1, 9):
				var u: float = lerpf(-1.0, 1.0, float(si) / 8.0)
				var defl: float = fy * (1.0 - u * u) * (1.0 + 0.36 * cu * u)
				var cur_p: Vector2 = c + dir * (u * hw) + nrm * defl
				_push(tpts, tcol, prev_p + nrm * 2.2, cur_p + nrm * 2.2, echo_line)
				_push(_tmp_fg_pts, _tmp_fg_col, prev_p, cur_p, lc)
				prev_p = cur_p

		# Bornes fines [ ] + marqueur pivotable ×i / extensible ×2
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
		elif str(s["tag"]) == "expandable_x2" and float(s["expand_timer"]) <= 0.0:
			var dc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.55 * pa)
			_push(tpts, tcol, p_l - dir * 10.0, p_l - dir * 24.0, dc)
			_push(tpts, tcol, p_r + dir * 10.0, p_r + dir * 24.0, dc)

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
		var dy_h: float = ay - hero_pos.y * 0.55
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
				var tc: Color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90 * fo) if is_maj else Color(0.84, 0.91, 0.99, (0.72 if is_med else 0.45) * fo)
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

	_amb_has_surf = fill_line_mesh(_im_amb, _amb_pts, _amb_col)
	if _amb_has_surf:
		_ambient_canvas.draw_mesh(_im_amb, null)


func _bake_origin_seals() -> void:
	var all_open: bool = game_state != null and game_state.all_four_seals_broken()
	var final_done: bool = game_state != null and game_state.final_boss_defeated
	var ring_c: Color = COL_GOLD if (all_open or final_done) else Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.42)

	var pts_in := PackedVector2Array()
	var col_in := PackedColorArray()
	_append_arc(pts_in, col_in, Vector2.ZERO, 74.0, 74.0, 0.0, PI * 0.85, 16, ring_c)
	_append_arc(pts_in, col_in, Vector2.ZERO, 74.0, 74.0, PI, PI * 1.85, 16, ring_c)
	_seals_inner_has = fill_line_mesh(_im_seals_inner, pts_in, col_in)
	_seals_inner_node.queue_redraw()

	var pts_out := PackedVector2Array()
	var col_out := PackedColorArray()
	_append_arc(pts_out, col_out, Vector2.ZERO, 108.0, 108.0, 0.0, TAU, 28, Color(ring_c.r, ring_c.g, ring_c.b, 0.28))
	_seals_outer_has = fill_line_mesh(_im_seals_outer, pts_out, col_out)
	_seals_outer_node.queue_redraw()

	var pts_t := PackedVector2Array()
	var col_t := PackedColorArray()
	var pts_g := PackedVector2Array()
	var col_g := PackedColorArray()
	var seal_defs := [
		["algebra", PI, MathField.COL_ALG],
		["analysis", -PI * 0.5, MathField.COL_ANA],
		["polar", 0.0, MathField.COL_TRI],
		["dimensions", PI * 0.5, MathField.COL_DIM],
	]
	for sd in seal_defs:
		var sid: String = str(sd[0])
		var ang: float = float(sd[1])
		var lit: bool = game_state != null and game_state.has_seal(sid)
		var sc: Color = COL_GOLD if (lit or final_done) else Color((sd[2] as Color).r, (sd[2] as Color).g, (sd[2] as Color).b, 0.34)
		var sp: Vector2 = Vector2(cos(ang), sin(ang)) * 108.0
		var sr: float = 11.0 if lit else 8.0
		var target_pts: PackedVector2Array = pts_g if lit else pts_t
		var target_col: PackedColorArray = col_g if lit else col_t
		_push(target_pts, target_col, sp + Vector2(0, -sr), sp + Vector2(sr * 0.82, 0), sc)
		_push(target_pts, target_col, sp + Vector2(sr * 0.82, 0), sp + Vector2(0, sr), sc)
		_push(target_pts, target_col, sp + Vector2(0, sr), sp + Vector2(-sr * 0.82, 0), sc)
		_push(target_pts, target_col, sp + Vector2(-sr * 0.82, 0), sp + Vector2(0, -sr), sc)
		if lit:
			_push(pts_t, col_t, Vector2(cos(ang), sin(ang)) * 22.0, sp - Vector2(cos(ang), sin(ang)) * sr, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.38))

	if all_open or final_done:
		var pulse: float = 15.0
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
		var col: Color = COL_GOLD if friendly else (COL_AMBER.lerp(COL_GOLD, resolved_gold_blend))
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

	# Puzzle Optique Est (faisceau émetteur -> miroir ×i -> récepteur doré)
	if geometry:
		if _fx_show_optical:
			var em: Vector2 = optical_emitter
			var rec: Vector2 = optical_receptor
			var mir: Vector2 = geometry.get_segment_center(optical_mirror_id)
			if mir == Vector2.ZERO:
				mir = Vector2(2070.0, -250.0)
			var b_col: Color = COL_GOLD if optical_solved else MathField.COL_TRI
			var b_glow := Color(b_col.r, b_col.g, b_col.b, 0.38 + 0.14 * sin(_time * 5.0))
			# Émetteur losange
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(0, -10), em + Vector2(10, 0), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(10, 0), em + Vector2(0, 10), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(0, 10), em + Vector2(-10, 0), COL_WHITE)
			_push(_fx_fg_pts, _fx_fg_col, em + Vector2(-10, 0), em + Vector2(0, -10), COL_WHITE)
			# Rayon incident
			_push(_fx_fg_pts, _fx_fg_col, em, mir, b_col)
			_push(_fx_thin_pts, _fx_thin_col, em + Vector2(0, -3), mir + Vector2(0, -3), b_glow)
			_push(_fx_thin_pts, _fx_thin_col, em + Vector2(0, 3), mir + Vector2(0, 3), b_glow)
			if optical_solved:
				# Rayon réfléchi droit dans le récepteur doré !
				_push(_fx_fg_pts, _fx_fg_col, mir, rec, COL_GOLD)
				_push(_fx_thin_pts, _fx_thin_col, mir + Vector2(-3, 0), rec + Vector2(-3, 0), b_glow)
				_push(_fx_thin_pts, _fx_thin_col, mir + Vector2(3, 0), rec + Vector2(3, 0), b_glow)
				_append_arc(_fx_fg_pts, _fx_fg_col, rec, 15.0 + sin(_time * 4.0) * 2.0, 15.0 + sin(_time * 4.0) * 2.0, 0.0, TAU, 16, COL_GOLD)
			else:
				# Rayon non dévié passant droit vers la droite
				var miss_end := mir + Vector2(175.0, 0.0)
				_push(_fx_thin_pts, _fx_thin_col, mir, miss_end, Color(MathField.COL_TRI.r, MathField.COL_TRI.g, MathField.COL_TRI.b, 0.42))
				_append_arc(_fx_thin_pts, _fx_thin_col, rec, 13.0, 13.0, 0.0, TAU, 14, Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.72))
				_append_arc(_fx_thin_pts, _fx_thin_col, rec, 7.0, 7.0, 0.0, TAU, 10, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35 + 0.2 * sin(_time * 3.0)))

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


func rebuild_central_markers(altars: Array, beacons: Array, gates: Array, pnodes: Array) -> void:
	if _markers_canvas == null:
		return
	_markers_thin_pts.clear()
	_markers_thin_col.clear()
	_markers_fg_pts.clear()
	_markers_fg_col.clear()
	var z_val: float = maxf(0.25, camera_ref.zoom.x if is_instance_valid(camera_ref) else 1.0)
	var wide_lines: bool = z_val < 0.56
	var fg_dst_pts: PackedVector2Array = _markers_thin_pts if wide_lines else _markers_fg_pts
	var fg_dst_col: PackedColorArray = _markers_thin_col if wide_lines else _markers_fg_col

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
			_append_offset_lines(_actors_thin_pts, _actors_thin_col, e._thin_pts, e._thin_col, e.global_position, am)
			_append_offset_lines(fg_dst_pts, fg_dst_col, e._fg_pts, e._fg_col, e.global_position, am)

	_actors_thin_has = fill_line_mesh(_im_actors_thin, _actors_thin_pts, _actors_thin_col)
	_vb_actors.begin()
	if not wide_lines and not _actors_fg_pts.is_empty():
		var feather_w: float = clampf(0.92 / z_val, 0.78, 1.85)
		_vb_actors.add_lines(_actors_fg_pts, _actors_fg_col, 2.20, feather_w)
		_vb_actors.finalize_only()
	_actors_canvas.visible = _actors_thin_has or not _actors_fg_pts.is_empty()
	_actors_canvas.queue_redraw()


func rebuild_central_actors(enemies: Array, altars: Array, beacons: Array, gates: Array, pnodes: Array) -> void:
	rebuild_central_markers(altars, beacons, gates, pnodes)
	rebuild_central_enemies(enemies)


func clear_and_release() -> void:
	visible = false
	if is_instance_valid(_markers_canvas): _markers_canvas.visible = false
	if is_instance_valid(_actors_canvas): _actors_canvas.visible = false
	if is_instance_valid(_bg_static_node): _bg_static_node.visible = false
	if is_instance_valid(_bg_parallax_node): _bg_parallax_node.visible = false
	if is_instance_valid(_south_tesseract): _south_tesseract.visible = false
	if is_instance_valid(_filaments_canvas): _filaments_canvas.visible = false
	if is_instance_valid(_ambient_canvas): _ambient_canvas.visible = false
	if is_instance_valid(_grad_canvas): _grad_canvas.visible = false
	if is_instance_valid(_seals_canvas): _seals_canvas.visible = false
	if is_instance_valid(_proj_canvas): _proj_canvas.visible = false
	if is_instance_valid(_fx_canvas): _fx_canvas.visible = false
	if is_instance_valid(_dots_canvas): _dots_canvas.visible = false
	if is_instance_valid(_halos_canvas): _halos_canvas.visible = false
	for pn in _plane_nodes:
		if is_instance_valid(pn):
			pn.visible = false
	_double_jumps.clear()
	_axiom_waves.clear()
	_sparks.clear()
	_rings.clear()
	projectiles_ref = []
	eq_links_ref = []
