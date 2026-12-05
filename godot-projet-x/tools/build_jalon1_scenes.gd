extends SceneTree

## Générateur natif Godot 4.7 — V1 JALON 1 COMPLET (L'Origine + Domaine Algèbre + Écran Titre + Carnet + WorldRoot).
## Zéro _draw(), zéro fuite ObjectDB/RID (garde stricte scene_file_path.is_empty()),
## WorldEnvironment verrouillé (threshold=1.15, intensity=0.34, bloom=0.08),
## décors volumétriques rendus sur GPU NVIDIA Tesla T4 Colab + props sculptés Blender 5.3.0.

const FONT_MATH_PATH := "res://assets/fonts/STIXTwoMath-Regular.ttf"
const FONT_TEXT_PATH := "res://assets/fonts/STIXTwoText-Regular.ttf"
const FONT_ITALIC_PATH := "res://assets/fonts/STIXTwoText-Italic.ttf"

var _shared_tileset: TileSet = null


func _init() -> void:
	print("=== GODOT 4 JALON 1 SCENE BUILDER (VOIE A · ZERO LEAKS) ===")
	_ensure_dirs()
	_shared_tileset = _build_sculpted_tileset()

	# 1. Mécanismes réutilisables Voie A
	_build_equality_balance_scene()
	_build_sanctuary_zero_scene()
	_build_superposition_platform_scene()
	_build_belvedere_shard_scene()
	_build_minus_emitter_scene()
	_build_arena_lock_barrier_scene()

	# 2. UI V1 : Carnet de Terrain 2x4 + Écran Titre Sculptural
	_build_carnet_overlay_scene()
	_build_title_scene()

	# 3. Les 6 Salles Continues du Jalon 1
	_build_room_origin_core()
	_build_room_alg01_seuil()
	_build_room_alg02_couloir()
	_build_room_alg03_chambre_signes()
	_build_room_alg04_antichambre()
	_build_room_alg05_boss_arena()

	# 4. WorldRoot (Gestionnaire Continu + HUD + Carnet + Pause)
	_build_world_root_scene()

	print("=== ALL 15 JALON 1 SCENES SAVED CLEANLY ===")
	quit(0)


func _ensure_dirs() -> void:
	for d in [
		"res://entities/mechanisms",
		"res://ui",
		"res://world",
		"res://world/rooms",
	]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		if child.scene_file_path.is_empty():
			_set_owner_recursive(child, root)


func _save_scene(root: Node, path: String) -> void:
	_set_owner_recursive(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	assert(err == OK, "Failed to pack scene: " + path)
	var save_err: Error = ResourceSaver.save(packed, path)
	assert(save_err == OK, "Failed to save scene: " + path)
	print("  [SAVED] " + path)
	root.free()


func _make_add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _make_locked_world_env() -> WorldEnvironment:
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.34
	env.glow_strength = 0.72
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 1.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.45)
	env.set_glow_level(2, 0.58)
	env.set_glow_level(3, 0.24)
	env.set_glow_level(4, 0.0)
	world_env.environment = env
	return world_env


func _build_sculpted_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(128, 128)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/sprites/tileset/tileset_obsidian_chalk.png")
	src.texture_region_size = Vector2i(128, 128)
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, 64), Vector2(-64, 64)
	])
	var thin_slab := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, -14), Vector2(-64, -14)
	])

	for row in range(4):
		for col in range(4):
			var coords := Vector2i(col, row)
			src.create_tile(coords)
			var td: TileData = src.get_tile_data(coords, 0)
			if row == 0 or row == 1 or (row == 3 and col == 1):
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)
			elif row == 2:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, thin_slab)
	return ts


func _make_tilemap() -> TileMapLayer:
	var tm := TileMapLayer.new()
	tm.name = "RoomTileMap"
	tm.scale = Vector2(0.5, 0.5)
	tm.tile_set = _shared_tileset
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


func _add_algebra_parallax(root: Node2D, far_offset: Vector2 = Vector2.ZERO, _mid_offset: Vector2 = Vector2.ZERO) -> void:
	# V1.2b: Fond 1B Algèbre relevé au même niveau lisible qu'OriginCore (balance céleste & arches lisibles)
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var spr_far := Sprite2D.new()
	spr_far.name = "AlgebraFar"
	spr_far.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	spr_far.centered = false
	spr_far.position = far_offset + Vector2(-80.0, -60.0)
	spr_far.modulate = Color(1.0, 1.0, 1.0, 0.96)
	p_far.add_child(spr_far)
	root.add_child(p_far)


func _add_transition_arch(root: Node2D, side: String, room_width: float, floor_y: float) -> void:
	# V1.2 Kit 2.5D Blender Cycles : vraie arche pleine hauteur encadrant les couloirs ouverts (ZÉRO moignon flottant !)
	var spr := Sprite2D.new()
	var is_right: bool = (side == "right")
	spr.name = "TransitionArchRight" if is_right else "TransitionArchLeft"
	spr.texture = load("res://assets/sprites/arch/arch_transition_right.png" if is_right else "res://assets/sprites/arch/arch_transition_left.png")
	spr.centered = false
	var sy: float = clampf((floor_y + 12.0) / 960.0, 0.60, 0.86)
	var sx: float = 0.66
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(room_width - 384.0 * sx, -6.0) if is_right else Vector2(0.0, -6.0)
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


# =============================================================================
# 1. MÉCANISMES INTERACTIFS VOIE A (100 % Blender Props HD, zéro _draw())
# =============================================================================

func _build_equality_balance_scene() -> void:
	var root := Node2D.new()
	root.name = "EqualityBalancePair"
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/equality_balance_pair.gd"))

	for lname in ["LinkLineA", "LinkLineB"]:
		var l := Line2D.new()
		l.name = lname
		l.width = 2.6
		l.default_color = Color(0.90, 0.78, 0.50, 0.55)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.antialiased = true
		l.z_index = -1
		root.add_child(l)

	# Fulcre '=' sculptural Blender centré sur son socle
	var fulcrum := Area2D.new()
	fulcrum.name = "FulcrumArea"
	fulcrum.collision_layer = 16
	fulcrum.collision_mask = 0
	fulcrum.set_script(load("res://entities/mechanisms/mechanism_hit_proxy.gd"))
	fulcrum.set("part_id", "fulcrum")
	var fcs := CollisionShape2D.new()
	fcs.name = "CollisionShape2D"
	var fsh := CircleShape2D.new()
	fsh.radius = 52.0
	fcs.shape = fsh
	fcs.position = Vector2(0.0, -24.0)
	fulcrum.add_child(fcs)

	var fglow := Sprite2D.new()
	fglow.name = "SoftGlow"
	fglow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	fglow.position = Vector2(0.0, -26.0)
	fglow.scale = Vector2(0.75, 0.75)
	fglow.modulate = Color(0.90, 0.78, 0.50, 0.34)
	fglow.material = _make_add_mat()
	fulcrum.add_child(fglow)

	var fspr := Sprite2D.new()
	fspr.name = "FulcrumSprite"
	fspr.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
	fspr.position = Vector2(0.0, -14.0)
	fspr.scale = Vector2(0.30, 0.30)
	fulcrum.add_child(fspr)

	var inv_badge := Sprite2D.new()
	inv_badge.name = "InvertSignSprite"
	inv_badge.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	inv_badge.position = Vector2(0.0, -88.0)
	inv_badge.scale = Vector2(0.14, 0.14)
	inv_badge.visible = false
	fulcrum.add_child(inv_badge)
	root.add_child(fulcrum)

	# Plateaux A et B (AnimatableBody2D avec détection pas & frappe)
	for spec in [["PlatformA", "SensorA", "plat_a", Vector2(-235.0, 0.0)], ["PlatformB", "SensorB", "plat_b", Vector2(235.0, 0.0)]]:
		var body := AnimatableBody2D.new()
		body.name = spec[0]
		body.position = spec[3]
		body.collision_layer = 1
		body.collision_mask = 0
		# Synchronisé au pas physique : zéro micro-décrochage de is_on_floor() / SensorA-B quand la balance bouge
		body.sync_to_physics = true

		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := RectangleShape2D.new()
		sh.size = Vector2(182.0, 26.0)
		cs.shape = sh
		cs.one_way_collision = true
		cs.one_way_collision_margin = 16.0
		body.add_child(cs)

		var spr := Sprite2D.new()
		spr.name = "PlatformSprite"
		spr.texture = load("res://assets/sprites/props/prop_balance_platform.png")
		spr.scale = Vector2(0.42, 0.42)
		body.add_child(spr)

		var sens := Area2D.new()
		sens.name = spec[1]
		sens.position = Vector2(0.0, -18.0)
		sens.collision_layer = 16
		sens.collision_mask = 2
		sens.set_script(load("res://entities/mechanisms/mechanism_hit_proxy.gd"))
		sens.set("part_id", spec[2])
		var scs := CollisionShape2D.new()
		scs.name = "CollisionShape2D"
		var ssh := RectangleShape2D.new()
		ssh.size = Vector2(174.0, 26.0)
		scs.shape = ssh
		sens.add_child(scs)
		body.add_child(sens)

		root.add_child(body)

	_save_scene(root, "res://entities/mechanisms/EqualityBalancePair.tscn")


