class_name AlgebraRoomsBuilder
extends RefCounted

## Constructeur des 11 Salles Continues V1.3b — Grand Domaine Algèbre (Metroidvania 10 Salles + L'Origine).
## Utilise les 3 déclinaisons LUT atmosphériques (threshold / depths / viaduct), le kit 2.5D Cycles validé,
## des SpawnPoints nommés et des RoomTransitionZone bidirectionnelles 4 directions.

var tileset: TileSet = null
var save_cb: Callable


func setup(shared_tileset: TileSet, save_scene_callable: Callable) -> void:
	tileset = shared_tileset
	save_cb = save_scene_callable


func build_all_rooms() -> void:
	_build_room_origin_core()
	_build_room_alg01_seuil()
	_build_room_alg02_parvis_des_signes()
	_build_room_alg03_puits_des_balances()
	_build_room_alg04_galerie_des_signes()
	_build_room_alg05_fosse_des_facteurs()
	_build_room_alg06_chambre_du_theoreme()
	_build_room_alg07_viaduc_des_termes()
	_build_room_alg08_tribunal_du_pivot()
	_build_room_alg09_antichambre()
	_build_room_alg10_arene_souveraine()


# --- HELPERS ARCHITECTURAUX 2.5D & TRANSVERSAUX ---

func _make_add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _make_tilemap() -> TileMapLayer:
	var tm := TileMapLayer.new()
	tm.name = "RoomTileMap"
	tm.scale = Vector2(0.5, 0.5)
	tm.tile_set = tileset
	tm.z_index = 2
	return tm


func _paint_floor_span(tm: TileMapLayer, x_start: int, x_end: int, floor_row: int, bottom_rows: int = 2) -> void:
	var pattern: Array[int] = [0, 0, 1, 0, 2, 0, 1, 0, 0, 3, 0, 1, 0, 2, 0]
	for x in range(x_start, x_end + 1):
		var variant: int = pattern[absi(x) % pattern.size()]
		tm.set_cell(Vector2i(x, floor_row), 0, Vector2i(variant, 0))
		for dy in range(1, bottom_rows + 1):
			tm.set_cell(Vector2i(x, floor_row + dy), 0, Vector2i(1, 1))


func _paint_slab_platform(tm: TileMapLayer, x_start: int, x_end: int, row: int) -> void:
	if x_start == x_end:
		tm.set_cell(Vector2i(x_start, row), 0, Vector2i(1, 2))
		return
	for x in range(x_start, x_end + 1):
		var col: int = 0 if x == x_start else (2 if x == x_end else (1 if (x % 2 == 0) else 3))
		tm.set_cell(Vector2i(x, row), 0, Vector2i(col, 2))


func _paint_wall_column(tm: TileMapLayer, col_x: int, y_start: int, y_end: int, is_right: bool) -> void:
	for y in range(y_start, y_end + 1):
		var tile := Vector2i(0, 1) if is_right else Vector2i(2, 1)
		if y >= y_start + 3 and y <= y_end - 2:
			tile = Vector2i(1, 3) if is_right else Vector2i(3, 1)
		tm.set_cell(Vector2i(col_x, y), 0, tile)


func _paint_ceiling_span(tm: TileMapLayer, x_start: int, x_end: int, row: int) -> void:
	for x in range(x_start, x_end + 1):
		tm.set_cell(Vector2i(x, row), 0, Vector2i(1, 1))


func _build_surfable_curve(pts: PackedVector2Array, floor_y: float, cname: String = "SurfableCurve") -> Node2D:
	var holder := Node2D.new()
	holder.name = cname
	holder.z_index = 4

	var path := Path2D.new()
	path.name = "CurvePath"
	var curve := Curve2D.new()
	for p in pts:
		curve.add_point(p)
	path.curve = curve
	holder.add_child(path)

	var body := StaticBody2D.new()
	body.name = "CurveBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("surfable_curve", true)
	var poly := CollisionPolygon2D.new()
	poly.name = "CollisionPolygon2D"
	var poly_pts := PackedVector2Array()
	for p in pts:
		poly_pts.append(p)
	poly_pts.append(Vector2(pts[pts.size() - 1].x, floor_y + 12.0))
	poly_pts.append(Vector2(pts[0].x, floor_y + 12.0))
	poly.polygon = poly_pts
	body.add_child(poly)
	holder.add_child(body)

	var fill := Polygon2D.new()
	fill.name = "CurveFill"
	fill.polygon = poly_pts
	fill.color = Color(0.032, 0.042, 0.072, 0.94)
	holder.add_child(fill)

	var line_gold := Line2D.new()
	line_gold.name = "CurveGoldUnder"
	line_gold.points = pts
	line_gold.width = 6.2
	line_gold.default_color = Color(0.86, 0.74, 0.49, 0.34)
	line_gold.position = Vector2(0.0, 3.0)
	line_gold.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line_gold)

	var line := Line2D.new()
	line.name = "CurveChalkLine"
	line.points = pts
	line.width = 4.0
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.5, 1.12))
	wc.add_point(Vector2(1.0, 0.55))
	line.width_curve = wc
	line.default_color = Color(1.10, 1.14, 1.20, 1.0)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	holder.add_child(line)
	return holder


func _add_algebra_parallax(root: Node2D, variant: String = "threshold", far_offset: Vector2 = Vector2.ZERO, bg_scale: Vector2 = Vector2.ONE) -> void:
	var tex_path: String = "res://assets/sprites/bg/bg_algebra_threshold.png"
	if variant == "depths":
		tex_path = "res://assets/sprites/bg/bg_algebra_depths.png"
	elif variant == "viaduct":
		tex_path = "res://assets/sprites/bg/bg_algebra_viaduct.png"

	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var spr_far := Sprite2D.new()
	spr_far.name = "AlgebraFar"
	spr_far.texture = load(tex_path)
	spr_far.centered = false
	spr_far.position = far_offset + Vector2(-80.0, -60.0)
	spr_far.scale = bg_scale
	spr_far.modulate = Color(1.0, 1.0, 1.0, 0.96)
	p_far.add_child(spr_far)
	root.add_child(p_far)


func _add_transition_arch(root: Node2D, side: String, room_width: float, floor_y: float, top_y: float = -6.0, custom_name: String = "") -> void:
	var spr := Sprite2D.new()
	var is_right: bool = (side == "right")
	spr.name = custom_name if not custom_name.is_empty() else ("TransitionArchRight" if is_right else "TransitionArchLeft")
	spr.texture = load("res://assets/sprites/arch/arch_transition_right.png" if is_right else "res://assets/sprites/arch/arch_transition_left.png")
	spr.centered = false
	var span_h: float = maxf(240.0, floor_y - top_y + 12.0)
	var sy: float = clampf(span_h / 960.0, 0.28, 0.92)
	var sx: float = 0.62 if span_h >= 460.0 else 0.42
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(room_width - 384.0 * sx, top_y) if is_right else Vector2(0.0, top_y)
	spr.z_index = 5
	root.add_child(spr)


