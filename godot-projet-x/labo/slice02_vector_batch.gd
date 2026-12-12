class_name Slice02VectorBatch
extends RefCounted

## Batcher vectoriel anti-aliasé zéro-allocation (GLES3 gl_compatibility).
## - Traits fins (<= 1.65 px) : tente AA 2-quads centrée (12 sommets, ultra-rapide et soyeuse).
## - Traits épais (> 1.65 px) : ruban AA 3-quads à cœur plein (18 sommets).
## Regroupe tout un acteur dans UN SEUL ImmediateMesh (1 objet CanvasCull, 1 draw call).

var mesh := ImmediateMesh.new()
var _begun: bool = false


func begin() -> void:
	mesh.clear_surfaces()
	_begun = false


func add_lines(pts: PackedVector2Array, cols: PackedColorArray, width: float, feather_world: float = 0.90) -> void:
	var seg_count: int = mini(int(pts.size() / 2), cols.size())
	if seg_count <= 0:
		return

	if width <= 2.35:
		var half_span: float = width * 0.56 + feather_world * 0.68
		var boost_a: float = 1.12 if width > 1.70 else 1.0
		for i in range(seg_count):
			var p0: Vector2 = pts[i * 2]
			var p1: Vector2 = pts[i * 2 + 1]
			var d: Vector2 = p1 - p0
			var len_sq: float = d.x * d.x + d.y * d.y
			if len_sq < 0.0004:
				continue
			var inv_l: float = 1.0 / sqrt(len_sq)
			var dx: float = d.x * inv_l
			var dy: float = d.y * inv_l
			var n_out := Vector2(-dy * half_span, dx * half_span)
			var cap := Vector2(dx * 0.30, dy * 0.30)
			var a0 := p0 - cap
			var a1 := p1 + cap
			var v0_l := a0 - n_out
			var v0_r := a0 + n_out
			var v1_l := a1 - n_out
			var v1_r := a1 + n_out

			var c_in: Color = cols[i]
			var c := Color(c_in.r, c_in.g, c_in.b, minf(1.0, c_in.a * boost_a))
			var c0 := Color(c_in.r, c_in.g, c_in.b, 0.0)

			if not _begun:
				mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				_begun = true

			# Tente AA gauche (v_l -> a)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_l)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(a0)
			mesh.surface_add_vertex_2d(a1)

			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_l)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(a1)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v1_l)

			# Tente AA droite (a -> v_r)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(a0)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_r)
			mesh.surface_add_vertex_2d(v1_r)

			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(a0)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v1_r)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(a1)
	else:
		var hw: float = maxf(0.36, width * 0.5 - 0.36)
		var outer: float = hw + feather_world
		for i in range(seg_count):
			var p0: Vector2 = pts[i * 2]
			var p1: Vector2 = pts[i * 2 + 1]
			var d: Vector2 = p1 - p0
			var len_sq: float = d.x * d.x + d.y * d.y
			if len_sq < 0.0004:
				continue
			var inv_l: float = 1.0 / sqrt(len_sq)
			var dx: float = d.x * inv_l
			var dy: float = d.y * inv_l
			var nx: float = -dy
			var ny: float = dx

			var cap := Vector2(dx * 0.32, dy * 0.32)
			var a0 := p0 - cap
			var a1 := p1 + cap
			var n_in := Vector2(nx * hw, ny * hw)
			var n_out := Vector2(nx * outer, ny * outer)

			var v0_lo := a0 - n_out
			var v0_li := a0 - n_in
			var v0_ri := a0 + n_in
			var v0_ro := a0 + n_out
			var v1_lo := a1 - n_out
			var v1_li := a1 - n_in
			var v1_ri := a1 + n_in
			var v1_ro := a1 + n_out

			var c: Color = cols[i]
			var c0 := Color(c.r, c.g, c.b, 0.0)

			if not _begun:
				mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				_begun = true

			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_lo)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v0_li)
			mesh.surface_add_vertex_2d(v1_li)

			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_lo)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v1_li)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v1_lo)

			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v0_li)
			mesh.surface_add_vertex_2d(v0_ri)
			mesh.surface_add_vertex_2d(v1_ri)

			mesh.surface_add_vertex_2d(v0_li)
			mesh.surface_add_vertex_2d(v1_ri)
			mesh.surface_add_vertex_2d(v1_li)

			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v0_ri)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v0_ro)
			mesh.surface_add_vertex_2d(v1_ro)

			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v0_ri)
			mesh.surface_set_color(c0)
			mesh.surface_add_vertex_2d(v1_ro)
			mesh.surface_set_color(c)
			mesh.surface_add_vertex_2d(v1_ri)


func finalize_only() -> void:
	if _begun:
		mesh.surface_end()


func end_and_draw_cached(canvas: CanvasItem) -> void:
	if _begun:
		canvas.draw_mesh(mesh, null)


func end_and_draw(canvas: CanvasItem) -> void:
	if _begun:
		mesh.surface_end()
		canvas.draw_mesh(mesh, null)
