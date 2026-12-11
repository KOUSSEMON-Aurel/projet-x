class_name AstrolabeHeroRig
extends Node2D

## L'Entité Astrolabe — Rig Skeleton2D + Bone2D + rendu vectoriel/procédural pur.
## Fidèle à res://labo/assets/ref_hero_astrolabe.png :
##   - Zéro sprite humain, zéro torse plein, zéro main, zéro pied, zéro grosse boule aux joints.
##   - Courbes souples découpées en tirets lumineux blanc craie de longueurs variées +
##     couche d'échos en tirets bleu-ardoise doux (#5C7394) décalés derrière chaque os.
##   - 4 extrémités arrêtées net sur un point focal doré (#F2D29B) avec halo additif Sprite2D pré-rendu.
##   - Micro-arcs de graduation dorés dynamiques sur les coudes, genoux et hanche orientés selon l'angle réel.
##   - Tête Astrolabe optique détachée à 3 anneaux brisés 2.5D + traits radiaux + point focal doré central.
##   - AnimationPlayer fluide + IK analytique 2-os sur le bras avant en Aim_Hold + parabole de saut + ondes d'appui.

const TEX_GOLD_HALO: Texture2D = preload("res://labo/assets/gold_halo.png")
const TEX_SOFT_HALO: Texture2D = preload("res://labo/assets/soft_halo.png")

const COL_WHITE_FG := Color(0.955, 0.975, 1.00, 0.98)
const COL_WHITE_BG := Color(0.70, 0.78, 0.89, 0.74)
const COL_SLATE_FG := Color(0.361, 0.451, 0.580, 0.84) # #5C7394
const COL_SLATE_BG := Color(0.28, 0.36, 0.48, 0.52)
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)      # #F2D29B
const COL_GOLD_DIM := Color(0.90, 0.77, 0.54, 0.84)
const COL_GOLD_CORE := Color(1.00, 0.96, 0.86, 1.0)
const COL_VOID_INNER := Color(0.020, 0.026, 0.044, 0.90)

const ARM_L1 := 28.0
const ARM_L2 := 28.0

@onready var _skeleton: Skeleton2D = $Skeleton2D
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

var _current_anim: StringName = &"Idle"
var _time: float = 0.0
var _head_ring_a: float = 0.0
var _head_ring_b: float = 0.0
var _head_ring_c: float = 0.0
var _look_tilt: Vector2 = Vector2.ZERO
var _head_tighten: float = 0.0

var _aim_active: bool = false
var _aim_local_dir: Vector2 = Vector2.RIGHT
var _aim_ratio: float = 0.0
var _aim_ik_weight: float = 0.0

var _airborne: bool = false
var _air_local_vel: Vector2 = Vector2.ZERO
var _show_showcase_parabola: bool = false

var _dodge_fx_timer: float = 0.0
var _strike_fx_timer: float = 0.0
var _strike_fx_dur: float = 0.18
var _strike_is_parry: bool = false
var _strike_combo_idx: int = 1
var _invuln_tint: Color = Color.WHITE

var _halos: Dictionary = {}
var _halo_root: Node2D = null
var _landing_rings: Array[Dictionary] = []


func _ready() -> void:
	_build_animations()
	_build_additive_halos()
	play_state(&"Idle", true)
	queue_redraw()


