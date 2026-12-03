extends SceneTree

## Générateur natif Godot 4.7 de toutes les scènes Voie A du Sprint 1 (« L'Arène Pure »).
## Produit de vraies scènes .tscn valides (Skeleton2D, AnimationPlayer, TileMapLayer 2x supersampled,
## Path2D courbe surfable, WorldEnvironment Glow HDR, shaders GLSL) éditables dans l'éditeur Godot.

const FONT_MATH_PATH := "res://assets/fonts/STIXTwoMath-Regular.ttf"
const FONT_TEXT_PATH := "res://assets/fonts/STIXTwoText-Regular.ttf"


func _init() -> void:
	print("=== GODOT 4 SCENE BUILDER (VOIE A — SPRINT 1) ===")
	_build_annihilation_scene()
	_build_impulse_wave_scene()
	_build_construction_equality_scene()
	_build_hero_scene()
	_build_mob_scene("res://entities/mobs/MobPlus.tscn", 1, "res://assets/sprites/glyphs/glyph_plus.png")
	_build_mob_scene("res://entities/mobs/MobMinus.tscn", -1, "res://assets/sprites/glyphs/glyph_minus_gold.png")
	_build_boss_scene()
	_build_arena_scene()
	print("=== ALL 8 SCENES SAVED CLEANLY ===")
	quit(0)


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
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


# -----------------------------------------------------------------------------
# 1. VFX SCENES (AnnihilationZero, ImpulseWave, ConstructionEquality)
# -----------------------------------------------------------------------------
func _build_annihilation_scene() -> void:
	var root := Node2D.new()
	root.name = "AnnihilationZero"
	root.z_index = 22
	root.set_script(load("res://entities/vfx/annihilation_zero.gd"))

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphZero"
	spr.texture = load("res://assets/sprites/glyphs/glyph_0.png")
	root.add_child(spr)

	_save_scene(root, "res://entities/vfx/AnnihilationZero.tscn")


