extends SceneTree

## Générateur natif Godot 4.7 — Sprint 1.5 (P0 → P3).
## Reconstruit toutes les scènes Voie A avec :
##   - P0 : Mobs articulés (Le Bélier-Somme + / Le Faucheur-Inverseur −) & Titan L'Équation Souveraine
##   - P1 : Calibrage HDR WorldEnvironment (threshold 1.15, glow soyeux, zéro jaune fluo) & 0 serif fin
##   - P2 : Héros 512x512 anti-crénelé, pose idle d'escrimeur relâchée, cape Line2D souple
##   - P3 : Sol obsidienne monolithique, bord gauche propre (limit_left=64), parallaxe douce, aide masquée par défaut

const FONT_MATH_PATH := "res://assets/fonts/STIXTwoMath-Regular.ttf"
const FONT_TEXT_PATH := "res://assets/fonts/STIXTwoText-Regular.ttf"


func _init() -> void:
	print("=== GODOT 4 SCENE BUILDER (SPRINT 1.5b — P0..P3 + ZERO LEAKS) ===")
	_build_annihilation_scene()
	_build_impulse_wave_scene()
	_build_minus_orb_projectile_scene()
	_build_construction_equality_scene()
	_build_hero_scene()
	_build_mob_plus_scene()
	_build_mob_minus_scene()
	_build_boss_scene()
	_build_arena_scene()
	print("=== ALL 9 SPRINT 1.5b SCENES SAVED CLEANLY ===")
	quit(0)


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		# CRITIQUE : ne JAMAIS descendre dans une sous-scène instanciée (ex: Hero.tscn),
		# sinon PackedScene.pack() duplique ses enfants et crée des fuites ObjectDB/RID !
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


# -----------------------------------------------------------------------------
# 1. VFX SCENES (AnnihilationZero 0 serif fin, ImpulseWave, ConstructionEquality)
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
	root.collision_mask = 1 | 4 | 8 | 16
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
	glow.scale = Vector2(0.42, 0.42)
	glow.modulate = Color(0.86, 0.74, 0.49, 0.42)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphSprite"
	spr.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	spr.scale = Vector2(0.15, 0.15)
	root.add_child(spr)

	_save_scene(root, "res://entities/vfx/ImpulseWave.tscn")


