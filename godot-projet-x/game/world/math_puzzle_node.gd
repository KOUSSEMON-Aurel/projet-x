class_name MathPuzzleNode
extends Node2D

## Nœud de Superposition & repère de puzzle environnemental silencieux.
## S'éveille en or/accent dès que son domaine requis est éveillé (ou après une Onde d'Axiome).
## Toucher ou frapper le nœud octroie sa récompense (+1 PV max, bonus Résonance ou portée Vecteur v).

const VEC_BATCH_SCRIPT := preload("res://labo/slice02_vector_batch.gd")
const COL_GOLD := Color(0.949, 0.824, 0.608, 0.98)
const COL_SLATE := Color(0.361, 0.451, 0.580, 0.48)
const COL_WHITE := Color(0.955, 0.975, 1.00, 0.96)

var id: String = ""
var requires_domain: String = ""
var reward: String = ""
var accent: Color = COL_GOLD
var activated: bool = false
var unlocked: bool = false
var central_batched: bool = true
var _time: float = 0.0

var _vbatch = VEC_BATCH_SCRIPT.new()
var _im_thin := ImmediateMesh.new()
var _thin_pts := PackedVector2Array()
var _thin_col := PackedColorArray()
var _fg_pts := PackedVector2Array()
var _fg_col := PackedColorArray()


func setup(nid: String, pos: Vector2, req: String, rew: String) -> void:
	id = nid
	global_position = pos
	requires_domain = req
	reward = rew
	accent = MathField.domain_color(req)
	z_index = 4
	if not central_batched:
		queue_redraw()


func step_node(delta: float, gs: GameState) -> void:
	_time += delta
	unlocked = requires_domain.is_empty() or (gs != null and gs.has_seal(requires_domain))
	activated = gs != null and gs.activated_superpositions.has(id)


func build_lines() -> void:
	_thin_pts.clear()
	_thin_col.clear()
	_fg_pts.clear()
	_fg_col.clear()
	var c: Color = COL_GOLD if activated else (accent.lerp(COL_GOLD, 0.5 + 0.5 * sin(_time * 3.0)) if unlocked else COL_SLATE)
	var r: float = 20.0 if unlocked else 13.0
	var a: float = _time * (1.2 if unlocked and not activated else 0.25)
	for i in range(4):
		var p0 := Vector2.from_angle(a + float(i) * PI * 0.5) * r
		var p1 := Vector2.from_angle(a + float(i + 1) * PI * 0.5) * r
		if unlocked:
			_fg_pts.append(p0); _fg_pts.append(p1); _fg_col.append(c)
		else:
			_thin_pts.append(p0); _thin_pts.append(p1); _thin_col.append(c)
	if unlocked and not activated:
		var r2: float = r * 1.45 + sin(_time * 4.0) * 3.0
		for i in range(4):
			var p0 := Vector2.from_angle(-a + float(i) * PI * 0.5) * r2
			var p1 := Vector2.from_angle(-a + float(i + 1) * PI * 0.5) * r2
			_thin_pts.append(p0); _thin_pts.append(p1); _thin_col.append(Color(COL_WHITE.r, COL_WHITE.g, COL_WHITE.b, 0.65))


func _draw() -> void:
	if central_batched:
		return
	build_lines()
	if AtlasRenderer.fill_line_mesh(_im_thin, _thin_pts, _thin_col):
		draw_mesh(_im_thin, null)
	_vbatch.begin()
	_vbatch.add_lines(_fg_pts, _fg_col, 2.2, 0.95)
	_vbatch.end_and_draw(self)