func _build_sanctuary_zero_scene() -> void:
	var root := Area2D.new()
	root.name = "SanctuaryZero"
	root.collision_layer = 16
	root.collision_mask = 2
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/sanctuary_zero.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 74.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.position = Vector2(0.0, -18.0)
	glow.scale = Vector2(1.05, 1.05)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.36)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var aura := Sprite2D.new()
	aura.name = "AuraRing"
	aura.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
	aura.position = Vector2(0.0, -24.0)
	aura.scale = Vector2(0.46, 0.46)
	aura.modulate = Color(0.90, 0.78, 0.50, 0.32)
	aura.material = _make_add_mat()
	root.add_child(aura)

	var spr := Sprite2D.new()
	spr.name = "AltarSprite"
	spr.texture = load("res://assets/sprites/props/prop_sanctuary_zero.png")
	spr.position = Vector2(0.0, -16.0)
	spr.scale = Vector2(0.32, 0.32)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/SanctuaryZero.tscn")


func _build_superposition_platform_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "SuperpositionPlatform"
	root.collision_layer = 1
	root.collision_mask = 0
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/superposition_platform.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(170.0, 26.0)
	cs.shape = sh
	cs.disabled = true
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.88, 0.28)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.32)
	glow.material = _make_add_mat()
	glow.visible = false
	root.add_child(glow)

	var dorm := Sprite2D.new()
	dorm.name = "DormantSprite"
	dorm.texture = load("res://assets/sprites/props/prop_superposition_dormant.png")
	dorm.scale = Vector2(0.40, 0.40)
	dorm.modulate = Color(0.80, 0.85, 0.96, 0.74)
	root.add_child(dorm)

	var act := Sprite2D.new()
	act.name = "ActiveSprite"
	act.texture = load("res://assets/sprites/props/prop_superposition_active.png")
	act.scale = Vector2(0.40, 0.40)
	act.visible = false
	root.add_child(act)

	_save_scene(root, "res://entities/mechanisms/SuperpositionPlatform.tscn")


func _build_belvedere_shard_scene() -> void:
	var root := Area2D.new()
	root.name = "BelvedereShard"
	root.collision_layer = 16
	root.collision_mask = 2
	root.z_index = 8
	root.set_script(load("res://entities/mechanisms/belvedere_shard.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 44.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.78, 0.78)
	glow.modulate = Color(0.92, 0.80, 0.52, 0.44)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "ShardSprite"
	spr.texture = load("res://assets/sprites/props/prop_belvedere_shard.png")
	spr.scale = Vector2(0.24, 0.24)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/BelvedereShard.tscn")


func _build_minus_emitter_scene() -> void:
	var root := Node2D.new()
	root.name = "MinusEmitter"
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/minus_emitter.gd"))

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.position = Vector2(0.0, -52.0)
	glow.scale = Vector2(0.62, 0.62)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.32)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "ObeliskSprite"
	spr.texture = load("res://assets/sprites/props/prop_emitter_minus.png")
	spr.position = Vector2(0.0, -54.0)
	spr.scale = Vector2(0.24, 0.24)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/MinusEmitter.tscn")


func _build_arena_lock_barrier_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "ArenaLockBarrier"
	root.collision_layer = 1
	root.collision_mask = 0
	root.z_index = 10
	root.set_script(load("res://entities/mechanisms/arena_lock_barrier.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(28.0, 260.0)
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.42, 1.45)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.36)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "BarrierSprite"
	spr.texture = load("res://assets/sprites/props/prop_arena_barrier.png")
	spr.scale = Vector2(0.45, 0.52)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/ArenaLockBarrier.tscn")


# =============================================================================
# 2. UI V1 : CARNET DE TERRAIN 2x4 + ÉCRAN TITRE SCULPTURAL VOIE A
# =============================================================================

func _make_controls_card(parent: Node, panel_name: String) -> Control:
	var font_text: Font = load(FONT_TEXT_PATH)
	var modal := Control.new()
	modal.name = panel_name
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.offset_right = 0.0
	modal.offset_bottom = 0.0
	modal.visible = false
	parent.add_child(modal)

	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0
	veil.color = Color(0.020, 0.026, 0.044, 0.92)
	modal.add_child(veil)

	var card := Panel.new()
	card.name = "Card"
	card.position = Vector2(120.0, 86.0)
	card.size = Vector2(1040.0, 548.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.036, 0.046, 0.076, 0.98)
	sb.border_color = DomainRegistry.COLOR_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", sb)
	modal.add_child(card)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(0.0, 26.0)
	title.size = Vector2(1040.0, 34.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "COMMANDES  ·  4 VERBES  (0 ms DE LATENCE)"
	title.add_theme_font_override("font", font_text)
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	card.add_child(title)

	var rule := ColorRect.new()
	rule.position = Vector2(60.0, 72.0)
	rule.size = Vector2(920.0, 1.0)
	rule.color = Color(0.90, 0.78, 0.48, 0.35)
	card.add_child(rule)

	var cols: Array = [
		[
			"PC · CLAVIER + SOURIS",
			"Déplacer / Viser    :  ZQSD / WASD\n"
			+ "Saut / Wall-Jump   :  Espace\n"
			+ "Dash (i-frames)     :  Shift\n\n"
			+ "Attaque & Pogo     :  Clic Gauche\n"
			+ "Parade / Absorb 3A :  Clic Droit\n"
			+ "Impulsion 3C        :  E  /  Pouce Souris\n"
			+ "Construction = 3B  :  F  /  A\n\n"
			+ "Carnet & Carte      :  Tab  /  M\n"
			+ "Pause               :  Échap"
		],
		[
			"PC · 100 % CLAVIER",
			"Déplacer / Viser    :  Flèches / ZQSD\n"
			+ "Saut / Wall-Jump   :  Espace\n"
			+ "Dash (i-frames)     :  L  /  Shift\n\n"
			+ "Attaque & Pogo     :  J  /  X\n"
			+ "Parade / Absorb 3A :  K  /  C\n"
			+ "Impulsion 3C        :  U  /  V  /  E\n"
			+ "Construction = 3B  :  I  /  F\n\n"
			+ "Carnet & Carte      :  Tab  /  M\n"
			+ "Pause               :  Échap"
		],
		[
			"MANETTE",
			"Déplacer / Viser    :  Stick G / Croix\n"
			+ "Saut / Wall-Jump   :  A / Croix\n"
			+ "Dash (i-frames)     :  B / RB\n\n"
			+ "Attaque & Pogo     :  X / Carré\n"
			+ "Parade / Absorb 3A :  LB / L1\n"
			+ "Impulsion 3C        :  Y / Triangle\n"
			+ "Construction = 3B  :  RT / R2\n\n"
			+ "Carnet & Carte      :  Select / View\n"
			+ "Pause               :  Start / Menu"
		],
	]

	for i in range(cols.size()):
		var cx: float = 48.0 + float(i) * 324.0
		var head := Label.new()
		head.position = Vector2(cx, 96.0)
		head.size = Vector2(300.0, 26.0)
		head.text = str(cols[i][0])
		head.add_theme_font_override("font", font_text)
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(head)

		var body := Label.new()
		body.position = Vector2(cx, 134.0)
		body.size = Vector2(304.0, 320.0)
		body.text = str(cols[i][1])
		body.add_theme_font_override("font", font_text)
		body.add_theme_font_size_override("font_size", 13)
		body.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98, 0.92))
		card.add_child(body)

	var btn_close := Button.new()
	btn_close.name = "BtnCloseControls"
	btn_close.position = Vector2(410.0, 476.0)
	btn_close.size = Vector2(220.0, 44.0)
	btn_close.text = "[  Fermer  ·  Échap  ]"
	btn_close.add_theme_font_override("font", font_text)
	btn_close.add_theme_font_size_override("font_size", 15)
	btn_close.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	bsb.border_color = DomainRegistry.COLOR_GOLD
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(3)
	btn_close.add_theme_stylebox_override("normal", bsb)
	btn_close.add_theme_stylebox_override("hover", bsb)
	btn_close.add_theme_stylebox_override("focus", bsb)
	card.add_child(btn_close)

	return modal


