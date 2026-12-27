class_name VoidBackdrop
extends Node2D

## Fond cinématographique fidèle à Animation vs. Math (ZÉRO banding !) :
##   - Mode normal : Noir pur #000000 + dégradé sol GPU lisse (polygone interpolé)
##   - Grille cartésienne interne / inclinée (Cercle géant, combat, = f(π))
##   - Mode Whiteout (Acte 12) :
##       * Mur de lumière blanc progressif bas-gauche (white_wall_left_u, ref 11:15)
##       * Panneau vertical fendu à x=0.65 avec débris gris du Titan (whiteout_split_panel, ref 11:27)
##       * Plafond horizontal y=0.27 + débris + coin L + fissures racines √(-n) (crack_ceiling_mode, ref 11:44-46)
##       * Sphère 3D analytique sans banding (void_sphere.gdshader dans _sphere_rect, z_index=1)
##       * Horizon net y=0.675, ombre conique tangente exacte, brèche bas-gauche & éclats (chasm_open, ref 11:52)
##         dessinés dans _fg_overlay (z_index=2) strictement devant la sphère.
##   - Colosse 'ℵ' (Aleph) pleine hauteur tramé de grille lumineuse à gauche (Acte 15, ref 13:48).

var whiteout_amount: float = 0.0
var floor_visibility: float = 1.0
var floor_horizon_ratio: float = 0.72
var floor_tilt_rad: float = 0.0

# Grille de fond optionnelle (arène Cercle géant / Actes 9-11 / = f(π) Acte 12 & 14)
var bg_grid_alpha: float = 0.0
var bg_grid_tilt: float = 0.0
var bg_grid_scroll := Vector2.ZERO
var bg_grid_cell: float = 58.0

# Effets Acte 4 (Division par zéro 6 ÷ 0)
var divzero_vortex: float = 0.0
var divzero_center_uv := Vector2(0.56, 0.50)

# Effets Acte 12 (Whiteout Singularity)
var whiteout_blast_u: float = 0.0
var white_wall_left_u: float = 0.0       # 0..1 mur de lumière diagonale bas-gauche (ref 11:15)
var whiteout_split_panel: float = 0.0    # 0..1 panneau droit fissuré x=0.65 (ref 11:27)
var crack_ceiling_mode: float = 0.0      # 0..1 plafond horizontal y=0.27 + fissures √(-n) (ref 11:44-46)
var sphere_visibility: float = 0.0
var sphere_progress: float = 0.0
var crack_progress: float = 0.0
var crack_breach_open: float = 0.0
var crack_labels_alpha: float = 0.0
var chasm_open: float = 0.0              # 0..1 gouffre noir bas-gauche + stries d'éclats (ref 11:52)

# Flash d'impact global bref (1-2 frames)
var impact_flash_alpha: float = 0.0
var impact_flash_color := Color.WHITE

# Colosse ℵ (Aleph) tramé dans l'ombre au fond de l'Acte 15 (13:37..13:57)
var aleph_alpha: float = 0.0
var aleph_progress: float = 0.0

var anim_time: float = 0.0

var _cracks: Array[Dictionary] = []
var _ceiling_cracks: Array[Dictionary] = []
var _shatter_shards: Array[Dictionary] = []

var _sphere_rect: ColorRect = null
var _sphere_mat: ShaderMaterial = null
var _fg_overlay: Node2D = null
var _aleph_mask: Node2D = null
var _aleph_grid: Node2D = null


func _ready() -> void:
	_build_deterministic_cracks()
	_ensure_child_layers()
	_sync_child_layers()


func _ensure_child_layers() -> void:
	if _aleph_mask == null:
		_aleph_mask = Node2D.new()
		_aleph_mask.name = "AlephClipMask"
		_aleph_mask.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		_aleph_mask.z_index = 0
		_aleph_mask.visible = false
		_aleph_mask.draw.connect(_on_aleph_mask_draw)
		add_child(_aleph_mask)

		_aleph_grid = Node2D.new()
		_aleph_grid.name = "AlephInnerGrid"
		_aleph_grid.draw.connect(_on_aleph_grid_draw)
		_aleph_mask.add_child(_aleph_grid)

	if _sphere_rect == null:
		var sh: Shader = load("res://cinema_avm/void_sphere.gdshader") as Shader
		_sphere_mat = ShaderMaterial.new()
		if sh != null:
			_sphere_mat.shader = sh
		_sphere_rect = ColorRect.new()
		_sphere_rect.name = "VoidSphereRect"
		_sphere_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sphere_rect.z_index = 1
		_sphere_rect.color = Color.WHITE
		_sphere_rect.material = _sphere_mat
		_sphere_rect.visible = false
		add_child(_sphere_rect)

	if _fg_overlay == null:
		_fg_overlay = Node2D.new()
		_fg_overlay.name = "VoidForegroundOverlay"
		_fg_overlay.z_index = 2
		_fg_overlay.draw.connect(_on_fg_draw)
		add_child(_fg_overlay)


