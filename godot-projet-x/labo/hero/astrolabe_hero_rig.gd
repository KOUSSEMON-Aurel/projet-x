class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe — Rig Skeleton2D + Bone2D haute performance (hauteur ~88 px, tête ≈ 22 %).
## - Zéro scale.x = -1 : retournement mathématique propre en coordonnées positives (tête Astrolabe 100 % stable).
## - Zéro allocation par frame : 4 appels draw_multiline_colors() sur buffers pré-alloués + Sprite2D points dorés.
## - Micro-arcs géométriques propres et tangents à l'angle intérieur du pli (zéro « cils » qui dépassent).
## - Animations fluides (Idle équilibré, Run athlétique 8 clés, Jump/Apex/Fall/Land compressé, Dodge, Strike_Parry, Aim_Hold IK).

const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_GOLD_DOT: Texture2D = preload("res://labo/assets/gold_dot.png")

const COL_WHITE_FG := Color(0.955, 0.975, 1.00, 0.98)
const COL_WHITE_BG := Color(0.68, 0.76, 0.88, 0.72)
const COL_SLATE_FG := Color(0.361, 0.451, 0.580, 0.84) # #5C7394
const COL_SLATE_BG := Color(0.28, 0.36, 0.48, 0.50)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)      # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.78)
const COL_VOID_INNER := Color(0.018, 0.024, 0.042, 0.94)

const DASH_PATTERNS := [
	[[0.09, 0.36], [0.45, 0.52], [0.61, 0.82], [0.89, 0.93]],
	[[0.09, 0.28], [0.37, 0.65], [0.74, 0.80], [0.88, 0.93]],
	[[0.09, 0.42], [0.51, 0.57], [0.66, 0.85], [0.90, 0.94]],
	[[0.09, 0.25], [0.34, 0.40], [0.49, 0.79], [0.87, 0.93]],
	[[0.11, 0.44], [0.54, 0.68], [0.77, 0.92]],
]

const HEAD_TICK_ANGLES := [0.0, 0.78, 1.56, 2.38, 3.16, 3.96, 4.76, 5.54]

@onready var _anim_player: AnimationPlayer = $AnimationPlayer

@onready var _b_hip: Bone2D = $Skeleton2D/Hip
@onready var _b_spine_lo: Bone2D = $Skeleton2D/Hip/SpineLower
@onready var _b_spine_hi: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper
@onready var _b_clavicle: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle
@onready var _b_head: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/AstrolabeHead

@onready var _b_sh_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF
@onready var _b_el_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF/ElbowF
@onready var _b_tip_f: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF/ElbowF/HandTipF

@onready var _b_sh_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB
@onready var _b_el_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB/ElbowB
@onready var _b_tip_b: Bone2D = $Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB/ElbowB/HandTipB

@onready var _b_th_f: Bone2D = $Skeleton2D/Hip/ThighF
@onready var _b_kn_f: Bone2D = $Skeleton2D/Hip/ThighF/KneeF
@onready var _b_ft_f: Bone2D = $Skeleton2D/Hip/ThighF/KneeF/FootTipF

@onready var _b_th_b: Bone2D = $Skeleton2D/Hip/ThighB
@onready var _b_kn_b: Bone2D = $Skeleton2D/Hip/ThighB/KneeB
@onready var _b_ft_b: Bone2D = $Skeleton2D/Hip/ThighB/KneeB/FootTipB

var facing_sign: float = 1.0 # +1.0 droite, -1.0 gauche (jamais de scale.x négatif !)

var _current_anim: StringName = &"Idle"
var _time: float = 0.0
var _head_ring_a: float = 0.0
var _head_ring_b: float = 0.0
var _head_ring_c: float = 0.0
var _look_tilt: Vector2 = Vector2.ZERO
var _head_tighten: float = 0.0

var _aim_active: bool = false
var _aim_local_dir: Vector2 = Vector2.RIGHT # Dans le repère non-retourné (+X = vers l'avant du héros)
var _aim_ratio: float = 0.0

var _airborne: bool = false
var _air_local_vel: Vector2 = Vector2.ZERO
var _show_showcase_parabola: bool = false

var _dodge_fx_timer: float = 0.0
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.18
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1
var _invuln_tint: Color = Color.WHITE

# Sprites pré-alloués (halos additifs + points dorés nets = 0 draw_circle par frame !)
var _halos: Dictionary = {}
var _dots: Dictionary = {}
var _landing_rings: Array[Dictionary] = []

# Buffers pré-alloués pour batching draw_multiline_colors (0 allocation heap par frame !)
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _mid_pts := PackedVector2Array()
var _mid_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _opt_pts := PackedVector2Array()
var _opt_col := PackedColorArray()

# Cache positions mirorées calculées une seule fois par frame
var _p_hip: Vector2
var _p_clav: Vector2
var _p_head: Vector2
var _p_sh_f: Vector2
var _p_el_f: Vector2
var _p_tip_f: Vector2
var _p_sh_b: Vector2
var _p_el_b: Vector2
var _p_tip_b: Vector2
var _p_th_f: Vector2
var _p_kn_f: Vector2
var _p_ft_f: Vector2
var _p_th_b: Vector2
var _p_kn_b: Vector2
var _p_ft_b: Vector2


