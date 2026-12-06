class_name NotebookCatalog
extends RefCounted

## Catalogue canonique V1.3b — Carnet de Terrain v2 (12 lois observables, 2 pages 2x3)
## et Topologie 2D Multi-Strates des 11 salles continues (L'Origine + Grand Domaine Algèbre 10 Salles).

const ENTRIES: Array[Dictionary] = [
	{
		"id": "alg_balance_pair",
		"domain": "ALGEBRA",
		"symbol": "=",
		"title": "Balance à Contrepoids",
		"intuitive_rule": "Charger A l'enfonce et élève B : transférer son élan franchit l'obstacle.",
		"math_note": "a + b = k  ⇒  Δb = −Δa",
		"diagram_kind": "balance",
	},
	{
		"id": "prop_invert",
		"domain": "ALGEBRA",
		"symbol": "−",
		"title": "Inversion 3C",
		"intuitive_rule": "Parer un tir − l'absorbe ; l'Impulsion 3C renverse vitesse et signe.",
		"math_note": "−(+v) = −v  ·  Parade ⇒ +1 charge",
		"diagram_kind": "invert",
	},
	{
		"id": "armor_cancel_zero",
		"domain": "ALGEBRA",
		"symbol": "+−=0",
		"title": "Annulation = 0",
		"intuitive_rule": "La mêlée frontale ricoche (40 %) sur + ; un impact − brise son armure (−65 % PV).",
		"math_note": "(+x) + (−x) = 0  (onde étourdissante)",
		"diagram_kind": "cancel_zero",
	},
	{
		"id": "polarity_double_neg",
		"domain": "ALGEBRA",
		"symbol": "−(−)",
		"title": "Double Négation",
		"intuitive_rule": "Frapper − par Impulsion − l'inverse en +, coupe sa lévitation et le plaque au sol.",
		"math_note": "−(−x) = +x  (vulnérable à = 0)",
		"diagram_kind": "double_neg",
	},
	{
		"id": "construct_equality",
		"domain": "ALGEBRA",
		"symbol": "≡",
		"title": "Construction =",
		"intuitive_rule": "Pose une barre solide pogo qui renvoie les tirs et relie deux cibles.",
		"math_note": "A ≡ B  (dégâts partagés)",
		"diagram_kind": "construct",
	},
	{
		"id": "multiplier_link_2x",
		"domain": "ALGEBRA",
		"symbol": "2x",
		"title": "Factorisation 2x",
		"intuitive_rule": "Sous 60 % PV, 2x se scinde en x + x ; Construction = partage les dégâts ×1,5.",
		"math_note": "2x = x + x  ⇒  Δ(x₁) = 1,5·Δ(x₂)",
		"diagram_kind": "multiplier_2x",
	},
	{
		"id": "systemic_invert_bridge",
		"domain": "ALGEBRA",
		"symbol": "−→=",
		"title": "Pont Inversé 5C",
		"intuitive_rule": "Inverser le flux − puis le fulcre a = −b aligne les deux rives en pont.",
		"math_note": "−(a = −b)  ⇒  a = +b",
		"diagram_kind": "bridge",
	},
	{
		"id": "miniboss_binomial",
		"domain": "ALGEBRA",
		"symbol": "+x−b",
		"title": "Le Binôme",
		"intuitive_rule": "Un écart > 25 % entre +x et −b transfère leur énergie ; la collision = 0 les brise.",
		"math_note": "|hp(x) − hp(b)| ≤ 25 %  ·  +x − b = 0",
		"diagram_kind": "binomial",
	},
	{
		"id": "secret_theorem_charges",
		"domain": "ALGEBRA",
		"symbol": "◆◆◆",
		"title": "Théorème d'Équilibre",
		"intuitive_rule": "La stèle secrète d'Alg06 élève définitivement les charges d'Impulsion à 3.",
		"math_note": "max_charges : 2  →  3  (permanent)",
		"diagram_kind": "theorem_secret",
	},
	{
		"id": "resonance_heal_choice",
		"domain": "ALGEBRA",
		"symbol": "0+2",
		"title": "Soin de Résonance",
		"intuitive_rule": "Maintenir Focus à 100 % Résonance restaure +2 PV — au prix de Construction =.",
		"math_note": "R = 100 %  ⇒  +2 PV  ou  Construction =",
		"diagram_kind": "resonance_heal",
	},
	{
		"id": "boss_sovereign_equation",
		"domain": "ALGEBRA",
		"symbol": "+x=−a",
		"title": "Équation Souveraine",
		"intuitive_rule": "Équilibrer P1, lire les signes P2 (− sur + brise, − sur − surcharge), isoler = en P3.",
		"math_note": "+x = −a  ⇔  −x = +a  ⇒  x = −a",
		"diagram_kind": "boss",
	},
	{
		"id": "axiom_wave_algebra",
		"domain": "ORIGIN",
		"symbol": "◇",
		"title": "Onde d'Axiome",
		"intuitive_rule": "Éveille le 1er Sceau, active la balise 0 et solidifie le Belvédère de L'Origine.",
		"math_note": "Domaine Algèbre ∈ Axiomes",
		"diagram_kind": "axiom",
	},
]

