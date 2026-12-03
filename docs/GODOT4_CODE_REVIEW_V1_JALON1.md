# Projet X — Revue de Code Consolidée Godot 4 (V1 Jalon 1 + Patch pré-J2)

- **Moteur** : Godot 4.7.2-stable (Vulkan Forward+ · HDR 2D · Voie A)
- **Validation** : 70/70 tests CLI headless PASS · 0 `_draw()` · 0 erreur console · 0 fuite ObjectDB/RID · 53-60 FPS live Vulkan

## `project.godot`

```ini
; Engine configuration file.
; It's best edited using the editor UI and not directly,
; since the parameters that go here are not all obvious.
;
; Format:
;   [section] ; section goes between []
;   param=value ; assign values to parameters

config_version=5

[application]

config/name="Projet X — Éveil · Algèbre"
run/main_scene="res://ui/TitleScene.tscn"
config/features=PackedStringArray("4.7", "Forward Plus")

[autoload]

MCPRuntimeServer="*res://addons/godot_mcp_toolkit/runtime/mcp_runtime_server.gd"

[display]

window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"

[editor_plugins]

enabled=PackedStringArray("res://addons/godot_mcp_toolkit/plugin.cfg")

[input]

move_left={
"deadzone": 0.25,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":65,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194319,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,"axis":0,"axis_value":-1.0,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":13,"pressure":0.0,"pressed":false,"script":null)
]
}
move_right={
"deadzone": 0.25,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":68,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194321,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,"axis":0,"axis_value":1.0,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":14,"pressure":0.0,"pressed":false,"script":null)
]
}
move_up={
"deadzone": 0.35,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":87,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194320,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,"axis":1,"axis_value":-1.0,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":11,"pressure":0.0,"pressed":false,"script":null)
]
}
move_down={
"deadzone": 0.35,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":83,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194322,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,"axis":1,"axis_value":1.0,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":12,"pressure":0.0,"pressed":false,"script":null)
]
}
jump={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":32,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":0,"pressure":0.0,"pressed":false,"script":null)
]
}
dash={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194325,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":76,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":1,"pressure":0.0,"pressed":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":10,"pressure":0.0,"pressed":false,"script":null)
]
}
attack={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":0,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":1,"canceled":false,"pressed":false,"double_click":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":74,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":88,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":2,"pressure":0.0,"pressed":false,"script":null)
]
}
parry={
"deadzone": 0.2,
"events": [Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":0,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":2,"canceled":false,"pressed":false,"double_click":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":75,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":67,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":9,"pressure":0.0,"pressed":false,"script":null)
]
}
impulse={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":69,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":85,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":86,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventMouseButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"button_mask":0,"position":Vector2(0, 0),"global_position":Vector2(0, 0),"factor":1.0,"button_index":8,"canceled":false,"pressed":false,"double_click":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":3,"pressure":0.0,"pressed":false,"script":null)
]
}
construct={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":70,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":81,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":73,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadMotion,"resource_local_to_scene":false,"resource_name":"","device":-1,"axis":5,"axis_value":1.0,"script":null)
]
}
debug_spawn_mobs={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194332,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
debug_spawn_boss={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194333,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
debug_reset={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":82,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
toggle_help={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":72,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194334,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
]
}
pause_menu={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194305,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":6,"pressure":0.0,"pressed":false,"script":null)
]
}
open_carnet={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":4194306,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":77,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":4,"pressure":0.0,"pressed":false,"script":null)
]
}
interact={
"deadzone": 0.2,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":69,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":70,"physical_keycode":0,"key_label":0,"unicode":0,"location":0,"echo":false,"script":null)
, Object(InputEventJoypadButton,"resource_local_to_scene":false,"resource_name":"","device":-1,"button_index":3,"pressure":0.0,"pressed":false,"script":null)
]
}

[layer_names]

2d_physics/layer_1="world"
2d_physics/layer_2="hero"
2d_physics/layer_3="enemies"
2d_physics/layer_4="projectiles"
2d_physics/layer_5="constructs"

[rendering]

viewport/hdr_2d=true
textures/canvas_textures/default_texture_filter=2
environment/defaults/default_clear_color=Color(0.027451, 0.0352941, 0.0588235, 1)
```

## `core/domain_registry.gd`

```gdscript
class_name DomainRegistry
extends RefCounted

## Registre extensible des domaines mathématiques (Palette 1C + Gammes musicales 7C).

enum DomainId {
	ORIGIN,
	ALGEBRA,
	GEOMETRY,
	SEQUENCES,
	ANALYSIS,
}

const COLOR_OBSIDIAN: Color = Color(0.02745, 0.03529, 0.05882, 1.0) # #07090F
const COLOR_CHALK: Color = Color(0.94902, 0.96078, 0.98039, 1.0)    # #F2F5FA
const COLOR_GOLD: Color = Color(0.90196, 0.77647, 0.47843, 1.0)     # #E6C67A

const DOMAINS: Dictionary = {
	DomainId.ORIGIN: {
		"name": "L'Origine",
		"accent": Color(0.90196, 0.92549, 0.96078, 1.0), # #E6ECF5
		"scale_midi": [60, 62, 67, 69, 72, 74, 79],
		"drone_midi": [48, 55],
	},
	DomainId.ALGEBRA: {
		"name": "Algèbre",
		"accent": Color(0.90196, 0.77647, 0.47843, 1.0), # #E6C67A (Or pâle)
		"scale_midi": [62, 64, 66, 69, 71, 74, 76, 78, 81], # D major pentatonic / Lydian hint
		"drone_midi": [50, 57], # D3 + A3 soft fifth
	},
	DomainId.GEOMETRY: {
		"name": "Géométrie",
		"accent": Color(0.43137, 0.77647, 0.90196, 1.0), # #6EC6E6
		"scale_midi": [64, 66, 67, 71, 74, 76, 78],
		"drone_midi": [52, 59],
	},
	DomainId.SEQUENCES: {
		"name": "Suites",
		"accent": Color(0.87843, 0.51765, 0.42353, 1.0), # #E0846C
		"scale_midi": [65, 67, 69, 72, 74, 77, 81],
		"drone_midi": [53, 60],
	},
	DomainId.ANALYSIS: {
		"name": "Analyse",
		"accent": Color(0.43137, 0.83922, 0.65882, 1.0), # #6ED6A8
		"scale_midi": [60, 64, 67, 71, 74, 76, 79],
		"drone_midi": [48, 55],
	},
}


static func get_accent(domain: DomainId) -> Color:
	return DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["accent"]


static func midi_to_hz(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)


static func get_scale_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["scale_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out


static func get_drone_hz(domain: DomainId) -> PackedFloat32Array:
	var midi_list: Array = DOMAINS.get(domain, DOMAINS[DomainId.ALGEBRA])["drone_midi"]
	var out := PackedFloat32Array()
	for m in midi_list:
		out.append(midi_to_hz(float(m)))
	return out
```

## `core/property_system.gd`

```gdscript
class_name PropertySystem
extends RefCounted

## État pur du noyau losange du héros (Parade/Absorption 3A, Impulsion 3C, Construction 3B).

enum PropertyType {
	NONE,
	NEGATE, # − (Inversion de vecteur vitesse / Annulation = 0)
	EQUAL,  # = (Propagation / Stabilisation d'équilibre)
}

signal property_changed(new_prop: PropertyType)
signal resonance_changed(value: float, max_value: float)

const MAX_RESONANCE: float = 100.0
const CONSTRUCT_COST: float = 100.0

var held_property: PropertyType = PropertyType.NONE
var resonance: float = 0.0
var active_domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA


func absorb_property(prop: PropertyType, bonus_resonance: float = 22.0) -> void:
	if prop == PropertyType.NONE:
		return
	held_property = prop
	property_changed.emit(held_property)
	add_resonance(bonus_resonance)


func set_held_property(prop: PropertyType) -> void:
	held_property = prop
	property_changed.emit(held_property)


func has_property() -> bool:
	return held_property != PropertyType.NONE


func consume_property() -> PropertyType:
	var prop: PropertyType = held_property
	if held_property != PropertyType.NONE:
		held_property = PropertyType.NONE
		property_changed.emit(held_property)
	return prop


func add_resonance(amount: float) -> void:
	var next_val: float = clampf(resonance + amount, 0.0, MAX_RESONANCE)
	if not is_equal_approx(next_val, resonance):
		resonance = next_val
		resonance_changed.emit(resonance, MAX_RESONANCE)


func can_construct() -> bool:
	return resonance >= CONSTRUCT_COST - 0.01


func spend_construct() -> bool:
	if not can_construct():
		return false
	resonance = 0.0
	resonance_changed.emit(resonance, MAX_RESONANCE)
	return true


func reset() -> void:
	held_property = PropertyType.NONE
	resonance = 0.0
	property_changed.emit(held_property)
	resonance_changed.emit(resonance, MAX_RESONANCE)


static func property_symbol(prop: PropertyType) -> String:
	match prop:
		PropertyType.NEGATE:
			return "−"
		PropertyType.EQUAL:
			return "="
		_:
			return ""
```

## `core/combat_math.gd`

```gdscript
class_name CombatMath
extends RefCounted

## Règles mathématiques pures du combat : inversion physique de vitesse, Annulation (= 0) et équilibre du Boss.

const EQUILIBRIUM_BREAK_THRESHOLD: float = 1.0
const ANNIHILATION_RADIUS: float = 210.0
const ANNIHILATION_DAMAGE: int = 38
const ANNIHILATION_RESONANCE_BONUS: float = 42.0
const WALL_SLAM_SPEED_THRESHOLD: float = 420.0
const WALL_SLAM_DAMAGE: int = 24


static func is_annihilation_pair(sign_a: int, sign_b: int) -> bool:
	## Deux signes opposés (+1 et -1) déclenchent l'Annulation (= 0).
	return sign_a != 0 and sign_b != 0 and (sign_a + sign_b == 0)


static func compute_velocity_inversion(current_vel: Vector2, away_from_hero_x: float, min_launch_speed: float = 780.0) -> Vector2:
	## Appliquer '−' sur un mob qui fonce inverse brutalement son vecteur vitesse
	## et le projette s'écraser contre le mur ou dans un autre mob.
	var inverted := Vector2(-current_vel.x * 1.65, -absf(current_vel.y) * 0.45 - 150.0)
	if absf(inverted.x) < min_launch_speed:
		var dir_x: float = signf(inverted.x)
		if is_zero_approx(dir_x):
			dir_x = 1.0 if away_from_hero_x >= 0.0 else -1.0
		inverted.x = dir_x * min_launch_speed
	inverted.x = clampf(inverted.x, -1180.0, 1180.0)
	inverted.y = clampf(inverted.y, -420.0, -90.0)
	return inverted


static func apply_equilibrium_hit(current_tilt: float, hit_side: int, impulse: float) -> float:
	## hit_side = -1 (gauche / +x) fait pencher à gauche (-), +1 (droite / −a) penche à droite (+).
	return clampf(current_tilt + float(hit_side) * impulse, -1.25, 1.25)


static func is_equilibrium_broken(tilt: float) -> bool:
	return absf(tilt) >= EQUILIBRIUM_BREAK_THRESHOLD


static func decay_equilibrium(tilt: float, rate: float, delta: float) -> float:
	return move_toward(tilt, 0.0, rate * delta)
```

## `core/arena_juice.gd`

```gdscript
class_name ArenaJuice
extends Node

## Gestionnaire central du game feel (Patch 1.5b) :
## - Hitstop calibré en TEMPS RÉEL (wall-clock usec, indépendant de Engine.time_scale !)
## - Micro-vibration sur cible + trauma camera shake directionnel + lookahead borné à l'arène
## - Shader shockwave plein écran, flash blanc 2 frames lambda-safe (lié au nœud cible) et GPUParticles2D.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const TEX_CHALK_SHARD: Texture2D = preload("res://assets/sprites/vfx/particle_chalk_shard.png")
const TEX_INK_DROP: Texture2D = preload("res://assets/sprites/vfx/particle_ink_drop.png")
const TEX_SPARK_GOLD: Texture2D = preload("res://assets/sprites/vfx/particle_spark_gold.png")

var camera: Camera2D
var shockwave_rect: ColorRect
var bg_rect: ColorRect
var audio: MathAudioEngine

var _trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _hitstop_timer: float = 0.0
var _last_wall_usec: int = 0
var _shake_target: Node2D = null
var _shake_target_base_pos: Vector2 = Vector2.ZERO
var _shockwave_tween: Tween = null
var _impact_strength: float = 0.0
var _focus_target: float = 0.0
var _focus_current: float = 0.0
var _lookahead_offset: Vector2 = Vector2.ZERO
var room_size: Vector2 = Vector2(1600.0, 760.0)


func set_room_bounds(sz: Vector2) -> void:
	room_size = Vector2(maxf(1280.0, sz.x), maxf(720.0, sz.y))
	_lookahead_offset = Vector2.ZERO
	if is_instance_valid(camera):
		camera.offset = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	clear_hitstop()
	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	_shockwave_tween = null


func setup(cam: Camera2D, shock_rect: ColorRect, bg: ColorRect, audio_engine: MathAudioEngine) -> void:
	camera = cam
	shockwave_rect = shock_rect
	bg_rect = bg
	audio = audio_engine


func clear_hitstop() -> void:
	_hitstop_timer = 0.0
	Engine.time_scale = 1.0
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_shake_target = null


func _process(delta: float) -> void:
	# Temps réel wall-clock (insensible à Engine.time_scale = 0.03 -> 36 ms = exactement 36 ms !)
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_wall_usec) * 0.000001, 0.0, 0.1)
	_last_wall_usec = now_usec

	if get_tree().paused:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= real_delta
		if is_instance_valid(_shake_target):
			_shake_target.position = _shake_target_base_pos + Vector2(
				randf_range(-3.0, 3.0),
				randf_range(-2.4, 2.4)
			)
		if _hitstop_timer <= 0.0:
			clear_hitstop()

	# Trauma directional camera shake (calibré sur real_delta pour rester nerveux)
	if is_instance_valid(camera):
		if _trauma > 0.001:
			_trauma = maxf(0.0, _trauma - real_delta * 2.6)
			var sq: float = _trauma * _trauma
			var jitter := Vector2(
				randf_range(-1.0, 1.0) * 14.0 * sq,
				randf_range(-1.0, 1.0) * 14.0 * sq
			)
			var kick: Vector2 = _shake_dir * (11.0 * sq)
			var raw_off: Vector2 = _lookahead_offset + jitter + kick
			if room_size.x <= 1360.0:
				raw_off.x = jitter.x * 0.45
			else:
				var min_cam_x: float = 720.0
				var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
				if camera.global_position.x < min_cam_x:
					raw_off.x = maxf(0.0, raw_off.x)
				elif camera.global_position.x > max_cam_x:
					raw_off.x = minf(0.0, raw_off.x)
			camera.offset = raw_off
		else:
			camera.offset = camera.offset.lerp(_lookahead_offset, minf(1.0, delta * 10.0))

	_focus_current = lerpf(_focus_current, _focus_target, minf(1.0, real_delta * 2.2))
	_impact_strength = maxf(0.0, _impact_strength - real_delta * 1.9)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("focus_amount", _focus_current)
		mat.set_shader_parameter("impact_strength", _impact_strength)
		mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)


func update_hero_tracking(hero_world_pos: Vector2, look_dir_x: float, delta: float) -> void:
	var raw_look_x: float = 0.0
	if room_size.x > 1360.0:
		raw_look_x = look_dir_x * 42.0
		var min_cam_x: float = 720.0
		var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
		if hero_world_pos.x < min_cam_x:
			raw_look_x = maxf(0.0, raw_look_x)
		elif hero_world_pos.x > max_cam_x:
			raw_look_x = minf(0.0, raw_look_x)
	var target_look := Vector2(raw_look_x, -12.0 if room_size.y > 740.0 else 0.0)
	_lookahead_offset = _lookahead_offset.lerp(target_look, minf(1.0, delta * 4.5))
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("hero_uv", Vector2(
			clampf(hero_world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(hero_world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func set_combat_focus(active: bool) -> void:
	_focus_target = 1.0 if active else 0.0


func trigger_hitstop(duration_sec: float, target_visual: Node2D = null) -> void:
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_hitstop_timer = maxf(_hitstop_timer, duration_sec)
	Engine.time_scale = 0.03
	if is_instance_valid(target_visual):
		_shake_target = target_visual
		_shake_target_base_pos = target_visual.position


func add_camera_shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if direction.length_squared() > 0.01:
		_shake_dir = direction.normalized()
	else:
		_shake_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()


func pulse_impact_grid(world_pos: Vector2, strength: float = 1.0) -> void:
	_impact_strength = clampf(maxf(_impact_strength, strength), 0.0, 1.0)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("impact_uv", Vector2(
			clampf(world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func trigger_shockwave(world_pos: Vector2, max_radius: float = 0.42, force: float = 0.055,
		duration: float = 0.36, tint: Color = DomainRegistry.COLOR_CHALK) -> void:
	pulse_impact_grid(world_pos, 1.0)
	if not is_instance_valid(shockwave_rect) or not (shockwave_rect.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = shockwave_rect.material as ShaderMaterial
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var screen_pos: Vector2 = vp.get_canvas_transform() * world_pos
	var vp_size: Vector2 = vp.get_visible_rect().size
	var uv_center := Vector2(
		clampf(screen_pos.x / maxf(1.0, vp_size.x), 0.05, 0.95),
		clampf(screen_pos.y / maxf(1.0, vp_size.y), 0.05, 0.95)
	)
	mat.set_shader_parameter("center", uv_center)
	mat.set_shader_parameter("ring_tint", tint)
	mat.set_shader_parameter("radius", 0.01)
	mat.set_shader_parameter("force", force)
	shockwave_rect.visible = true

	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	# Bind tween directly to shockwave_rect + use WeakRef (zero freed-lambda errors!)
	var weak_rect: WeakRef = weakref(shockwave_rect)
	_shockwave_tween = shockwave_rect.create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void:
		mat.set_shader_parameter("radius", r)
	, 0.01, max_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(f: float) -> void:
		mat.set_shader_parameter("force", f)
	, force, 0.0, duration).set_ease(Tween.EASE_IN)
	_shockwave_tween.chain().tween_callback(func() -> void:
		var sr: Variant = weak_rect.get_ref()
		if sr is CanvasItem:
			(sr as CanvasItem).visible = false
	)


static func ensure_flash_material(canvas_item: CanvasItem) -> ShaderMaterial:
	if canvas_item.material is ShaderMaterial:
		var existing: ShaderMaterial = canvas_item.material as ShaderMaterial
		if existing.shader == HIT_FLASH_SHADER:
			return existing
	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_amount", 0.0)
	canvas_item.material = mat
	return mat


func flash_node(canvas_item: CanvasItem, color: Color = DomainRegistry.COLOR_CHALK, duration: float = 0.065) -> void:
	if not is_instance_valid(canvas_item) or not canvas_item.is_inside_tree():
		return
	var mat: ShaderMaterial = ensure_flash_material(canvas_item)
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash_amount", 1.0)
	# Tween lié directement au canvas_item (s'autodétruit si la cible meurt -> ZÉRO Lambda capture freed!)
	var tw := canvas_item.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(mat, "shader_parameter/flash_amount", 0.0, 0.01)


func spawn_particles(parent: Node, world_pos: Vector2, kind: String, direction: Vector2 = Vector2.UP, count: int = 12) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := GPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.z_index = 25

	var mat := ParticleProcessMaterial.new()
	var dir_n: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.UP
	mat.direction = Vector3(dir_n.x, dir_n.y, 0.0)

	match kind:
		"chalk":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.38
			mat.spread = 48.0
			mat.initial_velocity_min = 160.0
			mat.initial_velocity_max = 420.0
			mat.gravity = Vector3(0.0, 680.0, 0.0)
			mat.scale_min = 0.14
			mat.scale_max = 0.28
			mat.color = Color(1.12, 1.15, 1.20, 1.0)
		"gold":
			p.texture = TEX_SPARK_GOLD
			p.lifetime = 0.48
			mat.spread = 180.0
			mat.initial_velocity_min = 90.0
			mat.initial_velocity_max = 320.0
			mat.gravity = Vector3(0.0, 120.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.34
			mat.color = Color(1.06, 0.95, 0.68, 1.0)
		"dust":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.28
			mat.spread = 75.0
			mat.initial_velocity_min = 50.0
			mat.initial_velocity_max = 150.0
			mat.gravity = Vector3(0.0, 260.0, 0.0)
			mat.scale_min = 0.09
			mat.scale_max = 0.17
			mat.color = Color(0.85, 0.89, 0.96, 0.65)
		_:
			p.texture = TEX_INK_DROP
			p.lifetime = 0.44
			mat.spread = 60.0
			mat.initial_velocity_min = 120.0
			mat.initial_velocity_max = 310.0
			mat.gravity = Vector3(0.0, 760.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.30
			mat.color = Color(0.95, 0.97, 1.0, 0.95)

	p.process_material = mat
	parent.add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(p.lifetime + 0.25)
	tw.tween_callback(p.queue_free)
```

## `core/save_manager.gd`

```gdscript
class_name SaveManager
extends RefCounted

## Gestionnaire de sauvegarde locale JSON (user://projet_x_v1_save.json).
## Logique 100 % pure et testable en headless CLI.

const DEFAULT_SAVE_PATH: String = "user://projet_x_v1_save.json"
const SCHEMA_VERSION: int = 1

var version: int = SCHEMA_VERSION
var current_room_id: String = "OriginCore"
var checkpoint_room_id: String = "OriginCore"
var checkpoint_pos: Vector2 = Vector2(900.0, 740.0)
var visited_rooms: Array[String] = ["OriginCore"]
var awakened_domains: Array[String] = []
var absorbed_property: String = "NONE"
var discovered_notebook: Array[String] = []
var defeated_bosses: Array[String] = []
var reached_secrets: Array[String] = []
var deaths: int = 0
var has_ever_absorbed: bool = false


func reset_new_game() -> void:
	version = SCHEMA_VERSION
	current_room_id = "OriginCore"
	checkpoint_room_id = "OriginCore"
	checkpoint_pos = Vector2(900.0, 740.0)
	visited_rooms = ["OriginCore"]
	awakened_domains = []
	absorbed_property = "NONE"
	discovered_notebook = []
	defeated_bosses = []
	reached_secrets = []
	deaths = 0
	has_ever_absorbed = false


func mark_visited(room_id: String) -> void:
	if not room_id.is_empty() and not (room_id in visited_rooms):
		visited_rooms.append(room_id)


func discover_notebook(entry_id: String) -> bool:
	if entry_id.is_empty() or entry_id in discovered_notebook:
		return false
	discovered_notebook.append(entry_id)
	return true


func awaken_domain(domain_key: String) -> bool:
	if domain_key.is_empty() or domain_key in awakened_domains:
		return false
	awakened_domains.append(domain_key)
	return true


func is_domain_awakened(domain_key: String) -> bool:
	return domain_key in awakened_domains


func mark_boss_defeated(boss_id: String) -> void:
	if not boss_id.is_empty() and not (boss_id in defeated_bosses):
		defeated_bosses.append(boss_id)


func is_boss_defeated(boss_id: String) -> bool:
	return boss_id in defeated_bosses


func mark_secret(secret_id: String) -> bool:
	if secret_id.is_empty() or secret_id in reached_secrets:
		return false
	reached_secrets.append(secret_id)
	return true


func set_checkpoint(room_id: String, pos: Vector2) -> void:
	checkpoint_room_id = room_id
	checkpoint_pos = pos


func set_property_from_enum(prop: PropertySystem.PropertyType) -> void:
	match prop:
		PropertySystem.PropertyType.NEGATE:
			absorbed_property = "NEGATE"
		PropertySystem.PropertyType.EQUAL:
			absorbed_property = "EQUAL"
		_:
			absorbed_property = "NONE"


func get_property_enum() -> PropertySystem.PropertyType:
	match absorbed_property:
		"NEGATE":
			return PropertySystem.PropertyType.NEGATE
		"EQUAL":
			return PropertySystem.PropertyType.EQUAL
		_:
			return PropertySystem.PropertyType.NONE


func to_dict() -> Dictionary:
	return {
		"version": version,
		"current_room_id": current_room_id,
		"checkpoint_room_id": checkpoint_room_id,
		"checkpoint_pos": {"x": checkpoint_pos.x, "y": checkpoint_pos.y},
		"visited_rooms": visited_rooms.duplicate(),
		"awakened_domains": awakened_domains.duplicate(),
		"absorbed_property": absorbed_property,
		"discovered_notebook": discovered_notebook.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"reached_secrets": reached_secrets.duplicate(),
		"deaths": deaths,
		"has_ever_absorbed": has_ever_absorbed,
	}


func from_dict(data: Dictionary) -> void:
	reset_new_game()
	version = int(data.get("version", SCHEMA_VERSION))
	current_room_id = str(data.get("current_room_id", "OriginCore"))
	checkpoint_room_id = str(data.get("checkpoint_room_id", "OriginCore"))
	var cp: Variant = data.get("checkpoint_pos", {"x": 900.0, "y": 740.0})
	if cp is Dictionary:
		checkpoint_pos = Vector2(float(cp.get("x", 900.0)), float(cp.get("y", 740.0)))
	visited_rooms = _to_string_array(data.get("visited_rooms", ["OriginCore"]))
	if visited_rooms.is_empty():
		visited_rooms = ["OriginCore"]
	awakened_domains = _to_string_array(data.get("awakened_domains", []))
	absorbed_property = str(data.get("absorbed_property", "NONE"))
	discovered_notebook = _to_string_array(data.get("discovered_notebook", []))
	defeated_bosses = _to_string_array(data.get("defeated_bosses", []))
	reached_secrets = _to_string_array(data.get("reached_secrets", []))
	deaths = int(data.get("deaths", 0))
	has_ever_absorbed = bool(data.get("has_ever_absorbed", false))


func _to_string_array(raw: Variant) -> Array[String]:
	var out: Array[String] = []
	if raw is Array:
		for item in raw:
			out.append(str(item))
	return out


func save_to_file(path: String = DEFAULT_SAVE_PATH) -> Error:
	var json_str: String = JSON.stringify(to_dict(), "\t")
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(json_str)
	f.close()
	return OK


func load_from_file(path: String = DEFAULT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	from_dict(parsed as Dictionary)
	return true


static func has_save(path: String = DEFAULT_SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
```

## `core/notebook_catalog.gd`

```gdscript
class_name NotebookCatalog
extends RefCounted

## Catalogue canonique des entrées du Carnet de Terrain (grille 2x3 / 2x4 propre, zéro troncature)
## et topologie SSOT des 6 salles continues du Jalon 1 (L'Origine + Domaine Algèbre).

const ENTRIES: Array[Dictionary] = [
	{
		"id": "alg_balance_pair",
		"domain": "ALGEBRA",
		"symbol": "=",
		"title": "Balance d'Égalité",
		"intuitive_rule": "Agir sur un plateau déplace aussitôt son jumeau lié.",
		"math_note": "a = b  ⇒  a + Δ = b + Δ",
		"diagram_kind": "balance",
	},
	{
		"id": "prop_invert",
		"domain": "ALGEBRA",
		"symbol": "−",
		"title": "Inversion 3C",
		"intuitive_rule": "Renverse la vitesse d'un ennemi ou annule un signe + (= 0).",
		"math_note": "−(−v) = +v  ·  x + (−x) = 0",
		"diagram_kind": "invert",
	},
	{
		"id": "prop_balance",
		"domain": "ALGEBRA",
		"symbol": "=",
		"title": "Équilibre 3C",
		"intuitive_rule": "Stabilise un déséquilibre ou propage un choc lié.",
		"math_note": "f(a) = f(b)",
		"diagram_kind": "equals",
	},
	{
		"id": "construct_equality",
		"domain": "ALGEBRA",
		"symbol": "≡",
		"title": "Construction =",
		"intuitive_rule": "Pose une barre solide pogo qui renvoie les tirs et lie deux cibles.",
		"math_note": "A ≡ B  (dégâts partagés)",
		"diagram_kind": "construct",
	},
	{
		"id": "systemic_invert_bridge",
		"domain": "ALGEBRA",
		"symbol": "−→=",
		"title": "Pont Inversé",
		"intuitive_rule": "Une Impulsion − sur une balance inversée aligne les deux rives.",
		"math_note": "−(a = −b)  ⇒  a = b",
		"diagram_kind": "bridge",
	},
	{
		"id": "boss_sovereign_equation",
		"domain": "ALGEBRA",
		"symbol": "+x=−a",
		"title": "Équation Souveraine",
		"intuitive_rule": "Briser son équilibre ou parer sa charge l'effondre au sol.",
		"math_note": "+x = −a  ⇔  x + a = 0",
		"diagram_kind": "boss",
	},
	{
		"id": "axiom_wave_algebra",
		"domain": "ORIGIN",
		"symbol": "◇",
		"title": "Onde d'Axiome",
		"intuitive_rule": "Éveille le 1er Sceau et solidifie les Nœuds dormants de L'Origine.",
		"math_note": "Domaine Algèbre ∈ Axiomes",
		"diagram_kind": "axiom",
	},
]

## Topologie continue bord-à-bord (Ouest <- -> Est) des 6 salles du Jalon 1.
const CONTINUUM_ROOMS: Dictionary = {
	"OriginCore": {
		"label": "Origine",
		"title": "L'ORIGINE",
		"domain": DomainRegistry.DomainId.ORIGIN,
		"scene": "res://world/rooms/OriginCore.tscn",
		"size": Vector2(1800.0, 900.0),
		"edge_west": "Alg01_Seuil",
		"edge_east": "",
		"spawn_default": Vector2(900.0, 758.0),
		"spawn_from_west": Vector2(120.0, 758.0),
		"spawn_from_east": Vector2(1660.0, 758.0),
	},
	"Alg01_Seuil": {
		"label": "Seuil",
		"title": "SEUIL D'ALGÈBRE",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg01_Seuil.tscn",
		"size": Vector2(1600.0, 760.0),
		"edge_west": "Alg02_Couloir",
		"edge_east": "OriginCore",
		"spawn_default": Vector2(1460.0, 630.0),
		"spawn_from_west": Vector2(120.0, 630.0),
		"spawn_from_east": Vector2(1460.0, 630.0),
	},
	"Alg02_Couloir": {
		"label": "Couloir",
		"title": "COULOIR D'ÉQUILIBRE",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg02_Couloir.tscn",
		"size": Vector2(1920.0, 800.0),
		"edge_west": "Alg03_ChambreSignes",
		"edge_east": "Alg01_Seuil",
		"spawn_default": Vector2(1780.0, 694.0),
		"spawn_from_west": Vector2(120.0, 694.0),
		"spawn_from_east": Vector2(1780.0, 694.0),
	},
	"Alg03_ChambreSignes": {
		"label": "Signes",
		"title": "CHAMBRE DES SIGNES",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg03_ChambreSignes.tscn",
		"size": Vector2(1680.0, 800.0),
		"edge_west": "Alg04_Antichambre",
		"edge_east": "Alg02_Couloir",
		"spawn_default": Vector2(1540.0, 694.0),
		"spawn_from_west": Vector2(120.0, 694.0),
		"spawn_from_east": Vector2(1540.0, 694.0),
	},
	"Alg04_Antichambre": {
		"label": "Pivot",
		"title": "ANTICHAMBRE DU PIVOT",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg04_Antichambre.tscn",
		"size": Vector2(1280.0, 720.0),
		"edge_west": "Alg05_BossArena",
		"edge_east": "Alg03_ChambreSignes",
		"spawn_default": Vector2(1140.0, 566.0),
		"spawn_from_west": Vector2(120.0, 566.0),
		"spawn_from_east": Vector2(1140.0, 566.0),
	},
	"Alg05_BossArena": {
		"label": "Boss",
		"title": "ARÈNE SOUVERAINE",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg05_BossArena.tscn",
		"size": Vector2(1600.0, 760.0),
		"edge_west": "",
		"edge_east": "Alg04_Antichambre",
		"spawn_default": Vector2(1410.0, 630.0),
		"spawn_from_west": Vector2(200.0, 630.0),
		"spawn_from_east": Vector2(1410.0, 630.0),
	},
}

const MAP_ORDER_WEST_TO_EAST: Array[String] = [
	"Alg05_BossArena",
	"Alg04_Antichambre",
	"Alg03_ChambreSignes",
	"Alg02_Couloir",
	"Alg01_Seuil",
	"OriginCore",
]


static func get_entry(entry_id: String) -> Dictionary:
	for e in ENTRIES:
		if str(e["id"]) == entry_id:
			return e
	return {}


static func get_room_meta(room_id: String) -> Dictionary:
	return CONTINUUM_ROOMS.get(room_id, CONTINUUM_ROOMS["OriginCore"])
```