func _build_impulse_wave_scene() -> void:
	var root := Area2D.new()
	root.name = "ImpulseWave"
	root.collision_layer = 8
	root.collision_mask = 1 | 4
	root.z_index = 18
	root.set_script(load("res://entities/vfx/impulse_wave.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.45, 0.45)
	glow.modulate = Color(1.0, 0.86, 0.52, 0.65)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphSprite"
	spr.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	spr.scale = Vector2(0.16, 0.16)
	root.add_child(spr)

	_save_scene(root, "res://entities/vfx/ImpulseWave.tscn")


func _build_construction_equality_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "ConstructionEquality"
	root.collision_layer = 16
	root.collision_mask = 0
	root.z_index = 12
	root.set_script(load("res://entities/vfx/construction_equality.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(148.0, 26.0)
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.95, 0.36)
	glow.modulate = Color(0.96, 0.85, 0.56, 0.45)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var bar_tex: Texture2D = load("res://assets/sprites/glyphs/glyph_equals_bar.png")
	var bar_top := Sprite2D.new()
	bar_top.name = "BarTop"
	bar_top.texture = bar_tex
	bar_top.position = Vector2(0.0, -9.0)
	bar_top.scale = Vector2(0.32, 0.32)
	root.add_child(bar_top)

	var bar_bot := Sprite2D.new()
	bar_bot.name = "BarBottom"
	bar_bot.texture = bar_tex
	bar_bot.position = Vector2(0.0, 9.0)
	bar_bot.scale = Vector2(0.32, 0.32)
	root.add_child(bar_bot)

	var link := Line2D.new()
	link.name = "LinkLine"
	link.width = 2.5
	link.default_color = Color(0.96, 0.84, 0.52, 0.78)
	link.visible = false
	root.add_child(link)

	var reflect := Area2D.new()
	reflect.name = "ReflectArea"
	reflect.collision_layer = 16
	reflect.collision_mask = 4 | 8
	var rcs := CollisionShape2D.new()
	rcs.name = "CollisionShape2D"
	var rsh := RectangleShape2D.new()
	rsh.size = Vector2(168.0, 48.0)
	rcs.shape = rsh
	reflect.add_child(rcs)
	root.add_child(reflect)

	_save_scene(root, "res://entities/vfx/ConstructionEquality.tscn")


# -----------------------------------------------------------------------------
# 2. HERO SCENE (CharacterBody2D + Skeleton2D + 12 Animations + Fluid Line2D Cape)
# -----------------------------------------------------------------------------
func _build_hero_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "Hero"
	root.collision_layer = 2
	root.collision_mask = 1 | 16
	root.floor_max_angle = deg_to_rad(52.0)
	root.floor_snap_length = 8.0
	root.z_index = 14
	root.set_script(load("res://entities/hero/hero_controller.gd"))

	# Agile hitbox ~28x54 (origin at hero's feet (0, 0))
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.position = Vector2(0.0, -27.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 14.0
	cap.height = 54.0
	col.shape = cap
	root.add_child(col)

	# Fluid tapered ink cape (Line2D with WidthCurve pointing down to a razor ink tip)
	var cape := Line2D.new()
	cape.name = "CapeLine"
	cape.width = 14.0
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.92))
	wc.add_point(Vector2(0.42, 0.72))
	wc.add_point(Vector2(0.82, 0.28))
	wc.add_point(Vector2(1.0, 0.04))
	cape.width_curve = wc
	var grad := Gradient.new()
	grad.set_color(0, Color(0.06, 0.08, 0.14, 0.96))
	grad.add_point(0.65, Color(0.18, 0.23, 0.34, 0.78))
	grad.set_color(1, Color(0.92, 0.95, 1.0, 0.15))
	cape.gradient = grad
	cape.joint_mode = Line2D.LINE_JOINT_ROUND
	cape.end_cap_mode = Line2D.LINE_CAP_ROUND
	cape.z_index = -1
	root.add_child(cape)

	# 2C Evolutionary Algebra Epure + 3A Parry Aperture + Absorption Tether
	var epure := Sprite2D.new()
	epure.name = "Epure2C"
	epure.texture = load("res://assets/sprites/epures/epure_algebra_action.png")
	epure.position = Vector2(0.0, -36.0)
	epure.scale = Vector2(0.40, 0.40)
	epure.material = _make_add_mat()
	epure.visible = false
	epure.z_index = 5
	root.add_child(epure)

	var parry := Sprite2D.new()
	parry.name = "ParryGuard3A"
	parry.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
	parry.position = Vector2(0.0, -34.0)
	parry.scale = Vector2(0.36, 0.36)
	parry.material = _make_add_mat()
	parry.visible = false
	parry.z_index = 6
	root.add_child(parry)

	var tether := Line2D.new()
	tether.name = "AbsorptionTether"
	tether.width = 4.0
	tether.default_color = Color(1.25, 1.08, 0.62, 0.95)
	tether.visible = false
	tether.z_index = 8
	root.add_child(tether)

	# RigRoot (flips X cleanly with facing direction)
	var rig := Node2D.new()
	rig.name = "RigRoot"
	root.add_child(rig)

	# Subtle backlit ambient aura behind torso so Hero's fluid ink silhouette always pops crisply
	var body_glow := Sprite2D.new()
	body_glow.name = "BodyBackGlow"
	body_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	body_glow.position = Vector2(0.0, -34.0)
	body_glow.scale = Vector2(0.46, 0.56)
	body_glow.modulate = Color(0.75, 0.84, 1.0, 0.22)
	body_glow.material = _make_add_mat()
	body_glow.z_index = -2
	rig.add_child(body_glow)

	# Genuine Skeleton2D + Bone2D modular hierarchy driving our Blender HD sprites (~82 px total height)
	var skel := Skeleton2D.new()
	skel.name = "Skeleton2D"
	rig.add_child(skel)

	var hip := _make_bone("Hip", Vector2(0.0, -32.0), 16.0)
	skel.add_child(hip)

	var torso := _make_bone("Torso", Vector2(0.0, -6.0), 22.0)
	hip.add_child(torso)
	var torso_spr := Sprite2D.new()
	torso_spr.name = "TorsoSprite"
	torso_spr.texture = load("res://assets/sprites/hero/hero_torso.png")
	torso_spr.position = Vector2(0.0, -10.0)
	torso_spr.scale = Vector2(0.185, 0.185)
	torso_spr.z_index = 2
	torso.add_child(torso_spr)

	# Hollow Diamond Head (height ~20px -> <= 24% of ~82px total hero height!)
	var head := _make_bone("Head", Vector2(0.0, -24.0), 16.0)
	torso.add_child(head)

	var core_glow := Sprite2D.new()
	core_glow.name = "CoreGlow"
	core_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	core_glow.position = Vector2(0.0, -11.0)
	core_glow.scale = Vector2(0.24, 0.24)
	core_glow.modulate = Color(0.86, 0.92, 1.0, 0.45)
	core_glow.material = _make_add_mat()
	core_glow.z_index = 2
	head.add_child(core_glow)

	var head_spr := Sprite2D.new()
	head_spr.name = "HeadSprite"
	head_spr.texture = load("res://assets/sprites/hero/hero_head_diamond.png")
	head_spr.position = Vector2(0.0, -11.0)
	head_spr.scale = Vector2(0.145, 0.145)
	head_spr.modulate = Color(1.12, 1.15, 1.22, 1.0)
	head_spr.z_index = 4
	head.add_child(head_spr)

	var core_sym := Label.new()
	core_sym.name = "CoreSymbol"
	core_sym.position = Vector2(-12.0, -24.0)
	core_sym.size = Vector2(24.0, 24.0)
	core_sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	core_sym.add_theme_font_override("font", load(FONT_MATH_PATH))
	core_sym.add_theme_font_size_override("font_size", 14)
	core_sym.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	core_sym.z_index = 5
	head.add_child(core_sym)

	# Back Arm (depth behind torso)
	var arm_b_up := _make_bone("ArmBackUpper", Vector2(-7.0, -18.0), 14.0)
	torso.add_child(arm_b_up)
	_attach_limb_sprite(arm_b_up, "ArmBackUpperSprite", "res://assets/sprites/hero/hero_arm_upper.png", Vector2(0.0, 7.0), 0.15, 0, Color(0.76, 0.80, 0.88, 1.0))
	var arm_b_lo := _make_bone("ArmBackLower", Vector2(0.0, 14.0), 14.0)
	arm_b_up.add_child(arm_b_lo)
	_attach_limb_sprite(arm_b_lo, "ArmBackLowerSprite", "res://assets/sprites/hero/hero_arm_lower.png", Vector2(0.0, 7.0), 0.15, 0, Color(0.76, 0.80, 0.88, 1.0))

	# Front Arm (depth in front of torso)
	var arm_f_up := _make_bone("ArmFrontUpper", Vector2(7.0, -18.0), 14.0)
	torso.add_child(arm_f_up)
	_attach_limb_sprite(arm_f_up, "ArmFrontUpperSprite", "res://assets/sprites/hero/hero_arm_upper.png", Vector2(0.0, 7.0), 0.155, 3, Color.WHITE)
	var arm_f_lo := _make_bone("ArmFrontLower", Vector2(0.0, 14.0), 14.0)
	arm_f_up.add_child(arm_f_lo)
	_attach_limb_sprite(arm_f_lo, "ArmFrontLowerSprite", "res://assets/sprites/hero/hero_arm_lower.png", Vector2(0.0, 7.0), 0.155, 3, Color.WHITE)

	# Back Leg
	var leg_b_up := _make_bone("LegBackUpper", Vector2(-4.0, 1.0), 16.0)
	hip.add_child(leg_b_up)
	_attach_limb_sprite(leg_b_up, "LegBackUpperSprite", "res://assets/sprites/hero/hero_leg_upper.png", Vector2(0.0, 8.0), 0.16, 1, Color(0.78, 0.82, 0.90, 1.0))
	var leg_b_lo := _make_bone("LegBackLower", Vector2(0.0, 15.0), 16.0)
	leg_b_up.add_child(leg_b_lo)
	_attach_limb_sprite(leg_b_lo, "LegBackLowerSprite", "res://assets/sprites/hero/hero_leg_lower.png", Vector2(0.0, 8.0), 0.16, 1, Color(0.78, 0.82, 0.90, 1.0))

	# Front Leg
	var leg_f_up := _make_bone("LegFrontUpper", Vector2(4.0, 1.0), 16.0)
	hip.add_child(leg_f_up)
	_attach_limb_sprite(leg_f_up, "LegFrontUpperSprite", "res://assets/sprites/hero/hero_leg_upper.png", Vector2(0.0, 8.0), 0.165, 2, Color.WHITE)
	var leg_f_lo := _make_bone("LegFrontLower", Vector2(0.0, 15.0), 16.0)
	leg_f_up.add_child(leg_f_lo)
	_attach_limb_sprite(leg_f_lo, "LegFrontLowerSprite", "res://assets/sprites/hero/hero_leg_lower.png", Vector2(0.0, 8.0), 0.165, 2, Color.WHITE)

	# Calligraphic Attack Smear Sprite + Attack Hitbox Area2D
	var slash := Sprite2D.new()
	slash.name = "SlashSmear"
	slash.texture = load("res://assets/sprites/hero/hero_slash_smear_1.png")
	slash.position = Vector2(38.0, -30.0)
	slash.scale = Vector2(0.32, 0.32)
	slash.visible = false
	slash.z_index = 6
	rig.add_child(slash)

	var atk_area := Area2D.new()
	atk_area.name = "AttackArea"
	atk_area.position = Vector2(46.0, -28.0)
	atk_area.collision_layer = 0
	atk_area.collision_mask = 4 | 8 | 16
	atk_area.monitoring = false
	var acs := CollisionShape2D.new()
	acs.name = "CollisionShape2D"
	var ash := RectangleShape2D.new()
	ash.size = Vector2(96.0, 76.0)
	acs.shape = ash
	atk_area.add_child(acs)
	rig.add_child(atk_area)

	# AnimationPlayer with ALL 12 dynamic multi-keyframe bone animations!
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()
	_populate_hero_animations(lib)
	ap.add_animation_library("", lib)
	root.add_child(ap)

	# Smooth Arena Camera2D
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position = Vector2(0.0, -56.0)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = 1600
	cam.limit_bottom = 760
	root.add_child(cam)

	_save_scene(root, "res://entities/hero/Hero.tscn")


func _make_bone(bname: String, pos: Vector2, length: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = bname
	b.position = pos
	b.rest = Transform2D(0.0, pos)
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(PI * 0.5)
	return b


func _attach_limb_sprite(parent: Bone2D, sname: String, tex_path: String, offset: Vector2, sc: float, z: int, mod: Color) -> void:
	var s := Sprite2D.new()
	s.name = sname
	s.texture = load(tex_path)
	s.position = offset
	s.scale = Vector2(sc, sc)
	s.z_index = z
	s.modulate = mod
	parent.add_child(s)


func _add_rot_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var tr: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(bone_path + ":rotation"))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for pair in keys:
		anim.track_insert_key(tr, float(pair[0]), deg_to_rad(float(pair[1])))


func _add_pos_track(anim: Animation, node_path: String, keys: Array) -> void:
	var tr: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(node_path + ":position"))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for pair in keys:
		anim.track_insert_key(tr, float(pair[0]), pair[1])


func _populate_hero_animations(lib: AnimationLibrary) -> void:
	var P := "RigRoot/Skeleton2D/"
	var HIP := P + "Hip"
	var TORSO := HIP + "/Torso"
	var HEAD := TORSO + "/Head"
	var ABU := TORSO + "/ArmBackUpper"
	var ABL := ABU + "/ArmBackLower"
	var AFU := TORSO + "/ArmFrontUpper"
	var AFL := AFU + "/ArmFrontLower"
	var LBU := HIP + "/LegBackUpper"
	var LBL := LBU + "/LegBackLower"
	var LFU := HIP + "/LegFrontUpper"
	var LFL := LFU + "/LegFrontLower"

	# 1. IDLE (serene poised martial breathing)
	var a_idle := Animation.new()
	a_idle.length = 1.2
	a_idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_idle, HIP, [[0.0, Vector2(0, -32)], [0.6, Vector2(0, -30.5)], [1.2, Vector2(0, -32)]])
	_add_rot_track(a_idle, TORSO, [[0.0, 4], [0.6, 8], [1.2, 4]])
	_add_rot_track(a_idle, HEAD, [[0.0, -3], [0.6, 3], [1.2, -3]])
	_add_rot_track(a_idle, AFU, [[0.0, 14], [0.6, 22], [1.2, 14]])
	_add_rot_track(a_idle, AFL, [[0.0, -28], [0.6, -34], [1.2, -28]])
	_add_rot_track(a_idle, ABU, [[0.0, -18], [0.6, -24], [1.2, -18]])
	_add_rot_track(a_idle, ABL, [[0.0, -15], [0.6, -20], [1.2, -15]])
	_add_rot_track(a_idle, LFU, [[0.0, -12], [0.6, -15], [1.2, -12]])
	_add_rot_track(a_idle, LFL, [[0.0, 14], [0.6, 18], [1.2, 14]])
	_add_rot_track(a_idle, LBU, [[0.0, 16], [0.6, 19], [1.2, 16]])
	_add_rot_track(a_idle, LBL, [[0.0, 8], [0.6, 10], [1.2, 8]])
	lib.add_animation("idle", a_idle)

	# 2. RUN (lean forward aggressive Hollow Knight / Dead Cells sprint)
	var a_run := Animation.new()
	a_run.length = 0.44
	a_run.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_run, HIP, [[0.0, Vector2(0, -31)], [0.11, Vector2(0, -35)], [0.22, Vector2(0, -31)], [0.33, Vector2(0, -35)], [0.44, Vector2(0, -31)]])
	_add_rot_track(a_run, TORSO, [[0.0, 22], [0.22, 26], [0.44, 22]])
	_add_rot_track(a_run, HEAD, [[0.0, -14], [0.22, -18], [0.44, -14]])
	_add_rot_track(a_run, LFU, [[0.0, -48], [0.11, 8], [0.22, 46], [0.33, -12], [0.44, -48]])
	_add_rot_track(a_run, LFL, [[0.0, 20], [0.11, 42], [0.22, 62], [0.33, 8], [0.44, 20]])
	_add_rot_track(a_run, LBU, [[0.0, 46], [0.11, -12], [0.22, -48], [0.33, 8], [0.44, 46]])
	_add_rot_track(a_run, LBL, [[0.0, 62], [0.11, 8], [0.22, 20], [0.33, 42], [0.44, 62]])
	_add_rot_track(a_run, AFU, [[0.0, 42], [0.22, -38], [0.44, 42]])
	_add_rot_track(a_run, AFL, [[0.0, -38], [0.22, -46], [0.44, -38]])
	_add_rot_track(a_run, ABU, [[0.0, -38], [0.22, 42], [0.44, -38]])
	_add_rot_track(a_run, ABL, [[0.0, -42], [0.22, -28], [0.44, -42]])
	lib.add_animation("run", a_run)

	# 3. JUMP RISE (tucked aerodynamic upward launch)
	var a_jump := Animation.new()
	a_jump.length = 0.25
	_add_pos_track(a_jump, HIP, [[0.0, Vector2(0, -34)], [0.25, Vector2(0, -36)]])
	_add_rot_track(a_jump, TORSO, [[0.0, 12], [0.25, 8]])
	_add_rot_track(a_jump, LFU, [[0.0, -52], [0.25, -62]])
	_add_rot_track(a_jump, LFL, [[0.0, 74], [0.25, 82]])
	_add_rot_track(a_jump, LBU, [[0.0, 16], [0.25, 22]])
	_add_rot_track(a_jump, LBL, [[0.0, 24], [0.25, 32]])
	_add_rot_track(a_jump, AFU, [[0.0, -35], [0.25, -48]])
	_add_rot_track(a_jump, ABU, [[0.0, 34], [0.25, 44]])
	lib.add_animation("jump_rise", a_jump)

	# 4. FALL (flowing airborne descent)
	var a_fall := Animation.new()
	a_fall.length = 0.3
	_add_rot_track(a_fall, TORSO, [[0.0, -6], [0.3, -10]])
	_add_rot_track(a_fall, LFU, [[0.0, -24], [0.3, -18]])
	_add_rot_track(a_fall, LFL, [[0.0, 32], [0.3, 24]])
	_add_rot_track(a_fall, LBU, [[0.0, 28], [0.3, 34]])
	_add_rot_track(a_fall, LBL, [[0.0, 38], [0.3, 46]])
	_add_rot_track(a_fall, AFU, [[0.0, -68], [0.3, -78]])
	_add_rot_track(a_fall, ABU, [[0.0, 58], [0.3, 66]])
	lib.add_animation("fall", a_fall)

	# 5. WALL SLIDE (braced against cliff)
	var a_wall := Animation.new()
	a_wall.length = 0.25
	_add_rot_track(a_wall, TORSO, [[0.0, -14], [0.25, -14]])
	_add_rot_track(a_wall, AFU, [[0.0, -82], [0.25, -82]])
	_add_rot_track(a_wall, AFL, [[0.0, -18], [0.25, -18]])
	_add_rot_track(a_wall, LFU, [[0.0, -45], [0.25, -45]])
	_add_rot_track(a_wall, LFL, [[0.0, 62], [0.25, 62]])
	lib.add_animation("wall_slide", a_wall)

	# 6. DASH (horizontal ink arrow thrust)
	var a_dash := Animation.new()
	a_dash.length = 0.16
	_add_pos_track(a_dash, HIP, [[0.0, Vector2(0, -30)], [0.16, Vector2(0, -30)]])
	_add_rot_track(a_dash, TORSO, [[0.0, 48], [0.16, 44]])
	_add_rot_track(a_dash, HEAD, [[0.0, -36], [0.16, -32]])
	_add_rot_track(a_dash, AFU, [[0.0, 62], [0.16, 68]])
	_add_rot_track(a_dash, ABU, [[0.0, 54], [0.16, 60]])
	_add_rot_track(a_dash, LFU, [[0.0, 48], [0.16, 54]])
	_add_rot_track(a_dash, LBU, [[0.0, 62], [0.16, 68]])
	lib.add_animation("dash", a_dash)

	# 7. ATTACK 1 (Anticipation -> Swift Forward Whip Slash -> Recovery)
	var a_atk1 := Animation.new()
	a_atk1.length = 0.18
	_add_rot_track(a_atk1, TORSO, [[0.0, -22], [0.05, 32], [0.12, 26], [0.18, 6]])
	_add_rot_track(a_atk1, AFU, [[0.0, -110], [0.05, -18], [0.12, 34], [0.18, 16]])
	_add_rot_track(a_atk1, AFL, [[0.0, -52], [0.05, 10], [0.12, -16], [0.18, -28]])
	_add_rot_track(a_atk1, ABU, [[0.0, 38], [0.05, 58], [0.18, -14]])
	_add_rot_track(a_atk1, LFU, [[0.0, -28], [0.05, -44], [0.18, -14]])
	_add_rot_track(a_atk1, LBU, [[0.0, 26], [0.05, 42], [0.18, 16]])
	lib.add_animation("attack_1", a_atk1)

	# 8. ATTACK 2 (Reverse Rising Cross-Cut)
	var a_atk2 := Animation.new()
	a_atk2.length = 0.18
	_add_rot_track(a_atk2, TORSO, [[0.0, 26], [0.05, -18], [0.12, -12], [0.18, 4]])
	_add_rot_track(a_atk2, AFU, [[0.0, 48], [0.05, -124], [0.12, -96], [0.18, 12]])
	_add_rot_track(a_atk2, AFL, [[0.0, -18], [0.05, -14], [0.18, -26]])
	_add_rot_track(a_atk2, ABU, [[0.0, -30], [0.05, 46], [0.18, -16]])
	lib.add_animation("attack_2", a_atk2)

	# 9. ATTACK 3 (Heavy Full-Body Calligraphic Climax Finisher)
	var a_atk3 := Animation.new()
	a_atk3.length = 0.22
	_add_pos_track(a_atk3, HIP, [[0.0, Vector2(-4, -30)], [0.06, Vector2(8, -32)], [0.22, Vector2(0, -32)]])
	_add_rot_track(a_atk3, TORSO, [[0.0, -34], [0.06, 44], [0.14, 34], [0.22, 6]])
	_add_rot_track(a_atk3, AFU, [[0.0, -138], [0.06, -42], [0.14, 42], [0.22, 16]])
	_add_rot_track(a_atk3, ABU, [[0.0, -112], [0.06, -24], [0.14, 52], [0.22, -16]])
	_add_rot_track(a_atk3, LFU, [[0.0, -24], [0.06, -54], [0.22, -14]])
	_add_rot_track(a_atk3, LBU, [[0.0, 20], [0.06, 52], [0.22, 16]])
	lib.add_animation("attack_3", a_atk3)

	# 10. POGO DOWN (sharp downward aerial strike)
	var a_pogo := Animation.new()
	a_pogo.length = 0.18
	_add_rot_track(a_pogo, TORSO, [[0.0, 26], [0.06, 42], [0.18, 10]])
	_add_rot_track(a_pogo, AFU, [[0.0, -24], [0.06, 26], [0.18, -28]])
	_add_rot_track(a_pogo, LFU, [[0.0, -56], [0.06, -34], [0.18, -44]])
	_add_rot_track(a_pogo, LFL, [[0.0, 74], [0.06, 42], [0.18, 60]])
	lib.add_animation("pogo_down", a_pogo)

	# 11. PARRY 3A (Crisp Martial Guard Stance opening the Aperture)
	var a_parry := Animation.new()
	a_parry.length = 0.24
	_add_rot_track(a_parry, TORSO, [[0.0, -16], [0.08, -12], [0.24, 4]])
	_add_rot_track(a_parry, AFU, [[0.0, -78], [0.12, -72], [0.24, 14]])
	_add_rot_track(a_parry, AFL, [[0.0, -48], [0.12, -44], [0.24, -26]])
	_add_rot_track(a_parry, ABU, [[0.0, -56], [0.12, -52], [0.24, -18]])
	lib.add_animation("parry", a_parry)

	# 12. HURT (recoil stagger)
	var a_hurt := Animation.new()
	a_hurt.length = 0.22
	_add_rot_track(a_hurt, TORSO, [[0.0, -34], [0.12, -26], [0.22, 0]])
	_add_rot_track(a_hurt, HEAD, [[0.0, -28], [0.22, 0]])
	_add_rot_track(a_hurt, AFU, [[0.0, -95], [0.22, 14]])
	_add_rot_track(a_hurt, ABU, [[0.0, 74], [0.22, -16]])
	lib.add_animation("hurt", a_hurt)