func _build_additive_halos() -> void:
	_halo_root = Node2D.new()
	_halo_root.name = "AdditiveHalos"
	_halo_root.z_index = -1
	add_child(_halo_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var halo_specs := {
		"head": [TEX_GOLD_HALO, 0.46, Color(1.0, 0.92, 0.74, 0.34)],
		"tip_f": [TEX_GOLD_HALO, 0.28, Color(1.0, 0.90, 0.68, 0.70)],
		"tip_b": [TEX_GOLD_HALO, 0.22, Color(1.0, 0.88, 0.65, 0.46)],
		"ft_f": [TEX_GOLD_HALO, 0.28, Color(1.0, 0.90, 0.68, 0.70)],
		"ft_b": [TEX_GOLD_HALO, 0.22, Color(1.0, 0.88, 0.65, 0.46)],
		"hip": [TEX_GOLD_HALO, 0.18, Color(1.0, 0.88, 0.65, 0.34)],
		"kn_f": [TEX_GOLD_HALO, 0.16, Color(1.0, 0.88, 0.65, 0.28)],
		"el_f": [TEX_GOLD_HALO, 0.16, Color(1.0, 0.88, 0.65, 0.28)],
		"clav": [TEX_GOLD_HALO, 0.15, Color(1.0, 0.90, 0.70, 0.24)],
	}
	for key in halo_specs:
		var spec: Array = halo_specs[key]
		var spr := Sprite2D.new()
		spr.name = "Halo_%s" % key
		spr.texture = spec[0]
		spr.material = add_mat
		var sc: float = float(spec[1])
		spr.scale = Vector2(sc, sc)
		spr.modulate = spec[2]
		_halo_root.add_child(spr)
		_halos[key] = spr


func _build_animations() -> void:
	var lib := AnimationLibrary.new()

	# 1. Idle (respiration souple, stature élancée fidèle à la pose 1 de ref_hero_astrolabe.png)
	lib.add_animation(&"Idle", _make_anim(2.4, true, [
		[0.0, {
			"hip_pos": Vector2(0.0, -72.0), "spine_lo": -0.05, "spine_hi": 0.06, "head_y": -27.0,
			"sh_f": -0.22, "el_f": -0.08, "sh_b": 0.24, "el_b": 0.14,
			"th_f": -0.20, "kn_f": 0.06, "th_b": 0.18, "kn_b": 0.05,
		}],
		[1.2, {
			"hip_pos": Vector2(0.0, -74.5), "spine_lo": -0.02, "spine_hi": 0.04, "head_y": -28.5,
			"sh_f": -0.26, "el_f": -0.11, "sh_b": 0.28, "el_b": 0.17,
			"th_f": -0.19, "kn_f": 0.05, "th_b": 0.17, "kn_b": 0.04,
		}],
		[2.4, {
			"hip_pos": Vector2(0.0, -72.0), "spine_lo": -0.05, "spine_hi": 0.06, "head_y": -27.0,
			"sh_f": -0.22, "el_f": -0.08, "sh_b": 0.24, "el_b": 0.14,
			"th_f": -0.20, "kn_f": 0.06, "th_b": 0.18, "kn_b": 0.05,
		}],
	]))

	# 2. Run (foulée athlétique penchée vers l'avant, fidèle 1:1 à la pose 2 de ref_hero_astrolabe.png)
	lib.add_animation(&"Run", _make_anim(0.52, true, [
		[0.00, {
			"hip_pos": Vector2(2.0, -66.0), "spine_lo": 0.30, "spine_hi": 0.26, "head_y": -26.5,
			"sh_f": -0.58, "el_f": -1.36, "sh_b": 1.18, "el_b": -0.78,
			"th_f": -0.88, "kn_f": 0.44, "th_b": 0.72, "kn_b": 1.28,
		}],
		[0.13, {
			"hip_pos": Vector2(4.0, -74.0), "spine_lo": 0.34, "spine_hi": 0.26, "head_y": -27.0,
			"sh_f": 0.12, "el_f": -1.12, "sh_b": 0.18, "el_b": -0.92,
			"th_f": -0.24, "kn_f": 0.30, "th_b": -0.08, "kn_b": 1.42,
		}],
		[0.26, {
			"hip_pos": Vector2(2.0, -66.0), "spine_lo": 0.30, "spine_hi": 0.26, "head_y": -26.5,
			"sh_f": 1.05, "el_f": -0.78, "sh_b": -0.58, "el_b": -1.32,
			"th_f": 0.72, "kn_f": 1.26, "th_b": -0.86, "kn_b": 0.42,
		}],
		[0.39, {
			"hip_pos": Vector2(4.0, -74.0), "spine_lo": 0.34, "spine_hi": 0.26, "head_y": -27.0,
			"sh_f": 0.12, "el_f": -1.04, "sh_b": 0.12, "el_b": -1.04,
			"th_f": -0.08, "kn_f": 1.40, "th_b": -0.24, "kn_b": 0.30,
		}],
		[0.52, {
			"hip_pos": Vector2(2.0, -66.0), "spine_lo": 0.30, "spine_hi": 0.26, "head_y": -26.5,
			"sh_f": -0.58, "el_f": -1.36, "sh_b": 1.18, "el_b": -0.78,
			"th_f": -0.88, "kn_f": 0.44, "th_b": 0.72, "kn_b": 1.28,
		}],
	]))

	# 3. Jump_Rise (élan gracieux en l'air, fidèle à la pose 3 de ref_hero_astrolabe.png)
	lib.add_animation(&"Jump_Rise", _make_anim(0.32, false, [
		[0.00, {
			"hip_pos": Vector2(0.0, -76.0), "spine_lo": 0.20, "spine_hi": 0.06, "head_y": -27.0,
			"sh_f": 1.06, "el_f": -0.22, "sh_b": 0.74, "el_b": -0.28,
			"th_f": -1.06, "kn_f": 1.42, "th_b": 0.58, "kn_b": 0.22,
		}],
		[0.32, {
			"hip_pos": Vector2(0.0, -78.0), "spine_lo": 0.16, "spine_hi": 0.04, "head_y": -27.5,
			"sh_f": 1.18, "el_f": -0.18, "sh_b": 0.86, "el_b": -0.22,
			"th_f": -1.12, "kn_f": 1.48, "th_b": 0.66, "kn_b": 0.18,
		}],
	]))

	# 4. Jump_Apex (suspension aérienne légère)
	lib.add_animation(&"Jump_Apex", _make_anim(0.40, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -78.0), "spine_lo": 0.12, "spine_hi": 0.06, "head_y": -27.5,
			"sh_f": 0.74, "el_f": -0.45, "sh_b": -0.58, "el_b": -0.55,
			"th_f": -0.78, "kn_f": 1.12, "th_b": 0.28, "kn_b": 0.74,
		}],
		[0.20, {
			"hip_pos": Vector2(0.0, -79.5), "spine_lo": 0.14, "spine_hi": 0.08, "head_y": -28.0,
			"sh_f": 0.66, "el_f": -0.52, "sh_b": -0.66, "el_b": -0.60,
			"th_f": -0.72, "kn_f": 1.06, "th_b": 0.24, "kn_b": 0.68,
		}],
		[0.40, {
			"hip_pos": Vector2(0.0, -78.0), "spine_lo": 0.12, "spine_hi": 0.06, "head_y": -27.5,
			"sh_f": 0.74, "el_f": -0.45, "sh_b": -0.58, "el_b": -0.55,
			"th_f": -0.78, "kn_f": 1.12, "th_b": 0.28, "kn_b": 0.74,
		}],
	]))

	# 5. Fall (descente contrôlée jambes prêtes à l'impact)
	lib.add_animation(&"Fall", _make_anim(0.36, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -76.0), "spine_lo": 0.06, "spine_hi": 0.08, "head_y": -27.0,
			"sh_f": -1.18, "el_f": -0.42, "sh_b": 1.24, "el_b": 0.36,
			"th_f": -0.34, "kn_f": 0.26, "th_b": 0.24, "kn_b": 0.56,
		}],
		[0.18, {
			"hip_pos": Vector2(0.0, -77.5), "spine_lo": 0.08, "spine_hi": 0.10, "head_y": -27.5,
			"sh_f": -1.26, "el_f": -0.48, "sh_b": 1.32, "el_b": 0.42,
			"th_f": -0.30, "kn_f": 0.22, "th_b": 0.28, "kn_b": 0.62,
		}],
		[0.36, {
			"hip_pos": Vector2(0.0, -76.0), "spine_lo": 0.06, "spine_hi": 0.08, "head_y": -27.0,
			"sh_f": -1.18, "el_f": -0.42, "sh_b": 1.24, "el_b": 0.36,
			"th_f": -0.34, "kn_f": 0.26, "th_b": 0.24, "kn_b": 0.56,
		}],
	]))

	# 6. Wall_Slide (appui vertical net contre paroi d'obsidienne)
	lib.add_animation(&"Wall_Slide", _make_anim(0.36, true, [
		[0.00, {
			"hip_pos": Vector2(2.0, -72.0), "spine_lo": -0.08, "spine_hi": -0.06, "head_y": -26.5,
			"sh_f": -2.35, "el_f": 0.38, "sh_b": 0.82, "el_b": -0.35,
			"th_f": -0.76, "kn_f": 1.18, "th_b": 0.12, "kn_b": 0.32,
		}],
		[0.36, {
			"hip_pos": Vector2(2.0, -72.0), "spine_lo": -0.08, "spine_hi": -0.06, "head_y": -26.5,
			"sh_f": -2.35, "el_f": 0.38, "sh_b": 0.82, "el_b": -0.35,
			"th_f": -0.76, "kn_f": 1.18, "th_b": 0.12, "kn_b": 0.32,
		}],
	]))

	# 7. Dodge (esquive horizontale sèche et effilée)
	lib.add_animation(&"Dodge", _make_anim(0.18, false, [
		[0.00, {
			"hip_pos": Vector2(6.0, -58.0), "spine_lo": 0.54, "spine_hi": 0.42, "head_y": -25.0,
			"sh_f": 1.28, "el_f": -0.18, "sh_b": 1.48, "el_b": -0.12,
			"th_f": -0.62, "kn_f": 0.88, "th_b": 1.05, "kn_b": 0.35,
		}],
		[0.18, {
			"hip_pos": Vector2(8.0, -60.0), "spine_lo": 0.48, "spine_hi": 0.34, "head_y": -25.5,
			"sh_f": 1.15, "el_f": -0.25, "sh_b": 1.35, "el_b": -0.20,
			"th_f": -0.52, "kn_f": 0.72, "th_b": 0.92, "kn_b": 0.45,
		}],
	]))

	# 8. Strike_Parry (extension sèche vers l'avant + arc géométrique doré)
	lib.add_animation(&"Strike_Parry", _make_anim(0.20, false, [
		[0.00, {
			"hip_pos": Vector2(2.0, -66.0), "spine_lo": 0.16, "spine_hi": 0.10, "head_y": -26.5,
			"sh_f": -2.25, "el_f": -0.55, "sh_b": 0.96, "el_b": -0.45,
			"th_f": -0.56, "kn_f": 0.54, "th_b": 0.54, "kn_b": 0.18,
		}],
		[0.06, {
			"hip_pos": Vector2(8.0, -65.0), "spine_lo": 0.34, "spine_hi": 0.22, "head_y": -26.0,
			"sh_f": -1.52, "el_f": -0.06, "sh_b": 1.22, "el_b": -0.25,
			"th_f": -0.64, "kn_f": 0.62, "th_b": 0.66, "kn_b": 0.12,
		}],
		[0.20, {
			"hip_pos": Vector2(6.0, -67.0), "spine_lo": 0.24, "spine_hi": 0.14, "head_y": -26.5,
			"sh_f": -0.82, "el_f": -0.18, "sh_b": 0.98, "el_b": -0.32,
			"th_f": -0.52, "kn_f": 0.48, "th_b": 0.58, "kn_b": 0.16,
		}],
	]))

	# 8b. Jump_Parry (saut aérien + bras avant tendu en garde / parade pour planche de contrôle)
	lib.add_animation(&"Jump_Parry", _make_anim(0.24, false, [
		[0.00, {
			"hip_pos": Vector2(0.0, -76.0), "spine_lo": 0.22, "spine_hi": 0.10, "head_y": -27.0,
			"sh_f": -1.58, "el_f": -0.10, "sh_b": 1.10, "el_b": -0.28,
			"th_f": -1.04, "kn_f": 1.40, "th_b": 0.56, "kn_b": 0.22,
		}],
		[0.24, {
			"hip_pos": Vector2(0.0, -76.0), "spine_lo": 0.22, "spine_hi": 0.10, "head_y": -27.0,
			"sh_f": -1.58, "el_f": -0.10, "sh_b": 1.10, "el_b": -0.28,
			"th_f": -1.04, "kn_f": 1.40, "th_b": 0.56, "kn_b": 0.22,
		}],
	]))

	# 9. Aim_Hold (ancrage stable pendant que l'IK analytique pointe le bras avant sur la cible)
	lib.add_animation(&"Aim_Hold", _make_anim(0.60, true, [
		[0.00, {
			"hip_pos": Vector2(0.0, -65.0), "spine_lo": 0.14, "spine_hi": 0.10, "head_y": -26.5,
			"sh_f": -1.55, "el_f": -0.06, "sh_b": 0.98, "el_b": -0.36,
			"th_f": -0.46, "kn_f": 0.44, "th_b": 0.52, "kn_b": 0.16,
		}],
		[0.30, {
			"hip_pos": Vector2(0.0, -66.2), "spine_lo": 0.16, "spine_hi": 0.11, "head_y": -27.0,
			"sh_f": -1.55, "el_f": -0.06, "sh_b": 1.02, "el_b": -0.40,
			"th_f": -0.46, "kn_f": 0.42, "th_b": 0.52, "kn_b": 0.14,
		}],
		[0.60, {
			"hip_pos": Vector2(0.0, -65.0), "spine_lo": 0.14, "spine_hi": 0.10, "head_y": -26.5,
			"sh_f": -1.55, "el_f": -0.06, "sh_b": 0.98, "el_b": -0.36,
			"th_f": -0.46, "kn_f": 0.44, "th_b": 0.52, "kn_b": 0.16,
		}],
	]))

	if _anim_player.has_animation_library(&""):
		_anim_player.remove_animation_library(&"")
	_anim_player.add_animation_library(&"", lib)

	# Crossfades nerveux entre états
	for a in [&"Idle", &"Run", &"Jump_Rise", &"Jump_Apex", &"Fall", &"Wall_Slide", &"Dodge", &"Strike_Parry", &"Aim_Hold"]:
		for b in [&"Idle", &"Run", &"Jump_Rise", &"Jump_Apex", &"Fall", &"Wall_Slide", &"Dodge", &"Strike_Parry", &"Aim_Hold"]:
			if a != b:
				var bt: float = 0.04 if (b == &"Dodge" or b == &"Strike_Parry") else 0.09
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
	## Utilisé pour les planches de contrôle de poses déterministes (01_hero_astrolabe_poses.png).
	_current_anim = anim_name
	if _anim_player and _anim_player.has_animation(anim_name):
		_anim_player.play(anim_name, 0.0)
		_anim_player.seek(seek_time, true)
		_anim_player.pause()
	if _aim_active:
		_apply_front_arm_ik(1.0)
	_sync_halos()
	queue_redraw()