func _build_deterministic_cracks() -> void:
	_cracks.clear()
	_ceiling_cracks.clear()
	_shatter_shards.clear()
	var labels := ["√(−1)", "√(−2)", "√(−3)", "√(−4)", "√(−6)", "√(−8)", "√(−10)", "√(−12)", "√(−16)"]
	var origins := [
		Vector2(0.14, 0.675), Vector2(0.24, 0.675), Vector2(0.35, 0.675),
		Vector2(0.46, 0.675), Vector2(0.56, 0.675), Vector2(0.64, 0.675),
		Vector2(0.28, 0.675), Vector2(0.42, 0.675), Vector2(0.52, 0.675),
	]
	for i in range(origins.size()):
		var pts := PackedVector2Array()
		var p: Vector2 = origins[i]
		pts.append(p)
		var base_dx: float = -0.048 + (MathTokenActor.hash11(float(i) * 13.7 + 2.1) - 0.5) * 0.05
		for step in range(1, 8):
			var jx: float = (MathTokenActor.hash11(float(i * 31 + step) * 7.3) - 0.5) * 0.042
			var jy: float = 0.024 + MathTokenActor.hash11(float(i * 19 + step) * 5.9) * 0.018
			p = Vector2(p.x + base_dx + jx, p.y + jy)
			pts.append(p)
		_cracks.append({
			"pts": pts,
			"delay": float(i) * 0.05,
			"width": 3.5 + float(i % 3) * 2.8,
			"label": labels[i % labels.size()],
		})

	# Fissures ramifiées descendant vers le bas-gauche depuis le plafond y=0.27 (ref 11:44-46)
	var ceil_labels := ["√(−1)", "√(−2)", "√(−3)", "√(−4)", "√(−5)", "√(−6)", "√(−7)", "√(−8)", "√(−9)", "√(−10)"]
	var ceil_origins := [
		0.05, 0.12, 0.18, 0.25, 0.31, 0.37, 0.43, 0.48, 0.52, 0.555
	]
	for ci in range(ceil_origins.size()):
		var cpts := PackedVector2Array()
		var cp := Vector2(ceil_origins[ci], 0.27)
		cpts.append(cp)
		var slope_x: float = -0.052 - MathTokenActor.hash11(float(ci) * 11.3) * 0.035
		for st in range(1, 8):
			var jitter_x: float = (MathTokenActor.hash11(float(ci * 29 + st) * 9.1) - 0.5) * 0.032
			var step_y: float = 0.042 + MathTokenActor.hash11(float(ci * 17 + st) * 6.7) * 0.038
			cp = Vector2(clampf(cp.x + slope_x + jitter_x, -0.04, 0.60), clampf(cp.y + step_y, 0.27, 0.92))
			cpts.append(cp)
		_ceiling_cracks.append({
			"pts": cpts,
			"delay": float(ci) * 0.04,
			"width": 16.0 - float(ci) * 0.9,
			"label": ceil_labels[ci],
		})

	for s in range(44):
		var sx: float = MathTokenActor.hash11(float(s) * 17.3 + 1.0) * 0.48
		var sy: float = 0.680 + MathTokenActor.hash11(float(s) * 29.1 + 4.0) * 0.26
		var ang: float = PI - 0.46 + (MathTokenActor.hash11(float(s) * 11.7) - 0.5) * 0.22
		var len_px: float = 36.0 + MathTokenActor.hash11(float(s) * 23.3) * 185.0
		var w_px: float = 1.6 + MathTokenActor.hash11(float(s) * 37.9) * 8.5
		_shatter_shards.append({"uv": Vector2(sx, sy), "ang": ang, "len": len_px, "w": w_px, "idx": s})


func reset_state() -> void:
	whiteout_amount = 0.0
	floor_visibility = 1.0
	floor_horizon_ratio = 0.72
	floor_tilt_rad = 0.0
	bg_grid_alpha = 0.0
	bg_grid_tilt = 0.0
	bg_grid_scroll = Vector2.ZERO
	bg_grid_cell = 58.0
	divzero_vortex = 0.0
	whiteout_blast_u = 0.0
	white_wall_left_u = 0.0
	whiteout_split_panel = 0.0
	crack_ceiling_mode = 0.0
	sphere_visibility = 0.0
	sphere_progress = 0.0
	crack_progress = 0.0
	crack_breach_open = 0.0
	crack_labels_alpha = 0.0
	chasm_open = 0.0
	impact_flash_alpha = 0.0
	aleph_alpha = 0.0
	aleph_progress = 0.0