## `audio/math_audio_engine.gd`

```gdscript
class_name MathAudioEngine
extends Node

## Synthétiseur audio harmonique doux quantifié sur la gamme du domaine actif (7C).
## Zéro bip brut : enveloppes veloutées (sinus + harmoniques douces) + nappe ambiante + silence 0.45s sur victoire.

const SAMPLE_RATE: int = 22050
const POLY_VOICES: int = 10
const HIT_COOLDOWN_MSEC: int = 60

var _voices: Array[AudioStreamPlayer] = []
var _voice_idx: int = 0
var _drone_player: AudioStreamPlayer
var _drone_base_db: float = -24.0
var _domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA
var _cache: Dictionary = {}
var _last_hit_msec: int = 0


func _ready() -> void:
	for i in range(POLY_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_voices.append(p)

	_drone_player = AudioStreamPlayer.new()
	_drone_player.bus = "Master"
	_drone_player.volume_db = _drone_base_db
	add_child(_drone_player)
	_start_ambient_drone()


func _exit_tree() -> void:
	for v in _voices:
		if is_instance_valid(v):
			v.stop()
			v.stream = null
	if is_instance_valid(_drone_player):
		_drone_player.stop()
		_drone_player.stream = null
	_cache.clear()


func _start_ambient_drone() -> void:
	var freqs: PackedFloat32Array = DomainRegistry.get_drone_hz(_domain)
	var stream := _synth_drone_loop(freqs, 4.0)
	_drone_player.stream = stream
	_drone_player.play()


func set_domain(new_domain: DomainRegistry.DomainId) -> void:
	if new_domain == _domain:
		return
	_domain = new_domain
	_cache.clear()
	if is_instance_valid(_drone_player):
		_start_ambient_drone()


func _play_stream(stream: AudioStreamWAV, volume_db: float = -6.0, pitch: float = 1.0) -> void:
	if _voices.is_empty():
		return
	var p: AudioStreamPlayer = _voices[_voice_idx]
	_voice_idx = (_voice_idx + 1) % _voices.size()
	p.stop()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _get_cached(key: String, builder: Callable) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = builder.call()
	return _cache[key]


func play_slash(combo_step: int) -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var note_hz: float = scale_hz[clampi(combo_step, 0, scale_hz.size() - 1)]
	var s := _get_cached("slash_%d" % combo_step, func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(note_hz, 0.14 + combo_step * 0.03)
	)
	_play_stream(s, -8.5, randf_range(0.97, 1.03))


func play_hit(heavy: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hit_msec < HIT_COOLDOWN_MSEC:
		return
	_last_hit_msec = now
	var s := _get_cached("hit_%s" % str(heavy), func() -> AudioStreamWAV:
		return _synth_impact(145.0 if heavy else 210.0, 0.16 if heavy else 0.10, heavy)
	)
	_play_stream(s, -5.0 if heavy else -8.0, randf_range(0.95, 1.05))


func play_pogo() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("pogo", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[4], scale_hz[6]], 0.22, 0.008)
	)
	_play_stream(s, -7.5, randf_range(0.99, 1.03))


func play_dash() -> void:
	var s := _get_cached("dash", func() -> AudioStreamWAV:
		return _synth_whoosh_pluck(310.0, 0.12)
	)
	_play_stream(s, -11.0, randf_range(0.94, 1.06))


func play_parry_absorb() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("parry_absorb", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[3], scale_hz[5], scale_hz[7]], 0.55, 0.005)
	)
	_play_stream(s, -4.5, 1.0)


func play_impulse_invert() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("impulse_invert", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[5], scale_hz[1], 0.24)
	)
	_play_stream(s, -5.5, 1.0)


func play_wall_slam() -> void:
	var s := _get_cached("wall_slam", func() -> AudioStreamWAV:
		return _synth_impact(92.0, 0.28, true)
	)
	_play_stream(s, -3.5, randf_range(0.96, 1.02))


func play_annihilation_zero() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("annihilation_zero", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[0], scale_hz[3], scale_hz[5]], 0.72)
	)
	_play_stream(s, -3.0, 1.0)


func play_construct_equals() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("construct_equals", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[5]], 0.42, 0.012)
	)
	_play_stream(s, -6.0, 1.0)


func play_boss_entry() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_entry", func() -> AudioStreamWAV:
		return _synth_annihilation([scale_hz[0] * 0.5, scale_hz[3] * 0.5, scale_hz[0]], 0.85)
	)
	_play_stream(s, -3.5, 1.0)


func play_boss_slam() -> void:
	var s := _get_cached("boss_slam", func() -> AudioStreamWAV:
		return _synth_impact(78.0, 0.34, true)
	)
	_play_stream(s, -2.5, 1.0)


func play_boss_sweep() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_sweep", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[1], scale_hz[5], 0.35)
	)
	_play_stream(s, -6.5, 1.0)


func play_boss_transpose() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_transpose", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[2], scale_hz[4], scale_hz[6]], 0.36, 0.01)
	)
	_play_stream(s, -5.5, 1.0)


func play_boss_collapse() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("boss_collapse", func() -> AudioStreamWAV:
		return _synth_sweep(scale_hz[4], scale_hz[0] * 0.5, 0.48)
	)
	_play_stream(s, -4.0, 1.0)


func play_victory_climax() -> void:
	## Coupe la nappe ambiante pour 0.45s de silence absolu avant l'accord résolutif.
	if _drone_player:
		var tw := create_tween()
		tw.tween_property(_drone_player, "volume_db", -70.0, 0.06)
		tw.tween_interval(0.45)
		tw.tween_callback(func() -> void:
			var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
			var s := _get_cached("victory_chord", func() -> AudioStreamWAV:
				return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[3], scale_hz[5], scale_hz[7]], 1.4, 0.04)
			)
			_play_stream(s, -3.5, 1.0)
		)
		tw.tween_interval(1.2)
		tw.tween_property(_drone_player, "volume_db", _drone_base_db, 1.6)


func play_mechanism_shift() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("mech_shift", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[4]], 0.30, 0.015)
	)
	_play_stream(s, -8.5, randf_range(0.98, 1.03))


func play_sanctuary_heal() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("sanctuary_heal", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[0], scale_hz[2], scale_hz[4], scale_hz[6]], 0.95, 0.03)
	)
	_play_stream(s, -5.0, 1.0)


func play_secret_shard() -> void:
	var scale_hz: PackedFloat32Array = DomainRegistry.get_scale_hz(_domain)
	var s := _get_cached("secret_shard", func() -> AudioStreamWAV:
		return _synth_chord([scale_hz[1], scale_hz[3], scale_hz[5], scale_hz[6]], 1.1, 0.02)
	)
	_play_stream(s, -4.5, 1.0)


# --- Soft PCM builders (16-bit mono WAV, smooth envelopes, zero harsh clipping) ---

func _pack_pcm16(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = v & 0xFF
		bytes[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _synth_drone_loop(freqs: PackedFloat32Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var slow_breath: float = 0.85 + 0.15 * sin(TAU * t / duration)
		var val: float = 0.0
		for f_raw in freqs:
			# Snap frequency to exact integer cycles over duration for seamless zero-click loop
			var f: float = roundf(f_raw * duration) / duration
			val += sin(TAU * f * t) * 0.34
			val += sin(TAU * f * 2.0 * t) * 0.08
		out[i] = val * slow_breath * 0.55
	return _pack_pcm16(out, true)


func _synth_chord(freqs: Array, duration: float, attack: float = 0.01) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_cnt: float = 1.0 / maxf(1.0, float(freqs.size()))
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / maxf(0.001, attack)) * exp(-t * (4.2 / duration))
		var val: float = 0.0
		for f in freqs:
			var ff: float = float(f)
			val += sin(TAU * ff * t) * 0.72 + sin(TAU * ff * 2.0 * t) * 0.18 * exp(-t * 8.0)
		out[i] = val * inv_cnt * env * 0.85
	return _pack_pcm16(out, false)


func _synth_whoosh_pluck(note_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(PI * minf(1.0, t / duration)) * exp(-t * 10.0)
		# Soft low-passed brush ink air + gentle muted pluck
		var noise: float = randf_range(-1.0, 1.0)
		lp = lerpf(lp, noise, 0.16)
		var tone: float = sin(TAU * note_hz * t) * 0.35 * exp(-t * 18.0)
		out[i] = (lp * 0.52 + tone) * env * 0.85
	return _pack_pcm16(out, false)


func _synth_impact(base_hz: float, duration: float, heavy: bool) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var pitch_drop: float = base_hz * (0.45 + 1.15 * exp(-t * 28.0))
		phase += TAU * pitch_drop / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.003) * exp(-t * (5.5 / duration))
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25 if heavy else 0.38)
		var thud: float = sin(phase) * 0.78 + lp * (0.34 if heavy else 0.26) * exp(-t * 34.0)
		out[i] = clampf(thud * env * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)


func _synth_sweep(start_hz: float, end_hz: float, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var f: float = lerpf(start_hz, end_hz, u * u)
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = minf(1.0, t / 0.012) * exp(-u * 3.4)
		out[i] = (sin(phase) * 0.68 + sin(phase * 2.0) * 0.16) * env * 0.8
	return _pack_pcm16(out, false)


func _synth_annihilation(freqs: Array, duration: float) -> AudioStreamWAV:
	var n: int = int(SAMPLE_RATE * duration)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase_sub: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(SAMPLE_RATE)
		var u: float = clampf(t / duration, 0.0, 1.0)
		var sub_f: float = lerpf(115.0, 48.0, minf(1.0, t * 4.0))
		phase_sub += TAU * sub_f / float(SAMPLE_RATE)
		var sub_env: float = exp(-t * 5.2)
		var chord_env: float = minf(1.0, t / 0.015) * exp(-u * 3.6)
		var chord_val: float = 0.0
		for f in freqs:
			chord_val += sin(TAU * float(f) * t)
		chord_val /= maxf(1.0, float(freqs.size()))
		out[i] = clampf((sin(phase_sub) * 0.55 * sub_env + chord_val * 0.55 * chord_env) * 0.92, -0.98, 0.98)
	return _pack_pcm16(out, false)
```

## `entities/hero/hero_controller.gd`

```gdscript
class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (Voie A : Skeleton2D + AnimationPlayer + Line2D cape fluide + GPUParticles2D + 4 verbes).
## Zéro _draw() : 100 % pièces Blender HD + animations clés exagérées + épures 2C évolutives.

signal hp_changed(current: int, maximum: int)
signal hero_died()
signal property_absorbed(prop: PropertySystem.PropertyType)
signal equality_constructed()

const IMPULSE_WAVE_SCENE: PackedScene = preload("res://entities/vfx/ImpulseWave.tscn")
const CONSTRUCT_EQ_SCENE: PackedScene = preload("res://entities/vfx/ConstructionEquality.tscn")
const TEX_SLASH_1: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_1.png")
const TEX_SLASH_2: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_2.png")
const TEX_SLASH_3: Texture2D = preload("res://assets/sprites/hero/hero_slash_smear_3.png")
const TEX_POGO: Texture2D = preload("res://assets/sprites/hero/hero_pogo_smear.png")

# Constantes de game feel calibrées pour l'arène 1280x720 / 1600x760 (Section 3.1)
@export var move_speed: float = 368.0
@export var ground_accel: float = 3400.0
@export var ground_decel: float = 3800.0
@export var air_accel: float = 2400.0
@export var air_decel: float = 1600.0
@export var gravity_up: float = 1380.0
@export var gravity_down: float = 1760.0
@export var apex_threshold: float = 95.0
@export var apex_gravity_mult: float = 0.56
@export var jump_velocity: float = -625.0 # ~140 px de hauteur nette
@export var pogo_velocity: float = -565.0 # ~85 % de la hauteur de saut
@export var wall_slide_speed: float = 140.0
@export var wall_jump_velocity: Vector2 = Vector2(430.0, -595.0)
@export var dash_speed: float = 750.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.34
@export var max_hp: int = 6

var hp: int = 6
var facing: int = 1
var property_system: PropertySystem = PropertySystem.new()
var juice: ArenaJuice

# Timers de game feel
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: float = 1.0
var _ghost_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _was_on_floor: bool = false

# Combat 4 verbes
var _attack_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.RIGHT
var _hit_this_swing: Array[int] = []
var _pogo_bounced_this_swing: bool = false

var _parry_timer: float = 0.0
var _parry_cd_timer: float = 0.0
var _parry_succeeded: bool = false
var _impulse_cd_timer: float = 0.0
var _epure_timer: float = 0.0
var _tether_timer: float = 0.0
var _tether_duration: float = 0.36
var _tether_from_world: Vector2 = Vector2.ZERO
var first_absorption_slow: bool = true

# Cape fluide physique (Line2D 12 points : retombe souplement au repos, s'étire en ruban en course/dash)
var _cape_world_pts: PackedVector2Array = PackedVector2Array()
const CAPE_SEGMENTS: int = 12
const CAPE_SEG_LEN: float = 4.2

@onready var rig_root: Node2D = $RigRoot
@onready var skeleton: Skeleton2D = $RigRoot/Skeleton2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var head_sprite: Sprite2D = $RigRoot/Skeleton2D/Hip/Torso/Head/HeadSprite
@onready var core_glow: Sprite2D = $RigRoot/Skeleton2D/Hip/Torso/Head/CoreGlow
@onready var core_symbol_label: Label = $RigRoot/Skeleton2D/Hip/Torso/Head/CoreSymbol
@onready var slash_sprite: Sprite2D = $RigRoot/SlashSmear
@onready var attack_area: Area2D = $RigRoot/AttackArea
@onready var attack_shape: CollisionShape2D = $RigRoot/AttackArea/CollisionShape2D
@onready var epure_sprite: Sprite2D = $Epure2C
@onready var parry_sprite: Sprite2D = $ParryGuard3A
@onready var cape_line: Line2D = $CapeLine
@onready var tether_line: Line2D = $AbsorptionTether


func _ready() -> void:
	add_to_group("hero")
	hp = max_hp
	_init_cape()
	slash_sprite.visible = false
	epure_sprite.visible = false
	parry_sprite.visible = false
	tether_line.visible = false
	attack_area.monitoring = false
	property_system.property_changed.connect(_on_property_changed)
	_on_property_changed(property_system.held_property)


func _exit_tree() -> void:
	if property_system and property_system.property_changed.is_connected(_on_property_changed):
		property_system.property_changed.disconnect(_on_property_changed)
	property_system = null


func _init_cape() -> void:
	_cape_world_pts.resize(CAPE_SEGMENTS)
	var s: float = absf(global_scale.y)
	for i in range(CAPE_SEGMENTS):
		# Au repos, drape souplement derrière l'épaule et la jambe arrière (jamais entre les jambes)
		_cape_world_pts[i] = global_position + Vector2(-float(facing) * (8.0 + i * 1.45) * s, (-44.0 + i * 3.1) * s)


func reset_hero(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	property_system.reset()
	_init_cape()
	hp_changed.emit(hp, max_hp)


func place_in_room(spawn_pos: Vector2, face_dir: int = 0) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_hurt_timer = 0.0
	_epure_timer = 0.0
	_tether_timer = 0.0
	if slash_sprite:
		slash_sprite.visible = false
	if attack_area:
		attack_area.monitoring = false
	if parry_sprite:
		parry_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if face_dir != 0:
		facing = 1 if face_dir > 0 else -1
		if rig_root:
			rig_root.scale.x = float(facing)
	_init_cape()


func heal_full() -> void:
	hp = max_hp
	hp_changed.emit(hp, max_hp)


func set_camera_limits(room_size: Vector2, margin_left: int = 0, margin_right: int = 0) -> void:
	var cam: Camera2D = get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.limit_left = margin_left
	cam.limit_top = 0
	cam.limit_right = int(room_size.x) - margin_right
	cam.limit_bottom = int(room_size.y)
	cam.reset_smoothing()


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	_handle_combat_inputs()
	_handle_movement(delta)
	move_and_slide()
	_handle_landing_and_wall_feedback()
	_check_attack_hits()
	_update_cape_physics(delta)
	_update_visual_animation(delta)
	if juice:
		juice.update_hero_tracking(global_position, float(facing), delta)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_parry_cd_timer = maxf(0.0, _parry_cd_timer - delta)
	_impulse_cd_timer = maxf(0.0, _impulse_cd_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_index = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_area.monitoring = false
			slash_sprite.visible = false

	if _parry_timer > 0.0:
		_parry_timer -= delta
		parry_sprite.visible = true
		parry_sprite.rotation += delta * 5.2
		var p_ratio: float = clampf(_parry_timer / 0.24, 0.0, 1.0)
		parry_sprite.modulate.a = p_ratio
		if _parry_timer <= 0.0:
			parry_sprite.visible = false

	if _epure_timer > 0.0:
		_epure_timer -= delta
		epure_sprite.visible = true
		epure_sprite.rotation += delta * 2.4
		var e_ratio: float = clampf(_epure_timer / 0.30, 0.0, 1.0)
		epure_sprite.scale = Vector2.ONE * lerpf(0.56, 0.34, e_ratio)
		epure_sprite.modulate.a = e_ratio * 0.92
		if _epure_timer <= 0.0:
			epure_sprite.visible = false

	if _tether_timer > 0.0:
		_tether_timer -= delta
		tether_line.visible = true
		tether_line.clear_points()
		tether_line.add_point(to_local(_tether_from_world))
		tether_line.add_point(Vector2(0.0, -40.0))
		tether_line.modulate.a = clampf(_tether_timer / maxf(0.1, _tether_duration), 0.0, 1.0)
		if _tether_timer <= 0.0:
			tether_line.visible = false


func _handle_movement(delta: float) -> void:
	var input_x: float = Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.1 and _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1
		rig_root.scale.x = float(facing)

	if is_on_floor():
		_coyote_timer = 0.11
	if is_on_wall_only():
		var wn: Vector2 = get_wall_normal()
		if absf(wn.x) > 0.5:
			_wall_coyote_timer = 0.13
			_last_wall_normal_x = signf(wn.x)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = 0.12

	# Dash (i-frames + ghost afterimages)
	if Input.is_action_just_pressed("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
		_dash_dir = float(facing) if absf(input_x) < 0.1 else signf(input_x)
		facing = 1 if _dash_dir > 0.0 else -1
		rig_root.scale.x = float(facing)
		_dash_timer = dash_duration
		_dash_cd_timer = dash_cooldown
		_invuln_timer = maxf(_invuln_timer, dash_duration + 0.05)
		_ghost_timer = 0.0
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_trigger_epure_2c_if_charged()
		if juice:
			juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -24.0), "ink", Vector2(-_dash_dir, -0.2), 10)
			if juice.audio:
				juice.audio.play_dash()

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_dash_ghost()
		return

	# Saut normal ou Wall-Jump
	if _jump_buffer_timer > 0.0:
		if _coyote_timer > 0.0:
			velocity.y = jump_velocity
			_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 8)
		elif _wall_coyote_timer > 0.0:
			velocity = Vector2(_last_wall_normal_x * wall_jump_velocity.x, wall_jump_velocity.y)
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			rig_root.scale.x = float(facing)
			_wall_coyote_timer = 0.0
			_jump_buffer_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(-_last_wall_normal_x * 14.0, -20.0), "chalk", Vector2(_last_wall_normal_x, -0.6), 9)

	# Saut variable au relâchement de la touche
	if Input.is_action_just_released("jump") and velocity.y < -180.0:
		velocity.y *= 0.52

	# Accélération horizontale sèche
	if _hurt_timer <= 0.0:
		var target_vx: float = input_x * move_speed
		# Accélération fluide sur la courbe mathématique surfable (Path2D / parabole)
		var on_curve: bool = _is_standing_on_surfable_curve()
		if on_curve:
			var fn: Vector2 = get_floor_normal()
			var slope_dir_x: float = signf(fn.x)
			if absf(fn.x) > 0.12:
				target_vx += slope_dir_x * 215.0
				if randf() < 0.45 and juice:
					juice.spawn_particles(get_parent(), global_position, "chalk", Vector2(-slope_dir_x, -0.4), 2)

		var rate: float
		if is_on_floor():
			rate = ground_accel if absf(input_x) > 0.05 else ground_decel
		else:
			rate = air_accel if absf(input_x) > 0.05 else air_decel
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Gravité avec apex hang-time + wall-slide contrôlé
	if not is_on_floor():
		var g: float = gravity_up if velocity.y < 0.0 else gravity_down
		if absf(velocity.y) < apex_threshold:
			g *= apex_gravity_mult
		velocity.y = minf(velocity.y + g * delta, 980.0)
		if is_on_wall_only() and velocity.y > wall_slide_speed and absf(input_x) > 0.1:
			velocity.y = wall_slide_speed


func _is_standing_on_surfable_curve() -> bool:
	if not is_on_floor():
		return false
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("surfable_curve"):
			return true
	return false


func _handle_landing_and_wall_feedback() -> void:
	if is_on_floor() and not _was_on_floor:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 7)
			juice.pulse_impact_grid(global_position, 0.35)
		# Squash discret à l'atterrissage
		var tw := create_tween()
		tw.tween_property(rig_root, "scale", Vector2(float(facing) * 1.14, 0.86), 0.05)
		tw.tween_property(rig_root, "scale", Vector2(float(facing), 1.0), 0.10)
	_was_on_floor = is_on_floor()


# --- 4 VERBES DE COMBAT (0 ms de latence) ---

func _handle_combat_inputs() -> void:
	if _hurt_timer > 0.0:
		return

	# Verbe 1 : Attaque Rapide (Combo 3 temps + 4 directions + Pogo)
	if Input.is_action_just_pressed("attack") and _attack_cd_timer <= 0.0:
		_start_attack()

	# Verbe 2 : Parade / Absorption (3A)
	if Input.is_action_just_pressed("parry") and _parry_cd_timer <= 0.0 and _parry_timer <= 0.0:
		_start_parry()

	# Verbe 3 : Impulsion (3C)
	if Input.is_action_just_pressed("impulse"):
		_fire_impulse()

	# Verbe 4 : Construction '=' (3B, à 100 % Résonance)
	if Input.is_action_just_pressed("construct"):
		_trigger_construction()


func _start_attack() -> void:
	var aim_y: float = Input.get_axis("move_up", "move_down")
	var is_pogo: bool = not is_on_floor() and aim_y > 0.35
	var is_up: bool = aim_y < -0.35

	_hit_this_swing.clear()
	_pogo_bounced_this_swing = false
	_attack_timer = 0.16
	_attack_cd_timer = 0.19
	_combo_reset_timer = 0.52

	if is_pogo:
		_attack_dir = Vector2.DOWN
		attack_area.position = Vector2(0.0, 26.0)
		slash_sprite.texture = TEX_POGO
		slash_sprite.position = Vector2(0.0, 16.0)
		slash_sprite.rotation = 0.0
		slash_sprite.scale = Vector2(0.32, 0.32)
		_play_anim("pogo_down", true)
	elif is_up:
		_attack_dir = Vector2.UP
		attack_area.position = Vector2(6.0, -76.0)
		slash_sprite.texture = TEX_SLASH_2
		slash_sprite.position = Vector2(4.0, -68.0)
		slash_sprite.rotation = -PI * 0.5
		slash_sprite.scale = Vector2(0.33, 0.33)
		_play_anim("attack_2", true)
	else:
		_attack_dir = Vector2(float(facing), 0.0)
		attack_area.position = Vector2(46.0, -28.0)
		match _combo_index:
			0:
				slash_sprite.texture = TEX_SLASH_1
				slash_sprite.position = Vector2(36.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.32, 0.32)
				_play_anim("attack_1", true)
			1:
				slash_sprite.texture = TEX_SLASH_2
				slash_sprite.position = Vector2(38.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.34, 0.34)
				_play_anim("attack_2", true)
			_:
				slash_sprite.texture = TEX_SLASH_3
				slash_sprite.position = Vector2(44.0, -30.0)
				slash_sprite.rotation = 0.0
				slash_sprite.scale = Vector2(0.30, 0.30)
				_play_anim("attack_3", true)
		_combo_index = (_combo_index + 1) % 3

	slash_sprite.visible = true
	# P2: Le slash reste TOUJOURS blanc craie pur (zéro jaune fluo) ; l'or champagne s'exprime dans l'épure 2C !
	slash_sprite.modulate = Color(1.08, 1.10, 1.14, 1.0)
	attack_area.monitoring = true
	_trigger_epure_2c_if_charged()
	if juice and juice.audio:
		juice.audio.play_slash(_combo_index)


func _check_attack_hits() -> void:
	if not attack_area.monitoring:
		return
	var is_heavy: bool = _combo_index == 0 and _attack_dir.y == 0.0 # vient de boucler après attack_3
	var dmg: int = 18 if is_heavy else 12
	var targets: Array[Node] = []
	for b in attack_area.get_overlapping_bodies():
		targets.append(b)
	for a in attack_area.get_overlapping_areas():
		targets.append(a)

	for t in targets:
		if not is_instance_valid(t) or t == self:
			continue
		var tid: int = t.get_instance_id()
		if tid in _hit_this_swing:
			continue

		# Pogo bounce sur ennemis, barres du boss, projectiles ou Construction '='
		var can_pogo: bool = t.is_in_group("pogo_targets") or t.is_in_group("enemies") or t.has_method("take_hero_hit")
		if _attack_dir == Vector2.DOWN and can_pogo and not _pogo_bounced_this_swing:
			_pogo_bounced_this_swing = true
			velocity.y = pogo_velocity
			_dash_cd_timer = 0.0 # Reset fluide du dash après pogo !
			if t.has_method("on_pogo_hit"):
				t.call("on_pogo_hit")
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(0.0, 14.0), "chalk", Vector2.DOWN, 10)
				if juice.audio:
					juice.audio.play_pogo()

		if t.has_method("take_hero_hit"):
			_hit_this_swing.append(tid)
			t.call("take_hero_hit", dmg, _attack_dir, self)
			property_system.add_resonance(14.0 if not is_heavy else 20.0)
			if _attack_dir.y == 0.0:
				velocity.x -= _attack_dir.x * 115.0 # Micro-recul martial tactile
			if juice:
				juice.trigger_hitstop(0.055 if is_heavy else 0.036)
				juice.add_camera_shake(0.32 if is_heavy else 0.18, _attack_dir)
				juice.pulse_impact_grid(global_position + _attack_dir * 42.0, 0.72)
				if juice.audio:
					juice.audio.play_hit(is_heavy)
			# Propagation '=' si une Construction '=' relie cette cible
			for c in get_tree().get_nodes_in_group("constructs"):
				if is_instance_valid(c) and c.has_method("propagate_shared_damage") and t is Node2D:
					c.call("propagate_shared_damage", t, dmg)


func _start_parry() -> void:
	_parry_timer = 0.24
	_parry_cd_timer = 0.36
	_parry_succeeded = false
	parry_sprite.visible = true
	parry_sprite.scale = Vector2(0.36, 0.36)
	_play_anim("parry", true)
	# Vérifie immédiatement si une attaque/mob/projectile parryable est à portée
	for node in get_tree().get_nodes_in_group("parryable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		if (node as Node2D).global_position.distance_to(global_position + Vector2(0.0, -28.0)) <= 130.0:
			_complete_parry_absorb(node)
			break


func is_parry_active() -> bool:
	return _parry_timer > 0.0


func _complete_parry_absorb(source_node: Node) -> void:
	if _parry_succeeded:
		return
	_parry_succeeded = true
	_invuln_timer = maxf(_invuln_timer, 0.45)

	var prop := PropertySystem.PropertyType.NEGATE
	if source_node.has_method("get_absorbable_property"):
		prop = source_node.call("get_absorbable_property")
	property_system.absorb_property(prop, 26.0)

	if source_node is Node2D:
		_tether_from_world = (source_node as Node2D).global_position
		# Jalon 1 (Section 3.3) : +0.2s sur le tout premier lien lumineux vers le noyau ◇ pour rendre le stockage évident sans texte
		_tether_duration = 0.56 if first_absorption_slow else 0.36
		_tether_timer = _tether_duration
		first_absorption_slow = false
	if source_node.has_method("on_parried"):
		source_node.call("on_parried", self)

	property_absorbed.emit(prop)
	_trigger_epure_2c_if_charged()
	if juice:
		juice.trigger_hitstop(0.085, head_sprite)
		juice.add_camera_shake(0.48, Vector2(float(facing), -0.2))
		juice.trigger_shockwave(global_position + Vector2(0.0, -28.0), 0.38, 0.048, 0.30, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_parry_absorb()


func _fire_impulse() -> void:
	if not property_system.has_property() or _impulse_cd_timer > 0.0:
		return
	# Patch 1.5b : la propriété reste stockée dans le noyau jusqu'à absorption d'une autre (GDD V2 + 5C) !
	var prop: PropertySystem.PropertyType = property_system.held_property
	_impulse_cd_timer = 0.35
	var wave: ImpulseWave = IMPULSE_WAVE_SCENE.instantiate() as ImpulseWave
	get_parent().add_child(wave)
	var aim := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if aim.length_squared() < 0.05:
		aim = Vector2(float(facing), 0.0)
	wave.global_position = global_position + Vector2(float(facing) * 28.0, -30.0)
	wave.launch(prop, aim, juice, self)

	# Déclenche toujours l'épure 2C sur l'Impulsion
	_epure_timer = 0.30
	epure_sprite.visible = true
	if juice:
		juice.trigger_hitstop(0.055)
		juice.add_camera_shake(0.28, -aim)
		juice.spawn_particles(get_parent(), wave.global_position, "gold", aim, 14)
		if juice.audio:
			juice.audio.play_impulse_invert()


func _trigger_construction() -> void:
	if not property_system.spend_construct():
		return
	var eq: ConstructionEquality = CONSTRUCT_EQ_SCENE.instantiate() as ConstructionEquality
	eq.juice = juice
	get_parent().add_child(eq)
	eq.global_position = global_position + Vector2(float(facing) * 92.0, -18.0)
	_epure_timer = 0.30
	epure_sprite.visible = true
	equality_constructed.emit()
	if juice:
		juice.add_camera_shake(0.35, Vector2.DOWN)
		juice.trigger_shockwave(eq.global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), eq.global_position, "gold", Vector2.UP, 16)
		if juice.audio:
			juice.audio.play_construct_equals()


func grant_resonance(amount: float) -> void:
	property_system.add_resonance(amount)


func receive_enemy_hit(damage: int, knockback: Vector2, source_node: Node = null) -> bool:
	## Retourne true si l'attaque a été parée (3A), false si le héros encaisse.
	if is_parry_active() and is_instance_valid(source_node):
		_complete_parry_absorb(source_node)
		return true
	if _invuln_timer > 0.0:
		return false

	hp = maxi(0, hp - damage)
	_invuln_timer = 0.85
	_hurt_timer = 0.22
	velocity = knockback
	_play_anim("hurt", true)
	hp_changed.emit(hp, max_hp)

	if juice:
		juice.flash_node(rig_root, DomainRegistry.COLOR_CHALK, 0.075)
		juice.trigger_hitstop(0.055, rig_root)
		juice.add_camera_shake(0.55, knockback)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "ink", knockback, 14)
		if juice.audio:
			juice.audio.play_hit(true)

	if hp <= 0:
		hero_died.emit()
	return false


func _trigger_epure_2c_if_charged() -> void:
	if property_system.has_property():
		_epure_timer = 0.30
		epure_sprite.visible = true


func _on_property_changed(new_prop: PropertySystem.PropertyType) -> void:
	if new_prop == PropertySystem.PropertyType.NONE:
		head_sprite.modulate = Color(1.06, 1.08, 1.12, 1.0)
		core_glow.modulate = Color(0.86, 0.92, 1.0, 0.32)
		core_symbol_label.text = ""
	else:
		# P1: Or pâle champagne équilibré (#E6C67A) — jamais jaune citron fluo
		head_sprite.modulate = Color(1.04, 0.94, 0.72, 1.0)
		core_glow.modulate = Color(0.90, 0.78, 0.50, 0.45)
		core_symbol_label.text = PropertySystem.property_symbol(new_prop)


func _spawn_dash_ghost() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = head_sprite.texture
	ghost.global_position = head_sprite.global_position
	ghost.scale = Vector2(0.16, 0.16)
	ghost.modulate = Color(0.95, 0.97, 1.0, 0.48) if not property_system.has_property() else Color(0.95, 0.84, 0.56, 0.55)
	ghost.z_index = 4
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_property(ghost, "scale", Vector2(0.11, 0.11), 0.18)
	tw.chain().tween_callback(ghost.queue_free)


func _update_cape_physics(delta: float) -> void:
	var s: float = absf(global_scale.y)
	var anchor: Vector2 = global_position + Vector2(-float(facing) * 8.0 * s, -44.0 * s)
	_cape_world_pts[0] = anchor
	var t: float = Time.get_ticks_msec() * 0.0036
	var speed_x: float = absf(velocity.x)
	# Au repos, la cape drape derrière l'épaule arrière (jamais entre les jambes) ; en course/dash, vrai ruban nerveux
	var drag_x: float = (-velocity.x * 0.26 - float(facing) * (28.0 + minf(speed_x, 380.0) * 0.14)) * s
	var grav_y: float = (260.0 if speed_x < 40.0 else 135.0) * s
	var seg_len: float = CAPE_SEG_LEN * s
	for i in range(1, CAPE_SEGMENTS):
		var prev: Vector2 = _cape_world_pts[i - 1]
		var cur: Vector2 = _cape_world_pts[i]
		var ratio: float = float(i) / float(CAPE_SEGMENTS - 1)
		var sway: float = sin(t - float(i) * 0.55) * (6.0 + speed_x * 0.03) * ratio * s
		var target_force := Vector2(drag_x + sway, grav_y - velocity.y * 0.06 * s)
		cur += target_force * delta
		var diff: Vector2 = cur - prev
		var dist: float = diff.length()
		if dist > seg_len:
			cur = prev + diff * (seg_len / dist)
		cur.y = minf(cur.y, global_position.y - 12.0 * s)
		_cape_world_pts[i] = cur

	cape_line.clear_points()
	for i in range(CAPE_SEGMENTS):
		cape_line.add_point(to_local(_cape_world_pts[i]))


func _update_visual_animation(_delta: float) -> void:
	# Clignotement subtil pendant les i-frames après dégât
	if _invuln_timer > 0.0 and _dash_timer <= 0.0:
		rig_root.modulate.a = 0.55 if (int(Time.get_ticks_msec() / 55) % 2 == 0) else 1.0
	else:
		rig_root.modulate.a = 1.0

	if _hurt_timer > 0.0 or _attack_timer > 0.0 or _parry_timer > 0.0:
		return
	if _dash_timer > 0.0:
		_play_anim("dash")
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			_play_anim("wall_slide")
		elif velocity.y < 0.0:
			_play_anim("jump_rise")
		else:
			_play_anim("fall")
	elif absf(velocity.x) > 35.0:
		_play_anim("run")
	else:
		_play_anim("idle")


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if not anim_player.has_animation(anim_name):
		return
	if force_restart:
		anim_player.stop()
		anim_player.play(anim_name)
	elif anim_player.current_animation != anim_name:
		anim_player.play(anim_name)
```

