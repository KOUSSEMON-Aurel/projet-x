# PROJET X — REVUE DE CODE CONSOLIDÉE V1.3b (Grand Domaine Algèbre 10 Salles Metroidvania, Carte 2D & Finitions)

- **Date** : 6 décembre 2026
- **Branche Git** : `godot/projet-x`
- **Moteur** : Godot `4.7.2-stable` (`Forward+`, `viewport/hdr_2d=true`, `1280×720`) · Blender `5.3.0` headless Cycles
- **Statut Périmètre** : **Sous-Étape V1.3b complète et validée**. Le **Jalon 2 (Domaine Géométrie)** et la **transformation héros `2C`** restent **strictement gelés** jusqu'au Go explicite d'Aurel.
- **Règle Drive stricte** : Seul ce document Markdown est synchronisé sur Google Drive (`Game/src-review/godot4/`). Toutes les captures PNG et la vidéo MP4 restent strictement en local dans `captures-godot-v1-3b/` (ignoré par `.gitignore`).

---

## 1. Synthèse des 4 Correctifs Polish V1.3a Intégrés

1. **Équilibrage Boss 3 Phases (`entities/boss/boss_sovereign_equation.gd`)** :
   - Calibration des cooldowns (`_boss_hurt_cd = 0.38 / 0.54`, `_impulse_hurt_cd = 2.05`, cross-cooldown `0.42`) et du burst d'Annulation `= 0` (`16` dégâts au lieu de `34`).
   - **Résultat mesuré (`adversarial_playtest.gd` Test 13)** : bot tactique 7/10 = **`25,62 s`** (pile au centre de la cible `22–28 s`), bot mêlée pure = **`66,85 s`**, ratio d'avantage tactique = **`2,61×`** (cible `2,2×–2,8×`), bot spammer = **`31,35 s`**.
2. **Lisibilité Phase 3 Isolation (`entities/boss/boss_sovereign_equation.gd`)** :
   - Orbite des bras portée à **`190 px × 64 px`** (`z_index = -1`, `scale = 0.85`), cœur astrolabe `=` placé au premier plan (`z_index = 2`) — zéro empilement central vérifié visuellement sur la frame Phase 3 du playthrough MP4.
3. **Silhouette *Le Binôme* (`tools/generate_v1_3a_assets_blender.py`)** :
   - Duellistes `+x` (lame-fuseau effilée craie/obsidienne + aileron supérieur) et `−b` (lame-croissant asymétrique or champagne + pointe de faux) entièrement re-sculptés dans Blender Cycles, nettement distincts des bras du Boss final et installés dans `Alg08_TribunalDuPivot.tscn`.
4. **Finitions UI / Audio / Vidéo HDR→SDR** :
   - Bannière de titre de salle tuée immédiatement (`_banner_timer = 0.0`, `visible = false`, `modulate.a = 0.0`) dans `load_room_immediate()` et `_on_room_boss_spawned()` — zéro texte fantôme sous la barre du Boss (vérifié en Test 6 et en vidéo).
   - `armor_ricochet.ogg` adouci dans `tools/postprocess_audio.py` (filtre passe-bas `3800 Hz`, réduction du pic métallique).
   - Encodage FFmpeg Movie Maker corrigé par inversion gamma HDR→SDR (`lutrgb=pow(val/255, 2.15)` + tags `bt709`) : luminance médiane MP4 `[2, 4, 10]` / `mean=12.0` alignée sur le framebuffer Vulkan live `[4, 6, 11]` / `mean=13.3` (vrai noir obsidienne `#07090F`).

---

## 2. Architecture du Grand Domaine Algèbre (11 Salles · 3 LUT · 24 Transitions Bidirectionnelles)

### 2.1 Déclinaisons Atmosphériques LUT (`tools/generate_v1_3b_backdrops.py`)
Générées depuis `docs/assets-incoming/bg_algebra_1b_master.jpg` (`1920×960`, tiers inférieur apaisé `#07090F`) :
- `bg_algebra_threshold.png` (`Alg01`, `Alg02`) : balance céleste et ogives lumineuses argent/champagne.
- `bg_algebra_depths.png` (`Alg03`, `Alg05`, `Alg06`) : brume souterraine froide plus dense et teinte ardoise-obsidienne.
- `bg_algebra_viaduct.png` (`Alg04`, `Alg07`, `Alg08`, `Alg09`, `Alg10`) : hauteurs monumentales à rehauts or champagne `#E6C67A`.

### 2.2 Nouveaux Props Cycles HD (Glyphes Nus · `tools/generate_v1_3b_props_blender.py`)
- `prop_theorem_stele.png` (Stèle `≡` + 3 losanges champagne — `Alg06_ChambreDuTheoreme`)
- `prop_shortcut_pivot.png` (Pivot de raccourci `=` — `Alg07_ViaducDesTermes`)
- `prop_flux_inverter.png` (Inverseur de flux `−` — `Alg04_GalerieDesSignes`)
- `prop_return_beacon.png` (Balise de retour `0` — `Alg10_AreneSouveraine`)

### 2.3 Topologie Metroidvania 2D (11 Salles, 24 `RoomTransitionZone` Bidirectionnelles)
- `OriginCore` `(X=5, Y=1)` ↔ `Alg01_Seuil` `(X=4, Y=1)` ↔ `Alg02_ParvisDesSignes` `(X=3, Y=1)` ↔ **`Alg03_PuitsDesBalances`** `(X=2, Y=0..2 · Sanctuaire 0 #1)`
- **Branche Haute (5C)** : `Alg03 (Ouest-Haut)` ↔ `Alg04_GalerieDesSignes` `(X=1, Y=0 · FluxInverter − + Balance inversée a = −b)` ↔ `Alg07_ViaducDesTermes` `(X=0, Y=0..1 · Pivot-Raccourci = vers Alg03)` ↔ `Alg08_TribunalDuPivot` `(X=0, Y=2 · Mini-Boss Le Binôme)`
- **Branche Basse (2x)** : `Alg03 (Ouest-Bas)` ↔ `Alg05_FosseDesFacteurs` `(X=1, Y=2 · Multiplicateur 2x)` ↔ `Alg08_TribunalDuPivot`
- **Alcôve Secrète** : `Alg03 (Est-Haut)` ↔ `Alg06_ChambreDuTheoreme` `(X=3, Y=0 · Stèle Théorème → 3ᵉ charge Impulsion ◆ ◆ ◆)`
- **Finale** : `Alg08` ↔ `Alg09_Antichambre` `(X=-1, Y=2 · Sanctuaire 0 #2)` ↔ `Alg10_AreneSouveraine` `(X=-2, Y=2 · Boss 3 Phases + Balise 0 retour OriginCore)`
- **Anciennes salles obsolètes supprimées** : `Alg02_Couloir.tscn`, `Alg03_ChambreSignes.tscn`, `Alg04_Antichambre.tscn`, `Alg05_BossArena.tscn`.

---

## 3. Résultats de Validation Automatisée, Performance & Captures Locales

| Suite / Vérification | Résultat exact |
|---|---|
| `tests/run_v1_tests.gd` (headless CLI) | **108 / 108 PASS, 0 FAIL**, 0 erreur console, 0 fuite ObjectDB |
| `tests/adversarial_playtest.gd` (headless physique réelle) | **69 / 69 PASS, 0 FAIL**, 0 erreur console, 0 fuite ObjectDB |
| Graphe 11 salles & Voie Libre | **24 / 24** `RoomTransitionZone` valides et réciproques ; **Branche Haute ET Branche Basse** atteignent `Alg10` avec `awakened_domains == []` |
| Boss 3 Phases (Test 13) | Tactique **`25,62 s`** vs Mêlée pure **`66,85 s`** (**`2,61×`**), Spammer **`31,35 s`**, orbite P3 `>= 170 px` |
| Persistance JSON (Test 15) | Raccourci `Alg07 ↔ Alg03`, victoire `binomial`, Théorème Secret `max_impulse_charges = 3` (`IMPULSION  ◆ ◆ ◆`), Carnet v2 2D restaurés à 100 % |
| Lois Permanentes (`AGENTS.md`) | **0 `_draw()`**, **0 synthèse sinus** (`29` samples CC0 vérifiés + `LICENSES.md`), Héros `2B` 100 % Piste B 2D intouché (`12` anims, `0` résidu 3D) |
| Rendu Vulkan Forward+ (Intel Iris Xe) | GPU moyen **`6,88 ms/frame`** (~145 FPS théorique), CPU **`0,53 ms/frame`** |
| Captures locales (`captures-godot-v1-3b/`) | 6 PNG `1280×720` + `projet_x_v1_3b_algebre_complete.mp4` (**`68,37 s`**, `1280×720` 30 FPS H.264 BT.709 HDR→SDR obsidienne, AAC 48 kHz stéréo `-25,5 dB` / peak `0,0 dB`, `17,45 MB`) |

---

## 4. Code Source Consolidé V1.3b


### `godot-projet-x/core/notebook_catalog.gd` — Catalogue 12 lois observables + Topologie 2D Multi-Strates des 11 salles

```gdscript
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
```


### `godot-projet-x/world/continuum_room.gd` — Salle continue 4 directions + câblage raccourcis, Théorème secret, FluxInverter, Mini-Boss & Boss

```gdscript
class_name ContinuumRoom
extends Node2D

## Salle continue du Continuum (V1.3b : 4 directions + paliers multiples du Puits Alg03).
## Relie automatiquement ses entités (mobs, mécanismes 5A/5C, raccourcis, théorème secret, mini-boss, boss)
## au WorldManager sans aucun portail artificiel.

signal mob_count_changed(remaining: int)
signal mechanism_discovered(entry_id: String)
signal checkpoint_reached(room_id: String, pos: Vector2)
signal secret_reached(secret_id: String)
signal shortcut_opened(shortcut_id: String)
signal theorem_claimed(secret_id: String, notebook_entry_id: String)
signal transition_requested(target_room_id: String, target_spawn_id: String, direction: String)
signal return_to_origin_requested()
signal boss_spawned(boss: BossSovereignEquation)
signal boss_victory_triggered()

const BOSS_SCENE: PackedScene = preload("res://entities/boss/BossSovereignEquation.tscn")

@export var room_id: String = "OriginCore"
@export var room_title: String = "L'ORIGINE"
@export var room_size: Vector2 = Vector2(1800.0, 900.0)
@export var domain_id: DomainRegistry.DomainId = DomainRegistry.DomainId.ORIGIN
@export var edge_west_room: String = ""
@export var edge_east_room: String = ""
@export var edge_north_room: String = ""
@export var edge_south_room: String = ""
@export var auto_combat_focus: bool = false
@export var has_west_wall: bool = true
@export var has_east_wall: bool = true
@export var is_miniboss_room: bool = false
@export var miniboss_id: String = ""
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

	for child in _find_all_children(self):
		if child is MobGlyph:
			var m := child as MobGlyph
			m.juice = juice
			m.hero = hero
			if not m.died.is_connected(_on_mob_died):
				m.died.connect(_on_mob_died)
			if not m.law_observed.is_connected(_on_law_observed):
				m.law_observed.connect(_on_law_observed)
		elif child is MobMultiplier:
			var mm := child as MobMultiplier
			mm.juice = juice
			mm.hero = hero
			if not mm.died.is_connected(_on_any_enemy_died):
				mm.died.connect(_on_any_enemy_died)
			if not mm.split_occurred.is_connected(_on_multiplier_split):
				mm.split_occurred.connect(_on_multiplier_split)
			if not mm.law_observed.is_connected(_on_law_observed):
				mm.law_observed.connect(_on_law_observed)
		elif child is MinibossBinomial:
			var mb := child as MinibossBinomial
			if save_mgr and save_mgr.has_defeated_miniboss("binomial"):
				mb.queue_free()
			else:
				mb.setup(hero, juice)
				if not mb.miniboss_defeated.is_connected(_on_miniboss_binomial_defeated):
					mb.miniboss_defeated.connect(_on_miniboss_binomial_defeated)
		elif child is EqualityBalancePair:
			var eq := child as EqualityBalancePair
			eq.juice = juice
			if not eq.balance_activated.is_connected(_on_balance_activated):
				eq.balance_activated.connect(_on_balance_activated)
		elif child is FluxInverter:
			var fl := child as FluxInverter
			fl.juice = juice
			if not fl.flux_neutralized.is_connected(_on_flux_neutralized):
				fl.flux_neutralized.connect(_on_flux_neutralized)
		elif child is ShortcutPivot:
			var sp := child as ShortcutPivot
			sp.juice = juice
			if save_mgr:
				sp.set_already_opened(save_mgr.is_shortcut_opened(sp.shortcut_id))
			if not sp.shortcut_activated.is_connected(_on_shortcut_activated):
				sp.shortcut_activated.connect(_on_shortcut_activated)
		elif child is TheoremStele:
			var ts := child as TheoremStele
			ts.juice = juice
			if save_mgr:
				ts.set_already_claimed(ts.secret_id in save_mgr.reached_secrets or save_mgr.max_impulse_charges >= 3)
			if not ts.theorem_claimed.is_connected(_on_theorem_claimed):
				ts.theorem_claimed.connect(_on_theorem_claimed)
		elif child is OriginReturnBeacon:
			var ob := child as OriginReturnBeacon
			ob.juice = juice
			if not ob.return_to_origin_requested.is_connected(_on_return_beacon_triggered):
				ob.return_to_origin_requested.connect(_on_return_beacon_triggered)
		elif child is RoomTransitionZone:
			var tz := child as RoomTransitionZone
			if not tz.transition_requested.is_connected(_on_zone_transition_requested):
				tz.transition_requested.connect(_on_zone_transition_requested)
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

	# En Arène Souveraine, lance le duel si non vaincu
	if is_boss_room and save_mgr != null:
		var defeated: bool = save_mgr.is_boss_defeated("sovereign_equation")
		if not defeated:
			call_deferred("_start_boss_encounter")


func apply_world_state(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return
	var alg_awakened: bool = save_mgr.is_domain_awakened("ALGEBRA")

	# 1. Solidification des Nœuds de Superposition (6B)
	for sp in get_superposition_nodes():
		sp.apply_awakened_state(save_mgr.is_domain_awakened(sp.required_domain))

	# 2. Barrières de verrouillage (Raccourci, Mini-Boss, Boss)
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			var locked: bool = false
			if not bar.shortcut_id.is_empty():
				locked = not save_mgr.is_shortcut_opened(bar.shortcut_id)
			elif not bar.miniboss_id.is_empty():
				locked = not save_mgr.has_defeated_miniboss(bar.miniboss_id)
			elif not bar.boss_id.is_empty():
				locked = not save_mgr.is_boss_defeated(bar.boss_id)
			elif is_boss_room:
				locked = not save_mgr.is_boss_defeated("sovereign_equation")
			elif is_miniboss_room and not miniboss_id.is_empty():
				locked = not save_mgr.has_defeated_miniboss(miniboss_id)
			bar.set_locked(locked, false)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			var unlocked: bool = true
			if not tz.required_shortcut_id.is_empty():
				unlocked = unlocked and save_mgr.is_shortcut_opened(tz.required_shortcut_id)
			if not tz.required_miniboss_id.is_empty():
				unlocked = unlocked and save_mgr.has_defeated_miniboss(tz.required_miniboss_id)
			if not tz.required_boss_id.is_empty():
				unlocked = unlocked and save_mgr.is_boss_defeated(tz.required_boss_id)
			tz.set_unlocked(unlocked)
		elif n is ShortcutPivot:
			var piv := n as ShortcutPivot
			piv.set_already_opened(save_mgr.is_shortcut_opened(piv.shortcut_id))
		elif n is TheoremStele:
			var ts := n as TheoremStele
			ts.set_already_claimed(ts.secret_id in save_mgr.reached_secrets or save_mgr.max_impulse_charges >= 3)
		elif n is OriginReturnBeacon:
			(n as OriginReturnBeacon).set_beacon_active(save_mgr.is_boss_defeated("sovereign_equation"), false)

	# 3. Sceau Ouest & conduit lumineux dans OriginCore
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

	var core_glow: CanvasItem = get_node_or_null("OriginMonument/CoreAwakenedGlow") as CanvasItem
	if core_glow:
		core_glow.visible = alg_awakened


func get_spawn_position(spawn_id: String) -> Vector2:
	var sp_root: Node = get_node_or_null("SpawnPoints")
	if sp_root:
		if not spawn_id.is_empty():
			var marker: Node2D = sp_root.get_node_or_null(spawn_id) as Node2D
			if marker:
				return marker.position
		var fallback: Node2D = sp_root.get_node_or_null("default") as Node2D
		if fallback:
			return fallback.position
	return Vector2.ZERO


func get_transition_zones() -> Array[RoomTransitionZone]:
	var out: Array[RoomTransitionZone] = []
	for n in _find_all_children(self):
		if n is RoomTransitionZone:
			out.append(n as RoomTransitionZone)
	return out


func get_superposition_nodes() -> Array[SuperpositionPlatform]:
	var out: Array[SuperpositionPlatform] = []
	for n in _find_all_children(self):
		if n is SuperpositionPlatform:
			out.append(n as SuperpositionPlatform)
	return out


func get_alive_enemy_count() -> int:
	var count: int = 0
	for n in _find_all_children(self):
		if (n is MobGlyph or n is MobMultiplier) and is_instance_valid(n) and not n.is_queued_for_deletion():
			count += 1
		elif n is BinomialDuelist and is_instance_valid(n) and (n as BinomialDuelist).is_alive():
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
	boss.arena_center = Vector2(room_size.x * 0.5, 435.0)
	boss.floor_y = 640.0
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
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			if bar.boss_id == "sovereign_equation" or (is_boss_room and bar.shortcut_id.is_empty() and bar.miniboss_id.is_empty()):
				bar.set_locked(false, true)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			if tz.required_boss_id == "sovereign_equation":
				tz.set_unlocked(true)
		elif n is OriginReturnBeacon:
			(n as OriginReturnBeacon).set_beacon_active(true, true)
	boss_victory_triggered.emit()


func _on_mob_died(_mob: MobGlyph) -> void:
	call_deferred("_emit_mob_count")


func _on_any_enemy_died(_mob: Node) -> void:
	call_deferred("_emit_mob_count")


func _on_law_observed(entry_id: String) -> void:
	mechanism_discovered.emit(entry_id)


func _on_multiplier_split(clone_a: MobMultiplier, clone_b: MobMultiplier) -> void:
	for c in [clone_a, clone_b]:
		if is_instance_valid(c):
			if not c.died.is_connected(_on_any_enemy_died):
				c.died.connect(_on_any_enemy_died)
			if not c.law_observed.is_connected(_on_law_observed):
				c.law_observed.connect(_on_law_observed)
	call_deferred("_emit_mob_count")


func _on_miniboss_binomial_defeated() -> void:
	if _save_mgr:
		_save_mgr.mark_miniboss_defeated("binomial")
		_save_mgr.save_to_file()
	for n in _find_all_children(self):
		if n is ArenaLockBarrier:
			var bar := n as ArenaLockBarrier
			if bar.miniboss_id == "binomial" or (is_miniboss_room and bar.shortcut_id.is_empty()):
				bar.set_locked(false, true)
		elif n is RoomTransitionZone:
			var tz := n as RoomTransitionZone
			if tz.required_miniboss_id == "binomial":
				tz.set_unlocked(true)
	mechanism_discovered.emit("miniboss_binomial")
	call_deferred("_emit_mob_count")


func _on_shortcut_activated(sid: String) -> void:
	for n in _find_all_children(self):
		if n is ArenaLockBarrier and (n as ArenaLockBarrier).shortcut_id == sid:
			(n as ArenaLockBarrier).set_locked(false, true)
		elif n is RoomTransitionZone and (n as RoomTransitionZone).required_shortcut_id == sid:
			(n as RoomTransitionZone).set_unlocked(true)
	shortcut_opened.emit(sid)


func _on_theorem_claimed(sid: String, entry_id: String) -> void:
	theorem_claimed.emit(sid, entry_id)


func _on_flux_neutralized() -> void:
	mechanism_discovered.emit("polarity_double_neg")


func _on_zone_transition_requested(target_room_id: String, target_spawn_id: String, direction: String) -> void:
	transition_requested.emit(target_room_id, target_spawn_id, direction)


func _on_return_beacon_triggered() -> void:
	return_to_origin_requested.emit()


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


### `godot-projet-x/world/world_manager.gd` — Gestionnaire Continuum 4 directions, persistance 3e charge, zéro bannière fantôme Boss

```gdscript
class_name WorldManager
extends Node2D