func _build_minus_orb_projectile_scene() -> void:
	var root := Area2D.new()
	root.name = "MinusOrbProjectile"
	root.collision_layer = 8
	root.collision_mask = 1 | 2 | 4 | 16
	root.z_index = 17
	root.set_script(load("res://entities/vfx/minus_orb_projectile.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 22.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.38, 0.38)
	glow.modulate = Color(0.88, 0.76, 0.50, 0.42)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var ring := Sprite2D.new()
	ring.name = "RingSprite"
	ring.texture = load("res://assets/sprites/mobs/mob_minus_ring.png")
	ring.scale = Vector2(0.14, 0.14)
	root.add_child(ring)

	var orb := Sprite2D.new()
	orb.name = "OrbSprite"
	orb.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	orb.scale = Vector2(0.13, 0.13)
	root.add_child(orb)

	_save_scene(root, "res://entities/vfx/MinusOrbProjectile.tscn")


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
	sh.size = Vector2(154.0, 26.0)
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.90, 0.32)
	glow.modulate = Color(0.86, 0.74, 0.49, 0.32)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var bar_tex: Texture2D = load("res://assets/sprites/boss/boss_eq_blade.png")
	var bar_top := Sprite2D.new()
	bar_top.name = "BarTop"
	bar_top.texture = bar_tex
	bar_top.position = Vector2(0.0, -9.0)
	bar_top.scale = Vector2(0.32, 0.28)
	root.add_child(bar_top)

	var bar_bot := Sprite2D.new()
	bar_bot.name = "BarBottom"
	bar_bot.texture = bar_tex
	bar_bot.position = Vector2(0.0, 9.0)
	bar_bot.scale = Vector2(0.32, 0.28)
	root.add_child(bar_bot)

	var link := Line2D.new()
	link.name = "LinkLine"
	link.width = 2.2
	link.default_color = Color(0.86, 0.74, 0.49, 0.70)
	link.visible = false
	root.add_child(link)

	var reflect := Area2D.new()
	reflect.name = "ReflectArea"
	reflect.collision_layer = 16
	reflect.collision_mask = 4 | 8
	var rcs := CollisionShape2D.new()
	rcs.name = "CollisionShape2D"
	var rsh := RectangleShape2D.new()
	rsh.size = Vector2(170.0, 48.0)
	rcs.shape = rsh
	reflect.add_child(rcs)
	root.add_child(reflect)

	_save_scene(root, "res://entities/vfx/ConstructionEquality.tscn")


# -----------------------------------------------------------------------------
# 2. HERO SCENE (V1.2 · Méthode Dead Cells : AnimatedSprite2D 3D->2D Blender Cycles, zéro Skeleton2D/CapeLine !)
# -----------------------------------------------------------------------------
func _build_hero_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var specs: Array = [
		["idle", "hero_idle_strip.png", 4, 6.5, true],
		["run", "hero_run_strip.png", 6, 12.0, true],
		["jump_rise", "hero_jump_rise_strip.png", 2, 10.0, false],
		["fall", "hero_fall_strip.png", 2, 8.0, true],
		["wall_slide", "hero_wall_slide_strip.png", 1, 8.0, true],
		["dash", "hero_dash_strip.png", 1, 14.0, false],
		["attack_1", "hero_attack1_strip.png", 2, 14.0, false],
		["attack_2", "hero_attack2_strip.png", 2, 14.0, false],
		["attack_3", "hero_attack3_strip.png", 2, 11.0, false],
		["pogo_down", "hero_pogo_strip.png", 2, 14.0, false],
		["parry", "hero_parry_strip.png", 1, 10.0, false],
		["hurt", "hero_hurt_strip.png", 1, 10.0, false],
	]
	for sp in specs:
		var aname: String = str(sp[0])
		var fname: String = str(sp[1])
		var n: int = int(sp[2])
		var fps: float = float(sp[3])
		var loop_flag: bool = bool(sp[4])
		sf.add_animation(aname)
		sf.set_animation_speed(aname, fps)
		sf.set_animation_loop(aname, loop_flag)
		var strip_tex: Texture2D = load("res://assets/sprites/hero_sheet/%s" % fname)
		for fi in range(n):
			var atlas := AtlasTexture.new()
			atlas.atlas = strip_tex
			atlas.region = Rect2(float(fi * 256), 0.0, 256.0, 256.0)
			sf.add_frame(aname, atlas)
	return sf


func _build_hero_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "Hero"
	root.collision_layer = 2
	root.collision_mask = 1 | 16
	root.floor_max_angle = deg_to_rad(52.0)
	root.floor_snap_length = 18.0
	root.z_index = 14
	root.set_script(load("res://entities/hero/hero_controller.gd"))

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.position = Vector2(0.0, -31.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 62.0
	col.shape = cap
	root.add_child(col)

	# V1.2c Séparation VFX : Epure 2C uniquement en éclat périphérique discret quand une propriété est chargée
	var epure := Sprite2D.new()
	epure.name = "Epure2C"
	epure.texture = load("res://assets/sprites/epures/epure_algebra_action.png")
	epure.position = Vector2(0.0, -40.0)
	epure.scale = Vector2(0.48, 0.48)
	epure.modulate = Color(0.92, 0.80, 0.52, 0.42)
	epure.material = _make_add_mat()
	epure.visible = false
	epure.z_index = -1
	root.add_child(epure)

	# ParryGuard3A net et centré, effacé instantanément sur attaque
	var parry := Sprite2D.new()
	parry.name = "ParryGuard3A"
	parry.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
	parry.position = Vector2(0.0, -38.0)
	parry.scale = Vector2(0.36, 0.36)
	parry.material = _make_add_mat()
	parry.visible = false
	parry.z_index = 6
	root.add_child(parry)

	var tether := Line2D.new()
	tether.name = "AbsorptionTether"
	tether.width = 3.0
	tether.default_color = Color(0.90, 0.78, 0.50, 0.90)
	tether.visible = false
	tether.z_index = 8
	root.add_child(tether)

	# Touche A V1.2c : traînée principale confiée aux gouttes & volutes d'encre noire mate (épaules + talons)
	var ink_pts := GPUParticles2D.new()
	ink_pts.name = "InkWispsParticles"
	ink_pts.position = Vector2(0.0, -40.0)
	ink_pts.amount = 44
	ink_pts.lifetime = 0.48
	ink_pts.preprocess = 0.25
	ink_pts.local_coords = false
	ink_pts.texture = load("res://assets/sprites/vfx/particle_ink_drop.png")
	ink_pts.z_index = 1
	var imat := ParticleProcessMaterial.new()
	imat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	imat.emission_box_extents = Vector3(13.0, 30.0, 0.0)
	imat.direction = Vector3(-1.0, -0.30, 0.0)
	imat.spread = 46.0
	imat.gravity = Vector3(0.0, -28.0, 0.0)
	imat.damping_min = 35.0
	imat.damping_max = 80.0
	imat.initial_velocity_min = 12.0
	imat.initial_velocity_max = 46.0
	imat.angular_velocity_min = -140.0
	imat.angular_velocity_max = 140.0
	imat.scale_min = 0.06
	imat.scale_max = 0.17
	var igrad := Gradient.new()
	igrad.offsets = PackedFloat32Array([0.0, 0.40, 0.76, 1.0])
	igrad.colors = PackedColorArray([
		Color(0.03, 0.04, 0.07, 0.90),
		Color(0.07, 0.09, 0.14, 0.64),
		Color(0.18, 0.22, 0.30, 0.24),
		Color(0.55, 0.62, 0.74, 0.0),
	])
	var igtex := GradientTexture1D.new()
	igtex.gradient = igrad
	imat.color_ramp = igtex
	ink_pts.process_material = imat
	root.add_child(ink_pts)

	# 2 rubans calligraphiques courts & souples en S (-45 % longueur vs V1.2b, pointe fine)
	for rspec in [["InkRibbonUpper", 4.6], ["InkRibbonLower", 3.4]]:
		var rib := Line2D.new()
		rib.name = rspec[0]
		rib.top_level = true
		rib.z_index = 13
		rib.width = float(rspec[1])
		rib.joint_mode = Line2D.LINE_JOINT_ROUND
		rib.begin_cap_mode = Line2D.LINE_CAP_ROUND
		rib.end_cap_mode = Line2D.LINE_CAP_ROUND
		rib.antialiased = true
		var rwc := Curve.new()
		rwc.add_point(Vector2(0.0, 0.95))
		rwc.add_point(Vector2(0.22, 0.88))
		rwc.add_point(Vector2(0.55, 0.38))
		rwc.add_point(Vector2(0.82, 0.12))
		rwc.add_point(Vector2(1.0, 0.0))
		rib.width_curve = rwc
		var rg := Gradient.new()
		rg.offsets = PackedFloat32Array([0.0, 0.48, 0.80, 1.0])
		rg.colors = PackedColorArray([
			Color(0.028, 0.036, 0.062, 0.94),
			Color(0.070, 0.088, 0.138, 0.76),
			Color(0.240, 0.290, 0.400, 0.32),
			Color(0.680, 0.750, 0.860, 0.0),
		])
		rib.gradient = rg
		root.add_child(rib)

	# RigRoot gère UNIQUEMENT le flip horizontal (scale.x = facing)
	var rig := Node2D.new()
	rig.name = "RigRoot"
	root.add_child(rig)

	# VisualSquash gère UNIQUEMENT le squash d'atterrissage (zéro écrasement de facing !)
	var vsq := Node2D.new()
	vsq.name = "VisualSquash"
	rig.add_child(vsq)

	var body_glow := Sprite2D.new()
	body_glow.name = "BodyBackGlow"
	body_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	body_glow.position = Vector2(0.0, -38.0)
	body_glow.scale = Vector2(0.62, 0.74)
	body_glow.modulate = Color(0.76, 0.86, 1.0, 0.28)
	body_glow.material = _make_add_mat()
	body_glow.z_index = -2
	vsq.add_child(body_glow)

	var frames_2b: SpriteFrames = _build_hero_sprite_frames()
	ResourceSaver.save(frames_2b, "res://entities/hero/hero_frames_2b_pure.tres")
	root.set("frames_2b_pure", load("res://entities/hero/hero_frames_2b_pure.tres"))
	root.set("frames_2c_resolved", null)

	var anim_spr := AnimatedSprite2D.new()
	anim_spr.name = "HeroSprite"
	anim_spr.sprite_frames = load("res://entities/hero/hero_frames_2b_pure.tres")
	anim_spr.animation = &"idle"
	anim_spr.centered = false
	# Pivot pieds verrouillé exactement à (128, 224) dans chaque cellule 256x256 !
	anim_spr.offset = Vector2(-128.0, -224.0)
	anim_spr.scale = Vector2(0.45, 0.45)
	anim_spr.z_index = 2
	vsq.add_child(anim_spr)

	var core_glow := Sprite2D.new()
	core_glow.name = "CoreGlow"
	core_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	core_glow.position = Vector2(4.0, -78.0)
	core_glow.scale = Vector2(0.20, 0.20)
	core_glow.modulate = Color(0.86, 0.92, 1.0, 0.24)
	core_glow.material = _make_add_mat()
	core_glow.z_index = 3
	vsq.add_child(core_glow)

	var core_sym := Label.new()
	core_sym.name = "CoreSymbol"
	core_sym.position = Vector2(-8.0, -90.0)
	core_sym.size = Vector2(24.0, 24.0)
	core_sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	core_sym.add_theme_font_override("font", load(FONT_MATH_PATH))
	core_sym.add_theme_font_size_override("font_size", 14)
	core_sym.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	core_sym.z_index = 4
	vsq.add_child(core_sym)

	# Conservé caché : les 4 strips 2D d'attaque portent désormais 100 % des croissants d'encre blanche sans doublon !
	var slash_up := Sprite2D.new()
	slash_up.name = "SlashUpSmear"
	slash_up.visible = false
	slash_up.z_index = 6
	rig.add_child(slash_up)

	var atk_area := Area2D.new()
	atk_area.name = "AttackArea"
	atk_area.position = Vector2(54.0, -32.0)
	atk_area.collision_layer = 0
	atk_area.collision_mask = 4 | 8 | 16
	atk_area.monitoring = false
	var acs := CollisionShape2D.new()
	acs.name = "CollisionShape2D"
	var ash := RectangleShape2D.new()
	ash.size = Vector2(106.0, 82.0)
	acs.shape = ash
	atk_area.add_child(acs)
	rig.add_child(atk_area)

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position = Vector2(0.0, -56.0)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 64
	cam.limit_top = 0
	cam.limit_right = 1536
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

	# 1. IDLE (P2: Posture d'escrimeur/voyageur relâchée et charismatique — bras le long du corps, JAMAIS levés en V!)
	var a_idle := Animation.new()
	a_idle.length = 1.4
	a_idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_idle, HIP, [[0.0, Vector2(0, -33)], [0.7, Vector2(0, -31.8)], [1.4, Vector2(0, -33)]])
	_add_rot_track(a_idle, TORSO, [[0.0, 5], [0.7, 7.5], [1.4, 5]])
	_add_rot_track(a_idle, HEAD, [[0.0, -3], [0.7, 1], [1.4, -3]])
	# Bras avant détendu légèrement en garde basse, bras arrière relâché le long du flanc
	_add_rot_track(a_idle, AFU, [[0.0, 12], [0.7, 16], [1.4, 12]])
	_add_rot_track(a_idle, AFL, [[0.0, -22], [0.7, -26], [1.4, -22]])
	_add_rot_track(a_idle, ABU, [[0.0, 18], [0.7, 22], [1.4, 18]])
	_add_rot_track(a_idle, ABL, [[0.0, -10], [0.7, -14], [1.4, -10]])
	_add_rot_track(a_idle, LFU, [[0.0, -14], [0.7, -16], [1.4, -14]])
	_add_rot_track(a_idle, LFL, [[0.0, 15], [0.7, 18], [1.4, 15]])
	_add_rot_track(a_idle, LBU, [[0.0, 14], [0.7, 16], [1.4, 14]])
	_add_rot_track(a_idle, LBL, [[0.0, 6], [0.7, 8], [1.4, 6]])
	lib.add_animation("idle", a_idle)

	# 2. RUN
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

	# 3. JUMP RISE
	var a_jump := Animation.new()
	a_jump.length = 0.25
	_add_pos_track(a_jump, HIP, [[0.0, Vector2(0, -34)], [0.25, Vector2(0, -36)]])
	_add_rot_track(a_jump, TORSO, [[0.0, 12], [0.25, 8]])
	_add_rot_track(a_jump, LFU, [[0.0, -52], [0.25, -62]])
	_add_rot_track(a_jump, LFL, [[0.0, 74], [0.25, 82]])
	_add_rot_track(a_jump, LBU, [[0.0, 16], [0.25, 22]])
	_add_rot_track(a_jump, LBL, [[0.0, 24], [0.25, 32]])
	_add_rot_track(a_jump, AFU, [[0.0, -32], [0.25, -42]])
	_add_rot_track(a_jump, ABU, [[0.0, 32], [0.25, 42]])
	lib.add_animation("jump_rise", a_jump)

	# 4. FALL
	var a_fall := Animation.new()
	a_fall.length = 0.3
	_add_rot_track(a_fall, TORSO, [[0.0, -6], [0.3, -10]])
	_add_rot_track(a_fall, LFU, [[0.0, -24], [0.3, -18]])
	_add_rot_track(a_fall, LFL, [[0.0, 32], [0.3, 24]])
	_add_rot_track(a_fall, LBU, [[0.0, 28], [0.3, 34]])
	_add_rot_track(a_fall, LBL, [[0.0, 38], [0.3, 46]])
	_add_rot_track(a_fall, AFU, [[0.0, -56], [0.3, -66]])
	_add_rot_track(a_fall, ABU, [[0.0, 48], [0.3, 56]])
	lib.add_animation("fall", a_fall)

	# 5. WALL SLIDE
	var a_wall := Animation.new()
	a_wall.length = 0.25
	_add_rot_track(a_wall, TORSO, [[0.0, -14], [0.25, -14]])
	_add_rot_track(a_wall, AFU, [[0.0, -82], [0.25, -82]])
	_add_rot_track(a_wall, AFL, [[0.0, -18], [0.25, -18]])
	_add_rot_track(a_wall, LFU, [[0.0, -45], [0.25, -45]])
	_add_rot_track(a_wall, LFL, [[0.0, 62], [0.25, 62]])
	lib.add_animation("wall_slide", a_wall)

	# 6. DASH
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

	# 7-9. ATTACKS 1, 2, 3
	var a_atk1 := Animation.new()
	a_atk1.length = 0.18
	_add_rot_track(a_atk1, TORSO, [[0.0, -22], [0.05, 32], [0.12, 26], [0.18, 6]])
	_add_rot_track(a_atk1, AFU, [[0.0, -110], [0.05, -18], [0.12, 34], [0.18, 12]])
	_add_rot_track(a_atk1, AFL, [[0.0, -52], [0.05, 10], [0.12, -16], [0.18, -22]])
	_add_rot_track(a_atk1, ABU, [[0.0, 38], [0.05, 58], [0.18, 18]])
	_add_rot_track(a_atk1, LFU, [[0.0, -28], [0.05, -44], [0.18, -14]])
	_add_rot_track(a_atk1, LBU, [[0.0, 26], [0.05, 42], [0.18, 14]])
	lib.add_animation("attack_1", a_atk1)

	var a_atk2 := Animation.new()
	a_atk2.length = 0.18
	_add_rot_track(a_atk2, TORSO, [[0.0, 26], [0.05, -18], [0.12, -12], [0.18, 5]])
	_add_rot_track(a_atk2, AFU, [[0.0, 48], [0.05, -124], [0.12, -96], [0.18, 12]])
	_add_rot_track(a_atk2, AFL, [[0.0, -18], [0.05, -14], [0.18, -22]])
	_add_rot_track(a_atk2, ABU, [[0.0, -30], [0.05, 46], [0.18, 18]])
	lib.add_animation("attack_2", a_atk2)

	var a_atk3 := Animation.new()
	a_atk3.length = 0.22
	_add_pos_track(a_atk3, HIP, [[0.0, Vector2(-4, -31)], [0.06, Vector2(8, -33)], [0.22, Vector2(0, -33)]])
	_add_rot_track(a_atk3, TORSO, [[0.0, -34], [0.06, 44], [0.14, 34], [0.22, 5]])
	_add_rot_track(a_atk3, AFU, [[0.0, -138], [0.06, -42], [0.14, 42], [0.22, 12]])
	_add_rot_track(a_atk3, ABU, [[0.0, -112], [0.06, -24], [0.14, 52], [0.22, 18]])
	_add_rot_track(a_atk3, LFU, [[0.0, -24], [0.06, -54], [0.22, -14]])
	_add_rot_track(a_atk3, LBU, [[0.0, 20], [0.06, 52], [0.22, 14]])
	lib.add_animation("attack_3", a_atk3)

	# 10. POGO DOWN
	var a_pogo := Animation.new()
	a_pogo.length = 0.18
	_add_rot_track(a_pogo, TORSO, [[0.0, 26], [0.06, 42], [0.18, 10]])
	_add_rot_track(a_pogo, AFU, [[0.0, -24], [0.06, 26], [0.18, -28]])
	_add_rot_track(a_pogo, LFU, [[0.0, -56], [0.06, -34], [0.18, -44]])
	_add_rot_track(a_pogo, LFL, [[0.0, 74], [0.06, 42], [0.18, 60]])
	lib.add_animation("pogo_down", a_pogo)

	# 11. PARRY 3A
	var a_parry := Animation.new()
	a_parry.length = 0.24
	_add_rot_track(a_parry, TORSO, [[0.0, -16], [0.08, -12], [0.24, 5]])
	_add_rot_track(a_parry, AFU, [[0.0, -78], [0.12, -72], [0.24, 12]])
	_add_rot_track(a_parry, AFL, [[0.0, -48], [0.12, -44], [0.24, -22]])
	_add_rot_track(a_parry, ABU, [[0.0, -56], [0.12, -52], [0.24, 18]])
	lib.add_animation("parry", a_parry)

	# 12. HURT
	var a_hurt := Animation.new()
	a_hurt.length = 0.22
	_add_rot_track(a_hurt, TORSO, [[0.0, -34], [0.12, -26], [0.22, 5]])
	_add_rot_track(a_hurt, HEAD, [[0.0, -28], [0.22, 0]])
	_add_rot_track(a_hurt, AFU, [[0.0, -95], [0.22, 12]])
	_add_rot_track(a_hurt, ABU, [[0.0, 74], [0.22, 18]])
	lib.add_animation("hurt", a_hurt)


# -----------------------------------------------------------------------------
# 3. P0 ARTICULATED MOBS (Le Bélier-Somme '+' & Le Faucheur-Inverseur '−')
# -----------------------------------------------------------------------------
func _build_mob_plus_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "MobPlus"
	root.collision_layer = 4
	root.collision_mask = 1 | 16
	root.z_index = 13
	root.set_script(load("res://entities/mobs/mob_glyph.gd"))
	root.set("sign_value", 1)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	col.shape = sh
	root.add_child(col)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.58, 0.58)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var pivot := Node2D.new()
	pivot.name = "BodyPivot"
	pivot.position = Vector2(0.0, -10.0)
	root.add_child(pivot)

	# 2 ailes-lames latérales articulées qui se replient en télégraphie et s'étirent à la charge !
	var wing_tex: Texture2D = load("res://assets/sprites/mobs/mob_plus_wing.png")
	var wing_l := Sprite2D.new()
	wing_l.name = "WingLeft"
	wing_l.texture = wing_tex
	wing_l.position = Vector2(-4.0, 0.0)
	wing_l.scale = Vector2(-0.24, 0.24)
	pivot.add_child(wing_l)

	var wing_r := Sprite2D.new()
	wing_r.name = "WingRight"
	wing_r.texture = wing_tex
	wing_r.position = Vector2(4.0, 0.0)
	wing_r.scale = Vector2(0.24, 0.24)
	pivot.add_child(wing_r)

	# Pilier-épée central avec cœur losange creux lumineux
	var core := Sprite2D.new()
	core.name = "GlyphSprite"
	core.texture = load("res://assets/sprites/mobs/mob_plus_core.png")
	core.scale = Vector2(0.25, 0.25)
	core.z_index = 2
	pivot.add_child(core)

	var tele := Line2D.new()
	tele.name = "TelegraphLine"
	tele.width = 2.2
	tele.default_color = Color(0.92, 0.95, 1.0, 0.68)
	tele.visible = false
	root.add_child(tele)

	root.add_child(_build_mob_anim_player())
	_save_scene(root, "res://entities/mobs/MobPlus.tscn")


