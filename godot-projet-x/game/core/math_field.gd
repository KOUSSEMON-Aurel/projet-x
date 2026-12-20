class_name MathField
extends RefCounted

## Champ Mathématique Continu W(x, y) -> (w_alg, w_ana, w_tri, w_dim, w_cplx, w_seq, w_topo).
## Chaque composante reste strictement dans [0.06, 1.00] et atteint >= 0.85 au centre de son pôle.
## sample_into() écrit dans des champs réutilisables : ZÉRO allocation heap par frame.

const BASE_WEIGHT := 0.06
const MAX_WEIGHT := 1.00

const COL_ORIGIN := Color(0.902, 0.925, 0.961, 1.0)  # #E6ECF5
const COL_GOLD := Color(0.949, 0.824, 0.608, 1.0)    # #F2D29B
const COL_ALG := Color(0.902, 0.776, 0.478, 1.0)     # #E6C67A
const COL_ANA := Color(0.431, 0.839, 0.659, 1.0)     # #6ED6A8
const COL_TRI := Color(0.431, 0.776, 0.902, 1.0)     # #6EC6E6
const COL_DIM := Color(0.482, 0.584, 0.839, 1.0)     # #7B95D6
const COL_CPLX := Color(0.784, 0.659, 0.941, 1.0)    # #C8A8F0
const COL_SEQ := Color(0.878, 0.518, 0.424, 1.0)     # #E0846C Corail-Ambre Suites & Fractales
const COL_TOPO := Color(0.490, 0.910, 0.847, 1.0)    # #7DE8D8 Turquoise-Argent Topologie & Chaos

var poles: Array[Dictionary] = []
var world_min := Vector2(-6000.0, -2200.0)
var world_max := Vector2(6200.0, 2000.0)

var _count: int = 0
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _inv_r2 := PackedFloat32Array()
var _r := PackedFloat32Array()
var _d_alg := PackedFloat32Array()
var _d_ana := PackedFloat32Array()
var _d_tri := PackedFloat32Array()
var _d_dim := PackedFloat32Array()
var _d_cplx := PackedFloat32Array()
var _d_seq := PackedFloat32Array()
var _d_topo := PackedFloat32Array()
var _accents := PackedColorArray()
var _domains: Array[String] = []

# Résultats réutilisables (zéro allocation)
var out_alg: float = BASE_WEIGHT
var out_ana: float = BASE_WEIGHT
var out_tri: float = BASE_WEIGHT
var out_dim: float = BASE_WEIGHT
var out_cplx: float = BASE_WEIGHT
var out_seq: float = BASE_WEIGHT
var out_topo: float = BASE_WEIGHT
var out_accent: Color = COL_ORIGIN
var out_dominant: String = "origin"
var out_dominant_strength: float = 0.0

var geodesics: Array[Dictionary] = []