## Gestionnaire du Continuum V1.3b — Grand Domaine Algèbre 10 Salles Metroidvania :
##   - Charge bord-à-bord (4 directions + paliers multiples via RoomTransitionZone) les 11 salles continues.
##   - Conserve l'état persistant du héros (PV, Résonance, propriété stockée, max_impulse_charges 2->3).
##   - Pilote la sauvegarde JSON (raccourcis, mini-boss, secrets), le Carnet v2 (Carte 2D + 12 lois),
##     le Menu Pause, l'audio 7C CC0 et l'Onde d'Axiome.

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
@onready var impulse_charges_lbl: Label = $HudLayer/TopLeft/ImpulseCharges
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var room_banner: Label = $HudLayer/RoomBanner
@onready var carnet_toast: Label = $HudLayer/CarnetToast

# Overlays propres (Carnet v2 + Pause + Commandes)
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
	hero.resonance_healed.connect(_on_hero_resonance_healed)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)
	hero.property_system.impulse_charges_changed.connect(_on_impulse_charges_changed)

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
		hero.property_system.set_max_impulse_charges(save_mgr.max_impulse_charges)
		hero.property_system.set_held_property(save_mgr.get_property_enum())
		hero.hp = clampi(save_mgr.hero_hp, 1, hero.max_hp)
		var target_id: String = save_mgr.current_room_id
		if not NotebookCatalog.CONTINUUM_ROOMS.has(target_id):
			target_id = "OriginCore"
		load_room_immediate(target_id, save_mgr.checkpoint_pos if target_id == save_mgr.checkpoint_room_id else Vector2.ZERO)
	else:
		save_mgr.reset_new_game()
		hero.first_absorption_slow = true
		hero.property_system.set_max_impulse_charges(2)
		hero.property_system.reset()
		hero.hp = hero.max_hp
		save_mgr.save_to_file()
		load_room_immediate("OriginCore", Vector2.ZERO)

	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(hero.property_system.resonance, PropertySystem.MAX_RESONANCE)
	_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)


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

	# Filet de sécurité 4 directions pour les salles à sorties simples par bord (si non intercepté par RoomTransitionZone)
	if not current_room.edge_west_room.is_empty() and hero.global_position.x <= 32.0:
		transition_to_room(current_room.edge_west_room, "east")
	elif not current_room.edge_east_room.is_empty() and hero.global_position.x >= current_room.room_size.x - 32.0:
		transition_to_room(current_room.edge_east_room, "west")
	elif not current_room.edge_north_room.is_empty() and hero.global_position.y <= 34.0:
		transition_to_room(current_room.edge_north_room, "south")
	elif not current_room.edge_south_room.is_empty() and hero.global_position.y >= current_room.room_size.y - 26.0:
		transition_to_room(current_room.edge_south_room, "north")


func transition_to_room(target_room_id: String, entered_from_side: String) -> void:
	var spawn_id: String = "default"
	var dir: String = "west"
	match entered_from_side:
		"east":
			spawn_id = "from_east"
			dir = "west"
		"west":
			spawn_id = "from_west"
			dir = "east"
		"north":
			spawn_id = "from_north"
			dir = "south"
		"south":
			spawn_id = "from_south"
			dir = "north"
	transition_to_spawn(target_room_id, spawn_id, dir)


func transition_to_spawn(target_room_id: String, target_spawn_id: String, direction: String = "west") -> void:
	if _is_transitioning or target_room_id.is_empty():
		return
	_is_transitioning = true
	if juice:
		juice.clear_hitstop()

	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, 0.13).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var face: int = 0
		if direction == "west":
			face = -1
		elif direction == "east":
			face = 1
		load_room_immediate(target_room_id, Vector2.ZERO, face, target_spawn_id)
		_save_current_progress()
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.13).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.28
	)


func load_room_immediate(target_room_id: String, spawn_override: Vector2 = Vector2.ZERO, face_dir: int = 0, spawn_id: String = "") -> ContinuumRoom:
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

	# V1.3b polish : coupe immédiatement toute bannière précédente (zéro texte fantôme sous la barre Boss !)
	_banner_timer = 0.0
	if room_banner:
		room_banner.visible = false
		room_banner.modulate.a = 0.0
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
	current_room.shortcut_opened.connect(_on_shortcut_opened)
	current_room.theorem_claimed.connect(_on_theorem_claimed)
	current_room.transition_requested.connect(_on_room_transition_requested)
	current_room.return_to_origin_requested.connect(_on_return_to_origin_requested)
	current_room.boss_spawned.connect(_on_room_boss_spawned)
	current_room.boss_victory_triggered.connect(_on_boss_victory_axiom_wave)

	var spawn_pos: Vector2 = spawn_override
	if spawn_pos == Vector2.ZERO and not spawn_id.is_empty():
		spawn_pos = current_room.get_spawn_position(spawn_id)
	if spawn_pos == Vector2.ZERO:
		spawn_pos = current_room.get_spawn_position("default")
	if spawn_pos == Vector2.ZERO:
		spawn_pos = meta["spawn_default"] as Vector2

	hero.place_in_room(spawn_pos, face_dir)
	var ml: int = 64 if current_room.has_west_wall else 0
	var mr: int = 74 if current_room.has_east_wall else 0
	hero.set_camera_limits(current_room.room_size, ml, mr)
	juice.set_room_bounds(current_room.room_size)
	audio.set_domain(current_room.domain_id)
	hero.property_system.refill_impulse_charges()
	_edge_grace_timer = maxf(_edge_grace_timer, 0.25)

	current_room.configure_room(hero, juice, save_mgr)
	juice.set_combat_focus(current_room.auto_combat_focus and current_room.get_alive_enemy_count() > 0)
	if not current_room.is_boss_room:
		_show_room_banner(current_room.room_title)
	return current_room


func _on_room_transition_requested(target_room_id: String, target_spawn_id: String, direction: String) -> void:
	if _is_transitioning or _edge_grace_timer > 0.0:
		return
	transition_to_spawn(target_room_id, target_spawn_id, direction)


func _on_return_to_origin_requested() -> void:
	if _is_transitioning:
		return
	transition_to_spawn("OriginCore", "default", "east")


func _on_shortcut_opened(shortcut_id: String) -> void:
	if save_mgr.mark_shortcut_opened(shortcut_id):
		_save_current_progress()
		_show_carnet_toast("=  ·  RACCOURCI DU PUITS DÉVERROUILLÉ")


func _on_theorem_claimed(secret_id: String, notebook_entry_id: String) -> void:
	save_mgr.mark_secret(secret_id)
	save_mgr.max_impulse_charges = 3
	hero.property_system.set_max_impulse_charges(3)
	hero.property_system.refill_impulse_charges()
	if not notebook_entry_id.is_empty():
		save_mgr.discover_notebook(notebook_entry_id)
	_save_current_progress()
	if impulse_charges_lbl:
		impulse_charges_lbl.visible = true
		_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)
	_show_room_banner("THÉORÈME D'ÉQUILIBRE  ·  3ᵉ CHARGE D'IMPULSION")
	_show_carnet_toast("CARNET  ·  Théorème d'Équilibre (◆ ◆ ◆)")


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
	_banner_timer = 0.0
	if room_banner:
		room_banner.visible = false
		room_banner.modulate.a = 0.0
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
	_show_carnet_toast("1er SCEAU ÉVEILLÉ  ·  BALISE 0 ACTIVE")


func _on_hero_property_absorbed(prop: PropertySystem.PropertyType) -> void:
	save_mgr.has_ever_absorbed = true
	save_mgr.set_property_from_enum(prop)
	var entry_id: String = "prop_invert" if prop == PropertySystem.PropertyType.NEGATE else "alg_balance_pair"
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
	_save_current_progress()


func _on_hero_equality_constructed() -> void:
	if save_mgr.discover_notebook("construct_equality"):
		_show_carnet_toast("CARNET  ·  Construction =")
		_save_current_progress()


func _on_hero_resonance_healed() -> void:
	if save_mgr.discover_notebook("resonance_heal_choice"):
		_show_carnet_toast("CARNET  ·  Soin de Résonance")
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
		_edge_grace_timer = 0.28
	)


func _save_current_progress() -> void:
	save_mgr.set_property_from_enum(hero.property_system.held_property)
	save_mgr.max_impulse_charges = hero.property_system.max_impulse_charges
	save_mgr.hero_hp = hero.hp
	save_mgr.save_to_file()


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	save_mgr.hero_hp = cur
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = hero.property_system.max_impulse_charges >= 3
			if impulse_charges_lbl.visible:
				_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = true
			_on_impulse_charges_changed(hero.property_system.impulse_charges, hero.property_system.max_impulse_charges)


func _on_impulse_charges_changed(cur: int, maximum: int) -> void:
	if impulse_charges_lbl == null:
		return
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	impulse_charges_lbl.text = "IMPULSION  " + pips.strip_edges()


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


### `godot-projet-x/ui/carnet_overlay.gd` — Carnet de Terrain v2 : Carte 2D Multi-Strates + pagination 2×3 des 12 lois