func set_motion_context(local_vel: Vector2, is_airborne: bool, invuln_col: Color) -> void:
	_airborne = is_airborne
	_air_local_vel = local_vel
	_invuln_tint = invuln_col
	var target_tilt := Vector2(clampf(local_vel.x / 460.0, -1.0, 1.0), clampf(local_vel.y / 650.0, -1.0, 1.0))
	_look_tilt = _look_tilt.lerp(target_tilt, 0.16)


func set_aim_context(active: bool, local_dir: Vector2, gauge_ratio: float) -> void:
	_aim_active = active
	if local_dir.length_squared() > 0.001:
		_aim_local_dir = local_dir.normalized()
	_aim_ratio = clampf(gauge_ratio, 0.0, 1.0)


func trigger_dodge_fx() -> void:
	_dodge_fx_timer = 0.22


func trigger_strike_fx(is_parry: bool, combo_idx: int) -> void:
	_strike_is_parry = is_parry
	_strike_combo_idx = combo_idx
	_strike_fx_dur = 0.22 if is_parry else 0.17
	_strike_fx_timer = _strike_fx_dur


func trigger_landing_wave(local_foot_x: float = 0.0, intensity: float = 1.0) -> void:
	_landing_rings.append({
		"x": local_foot_x,
		"age": 0.0,
		"dur": 0.42,
		"max_rx": lerpf(26.0, 56.0, clampf(intensity, 0.0, 1.0)),
	})
	if _landing_rings.size() > 4:
		_landing_rings.remove_at(0)


