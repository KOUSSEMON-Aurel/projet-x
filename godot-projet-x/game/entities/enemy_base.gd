class_name EnemyBase
extends Node2D

## Classe mère des anomalies géométriques & Boss (ZÉRO barre de vie UI flottante).
## v3.0 Édition Animation vs. Math :
## - Corps sombres obsidienne pleins + doubles tracés lumineux (glow + trait épais en 1 draw call)
## - Yeux expressifs (visée, froncement télégraphe, choc contre-math, spirales/× étourdis)
## - Glyphes calligraphiques STIXTwoMath + jauges 4D w diégétiques + auras optiques Blender
## - Signal `math_callout` pour popups d'équations flottantes (`−π!`, `×i ↻ 90°`, `0 = 0`, etc.)

signal math_callout(world_pos: Vector2, text: String, col: Color, major: bool)

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const MATH_FONT: Font = preload("res://assets/fonts/STIXTwoMath-Regular.ttf")

const TEX_BOSS_AURA := "res://game/assets/optical/vfx_boss_aura.png"
const TEX_PORTAL_VORTEX := "res://game/assets/optical/vfx_portal_vortex.png"
const TEX_IMPACT_STAR := "res://game/assets/optical/vfx_impact_star.png"
const TEX_ANNIHILATION := "res://game/assets/optical/vfx_annihilation_zero.png"
const TEX_TESSERACT_CRYSTAL := "res://game/assets/optical/sculpture_tesseract_crystal.png"

const COL_AMBER := Color(1.00, 0.369, 0.188, 0.98)
const COL_AMBER_HOT := Color(1.00, 0.678, 0.380, 1.0)
const COL_CRIMSON := Color(0.56, 0.16, 0.24, 0.86)
const COL_SCAR := Color(0.24, 0.28, 0.36, 0.28)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.98)
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.66)
const COL_CPLX := Color(0.784, 0.659, 0.941, 0.96)
const COL_ANA := Color(0.431, 0.839, 0.659, 0.96)
const COL_TRI := Color(0.431, 0.776, 0.902, 0.96)
const COL_VOID := Color(0.014, 0.018, 0.036, 0.94)
const COL_OBSIDIAN := Color(0.042, 0.056, 0.105, 0.95)
const COL_OBSIDIAN_WARM := Color(0.095, 0.042, 0.068, 0.95)
const COL_EYE_PUPIL := Color(0.025, 0.032, 0.065, 0.98)

var _opt_tex_cache: Dictionary = {}

var id: String = ""
var enemy_type: String = ""
var is_boss: bool = false
var hp: int = 100
var max_hp: int = 100
var k_plane: int = 0
var radius: float = 42.0
var spawn_pos := Vector2.ZERO
var velocity := Vector2.ZERO
var alive: bool = true

var state: String = "patrol"
var state_timer: float = 0.0
var cooldown: float = 1.1
var telegraph_t: float = 0.0
var telegraph_dur: float = 0.45
var engage_grace: float = 0.48
var _was_in_range: bool = false
var stun_timer: float = 0.0
var flash_timer: float = 0.0
var flash_frames_left: int = 0
var recoil_off := Vector2.ZERO
var recoil_vel := Vector2.ZERO
var windup_off := Vector2.ZERO
var squash_val: float = 0.0
var squash_vel: float = 0.0
var hitstop_timer: float = 0.0
var math_counter_flash: float = 0.0
var time_acc: float = 0.0
var armor_mult: float = 1.0

# 4D (utilisé par Sentinelle-Tesseract, Colosse-Tesseract & Boss Final)
var uses_w_slice: bool = false
var current_w: float = 0.0
var w_locked: bool = false
var w_lock_alpha: float = 1.0
var _last_hero_w: float = 0.0

# Lien d'égalité [ = ]
var linked_partner: EnemyBase = null
var link_timer: float = 0.0

var hub: Node = null
var hero_ref: GameHero = null
var central_batched: bool = false
var _redraw_tick: int = 0
var _was_visible: bool = false

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _glow_pts := PackedVector2Array()
var _glow_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()
var _poly3 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _poly4 := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _poly_ring := PackedVector2Array()


func _exit_tree() -> void:
	_opt_tex_cache.clear()