func _process(_delta: float) -> void:
	_sync_child_layers()


func _get_vp_size() -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return Vector2(1280.0, 720.0)
	return vp


func _get_sphere_geom(vp: Vector2) -> Dictionary:
	var prog: float = clampf(sphere_progress, 0.0, 1.0)
	var s_radius: float = vp.y * lerpf(0.68, 0.742, prog)
	var s_center := Vector2(
		vp.x * lerpf(0.865, 0.789, prog),
		vp.y * lerpf(-0.185, -0.164, prog)
	)
	return {"center": s_center, "radius": s_radius}


func _sync_child_layers() -> void:
	_ensure_child_layers()
	var vp: Vector2 = _get_vp_size()
	if _aleph_mask != null:
		var a_vis: bool = aleph_alpha > 0.005
		_aleph_mask.visible = a_vis
		if a_vis:
			_aleph_mask.queue_redraw()
			if _aleph_grid != null:
				_aleph_grid.queue_redraw()
	if _sphere_rect != null:
		_sphere_rect.position = Vector2.ZERO
		_sphere_rect.size = vp
		var sv: float = clampf(sphere_visibility, 0.0, 1.0)
		_sphere_rect.visible = sv > 0.004
		if _sphere_mat != null and sv > 0.004:
			var sg: Dictionary = _get_sphere_geom(vp)
			_sphere_mat.set_shader_parameter("viewport_size", vp)
			_sphere_mat.set_shader_parameter("sphere_center", sg["center"])
			_sphere_mat.set_shader_parameter("sphere_radius", float(sg["radius"]))
			_sphere_mat.set_shader_parameter("sphere_alpha", sv)
	if _fg_overlay != null:
		_fg_overlay.queue_redraw()