```gdscript
class_name CarnetOverlay
extends Control

## Carnet de Terrain v2 (V1.3b — Grand Domaine Algèbre 10 Salles) :
##   - Fond très opaque (0.96) masquant complètement le HUD et la barre de boss.
##   - En haut : vraie Carte 2D Multi-Strates (Haut Y=0 / Milieu Y=1 / Bas Y=2) des 11 salles
##     aux coordonnées (X, Y) réelles, couloirs, raccourci Alg07 ↔ Alg03 (pointillé fermé / or ouvert),
##     icônes Sanctuaires '0', icône Secrète (si découverte), losange blanc '◆' actuel et 4 Sceaux.
##   - En dessous : 12 lois observables réparties proprement sur 2 pages 2×3 (6 cartes/page, zéro débordement)
##     avec mini-diagrammes vectoriels animés (100 % Node2D/Line2D/Sprite2D — ZÉRO _draw() !).

signal closed()

const CARDS_PER_PAGE: int = 6

var _diagram_holders: Array[Dictionary] = []
var _current_page: int = 0
var _total_pages: int = 2
var _card_nodes: Array[Control] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_collect_cards_and_diagrams()
	var btn_close: Button = get_node_or_null("Header/BtnCloseCarnet") as Button
	if btn_close:
		btn_close.pressed.connect(func() -> void: closed.emit())
	var btn_prev: Button = get_node_or_null("PageBar/BtnPrevPage") as Button
	var btn_next: Button = get_node_or_null("PageBar/BtnNextPage") as Button
	if btn_prev:
		btn_prev.pressed.connect(func() -> void: set_page(_current_page - 1))
	if btn_next:
		btn_next.pressed.connect(func() -> void: set_page(_current_page + 1))
	set_page(0)


func _collect_cards_and_diagrams() -> void:
	_diagram_holders.clear()
	_card_nodes.clear()
	var cards_root: Node = get_node_or_null("CardsContainer")
	if cards_root == null:
		return
	for entry in NotebookCatalog.ENTRIES:
		var eid: String = str(entry["id"])
		var card: Control = cards_root.get_node_or_null("Card_" + eid) as Control
		if card == null:
			continue
		_card_nodes.append(card)
		var diag: Node2D = card.get_node_or_null("DiagramRoot") as Node2D
		if diag:
			_diagram_holders.append({
				"kind": str(card.get_meta("diagram_kind", "")),
				"node": diag,
			})
	_total_pages = maxi(1, int(ceil(float(_card_nodes.size()) / float(CARDS_PER_PAGE))))


func set_page(page_idx: int) -> void:
	_current_page = clampi(page_idx, 0, maxi(0, _total_pages - 1))
	var start_i: int = _current_page * CARDS_PER_PAGE
	var end_i: int = start_i + CARDS_PER_PAGE
	for i in range(_card_nodes.size()):
		_card_nodes[i].visible = (i >= start_i and i < end_i)
	var page_lbl: Label = get_node_or_null("PageBar/PageLabel") as Label
	if page_lbl:
		page_lbl.text = "PAGE  %d / %d" % [_current_page + 1, _total_pages]
	var btn_prev: Button = get_node_or_null("PageBar/BtnPrevPage") as Button
	var btn_next: Button = get_node_or_null("PageBar/BtnNextPage") as Button
	if btn_prev:
		btn_prev.disabled = (_current_page <= 0)
	if btn_next:
		btn_next.disabled = (_current_page >= _total_pages - 1)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		if _current_page < _total_pages - 1:
			set_page(_current_page + 1)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		if _current_page > 0:
			set_page(_current_page - 1)
			get_viewport().set_input_as_handled()


func refresh_from_save(save_mgr: SaveManager) -> void:
	if save_mgr == null:
		return

	var secret_discovered: bool = (
		("Alg06_ChambreDuTheoreme" in save_mgr.visited_rooms)
		or ("theorem_equilibrium_alg06" in save_mgr.reached_secrets)
		or ("secret_theorem_charges" in save_mgr.discovered_notebook)
	)

	# 1. Carte 2D Multi-Strates (11 salles aux coordonnées X, Y)
	var map_root: Node = get_node_or_null("MapBand/MapNodes")
	if map_root:
		for room_id in NotebookCatalog.ALL_ROOM_IDS:
			var rmeta: Dictionary = NotebookCatalog.get_room_meta(room_id)
			var slot: Control = map_root.get_node_or_null("Node_" + room_id) as Control
			if slot == null:
				continue
			var is_secret_room: bool = bool(rmeta.get("is_secret", false))
			if is_secret_room:
				slot.visible = secret_discovered
				if not secret_discovered:
					continue

			var visited: bool = room_id in save_mgr.visited_rooms
			var is_current: bool = room_id == save_mgr.current_room_id
			var box: Panel = slot.get_node_or_null("RoomBox") as Panel
			var diamond: Label = slot.get_node_or_null("CurrentDiamond") as Label
			var lbl: Label = slot.get_node_or_null("RoomLabel") as Label
			var badge: Label = slot.get_node_or_null("IconBadge") as Label

			if box:
				var sb: StyleBoxFlat = box.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
				if is_current:
					sb.bg_color = Color(0.14, 0.17, 0.26, 0.98)
					sb.border_color = DomainRegistry.COLOR_CHALK
					sb.set_border_width_all(2)
				elif visited:
					sb.bg_color = Color(0.08, 0.10, 0.16, 0.96)
					sb.border_color = DomainRegistry.COLOR_GOLD
					sb.set_border_width_all(1)
				else:
					sb.bg_color = Color(0.036, 0.044, 0.072, 0.72)
					sb.border_color = Color(0.32, 0.37, 0.48, 0.44)
					sb.set_border_width_all(1)
				box.add_theme_stylebox_override("panel", sb)

			if diamond:
				diamond.visible = is_current
			if lbl:
				if is_current:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
				elif visited:
					lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
				else:
					lbl.add_theme_color_override("font_color", Color(0.52, 0.57, 0.68, 0.55))
			if badge:
				badge.modulate.a = 1.0 if (visited or is_current) else 0.42

	# Couloir secret Alg03 <-> Alg06
	var sec_corridor: CanvasItem = get_node_or_null("MapBand/CorridorsLayer/SecretCorridor_Alg06") as CanvasItem
	if sec_corridor:
		sec_corridor.visible = secret_discovered

	# 2. Raccourcis persistants (pointillés si fermés, or champagne continu si ouverts)
	var sc_layer: Node = get_node_or_null("MapBand/ShortcutsLayer")
	if sc_layer:
		for sc in NotebookCatalog.MAP_SHORTCUTS:
			var sid: String = str(sc["id"])
			var opened: bool = save_mgr.is_shortcut_opened(sid)
			var dashed: CanvasItem = sc_layer.get_node_or_null("Dashed_" + sid) as CanvasItem
			var solid: CanvasItem = sc_layer.get_node_or_null("Solid_" + sid) as CanvasItem
			var tick: Label = sc_layer.get_node_or_null("Tick_" + sid) as Label
			if dashed:
				dashed.visible = not opened
			if solid:
				solid.visible = opened
			if tick:
				tick.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if opened else Color(0.55, 0.60, 0.72, 0.48))

	# 3. Mise à jour des 4 Sceaux
	var alg_lit: bool = save_mgr.is_domain_awakened("ALGEBRA")
	var seal_w: Label = get_node_or_null("MapBand/SealsRow/SealAlg") as Label
	if seal_w:
		seal_w.text = "◆ = Algèbre" if alg_lit else "◇ = Algèbre"
		seal_w.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD if alg_lit else Color(0.55, 0.60, 0.70, 0.55))

	# 4. Mise à jour des 12 cartes du Carnet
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
	set_page(_current_page)


func _process(_delta: float) -> void:
	if not visible:
		return
	var t: float = Time.get_ticks_msec() * 0.0028
	for item in _diagram_holders:
		var kind: String = str(item["kind"])
		var d: Node2D = item["node"] as Node2D
		if not is_instance_valid(d) or not d.is_visible_in_tree():
			continue
		match kind:
			"balance":
				var a: Node2D = d.get_node_or_null("PlatA") as Node2D
				var b: Node2D = d.get_node_or_null("PlatB") as Node2D
				var dy: float = sin(t * 1.5) * 8.0
				if a:
					a.position.y = 4.0 + dy
				if b:
					b.position.y = 4.0 - dy
			"invert":
				var orb: Node2D = d.get_node_or_null("Orb") as Node2D
				if orb:
					orb.position.x = sin(t * 1.9) * 26.0
					orb.rotation = t * 2.5
			"cancel_zero":
				var gp: Node2D = d.get_node_or_null("GlyphP") as Node2D
				var gm: Node2D = d.get_node_or_null("GlyphM") as Node2D
				var ring: Node2D = d.get_node_or_null("BurstRing") as Node2D
				var u: float = fmod(t * 0.65, 1.0)
				if gp:
					gp.position.x = lerpf(-34.0, -4.0, minf(1.0, u * 1.4))
				if gm:
					gm.position.x = lerpf(34.0, 4.0, minf(1.0, u * 1.4))
				if ring:
					var sc: float = lerpf(0.06, 0.22, clampf((u - 0.55) / 0.45, 0.0, 1.0))
					ring.scale = Vector2(sc, sc)
					ring.modulate.a = 1.0 - clampf((u - 0.55) / 0.45, 0.0, 1.0)
			"double_neg":
				var target: Node2D = d.get_node_or_null("FlipGlyph") as Node2D
				if target:
					target.rotation = sin(t * 1.8) * 0.45
					var flip_on: bool = sin(t * 1.8) > 0.0
					target.modulate = DomainRegistry.COLOR_CHALK if flip_on else DomainRegistry.COLOR_GOLD
			"construct":
				var bar: Node2D = d.get_node_or_null("Bar") as Node2D
				var dot: Node2D = d.get_node_or_null("BounceDot") as Node2D
				if bar:
					bar.scale.x = 0.20 + 0.02 * sin(t * 2.0)
				if dot:
					dot.position.y = -12.0 - absf(sin(t * 2.4)) * 11.0
			"multiplier_2x":
				var ca: Node2D = d.get_node_or_null("CloneA") as Node2D
				var cb: Node2D = d.get_node_or_null("CloneB") as Node2D
				var sp: float = 16.0 + (0.5 + 0.5 * sin(t * 1.5)) * 26.0
				if ca:
					ca.position.x = -sp
				if cb:
					cb.position.x = sp
			"bridge":
				var la: Node2D = d.get_node_or_null("PlatA") as Node2D
				var lb: Node2D = d.get_node_or_null("PlatB") as Node2D
				var align: float = 0.5 + 0.5 * sin(t * 1.3)
				if la:
					la.position.y = lerpf(10.0, -2.0, align)
				if lb:
					lb.position.y = lerpf(-12.0, -2.0, align)
			"binomial":
				var dx: Node2D = d.get_node_or_null("BinX") as Node2D
				var db: Node2D = d.get_node_or_null("BinB") as Node2D
				if dx:
					dx.position.y = sin(t * 1.8) * 7.0
				if db:
					db.position.y = -sin(t * 1.8) * 7.0
			"theorem_secret":
				var st: Node2D = d.get_node_or_null("Stele") as Node2D
				if st:
					st.position.y = sin(t * 1.4) * 4.0
			"resonance_heal":
				var halo: Node2D = d.get_node_or_null("Halo") as Node2D
				if halo:
					var s: float = 0.20 + 0.05 * sin(t * 2.0)
					halo.scale = Vector2(s, s)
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


### `godot-projet-x/entities/mechanisms/room_transition_zone.gd` — Zone de transition 4 directions + paliers multiples (Puits Alg03) + garde raccourci/boss

```gdscript
class_name RoomTransitionZone
extends Area2D

## Zone de transition continue 4 directions (Ouest / Est / Nord / Sud + paliers multiples du Puits Alg03).
## Zéro portail artificiel : franchir une ouverture nommée transfère vers `target_room_id:target_spawn_id`.

signal transition_requested(target_room_id: String, target_spawn_id: String, direction: String)

@export var exit_id: String = "exit_west"
@export var target_room_id: String = ""
@export var target_spawn_id: String = "default"
@export var direction: String = "west" # "west", "east", "north", "south"
@export var required_shortcut_id: String = ""
@export var required_miniboss_id: String = ""
@export var required_boss_id: String = ""

var is_unlocked: bool = true
var _triggered_cooldown: float = 0.0


func _ready() -> void:
	add_to_group("transition_zones")
	body_entered.connect(_on_body_entered)


func set_unlocked(unlocked: bool) -> void:
	is_unlocked = unlocked


func _physics_process(delta: float) -> void:
	if _triggered_cooldown > 0.0:
		_triggered_cooldown = maxf(0.0, _triggered_cooldown - delta)
		return
	if not is_unlocked or target_room_id.is_empty():
		return
	for b in get_overlapping_bodies():
		if b is HeroController:
			_emit_transition()
			return


func _on_body_entered(body: Node) -> void:
	if _triggered_cooldown > 0.0 or not is_unlocked or target_room_id.is_empty():
		return
	if body is HeroController:
		_emit_transition()


func _emit_transition() -> void:
	_triggered_cooldown = 0.45
	transition_requested.emit(target_room_id, target_spawn_id, direction)
```


### `godot-projet-x/entities/mechanisms/shortcut_pivot.gd` — Pivot-Raccourci persistant '=' (Alg07 ↔ Alg03)

```gdscript
class_name ShortcutPivot
extends Area2D

## Pivot-Raccourci persistant '=' (Alg07_ViaducDesTermes -> Alg03_PuitsDesBalances).
## Frapper ou envoyer une Impulsion '=' / '−' sur le pivot ouvre définitivement la barrière associée
## et sauvegarde l'identifiant dans SaveManager.opened_shortcuts.

signal shortcut_activated(shortcut_id: String)

@export var shortcut_id: String = "shortcut_alg07_alg03"

var juice: ArenaJuice = null
var is_opened: bool = false

@onready var pivot_sprite: Sprite2D = $PivotSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _init() -> void:
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	_refresh_visuals()


func set_already_opened(opened: bool) -> void:
	is_opened = opened
	_refresh_visuals()


func _process(delta: float) -> void:
	if pivot_sprite:
		var target_rot: float = 0.0 if is_opened else sin(Time.get_ticks_msec() * 0.0022) * 0.14
		pivot_sprite.rotation = lerpf(pivot_sprite.rotation, target_rot, delta * 5.0)