func _get_optical_tex(path: String) -> Texture2D:
	if _opt_tex_cache.has(path):
		return _opt_tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var loaded: Resource = ResourceLoader.load(path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	_opt_tex_cache[path] = tex
	return tex


func setup_entity(eid: String, pos: Vector2, pk: int, cfg: Dictionary) -> void:
	id = eid
	spawn_pos = pos
	global_position = pos
	k_plane = clampi(pk, -1, 1)
	z_index = 5
	_apply_config(cfg)
	# v3.0 : chaque ennemi visible (2..5 à l'écran, frustum-culled par MainGame) rend sa propre
	# silhouette AvM (polygones obsidienne + glow/fg 1 draw call + yeux + glyphes STIXTwoMath).
	central_batched = false
	reset_entity()


func _apply_config(_cfg: Dictionary) -> void:
	pass


func reset_entity() -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	alive = true
	visible = true
	state = "patrol"
	state_timer = 0.0
	cooldown = 1.1
	telegraph_t = 0.0
	telegraph_dur = 0.45
	_was_in_range = false
	stun_timer = 0.0
	flash_timer = 0.0
	flash_frames_left = 0
	recoil_off = Vector2.ZERO
	recoil_vel = Vector2.ZERO
	windup_off = Vector2.ZERO
	squash_val = 0.0
	squash_vel = 0.0
	hitstop_timer = 0.0
	math_counter_flash = 0.0
	linked_partner = null
	link_timer = 0.0
	armor_mult = 1.0
	_redraw_tick = 0
	_was_visible = false
	reset_physics_interpolation()
	if not central_batched:
		queue_redraw()


func is_alive() -> bool:
	return alive and hp > 0


func trigger_hitstop(sec: float) -> void:
	hitstop_timer = maxf(hitstop_timer, sec)


func can_be_hit_on_k(pk: int) -> bool:
	return alive and pk == k_plane


func get_telegraph_u() -> float:
	if telegraph_t <= 0.0 or telegraph_dur <= 0.001:
		return 0.0
	return clampf(1.0 - (telegraph_t / telegraph_dur), 0.0, 1.0)


func _emit_callout(text: String, col: Color = COL_GOLD, major: bool = false, offset: Vector2 = Vector2(0.0, -52.0)) -> void:
	math_callout.emit(global_position + offset, text, col, major)


func _begin_telegraph(dur: float, world_sfx: bool = true, sfx_db: float = -4.6) -> void:
	telegraph_dur = maxf(0.12, dur)
	telegraph_t = telegraph_dur
	state_timer = telegraph_dur
	if hub:
		if is_boss or not world_sfx:
			hub.call("play_sfx", "telegraph", sfx_db)
		else:
			hub.call("play_world_sfx", "telegraph", global_position, sfx_db)


func _clear_telegraph() -> void:
	telegraph_t = 0.0


func _check_approach_grace(dist: float, engage_r: float) -> bool:
	## Garantit un délai juste à l'approche du joueur (zéro tir instantané à l'entrée en portée).
	if dist <= engage_r:
		if not _was_in_range:
			_was_in_range = true
			cooldown = maxf(cooldown, engage_grace)
		return true
	_was_in_range = false
	return false


func take_damage(raw_dmg: int, from_dir: Vector2, is_math: bool = false, bypass_armor: bool = false, propagate_link: bool = true) -> int:
	if not alive:
		return 0
	var mult: float = 1.0 if bypass_armor else armor_mult
	if uses_w_slice:
		mult *= (1.6 if w_locked else 0.38)
	var dmg: int = maxi(1, int(round(float(raw_dmg) * mult)))
	hp = maxi(0, hp - dmg)
	flash_timer = 0.095 if is_math else 0.060
	flash_frames_left = 2
	var rd: Vector2 = from_dir.normalized() if from_dir.length_squared() > 0.001 else Vector2.RIGHT
	var recoil_impulse: float = (220.0 if is_math else 145.0) if is_boss else (420.0 if is_math else 285.0)
	recoil_vel += rd * recoil_impulse
	squash_vel += (2.1 if is_math else 1.4) if is_boss else (4.2 if is_math else 2.8)
	if is_math:
		math_counter_flash = 0.72
	if not is_boss:
		velocity += rd * (150.0 if stun_timer > 0.0 else 78.0)
	trigger_hitstop(0.065 if is_math else 0.035)
	if hub:
		hub.call("on_enemy_damaged", self, dmg, is_math)

	# Transfert de dégâts du lien [ = ]
	if propagate_link and link_timer > 0.0 and is_instance_valid(linked_partner) and linked_partner.is_alive():
		linked_partner.take_damage(dmg, Vector2.ZERO, true, true, false)

	if hp <= 0:
		_on_defeated()
	if not central_batched:
		queue_redraw()
	return dmg


func apply_operator(kind: String, dir: Vector2, _hit_pos: Vector2) -> bool:
	## Retourne true si l'opérateur a un effet sur cette entité (surchargé pour les contres dédiés).
	if not alive:
		return false
	match kind:
		"minus":
			apply_stun(1.15)
			take_damage(42, dir, true, true)
			_emit_callout("−x!", COL_GOLD, false)
			if hub:
				if is_boss:
					hub.call("play_sfx", "invert", -3.0)
				else:
					hub.call("play_world_sfx", "invert", global_position, -3.0)
			return true
		"mul2":
			armor_mult = maxf(armor_mult, 1.35)
			apply_stun(0.75)
			take_damage(32, dir, true, true)
			_emit_callout("×2!", COL_GOLD, false)
			return true
		"div2":
			armor_mult = maxf(1.22, armor_mult)
			take_damage(34, dir, true, true)
			_emit_callout("÷2", COL_TRI, false)
			return true
		"plus":
			take_damage(26, dir, true, false)
			_emit_callout("+1", COL_ANA, false)
			return true
		"equal":
			if hub:
				hub.call("register_equal_link_hit", self)
			take_damage(18, dir, true, false)
			_emit_callout("a = b", COL_GOLD, false)
			return true
	return false


func apply_complex_rotation(_center: Vector2) -> bool:
	return false


func apply_stun(sec: float) -> void:
	stun_timer = maxf(stun_timer, sec)
	_clear_telegraph()
	windup_off = Vector2.ZERO
	state = "stunned"
	state_timer = stun_timer
	if not central_batched:
		queue_redraw()


func _on_defeated() -> void:
	if not alive:
		return
	alive = false
	visible = false
	_clear_telegraph()
	windup_off = Vector2.ZERO
	linked_partner = null
	link_timer = 0.0
	if hub:
		hub.call("on_enemy_defeated", self)


func step_entity(sim_delta: float, hero_k: int, w_val: float, redraw_ok: bool) -> void:
	if not alive:
		return
	_last_hero_w = w_val
	if link_timer > 0.0:
		link_timer = maxf(0.0, link_timer - sim_delta)
		if link_timer <= 0.0:
			linked_partner = null
	if flash_timer > 0.0:
		flash_timer = maxf(0.0, flash_timer - sim_delta)
	if flash_frames_left > 0:
		flash_frames_left -= 1

	# Ressort amorti du 2nd ordre pour recul d'impact + squash organique
	var max_rec: float = 12.0 if is_boss else 20.0
	recoil_vel += (-340.0 * recoil_off - 24.0 * recoil_vel) * sim_delta
	recoil_off += recoil_vel * sim_delta
	if recoil_off.length_squared() > max_rec * max_rec:
		recoil_off = recoil_off.normalized() * max_rec
	squash_vel += (-230.0 * squash_val - 20.0 * squash_vel) * sim_delta
	var sq_lim: float = 0.11 if is_boss else 0.24
	squash_val = clampf(squash_val + squash_vel * sim_delta, -sq_lim, sq_lim * 1.15)
	if telegraph_t <= 0.0 and windup_off.length_squared() > 0.01:
		windup_off = windup_off.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * sim_delta))

	if math_counter_flash > 0.0:
		math_counter_flash = maxf(0.0, math_counter_flash - sim_delta)
	if hitstop_timer > 0.0:
		hitstop_timer = maxf(0.0, hitstop_timer - sim_delta)
		return

	time_acc += sim_delta
	if uses_w_slice:
		var dw: float = absf(w_val - current_w)
		w_locked = dw <= 0.30
		w_lock_alpha = 1.0 if w_locked else clampf(1.0 - (dw - 0.30) * 1.1, 0.30, 0.78)

	var same_k: bool = (k_plane == hero_k)
	modulate.a = (1.0 if same_k else 0.34) * (w_lock_alpha if uses_w_slice else 1.0)

	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - sim_delta)
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * sim_delta))
		if not is_boss:
			global_position += velocity * sim_delta
		_step_while_stunned(sim_delta)
		if stun_timer <= 0.0:
			state = "patrol"
			cooldown = maxf(cooldown, 0.45)
	else:
		_step_ai(sim_delta, same_k)

	_redraw_tick += 1
	var just_became_visible: bool = visible and not _was_visible
	_was_visible = visible
	if not central_batched and visible:
		var mob_tick_ok: bool = (not is_boss) and (flash_frames_left > 0 or ((_redraw_tick % 3) == 0))
		if redraw_ok or just_became_visible or mob_tick_ok:
			queue_redraw()