func set_showcase_parabola(enabled: bool) -> void:
	_show_showcase_parabola = enabled


func get_front_tip_global_position() -> Vector2:
	return _b_tip_f.global_position if is_instance_valid(_b_tip_f) else global_position + Vector2(28.0, -76.0)


func get_head_global_position() -> Vector2:
	return _b_head.global_position if is_instance_valid(_b_head) else global_position + Vector2(0.0, -120.0)


func step_visuals(delta: float) -> void:
	_time += delta
	var spin_mult: float = 1.65 if (_current_anim == &"Run" or _current_anim == &"Dodge") else (0.55 if _aim_active else 1.0)
	_head_ring_a += delta * 0.55 * spin_mult
	_head_ring_b -= delta * 0.42 * spin_mult
	_head_ring_c += delta * 0.28 * spin_mult

	var target_tight: float = 1.0 if (_aim_active or _dodge_fx_timer > 0.0) else 0.0
	_head_tighten = lerpf(_head_tighten, target_tight, 1.0 - exp(-14.0 * delta))

	var target_ik: float = 1.0 if _aim_active else 0.0
	_aim_ik_weight = lerpf(_aim_ik_weight, target_ik, 1.0 - exp(-22.0 * delta))
	if _aim_ik_weight > 0.02:
		_apply_front_arm_ik(_aim_ik_weight)

	if _dodge_fx_timer > 0.0:
		_dodge_fx_timer = maxf(0.0, _dodge_fx_timer - delta)
	if _strike_fx_timer > 0.0:
		_strike_fx_timer = maxf(0.0, _strike_fx_timer - delta)

	for i in range(_landing_rings.size() - 1, -1, -1):
		_landing_rings[i]["age"] = float(_landing_rings[i]["age"]) + delta
		if float(_landing_rings[i]["age"]) >= float(_landing_rings[i]["dur"]):
			_landing_rings.remove_at(i)

	_sync_halos()
	queue_redraw()


func _apply_front_arm_ik(weight: float) -> void:
	## IK analytique 2-os (invariant au flip facing) : pointe HandTipF exactement sur _aim_local_dir.
	if not is_instance_valid(_b_sh_f) or not is_instance_valid(_b_el_f):
		return
	var base_ang: float = atan2(_aim_local_dir.y, _aim_local_dir.x) - PI * 0.5
	var parent_rot: float = _b_hip.rotation + _b_spine_lo.rotation + _b_spine_hi.rotation + _b_clavicle.rotation
	# Triangle isocèle (ARM_L1 == ARM_L2) : flexion coude naturelle 0.15 rad -> HandTipF pile sur _aim_local_dir
	var bend_a: float = 0.15
	var desired_sh: float = base_ang - parent_rot + bend_a
	var desired_el: float = -2.0 * bend_a

	_b_sh_f.rotation = lerp_angle(_b_sh_f.rotation, desired_sh, weight)
	_b_el_f.rotation = lerp_angle(_b_el_f.rotation, desired_el, weight)


func _pt(b: Bone2D) -> Vector2:
	return to_local(b.global_position)


func _sync_halos() -> void:
	if _halos.is_empty():
		return
	(_halos["head"] as Sprite2D).position = _pt(_b_head)
	(_halos["tip_f"] as Sprite2D).position = _pt(_b_tip_f)
	(_halos["tip_b"] as Sprite2D).position = _pt(_b_tip_b)
	(_halos["ft_f"] as Sprite2D).position = _pt(_b_ft_f)
	(_halos["ft_b"] as Sprite2D).position = _pt(_b_ft_b)
	(_halos["hip"] as Sprite2D).position = _pt(_b_hip)
	(_halos["kn_f"] as Sprite2D).position = _pt(_b_kn_f)
	(_halos["el_f"] as Sprite2D).position = _pt(_b_el_f)
	(_halos["clav"] as Sprite2D).position = _pt(_b_clavicle)

	var aim_boost: float = 1.35 if _aim_active else 1.0
	(_halos["tip_f"] as Sprite2D).scale = Vector2(0.28, 0.28) * aim_boost