func _build_carnet_overlay_scene() -> void:
	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)
	var font_italic: Font = load(FONT_ITALIC_PATH)

	var root := Control.new()
	root.name = "CarnetOverlay"
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_right = 0.0
	root.offset_bottom = 0.0
	root.set_script(load("res://ui/carnet_overlay.gd"))

	# Fond très opaque (0.96) qui masque intégralement le HUD et la barre du boss
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_right = 0.0
	bg.offset_bottom = 0.0
	bg.color = Color(0.022, 0.028, 0.048, 0.96)
	root.add_child(bg)

	# En-tête éditorial épuré
	var header := Control.new()
	header.name = "Header"
	header.position = Vector2(48.0, 20.0)
	header.size = Vector2(1184.0, 52.0)
	root.add_child(header)

	var htitle := Label.new()
	htitle.name = "Title"
	htitle.position = Vector2(0.0, 0.0)
	htitle.size = Vector2(560.0, 36.0)
	htitle.text = "CARNET DE TERRAIN  ·  CONTINUUM"
	htitle.add_theme_font_override("font", font_text)
	htitle.add_theme_font_size_override("font_size", 24)
	htitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	header.add_child(htitle)

	var hprog := Label.new()
	hprog.name = "ProgressLabel"
	hprog.position = Vector2(460.0, 8.0)
	hprog.size = Vector2(520.0, 26.0)
	hprog.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hprog.text = "0 / 7  LOIS OBSERVÉES   ·   0 / 4  SCEAUX"
	hprog.add_theme_font_override("font", font_text)
	hprog.add_theme_font_size_override("font_size", 13)
	hprog.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	header.add_child(hprog)

	var btn_close := Button.new()
	btn_close.name = "BtnCloseCarnet"
	btn_close.position = Vector2(1018.0, 2.0)
	btn_close.size = Vector2(166.0, 34.0)
	btn_close.text = "[  Fermer · Tab  ]"
	btn_close.add_theme_font_override("font", font_text)
	btn_close.add_theme_font_size_override("font_size", 13)
	btn_close.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.08, 0.14, 0.92)
	bsb.border_color = Color(0.90, 0.78, 0.48, 0.55)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(3)
	btn_close.add_theme_stylebox_override("normal", bsb)
	btn_close.add_theme_stylebox_override("hover", bsb)
	header.add_child(btn_close)

	# Bandeau Carte du Continuum (6 salles nommées Ouest -> Est + état des 4 Sceaux)
	var map_band := Panel.new()
	map_band.name = "MapBand"
	map_band.position = Vector2(48.0, 78.0)
	map_band.size = Vector2(1184.0, 112.0)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.036, 0.046, 0.078, 0.95)
	msb.border_color = Color(0.90, 0.78, 0.48, 0.32)
	msb.set_border_width_all(1)
	msb.set_corner_radius_all(4)
	map_band.add_theme_stylebox_override("panel", msb)
	root.add_child(map_band)

	var map_sub := Label.new()
	map_sub.position = Vector2(22.0, 10.0)
	map_sub.size = Vector2(420.0, 20.0)
	map_sub.text = "CARTE DU CONTINUUM  (OUEST · ALGÈBRE  ⟷  L'ORIGINE)"
	map_sub.add_theme_font_override("font", font_text)
	map_sub.add_theme_font_size_override("font_size", 11)
	map_sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.62))
	map_band.add_child(map_sub)

	# Trait fin reliant les 6 salles nommées
	var map_line := Line2D.new()
	map_line.name = "ContinuumSpine"
	map_line.points = PackedVector2Array([Vector2(82.0, 56.0), Vector2(732.0, 56.0)])
	map_line.width = 2.0
	map_line.default_color = Color(0.90, 0.78, 0.48, 0.42)
	map_band.add_child(map_line)

	var map_nodes := Control.new()
	map_nodes.name = "MapNodes"
	map_band.add_child(map_nodes)

	for i in range(NotebookCatalog.MAP_ORDER_WEST_TO_EAST.size()):
		var rid: String = NotebookCatalog.MAP_ORDER_WEST_TO_EAST[i]
		var rmeta: Dictionary = NotebookCatalog.get_room_meta(rid)
		var nx: float = 82.0 + float(i) * 130.0
		var slot := Control.new()
		slot.name = "Node_" + rid
		slot.position = Vector2(nx - 52.0, 32.0)
		slot.size = Vector2(104.0, 68.0)
		map_nodes.add_child(slot)

		var dot := ColorRect.new()
		dot.name = "Dot"
		dot.position = Vector2(45.0, 18.0)
		dot.size = Vector2(14.0, 14.0)
		dot.color = DomainRegistry.COLOR_GOLD
		slot.add_child(dot)

		var diam := Label.new()
		diam.name = "CurrentDiamond"
		diam.position = Vector2(32.0, -4.0)
		diam.size = Vector2(40.0, 24.0)
		diam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diam.text = "◆"
		diam.add_theme_font_override("font", font_math)
		diam.add_theme_font_size_override("font_size", 15)
		diam.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		diam.visible = false
		slot.add_child(diam)

		var rlbl := Label.new()
		rlbl.name = "RoomLabel"
		rlbl.position = Vector2(0.0, 42.0)
		rlbl.size = Vector2(104.0, 22.0)
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.text = str(rmeta["label"])
		rlbl.add_theme_font_override("font", font_text)
		rlbl.add_theme_font_size_override("font_size", 13)
		rlbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		slot.add_child(rlbl)

	# Séparateur vertical & colonne des 4 Sceaux à droite de la carte
	var vsep := ColorRect.new()
	vsep.position = Vector2(818.0, 16.0)
	vsep.size = Vector2(1.0, 80.0)
	vsep.color = Color(0.90, 0.78, 0.48, 0.25)
	map_band.add_child(vsep)

	var seals_title := Label.new()
	seals_title.position = Vector2(842.0, 12.0)
	seals_title.size = Vector2(320.0, 20.0)
	seals_title.text = "4 SCEAUX DU CŒUR D'ORIGINE"
	seals_title.add_theme_font_override("font", font_text)
	seals_title.add_theme_font_size_override("font_size", 11)
	seals_title.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.62))
	map_band.add_child(seals_title)

	var seals_row := Control.new()
	seals_row.name = "SealsRow"
	seals_row.position = Vector2(842.0, 38.0)
	seals_row.size = Vector2(330.0, 64.0)
	map_band.add_child(seals_row)

	var seal_specs: Array = [
		["SealAlg", "◇ = Algèbre", Vector2(0.0, 0.0), DomainRegistry.COLOR_GOLD],
		["SealGeo", "◇ Δ Géométrie", Vector2(162.0, 0.0), Color(0.43, 0.78, 0.90, 0.42)],
		["SealSeq", "◇ Σ Suites", Vector2(0.0, 28.0), Color(0.88, 0.52, 0.42, 0.42)],
		["SealAna", "◇ ∫ Analyse", Vector2(162.0, 28.0), Color(0.43, 0.84, 0.66, 0.42)],
	]
	for ss in seal_specs:
		var sl := Label.new()
		sl.name = ss[0]
		sl.position = ss[2]
		sl.size = Vector2(158.0, 24.0)
		sl.text = ss[1]
		sl.add_theme_font_override("font", font_math)
		sl.add_theme_font_size_override("font_size", 14)
		sl.add_theme_color_override("font_color", ss[3])
		seals_row.add_child(sl)

	# Grille propre 2 rangées (4 cartes en haut + 3 cartes centrées en bas — ZÉRO débordement !)
	var cards_root := Control.new()
	cards_root.name = "CardsContainer"
	cards_root.position = Vector2(48.0, 208.0)
	cards_root.size = Vector2(1184.0, 470.0)
	root.add_child(cards_root)

	var card_w: float = 282.0
	var card_h: float = 216.0
	var gap_x: float = 18.0
	var gap_y: float = 18.0

	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.042, 0.054, 0.088, 0.96)
	card_sb.border_color = Color(0.90, 0.78, 0.48, 0.36)
	card_sb.set_border_width_all(1)
	card_sb.set_corner_radius_all(4)

	for i in range(NotebookCatalog.ENTRIES.size()):
		var entry: Dictionary = NotebookCatalog.ENTRIES[i]
		var row: int = 0 if i < 4 else 1
		var col: int = i if row == 0 else (i - 4)
		var row_offset_x: float = 0.0 if row == 0 else (card_w + gap_x) * 0.5
		var cx: float = row_offset_x + float(col) * (card_w + gap_x)
		var cy: float = float(row) * (card_h + gap_y)

		var card := Panel.new()
		card.name = "Card_" + str(entry["id"])
		card.position = Vector2(cx, cy)
		card.size = Vector2(card_w, card_h)
		card.set_meta("diagram_kind", str(entry["diagram_kind"]))
		card.add_theme_stylebox_override("panel", card_sb)
		cards_root.add_child(card)

		# Cadre sombre du mini-diagramme animé en haut de la carte
		var diag_bg := ColorRect.new()
		diag_bg.position = Vector2(12.0, 12.0)
		diag_bg.size = Vector2(card_w - 24.0, 74.0)
		diag_bg.color = Color(0.022, 0.029, 0.050, 0.95)
		card.add_child(diag_bg)

		var diag := _build_card_mini_diagram(str(entry["diagram_kind"]))
		diag.name = "DiagramRoot"
		diag.position = Vector2(card_w * 0.5 - 24.0, 49.0)
		card.add_child(diag)

		var sym := Label.new()
		sym.name = "SymbolBadge"
		sym.position = Vector2(card_w - 86.0, 18.0)
		sym.size = Vector2(72.0, 32.0)
		sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sym.text = str(entry["symbol"])
		sym.add_theme_font_override("font", font_math)
		sym.add_theme_font_size_override("font_size", 20)
		sym.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(sym)

		var title := Label.new()
		title.name = "TitleLabel"
		title.position = Vector2(14.0, 94.0)
		title.size = Vector2(card_w - 28.0, 26.0)
		title.text = str(entry["title"])
		title.add_theme_font_override("font", font_text)
		title.add_theme_font_size_override("font_size", 16)
		title.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(title)

		var rule := Label.new()
		rule.name = "RuleLabel"
		rule.position = Vector2(14.0, 122.0)
		rule.size = Vector2(card_w - 28.0, 50.0)
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.text = str(entry["intuitive_rule"])
		rule.add_theme_font_override("font", font_text)
		rule.add_theme_font_size_override("font_size", 13)
		rule.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		card.add_child(rule)

		var note := Label.new()
		note.name = "MathNoteLabel"
		note.position = Vector2(14.0, 180.0)
		note.size = Vector2(card_w - 28.0, 24.0)
		note.text = str(entry["math_note"])
		note.add_theme_font_override("font", font_italic)
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", Color(0.84, 0.87, 0.94, 0.72))
		card.add_child(note)

	var footer := Label.new()
	footer.position = Vector2(48.0, 682.0)
	footer.size = Vector2(1184.0, 24.0)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.text = "VOIE LIBRE  ·  L'ALGÈBRE S'OBSERVE PAR L'ACTION   ·   [Tab / M / Échap] REPRENDRE"
	footer.add_theme_font_override("font", font_text)
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.45))
	root.add_child(footer)

	_save_scene(root, "res://ui/CarnetOverlay.tscn")