# -----------------------------------------------------------------------------
# 3. NAKED GLYPH MOBS (+ and −, ZERO BOXES!)
# -----------------------------------------------------------------------------
func _build_mob_scene(path: String, sign_val: int, glyph_tex_path: String) -> void:
	var root := CharacterBody2D.new()
	root.name = "MobPlus" if sign_val > 0 else "MobMinus"
	root.collision_layer = 4
	root.collision_mask = 1 | 16
	root.z_index = 13
	root.set_script(load("res://entities/mobs/mob_glyph.gd"))
	root.set("sign_value", sign_val)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	col.shape = sh
	root.add_child(col)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.62, 0.62)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphSprite"
	spr.texture = load(glyph_tex_path)
	spr.scale = Vector2(0.22, 0.22) # ~84 px naked crisp STIX Two Math glyph!
	root.add_child(spr)

	var tele := Line2D.new()
	tele.name = "TelegraphLine"
	tele.width = 2.5
	tele.default_color = Color(0.95, 0.84, 0.54, 0.65)
	tele.visible = false
	root.add_child(tele)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()

	var a_tele := Animation.new()
	a_tele.length = 0.42
	var tr1: int = a_tele.add_track(Animation.TYPE_VALUE)
	a_tele.track_set_path(tr1, NodePath("GlyphSprite:scale"))
	a_tele.track_insert_key(tr1, 0.0, Vector2(0.22, 0.22))
	a_tele.track_insert_key(tr1, 0.24, Vector2(0.16, 0.28))
	a_tele.track_insert_key(tr1, 0.42, Vector2(0.28, 0.16))
	lib.add_animation("telegraph", a_tele)

	var a_chg := Animation.new()
	a_chg.length = 0.28
	var tr2: int = a_chg.add_track(Animation.TYPE_VALUE)
	a_chg.track_set_path(tr2, NodePath("GlyphSprite:scale"))
	a_chg.track_insert_key(tr2, 0.0, Vector2(0.30, 0.16))
	a_chg.track_insert_key(tr2, 0.28, Vector2(0.22, 0.22))
	lib.add_animation("charge", a_chg)

	var a_hurt := Animation.new()
	a_hurt.length = 0.16
	var tr3: int = a_hurt.add_track(Animation.TYPE_VALUE)
	a_hurt.track_set_path(tr3, NodePath("GlyphSprite:scale"))
	a_hurt.track_insert_key(tr3, 0.0, Vector2(0.29, 0.15))
	a_hurt.track_insert_key(tr3, 0.16, Vector2(0.22, 0.22))
	lib.add_animation("hurt", a_hurt)

	ap.add_animation_library("", lib)
	root.add_child(ap)

	_save_scene(root, path)