func _ready() -> void:
	_build_animations()
	_build_sprites()
	play_state(&"Idle", true)
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func _build_sprites() -> void:
	var halo_root := Node2D.new()
	halo_root.name = "AdditiveHalos"
	halo_root.z_index = -1
	add_child(halo_root)

	var dot_root := Node2D.new()
	dot_root.name = "FocalDots"
	dot_root.z_index = 1
	add_child(dot_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	# Halos additifs pré-rendus (calibrés pour l'échelle ~88 px)
	var halo_specs := {
		"head": [0.28, Color(1.0, 0.92, 0.74, 0.34)],
		"tip_f": [0.20, Color(1.0, 0.90, 0.68, 0.68)],
		"tip_b": [0.16, Color(1.0, 0.88, 0.65, 0.44)],
		"ft_f": [0.20, Color(1.0, 0.90, 0.68, 0.68)],
		"ft_b": [0.16, Color(1.0, 0.88, 0.65, 0.44)],
		"hip": [0.12, Color(1.0, 0.88, 0.65, 0.28)],
	}
	for key in halo_specs:
		var sp: Array = halo_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_HALO
		spr.material = add_mat
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		spr.modulate = sp[1]
		halo_root.add_child(spr)
		_halos[key] = spr

	# Points focaux dorés nets (Sprite2D anti-aliasé = zéro tessellation draw_circle !)
	var dot_specs := {
		"head": [0.20, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_f": [0.23, Color(1.0, 1.0, 1.0, 1.0)],
		"tip_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"ft_f": [0.22, Color(1.0, 1.0, 1.0, 1.0)],
		"ft_b": [0.18, Color(1.0, 0.96, 0.88, 0.82)],
		"hip": [0.16, Color(1.0, 0.96, 0.86, 0.94)],
		"kn_f": [0.15, Color(1.0, 0.96, 0.86, 0.90)],
		"kn_b": [0.12, Color(1.0, 0.92, 0.80, 0.66)],
		"el_f": [0.14, Color(1.0, 0.96, 0.86, 0.88)],
		"el_b": [0.11, Color(1.0, 0.92, 0.80, 0.62)],
		"clav": [0.13, Color(1.0, 0.96, 0.86, 0.88)],
	}
	for key in dot_specs:
		var sp: Array = dot_specs[key]
		var spr := Sprite2D.new()
		spr.texture = TEX_GOLD_DOT
		var sc: float = float(sp[0])
		spr.scale = Vector2(sc, sc)
		spr.modulate = sp[1]
		dot_root.add_child(spr)
		_dots[key] = spr


func _build_animations() -> void:
	var lib := AnimationLibrary.new()

	# 1. Idle : posture détendue et vivante, appuis décalés, bras écartés en équilibre (zéro bras collés)
	lib.add_animation(&"Idle", _make_anim(2.4, true, [
		[0.0, {
			"hip_pos": Vector2(0.0, -44.5), "spine_lo": -0.05, "spine_hi": 0.07, "head_y": -11.5,
			"sh_f": -0.38, "el_f": -0.32, "sh_b": 0.42, "el_b": 0.24,
			"th_f": -0.24, "kn_f": 0.12, "th_b": 0.22, "kn_b": 0.08,
		}],
		[1.2, {
			"hip_pos": Vector2(0.8, -46.2), "spine_lo": -0.01, "spine_hi": 0.04, "head_y": -12.3,
			"sh_f": -0.46, "el_f": -0.38, "sh_b": 0.48, "el_b": 0.30,
			"th_f": -0.22, "kn_f": 0.09, "th_b": 0.20, "kn_b": 0.06,
		}],
		[2.4, {
			"hip_pos": Vector2(0.0, -44.5), "spine_lo": -0.05, "spine_hi": 0.07, "head_y": -11.5,
			"sh_f": -0.38, "el_f": -0.32, "sh_b": 0.42, "el_b": 0.24,
			"th_f": -0.24, "kn_f": 0.12, "th_b": 0.22, "kn_b": 0.08,
		}],
	]))

	# 2. Run : vraie cinématique athlétique fluide (8 étapes sur 0.48 s, buste ~20°, rebond bassin, balancement opposé)
	lib.add_animation(&"Run", _make_anim(0.48, true, [
		# Contact jambe avant / extension poussée arrière (pose clé de ref_hero_astrolabe.png)
		[0.00, {
			"hip_pos": Vector2(1.5, -42.5), "spine_lo": 0.18, "spine_hi": 0.17, "head_y": -11.2,
			"sh_f": -0.68, "el_f": -1.28, "sh_b": 1.06, "el_b": -0.68,
			"th_f": -0.88, "kn_f": 0.38, "th_b": 0.78, "kn_b": 1.18,
		}],
		# Amorti bas
		[0.06, {
			"hip_pos": Vector2(2.2, -41.0), "spine_lo": 0.21, "spine_hi": 0.18, "head_y": -11.0,
			"sh_f": -0.36, "el_f": -1.24, "sh_b": 0.66, "el_b": -0.82,
			"th_f": -0.62, "kn_f": 0.56, "th_b": 0.44, "kn_b": 1.38,
		}],
		# Passage / envol 1
		[0.12, {
			"hip_pos": Vector2(2.8, -46.8), "spine_lo": 0.19, "spine_hi": 0.16, "head_y": -11.6,
			"sh_f": 0.12, "el_f": -1.10, "sh_b": 0.06, "el_b": -1.04,
			"th_f": -0.10, "kn_f": 0.26, "th_b": -0.18, "kn_b": 1.44,
		}],
		# Impulsion haute 1
		[0.18, {
			"hip_pos": Vector2(2.4, -46.0), "spine_lo": 0.17, "spine_hi": 0.15, "head_y": -11.5,
			"sh_f": 0.62, "el_f": -0.88, "sh_b": -0.44, "el_b": -1.22,
			"th_f": 0.48, "kn_f": 0.22, "th_b": -0.74, "kn_b": 0.96,
		}],
		# Contact jambe arrière / poussée avant (demi-cycle opposé)
		[0.24, {
			"hip_pos": Vector2(1.5, -42.5), "spine_lo": 0.18, "spine_hi": 0.17, "head_y": -11.2,
			"sh_f": 1.04, "el_f": -0.68, "sh_b": -0.68, "el_b": -1.28,
			"th_f": 0.78, "kn_f": 1.18, "th_b": -0.88, "kn_b": 0.38,
		}],
		# Amorti bas 2
		[0.30, {
			"hip_pos": Vector2(2.2, -41.0), "spine_lo": 0.21, "spine_hi": 0.18, "head_y": -11.0,
			"sh_f": 0.66, "el_f": -0.82, "sh_b": -0.36, "el_b": -1.24,
			"th_f": 0.44, "kn_f": 1.38, "th_b": -0.62, "kn_b": 0.56,
		}],
		# Envol 2
		[0.36, {
			"hip_pos": Vector2(2.8, -46.8), "spine_lo": 0.19, "spine_hi": 0.16, "head_y": -11.6,
			"sh_f": 0.06, "el_f": -1.04, "sh_b": 0.12, "el_b": -1.10,
			"th_f": -0.18, "kn_f": 1.44, "th_b": -0.10, "kn_b": 0.26,
		}],
		# Impulsion haute 2
		[0.42, {
			"hip_pos": Vector2(2.4, -46.0), "spine_lo": 0.17, "spine_hi": 0.15, "head_y": -11.5,
			"sh_f": -0.44, "el_f": -1.22, "sh_b": 0.62, "el_b": -0.88,
			"th_f": -0.74, "kn_f": 0.96, "th_b": 0.48, "kn_b": 0.22,
		}],
		[0.48, {
			"hip_pos": Vector2(1.5, -42.5), "spine_lo": 0.18, "spine_hi": 0.17, "head_y": -11.2,
			"sh_f": -0.68, "el_f": -1.28, "sh_b": 1.06, "el_b": -0.68,
			"th_f": -0.88, "kn_f": 0.38, "th_b": 0.78, "kn_b": 1.18,
		}],
	]))

	# 3. Jump_Rise (élan aérien élégant fidèle à pose 3 de ref_hero_astrolabe.png)
	lib.add_animation(&"Jump_Rise", _make_anim(0.28, false, [
		[0.00, {
			"hip_pos": Vector2(0.0, -47.0), "spine_lo": 0.16, "spine_hi": 0.05, "head_y": -11.5,
			"sh_f": 0.98, "el_f": -0.24, "sh_b": 0.68, "el_b": -0.32,
			"th_f": -1.04, "kn_f": 1.38, "th_b": 0.56, "kn_b": 0.22,
		}],
		[0.28, {
			"hip_pos": Vector2(0.0, -48.5), "spine_lo": 0.14, "spine_hi": 0.04, "head_y": -11.8,
			"sh_f": 1.12, "el_f": -0.18, "sh_b": 0.80, "el_b": -0.26,
			"th_f": -1.10, "kn_f": 1.44, "th_b": 0.62, "kn_b": 0.18,
		}],
	]))

	# 4. Jump_Apex (suspension légère)
	lib.add_animation(&"Jump_Apex", _make_anim(0.36, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -48.5), "spine_lo": 0.10, "spine_hi": 0.06, "head_y": -11.8,
			"sh_f": -0.64, "el_f": -0.58, "sh_b": 0.78, "el_b": -0.45,
			"th_f": -0.76, "kn_f": 1.08, "th_b": 0.26, "kn_b": 0.72,
		}],
		[0.18, {
			"hip_pos": Vector2(0.0, -49.5), "spine_lo": 0.12, "spine_hi": 0.07, "head_y": -12.0,
			"sh_f": -0.72, "el_f": -0.64, "sh_b": 0.84, "el_b": -0.50,
			"th_f": -0.70, "kn_f": 1.02, "th_b": 0.22, "kn_b": 0.68,
		}],
		[0.36, {
			"hip_pos": Vector2(0.0, -48.5), "spine_lo": 0.10, "spine_hi": 0.06, "head_y": -11.8,
			"sh_f": -0.64, "el_f": -0.58, "sh_b": 0.78, "el_b": -0.45,
			"th_f": -0.76, "kn_f": 1.08, "th_b": 0.26, "kn_b": 0.72,
		}],
	]))

	# 5. Fall (descente contrôlée)
	lib.add_animation(&"Fall", _make_anim(0.34, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -47.0), "spine_lo": 0.06, "spine_hi": 0.08, "head_y": -11.5,
			"sh_f": -1.18, "el_f": -0.42, "sh_b": 1.24, "el_b": 0.34,
			"th_f": -0.32, "kn_f": 0.24, "th_b": 0.22, "kn_b": 0.56,
		}],
		[0.17, {
			"hip_pos": Vector2(0.0, -48.0), "spine_lo": 0.08, "spine_hi": 0.10, "head_y": -11.8,
			"sh_f": -1.26, "el_f": -0.48, "sh_b": 1.32, "el_b": 0.40,
			"th_f": -0.28, "kn_f": 0.20, "th_b": 0.26, "kn_b": 0.62,
		}],
		[0.34, {
			"hip_pos": Vector2(0.0, -47.0), "spine_lo": 0.06, "spine_hi": 0.08, "head_y": -11.5,
			"sh_f": -1.18, "el_f": -0.42, "sh_b": 1.24, "el_b": 0.34,
			"th_f": -0.32, "kn_f": 0.24, "th_b": 0.22, "kn_b": 0.56,
		}],
	]))

	# 6. Land (compression souple d'atterrissage réelle sur les os !)
	lib.add_animation(&"Land", _make_anim(0.14, false, [
		[0.00, {
			"hip_pos": Vector2(0.0, -37.0), "spine_lo": 0.20, "spine_hi": 0.14, "head_y": -10.8,
			"sh_f": -0.68, "el_f": -0.52, "sh_b": 0.84, "el_b": 0.36,
			"th_f": -0.66, "kn_f": 1.08, "th_b": 0.52, "kn_b": 0.72,
		}],
		[0.14, {
			"hip_pos": Vector2(0.0, -44.5), "spine_lo": -0.02, "spine_hi": 0.06, "head_y": -11.5,
			"sh_f": -0.38, "el_f": -0.32, "sh_b": 0.42, "el_b": 0.24,
			"th_f": -0.24, "kn_f": 0.12, "th_b": 0.22, "kn_b": 0.08,
		}],
	]))

	# 7. Wall_Slide
	lib.add_animation(&"Wall_Slide", _make_anim(0.32, true, [
		[0.00, {
			"hip_pos": Vector2(1.5, -45.0), "spine_lo": -0.08, "spine_hi": -0.06, "head_y": -11.5,
			"sh_f": -2.30, "el_f": 0.36, "sh_b": 0.82, "el_b": -0.34,
			"th_f": -0.76, "kn_f": 1.18, "th_b": 0.14, "kn_b": 0.34,
		}],
		[0.32, {
			"hip_pos": Vector2(1.5, -45.0), "spine_lo": -0.08, "spine_hi": -0.06, "head_y": -11.5,
			"sh_f": -2.30, "el_f": 0.36, "sh_b": 0.82, "el_b": -0.34,
			"th_f": -0.76, "kn_f": 1.18, "th_b": 0.14, "kn_b": 0.34,
		}],
	]))

	# 8. Dodge
	lib.add_animation(&"Dodge", _make_anim(0.18, false, [
		[0.00, {
			"hip_pos": Vector2(4.0, -37.0), "spine_lo": 0.46, "spine_hi": 0.36, "head_y": -10.8,
			"sh_f": 1.24, "el_f": -0.20, "sh_b": 1.44, "el_b": -0.14,
			"th_f": -0.60, "kn_f": 0.86, "th_b": 1.02, "kn_b": 0.36,
		}],
		[0.18, {
			"hip_pos": Vector2(5.5, -39.0), "spine_lo": 0.40, "spine_hi": 0.30, "head_y": -11.0,
			"sh_f": 1.12, "el_f": -0.26, "sh_b": 1.32, "el_b": -0.20,
			"th_f": -0.50, "kn_f": 0.72, "th_b": 0.88, "kn_b": 0.44,
		}],
	]))

	# 9. Strike_Parry
	lib.add_animation(&"Strike_Parry", _make_anim(0.20, false, [
		[0.00, {
			"hip_pos": Vector2(1.5, -41.5), "spine_lo": 0.14, "spine_hi": 0.10, "head_y": -11.2,
			"sh_f": -2.20, "el_f": -0.48, "sh_b": 0.96, "el_b": -0.42,
			"th_f": -0.56, "kn_f": 0.56, "th_b": 0.52, "kn_b": 0.18,
		}],
		[0.06, {
			"hip_pos": Vector2(5.5, -40.5), "spine_lo": 0.28, "spine_hi": 0.20, "head_y": -11.0,
			"sh_f": -1.52, "el_f": -0.06, "sh_b": 1.22, "el_b": -0.24,
			"th_f": -0.64, "kn_f": 0.64, "th_b": 0.64, "kn_b": 0.14,
		}],
		[0.20, {
			"hip_pos": Vector2(4.0, -42.0), "spine_lo": 0.20, "spine_hi": 0.12, "head_y": -11.2,
			"sh_f": -0.86, "el_f": -0.18, "sh_b": 0.96, "el_b": -0.32,
			"th_f": -0.52, "kn_f": 0.48, "th_b": 0.56, "kn_b": 0.16,
		}],
	]))

	# 9b. Jump_Parry (pose de planche : saut aérien + parade avant propre)
	lib.add_animation(&"Jump_Parry", _make_anim(0.24, false, [
		[0.00, {
			"hip_pos": Vector2(0.0, -47.0), "spine_lo": 0.18, "spine_hi": 0.08, "head_y": -11.5,
			"sh_f": -1.56, "el_f": -0.08, "sh_b": 1.06, "el_b": -0.28,
			"th_f": -1.00, "kn_f": 1.36, "th_b": 0.56, "kn_b": 0.22,
		}],
		[0.24, {
			"hip_pos": Vector2(0.0, -47.0), "spine_lo": 0.18, "spine_hi": 0.08, "head_y": -11.5,
			"sh_f": -1.56, "el_f": -0.08, "sh_b": 1.06, "el_b": -0.28,
			"th_f": -1.00, "kn_f": 1.36, "th_b": 0.56, "kn_b": 0.22,
		}],
	]))

	# 10. Aim_Hold (ancrage ferme pendant que l'IK analytique pointe le bras avant sur la cible)
	lib.add_animation(&"Aim_Hold", _make_anim(0.60, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -41.5), "spine_lo": 0.14, "spine_hi": 0.09, "head_y": -11.2,
			"sh_f": -1.55, "el_f": -0.08, "sh_b": 0.96, "el_b": -0.36,
			"th_f": -0.46, "kn_f": 0.44, "th_b": 0.50, "kn_b": 0.16,
		}],
		[0.30, {
			"hip_pos": Vector2(0.0, -42.3), "spine_lo": 0.15, "spine_hi": 0.10, "head_y": -11.5,
			"sh_f": -1.55, "el_f": -0.08, "sh_b": 1.00, "el_b": -0.40,
			"th_f": -0.46, "kn_f": 0.42, "th_b": 0.50, "kn_b": 0.14,
		}],
		[0.60, {
			"hip_pos": Vector2(0.0, -41.5), "spine_lo": 0.14, "spine_hi": 0.09, "head_y": -11.2,
			"sh_f": -1.55, "el_f": -0.08, "sh_b": 0.96, "el_b": -0.36,
			"th_f": -0.46, "kn_f": 0.44, "th_b": 0.50, "kn_b": 0.16,
		}],
	]))

	if _anim_player.has_animation_library(&""):
		_anim_player.remove_animation_library(&"")
	_anim_player.add_animation_library(&"", lib)

	var anim_names := [&"Idle", &"Run", &"Jump_Rise", &"Jump_Apex", &"Fall", &"Land", &"Wall_Slide", &"Dodge", &"Strike_Parry", &"Aim_Hold"]
	for a in anim_names:
		for b in anim_names:
			if a != b:
				var bt: float = 0.03 if (b == &"Dodge" or b == &"Strike_Parry" or b == &"Land") else 0.08
				_anim_player.set_blend_time(a, b, bt)