## Topologie 2D Multi-Strates (11 salles : OriginCore + Alg01..Alg10)
## Coordonnées carte (X = -2..5 d'Ouest en Est ; Y = 0 Haut, 1 Milieu, 2 Bas).
const CONTINUUM_ROOMS: Dictionary = {
	"OriginCore": {
		"label": "Origine",
		"title": "L'ORIGINE",
		"domain": DomainRegistry.DomainId.ORIGIN,
		"scene": "res://world/rooms/OriginCore.tscn",
		"size": Vector2(1800.0, 900.0),
		"map_pos": Vector2i(5, 1),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(900.0, 758.0),
		"spawn_from_west": Vector2(140.0, 758.0),
		"spawn_from_east": Vector2(1620.0, 758.0),
	},
	"Alg01_Seuil": {
		"label": "Seuil",
		"title": "SEUIL D'ALGÈBRE",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg01_Seuil.tscn",
		"size": Vector2(1800.0, 800.0),
		"map_pos": Vector2i(4, 1),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(1640.0, 694.0),
		"spawn_from_east": Vector2(1640.0, 694.0),
		"spawn_from_west": Vector2(140.0, 694.0),
	},
	"Alg02_ParvisDesSignes": {
		"label": "Parvis",
		"title": "PARVIS DES SIGNES",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg02_ParvisDesSignes.tscn",
		"size": Vector2(2000.0, 840.0),
		"map_pos": Vector2i(3, 1),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(1840.0, 694.0),
		"spawn_from_east": Vector2(1840.0, 694.0),
		"spawn_from_west": Vector2(140.0, 694.0),
	},
	"Alg03_PuitsDesBalances": {
		"label": "Puits",
		"title": "PUITS DES BALANCES",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg03_PuitsDesBalances.tscn",
		"size": Vector2(1600.0, 1440.0),
		"map_pos": Vector2i(2, 0),
		"map_span": Vector2i(1, 3),
		"has_sanctuary": true,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(960.0, 758.0),
		"spawn_from_east": Vector2(1450.0, 758.0),
		"spawn_from_west": Vector2(250.0, 758.0),
	},
	"Alg04_GalerieDesSignes": {
		"label": "Galerie",
		"title": "GALERIE DES SIGNES",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg04_GalerieDesSignes.tscn",
		"size": Vector2(1920.0, 840.0),
		"map_pos": Vector2i(1, 0),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(1760.0, 694.0),
		"spawn_from_east": Vector2(1760.0, 694.0),
		"spawn_from_west": Vector2(140.0, 438.0),
	},
	"Alg05_FosseDesFacteurs": {
		"label": "Fosse 2x",
		"title": "FOSSE DES FACTEURS",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg05_FosseDesFacteurs.tscn",
		"size": Vector2(2000.0, 880.0),
		"map_pos": Vector2i(1, 2),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(1840.0, 758.0),
		"spawn_from_east": Vector2(1840.0, 758.0),
		"spawn_from_west": Vector2(140.0, 758.0),
	},
	"Alg06_ChambreDuTheoreme": {
		"label": "Théorème",
		"title": "CHAMBRE DU THÉORÈME",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg06_ChambreDuTheoreme.tscn",
		"size": Vector2(1600.0, 900.0),
		"map_pos": Vector2i(3, 0),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": true,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(140.0, 758.0),
		"spawn_from_west": Vector2(140.0, 758.0),
		"spawn_from_east": Vector2(140.0, 758.0),
	},
	"Alg07_ViaducDesTermes": {
		"label": "Viaduc",
		"title": "VIADUC DES TERMES",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg07_ViaducDesTermes.tscn",
		"size": Vector2(2400.0, 900.0),
		"map_pos": Vector2i(0, 0),
		"map_span": Vector2i(1, 2),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(2240.0, 374.0),
		"spawn_from_east": Vector2(2240.0, 374.0),
		"spawn_from_west": Vector2(256.0, 758.0),
	},
	"Alg08_TribunalDuPivot": {
		"label": "Tribunal",
		"title": "TRIBUNAL DU PIVOT",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg08_TribunalDuPivot.tscn",
		"size": Vector2(1800.0, 840.0),
		"map_pos": Vector2i(0, 2),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": true,
		"is_boss": false,
		"spawn_default": Vector2(1640.0, 694.0),
		"spawn_from_east": Vector2(1640.0, 694.0),
		"spawn_from_west": Vector2(180.0, 694.0),
	},
	"Alg09_Antichambre": {
		"label": "Sanctuaire",
		"title": "ANTICHAMBRE DU PIVOT",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg09_Antichambre.tscn",
		"size": Vector2(1400.0, 760.0),
		"map_pos": Vector2i(-1, 2),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": true,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": false,
		"spawn_default": Vector2(1240.0, 630.0),
		"spawn_from_east": Vector2(1240.0, 630.0),
		"spawn_from_west": Vector2(150.0, 630.0),
	},
	"Alg10_AreneSouveraine": {
		"label": "Arène",
		"title": "ARÈNE SOUVERAINE",
		"domain": DomainRegistry.DomainId.ALGEBRA,
		"scene": "res://world/rooms/Alg10_AreneSouveraine.tscn",
		"size": Vector2(1800.0, 840.0),
		"map_pos": Vector2i(-2, 2),
		"map_span": Vector2i(1, 1),
		"has_sanctuary": false,
		"is_secret": false,
		"is_miniboss": false,
		"is_boss": true,
		"spawn_default": Vector2(1590.0, 630.0),
		"spawn_from_east": Vector2(1590.0, 630.0),
		"spawn_from_west": Vector2(240.0, 630.0),
	},
}