func _build_card_mini_diagram(kind: String) -> Node2D:
	var d := Node2D.new()
	match kind:
		"balance":
			var fulc := Sprite2D.new()
			fulc.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
			fulc.scale = Vector2(0.11, 0.11)
			d.add_child(fulc)
			for pspec in [["PlatA", -48.0], ["PlatB", 48.0]]:
				var p := Sprite2D.new()
				p.name = pspec[0]
				p.texture = load("res://assets/sprites/props/prop_balance_platform.png")
				p.position = Vector2(pspec[1], 4.0)
				p.scale = Vector2(0.14, 0.14)
				d.add_child(p)
		"invert":
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2(-48.0, 0.0), Vector2(48.0, 0.0)])
			line.width = 2.0
			line.default_color = Color(0.90, 0.78, 0.50, 0.45)
			d.add_child(line)
			var orb := Sprite2D.new()
			orb.name = "Orb"
			orb.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
			orb.scale = Vector2(0.12, 0.12)
			d.add_child(orb)
		"equals":
			var ring := Sprite2D.new()
			ring.name = "Ring"
			ring.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
			ring.scale = Vector2(0.18, 0.18)
			d.add_child(ring)
			var eq := Sprite2D.new()
			eq.texture = load("res://assets/sprites/glyphs/glyph_equals.png")
			eq.scale = Vector2(0.10, 0.10)
			d.add_child(eq)
		"construct":
			var bar := Sprite2D.new()
			bar.name = "Bar"
			bar.texture = load("res://assets/sprites/boss/boss_eq_blade.png")
			bar.position = Vector2(0.0, 10.0)
			bar.scale = Vector2(0.20, 0.22)
			d.add_child(bar)
			var dot := Sprite2D.new()
			dot.name = "BounceDot"
			dot.texture = load("res://assets/sprites/hero/hero_head_diamond.png")
			dot.position = Vector2(0.0, -14.0)
			dot.scale = Vector2(0.048, 0.048)
			d.add_child(dot)
		"bridge":
			var fulc := Sprite2D.new()
			fulc.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
			fulc.scale = Vector2(0.11, 0.11)
			d.add_child(fulc)
			for pspec in [["PlatA", -46.0], ["PlatB", 46.0]]:
				var p := Sprite2D.new()
				p.name = pspec[0]
				p.texture = load("res://assets/sprites/props/prop_balance_platform.png")
				p.position = Vector2(pspec[1], 0.0)
				p.scale = Vector2(0.14, 0.14)
				d.add_child(p)
		"boss":
			var astro := Sprite2D.new()
			astro.name = "Astro"
			astro.texture = load("res://assets/sprites/boss/boss_eq_astrolabe.png")
			astro.scale = Vector2(0.14, 0.14)
			d.add_child(astro)
			var tl := Sprite2D.new()
			tl.name = "TermL"
			tl.texture = load("res://assets/sprites/glyphs/glyph_plus.png")
			tl.position = Vector2(-42.0, 0.0)
			tl.scale = Vector2(0.10, 0.10)
			d.add_child(tl)
			var tr := Sprite2D.new()
			tr.name = "TermR"
			tr.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
			tr.position = Vector2(42.0, 0.0)
			tr.scale = Vector2(0.10, 0.10)
			d.add_child(tr)
		_:
			var seal := Sprite2D.new()
			seal.name = "Seal"
			seal.texture = load("res://assets/sprites/props/prop_seal_west.png")
			seal.scale = Vector2(0.16, 0.16)
			d.add_child(seal)
	return d