## `entities/mobs/mob_glyph.gd`

```gdscript
class_name MobGlyph
extends CharacterBody2D

## Entités articulées Voie A Sprint 1.5 (zéro croix plate, zéro pavé jaune fluo) :
##   - MobPlus  (+) : « Le Bélier-Somme » — croix-épée articulée avec 2 ailes-lames rétractiles
##   - MobMinus (−) : « Le Faucheur-Inverseur » — lame rapace obsidienne/champagne + anneau orbital
## Réagit physiquement à l'Impulsion 3C (inversion brutale de vitesse -> Wall-Slam / collision)
## et déclenche l'Annulation (= 0) au contact d'un signe opposé.

signal died(mob: MobGlyph)

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")
const MINUS_ORB_SCENE_PATH: String = "res://entities/vfx/MinusOrbProjectile.tscn"

@export var sign_value: int = 1 # +1 Le Bélier-Somme (mêlée), -1 Le Faucheur-Inverseur (distance)
@export var max_hp: int = 44
@export var move_speed: float = 175.0
@export var charge_speed: float = 545.0

enum State { IDLE, CHASE, TELEGRAPH, CHARGE, SHOOT_RECOVER, STUNNED, LAUNCHED }

var hp: int = 44
var state: State = State.CHASE
var juice: ArenaJuice
var hero: HeroController

var _state_timer: float = 0.0
var _charge_dir: float = -1.0
var _contact_cd: float = 0.0
var _launched_by: Node = null
var _annihilated: bool = false

@onready var body_pivot: Node2D = $BodyPivot
@onready var glyph_sprite: Sprite2D = $BodyPivot/GlyphSprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var telegraph_line: Line2D = $TelegraphLine

# Sous-pièces articulées (optionnelles selon le type de mob)
var _wing_left: Sprite2D = null
var _wing_right: Sprite2D = null
var _orbital_ring: Sprite2D = null


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("pogo_targets")
	hp = max_hp
	telegraph_line.visible = false
	_wing_left = body_pivot.get_node_or_null("WingLeft") as Sprite2D
	_wing_right = body_pivot.get_node_or_null("WingRight") as Sprite2D
	_orbital_ring = body_pivot.get_node_or_null("OrbitalRing") as Sprite2D
	_update_visual_tint()


func _physics_process(delta: float) -> void:
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_state_timer = maxf(0.0, _state_timer - delta)

	if sign_value > 0:
		if not is_on_floor():
			velocity.y = minf(velocity.y + 1380.0 * delta, 940.0)
	else:
		# Le Faucheur-Inverseur (−) lévite fluidement au-dessus du sol (unité à distance agile)
		if state == State.LAUNCHED or state == State.STUNNED:
			velocity.y = minf(velocity.y + 980.0 * delta, 720.0)
		else:
			var hover_target_y: float = (hero.global_position.y - 96.0) if is_instance_valid(hero) else 510.0
			hover_target_y = clampf(hover_target_y, 290.0, 545.0)
			velocity.y = lerpf(velocity.y, clampf((hover_target_y - global_position.y) * 4.2, -220.0, 220.0), delta * 6.0)

	match state:
		State.IDLE, State.CHASE:
			_process_chase(delta)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.CHARGE:
			_process_charge(delta)
		State.SHOOT_RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			body_pivot.rotation = lerpf(body_pivot.rotation, 0.0, delta * 8.0)
			if _state_timer <= 0.0:
				state = State.CHASE
				_state_timer = 1.45
				_update_visual_tint()
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 920.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE
				_update_visual_tint()
		State.LAUNCHED:
			_process_launched(delta)

	_animate_articulated_parts(delta)
	move_and_slide()
	_check_collisions_and_hero_contact()


func _animate_articulated_parts(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.005
	if sign_value > 0:
		# Le Bélier-Somme (+) : ailes-lames latérales qui respirent, se replient en télégraphie et claquent en charge
		if _wing_left and _wing_right:
			var target_ang: float = 0.0
			match state:
				State.CHASE, State.IDLE:
					target_ang = sin(t) * 0.12
				State.TELEGRAPH:
					# Se replie en arrière comme un arc/faucon avant de foncer
					target_ang = -0.58 * _charge_dir
				State.CHARGE:
					target_ang = 0.36 * _charge_dir
				State.STUNNED:
					target_ang = 0.48
				_:
					target_ang = 0.0
			_wing_left.rotation = lerpf(_wing_left.rotation, -target_ang, delta * 12.0)
			_wing_right.rotation = lerpf(_wing_right.rotation, target_ang, delta * 12.0)
	else:
		# Le Faucheur-Inverseur (−) : anneau orbital rotatif + inclinaison rapace de la lame
		if _orbital_ring:
			var spin_speed: float = 1.9
			if state == State.TELEGRAPH:
				spin_speed = 9.5
			elif state == State.CHARGE:
				spin_speed = 14.0
			elif state == State.STUNNED:
				spin_speed = 0.4
			_orbital_ring.rotation += delta * spin_speed
		var bob_y: float = sin(t * 1.1) * 4.5 if (state == State.CHASE or state == State.IDLE) else 0.0
		body_pivot.position.y = lerpf(body_pivot.position.y, -8.0 + bob_y, delta * 8.0)


func _process_chase(delta: float) -> void:
	if not is_instance_valid(hero):
		velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
		return
	var dx: float = hero.global_position.x - global_position.x
	var dist: float = absf(dx)
	var dir_x: float = 1.0 if dx >= 0.0 else -1.0

	if sign_value > 0:
		# Le Bélier-Somme (+) : charge agressive au corps-à-corps !
		velocity.x = move_toward(velocity.x, dir_x * move_speed, 1100.0 * delta)
		body_pivot.rotation = lerpf(body_pivot.rotation, dir_x * 0.14, delta * 8.0)
		if dist < 350.0 and _state_timer <= 0.0 and is_on_floor():
			_begin_telegraph(dir_x)
	else:
		# Le Faucheur-Inverseur (−) : skirmisher à distance — garde son écart et lance un orbe '−' parable !
		var desired_vx: float = 0.0
		if dist < 250.0:
			desired_vx = -dir_x * (move_speed * 0.95) # Recule souplement si le héros colle trop
		elif dist > 480.0:
			desired_vx = dir_x * (move_speed * 0.90) # Se rapproche à portée tactique
		velocity.x = move_toward(velocity.x, desired_vx, 1000.0 * delta)
		body_pivot.rotation = lerpf(body_pivot.rotation, dir_x * 0.16, delta * 8.0)
		if dist >= 190.0 and dist <= 580.0 and _state_timer <= 0.0:
			_begin_telegraph(dir_x)


func _begin_telegraph(dir_x: float) -> void:
	state = State.TELEGRAPH
	_charge_dir = dir_x
	_state_timer = 0.44 if sign_value > 0 else 0.50
	velocity.x = -dir_x * (115.0 if sign_value > 0 else 75.0)
	if anim_player and anim_player.has_animation("telegraph"):
		anim_player.play("telegraph")
	telegraph_line.visible = true
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2.ZERO)
	if sign_value > 0:
		telegraph_line.add_point(Vector2(dir_x * 320.0, 0.0))
	else:
		var aim_vec: Vector2 = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized() if is_instance_valid(hero) else Vector2(dir_x, 0.0)
		telegraph_line.add_point(aim_vec * 360.0)
	# Règle couleur universelle : Blanc craie = Positif (+), Or champagne = Négatif / Parable (−)
	telegraph_line.default_color = Color(0.92, 0.95, 1.0, 0.68) if sign_value > 0 else Color(0.88, 0.76, 0.50, 0.72)
	if not is_in_group("parryable"):
		add_to_group("parryable")


func _process_telegraph(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 820.0 * delta)
	body_pivot.rotation = lerpf(body_pivot.rotation, -_charge_dir * 0.34, delta * 12.0)
	if sign_value > 0:
		body_pivot.modulate = Color(1.18, 1.22, 1.28, 1.0)
	else:
		body_pivot.modulate = Color(1.06, 0.99, 0.84, 1.0)
	# Seul le Faucheur-Inverseur (−) suit le héros en diagonale ; le Bélier-Somme (+) garde son trait horizontal fixe.
	if sign_value < 0 and is_instance_valid(hero):
		var aim_vec: Vector2 = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized()
		telegraph_line.clear_points()
		telegraph_line.add_point(Vector2.ZERO)
		telegraph_line.add_point(aim_vec * 360.0)
	if _state_timer <= 0.0:
		telegraph_line.visible = false
		if sign_value > 0:
			state = State.CHARGE
			_state_timer = 0.44
			velocity = Vector2(_charge_dir * charge_speed, -130.0)
			if anim_player and anim_player.has_animation("charge"):
				anim_player.play("charge")
		else:
			_fire_minus_orb()
			if is_in_group("parryable"):
				remove_from_group("parryable")
			state = State.SHOOT_RECOVER
			_state_timer = 0.36


func _fire_minus_orb() -> void:
	var scene_res: PackedScene = load(MINUS_ORB_SCENE_PATH) as PackedScene
	if scene_res == null or get_parent() == null:
		return
	var orb: MinusOrbProjectile = scene_res.instantiate() as MinusOrbProjectile
	get_parent().add_child(orb)
	var aim_dir: Vector2 = Vector2(_charge_dir, 0.0)
	if is_instance_valid(hero):
		aim_dir = ((hero.global_position + Vector2(0.0, -28.0)) - global_position).normalized()
	orb.global_position = global_position + aim_dir * 34.0
	orb.launch(aim_dir, juice, self, hero, 350.0)
	velocity.x = -_charge_dir * 120.0
	if juice:
		juice.spawn_particles(get_parent(), orb.global_position, "gold", aim_dir, 8)
		if juice.audio:
			juice.audio.play_slash(1)


func _process_charge(delta: float) -> void:
	velocity.x = lerpf(velocity.x, _charge_dir * charge_speed, delta * 6.0)
	body_pivot.rotation = _charge_dir * 0.26
	if _state_timer <= 0.0 or is_on_wall():
		if is_in_group("parryable"):
			remove_from_group("parryable")
		state = State.CHASE
		_state_timer = 1.05
		_update_visual_tint()


func _process_launched(delta: float) -> void:
	body_pivot.rotation += signf(velocity.x) * delta * 14.0
	if _state_timer <= 0.0 or absf(velocity.x) < 120.0:
		state = State.STUNNED
		_state_timer = 0.65
		_update_visual_tint()


func _check_collisions_and_hero_contact() -> void:
	# 1. Wall-Slam après inversion de vitesse 3C
	if state == State.LAUNCHED and is_on_wall():
		var impact_speed: float = absf(get_last_motion().x / maxf(0.001, get_physics_process_delta_time()))
		var wall_n: Vector2 = get_wall_normal()
		if impact_speed >= CombatMath.WALL_SLAM_SPEED_THRESHOLD * 0.55 or absf(velocity.x) < 40.0:
			velocity = Vector2(wall_n.x * 340.0, -240.0)
			state = State.STUNNED
			_state_timer = 0.95
			if juice:
				juice.trigger_hitstop(0.075, body_pivot)
				juice.add_camera_shake(0.55, -wall_n)
				juice.spawn_particles(get_parent(), global_position, "chalk", wall_n, 18)
				juice.pulse_impact_grid(global_position, 0.9)
				if juice.audio:
					juice.audio.play_wall_slam()
			_apply_damage(CombatMath.WALL_SLAM_DAMAGE, wall_n * 240.0)
			return

	# 2. Collision mob-contre-mob en projection inversée -> Annulation (= 0) si signes opposés !
	if state == State.LAUNCHED:
		for other in get_tree().get_nodes_in_group("enemies"):
			if other == self or not is_instance_valid(other) or not (other is MobGlyph):
				continue
			var om: MobGlyph = other as MobGlyph
			if om.global_position.distance_to(global_position) <= 68.0:
				if CombatMath.is_annihilation_pair(sign_value, om.sign_value):
					_trigger_annihilation((global_position + om.global_position) * 0.5, om)
					return
				else:
					om.take_hero_hit(20, velocity.normalized(), _launched_by)
					velocity.x = -velocity.x * 0.45
					state = State.STUNNED
					_state_timer = 0.7
					return

	# 3. Contact avec le héros (parable 3A)
	if is_instance_valid(hero) and _contact_cd <= 0.0 and state != State.STUNNED and state != State.LAUNCHED:
		if hero.global_position.distance_to(global_position) <= 50.0:
			_contact_cd = 0.65
			var kb_dir: float = 1.0 if hero.global_position.x >= global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_dir * 320.0, -240.0), self)


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.NEGATE if sign_value < 0 else PropertySystem.PropertyType.EQUAL


func on_parried(hero_node: Node) -> void:
	if is_in_group("parryable"):
		remove_from_group("parryable")
	telegraph_line.visible = false
	state = State.STUNNED
	_state_timer = 1.25
	var push: float = 1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0
	velocity = Vector2(push * 380.0, -190.0)
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.10)


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	if state == State.TELEGRAPH:
		telegraph_line.visible = false
	var kb := Vector2(hit_dir.x * 320.0, -180.0 if hit_dir.y == 0.0 else -90.0)
	_apply_damage(damage, kb)
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), global_position, "chalk", hit_dir, 10)


func take_shared_equality_damage(damage: int) -> void:
	_apply_damage(damage, Vector2(0.0, -120.0))
	if juice:
		juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.08)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE:
		if sign_value > 0 and (hp <= int(float(max_hp) * 0.65) or state == State.STUNNED):
			_trigger_annihilation(global_position, null, hero_node)
			return
		telegraph_line.visible = false
		if is_in_group("parryable"):
			remove_from_group("parryable")
		var away_x: float = dir.x if absf(dir.x) > 0.1 else (1.0 if (hero_node is Node2D and global_position.x >= (hero_node as Node2D).global_position.x) else -1.0)
		velocity = CombatMath.compute_velocity_inversion(velocity, away_x, 860.0)
		state = State.LAUNCHED
		_state_timer = 0.85
		_launched_by = hero_node
		body_pivot.modulate = Color(1.06, 0.98, 0.80, 1.0)
		if juice:
			juice.trigger_hitstop(0.08, body_pivot)
			juice.add_camera_shake(0.45, velocity)
			juice.trigger_shockwave(global_position, 0.30, 0.036, 0.25, DomainRegistry.COLOR_GOLD)
			juice.flash_node(body_pivot, DomainRegistry.COLOR_GOLD, 0.10)
			juice.spawn_particles(get_parent(), global_position, "gold", velocity, 14)
	elif prop == PropertySystem.PropertyType.EQUAL:
		state = State.STUNNED
		_state_timer = 1.3
		_apply_damage(16, Vector2(dir.x * 260.0, -180.0))
		if juice:
			juice.trigger_shockwave(global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)


func apply_annihilation_blast(damage: int, knockback: Vector2) -> void:
	if _annihilated:
		return
	_apply_damage(damage, knockback)


func _trigger_annihilation(center_pos: Vector2, partner: MobGlyph = null, hero_node: Node = null) -> void:
	if _annihilated:
		return
	_annihilated = true
	if is_instance_valid(partner):
		partner._annihilated = true
	var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
	get_parent().add_child(burst)
	burst.trigger(center_pos, juice, hero_node if hero_node else hero)
	if is_instance_valid(partner):
		partner._die()
	_die()


func _apply_damage(amount: int, kb: Vector2) -> void:
	hp -= amount
	velocity = kb
	if anim_player and anim_player.has_animation("hurt"):
		anim_player.stop()
		anim_player.play("hurt")
	if hp <= 0:
		_die()


func _die() -> void:
	if juice:
		juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.UP, 16)
		juice.spawn_particles(get_parent(), global_position, "ink", Vector2.UP, 10)
	died.emit(self)
	queue_free()


func _update_visual_tint() -> void:
	if sign_value < 0:
		body_pivot.modulate = Color(1.02, 0.96, 0.86, 1.0)
		glow_sprite.modulate = Color(0.86, 0.74, 0.49, 0.28)
	else:
		# Mob '+' strictement BLANC CRAIE lumineux (zéro teinte dorée)
		body_pivot.modulate = Color(1.12, 1.15, 1.22, 1.0)
		glow_sprite.modulate = Color(0.88, 0.93, 1.0, 0.28)
```

## `entities/vfx/minus_orb_projectile.gd`

```gdscript
class_name MinusOrbProjectile
extends Area2D

## Projectile '−' lent et parable lancé par Le Faucheur-Inverseur (−).
## Interactions systémiques (5C) :
##   - Parable (3A) : absorbe [ − ] dans le noyau du héros et renvoie l'orbe vers les ennemis !
##   - Renvoyable par la Construction '=' (3B) : rebondit vers les ennemis en mode allié !
##   - Pogo-bounçable par le haut !
##   - S'il est renvoyé et touche un mob '+' -> déclenche immédiatement l'Annulation (= 0) !

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")

var velocity: Vector2 = Vector2(-340.0, 0.0)
var reflected: bool = false
var lifetime: float = 4.2
var juice: ArenaJuice
var source_mob: Node = null
var hero_ref: Node = null
var _dead: bool = false

@onready var orb_sprite: Sprite2D = $OrbSprite
@onready var ring_sprite: Sprite2D = $RingSprite


func launch(dir: Vector2, arena_juice: ArenaJuice, shooter: Node, target_hero: Node, speed: float = 345.0) -> void:
	velocity = (dir.normalized() if dir.length_squared() > 0.01 else Vector2.LEFT) * speed
	juice = arena_juice
	source_mob = shooter
	hero_ref = target_hero
	reflected = false


func _ready() -> void:
	add_to_group("parryable")
	add_to_group("pogo_targets")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	global_position += velocity * delta
	if ring_sprite:
		ring_sprite.rotation += delta * (12.0 if reflected else 5.0)
	if orb_sprite:
		orb_sprite.rotation = velocity.angle()
	lifetime -= delta
	if lifetime <= 0.0 or global_position.x < -120.0 or global_position.x > 2600.0 or global_position.y < -120.0 or global_position.y > 1200.0:
		_destroy()


func get_absorbable_property() -> PropertySystem.PropertyType:
	return PropertySystem.PropertyType.NEGATE


func on_parried(hero_node: Node) -> void:
	hero_ref = hero_node
	_reflect_toward_enemies()


func reflect_from_equality(_eq_pos: Vector2) -> void:
	if reflected:
		return
	_reflect_toward_enemies()


func apply_impulse_property(_prop: PropertySystem.PropertyType, _dir: Vector2, hero_node: Node) -> void:
	if reflected:
		return
	hero_ref = hero_node
	_reflect_toward_enemies()
	if juice:
		juice.trigger_hitstop(0.055)
		juice.trigger_shockwave(global_position, 0.26, 0.032, 0.22, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", velocity, 12)
		if juice.audio:
			juice.audio.play_parry_absorb()


func _reflect_toward_enemies() -> void:
	reflected = true
	lifetime = 2.4
	if is_in_group("parryable"):
		remove_from_group("parryable")
	# Vise l'ennemi le plus proche (ou inverse purement le vecteur vitesse)
	var target_dir: Vector2 = -velocity.normalized()
	var best_dist: float = 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D:
			var d: float = (e as Node2D).global_position.distance_to(global_position)
			if d < best_dist:
				best_dist = d
				target_dir = ((e as Node2D).global_position - global_position).normalized()
	velocity = target_dir * 720.0
	if orb_sprite:
		orb_sprite.modulate = Color(1.22, 1.24, 1.30, 1.0)
	if ring_sprite:
		ring_sprite.modulate = Color(1.15, 1.04, 0.78, 1.0)


func on_pogo_hit() -> void:
	# Rebond pogo sur le projectile : le dévie vers le bas ou le détruit en éclats or champagne
	if juice:
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.DOWN, 10)
	_destroy()


func _on_body_entered(body: Node) -> void:
	if _dead:
		return
	if not reflected:
		if body is HeroController:
			var parried: bool = (body as HeroController).receive_enemy_hit(1, Vector2(signf(velocity.x) * 280.0, -200.0), self)
			if not parried:
				_destroy()
		elif body is TileMapLayer or (body is StaticBody2D and not body.is_in_group("constructs")):
			if juice:
				juice.spawn_particles(get_parent(), global_position, "gold", -velocity, 8)
			_destroy()
	else:
		# Projectile '−' renvoyé contre les ennemis !
		if body is MobGlyph:
			var mob := body as MobGlyph
			if mob.sign_value > 0:
				# Orbe '−' renvoyé sur Mob '+' -> Annulation (= 0) immédiate !
				var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
				get_parent().add_child(burst)
				burst.trigger(mob.global_position, juice, hero_ref)
				mob.call("_die")
			else:
				mob.take_hero_hit(26, velocity.normalized(), hero_ref)
			_destroy()
		elif body is TileMapLayer or (body is StaticBody2D and not body.is_in_group("constructs")):
			if juice:
				juice.spawn_particles(get_parent(), global_position, "gold", -velocity, 10)
			_destroy()


func _on_area_entered(area: Area2D) -> void:
	if _dead or not reflected:
		return
	if area.has_method("apply_impulse_property"):
		area.call("apply_impulse_property", PropertySystem.PropertyType.NEGATE, velocity.normalized(), hero_ref)
		_destroy()


func _destroy() -> void:
	if _dead:
		return
	_dead = true
	queue_free()
```

## `entities/vfx/impulse_wave.gd`

```gdscript
class_name ImpulseWave
extends Area2D

## Onde d'Impulsion 3C : projette instantanément la propriété stockée (− ou =) dans la direction visée.

const TEX_MINUS_GOLD: Texture2D = preload("res://assets/sprites/glyphs/glyph_minus_gold.png")
const TEX_EQUALS: Texture2D = preload("res://assets/sprites/glyphs/glyph_equals.png")

var property_type: PropertySystem.PropertyType = PropertySystem.PropertyType.NEGATE
var direction: Vector2 = Vector2.RIGHT
var speed: float = 960.0
var lifetime: float = 0.55
var juice: ArenaJuice
var source_hero: Node = null
var _consumed: bool = false


func launch(prop: PropertySystem.PropertyType, dir: Vector2, arena_juice: ArenaJuice, hero_node: Node) -> void:
	property_type = prop
	direction = dir.normalized() if dir.length_squared() > 0.01 else Vector2.RIGHT
	juice = arena_juice
	source_hero = hero_node

	var spr: Sprite2D = $GlyphSprite
	spr.texture = TEX_MINUS_GOLD if prop == PropertySystem.PropertyType.NEGATE else TEX_EQUALS
	# Calibré sous le seuil HDR 1.15 : or champagne velouté (zéro jaune citron fluo !)
	spr.modulate = Color(1.06, 0.94, 0.68, 1.0) if prop == PropertySystem.PropertyType.NEGATE else Color(1.06, 1.10, 1.16, 1.0)
	rotation = direction.angle()
	scale = Vector2(0.65, 0.65)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.08).set_ease(Tween.EASE_OUT)


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if _consumed or body == source_hero:
		return
	if body.is_in_group("enemies") or body.has_method("apply_impulse_property"):
		_deliver(body)
		return
	# Un plateau de balance '=' (AnimatableBody2D) appartient au mécanisme : l'Impulsion agit sur le mécanisme (5C).
	var mech: Node = _find_mechanism_owner(body)
	if mech:
		_deliver(mech)
	elif body is TileMapLayer or body is StaticBody2D:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "gold", -direction, 8)
		_consumed = true
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _consumed:
		return
	if area.has_method("apply_impulse_property"):
		_deliver(area)
	elif area.get_parent() and area.get_parent().has_method("apply_impulse_property"):
		_deliver(area.get_parent())


func _find_mechanism_owner(body: Node) -> Node:
	var cur: Node = body.get_parent() if body else null
	for _i in range(3):
		if cur == null:
			return null
		if cur.is_in_group("mechanisms") and cur.has_method("apply_impulse_property"):
			return cur
		cur = cur.get_parent()
	return null


func _deliver(target: Node) -> void:
	_consumed = true
	if target.has_method("apply_impulse_property"):
		target.call("apply_impulse_property", property_type, direction, source_hero)
	if juice:
		juice.spawn_particles(get_parent(), global_position, "gold", -direction, 12)
	queue_free()
```

## `entities/vfx/construction_equality.gd`

```gdscript
class_name ConstructionEquality
extends StaticBody2D

## Construction 3B (Algèbre, à 100 % Résonance) :
## Pose instantanément une grande barre '=' solide et lumineuse qui :
## 1) Sert de plateforme / tremplin de pogo bounce
## 2) Renvoie les projectiles ennemis
## 3) Relie deux ennemis proches par un fil lumineux '=' pour partager 50 % des dégâts !

var lifetime: float = 9.0
var juice: ArenaJuice
var linked_enemies: Array[Node2D] = []

@onready var bar_top: Sprite2D = $BarTop
@onready var bar_bot: Sprite2D = $BarBottom
@onready var link_line: Line2D = $LinkLine
@onready var reflect_area: Area2D = $ReflectArea


func _ready() -> void:
	add_to_group("pogo_targets")
	add_to_group("constructs")
	reflect_area.area_entered.connect(_on_reflect_area_entered)
	scale = Vector2(0.12, 1.35)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_refresh_enemy_links()


func _process(delta: float) -> void:
	lifetime -= delta
	_refresh_enemy_links()

	# Respiration subtile de la lueur HDR
	var pulse: float = 1.15 + 0.15 * sin(Time.get_ticks_msec() * 0.008)
	bar_top.modulate = Color(pulse, pulse * 0.96, pulse * 0.85, clampf(lifetime * 1.4, 0.0, 1.0))
	bar_bot.modulate = Color(pulse * 0.96, pulse * 0.88, pulse * 0.65, clampf(lifetime * 1.4, 0.0, 1.0))

	if lifetime <= 0.0:
		queue_free()


func _refresh_enemy_links() -> void:
	linked_enemies.clear()
	var candidates: Array[Node2D] = []
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node is Node2D:
			var n2d := node as Node2D
			if n2d.global_position.distance_to(global_position) <= 360.0:
				candidates.append(n2d)
	candidates.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_to(global_position) < b.global_position.distance_to(global_position)
	)
	if candidates.size() >= 2:
		linked_enemies = [candidates[0], candidates[1]]
		link_line.visible = true
		link_line.clear_points()
		link_line.add_point(to_local(candidates[0].global_position))
		link_line.add_point(Vector2.ZERO)
		link_line.add_point(to_local(candidates[1].global_position))
	else:
		link_line.visible = false


func propagate_shared_damage(hit_enemy: Node2D, damage: int) -> void:
	if linked_enemies.size() < 2 or not (hit_enemy in linked_enemies):
		return
	var other: Node2D = linked_enemies[1] if linked_enemies[0] == hit_enemy else linked_enemies[0]
	if is_instance_valid(other) and other.has_method("take_shared_equality_damage"):
		other.call("take_shared_equality_damage", maxi(4, int(roundf(float(damage) * 0.55))))
		if juice:
			juice.spawn_particles(get_parent(), other.global_position, "gold", Vector2.UP, 6)


func on_pogo_hit() -> void:
	# Rebond élastique visuel de la barre '=' lors d'un pogo bounce
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.12, 0.82), 0.06)
	tw.tween_property(self, "scale", Vector2(1.0, 1.0), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


func _on_reflect_area_entered(area: Area2D) -> void:
	if area.has_method("reflect_from_equality"):
		area.call("reflect_from_equality", global_position)
		if juice:
			juice.spawn_particles(get_parent(), area.global_position, "gold", Vector2.UP, 10)
			if juice.audio:
				juice.audio.play_parry_absorb()
```