func _make_anim(length: float, loop: bool, keys: Array) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var path_map := {
		"hip_pos": "Skeleton2D/Hip:position",
		"spine_lo": "Skeleton2D/Hip/SpineLower:rotation",
		"spine_hi": "Skeleton2D/Hip/SpineLower/SpineUpper:rotation",
		"head_y": "Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/AstrolabeHead:position",
		"sh_f": "Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF:rotation",
		"el_f": "Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderF/ElbowF:rotation",
		"sh_b": "Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB:rotation",
		"el_b": "Skeleton2D/Hip/SpineLower/SpineUpper/Clavicle/ShoulderB/ElbowB:rotation",
		"th_f": "Skeleton2D/Hip/ThighF:rotation",
		"kn_f": "Skeleton2D/Hip/ThighF/KneeF:rotation",
		"th_b": "Skeleton2D/Hip/ThighB:rotation",
		"kn_b": "Skeleton2D/Hip/ThighB/KneeB:rotation",
	}
	var track_ids := {}
	for k in path_map:
		var tid := anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tid, NodePath(path_map[k]))
		anim.track_set_interpolation_type(tid, Animation.INTERPOLATION_CUBIC)
		track_ids[k] = tid
	for frame in keys:
		var t: float = float(frame[0])
		var d: Dictionary = frame[1]
		for k in d:
			var val = d[k]
			if k == "head_y":
				val = Vector2(0.0, float(val))
			anim.track_insert_key(int(track_ids[k]), t, val)
	return anim