const ALL_ROOM_IDS: Array[String] = [
	"OriginCore",
	"Alg01_Seuil",
	"Alg02_ParvisDesSignes",
	"Alg03_PuitsDesBalances",
	"Alg04_GalerieDesSignes",
	"Alg05_FosseDesFacteurs",
	"Alg06_ChambreDuTheoreme",
	"Alg07_ViaducDesTermes",
	"Alg08_TribunalDuPivot",
	"Alg09_Antichambre",
	"Alg10_AreneSouveraine",
]

## Couloirs réguliers (cellules de grille 2D -> rendus en Line2D sur la Carte 2D du Carnet v2)
const MAP_CORRIDORS: Array[Dictionary] = [
	{"from": Vector2i(5, 1), "to": Vector2i(4, 1), "secret": false}, # Origin <-> Alg01
	{"from": Vector2i(4, 1), "to": Vector2i(3, 1), "secret": false}, # Alg01 <-> Alg02
	{"from": Vector2i(3, 1), "to": Vector2i(2, 1), "secret": false}, # Alg02 <-> Alg03 Mid
	{"from": Vector2i(2, 0), "to": Vector2i(1, 0), "secret": false}, # Alg03 Top <-> Alg04
	{"from": Vector2i(1, 0), "to": Vector2i(0, 0), "secret": false}, # Alg04 <-> Alg07 Top
	{"from": Vector2i(0, 1), "to": Vector2i(0, 2), "secret": false}, # Alg07 South <-> Alg08 North
	{"from": Vector2i(2, 2), "to": Vector2i(1, 2), "secret": false}, # Alg03 Bot <-> Alg05
	{"from": Vector2i(1, 2), "to": Vector2i(0, 2), "secret": false}, # Alg05 <-> Alg08
	{"from": Vector2i(0, 2), "to": Vector2i(-1, 2), "secret": false}, # Alg08 <-> Alg09
	{"from": Vector2i(-1, 2), "to": Vector2i(-2, 2), "secret": false}, # Alg09 <-> Alg10
	{"from": Vector2i(2, 0), "to": Vector2i(3, 0), "secret": true, "secret_room": "Alg06_ChambreDuTheoreme"}, # Alg03 Top <-> Alg06 Secret
]

## Raccourcis persistants (pointillés si fermés, or champagne plein si ouverts)
const MAP_SHORTCUTS: Array[Dictionary] = [
	{
		"id": "shortcut_alg07_alg03",
		"from": Vector2i(0, 1),
		"to": Vector2i(2, 1),
	},
]


static func get_entry(entry_id: String) -> Dictionary:
	for e in ENTRIES:
		if str(e["id"]) == entry_id:
			return e
	return {}


static func get_room_meta(room_id: String) -> Dictionary:
	return CONTINUUM_ROOMS.get(room_id, CONTINUUM_ROOMS["OriginCore"])
