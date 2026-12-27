class_name CinemaVectorStage
extends RefCounted

## Lecteur & moteur de rendu scénique bi-couche 24 FPS pour tout Animation vs. Math (00:00 -> 14:02, 20 208 frames).
## Charge paresseusement la banque active parmi les 4 fichiers `avm_stage_g1..g4_24fps.bin` (magic `AVMSTG03`) :
##   - Couche 1 : Champ de luminance basse fréquence 80x45 (Image.FORMAT_L8 -> Sprite2D bilinéaire shader)
##     restituant sans banding les sols dégradés, murs diagonaux, la Sphère 3D Whiteout, l'Hypersphère et ℵ Aleph.
##   - Couche 2 : Maillage vectoriel multi-bandes pré-triangulé (ArrayMesh unique PRIMITIVE_TRIANGLES)
##     combinant grilles grises subtiles, équations blanches vives et fissures d'encre noire sur Whiteout.

const BANK_SPECS := [
	{"path": "res://cinema_avm/data/avm_stage_g1_24fps.bin", "start": 0, "end": 5640},
	{"path": "res://cinema_avm/data/avm_stage_g2_24fps.bin", "start": 5640, "end": 12240},
	{"path": "res://cinema_avm/data/avm_stage_g3a_24fps.bin", "start": 12240, "end": 13060},
	{"path": "res://cinema_avm/data/avm_stage_g3b_24fps.bin", "start": 13060, "end": 13880},
	{"path": "res://cinema_avm/data/avm_stage_g3c_24fps.bin", "start": 13880, "end": 15520},
	{"path": "res://cinema_avm/data/avm_stage_g3d_24fps.bin", "start": 15520, "end": 17160},
	{"path": "res://cinema_avm/data/avm_stage_g4_24fps.bin", "start": 17160, "end": 20208},
]
const FPS := 24.0
const BG_W := 80
const BG_H := 45
const BG_BYTES := 3600

static var _availability_checked: bool = false
static var _available_banks: Array[bool] = []

var _loaded_bank_idx: int = -1
var _bank_start: int = 0
var _bank_count: int = 0
var _raw_data := PackedByteArray()
var _offsets := PackedInt32Array()

var _bg_image: Image = null
var _bg_texture: ImageTexture = null
var _cached_bg_frame: int = -1

var _mesh: ArrayMesh = null
var _cached_vec_frame: int = -1
var _has_geometry: bool = false


static func _check_availability() -> void:
	if _availability_checked:
		return
	_availability_checked = true
	_available_banks.resize(BANK_SPECS.size())
	for i in range(BANK_SPECS.size()):
		_available_banks[i] = FileAccess.file_exists(str(BANK_SPECS[i]["path"]))


static func _find_bank_index(frame_idx: int) -> int:
	for i in range(BANK_SPECS.size()):
		if frame_idx >= int(BANK_SPECS[i]["start"]) and frame_idx < int(BANK_SPECS[i]["end"]):
			return i
	return -1


static func has_frame_for_time(t_sec: float) -> bool:
	_check_availability()
	var idx: int = clampi(int(round(t_sec * FPS)), 0, 20207)
	var bi: int = _find_bank_index(idx)
	return bi >= 0 and _available_banks[bi]


func _ensure_bank_loaded(bank_idx: int) -> bool:
	if bank_idx == _loaded_bank_idx and _bank_count > 0:
		return true
	_check_availability()
	if bank_idx < 0 or bank_idx >= BANK_SPECS.size() or not _available_banks[bank_idx]:
		return false
	var path: String = str(BANK_SPECS[bank_idx]["path"])
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var magic: String = f.get_buffer(8).get_string_from_ascii()
	if magic != "AVMSTG03":
		push_warning("CinemaVectorStage: bad magic '%s' in %s" % [magic, path])
		f.close()
		return false
	var _ver: int = f.get_16()
	var _fps: int = f.get_16()
	_bank_start = int(f.get_32())
	_bank_count = int(f.get_32())
	var raw_len: int = int(f.get_32())
	var _res: int = int(f.get_32())
	var comp: PackedByteArray = f.get_buffer(f.get_length() - 28)
	f.close()
	_raw_data = comp.decompress(raw_len, FileAccess.COMPRESSION_DEFLATE)
	if _raw_data.size() < _bank_count * 4:
		push_warning("CinemaVectorStage: decompress failed for %s (%d / %d)" % [path, _raw_data.size(), raw_len])
		_bank_count = 0
		_loaded_bank_idx = -1
		return false
	_offsets.resize(_bank_count)
	for i in range(_bank_count):
		_offsets[i] = int(_raw_data.decode_u32(i * 4))
	_loaded_bank_idx = bank_idx
	_cached_bg_frame = -1
	_cached_vec_frame = -1
	return true