# -----------------------------------------------------------------------------
# 4. BOSS SCENE : L'ÉQUATION SOUVERAINE (GIANT NAKED SERIF GLYPHS — ZERO BOXES!)
# -----------------------------------------------------------------------------
func _build_boss_scene() -> void:
	var root := Node2D.new()
	root.name = "BossSovereignEquation"
	root.z_index = 15
	root.set_script(load("res://entities/boss/boss_sovereign_equation.gd"))

	# Subtle dashed telegraph columns / sweep rails
	for tname in ["TelegraphLine", "TelegraphLine2"]:
		var tl := Line2D.new()
		tl.name = tname
		tl.width = 3.0
		tl.default_color = Color(0.96, 0.84, 0.52, 0.55)
		tl.visible = false
		tl.z_index = -2
		root.add_child(tl)

	# Central Monumental '=' split into two physical blades (EqBarTop & EqBarBottom)
	var eq_core := Node2D.new()
	eq_core.name = "EqualsCore"
	eq_core.position = Vector2(800.0, 320.0)
	root.add_child(eq_core)

	var eq_glow := Sprite2D.new()
	eq_glow.name = "CoreGlow"
	eq_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	eq_glow.scale = Vector2(1.45, 1.15)
	eq_glow.modulate = Color(0.95, 0.86, 0.62, 0.34)
	eq_glow.material = _make_add_mat()
	eq_core.add_child(eq_glow)

	var bar_tex: Texture2D = load("res://assets/sprites/glyphs/glyph_equals_bar.png")
	for bspec in [["EqBarTop", -24.0], ["EqBarBottom", 24.0]]:
		var ba := Area2D.new()
		ba.name = bspec[0]
		ba.position = Vector2(0.0, bspec[1])
		ba.collision_layer = 4
		ba.collision_mask = 2
		var bcs := CollisionShape2D.new()
		bcs.name = "CollisionShape2D"
		var br := RectangleShape2D.new()
		br.size = Vector2(176.0, 26.0)
		bcs.shape = br
		ba.add_child(bcs)
		var bspr := Sprite2D.new()
		bspr.name = "BarSprite"
		bspr.texture = bar_tex
		bspr.scale = Vector2(0.38, 0.42)
		bspr.modulate = Color(1.18, 1.20, 1.26, 1.0)
		ba.add_child(bspr)
		eq_core.add_child(ba)

	# Left Naked Giant Term (+ x) — ZERO BOXES!
	var t_left := _make_boss_term("TermLeft", Vector2(565.0, 320.0),
		"res://assets/sprites/glyphs/glyph_plus.png",
		"res://assets/sprites/glyphs/glyph_x.png",
		Color(0.88, 0.92, 1.0, 0.36))
	root.add_child(t_left)

	# Right Naked Giant Term (− a) — ZERO BOXES!
	var t_right := _make_boss_term("TermRight", Vector2(1035.0, 320.0),
		"res://assets/sprites/glyphs/glyph_minus_gold.png",
		"res://assets/sprites/glyphs/glyph_a.png",
		Color(0.94, 0.80, 0.48, 0.40))
	root.add_child(t_right)

	# Naked Giant Satellite '2' (Phase 2 dive-bomber)
	var sat := Area2D.new()
	sat.name = "Satellite2"
	sat.position = Vector2(800.0, 178.0)
	sat.collision_layer = 4
	sat.collision_mask = 2
	var scs := CollisionShape2D.new()
	scs.name = "CollisionShape2D"
	var scir := CircleShape2D.new()
	scir.radius = 36.0
	scs.shape = scir
	sat.add_child(scs)
	var sglow := Sprite2D.new()
	sglow.name = "SoftGlow"
	sglow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	sglow.scale = Vector2(0.68, 0.68)
	sglow.modulate = Color(0.95, 0.82, 0.48, 0.42)
	sglow.material = _make_add_mat()
	sat.add_child(sglow)
	var sspr := Sprite2D.new()
	sspr.name = "GlyphSprite"
	sspr.texture = load("res://assets/sprites/glyphs/glyph_2.png")
	sspr.scale = Vector2(0.24, 0.24)
	sspr.modulate = Color(1.22, 1.14, 0.90, 1.0)
	sat.add_child(sspr)
	root.add_child(sat)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)

	_save_scene(root, "res://entities/boss/BossSovereignEquation.tscn")