func _add_pillar_25d(root: Node2D, pname: String, x_center: float, top_y: float, floor_y: float, width_scale: float = 0.44, z_ord: int = 1) -> void:
	var spr := Sprite2D.new()
	spr.name = pname
	spr.texture = load("res://assets/sprites/arch/pillar_column_25d.png")
	spr.centered = true
	var span_h: float = maxf(48.0, floor_y - top_y)
	var sy: float = span_h / 489.0
	spr.scale = Vector2(width_scale, sy)
	spr.position = Vector2(x_center, (top_y + floor_y) * 0.5)
	spr.z_index = z_ord
	root.add_child(spr)


func _add_cornice_25d(root: Node2D, cname: String, x_center: float, top_y: float, target_width: float, z_ord: int = 3) -> void:
	var spr := Sprite2D.new()
	spr.name = cname
	spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
	spr.centered = true
	var sx: float = target_width / 369.0
	var sy: float = 0.42
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(x_center, top_y + 16.0)
	spr.z_index = z_ord
	root.add_child(spr)


func _make_ambient_motes(area_size: Vector2, col: Color, count: int = 24) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.name = "AmbientMotes"
	p.position = area_size * 0.5
	p.amount = count
	p.lifetime = 6.5
	p.preprocess = 3.5
	p.texture = load("res://assets/sprites/vfx/particle_spark_gold.png")
	p.z_index = -1
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(area_size.x * 0.48, area_size.y * 0.44, 0.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 22.0
	mat.gravity = Vector3(0.0, -4.0, 0.0)
	mat.initial_velocity_min = 8.0
	mat.initial_velocity_max = 24.0
	mat.scale_min = 0.06
	mat.scale_max = 0.14
	mat.color = col
	p.process_material = mat
	return p


func _make_room_shell(rid: String, rtitle: String, rsize: Vector2, dom: DomainRegistry.DomainId,
		west_wall: bool, east_wall: bool, combat_focus: bool = false,
		boss_room: bool = false, miniboss_room: bool = false, miniboss_id: String = "") -> Node2D:
	var root := Node2D.new()
	root.name = rid
	root.set_script(load("res://world/continuum_room.gd"))
	root.set("room_id", rid)
	root.set("room_title", rtitle)
	root.set("room_size", rsize)
	root.set("domain_id", dom)
	root.set("edge_west_room", "")
	root.set("edge_east_room", "")
	root.set("edge_north_room", "")
	root.set("edge_south_room", "")
	root.set("has_west_wall", west_wall)
	root.set("has_east_wall", east_wall)
	root.set("auto_combat_focus", combat_focus)
	root.set("is_boss_room", boss_room)
	root.set("is_miniboss_room", miniboss_room)
	root.set("miniboss_id", miniboss_id)

	var sp_root := Node2D.new()
	sp_root.name = "SpawnPoints"
	root.add_child(sp_root)

	var tz_root := Node2D.new()
	tz_root.name = "Transitions"
	root.add_child(tz_root)
	return root


func _add_spawn(root: Node2D, spawn_id: String, pos: Vector2) -> void:
	var sp_root: Node = root.get_node("SpawnPoints")
	var m := Marker2D.new()
	m.name = spawn_id
	m.position = pos
	sp_root.add_child(m)


func _add_transition_zone(root: Node2D, zname: String, pos: Vector2, box_size: Vector2,
		target_room: String, target_spawn: String, dir: String,
		req_shortcut: String = "", req_miniboss: String = "", req_boss: String = "") -> void:
	var tz_root: Node = root.get_node("Transitions")
	var tz: Area2D = (load("res://entities/mechanisms/RoomTransitionZone.tscn") as PackedScene).instantiate() as Area2D
	tz.name = zname
	tz.position = pos
	tz.set("exit_id", zname)
	tz.set("target_room_id", target_room)
	tz.set("target_spawn_id", target_spawn)
	tz.set("direction", dir)
	tz.set("required_shortcut_id", req_shortcut)
	tz.set("required_miniboss_id", req_miniboss)
	tz.set("required_boss_id", req_boss)
	var cs: CollisionShape2D = tz.get_node("CollisionShape2D") as CollisionShape2D
	var sh := RectangleShape2D.new()
	sh.size = box_size
	cs.shape = sh
	tz_root.add_child(tz)


func _add_monolith_blocker(root: Node2D, mname: String, center_pos: Vector2, size_px: Vector2, add_east_overhang: bool = false) -> void:
	var monolith := StaticBody2D.new()
	monolith.name = mname
	monolith.position = center_pos
	monolith.collision_layer = 1
	monolith.collision_mask = 0
	monolith.z_index = 5
	monolith.add_to_group("monolith_wall", true)
	monolith.add_to_group("no_wall_jump", true)

	var m_col := CollisionShape2D.new()
	m_col.name = "MainWallShape"
	var m_rect := RectangleShape2D.new()
	m_rect.size = size_px
	m_col.shape = m_rect
	monolith.add_child(m_col)

	if add_east_overhang:
		var lip_col := CollisionShape2D.new()
		lip_col.name = "OverhangAntiWallJump"
		lip_col.position = Vector2(size_px.x * 0.5 + 18.0, -size_px.y * 0.5 + 16.0)
		var lip_rect := RectangleShape2D.new()
		lip_rect.size = Vector2(38.0, 32.0)
		lip_col.shape = lip_rect
		monolith.add_child(lip_col)

	var m_spr := Sprite2D.new()
	m_spr.name = "MonolithSprite"
	m_spr.texture = load("res://assets/sprites/arch/monolith_wall_alg01.png")
	m_spr.position = Vector2(0.0, -4.0)
	m_spr.scale = Vector2(size_px.x / 189.0, size_px.y / 347.0)
	monolith.add_child(m_spr)

	if add_east_overhang:
		var m_lip_spr := Sprite2D.new()
		m_lip_spr.name = "OverhangCornice"
		m_lip_spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
		m_lip_spr.position = Vector2(20.0, -size_px.y * 0.5 + 14.0)
		m_lip_spr.scale = Vector2(0.51, 0.42)
		monolith.add_child(m_lip_spr)
	root.add_child(monolith)


func _configure_balance_pair(root: Node2D, bname: String, pos: Vector2, inverted: bool, lift_h: float, pa: Vector2, pb: Vector2, fulcrum: Vector2) -> Node2D:
	var eq_pair: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_pair.name = bname
	eq_pair.position = pos
	eq_pair.set("inverted_mode", inverted)
	eq_pair.set("lift_height", lift_h)
	eq_pair.set("platform_a_base", pa)
	eq_pair.set("platform_b_base", pb)
	eq_pair.set("fulcrum_base", fulcrum)
	(eq_pair.get_node("PlatformA") as Node2D).position = pa
	(eq_pair.get_node("PlatformB") as Node2D).position = pb
	(eq_pair.get_node("FulcrumArea") as Node2D).position = fulcrum
	root.add_child(eq_pair)
	return eq_pair


# =============================================================================
# 0. OriginCore (1800x900) — Centre (X=5, Y=1)
# =============================================================================

func _build_room_origin_core() -> void:
	var root := _make_room_shell(
		"OriginCore", "L'ORIGINE", Vector2(1800.0, 900.0),
		DomainRegistry.DomainId.ORIGIN, false, true, false, false
	)
	_add_spawn(root, "default", Vector2(900.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 180.0), "Alg01_Seuil", "from_east", "west")

	var p_far := Parallax2D.new()
	p_far.name = "ParallaxOrigin"
	p_far.scroll_scale = Vector2(0.18, 0.10)
	p_far.z_index = -6
	var bg_spr := Sprite2D.new()
	bg_spr.name = "OriginCathedral"
	bg_spr.texture = load("res://assets/sprites/bg/bg_origin_cathedral.png")
	bg_spr.centered = false
	bg_spr.position = Vector2(-60.0, -40.0)
	bg_spr.modulate = Color(1.02, 1.03, 1.06, 0.96)
	p_far.add_child(bg_spr)
	root.add_child(p_far)
	root.add_child(_make_ambient_motes(Vector2(1800.0, 860.0), Color(0.88, 0.92, 1.0, 0.36), 34))

	var mon := Node2D.new()
	mon.name = "OriginMonument"
	mon.position = Vector2(880.0, 412.0)
	mon.z_index = -3
	root.add_child(mon)

	var core_glow := Sprite2D.new()
	core_glow.name = "CoreAwakenedGlow"
	core_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	core_glow.scale = Vector2(2.3, 2.3)
	core_glow.modulate = Color(0.90, 0.78, 0.48, 0.36)
	core_glow.material = _make_add_mat()
	core_glow.visible = false
	mon.add_child(core_glow)

	var sealed_core := Sprite2D.new()
	sealed_core.name = "SealedCore"
	sealed_core.texture = load("res://assets/sprites/bg/bg_origin_sealed_core.png")
	sealed_core.scale = Vector2(0.56, 0.56)
	sealed_core.modulate = Color(0.95, 0.97, 1.0, 0.92)
	mon.add_child(sealed_core)

	for cs in [
		["ConduitWest", Vector2(-90.0, 0.0), Vector2(-248.0, 0.0), Color(0.55, 0.60, 0.72, 0.18)],
		["ConduitEast", Vector2(90.0, 0.0), Vector2(248.0, 0.0), Color(0.43, 0.78, 0.90, 0.14)],
		["ConduitSouth", Vector2(0.0, 90.0), Vector2(0.0, 198.0), Color(0.88, 0.52, 0.42, 0.14)],
		["ConduitNorth", Vector2(0.0, -90.0), Vector2(0.0, -198.0), Color(0.43, 0.84, 0.66, 0.14)],
	]:
		var cl := Line2D.new()
		cl.name = cs[0]
		cl.points = PackedVector2Array([cs[1], cs[2]])
		cl.width = 2.0
		cl.default_color = cs[3]
		cl.antialiased = true
		mon.add_child(cl)

	var sw_glow := Sprite2D.new()
	sw_glow.name = "SealWestGlow"
	sw_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	sw_glow.position = Vector2(-248.0, 0.0)
	sw_glow.scale = Vector2(0.86, 0.86)
	sw_glow.modulate = Color(0.92, 0.80, 0.50, 0.52)
	sw_glow.material = _make_add_mat()
	sw_glow.visible = false
	mon.add_child(sw_glow)

	for sn in [
		["SealWest", "res://assets/sprites/props/prop_seal_west.png", Vector2(-248.0, 0.0), Color(0.54, 0.58, 0.68, 0.52)],
		["SealEast", "res://assets/sprites/props/prop_seal_east.png", Vector2(248.0, 0.0), Color(0.48, 0.62, 0.70, 0.36)],
		["SealSouth", "res://assets/sprites/props/prop_seal_south.png", Vector2(0.0, 198.0), Color(0.68, 0.52, 0.48, 0.34)],
		["SealNorth", "res://assets/sprites/props/prop_seal_north.png", Vector2(0.0, -198.0), Color(0.46, 0.66, 0.58, 0.34)],
	]:
		var s := Sprite2D.new()
		s.name = sn[0]
		s.texture = load(sn[1])
		s.position = sn[2]
		s.scale = Vector2(0.24, 0.24)
		s.modulate = sn[3]
		mon.add_child(s)

	var west_whisper := Sprite2D.new()
	west_whisper.name = "WestHorizonGlow"
	west_whisper.texture = load("res://assets/sprites/vfx/soft_glow.png")
	west_whisper.position = Vector2(40.0, 695.0)
	west_whisper.scale = Vector2(0.95, 1.35)
	west_whisper.modulate = Color(0.90, 0.78, 0.50, 0.24)
	west_whisper.material = _make_add_mat()
	west_whisper.z_index = -1
	root.add_child(west_whisper)

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 12, 2)
	_paint_wall_column(tm, 27, 0, 11, true)
	_paint_wall_column(tm, 28, 0, 11, true)
	_paint_slab_platform(tm, 18, 20, 10)
	_paint_slab_platform(tm, 24, 26, 6)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 768.0)
	_add_pillar_25d(root, "BelvedereStepPillar", 1248.0, 650.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "BelvedereMainPillar", 1632.0, 396.0, 768.0, 0.48, 1)
	_add_cornice_25d(root, "BelvedereCornice", 1632.0, 384.0, 198.0, 3)

	var sup_scene: PackedScene = load("res://entities/mechanisms/SuperpositionPlatform.tscn") as PackedScene
	var sup1: Node2D = sup_scene.instantiate() as Node2D
	sup1.name = "SuperpositionNode1"
	sup1.position = Vector2(1335.0, 540.0)
	sup1.set("required_domain", "ALGEBRA")
	root.add_child(sup1)

	var sup2: Node2D = sup_scene.instantiate() as Node2D
	sup2.name = "SuperpositionNode2"
	sup2.position = Vector2(1485.0, 442.0)
	sup2.set("required_domain", "ALGEBRA")
	root.add_child(sup2)

	var shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	shard.name = "BelvedereShard"
	shard.position = Vector2(1624.0, 324.0)
	shard.set("secret_id", "origin_belvedere")
	root.add_child(shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/OriginCore.tscn")


# =============================================================================
# 1. Alg01_Seuil (1800x800) — Surface (X=4, Y=1) · Vraie Balance à Contrepoids 5A
# =============================================================================

func _build_room_alg01_seuil() -> void:
	var root := _make_room_shell(
		"Alg01_Seuil", "SEUIL D'ALGÈBRE", Vector2(1800.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 694.0))
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 616.0), Vector2(40.0, 176.0), "OriginCore", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg02_ParvisDesSignes", "from_east", "west")

	_add_algebra_parallax(root, "threshold")
	root.add_child(_make_ambient_motes(Vector2(1800.0, 780.0), Color(0.90, 0.78, 0.50, 0.34), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 11, 2) # floor top y = 704
	_paint_slab_platform(tm, 3, 4, 9)   # West return step 1 (y=576)
	_paint_slab_platform(tm, 1, 2, 7)   # West return step 2 (y=448 -> easy over monolith top y=416)
	_paint_slab_platform(tm, 21, 24, 6) # High scenic cornice East
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 704.0)
	_add_transition_arch(root, "right", 1800.0, 704.0)
	_add_pillar_25d(root, "FulcrumPedestal25D", 790.0, 608.0, 704.0, 0.34, 1)
	_add_pillar_25d(root, "WestReturnPillar", 256.0, 584.0, 704.0, 0.30, 1)
	_add_cornice_25d(root, "EastCornice25D", 1472.0, 384.0, 260.0, 3)

	# Mur monolithique NON-CONTOURNABLE (y=416..704, h=288 px + rebord anti-wall-jump Est)
	_add_monolith_blocker(root, "MonolithWallAlg01", Vector2(400.0, 560.0), Vector2(140.0, 288.0), true)

	# Grande parabole surfable à l'entrée Est (x=1140..1520)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(1140.0, 1520.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 704.0 - 66.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableParabola5A"))

	# Vraie balance à contrepoids (A descend +56, B monte -56 -> surface B à 519, soit 103 px sous y=416)
	_configure_balance_pair(root, "EqualityBalance5A", Vector2(790.0, 588.0), false, 56.0,
		Vector2(142.0, 0.0), Vector2(-142.0, 0.0), Vector2(0.0, 34.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg01_Seuil.tscn")


# =============================================================================
# 2. Alg02_ParvisDesSignes (2000x840) — Surface (X=3, Y=1) · Combat Asymétrique 7/10
# =============================================================================

func _build_room_alg02_parvis_des_signes() -> void:
	var root := _make_room_shell(
		"Alg02_ParvisDesSignes", "PARVIS DES SIGNES", Vector2(2000.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false
	)
	_add_spawn(root, "default", Vector2(1840.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1840.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 694.0))
	_add_transition_zone(root, "ExitEast", Vector2(1980.0, 616.0), Vector2(40.0, 176.0), "Alg01_Seuil", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_east_mid", "west")

	_add_algebra_parallax(root, "threshold", Vector2(-40.0, 0.0))
	root.add_child(_make_ambient_motes(Vector2(2000.0, 820.0), Color(0.90, 0.78, 0.50, 0.30), 30))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 31, 11, 2) # y = 704
	_paint_slab_platform(tm, 4, 7, 9)   # y = 576 (128 px step)
	_paint_slab_platform(tm, 12, 17, 7) # y = 448 (128 px step)
	_paint_slab_platform(tm, 23, 26, 9) # y = 576
	root.add_child(tm)

	_add_transition_arch(root, "left", 2000.0, 704.0)
	_add_transition_arch(root, "right", 2000.0, 704.0)
	_add_pillar_25d(root, "ParvisPillarWest", 384.0, 586.0, 704.0, 0.36, 1)
	_add_pillar_25d(root, "ParvisPillarEast", 1600.0, 586.0, 704.0, 0.36, 1)
	_add_cornice_25d(root, "ParvisUpperCornice", 960.0, 448.0, 386.0, 3)

	var pts := PackedVector2Array()
	for i in range(41):
		var u: float = float(i) / 40.0
		var x: float = lerpf(560.0, 1440.0, u)
		var env: float = sin(u * PI)
		var wave: float = 52.0 * env + 26.0 * sin(u * TAU * 1.5) * env
		pts.append(Vector2(x, 704.0 - maxf(0.0, wave)))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableSineCurve"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mob_plus_scene: PackedScene = load("res://entities/mobs/MobPlus.tscn") as PackedScene
	var mob_minus_scene: PackedScene = load("res://entities/mobs/MobMinus.tscn") as PackedScene

	var mp1: Node2D = mob_plus_scene.instantiate() as Node2D
	mp1.name = "MobPlusEast"
	mp1.position = Vector2(1320.0, 648.0)
	entities.add_child(mp1)

	var mp2: Node2D = mob_plus_scene.instantiate() as Node2D
	mp2.name = "MobPlusWest"
	mp2.position = Vector2(680.0, 648.0)
	entities.add_child(mp2)

	var mm1: Node2D = mob_minus_scene.instantiate() as Node2D
	mm1.name = "MobMinusRanged"
	mm1.position = Vector2(1000.0, 495.0)
	entities.add_child(mm1)

	save_cb.call(root, "res://world/rooms/Alg02_ParvisDesSignes.tscn")


# =============================================================================
# 3. Alg03_PuitsDesBalances (1600x1440) — Puits Vertical Central (X=2, Y=0..2)
#    Sanctuaire 0 #1 · 5 Sorties (Est-Mid, Ouest-Haut, Ouest-Bas, Est-Haut Secret, Ouest-Mid Raccourci)
# =============================================================================

func _build_room_alg03_puits_des_balances() -> void:
	var root := _make_room_shell(
		"Alg03_PuitsDesBalances", "PUITS DES BALANCES", Vector2(1600.0, 1440.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(960.0, 758.0))
	_add_spawn(root, "from_east_mid", Vector2(1450.0, 758.0))
	_add_spawn(root, "from_west_top", Vector2(150.0, 246.0))
	_add_spawn(root, "from_west_bot", Vector2(150.0, 1334.0))
	_add_spawn(root, "from_east_top", Vector2(1450.0, 246.0))
	_add_spawn(root, "from_west_mid", Vector2(260.0, 758.0))

	_add_transition_zone(root, "ExitEastMid", Vector2(1580.0, 680.0), Vector2(40.0, 176.0), "Alg02_ParvisDesSignes", "from_west", "east")
	_add_transition_zone(root, "ExitWestTop", Vector2(20.0, 168.0), Vector2(40.0, 176.0), "Alg04_GalerieDesSignes", "from_east", "west")
	_add_transition_zone(root, "ExitWestBot", Vector2(20.0, 1256.0), Vector2(40.0, 176.0), "Alg05_FosseDesFacteurs", "from_east", "west")
	_add_transition_zone(root, "ExitEastTop", Vector2(1580.0, 168.0), Vector2(40.0, 176.0), "Alg06_ChambreDuTheoreme", "from_west", "east")
	_add_transition_zone(root, "ExitWestMid", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg07_ViaducDesTermes", "from_east_mid", "west", "shortcut_alg07_alg03")

	_add_algebra_parallax(root, "depths", Vector2(-60.0, -40.0), Vector2(1.0, 1.60))
	root.add_child(_make_ambient_motes(Vector2(1600.0, 1400.0), Color(0.84, 0.90, 1.0, 0.34), 42))

	var tm := _make_tilemap()
	# Plafond & sol du puits
	_paint_ceiling_span(tm, 0, 24, 0)
	_paint_floor_span(tm, 0, 24, 21, 2) # Bottom stratum floor y = 1344

	# Murs latéraux pleins entre les ouvertures (zéro moignon flottant !)
	_paint_wall_column(tm, 0, 5, 8, false)   # Entre West-Top et West-Mid
	_paint_wall_column(tm, 0, 13, 17, false) # Entre West-Mid et West-Bot
	_paint_wall_column(tm, 24, 5, 8, true)   # Entre East-Top et East-Mid
	_paint_wall_column(tm, 24, 13, 20, true) # Sous East-Mid

	# Strate Milieu (row 12 = y=768) : Sanctuaire central + couloir Raccourci Ouest-Milieu
	_paint_slab_platform(tm, 0, 5, 12)   # Couloir raccourci Alg07
	_paint_slab_platform(tm, 9, 24, 12)  # Grand parvis du Sanctuaire 0 #1 + Entrée Est-Mid (trou col 6..8 pour descendre !)

	# Cascade Bas -> Milieu (chaque marche <= 128 px = confort >= 30 px !)
	_paint_slab_platform(tm, 16, 20, 19) # y = 1216
	_paint_slab_platform(tm, 8, 12, 17)  # y = 1088
	_paint_slab_platform(tm, 15, 19, 15) # y = 960
	_paint_slab_platform(tm, 5, 11, 14)   # y = 896 (élargi +3 col vers l'Est pour escalade fluide sans dash)

	# Cascade Milieu -> Haut (row 12 y=768 -> row 4 y=256)
	_paint_slab_platform(tm, 4, 7, 10)   # y = 640
	_paint_slab_platform(tm, 11, 15, 8)  # y = 512
	_paint_slab_platform(tm, 4, 8, 6)    # y = 384
	_paint_slab_platform(tm, 0, 6, 4)    # Strate Haute Ouest -> Alg04 (y = 256)

	# Accès Est-Haut vers Alcôve Secrète Alg06 (wall-jump / dash précis depuis row 8 / row 6)
	_paint_slab_platform(tm, 16, 18, 6)  # y = 384 (relais d'adresse)
	_paint_slab_platform(tm, 20, 24, 4)  # Strate Haute Est -> Alg06 Secret (y = 256)
	root.add_child(tm)

	# Kit 2.5D Cycles : arches aux ouvertures + grands piliers du puits
	_add_transition_arch(root, "right", 1600.0, 768.0, 440.0, "ArchEastMid")
	_add_transition_arch(root, "left", 1600.0, 256.0, 40.0, "ArchWestTop")
	_add_transition_arch(root, "right", 1600.0, 256.0, 40.0, "ArchEastTop")
	_add_transition_arch(root, "left", 1600.0, 768.0, 440.0, "ArchWestMidShortcut")
	_add_transition_arch(root, "left", 1600.0, 1344.0, 980.0, "ArchWestBot")
	_add_pillar_25d(root, "ShaftColLeft", 480.0, 64.0, 1344.0, 0.36, -1)
	_add_pillar_25d(root, "ShaftColRight", 1120.0, 64.0, 1344.0, 0.36, -1)
	_add_cornice_25d(root, "SanctuaryCornice", 1056.0, 768.0, 520.0, 3)

	# Courbe surfable au fond du puits pour lancer l'ascension vers la Fosse ou remonter
	var pts := PackedVector2Array()
	for i in range(29):
		var u: float = float(i) / 28.0
		var x: float = lerpf(420.0, 1080.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 1344.0 - 58.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 1344.0, "ShaftBottomParabola"))

	# Sanctuaire 0 #1 au palier central (Checkpoint 1 + soin 5 PV)
	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZeroShaft"
	sanctuary.position = Vector2(960.0, 718.0)
	root.add_child(sanctuary)

	# Barrière dorée du Raccourci Alg07 ↔ Alg03 (visible dès la 1ère visite, s'ouvre depuis Alg07 !)
	var sc_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	sc_bar.name = "ShortcutBarrierAlg07"
	sc_bar.position = Vector2(180.0, 640.0)
	sc_bar.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(sc_bar)

	# Balance à contrepoids scénique et utile dans la nef basse Ouest (aucun chevauchement avec les dalles)
	_configure_balance_pair(root, "ShaftBalanceMid", Vector2(460.0, 1170.0), false, 60.0,
		Vector2(140.0, 0.0), Vector2(-140.0, 0.0), Vector2(0.0, 26.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg03_PuitsDesBalances.tscn")


# =============================================================================
# 4. Alg04_GalerieDesSignes (1920x840) — Branche Haute (X=1, Y=0)
#    Énigme Systémique 5C NON-CONTOURNABLE en 2 Temps : Inverseur de Flux '−' + Balance Inversée a = −b
# =============================================================================

func _build_room_alg04_galerie_des_signes() -> void:
	var root := _make_room_shell(
		"Alg04_GalerieDesSignes", "GALERIE DES SIGNES", Vector2(1920.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1760.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1760.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 438.0))
	_add_transition_zone(root, "ExitEast", Vector2(1900.0, 616.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_top", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 360.0), Vector2(40.0, 176.0), "Alg07_ViaducDesTermes", "from_east_top", "west")

	_add_algebra_parallax(root, "viaduct", Vector2(-30.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1920.0, 820.0), Color(0.92, 0.80, 0.52, 0.34), 30))

	var tm := _make_tilemap()
	# Plancher sûr anti-softlock (row 11 = y=704) + fin plafond continu (row 0 = y=0..64, zéro bloc massif pendant)
	_paint_floor_span(tm, 0, 29, 11, 2)
	_paint_ceiling_span(tm, 0, 29, 0)

	# Escaliers confortables côté Est vers la galerie de l'Inverseur (row 9 = y=576)
	_paint_slab_platform(tm, 24, 27, 9) # y=576
	# Goulot de l'Inverseur : bord Ouest ouvert dessous (anti-softlock), pilier-mur plein col 19..20 (bloque tout passage bas Est->Ouest)
	_paint_slab_platform(tm, 17, 18, 9)
	_paint_floor_span(tm, 19, 20, 9, 2) # x=1216..1344, y=576..704 -> zéro contournement par le bas !
	_paint_slab_platform(tm, 21, 23, 9)
	# Plateforme de l'Émetteur calme '−' (permet d'absorber '−' sur place si le héros arrive avec NONE)
	_paint_slab_platform(tm, 25, 28, 7) # y=448

	# Sortie Haute Ouest (row 7 = y=448, col 0..5 -> x=0..384)
	_paint_slab_platform(tm, 0, 5, 7)
	# Mur plein sous la sortie Ouest (col 0, row 8..10) + Monolithe anti-wall-jump à x=416 (impossible de contourner par le bas !)
	_paint_wall_column(tm, 0, 8, 10, false)
	root.add_child(tm)

	_add_monolith_blocker(root, "MonolithWestGateAlg04", Vector2(416.0, 576.0), Vector2(96.0, 256.0), true)

	_add_transition_arch(root, "right", 1920.0, 704.0)
	_add_transition_arch(root, "left", 1920.0, 448.0, 40.0, "ArchWestUpper")
	_add_pillar_25d(root, "GalerieFulcrumPillar", 770.0, 560.0, 704.0, 0.38, 1)
	_add_pillar_25d(root, "GalerieInverterPillar", 1160.0, 576.0, 704.0, 0.36, 1)
	_add_pillar_25d(root, "GalerieArchPillarWest", 1100.0, 64.0, 576.0, 0.34, -1)
	_add_pillar_25d(root, "GalerieArchPillarEast", 1510.0, 64.0, 576.0, 0.34, -1)
	_add_cornice_25d(root, "GalerieArchSoffit", 1304.0, 144.0, 448.0, 3)
	_add_cornice_25d(root, "GalerieWestCornice", 192.0, 448.0, 384.0, 3)

	# TEMPS 1 (5C) : Inverseur de Flux '−' (rideau complet jusqu'au plafond dans le couloir x=1160..1460)
	var flux: Node2D = (load("res://entities/mechanisms/FluxInverter.tscn") as PackedScene).instantiate() as Node2D
	flux.name = "FluxInverter5C"
	flux.position = Vector2(1152.0, 520.0)
	flux.set("push_dir_x", 1.0)
	flux.set("push_force", 1120.0)
	flux.set("field_length", 310.0)
	flux.set("field_height", 540.0)
	root.add_child(flux)

	# Émetteur calme '−' pour garantir l'absorption de '−' (ZÉRO softlock !)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "CalmMinusEmitterAlg04"
	emitter.position = Vector2(1720.0, 448.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.4)
	emitter.set("projectile_speed", 250.0)
	root.add_child(emitter)

	# TEMPS 2 (5C) : Balance inversée a = −b (Impulsion '−' sur le fulcre -> a = +b, pont aligné à y=464 vers sortie y=448 !)
	_configure_balance_pair(root, "InvertedBridge5C", Vector2(770.0, 560.0), true, 96.0,
		Vector2(-190.0, 0.0), Vector2(190.0, 0.0), Vector2(0.0, 14.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg04_GalerieDesSignes.tscn")


# =============================================================================
# 5. Alg05_FosseDesFacteurs (2000x880) — Branche Basse (X=1, Y=2) · Introduction 2x
# =============================================================================

func _build_room_alg05_fosse_des_facteurs() -> void:
	var root := _make_room_shell(
		"Alg05_FosseDesFacteurs", "FOSSE DES FACTEURS", Vector2(2000.0, 880.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false
	)
	_add_spawn(root, "default", Vector2(1840.0, 758.0))
	_add_spawn(root, "from_east", Vector2(1840.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitEast", Vector2(1980.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_bot", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg08_TribunalDuPivot", "from_east", "west")

	_add_algebra_parallax(root, "depths", Vector2(-40.0, -10.0))
	root.add_child(_make_ambient_motes(Vector2(2000.0, 840.0), Color(0.84, 0.90, 1.0, 0.30), 32))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 31, 12, 2) # floor y = 768
	_paint_slab_platform(tm, 3, 7, 10)  # y = 640
	_paint_slab_platform(tm, 13, 17, 8) # y = 512
	_paint_slab_platform(tm, 23, 27, 10) # y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 2000.0, 768.0)
	_add_transition_arch(root, "right", 2000.0, 768.0)
	_add_pillar_25d(root, "FossePillarWest", 352.0, 648.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "FossePillarEast", 1632.0, 648.0, 768.0, 0.36, 1)
	_add_cornice_25d(root, "FosseMidCornice", 992.0, 512.0, 324.0, 3)

	var pts := PackedVector2Array()
	for i in range(37):
		var u: float = float(i) / 36.0
		var x: float = lerpf(580.0, 1420.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 768.0 - 72.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 768.0, "FosseSpeedParabola"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var m2x: Node2D = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as Node2D
	m2x.name = "MobMultiplier2xCenter"
	m2x.position = Vector2(960.0, 690.0)
	entities.add_child(m2x)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusFosse"
	mm.position = Vector2(1380.0, 540.0)
	entities.add_child(mm)

	var mp: Node2D = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as Node2D
	mp.name = "MobPlusFosse"
	mp.position = Vector2(540.0, 710.0)
	entities.add_child(mp)

	save_cb.call(root, "res://world/rooms/Alg05_FosseDesFacteurs.tscn")


# =============================================================================
# 6. Alg06_ChambreDuTheoreme (1600x900) — Alcôve Secrète (X=3, Y=0) · Stèle 3e Charge
# =============================================================================

func _build_room_alg06_chambre_du_theoreme() -> void:
	var root := _make_room_shell(
		"Alg06_ChambreDuTheoreme", "CHAMBRE DU THÉORÈME", Vector2(1600.0, 900.0),
		DomainRegistry.DomainId.ALGEBRA, false, true, false, false
	)
	_add_spawn(root, "default", Vector2(140.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_east_top", "west")

	_add_algebra_parallax(root, "depths", Vector2(-20.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1600.0, 860.0), Color(0.94, 0.82, 0.52, 0.42), 36))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 24, 12, 2) # y = 768
	_paint_wall_column(tm, 24, 0, 11, true)
	# Parcours de maîtrise (surf -> pogo sur projectiles '−' -> balance inversée -> autel du Théorème)
	_paint_slab_platform(tm, 4, 6, 10)   # y = 640
	_paint_slab_platform(tm, 8, 10, 8)   # y = 512
	_paint_slab_platform(tm, 18, 23, 6)  # Sanctuaire du Théorème (y = 384)
	# Relais de retour / maîtrise alternative (dégagé sous la balance)
	_paint_slab_platform(tm, 14, 16, 10) # y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 1600.0, 768.0)
	_add_pillar_25d(root, "TheoremeAltarPillarL", 1184.0, 396.0, 768.0, 0.40, 1)
	_add_pillar_25d(root, "TheoremeAltarPillarR", 1472.0, 396.0, 768.0, 0.40, 1)
	_add_cornice_25d(root, "TheoremeAltarCornice", 1344.0, 384.0, 386.0, 3)

	var pts := PackedVector2Array()
	for i in range(25):
		var u: float = float(i) / 24.0
		var x: float = lerpf(200.0, 560.0, u)
		pts.append(Vector2(x, 768.0 - 74.0 * sin(u * PI)))
	root.add_child(_build_surfable_curve(pts, 768.0, "TheoremeLaunchCurve"))

	# Émetteur '−' pour pogo aérien & absorption '−' (posé proprement sur le relais y=640)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "TheoremePogoEmitter"
	emitter.position = Vector2(1024.0, 640.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.2)
	emitter.set("projectile_speed", 240.0)
	root.add_child(emitter)

	# Balance inversée aérienne reliant la plateforme centrale au dais du Théorème (zéro chevauchement !)
	_configure_balance_pair(root, "TheoremeInvertedBalance", Vector2(855.0, 492.0), true, 78.0,
		Vector2(-145.0, 0.0), Vector2(145.0, 0.0), Vector2(0.0, 16.0))

	# Stèle du Théorème d'Équilibre (récompense permanente : max_impulse_charges = 3 !)
	var stele: Node2D = (load("res://entities/mechanisms/TheoremStele.tscn") as PackedScene).instantiate() as Node2D
	stele.name = "TheoremStele"
	stele.position = Vector2(1344.0, 384.0)
	stele.set("secret_id", "theorem_equilibrium_alg06")
	stele.set("notebook_entry_id", "secret_theorem_charges")
	root.add_child(stele)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg06_ChambreDuTheoreme.tscn")


# =============================================================================
# 7. Alg07_ViaducDesTermes (2400x900) — Viaduc Ouest (X=0, Y=0..1)
#    Grande traversée + Escouade mixte (+ / − / 2x) + Pivot-Raccourci vers Alg03 !
# =============================================================================

func _build_room_alg07_viaduc_des_termes() -> void:
	var root := _make_room_shell(
		"Alg07_ViaducDesTermes", "VIADUC DES TERMES", Vector2(2400.0, 900.0),
		DomainRegistry.DomainId.ALGEBRA, true, false, true, false
	)
	_add_spawn(root, "default", Vector2(2240.0, 374.0))
	_add_spawn(root, "from_east_top", Vector2(2240.0, 374.0))
	_add_spawn(root, "from_east_mid", Vector2(2040.0, 758.0))
	_add_spawn(root, "from_south", Vector2(512.0, 758.0))

	_add_transition_zone(root, "ExitEastTop", Vector2(2380.0, 296.0), Vector2(40.0, 176.0), "Alg04_GalerieDesSignes", "from_west", "east")
	_add_transition_zone(root, "ExitEastMid", Vector2(2380.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_mid", "east", "shortcut_alg07_alg03")
	_add_transition_zone(root, "ExitSouth", Vector2(256.0, 884.0), Vector2(240.0, 32.0), "Alg08_TribunalDuPivot", "from_north", "south")

	_add_algebra_parallax(root, "viaduct", Vector2(-60.0, -30.0))
	root.add_child(_make_ambient_motes(Vector2(2400.0, 860.0), Color(0.92, 0.80, 0.52, 0.32), 38))

	var tm := _make_tilemap()
	# Mur Ouest complet du Viaduc
	_paint_wall_column(tm, 0, 0, 13, false)
	# Tablier Supérieur Est (col 29..37, row 6 = y=384) & Travée Centrale (col 8..22, row 7 = y=448)
	_paint_slab_platform(tm, 29, 37, 6)
	_paint_slab_platform(tm, 8, 22, 7)
	# Escalier Ouest vers la descente Sud (Alg08) — trou Sud ouvert col 2..6 !
	_paint_slab_platform(tm, 1, 3, 9)  # y=576
	_paint_slab_platform(tm, 5, 7, 11) # y=704
	# Galerie Inférieure du Raccourci (col 8..37, row 12 = y=768)
	_paint_floor_span(tm, 7, 37, 12, 2)
	# Mur séparant Est-Haut et Est-Mid (col 37, row 7..8)
	_paint_wall_column(tm, 37, 7, 8, true)
	root.add_child(tm)

	_add_transition_arch(root, "right", 2400.0, 384.0, 36.0, "ArchEastTop")
	_add_transition_arch(root, "right", 2400.0, 768.0, 440.0, "ArchEastMidShortcut")
	_add_pillar_25d(root, "ViaductPier1", 640.0, 456.0, 768.0, 0.42, 1)
	_add_pillar_25d(root, "ViaductPier2", 1280.0, 456.0, 768.0, 0.42, 1)
	_add_pillar_25d(root, "ViaductPier3", 1984.0, 396.0, 768.0, 0.42, 1)
	_add_cornice_25d(root, "ViaductCenterCornice", 992.0, 448.0, 960.0, 3)

	# Grande arche surfable sur la travée centrale du Viaduc
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(640.0, 1340.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 448.0 - 64.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 448.0, "ViaductSurfArch"))

	# Balance à contrepoids reliant Est-Haut (col 29) à la travée centrale (col 22)
	_configure_balance_pair(root, "ViaductBalancePair", Vector2(1660.0, 430.0), false, 60.0,
		Vector2(150.0, 0.0), Vector2(-150.0, 0.0), Vector2(0.0, 28.0))

	# Pivot-Raccourci '=' et Barrière associée dans la galerie basse Est -> déverrouille Alg07 ↔ Alg03 !
	var pivot: Node2D = (load("res://entities/mechanisms/ShortcutPivot.tscn") as PackedScene).instantiate() as Node2D
	pivot.name = "ShortcutPivotAlg07"
	pivot.position = Vector2(2040.0, 718.0)
	pivot.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(pivot)

	var sc_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	sc_bar.name = "ShortcutBarrierViaduct"
	sc_bar.position = Vector2(2240.0, 640.0)
	sc_bar.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(sc_bar)

	# Escouade mixte (+ blindé, − lévitant, 2x Multiplicateur)
	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mp: Node2D = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as Node2D
	mp.name = "MobPlusViaduct"
	mp.position = Vector2(1260.0, 390.0)
	entities.add_child(mp)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusViaduct"
	mm.position = Vector2(960.0, 290.0)
	entities.add_child(mm)

	var m2x: Node2D = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as Node2D
	m2x.name = "Mob2xViaductLower"
	m2x.position = Vector2(1460.0, 690.0)
	entities.add_child(m2x)

	save_cb.call(root, "res://world/rooms/Alg07_ViaducDesTermes.tscn")


# =============================================================================
# 8. Alg08_TribunalDuPivot (1800x840) — Tribunal (X=0, Y=2) · Mini-Boss Le Binôme
# =============================================================================

func _build_room_alg08_tribunal_du_pivot() -> void:
	var root := _make_room_shell(
		"Alg08_TribunalDuPivot", "TRIBUNAL DU PIVOT", Vector2(1800.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false, true, "binomial"
	)
	_add_spawn(root, "default", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_north", Vector2(256.0, 140.0))
	_add_spawn(root, "from_west", Vector2(180.0, 694.0))

	_add_transition_zone(root, "ExitNorth", Vector2(256.0, 28.0), Vector2(240.0, 56.0), "Alg07_ViaducDesTermes", "from_south", "north")
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 616.0), Vector2(40.0, 176.0), "Alg05_FosseDesFacteurs", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg09_Antichambre", "from_east", "west", "", "binomial")

	_add_algebra_parallax(root, "viaduct", Vector2(-30.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1800.0, 820.0), Color(0.92, 0.80, 0.52, 0.34), 32))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 11, 2) # floor y = 704
	# Remontée Nord-Ouest plaquée à gauche (laisse le haut-gauche HUD 100% sombre en arène centrale !)
	_paint_slab_platform(tm, 1, 3, 9)   # y = 576
	_paint_slab_platform(tm, 4, 5, 7)   # y = 448 (réception sûre sous from_north x=256)
	_paint_slab_platform(tm, 1, 3, 5)   # y = 320
	_paint_slab_platform(tm, 1, 2, 3)   # y = 192 -> saut direct dans ExitNorth (256, 28) !
	# Deux perchoirs de duel autour du Tribunal central
	_paint_slab_platform(tm, 9, 11, 8)  # y = 512
	_paint_slab_platform(tm, 17, 19, 8) # y = 512
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 704.0)
	_add_transition_arch(root, "right", 1800.0, 704.0)
	_add_pillar_25d(root, "TribunalColL", 640.0, 80.0, 704.0, 0.38, -1)
	_add_pillar_25d(root, "TribunalColR", 1160.0, 80.0, 704.0, 0.38, -1)

	var pts := PackedVector2Array()
	for i in range(29):
		var u: float = float(i) / 28.0
		var x: float = lerpf(680.0, 1120.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 704.0 - 48.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 704.0, "TribunalCenterArc"))

	# Barrière Ouest verrouillée tant que Le Binôme n'est pas vaincu
	var mb_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	mb_bar.name = "WestMinibossBarrier"
	mb_bar.position = Vector2(96.0, 576.0)
	mb_bar.set("miniboss_id", "binomial")
	root.add_child(mb_bar)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mb: Node2D = (load("res://entities/boss/MinibossBinomial.tscn") as PackedScene).instantiate() as Node2D
	mb.name = "MinibossBinomial"
	mb.position = Vector2(900.0, 624.0)
	entities.add_child(mb)

	save_cb.call(root, "res://world/rooms/Alg08_TribunalDuPivot.tscn")


# =============================================================================
# 9. Alg09_Antichambre (1400x760) — Sanctuaire Final (X=-1, Y=2) · Sanctuaire 0 #2
# =============================================================================

func _build_room_alg09_antichambre() -> void:
	var root := _make_room_shell(
		"Alg09_Antichambre", "ANTICHAMBRE DU PIVOT", Vector2(1400.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1240.0, 630.0))
	_add_spawn(root, "from_east", Vector2(1240.0, 630.0))
	_add_spawn(root, "from_west", Vector2(150.0, 630.0))
	_add_transition_zone(root, "ExitEast", Vector2(1380.0, 552.0), Vector2(40.0, 176.0), "Alg08_TribunalDuPivot", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 552.0), Vector2(40.0, 176.0), "Alg10_AreneSouveraine", "from_east", "west")

	_add_algebra_parallax(root, "viaduct", Vector2(-140.0, -40.0))
	root.add_child(_make_ambient_motes(Vector2(1400.0, 740.0), Color(0.94, 0.82, 0.54, 0.44), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 22, 10, 2) # floor y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 1400.0, 640.0)
	_add_transition_arch(root, "right", 1400.0, 640.0)
	_add_pillar_25d(root, "SanctuaryPillarLeft", 420.0, 60.0, 640.0, 0.44, -1)
	_add_pillar_25d(root, "SanctuaryPillarRight", 980.0, 60.0, 640.0, 0.44, -1)

	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZeroFinal"
	sanctuary.position = Vector2(700.0, 590.0)
	root.add_child(sanctuary)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg09_Antichambre.tscn")


# =============================================================================
# 10. Alg10_AreneSouveraine (1800x840) — Arène Finale (X=-2, Y=2)
#     Boss L'Équation Souveraine 3 Phases (center x=900, y=435, floor_y=640) + Balise de Retour 0
# =============================================================================

func _build_room_alg10_arene_souveraine() -> void:
	var root := _make_room_shell(
		"Alg10_AreneSouveraine", "ARÈNE SOUVERAINE", Vector2(1800.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, true, false, true, true
	)
	_add_spawn(root, "default", Vector2(1590.0, 630.0))
	_add_spawn(root, "from_east", Vector2(1590.0, 630.0))
	_add_spawn(root, "from_west", Vector2(240.0, 630.0))
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 552.0), Vector2(40.0, 176.0), "Alg09_Antichambre", "from_west", "east", "", "", "sovereign_equation")

	_add_algebra_parallax(root, "viaduct", Vector2(-60.0, -30.0))
	root.add_child(_make_ambient_motes(Vector2(1800.0, 800.0), Color(0.92, 0.80, 0.50, 0.32), 34))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 10, 3) # floor y = 640 (invariant Boss floor_y = 640 !)
	_paint_wall_column(tm, 0, 0, 12, false)
	# 2 plateformes tactiques + 2 perchoirs hauts symétriques autour de center x=900
	_paint_slab_platform(tm, 4, 7, 7)   # y = 448
	_paint_slab_platform(tm, 21, 24, 7) # y = 448
	_paint_slab_platform(tm, 2, 3, 4)   # y = 256
	_paint_slab_platform(tm, 25, 26, 4) # y = 256
	root.add_child(tm)

	_add_transition_arch(root, "right", 1800.0, 640.0)
	_add_pillar_25d(root, "ArenaPillarLeft", 352.0, 456.0, 640.0, 0.36, 1)
	_add_pillar_25d(root, "ArenaPillarRight", 1448.0, 456.0, 640.0, 0.36, 1)
	_add_cornice_25d(root, "ArenaCorniceLeft", 384.0, 448.0, 260.0, 3)
	_add_cornice_25d(root, "ArenaCorniceRight", 1416.0, 448.0, 260.0, 3)

	# Grande parabole centrale surfable (centrée sur x=900)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(612.0, 1188.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 640.0 - 76.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 640.0, "BossArenaParabola"))

	# Barrière dorée Est verrouillée durant le combat
	var barrier: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	barrier.name = "EastLockBarrier"
	barrier.position = Vector2(1706.0, 512.0)
	barrier.set("boss_id", "sovereign_equation")
	root.add_child(barrier)

	# Balise lumineuse de retour vers OriginCore (éveillée après la victoire !)
	var beacon: Node2D = (load("res://entities/mechanisms/OriginReturnBeacon.tscn") as PackedScene).instantiate() as Node2D
	beacon.name = "OriginReturnBeacon"
	beacon.position = Vector2(210.0, 640.0)
	root.add_child(beacon)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg10_AreneSouveraine.tscn")