func _build_mob_minus_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "MobMinus"
	root.collision_layer = 4
	root.collision_mask = 1 | 16
	root.z_index = 13
	root.set_script(load("res://entities/mobs/mob_glyph.gd"))
	root.set("sign_value", -1)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	col.shape = sh
	root.add_child(col)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.60, 0.60)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var pivot := Node2D.new()
	pivot.name = "BodyPivot"
	pivot.position = Vector2(0.0, -10.0)
	root.add_child(pivot)

	# Anneau orbital tournoyant en or champagne & argent
	var ring := Sprite2D.new()
	ring.name = "OrbitalRing"
	ring.texture = load("res://assets/sprites/mobs/mob_minus_ring.png")
	ring.scale = Vector2(0.24, 0.24)
	pivot.add_child(ring)

	# Lame horizontale rapace en encre noire et tranchant or champagne
	var blade := Sprite2D.new()
	blade.name = "GlyphSprite"
	blade.texture = load("res://assets/sprites/mobs/mob_minus_blade.png")
	blade.scale = Vector2(0.26, 0.26)
	blade.z_index = 2
	pivot.add_child(blade)

	var tele := Line2D.new()
	tele.name = "TelegraphLine"
	tele.width = 2.2
	tele.default_color = Color(0.86, 0.74, 0.49, 0.62)
	tele.visible = false
	root.add_child(tele)

	root.add_child(_build_mob_anim_player())
	_save_scene(root, "res://entities/mobs/MobMinus.tscn")