func _make_boss_term(tname: String, pos: Vector2, sign_tex: String, var_tex: String, glow_col: Color) -> Area2D:
	var a := Area2D.new()
	a.name = tname
	a.position = pos
	a.collision_layer = 4
	a.collision_mask = 2

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(138.0, 108.0)
	cs.shape = sh
	a.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(1.15, 0.95)
	glow.modulate = glow_col
	glow.material = _make_add_mat()
	a.add_child(glow)

	var s_sign := Sprite2D.new()
	s_sign.name = "SignSprite"
	s_sign.texture = load(sign_tex)
	s_sign.position = Vector2(-46.0, 0.0)
	s_sign.scale = Vector2(0.24, 0.24)
	s_sign.modulate = Color(1.16, 1.18, 1.24, 1.0)
	a.add_child(s_sign)

	var s_var := Sprite2D.new()
	s_var.name = "VarSprite"
	s_var.texture = load(var_tex)
	s_var.position = Vector2(32.0, -2.0)
	s_var.scale = Vector2(0.32, 0.32) # Monumental ~122 px naked serif variable!
	s_var.modulate = Color(1.18, 1.18, 1.22, 1.0)
	a.add_child(s_var)

	return a


# -----------------------------------------------------------------------------
# 5. MAIN SPRINT 1 ARENA (ArenaCombatLab.tscn — 1600x760 Sculpted Arena + Glow HDR)
# -----------------------------------------------------------------------------
func _build_arena_scene() -> void:
	var root := Node2D.new()
	root.name = "ArenaCombatLab"
	root.set_script(load("res://arenas/arena_combat_lab.gd"))

	# 1. WorldEnvironment with refined HDR Glow (smooth soft bloom, zero washout!)
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.52
	env.glow_strength = 0.88
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.03
	env.glow_hdr_scale = 1.6
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.55)
	env.set_glow_level(2, 0.85)
	env.set_glow_level(3, 0.45)
	env.set_glow_level(4, 0.20)
	world_env.environment = env
	root.add_child(world_env)

	# 2. Core Juice & Harmonic Audio Engine
	var juice := Node.new()
	juice.name = "ArenaJuice"
	juice.set_script(load("res://core/arena_juice.gd"))
	root.add_child(juice)

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	# 3. Atmospheric Background Shader Layer + Discrete Algebra Parallax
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

	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.10)
	p_far.z_index = -6
	var p_far_spr := Sprite2D.new()
	p_far_spr.name = "AlgebraFar"
	p_far_spr.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	p_far_spr.centered = false
	p_far.add_child(p_far_spr)
	root.add_child(p_far)

	var p_mid := Parallax2D.new()
	p_mid.name = "ParallaxMid"
	p_mid.scroll_scale = Vector2(0.32, 0.18)
	p_mid.z_index = -4
	var p_mid_spr := Sprite2D.new()
	p_mid_spr.name = "AlgebraMid"
	p_mid_spr.texture = load("res://assets/sprites/bg/bg_algebra_mid.png")
	p_mid_spr.centered = false
	p_mid.add_child(p_mid_spr)
	root.add_child(p_mid)

	# 4. Sculpted Obsidian/Chalk TileMapLayer (2x supersampled 128x128 atlas -> crisp 64x64 world grid!)
	var tilemap := TileMapLayer.new()
	tilemap.name = "ArenaTileMap"
	tilemap.scale = Vector2(0.5, 0.5) # 128px source tile * 0.5 = 64px world cell @ 2x crisp supersampling!
	tilemap.tile_set = _build_sculpted_tileset()
	tilemap.z_index = 2
	_paint_arena_layout(tilemap)
	root.add_child(tilemap)

	# 5. Native Surfable Mathematical Parabola Curve (Path2D + sampled CollisionPolygon2D + luminous Line2D)
	var curve_root := _build_surfable_parabola()
	root.add_child(curve_root)

	# 6. Entities Layer + Instanced Hero
	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	hero_inst.name = "Hero"
	hero_inst.position = Vector2(360.0, 610.0)
	entities.add_child(hero_inst)

	# 7. Screen-space Shockwave PostFX Layer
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

	# 8. Minimal Diegetic HUD (ZERO menus, ZERO notebook, clean tactical readability)
	var hud := _build_minimal_hud()
	root.add_child(hud)

	_save_scene(root, "res://arenas/ArenaCombatLab.tscn")


