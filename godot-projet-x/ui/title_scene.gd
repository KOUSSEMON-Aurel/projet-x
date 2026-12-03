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