func _build_title_scene() -> void:
	var font_text: Font = load(FONT_TEXT_PATH)

	var root := Control.new()
	root.name = "TitleScene"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_right = 0.0
	root.offset_bottom = 0.0
	root.set_script(load("res://ui/title_scene.gd"))

	root.add_child(_make_locked_world_env())

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	# Fond monumental asymétrique 1B passé à la LUT 1C Projet X (1920x1080 -> 1280x720)
	var bg := TextureRect.new()
	bg.name = "TitleBackdrop"
	bg.texture = load("res://assets/sprites/bg/bg_title_monument.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_right = 0.0
	bg.offset_bottom = 0.0
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
	root.add_child(bg)

	# Scène gauche : Héros Voie A posé sur le socle d'obsidienne + particules d'encre organiques montantes
	var stage := Node2D.new()
	stage.name = "HeroStage"
	root.add_child(stage)

	var motes := _make_ambient_motes(Vector2(660.0, 700.0), Color(0.92, 0.84, 0.62, 0.55), 34)
	motes.position = Vector2(340.0, 380.0)
	stage.add_child(motes)

	var ink_motes := GPUParticles2D.new()
	ink_motes.name = "RisingInkMotes"
	ink_motes.position = Vector2(360.0, 560.0)
	ink_motes.amount = 18
	ink_motes.lifetime = 4.6
	ink_motes.preprocess = 2.0
	ink_motes.texture = load("res://assets/sprites/vfx/particle_chalk_shard.png")
	var imat := ParticleProcessMaterial.new()
	imat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	imat.emission_box_extents = Vector3(135.0, 35.0, 0.0)
	imat.direction = Vector3(0.0, -1.0, 0.0)
	imat.spread = 15.0
	imat.gravity = Vector3(0.0, -8.0, 0.0)
	imat.initial_velocity_min = 18.0
	imat.initial_velocity_max = 42.0
	imat.scale_min = 0.05
	imat.scale_max = 0.11
	imat.color = Color(0.92, 0.95, 1.0, 0.42)
	ink_motes.process_material = imat
	stage.add_child(ink_motes)

	var hero_inst: Node2D = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate() as Node2D
	hero_inst.name = "HeroPreview"
	hero_inst.position = Vector2(358.0, 547.0)
	hero_inst.scale = Vector2(1.52, 1.52)
	stage.add_child(hero_inst)

	# Colonne droite sculpturale : PROJET X / ÉVEIL · ALGÈBRE / Menu [ ]
	var right_col := Control.new()
	right_col.name = "RightColumn"
	right_col.position = Vector2(710.0, 148.0)
	right_col.size = Vector2(490.0, 460.0)
	root.add_child(right_col)

	var title := Label.new()
	title.name = "MainTitle"
	title.position = Vector2(0.0, 0.0)
	title.size = Vector2(490.0, 82.0)
	title.text = "PROJET X"
	title.add_theme_font_override("font", font_text)
	title.add_theme_font_size_override("font_size", 68)
	title.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	right_col.add_child(title)

	var subtitle := Label.new()
	subtitle.name = "SubTitle"
	subtitle.position = Vector2(4.0, 84.0)
	subtitle.size = Vector2(490.0, 28.0)
	subtitle.text = "É  V  E  I  L    ·    A  L  G  È  B  R  E"
	subtitle.add_theme_font_override("font", font_text)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	right_col.add_child(subtitle)

	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.position = Vector2(4.0, 130.0)
	divider.size = Vector2(320.0, 1.0)
	divider.color = Color(0.90, 0.78, 0.48, 0.46)
	right_col.add_child(divider)

	var menu := VBoxContainer.new()
	menu.name = "MenuButtons"
	menu.position = Vector2(0.0, 162.0)
	menu.size = Vector2(380.0, 250.0)
	menu.add_theme_constant_override("separation", 12)
	right_col.add_child(menu)

	var empty_sb := StyleBoxEmpty.new()
	var focus_sb := StyleBoxEmpty.new()

	for spec in [
		["BtnContinue", "   Continuer   "],
		["BtnNewGame", "[  Nouvelle Équation  ]"],
		["BtnControls", "   Commandes   "],
		["BtnQuit", "   Quitter   "],
	]:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(360.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", empty_sb)
		b.add_theme_stylebox_override("hover", focus_sb)
		b.add_theme_stylebox_override("focus", focus_sb)
		b.add_theme_stylebox_override("pressed", focus_sb)
		b.add_theme_stylebox_override("disabled", empty_sb)
		menu.add_child(b)

	var ver := Label.new()
	ver.name = "VersionWhisper"
	ver.position = Vector2(714.0, 668.0)
	ver.size = Vector2(530.0, 24.0)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.text = "V1.2 · ÉVEIL ALGÈBRE   ·   VOIE A   ·   [F1] LABORATOIRE D'ARÈNE"
	ver.add_theme_font_override("font", font_text)
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.36))
	root.add_child(ver)

	_make_controls_card(root, "ControlsModal")

	var fade := ColorRect.new()
	fade.name = "FadeRect"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.offset_right = 0.0
	fade.offset_bottom = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0.027, 0.035, 0.059, 0.0)
	root.add_child(fade)

	_save_scene(root, "res://ui/TitleScene.tscn")


# =============================================================================
# 3. LES 6 SALLES CONTINUES DU JALON 1 (Zéro portail, zéro texte tutoriel)
# =============================================================================

func _make_room_shell(rid: String, rtitle: String, rsize: Vector2, dom: DomainRegistry.DomainId,
		west_room: String, east_room: String, west_wall: bool, east_wall: bool,
		combat_focus: bool = false, boss_room: bool = false) -> Node2D:
	var root := Node2D.new()
	root.name = rid
	root.set_script(load("res://world/continuum_room.gd"))
	root.set("room_id", rid)
	root.set("room_title", rtitle)
	root.set("room_size", rsize)
	root.set("domain_id", dom)
	root.set("edge_west_room", west_room)
	root.set("edge_east_room", east_room)
	root.set("has_west_wall", west_wall)
	root.set("has_east_wall", east_wall)
	root.set("auto_combat_focus", combat_focus)
	root.set("is_boss_room", boss_room)
	return root