func _step_while_stunned(_dt: float) -> void:
	pass


func _step_ai(_dt: float, _same_k: bool) -> void:
	pass


# ------------------------------------------------------------------------------
# BOÎTE À OUTILS VECTORIELLE & ANIMATION VS. MATH (0 ALLOCATION PAR FRAME)
# ------------------------------------------------------------------------------
func _clear_draw_buffers() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_glow_pts.clear()
	_glow_col.clear()
	_fg_pts.clear()
	_fg_col.clear()


func _begin_draw_xform() -> bool:
	var off := get_visual_offset()
	var sx := get_visual_scale_x()
	var sy := get_visual_scale_y()
	var use_xform: bool = off.length_squared() > 0.01 or absf(sx - 1.0) > 0.004 or absf(sy - 1.0) > 0.004
	if use_xform:
		draw_set_transform(off, 0.0, Vector2(sx, sy))
	return use_xform


func _end_draw_xform(use_xform: bool) -> void:
	if use_xform:
		draw_set_transform(Vector2.ZERO)


func _get_look_dir_local() -> Vector2:
	if is_instance_valid(hero_ref):
		var d: Vector2 = hero_ref.get_center_global_position() - global_position
		if d.length_squared() > 4.0:
			return d.normalized()
	return Vector2.LEFT