func _draw() -> void:
	var vp: Vector2 = _get_vp_size()
	_sync_child_layers()

	# 1. Fond pur (#000000 <-> #FFFFFF)
	var bg_col: Color = Color.BLACK.lerp(Color.WHITE, clampf(whiteout_amount, 0.0, 1.0))
	draw_rect(Rect2(Vector2.ZERO, vp), bg_col, true)

	# 2. Grille cartésienne subtile à points/croix (arène Cercle géant / = f(π))
	if bg_grid_alpha > 0.005:
		_draw_bg_grid(vp)

	# 3. Mur de lumière blanche avançant depuis le bas-gauche (Acte 12 : 11:15, ref_675)
	if white_wall_left_u > 0.005:
		_draw_white_wall_left(vp)

	# 4. Sol dégradé GPU 100 % LISSE calibré pixel-exact sur le gradient neutre d'Alan Becker
	# Note: Colosse ℵ (Aleph) est rendu via _aleph_mask (clip_children) au z_index=0 devant le fond pur.
	if floor_visibility > 0.005 and whiteout_amount < 0.98:
		var fv: float = clampf(floor_visibility * (1.0 - whiteout_amount), 0.0, 1.0)
		var y_top: float = vp.y * clampf(floor_horizon_ratio, 0.42, 0.92)
		var span_px: float = maxf(1.0, vp.y - y_top)
		var bot_luma: float = clampf(span_px * (0.095 / 255.0), 0.035, 0.145)
		var y_mid: float = lerpf(y_top, vp.y, 0.50)
		var c0 := Color(bot_luma, bot_luma, bot_luma, 0.0)
		var c1 := Color(bot_luma, bot_luma, bot_luma, 0.50 * fv)
		var c2 := Color(bot_luma, bot_luma, bot_luma, 1.00 * fv)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, y_top), Vector2(vp.x, y_top), Vector2(vp.x, y_mid), Vector2(0.0, y_mid)]),
			PackedColorArray([c0, c0, c1, c1])
		)
		draw_polygon(
			PackedVector2Array([Vector2(0.0, y_mid), Vector2(vp.x, y_mid), Vector2(vp.x, vp.y), Vector2(0.0, vp.y)]),
			PackedColorArray([c1, c1, c2, c2])
		)

	# 6. Aspiration Division par zéro (Acte 4 : 6 ÷ 0)
	if divzero_vortex > 0.01:
		var ctr := Vector2(vp.x * divzero_center_uv.x, vp.y * divzero_center_uv.y)
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 46.0)
		if divzero_vortex > 0.65:
			var flash_a: float = (divzero_vortex - 0.65) / 0.35 * (0.20 + 0.22 * pulse)
			draw_rect(Rect2(Vector2.ZERO, vp), Color(1.0, 1.0, 1.0, flash_a), true)
		for i in range(28):
			var ang: float = TAU * float(i) / 28.0 + anim_time * 2.8
			var r_in: float = lerpf(150.0, 18.0, divzero_vortex)
			var r_out: float = lerpf(260.0, 680.0, divzero_vortex)
			var d := Vector2(cos(ang), sin(ang))
			draw_line(ctr + d * r_in, ctr + d * r_out, Color(1.0, 1.0, 1.0, divzero_vortex * 0.28), 1.3, true)

	# 7. Whiteout Blast : cône d'encre de la désintégration du Titan (11:08..11:23)
	if whiteout_blast_u > 0.01:
		var bu: float = clampf(whiteout_blast_u, 0.0, 1.0)
		var origin := Vector2(vp.x * 0.14, vp.y * 0.86)
		for i in range(42):
			var ang: float = -1.42 + float(i) / 41.0 * 1.75
			var l_base: float = 140.0 + MathTokenActor.hash11(float(i) * 9.3) * 580.0
			var l_cur: float = l_base * (0.35 + 0.90 * bu)
			var d := Vector2(cos(ang), sin(ang))
			var start_p := origin + d * (14.0 + MathTokenActor.hash11(float(i) * 4.1) * 60.0 * bu)
			var end_p := start_p + d * l_cur
			var w: float = (2.2 + MathTokenActor.hash11(float(i) * 19.7) * 11.0) * (1.0 - bu * 0.32)
			var a: float = clampf((1.0 - bu * 0.38) * (0.55 + 0.45 * MathTokenActor.hash11(float(i) * 5.3)), 0.0, 0.96)
			draw_line(start_p, end_p, Color(0.03, 0.03, 0.05, a), w, true)
		var core_r: float = lerpf(110.0, 26.0, bu)
		draw_circle(origin, core_r, Color(0.02, 0.02, 0.04, (1.0 - bu * 0.62) * 0.95))

	# 8. Panneau vertical droit fissuré + débris gris du Titan à x=0.65 (ref 11:27)
	if whiteout_split_panel > 0.01:
		var sp: float = clampf(whiteout_split_panel, 0.0, 1.0)
		var panel_x: float = vp.x * 0.650
		draw_line(Vector2(panel_x, 0.0), Vector2(panel_x, vp.y), Color(0.04, 0.04, 0.06, 0.96 * sp), 4.2, true)
		var debris_items := [
			["∫", 0.73, 0.16, 86, -0.35],
			["−i² log(1−i)", 0.84, 0.22, 26, 1.48],
			["2i² log((1−i)/(1+i))", 0.86, 0.66, 26, -1.10],
			["sin( )", 0.89, 0.74, 48, 0.42],
			["0", 0.74, 0.85, 44, -0.20],
			["Σ", 0.91, 0.44, 68, 0.62],
		]
		for di in range(debris_items.size()):
			var it: Array = debris_items[di]
			var drift: float = sin(anim_time * 1.4 + float(di)) * 10.0
			var dp := Vector2(vp.x * float(it[1]), vp.y * float(it[2]) + drift)
			MathGlyphEngine.draw_glyph(self, str(it[0]), dp, int(it[3]), Color(0.56, 0.57, 0.61, 0.52 * sp), false, Vector2.ONE, float(it[4]))
		for k in range(18):
			var kx: float = panel_x + 18.0 + MathTokenActor.hash11(float(k) * 19.3) * (vp.x - panel_x - 24.0)
			var ky: float = MathTokenActor.hash11(float(k) * 7.1 + 3.0) * vp.y
			draw_circle(Vector2(kx, ky), 2.2 + MathTokenActor.hash11(float(k) * 5.7) * 4.8, Color(0.09, 0.09, 0.11, 0.74 * sp))

	# 9. Mode plafond horizontal y=0.27 + débris gris du Titan au-dessus (ref 11:44-46)
	if crack_ceiling_mode > 0.01:
		var cm: float = clampf(crack_ceiling_mode, 0.0, 1.0)
		var ceil_y: float = vp.y * 0.27
		draw_rect(Rect2(Vector2.ZERO, Vector2(vp.x, ceil_y)), Color(0.99, 0.99, 1.0, cm), true)
		var top_debris := [
			["−cos( )", 0.36, 0.14, 34, -1.52],
			["e^(−i² log(1−i))", 0.42, 0.16, 20, -0.22],
			["sin( )", 0.52, 0.07, 36, 3.05],
			["e^(2i² log((1−i)/(1+i)))", 0.52, 0.13, 18, 0.16],
			["Σ", 0.60, 0.14, 42, -0.58],
			["∫", 0.48, 0.21, 52, 1.15],
		]
		for ti in range(top_debris.size()):
			var it: Array = top_debris[ti]
			var drift_x: float = sin(anim_time * 1.1 + float(ti)) * 6.0
			var tp := Vector2(vp.x * float(it[1]) + drift_x, vp.y * float(it[2]))
			MathGlyphEngine.draw_glyph(self, str(it[0]), tp, int(it[3]), Color(0.56, 0.57, 0.61, 0.50 * cm), false, Vector2.ONE, float(it[4]))
		for k in range(14):
			var kx: float = vp.x * 0.20 + MathTokenActor.hash11(float(k) * 13.7 + 2.0) * vp.x * 0.55
			var ky: float = 16.0 + MathTokenActor.hash11(float(k) * 23.1) * (ceil_y - 28.0)
			draw_circle(Vector2(kx, ky), 2.0 + MathTokenActor.hash11(float(k) * 7.3) * 3.5, Color(0.14, 0.14, 0.16, 0.55 * cm))