func _build_room_origin_core() -> void:
	# 0. L'Origine (1800x900) — Carrefour central ouvert, Cœur scellé, 4 Sceaux, Belvédère secret (Superposition)
	var root := _make_room_shell(
		"OriginCore", "L'ORIGINE", Vector2(1800.0, 900.0),
		DomainRegistry.DomainId.ORIGIN, "Alg01_Seuil", "", false, true, false, false
	)

	# Parallaxe cathédrale 1B maître passée à la LUT 1C Projet X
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

	# Monument central : Cœur scellé de L'Équation Totale + 4 Sceaux cardinaux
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

	# 4 Conduits + 4 Sceaux (Ouest Algèbre, Est Géométrie, Bas Suites, Haut Analyse)
	var conduit_specs: Array = [
		["ConduitWest", Vector2(-90.0, 0.0), Vector2(-248.0, 0.0), Color(0.55, 0.60, 0.72, 0.18)],
		["ConduitEast", Vector2(90.0, 0.0), Vector2(248.0, 0.0), Color(0.43, 0.78, 0.90, 0.14)],
		["ConduitSouth", Vector2(0.0, 90.0), Vector2(0.0, 198.0), Color(0.88, 0.52, 0.42, 0.14)],
		["ConduitNorth", Vector2(0.0, -90.0), Vector2(0.0, -198.0), Color(0.43, 0.84, 0.66, 0.14)],
	]
	for cs in conduit_specs:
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

	var seal_nodes: Array = [
		["SealWest", "res://assets/sprites/props/prop_seal_west.png", Vector2(-248.0, 0.0), Color(0.54, 0.58, 0.68, 0.52)],
		["SealEast", "res://assets/sprites/props/prop_seal_east.png", Vector2(248.0, 0.0), Color(0.48, 0.62, 0.70, 0.36)],
		["SealSouth", "res://assets/sprites/props/prop_seal_south.png", Vector2(0.0, 198.0), Color(0.68, 0.52, 0.48, 0.34)],
		["SealNorth", "res://assets/sprites/props/prop_seal_north.png", Vector2(0.0, -198.0), Color(0.46, 0.66, 0.58, 0.34)],
	]
	for sn in seal_nodes:
		var s := Sprite2D.new()
		s.name = sn[0]
		s.texture = load(sn[1])
		s.position = sn[2]
		s.scale = Vector2(0.24, 0.24)
		s.modulate = sn[3]
		mon.add_child(s)

	# Discret repère lumineux champagne au sol vers l'arche Ouest ouverte (Algèbre) — zéro texte tutoriel !
	var west_whisper := Sprite2D.new()
	west_whisper.name = "WestHorizonGlow"
	west_whisper.texture = load("res://assets/sprites/vfx/soft_glow.png")
	west_whisper.position = Vector2(40.0, 695.0)
	west_whisper.scale = Vector2(0.95, 1.35)
	west_whisper.modulate = Color(0.90, 0.78, 0.50, 0.24)
	west_whisper.material = _make_add_mat()
	west_whisper.z_index = -1
	root.add_child(west_whisper)

	# TileMap monolithique (1800x900 -> 29 cols, floor row 12 -> top y = 768)
	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 12, 2)
	# Mur Est complet (horizon scellé Géométrie) — ZÉRO moignon flottant côté Ouest !
	_paint_wall_column(tm, 27, 0, 11, true)
	_paint_wall_column(tm, 28, 0, 11, true)
	# Marchepied bas droit + Belvédère secret en hauteur (accessible uniquement via Superposition éveillée)
	_paint_slab_platform(tm, 18, 20, 10)
	_paint_slab_platform(tm, 24, 26, 6)
	root.add_child(tm)

	# Kit 2.5D Cycles : vraie arche Ouest pleine hauteur + colonnes sculptées sous le Belvédère
	_add_transition_arch(root, "left", 1800.0, 768.0)
	_add_pillar_25d(root, "BelvedereStepPillar", 1248.0, 650.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "BelvedereMainPillar", 1632.0, 396.0, 768.0, 0.48, 1)
	_add_cornice_25d(root, "BelvedereCornice", 1632.0, 384.0, 198.0, 3)

	# 2 Nœuds de Superposition (pointillés dormants -> solides lumineux une fois ALGEBRA éveillé !)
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

	# Éclat de Résonance du Belvédère secret (récompense climax du Jalon 1)
	var shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	shard.name = "BelvedereShard"
	shard.position = Vector2(1624.0, 324.0)
	shard.set("secret_id", "origin_belvedere")
	root.add_child(shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/OriginCore.tscn")


func _build_room_alg01_seuil() -> void:
	# 1. Seuil d'Algèbre (1600x760) — Découverte silencieuse 5A NON-CONTOURNABLE :
	#    MonolithWallAlg01 (248 px + rebord anti-wall-jump côté Est) oblige à activer EqualityBalance5A pour franchir vers l'Ouest.
	var root := _make_room_shell(
		"Alg01_Seuil", "SEUIL D'ALGÈBRE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg02_Couloir", "OriginCore", false, false, false, false
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.34), 26))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Marchepieds Ouest (rows 8 & 6 -> y=512 & y=384) permettant un retour fluide d'Ouest en Est sans bloquer le backtracking !
	_paint_slab_platform(tm, 3, 4, 8)
	_paint_slab_platform(tm, 1, 2, 6)
	# Corniche haute Est (observation panoramique dès qu'on élève PlatformB)
	_paint_slab_platform(tm, 19, 22, 5)
	root.add_child(tm)

	# Arches 2.5D Cycles pleine hauteur Ouest & Est (ZÉRO moignon flottant !)
	_add_transition_arch(root, "left", 1600.0, 640.0)
	_add_transition_arch(root, "right", 1600.0, 640.0)
	_add_pillar_25d(root, "FulcrumPedestal25D", 730.0, 544.0, 640.0, 0.34, 1)
	_add_pillar_25d(root, "WestReturnPillar", 256.0, 520.0, 640.0, 0.30, 1)
	_add_cornice_25d(root, "EastCornice25D", 1344.0, 320.0, 260.0, 3)

	# Mur monolithique NON-CONTOURNABLE (hauteur 288 px : y = 352..640, x = 270..410) + rebord anti-wall-jump Est (x = 410..448)
	# Impossible à sauter depuis le sol (288 px) OU depuis B au repos (159 px > 158 px), obligeant le contrepoids A↓ / B↑ !
	var monolith := StaticBody2D.new()
	monolith.name = "MonolithWallAlg01"
	monolith.position = Vector2(340.0, 496.0)
	monolith.collision_layer = 1
	monolith.collision_mask = 0
	monolith.z_index = 5
	monolith.add_to_group("monolith_wall", true)
	monolith.add_to_group("no_wall_jump", true)

	var m_col := CollisionShape2D.new()
	m_col.name = "MainWallShape"
	var m_rect := RectangleShape2D.new()
	m_rect.size = Vector2(140.0, 288.0)
	m_col.shape = m_rect
	monolith.add_child(m_col)

	var lip_col := CollisionShape2D.new()
	lip_col.name = "OverhangAntiWallJump"
	lip_col.position = Vector2(88.0, -128.0)
	var lip_rect := RectangleShape2D.new()
	lip_rect.size = Vector2(38.0, 32.0)
	lip_col.shape = lip_rect
	monolith.add_child(lip_col)

	var m_spr := Sprite2D.new()
	m_spr.name = "MonolithSprite"
	m_spr.texture = load("res://assets/sprites/arch/monolith_wall_alg01.png")
	m_spr.position = Vector2(0.0, -4.0)
	m_spr.scale = Vector2(0.74, 0.83)
	monolith.add_child(m_spr)

	var m_lip_spr := Sprite2D.new()
	m_lip_spr.name = "OverhangCornice"
	m_lip_spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
	m_lip_spr.position = Vector2(20.0, -130.0)
	m_lip_spr.scale = Vector2(0.51, 0.42)
	monolith.add_child(m_lip_spr)
	root.add_child(monolith)

	# Grande parabole surfable à l'entrée Est (x = 1080..1420) -> dégagement propre sous PlatformA & prise d'élan !
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(1080.0, 1420.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 66.0 * (1.0 - norm * norm)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 640.0, "SurfableParabola5A"))

	# Mécanisme EqualityBalancePair v2 (vrai contrepoids A↓ / B↑ en 5A) :
	# A (Est, x=872) s'enfonce quand on monte/frappe dessus -> B (Ouest, x=588) s'élève à surface y=455 (103 px sous monolith top y=352) !
	var eq_pair: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_pair.name = "EqualityBalance5A"
	eq_pair.position = Vector2(730.0, 524.0)
	eq_pair.set("inverted_mode", false)
	eq_pair.set("lift_height", 56.0)
	eq_pair.set("platform_a_base", Vector2(142.0, 0.0))
	eq_pair.set("platform_b_base", Vector2(-142.0, 0.0))
	eq_pair.set("fulcrum_base", Vector2(0.0, 34.0))
	(eq_pair.get_node("PlatformA") as Node2D).position = Vector2(142.0, 0.0)
	(eq_pair.get_node("PlatformB") as Node2D).position = Vector2(-142.0, 0.0)
	(eq_pair.get_node("FulcrumArea") as Node2D).position = Vector2(0.0, 34.0)
	root.add_child(eq_pair)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg01_Seuil.tscn")


func _build_room_alg02_couloir() -> void:
	# 2. Couloir d'Équilibre (1920x800) — Combat 3A/3B/3C + 2C + 5B + reliefs de saut / wall-jump autour de la sinusoïde
	var root := _make_room_shell(
		"Alg02_Couloir", "COULOIR D'ÉQUILIBRE", Vector2(1920.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg03_ChambreSignes", "Alg01_Seuil", false, false, true, false
	)
	_add_algebra_parallax(root, Vector2(-40.0, 0.0), Vector2(-20.0, 0.0))
	root.add_child(_make_ambient_motes(Vector2(1920.0, 780.0), Color(0.90, 0.78, 0.50, 0.28), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 30, 11, 2)
	# Plateformes tactiques propres (V1.2b : suppression définitive des 3 blocs carrés gris empilés !)
	_paint_slab_platform(tm, 4, 7, 8)
	_paint_slab_platform(tm, 13, 16, 6)
	_paint_slab_platform(tm, 22, 25, 8)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1920.0, 704.0)
	_add_transition_arch(root, "right", 1920.0, 704.0)
	_add_pillar_25d(root, "CouloirPillarWest", 384.0, 524.0, 704.0, 0.36, 1)
	_add_pillar_25d(root, "CouloirPillarEast", 1536.0, 524.0, 704.0, 0.36, 1)
	_add_cornice_25d(root, "CouloirMidCornice", 960.0, 384.0, 262.0, 3)

	# Grande courbe sinusoïdale surfable Path2D (x = 520..1400)
	var pts := PackedVector2Array()
	for i in range(41):
		var u: float = float(i) / 40.0
		var x: float = lerpf(520.0, 1400.0, u)
		var env: float = sin(u * PI)
		var wave: float = 52.0 * env + 26.0 * sin(u * TAU * 1.5) * env
		var y: float = 704.0 - maxf(0.0, wave)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableSineCurve"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mob_plus_scene: PackedScene = load("res://entities/mobs/MobPlus.tscn") as PackedScene
	var mob_minus_scene: PackedScene = load("res://entities/mobs/MobMinus.tscn") as PackedScene

	var mp1: Node2D = mob_plus_scene.instantiate() as Node2D
	mp1.name = "MobPlusEast"
	mp1.position = Vector2(1260.0, 648.0)
	entities.add_child(mp1)

	var mp2: Node2D = mob_plus_scene.instantiate() as Node2D
	mp2.name = "MobPlusWest"
	mp2.position = Vector2(680.0, 648.0)
	entities.add_child(mp2)

	var mm1: Node2D = mob_minus_scene.instantiate() as Node2D
	mm1.name = "MobMinusRanged"
	mm1.position = Vector2(960.0, 495.0)
	entities.add_child(mm1)

	_save_scene(root, "res://world/rooms/Alg02_Couloir.tscn")


func _build_room_alg03_chambre_signes() -> void:
	# 3. Chambre des Signes (1680x800) — Réflexion Systémique 5C :
	# Balance '=' inversée bloquant la corniche Ouest haute ; émetteur calme '−' + Faucheur '−' -> Impulsion − aligne le pont !
	var root := _make_room_shell(
		"Alg03_ChambreSignes", "CHAMBRE DES SIGNES", Vector2(1680.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg04_Antichambre", "Alg02_Couloir", false, false, false, false
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1680.0, 780.0), Color(0.90, 0.78, 0.50, 0.34), 26))

	var tm := _make_tilemap()
	# Passage bas continu 100 % Voie Libre (zéro blocage possible entre Alg02 et Alg04, zéro moignon flottant !)
	_paint_floor_span(tm, 0, 26, 11, 2)

	# Galerie Est (dalle basse -> marchepied intermédiaire -> galerie haute de l'émetteur calme)
	_paint_slab_platform(tm, 20, 22, 9)
	_paint_slab_platform(tm, 23, 24, 8)
	_paint_slab_platform(tm, 19, 22, 6)
	# Galerie haute Ouest (alcôve récompense / raccourci haut atteint en alignant le pont 5C)
	_paint_slab_platform(tm, 1, 5, 6)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1680.0, 704.0)
	_add_transition_arch(root, "right", 1680.0, 704.0)
	_add_pillar_25d(root, "SignesFulcrumPillar", 840.0, 492.0, 704.0, 0.40, 1)
	_add_pillar_25d(root, "SignesAlcovePillar", 224.0, 396.0, 704.0, 0.38, 1)
	_add_cornice_25d(root, "SignesAlcoveCornice", 224.0, 384.0, 326.0, 3)
	_add_cornice_25d(root, "SignesEmitterCornice", 1344.0, 384.0, 262.0, 3)

	# Balance inversée 5C (a = −b -> Impulsion − la passe en a = b et aligne les 2 plateaux à hauteur de pont !)
	var eq_inv: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_inv.name = "InvertedBridge5C"
	eq_inv.position = Vector2(840.0, 476.0)
	eq_inv.set("inverted_mode", true)
	eq_inv.set("lift_height", 92.0)
	eq_inv.set("platform_a_base", Vector2(-238.0, 0.0))
	eq_inv.set("platform_b_base", Vector2(238.0, 0.0))
	eq_inv.set("fulcrum_base", Vector2(0.0, 14.0))
	root.add_child(eq_inv)

	# Émetteur géométrique calme de projectiles '−' parables (garantit ZÉRO softlock !)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "CalmMinusEmitter"
	emitter.position = Vector2(1415.0, 384.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.6)
	emitter.set("projectile_speed", 250.0)
	root.add_child(emitter)

	# Éclat / récompense dans l'alcôve Ouest haute
	var alcove_shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	alcove_shard.name = "SignesAlcoveShard"
	alcove_shard.position = Vector2(180.0, 326.0)
	alcove_shard.set("secret_id", "alg03_signes_alcove")
	root.add_child(alcove_shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusGuardian"
	mm.position = Vector2(1180.0, 610.0)
	entities.add_child(mm)

	_save_scene(root, "res://world/rooms/Alg03_ChambreSignes.tscn")


func _build_room_alg04_antichambre() -> void:
	# 4. Antichambre du Pivot (1280x720) — Salle calme monumentale (zéro ennemi) + Sanctuaire '0' (soin + save)
	var root := _make_room_shell(
		"Alg04_Antichambre", "ANTICHAMBRE DU PIVOT", Vector2(1280.0, 720.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg05_BossArena", "Alg03_ChambreSignes", false, false, false, false
	)
	_add_algebra_parallax(root, Vector2(-180.0, -40.0), Vector2(-140.0, -40.0))
	root.add_child(_make_ambient_motes(Vector2(1280.0, 700.0), Color(0.92, 0.80, 0.52, 0.42), 24))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 20, 9, 2)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1280.0, 576.0)
	_add_transition_arch(root, "right", 1280.0, 576.0)
	_add_pillar_25d(root, "SanctuaryPillarLeft", 390.0, 80.0, 576.0, 0.42, -1)
	_add_pillar_25d(root, "SanctuaryPillarRight", 890.0, 80.0, 576.0, 0.42, -1)

	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZero"
	sanctuary.position = Vector2(640.0, 526.0)
	root.add_child(sanctuary)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg04_Antichambre.tscn")