func _resolve_bg_local(local_idx: int) -> int:
	var cur: int = clampi(local_idx, 0, _bank_count - 1)
	var guard: int = 0
	while cur > 0 and guard < 4000:
		var fl: int = _raw_data.decode_u8(_offsets[cur])
		if (fl & 2) == 0:
			break
		cur -= 1
		guard += 1
	return cur


func _resolve_vec_local(local_idx: int) -> int:
	var cur: int = clampi(local_idx, 0, _bank_count - 1)
	var guard: int = 0
	while cur > 0 and guard < 4000:
		var fl: int = _raw_data.decode_u8(_offsets[cur])
		if (fl & 1) == 0:
			break
		cur -= 1
		guard += 1
	return cur


func update_for_time(t_sec: float, tone_sprite: Sprite2D) -> bool:
	var g_idx: int = clampi(int(round(t_sec * FPS)), 0, 20207)
	var bi: int = _find_bank_index(g_idx)
	if not _ensure_bank_loaded(bi):
		_has_geometry = false
		if tone_sprite != null:
			tone_sprite.visible = false
		return false

	var local_idx: int = clampi(g_idx - _bank_start, 0, _bank_count - 1)

	# 1. Mise à jour du champ de luminance 80x45 (uniquement si non-hold)
	var bg_local: int = _resolve_bg_local(local_idx)
	var bg_global: int = _bank_start + bg_local
	if bg_global != _cached_bg_frame:
		_cached_bg_frame = bg_global
		var bg_off: int = _offsets[bg_local] + 1
		var bg_slice: PackedByteArray = _raw_data.slice(bg_off, bg_off + BG_BYTES)
		if _bg_image == null:
			_bg_image = Image.create_from_data(BG_W, BG_H, false, Image.FORMAT_L8, bg_slice)
			_bg_texture = ImageTexture.create_from_image(_bg_image)
		else:
			_bg_image.set_data(BG_W, BG_H, false, Image.FORMAT_L8, bg_slice)
			_bg_texture.update(_bg_image)
	if tone_sprite != null:
		if tone_sprite.texture != _bg_texture:
			tone_sprite.texture = _bg_texture
		tone_sprite.visible = true

	# 2. Mise à jour du maillage vectoriel multi-bandes (uniquement si non-hold)
	var vec_local: int = _resolve_vec_local(local_idx)
	var vec_global: int = _bank_start + vec_local
	if vec_global == _cached_vec_frame and _mesh != null:
		return true

	_cached_vec_frame = vec_global
	var off: int = _offsets[vec_local]
	var fl: int = _raw_data.decode_u8(off)
	var cur: int = off + 1 + (0 if (fl & 2) != 0 else BG_BYTES)
	var n_verts: int = _raw_data.decode_u16(cur)
	var n_tris: int = _raw_data.decode_u16(cur + 2)
	cur += 4

	if n_verts == 0 or n_tris == 0:
		_has_geometry = false
		return true

	var verts := PackedVector2Array()
	verts.resize(n_verts)
	var cols := PackedColorArray()
	cols.resize(n_verts)
	var indices := PackedInt32Array()
	indices.resize(n_tris * 3)

	var v_off: int = cur
	var s_off: int = v_off + n_verts * 4
	var t_off: int = s_off + n_verts
	const INV_127 := 1.0 / 127.0

	for vi in range(n_verts):
		var vx: float = float(_raw_data.decode_s16(v_off + vi * 4)) * 0.25
		var vy: float = float(_raw_data.decode_s16(v_off + vi * 4 + 2)) * 0.25
		verts[vi] = Vector2(vx, vy)
		var sh: int = _raw_data.decode_u8(s_off + vi)
		var rgb: float = 0.0 if (sh & 0x80) != 0 else 1.0
		var al: float = float(sh & 0x7F) * INV_127
		cols[vi] = Color(rgb, rgb, rgb, al)

	for ti in range(n_tris * 3):
		indices[ti] = int(_raw_data.decode_u16(t_off + ti * 2))

	if _mesh == null:
		_mesh = ArrayMesh.new()
	else:
		_mesh.clear_surfaces()

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_has_geometry = true
	return true


func draw_to(ci: CanvasItem) -> void:
	if _has_geometry and _mesh != null:
		ci.draw_mesh(_mesh, null)