func configure_from_manifest(manifest: Dictionary) -> void:
	var wb: Dictionary = manifest.get("world_bounds", {})
	world_min = Vector2(float(wb.get("min_x", -6000.0)), float(wb.get("min_y", -2200.0)))
	world_max = Vector2(float(wb.get("max_x", 6200.0)), float(wb.get("max_y", 2000.0)))

	poles.clear()
	_domains.clear()
	var raw: Array = manifest.get("math_field_poles", [])
	_count = raw.size()
	_px.resize(_count)
	_py.resize(_count)
	_inv_r2.resize(_count)
	_r.resize(_count)
	_d_alg.resize(_count)
	_d_ana.resize(_count)
	_d_tri.resize(_count)
	_d_dim.resize(_count)
	_d_cplx.resize(_count)
	_d_seq.resize(_count)
	_d_topo.resize(_count)
	_accents.resize(_count)

	for i in range(_count):
		var pd: Dictionary = raw[i]
		var x: float = float(pd.get("x", 0.0))
		var y: float = float(pd.get("y", 0.0))
		var rad: float = maxf(200.0, float(pd.get("radius", 1400.0)))
		var dom: String = str(pd.get("domain", "origin"))
		var acc := Color.html(str(pd.get("accent", "#E6ECF5")))
		var w: Dictionary = pd.get("weights", {})
		_px[i] = x
		_py[i] = y
		_r[i] = rad
		_inv_r2[i] = 1.0 / (rad * rad * 0.55)
		_d_alg[i] = maxf(0.0, float(w.get("alg", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_ana[i] = maxf(0.0, float(w.get("ana", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_tri[i] = maxf(0.0, float(w.get("tri", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_dim[i] = maxf(0.0, float(w.get("dim", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_cplx[i] = maxf(0.0, float(w.get("cplx", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_seq[i] = maxf(0.0, float(w.get("seq", BASE_WEIGHT)) - BASE_WEIGHT)
		_d_topo[i] = maxf(0.0, float(w.get("topo", BASE_WEIGHT)) - BASE_WEIGHT)
		_accents[i] = acc
		_domains.append(dom)
		poles.append({
			"id": str(pd.get("id", dom)),
			"domain": dom,
			"pos": Vector2(x, y),
			"radius": rad,
			"accent": acc,
		})

	_build_geodesics()


func _build_geodesics() -> void:
	geodesics.clear()
	# 6 grandes géodésiques principales depuis l'Origine (0,0) vers les 6 domaines (dont 2 nouveaux : fractal SW & topology NE)
	geodesics.append({"domain": "algebra", "color": COL_ALG, "p0": Vector2(0, 0), "c": Vector2(-2250, -140), "p1": Vector2(-4500, -120)})
	geodesics.append({"domain": "analysis", "color": COL_ANA, "p0": Vector2(0, -120), "c": Vector2(40, -960), "p1": Vector2(80, -1820)})
	geodesics.append({"domain": "polar", "color": COL_TRI, "p0": Vector2(0, 0), "c": Vector2(2300, -180), "p1": Vector2(4600, -120)})
	geodesics.append({"domain": "dimensions", "color": COL_DIM, "p0": Vector2(0, 40), "c": Vector2(100, 820), "p1": Vector2(180, 1620)})
	geodesics.append({"domain": "fractal", "color": COL_SEQ, "p0": Vector2(0, 0), "c": Vector2(-1800, 620), "p1": Vector2(-3600, 1320)})
	geodesics.append({"domain": "topology", "color": COL_TOPO, "p0": Vector2(0, -120), "c": Vector2(1900, -820), "p1": Vector2(3800, -1480)})
	# 6 arcs hybrides formant la boucle ouverte complète des 7 domaines
	geodesics.append({"domain": "hybrid_wa", "color": COL_ALG.lerp(COL_ANA, 0.5), "p0": Vector2(-4500, -120), "c": Vector2(-2300, -1480), "p1": Vector2(80, -1820)})
	geodesics.append({"domain": "hybrid_at", "color": COL_ANA.lerp(COL_TOPO, 0.5), "p0": Vector2(80, -1820), "c": Vector2(2040, -1920), "p1": Vector2(3800, -1480)})
	geodesics.append({"domain": "hybrid_tp", "color": COL_TOPO.lerp(COL_TRI, 0.5), "p0": Vector2(3800, -1480), "c": Vector2(4680, -820), "p1": Vector2(4600, -120)})
	geodesics.append({"domain": "hybrid_pd", "color": COL_TRI.lerp(COL_DIM, 0.5), "p0": Vector2(4600, -120), "c": Vector2(2680, 1180), "p1": Vector2(180, 1620)})
	geodesics.append({"domain": "hybrid_df", "color": COL_DIM.lerp(COL_SEQ, 0.5), "p0": Vector2(180, 1620), "c": Vector2(-1760, 1740), "p1": Vector2(-3600, 1320)})
	geodesics.append({"domain": "hybrid_fw", "color": COL_SEQ.lerp(COL_ALG, 0.5), "p0": Vector2(-3600, 1320), "c": Vector2(-4680, 620), "p1": Vector2(-4500, -120)})


func sample_into(pos: Vector2) -> void:
	var alg: float = BASE_WEIGHT
	var ana: float = BASE_WEIGHT
	var tri: float = BASE_WEIGHT
	var dim: float = BASE_WEIGHT
	var cplx: float = BASE_WEIGHT
	var seq: float = BASE_WEIGHT
	var topo: float = BASE_WEIGHT
	var col_sum := Color(0.0, 0.0, 0.0, 0.0)
	var g_total: float = 0.06
	col_sum += COL_ORIGIN * 0.06

	var best_g: float = 0.0
	var best_dom: String = "origin"
	var x: float = pos.x
	var y: float = pos.y

	for i in range(_count):
		var dx: float = x - _px[i]
		var dy: float = y - _py[i]
		var d2: float = dx * dx + dy * dy
		var g: float = exp(-d2 * _inv_r2[i])
		if g < 0.002:
			continue
		alg += g * _d_alg[i]
		ana += g * _d_ana[i]
		tri += g * _d_tri[i]
		dim += g * _d_dim[i]
		cplx += g * _d_cplx[i]
		seq += g * _d_seq[i]
		topo += g * _d_topo[i]
		var acc: Color = _accents[i]
		col_sum.r += acc.r * g
		col_sum.g += acc.g * g
		col_sum.b += acc.b * g
		g_total += g
		if g > best_g:
			best_g = g
			best_dom = _domains[i]

	out_alg = clampf(alg, BASE_WEIGHT, MAX_WEIGHT)
	out_ana = clampf(ana, BASE_WEIGHT, MAX_WEIGHT)
	out_tri = clampf(tri, BASE_WEIGHT, MAX_WEIGHT)
	out_dim = clampf(dim, BASE_WEIGHT, MAX_WEIGHT)
	out_cplx = clampf(cplx, BASE_WEIGHT, MAX_WEIGHT)
	out_seq = clampf(seq, BASE_WEIGHT, MAX_WEIGHT)
	out_topo = clampf(topo, BASE_WEIGHT, MAX_WEIGHT)

	var inv_gt: float = 1.0 / maxf(g_total, 0.001)
	out_accent = Color(col_sum.r * inv_gt, col_sum.g * inv_gt, col_sum.b * inv_gt, 1.0)
	out_dominant = best_dom
	out_dominant_strength = clampf(best_g, 0.0, 1.0)


func sample_dict(pos: Vector2) -> Dictionary:
	sample_into(pos)
	return {
		"alg": out_alg, "ana": out_ana, "tri": out_tri, "dim": out_dim, "cplx": out_cplx,
		"seq": out_seq, "topo": out_topo,
		"accent": out_accent, "dominant": out_dominant,
	}


static func domain_color(domain: String) -> Color:
	match domain:
		"algebra": return COL_ALG
		"analysis": return COL_ANA
		"polar": return COL_TRI
		"dimensions": return COL_DIM
		"complex": return COL_CPLX
		"fractal": return COL_SEQ
		"topology": return COL_TOPO
		_: return COL_ORIGIN


static func domain_label(domain: String) -> String:
	match domain:
		"algebra": return "ALGÈBRE & VECTEURS"
		"analysis": return "ANALYSE & FONCTIONS"
		"polar": return "TRIGONOMÉTRIE & POLAIRE"
		"dimensions": return "PROFONDEUR 3D (k) & 4D (w)"
		"fractal": return "SUITES & FRACTALES"
		"topology": return "TOPOLOGIE & CHAOS"
		_: return "L'ORIGINE"


static func domain_index(domain: String) -> int:
	match domain:
		"algebra": return 0
		"analysis": return 1
		"polar": return 2
		"dimensions": return 3
		"fractal": return 4
		"topology": return 5
		_: return 6