func take_hero_hit(_damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_activate()


func on_mechanism_hit(_part_id: String, _damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_activate()


func apply_impulse_property(_prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	_activate()


func _activate() -> void:
	if is_opened:
		return
	is_opened = true
	_refresh_visuals()
	shortcut_activated.emit(shortcut_id)
	if juice:
		juice.trigger_hitstop(0.065, pivot_sprite)
		juice.add_camera_shake(0.42, Vector2.RIGHT)
		juice.trigger_shockwave(global_position, 0.48, 0.048, 0.38, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2.UP, 24)
		if juice.audio:
			juice.audio.play_construct_equals()


func _refresh_visuals() -> void:
	if pivot_sprite:
		pivot_sprite.modulate = Color(1.08, 1.00, 0.80, 1.0) if is_opened else Color(0.76, 0.80, 0.88, 0.92)
	if glow_sprite:
		glow_sprite.modulate = Color(0.95, 0.82, 0.50, 0.56) if is_opened else Color(0.76, 0.82, 0.92, 0.24)
```


### `godot-projet-x/entities/mechanisms/theorem_stele.gd` — Stèle secrète Alg06 (max_impulse_charges 2 → 3 permanent)

```gdscript
class_name TheoremStele
extends Area2D

## Stèle du Théorème d'Équilibre (Alg06_ChambreDuTheoreme).
## Récompense permanente secrète : porte max_impulse_charges de 2 à 3 (3e losange champagne HUD)
## et enregistre `secret_theorem_charges` dans le Carnet de Terrain.

signal theorem_claimed(secret_id: String, notebook_entry_id: String)

@export var secret_id: String = "theorem_equilibrium_alg06"
@export var notebook_entry_id: String = "secret_theorem_charges"

var juice: ArenaJuice = null
var is_claimed: bool = false

@onready var stele_sprite: Sprite2D = $SteleSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _init() -> void:
	add_to_group("secrets")
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("secrets")
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	_refresh_visuals()


func set_already_claimed(claimed: bool) -> void:
	is_claimed = claimed
	_refresh_visuals()


func _process(_delta: float) -> void:
	if stele_sprite and not is_claimed:
		stele_sprite.position.y = -68.0 + sin(Time.get_ticks_msec() * 0.0024) * 5.0


func _on_body_entered(body: Node) -> void:
	if body is HeroController:
		_claim(body as HeroController)


func take_hero_hit(_damage: int, _hit_dir: Vector2, hero_node: Node) -> void:
	if hero_node is HeroController:
		_claim(hero_node as HeroController)


func _claim(hero_node: HeroController) -> void:
	if is_claimed:
		return
	is_claimed = true
	_refresh_visuals()
	if is_instance_valid(hero_node):
		hero_node.property_system.set_max_impulse_charges(3)
		hero_node.property_system.refill_impulse_charges()
		hero_node.grant_resonance(100.0)
	theorem_claimed.emit(secret_id, notebook_entry_id)
	if juice:
		juice.trigger_hitstop(0.08, stele_sprite)
		juice.add_camera_shake(0.40, Vector2.UP)
		juice.trigger_shockwave(global_position + Vector2(0.0, -64.0), 0.56, 0.052, 0.48, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -64.0), "gold", Vector2.UP, 32)
		if juice.audio:
			juice.audio.play_secret_shard()


func _refresh_visuals() -> void:
	if stele_sprite:
		stele_sprite.modulate = Color(0.86, 0.80, 0.64, 0.52) if is_claimed else Color(1.08, 1.02, 0.86, 1.0)
	if glow_sprite:
		glow_sprite.modulate = Color(0.92, 0.80, 0.50, 0.16) if is_claimed else Color(0.96, 0.84, 0.54, 0.54)
```


### `godot-projet-x/entities/mechanisms/flux_inverter.gd` — Inverseur de Flux '−' (Temps 1 de l'énigme 5C non-contournable d'Alg04)

```gdscript
class_name FluxInverter
extends Area2D

## Inverseur de Flux '−' (Alg04_GalerieDesSignes — Temps 1 de l'énigme systémique 5C en 2 temps).
## Tant qu'il est actif (`is_repelling == true`), son champ horizontal repousse violemment le héros
## vers l'Est, rendant le passage infranchissable en course/dash.
## Envoyer une Impulsion 3C [ − ] sur le pylône inverse sa polarité (−(−) = +), coupe le souffle
## et ouvre un courant doux vers l'Ouest !

signal flux_neutralized()

@export var push_dir_x: float = 1.0 # +1.0 = repousse vers l'Est (bloque avancée Ouest)
@export var push_force: float = 1080.0
@export var field_length: float = 280.0
@export var field_height: float = 220.0

var juice: ArenaJuice = null
var is_repelling: bool = true

@onready var pylon_sprite: Sprite2D = $PylonSprite
@onready var glow_sprite: Sprite2D = $SoftGlow
@onready var field_area: Area2D = $FluxFieldArea
@onready var field_line_top: Line2D = $FluxLineTop
@onready var field_line_mid: Line2D = $FluxLineMid
@onready var field_line_bot: Line2D = $FluxLineBot


func _init() -> void:
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	_configure_field_geometry()
	_refresh_visuals()


func _configure_field_geometry() -> void:
	var dir: float = signf(push_dir_x) if absf(push_dir_x) > 0.1 else 1.0
	if field_area:
		field_area.position = Vector2(dir * field_length * 0.5, -24.0)
		var cs: CollisionShape2D = field_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs and cs.shape is RectangleShape2D:
			var r: RectangleShape2D = (cs.shape as RectangleShape2D).duplicate() as RectangleShape2D
			r.size = Vector2(field_length, field_height)
			cs.shape = r
	var xs: Array[float] = [dir * 18.0, dir * (field_length * 0.5), dir * field_length]
	for pair in [[field_line_top, -82.0], [field_line_mid, -24.0], [field_line_bot, 34.0]]:
		var l: Line2D = pair[0]
		var ly: float = pair[1]
		if l:
			l.clear_points()
			for x in xs:
				l.add_point(Vector2(x, ly))


func _physics_process(delta: float) -> void:
	var t: float = Time.get_ticks_msec() * 0.008
	if is_repelling:
		if field_line_top:
			field_line_top.modulate.a = 0.42 + sin(t) * 0.18
		if field_line_mid:
			field_line_mid.modulate.a = 0.62 + cos(t * 1.2) * 0.18
		if field_line_bot:
			field_line_bot.modulate.a = 0.42 + sin(t + 1.4) * 0.18
		if field_area:
			for b in field_area.get_overlapping_bodies():
				if b is HeroController:
					var h := b as HeroController
					# Annule toute avancée contre le flux '−' (y compris dash !) et repousse fermement
					var dir: float = signf(push_dir_x) if absf(push_dir_x) > 0.1 else 1.0
					if signf(h.velocity.x) == -dir:
						h.velocity.x = dir * 240.0
					h.velocity.x = clampf(h.velocity.x + dir * push_force * delta * 3.8, -680.0, 680.0)
					if juice and randf() < 0.25:
						juice.spawn_particles(get_parent(), h.global_position + Vector2(0.0, -32.0), "gold", Vector2(dir, -0.1), 2)
	else:
		for l in [field_line_top, field_line_mid, field_line_bot]:
			if l:
				l.modulate.a = 0.16 + sin(t * 0.5) * 0.05


func take_hero_hit(_damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	# La mêlée pure rebondit sur le pylône tant que la polarité n'est pas inversée par Impulsion '−' !
	if is_repelling and juice:
		juice.add_camera_shake(0.18, Vector2(push_dir_x, 0.0))
		juice.spawn_particles(get_parent(), global_position, "gold", Vector2(push_dir_x, -0.2), 8)
		if juice.audio:
			juice.audio.play_armor_ricochet()


func on_mechanism_hit(_part_id: String, damage: int, hit_dir: Vector2, hero_node: Node) -> void:
	take_hero_hit(damage, hit_dir, hero_node)


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE and is_repelling:
		neutralize_flux()


func neutralize_flux() -> void:
	if not is_repelling:
		return
	is_repelling = false
	_refresh_visuals()
	flux_neutralized.emit()
	if juice:
		juice.trigger_hitstop(0.065, pylon_sprite)
		juice.add_camera_shake(0.38, Vector2(-push_dir_x, -0.2))
		juice.trigger_shockwave(global_position, 0.44, 0.044, 0.34, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), global_position, "chalk", Vector2.UP, 22)
		if juice.audio:
			juice.audio.play_polarity_flip()


func _refresh_visuals() -> void:
	if pylon_sprite:
		pylon_sprite.modulate = Color(1.06, 0.94, 0.72, 1.0) if is_repelling else Color(0.92, 0.96, 1.04, 0.88)
	if glow_sprite:
		glow_sprite.modulate = Color(0.94, 0.78, 0.46, 0.52) if is_repelling else Color(0.88, 0.94, 1.0, 0.34)
	var col: Color = Color(0.94, 0.80, 0.48, 0.72) if is_repelling else Color(0.88, 0.94, 1.0, 0.28)
	for l in [field_line_top, field_line_mid, field_line_bot]:
		if l:
			l.default_color = col
			l.width = 3.2 if is_repelling else 1.8
```


### `godot-projet-x/entities/mechanisms/origin_return_beacon.gd` — Balise lumineuse de retour vers OriginCore post-Boss (Alg10)

```gdscript
class_name OriginReturnBeacon
extends Area2D

## Balise lumineuse de retour vers OriginCore (Alg10_AreneSouveraine).
## S'éveille automatiquement après la victoire contre L'Équation Souveraine (Onde d'Axiome).

signal return_to_origin_requested()

var juice: ArenaJuice = null
var is_active: bool = false
var _cooldown: float = 0.0

@onready var beacon_sprite: Sprite2D = $BeaconSprite
@onready var glow_sprite: Sprite2D = $SoftGlow


func _ready() -> void:
	add_to_group("mechanisms")
	body_entered.connect(_on_body_entered)
	set_beacon_active(is_active, false)


func set_beacon_active(active: bool, play_vfx: bool = false) -> void:
	is_active = active
	visible = active
	if active:
		_cooldown = 0.85 if play_vfx else 0.25
	if beacon_sprite:
		beacon_sprite.modulate = Color(1.08, 1.04, 0.92, 1.0)
	if glow_sprite:
		glow_sprite.modulate = Color(0.92, 0.96, 1.0, 0.52)
	if active and play_vfx and juice:
		juice.trigger_shockwave(global_position + Vector2(0.0, -48.0), 0.46, 0.044, 0.38, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -48.0), "chalk", Vector2.UP, 22)


func _physics_process(delta: float) -> void:
	if not is_active:
		return
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
	if beacon_sprite:
		beacon_sprite.position.y = -58.0 + sin(Time.get_ticks_msec() * 0.0028) * 5.0


func _on_body_entered(body: Node) -> void:
	if not is_active or _cooldown > 0.0:
		return
	if body is HeroController:
		_cooldown = 1.0
		return_to_origin_requested.emit()
```


### `godot-projet-x/entities/mechanisms/arena_lock_barrier.gd` — Barrière dorée multi-rôle (shortcut_id / miniboss_id / boss_id)

```gdscript
class_name ArenaLockBarrier
extends StaticBody2D

## Barrière dorée verrouillant un accès (Boss, Mini-Boss, ou Raccourci unidirectionnel Alg07 ↔ Alg03),
## puis se brisant en éclats champagne lors du déverrouillage.

@export var shortcut_id: String = ""
@export var miniboss_id: String = ""
@export var boss_id: String = ""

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


### `godot-projet-x/tools/algebra_rooms_builder.gd` — Constructeur des 11 salles Metroidvania (OriginCore + Alg01..Alg10)

```gdscript
class_name AlgebraRoomsBuilder
extends RefCounted

## Constructeur des 11 Salles Continues V1.3b — Grand Domaine Algèbre (Metroidvania 10 Salles + L'Origine).
## Utilise les 3 déclinaisons LUT atmosphériques (threshold / depths / viaduct), le kit 2.5D Cycles validé,
## des SpawnPoints nommés et des RoomTransitionZone bidirectionnelles 4 directions.

var tileset: TileSet = null
var save_cb: Callable


func setup(shared_tileset: TileSet, save_scene_callable: Callable) -> void:
	tileset = shared_tileset
	save_cb = save_scene_callable


func build_all_rooms() -> void:
	_build_room_origin_core()
	_build_room_alg01_seuil()
	_build_room_alg02_parvis_des_signes()
	_build_room_alg03_puits_des_balances()
	_build_room_alg04_galerie_des_signes()
	_build_room_alg05_fosse_des_facteurs()
	_build_room_alg06_chambre_du_theoreme()
	_build_room_alg07_viaduc_des_termes()
	_build_room_alg08_tribunal_du_pivot()
	_build_room_alg09_antichambre()
	_build_room_alg10_arene_souveraine()


# --- HELPERS ARCHITECTURAUX 2.5D & TRANSVERSAUX ---

func _make_add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


func _make_tilemap() -> TileMapLayer:
	var tm := TileMapLayer.new()
	tm.name = "RoomTileMap"
	tm.scale = Vector2(0.5, 0.5)
	tm.tile_set = tileset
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


func _paint_ceiling_span(tm: TileMapLayer, x_start: int, x_end: int, row: int) -> void:
	for x in range(x_start, x_end + 1):
		tm.set_cell(Vector2i(x, row), 0, Vector2i(1, 1))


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
	body.add_to_group("surfable_curve", true)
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


func _add_algebra_parallax(root: Node2D, variant: String = "threshold", far_offset: Vector2 = Vector2.ZERO, bg_scale: Vector2 = Vector2.ONE) -> void:
	var tex_path: String = "res://assets/sprites/bg/bg_algebra_threshold.png"
	if variant == "depths":
		tex_path = "res://assets/sprites/bg/bg_algebra_depths.png"
	elif variant == "viaduct":
		tex_path = "res://assets/sprites/bg/bg_algebra_viaduct.png"

	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var spr_far := Sprite2D.new()
	spr_far.name = "AlgebraFar"
	spr_far.texture = load(tex_path)
	spr_far.centered = false
	spr_far.position = far_offset + Vector2(-80.0, -60.0)
	spr_far.scale = bg_scale
	spr_far.modulate = Color(1.0, 1.0, 1.0, 0.96)
	p_far.add_child(spr_far)
	root.add_child(p_far)


func _add_transition_arch(root: Node2D, side: String, room_width: float, floor_y: float, top_y: float = -6.0, custom_name: String = "") -> void:
	var spr := Sprite2D.new()
	var is_right: bool = (side == "right")
	spr.name = custom_name if not custom_name.is_empty() else ("TransitionArchRight" if is_right else "TransitionArchLeft")
	spr.texture = load("res://assets/sprites/arch/arch_transition_right.png" if is_right else "res://assets/sprites/arch/arch_transition_left.png")
	spr.centered = false
	var span_h: float = maxf(240.0, floor_y - top_y + 12.0)
	var sy: float = clampf(span_h / 960.0, 0.28, 0.92)
	var sx: float = 0.62 if span_h >= 460.0 else 0.42
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(room_width - 384.0 * sx, top_y) if is_right else Vector2(0.0, top_y)
	spr.z_index = 5
	root.add_child(spr)


func _add_pillar_25d(root: Node2D, pname: String, x_center: float, top_y: float, floor_y: float, width_scale: float = 0.44, z_ord: int = 1) -> void:
	var spr := Sprite2D.new()
	spr.name = pname
	spr.texture = load("res://assets/sprites/arch/pillar_column_25d.png")
	spr.centered = true
	var span_h: float = maxf(48.0, floor_y - top_y)
	var sy: float = span_h / 489.0
	spr.scale = Vector2(width_scale, sy)
	spr.position = Vector2(x_center, (top_y + floor_y) * 0.5)
	spr.z_index = z_ord
	root.add_child(spr)


func _add_cornice_25d(root: Node2D, cname: String, x_center: float, top_y: float, target_width: float, z_ord: int = 3) -> void:
	var spr := Sprite2D.new()
	spr.name = cname
	spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
	spr.centered = true
	var sx: float = target_width / 369.0
	var sy: float = 0.42
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(x_center, top_y + 16.0)
	spr.z_index = z_ord
	root.add_child(spr)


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


func _make_room_shell(rid: String, rtitle: String, rsize: Vector2, dom: DomainRegistry.DomainId,
		west_wall: bool, east_wall: bool, combat_focus: bool = false,
		boss_room: bool = false, miniboss_room: bool = false, miniboss_id: String = "") -> Node2D:
	var root := Node2D.new()
	root.name = rid
	root.set_script(load("res://world/continuum_room.gd"))
	root.set("room_id", rid)
	root.set("room_title", rtitle)
	root.set("room_size", rsize)
	root.set("domain_id", dom)
	root.set("edge_west_room", "")
	root.set("edge_east_room", "")
	root.set("edge_north_room", "")
	root.set("edge_south_room", "")
	root.set("has_west_wall", west_wall)
	root.set("has_east_wall", east_wall)
	root.set("auto_combat_focus", combat_focus)
	root.set("is_boss_room", boss_room)
	root.set("is_miniboss_room", miniboss_room)
	root.set("miniboss_id", miniboss_id)

	var sp_root := Node2D.new()
	sp_root.name = "SpawnPoints"
	root.add_child(sp_root)

	var tz_root := Node2D.new()
	tz_root.name = "Transitions"
	root.add_child(tz_root)
	return root


func _add_spawn(root: Node2D, spawn_id: String, pos: Vector2) -> void:
	var sp_root: Node = root.get_node("SpawnPoints")
	var m := Marker2D.new()
	m.name = spawn_id
	m.position = pos
	sp_root.add_child(m)


func _add_transition_zone(root: Node2D, zname: String, pos: Vector2, box_size: Vector2,
		target_room: String, target_spawn: String, dir: String,
		req_shortcut: String = "", req_miniboss: String = "", req_boss: String = "") -> void:
	var tz_root: Node = root.get_node("Transitions")
	var tz: Area2D = (load("res://entities/mechanisms/RoomTransitionZone.tscn") as PackedScene).instantiate() as Area2D
	tz.name = zname
	tz.position = pos
	tz.set("exit_id", zname)
	tz.set("target_room_id", target_room)
	tz.set("target_spawn_id", target_spawn)
	tz.set("direction", dir)
	tz.set("required_shortcut_id", req_shortcut)
	tz.set("required_miniboss_id", req_miniboss)
	tz.set("required_boss_id", req_boss)
	var cs: CollisionShape2D = tz.get_node("CollisionShape2D") as CollisionShape2D
	var sh := RectangleShape2D.new()
	sh.size = box_size
	cs.shape = sh
	tz_root.add_child(tz)


func _add_monolith_blocker(root: Node2D, mname: String, center_pos: Vector2, size_px: Vector2, add_east_overhang: bool = false) -> void:
	var monolith := StaticBody2D.new()
	monolith.name = mname
	monolith.position = center_pos
	monolith.collision_layer = 1
	monolith.collision_mask = 0
	monolith.z_index = 5
	monolith.add_to_group("monolith_wall", true)
	monolith.add_to_group("no_wall_jump", true)

	var m_col := CollisionShape2D.new()
	m_col.name = "MainWallShape"
	var m_rect := RectangleShape2D.new()
	m_rect.size = size_px
	m_col.shape = m_rect
	monolith.add_child(m_col)

	if add_east_overhang:
		var lip_col := CollisionShape2D.new()
		lip_col.name = "OverhangAntiWallJump"
		lip_col.position = Vector2(size_px.x * 0.5 + 18.0, -size_px.y * 0.5 + 16.0)
		var lip_rect := RectangleShape2D.new()
		lip_rect.size = Vector2(38.0, 32.0)
		lip_col.shape = lip_rect
		monolith.add_child(lip_col)

	var m_spr := Sprite2D.new()
	m_spr.name = "MonolithSprite"
	m_spr.texture = load("res://assets/sprites/arch/monolith_wall_alg01.png")
	m_spr.position = Vector2(0.0, -4.0)
	m_spr.scale = Vector2(size_px.x / 189.0, size_px.y / 347.0)
	monolith.add_child(m_spr)

	if add_east_overhang:
		var m_lip_spr := Sprite2D.new()
		m_lip_spr.name = "OverhangCornice"
		m_lip_spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
		m_lip_spr.position = Vector2(20.0, -size_px.y * 0.5 + 14.0)
		m_lip_spr.scale = Vector2(0.51, 0.42)
		monolith.add_child(m_lip_spr)
	root.add_child(monolith)


func _configure_balance_pair(root: Node2D, bname: String, pos: Vector2, inverted: bool, lift_h: float, pa: Vector2, pb: Vector2, fulcrum: Vector2) -> Node2D:
	var eq_pair: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_pair.name = bname
	eq_pair.position = pos
	eq_pair.set("inverted_mode", inverted)
	eq_pair.set("lift_height", lift_h)
	eq_pair.set("platform_a_base", pa)
	eq_pair.set("platform_b_base", pb)
	eq_pair.set("fulcrum_base", fulcrum)
	(eq_pair.get_node("PlatformA") as Node2D).position = pa
	(eq_pair.get_node("PlatformB") as Node2D).position = pb
	(eq_pair.get_node("FulcrumArea") as Node2D).position = fulcrum
	root.add_child(eq_pair)
	return eq_pair


# =============================================================================
# 0. OriginCore (1800x900) — Centre (X=5, Y=1)
# =============================================================================

func _build_room_origin_core() -> void:
	var root := _make_room_shell(
		"OriginCore", "L'ORIGINE", Vector2(1800.0, 900.0),
		DomainRegistry.DomainId.ORIGIN, false, true, false, false
	)
	_add_spawn(root, "default", Vector2(900.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 180.0), "Alg01_Seuil", "from_east", "west")

	var p_far := Parallax2D.new()
	p_far.name = "ParallaxOrigin"
	p_far.scroll_scale = Vector2(0.18, 0.10)
	p_far.z_index = -6
	var bg_spr := Sprite2D.new()
	bg_spr.name = "OriginCathedral"
	bg_spr.texture = load("res://assets/sprites/bg/bg_origin_cathedral.png")
	bg_spr.centered = false
	bg_spr.position = Vector2(-60.0, -40.0)
	bg_spr.modulate = Color(1.02, 1.03, 1.06, 0.96)
	p_far.add_child(bg_spr)
	root.add_child(p_far)
	root.add_child(_make_ambient_motes(Vector2(1800.0, 860.0), Color(0.88, 0.92, 1.0, 0.36), 34))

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

	for cs in [
		["ConduitWest", Vector2(-90.0, 0.0), Vector2(-248.0, 0.0), Color(0.55, 0.60, 0.72, 0.18)],
		["ConduitEast", Vector2(90.0, 0.0), Vector2(248.0, 0.0), Color(0.43, 0.78, 0.90, 0.14)],
		["ConduitSouth", Vector2(0.0, 90.0), Vector2(0.0, 198.0), Color(0.88, 0.52, 0.42, 0.14)],
		["ConduitNorth", Vector2(0.0, -90.0), Vector2(0.0, -198.0), Color(0.43, 0.84, 0.66, 0.14)],
	]:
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

	for sn in [
		["SealWest", "res://assets/sprites/props/prop_seal_west.png", Vector2(-248.0, 0.0), Color(0.54, 0.58, 0.68, 0.52)],
		["SealEast", "res://assets/sprites/props/prop_seal_east.png", Vector2(248.0, 0.0), Color(0.48, 0.62, 0.70, 0.36)],
		["SealSouth", "res://assets/sprites/props/prop_seal_south.png", Vector2(0.0, 198.0), Color(0.68, 0.52, 0.48, 0.34)],
		["SealNorth", "res://assets/sprites/props/prop_seal_north.png", Vector2(0.0, -198.0), Color(0.46, 0.66, 0.58, 0.34)],
	]:
		var s := Sprite2D.new()
		s.name = sn[0]
		s.texture = load(sn[1])
		s.position = sn[2]
		s.scale = Vector2(0.24, 0.24)
		s.modulate = sn[3]
		mon.add_child(s)

	var west_whisper := Sprite2D.new()
	west_whisper.name = "WestHorizonGlow"
	west_whisper.texture = load("res://assets/sprites/vfx/soft_glow.png")
	west_whisper.position = Vector2(40.0, 695.0)
	west_whisper.scale = Vector2(0.95, 1.35)
	west_whisper.modulate = Color(0.90, 0.78, 0.50, 0.24)
	west_whisper.material = _make_add_mat()
	west_whisper.z_index = -1
	root.add_child(west_whisper)

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 12, 2)
	_paint_wall_column(tm, 27, 0, 11, true)
	_paint_wall_column(tm, 28, 0, 11, true)
	_paint_slab_platform(tm, 18, 20, 10)
	_paint_slab_platform(tm, 24, 26, 6)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 768.0)
	_add_pillar_25d(root, "BelvedereStepPillar", 1248.0, 650.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "BelvedereMainPillar", 1632.0, 396.0, 768.0, 0.48, 1)
	_add_cornice_25d(root, "BelvedereCornice", 1632.0, 384.0, 198.0, 3)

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

	var shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	shard.name = "BelvedereShard"
	shard.position = Vector2(1624.0, 324.0)
	shard.set("secret_id", "origin_belvedere")
	root.add_child(shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/OriginCore.tscn")


# =============================================================================
# 1. Alg01_Seuil (1800x800) — Surface (X=4, Y=1) · Vraie Balance à Contrepoids 5A
# =============================================================================

func _build_room_alg01_seuil() -> void:
	var root := _make_room_shell(
		"Alg01_Seuil", "SEUIL D'ALGÈBRE", Vector2(1800.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 694.0))
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 616.0), Vector2(40.0, 176.0), "OriginCore", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg02_ParvisDesSignes", "from_east", "west")

	_add_algebra_parallax(root, "threshold")
	root.add_child(_make_ambient_motes(Vector2(1800.0, 780.0), Color(0.90, 0.78, 0.50, 0.34), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 11, 2) # floor top y = 704
	_paint_slab_platform(tm, 3, 4, 9)   # West return step 1 (y=576)
	_paint_slab_platform(tm, 1, 2, 7)   # West return step 2 (y=448 -> easy over monolith top y=416)
	_paint_slab_platform(tm, 21, 24, 6) # High scenic cornice East
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 704.0)
	_add_transition_arch(root, "right", 1800.0, 704.0)
	_add_pillar_25d(root, "FulcrumPedestal25D", 790.0, 608.0, 704.0, 0.34, 1)
	_add_pillar_25d(root, "WestReturnPillar", 256.0, 584.0, 704.0, 0.30, 1)
	_add_cornice_25d(root, "EastCornice25D", 1472.0, 384.0, 260.0, 3)

	# Mur monolithique NON-CONTOURNABLE (y=416..704, h=288 px + rebord anti-wall-jump Est)
	_add_monolith_blocker(root, "MonolithWallAlg01", Vector2(400.0, 560.0), Vector2(140.0, 288.0), true)

	# Grande parabole surfable à l'entrée Est (x=1140..1520)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(1140.0, 1520.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 704.0 - 66.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableParabola5A"))

	# Vraie balance à contrepoids (A descend +56, B monte -56 -> surface B à 519, soit 103 px sous y=416)
	_configure_balance_pair(root, "EqualityBalance5A", Vector2(790.0, 588.0), false, 56.0,
		Vector2(142.0, 0.0), Vector2(-142.0, 0.0), Vector2(0.0, 34.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg01_Seuil.tscn")


# =============================================================================
# 2. Alg02_ParvisDesSignes (2000x840) — Surface (X=3, Y=1) · Combat Asymétrique 7/10
# =============================================================================

func _build_room_alg02_parvis_des_signes() -> void:
	var root := _make_room_shell(
		"Alg02_ParvisDesSignes", "PARVIS DES SIGNES", Vector2(2000.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false
	)
	_add_spawn(root, "default", Vector2(1840.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1840.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 694.0))
	_add_transition_zone(root, "ExitEast", Vector2(1980.0, 616.0), Vector2(40.0, 176.0), "Alg01_Seuil", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_east_mid", "west")

	_add_algebra_parallax(root, "threshold", Vector2(-40.0, 0.0))
	root.add_child(_make_ambient_motes(Vector2(2000.0, 820.0), Color(0.90, 0.78, 0.50, 0.30), 30))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 31, 11, 2) # y = 704
	_paint_slab_platform(tm, 4, 7, 9)   # y = 576 (128 px step)
	_paint_slab_platform(tm, 12, 17, 7) # y = 448 (128 px step)
	_paint_slab_platform(tm, 23, 26, 9) # y = 576
	root.add_child(tm)

	_add_transition_arch(root, "left", 2000.0, 704.0)
	_add_transition_arch(root, "right", 2000.0, 704.0)
	_add_pillar_25d(root, "ParvisPillarWest", 384.0, 586.0, 704.0, 0.36, 1)
	_add_pillar_25d(root, "ParvisPillarEast", 1600.0, 586.0, 704.0, 0.36, 1)
	_add_cornice_25d(root, "ParvisUpperCornice", 960.0, 448.0, 386.0, 3)

	var pts := PackedVector2Array()
	for i in range(41):
		var u: float = float(i) / 40.0
		var x: float = lerpf(560.0, 1440.0, u)
		var env: float = sin(u * PI)
		var wave: float = 52.0 * env + 26.0 * sin(u * TAU * 1.5) * env
		pts.append(Vector2(x, 704.0 - maxf(0.0, wave)))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableSineCurve"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mob_plus_scene: PackedScene = load("res://entities/mobs/MobPlus.tscn") as PackedScene
	var mob_minus_scene: PackedScene = load("res://entities/mobs/MobMinus.tscn") as PackedScene

	var mp1: Node2D = mob_plus_scene.instantiate() as Node2D
	mp1.name = "MobPlusEast"
	mp1.position = Vector2(1320.0, 648.0)
	entities.add_child(mp1)

	var mp2: Node2D = mob_plus_scene.instantiate() as Node2D
	mp2.name = "MobPlusWest"
	mp2.position = Vector2(680.0, 648.0)
	entities.add_child(mp2)

	var mm1: Node2D = mob_minus_scene.instantiate() as Node2D
	mm1.name = "MobMinusRanged"
	mm1.position = Vector2(1000.0, 495.0)
	entities.add_child(mm1)

	save_cb.call(root, "res://world/rooms/Alg02_ParvisDesSignes.tscn")


# =============================================================================
# 3. Alg03_PuitsDesBalances (1600x1440) — Puits Vertical Central (X=2, Y=0..2)
#    Sanctuaire 0 #1 · 5 Sorties (Est-Mid, Ouest-Haut, Ouest-Bas, Est-Haut Secret, Ouest-Mid Raccourci)
# =============================================================================

func _build_room_alg03_puits_des_balances() -> void:
	var root := _make_room_shell(
		"Alg03_PuitsDesBalances", "PUITS DES BALANCES", Vector2(1600.0, 1440.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(960.0, 758.0))
	_add_spawn(root, "from_east_mid", Vector2(1450.0, 758.0))
	_add_spawn(root, "from_west_top", Vector2(150.0, 246.0))
	_add_spawn(root, "from_west_bot", Vector2(150.0, 1334.0))
	_add_spawn(root, "from_east_top", Vector2(1450.0, 246.0))
	_add_spawn(root, "from_west_mid", Vector2(260.0, 758.0))

	_add_transition_zone(root, "ExitEastMid", Vector2(1580.0, 680.0), Vector2(40.0, 176.0), "Alg02_ParvisDesSignes", "from_west", "east")
	_add_transition_zone(root, "ExitWestTop", Vector2(20.0, 168.0), Vector2(40.0, 176.0), "Alg04_GalerieDesSignes", "from_east", "west")
	_add_transition_zone(root, "ExitWestBot", Vector2(20.0, 1256.0), Vector2(40.0, 176.0), "Alg05_FosseDesFacteurs", "from_east", "west")
	_add_transition_zone(root, "ExitEastTop", Vector2(1580.0, 168.0), Vector2(40.0, 176.0), "Alg06_ChambreDuTheoreme", "from_west", "east")
	_add_transition_zone(root, "ExitWestMid", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg07_ViaducDesTermes", "from_east_mid", "west", "shortcut_alg07_alg03")

	_add_algebra_parallax(root, "depths", Vector2(-60.0, -40.0), Vector2(1.0, 1.60))
	root.add_child(_make_ambient_motes(Vector2(1600.0, 1400.0), Color(0.84, 0.90, 1.0, 0.34), 42))

	var tm := _make_tilemap()
	# Plafond & sol du puits
	_paint_ceiling_span(tm, 0, 24, 0)
	_paint_floor_span(tm, 0, 24, 21, 2) # Bottom stratum floor y = 1344

	# Murs latéraux pleins entre les ouvertures (zéro moignon flottant !)
	_paint_wall_column(tm, 0, 5, 8, false)   # Entre West-Top et West-Mid
	_paint_wall_column(tm, 0, 13, 17, false) # Entre West-Mid et West-Bot
	_paint_wall_column(tm, 24, 5, 8, true)   # Entre East-Top et East-Mid
	_paint_wall_column(tm, 24, 13, 20, true) # Sous East-Mid

	# Strate Milieu (row 12 = y=768) : Sanctuaire central + couloir Raccourci Ouest-Milieu
	_paint_slab_platform(tm, 0, 5, 12)   # Couloir raccourci Alg07
	_paint_slab_platform(tm, 9, 24, 12)  # Grand parvis du Sanctuaire 0 #1 + Entrée Est-Mid (trou col 6..8 pour descendre !)

	# Cascade Bas -> Milieu (chaque marche <= 128 px = confort >= 30 px !)
	_paint_slab_platform(tm, 16, 20, 19) # y = 1216
	_paint_slab_platform(tm, 8, 12, 17)  # y = 1088
	_paint_slab_platform(tm, 15, 19, 15) # y = 960
	_paint_slab_platform(tm, 5, 8, 14)   # y = 896 (pont vers couloir raccourci / parvis)

	# Cascade Milieu -> Haut (row 12 y=768 -> row 4 y=256)
	_paint_slab_platform(tm, 4, 7, 10)   # y = 640
	_paint_slab_platform(tm, 11, 15, 8)  # y = 512
	_paint_slab_platform(tm, 4, 8, 6)    # y = 384
	_paint_slab_platform(tm, 0, 6, 4)    # Strate Haute Ouest -> Alg04 (y = 256)

	# Accès Est-Haut vers Alcôve Secrète Alg06 (wall-jump / dash précis depuis row 8 / row 6)
	_paint_slab_platform(tm, 16, 18, 6)  # y = 384 (relais d'adresse)
	_paint_slab_platform(tm, 20, 24, 4)  # Strate Haute Est -> Alg06 Secret (y = 256)
	root.add_child(tm)

	# Kit 2.5D Cycles : arches aux ouvertures + grands piliers du puits
	_add_transition_arch(root, "right", 1600.0, 768.0, 440.0, "ArchEastMid")
	_add_transition_arch(root, "left", 1600.0, 256.0, 40.0, "ArchWestTop")
	_add_transition_arch(root, "right", 1600.0, 256.0, 40.0, "ArchEastTop")
	_add_transition_arch(root, "left", 1600.0, 768.0, 440.0, "ArchWestMidShortcut")
	_add_transition_arch(root, "left", 1600.0, 1344.0, 980.0, "ArchWestBot")
	_add_pillar_25d(root, "ShaftColLeft", 480.0, 64.0, 1344.0, 0.36, -1)
	_add_pillar_25d(root, "ShaftColRight", 1120.0, 64.0, 1344.0, 0.36, -1)
	_add_cornice_25d(root, "SanctuaryCornice", 1056.0, 768.0, 520.0, 3)

	# Courbe surfable au fond du puits pour lancer l'ascension vers la Fosse ou remonter
	var pts := PackedVector2Array()
	for i in range(29):
		var u: float = float(i) / 28.0
		var x: float = lerpf(420.0, 1080.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 1344.0 - 58.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 1344.0, "ShaftBottomParabola"))

	# Sanctuaire 0 #1 au palier central (Checkpoint 1 + soin 5 PV)
	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZeroShaft"
	sanctuary.position = Vector2(960.0, 718.0)
	root.add_child(sanctuary)

	# Barrière dorée du Raccourci Alg07 ↔ Alg03 (visible dès la 1ère visite, s'ouvre depuis Alg07 !)
	var sc_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	sc_bar.name = "ShortcutBarrierAlg07"
	sc_bar.position = Vector2(180.0, 640.0)
	sc_bar.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(sc_bar)

	# Balance à contrepoids scénique et utile dans la nef basse Ouest (aucun chevauchement avec les dalles)
	_configure_balance_pair(root, "ShaftBalanceMid", Vector2(460.0, 1170.0), false, 60.0,
		Vector2(140.0, 0.0), Vector2(-140.0, 0.0), Vector2(0.0, 26.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg03_PuitsDesBalances.tscn")


# =============================================================================
# 4. Alg04_GalerieDesSignes (1920x840) — Branche Haute (X=1, Y=0)
#    Énigme Systémique 5C NON-CONTOURNABLE en 2 Temps : Inverseur de Flux '−' + Balance Inversée a = −b
# =============================================================================

func _build_room_alg04_galerie_des_signes() -> void:
	var root := _make_room_shell(
		"Alg04_GalerieDesSignes", "GALERIE DES SIGNES", Vector2(1920.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1760.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1760.0, 694.0))
	_add_spawn(root, "from_west", Vector2(140.0, 438.0))
	_add_transition_zone(root, "ExitEast", Vector2(1900.0, 616.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_top", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 360.0), Vector2(40.0, 176.0), "Alg07_ViaducDesTermes", "from_east_top", "west")

	_add_algebra_parallax(root, "viaduct", Vector2(-30.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1920.0, 820.0), Color(0.92, 0.80, 0.52, 0.34), 30))

	var tm := _make_tilemap()
	# Plancher sûr anti-softlock (row 11 = y=704) sur toute la moitié Est + filet bas vers retour Est
	_paint_floor_span(tm, 0, 29, 11, 2)
	# Voûte supérieure monumentale reliée jusqu'au sommet de la salle (y=0..384) -> ZERO bloc flottant !
	for cy in range(0, 6):
		_paint_ceiling_span(tm, 16, 22, cy)
	_paint_wall_column(tm, 16, 0, 5, false)
	_paint_wall_column(tm, 22, 0, 5, true)

	# Escaliers confortables côté Est vers la galerie de l'Inverseur (row 9 = y=576)
	_paint_slab_platform(tm, 24, 27, 9) # y=576
	_paint_slab_platform(tm, 17, 23, 9) # Plancher du goulot de l'Inverseur (x=1088..1536, y=576)
	# Plateforme de l'Émetteur calme '−' (permet d'absorber '−' sur place si le héros arrive avec NONE)
	_paint_slab_platform(tm, 25, 28, 7) # y=448

	# Sortie Haute Ouest (row 7 = y=448, col 0..5 -> x=0..384)
	_paint_slab_platform(tm, 0, 5, 7)
	# Mur plein sous la sortie Ouest (col 0, row 8..10) + Monolithe anti-wall-jump à x=416 (impossible de contourner par le bas !)
	_paint_wall_column(tm, 0, 8, 10, false)
	root.add_child(tm)

	_add_monolith_blocker(root, "MonolithWestGateAlg04", Vector2(416.0, 576.0), Vector2(96.0, 256.0), true)

	_add_transition_arch(root, "right", 1920.0, 704.0)
	_add_transition_arch(root, "left", 1920.0, 448.0, 40.0, "ArchWestUpper")
	_add_pillar_25d(root, "GalerieFulcrumPillar", 770.0, 560.0, 704.0, 0.38, 1)
	_add_pillar_25d(root, "GalerieInverterPillar", 1160.0, 576.0, 704.0, 0.36, 1)
	_add_cornice_25d(root, "GalerieArchSoffit", 1248.0, 368.0, 448.0, 3)
	_add_cornice_25d(root, "GalerieWestCornice", 192.0, 448.0, 384.0, 3)

	# TEMPS 1 (5C) : Inverseur de Flux '−' (souffle puissant vers l'Est dans le couloir x=1160..1460)
	var flux: Node2D = (load("res://entities/mechanisms/FluxInverter.tscn") as PackedScene).instantiate() as Node2D
	flux.name = "FluxInverter5C"
	flux.position = Vector2(1152.0, 520.0)
	flux.set("push_dir_x", 1.0)
	flux.set("push_force", 1120.0)
	flux.set("field_length", 310.0)
	flux.set("field_height", 210.0)
	root.add_child(flux)

	# Émetteur calme '−' pour garantir l'absorption de '−' (ZÉRO softlock !)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "CalmMinusEmitterAlg04"
	emitter.position = Vector2(1720.0, 448.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.4)
	emitter.set("projectile_speed", 250.0)
	root.add_child(emitter)

	# TEMPS 2 (5C) : Balance inversée a = −b (Impulsion '−' sur le fulcre -> a = +b, pont aligné à y=464 vers sortie y=448 !)
	_configure_balance_pair(root, "InvertedBridge5C", Vector2(770.0, 560.0), true, 96.0,
		Vector2(-190.0, 0.0), Vector2(190.0, 0.0), Vector2(0.0, 14.0))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg04_GalerieDesSignes.tscn")


# =============================================================================
# 5. Alg05_FosseDesFacteurs (2000x880) — Branche Basse (X=1, Y=2) · Introduction 2x
# =============================================================================

func _build_room_alg05_fosse_des_facteurs() -> void:
	var root := _make_room_shell(
		"Alg05_FosseDesFacteurs", "FOSSE DES FACTEURS", Vector2(2000.0, 880.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false
	)
	_add_spawn(root, "default", Vector2(1840.0, 758.0))
	_add_spawn(root, "from_east", Vector2(1840.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitEast", Vector2(1980.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_bot", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg08_TribunalDuPivot", "from_east", "west")

	_add_algebra_parallax(root, "depths", Vector2(-40.0, -10.0))
	root.add_child(_make_ambient_motes(Vector2(2000.0, 840.0), Color(0.84, 0.90, 1.0, 0.30), 32))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 31, 12, 2) # floor y = 768
	_paint_slab_platform(tm, 3, 7, 10)  # y = 640
	_paint_slab_platform(tm, 13, 17, 8) # y = 512
	_paint_slab_platform(tm, 23, 27, 10) # y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 2000.0, 768.0)
	_add_transition_arch(root, "right", 2000.0, 768.0)
	_add_pillar_25d(root, "FossePillarWest", 352.0, 648.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "FossePillarEast", 1632.0, 648.0, 768.0, 0.36, 1)
	_add_cornice_25d(root, "FosseMidCornice", 992.0, 512.0, 324.0, 3)

	var pts := PackedVector2Array()
	for i in range(37):
		var u: float = float(i) / 36.0
		var x: float = lerpf(580.0, 1420.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 768.0 - 72.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 768.0, "FosseSpeedParabola"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var m2x: Node2D = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as Node2D
	m2x.name = "MobMultiplier2xCenter"
	m2x.position = Vector2(960.0, 690.0)
	entities.add_child(m2x)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusFosse"
	mm.position = Vector2(1380.0, 540.0)
	entities.add_child(mm)

	var mp: Node2D = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as Node2D
	mp.name = "MobPlusFosse"
	mp.position = Vector2(540.0, 710.0)
	entities.add_child(mp)

	save_cb.call(root, "res://world/rooms/Alg05_FosseDesFacteurs.tscn")


# =============================================================================
# 6. Alg06_ChambreDuTheoreme (1600x900) — Alcôve Secrète (X=3, Y=0) · Stèle 3e Charge
# =============================================================================

func _build_room_alg06_chambre_du_theoreme() -> void:
	var root := _make_room_shell(
		"Alg06_ChambreDuTheoreme", "CHAMBRE DU THÉORÈME", Vector2(1600.0, 900.0),
		DomainRegistry.DomainId.ALGEBRA, false, true, false, false
	)
	_add_spawn(root, "default", Vector2(140.0, 758.0))
	_add_spawn(root, "from_west", Vector2(140.0, 758.0))
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_east_top", "west")

	_add_algebra_parallax(root, "depths", Vector2(-20.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1600.0, 860.0), Color(0.94, 0.82, 0.52, 0.42), 36))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 24, 12, 2) # y = 768
	_paint_wall_column(tm, 24, 0, 11, true)
	# Parcours de maîtrise (surf -> pogo sur projectiles '−' -> balance inversée -> autel du Théorème)
	_paint_slab_platform(tm, 4, 6, 10)   # y = 640
	_paint_slab_platform(tm, 8, 10, 8)   # y = 512
	_paint_slab_platform(tm, 18, 23, 6)  # Sanctuaire du Théorème (y = 384)
	# Relais de retour / maîtrise alternative (dégagé sous la balance)
	_paint_slab_platform(tm, 14, 16, 10) # y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 1600.0, 768.0)
	_add_pillar_25d(root, "TheoremeAltarPillarL", 1184.0, 396.0, 768.0, 0.40, 1)
	_add_pillar_25d(root, "TheoremeAltarPillarR", 1472.0, 396.0, 768.0, 0.40, 1)
	_add_cornice_25d(root, "TheoremeAltarCornice", 1344.0, 384.0, 386.0, 3)

	var pts := PackedVector2Array()
	for i in range(25):
		var u: float = float(i) / 24.0
		var x: float = lerpf(200.0, 560.0, u)
		pts.append(Vector2(x, 768.0 - 74.0 * sin(u * PI)))
	root.add_child(_build_surfable_curve(pts, 768.0, "TheoremeLaunchCurve"))

	# Émetteur '−' pour pogo aérien & absorption '−' (posé proprement sur le relais y=640)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "TheoremePogoEmitter"
	emitter.position = Vector2(1024.0, 640.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.2)
	emitter.set("projectile_speed", 240.0)
	root.add_child(emitter)

	# Balance inversée aérienne reliant la plateforme centrale au dais du Théorème (zéro chevauchement !)
	_configure_balance_pair(root, "TheoremeInvertedBalance", Vector2(855.0, 492.0), true, 78.0,
		Vector2(-145.0, 0.0), Vector2(145.0, 0.0), Vector2(0.0, 16.0))

	# Stèle du Théorème d'Équilibre (récompense permanente : max_impulse_charges = 3 !)
	var stele: Node2D = (load("res://entities/mechanisms/TheoremStele.tscn") as PackedScene).instantiate() as Node2D
	stele.name = "TheoremStele"
	stele.position = Vector2(1344.0, 384.0)
	stele.set("secret_id", "theorem_equilibrium_alg06")
	stele.set("notebook_entry_id", "secret_theorem_charges")
	root.add_child(stele)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg06_ChambreDuTheoreme.tscn")


# =============================================================================
# 7. Alg07_ViaducDesTermes (2400x900) — Viaduc Ouest (X=0, Y=0..1)
#    Grande traversée + Escouade mixte (+ / − / 2x) + Pivot-Raccourci vers Alg03 !
# =============================================================================

func _build_room_alg07_viaduc_des_termes() -> void:
	var root := _make_room_shell(
		"Alg07_ViaducDesTermes", "VIADUC DES TERMES", Vector2(2400.0, 900.0),
		DomainRegistry.DomainId.ALGEBRA, true, false, true, false
	)
	_add_spawn(root, "default", Vector2(2240.0, 374.0))
	_add_spawn(root, "from_east_top", Vector2(2240.0, 374.0))
	_add_spawn(root, "from_east_mid", Vector2(2040.0, 758.0))
	_add_spawn(root, "from_south", Vector2(256.0, 758.0))

	_add_transition_zone(root, "ExitEastTop", Vector2(2380.0, 296.0), Vector2(40.0, 176.0), "Alg04_GalerieDesSignes", "from_west", "east")
	_add_transition_zone(root, "ExitEastMid", Vector2(2380.0, 680.0), Vector2(40.0, 176.0), "Alg03_PuitsDesBalances", "from_west_mid", "east", "shortcut_alg07_alg03")
	_add_transition_zone(root, "ExitSouth", Vector2(256.0, 884.0), Vector2(240.0, 32.0), "Alg08_TribunalDuPivot", "from_north", "south")

	_add_algebra_parallax(root, "viaduct", Vector2(-60.0, -30.0))
	root.add_child(_make_ambient_motes(Vector2(2400.0, 860.0), Color(0.92, 0.80, 0.52, 0.32), 38))

	var tm := _make_tilemap()
	# Mur Ouest complet du Viaduc
	_paint_wall_column(tm, 0, 0, 13, false)
	# Tablier Supérieur Est (col 29..37, row 6 = y=384) & Travée Centrale (col 8..22, row 7 = y=448)
	_paint_slab_platform(tm, 29, 37, 6)
	_paint_slab_platform(tm, 8, 22, 7)
	# Escalier Ouest vers la descente Sud (Alg08) — trou Sud ouvert col 2..6 !
	_paint_slab_platform(tm, 1, 3, 9)  # y=576
	_paint_slab_platform(tm, 5, 7, 11) # y=704
	# Galerie Inférieure du Raccourci (col 8..37, row 12 = y=768)
	_paint_floor_span(tm, 7, 37, 12, 2)
	# Mur séparant Est-Haut et Est-Mid (col 37, row 7..8)
	_paint_wall_column(tm, 37, 7, 8, true)
	root.add_child(tm)

	_add_transition_arch(root, "right", 2400.0, 384.0, 36.0, "ArchEastTop")
	_add_transition_arch(root, "right", 2400.0, 768.0, 440.0, "ArchEastMidShortcut")
	_add_pillar_25d(root, "ViaductPier1", 640.0, 456.0, 768.0, 0.42, 1)
	_add_pillar_25d(root, "ViaductPier2", 1280.0, 456.0, 768.0, 0.42, 1)
	_add_pillar_25d(root, "ViaductPier3", 1984.0, 396.0, 768.0, 0.42, 1)
	_add_cornice_25d(root, "ViaductCenterCornice", 992.0, 448.0, 960.0, 3)

	# Grande arche surfable sur la travée centrale du Viaduc
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(640.0, 1340.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 448.0 - 64.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 448.0, "ViaductSurfArch"))

	# Balance à contrepoids reliant Est-Haut (col 29) à la travée centrale (col 22)
	_configure_balance_pair(root, "ViaductBalancePair", Vector2(1660.0, 430.0), false, 60.0,
		Vector2(150.0, 0.0), Vector2(-150.0, 0.0), Vector2(0.0, 28.0))

	# Pivot-Raccourci '=' et Barrière associée dans la galerie basse Est -> déverrouille Alg07 ↔ Alg03 !
	var pivot: Node2D = (load("res://entities/mechanisms/ShortcutPivot.tscn") as PackedScene).instantiate() as Node2D
	pivot.name = "ShortcutPivotAlg07"
	pivot.position = Vector2(2040.0, 718.0)
	pivot.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(pivot)

	var sc_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	sc_bar.name = "ShortcutBarrierViaduct"
	sc_bar.position = Vector2(2240.0, 640.0)
	sc_bar.set("shortcut_id", "shortcut_alg07_alg03")
	root.add_child(sc_bar)

	# Escouade mixte (+ blindé, − lévitant, 2x Multiplicateur)
	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mp: Node2D = (load("res://entities/mobs/MobPlus.tscn") as PackedScene).instantiate() as Node2D
	mp.name = "MobPlusViaduct"
	mp.position = Vector2(1260.0, 390.0)
	entities.add_child(mp)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusViaduct"
	mm.position = Vector2(960.0, 290.0)
	entities.add_child(mm)

	var m2x: Node2D = (load("res://entities/mobs/MobMultiplier2x.tscn") as PackedScene).instantiate() as Node2D
	m2x.name = "Mob2xViaductLower"
	m2x.position = Vector2(1460.0, 690.0)
	entities.add_child(m2x)

	save_cb.call(root, "res://world/rooms/Alg07_ViaducDesTermes.tscn")


# =============================================================================
# 8. Alg08_TribunalDuPivot (1800x840) — Tribunal (X=0, Y=2) · Mini-Boss Le Binôme
# =============================================================================

func _build_room_alg08_tribunal_du_pivot() -> void:
	var root := _make_room_shell(
		"Alg08_TribunalDuPivot", "TRIBUNAL DU PIVOT", Vector2(1800.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, true, false, true, "binomial"
	)
	_add_spawn(root, "default", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_east", Vector2(1640.0, 694.0))
	_add_spawn(root, "from_north", Vector2(256.0, 140.0))
	_add_spawn(root, "from_west", Vector2(180.0, 694.0))

	_add_transition_zone(root, "ExitNorth", Vector2(256.0, 18.0), Vector2(240.0, 36.0), "Alg07_ViaducDesTermes", "from_south", "north")
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 616.0), Vector2(40.0, 176.0), "Alg05_FosseDesFacteurs", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 616.0), Vector2(40.0, 176.0), "Alg09_Antichambre", "from_east", "west", "", "binomial")

	_add_algebra_parallax(root, "viaduct", Vector2(-30.0, -20.0))
	root.add_child(_make_ambient_motes(Vector2(1800.0, 820.0), Color(0.92, 0.80, 0.52, 0.34), 32))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 11, 2) # floor y = 704
	# Remontée Nord-Ouest vers Alg07 (colonne x=256 dégagée à l'arrivée, marches confortables <= 128 px)
	_paint_slab_platform(tm, 2, 4, 9)   # y = 576
	_paint_slab_platform(tm, 5, 7, 7)   # y = 448
	_paint_slab_platform(tm, 2, 4, 5)   # y = 320
	_paint_slab_platform(tm, 5, 7, 3)   # y = 192
	_paint_slab_platform(tm, 5, 7, 2)   # y = 128 -> saut direct dans ExitNorth (256, 18) !
	# Deux perchoirs de duel autour du Tribunal central
	_paint_slab_platform(tm, 9, 11, 8)  # y = 512
	_paint_slab_platform(tm, 17, 19, 8) # y = 512
	root.add_child(tm)

	_add_transition_arch(root, "left", 1800.0, 704.0)
	_add_transition_arch(root, "right", 1800.0, 704.0)
	_add_pillar_25d(root, "TribunalColL", 640.0, 80.0, 704.0, 0.38, -1)
	_add_pillar_25d(root, "TribunalColR", 1160.0, 80.0, 704.0, 0.38, -1)

	var pts := PackedVector2Array()
	for i in range(29):
		var u: float = float(i) / 28.0
		var x: float = lerpf(680.0, 1120.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 704.0 - 48.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 704.0, "TribunalCenterArc"))

	# Barrière Ouest verrouillée tant que Le Binôme n'est pas vaincu
	var mb_bar: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	mb_bar.name = "WestMinibossBarrier"
	mb_bar.position = Vector2(96.0, 576.0)
	mb_bar.set("miniboss_id", "binomial")
	root.add_child(mb_bar)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mb: Node2D = (load("res://entities/boss/MinibossBinomial.tscn") as PackedScene).instantiate() as Node2D
	mb.name = "MinibossBinomial"
	mb.position = Vector2(900.0, 624.0)
	entities.add_child(mb)

	save_cb.call(root, "res://world/rooms/Alg08_TribunalDuPivot.tscn")


# =============================================================================
# 9. Alg09_Antichambre (1400x760) — Sanctuaire Final (X=-1, Y=2) · Sanctuaire 0 #2
# =============================================================================

func _build_room_alg09_antichambre() -> void:
	var root := _make_room_shell(
		"Alg09_Antichambre", "ANTICHAMBRE DU PIVOT", Vector2(1400.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, false, false, false, false
	)
	_add_spawn(root, "default", Vector2(1240.0, 630.0))
	_add_spawn(root, "from_east", Vector2(1240.0, 630.0))
	_add_spawn(root, "from_west", Vector2(150.0, 630.0))
	_add_transition_zone(root, "ExitEast", Vector2(1380.0, 552.0), Vector2(40.0, 176.0), "Alg08_TribunalDuPivot", "from_west", "east")
	_add_transition_zone(root, "ExitWest", Vector2(20.0, 552.0), Vector2(40.0, 176.0), "Alg10_AreneSouveraine", "from_east", "west")

	_add_algebra_parallax(root, "viaduct", Vector2(-140.0, -40.0))
	root.add_child(_make_ambient_motes(Vector2(1400.0, 740.0), Color(0.94, 0.82, 0.54, 0.44), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 22, 10, 2) # floor y = 640
	root.add_child(tm)

	_add_transition_arch(root, "left", 1400.0, 640.0)
	_add_transition_arch(root, "right", 1400.0, 640.0)
	_add_pillar_25d(root, "SanctuaryPillarLeft", 420.0, 60.0, 640.0, 0.44, -1)
	_add_pillar_25d(root, "SanctuaryPillarRight", 980.0, 60.0, 640.0, 0.44, -1)

	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZeroFinal"
	sanctuary.position = Vector2(700.0, 590.0)
	root.add_child(sanctuary)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg09_Antichambre.tscn")


# =============================================================================
# 10. Alg10_AreneSouveraine (1800x840) — Arène Finale (X=-2, Y=2)
#     Boss L'Équation Souveraine 3 Phases (center x=900, y=435, floor_y=640) + Balise de Retour 0
# =============================================================================

func _build_room_alg10_arene_souveraine() -> void:
	var root := _make_room_shell(
		"Alg10_AreneSouveraine", "ARÈNE SOUVERAINE", Vector2(1800.0, 840.0),
		DomainRegistry.DomainId.ALGEBRA, true, false, true, true
	)
	_add_spawn(root, "default", Vector2(1590.0, 630.0))
	_add_spawn(root, "from_east", Vector2(1590.0, 630.0))
	_add_spawn(root, "from_west", Vector2(240.0, 630.0))
	_add_transition_zone(root, "ExitEast", Vector2(1780.0, 552.0), Vector2(40.0, 176.0), "Alg09_Antichambre", "from_west", "east", "", "", "sovereign_equation")

	_add_algebra_parallax(root, "viaduct", Vector2(-60.0, -30.0))
	root.add_child(_make_ambient_motes(Vector2(1800.0, 800.0), Color(0.92, 0.80, 0.50, 0.32), 34))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 10, 3) # floor y = 640 (invariant Boss floor_y = 640 !)
	_paint_wall_column(tm, 0, 0, 12, false)
	# 2 plateformes tactiques + 2 perchoirs hauts symétriques autour de center x=900
	_paint_slab_platform(tm, 4, 7, 7)   # y = 448
	_paint_slab_platform(tm, 21, 24, 7) # y = 448
	_paint_slab_platform(tm, 2, 3, 4)   # y = 256
	_paint_slab_platform(tm, 25, 26, 4) # y = 256
	root.add_child(tm)

	_add_transition_arch(root, "right", 1800.0, 640.0)
	_add_pillar_25d(root, "ArenaPillarLeft", 352.0, 456.0, 640.0, 0.36, 1)
	_add_pillar_25d(root, "ArenaPillarRight", 1448.0, 456.0, 640.0, 0.36, 1)
	_add_cornice_25d(root, "ArenaCorniceLeft", 384.0, 448.0, 260.0, 3)
	_add_cornice_25d(root, "ArenaCorniceRight", 1416.0, 448.0, 260.0, 3)

	# Grande parabole centrale surfable (centrée sur x=900)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(612.0, 1188.0, u)
		var norm: float = (u - 0.5) * 2.0
		pts.append(Vector2(x, 640.0 - 76.0 * (1.0 - norm * norm)))
	root.add_child(_build_surfable_curve(pts, 640.0, "BossArenaParabola"))

	# Barrière dorée Est verrouillée durant le combat
	var barrier: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	barrier.name = "EastLockBarrier"
	barrier.position = Vector2(1706.0, 512.0)
	barrier.set("boss_id", "sovereign_equation")
	root.add_child(barrier)

	# Balise lumineuse de retour vers OriginCore (éveillée après la victoire !)
	var beacon: Node2D = (load("res://entities/mechanisms/OriginReturnBeacon.tscn") as PackedScene).instantiate() as Node2D
	beacon.name = "OriginReturnBeacon"
	beacon.position = Vector2(210.0, 640.0)
	root.add_child(beacon)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)
	save_cb.call(root, "res://world/rooms/Alg10_AreneSouveraine.tscn")
```


### `godot-projet-x/entities/boss/boss_sovereign_equation.gd` — Boss L'Équation Souveraine 3 Phases — Polish V1.3b (25,62 s tactique / 2,61×, orbite P3 190 px)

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

@export var max_hp: int = 380
@export var arena_center: Vector2 = Vector2(800.0, 435.0)
@export var floor_y: float = 640.0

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

var hp: int = 380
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
var _boss_hurt_cd: float = 0.0
var _impulse_hurt_cd: float = 0.0
var _sweep_waves: Array[Dictionary] = []
var _entry_tween: Tween = null
var _transpose_tween: Tween = null
var _pending_phase2_transposition: bool = false
var _collapse_immunity_timer: float = 0.0
var _phase2_invuln_timer: float = 0.0
var _force_sweep_next: bool = false

# V1.3a — 3 Phases (Sanction Phase 1, Règle des signes Phase 2, Isolation Finale Phase 3)
var _consecutive_arm_side: int = 0
var _consecutive_arm_hits: int = 0
var _shielded_side: int = 0
var _shield_timer: float = 0.0
var _phase3_orbit_angle: float = 0.0

# Télémétrie pour playtest adversarial (V1.2 & V1.3a)
var did_sweep_active: bool = false
var did_transpose: bool = false
var did_phase1_shield: bool = false
var did_phase2_overload: bool = false
var did_phase2_cancel_zero: bool = false
var did_phase3_isolation: bool = false
var p1_shield_count: int = 0
var p2_overload_count: int = 0
var p2_cancel_count: int = 0
var collapse_timestamps: Array[float] = []
var _encounter_elapsed: float = 0.0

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
	if juice and juice.audio:
		juice.audio.set_intensity_layer(false)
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
	_collapse_immunity_timer = 0.0
	_phase2_invuln_timer = 0.0
	_force_sweep_next = false
	did_sweep_active = false
	did_transpose = false
	collapse_timestamps.clear()
	_encounter_elapsed = 0.0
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
	sat_two.position = Vector2(arena_center.x, -140.0)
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
	_encounter_elapsed += delta
	_hit_cd = maxf(0.0, _hit_cd - delta)
	_boss_hurt_cd = maxf(0.0, _boss_hurt_cd - delta)
	_impulse_hurt_cd = maxf(0.0, _impulse_hurt_cd - delta)
	_collapse_immunity_timer = maxf(0.0, _collapse_immunity_timer - delta)
	_phase2_invuln_timer = maxf(0.0, _phase2_invuln_timer - delta)
	if _shield_timer > 0.0:
		_shield_timer = maxf(0.0, _shield_timer - delta)
		if _shield_timer <= 0.0:
			_shielded_side = 0
		_update_arm_shields(delta)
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

	if phase >= 3:
		# Phase 3 Isolation Finale (V1.3b polish) : orbite élargie 190 px derrière '=' à scale 0.85 pour lisibilité parfaite !
		_phase3_orbit_angle += delta * 2.2
		var off_l := Vector2(cos(_phase3_orbit_angle) * 190.0, sin(_phase3_orbit_angle) * 64.0)
		term_left.position = term_left.position.lerp(eq_center.position + off_l, delta * 8.0)
		term_right.position = term_right.position.lerp(eq_center.position - off_l, delta * 8.0)
		term_left.rotation = 0.0
		term_right.rotation = 0.0
		term_left.z_index = -1
		term_right.z_index = -1
		eq_center.z_index = 2
		term_left.scale = term_left.scale.lerp(Vector2(0.85, 0.85), delta * 8.0)
		term_right.scale = term_right.scale.lerp(Vector2(0.85, 0.85), delta * 8.0)
	else:
		term_left.z_index = 0
		term_right.z_index = 0
		term_left.position = term_left.position.lerp(arena_center + Vector2(-268.0, bob - tilt_y), delta * 5.0)
		term_right.position = term_right.position.lerp(arena_center + Vector2(268.0, -bob + tilt_y), delta * 5.0)
		term_left.rotation = lerpf(term_left.rotation, -0.06 + sin(t) * 0.05, delta * 6.0)
		term_right.rotation = lerpf(term_right.rotation, 0.06 - sin(t) * 0.05, delta * 6.0)
		term_left.scale = term_left.scale.lerp(Vector2.ONE, delta * 8.0)
		term_right.scale = term_right.scale.lerp(Vector2.ONE, delta * 8.0)
	_update_tension_arcs(0.38 if phase >= 3 else 0.24)

	if _timer <= 0.0:
		_choose_next_attack()


func _choose_next_attack() -> void:
	if _force_sweep_next:
		_force_sweep_next = false
		_start_equals_sweep()
		return
	if absf(tilt) >= 0.62:
		_start_compensation_charge(1 if tilt < 0.0 else -1)
		return
	var idx: int = _attack_cycle % (4 if phase == 2 else 3)
	_attack_cycle += 1
	match idx:
		0:
			_start_equals_sweep()
		1:
			_start_term_slam()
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
	_slam_target_x = clampf(hero.global_position.x if is_instance_valid(hero) else arena_center.x, arena_center.x - 580.0, arena_center.x + 580.0)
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
	telegraph_line.add_point(Vector2(arena_center.x - 710.0, floor_y - 16.0))
	telegraph_line.add_point(Vector2(arena_center.x + 710.0, floor_y - 16.0))
	telegraph_line_2.clear_points()
	telegraph_line_2.add_point(Vector2(arena_center.x - 710.0, floor_y - 142.0))
	telegraph_line_2.add_point(Vector2(arena_center.x + 710.0, floor_y - 142.0))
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
	eq_bar_bot.global_position = eq_bar_bot.global_position.lerp(Vector2(arena_center.x - 580.0, floor_y - 16.0), delta * 11.0)
	eq_bar_top.global_position = eq_bar_top.global_position.lerp(Vector2(arena_center.x + 580.0, floor_y - 142.0), delta * 11.0)
	eq_bar_bot.scale = eq_bar_bot.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)
	eq_bar_top.scale = eq_bar_top.scale.lerp(Vector2(1.32, 0.95), delta * 10.0)

	if _timer <= 0.0:
		state = BossState.SWEEP_ACTIVE
		did_sweep_active = true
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
	var hero_x: float = hero.global_position.x if is_instance_valid(hero) else arena_center.x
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
	did_transpose = true
	_phase2_invuln_timer = 1.15
	_force_sweep_next = true
	_timer = 1.15
	if not term_left.is_in_group("parryable"):
		term_left.add_to_group("parryable")
	if not term_right.is_in_group("parryable"):
		term_right.add_to_group("parryable")
	if juice and juice.audio:
		juice.audio.play_boss_transpose()

	var p_left: Vector2 = arena_center + Vector2(-268.0, 0.0)
	var p_right: Vector2 = arena_center + Vector2(268.0, 0.0)
	var arm_l: Node2D = term_left.get_node_or_null("ArmatureSprite") as Node2D
	var arm_r: Node2D = term_right.get_node_or_null("ArmatureSprite") as Node2D
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = create_tween()
	_transpose_tween.set_parallel(true)
	_transpose_tween.tween_method(func(u: float) -> void:
		var arc_h: float = sin(u * PI) * 235.0
		term_left.position = p_left.lerp(p_right, u) + Vector2(0.0, -arc_h)
		term_right.position = p_right.lerp(p_left, u) + Vector2(0.0, arc_h * 0.65)
		# V1.2b : les glyphes '+x' et '−a' restent TOUJOURS droits à l'endroit ! Seule l'armature pivote autour d'eux.
		term_left.rotation = 0.0
		term_right.rotation = 0.0
		if arm_l:
			arm_l.rotation = u * TAU
		if arm_r:
			arm_r.rotation = -u * TAU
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
		if arm_l:
			arm_l.rotation = 0.0
		if arm_r:
			arm_r.rotation = 0.0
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
		if _sat_dive_timer <= 0.0 or sat_two.position.y > floor_y - 22.0 or sat_two.position.x < arena_center.x - 690.0 or sat_two.position.x > arena_center.x + 690.0:
			_sat_active = false
			_sat_dive_timer = 1.45 if phase >= 3 else 2.5
			sat_two.rotation = 0.0
			if sat_two.is_in_group("parryable"):
				sat_two.remove_from_group("parryable")


# --- EFFONDREMENT VULNÉRABLE AU SOL (2.5s) ---

func _trigger_collapse() -> void:
	if state == BossState.COLLAPSED or state == BossState.DEFEATED or state == BossState.TRANSPOSE:
		return
	# Immunité anti-cheese de 8.0 s entre deux effondrements !
	if _collapse_immunity_timer > 0.0:
		return
	collapse_timestamps.append(_encounter_elapsed)
	# Coupe immédiatement tout tween de transposition en cours (zéro lutte entre tween et effondrement !)
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
		_transpose_tween = null
	var arm_l_c: Node2D = term_left.get_node_or_null("ArmatureSprite") as Node2D
	var arm_r_c: Node2D = term_right.get_node_or_null("ArmatureSprite") as Node2D
	if arm_l_c:
		arm_l_c.rotation = 0.0
	if arm_r_c:
		arm_r_c.rotation = 0.0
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
		_collapse_immunity_timer = 8.0
		if _pending_phase2_transposition:
			_pending_phase2_transposition = false
			_start_phase2_transposition()
		else:
			state = BossState.HOVER
			_timer = 0.65


func _update_arm_shields(delta: float = 0.016) -> void:
	var sl: Sprite2D = term_left.get_node_or_null("ShieldSprite") as Sprite2D
	var sr: Sprite2D = term_right.get_node_or_null("ShieldSprite") as Sprite2D
	if sl:
		sl.visible = (_shielded_side == -1 and _shield_timer > 0.0)
		if sl.visible:
			sl.rotation += delta * 2.2
	if sr:
		sr.visible = (_shielded_side == 1 and _shield_timer > 0.0)
		if sr.visible:
			sr.rotation -= delta * 2.2


func _spawn_overload_wave(part: Area2D) -> void:
	# Surcharge −(−) = + : onde de choc rapide à esquiver/parer (ajout différé hors flush queries) !
	call_deferred("_spawn_overload_wave_deferred", part.global_position)


func _spawn_overload_wave_deferred(origin_pos: Vector2) -> void:
	if state == BossState.DEFEATED or not is_inside_tree():
		return
	for dir_x in [-1.0, 1.0]:
		var wave_node := Area2D.new()
		wave_node.position = Vector2(clampf(origin_pos.x, arena_center.x - 620.0, arena_center.x + 620.0), floor_y - 22.0)
		wave_node.add_to_group("pogo_targets")
		wave_node.add_to_group("parryable")
		var spr := Sprite2D.new()
		spr.texture = TEX_BLADE
		spr.scale = Vector2(0.28, 0.42)
		spr.modulate = Color(1.25, 0.92, 0.50, 1.0)
		wave_node.add_child(spr)
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(96.0, 32.0)
		cs.shape = rect
		wave_node.add_child(cs)
		add_child(wave_node)
		_sweep_waves.append({"node": wave_node, "vx": dir_x * 720.0, "life": 1.65})


func _start_phase3_isolation() -> void:
	phase = 3
	did_phase3_isolation = true
	_shielded_side = 0
	_shield_timer = 0.0
	_update_arm_shields()
	_collapse_immunity_timer = maxf(_collapse_immunity_timer, 8.0)
	_force_sweep_next = false
	state = BossState.HOVER
	_timer = 0.42
	boss_hp_changed.emit(hp, max_hp, phase)
	if juice:
		juice.add_camera_shake(0.65, Vector2.UP)
		juice.trigger_shockwave(eq_center.global_position, 0.58, 0.056, 0.42, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), eq_center.global_position, "gold", Vector2.UP, 24)
		if juice.audio:
			juice.audio.play_boss_transpose()
			juice.audio.set_intensity_layer(true)