func _build_room_alg05_boss_arena() -> void:
	# 5. Arène Souveraine (1600x760) — Boss 4C L'Équation Souveraine abaissé (y=435, floor_y=640) + barrière dorée Est
	var root := _make_room_shell(
		"Alg05_BossArena", "ARÈNE SOUVERAINE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "", "Alg04_Antichambre", true, false, true, true
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.30), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Mur Ouest complet (bout du Domaine Algèbre) — ZÉRO moignon flottant côté Est !
	_paint_wall_column(tm, 0, 0, 11, false)
	# 2 plateformes tactiques + 2 perchoirs hauts laissant le centre 100 % libre pour le Titan abaissé
	_paint_slab_platform(tm, 3, 6, 7)
	_paint_slab_platform(tm, 18, 21, 7)
	_paint_slab_platform(tm, 1, 2, 4)
	_paint_slab_platform(tm, 22, 23, 4)
	root.add_child(tm)

	_add_transition_arch(root, "right", 1600.0, 640.0)
	_add_pillar_25d(root, "ArenaPillarLeft", 288.0, 456.0, 640.0, 0.36, 1)
	_add_pillar_25d(root, "ArenaPillarRight", 1312.0, 456.0, 640.0, 0.36, 1)
	_add_cornice_25d(root, "ArenaCorniceLeft", 320.0, 448.0, 260.0, 3)
	_add_cornice_25d(root, "ArenaCorniceRight", 1280.0, 448.0, 260.0, 3)

	# Grande parabole centrale surfable (identique à l'arène validée)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(512.0, 1088.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 76.0 * (1.0 - norm * norm)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 640.0, "BossArenaParabola"))

	# Barrière dorée verrouillant la sortie Est pendant le combat
	var barrier: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	barrier.name = "EastLockBarrier"
	barrier.position = Vector2(1518.0, 512.0)
	root.add_child(barrier)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg05_BossArena.tscn")


# =============================================================================
# 4. WORLD ROOT (Gestionnaire Continu + HUD + Carnet + Menu Pause)
# =============================================================================