func _push(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, c: Color) -> void:
	pts.append(a)
	pts.append(b)
	cols.append(c)


func _push_glow_fg(a: Vector2, b: Vector2, c: Color, glow_alpha: float = 0.28) -> void:
	_glow_pts.append(a)
	_glow_pts.append(b)
	_glow_col.append(Color(c.r, c.g, c.b, c.a * glow_alpha))
	_fg_pts.append(a)
	_fg_pts.append(b)
	_fg_col.append(c)


func _push_dashed(pts: PackedVector2Array, cols: PackedColorArray, a: Vector2, b: Vector2, dash_len: float, gap_len: float, c: Color, phase_off: float = 0.0) -> void:
	var diff := b - a
	var total := diff.length()
	if total <= 1.0:
		return
	var dir := diff / total
	var step := maxf(4.0, dash_len + gap_len)
	var cur := fposmod(phase_off, step)
	while cur < total:
		var end_d := minf(total, cur + dash_len)
		if end_d > cur + 0.5:
			_push(pts, cols, a + dir * cur, a + dir * end_d, c)
		cur += step


func _push_diamond(pts: PackedVector2Array, cols: PackedColorArray, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var t := c + Vector2(0.0, -ry)
	var r := c + Vector2(rx, 0.0)
	var b := c + Vector2(0.0, ry)
	var l := c + Vector2(-rx, 0.0)
	_push(pts, cols, t, r, col)
	_push(pts, cols, r, b, col)
	_push(pts, cols, b, l, col)
	_push(pts, cols, l, t, col)


func _push_diamond_glow(c: Vector2, rx: float, ry: float, col: Color, glow_alpha: float = 0.28) -> void:
	var t := c + Vector2(0.0, -ry)
	var r := c + Vector2(rx, 0.0)
	var b := c + Vector2(0.0, ry)
	var l := c + Vector2(-rx, 0.0)
	_push_glow_fg(t, r, col, glow_alpha)
	_push_glow_fg(r, b, col, glow_alpha)
	_push_glow_fg(b, l, col, glow_alpha)
	_push_glow_fg(l, t, col, glow_alpha)


func _arc(pts: PackedVector2Array, cols: PackedColorArray, c: Vector2, r: float, a0: float, a1: float, steps: int, col: Color) -> void:
	var prev := c + Vector2(cos(a0), sin(a0)) * r
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := c + Vector2(cos(a), sin(a)) * r
		_push(pts, cols, prev, cur, col)
		prev = cur


func _arc_glow_fg(c: Vector2, r: float, a0: float, a1: float, steps: int, col: Color, glow_alpha: float = 0.26) -> void:
	var prev := c + Vector2(cos(a0), sin(a0)) * r
	for i in range(1, steps + 1):
		var a: float = lerpf(a0, a1, float(i) / float(steps))
		var cur := c + Vector2(cos(a), sin(a)) * r
		_push_glow_fg(prev, cur, col, glow_alpha)
		prev = cur


func _draw_filled_tri(a: Vector2, b: Vector2, c: Vector2, fill_col: Color) -> void:
	_poly3[0] = a
	_poly3[1] = b
	_poly3[2] = c
	draw_colored_polygon(_poly3, fill_col)


func _draw_filled_quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, fill_col: Color) -> void:
	_poly4[0] = a
	_poly4[1] = b
	_poly4[2] = c
	_poly4[3] = d
	draw_colored_polygon(_poly4, fill_col)