func _draw() -> void:
	if not is_instance_valid(_b_hip):
		return

	var p_hip := _pt(_b_hip)
	var p_sp_lo := _pt(_b_spine_lo)
	var p_sp_hi := _pt(_b_spine_hi)
	var p_clav := _pt(_b_clavicle)
	var p_head := _pt(_b_head)

	var p_sh_f := _pt(_b_sh_f)
	var p_el_f := _pt(_b_el_f)
	var p_tip_f := _pt(_b_tip_f)

	var p_sh_b := _pt(_b_sh_b)
	var p_el_b := _pt(_b_el_b)
	var p_tip_b := _pt(_b_tip_b)

	var p_th_f := _pt(_b_th_f)
	var p_kn_f := _pt(_b_kn_f)
	var p_ft_f := _pt(_b_ft_f)

	var p_th_b := _pt(_b_th_b)
	var p_kn_b := _pt(_b_kn_b)
	var p_ft_b := _pt(_b_ft_b)

	var w_fg := COL_WHITE_FG * _invuln_tint
	var w_bg := COL_WHITE_BG * _invuln_tint
	var s_fg := COL_SLATE_FG * _invuln_tint
	var s_bg := COL_SLATE_BG * _invuln_tint

	# 0. Accents mathématiques sous le corps (parabole de saut + ondes d'atterrissage + sillage d'esquive)
	_draw_landing_waves()
	if _airborne or _show_showcase_parabola:
		_draw_jump_parabola(p_hip)
	if _dodge_fx_timer > 0.0:
		_draw_dodge_dashes(p_hip, p_clav)

	# 1. Membres ARRIÈRE (légèrement plus fins/sombres pour la profondeur 2D authentique)
	_draw_bone_limb(p_sh_b, p_el_b, 2.8, w_bg, s_bg, 1.45, 1.05, 1, Vector2(-4.4, 1.8))
	_draw_bone_limb(p_el_b, p_tip_b, 2.4, w_bg, s_bg, 1.38, 1.00, 2, Vector2(-4.0, 1.6))
	_draw_bone_limb(p_th_b, p_kn_b, 3.2, w_bg, s_bg, 1.55, 1.12, 3, Vector2(-4.8, 1.8))
	_draw_bone_limb(p_kn_b, p_ft_b, 2.6, w_bg, s_bg, 1.45, 1.08, 0, Vector2(-4.4, 1.8))

	_draw_joint_protractor(p_sh_b, p_el_b, p_tip_b, 6.0, 3, 0.52)
	_draw_joint_protractor(p_th_b, p_kn_b, p_ft_b, 6.4, 3, 0.55)
	_draw_focal_dot(p_el_b, 1.5, 0.65)
	_draw_focal_dot(p_kn_b, 1.6, 0.68)

	# 2. Colonne vertébrale courbée + Pont claviculaire
	var spine_ctrl: Vector2 = (p_hip + p_clav) * 0.5 + Vector2(-5.2, -2.5) if (p_clav - p_hip).x > 4.0 else (p_hip + p_clav) * 0.5 + Vector2(3.0, 0.0)
	_draw_dashed_curve(p_hip + Vector2(-4.8, 1.5), spine_ctrl + Vector2(-5.2, 1.7), p_clav + Vector2(-4.4, 1.5), _dash_pattern(4), s_fg, 1.35)
	_draw_dashed_curve(p_hip, spine_ctrl, p_clav, _dash_pattern(0), w_fg, 2.05)

	# Arc claviculaire reliant épaule arrière -> haut colonne -> épaule avant
	var clav_ctrl: Vector2 = p_clav + Vector2(0.0, -3.5)
	_draw_solid_curve(p_sh_b, clav_ctrl, p_sh_f, COL_GOLD_DIM, 1.2, 10)
	_draw_focal_dot(p_clav, 1.9, 0.90)
	_draw_focal_dot(p_sh_f, 1.5, 0.75)
	_draw_focal_dot(p_sh_b, 1.3, 0.58)

	# 3. Membres AVANT (traits blancs lumineux variés + échos bleu-ardoise #5C7394 nets et bien détachés)
	_draw_bone_limb(p_th_f, p_kn_f, -3.4, w_fg, s_fg, 2.10, 1.35, 0, Vector2(-5.0, 2.0))
	_draw_bone_limb(p_kn_f, p_ft_f, -2.6, w_fg, s_fg, 1.98, 1.28, 1, Vector2(-4.6, 1.8))
	_draw_bone_limb(p_sh_f, p_el_f, -2.8, w_fg, s_fg, 1.98, 1.28, 2, Vector2(-4.6, 1.8))
	_draw_bone_limb(p_el_f, p_tip_f, -2.2, w_fg, s_fg, 1.90, 1.24, 3, Vector2(-4.2, 1.6))

	# 4. Micro-arcs de graduation dorés dynamiques (hanche, genou avant, coude avant)
	_draw_hip_angle_arc(p_clav, p_hip, p_kn_f)
	_draw_joint_protractor(p_th_f, p_kn_f, p_ft_f, 7.6, 4, 0.92)
	_draw_joint_protractor(p_sh_f, p_el_f, p_tip_f, 7.0, 4, 0.90)

	_draw_focal_dot(p_hip, 2.3, 0.96)
	_draw_focal_dot(p_kn_f, 2.1, 0.92)
	_draw_focal_dot(p_el_f, 2.0, 0.90)

	# 5. Quatre points focaux dorés chauds aux extrémités (zéro main, zéro pied)
	_draw_extremity_point(p_tip_b, 2.4, 0.80)
	_draw_extremity_point(p_ft_b, 2.4, 0.82)
	_draw_extremity_point(p_tip_f, 3.0 if not _aim_active else 3.5, 1.0)
	_draw_extremity_point(p_ft_f, 2.9, 1.0)

	# 6. Tête Astrolabe Optique Ouvert (anneaux brisés 2.5D + traits radiaux + point focal central)
	_draw_astrolabe_head(p_head, w_fg, s_fg)

	# 7. Arcs géométriques d'action (Frappe/Parade & Visée Tactique directement depuis p_tip_f)
	if _strike_fx_timer > 0.0:
		_draw_strike_parry_arc(p_tip_f)
	if _aim_active:
		_draw_aim_tactical_optics(p_tip_f)