func _build_world_root_scene() -> void:
	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)

	var root := Node2D.new()
	root.name = "WorldRoot"
	root.set_script(load("res://world/world_manager.gd"))

	root.add_child(_make_locked_world_env())

	var juice := Node.new()
	juice.name = "ArenaJuice"
	juice.set_script(load("res://core/arena_juice.gd"))
	root.add_child(juice)

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	# Fond Shader Obsidienne réactif aux pas & impacts (1C)
	var bg_layer := CanvasLayer.new()
	bg_layer.name = "BackgroundLayer"
	bg_layer.layer = -10
	var bg_rect := ColorRect.new()
	bg_rect.name = "BgVoidRect"
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.offset_right = 0.0
	bg_rect.offset_bottom = 0.0
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/bg_void.gdshader")
	bg_rect.material = bg_mat
	bg_layer.add_child(bg_rect)
	root.add_child(bg_layer)

	var room_slot := Node2D.new()
	room_slot.name = "CurrentRoomSlot"
	root.add_child(room_slot)

	var hero_inst: Node2D = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate() as Node2D
	hero_inst.name = "Hero"
	hero_inst.position = Vector2(900.0, 758.0)
	root.add_child(hero_inst)

	# Post-FX Shockwave plein écran
	var post_layer := CanvasLayer.new()
	post_layer.name = "PostFXLayer"
	post_layer.layer = 10
	var shock := ColorRect.new()
	shock.name = "ShockwaveRect"
	shock.set_anchors_preset(Control.PRESET_FULL_RECT)
	shock.offset_right = 0.0
	shock.offset_bottom = 0.0
	shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shock.visible = false
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/shockwave.gdshader")
	shock.material = smat
	post_layer.add_child(shock)
	root.add_child(post_layer)

	# HUD minimaliste diégétique STRICTEMENT AU-DESSUS de tout décor/arche (layer=30 + léger fond obsidienne sobre)
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 30
	root.add_child(hud)

	var hud_plate_sb := StyleBoxFlat.new()
	hud_plate_sb.bg_color = Color(0.027, 0.035, 0.059, 0.72)
	hud_plate_sb.border_color = Color(0.90, 0.78, 0.48, 0.18)
	hud_plate_sb.set_border_width_all(1)
	hud_plate_sb.set_corner_radius_all(4)

	var tl_bg := Panel.new()
	tl_bg.name = "TopLeftBackdrop"
	tl_bg.position = Vector2(16.0, 12.0)
	tl_bg.size = Vector2(216.0, 74.0)
	tl_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_bg.add_theme_stylebox_override("panel", hud_plate_sb)
	hud.add_child(tl_bg)

	var tl := Control.new()
	tl.name = "TopLeft"
	tl.position = Vector2(26.0, 18.0)
	hud.add_child(tl)

	var hp_lbl := Label.new()
	hp_lbl.name = "HpPips"
	hp_lbl.text = "◆ ◆ ◆ ◆ ◆ ◆"
	hp_lbl.add_theme_font_override("font", font_math)
	hp_lbl.add_theme_font_size_override("font_size", 18)
	hp_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	tl.add_child(hp_lbl)

	var prop_lbl := Label.new()
	prop_lbl.name = "PropBadge"
	prop_lbl.position = Vector2(0.0, 26.0)
	prop_lbl.text = "◇  NOYAU VIERGE"
	prop_lbl.add_theme_font_override("font", font_text)
	prop_lbl.add_theme_font_size_override("font_size", 13)
	prop_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	tl.add_child(prop_lbl)

	var imp_lbl := Label.new()
	imp_lbl.name = "ImpulseCharges"
	imp_lbl.position = Vector2(0.0, 46.0)
	imp_lbl.text = "3C  ● ●"
	imp_lbl.add_theme_font_override("font", font_math)
	imp_lbl.add_theme_font_size_override("font_size", 12)
	imp_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	tl.add_child(imp_lbl)

	var res_bg := ColorRect.new()
	res_bg.name = "ResonanceBg"
	res_bg.position = Vector2(0.0, 66.0)
	res_bg.size = Vector2(186.0, 5.0)
	res_bg.color = Color(0.14, 0.17, 0.24, 0.78)
	tl.add_child(res_bg)

	var res_fill := ColorRect.new()
	res_fill.name = "ResonanceFill"
	res_fill.size = Vector2(0.0, 5.0)
	res_fill.color = DomainRegistry.COLOR_CHALK
	res_bg.add_child(res_fill)

	var bh := Control.new()
	bh.name = "BossHud"
	bh.position = Vector2(470.0, 18.0)
	bh.visible = false
	hud.add_child(bh)

	var btitle := Label.new()
	btitle.name = "BossTitle"
	btitle.size = Vector2(340.0, 22.0)
	btitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btitle.text = "L'ÉQUATION SOUVERAINE"
	btitle.add_theme_font_override("font", font_text)
	btitle.add_theme_font_size_override("font_size", 14)
	btitle.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	bh.add_child(btitle)

	var bhp_bg := ColorRect.new()
	bhp_bg.name = "HpBg"
	bhp_bg.position = Vector2(0.0, 24.0)
	bhp_bg.size = Vector2(340.0, 6.0)
	bhp_bg.color = Color(0.12, 0.15, 0.22, 0.86)
	bh.add_child(bhp_bg)

	var bhp_fill := ColorRect.new()
	bhp_fill.name = "HpFill"
	bhp_fill.size = Vector2(340.0, 6.0)
	bhp_fill.color = DomainRegistry.COLOR_CHALK
	bhp_bg.add_child(bhp_fill)

	var eq_bg := ColorRect.new()
	eq_bg.name = "EqBg"
	eq_bg.position = Vector2(0.0, 35.0)
	eq_bg.size = Vector2(340.0, 4.0)
	eq_bg.color = Color(0.22, 0.26, 0.36, 0.72)
	bh.add_child(eq_bg)

	var eq_needle := ColorRect.new()
	eq_needle.name = "EqNeedle"
	eq_needle.position = Vector2(166.0, -3.0)
	eq_needle.size = Vector2(8.0, 10.0)
	eq_needle.color = DomainRegistry.COLOR_GOLD
	eq_bg.add_child(eq_needle)

	var banner := Label.new()
	banner.name = "RoomBanner"
	banner.position = Vector2(320.0, 76.0)
	banner.size = Vector2(640.0, 30.0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.text = ""
	banner.visible = false
	banner.add_theme_font_override("font", font_text)
	banner.add_theme_font_size_override("font_size", 16)
	banner.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(banner)

	var toast := Label.new()
	toast.name = "CarnetToast"
	toast.position = Vector2(890.0, 668.0)
	toast.size = Vector2(364.0, 26.0)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast.text = ""
	toast.visible = false
	toast.add_theme_font_override("font", font_text)
	toast.add_theme_font_size_override("font_size", 13)
	toast.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(toast)

	var corner_bg := Panel.new()
	corner_bg.name = "CornerHintBackdrop"
	corner_bg.position = Vector2(1004.0, 12.0)
	corner_bg.size = Vector2(260.0, 32.0)
	corner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner_bg.add_theme_stylebox_override("panel", hud_plate_sb)
	hud.add_child(corner_bg)

	var corner := Label.new()
	corner.name = "CornerHint"
	corner.position = Vector2(970.0, 18.0)
	corner.size = Vector2(284.0, 22.0)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.text = "[Tab] Carnet   ·   [Échap] Pause"
	corner.add_theme_font_override("font", font_text)
	corner.add_theme_font_size_override("font_size", 12)
	corner.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.72))
	hud.add_child(corner)

	# Couche Overlays (Carnet 2x4 + Pause + Commandes) strictement au-dessus du HUD (layer=40)
	var ov_layer := CanvasLayer.new()
	ov_layer.name = "OverlayLayer"
	ov_layer.layer = 40
	root.add_child(ov_layer)

	var carnet_inst: Control = (load("res://ui/CarnetOverlay.tscn") as PackedScene).instantiate() as Control
	carnet_inst.name = "CarnetOverlay"
	carnet_inst.visible = false
	ov_layer.add_child(carnet_inst)

	# Menu Pause V1 (Reprendre, Carnet, Commandes, Retour Écran Titre, Quitter)
	var pause_root := Control.new()
	pause_root.name = "PauseMenu"
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.offset_right = 0.0
	pause_root.offset_bottom = 0.0
	pause_root.visible = false
	ov_layer.add_child(pause_root)

	var pveil := ColorRect.new()
	pveil.name = "Veil"
	pveil.set_anchors_preset(Control.PRESET_FULL_RECT)
	pveil.offset_right = 0.0
	pveil.offset_bottom = 0.0
	pveil.color = Color(0.022, 0.028, 0.048, 0.88)
	pause_root.add_child(pveil)

	var pcard := Panel.new()
	pcard.name = "Card"
	pcard.position = Vector2(440.0, 134.0)
	pcard.size = Vector2(400.0, 452.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.038, 0.048, 0.080, 0.98)
	psb.border_color = DomainRegistry.COLOR_GOLD
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(4)
	pcard.add_theme_stylebox_override("panel", psb)
	pause_root.add_child(pcard)

	var ptitle := Label.new()
	ptitle.position = Vector2(0.0, 26.0)
	ptitle.size = Vector2(400.0, 34.0)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.text = "PAUSE"
	ptitle.add_theme_font_override("font", font_text)
	ptitle.add_theme_font_size_override("font_size", 24)
	ptitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	pcard.add_child(ptitle)

	var psub := Label.new()
	psub.position = Vector2(0.0, 60.0)
	psub.size = Vector2(400.0, 22.0)
	psub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	psub.text = "PROJET X  ·  CONTINUUM"
	psub.add_theme_font_override("font", font_text)
	psub.add_theme_font_size_override("font_size", 12)
	psub.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	pcard.add_child(psub)

	var pbtns := VBoxContainer.new()
	pbtns.name = "Buttons"
	pbtns.position = Vector2(56.0, 108.0)
	pbtns.size = Vector2(288.0, 310.0)
	pbtns.add_theme_constant_override("separation", 14)
	pcard.add_child(pbtns)

	var b_norm := StyleBoxFlat.new()
	b_norm.bg_color = Color(0.07, 0.09, 0.15, 0.96)
	b_norm.border_color = Color(0.86, 0.90, 0.96, 0.34)
	b_norm.set_border_width_all(1)
	b_norm.set_corner_radius_all(3)

	var b_hov := StyleBoxFlat.new()
	b_hov.bg_color = Color(0.13, 0.16, 0.25, 1.0)
	b_hov.border_color = DomainRegistry.COLOR_GOLD
	b_hov.set_border_width_all(2)
	b_hov.set_corner_radius_all(3)

	for spec in [
		["BtnResume", "Reprendre  [Échap]"],
		["BtnCarnet", "Carnet de Terrain  [Tab]"],
		["BtnControls", "Commandes"],
		["BtnTitle", "Retour Écran Titre"],
		["BtnQuit", "Quitter"],
	]:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.custom_minimum_size = Vector2(288.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", b_norm)
		b.add_theme_stylebox_override("hover", b_hov)
		b.add_theme_stylebox_override("focus", b_hov)
		pbtns.add_child(b)

	_make_controls_card(ov_layer, "ControlsPanel")

	# Couche fondu ultra-rapide 0.14s lors des transitions bord-à-bord (layer=50)
	var trans_layer := CanvasLayer.new()
	trans_layer.name = "TransitionLayer"
	trans_layer.layer = 50
	var fade := ColorRect.new()
	fade.name = "FadeRect"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.offset_right = 0.0
	fade.offset_bottom = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0.027, 0.035, 0.059, 0.0)
	trans_layer.add_child(fade)
	root.add_child(trans_layer)

	_save_scene(root, "res://world/WorldRoot.tscn")