func _apply_boss_damage_amount(raw_dmg: int, part: Area2D, side: int, hit_dir: Vector2) -> void:
	var p2_hp: int = int(roundf(float(max_hp) * 0.60)) # 228
	var p3_hp: int = int(roundf(float(max_hp) * 0.20)) # 76
	if phase == 1 and (hp - raw_dmg) <= p2_hp:
		hp = p2_hp
	elif phase == 2 and (hp - raw_dmg) <= p3_hp:
		hp = p3_hp
	else:
		hp = maxi(0, hp - raw_dmg)
	boss_hp_changed.emit(hp, max_hp, phase)

	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), part.global_position, "chalk", hit_dir, 10)

	if phase == 1 and hp <= p2_hp and hp > 0:
		phase = 2
		_shielded_side = 0
		_shield_timer = 0.0
		_update_arm_shields()
		_pending_phase2_transposition = false
		_collapse_immunity_timer = maxf(_collapse_immunity_timer, 8.0)
		boss_hp_changed.emit(hp, max_hp, phase)
		_start_phase2_transposition()
		return

	if phase == 2 and hp <= p3_hp and hp > 0:
		_start_phase3_isolation()
		return

	if side != 0 and state != BossState.COLLAPSED:
		tilt = CombatMath.apply_equilibrium_hit(tilt, side, 0.22)
		_tilt_velocity += float(side) * 2.2
		equilibrium_changed.emit(tilt)
		if CombatMath.is_equilibrium_broken(tilt):
			_trigger_collapse()

	if hp <= 0:
		_trigger_defeat()