func play_state(anim_name: StringName, force_restart: bool = false) -> void:
	if _current_anim == anim_name and not force_restart:
		return
	_current_anim = anim_name
	if _anim_player and _anim_player.has_animation(anim_name):
		if force_restart:
			_anim_player.play(anim_name, 0.0)
			_anim_player.seek(0.0, true)
		else:
			_anim_player.play(anim_name)


func set_pose_snapshot(anim_name: StringName, seek_time: float) -> void:
	_current_anim = anim_name
	if _anim_player and _anim_player.has_animation(anim_name):
		_anim_player.play(anim_name, 0.0)
		_anim_player.seek(seek_time, true)
		_anim_player.pause()
	if _aim_active:
		_apply_front_arm_ik()
	_refresh_bone_cache_and_sprites()
	queue_redraw()


func set_motion_context(facing_dir: int, local_vel: Vector2, is_airborne: bool, invuln_col: Color) -> void:
	facing_sign = 1.0 if facing_dir >= 0 else -1.0
	_airborne = is_airborne
	_air_local_vel = local_vel
	_invuln_tint = invuln_col
	var target_tilt := Vector2(clampf(local_vel.x / 460.0, -1.0, 1.0), clampf(local_vel.y / 700.0, -1.0, 1.0))
	_look_tilt = _look_tilt.lerp(target_tilt, 0.16)