func _build_mob_anim_player() -> AnimationPlayer:
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()

	var a_tele := Animation.new()
	a_tele.length = 0.44
	var tr1: int = a_tele.add_track(Animation.TYPE_VALUE)
	a_tele.track_set_path(tr1, NodePath("BodyPivot:scale"))
	a_tele.track_insert_key(tr1, 0.0, Vector2(1.0, 1.0))
	a_tele.track_insert_key(tr1, 0.24, Vector2(0.76, 1.24))
	a_tele.track_insert_key(tr1, 0.44, Vector2(1.26, 0.76))
	lib.add_animation("telegraph", a_tele)

	var a_chg := Animation.new()
	a_chg.length = 0.28
	var tr2: int = a_chg.add_track(Animation.TYPE_VALUE)
	a_chg.track_set_path(tr2, NodePath("BodyPivot:scale"))
	a_chg.track_insert_key(tr2, 0.0, Vector2(1.28, 0.74))
	a_chg.track_insert_key(tr2, 0.28, Vector2(1.0, 1.0))
	lib.add_animation("charge", a_chg)

	var a_hurt := Animation.new()
	a_hurt.length = 0.16
	var tr3: int = a_hurt.add_track(Animation.TYPE_VALUE)
	a_hurt.track_set_path(tr3, NodePath("BodyPivot:scale"))
	a_hurt.track_insert_key(tr3, 0.0, Vector2(1.25, 0.74))
	a_hurt.track_insert_key(tr3, 0.16, Vector2(1.0, 1.0))
	lib.add_animation("hurt", a_hurt)

	ap.add_animation_library("", lib)
	return ap