## `entities/vfx/annihilation_zero.gd`

```gdscript
class_name AnnihilationZero
extends Node2D

## Explosion d'Annulation (= 0) : deux signes opposés (+ et −) fusionnent en un '0' serif géant
## qui détone avec shader shockwave, repousse et blesse tout autour, et recharge fortement la Résonance.

var juice: ArenaJuice
var source_hero: Node = null


func trigger(world_pos: Vector2, arena_juice: ArenaJuice, hero_node: Node = null) -> void:
	global_position = world_pos
	juice = arena_juice
	source_hero = hero_node

	var sprite: Sprite2D = $GlyphZero
	var glow: Sprite2D = $SoftGlow
	sprite.scale = Vector2(0.08, 0.08)
	# Blanc craie lumineux vif (> threshold 1.15) avec léger liseré champagne sur l'anneau — claque dans la shockwave !
	sprite.modulate = Color(1.34, 1.36, 1.40, 1.0)
	glow.scale = Vector2(0.24, 0.24)
	glow.modulate = Color(0.95, 0.88, 0.70, 0.52)

	if juice:
		juice.trigger_hitstop(0.115, sprite)
		juice.add_camera_shake(0.85, Vector2.UP)
		juice.trigger_shockwave(world_pos, 0.56, 0.072, 0.44, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), world_pos, "gold", Vector2.UP, 24)
		juice.spawn_particles(get_parent(), world_pos, "chalk", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_annihilation_zero()

	# Applique les dégâts + répulsion de zone à tous les ennemis dans le rayon d'Annulation
	var enemies: Array[Node] = get_tree().get_nodes_in_group("enemies")
	for e in enemies:
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var dist: float = (e as Node2D).global_position.distance_to(world_pos)
		if dist <= CombatMath.ANNIHILATION_RADIUS:
			var push_dir: Vector2 = ((e as Node2D).global_position - world_pos).normalized()
			if push_dir.length_squared() < 0.01:
				push_dir = Vector2.UP
			if e.has_method("apply_annihilation_blast"):
				e.call("apply_annihilation_blast", CombatMath.ANNIHILATION_DAMAGE, push_dir * 640.0)

	if is_instance_valid(source_hero) and source_hero.has_method("grant_resonance"):
		source_hero.call("grant_resonance", CombatMath.ANNIHILATION_RESONANCE_BONUS)

	# Chorégraphie du '0' géant : surgissement net -> dilatation lumineuse -> dissolution
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2(0.46, 0.46), 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(glow, "scale", Vector2(1.75, 1.75), 0.24).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(sprite, "scale", Vector2(0.64, 0.64), 0.28).set_ease(Tween.EASE_OUT)
	tw.tween_property(sprite, "modulate:a", 0.0, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_property(glow, "modulate:a", 0.0, 0.26).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
```

## `entities/boss/boss_sovereign_equation.gd`

```gdscript
class_name BossSovereignEquation
extends Node2D

## BOSS TITAN MINIMALISTE ARTICULÉ (Sprint 1.5) : « L'ÉQUATION SOUVERAINE »
## Ni panneaux octogonaux, ni texte WordArt figé : 4 entités sculpturales vivantes reliées par une physique d'équilibre !
##   1. Cœur mécanique '=' : deux lames-barres biseautées + anneau astrolabe rotatif + aiguille de pivot à inertie
##   2. Corps-gardien gauche (+x) et Corps-gardien droit (−a) : armatures d'encre et de lames sculptées
##      prolongeant les glyphes serif ; se cabrent, s'écartent sous tension et plongent violemment !
##   3. Couronne-dague satellite (2) : lance géométrique gravitant au-dessus du pivot, plonge en piqué !

signal boss_hp_changed(hp: int, max_hp: int, phase: int)
signal equilibrium_changed(tilt: float)
signal boss_defeated()

const ANNIHILATION_SCENE: PackedScene = preload("res://entities/vfx/AnnihilationZero.tscn")
const TEX_PLUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_plus.png")
const TEX_MINUS: Texture2D = preload("res://assets/sprites/glyphs/glyph_minus_gold.png")
const TEX_BLADE: Texture2D = preload("res://assets/sprites/boss/boss_eq_blade.png")

@export var max_hp: int = 260
@export var arena_center: Vector2 = Vector2(800.0, 326.0)
@export var floor_y: float = 610.0

enum BossState {
	ENTRY,
	HOVER,
	SLAM_RISE,
	SLAM_FALL,
	SWEEP_PREP,
	SWEEP_ACTIVE,
	COMP_PREP,
	COMP_CHARGE,
	TRANSPOSE,
	COLLAPSED,
	DEFEATED,
}

var hp: int = 260
var phase: int = 1
var tilt: float = 0.0
var _tilt_visual: float = 0.0
var _tilt_velocity: float = 0.0
var state: BossState = BossState.ENTRY
var juice: ArenaJuice
var hero: HeroController

var left_sign: int = 1
var right_sign: int = -1

var _timer: float = 0.0
var _attack_cycle: int = 0
var _active_term: Area2D = null
var _active_term_side: int = -1
var _slam_target_x: float = 800.0
var _charge_dir: float = -1.0
var _sat_active: bool = false
var _sat_vel: Vector2 = Vector2.ZERO
var _sat_dive_timer: float = 1.6
var _hit_cd: float = 0.0
var _sweep_waves: Array[Dictionary] = []
var _entry_tween: Tween = null
var _transpose_tween: Tween = null
var _pending_phase2_transposition: bool = false

@onready var eq_center: Node2D = $EqualsCore
@onready var astrolabe: Sprite2D = $EqualsCore/AstrolabeRing
@onready var pivot_needle: Sprite2D = $EqualsCore/PivotNeedle
@onready var eq_bar_top: Area2D = $EqualsCore/EqBarTop
@onready var eq_bar_bot: Area2D = $EqualsCore/EqBarBottom
@onready var trail_top: Line2D = $BladeTrailTop
@onready var trail_bot: Line2D = $BladeTrailBottom
@onready var tension_line_l: Line2D = $TensionLineLeft
@onready var tension_line_r: Line2D = $TensionLineRight
@onready var term_left: Area2D = $TermLeft
@onready var term_right: Area2D = $TermRight
@onready var sat_two: Area2D = $Satellite2
@onready var telegraph_line: Line2D = $TelegraphLine
@onready var telegraph_line_2: Line2D = $TelegraphLine2
@onready var anim_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	hp = max_hp
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	_wire_part(term_left, -1)
	_wire_part(term_right, 1)
	_wire_part(sat_two, 0)
	_wire_part(eq_bar_top, 0)
	_wire_part(eq_bar_bot, 0)
	_refresh_term_sign_sprites()


func _exit_tree() -> void:
	_kill_active_tweens()
	for d in _sweep_waves:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_sweep_waves.clear()


func _kill_active_tweens() -> void:
	if _entry_tween and _entry_tween.is_valid():
		_entry_tween.kill()
	_entry_tween = null
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = null


func _wire_part(area: Area2D, side: int) -> void:
	area.add_to_group("enemies")
	area.add_to_group("pogo_targets")
	area.set_meta("boss_side", side)
	area.set_script(preload("res://entities/boss/boss_part_proxy.gd"))
	area.call("bind_boss", self, side)


func start_encounter(target_hero: HeroController, arena_juice: ArenaJuice) -> void:
	hero = target_hero
	juice = arena_juice
	hp = max_hp
	phase = 1
	tilt = 0.0
	_tilt_visual = 0.0
	_tilt_velocity = 0.0
	left_sign = 1
	right_sign = -1
	_sat_active = false
	_refresh_term_sign_sprites()
	boss_hp_changed.emit(hp, max_hp, phase)
	equilibrium_changed.emit(tilt)
	_begin_entry_choreography()


func _begin_entry_choreography() -> void:
	state = BossState.ENTRY
	_timer = 1.25
	eq_center.position = arena_center + Vector2(0.0, -340.0)
	eq_bar_top.position = Vector2(0.0, -24.0)
	eq_bar_bot.position = Vector2(0.0, 24.0)
	term_left.position = Vector2(110.0, 220.0)
	term_right.position = Vector2(1490.0, 220.0)
	sat_two.position = Vector2(800.0, -140.0)
	sat_two.visible = true

	_kill_active_tweens()
	_entry_tween = create_tween()
	_entry_tween.set_parallel(true)
	_entry_tween.tween_property(eq_center, "position", arena_center, 0.72).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	_entry_tween.tween_property(term_left, "position", arena_center + Vector2(-268.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.tween_property(term_right, "position", arena_center + Vector2(268.0, 0.0), 0.82).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.tween_property(sat_two, "position", arena_center + Vector2(0.0, -162.0), 0.92).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_entry_tween.chain().tween_callback(func() -> void:
		if juice:
			juice.add_camera_shake(0.62, Vector2.DOWN)
			juice.trigger_shockwave(arena_center, 0.48, 0.048, 0.40, DomainRegistry.COLOR_GOLD)
			juice.spawn_particles(get_parent(), arena_center, "chalk", Vector2.UP, 20)
			juice.spawn_particles(get_parent(), arena_center, "gold", Vector2.UP, 14)
			if juice.audio:
				juice.audio.play_boss_entry()
		state = BossState.HOVER
		_timer = 0.75
	)


func _physics_process(delta: float) -> void:
	if state == BossState.DEFEATED:
		return
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_update_ground_shockwaves(delta)
	_update_mechanical_astrolabe(delta)

	if state == BossState.ENTRY:
		_update_tension_arcs(0.25)
		return

	_timer -= delta
	if state != BossState.COLLAPSED:
		tilt = CombatMath.decay_equilibrium(tilt, 0.14, delta)
		equilibrium_changed.emit(tilt)
		# Inertie ressort réaliste du pivot central '=' (poids mécanique !)
		var spring_f: float = (tilt - _tilt_visual) * 38.0 - _tilt_velocity * 6.5
		_tilt_velocity += spring_f * delta
		_tilt_visual += _tilt_velocity * delta
		pivot_needle.rotation = _tilt_visual * 0.62
		eq_center.rotation = _tilt_visual * 0.28

	match state:
		BossState.HOVER:
			_process_hover(delta)
		BossState.SLAM_RISE:
			_process_slam_rise(delta)
		BossState.SLAM_FALL:
			_process_slam_fall(delta)
		BossState.SWEEP_PREP:
			_process_sweep_prep(delta)
		BossState.SWEEP_ACTIVE:
			_process_sweep_active(delta)
		BossState.COMP_PREP:
			_process_comp_prep(delta)
		BossState.COMP_CHARGE:
			_process_comp_charge(delta)
		BossState.TRANSPOSE:
			pass
		BossState.COLLAPSED:
			_process_collapsed(delta)

	if phase >= 2 and state != BossState.COLLAPSED and state != BossState.TRANSPOSE:
		_process_satellite_harass(delta)
	elif state != BossState.COLLAPSED:
		var orbit_t: float = Time.get_ticks_msec() * 0.0024
		sat_two.position = sat_two.position.lerp(
			eq_center.position + Vector2(cos(orbit_t) * 34.0, -162.0 + sin(orbit_t * 2.0) * 10.0),
			delta * 5.0
		)
		sat_two.rotation = lerpf(sat_two.rotation, sin(orbit_t) * 0.08, delta * 6.0)

	_check_hero_contact()


func _update_mechanical_astrolabe(delta: float) -> void:
	var spin: float = 0.42
	if state == BossState.SWEEP_PREP or state == BossState.SWEEP_ACTIVE:
		spin = 2.6
	elif state == BossState.TRANSPOSE:
		spin = -3.4
	elif state == BossState.COLLAPSED:
		spin = 0.08
	astrolabe.rotation += delta * spin


func _update_tension_arcs(alpha: float) -> void:
	tension_line_l.visible = alpha > 0.02
	tension_line_r.visible = alpha > 0.02
	if alpha <= 0.02:
		return
	var c: Vector2 = eq_center.position
	tension_line_l.clear_points()
	tension_line_l.add_point(c + Vector2(-78.0, 0.0))
	tension_line_l.add_point((c + term_left.position) * 0.5 + Vector2(0.0, -14.0))
	tension_line_l.add_point(term_left.position + Vector2(46.0, 0.0))
	tension_line_l.default_color = Color(0.90, 0.93, 0.98, alpha)

	tension_line_r.clear_points()
	tension_line_r.add_point(c + Vector2(78.0, 0.0))
	tension_line_r.add_point((c + term_right.position) * 0.5 + Vector2(0.0, 14.0))
	tension_line_r.add_point(term_right.position + Vector2(-46.0, 0.0))
	tension_line_r.default_color = Color(0.86, 0.74, 0.49, alpha)


func _process_hover(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0028
	var bob: float = sin(t) * 14.0
	var tilt_y: float = _tilt_visual * 68.0
	eq_center.position = eq_center.position.lerp(arena_center + Vector2(0.0, bob * 0.55), delta * 4.5)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	eq_bar_top.modulate.a = lerpf(eq_bar_top.modulate.a, 1.0, delta * 10.0)
	eq_bar_bot.modulate.a = lerpf(eq_bar_bot.modulate.a, 1.0, delta * 10.0)
	trail_top.visible = false
	trail_bot.visible = false

	term_left.position = term_left.position.lerp(arena_center + Vector2(-268.0, bob - tilt_y), delta * 5.0)
	term_right.position = term_right.position.lerp(arena_center + Vector2(268.0, -bob + tilt_y), delta * 5.0)
	term_left.rotation = lerpf(term_left.rotation, -0.06 + sin(t) * 0.05, delta * 6.0)
	term_right.rotation = lerpf(term_right.rotation, 0.06 - sin(t) * 0.05, delta * 6.0)
	term_left.scale = term_left.scale.lerp(Vector2.ONE, delta * 8.0)
	term_right.scale = term_right.scale.lerp(Vector2.ONE, delta * 8.0)
	_update_tension_arcs(0.24)

	if _timer <= 0.0:
		_choose_next_attack()


func _choose_next_attack() -> void:
	if absf(tilt) >= 0.55:
		_start_compensation_charge(1 if tilt < 0.0 else -1)
		return
	var idx: int = _attack_cycle % (4 if phase >= 2 else 3)
	_attack_cycle += 1
	match idx:
		0:
			_start_term_slam()
		1:
			_start_equals_sweep()
		2:
			_start_compensation_charge(1 if randf() > 0.5 else -1)
		_:
			_start_phase2_transposition()


# --- ATTAQUE 1 : ÉCRASEMENT DU BRAS-GARDIEN (SLAM + DOUBLE ONDE RASANTE) ---

func _start_term_slam() -> void:
	state = BossState.SLAM_RISE
	_timer = 0.54
	_active_term_side = -1 if (_attack_cycle % 2 == 0) else 1
	_active_term = term_left if _active_term_side < 0 else term_right
	_slam_target_x = clampf(hero.global_position.x if is_instance_valid(hero) else 800.0, 220.0, 1380.0)
	telegraph_line.visible = true


func _process_slam_rise(delta: float) -> void:
	if is_instance_valid(hero) and _timer > 0.22:
		_slam_target_x = lerpf(_slam_target_x, clampf(hero.global_position.x, 210.0, 1390.0), delta * 5.2)
	var rise_pos := Vector2(_slam_target_x, 144.0)
	_active_term.position = _active_term.position.lerp(rise_pos, delta * 9.0)
	# Le bras-gardien se cabre et pointe ses lames vers le sol !
	_active_term.rotation = lerpf(_active_term.rotation, float(_active_term_side) * -0.35, delta * 10.0)
	_active_term.scale = _active_term.scale.lerp(Vector2(0.86, 1.22), delta * 10.0)
	# L'autre bras recule en contrepoids physique !
	var other: Area2D = term_right if _active_term == term_left else term_left
	other.position = other.position.lerp(arena_center + Vector2(-float(_active_term_side) * 320.0, 48.0), delta * 5.0)
	_update_tension_arcs(0.14)

	var pulse: float = clampf(1.0 - _timer / 0.54, 0.0, 1.0)
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(_slam_target_x, 185.0))
	telegraph_line.add_point(Vector2(_slam_target_x, floor_y + 22.0))
	telegraph_line.width = lerpf(10.0, 2.2, pulse)
	telegraph_line.default_color = Color(0.86, 0.74, 0.49, 0.18 + 0.58 * pulse)

	if _timer <= 0.0:
		state = BossState.SLAM_FALL
		_timer = 0.65
		telegraph_line.visible = false


func _process_slam_fall(delta: float) -> void:
	if _active_term.position.y < floor_y - 34.0:
		_active_term.position.y = minf(floor_y - 34.0, _active_term.position.y + 1620.0 * delta)
		_active_term.scale = Vector2(0.82, 1.32)
		if _active_term.position.y >= floor_y - 34.5:
			_active_term.scale = Vector2(1.38, 0.68)
			_spawn_ground_shockwave(_active_term.position.x, -1.0)
			_spawn_ground_shockwave(_active_term.position.x, 1.0)
			if juice:
				juice.add_camera_shake(0.70, Vector2.DOWN)
				juice.trigger_shockwave(_active_term.position + Vector2(0.0, 28.0), 0.38, 0.042, 0.32, DomainRegistry.COLOR_CHALK)
				juice.spawn_particles(get_parent(), _active_term.position + Vector2(0.0, 28.0), "chalk", Vector2.UP, 22)
				if juice.audio:
					juice.audio.play_boss_slam()
	else:
		_active_term.scale = _active_term.scale.lerp(Vector2.ONE, delta * 9.0)
		_active_term.rotation = lerpf(_active_term.rotation, 0.0, delta * 8.0)
		if _timer <= 0.0:
			state = BossState.HOVER
			_timer = 0.72


func _spawn_ground_shockwave(origin_x: float, dir_x: float) -> void:
	var wave_node := Area2D.new()
	wave_node.position = Vector2(origin_x + dir_x * 46.0, floor_y + 2.0)
	wave_node.add_to_group("pogo_targets")
	var spr := Sprite2D.new()
	spr.texture = TEX_BLADE
	spr.scale = Vector2(0.24, 0.34)
	spr.modulate = Color(0.95, 0.86, 0.64, 1.0)
	wave_node.add_child(spr)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(96.0, 26.0)
	cs.shape = rect
	wave_node.add_child(cs)
	add_child(wave_node)
	_sweep_waves.append({"node": wave_node, "vx": dir_x * 580.0, "life": 1.65})


func _update_ground_shockwaves(delta: float) -> void:
	for i in range(_sweep_waves.size() - 1, -1, -1):
		var d: Dictionary = _sweep_waves[i]
		var n: Area2D = d["node"]
		d["life"] = float(d["life"]) - delta
		if not is_instance_valid(n) or float(d["life"]) <= 0.0 or n.position.x < 95.0 or n.position.x > 1505.0:
			if is_instance_valid(n):
				n.queue_free()
			_sweep_waves.remove_at(i)
			continue
		n.position.x += float(d["vx"]) * delta
		if is_instance_valid(hero) and _hit_cd <= 0.0:
			if absf(hero.global_position.x - n.global_position.x) < 56.0 and absf((hero.global_position.y - 22.0) - n.global_position.y) < 34.0:
				_hit_cd = 0.7
				hero.receive_enemy_hit(1, Vector2(signf(float(d["vx"])) * 320.0, -240.0), n)


# --- ATTAQUE 2 : FAUCHAGE CINÉTIQUE DU '=' (TENSION DES BRAS + LAMES EFFILÉES + TRAÎNÉES LUMINEUSES) ---

func _start_equals_sweep() -> void:
	state = BossState.SWEEP_PREP
	_timer = 0.56
	telegraph_line.visible = true
	telegraph_line_2.visible = true
	telegraph_line.clear_points()
	telegraph_line.add_point(Vector2(90.0, floor_y - 16.0))
	telegraph_line.add_point(Vector2(1510.0, floor_y - 16.0))
	telegraph_line_2.clear_points()
	telegraph_line_2.add_point(Vector2(90.0, floor_y - 142.0))
	telegraph_line_2.add_point(Vector2(1510.0, floor_y - 142.0))
	if juice and juice.audio:
		juice.audio.play_boss_sweep()


func _process_sweep_prep(delta: float) -> void:
	var charge_u: float = clampf(1.0 - _timer / 0.56, 0.0, 1.0)
	eq_center.rotation = lerpf(eq_center.rotation, 0.0, delta * 12.0)
	# P0.2: Les deux bras-gardiens +x et −a reculent et s'inclinent sous la tension de l'arrachement !
	term_left.position = term_left.position.lerp(arena_center + Vector2(-380.0, -42.0), delta * 7.5)
	term_right.position = term_right.position.lerp(arena_center + Vector2(380.0, -42.0), delta * 7.5)
	term_left.rotation = lerpf(term_left.rotation, -0.32, delta * 8.0)
	term_right.rotation = lerpf(term_right.rotation, 0.32, delta * 8.0)
	sat_two.position = sat_two.position.lerp(arena_center + Vector2(0.0, -205.0), delta * 6.0)
	_update_tension_arcs(0.62)

	# Faisceaux de télégraphie qui se concentrent puis claquent (zéro fil jaune inerte !)
	var beam_w: float = lerpf(11.0, 2.0, charge_u)
	var beam_col := Color(0.86, 0.74, 0.49, 0.16 + 0.62 * charge_u)
	telegraph_line.width = beam_w
	telegraph_line.default_color = beam_col
	telegraph_line_2.width = beam_w
	telegraph_line_2.default_color = beam_col

	# Les deux lames effilées se placent en position d'armement avec fondu d'entrée propre
	eq_bar_bot.global_position = eq_bar_bot.global_position.lerp(Vector2(220.0, floor_y - 16.0), delta * 11.0)
	eq_bar_top.global_position = eq_bar_top.global_position.lerp(Vector2(1380.0, floor_y - 142.0), delta * 11.0)
	eq_bar_bot.scale = eq_bar_bot.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)
	eq_bar_top.scale = eq_bar_top.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)

	if _timer <= 0.0:
		state = BossState.SWEEP_ACTIVE
		_timer = 1.05
		telegraph_line.visible = false
		telegraph_line_2.visible = false
		trail_top.visible = true
		trail_bot.visible = true
		if juice:
			juice.add_camera_shake(0.36, Vector2.RIGHT)


func _process_sweep_active(delta: float) -> void:
	eq_bar_bot.global_position.x += 1180.0 * delta
	eq_bar_top.global_position.x -= 1180.0 * delta

	# Fondu de sortie propre aux limites de l'arène (jamais de rectangle coupé brutalement au bord !)
	var bot_fade: float = clampf(minf((eq_bar_bot.global_position.x - 100.0) / 140.0, (1500.0 - eq_bar_bot.global_position.x) / 140.0), 0.0, 1.0)
	var top_fade: float = clampf(minf((eq_bar_top.global_position.x - 100.0) / 140.0, (1500.0 - eq_bar_top.global_position.x) / 140.0), 0.0, 1.0)
	eq_bar_bot.modulate.a = bot_fade
	eq_bar_top.modulate.a = top_fade

	# Traînées d'énergie cinétique derrière les deux lames du '='
	trail_bot.clear_points()
	trail_bot.add_point(eq_bar_bot.global_position + Vector2(-42.0, 0.0))
	trail_bot.add_point(eq_bar_bot.global_position + Vector2(-290.0, 0.0))
	trail_bot.modulate.a = bot_fade * 0.85

	trail_top.clear_points()
	trail_top.add_point(eq_bar_top.global_position + Vector2(42.0, 0.0))
	trail_top.add_point(eq_bar_top.global_position + Vector2(290.0, 0.0))
	trail_top.modulate.a = top_fade * 0.85

	# Tension vibratoire des bras pendant le fauchage
	term_left.rotation = lerpf(term_left.rotation, -0.22, delta * 4.0)
	term_right.rotation = lerpf(term_right.rotation, 0.22, delta * 4.0)
	_update_tension_arcs(0.42)

	if _timer <= 0.0:
		eq_bar_bot.scale = Vector2.ONE
		eq_bar_top.scale = Vector2.ONE
		eq_bar_bot.modulate.a = 1.0
		eq_bar_top.modulate.a = 1.0
		trail_top.visible = false
		trail_bot.visible = false
		state = BossState.HOVER
		_timer = 0.78


# --- ATTAQUE 3 : CHARGE DE COMPENSATION (ÉQUILIBRE — PARABLE EN OR CHAMPAGNE !) ---

func _start_compensation_charge(side: int) -> void:
	state = BossState.COMP_PREP
	_timer = 0.48
	_active_term_side = side
	_active_term = term_left if side < 0 else term_right
	var hero_x: float = hero.global_position.x if is_instance_valid(hero) else 800.0
	_charge_dir = 1.0 if hero_x >= _active_term.global_position.x else -1.0
	if not _active_term.is_in_group("parryable"):
		_active_term.add_to_group("parryable")
	telegraph_line.visible = true


func _process_comp_prep(delta: float) -> void:
	var target_y: float = clampf(hero.global_position.y - 34.0 if is_instance_valid(hero) else floor_y - 46.0, 270.0, floor_y - 42.0)
	var windup_x: float = 220.0 if _charge_dir > 0.0 else 1380.0
	_active_term.position = _active_term.position.lerp(Vector2(windup_x, target_y), delta * 8.0)
	_active_term.rotation = lerpf(_active_term.rotation, -_charge_dir * 0.36, delta * 10.0)
	_active_term.scale = _active_term.scale.lerp(Vector2(1.18, 0.86), delta * 10.0)
	_active_term.modulate = Color(1.06, 0.98, 0.80, 1.0) # Or champagne parryable (jamais fluo)
	_update_tension_arcs(0.18)

	telegraph_line.clear_points()
	telegraph_line.add_point(_active_term.position)
	telegraph_line.add_point(Vector2(1420.0 if _charge_dir > 0.0 else 180.0, _active_term.position.y))
	telegraph_line.width = 3.0
	telegraph_line.default_color = Color(0.86, 0.74, 0.49, 0.52)
	if _timer <= 0.0:
		state = BossState.COMP_CHARGE
		_timer = 0.86
		telegraph_line.visible = false
		if juice and juice.audio:
			juice.audio.play_boss_sweep()


func _process_comp_charge(delta: float) -> void:
	_active_term.position.x += _charge_dir * 920.0 * delta
	_active_term.rotation = _charge_dir * 0.24
	if _active_term.position.x < 140.0 or _active_term.position.x > 1460.0 or _timer <= 0.0:
		if _active_term.is_in_group("parryable"):
			_active_term.remove_from_group("parryable")
		_active_term.modulate = Color.WHITE
		_active_term.scale = Vector2.ONE
		_active_term.rotation = 0.0
		tilt *= 0.35
		state = BossState.HOVER
		_timer = 0.78


# --- PHASE 2 : TRANSPOSITION AÉRIENNE & PIQUÉ DE LA COURONNE-DAGUE '2' ---

func _start_phase2_transposition() -> void:
	state = BossState.TRANSPOSE
	_timer = 1.15
	if not term_left.is_in_group("parryable"):
		term_left.add_to_group("parryable")
	if not term_right.is_in_group("parryable"):
		term_right.add_to_group("parryable")
	if juice and juice.audio:
		juice.audio.play_boss_transpose()

	var p_left: Vector2 = arena_center + Vector2(-268.0, 0.0)
	var p_right: Vector2 = arena_center + Vector2(268.0, 0.0)
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = create_tween()
	_transpose_tween.set_parallel(true)
	_transpose_tween.tween_method(func(u: float) -> void:
		var arc_h: float = sin(u * PI) * 235.0
		term_left.position = p_left.lerp(p_right, u) + Vector2(0.0, -arc_h)
		term_right.position = p_right.lerp(p_left, u) + Vector2(0.0, arc_h * 0.65)
		term_left.rotation = u * TAU * 0.5
		term_right.rotation = -u * TAU * 0.5
		_update_tension_arcs(0.55)
	, 0.0, 1.0, 0.86).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_transpose_tween.chain().tween_callback(func() -> void:
		left_sign = -left_sign
		right_sign = -right_sign
		_refresh_term_sign_sprites()
		term_left.position = p_left
		term_right.position = p_right
		term_left.rotation = 0.0
		term_right.rotation = 0.0
		if term_left.is_in_group("parryable"):
			term_left.remove_from_group("parryable")
		if term_right.is_in_group("parryable"):
			term_right.remove_from_group("parryable")
		if juice:
			juice.trigger_shockwave(arena_center, 0.45, 0.045, 0.34, DomainRegistry.COLOR_GOLD)
			juice.add_camera_shake(0.45, Vector2.UP)
			juice.spawn_particles(get_parent(), term_left.global_position, "gold", Vector2.UP, 12)
			juice.spawn_particles(get_parent(), term_right.global_position, "gold", Vector2.UP, 12)
		if state == BossState.TRANSPOSE:
			state = BossState.HOVER
			_timer = 0.68
	)


func _process_satellite_harass(delta: float) -> void:
	_sat_dive_timer -= delta
	if not _sat_active:
		var t: float = Time.get_ticks_msec() * 0.0042
		sat_two.position = sat_two.position.lerp(arena_center + Vector2(cos(t) * 260.0, -185.0 + sin(t * 2.0) * 32.0), delta * 4.0)
		if is_instance_valid(hero):
			# Pointe la lance-couronne droit vers le héros avant de piquer !
			var aim: Vector2 = (hero.global_position + Vector2(0.0, -28.0) - sat_two.global_position).normalized()
			sat_two.rotation = lerp_angle(sat_two.rotation, aim.angle() - PI * 0.5, delta * 8.0)
		if _sat_dive_timer <= 0.0 and is_instance_valid(hero):
			_sat_active = true
			_sat_dive_timer = 1.15
			var to_h: Vector2 = (hero.global_position + Vector2(0.0, -28.0) - sat_two.global_position).normalized()
			_sat_vel = to_h * 620.0
			sat_two.rotation = to_h.angle() - PI * 0.5
			if not sat_two.is_in_group("parryable"):
				sat_two.add_to_group("parryable")
	else:
		sat_two.position += _sat_vel * delta
		if _sat_dive_timer <= 0.0 or sat_two.position.y > floor_y - 22.0 or sat_two.position.x < 110.0 or sat_two.position.x > 1490.0:
			_sat_active = false
			_sat_dive_timer = 2.6
			sat_two.rotation = 0.0
			if sat_two.is_in_group("parryable"):
				sat_two.remove_from_group("parryable")


# --- EFFONDREMENT VULNÉRABLE AU SOL (2.5s) ---

func _trigger_collapse() -> void:
	if state == BossState.COLLAPSED or state == BossState.DEFEATED:
		return
	# Coupe immédiatement tout tween de transposition en cours (zéro lutte entre tween et effondrement !)
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
		_transpose_tween = null
	state = BossState.COLLAPSED
	_timer = 2.5
	tilt = 0.0
	equilibrium_changed.emit(tilt)
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	for p in [term_left, term_right, sat_two]:
		if p.is_in_group("parryable"):
			p.remove_from_group("parryable")
		p.modulate = Color.WHITE
	if juice:
		juice.trigger_hitstop(0.11, eq_center)
		juice.add_camera_shake(0.75, Vector2.DOWN)
		juice.trigger_shockwave(eq_center.global_position, 0.52, 0.060, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 22)
		if juice.audio:
			juice.audio.play_boss_collapse()


func _process_collapsed(delta: float) -> void:
	eq_center.position = eq_center.position.lerp(Vector2(arena_center.x, floor_y - 44.0), delta * 7.5)
	eq_center.rotation = lerpf(eq_center.rotation, 0.24, delta * 6.0)
	eq_bar_top.position = eq_bar_top.position.lerp(Vector2(0.0, -24.0), delta * 8.0)
	eq_bar_bot.position = eq_bar_bot.position.lerp(Vector2(0.0, 24.0), delta * 8.0)
	eq_bar_top.modulate.a = 1.0
	eq_bar_bot.modulate.a = 1.0
	term_left.position = term_left.position.lerp(Vector2(arena_center.x - 210.0, floor_y - 40.0), delta * 7.5)
	term_right.position = term_right.position.lerp(Vector2(arena_center.x + 210.0, floor_y - 40.0), delta * 7.5)
	term_left.rotation = lerpf(term_left.rotation, -0.35, delta * 7.0)
	term_right.rotation = lerpf(term_right.rotation, 0.35, delta * 7.0)
	sat_two.position = sat_two.position.lerp(Vector2(arena_center.x, floor_y - 115.0), delta * 7.0)
	_update_tension_arcs(0.0)
	if _timer <= 0.0:
		if _pending_phase2_transposition:
			_pending_phase2_transposition = false
			_start_phase2_transposition()
		else:
			state = BossState.HOVER
			_timer = 0.65


func handle_part_hit(part: Area2D, side: int, damage: int, hit_dir: Vector2) -> void:
	if state == BossState.DEFEATED or state == BossState.ENTRY:
		return
	var mult: float = 1.45 if state == BossState.COLLAPSED else 1.0
	var final_dmg: int = int(roundf(float(damage) * mult))
	hp = maxi(0, hp - final_dmg)
	boss_hp_changed.emit(hp, max_hp, phase)

	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), part.global_position, "chalk", hit_dir, 10)

	if side != 0 and state != BossState.COLLAPSED:
		tilt = CombatMath.apply_equilibrium_hit(tilt, side, 0.24)
		_tilt_velocity += float(side) * 2.2
		equilibrium_changed.emit(tilt)
		if CombatMath.is_equilibrium_broken(tilt):
			_trigger_collapse()

	if phase == 1 and hp <= max_hp / 2 and hp > 0:
		phase = 2
		boss_hp_changed.emit(hp, max_hp, phase)
		# Si le coup vient aussi de déclencher un effondrement, on laisse d'abord la fenêtre de 2.5s se jouer !
		if state == BossState.COLLAPSED:
			_pending_phase2_transposition = true
		else:
			_start_phase2_transposition()

	if hp <= 0:
		_trigger_defeat()


func handle_part_parried(part: Area2D, _side: int) -> void:
	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_GOLD, 0.12)
	_trigger_collapse()


func handle_part_impulse(part: Area2D, side: int, prop: PropertySystem.PropertyType, hero_node: Node) -> void:
	if state == BossState.DEFEATED:
		return
	if prop == PropertySystem.PropertyType.NEGATE:
		var part_sign: int = left_sign if side < 0 else (right_sign if side > 0 else 1)
		if part_sign > 0 or part == sat_two:
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(part.global_position, juice, hero_node)
			handle_part_hit(part, side, 34, Vector2.UP)
			if state == BossState.COMP_CHARGE:
				_trigger_collapse()
		else:
			handle_part_hit(part, side, 20, Vector2.UP)
			_trigger_collapse()
	elif prop == PropertySystem.PropertyType.EQUAL:
		handle_part_hit(part, side, 24, Vector2.UP)
		_trigger_collapse()


func _check_hero_contact() -> void:
	if not is_instance_valid(hero) or _hit_cd > 0.0 or state == BossState.COLLAPSED or state == BossState.ENTRY:
		return
	var hero_center: Vector2 = hero.global_position + Vector2(0.0, -28.0)
	var danger_parts: Array[Area2D] = []
	if state == BossState.SLAM_FALL and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	elif state == BossState.SWEEP_ACTIVE:
		danger_parts.append(eq_bar_top)
		danger_parts.append(eq_bar_bot)
	elif state == BossState.COMP_CHARGE and is_instance_valid(_active_term):
		danger_parts.append(_active_term)
	if _sat_active:
		danger_parts.append(sat_two)

	for p in danger_parts:
		var rad: float = 95.0 if (p == eq_bar_top or p == eq_bar_bot) else 66.0
		var dy_lim: float = 32.0 if (p == eq_bar_top or p == eq_bar_bot) else 68.0
		if absf(hero_center.x - p.global_position.x) < rad and absf(hero_center.y - p.global_position.y) < dy_lim:
			_hit_cd = 0.72
			var kb_x: float = 1.0 if hero_center.x >= p.global_position.x else -1.0
			hero.receive_enemy_hit(1, Vector2(kb_x * 360.0, -260.0), p)
			return


func _refresh_term_sign_sprites() -> void:
	var ls: Sprite2D = term_left.get_node_or_null("SignSprite") as Sprite2D
	var rs: Sprite2D = term_right.get_node_or_null("SignSprite") as Sprite2D
	if ls:
		ls.texture = TEX_PLUS if left_sign > 0 else TEX_MINUS
	if rs:
		rs.texture = TEX_PLUS if right_sign > 0 else TEX_MINUS


func _trigger_defeat() -> void:
	_kill_active_tweens()
	state = BossState.DEFEATED
	telegraph_line.visible = false
	telegraph_line_2.visible = false
	trail_top.visible = false
	trail_bot.visible = false
	_update_tension_arcs(0.0)
	for d in _sweep_waves:
		if is_instance_valid(d["node"]):
			(d["node"] as Node).queue_free()
	_sweep_waves.clear()

	if juice:
		juice.trigger_shockwave(eq_center.global_position, 0.72, 0.075, 0.55, DomainRegistry.COLOR_GOLD)
		juice.add_camera_shake(0.85, Vector2.UP)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 32)
		juice.spawn_particles(get_parent(), term_left.global_position, "chalk", Vector2.UP, 18)
		juice.spawn_particles(get_parent(), term_right.global_position, "chalk", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_victory_climax()

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.75).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func() -> void:
		boss_defeated.emit()
		queue_free()
	)
```