func _draw_filled_diamond(c: Vector2, rx: float, ry: float, fill_col: Color) -> void:
	_poly4[0] = c + Vector2(0.0, -ry)
	_poly4[1] = c + Vector2(rx, 0.0)
	_poly4[2] = c + Vector2(0.0, ry)
	_poly4[3] = c + Vector2(-rx, 0.0)
	draw_colored_polygon(_poly4, fill_col)


func _draw_filled_reg_poly(c: Vector2, r: float, sides: int, rot: float, fill_col: Color) -> void:
	if _poly_ring.size() != sides:
		_poly_ring.resize(sides)
	var step: float = TAU / float(sides)
	for i in range(sides):
		var a: float = rot + float(i) * step
		_poly_ring[i] = c + Vector2(cos(a), sin(a)) * r
	draw_colored_polygon(_poly_ring, fill_col)


func _draw_optical_aura(pos: Vector2, size_px: float, col: Color, rot: float = 0.0, tex_path: String = TEX_BOSS_AURA) -> void:
	var tex: Texture2D = _get_optical_tex(tex_path)
	if tex != null:
		var half: float = size_px * 0.5
		if absf(rot) > 0.005:
			var prev_off := get_visual_offset()
			var sx := get_visual_scale_x()
			var sy := get_visual_scale_y()
			draw_set_transform(prev_off + Vector2(pos.x * sx, pos.y * sy), rot, Vector2(sx, sy))
			draw_texture_rect(tex, Rect2(-half, -half, size_px, size_px), false, col)
			draw_set_transform(prev_off, 0.0, Vector2(sx, sy))
		else:
			draw_texture_rect(tex, Rect2(pos.x - half, pos.y - half, size_px, size_px), false, col)
	else:
		# Fallback doux sans aucune texture requise
		draw_circle(pos, size_px * 0.24, Color(col.r, col.g, col.b, col.a * 0.22))


func _draw_glyph_centered(pos: Vector2, text: String, font_size: int, col: Color, _shadow_col: Color = Color(0.01, 0.015, 0.032, 0.90)) -> void:
	if text.is_empty():
		return
	var sz: Vector2 = MATH_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var asc: float = MATH_FONT.get_ascent(font_size)
	var baseline := Vector2(pos.x - sz.x * 0.5, pos.y + asc * 0.34)
	# 1 seul draw_string net (posés sur corps obsidienne ou vide #030408 -> 3x plus rapide en GLES3)
	draw_string(MATH_FONT, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)