# -----------------------------------------------------------------------------
# 4. P0 BOSS TITAN : L'ÉQUATION SOUVERAINE (Mécanisme '=' + Bras +x/−a + Couronne 2)
# -----------------------------------------------------------------------------
func _build_boss_scene() -> void:
	var root := Node2D.new()
	root.name = "BossSovereignEquation"
	root.z_index = 15
	root.set_script(load("res://entities/boss/boss_sovereign_equation.gd"))

	# Lignes de tension mécanique reliant l'astrolabe central aux deux bras gardiens
	for tline_name in ["TensionLineLeft", "TensionLineRight"]:
		var arc := Line2D.new()
		arc.name = tline_name
		arc.width = 2.0
		arc.default_color = Color(0.86, 0.74, 0.49, 0.26)
		arc.antialiased = true
		arc.z_index = -3
		root.add_child(arc)

	# Faisceaux de télégraphie dynamiques (se concentrent puis claquent)
	for tname in ["TelegraphLine", "TelegraphLine2"]:
		var tl := Line2D.new()
		tl.name = tname
		tl.width = 3.0
		tl.default_color = Color(0.86, 0.74, 0.49, 0.50)
		tl.visible = false
		tl.z_index = -2
		root.add_child(tl)

	# Traînées d'énergie lumineuse derrière les deux lames du '=' pendant le Fauchage
	for tr_name in ["BladeTrailTop", "BladeTrailBottom"]:
		var tr := Line2D.new()
		tr.name = tr_name
		tr.width = 16.0
		var twc := Curve.new()
		twc.add_point(Vector2(0.0, 1.0))
		twc.add_point(Vector2(1.0, 0.04))
		tr.width_curve = twc
		var tg := Gradient.new()
		tg.set_color(0, Color(0.95, 0.96, 0.99, 0.75))
		tg.add_point(0.35, Color(0.86, 0.74, 0.49, 0.40))
		tg.set_color(1, Color(0.86, 0.74, 0.49, 0.0))
		tr.gradient = tg
		tr.visible = false
		tr.z_index = -1
		root.add_child(tr)

	# 1. Cœur mécanique céleste '=' : Astrolabe + Aiguille de pivot + 2 Lames-Barres effilées (V1.2 abaissé à y=435)
	var eq_core := Node2D.new()
	eq_core.name = "EqualsCore"
	eq_core.position = Vector2(800.0, 435.0)
	root.add_child(eq_core)

	var eq_glow := Sprite2D.new()
	eq_glow.name = "CoreGlow"
	eq_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	eq_glow.scale = Vector2(1.25, 1.10)
	eq_glow.modulate = Color(0.86, 0.74, 0.49, 0.24)
	eq_glow.material = _make_add_mat()
	eq_core.add_child(eq_glow)

	var astro := Sprite2D.new()
	astro.name = "AstrolabeRing"
	astro.texture = load("res://assets/sprites/boss/boss_eq_astrolabe.png")
	astro.scale = Vector2(0.42, 0.42)
	astro.modulate = Color(1.0, 0.98, 0.94, 0.85)
	eq_core.add_child(astro)

	var needle := Sprite2D.new()
	needle.name = "PivotNeedle"
	needle.texture = load("res://assets/sprites/boss/boss_eq_needle.png")
	needle.scale = Vector2(0.40, 0.40)
	eq_core.add_child(needle)

	var blade_tex: Texture2D = load("res://assets/sprites/boss/boss_eq_blade.png")
	for bspec in [["EqBarTop", -24.0], ["EqBarBottom", 24.0]]:
		var ba := Area2D.new()
		ba.name = bspec[0]
		ba.position = Vector2(0.0, bspec[1])
		ba.collision_layer = 4
		ba.collision_mask = 2
		var bcs := CollisionShape2D.new()
		bcs.name = "CollisionShape2D"
		var br := RectangleShape2D.new()
		br.size = Vector2(190.0, 24.0)
		bcs.shape = br
		ba.add_child(bcs)
		var bspr := Sprite2D.new()
		bspr.name = "BarSprite"
		bspr.texture = blade_tex
		bspr.scale = Vector2(0.42, 0.42)
		bspr.modulate = Color(1.04, 1.05, 1.08, 1.0)
		ba.add_child(bspr)
		eq_core.add_child(ba)

	# 2. Bras-Gardien Gauche (+x) — Armature sculpturale asymétrique encre/craie + glyphes serif (ZÉRO boîte)
	var t_left := _make_boss_guardian("TermLeft", Vector2(532.0, 435.0),
		"res://assets/sprites/boss/boss_guardian_left.png",
		"res://assets/sprites/glyphs/glyph_plus.png",
		"res://assets/sprites/glyphs/glyph_x.png",
		Color(0.86, 0.90, 0.98, 0.24), false)
	root.add_child(t_left)

	# 3. Bras-Gardien Droit (−a) — Armature sculpturale asymétrique encre/champagne + glyphes serif
	var t_right := _make_boss_guardian("TermRight", Vector2(1068.0, 435.0),
		"res://assets/sprites/boss/boss_guardian_right.png",
		"res://assets/sprites/glyphs/glyph_minus_gold.png",
		"res://assets/sprites/glyphs/glyph_a.png",
		Color(0.86, 0.74, 0.49, 0.26), true)
	root.add_child(t_right)

	# 4. Couronne-Dague Satellite (2) — Lance géométrique acérée portant le '2' serif noble
	var sat := Area2D.new()
	sat.name = "Satellite2"
	sat.position = Vector2(800.0, 290.0)
	sat.collision_layer = 4
	sat.collision_mask = 2
	var scs := CollisionShape2D.new()
	scs.name = "CollisionShape2D"
	var scir := CircleShape2D.new()
	scir.radius = 38.0
	scs.shape = scir
	sat.add_child(scs)
	var sglow := Sprite2D.new()
	sglow.name = "SoftGlow"
	sglow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	sglow.scale = Vector2(0.58, 0.58)
	sglow.modulate = Color(0.86, 0.74, 0.49, 0.28)
	sglow.material = _make_add_mat()
	sat.add_child(sglow)
	var sspr := Sprite2D.new()
	sspr.name = "CrownSprite"
	sspr.texture = load("res://assets/sprites/boss/boss_crown_dagger_2.png")
	sspr.scale = Vector2(0.24, 0.24)
	sat.add_child(sspr)
	root.add_child(sat)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)

	_save_scene(root, "res://entities/boss/BossSovereignEquation.tscn")