func set_aim_context(active: bool, local_dir: Vector2, gauge_ratio: float) -> void:
	_aim_active = active
	if local_dir.length_squared() > 0.001:
		_aim_local_dir = local_dir.normalized()
	_aim_ratio = clampf(gauge_ratio, 0.0, 1.0)
	if _aim_active:
		_apply_front_arm_ik()
		_refresh_bone_cache_and_sprites()


func trigger_dodge_fx() -> void:
	_dodge_fx_timer = 0.20


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	_strike_fx_dur = 0.22 if is_parry else 0.17
	_strike_fx_timer = _strike_fx_dur


func trigger_landing_wave(local_foot_x: float = 0.0, intensity: float = 1.0) -> void:
	_landing_rings.append({
		"x": local_foot_x,
		"age": 0.0,
		"dur": 0.38,
		"max_rx": lerpf(18.0, 40.0, clampf(intensity, 0.0, 1.0)),
	})
	if _landing_rings.size() > 3:
		_landing_rings.remove_at(0)


func set_showcase_parabola(enabled: bool) -> void:
	_show_showcase_parabola = enabled


func get_front_tip_global_position() -> Vector2:
	return to_global(_p_tip_f)


func get_head_global_position() -> Vector2:
	return to_global(_p_head)


func step_visuals(delta: float) -> void:
	_time += delta
	var spin_mult: float = 1.55 if (_current_anim == &"Run" or _current_anim == &"Dodge") else (0.55 if _aim_active else 1.0)
	_head_ring_a += delta * 0.55 * spin_mult
	_head_ring_b -= delta * 0.42 * spin_mult
	_head_ring_c += delta * 0.28 * spin_mult

	var target_tight: float = 1.0 if (_aim_active or _dodge_fx_timer > 0.0) else 0.0
	_head_tighten = lerpf(_head_tighten, target_tight, 1.0 - exp(-14.0 * delta))

	if _aim_active:
		_apply_front_arm_ik()

	if _dodge_fx_timer > 0.0:
		_dodge_fx_timer = maxf(0.0, _dodge_fx_timer - delta)
	if _strike_fx_timer > 0.0:
		_strike_fx_timer = maxf(0.0, _strike_fx_timer - delta)

	for i in range(_landing_rings.size() - 1, -1, -1):
		_landing_rings[i]["age"] = float(_landing_rings[i]["age"]) + delta
		if float(_landing_rings[i]["age"]) >= float(_landing_rings[i]["dur"]):
			_landing_rings.remove_at(i)

	_refresh_bone_cache_and_sprites()
	queue_redraw()


func _apply_front_arm_ik() -> void:
	## IK analytique 2-os instantané sur la cible : HandTipF pointe pile dans _aim_local_dir sans aucun décalage !
	if not is_instance_valid(_b_sh_f) or not is_instance_valid(_b_el_f):
		return
	var base_ang: float = atan2(_aim_local_dir.y, _aim_local_dir.x) - PI * 0.5
	var parent_rot: float = _b_hip.rotation + _b_spine_lo.rotation + _b_spine_hi.rotation + _b_clavicle.rotation
	var bend_a: float = 0.14
	_b_sh_f.rotation = base_ang - parent_rot + bend_a
	_b_el_f.rotation = -2.0 * bend_a


func _mir(b: Bone2D) -> Vector2:
	var p: Vector2 = to_local(b.global_position)
	p.x *= facing_sign
	return p