func _dash_pattern(variant: int) -> Array:
	## Alternance organique de traits longs, moyens, courts et micro-tirets avec espaces vides nets.
	match variant % 5:
		0:
			return [[0.08, 0.35], [0.44, 0.49], [0.58, 0.80], [0.88, 0.93]]
		1:
			return [[0.08, 0.25], [0.34, 0.62], [0.71, 0.77], [0.86, 0.93]]
		2:
			return [[0.08, 0.40], [0.49, 0.54], [0.63, 0.83], [0.90, 0.94]]
		3:
			return [[0.08, 0.22], [0.31, 0.37], [0.46, 0.76], [0.85, 0.92]]
		_:
			return [[0.10, 0.42], [0.53, 0.65], [0.75, 0.93]]


func _draw_bone_limb(
	p0: Vector2, p1: Vector2, bow: float,
	col_main: Color, col_echo: Color,
	w_main: float, w_echo: float,
	pattern_id: int, echo_offset: Vector2
) -> void:
	var seg: Vector2 = p1 - p0
	if seg.length_squared() < 4.0:
		return
	var perp: Vector2 = seg.orthogonal().normalized()
	var mid: Vector2 = (p0 + p1) * 0.5 + perp * bow
	_draw_dashed_curve(p0 + echo_offset, mid + echo_offset, p1 + echo_offset, _dash_pattern(pattern_id + 4), col_echo, w_echo)
	_draw_dashed_curve(p0, mid, p1, _dash_pattern(pattern_id), col_main, w_main)


func _eval_quad(p0: Vector2, c: Vector2, p1: Vector2, t: float) -> Vector2:
	var u: float = 1.0 - t
	return (u * u) * p0 + (2.0 * u * t) * c + (t * t) * p1


func _draw_dashed_curve(p0: Vector2, c: Vector2, p1: Vector2, spans: Array, col: Color, width: float) -> void:
	for sp in spans:
		var t0: float = float(sp[0])
		var t1: float = float(sp[1])
		var steps: int = maxi(3, int(ceil((t1 - t0) * 14.0)))
		var pts := PackedVector2Array()
		for i in range(steps + 1):
			var t: float = lerpf(t0, t1, float(i) / float(steps))
			pts.append(_eval_quad(p0, c, p1, t))
		draw_polyline(pts, col, width, true)
		var r_cap: float = width * 0.44
		draw_circle(pts[0], r_cap, col)
		draw_circle(pts[pts.size() - 1], r_cap, col)


func _draw_solid_curve(p0: Vector2, c: Vector2, p1: Vector2, col: Color, width: float, steps: int = 10) -> void:
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		pts.append(_eval_quad(p0, c, p1, float(i) / float(steps)))
	draw_polyline(pts, col, width, true)


func _draw_focal_dot(pos: Vector2, radius: float, alpha_mult: float) -> void:
	draw_circle(pos, radius, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.92 * alpha_mult))
	draw_circle(pos, radius * 0.52, Color(COL_GOLD_CORE.r, COL_GOLD_CORE.g, COL_GOLD_CORE.b, 0.95 * alpha_mult))


func _draw_extremity_point(pos: Vector2, radius: float, alpha_mult: float) -> void:
	draw_circle(pos, radius * 1.45, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.24 * alpha_mult))
	draw_circle(pos, radius, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.96 * alpha_mult))
	draw_circle(pos, radius * 0.55, Color(COL_GOLD_CORE.r, COL_GOLD_CORE.g, COL_GOLD_CORE.b, 1.0 * alpha_mult))


func _draw_joint_protractor(p_prev: Vector2, p_joint: Vector2, p_next: Vector2, radius: float, tick_count: int, alpha_mult: float) -> void:
	## Dessine un micro-arc de graduation doré du côté convexe de la flexion, s'ouvrant selon l'angle réel.
	var v_in: Vector2 = (p_prev - p_joint).normalized()
	var v_out: Vector2 = (p_next - p_joint).normalized()
	var dot_val: float = clampf(v_in.dot(v_out), -1.0, 1.0)
	var inner_angle: float = acos(dot_val) # PI = droit, plus petit = plus fléchi
	var bend_ratio: float = clampf((PI - inner_angle) / (PI * 0.72), 0.14, 1.0)

	var bisector: Vector2 = v_in + v_out
	if bisector.length_squared() < 0.001:
		bisector = v_in.orthogonal()
	else:
		# Côté extérieur de la flexion (opposé au bissecteur intérieur)
		bisector = -bisector.normalized()

	var center_ang: float = bisector.angle()
	var half_span: float = lerpf(0.32, 0.86, bend_ratio)
	var col_arc := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, (0.28 + 0.60 * bend_ratio) * alpha_mult)
	draw_arc(p_joint, radius, center_ang - half_span, center_ang + half_span, 12, col_arc, 1.05, true)

	for i in range(tick_count):
		var u: float = float(i) / float(maxi(1, tick_count - 1))
		var a: float = lerpf(center_ang - half_span * 0.90, center_ang + half_span * 0.90, u)
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var tick_len: float = 2.4 if (i == 0 or i == tick_count - 1) else 3.4
		draw_line(p_joint + dir * (radius + 0.4), p_joint + dir * (radius + tick_len), col_arc, 0.95, true)