func _on_fg_draw() -> void:
	var vp: Vector2 = _get_vp_size()

	# A. Horizon blanc y=0.675 + ombre conique tangente sous la sphère (z_index=2 devant _sphere_rect !)
	if sphere_visibility > 0.01:
		var sv: float = clampf(sphere_visibility, 0.0, 1.0)
		var hor_y: float = vp.y * 0.675
		var sg: Dictionary = _get_sphere_geom(vp)
		var s_center: Vector2 = sg["center"]
		var s_radius: float = float(sg["radius"])

		# Ombre portée conique géométriquement tangente au limbe bas-droit de la sphère
		var tip_x: float = vp.x * lerpf(0.64, 0.568, clampf(sphere_progress, 0.0, 1.0))
		var p_tip := Vector2(tip_x, hor_y)
		var v_cp: Vector2 = s_center - p_tip
		var dist: float = v_cp.length()
		var shadow_pts := PackedVector2Array()
		var shadow_cols := PackedColorArray()
		if dist > s_radius + 2.0:
			var theta: float = atan2(v_cp.y, v_cp.x)
			var alpha: float = asin(clampf(s_radius / dist, 0.0, 0.999))
			var ang_tang: float = theta + alpha
			var t_len: float = sqrt(maxf(1.0, dist * dist - s_radius * s_radius))
			var t_pt := p_tip + Vector2(cos(ang_tang), sin(ang_tang)) * t_len
			var a_t_on_sphere: float = atan2(t_pt.y - s_center.y, t_pt.x - s_center.x)
			var dx_edge: float = (vp.x + 8.0) - s_center.x
			var a_edge: float = 0.0 if dx_edge >= s_radius else acos(clampf(dx_edge / s_radius, -1.0, 1.0))

			shadow_pts.append(p_tip)
			shadow_cols.append(Color(0.22, 0.22, 0.25, 0.08 * sv))
			var mid_tang := p_tip.lerp(t_pt, 0.45)
			shadow_pts.append(mid_tang)
			shadow_cols.append(Color(0.07, 0.07, 0.09, 0.68 * sv))

			var arc_steps: int = 20
			for ai in range(arc_steps + 1):
				var ang: float = lerpf(a_t_on_sphere, a_edge, float(ai) / float(arc_steps))
				var sp := s_center + Vector2(cos(ang), sin(ang)) * (s_radius - 0.8)
				if sp.y > hor_y:
					sp.y = hor_y
				shadow_pts.append(sp)
				var dark_u: float = float(ai) / float(arc_steps)
				shadow_cols.append(Color(0.015, 0.015, 0.025, lerpf(0.86, 0.99, dark_u) * sv))
			shadow_pts.append(Vector2(vp.x + 8.0, hor_y))
			shadow_cols.append(Color(0.01, 0.01, 0.02, 0.99 * sv))
			_fg_overlay.draw_polygon(shadow_pts, shadow_cols)

		# Sol blanc pur + trait d'horizon net
		_fg_overlay.draw_rect(Rect2(Vector2(0.0, hor_y), Vector2(vp.x, vp.y - hor_y)), Color(0.99, 0.99, 1.0, sv), true)
		_fg_overlay.draw_line(Vector2(0.0, hor_y), Vector2(vp.x, hor_y), Color(0.04, 0.04, 0.06, 0.90 * sv), 2.0, true)

	# B. Plafond y=0.27 + coin L à (0.61, 0.27) + fissures racines √(-1)..√(-10) (ref 11:44-46)
	if crack_ceiling_mode > 0.01:
		var cm: float = clampf(crack_ceiling_mode, 0.0, 1.0)
		var ceil_y: float = vp.y * 0.27
		for cr in _ceiling_cracks:
			var delay: float = float(cr["delay"])
			var u_cr: float = clampf((cm - delay) / maxf(0.18, 0.80 - delay), 0.0, 1.0)
			if u_cr <= 0.01:
				continue
			var pts: PackedVector2Array = cr["pts"]
			var max_seg: float = u_cr * float(pts.size() - 1)
			var base_w: float = float(cr["width"]) * (0.65 + 0.55 * cm)
			var tip_pt := Vector2.ZERO
			for si in range(pts.size() - 1):
				if float(si) >= max_seg:
					break
				var frac: float = clampf(max_seg - float(si), 0.0, 1.0)
				var a := Vector2(pts[si].x * vp.x, pts[si].y * vp.y)
				var b := Vector2(pts[si + 1].x * vp.x, pts[si + 1].y * vp.y)
				var b_cur: Vector2 = a.lerp(b, frac)
				var seg_w: float = maxf(1.4, base_w * (1.0 - float(si) / float(pts.size()) * 0.78))
				_fg_overlay.draw_line(a, b_cur, Color(0.02, 0.02, 0.04, 0.94 * cm), seg_w, true)
				tip_pt = b_cur
			var lbl_pt := tip_pt
			if pts.size() >= 4:
				lbl_pt = Vector2(pts[3].x * vp.x, pts[3].y * vp.y)
			if u_cr > 0.35 and lbl_pt.x > 36.0:
				var la: float = clampf((u_cr - 0.35) / 0.65, 0.0, 0.80) * cm
				MathGlyphEngine.draw_glyph(_fg_overlay, str(cr["label"]), lbl_pt + Vector2(22.0, 8.0), 16, Color(0.15, 0.15, 0.18, la))
		# Trait horizontal du plafond y=0.27 & coin L ancré à (0.61, 0.27)
		_fg_overlay.draw_line(Vector2(0.0, ceil_y), Vector2(vp.x, ceil_y), Color(0.03, 0.03, 0.05, 0.96 * cm), 3.6, true)
		var l_anchor := Vector2(vp.x * 0.61, ceil_y)
		HyperspherePortal.draw_l_corner(_fg_overlay, l_anchor, 175.0, 145.0, 11.0, Color(0.04, 0.04, 0.06, cm), Color(0.04, 0.04, 0.06, 0.16 * cm), false)

	# C. Fissures racines bas-gauche + étiquettes √(-n) (dessinées avant le gouffre pour éviter tout rectangle parasite)
	var eff_chasm: float = maxf(chasm_open, crack_breach_open)
	if crack_progress > 0.01:
		var cp: float = clampf(crack_progress, 0.0, 1.0)
		if eff_chasm <= 0.15:
			for sh in _shatter_shards:
				var idx: int = int(sh["idx"])
				var u_sh: float = clampf((cp - float(idx) * 0.009) * 2.4, 0.0, 1.0)
				if u_sh <= 0.01:
					continue
				var uv: Vector2 = sh["uv"]
				var p_sh := Vector2(uv.x * vp.x, uv.y * vp.y)
				var ang: float = float(sh["ang"])
				var slen: float = float(sh["len"]) * u_sh
				var sw: float = float(sh["w"]) * 0.50 * u_sh
				var dir := Vector2(cos(ang), sin(ang))
				var perp := Vector2(-dir.y, dir.x)
				var tri := PackedVector2Array([
					p_sh - perp * sw,
					p_sh + perp * sw,
					p_sh + dir * slen,
				])
				_fg_overlay.draw_colored_polygon(tri, Color(0.05, 0.05, 0.07, 0.72 * u_sh))

		for cr in _cracks:
			var delay: float = float(cr["delay"])
			var u_cr: float = clampf((cp - delay) / maxf(0.15, 0.72 - delay), 0.0, 1.0)
			if u_cr <= 0.01:
				continue
			var pts: PackedVector2Array = cr["pts"]
			var max_seg: float = u_cr * float(pts.size() - 1)
			var base_w: float = float(cr["width"]) * 0.62 * (0.55 + 0.85 * cp)
			var tip_pt := Vector2.ZERO
			for si in range(pts.size() - 1):
				if float(si) >= max_seg:
					break
				var frac: float = clampf(max_seg - float(si), 0.0, 1.0)
				var a := Vector2(pts[si].x * vp.x, pts[si].y * vp.y)
				var b := Vector2(pts[si + 1].x * vp.x, pts[si + 1].y * vp.y)
				var b_cur: Vector2 = a.lerp(b, frac)
				var seg_w: float = maxf(1.2, base_w * (1.0 - float(si) / float(pts.size()) * 0.72))
				_fg_overlay.draw_line(a, b_cur, Color(0.02, 0.02, 0.04, 0.95), seg_w, true)
				tip_pt = b_cur
			if crack_labels_alpha > 0.02 and u_cr > 0.35 and tip_pt.x > 30.0 and tip_pt.x < vp.x - 40.0 and tip_pt.y < vp.y - 24.0:
				var la: float = clampf(crack_labels_alpha * (u_cr - 0.35) / 0.65, 0.0, 0.90)
				MathGlyphEngine.draw_glyph(_fg_overlay, str(cr["label"]), tip_pt + Vector2(22.0, 2.0), 17, Color(0.06, 0.06, 0.09, la))

	# D. Gouffre bas-gauche & stries d'éclats diagonales (chasm_open / crack_breach_open, ref 11:52)
	if eff_chasm > 0.01:
		var co: float = clampf(eff_chasm, 0.0, 1.0)
		var hor_y: float = vp.y * 0.675
		var edge_x: float = vp.x * lerpf(0.24, 0.520, co)
		var bot_x: float = vp.x * lerpf(0.08, 0.255, co)
		var chasm_poly := PackedVector2Array([
			Vector2(-10.0, hor_y + 1.0),
			Vector2(edge_x, hor_y + 1.0),
			Vector2(edge_x - 36.0 * co, hor_y + 42.0 * co),
			Vector2(edge_x - 62.0 * co, hor_y + 72.0 * co),
			Vector2(lerpf(edge_x, bot_x, 0.55), lerpf(hor_y, vp.y, 0.55)),
			Vector2(bot_x, vp.y + 8.0),
			Vector2(-10.0, vp.y + 8.0),
		])
		_fg_overlay.draw_colored_polygon(chasm_poly, Color(0.02, 0.02, 0.03, 0.96 * co))
		# Stries diagonales blanches/grises déchirant le gouffre vers le bas-gauche (ref 11:52)
		for k in range(28):
			var fk: float = float(k)
			var u_k: float = clampf((co - fk * 0.012) * 1.6, 0.0, 1.0)
			if u_k <= 0.02:
				continue
			var frac_y: float = MathTokenActor.hash11(fk * 7.9 + 3.4) * 0.60
			var y_start: float = hor_y + 4.0 + frac_y * (vp.y - hor_y)
			var right_bound: float = lerpf(edge_x, bot_x, frac_y) - 12.0
			var x_start: float = lerpf(18.0, maxf(24.0, right_bound), MathTokenActor.hash11(fk * 13.3 + 1.2))
			var diag_dir := Vector2(-0.88, 0.47).normalized()
			var streak_len: float = (65.0 + MathTokenActor.hash11(fk * 23.7) * 240.0) * u_k
			var w: float = 2.0 + MathTokenActor.hash11(fk * 31.1) * 9.5
			var grey_v: float = lerpf(0.28, 0.96, MathTokenActor.hash11(fk * 17.7))
			var sa: float = (0.45 + 0.50 * MathTokenActor.hash11(fk * 5.3)) * co
			_fg_overlay.draw_line(Vector2(x_start, y_start), Vector2(x_start, y_start) + diag_dir * streak_len, Color(grey_v, grey_v, grey_v * 1.01, sa), w, true)
		# Brume blanche douce au bas du gouffre (ref 11:52)
		var mist_y0: float = vp.y * 0.87
		_fg_overlay.draw_polygon(
			PackedVector2Array([Vector2(-10.0, mist_y0), Vector2(vp.x * 0.55, mist_y0), Vector2(vp.x * 0.55, vp.y + 8.0), Vector2(-10.0, vp.y + 8.0)]),
			PackedColorArray([Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.92 * co), Color(1.0, 1.0, 1.0, 0.92 * co)])
		)

	# E. Flash d'impact plein écran ultra-bref (1-2 frames)
	if impact_flash_alpha > 0.005:
		var fc := Color(impact_flash_color.r, impact_flash_color.g, impact_flash_color.b, clampf(impact_flash_alpha, 0.0, 0.65))
		_fg_overlay.draw_rect(Rect2(Vector2.ZERO, vp), fc, true)