func handle_part_hit(part: Area2D, side: int, damage: int, hit_dir: Vector2) -> void:
	if state == BossState.DEFEATED or state == BossState.ENTRY or state == BossState.TRANSPOSE or _phase2_invuln_timer > 0.0:
		return
	if _boss_hurt_cd > 0.0:
		return
	_boss_hurt_cd = 0.38 if state == BossState.COLLAPSED else 0.54

	var mult: float = 1.25 if state == BossState.COLLAPSED else 0.72
	if phase >= 3 and side == 0 and state != BossState.COLLAPSED:
		# Cœur '=' exposé en Isolation Finale
		mult = 1.05
	elif phase == 1 and side != 0 and state != BossState.COLLAPSED:
		if _shielded_side == side and _shield_timer > 0.0:
			mult *= 0.40 # −60 % dégâts sur le bras blindé
			if juice and juice.audio:
				juice.audio.play_armor_ricochet()
		else:
			if _consecutive_arm_side == side:
				_consecutive_arm_hits += 1
			else:
				_consecutive_arm_side = side
				_consecutive_arm_hits = 1
			if _consecutive_arm_hits >= 3:
				_consecutive_arm_hits = 0
				_shielded_side = side
				_shield_timer = 4.5
				did_phase1_shield = true
				p1_shield_count += 1
				_update_arm_shields()
				if juice and juice.audio:
					juice.audio.play_armor_ricochet()
				if state == BossState.HOVER:
					_start_compensation_charge(-side)

	var final_dmg: int = maxi(1, int(roundf(float(damage) * mult)))
	_apply_boss_damage_amount(final_dmg, part, side, hit_dir)