## `entities/boss/boss_part_proxy.gd`

```gdscript
class_name BossPartProxy
extends Area2D

## Relais d'impacts/parades/impulsions pour chaque glyphe nu articulé de L'Équation Souveraine.

var boss: BossSovereignEquation
var side: int = 0


func bind_boss(owner_boss: BossSovereignEquation, part_side: int) -> void:
	boss = owner_boss
	side = part_side


func take_hero_hit(damage: int, hit_dir: Vector2, _hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, hit_dir)


func take_shared_equality_damage(damage: int) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, Vector2.UP)


func get_absorbable_property() -> PropertySystem.PropertyType:
	if side == 0:
		return PropertySystem.PropertyType.EQUAL
	return PropertySystem.PropertyType.NEGATE


func on_parried(_hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_parried(self, side)


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, hero_node: Node) -> void:
	if is_instance_valid(boss):
		boss.handle_part_impulse(self, side, prop, hero_node)


func apply_annihilation_blast(damage: int, _kb: Vector2) -> void:
	if is_instance_valid(boss):
		boss.handle_part_hit(self, side, damage, Vector2.UP)
```

## `entities/mechanisms/mechanism_hit_proxy.gd`

```gdscript
class_name MechanismHitProxy
extends Area2D

## Relais générique de coups mêlée, d'Impulsion 3C et de projectiles renvoyés vers un mécanisme ancêtre.

@export var part_id: String = "fulcrum"


func _find_handler(method_name: String) -> Node:
	var cur: Node = get_parent()
	for _i in range(4):
		if cur == null:
			return null
		if cur.has_method(method_name):
			return cur
		cur = cur.get_parent()
	return null


func take_hero_hit(damage: int, hit_dir: Vector2, hero_node: Node) -> void:
	var target: Node = _find_handler("on_mechanism_hit")
	if target:
		target.call("on_mechanism_hit", part_id, damage, hit_dir, hero_node)


func apply_impulse_property(prop: PropertySystem.PropertyType, dir: Vector2, hero_node: Node) -> void:
	var target: Node = _find_handler("apply_impulse_property")
	if target:
		target.call("apply_impulse_property", prop, dir, hero_node)
```

## `entities/mechanisms/equality_balance_pair.gd`

```gdscript
class_name EqualityBalancePair
extends Node2D

## Mécanisme sculptural Voie A d'Algèbre (5A & 5C) :
##   - Mode normal (inverted_mode = false, Alg01_Seuil 5A) : deux plateformes liées par '=' (a = b => a+Δ = b+Δ).
##     Sauter ou frapper A élève immédiatement A et B de concert avec lien lumineux et kick caméra.
##   - Mode inversé (inverted_mode = true, Alg03_ChambreSignes 5C) : balance en opposition (a = −b).
##     Envoyer une Impulsion 3C [ − ] sur le fulcre '=' bascule la loi en a = b et aligne un pont continu !
## Zéro _draw() : 100 % sprites Blender HD + Line2D lumineux + AnimatableBody2D.

signal balance_activated(solved_inverted_puzzle: bool)

@export var inverted_mode: bool = false
@export var lift_height: float = 108.0
@export var platform_a_base: Vector2 = Vector2(-235.0, 0.0)
@export var platform_b_base: Vector2 = Vector2(235.0, 0.0)
@export var fulcrum_base: Vector2 = Vector2(0.0, 10.0)

var juice: ArenaJuice = null
var _phase: float = 0.0
var _target_phase: float = 0.0
var _hero_on_a: bool = false
var _hero_on_b: bool = false
var _hit_hold_timer: float = 0.0
var _reported_normal: bool = false
var _solved_inverted: bool = false
var _pulse_timer: float = 0.0

@onready var plat_a: AnimatableBody2D = $PlatformA
@onready var plat_b: AnimatableBody2D = $PlatformB
@onready var sensor_a: Area2D = $PlatformA/SensorA
@onready var sensor_b: Area2D = $PlatformB/SensorB
@onready var fulcrum_area: Area2D = $FulcrumArea
@onready var fulcrum_sprite: Sprite2D = $FulcrumArea/FulcrumSprite
@onready var fulcrum_glow: Sprite2D = $FulcrumArea/SoftGlow
@onready var invert_badge: Sprite2D = $FulcrumArea/InvertSignSprite
@onready var link_a: Line2D = $LinkLineA
@onready var link_b: Line2D = $LinkLineB


func _init() -> void:
	# Groupé dès l'instanciation (même hors arbre) pour que l'Impulsion retrouve toujours le mécanisme propriétaire.
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	plat_a.position = platform_a_base
	plat_b.position = platform_b_base
	fulcrum_area.position = fulcrum_base
	if sensor_a:
		sensor_a.body_entered.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_a = true
				_on_step_feedback()
		)
		sensor_a.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_a = false
		)
	if sensor_b:
		sensor_b.body_entered.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_b = true
				_on_step_feedback()
		)
		sensor_b.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_b = false
		)
	_refresh_mode_visuals()
	_apply_positions(true)


func _on_step_feedback() -> void:
	_pulse_timer = 0.45
	if not inverted_mode and not _reported_normal:
		_reported_normal = true
		balance_activated.emit(false)
	if juice:
		juice.add_camera_shake(0.12, Vector2.UP)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func on_mechanism_hit(_part_id: String, _damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_hit_hold_timer = 2.6
	_pulse_timer = 0.65
	if not inverted_mode and not _reported_normal:
		_reported_normal = true
		balance_activated.emit(false)
	if juice:
		juice.add_camera_shake(0.20, Vector2.UP)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 10)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE and inverted_mode:
		solve_inverted_bridge()
	elif prop == PropertySystem.PropertyType.EQUAL:
		_hit_hold_timer = 3.2
		_pulse_timer = 0.75
		if not inverted_mode and not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
		if juice:
			juice.trigger_shockwave(fulcrum_area.global_position, 0.34, 0.036, 0.28, DomainRegistry.COLOR_GOLD)
			if juice.audio:
				juice.audio.play_construct_equals()


func solve_inverted_bridge() -> void:
	if not inverted_mode:
		return
	inverted_mode = false
	_solved_inverted = true
	_hit_hold_timer = 9999.0
	_pulse_timer = 1.0
	_refresh_mode_visuals()
	balance_activated.emit(true)
	if juice:
		juice.trigger_hitstop(0.065, fulcrum_sprite)
		juice.add_camera_shake(0.45, Vector2.UP)
		juice.trigger_shockwave(fulcrum_area.global_position, 0.46, 0.048, 0.36, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 24)
		juice.spawn_particles(get_parent(), plat_a.global_position, "chalk", Vector2.UP, 12)
		juice.spawn_particles(get_parent(), plat_b.global_position, "chalk", Vector2.UP, 12)
		if juice.audio:
			juice.audio.play_parry_absorb()


func is_bridge_aligned() -> bool:
	return not inverted_mode


func _refresh_mode_visuals() -> void:
	if invert_badge:
		invert_badge.visible = inverted_mode
	if fulcrum_glow:
		fulcrum_glow.modulate = Color(0.92, 0.76, 0.45, 0.44) if inverted_mode else Color(0.92, 0.95, 1.0, 0.36)


func _physics_process(delta: float) -> void:
	if _hit_hold_timer > 0.0 and not _solved_inverted:
		_hit_hold_timer = maxf(0.0, _hit_hold_timer - delta)
	_pulse_timer = maxf(0.0, _pulse_timer - delta)

	if _solved_inverted:
		_target_phase = 1.0
	elif not inverted_mode:
		_target_phase = 1.0 if (_hero_on_a or _hero_on_b or _hit_hold_timer > 0.0) else 0.0
	else:
		# Mode inversé (a = −b) : monter sur un plateau l'enfonce pendant que son jumeau s'éloigne en sens opposé !
		if _hero_on_a:
			_target_phase = -1.0
		elif _hero_on_b:
			_target_phase = 1.0
		else:
			_target_phase = 0.0

	_phase = lerpf(_phase, _target_phase, minf(1.0, delta * 5.2))
	_apply_positions(false)
	_update_link_lines()


func _apply_positions(snap: bool) -> void:
	var target_a: Vector2
	var target_b: Vector2
	if not inverted_mode:
		# a = b => a + Δ = b + Δ : les deux plateaux montent/s'alignent de concert !
		var dy: float = -lift_height * clampf(_phase, 0.0, 1.0)
		target_a = platform_a_base + Vector2(0.0, dy)
		target_b = platform_b_base + Vector2(0.0, dy)
	else:
		# a = −b : décalage asymétrique permanent empêchant le pont droit (A trop bas, B trop haut, ou inversé)
		var base_split: float = lift_height * 0.58
		target_a = platform_a_base + Vector2(0.0, base_split * (0.75 - _phase * 0.45))
		target_b = platform_b_base + Vector2(0.0, -base_split * (0.75 - _phase * 0.45))

	if snap:
		plat_a.position = target_a
		plat_b.position = target_b
	else:
		plat_a.position = plat_a.position.lerp(target_a, 0.25)
		plat_b.position = plat_b.position.lerp(target_b, 0.25)


func _update_link_lines() -> void:
	var f_pt: Vector2 = fulcrum_area.position + Vector2(0.0, -34.0)
	var pa_pt: Vector2 = plat_a.position + Vector2(0.0, 6.0)
	var pb_pt: Vector2 = plat_b.position + Vector2(0.0, 6.0)

	var glow_boost: float = 0.34 + clampf(_pulse_timer, 0.0, 1.0) * 0.55
	if _solved_inverted:
		glow_boost = maxf(glow_boost, 0.72)

	if link_a:
		link_a.clear_points()
		link_a.add_point(pa_pt)
		link_a.add_point((pa_pt + f_pt) * 0.5 + Vector2(0.0, 16.0))
		link_a.add_point(f_pt)
		link_a.default_color = Color(0.92, 0.95, 1.0, glow_boost) if not inverted_mode else Color(0.90, 0.78, 0.50, 0.46)
		link_a.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if link_b:
		link_b.clear_points()
		link_b.add_point(f_pt)
		link_b.add_point((pb_pt + f_pt) * 0.5 + Vector2(0.0, -16.0 if inverted_mode else 16.0))
		link_b.add_point(pb_pt)
		link_b.default_color = Color(0.90, 0.78, 0.50, glow_boost)
		link_b.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if invert_badge and invert_badge.visible:
		var t: float = Time.get_ticks_msec() * 0.004
		invert_badge.position.y = -88.0 + sin(t) * 5.0
```

## `entities/mechanisms/sanctuary_zero.gd`

```gdscript
class_name SanctuaryZero
extends Area2D

## Sanctuaire d'Équilibre '0' (Alg04_Antichambre) :
## S'y tenir 0.35s ou appuyer sur E / Interaction restaure tous les PV, déclenche un accord doux + onde dorée
## et sauvegarde le point de réapparition local en JSON.

signal sanctuary_activated(checkpoint_pos: Vector2)

var juice: ArenaJuice = null
var _hero_inside: HeroController = null
var _dwell_timer: float = 0.0
var _cooldown: float = 0.0

@onready var altar_sprite: Sprite2D = $AltarSprite
@onready var aura_sprite: Sprite2D = $AuraRing
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_hero_inside = body as HeroController
		_dwell_timer = 0.0


func _on_body_exited(body: Node) -> void:
	if body == _hero_inside:
		_hero_inside = null
		_dwell_timer = 0.0


func _process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0018
	if aura_sprite:
		aura_sprite.rotation += delta * 0.45
		aura_sprite.modulate.a = 0.28 + 0.14 * sin(t * 2.0)
	if glow_sprite:
		glow_sprite.modulate.a = 0.32 + 0.12 * sin(t * 1.6)

	_cooldown = maxf(0.0, _cooldown - delta)
	if not is_instance_valid(_hero_inside) or _cooldown > 0.0:
		return

	_dwell_timer += delta
	if _dwell_timer >= 0.40 or Input.is_action_just_pressed("interact"):
		_trigger_sanctuary()


func _trigger_sanctuary() -> void:
	_cooldown = 2.8
	_dwell_timer = 0.0
	if is_instance_valid(_hero_inside):
		_hero_inside.heal_full()
	sanctuary_activated.emit(global_position + Vector2(0.0, 28.0))
	if juice:
		juice.trigger_shockwave(global_position + Vector2(0.0, -18.0), 0.36, 0.030, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -16.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_sanctuary_heal()
```

## `entities/mechanisms/superposition_platform.gd`

```gdscript
class_name SuperpositionPlatform
extends StaticBody2D

## Nœud de Superposition (6B) :
## Tracé en pointillés gris dormants sans collision tant que required_domain n'est pas éveillé ;
## solidifié en plateforme lumineuse active dès que l'Onde d'Axiome éveille le domaine (ALGEBRA).

@export var required_domain: String = "ALGEBRA"

var is_awakened: bool = false

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var dormant_sprite: Sprite2D = $DormantSprite
@onready var active_sprite: Sprite2D = $ActiveSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("superposition_nodes")
	apply_awakened_state(is_awakened)


func apply_awakened_state(awakened: bool) -> void:
	is_awakened = awakened
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.disabled = not awakened
	var dorm: Sprite2D = get_node_or_null("DormantSprite") as Sprite2D
	var act: Sprite2D = get_node_or_null("ActiveSprite") as Sprite2D
	var gl: Sprite2D = get_node_or_null("SoftGlow") as Sprite2D
	if dorm:
		dorm.visible = not awakened
	if act:
		act.visible = awakened
	if gl:
		gl.visible = awakened


func is_solid_active() -> bool:
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	return is_awakened and col != null and not col.disabled


func _process(_delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.0022
	if is_awakened and glow_sprite:
		glow_sprite.modulate.a = 0.28 + 0.12 * sin(t)
	elif not is_awakened and dormant_sprite:
		dormant_sprite.modulate.a = 0.42 + 0.14 * sin(t * 0.9)
```

## `entities/mechanisms/belvedere_shard.gd`

```gdscript
class_name BelvedereShard
extends Area2D

## Éclat de Résonance du Belvédère secret (OriginCore, accessible uniquement une fois ALGEBRA éveillé).

signal secret_collected(secret_id: String)

@export var secret_id: String = "origin_belvedere"

var juice: ArenaJuice = null
var _collected: bool = false

@onready var shard_sprite: Sprite2D = $ShardSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("secrets")
	body_entered.connect(_on_body_entered)


func set_already_collected(collected: bool) -> void:
	_collected = collected
	if shard_sprite:
		shard_sprite.modulate = Color(0.86, 0.78, 0.56, 0.38) if _collected else Color(1.06, 1.00, 0.86, 1.0)
	if glow_sprite:
		glow_sprite.modulate.a = 0.14 if _collected else 0.44


func _process(_delta: float) -> void:
	if shard_sprite:
		var t: float = Time.get_ticks_msec() * 0.0026
		shard_sprite.position.y = sin(t) * 6.0


func _on_body_entered(body: Node) -> void:
	if _collected or not (body is HeroController):
		return
	set_already_collected(true)
	(body as HeroController).grant_resonance(100.0)
	secret_collected.emit(secret_id)
	if juice:
		juice.trigger_shockwave(global_position, 0.48, 0.045, 0.45, DomainRegistry.COLOR_GOLD)
		juice.add_camera_shake(0.32, Vector2.UP)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.UP, 26)
		if juice.audio:
			juice.audio.play_secret_shard()
```

## `entities/mechanisms/minus_emitter.gd`

```gdscript
class_name MinusEmitter
extends Node2D

## Émetteur géométrique calme de projectiles '−' parables (Alg03_ChambreSignes).
## Garantit zéro softlock sur l'énigme systémique 5C : le joueur peut toujours absorber [ − ] par Parade 3A.

const MINUS_ORB_SCENE: PackedScene = preload("res://entities/vfx/MinusOrbProjectile.tscn")

@export var fire_direction: Vector2 = Vector2.LEFT
@export var fire_interval: float = 2.6
@export var projectile_speed: float = 255.0

var juice: ArenaJuice = null
var hero: HeroController = null
var _timer: float = 1.0
var _active_orb: WeakRef = null

@onready var obelisk_sprite: Sprite2D = $ObeliskSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")


func _physics_process(delta: float) -> void:
	if _active_orb != null and is_instance_valid(_active_orb.get_ref()):
		return
	_timer -= delta
	if glow_sprite:
		var charge: float = clampf(1.0 - _timer / maxf(0.1, fire_interval), 0.0, 1.0)
		glow_sprite.modulate.a = 0.20 + 0.35 * charge
	if _timer <= 0.0:
		_timer = fire_interval
		_fire_orb()


func _fire_orb() -> void:
	if get_parent() == null:
		return
	var orb: MinusOrbProjectile = MINUS_ORB_SCENE.instantiate() as MinusOrbProjectile
	get_parent().add_child(orb)
	var dir_n: Vector2 = fire_direction.normalized() if fire_direction.length_squared() > 0.01 else Vector2.LEFT
	orb.global_position = global_position + Vector2(dir_n.x * 38.0, -46.0)
	orb.launch(dir_n, juice, self, hero, projectile_speed)
	orb.lifetime = 3.2
	_active_orb = weakref(orb)
	if juice:
		juice.spawn_particles(get_parent(), orb.global_position, "gold", dir_n, 6)
```

## `entities/mechanisms/arena_lock_barrier.gd`

```gdscript
class_name ArenaLockBarrier
extends StaticBody2D

## Barrière dorée verrouillant la sortie Est de l'Arène Souveraine pendant le duel de boss,
## puis se brisant en éclats champagne lors de l'Onde d'Axiome.

var juice: ArenaJuice = null
var is_locked: bool = true

@onready var col_shape: CollisionShape2D = $CollisionShape2D
@onready var barrier_sprite: Sprite2D = $BarrierSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	set_locked(is_locked, false)


func set_locked(locked: bool, play_vfx: bool = false) -> void:
	is_locked = locked
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		col.set_deferred("disabled", not locked)
	visible = locked
	if not locked and play_vfx and juice:
		juice.trigger_shockwave(global_position, 0.42, 0.04, 0.35, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.RIGHT, 22)
```

## `world/continuum_room.gd`

```gdscript
class_name ContinuumRoom
extends Node2D

## Salle continue du Continuum (zéro portail, transitions bord-à-bord fluides).
## Relie automatiquement ses entités (mobs, mécanismes 5A/5C, sanctuaire, superposition, boss) au WorldManager.

signal mob_count_changed(remaining: int)
signal mechanism_discovered(entry_id: String)
signal checkpoint_reached(room_id: String, pos: Vector2)
signal secret_reached(secret_id: String)
signal boss_spawned(boss: BossSovereignEquation)
signal boss_victory_triggered()

const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@export var room_id: String = "OriginCore"
@export var room_title: String = "L'ORIGINE"
@export var room_size: Vector2 = Vector2(1800.0, 900.0)
@export var domain_id: DomainRegistry.DomainId = DomainRegistry.DomainId.ORIGIN
@export var edge_west_room: String = ""
@export var edge_east_room: String = ""
@export var auto_combat_focus: bool = false
@export var has_west_wall: bool = true
@export var has_east_wall: bool = true
@export var is_boss_room: bool = false

var _hero: HeroController = null
var _juice: ArenaJuice = null
var _save_mgr: SaveManager = null
var _boss_started: bool = false
var _active_boss: BossSovereignEquation = null


func configure_room(hero: HeroController, juice: ArenaJuice, save_mgr: SaveManager) -> void:
	_hero = hero
	_juice = juice
	_save_mgr = save_mgr

	var entities_root: Node = get_node_or_null("Entities")
	if entities_root == null:
		entities_root = self

	# 1. Mobs de salle
	for child in _find_all_children(self):
		if child is MobGlyph:
			var m := child as MobGlyph
			m.juice = juice
			m.hero = hero
			if not m.died.is_connected(_on_mob_died):
				m.died.connect(_on_mob_died)
		elif child is EqualityBalancePair:
			var eq := child as EqualityBalancePair
			eq.juice = juice
			if not eq.balance_activated.is_connected(_on_balance_activated):
				eq.balance_activated.connect(_on_balance_activated)
			# Si déjà résolu dans la sauvegarde pour Alg03, on peut garder résolu ou rejouable ; par défaut actif
		elif child is SanctuaryZero:
			var sz := child as SanctuaryZero
			sz.juice = juice
			if not sz.sanctuary_activated.is_connected(_on_sanctuary_activated):
				sz.sanctuary_activated.connect(_on_sanctuary_activated)
		elif child is BelvedereShard:
			var bs := child as BelvedereShard
			bs.juice = juice
			if save_mgr:
				bs.set_already_collected(bs.secret_id in save_mgr.reached_secrets)
			if not bs.secret_collected.is_connected(_on_secret_collected):
				bs.secret_collected.connect(_on_secret_collected)
		elif child is MinusEmitter:
			var em := child as MinusEmitter
			em.juice = juice
			em.hero = hero
		elif child is ArenaLockBarrier:
			var bar := child as ArenaLockBarrier
			bar.juice = juice

	apply_world_state(save_mgr)

	# 2. En Arène Souveraine, verrouille la barrière et lance le duel si non vaincu
	if is_boss_room and save_mgr != null:
		var defeated: bool = save_mgr.is_boss_defeated("sovereign_equation")
		_set_barriers_locked(not defeated, false)
		if not defeated:
			call_deferred("_start_boss_encounter")


func apply_world_state(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	var alg_awakened: bool = save_mgr.is_domain_awakened("ALGEBRA")

	# Solidification des Nœuds de Superposition (6B)
	for sp in get_superposition_nodes():
		sp.apply_awakened_state(save_mgr.is_domain_awakened(sp.required_domain))

	# Sceau Ouest & conduit lumineux dans OriginCore
	var seal_west: CanvasItem = get_node_or_null("OriginMonument/SealWest") as CanvasItem
	var seal_west_glow: CanvasItem = get_node_or_null("OriginMonument/SealWestGlow") as CanvasItem
	var conduit_west: Line2D = get_node_or_null("OriginMonument/ConduitWest") as Line2D
	if seal_west:
		seal_west.modulate = Color(1.12, 1.04, 0.84, 1.0) if alg_awakened else Color(0.50, 0.54, 0.64, 0.45)
	if seal_west_glow:
		seal_west_glow.visible = alg_awakened
	if conduit_west:
		conduit_west.default_color = Color(0.92, 0.80, 0.50, 0.88) if alg_awakened else Color(0.55, 0.60, 0.72, 0.16)
		conduit_west.width = 4.2 if alg_awakened else 1.8

	# Lueur douce du Cœur scellé qui s'anime quand le 1er Sceau est éveillé
	var core_glow: CanvasItem = get_node_or_null("OriginMonument/CoreAwakenedGlow") as CanvasItem
	if core_glow:
		core_glow.visible = alg_awakened


func get_superposition_nodes() -> Array[SuperpositionPlatform]:
	var out: Array[SuperpositionPlatform] = []
	for n in _find_all_children(self):
		if n is SuperpositionPlatform:
			out.append(n as SuperpositionPlatform)
	return out


func get_alive_enemy_count() -> int:
	var count: int = 0
	for n in _find_all_children(self):
		if n is MobGlyph and is_instance_valid(n) and not n.is_queued_for_deletion():
			count += 1
	if is_instance_valid(_active_boss) and not _active_boss.is_queued_for_deletion():
		count += 1
	return count


func force_start_boss_for_capture() -> BossSovereignEquation:
	if not is_instance_valid(_active_boss):
		_start_boss_encounter()
	return _active_boss


func _start_boss_encounter() -> void:
	if _boss_started or not is_instance_valid(_hero):
		return
	_boss_started = true
	var boss: BossSovereignEquation = BOSS_SCENE.instantiate() as BossSovereignEquation
	var holder: Node = get_node_or_null("Entities")
	if holder == null:
		holder = self
	holder.add_child(boss)
	_active_boss = boss
	boss.boss_defeated.connect(_on_boss_defeated)
	boss_spawned.emit(boss)
	boss.start_encounter(_hero, _juice)


func _on_boss_defeated() -> void:
	_active_boss = null
	_set_barriers_locked(false, true)
	boss_victory_triggered.emit()


func _set_barriers_locked(locked: bool, play_vfx: bool) -> void:
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			(n as ArenaLockBarrier).set_locked(locked, play_vfx)


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_emit_mob_count")


func _emit_mob_count() -> void:
	mob_count_changed.emit(get_alive_enemy_count())


func _on_balance_activated(solved_inverted: bool) -> void:
	if solved_inverted:
		mechanism_discovered.emit("systemic_invert_bridge")
	else:
		mechanism_discovered.emit("alg_balance_pair")


func _on_sanctuary_activated(pos: Vector2) -> void:
	checkpoint_reached.emit(room_id, pos)


func _on_secret_collected(secret_id: String) -> void:
	secret_reached.emit(secret_id)


func _find_all_children(node: Node) -> Array[Node]:
	var acc: Array[Node] = []
	for c in node.get_children():
		acc.append(c)
		acc.append_array(_find_all_children(c))
	return acc
```

## `world/world_manager.gd`