func _draw_white_wall_left(vp: Vector2) -> void:
	## Mur de lumière blanche avançant depuis le bas-gauche en diagonale (Acte 12 : 11:15, ref_675).
	var u: float = clampf(white_wall_left_u, 0.0, 1.0)
	var edge_x_bot: float = lerpf(-120.0, vp.x * 0.42, u)
	var edge_x_top: float = edge_x_bot - vp.y * 0.52
	var left_x: float = minf(-600.0, edge_x_top - 100.0)
	var glow_w: float = 110.0
	var poly_core := PackedVector2Array([
		Vector2(left_x, 0.0),
		Vector2(edge_x_top, 0.0),
		Vector2(edge_x_bot, vp.y),
		Vector2(left_x, vp.y),
	])
	draw_colored_polygon(poly_core, Color(0.95, 0.96, 0.98, 0.92 * u))
	var poly_beam := PackedVector2Array([
		Vector2(edge_x_top, 0.0),
		Vector2(edge_x_top + glow_w, 0.0),
		Vector2(edge_x_bot + glow_w, vp.y),
		Vector2(edge_x_bot, vp.y),
	])
	draw_polygon(
		poly_beam,
		PackedColorArray([
			Color(0.95, 0.96, 0.98, 0.72 * u),
			Color(0.95, 0.96, 0.98, 0.0),
			Color(0.95, 0.96, 0.98, 0.0),
			Color(0.95, 0.96, 0.98, 0.72 * u),
		])
	)