func handle_part_parried(part: Area2D, _side: int) -> void:
	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_GOLD, 0.12)
	_trigger_collapse()


func handle_part_impulse(part: Area2D, side: int, prop: PropertySystem.PropertyType, hero_node: Node) -> void:
	if state == BossState.DEFEATED or state == BossState.TRANSPOSE or _phase2_invuln_timer > 0.0:
		return
	if _impulse_hurt_cd > 0.0:
		return
	_impulse_hurt_cd = 2.05
	_boss_hurt_cd = maxf(_boss_hurt_cd, 0.42)
	var eff_side: int = side if side != 0 else (-1 if part.global_position.x < eq_center.global_position.x else 1)

	if prop == PropertySystem.PropertyType.NEGATE:
		var part_sign: int = left_sign if side < 0 else (right_sign if side > 0 else 1)
		if part_sign > 0 or part == sat_two or side == 0:
			# Annulation = 0 sur terme '+' -> brise le blindage éventuel + dégâts tactiques calibrés (~22-28s duel) !
			if _shielded_side == side:
				_shielded_side = 0
				_shield_timer = 0.0
				_update_arm_shields()
			if phase >= 2:
				did_phase2_cancel_zero = true
				p2_cancel_count += 1
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(part.global_position, juice, hero_node)
			tilt = CombatMath.apply_equilibrium_hit(tilt, eff_side, 0.36)
			_apply_boss_damage_amount(16, part, eff_side, Vector2.UP)
		else:
			# Surcharge −(−) = + sur terme '−' : alerte sonore + onde de choc rapide à esquiver/parer !
			did_phase2_overload = true
			p2_overload_count += 1
			_spawn_overload_wave(part)
			if juice:
				juice.flash_node(part, Color(1.30, 0.92, 0.45, 1.0), 0.18)
				juice.add_camera_shake(0.45, Vector2.DOWN)
				juice.trigger_shockwave(part.global_position, 0.38, 0.045, 0.32, DomainRegistry.COLOR_GOLD)
				if juice.audio:
					juice.audio.play_boss_overload_neg()
			_apply_boss_damage_amount(4, part, eff_side, Vector2.UP)
	elif prop == PropertySystem.PropertyType.EQUAL:
		tilt = CombatMath.apply_equilibrium_hit(tilt, eff_side, 0.18)
		_apply_boss_damage_amount(18, part, eff_side, Vector2.UP)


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
	if juice and juice.audio:
		juice.audio.set_intensity_layer(false)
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