func _draw_hip_angle_arc(p_clav: Vector2, p_hip: Vector2, p_kn_f: Vector2) -> void:
	## Arc d'angle géométrique (θ) à la hanche entre colonne et cuisse avant.
	var a_spine: float = (p_clav - p_hip).angle()
	var a_thigh: float = (p_kn_f - p_hip).angle()
	var diff: float = wrapf(a_thigh - a_spine, -PI, PI)
	if absf(diff) < 0.25:
		return
	var r: float = 10.5
	var col := Color(COL_GOLD_DIM.r, COL_GOLD_DIM.g, COL_GOLD_DIM.b, 0.72)
	var a0: float = a_spine + signf(diff) * 0.14
	var a1: float = a_spine + diff * 0.82
	draw_arc(p_hip, r, minf(a0, a1), maxf(a0, a1), 12, col, 1.1, true)
	var mid_a: float = (a0 + a1) * 0.5
	var dir: Vector2 = Vector2(cos(mid_a), sin(mid_a))
	draw_line(p_hip + dir * (r - 1.5), p_hip + dir * (r + 3.4), col, 1.0, true)


func _draw_astrolabe_head(center: Vector2, w_fg: Color, s_fg: Color) -> void:
	## Tête Astrolabe Optique Ouvert : 3 anneaux brisés 2.5D + traits radiaux + centre noir vide + point doré.
	var sc: float = 1.0 - _head_tighten * 0.08
	var tilt_x: float = clampf(_look_tilt.x * 0.14, -0.18, 0.18)
	var aim_shift: Vector2 = (_aim_local_dir * 3.0) if _aim_active else Vector2(_look_tilt.x * 2.5, _look_tilt.y * 1.4)
	var c: Vector2 = center + aim_shift

	# Centre noir optique propre (aéré comme sur ref_hero_astrolabe.png)
	draw_circle(c, 16.5 * sc, COL_VOID_INNER)

	# 1. Anneau bleu-ardoise profond (écho 2.5D décalé en arrière-plan)
	var c_slate: Vector2 = c + Vector2(-2.8, 1.6)
	_draw_elliptical_arc(c_slate, 19.2 * sc, 18.2 * sc, 0.22, _head_ring_b + 0.15, _head_ring_b + 1.85, s_fg, 1.35)
	_draw_elliptical_arc(c_slate, 19.2 * sc, 18.2 * sc, 0.22, _head_ring_b + 2.40, _head_ring_b + 4.35, s_fg, 1.25)
	_draw_elliptical_arc(c_slate, 19.2 * sc, 18.2 * sc, 0.22, _head_ring_b + 4.95, _head_ring_b + 5.75, s_fg, 1.15)

	# 2. Anneau intérieur lumineux blanc craie (2-3 arcs brisés nets bien aérés)
	var rx_in: float = (14.8 - absf(tilt_x) * 3.8) * sc
	var ry_in: float = 15.2 * sc
	_draw_elliptical_arc(c, rx_in, ry_in, -0.18 + tilt_x, _head_ring_a - 2.30, _head_ring_a - 0.65, w_fg, 2.05)
	_draw_elliptical_arc(c, rx_in, ry_in, -0.18 + tilt_x, _head_ring_a + 0.35, _head_ring_a + 1.80, w_fg, 1.95)
	_draw_elliptical_arc(c, rx_in, ry_in, -0.18 + tilt_x, _head_ring_a + 2.45, _head_ring_a + 3.05, Color(w_fg.r, w_fg.g, w_fg.b, 0.72), 1.50)

	# 3. Anneau extérieur champagne-or de calibration + traits radiaux fins
	var rx_out: float = 21.8 * sc
	var ry_out: float = 20.8 * sc
	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.86)
	_draw_elliptical_arc(c, rx_out, ry_out, 0.12, _head_ring_c - 1.15, _head_ring_c + 1.15, g_col, 1.35)
	_draw_elliptical_arc(c, rx_out, ry_out, 0.12, _head_ring_c + 1.80, _head_ring_c + 3.25, g_col, 1.20)
	_draw_elliptical_arc(c, rx_out, ry_out, 0.12, _head_ring_c + 3.90, _head_ring_c + 4.55, Color(w_fg.r, w_fg.g, w_fg.b, 0.80), 1.25)

	# Traits radiaux fins de calibration (alternance or & blanc craie autour de l'astrolabe)
	var tick_angles := [0.0, 0.68, 1.48, 2.25, 3.12, 3.92, 4.78, 5.52]
	for i in range(tick_angles.size()):
		var a: float = tick_angles[i] + _head_ring_c * 0.55
		var dir: Vector2 = Vector2(cos(a), sin(a))
		var inner_r: float = (15.8 if i % 2 == 0 else 17.6) * sc
		var outer_r: float = (26.6 if i % 3 == 0 else 24.4) * sc
		var tcol: Color = Color(w_fg.r, w_fg.g, w_fg.b, 0.74) if (i % 3 == 1) else Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.80)
		draw_line(c + dir * inner_r, c + dir * outer_r, tcol, 1.05, true)

	# Point focal doré unique au centre vide
	_draw_extremity_point(c, 2.7, 1.0)


func _draw_elliptical_arc(center: Vector2, rx: float, ry: float, tilt: float, a0: float, a1: float, col: Color, width: float) -> void:
	var steps: int = maxi(8, int(ceil(absf(a1 - a0) * 10.0)))
	var pts := PackedVector2Array()
	var ct: float = cos(tilt)
	var st: float = sin(tilt)
	for i in range(steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var lx: float = cos(a) * rx
		var ly: float = sin(a) * ry
		pts.append(center + Vector2(lx * ct - ly * st, lx * st + ly * ct))
	draw_polyline(pts, col, width, true)
	draw_circle(pts[0], width * 0.42, col)
	draw_circle(pts[pts.size() - 1], width * 0.42, col)


func _draw_jump_parabola(p_hip: Vector2) -> void:
	## Fine trajectoire parabolique dorée en pointillés discrets sous le saut (fidèle à Pose 3 de la référence).
	var p0 := Vector2(-46.0, 28.0)
	var ctrl := Vector2(2.0, -8.0)
	var p1 := Vector2(54.0, 12.0)
	if not _show_showcase_parabola:
		var vx: float = clampf(_air_local_vel.x * 0.11, -36.0, 48.0)
		var vy: float = clampf(_air_local_vel.y * 0.045, -24.0, 24.0)
		p0 = Vector2(-42.0 - vx * 0.45, p_hip.y + 78.0 - vy * 0.5)
		ctrl = Vector2(0.0, p_hip.y + 42.0)
		p1 = Vector2(44.0 + vx * 0.45, p_hip.y + 68.0 + vy * 0.5)

	var segs: int = 16
	for i in range(segs):
		var u0: float = float(i) / float(segs)
		var u1: float = (float(i) + 0.52) / float(segs)
		var env: float = sin(clampf((u0 + u1) * 0.5, 0.0, 1.0) * PI)
		var a_pt: Vector2 = _eval_quad(p0, ctrl, p1, u0)
		var b_pt: Vector2 = _eval_quad(p0, ctrl, p1, u1)
		draw_line(a_pt, b_pt, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, env * 0.62), 1.25, true)