func _draw_bg_grid(vp: Vector2) -> void:
	var a: float = clampf(bg_grid_alpha, 0.0, 1.0)
	var ctr := vp * 0.5
	var dir_x := Vector2(cos(bg_grid_tilt), sin(bg_grid_tilt))
	var dir_y := Vector2(-sin(bg_grid_tilt), cos(bg_grid_tilt))
	var step: float = maxf(28.0, bg_grid_cell)
	var ox: float = fposmod(bg_grid_scroll.x, step)
	var oy: float = fposmod(bg_grid_scroll.y, step)
	var c_line := Color(1.0, 1.0, 1.0, 0.095 * a)
	var c_dot := Color(1.0, 1.0, 1.0, 0.28 * a)

	for ix in range(-16, 17):
		var px: float = float(ix) * step - ox
		draw_line(ctr + dir_x * px - dir_y * 920.0, ctr + dir_x * px + dir_y * 920.0, c_line, 1.0, true)
	for iy in range(-12, 13):
		var py: float = float(iy) * step - oy
		draw_line(ctr + dir_y * py - dir_x * 1100.0, ctr + dir_y * py + dir_x * 1100.0, c_line, 1.0, true)
	for ix in range(-14, 15, 2):
		for iy in range(-10, 11, 2):
			var pt := ctr + dir_x * (float(ix) * step - ox) + dir_y * (float(iy) * step - oy)
			if pt.x >= -10.0 and pt.x <= vp.x + 10.0 and pt.y >= -10.0 and pt.y <= vp.y + 10.0:
				draw_circle(pt, 1.8, c_dot)