func _build_sculpted_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(128, 128)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/sprites/tileset/tileset_obsidian_chalk.png")
	src.texture_region_size = Vector2i(128, 128)
	# Must register source on TileSet BEFORE adding physics polygons to TileData!
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, 64), Vector2(-64, 64)
	])
	var thin_slab := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, -10), Vector2(-64, -10)
	])
	var ramp_up := PackedVector2Array([
		Vector2(-64, 64), Vector2(64, 64), Vector2(64, -64)
	])
	var ramp_down := PackedVector2Array([
		Vector2(-64, 64), Vector2(64, 64), Vector2(-64, -64)
	])

	for row in range(4):
		for col in range(4):
			var coords := Vector2i(col, row)
			src.create_tile(coords)
			var td: TileData = src.get_tile_data(coords, 0)
			if row == 0 or row == 1:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)
			elif row == 2:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, thin_slab)
			elif row == 3 and col == 2:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, ramp_up)
			elif row == 3 and col == 3:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, ramp_down)
			# (0,3) & (1,3) are non-colliding architectural background pillars!

	return ts


func _paint_arena_layout(tm: TileMapLayer) -> void:
	# Grid is 25 cols (0..24 => 0..1600px) x 12 rows (0..11 => 0..768px)
	# Floor at row 10 (y = 640px) & deep fill at row 11
	for x in range(1, 24):
		var top_tile := Vector2i(3, 0) if (x % 5 == 0) else Vector2i(1, 0)
		tm.set_cell(Vector2i(x, 10), 0, top_tile)
		tm.set_cell(Vector2i(x, 11), 0, Vector2i(1, 1))

	# High sculpted Left & Right wall-jump boundaries (x = 0 and x = 24)
	for y in range(0, 12):
		var left_wall := Vector2i(3, 1) if (y >= 4 and y <= 8) else Vector2i(2, 1)
		var right_wall := Vector2i(3, 1) if (y >= 4 and y <= 8) else Vector2i(0, 1)
		tm.set_cell(Vector2i(0, y), 0, left_wall)
		tm.set_cell(Vector2i(24, y), 0, right_wall)

	# Decorative fluted monolith pillars neatly supporting the elevated left/right platforms (rows 8..9)
	for px in [4, 20]:
		for py in range(8, 10):
			tm.set_cell(Vector2i(px, py), 0, Vector2i(0, 3))

	# Elevated Left Tactical Platform (row 7 -> y = 448px, x = 3..6)
	tm.set_cell(Vector2i(3, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(4, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(5, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(6, 7), 0, Vector2i(2, 2))

	# Elevated Right Tactical Platform (row 7 -> y = 448px, x = 18..21)
	tm.set_cell(Vector2i(18, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(19, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(20, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(21, 7), 0, Vector2i(2, 2))

	# High Flanking Perches (row 4 -> y = 256px, leaving the center void 100% clear for Sovereign '='!)
	tm.set_cell(Vector2i(1, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(2, 4), 0, Vector2i(2, 2))
	tm.set_cell(Vector2i(22, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(23, 4), 0, Vector2i(2, 2))


func _build_surfable_parabola() -> Node2D:
	## Vraie courbe mathématique surfable : Path2D + CollisionPolygon2D + Line2D lumineux à largeur variable.
	var holder := Node2D.new()
	holder.name = "SurfableCurve"
	holder.z_index = 4

	var path := Path2D.new()
	path.name = "ParabolaPath"
	var curve := Curve2D.new()
	# Smooth symmetric launch-parabola bridging left floor (520, 640) -> gentle crest (800, 566) -> right floor (1080, 640)
	var samples: int = 28
	var pts := PackedVector2Array()
	for i in range(samples + 1):
		var u: float = float(i) / float(samples) # 0..1
		var x: float = lerpf(512.0, 1088.0, u)
		var norm: float = (u - 0.5) * 2.0 # -1..+1
		var y: float = 640.0 - 76.0 * (1.0 - norm * norm)
		var p := Vector2(x, y)
		curve.add_point(p)
		pts.append(p)
	path.curve = curve
	holder.add_child(path)

	# Solid physics curve surface (group "surfable_curve" triggers tangential momentum boost!)
	var body := StaticBody2D.new()
	body.name = "CurveBody"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("surfable_curve")
	var poly := CollisionPolygon2D.new()
	poly.name = "CollisionPolygon2D"
	var poly_pts := PackedVector2Array()
	for p in pts:
		poly_pts.append(p)
	poly_pts.append(Vector2(1088.0, 650.0))
	poly_pts.append(Vector2(512.0, 650.0))
	poly.polygon = poly_pts
	body.add_child(poly)
	holder.add_child(body)

	# Subtle dark obsidian body under the curve (Polygon2D with clean alpha)
	var fill := Polygon2D.new()
	fill.name = "CurveFill"
	fill.polygon = poly_pts
	fill.color = Color(0.045, 0.060, 0.102, 0.92)
	holder.add_child(fill)

	# Glowing variable-width chalk top rail + soft pale-gold under-chord
	var line_gold := Line2D.new()
	line_gold.name = "CurveGoldUnder"
	line_gold.points = pts
	line_gold.width = 7.5
	line_gold.default_color = Color(0.95, 0.82, 0.50, 0.36)
	line_gold.position = Vector2(0.0, 3.0)
	line_gold.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line_gold)

	var line := Line2D.new()
	line.name = "CurveChalkLine"
	line.points = pts
	line.width = 4.6
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.5, 1.15))
	wc.add_point(Vector2(1.0, 0.55))
	line.width_curve = wc
	line.default_color = Color(1.18, 1.22, 1.30, 1.0) # Slight HDR > 1.0 for buttery WorldEnvironment bloom!
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	holder.add_child(line)

	return holder


func _build_minimal_hud() -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 20

	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)

	# Top-left minimal diegetic core readout
	var tl := Control.new()
	tl.name = "TopLeft"
	tl.position = Vector2(26.0, 20.0)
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

	var res_bg := ColorRect.new()
	res_bg.name = "ResonanceBg"
	res_bg.position = Vector2(0.0, 49.0)
	res_bg.size = Vector2(186.0, 5.0)
	res_bg.color = Color(0.14, 0.17, 0.24, 0.78)
	tl.add_child(res_bg)

	var res_fill := ColorRect.new()
	res_fill.name = "ResonanceFill"
	res_fill.size = Vector2(0.0, 5.0)
	res_fill.color = DomainRegistry.COLOR_CHALK
	res_bg.add_child(res_fill)

	# Top-center diegetic Boss HP + Equilibrium Needle Bar (hidden unless Boss active)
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

	# Transient Status Banner (fades smoothly)
	var banner := Label.new()
	banner.name = "StatusBanner"
	banner.position = Vector2(340.0, 74.0)
	banner.size = Vector2(600.0, 32.0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.text = ""
	banner.visible = false
	banner.add_theme_font_override("font", font_text)
	banner.add_theme_font_size_override("font_size", 18)
	banner.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(banner)

	# Whisper-quiet bottom control bar (PC Clavier+Souris & quick F1/F2/R iteration)
	var hint := Label.new()
	hint.name = "ControlsHint"
	hint.position = Vector2(24.0, 688.0)
	hint.size = Vector2(1232.0, 24.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "ZQSD/Flèches Déplacer  ·  Espace Saut/Pogo  ·  Shift Dash  ·  ClicG/J Attaque  ·  ClicD/K Parade 3A  ·  E Impulsion 3C  ·  F/A Construction =  ·  [F1] Mobs  [F2] Boss  [R] Reset"
	hint.add_theme_font_override("font", font_text)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.44))
	hud.add_child(hint)

	return hud