func _draw_landing_waves() -> void:
	## Double onde concentrique fine sous les points d'appui à l'atterrissage.
	for ring in _landing_rings:
		var u: float = clampf(float(ring["age"]) / float(ring["dur"]), 0.0, 1.0)
		var ease_u: float = 1.0 - pow(1.0 - u, 2.2)
		var rx: float = lerpf(8.0, float(ring["max_rx"]), ease_u)
		var ry: float = rx * 0.24
		var c := Vector2(float(ring["x"]), 0.0)
		var alpha: float = (1.0 - u) * 0.82
		_draw_elliptical_arc(c, rx, ry, 0.0, 0.0, TAU, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.78), 1.25)
		_draw_elliptical_arc(c, rx * 0.64, ry * 0.64, 0.0, 0.0, TAU, Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, alpha * 0.90), 1.45)


func _draw_dodge_dashes(p_hip: Vector2, p_clav: Vector2) -> void:
	var u: float = clampf(_dodge_fx_timer / 0.22, 0.0, 1.0)
	var rows := [
		[p_clav + Vector2(-18.0, -4.0), 34.0, COL_WHITE_FG],
		[p_hip + Vector2(-22.0, -14.0), 46.0, COL_GOLD],
		[p_hip + Vector2(-16.0, 4.0), 38.0, COL_SLATE_FG],
		[p_hip + Vector2(-28.0, 22.0), 28.0, COL_WHITE_BG],
	]
	for r in rows:
		var s: Vector2 = r[0]
		var l: float = float(r[1]) * u
		var c: Color = r[2]
		draw_line(s, s - Vector2(l, 0.0), Color(c.r, c.g, c.b, c.a * u * 0.85), 1.5, true)


func _draw_strike_parry_arc(tip_pos: Vector2) -> void:
	var u: float = 1.0 - clampf(_strike_fx_timer / maxf(_strike_fx_dur, 0.01), 0.0, 1.0)
	var alpha: float = sin(clampf(1.0 - u, 0.0, 1.0) * PI * 0.5)
	var arc_center: Vector2 = tip_pos - Vector2(18.0, 0.0)
	var r_outer: float = 54.0 if _strike_is_parry else (48.0 if _strike_combo_idx == 3 else 40.0)
	var a0: float = -1.35 if (_strike_combo_idx % 2 == 1) else -0.55
	var a1: float = 0.72 if (_strike_combo_idx % 2 == 1) else 1.25
	if _strike_is_parry:
		a0 = -1.65
		a1 = 1.65

	# Arc doré + arc blanc craie concentrique + graduations radiales sur la tranche
	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha * 0.94)
	var w_col := Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, alpha * 0.92)
	draw_arc(arc_center, r_outer, a0, a1, 24, g_col, 2.8 if _strike_is_parry else 2.2, true)
	draw_arc(arc_center, r_outer - 7.5, a0 + 0.16, a1 - 0.16, 20, w_col, 1.8, true)
	draw_arc(arc_center, r_outer - 14.0, a0 + 0.30, a1 - 0.30, 16, Color(COL_SLATE_FG.r, COL_SLATE_FG.g, COL_SLATE_FG.b, alpha * 0.65), 1.2, true)
	for k in range(5):
		var a: float = lerpf(a0 + 0.15, a1 - 0.15, float(k) / 4.0)
		var d: Vector2 = Vector2(cos(a), sin(a))
		draw_line(arc_center + d * (r_outer - 3.0), arc_center + d * (r_outer + 7.5), g_col, 1.2, true)


func _draw_aim_tactical_optics(tip_pos: Vector2) -> void:
	## Crochets tactiques [ ] + jauge circulaire + rayon de visée partant DIRECTEMENT du point doré avant (tip_pos).
	var dir: Vector2 = _aim_local_dir.normalized()
	var perp: Vector2 = dir.orthogonal()
	var g_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.90)
	var w_col := Color(COL_WHITE_FG.r, COL_WHITE_FG.g, COL_WHITE_FG.b, 0.88)

	# Crochets tactiques [ ] encadrant la pièce '−' devant le point doré avant (sans jamais chevaucher le point)
	var bracket_c: Vector2 = tip_pos + dir * 28.0
	for side in [-1.0, 1.0]:
		var p_edge: Vector2 = bracket_c + dir * (side * 15.0)
		var pts := PackedVector2Array([
			p_edge - dir * (side * 4.5) - perp * 12.5,
			p_edge - perp * 12.5,
			p_edge + perp * 12.5,
			p_edge - dir * (side * 4.5) + perp * 12.5,
		])
		draw_polyline(pts, w_col, 1.55, true)

	# Jauge de ralenti tactique (arc doré décroissant autour de tip_pos)
	var rem: float = maxf(0.02, 1.0 - _aim_ratio)
	draw_arc(tip_pos, 9.5, -PI * 0.5, -PI * 0.5 + TAU * rem, 24, g_col, 1.45, true)

	# Rayon de visée en tirets dorés partant directement du point doré avant (après le crochet droit)
	var ray_len: float = 420.0
	var step_d: float = 18.0
	var d_cur: float = 48.0
	while d_cur < ray_len:
		var d_end: float = minf(ray_len, d_cur + 10.5)
		var fade: float = 1.0 - (d_cur / ray_len) * 0.78
		draw_line(tip_pos + dir * d_cur, tip_pos + dir * d_end, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.85 * fade), 1.55, true)
		d_cur += step_d