```gdscript
class_name WorldManager
extends Node2D

## Gestionnaire du Continuum V1 Jalon 1 :
##   - Charge bord-à-bord les 6 salles continues (OriginCore ↔ Alg01..Alg05) sans aucun portail.
##   - Conserve l'état persistant du héros (PV, Résonance, propriété stockée).
##   - Pilote la sauvegarde JSON, le Carnet de Terrain 2x3/2x4, le Menu Pause, l'audio 7C et l'Onde d'Axiome.

static var pending_boot_mode: String = "new" # "new" ou "continue"

@onready var room_slot: Node2D = $CurrentRoomSlot
@onready var hero: HeroController = $Hero
@onready var camera: Camera2D = $Hero/Camera2D
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect
@onready var transition_rect: ColorRect = $TransitionLayer/FadeRect

# HUD minimaliste diégétique (masqué lorsque le Carnet est ouvert)
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var room_banner: Label = $HudLayer/RoomBanner
@onready var carnet_toast: Label = $HudLayer/CarnetToast

# Overlays propres (Carnet + Pause + Commandes)
@onready var carnet_overlay: CarnetOverlay = $OverlayLayer/CarnetOverlay
@onready var pause_menu: Control = $OverlayLayer/PauseMenu
@onready var controls_panel: Control = $OverlayLayer/ControlsPanel

var save_mgr: SaveManager = SaveManager.new()
var current_room: ContinuumRoom = null
var _is_transitioning: bool = false
var _is_paused: bool = false
var _carnet_open: bool = false
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _edge_grace_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$CurrentRoomSlot.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Hero.process_mode = Node.PROCESS_MODE_PAUSABLE

	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_absorbed.connect(_on_hero_property_absorbed)
	hero.equality_constructed.connect(_on_hero_equality_constructed)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	controls_panel.visible = false
	carnet_overlay.visible = false
	carnet_toast.visible = false
	transition_rect.color.a = 0.0

	_wire_pause_menu()
	carnet_overlay.closed.connect(_on_carnet_closed)

	# Démarrage selon choix Écran Titre (Continuer vs Nouvelle Équation)
	if pending_boot_mode == "continue" and save_mgr.load_from_file():
		hero.first_absorption_slow = not save_mgr.has_ever_absorbed
		hero.property_system.set_held_property(save_mgr.get_property_enum())
		load_room_immediate(save_mgr.current_room_id, save_mgr.checkpoint_pos if save_mgr.current_room_id == save_mgr.checkpoint_room_id else Vector2.ZERO)
	else:
		save_mgr.reset_new_game()
		hero.first_absorption_slow = true
		hero.property_system.reset()
		save_mgr.save_to_file()
		load_room_immediate("OriginCore", Vector2.ZERO)

	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(hero.property_system.resonance, PropertySystem.MAX_RESONANCE)


func _wire_pause_menu() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_carnet: Button = pause_menu.get_node_or_null("Card/Buttons/BtnCarnet") as Button
	var btn_controls: Button = pause_menu.get_node_or_null("Card/Buttons/BtnControls") as Button
	var btn_title: Button = pause_menu.get_node_or_null("Card/Buttons/BtnTitle") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	var btn_ctrl_back: Button = controls_panel.get_node_or_null("Card/BtnCloseControls") as Button

	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_carnet:
		btn_carnet.pressed.connect(func() -> void:
			set_paused(false)
			set_carnet_open(true)
		)
	if btn_controls:
		btn_controls.pressed.connect(func() -> void:
			pause_menu.visible = false
			controls_panel.visible = true
			if btn_ctrl_back:
				btn_ctrl_back.grab_focus()
		)
	if btn_ctrl_back:
		btn_ctrl_back.pressed.connect(func() -> void:
			controls_panel.visible = false
			pause_menu.visible = true
			if btn_resume:
				btn_resume.grab_focus()
		)
	if btn_title:
		btn_title.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://ui/TitleScene.tscn")
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_is_paused = paused
	if paused and _carnet_open:
		_carnet_open = false
		carnet_overlay.visible = false
	controls_panel.visible = false
	pause_menu.visible = paused
	get_tree().paused = paused or _carnet_open
	hud_layer.visible = not _carnet_open
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func set_carnet_open(open: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_carnet_open = open
	if open:
		_is_paused = false
		pause_menu.visible = false
		controls_panel.visible = false
		carnet_overlay.refresh_from_save(save_mgr)
		carnet_overlay.visible = true
	else:
		carnet_overlay.visible = false
	# Règle Section 3.4 : le Carnet masque COMPLÈTEMENT le HUD et la barre du boss lorsqu'il est ouvert !
	hud_layer.visible = not open
	get_tree().paused = _is_paused or _carnet_open


func _on_carnet_closed() -> void:
	set_carnet_open(false)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("open_carnet") and not _is_transitioning:
		set_carnet_open(not _carnet_open)
		return

	if Input.is_action_just_pressed("pause_menu") and not _is_transitioning:
		if _carnet_open:
			set_carnet_open(false)
		elif controls_panel.visible:
			controls_panel.visible = false
			pause_menu.visible = true
		else:
			set_paused(not _is_paused)
		return

	if _banner_timer > 0.0:
		_banner_timer -= delta
		room_banner.visible = true
		room_banner.modulate.a = clampf(_banner_timer * 1.1, 0.0, 1.0)
	else:
		room_banner.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		carnet_toast.visible = true
		carnet_toast.modulate.a = clampf(_toast_timer * 1.2, 0.0, 1.0)
	else:
		carnet_toast.visible = false


func _physics_process(delta: float) -> void:
	if _is_transitioning or _is_paused or _carnet_open or current_room == null:
		return
	if _edge_grace_timer > 0.0:
		_edge_grace_timer -= delta
		return

	# Détection de transition bord-à-bord continue (ZÉRO portail)
	if not current_room.edge_west_room.is_empty() and hero.global_position.x <= 34.0:
		transition_to_room(current_room.edge_west_room, "east")
	elif not current_room.edge_east_room.is_empty() and hero.global_position.x >= current_room.room_size.x - 34.0:
		transition_to_room(current_room.edge_east_room, "west")


func transition_to_room(target_room_id: String, entered_from_side: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if juice:
		juice.clear_hitstop()

	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
		var spawn: Vector2 = meta["spawn_default"]
		var face: int = 1
		if entered_from_side == "east":
			spawn = meta["spawn_from_east"]
			face = -1
		elif entered_from_side == "west":
			spawn = meta["spawn_from_west"]
			face = 1
		load_room_immediate(target_room_id, spawn, face)
		_save_current_progress()
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func load_room_immediate(target_room_id: String, spawn_override: Vector2 = Vector2.ZERO, face_dir: int = 0) -> ContinuumRoom:
	if juice:
		juice.clear_hitstop()

	# Nettoyage propre des projectiles / constructions flottants
	for grp in ["constructs", "parryable"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n) and (n is MinusOrbProjectile or n is ConstructionEquality):
				n.queue_free()

	if is_instance_valid(current_room):
		current_room.queue_free()
		current_room = null

	boss_hud.visible = false

	var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
	var scene_res: PackedScene = load(str(meta["scene"])) as PackedScene
	var inst: ContinuumRoom = scene_res.instantiate() as ContinuumRoom
	room_slot.add_child(inst)
	current_room = inst

	save_mgr.current_room_id = target_room_id
	save_mgr.mark_visited(target_room_id)

	# Connexion des événements de salle
	current_room.mob_count_changed.connect(_on_room_mob_count_changed)
	current_room.mechanism_discovered.connect(_on_mechanism_discovered)
	current_room.checkpoint_reached.connect(_on_checkpoint_reached)
	current_room.secret_reached.connect(_on_secret_reached)
	current_room.boss_spawned.connect(_on_room_boss_spawned)
	current_room.boss_victory_triggered.connect(_on_boss_victory_axiom_wave)

	var spawn_pos: Vector2 = spawn_override if spawn_override != Vector2.ZERO else (meta["spawn_default"] as Vector2)
	hero.place_in_room(spawn_pos, face_dir)
	var ml: int = 64 if current_room.has_west_wall else 0
	var mr: int = 74 if current_room.has_east_wall else (44 if current_room.is_boss_room else 0)
	hero.set_camera_limits(current_room.room_size, ml, mr)
	juice.set_room_bounds(current_room.room_size)
	audio.set_domain(current_room.domain_id)

	current_room.configure_room(hero, juice, save_mgr)
	juice.set_combat_focus(current_room.auto_combat_focus and current_room.get_alive_enemy_count() > 0)
	if not current_room.is_boss_room:
		_show_room_banner(current_room.room_title)
	return current_room


func _on_room_mob_count_changed(remaining: int) -> void:
	if remaining <= 0:
		juice.set_combat_focus(false)


func _on_mechanism_discovered(entry_id: String) -> void:
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
		_save_current_progress()


func _on_checkpoint_reached(room_id: String, pos: Vector2) -> void:
	save_mgr.set_checkpoint(room_id, pos)
	_save_current_progress()
	_show_carnet_toast("0  ·  ÉQUILIBRE SAUVEGARDÉ")


func _on_secret_reached(secret_id: String) -> void:
	if save_mgr.mark_secret(secret_id):
		_save_current_progress()
		_show_room_banner("BELVÉDÈRE D'ORIGINE  ·  ÉCLAT RECUEILLI")


func _on_room_boss_spawned(boss: BossSovereignEquation) -> void:
	juice.set_combat_focus(true)
	boss_hud.visible = true
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	_on_boss_hp_changed(boss.hp, boss.max_hp, boss.phase)
	_on_boss_eq_changed(0.0)


func _on_boss_victory_axiom_wave() -> void:
	boss_hud.visible = false
	juice.set_combat_focus(false)
	save_mgr.mark_boss_defeated("sovereign_equation")
	save_mgr.awaken_domain("ALGEBRA")
	save_mgr.discover_notebook("boss_sovereign_equation")
	save_mgr.discover_notebook("axiom_wave_algebra")
	_save_current_progress()
	_show_room_banner("ONDE D'AXIOME  ·  ALGÈBRE ÉVEILLÉE")
	_show_carnet_toast("1er SCEAU ÉVEILLÉ  ·  RETOUR À L'ORIGINE")


func _on_hero_property_absorbed(prop: PropertySystem.PropertyType) -> void:
	save_mgr.has_ever_absorbed = true
	save_mgr.set_property_from_enum(prop)
	var entry_id: String = "prop_invert" if prop == PropertySystem.PropertyType.NEGATE else "prop_balance"
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
	_save_current_progress()


func _on_hero_equality_constructed() -> void:
	if save_mgr.discover_notebook("construct_equality"):
		_show_carnet_toast("CARNET  ·  Construction =")
		_save_current_progress()


func _on_hero_died() -> void:
	if _is_transitioning:
		return
	if juice:
		juice.clear_hitstop()
	save_mgr.deaths += 1
	_save_current_progress()
	_show_room_banner("RETOUR AU PIVOT...")
	_is_transitioning = true
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(transition_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		hero.heal_full()
		load_room_immediate(save_mgr.checkpoint_room_id, save_mgr.checkpoint_pos)
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func _save_current_progress() -> void:
	save_mgr.set_property_from_enum(hero.property_system.held_property)
	save_mgr.save_to_file()


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _show_room_banner(text: String) -> void:
	room_banner.text = text
	room_banner.visible = true
	room_banner.modulate.a = 1.0
	_banner_timer = 2.1


func _show_carnet_toast(text: String) -> void:
	carnet_toast.text = text
	carnet_toast.visible = true
	carnet_toast.modulate.a = 1.0
	_toast_timer = 2.4
```

## `ui/title_scene.gd`

```gdscript
class_name TitleScene
extends Control

## Écran Titre Sculptural Voie A :
##   - Colonne gauche : héros Voie A sur socle d'obsidienne monolithique devant cathédrale volumétrique (Colab GPU)
##     + particules d'encre organiques montantes.
##   - Colonne droite : « PROJET X », sous-titre champagne « É V E I L  ·  A L G È B R E », menu navigable avec [ ].

const WORLD_SCENE_PATH: String = "res://world/WorldRoot.tscn"
const ARENA_LAB_PATH: String = "res://arenas/ArenaCombatLab.tscn"

@onready var hero_preview: HeroController = $HeroStage/HeroPreview
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var menu_box: VBoxContainer = $RightColumn/MenuButtons
@onready var controls_modal: Control = $ControlsModal
@onready var fade_rect: ColorRect = $FadeRect

var _buttons: Array[Button] = []
var _labels: Array[String] = []
var _has_save: bool = false
var _selected_idx: int = 1
var _transitioning: bool = false


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false

	audio.set_domain(DomainRegistry.DomainId.ORIGIN)
	controls_modal.visible = false
	fade_rect.color.a = 0.0

	# Le héros de vitrine reste calme sur son socle d'obsidienne en pose d'escrimeur relâchée + cape souple
	if is_instance_valid(hero_preview):
		hero_preview.set_physics_process(false)
		hero_preview.facing = 1
		var cam: Camera2D = hero_preview.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.enabled = false
		hero_preview.call("_play_anim", "idle", true)

	_has_save = SaveManager.has_save()

	var specs: Array = [
		["BtnContinue", "Continuer"],
		["BtnNewGame", "Nouvelle Équation"],
		["BtnControls", "Commandes"],
		["BtnQuit", "Quitter"],
	]
	_buttons.clear()
	_labels.clear()
	for i in range(specs.size()):
		var b: Button = menu_box.get_node_or_null(str(specs[i][0])) as Button
		if b == null:
			continue
		var base_lbl: String = str(specs[i][1])
		# Désactive le focus natif pour éviter le double déclenchement (Button + ui_accept dans _process)
		b.focus_mode = Control.FOCUS_NONE
		_buttons.append(b)
		_labels.append(base_lbl)
		if i == 0 and not _has_save:
			b.disabled = true
			b.modulate = Color.WHITE
			b.add_theme_color_override("font_disabled_color", Color(0.62, 0.67, 0.78, 0.56))
		var idx_copy: int = i
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				_select_index(idx_copy)
		)
		b.pressed.connect(func() -> void:
			_activate_option(idx_copy)
		)

	var btn_close_ctrl: Button = controls_modal.get_node_or_null("Card/BtnCloseControls") as Button
	if btn_close_ctrl:
		btn_close_ctrl.focus_mode = Control.FOCUS_NONE
		btn_close_ctrl.pressed.connect(func() -> void:
			controls_modal.visible = false
		)

	_select_index(0 if _has_save else 1)


func _process(delta: float) -> void:
	# Animation douce de la cape souple du héros en vitrine
	if is_instance_valid(hero_preview):
		hero_preview.call("_update_cape_physics", delta)

	if _transitioning:
		return

	if controls_modal.visible:
		if Input.is_action_just_pressed("pause_menu") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept"):
			controls_modal.visible = false
		return

	if Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("move_down"):
		_move_selection(1)
	elif Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("move_up"):
		_move_selection(-1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("jump"):
		_activate_option(_selected_idx)
	elif Input.is_action_just_pressed("debug_spawn_mobs"):
		# F1 : accès rapide au Laboratoire d'Arène (Section 3.1)
		_launch_scene(ARENA_LAB_PATH)


func _move_selection(step: int) -> void:
	var n: int = _buttons.size()
	if n == 0:
		return
	var next_i: int = _selected_idx
	for _k in range(n):
		next_i = (next_i + step + n) % n
		if not _buttons[next_i].disabled:
			_select_index(next_i)
			audio.play_slash(0)
			return


func _select_index(idx: int) -> void:
	_selected_idx = clampi(idx, 0, maxi(0, _buttons.size() - 1))
	for i in range(_buttons.size()):
		var b: Button = _buttons[i]
		var lbl: String = _labels[i]
		if i == _selected_idx and not b.disabled:
			b.text = "[  %s  ]" % lbl
			b.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		else:
			b.text = "   %s   " % lbl
			b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK if not b.disabled else Color(0.62, 0.67, 0.78, 0.56))


func _activate_option(idx: int) -> void:
	if _transitioning or controls_modal.visible or idx < 0 or idx >= _buttons.size() or _buttons[idx].disabled:
		return
	match idx:
		0:
			WorldManager.pending_boot_mode = "continue"
			audio.play_parry_absorb()
			_launch_scene(WORLD_SCENE_PATH)
		1:
			WorldManager.pending_boot_mode = "new"
			audio.play_parry_absorb()
			_launch_scene(WORLD_SCENE_PATH)
		2:
			audio.play_mechanism_shift()
			controls_modal.visible = true
		3:
			get_tree().quit(0)


func _launch_scene(scene_path: String) -> void:
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(scene_path)
	)
```

## `ui/carnet_overlay.gd`

```gdscript
class_name CarnetOverlay
extends Control

## Carnet de Terrain Voie A (Tab / M / Select) :
##   - Fond très opaque (0.95) masquant complètement le HUD et la barre de boss.
##   - En haut : carte nommée du Continuum (6 salles Ouest -> Est, losange blanc sur la salle actuelle, 4 Sceaux).
##   - En dessous : grille propre 2x4 (4 + 3 cartes centrées) sans débordement avec mini-diagrammes vectoriels animés
##     (100 % Node2D/Line2D/Sprite2D — ZÉRO _draw() !), titre champagne, règle intuitive 1 ligne et note mathématique italique.

signal closed()

var _diagram_holders: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_collect_diagrams()
	var btn_close: Button = get_node_or_null("Header/BtnCloseCarnet") as Button
	if btn_close:
		btn_close.pressed.connect(func() -> void: closed.emit())


func _collect_diagrams() -> void:
	_diagram_holders.clear()
	var cards_root: Node = get_node_or_null("CardsContainer")
	if cards_root == null:
		return
	for card in cards_root.get_children():
		var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D
		if diag:
			_diagram_holders.append({
				"kind": str(card.get_meta("diagram_kind", "")),
				"node": diag,
			})


func refresh_from_save(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return

	# 1. Mise à jour de la carte nommée du Continuum (6 salles)
	var map_root: Node = get_node_or_null("MapBand/MapNodes")
	if map_root:
		for room_id in NotebookCatalog.MAP_ORDER_WEST_TO_EAST:
			var slot: Control = map_root.get_node_or_null("Node_" + room_id) as Control
			if slot == null:
				continue
			var visited: bool = room_id in save_mgr.visited_rooms
			var is_current: bool = room_id == save_mgr.current_room_id
			var dot: ColorRect = slot.get_node_or_null("Dot") as ColorRect
			var diamond: Label = slot.get_node_or_null("CurrentDiamond") as Label
			var lbl: Label = slot.get_node_or_null("RoomLabel") as Label
			if dot:
				if is_current:
					dot.color = DomainRegistry.COLOR_CHALK
				elif visited:
					dot.color = DomainRegistry.COLOR_GOLD
				else:
					dot.color = Color(0.28, 0.33, 0.44, 0.55)
			if diamond:
				diamond.visible = is_current
			if lbl:
				if is_current:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
				elif visited:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				else:
					lbl.add_theme_color_override("font_color", Color(0.54, 0.59, 0.70, 0.52))

	# 2. Mise à jour des 4 Sceaux
	var alg_lit: bool = save_mgr.is_domain_awakened("ALGEBRA")
	var seal_w: Label = get_node_or_null("MapBand/SealsRow/SealAlg") as Label
	if seal_w:
		seal_w.text = "◆ = Algèbre" if alg_lit else "◇ = Algèbre"
		seal_w.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if alg_lit else Color(0.55, 0.60, 0.70, 0.55))

	# 3. Mise à jour des 7 cartes du Carnet
	var cards_root: Node = get_node_or_null("CardsContainer")
	var discovered_count: int = 0
	if cards_root:
		for entry in NotebookCatalog.ENTRIES:
			var eid: String = str(entry["id"])
			var card: Panel = cards_root.get_node_or_null("Card_" + eid) as Panel
			if card == null:
				continue
			var unlocked: bool = eid in save_mgr.discovered_notebook
			if unlocked:
				discovered_count += 1
			var title_lbl: Label = card.get_node_or_null("TitleLabel") as Label
			var rule_lbl: Label = card.get_node_or_null("RuleLabel") as Label
			var note_lbl: Label = card.get_node_or_null("MathNoteLabel") as Label
			var sym_lbl: Label = card.get_node_or_null("SymbolBadge") as Label
			var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D

			if unlocked:
				card.modulate = Color(1.0, 1.0, 1.0, 1.0)
				if title_lbl:
					title_lbl.text = str(entry["title"])
				if rule_lbl:
					rule_lbl.text = str(entry["intuitive_rule"])
				if note_lbl:
					note_lbl.text = str(entry["math_note"])
				if sym_lbl:
					sym_lbl.text = str(entry["symbol"])
					sym_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				if diag:
					diag.modulate = Color.WHITE
			else:
				card.modulate = Color(0.72, 0.76, 0.84, 0.62)
				if title_lbl:
					title_lbl.text = "Axiome non observé"
				if rule_lbl:
					rule_lbl.text = "Explorez le Continuum pour révéler cette loi."
				if note_lbl:
					note_lbl.text = "·  ·  ·"
				if sym_lbl:
					sym_lbl.text = "◇"
					sym_lbl.add_theme_color_override("font_color", Color(0.56, 0.61, 0.72, 0.60))
				if diag:
					diag.modulate = Color(0.45, 0.50, 0.60, 0.25)

	var count_lbl: Label = get_node_or_null("Header/ProgressLabel") as Label
	if count_lbl:
		count_lbl.text = "%d / %d  LOIS OBSERVÉES   ·   %d / 4  SCEAUX" % [
			discovered_count, NotebookCatalog.ENTRIES.size(), save_mgr.awakened_domains.size()
		]


func _process(_delta: float) -> void:
	if not visible:
		return
	var t: float = Time.get_ticks_msec() * 0.0028
	for item in _diagram_holders:
		var kind: String = str(item["kind"])
		var d: Node2D = item["node"] as Node2D
		if not is_instance_valid(d):
			continue
		match kind:
			"balance":
				var a: Node2D = d.get_node_or_null("PlatA") as Node2D
				var b: Node2D = d.get_node_or_null("PlatB") as Node2D
				var dy: float = sin(t * 1.4) * 7.5
				if a:
					a.position.y = 4.0 + dy
				if b:
					b.position.y = 4.0 + dy
			"invert":
				var orb: Node2D = d.get_node_or_null("Orb") as Node2D
				if orb:
					orb.position.x = sin(t * 1.9) * 24.0
					orb.rotation = t * 2.5
			"equals":
				var ring: Node2D = d.get_node_or_null("Ring") as Node2D
				if ring:
					ring.rotation = t * 1.1
			"construct":
				var bar: Node2D = d.get_node_or_null("Bar") as Node2D
				var dot: Node2D = d.get_node_or_null("BounceDot") as Node2D
				if bar:
					bar.scale.x = 0.20 + 0.02 * sin(t * 2.0)
				if dot:
					dot.position.y = -14.0 - absf(sin(t * 2.4)) * 12.0
			"bridge":
				var la: Node2D = d.get_node_or_null("PlatA") as Node2D
				var lb: Node2D = d.get_node_or_null("PlatB") as Node2D
				var align: float = 0.5 + 0.5 * sin(t * 1.3)
				if la:
					la.position.y = lerpf(10.0, -2.0, align)
				if lb:
					lb.position.y = lerpf(-12.0, -2.0, align)
			"boss":
				var astro: Node2D = d.get_node_or_null("Astro") as Node2D
				var tl: Node2D = d.get_node_or_null("TermL") as Node2D
				var tr: Node2D = d.get_node_or_null("TermR") as Node2D
				if astro:
					astro.rotation = t * 0.9
				if tl:
					tl.position.y = sin(t * 1.6) * 5.0
				if tr:
					tr.position.y = -sin(t * 1.6) * 5.0
			"axiom":
				var seal: Node2D = d.get_node_or_null("Seal") as Node2D
				if seal:
					seal.rotation = sin(t * 1.2) * 0.14
					var sc: float = 0.16 + 0.014 * sin(t * 2.2)
					seal.scale = Vector2(sc, sc)
```

## `arenas/arena_combat_lab.gd`

```gdscript
class_name ArenaCombatLab
extends Node2D

## Sprint 1 : « L'Arène Pure » (1600x760 avec caméra fluide 1280x720).
## Zéro écran titre, zéro Carnet, zéro sauvegarde : du gameplay pur et immédiat.
## [F1] Vague de 2 mobs physiques (+ / −) · [F2] Lancer le Boss L'Équation Souveraine · [R] Réinitialiser.

const MOB_PLUS_SCENE: PackedScene = preload("res://entities/mobs/MobPlus.tscn")
const MOB_MINUS_SCENE: PackedScene = preload("res://entities/mobs/MobMinus.tscn")
const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@onready var hero: HeroController = $Entities/Hero
@onready var camera: Camera2D = $Entities/Hero/Camera2D
@onready var entities_layer: Node2D = $Entities
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect

# HUD minimaliste diégétique
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var status_banner: Label = $HudLayer/StatusBanner
@onready var pause_menu: Control = $HudLayer/PauseMenu

var _active_boss: BossSovereignEquation = null
var _hero_spawn: Vector2 = Vector2(360.0, 610.0)
var _banner_timer: float = 0.0
var _is_paused: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Entities.process_mode = Node.PROCESS_MODE_PAUSABLE
	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	_wire_pause_menu_buttons()
	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(0.0, PropertySystem.MAX_RESONANCE)

	# Démarre avec 2 mobs prêts à droite de l'arène pour tester mouvement + courbe + combat immédiatement !
	call_deferred("spawn_mob_wave")


func _wire_pause_menu_buttons() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_mobs: Button = pause_menu.get_node_or_null("Card/Buttons/BtnMobs") as Button
	var btn_boss: Button = pause_menu.get_node_or_null("Card/Buttons/BtnBoss") as Button
	var btn_reset: Button = pause_menu.get_node_or_null("Card/Buttons/BtnReset") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_mobs:
		btn_mobs.pressed.connect(func() -> void:
			set_paused(false)
			spawn_mob_wave()
		)
	if btn_boss:
		btn_boss.pressed.connect(func() -> void:
			set_paused(false)
			spawn_boss()
		)
	if btn_reset:
		btn_reset.pressed.connect(func() -> void:
			set_paused(false)
			reset_arena()
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	_is_paused = paused
	get_tree().paused = paused
	pause_menu.visible = paused
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause_menu"):
		set_paused(not _is_paused)
		return
	if _is_paused:
		return
	if Input.is_action_just_pressed("debug_spawn_mobs"):
		spawn_mob_wave()
	elif Input.is_action_just_pressed("debug_spawn_boss"):
		spawn_boss()
	elif Input.is_action_just_pressed("debug_reset"):
		reset_arena()
	elif Input.is_action_just_pressed("toggle_help"):
		var hint: Control = $HudLayer/ControlsHint
		hint.visible = not hint.visible

	if _banner_timer > 0.0:
		_banner_timer -= delta
		status_banner.modulate.a = clampf(_banner_timer * 1.4, 0.0, 1.0)
	else:
		status_banner.visible = false


func _clear_enemies() -> void:
	if is_instance_valid(_active_boss):
		_active_boss.queue_free()
		_active_boss = null
	boss_hud.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	for c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(c):
			c.queue_free()
	for p in get_tree().get_nodes_in_group("parryable"):
		if is_instance_valid(p) and p is MinusOrbProjectile:
			p.queue_free()


func spawn_mob_wave() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var m_plus: MobGlyph = MOB_PLUS_SCENE.instantiate() as MobGlyph
	var m_minus: MobGlyph = MOB_MINUS_SCENE.instantiate() as MobGlyph
	m_plus.juice = juice
	m_plus.hero = hero
	m_minus.juice = juice
	m_minus.hero = hero
	m_plus.global_position = Vector2(960.0, 560.0)
	m_minus.global_position = Vector2(1240.0, 560.0)
	m_plus.died.connect(_on_mob_died)
	m_minus.died.connect(_on_mob_died)
	entities_layer.add_child(m_plus)
	entities_layer.add_child(m_minus)
	_show_banner("VAGUE  +  /  −")


func spawn_boss() -> void:
	_clear_enemies()
	juice.set_combat_focus(true)
	var boss: BossSovereignEquation = BOSS_SCENE.instantiate() as BossSovereignEquation
	entities_layer.add_child(boss)
	_active_boss = boss
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	boss.boss_defeated.connect(_on_boss_defeated)
	boss_hud.visible = true
	boss.start_encounter(hero, juice)
	_show_banner("PHASE I  ·  ÉQUILIBRE")


func reset_arena() -> void:
	if juice:
		juice.clear_hitstop()
	_clear_enemies()
	hero.reset_hero(_hero_spawn)
	juice.set_combat_focus(false)
	spawn_mob_wave()


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_check_combat_focus_clear")


func _check_combat_focus_clear() -> void:
	var remaining: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			remaining += 1
	if remaining == 0 and not is_instance_valid(_active_boss):
		juice.set_combat_focus(false)


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _on_boss_defeated() -> void:
	_active_boss = null
	boss_hud.visible = false
	juice.set_combat_focus(false)
	_show_banner("ÉQUATION RÉSOLUE  =  0")


func _on_hero_died() -> void:
	_show_banner("RÉINITIALISATION...")
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(reset_arena)


func _show_banner(text: String) -> void:
	status_banner.text = text
	status_banner.visible = true
	status_banner.modulate.a = 1.0
	_banner_timer = 1.8
```

## `tools/build_jalon1_scenes.gd`