func _draw_avm_eyes(center: Vector2, spacing: float, eye_r: float, glow_col: Color, look_dir: Vector2, angry: float = 0.0, single_eye: bool = false) -> void:
	## Yeux expressifs esprit Animation vs. Math :
	## - Stunned : croix '× ×' ou spirales dorées étourdies
	## - Math counter shock : grands yeux ronds 'O O' écarquillés
	## - Telegraph / angry : yeux plissés / sourcils furieux braqués sur le héros
	## - Idle / patrol : yeux lumineux vivants suivant le héros avec reflet
	var count: int = 1 if single_eye else 2
	var ld: Vector2 = look_dir.normalized() if look_dir.length_squared() > 0.01 else Vector2.LEFT
	var stunned: bool = stun_timer > 0.0
	var shocked: bool = (not stunned) and math_counter_flash > 0.24
	var eff_angry: float = clampf(maxf(angry, get_telegraph_u()), 0.0, 1.0)
	var iris_col: Color = COL_GOLD if stunned else (COL_WHITE if flash_frames_left > 0 else glow_col)
	var brow_col: Color = COL_OBSIDIAN

	for i in range(count):
		var sx: float = 0.0 if single_eye else (-1.0 if i == 0 else 1.0)
		var ec: Vector2 = center + Vector2(sx * spacing, 0.0) + ld * (eye_r * 0.22)
		if stunned:
			# Yeux '×' tournoyants slapstick Animation vs. Math
			var a_sp: float = time_acc * 5.2 * (1.0 if i == 0 else -1.0)
			var d1 := Vector2.from_angle(a_sp + PI * 0.25) * (eye_r * 1.05)
			var d2 := Vector2.from_angle(a_sp + PI * 0.75) * (eye_r * 1.05)
			draw_circle(ec, eye_r * 1.25, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.18))
			draw_line(ec - d1, ec + d1, COL_GOLD, maxf(2.0, eye_r * 0.42), true)
			draw_line(ec - d2, ec + d2, COL_WHITE, maxf(1.8, eye_r * 0.36), true)
		elif shocked:
			# Yeux écarquillés 'O O' sur contre mathématique !
			var sr: float = eye_r * 1.38
			draw_circle(ec, sr + 2.5, Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.30))
			draw_circle(ec, sr, COL_WHITE)
			draw_circle(ec + ld * (eye_r * 0.22), maxf(1.6, eye_r * 0.34), COL_EYE_PUPIL)
		else:
			# Halo oculaire + sclère lumineuse + pupille directionnelle
			var r_cur: float = eye_r * (1.0 + eff_angry * 0.14)
			draw_circle(ec, r_cur * 1.65, Color(iris_col.r, iris_col.g, iris_col.b, 0.22 + eff_angry * 0.16))
			draw_circle(ec, r_cur, iris_col.lerp(COL_WHITE, 0.58))
			var pup_r: float = maxf(1.8, r_cur * (0.42 if eff_angry > 0.4 else 0.48))
			var pup_c: Vector2 = ec + ld * (r_cur * 0.34)
			draw_circle(pup_c, pup_r, COL_EYE_PUPIL)
			draw_circle(ec + Vector2(-r_cur * 0.26, -r_cur * 0.28), maxf(1.0, r_cur * 0.20), COL_WHITE)
			# Paupière / sourcil oblique agressif pendant télégraphe ou combat
			if eff_angry > 0.15:
				var sl_in: float = r_cur * (0.45 * eff_angry)
				var sl_out: float = r_cur * (-0.75 + 0.35 * eff_angry)
				var lid_l: float = sl_out if sx <= 0.0 else sl_in
				var lid_r: float = sl_in if sx <= 0.0 else sl_out
				if single_eye:
					lid_l = -r_cur * 0.25 + sl_in * 0.5
					lid_r = -r_cur * 0.25 + sl_in * 0.5
				_draw_filled_quad(
					ec + Vector2(-r_cur * 1.25, -r_cur * 1.35),
					ec + Vector2(r_cur * 1.25, -r_cur * 1.35),
					ec + Vector2(r_cur * 1.25, lid_r),
					ec + Vector2(-r_cur * 1.25, lid_l),
					brow_col
				)
				draw_line(ec + Vector2(-r_cur * 1.2, lid_l), ec + Vector2(r_cur * 1.2, lid_r), iris_col, maxf(1.8, r_cur * 0.28), true)