func _get_aleph_pos(vp: Vector2) -> Vector2:
	var step_bob: float = absf(sin(aleph_progress * PI * 7.0)) * 18.0
	var ax: float = lerpf(vp.x * 0.17, vp.x * 0.08, aleph_progress)
	var ay: float = vp.y * 0.48 - step_bob
	return Vector2(ax, ay)


func _on_aleph_mask_draw() -> void:
	if aleph_alpha <= 0.005:
		return
	var vp: Vector2 = _get_vp_size()
	var a: float = clampf(aleph_alpha, 0.0, 1.0)
	var ap: Vector2 = _get_aleph_pos(vp)
	# Silhouette monumentale pleine hauteur (~720 px), sert de masque pixel-exact pour _aleph_grid !
	MathGlyphEngine.draw_glyph(_aleph_mask, "ℵ", ap, 840, Color(0.055, 0.058, 0.070, 0.96 * a))


func _on_aleph_grid_draw() -> void:
	if aleph_alpha <= 0.005:
		return
	var vp: Vector2 = _get_vp_size()
	var a: float = clampf(aleph_alpha, 0.0, 1.0)
	var ap: Vector2 = _get_aleph_pos(vp)
	var grid_step: float = 22.0
	var half_w: float = 280.0
	var half_h: float = 400.0
	var nx: int = int(floor(half_w / grid_step))
	var ny: int = int(floor(half_h / grid_step))
	var c_line := Color(0.70, 0.74, 0.84, 0.068 * a)
	var c_dot := Color(0.92, 0.94, 1.0, 0.26 * a)
	for ix in range(-nx, nx + 1):
		var px: float = ap.x + float(ix) * grid_step
		_aleph_grid.draw_line(Vector2(px, ap.y - half_h), Vector2(px, ap.y + half_h), c_line, 1.0, true)
	for iy in range(-ny, ny + 1):
		var py: float = ap.y + float(iy) * grid_step
		_aleph_grid.draw_line(Vector2(ap.x - half_w, py), Vector2(ap.x + half_w, py), c_line, 1.0, true)
	for ix in range(-nx, nx + 1):
		var px: float = ap.x + float(ix) * grid_step
		for iy in range(-ny, ny + 1):
			var py: float = ap.y + float(iy) * grid_step
			_aleph_grid.draw_circle(Vector2(px, py), 1.15, c_dot)