func _make_boss_guardian(tname: String, pos: Vector2, arm_tex: String, sign_tex: String,
		var_tex: String, glow_col: Color, is_right: bool) -> Area2D:
	var a := Area2D.new()
	a.name = tname
	a.position = pos
	a.collision_layer = 4
	a.collision_mask = 2

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(156.0, 136.0)
	cs.shape = sh
	a.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(1.05, 0.92)
	glow.modulate = glow_col
	glow.material = _make_add_mat()
	a.add_child(glow)

	# Armature sculpturale asymétrique (ailes/lames ouvertes encre & craie/champagne — ZÉRO boîte !)
	var arm := Sprite2D.new()
	arm.name = "ArmatureSprite"
	arm.texture = load(arm_tex)
	arm.position = Vector2(12.0 if is_right else -12.0, -4.0)
	arm.scale = Vector2(0.42, 0.42)
	a.add_child(arm)

	var s_sign := Sprite2D.new()
	s_sign.name = "SignSprite"
	s_sign.texture = load(sign_tex)
	s_sign.position = Vector2(-42.0, 2.0)
	s_sign.scale = Vector2(0.20, 0.20)
	s_sign.modulate = Color(1.02, 1.02, 1.04, 1.0)
	a.add_child(s_sign)

	var s_var := Sprite2D.new()
	s_var.name = "VarSprite"
	s_var.texture = load(var_tex)
	s_var.position = Vector2(22.0, 0.0)
	s_var.scale = Vector2(0.27, 0.27)
	s_var.modulate = Color(1.03, 1.03, 1.05, 1.0)
	a.add_child(s_var)

	return a