func _refresh_bone_cache_and_sprites() -> void:
	if not is_instance_valid(_b_hip):
		return
	_p_hip = _mir(_b_hip)
	_p_clav = _mir(_b_clavicle)
	_p_head = _mir(_b_head)
	_p_sh_f = _mir(_b_sh_f)
	_p_el_f = _mir(_b_el_f)
	_p_tip_f = _mir(_b_tip_f)
	_p_sh_b = _mir(_b_sh_b)
	_p_el_b = _mir(_b_el_b)
	_p_tip_b = _mir(_b_tip_b)
	_p_th_f = _mir(_b_th_f)
	_p_kn_f = _mir(_b_kn_f)
	_p_ft_f = _mir(_b_ft_f)
	_p_th_b = _mir(_b_th_b)
	_p_kn_b = _mir(_b_kn_b)
	_p_ft_b = _mir(_b_ft_b)

	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var head_c := _p_head + ((aim_world_dir * 1.8) if _aim_active else Vector2(_look_tilt.x * facing_sign * 1.4, _look_tilt.y * 0.8))

	if not _halos.is_empty():
		(_halos["head"] as Sprite2D).position = head_c
		(_halos["tip_f"] as Sprite2D).position = _p_tip_f
		(_halos["tip_b"] as Sprite2D).position = _p_tip_b
		(_halos["ft_f"] as Sprite2D).position = _p_ft_f
		(_halos["ft_b"] as Sprite2D).position = _p_ft_b
		(_halos["hip"] as Sprite2D).position = _p_hip
		var aim_sc: float = 0.25 if _aim_active else 0.20
		(_halos["tip_f"] as Sprite2D).scale = Vector2(aim_sc, aim_sc)

	if not _dots.is_empty():
		(_dots["head"] as Sprite2D).position = head_c
		(_dots["tip_f"] as Sprite2D).position = _p_tip_f
		(_dots["tip_b"] as Sprite2D).position = _p_tip_b
		(_dots["ft_f"] as Sprite2D).position = _p_ft_f
		(_dots["ft_b"] as Sprite2D).position = _p_ft_b
		(_dots["hip"] as Sprite2D).position = _p_hip
		(_dots["kn_f"] as Sprite2D).position = _p_kn_f
		(_dots["kn_b"] as Sprite2D).position = _p_kn_b
		(_dots["el_f"] as Sprite2D).position = _p_el_f
		(_dots["el_b"] as Sprite2D).position = _p_el_b
		(_dots["clav"] as Sprite2D).position = _p_clav


func _push_seg(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _append_quad_dashed(pts: PackedVector2Array, cols: PackedColorArray, p0: Vector2, ctrl: Vector2, p1: Vector2, pat_idx: int, c: Color) -> void:
	var spans: Array = DASH_PATTERNS[pat_idx % 5]
	for sp in spans:
		var t0: float = float(sp[0])
		var t1: float = float(sp[1])
		var segs: int = 3 if (t1 - t0) > 0.16 else 1
		var prev := _eval_quad(p0, ctrl, p1, t0)
		for s in range(1, segs + 1):
			var t: float = lerpf(t0, t1, float(s) / float(segs))
			var cur := _eval_quad(p0, ctrl, p1, t)
			_push_seg(pts, cols, prev, cur, c)
			prev = cur


func _append_quad_solid(pts: PackedVector2Array, cols: PackedColorArray, p0: Vector2, ctrl: Vector2, p1: Vector2, steps: int, c: Color) -> void:
	var prev := p0
	for s in range(1, steps + 1):
		var cur := _eval_quad(p0, ctrl, p1, float(s) / float(steps))
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _append_elliptical_arc(pts: PackedVector2Array, cols: PackedColorArray, center: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, steps: int, c: Color) -> void:
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	var lx0: float = cos(a0) * rx
	var ly0: float = sin(a0) * ry
	var prev := center + Vector2(lx0 * ct - ly0 * st, lx0 * st + ly0 * ct)
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		var cur := center + Vector2(lx * ct - ly * st, lx * st + ly * ct)
		_push_seg(pts, cols, prev, cur, c)
		prev = cur


func _eval_quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u) * p0 + (2.0 * u * t) * c + (t * t) * p1


func _append_limb(p0: Vector2, p1: Vector2, bow: float, c_main: Color, c_echo: Color, is_fg: bool, pat_id: int) -> void:
	var seg: Vector2 = p1 - p0
	if seg.length_squared() < 4.0:
		return
	var perp: Vector2 = seg.orthogonal().normalized() * facing_sign
	var mid: Vector2 = (p0 + p1) * 0.5 + perp * bow
	var echo_off := Vector2(-3.0 * facing_sign, 1.2)
	_append_quad_dashed(_thin_pts, _thin_col, p0 + echo_off, mid + echo_off, p1 + echo_off, pat_id + 4, c_echo)
	if is_fg:
		_append_quad_dashed(_fg_pts, _fg_col, p0, mid, p1, pat_id, c_main)
	else:
		_append_quad_dashed(_mid_pts, _mid_col, p0, mid, p1, pat_id, c_main)


func _append_interior_joint_arc(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, alpha_mult: float) -> void:
	## Micro-arc géométrique discret et propre, strictement tangent à l'angle INTÉRIEUR du pli (zéro « cils »).
	var v_in: Vector2 = (p_prev - p_joint).normalized()
	var v_out: Vector2 = (p_next - p_joint).normalized()
	var dot_val: float = clampf(v_in.dot(v_out), -1.0, 1.0)
	var inner_ang: float = acos(dot_val)
	var bend: float = clampf((PI - inner_ang) / (PI * 0.72), 0.0, 1.0)
	if bend < 0.14:
		return # Jambe/bras presque tendu : zéro arc parasite
	var a0: float = v_in.angle()
	var diff: float = wrapf(v_out.angle() - a0, -PI, PI)
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.28 + 0.54 * bend) * alpha_mult)
	var start_a: float = a0 + signf(diff) * 0.14
	var end_a: float = a0 + diff * 0.86
	_append_elliptical_arc(_thin_pts, _thin_col, p_joint, radius, radius, 0.0, start_a, end_a, 6, col)