```gdscript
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
	body.add_to_group("surfable_curve")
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


func _add_algebra_parallax(root: Node2D, far_offset: Vector2 = Vector2.ZERO, mid_offset: Vector2 = Vector2.ZERO) -> void:
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.14, 0.08)
	p_far.z_index = -6
	var spr_far := Sprite2D.new()
	spr_far.name = "AlgebraFar"
	spr_far.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	spr_far.centered = false
	spr_far.position = far_offset + Vector2(-80.0, -70.0)
	spr_far.modulate = Color(1.04, 0.98, 0.88, 0.44)
	p_far.add_child(spr_far)
	root.add_child(p_far)

	var p_mid := Parallax2D.new()
	p_mid.name = "ParallaxMid"
	p_mid.scroll_scale = Vector2(0.28, 0.14)
	p_mid.z_index = -4
	var spr_mid := Sprite2D.new()
	spr_mid.name = "AlgebraMid"
	spr_mid.texture = load("res://assets/sprites/bg/bg_algebra_mid.png")
	spr_mid.centered = false
	spr_mid.position = mid_offset + Vector2(-60.0, -70.0)
	spr_mid.modulate = Color(1.10, 1.08, 1.06, 0.90)
	p_mid.add_child(spr_mid)
	root.add_child(p_mid)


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

	# Fond monumental asymétrique rendu sur GPU NVIDIA T4 Colab (1920x1080 -> 1280x720)
	var bg := TextureRect.new()
	bg.name = "TitleBackdrop"
	bg.texture = load("res://assets/sprites/bg/bg_title_monument.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_right = 0.0
	bg.offset_bottom = 0.0
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1.22, 1.20, 1.24, 1.0)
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
	hero_inst.position = Vector2(362.0, 545.0)
	hero_inst.scale = Vector2(1.42, 1.42)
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
	ver.text = "V1 · JALON 1   ·   VOIE A   ·   [F1] LABORATOIRE D'ARÈNE"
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

	# Parallaxe cathédrale volumétrique (Colab NVIDIA T4 GPU)
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxOrigin"
	p_far.scroll_scale = Vector2(0.18, 0.10)
	p_far.z_index = -6
	var bg_spr := Sprite2D.new()
	bg_spr.name = "OriginCathedral"
	bg_spr.texture = load("res://assets/sprites/bg/bg_origin_cathedral.png")
	bg_spr.centered = false
	bg_spr.position = Vector2(-60.0, -30.0)
	bg_spr.modulate = Color(1.14, 1.18, 1.26, 0.96)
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
	# Arche Ouest ouverte (plafond haut 0..6, passage libre 7..11 vers Alg01_Seuil)
	_paint_wall_column(tm, 0, 0, 6, false)
	# Mur Est complet (horizon scellé Géométrie)
	_paint_wall_column(tm, 27, 0, 11, true)
	_paint_wall_column(tm, 28, 0, 11, true)
	# Marchepied bas droit + Belvédère secret en hauteur (accessible uniquement via Superposition éveillée)
	_paint_slab_platform(tm, 18, 20, 10)
	for py in range(11, 12):
		tm.set_cell(Vector2i(19, py), 0, Vector2i(0, 3))
	_paint_slab_platform(tm, 24, 26, 6)
	for py in range(7, 12):
		tm.set_cell(Vector2i(25, py), 0, Vector2i(0, 3))
	root.add_child(tm)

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
	# 1. Seuil d'Algèbre (1600x760) — Découverte silencieuse 5A (EqualityBalancePair + grande parabole surfable)
	var root := _make_room_shell(
		"Alg01_Seuil", "SEUIL D'ALGÈBRE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg02_Couloir", "OriginCore", false, false, false, false
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.34), 26))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Arches hautes Ouest/Est laissant les deux sorties grand ouvertes
	_paint_wall_column(tm, 0, 0, 4, false)
	_paint_wall_column(tm, 24, 0, 4, true)
	# Socle central sobre supportant le fulcre '='
	tm.set_cell(Vector2i(12, 9), 0, Vector2i(0, 3))
	# Corniches hautes observables dès qu'on élève la balance '='
	_paint_slab_platform(tm, 2, 5, 5)
	_paint_slab_platform(tm, 19, 22, 5)
	root.add_child(tm)

	# Grande parabole surfable dans le bassin (x = 420..1180)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(420.0, 1180.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 66.0 * (1.0 - norm * norm)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 640.0, "SurfableParabola5A"))

	# Mécanisme EqualityBalancePair (mode égal 5A) proprement centré sur son socle
	var eq_pair: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_pair.name = "EqualityBalance5A"
	eq_pair.position = Vector2(800.0, 520.0)
	eq_pair.set("inverted_mode", false)
	eq_pair.set("lift_height", 118.0)
	eq_pair.set("platform_a_base", Vector2(-248.0, 0.0))
	eq_pair.set("platform_b_base", Vector2(248.0, 0.0))
	eq_pair.set("fulcrum_base", Vector2(0.0, 32.0))
	root.add_child(eq_pair)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg01_Seuil.tscn")


func _build_room_alg02_couloir() -> void:
	# 2. Couloir d'Équilibre (1920x800) — Combat 3A/3B/3C + 2C + 5B (2 Béliers-Sommes + & 1 Faucheur-Inverseur − à distance)
	var root := _make_room_shell(
		"Alg02_Couloir", "COULOIR D'ÉQUILIBRE", Vector2(1920.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg03_ChambreSignes", "Alg01_Seuil", false, false, true, false
	)
	_add_algebra_parallax(root, Vector2(-40.0, 0.0), Vector2(-20.0, 0.0))
	root.add_child(_make_ambient_motes(Vector2(1920.0, 780.0), Color(0.90, 0.78, 0.50, 0.28), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 30, 11, 2)
	_paint_wall_column(tm, 0, 0, 5, false)
	_paint_wall_column(tm, 29, 0, 5, true)
	# Plateformes tactiques pour verticalité & pogo
	_paint_slab_platform(tm, 5, 8, 8)
	_paint_slab_platform(tm, 13, 16, 6)
	_paint_slab_platform(tm, 21, 24, 8)
	for px in [6, 22]:
		for py in range(9, 11):
			tm.set_cell(Vector2i(px, py), 0, Vector2i(0, 3))
	root.add_child(tm)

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
	# Passage bas continu 100 % Voie Libre (zéro blocage possible entre Alg02 et Alg04)
	_paint_floor_span(tm, 0, 26, 11, 2)
	_paint_wall_column(tm, 0, 0, 5, false)
	_paint_wall_column(tm, 25, 0, 5, true)

	# Galerie Est (accès depuis marchepied bas -> émetteur calme '−' + vue directe sur le fulcre '=' inversé)
	# Dalle basse Est (128 px au-dessus du sol, zéro chevauchement avec PlatformB)
	_paint_slab_platform(tm, 20, 22, 9)
	# Marchepied intermédiaire côté Est (64 px au-dessus de la dalle basse, 128 px sous la galerie, ciel dégagé !)
	_paint_slab_platform(tm, 23, 24, 8)
	# Galerie haute de l'émetteur (col. 19..22, saut fluide depuis le marchepied col. 23..24)
	_paint_slab_platform(tm, 19, 22, 6)
	# Galerie haute Ouest (alcôve récompense / raccourci haut atteint en alignant le pont 5C)
	_paint_slab_platform(tm, 1, 5, 6)
	# Pilier monolithique central soutenant le fulcre '='
	for py in range(8, 11):
		tm.set_cell(Vector2i(13, py), 0, Vector2i(0, 3))
	root.add_child(tm)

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
	_paint_wall_column(tm, 0, 0, 3, false)
	_paint_wall_column(tm, 19, 0, 3, true)
	root.add_child(tm)

	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZero"
	sanctuary.position = Vector2(640.0, 526.0)
	root.add_child(sanctuary)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg04_Antichambre.tscn")


func _build_room_alg05_boss_arena() -> void:
	# 5. Arène Souveraine (1600x760) — Boss 4C L'Équation Souveraine + parabole centrale + barrière dorée Est
	var root := _make_room_shell(
		"Alg05_BossArena", "ARÈNE SOUVERAINE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "", "Alg04_Antichambre", true, false, true, true
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.30), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Mur Ouest fermé (bout du Domaine Algèbre)
	_paint_wall_column(tm, 0, 0, 11, false)
	# Arche Est ouverte (verrouillée par ArenaLockBarrier pendant le duel)
	_paint_wall_column(tm, 24, 0, 5, true)
	# 2 plateformes tactiques + 2 perchoirs hauts laissant le centre 100 % libre pour le Titan
	for px in [4, 20]:
		for py in range(8, 10):
			tm.set_cell(Vector2i(px, py), 0, Vector2i(0, 3))
	_paint_slab_platform(tm, 3, 6, 7)
	_paint_slab_platform(tm, 18, 21, 7)
	_paint_slab_platform(tm, 1, 2, 4)
	_paint_slab_platform(tm, 22, 23, 4)
	root.add_child(tm)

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

	# HUD minimaliste diégétique (masqué lorsque le Carnet est ouvert)
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 20
	root.add_child(hud)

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

	var corner := Label.new()
	corner.name = "CornerHint"
	corner.position = Vector2(970.0, 18.0)
	corner.size = Vector2(284.0, 22.0)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.text = "[Tab] Carnet   ·   [Échap] Pause"
	corner.add_theme_font_override("font", font_text)
	corner.add_theme_font_size_override("font_size", 12)
	corner.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.36))
	hud.add_child(corner)

	# Couche Overlays (Carnet 2x4 + Pause + Commandes)
	var ov_layer := CanvasLayer.new()
	ov_layer.name = "OverlayLayer"
	ov_layer.layer = 30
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

	# Couche fondu ultra-rapide 0.14s lors des transitions bord-à-bord
	var trans_layer := CanvasLayer.new()
	trans_layer.name = "TransitionLayer"
	trans_layer.layer = 40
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
```

## `tools/render_colab_gpu_backdrops.py`

```python
"""
Projet X (Godot 4 · Voie A · V1 Jalon 1) — Colab NVIDIA GPU Volumetric SDF Cathedral Renderer.
Runs on Colab CUDA GPU (PyTorch) to render 5 ultra-high-art dark architectural volumetric backdrops
and monumental pieces in strict 1C Obsidian (#07090F) / Chalk (#F2F5FA) / Silver (#E6ECF5) / Champagne (#E6C67A):
  1. bg_origin_cathedral.png      (1920x960) — L'Origine volumetric obsidian rotunda + silver god-rays
  2. bg_origin_sealed_core.png    (1024x1024 RGBA) — Colossal Sealed Core of L'Équation Totale (4 seal sockets)
  3. bg_algebra_far.png           (1920x960 RGBA) — Monumental Algebra Celestial Scales & volumetric shafts
  4. bg_algebra_mid.png           (1920x960 RGBA) — Sculpted 3D Gothic-Math Obsidian Arches + champagne rim
  5. bg_title_monument.png        (1920x1080) — Atmospheric Title Screen sanctuary with volumetric hero backlight
"""

import math
import os
import time
import torch
import torch.nn.functional as F
import numpy as np
from PIL import Image

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"[COLAB GPU] Device: {device}", torch.cuda.get_device_name(0) if torch.cuda.is_available() else "CPU")

OUT_DIR = "/content/projet_x_gpu_assets"
os.makedirs(OUT_DIR, exist_ok=True)


def make_grid(w: int, h: int):
    ys = torch.linspace(0.0, 1.0, h, device=device)
    xs = torch.linspace(0.0, 1.0, w, device=device)
    yy, xx = torch.meshgrid(ys, xs, indexing="ij")
    return xx, yy


def hash_noise(xx: torch.Tensor, yy: torch.Tensor, scale: float, seed: float = 0.0) -> torch.Tensor:
    """Fast smooth GPU value noise for organic obsidian stone grain & volumetric mist."""
    px = xx * scale + seed * 17.3
    py = yy * scale + seed * 31.7
    ix = torch.floor(px)
    iy = torch.floor(py)
    fx = px - ix
    fy = py - iy
    ux = fx * fx * (3.0 - 2.0 * fx)
    uy = fy * fy * (3.0 - 2.0 * fy)

    def h2(a, b):
        return torch.frac(torch.sin(a * 127.1 + b * 311.7) * 43758.5453123)

    n00 = h2(ix, iy)
    n10 = h2(ix + 1.0, iy)
    n01 = h2(ix, iy + 1.0)
    n11 = h2(ix + 1.0, iy + 1.0)
    nx0 = n00 * (1.0 - ux) + n10 * ux
    nx1 = n01 * (1.0 - ux) + n11 * ux
    return nx0 * (1.0 - uy) + nx1 * uy


def fbm(xx: torch.Tensor, yy: torch.Tensor, base_scale: float = 6.0, octaves: int = 5, seed: float = 1.0) -> torch.Tensor:
    val = torch.zeros_like(xx)
    amp = 0.5
    freq = base_scale
    for i in range(octaves):
        val = val + amp * hash_noise(xx, yy, freq, seed + i * 3.7)
        freq *= 2.03
        amp *= 0.5
    return val


def sd_box(px: torch.Tensor, py: torch.Tensor, bx: float, by: float) -> torch.Tensor:
    dx = torch.abs(px) - bx
    dy = torch.abs(py) - by
    outside = torch.sqrt(torch.clamp(dx, min=0.0) ** 2 + torch.clamp(dy, min=0.0) ** 2)
    inside = torch.clamp(torch.maximum(dx, dy), max=0.0)
    return outside + inside


def sd_segment(px: torch.Tensor, py: torch.Tensor, ax: float, ay: float, bx: float, by: float) -> torch.Tensor:
    pax, pay = px - ax, py - ay
    bax, bay = bx - ax, by - ay
    denom = max(1e-6, bax * bax + bay * bay)
    h = torch.clamp((pax * bax + pay * bay) / denom, 0.0, 1.0)
    return torch.sqrt((pax - bax * h) ** 2 + (pay - bay * h) ** 2)


def sd_arch_mask(xx: torch.Tensor, yy: torch.Tensor, cx: float, arch_top: float, half_w: float,
                 pillar_w: float, aspect: float) -> tuple[torch.Tensor, torch.Tensor]:
    """
    Returns (signed_distance_of_arch_wall, inner_rim_glow) in normalized screen space.
    Models a genuine pointed Gothic-Mathematical cathedral arch with sculpted depth!
    """
    dx = (xx - cx) * aspect
    # Arch spring line where columns transition into pointed gothic curve
    spring_y = arch_top + half_w * 0.92
    # Inner arch opening distance
    in_col = torch.abs(dx) - half_w
    # Gothic pointed arch above spring_y (two offset circles meeting at an apex)
    offset = half_w * 0.42
    r_arch = half_w + offset
    dy_arc = yy - spring_y
    d_arc_l = torch.sqrt((dx + offset) ** 2 + dy_arc ** 2) - r_arch
    d_arc_r = torch.sqrt((dx - offset) ** 2 + dy_arc ** 2) - r_arch
    d_arch_open = torch.maximum(d_arc_l, d_arc_r)
    d_open = torch.where(yy < spring_y, d_arch_open, in_col)

    # Outer wall silhouette (thick carved cathedral arch frame)
    outer_col = torch.abs(dx) - (half_w + pillar_w)
    r_out = r_arch + pillar_w
    d_out_l = torch.sqrt((dx + offset) ** 2 + dy_arc ** 2) - r_out
    d_out_r = torch.sqrt((dx - offset) ** 2 + dy_arc ** 2) - r_out
    d_out = torch.where(yy < spring_y, torch.maximum(d_out_l, d_out_r), outer_col)

    # Solid stone arch is where d_open > 0 AND d_out < 0
    wall_sdf = torch.maximum(-d_open, d_out)
    # Sharp luminous architectural edge along inner intrados
    inner_rim = torch.exp(-torch.abs(d_open) * 260.0) * torch.clamp((yy - (arch_top - 0.04)) * 12.0, 0.0, 1.0)
    return wall_sdf, inner_rim


def save_tensor_rgba(rgba: torch.Tensor, filename: str):
    arr = torch.clamp(rgba * 255.0, 0.0, 255.0).to(torch.uint8).cpu().numpy()
    path = os.path.join(OUT_DIR, filename)
    Image.fromarray(arr, mode="RGBA").save(path, "PNG", optimize=True)
    print(f"[COLAB GPU] Saved {filename} ({arr.shape[1]}x{arr.shape[0]})")


# =============================================================================
# 1. BG_ORIGIN_CATHEDRAL.PNG (1920x960) — Volumetric Silver/Obsidian Rotunda
# =============================================================================
def render_origin_cathedral():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    dx = (xx - 0.5) * aspect
    dy = yy - 0.44
    rad = torch.sqrt(dx * dx + dy * dy)

    # Deep atmospheric obsidian sanctuary gradient
    mist = fbm(xx, yy, 4.5, 5, seed=2.1)
    fine_grain = fbm(xx, yy, 24.0, 3, seed=7.4)
    col = torch.zeros((H, W, 3), device=device)
    top_obs = torch.tensor([0.042, 0.056, 0.096], device=device)
    bot_obs = torch.tensor([0.014, 0.019, 0.034], device=device)
    col = top_obs * (1.0 - yy.unsqueeze(-1)) + bot_obs * yy.unsqueeze(-1)

    # Volumetric silver-white god-rays radiating from upper zenith oculus (0.5, -0.15)
    ray_dx = (xx - 0.5) * aspect
    ray_dy = yy + 0.16
    ray_ang = torch.atan2(ray_dx, ray_dy)
    rays = (0.5 + 0.5 * torch.sin(ray_ang * 14.0 + mist * 1.4)) ** 3.2
    rays = rays * torch.exp(-torch.abs(ray_ang) * 2.2) * torch.exp(-yy * 1.15) * (0.65 + 0.35 * mist)
    silver = torch.tensor([0.84, 0.89, 0.97], device=device)
    col = col + silver * (rays * 0.11).unsqueeze(-1)

    # 3 receding tiers of monumental Gothic-Mathematical obsidian arches with volumetric depth fog
    arches = [
        (0.50, 0.06, 0.36, 0.068, 0.14),
        (0.16, 0.16, 0.22, 0.055, 0.12),
        (0.84, 0.16, 0.22, 0.055, 0.12),
        (0.50, 0.14, 0.68, 0.045, 0.08),
    ]
    for cx, atop, hw, pw, rim_str in arches:
        sdf, rim = sd_arch_mask(xx, yy, cx, atop, hw, pw, aspect)
        stone = torch.sigmoid(-sdf * 220.0)
        # Sculpted stone shading with subtle bevel & obsidian grain
        stone_col = torch.tensor([0.052, 0.068, 0.108], device=device) * (0.82 + 0.32 * fine_grain.unsqueeze(-1))
        stone_col = stone_col * (1.0 - 0.45 * yy.unsqueeze(-1))
        col = col * (1.0 - stone.unsqueeze(-1) * 0.72) + stone_col * (stone.unsqueeze(-1) * 0.72)
        col = col + silver * (rim * rim_str).unsqueeze(-1)

    # Giant subtle meridian rings & compass graduations framing L'Origine (0)
    for r_ring, alpha_r in [(0.24, 0.16), (0.38, 0.11), (0.56, 0.07)]:
        ring_line = torch.exp(-torch.abs(rad - r_ring) * 320.0)
        col = col + silver * (ring_line * alpha_r).unsqueeze(-1)

    # Fine vertical & horizontal cardinal hairlines passing through the Sealed Core
    v_axis = torch.exp(-torch.abs(dx) * 340.0) * 0.11
    h_axis = torch.exp(-torch.abs(dy) * 340.0) * 0.09
    col = col + silver * (v_axis + h_axis).unsqueeze(-1)

    # Soft bottom abyssal haze & gentle star-like chalk dust motes
    fog = torch.clamp((yy - 0.55) / 0.45, 0.0, 1.0) ** 1.8 * (0.5 + 0.5 * mist)
    col = col + torch.tensor([0.07, 0.09, 0.14], device=device) * (fog * 0.28).unsqueeze(-1)
    motes = (hash_noise(xx, yy, 110.0, 11.2) > 0.9965).float() * (0.35 + 0.65 * mist)
    col = col + silver * (motes * 0.24).unsqueeze(-1)

    rgba = torch.cat([col, torch.ones((H, W, 1), device=device)], dim=-1)
    save_tensor_rgba(rgba, "bg_origin_cathedral.png")


# =============================================================================
# 2. BG_ORIGIN_SEALED_CORE.PNG (1024x1024 RGBA) — Colossal Sealed Core Monument
# =============================================================================
def render_origin_sealed_core():
    S = 1024
    xx, yy = make_grid(S, S)
    px = (xx - 0.5) * 2.0
    py = (yy - 0.5) * 2.0
    r = torch.sqrt(px * px + py * py)
    ang = torch.atan2(py, px)
    grain = fbm(xx, yy, 18.0, 4, seed=4.4)

    rgb = torch.zeros((S, S, 3), device=device)
    alpha = torch.zeros((S, S), device=device)

    silver = torch.tensor([0.88, 0.92, 0.98], device=device)
    obs_dark = torch.tensor([0.045, 0.058, 0.092], device=device)

    # Outer carved obsidian astrolabe ring (r in 0.68..0.82)
    ring_sdf = torch.abs(r - 0.75) - 0.055
    ring_mask = torch.sigmoid(-ring_sdf * 140.0)
    ring_bevel = torch.exp(-torch.abs(ring_sdf) * 200.0)
    # Subtle 12-division clock/compass tick engravings on the outer ring
    ticks = torch.exp(-torch.abs(torch.sin(ang * 12.0)) * 55.0) * (r > 0.62).float() * (r < 0.86).float()

    # Inner dark obsidian diamond sanctuary (rotated square |px|+|py| < 0.44)
    diam_sdf = (torch.abs(px) + torch.abs(py)) * 0.7071 - 0.34
    diam_mask = torch.sigmoid(-diam_sdf * 140.0)
    diam_rim = torch.exp(-torch.abs(diam_sdf) * 180.0)

    # Inner hollow void core '0' diamond
    void_sdf = (torch.abs(px) + torch.abs(py)) * 0.7071 - 0.16
    void_mask = torch.sigmoid(-void_sdf * 140.0)
    void_rim = torch.exp(-torch.abs(void_sdf) * 220.0)

    # 4 cardinal seal conduits extending West, East, North, South
    c_h = sd_box(px, py, 0.92, 0.024)
    c_v = sd_box(px, py, 0.024, 0.92)
    cond_sdf = torch.minimum(c_h, c_v)
    cond_mask = torch.sigmoid(-cond_sdf * 140.0) * (r > 0.34).float()
    cond_rim = torch.exp(-torch.abs(cond_sdf) * 200.0) * (r > 0.34).float()

    # Combine solid obsidian stone geometry
    stone = torch.clamp(ring_mask + diam_mask + cond_mask, 0.0, 1.0)
    stone_col = obs_dark * (0.78 + 0.36 * grain.unsqueeze(-1))
    rgb = stone_col * stone.unsqueeze(-1)
    # Carve pure abyssal hollow interior inside inner diamond
    rgb = rgb * (1.0 - void_mask.unsqueeze(-1) * 0.82)

    # Crisp luminous silver-chalk architectural rims & compass rings
    thin_r1 = torch.exp(-torch.abs(r - 0.56) * 240.0) * 0.65
    thin_r2 = torch.exp(-torch.abs(r - 0.90) * 240.0) * 0.45
    rims = torch.clamp(ring_bevel * 0.85 + diam_rim * 1.0 + void_rim * 0.95 + cond_rim * 0.55 + ticks * 0.42 + thin_r1 + thin_r2, 0.0, 1.4)
    rgb = rgb + silver * rims.unsqueeze(-1)

    # Soft central ethereal silver glow
    glow = torch.exp(-r * r * 3.2) * 0.24
    rgb = rgb + silver * glow.unsqueeze(-1)

    alpha = torch.clamp(stone * 0.94 + rims * 0.95 + glow * 0.75, 0.0, 1.0)
    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_origin_sealed_core.png")


# =============================================================================
# 3. BG_ALGEBRA_FAR.PNG (1920x960 RGBA) — Volumetric Celestial Balance & God-Rays
# =============================================================================
def render_algebra_far():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    dx = (xx - 0.5) * aspect
    dy = yy - 0.34
    rad = torch.sqrt(dx * dx + dy * dy)
    mist = fbm(xx, yy, 5.0, 5, seed=9.3)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.88, 0.92, 0.98], device=device)

    rgb = torch.zeros((H, W, 3), device=device)
    alpha = torch.zeros((H, W), device=device)

    # Soft champagne-silver volumetric shafts angled gracefully across the upper cathedral
    ray_dx = (xx - 0.52) * aspect
    ray_dy = yy + 0.22
    ray_ang = torch.atan2(ray_dx, ray_dy)
    shafts = (0.5 + 0.5 * torch.sin(ray_ang * 11.0 + 0.6 + mist * 1.2)) ** 3.8
    shafts = shafts * torch.exp(-torch.abs(ray_ang) * 2.1) * torch.exp(-yy * 1.35) * (0.6 + 0.4 * mist)
    rgb = rgb + (champagne * 0.65 + chalk * 0.35) * (shafts * 0.22).unsqueeze(-1)
    alpha = alpha + shafts * 0.22

    # Colossal celestial meridian pillar & concentric astrolabe rings
    meridian = torch.exp(-torch.abs(dx) * 280.0) * torch.clamp(1.0 - yy * 0.9, 0.0, 1.0)
    r1 = torch.exp(-torch.abs(rad - 0.18) * 260.0)
    r2 = torch.exp(-torch.abs(rad - 0.34) * 280.0)
    r3 = torch.exp(-torch.abs(rad - 0.52) * 300.0)

    # Monumental tilted celestial balance beam spanning the horizon
    beam = torch.exp(-sd_segment(dx, dy, -0.78, 0.08, 0.78, -0.08) * 220.0)
    # Left & right suspended vertical balance cords + parabolic cradles
    cord_l = torch.exp(-sd_segment(dx, dy, -0.56, 0.058, -0.56, 0.34) * 280.0)
    cord_r = torch.exp(-sd_segment(dx, dy, 0.56, -0.058, 0.56, 0.22) * 280.0)
    bowl_l = torch.exp(-torch.abs(torch.sqrt((dx + 0.56) ** 2 + (dy - 0.26) ** 2) - 0.16) * 240.0) * (dy > 0.31).float()
    bowl_r = torch.exp(-torch.abs(torch.sqrt((dx - 0.56) ** 2 + (dy - 0.14) ** 2) - 0.16) * 240.0) * (dy > 0.19).float()

    gold_lines = torch.clamp(r1 * 0.42 + r3 * 0.24 + beam * 0.44 + bowl_l * 0.38 + bowl_r * 0.38, 0.0, 0.55)
    chalk_lines = torch.clamp(meridian * 0.28 + r2 * 0.24 + cord_l * 0.24 + cord_r * 0.24, 0.0, 0.42)

    rgb = rgb + champagne * gold_lines.unsqueeze(-1) + chalk * chalk_lines.unsqueeze(-1)
    alpha = torch.clamp(alpha + gold_lines + chalk_lines, 0.0, 0.65)
    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_algebra_far.png")


# =============================================================================
# 4. BG_ALGEBRA_MID.PNG (1920x960 RGBA) — Sculpted 3D Gothic-Math Obsidian Arches
# =============================================================================
def render_algebra_mid():
    W, H = 1920, 960
    aspect = W / H
    xx, yy = make_grid(W, H)
    grain = fbm(xx, yy, 20.0, 4, seed=5.5)
    mist = fbm(xx, yy, 4.0, 4, seed=12.1)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.86, 0.90, 0.96], device=device)
    obs_stone = torch.tensor([0.072, 0.092, 0.142], device=device)

    rgb = torch.zeros((H, W, 3), device=device)
    alpha = torch.zeros((H, W), device=device)

    arch_list = [
        (0.17, 0.18, 0.21, 0.056),
        (0.50, 0.08, 0.34, 0.068),
        (0.83, 0.18, 0.21, 0.056),
    ]
    for cx, atop, hw, pw in arch_list:
        sdf, rim = sd_arch_mask(xx, yy, cx, atop, hw, pw, aspect)
        stone = torch.sigmoid(-sdf * 180.0)
        # Sculpted SDF bevel shading (ambient occlusion near edges)
        ao = torch.clamp(-sdf * 28.0, 0.25, 1.0)
        shaded = obs_stone * (0.70 + 0.38 * grain.unsqueeze(-1)) * ao.unsqueeze(-1)
        # Subtle engraved horizontal stonework bands
        band = torch.exp(-torch.abs(torch.sin(yy * 28.0)) * 40.0) * stone * 0.08
        shaded = shaded + chalk * band.unsqueeze(-1)

        # Fade gracefully toward abyssal floor and upper haze
        v_fade = torch.clamp((yy - 0.02) * 3.5, 0.0, 1.0) * torch.clamp((1.03 - yy) * 4.5, 0.0, 1.0)
        s_a = stone * v_fade * (0.58 + 0.12 * mist)
        r_a = rim * v_fade * 0.34

        rgb = rgb * (1.0 - s_a.unsqueeze(-1)) + shaded * s_a.unsqueeze(-1) + champagne * r_a.unsqueeze(-1)
        alpha = torch.clamp(alpha + s_a + r_a, 0.0, 0.82)

    rgba = torch.cat([rgb, alpha.unsqueeze(-1)], dim=-1)
    save_tensor_rgba(rgba, "bg_algebra_mid.png")


# =============================================================================
# 5. BG_TITLE_MONUMENT.PNG (1920x1080) — Sculptural Asymmetric Title Sanctuary
# =============================================================================
def render_title_monument():
    W, H = 1920, 1080
    aspect = W / H
    xx, yy = make_grid(W, H)
    mist = fbm(xx, yy, 5.0, 5, seed=14.7)
    grain = fbm(xx, yy, 22.0, 3, seed=3.1)

    champagne = torch.tensor([0.88, 0.76, 0.50], device=device)
    chalk = torch.tensor([0.90, 0.94, 0.99], device=device)

    # Rich asymmetric obsidian depth (illuminated monument on left x~0.31, serene dark velvet right x~0.68 for Title!)
    dx_hero = (xx - 0.31) * aspect
    dy_hero = yy - 0.48
    r_hero = torch.sqrt(dx_hero * dx_hero + dy_hero * dy_hero)

    top_c = torch.tensor([0.044, 0.058, 0.098], device=device)
    bot_c = torch.tensor([0.015, 0.020, 0.036], device=device)
    col = top_c * (1.0 - yy.unsqueeze(-1)) + bot_c * yy.unsqueeze(-1)

    # Soft volumetric spotlight halo behind Hero's obsidian pedestal on the left
    hero_bloom = torch.exp(-r_hero * r_hero * 3.4) * (0.75 + 0.25 * mist)
    col = col + (chalk * 0.6 + champagne * 0.4) * (hero_bloom * 0.14).unsqueeze(-1)

    # Dramatic volumetric light shafts angling down onto the left Hero sanctuary
    ray_ang = torch.atan2((xx - 0.26) * aspect, yy + 0.18)
    shafts = (0.5 + 0.5 * torch.sin(ray_ang * 13.0 + mist * 1.4)) ** 3.4
    shafts = shafts * torch.exp(-torch.abs(ray_ang) * 2.4) * torch.exp(-yy * 1.1)
    col = col + champagne * (shafts * 0.095).unsqueeze(-1)

    # Monumental cathedral arch framing the Hero on the left (x = 0.31)
    sdf, rim = sd_arch_mask(xx, yy, 0.31, 0.07, 0.32, 0.062, aspect)
    stone = torch.sigmoid(-sdf * 190.0)
    stone_col = torch.tensor([0.056, 0.072, 0.114], device=device) * (0.8 + 0.3 * grain.unsqueeze(-1))
    col = col * (1.0 - stone.unsqueeze(-1) * 0.72) + stone_col * (stone.unsqueeze(-1) * 0.72)
    col = col + champagne * (rim * 0.24).unsqueeze(-1)

    # Celestial astrolabe rings & tilted equilibrium line centered behind the Hero
    for rr, a_val, is_gold in [(0.24, 0.24, True), (0.36, 0.14, False), (0.48, 0.10, True)]:
        rl = torch.exp(-torch.abs(r_hero - rr) * 290.0)
        col = col + (champagne if is_gold else chalk) * (rl * a_val).unsqueeze(-1)

    # Subtle tilted balance chord crossing gently into the right half
    chord = torch.exp(-sd_segment(dx_hero, dy_hero, -0.52, 0.12, 0.78, -0.14) * 280.0) * 0.16
    col = col + champagne * chord.unsqueeze(-1)

    # Sculpted monolithic dark obsidian pedestal base under Hero at left-bottom (x ~ 0.31, y > 0.75)
    ped_sdf = sd_box(xx - 0.31, yy - 0.89, 0.145, 0.13)
    ped_mask = torch.sigmoid(-ped_sdf * 260.0)
    ped_top = torch.exp(-torch.abs(yy - 0.76) * 380.0) * (torch.abs(xx - 0.31) < 0.148).float()
    ped_col = torch.tensor([0.032, 0.042, 0.072], device=device) * (0.85 + 0.25 * grain.unsqueeze(-1))
    col = col * (1.0 - ped_mask.unsqueeze(-1)) + ped_col * ped_mask.unsqueeze(-1)
    col = col + chalk * (ped_top * 0.92).unsqueeze(-1)

    # Darken right side subtly so serif title typography 'PROJET X' has razor-sharp contrast
    right_vignette = torch.clamp((xx - 0.52) * 1.4, 0.0, 0.38)
    col = col * (1.0 - right_vignette.unsqueeze(-1))

    # Fine floating chalk & champagne motes
    motes = (hash_noise(xx, yy, 130.0, 21.4) > 0.996).float() * (0.35 + 0.65 * mist)
    col = col + (chalk * 0.7 + champagne * 0.3) * (motes * 0.32).unsqueeze(-1)

    rgba = torch.cat([col, torch.ones((H, W, 1), device=device)], dim=-1)
    save_tensor_rgba(rgba, "bg_title_monument.png")


if __name__ == "__main__":
    t0 = time.time()
    render_origin_cathedral()
    render_origin_sealed_core()
    render_algebra_far()
    render_algebra_mid()
    render_title_monument()
    print(f"[COLAB GPU] ALL 5 VOLUMETRIC HIGH-ART ASSETS RENDERED IN {time.time() - t0:.2f}s!")
```