# -----------------------------------------------------------------------------
# 5. ARENA COMBAT LAB (P1 Calibrated HDR Glow + P3 Monolithic Floor + Soft Arches)
# -----------------------------------------------------------------------------
func _build_arena_scene() -> void:
	var root := Node2D.new()
	root.name = "ArenaCombatLab"
	root.set_script(load("res://arenas/arena_combat_lab.gd"))

	# P1: WorldEnvironment calibré (threshold=1.15, intensity réduite de 35 %, bloom soyeux sans jaune fluo !)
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
	root.add_child(world_env)

	var juice := Node.new()
	juice.name = "ArenaJuice"
	juice.set_script(load("res://core/arena_juice.gd"))
	root.add_child(juice)

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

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

	# V1.2: Parallaxe 1B cathédrale d'Algèbre passée à la LUT 1C (tiers inférieur sombre calme)
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var p_far_spr := Sprite2D.new()
	p_far_spr.name = "AlgebraFar"
	p_far_spr.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	p_far_spr.centered = false
	p_far_spr.position = Vector2(-80.0, -60.0)
	p_far_spr.modulate = Color(0.98, 0.99, 1.02, 0.94)
	p_far.add_child(p_far_spr)
	root.add_child(p_far)

	# P3: Sol obsidienne monolithique unifié (zéro motif brique carrée, bord gauche/droit propre)
	var tilemap := TileMapLayer.new()
	tilemap.name = "ArenaTileMap"
	tilemap.scale = Vector2(0.5, 0.5)
	tilemap.tile_set = _build_sculpted_tileset()
	tilemap.z_index = 2
	_paint_arena_layout(tilemap)
	root.add_child(tilemap)

	var curve_root := _build_surfable_parabola()
	root.add_child(curve_root)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	hero_inst.name = "Hero"
	hero_inst.position = Vector2(360.0, 610.0)
	entities.add_child(hero_inst)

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
			# (0,3) is non-colliding dark support column

	return ts