func _draw_w_alignment_bar(center: Vector2, half_w: float, player_w: float) -> void:
	## Jauge diégétique 4D w intégrée directement à l'entité :
	## montre la fenêtre cible autour de `current_w` vs l'aiguille `player_w` du héros !
	var bar_h: float = 7.0 if is_boss else 5.0
	var bg_a := center + Vector2(-half_w - 4.0, -bar_h - 3.0)
	var bg_b := center + Vector2(half_w + 4.0, -bar_h - 3.0)
	var bg_c := center + Vector2(half_w + 4.0, bar_h + 3.0)
	var bg_d := center + Vector2(-half_w - 4.0, bar_h + 3.0)
	_draw_filled_quad(bg_a, bg_b, bg_c, bg_d, Color(0.02, 0.03, 0.07, 0.88))

	var rail_col := COL_GOLD if w_locked else Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.72)
	draw_line(center + Vector2(-half_w, 0.0), center + Vector2(half_w, 0.0), Color(COL_SLATE.r, COL_SLATE.g, COL_SLATE.b, 0.75), 2.0, true)
	# Fenêtre cible ±0.30 autour de current_w
	var w_lo: float = clampf(current_w - 0.30, -1.0, 1.0)
	var w_hi: float = clampf(current_w + 0.30, -1.0, 1.0)
	var x_lo: float = center.x + w_lo * half_w
	var x_hi: float = center.x + w_hi * half_w
	var zone_col := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.48) if w_locked else Color(COL_CPLX.r, COL_CPLX.g, COL_CPLX.b, 0.36)
	_draw_filled_quad(
		Vector2(x_lo, center.y - bar_h), Vector2(x_hi, center.y - bar_h),
		Vector2(x_hi, center.y + bar_h), Vector2(x_lo, center.y + bar_h),
		zone_col
	)
	draw_line(Vector2(x_lo, center.y - bar_h), Vector2(x_lo, center.y + bar_h), rail_col, 1.8, true)
	draw_line(Vector2(x_hi, center.y - bar_h), Vector2(x_hi, center.y + bar_h), rail_col, 1.8, true)

	# Marqueur losange cible (current_w)
	var tx: float = center.x + clampf(current_w, -1.0, 1.0) * half_w
	_draw_filled_diamond(Vector2(tx, center.y), 4.5, bar_h + 2.0, COL_GOLD if w_locked else COL_CPLX)

	# Aiguille verticale brillante du joueur (player_w)
	var px: float = center.x + clampf(player_w, -1.0, 1.0) * half_w
	var pcol := COL_GOLD if w_locked else COL_WHITE
	draw_line(Vector2(px, center.y - bar_h - 4.0), Vector2(px, center.y + bar_h + 4.0), pcol, 2.5, true)
	draw_circle(Vector2(px, center.y - bar_h - 4.5), 2.5, pcol)

	var lbl: String = "w LOCK" if w_locked else ("w = %+.2f" % current_w)
	_draw_glyph_centered(center + Vector2(0.0, -bar_h - 11.0), lbl, 12 if is_boss else 10, COL_GOLD if w_locked else COL_CPLX)


func _draw_stun_crown(r_rad: float) -> void:
	## Couronne dorée diégétique rotative signalant la fenêtre de stun / vulnérabilité (zéro UI).
	if stun_timer <= 0.0:
		return
	var alpha: float = clampf(stun_timer * 1.4, 0.25, 0.96)
	var gc := Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, alpha)
	var wc := Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, alpha * 0.78)
	var base_a: float = time_acc * 4.2
	for i in range(3):
		var a0: float = base_a + float(i) * (TAU / 3.0)
		_arc_glow_fg(Vector2.ZERO, r_rad, a0, a0 + 0.85, 6, gc, 0.30)
		var tip := Vector2(cos(a0 + 0.42), sin(a0 + 0.42))
		_push(_thin_pts, _thin_col, tip * (r_rad - 6.0), tip * (r_rad + 8.0), wc)


func _flush_batch_v3(fg_w: float = 2.35, glow_w: float = 5.4) -> void:
	## Rendu vectoriel 1 draw call (glow large + trait net AA) + 1 draw call traits fins.
	## L'appelant gère `_begin_draw_xform()` / `_end_draw_xform()`.
	if central_batched:
		return
	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	_vbatch.begin()
	if not _glow_pts.is_empty():
		_vbatch.add_lines(_glow_pts, _glow_col, minf(glow_w, 5.4), 1.8)
	if not _fg_pts.is_empty():
		# Plafonne à 2.35 px (tente AA 12 sommets au lieu de 18 -> +33 % perf en Boss/Explore)
		_vbatch.add_lines(_fg_pts, _fg_col, minf(fg_w, 2.35), 0.95)
	_vbatch.end_and_draw(self)


func _flush_batch(fg_w: float = 2.15) -> void:
	if central_batched:
		return
	var use_xform: bool = _begin_draw_xform()
	_flush_batch_v3(maxf(fg_w, 2.4), 5.6)
	_end_draw_xform(use_xform)


func _active_col(base: Color = COL_AMBER) -> Color:
	if flash_frames_left > 0:
		return COL_WHITE
	if flash_timer > 0.0:
		return COL_WHITE.lerp(COL_AMBER_HOT, 0.42)
	if stun_timer > 0.0 or math_counter_flash > 0.0:
		return COL_GOLD
	return base


func get_visual_offset() -> Vector2:
	return recoil_off + windup_off


func get_visual_scale_x() -> float:
	return 1.0 + squash_val


func get_visual_scale_y() -> float:
	return 1.0 - squash_val * 0.72
