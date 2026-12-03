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