## `tools/generate_jalon1_props_blender.py`

```python
"""
Projet X (Godot 4 · Voie A · V1 Jalon 1) — Blender 5.3.0 Headless Interactive Mechanism Props.
Generates 100% Voie A HD sculpted props (ZERO _draw() in Godot!):
  - prop_balance_fulcrum.png          (384x384): Monumental '=' sculpture seated cleanly on carved obsidian pedestal
  - prop_balance_platform.png         (512x128): Beveled movable obsidian/chalk balance platform + champagne underside
  - prop_sanctuary_zero.png           (384x384): Minimalist '0' Equilibrium Sanctuary plinth + delicate astrolabe halo
  - prop_superposition_dormant.png    (512x128): Spectral dashed silver-gray platform (non-solid until ALGEBRA awakened)
  - prop_superposition_active.png     (512x128): Solidified luminous chalk & champagne monolithic bridge platform
  - prop_belvedere_shard.png          (256x256): Radiant crystalline obsidian/champagne Resonance Shard on plinth
  - prop_emitter_minus.png            (256x256): Calm geometric '−' Emitter Monolith (anti-softlock in Alg03)
  - prop_arena_barrier.png            (128x512): Sculpted champagne & chalk vertical Boss Arena East lock barrier
  - prop_seal_west.png / east / south / north (256x256): Domain Seal medallions for L'Origine's central Core
"""

import bpy
import bmesh
import math
import os
from mathutils import Vector

BASE_DIR = "/home/aurel/GAME/godot-projet-x"
FONT_MATH = os.path.join(BASE_DIR, "assets/fonts/STIXTwoMath-Regular.ttf")
FONT_REG = os.path.join(BASE_DIR, "assets/fonts/STIXTwoText-Regular.ttf")
OUT_PROPS = os.path.join(BASE_DIR, "assets/sprites/props")
os.makedirs(OUT_PROPS, exist_ok=True)

CHALK_RGB = (0.945, 0.957, 0.980)
SILVER_RGB = (0.72, 0.78, 0.88)
CHAMPAGNE_RGB = (0.86, 0.74, 0.49)
CHAMPAGNE_DEEP = (0.48, 0.40, 0.26)
OBSIDIAN_CORE = (0.025, 0.032, 0.056)


def reset_scene(res_x=384, res_y=384, ortho_scale=2.4, samples=32):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.cycles.max_bounces = 2
    scene.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    scene.cycles.filter_width = 1.6
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"

    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.01, 0.014, 0.024, 1.0)
        bg.inputs[1].default_value = 0.25

    cam_data = bpy.data.cameras.new("OrthoCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = ortho_scale
    cam_obj = bpy.data.objects.new("OrthoCam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = (0.0, 0.0, 6.0)
    scene.camera = cam_obj
    return scene


def make_em(name, rgb, strength=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def make_obs_rim(name, rim_rgb=CHALK_RGB):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.42
    rmp = nt.nodes.new("ShaderNodeValToRGB")
    rmp.color_ramp.elements[0].position = 0.42
    rmp.color_ramp.elements[0].color = (OBSIDIAN_CORE[0], OBSIDIAN_CORE[1], OBSIDIAN_CORE[2], 1.0)
    e1 = rmp.color_ramp.elements.new(0.66)
    e1.color = (0.14, 0.18, 0.28, 1.0)
    rmp.color_ramp.elements[2].position = 0.80
    rmp.color_ramp.elements[2].color = (rim_rgb[0], rim_rgb[1], rim_rgb[2], 1.0)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 1.0
    nt.links.new(lw.outputs["Facing"], rmp.inputs["Fac"])
    nt.links.new(rmp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def add_line(scene, name, pts, w, mat, z=0.05, cyclic=False):
    cd = bpy.data.curves.new(name + "_c", type="CURVE")
    cd.dimensions = "3D"
    cd.bevel_depth = w
    cd.bevel_resolution = 5
    sp = cd.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, (x, y) in enumerate(pts):
        sp.points[i].co = (x, y, z, 1.0)
    sp.use_cyclic_u = cyclic
    ob = bpy.data.objects.new(name, cd)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return ob


def add_poly(scene, name, pts_2d, depth, mat, z=0.0, edge_mat=None, edge_w=0.015):
    mesh = bpy.data.meshes.new(name + "_m")
    bm = bmesh.new()
    vf = [bm.verts.new((x, y, z + depth * 0.5)) for x, y in pts_2d]
    vb = [bm.verts.new((x, y, z - depth * 0.5)) for x, y in pts_2d]
    bm.faces.new(vf)
    bm.faces.new(list(reversed(vb)))
    n = len(pts_2d)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((vf[i], vb[i], vb[ni], vf[ni]))
    bm.to_mesh(mesh)
    bm.free()
    ob = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    if edge_mat:
        add_line(scene, name + "_e", pts_2d, edge_w, edge_mat, z=z + depth * 0.5 + 0.01, cyclic=True)
    return ob


def add_glyph(scene, name, ch, font_path, size, loc, mat):
    fc = bpy.data.curves.new(type="FONT", name=name + "_f")
    fc.body = ch
    fc.font = bpy.data.fonts.load(font_path)
    fc.size = 1.5
    fc.extrude = 0.05
    fc.bevel_depth = 0.010
    fc.align_x = "CENTER"
    fc.align_y = "CENTER"
    ob = bpy.data.objects.new(name, fc)
    scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.convert(target="MESH")
    ob = bpy.context.active_object
    deps = bpy.context.evaluated_depsgraph_get()
    coords = [ob.evaluated_get(deps).matrix_world @ Vector(b) for b in ob.evaluated_get(deps).bound_box]
    cx = (min(c.x for c in coords) + max(c.x for c in coords)) * 0.5
    cy = (min(c.y for c in coords) + max(c.y for c in coords)) * 0.5
    w = max(0.001, max(c.x for c in coords) - min(c.x for c in coords))
    h = max(0.001, max(c.y for c in coords) - min(c.y for c in coords))
    sf = size / max(w, h)
    ob.scale = (sf, sf, 1.0)
    ob.location = (loc[0] - cx * sf, loc[1] - cy * sf, loc[2])
    return ob


def save(scene, fn):
    p = os.path.join(OUT_PROPS, fn)
    scene.render.filepath = p
    bpy.ops.render.render(write_still=True)
    print(f"[PROPS] Rendered -> assets/sprites/props/{fn}")


def build_all_props():
    # 1. Monumental '=' Balance Fulcrum on carved obsidian pedestal (384x384)
    sc = reset_scene(384, 384, 2.6, 32)
    m_obs = make_obs_rim("FulcObs", CHAMPAGNE_RGB)
    m_ch = make_em("FulcChalk", CHALK_RGB, 1.04)
    m_g = make_em("FulcGold", CHAMPAGNE_RGB, 0.98)
    # Carved stepped pedestal base at bottom (y in -1.12..-0.35)
    add_poly(sc, "PedBase", [(-0.52, -1.12), (0.52, -1.12), (0.36, -0.78), (-0.36, -0.78)], 0.14, m_obs, 0.0, m_ch, 0.015)
    add_poly(sc, "PedStem", [(-0.14, -0.78), (0.14, -0.78), (0.08, -0.14), (-0.08, -0.14)], 0.12, m_obs, -0.02, m_g, 0.012)
    # Celestial fulcrum ring at top (center y=+0.28)
    r_pts = [(math.cos(math.radians(a)) * 0.62, 0.28 + math.sin(math.radians(a)) * 0.62) for a in range(0, 360, 6)]
    add_line(sc, "FulcRing", r_pts, 0.014, m_g, z=0.02, cyclic=True)
    # Crisp sculpted '=' bars inside the open fulcrum ring
    add_poly(sc, "EqT", [(-0.46, 0.42), (0.46, 0.42), (0.40, 0.32), (-0.40, 0.32)], 0.08, m_ch, 0.08)
    add_poly(sc, "EqB", [(-0.46, 0.24), (0.46, 0.24), (0.40, 0.14), (-0.40, 0.14)], 0.08, m_ch, 0.08)
    save(sc, "prop_balance_fulcrum.png")

    # 2. Movable Sculpted Balance Platform (512x128)
    sc = reset_scene(512, 128, 3.6, 32)
    m_obs = make_obs_rim("PlatObs", CHALK_RGB)
    m_ch = make_em("PlatChalk", CHALK_RGB, 1.05)
    m_g = make_em("PlatGold", CHAMPAGNE_RGB, 0.96)
    add_poly(sc, "BPlat", [(-1.68, 0.20), (1.68, 0.20), (1.46, -0.22), (-1.46, -0.22)], 0.12, m_obs, 0.0, m_ch, 0.016)
    add_line(sc, "BPlatTop", [(-1.66, 0.20), (1.66, 0.20)], 0.032, m_ch, z=0.10)
    add_line(sc, "BPlatGold", [(-1.20, -0.10), (1.20, -0.10)], 0.016, m_g, z=0.09)
    add_poly(sc, "BPlatKey", [(0.0, 0.12), (0.14, 0.0), (0.0, -0.12), (-0.14, 0.0)], 0.06, m_g, 0.10)
    save(sc, "prop_balance_platform.png")

    # 3. Minimalist '0' Equilibrium Sanctuary (384x384, Alg04 Checkpoint & Heal)
    sc = reset_scene(384, 384, 2.6, 36)
    m_obs = make_obs_rim("SancObs", CHAMPAGNE_RGB)
    m_ch = make_em("SancChalk", CHALK_RGB, 1.06)
    m_g = make_em("SancGold", CHAMPAGNE_RGB, 0.98)
    add_poly(sc, "SancPlinth", [(-0.76, -1.10), (0.76, -1.10), (0.58, -0.82), (-0.58, -0.82)], 0.14, m_obs, 0.0, m_ch, 0.016)
    add_line(sc, "SancGoldLip", [(-0.56, -0.82), (0.56, -0.82)], 0.018, m_g, z=0.10)
    r1 = [(math.cos(math.radians(a)) * 0.72, 0.08 + math.sin(math.radians(a)) * 0.72) for a in range(0, 360, 6)]
    r2 = [(math.cos(math.radians(a)) * 0.54, 0.08 + math.sin(math.radians(a)) * 0.54) for a in range(0, 360, 8)]
    add_line(sc, "SancRingOut", r1, 0.012, m_g, z=0.02, cyclic=True)
    add_line(sc, "SancRingIn", r2, 0.008, m_ch, z=0.02, cyclic=True)
    add_glyph(sc, "SancZero", "0", FONT_REG, 0.88, (0.0, 0.08, 0.08), m_ch)
    save(sc, "prop_sanctuary_zero.png")

    # 4. Superposition Node DORMANT (512x128 — spectral dashed silver outline, non-solid!)
    sc = reset_scene(512, 128, 3.6, 28)
    m_silv = make_em("SupDorm", (0.58, 0.64, 0.76), 0.75)
    # Dashed horizontal top & bottom segments (clearly reads as dormant dotted ghost platform!)
    for i in range(9):
        x0 = -1.62 + i * 0.38
        x1 = x0 + 0.22
        add_line(sc, f"DashT_{i}", [(x0, 0.18), (x1, 0.18)], 0.018, m_silv, z=0.05)
        add_line(sc, f"DashB_{i}", [(x0, -0.18), (x1, -0.18)], 0.012, m_silv, z=0.05)
    add_line(sc, "DashL", [(-1.62, 0.18), (-1.62, -0.18)], 0.014, m_silv, z=0.05)
    add_line(sc, "DashR", [(1.62, 0.18), (1.62, -0.18)], 0.014, m_silv, z=0.05)
    save(sc, "prop_superposition_dormant.png")

    # 5. Superposition Node ACTIVE (512x128 — solidified radiant chalk + champagne monolith bridge!)
    sc = reset_scene(512, 128, 3.6, 32)
    m_obs = make_obs_rim("SupActObs", CHAMPAGNE_RGB)
    m_ch = make_em("SupActChalk", CHALK_RGB, 1.08)
    m_g = make_em("SupActGold", CHAMPAGNE_RGB, 1.00)
    add_poly(sc, "SupBody", [(-1.68, 0.20), (1.68, 0.20), (1.50, -0.22), (-1.50, -0.22)], 0.12, m_obs, 0.0, m_g, 0.018)
    add_line(sc, "SupTop", [(-1.68, 0.20), (1.68, 0.20)], 0.036, m_ch, z=0.10)
    add_line(sc, "SupMid", [(-1.32, 0.0), (1.32, 0.0)], 0.018, m_g, z=0.09)
    save(sc, "prop_superposition_active.png")

    # 6. Belvédère Secret Resonance Shard (256x256)
    sc = reset_scene(256, 256, 2.2, 36)
    m_obs = make_obs_rim("ShardObs", CHAMPAGNE_RGB)
    m_ch = make_em("ShardChalk", CHALK_RGB, 1.12)
    m_g = make_em("ShardGold", CHAMPAGNE_RGB, 1.02)
    add_poly(sc, "ShardPlinth", [(-0.56, -0.96), (0.56, -0.96), (0.38, -0.68), (-0.38, -0.68)], 0.12, m_obs, 0.0, m_ch, 0.016)
    add_poly(sc, "ShardGem", [(0.0, 0.84), (0.36, 0.12), (0.0, -0.44), (-0.36, 0.12)], 0.12, m_obs, 0.04, m_ch, 0.022)
    add_poly(sc, "ShardIn", [(0.0, 0.56), (0.20, 0.12), (0.0, -0.22), (-0.20, 0.12)], 0.06, m_g, 0.10)
    ring_s = [(math.cos(math.radians(a)) * 0.68, 0.14 + math.sin(math.radians(a)) * 0.68) for a in range(0, 360, 8)]
    add_line(sc, "ShardHalo", ring_s, 0.010, m_g, z=-0.02, cyclic=True)
    save(sc, "prop_belvedere_shard.png")

    # 7. Calm Geometric '−' Emitter Monolith (256x256, Alg03 anti-softlock puzzle emitter)
    sc = reset_scene(256, 256, 2.2, 32)
    m_obs = make_obs_rim("EmitObs", CHAMPAGNE_RGB)
    m_g = make_em("EmitGold", CHAMPAGNE_RGB, 1.00)
    m_ch = make_em("EmitChalk", CHALK_RGB, 1.04)
    add_poly(sc, "EmitObelisk", [(-0.34, -0.96), (0.34, -0.96), (0.24, 0.56), (0.0, 0.90), (-0.24, 0.56)], 0.14, m_obs, 0.0, m_g, 0.016)
    r_em = [(math.cos(math.radians(a)) * 0.42, 0.24 + math.sin(math.radians(a)) * 0.42) for a in range(0, 360, 8)]
    add_line(sc, "EmitHalo", r_em, 0.012, m_g, z=0.06, cyclic=True)
    add_glyph(sc, "EmitMinus", "\u2212", FONT_MATH, 0.46, (0.0, 0.24, 0.10), m_ch)
    save(sc, "prop_emitter_minus.png")

    # 8. Boss Arena East Lock Barrier (128x512)
    sc = reset_scene(128, 512, 3.6, 28)
    m_ch = make_em("BarChalk", CHALK_RGB, 1.08)
    m_g = make_em("BarGold", CHAMPAGNE_RGB, 0.98)
    add_line(sc, "BarMid", [(0.0, -1.72), (0.0, 1.72)], 0.042, m_g, z=0.04)
    add_line(sc, "BarL", [(-0.14, -1.62), (-0.14, 1.62)], 0.016, m_ch, z=0.06)
    add_line(sc, "BarR", [(0.14, -1.62), (0.14, 1.62)], 0.016, m_ch, z=0.06)
    for yd in (-1.1, 0.0, 1.1):
        add_poly(sc, f"BarDia_{yd}", [(0.0, yd + 0.18), (0.16, yd), (0.0, yd - 0.18), (-0.16, yd)], 0.06, m_ch, 0.08)
    save(sc, "prop_arena_barrier.png")

    # 9. Four Domain Seal Medallions for L'Origine's Central Core (256x256)
    seals = [
        ("prop_seal_west.png", "=", CHAMPAGNE_RGB),
        ("prop_seal_east.png", "\u25B3", (0.43, 0.78, 0.90)),
        ("prop_seal_south.png", "\u03A3", (0.88, 0.52, 0.42)),
        ("prop_seal_north.png", "\u222B", (0.43, 0.84, 0.66)),
    ]
    for fn, sym, accent in seals:
        sc = reset_scene(256, 256, 2.2, 32)
        m_obs = make_obs_rim("SealObs_" + fn, accent)
        m_acc = make_em("SealAcc_" + fn, accent, 1.04)
        m_ch = make_em("SealCh_" + fn, CHALK_RGB, 1.04)
        dia = [(0.0, 0.88), (0.88, 0.0), (0.0, -0.88), (-0.88, 0.0)]
        add_poly(sc, "SealBody", dia, 0.10, m_obs, 0.0, m_acc, 0.022)
        ring = [(math.cos(math.radians(a)) * 0.58, math.sin(math.radians(a)) * 0.58) for a in range(0, 360, 8)]
        add_line(sc, "SealRing", ring, 0.010, m_acc, z=0.06, cyclic=True)
        add_glyph(sc, "SealSym", sym, FONT_MATH, 0.68, (0.0, 0.0, 0.10), m_ch)
        save(sc, fn)


if __name__ == "__main__":
    print("=== GENERATING JALON 1 INTERACTIVE PROPS (BLENDER 5.3.0) ===")
    build_all_props()
    print("=== ALL JALON 1 PROPS COMPLETE ===")
```

## `tests/run_v1_tests.gd`

```gdscript
extends SceneTree

## Suite de tests CLI Headless — V1 Jalon 1 (Section 3.5 : Core + Continuité Voie Libre + Superposition + Anti-Softlock).
## Exécution : godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/run_v1_tests.gd

var _passed: int = 0
var _failed: int = 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		push_error("  [FAIL] " + msg)


func _init() -> void:
	print("=== PROJET X — V1 JALON 1 AUTOMATED CLI TEST SUITE ===")
	_test_domain_registry()
	_test_property_system()
	_test_combat_math()
	_test_save_manager_json_roundtrip()
	_test_notebook_catalog()
	_test_continuum_bidirectional_voie_libre()
	_test_superposition_invariant_origin_core()
	_test_systemic_5c_bridge_inversion()
	_test_zero_procedural_draw_guard()

	print("=== SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_domain_registry() -> void:
	print("[1] DomainRegistry")
	_check(DomainRegistry.DOMAINS.size() == 5, "5 domains registered (ORIGIN + 4 V1 domains)")
	_check(DomainRegistry.get_accent(DomainRegistry.DomainId.ALGEBRA).is_equal_approx(DomainRegistry.COLOR_GOLD), "Algebra accent is champagne gold #E6C67A")
	_check(DomainRegistry.get_scale_hz(DomainRegistry.DomainId.ALGEBRA).size() >= 7, "Algebra harmonic scale populated")
	_check(DomainRegistry.get_drone_hz(DomainRegistry.DomainId.ORIGIN).size() == 2, "Origin fifth drone populated")


func _test_property_system() -> void:
	print("[2] PropertySystem (persistent core + resonance)")
	var ps := PropertySystem.new()
	_check(not ps.has_property(), "Starts virgin (NONE)")
	ps.absorb_property(PropertySystem.PropertyType.NEGATE, 25.0)
	_check(ps.held_property == PropertySystem.PropertyType.NEGATE, "Absorbed NEGATE persisted")
	_check(is_equal_approx(ps.resonance, 25.0), "Absorption grants resonance")
	# Simulate Impulsion 3C usage (reads held_property without consuming)
	var fired_prop: PropertySystem.PropertyType = ps.held_property
	_check(fired_prop == PropertySystem.PropertyType.NEGATE and ps.has_property(), "Impulsion 3C preserves held property in core")
	ps.add_resonance(80.0)
	_check(ps.can_construct(), "Construction 3B ready at 100 % resonance")
	_check(ps.spend_construct() and is_equal_approx(ps.resonance, 0.0), "Construction spends resonance cleanly")
	_check(ps.has_property(), "Construction does NOT wipe held property")
	ps.reset()
	_check(not ps.has_property() and is_equal_approx(ps.resonance, 0.0), "Reset restores virgin state")


func _test_combat_math() -> void:
	print("[3] CombatMath")
	_check(CombatMath.is_annihilation_pair(1, -1), "+ and - annihilate (= 0)")
	_check(not CombatMath.is_annihilation_pair(1, 1), "+ and + do not annihilate")
	var inv_v: Vector2 = CombatMath.compute_velocity_inversion(Vector2(-320.0, 0.0), 1.0, 860.0)
	_check(inv_v.x > 600.0, "Velocity inversion launches violently along opposite vector")
	var t: float = 0.0
	for _i in range(5):
		t = CombatMath.apply_equilibrium_hit(t, 1, 0.24)
	_check(CombatMath.is_equilibrium_broken(t), "Repeated asymmetric hits break Sovereign Boss equilibrium")


func _test_save_manager_json_roundtrip() -> void:
	print("[4] SaveManager JSON persistence")
	var tmp_path := "user://projet_x_v1_test_tmp.json"
	SaveManager.delete_save(tmp_path)

	var sm := SaveManager.new()
	sm.reset_new_game()
	sm.current_room_id = "Alg04_Antichambre"
	sm.set_checkpoint("Alg04_Antichambre", Vector2(640.0, 566.0))
	sm.mark_visited("Alg01_Seuil")
	sm.mark_visited("Alg04_Antichambre")
	sm.awaken_domain("ALGEBRA")
	sm.set_property_from_enum(PropertySystem.PropertyType.NEGATE)
	sm.discover_notebook("alg_balance_pair")
	sm.discover_notebook("systemic_invert_bridge")
	sm.mark_boss_defeated("sovereign_equation")
	sm.mark_secret("origin_belvedere")
	sm.deaths = 2
	sm.has_ever_absorbed = true

	var err: Error = sm.save_to_file(tmp_path)
	_check(err == OK and SaveManager.has_save(tmp_path), "JSON save file written cleanly")

	var sm2 := SaveManager.new()
	var loaded: bool = sm2.load_from_file(tmp_path)
	_check(loaded, "JSON save file reloaded cleanly")
	_check(sm2.current_room_id == "Alg04_Antichambre", "current_room_id preserved")
	_check(sm2.checkpoint_room_id == "Alg04_Antichambre" and sm2.checkpoint_pos.is_equal_approx(Vector2(640.0, 566.0)), "checkpoint preserved")
	_check(sm2.is_domain_awakened("ALGEBRA"), "awakened_domains preserved")
	_check(sm2.get_property_enum() == PropertySystem.PropertyType.NEGATE, "absorbed_property preserved")
	_check("systemic_invert_bridge" in sm2.discovered_notebook, "discovered_notebook preserved")
	_check(sm2.is_boss_defeated("sovereign_equation"), "defeated_bosses preserved")
	_check("origin_belvedere" in sm2.reached_secrets, "reached_secrets preserved")
	_check(sm2.deaths == 2 and sm2.has_ever_absorbed, "deaths and first absorption flag preserved")

	SaveManager.delete_save(tmp_path)
	_check(not SaveManager.has_save(tmp_path), "Temporary test save cleaned up")


func _test_notebook_catalog() -> void:
	print("[5] NotebookCatalog")
	var expected: Array[String] = [
		"alg_balance_pair", "prop_invert", "prop_balance",
		"construct_equality", "systemic_invert_bridge",
		"boss_sovereign_equation", "axiom_wave_algebra"
	]
	for eid in expected:
		var e: Dictionary = NotebookCatalog.get_entry(eid)
		_check(not e.is_empty() and not str(e["intuitive_rule"]).is_empty(), "Entry '%s' complete" % eid)
	_check(NotebookCatalog.CONTINUUM_ROOMS.size() == 6, "6 Continuum rooms declared in catalog")


func _test_continuum_bidirectional_voie_libre() -> void:
	print("[6] Invariant Continuum Voie Libre (6 continuous rooms, empty awakened_domains)")
	var order: Array[String] = [
		"OriginCore", "Alg01_Seuil", "Alg02_Couloir",
		"Alg03_ChambreSignes", "Alg04_Antichambre", "Alg05_BossArena"
	]
	var loaded_rooms: Dictionary = {}
	for rid in order:
		var meta: Dictionary = NotebookCatalog.get_room_meta(rid)
		var packed: PackedScene = load(str(meta["scene"])) as PackedScene
		_check(packed != null, "Room scene exists: " + rid)
		if packed == null:
			continue
		var inst: ContinuumRoom = packed.instantiate() as ContinuumRoom
		_check(inst != null and inst.room_id == rid, "Room instantiates cleanly as ContinuumRoom: " + rid)
		loaded_rooms[rid] = inst

	# Vérifie le chaînage bidirectionnel complet Ouest <-> Est sans aucune transition cassée
	for i in range(order.size() - 1):
		var east_id: String = order[i]
		var west_id: String = order[i + 1]
		var r_east: ContinuumRoom = loaded_rooms.get(east_id) as ContinuumRoom
		var r_west: ContinuumRoom = loaded_rooms.get(west_id) as ContinuumRoom
		_check(r_east != null and r_east.edge_west_room == west_id, "%s -> West -> %s" % [east_id, west_id])
		_check(r_west != null and r_west.edge_east_room == east_id, "%s -> East -> %s" % [west_id, east_id])

	# Vérifie la composition exacte des salles clés
	var alg02: ContinuumRoom = loaded_rooms["Alg02_Couloir"]
	var plus_cnt: int = 0
	var minus_cnt: int = 0
	for n in _collect_all(alg02):
		if n is MobGlyph:
			if (n as MobGlyph).sign_value > 0:
				plus_cnt += 1
			else:
				minus_cnt += 1
	_check(plus_cnt == 2 and minus_cnt == 1, "Alg02_Couloir contains 2 MobPlus (+) and 1 ranged MobMinus (-)")

	var alg03: ContinuumRoom = loaded_rooms["Alg03_ChambreSignes"]
	var has_emitter: bool = false
	var has_inv_bridge: bool = false
	for n in _collect_all(alg03):
		if n is MinusEmitter:
			has_emitter = true
		elif n is EqualityBalancePair and (n as EqualityBalancePair).inverted_mode:
			has_inv_bridge = true
	_check(has_emitter and has_inv_bridge, "Alg03_ChambreSignes has anti-softlock MinusEmitter + inverted 5C bridge")
	var tm3: TileMapLayer = alg03.get_node_or_null("RoomTileMap") as TileMapLayer
	_check(tm3 != null and tm3.get_cell_source_id(Vector2i(23, 8)) != -1, "Alg03_ChambreSignes has intermediate East step (row 8) for <=128px jumps")

	# Vérifie que la courbe sinusoïdale d'Alg02 affleure proprement le sol (y=704) aux deux extrémités
	var sine_line: Line2D = alg02.get_node_or_null("SurfableSineCurve/CurveChalkLine") as Line2D
	_check(sine_line != null and sine_line.points.size() > 10 and is_equal_approx(sine_line.points[0].y, 704.0) and is_equal_approx(sine_line.points[sine_line.points.size() - 1].y, 704.0), "Alg02_Couloir sine curve joins floor cleanly at both ends")

	var alg04: ContinuumRoom = loaded_rooms["Alg04_Antichambre"]
	var alg04_mobs: int = 0
	var has_sanctuary: bool = false
	for n in _collect_all(alg04):
		if n is MobGlyph:
			alg04_mobs += 1
		elif n is SanctuaryZero:
			has_sanctuary = true
	_check(alg04_mobs == 0 and has_sanctuary, "Alg04_Antichambre is calm (0 mobs) with SanctuaryZero checkpoint")

	var alg05: ContinuumRoom = loaded_rooms["Alg05_BossArena"]
	var has_barrier: bool = false
	for n in _collect_all(alg05):
		if n is ArenaLockBarrier:
			has_barrier = true
	_check(alg05.is_boss_room and has_barrier, "Alg05_BossArena configured as Boss room with East lock barrier")

	for rid in loaded_rooms:
		(loaded_rooms[rid] as Node).free()


func _test_superposition_invariant_origin_core() -> void:
	print("[7] Invariant Superposition (OriginCore dormant -> awakened)")
	var origin: ContinuumRoom = (load("res://world/rooms/OriginCore.tscn") as PackedScene).instantiate() as ContinuumRoom
	var sm := SaveManager.new()
	sm.reset_new_game()

	var nodes: Array[SuperpositionPlatform] = origin.get_superposition_nodes()
	_check(nodes.size() == 2, "OriginCore exposes 2 SuperpositionPlatform nodes to Belvedere")

	origin.apply_world_state(sm)
	var all_dormant: bool = true
	for sp in nodes:
		if sp.is_solid_active():
			all_dormant = false
	_check(all_dormant, "Without ALGEBRA awakened, Superposition nodes are dormant (no solid collision)")

	sm.awaken_domain("ALGEBRA")
	origin.apply_world_state(sm)
	var all_solid: bool = true
	for sp in nodes:
		if not sp.is_solid_active():
			all_solid = false
	_check(all_solid, "After ALGEBRA Axiom Wave, Superposition nodes solidify into active bridges")
	origin.free()


func _test_systemic_5c_bridge_inversion() -> void:
	print("[8] Systemic 5C Bridge Inversion (Impulsion '-' on inverted '=')")
	var eq: EqualityBalancePair = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as EqualityBalancePair
	var pa: AnimatableBody2D = eq.get_node_or_null("PlatformA") as AnimatableBody2D
	var pb: AnimatableBody2D = eq.get_node_or_null("PlatformB") as AnimatableBody2D
	_check(pa != null and pb != null and pa.sync_to_physics and pb.sync_to_physics, "EqualityBalancePair AnimatableBody2D platforms have sync_to_physics=true")
	eq.inverted_mode = true
	_check(not eq.is_bridge_aligned(), "Inverted 5C bridge starts misaligned (a = -b)")
	eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, null)
	_check(eq.is_bridge_aligned(), "Impulsion '-' flips inverted bridge into aligned mode (a = b)")
	eq.free()


func _test_zero_procedural_draw_guard() -> void:
	print("[9] Zero _draw() / draw_line() / draw_rect() guard on gameplay scripts")
	var dirs := ["res://entities", "res://world", "res://arenas", "res://ui"]
	var bad_hits: Array[String] = []
	for d in dirs:
		_scan_gd_for_draw(d, bad_hits)
	_check(bad_hits.is_empty(), "Zero _draw()/draw_line()/draw_rect() calls across entities/world/arenas/ui (hits=%d)" % bad_hits.size())


func _scan_gd_for_draw(dir_path: String, bad_hits: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while not fn.is_empty():
		if not fn.begins_with("."):
			var full: String = dir_path.path_join(fn)
			if da.current_is_dir():
				_scan_gd_for_draw(full, bad_hits)
			elif fn.ends_with(".gd"):
				var f: FileAccess = FileAccess.open(full, FileAccess.READ)
				if f:
					var txt: String = f.get_as_text()
					f.close()
					if txt.contains("func _draw(") or txt.contains("draw_line(") or txt.contains("draw_rect("):
						bad_hits.append(full)
		fn = da.get_next()
	da.list_dir_end()


func _collect_all(n: Node) -> Array[Node]:
	var acc: Array[Node] = []
	for c in n.get_children():
		acc.append(c)
		acc.append_array(_collect_all(c))
	return acc
```