func _paint_arena_layout(tm: TileMapLayer) -> void:
	# Sol monolithique unifié (rythme asymétrique non-répétitif des 4 variantes d'obsidienne)
	var floor_pattern: Array[int] = [0, 0, 1, 0, 2, 0, 1, 0, 0, 3, 0, 1, 0, 2, 0, 0, 1, 0, 3, 0, 0, 1, 0]
	for i in range(floor_pattern.size()):
		var x: int = i + 1
		tm.set_cell(Vector2i(x, 10), 0, Vector2i(floor_pattern[i], 0))
		tm.set_cell(Vector2i(x, 11), 0, Vector2i(1, 1))

	# Murs d'arène propres à x=0 et x=24 (alignés sur limit_left=64..limit_right=1536 -> zéro bande coupée !)
	for y in range(0, 12):
		var lw := Vector2i(3, 1) if (y >= 5 and y <= 8) else Vector2i(2, 1)
		var rw := Vector2i(1, 3) if (y >= 5 and y <= 8) else Vector2i(0, 1)
		tm.set_cell(Vector2i(0, y), 0, lw)
		tm.set_cell(Vector2i(24, y), 0, rw)

	# Colonnes sombres discrètes soutenant proprement les deux plateformes tactiques
	for px in [4, 20]:
		for py in range(8, 10):
			tm.set_cell(Vector2i(px, py), 0, Vector2i(0, 3))

	# Plateforme gauche sculptée (variantes asymétriques sans traits répétés)
	tm.set_cell(Vector2i(3, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(4, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(5, 7), 0, Vector2i(3, 2))
	tm.set_cell(Vector2i(6, 7), 0, Vector2i(2, 2))

	# Plateforme droite sculptée
	tm.set_cell(Vector2i(18, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(19, 7), 0, Vector2i(3, 2))
	tm.set_cell(Vector2i(20, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(21, 7), 0, Vector2i(2, 2))

	# Perchoirs hauts latéraux (laissant le vide central 100 % dégagé pour le Titan)
	tm.set_cell(Vector2i(1, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(2, 4), 0, Vector2i(2, 2))
	tm.set_cell(Vector2i(22, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(23, 4), 0, Vector2i(2, 2))


func _build_surfable_parabola() -> Node2D:
	var holder := Node2D.new()
	holder.name = "SurfableCurve"
	holder.z_index = 4

	var path := Path2D.new()
	path.name = "ParabolaPath"
	var curve := Curve2D.new()
	var samples: int = 32
	var pts := PackedVector2Array()
	for i in range(samples + 1):
		var u: float = float(i) / float(samples)
		var x: float = lerpf(512.0, 1088.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 76.0 * (1.0 - norm * norm)
		var p := Vector2(x, y)
		curve.add_point(p)
		pts.append(p)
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
	poly_pts.append(Vector2(1088.0, 650.0))
	poly_pts.append(Vector2(512.0, 650.0))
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
	line_gold.width = 6.5
	line_gold.default_color = Color(0.86, 0.74, 0.49, 0.34)
	line_gold.position = Vector2(0.0, 3.0)
	line_gold.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line_gold)

	var line := Line2D.new()
	line.name = "CurveChalkLine"
	line.points = pts
	line.width = 4.2
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.5, 1.12))
	wc.add_point(Vector2(1.0, 0.55))
	line.width_curve = wc
	line.default_color = Color(1.12, 1.15, 1.20, 1.0)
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
	banner.name = "StatusBanner"
	banner.position = Vector2(340.0, 62.0)
	banner.size = Vector2(600.0, 28.0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.text = ""
	banner.visible = false
	banner.add_theme_font_override("font", font_text)
	banner.add_theme_font_size_override("font_size", 16)
	banner.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(banner)

	# P3: Bandeau de touches MASQUÉ par défaut (affichable à tout moment via H ou F3 !)
	var hint := Label.new()
	hint.name = "ControlsHint"
	hint.position = Vector2(24.0, 688.0)
	hint.size = Vector2(1232.0, 24.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "ZQSD/Flèches Déplacer  ·  Espace Saut/Pogo  ·  Shift Dash  ·  ClicG/J Attaque  ·  ClicD/K Parade 3A  ·  E Impulsion 3C  ·  F/A Construction =  ·  [F1] Mobs  [F2] Boss  [R] Reset  [Échap] Menu"
	hint.add_theme_font_override("font", font_text)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.72))
	hint.visible = false
	hud.add_child(hint)

	# Discret repère haut-droite pour rappeler [Échap] Menu · [H] Touches sans polluer l'écran
	var corner := Label.new()
	corner.name = "CornerMenuHint"
	corner.position = Vector2(1010.0, 18.0)
	corner.size = Vector2(246.0, 22.0)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.text = "[Échap] Menu   ·   [H] Touches"
	corner.add_theme_font_override("font", font_text)
	corner.add_theme_font_size_override("font_size", 12)
	corner.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.36))
	hud.add_child(corner)

	# Menu Pause & Commandes élégant (accessible via Échap ou Start manette, met l'arène en pause proprement)
	var pause_root := Control.new()
	pause_root.name = "PauseMenu"
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.offset_right = 0.0
	pause_root.offset_bottom = 0.0
	pause_root.visible = false
	hud.add_child(pause_root)

	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0
	veil.color = Color(0.024, 0.031, 0.052, 0.88)
	pause_root.add_child(veil)

	var card := Panel.new()
	card.name = "Card"
	card.position = Vector2(220.0, 110.0)
	card.size = Vector2(840.0, 500.0)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.038, 0.048, 0.080, 0.96)
	panel_sb.border_color = DomainRegistry.COLOR_GOLD
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", panel_sb)
	pause_root.add_child(card)

	var mtitle := Label.new()
	mtitle.name = "MenuTitle"
	mtitle.position = Vector2(0.0, 22.0)
	mtitle.size = Vector2(840.0, 34.0)
	mtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mtitle.text = "PROJET X  —  L'ARÈNE PURE"
	mtitle.add_theme_font_override("font", font_text)
	mtitle.add_theme_font_size_override("font_size", 22)
	mtitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	card.add_child(mtitle)

	var msub := Label.new()
	msub.name = "MenuSub"
	msub.position = Vector2(0.0, 54.0)
	msub.size = Vector2(840.0, 22.0)
	msub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msub.text = "DOMAINE ALGÈBRE  ·  SPRINT 1.5"
	msub.add_theme_font_override("font", font_text)
	msub.add_theme_font_size_override("font_size", 12)
	msub.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	card.add_child(msub)

	# Colonne gauche : Actions rapides
	var btns := VBoxContainer.new()
	btns.name = "Buttons"
	btns.position = Vector2(40.0, 108.0)
	btns.size = Vector2(260.0, 340.0)
	btns.add_theme_constant_override("separation", 14)
	card.add_child(btns)

	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.07, 0.09, 0.15, 0.95)
	btn_style.border_color = Color(0.86, 0.90, 0.96, 0.35)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(3)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.13, 0.16, 0.25, 1.0)
	btn_hover.border_color = DomainRegistry.COLOR_GOLD
	btn_hover.set_border_width_all(2)
	btn_hover.set_corner_radius_all(3)

	var btn_specs: Array = [
		["BtnResume", "Reprendre  [Échap]"],
		["BtnMobs", "Vague Mobs (+ / −)  [F1]"],
		["BtnBoss", "Boss Souverain  [F2]"],
		["BtnReset", "Réinitialiser Arène  [R]"],
		["BtnQuit", "Quitter le jeu"],
	]
	for spec in btn_specs:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.custom_minimum_size = Vector2(260.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", btn_style)
		b.add_theme_stylebox_override("hover", btn_hover)
		b.add_theme_stylebox_override("focus", btn_hover)
		btns.add_child(b)

	# Colonne droite : Guide clair des Commandes & 4 Verbes
	var guide := Label.new()
	guide.name = "ControlsGuide"
	guide.position = Vector2(336.0, 108.0)
	guide.size = Vector2(470.0, 360.0)
	guide.add_theme_font_override("font", font_text)
	guide.add_theme_font_size_override("font_size", 14)
	guide.add_theme_color_override("font_color", Color(0.89, 0.92, 0.97, 0.92))
	guide.text = (
		"COMMANDES (CLAVIER+SOURIS  /  CLAVIER  /  MANETTE)\n\n"
		+ "Déplacer & Viser    :  ZQSD / WASD  ·  Flèches  ·  Stick\n"
		+ "Saut / Wall-Jump   :  Espace  ·  Manette A / Croix\n"
		+ "Dash (i-frames)     :  Shift / L  ·  Manette B / RB\n"
		+ "Attaque & Pogo     :  Clic Gauche / J / X  ·  Manette X\n"
		+ "   (Bas + Attaque en l'air = rebond Pogo sur ennemis & '=')\n\n"
		+ "Parade / Absorption 3A :  Clic Droit / K / C  ·  LB\n"
		+ "   Pare une charge pour absorber [ − ] ou [ = ] dans le noyau.\n\n"
		+ "Impulsion 3C             :  E / U / V  ·  Manette Y\n"
		+ "   Projette [ − ] : inverse la vitesse d'un mob vers un mur\n"
		+ "   ou déclenche l'Annulation (= 0) sur un signe opposé !\n\n"
		+ "Construction '=' 3B     :  F / A / I  ·  Manette RT\n"
		+ "   (À 100 % Résonance : pose un '=' solide pogo & lien dégâts)"
	)
	card.add_child(guide)

	return hud