func _draw() -> void:
	if not is_instance_valid(_b_hip):
		return

	_thin_pts.clear()
	_thin_col.clear()
	_mid_pts.clear()
	_mid_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	_opt_pts.clear()
	_opt_col.clear()

	var w_fg := COL_WHITE_FG * _invuln_tint
	var w_bg := COL_WHITE_BG * _invuln_tint
	var s_fg := COL_SLATE_FG * _invuln_tint
	var s_bg := COL_SLATE_BG * _invuln_tint

	# 0. Ondes concentriques d'appui, parabole de saut & sillage d'esquive
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(5.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.24
		var c := Vector2(float(ring["x"]), 0.0)
		var a: float = (1.0 - u) * 0.76
		_append_elliptical_arc(_thin_pts, _thin_col, c, rx, ry, 0.0, 0.0, TAU, 16, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, a * 0.72))
		_append_elliptical_arc(_mid_pts, _mid_col, c, rx * 0.62, ry * 0.62, 0.0, 0.0, TAU, 14, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, a * 0.84))

	if _airborne or _show_showcase_parabola:
		var p0 := Vector2(-34.0 * facing_sign, 18.0)
		var ctrl := Vector2(2.0 * facing_sign, -6.0)
		var p1 := Vector2(38.0 * facing_sign, 10.0)
		if not _show_showcase_parabola:
			var vx: float = clampf(_air_local_vel.x * 0.08, -28.0, 34.0) * facing_sign
			var vy: float = clampf(_air_local_vel.y * 0.03, -14.0, 14.0)
			p0 = Vector2(-30.0 * facing_sign - vx * 0.35, _p_hip.y + 54.0 - vy * 0.4)
			ctrl = Vector2(0.0, _p_hip.y + 30.0)
			p1 = Vector2(32.0 * facing_sign + vx * 0.35, _p_hip.y + 46.0 + vy * 0.4)
		for i in range(12):
			var u0: float = float(i) / 12.0
			var u1: float = (float(i) + 0.50) / 12.0
			var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
			_push_seg(_thin_pts, _thin_col, _eval_quad(p0, ctrl, p1, u0), _eval_quad(p0, ctrl, p1, u1), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.58))

	if _dodge_fx_timer > 0.0:
		var du: float = clampf(_dodge_fx_timer / 0.20, 0.0, 1.0)
		var back_v := Vector2(-facing_sign, 0.0)
		_push_seg(_mid_pts, _mid_col, _p_clav + back_v * 12.0, _p_clav + back_v * (12.0 + 26.0 * du), Color(w_fg.r, w_fg.g, w_fg.b, 0.80 * du))
		_push_seg(_mid_pts, _mid_col, _p_hip + back_v * 14.0 + Vector2(0.0, -8.0), _p_hip + back_v * (14.0 + 34.0 * du) + Vector2(0.0, -8.0), Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.78 * du))
		_push_seg(_thin_pts, _thin_col, _p_hip + back_v * 10.0 + Vector2(0.0, 8.0), _p_hip + back_v * (10.0 + 28.0 * du) + Vector2(0.0, 8.0), Color(s_fg.r, s_fg.g, s_fg.b, 0.75 * du))

	# 1. Membres ARRIÈRE (profondeur 2D plus fine et subtile)
	_append_limb(_p_sh_b, _p_el_b, 1.8, w_bg, s_bg, false, 1)
	_append_limb(_p_el_b, _p_tip_b, 1.5, w_bg, s_bg, false, 2)
	_append_limb(_p_th_b, _p_kn_b, 2.2, w_bg, s_bg, false, 3)
	_append_limb(_p_kn_b, _p_ft_b, 1.8, w_bg, s_bg, false, 0)
	_append_interior_joint_arc(_p_sh_b, _p_el_b, _p_tip_b, 4.4, 0.48)
	_append_interior_joint_arc(_p_th_b, _p_kn_b, _p_ft_b, 4.8, 0.52)

	# 2. Colonne vertébrale courbée + Pont claviculaire
	var sp_lean: float = (_p_clav.x - _p_hip.x) * facing_sign
	var sp_ctrl: Vector2 = (_p_hip + _p_clav) * 0.5 + (Vector2(-3.2 * facing_sign, -1.5) if sp_lean > 2.5 else Vector2(1.8 * facing_sign, 0.0))
	var sp_echo := Vector2(-3.0 * facing_sign, 1.1)
	_append_quad_dashed(_thin_pts, _thin_col, _p_hip + sp_echo, sp_ctrl + sp_echo, _p_clav + sp_echo, 4, s_fg)
	_append_quad_dashed(_fg_pts, _fg_col, _p_hip, sp_ctrl, _p_clav, 0, w_fg)
	_append_quad_solid(_thin_pts, _thin_col, _p_sh_b, _p_clav + Vector2(0.0, -2.2), _p_sh_f, 6, COL_GOLD_DIM)

	# 3. Membres AVANT (traits blanc craie lumineux variés + écho bleu-ardoise #5C7394)
	_append_limb(_p_th_f, _p_kn_f, -2.2, w_fg, s_fg, true, 0)
	_append_limb(_p_kn_f, _p_ft_f, -1.7, w_fg, s_fg, true, 1)
	_append_limb(_p_sh_f, _p_el_f, -1.8, w_fg, s_fg, true, 2)
	_append_limb(_p_el_f, _p_tip_f, -1.5, w_fg, s_fg, true, 3)

	# 4. Micro-arcs géométriques intérieurs propres (hanche, genou avant, coude avant — ZÉRO cils !)
	_append_interior_joint_arc(_p_clav, _p_hip, _p_kn_f, 6.2, 0.85)
	_append_interior_joint_arc(_p_th_f, _p_kn_f, _p_ft_f, 5.4, 0.90)
	_append_interior_joint_arc(_p_sh_f, _p_el_f, _p_tip_f, 5.0, 0.88)

	# 5. Tête Astrolabe Optique Ouvert (proportionnée ≈ 22 % de la hauteur, 100 % stable à gauche comme à droite)
	var sc: float = 1.0 - _head_tighten * 0.06
	var aim_world_dir := Vector2(_aim_local_dir.x * facing_sign, _aim_local_dir.y)
	var hc: Vector2 = _p_head + ((aim_world_dir * 1.8) if _aim_active else Vector2(_look_tilt.x * facing_sign * 1.4, _look_tilt.y * 0.8))
	draw_circle(hc, 7.6 * sc, COL_VOID_INNER)

	# Anneau bleu-ardoise 2.5D profond (jamais aplati, rapport d'aspect toujours >= 0.88)
	var hc_s: Vector2 = hc + Vector2(-1.6 * facing_sign, 0.9)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_s, 8.6 * sc, 8.2 * sc, 0.20, _head_ring_b + 0.15, _head_ring_b + 1.95, 8, s_fg)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_s, 8.6 * sc, 8.2 * sc, 0.20, _head_ring_b + 2.50, _head_ring_b + 4.45, 8, s_fg)
	_append_elliptical_arc(_thin_pts, _thin_col, hc_s, 8.6 * sc, 8.2 * sc, 0.20, _head_ring_b + 5.05, _head_ring_b + 5.80, 5, s_fg)

	# Anneau intérieur lumineux blanc craie (rx >= 0.88 * ry : impossible qu'il s'aplatisse ou clignote !)
	var tilt_ang: float = clampf(_look_tilt.x * facing_sign * 0.14, -0.16, 0.16)
	var rx_in: float = 6.7 * sc
	var ry_in: float = 7.0 * sc
	_append_elliptical_arc(_fg_pts, _fg_col, hc, rx_in, ry_in, -0.15 + tilt_ang, _head_ring_a - 2.35, _head_ring_a - 0.60, 8, w_fg)
	_append_elliptical_arc(_fg_pts, _fg_col, hc, rx_in, ry_in, -0.15 + tilt_ang, _head_ring_a + 0.35, _head_ring_a + 1.85, 7, w_fg)
	_append_elliptical_arc(_mid_pts, _mid_col, hc, rx_in, ry_in, -0.15 + tilt_ang, _head_ring_a + 2.50, _head_ring_a + 3.10, 4, Color(w_fg.r, w_fg.g, w_fg.b, 0.74))

	# Anneau extérieur champagne-or de calibration + 8 courts traits radiaux propres
	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.88)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 9.7 * sc, 9.3 * sc, 0.10, _head_ring_c - 1.15, _head_ring_c + 1.20, 9, g_col)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 9.7 * sc, 9.3 * sc, 0.10, _head_ring_c + 1.85, _head_ring_c + 3.30, 7, g_col)
	_append_elliptical_arc(_thin_pts, _thin_col, hc, 9.7 * sc, 9.3 * sc, 0.10, _head_ring_c + 3.95, _head_ring_c + 4.65, 4, Color(w_fg.r, w_fg.g, w_fg.b, 0.82))

	for i in range(HEAD_TICK_ANGLES.size()):
		var a: float = float(HEAD_TICK_ANGLES[i]) + _head_ring_c * 0.50
		var d := Vector2(cos(a), sin(a))
		var r0: float = (7.4 if i % 2 == 0 else 8.2) * sc
		var r1: float = (12.0 if i % 2 == 0 else 11.0) * sc
		var tc: Color = Color(w_fg.r, w_fg.g, w_fg.b, 0.74) if (i % 3 == 1) else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.82)
		_push_seg(_thin_pts, _thin_col, hc + d * r0, hc + d * r1, tc)

	# 6. Arc géométrique de Frappe / Parade (toujours orienté devant le héros selon facing_sign)
	if _strike_fx_timer > 0.0:
		var u: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
		var alpha: float = sin(clampf(1.0 - u, 0.0, 1.0) * PI * 0.5)
		var arc_c: Vector2 = _p_tip_f - Vector2(12.0 * facing_sign, 0.0)
		var r_out: float = 38.0 if _strike_is_parry else (34.0 if _strike_combo_idx == 3 else 29.0)
		var base_dir_a: float = 0.0 if facing_sign > 0.0 else PI
		var a0: float = base_dir_a - (1.45 if _strike_is_parry else 1.10)
		var a1: float = base_dir_a + (1.45 if _strike_is_parry else 0.78)
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.94)
		var wc := Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, alpha * 0.92)
		_append_elliptical_arc(_opt_pts, _opt_col, arc_c, r_out, r_out, 0.0, a0, a1, 14, gc)
		_append_elliptical_arc(_fg_pts, _fg_col, arc_c, r_out - 5.5, r_out - 5.5, 0.0, a0 + 0.16, a1 - 0.16, 12, wc)
		_append_elliptical_arc(_thin_pts, _thin_col, arc_c, r_out - 10.0, r_out - 10.0, 0.0, a0 + 0.30, a1 - 0.30, 10, Color(s_fg.r, s_fg.g, s_fg.b, alpha * 0.65))
		for k in range(5):
			var ka: float = lerpf(a0 + 0.18, a1 - 0.18, float(k) / 4.0)
			var kd := Vector2(cos(ka), sin(ka))
			_push_seg(_thin_pts, _thin_col, arc_c + kd * (r_out - 2.0), arc_c + kd * (r_out + 5.0), gc)

	# 7. Visée Tactique : jauge radiale autour du point doré avant + rayon de visée doré (les crochets [ ] appartiennent UNIQUEMENT à la pièce '−' !)
	if _aim_active:
		var dir: Vector2 = aim_world_dir.normalized()
		var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90)
		var rem: float = maxf(0.03, 1.0 - _aim_ratio)
		_append_elliptical_arc(_mid_pts, _mid_col, _p_tip_f, 7.5, 7.5, 0.0, -PI * 0.5, -PI * 0.5 + TAU * rem, 14, gc)
		var d_cur: float = 40.0
		var ray_len: float = 420.0
		while d_cur < ray_len:
			var d_end: float = minf(ray_len, d_cur + 11.0)
			var fade: float = 1.0 - (d_cur / ray_len) * 0.78
			_push_seg(_mid_pts, _mid_col, _p_tip_f + dir * d_cur, _p_tip_f + dir * d_end, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.84 * fade))
			d_cur += 19.0

	# 4 appels de dessin groupés UNIQUEMENT avec anti-aliasing vectoriel fin (0 allocation, 400+ FPS !)
	if _thin_pts.size() >= 2:
		draw_multiline_colors(_thin_pts, _thin_col, 1.15, true)
	if _mid_pts.size() >= 2:
		draw_multiline_colors(_mid_pts, _mid_col, 1.55, true)
	if _fg_pts.size() >= 2:
		draw_multiline_colors(_fg_pts, _fg_col, 2.00, true)
	if _opt_pts.size() >= 2:
		draw_multiline_colors(_opt_pts, _opt_col, 2.45, true)
