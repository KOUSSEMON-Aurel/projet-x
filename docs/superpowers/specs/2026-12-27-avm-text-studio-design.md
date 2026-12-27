# Spec de Design — AvM Text-to-Animation Studio (`avm-text-studio`)

- **Date :** 2026-12-27
- **Branche :** `avm-text-studio` (créée depuis `test1-rig-tracker-lab` @ `f674881`, elle-même issue de `cinema-avm-astrolabe` @ `e64d118`)
- **Statut :** Proposition A–Z **en attente de validation humaine (aucun code `res://studio_avm/` écrit avant GO)**
- **Approche retenue :** **Approche 2** — Primitives paramétriques hybrides + Keyframing Pose-à-Pose à contraintes + Monde mathématique procédural + Boucle QA visuelle Antigravity

---

## 1. Vision, Objectifs, Non-Objectifs et Anti-Objectifs

### Vision
Produire des films d'animation procéduraux style *Animation vs. Math* (fond `#000000`–`#030408` pur, géométrie lumineuse chirurgicale, acting expressif, mathématiques manipulables en direct) **directement à partir d'un script texte**, sans vidéo de référence à calquer, via une session Antigravity agissant comme **Réalisateur** (`Texte -> plans JSON -> rendu Godot déterministe -> QA visuelle -> vidéo finale`).

### Objectifs
1. **Double format natif :**
   - Scènes courtes très travaillées (`20 s – 2 min`) : combats, gags physiques, démonstrations mathématiques.
   - Épisodes longs en série (`5 – 10 min`) découpés en plans autonomes et assemblés sans jamais re-rendre tout l'épisode pour corriger un plan.
2. **Expressivité non répétitive :** aucune chorégraphie figée en « briques Lego » identiques d'une vidéo à l'autre. Les poses clés, le timing, les *smears*, l'IK corps entier et la caméra s'adaptent à chaque scène.
3. **Mathématiques typographiques et logiques exactes :** les symboles sont de vrais objets vectoriels nets à tout zoom, adressables par ID et transformables algébriquement (ex. `1 - 1 = 0`, `× i`, développement de Taylor, Cercle Unité sans scintillement).
4. **Déterminisme et relecture rapide :** rendu hors-ligne reproductible (`24 FPS`), validation automatique de chaque plan (`lint_shot.py`) et retouche manuelle possible au besoin dans un éditeur Godot dédié.

### Non-Objectifs
- Remplacer le moteur de jeu `res://game/MainGame.tscn` ni modifier `res://labo/Labo_Slice02.tscn` ou `res://cinema_avm/AvMCinemaMain.tscn`.
- Construire un générateur vidéo par diffusion générique ou une IA de pose 3D temps réel.
- Reproduire plan par plan une vidéo tierce en production courante (les clips de `test1-rig-tracker-lab` servent uniquement de calibration cinématique).

### Anti-Objectifs (à refuser explicitement)
- **Zéro** dépendance à une API cloud payante ou à une session Colab permanente pour générer un épisode.
- **Zéro** membre « nouille » ou écrasement 1D au retournement : conserver l'identité géométrique nette (demi-membres articulés + articulations lisibles de `AstrolabeHeroRig` / `FixedCurvedRig`).
- **Zéro** `Engine.time_scale` global (hitstop, ralenti et pause reposent strictement sur une horloge locale).
- **Zéro** dépôt Git pollué par des médias lourds (`*.mp4`, captures brutes, `__pycache__/`, `*.pyc`).

---

## 2. Leçons Mesurées de `test1-rig-tracker-lab` (`f674881`)

Avant de choisir l'architecture texte-vers-vidéo, le tracker spatio-temporel 11 points v4 a été évalué en passe brute (`0` pin) sur 4 extraits de `120` frames (`5 s @ 24 FPS` chacun) et profilé sur l'ensemble du film de référence (`20 208` frames, dont `16 646` frames avec héros visible / `693,6 s`) :

| Extrait (`120 f`) | Tête en bas (`upside_down`) | Échecs @ `0.7234` | Échecs @ `0.882` | IoU méd. (masqué / brut) | D95 (px) | Jitter statique max (px) |
| --- | :---: | :---: | :---: | :---: | :---: | :---: |
| `calm` (`00:13–00:18`) | `0/120` | `2/120` (`1,67 %`) | `2/120` (`1,67 %`) | `0.883` / `0.881` | `3.0` / `5.4` | `2.81` |
| `hard` (`04:05.5–04:10.5`) | `0/120` | `1/120` (`0,83 %`) | `1/120` (`0,83 %`) | `0.881` / `0.880` | `2.2` / `3.0` | `2.18` |
| `combat` (`07:43.5–07:48.5`) | `0/120` | `31/120` (`25,83 %`) | `56/120` (`46,67 %`) | `0.785` / `0.728` | `3.2` / `23.8` | `0.00` |
| `duel` vierge (`04:45.5–04:50.5`) | `0/120` | `14/120` (`11,67 %`) | `35/120` (`29,17 %`) | `0.796` / `0.780` | `2.8` / `15.6` | `0.75` |

Profil global du film : `5 514` frames calmes (`33,13 %`), `11 132` frames difficiles/actives (`66,87 %`), `5 096` holds.

**Conclusion technique :**
- Le calquage automatique de vidéo est pertinent pour les plans calmes, mais laisse encore `11,7 % – 25,8 %` d'échecs en combat pur (extrapolation conservatrice corrigée : `~509` pins manuels, soit `3,5 – 8,5 h` + `0,5 – 1,0 h` de repérage sur un film de `14 min`).
- Surtout, **le texte en entrée exige de créer des actions inédites**, pas de recopier une vidéo existante. Les données `tracks_raw.json` / `tracks_pinned.json` de `test1-rig-tracker-lab` sont donc recyclées uniquement pour **calibrer les courbes de timing, d'accélération et de pose des ~12 primitives**.

---

## 3. Approches Évaluées

| Approche | Principe | Forces | Failles critiques | Verdict |
| --- | --- | --- | --- | :---: |
| **1. Pack statique « Lego »** | Bibliothèque fermée de `200+` clips pré-animés enchaînés par JSON | Rapide à assembler sur des actions standard | Répétitif, rigide dès qu'une scène combine un objet mathématique précis ou un gag inédit ; un geste absent est impossible | Écartée |
| **2. Hybride Paramétrique + Pose-à-Pose à Contraintes + Maths Procédurales + QA Antigravity** | ~12 primitives vivantes + poses clés à contraintes (IK corps entier, pins de pied, grips) + monde `SymPy`/`Typst` + boucle de contrôle visuelle | Invente n'importe quel geste ou combat ; netteté vectorielle totale ; modifiable plan par plan ; tourne 100 % en local | Demande un bon lint géométrique, un vocabulaire de poses initial solide et une QA visuelle rigoureuse | **RETENUE** |
| **3. Diffusion Text-to-Motion** | Génération neuronale directe de squelette 2D/3D depuis texte | Diversité brute | Flou temporel, pieds qui glissent, incapable d'attraper précisément un symbole `-1` ou de respecter une règle d'algèbre ; lourd en GPU | Écartée |

---

## 4. Audit Vérifié de la Stack 2026 (Locale)

### Outils système vérifiés sur la machine
| Couche | Outil vérifié | État | Rôle dans `avm-text-studio` |
| --- | --- | :---: | --- |
| **Moteur de rendu 2D** | Godot `4.7.2.stable.official.ed1daf0bf` (`/home/aurel/.local/bin/godot`) | Installé | Rendu déterministe `gl_compatibility`, Movie Maker `--fixed-fps 24`, batching vectoriel zéro-alloc, éditeur de poses interactif |
| **VFX / Props 3D optionnels** | Blender `5.3.1` (build `2026-12-13`) | Installé | Rendu ponctuel hors-ligne d'éléments 3D/alpha optiques (ex. hypersphère, portails complexes) — **non bloquant** pour la 2D |
| **Encodage & Assemblage** | FFmpeg `n9.1` | Installé | Assemblage des plans, encodage H.264 BT.709, mixage AAC 48 kHz normalisé `-16 LUFS` |
| **Compilation Math Vectorielle** | `typst-py` (à ajouter en Python) + `STIXTwoMath-Regular.ttf` / `NotoSansMath-Regular.ttf` + `fontTools` | `pdflatex` présent, `typst` absent du `PATH` ; polices + `fontTools` installées | Conversion directe de formules Typst → chemins vectoriels SVG en quelques ms (nettement plus léger que `pdflatex -> dvisvgm`) ; repli immédiat via `STIXTwoMath-Regular.ttf` + `fontTools` |
| **Calcul Symbolique** | Python `sympy`, `numpy`, `scipy`, `PIL`, `matplotlib`, `cairo` | Installés | AST des équations, simplification/annulation exacte, courbes `y = f(x)` échantillonnées, vérifications géométriques `lint_shot.py` |
| **Audio Hors-Ligne** | `55` `.ogg` 48 kHz (`godot-projet-x/game/tools/generate_fullgame_audio.py`) + `generate_avm_soundtrack.py` + `cinema_audio_sync.gd` + `soundfile`, `librosa`, `/usr/bin/fluidsynth` | Installés | Impacts/bruitages frame-exact + stems MIDI/synthétisés pré-rendus (`0 %` CPU synthèse au rendu Godot) |
| **PyTorch** | `torch 2.13.0+cu130` (`cuda=False`, 12 cœurs CPU) | Installé | Utile pour outils d'analyse/calibration hors-ligne ; non requis au runtime |
| **Orchestration Réalisateur** | Session Antigravity + skill dédié `avm-director` | À créer au Jalon 3 | Traduit un brief texte en plans `s01..sNN.json`, lance `lint_shot.py`, rend les planches contact et corrige les défauts visuels |

### Polices déjà présentes dans le dépôt
- `godot-projet-x/assets/fonts/` : `STIXTwoMath-Regular.ttf`, `STIXTwoText-Regular.ttf`, `STIXTwoText-Italic.ttf`, `STIXTwoText-BoldItalic.ttf`
- `godot-projet-x/cinema_avm/assets/fonts/` : `NotoSans-Regular.ttf`, `NotoSans-Bold.ttf`, `NotoSans-Italic.ttf`, `NotoSansMath-Regular.ttf`

### Ce qui n'est **pas** installé localement (et décisions associées)
- `cv2`, `skimage`, `manim`, `svgpathtools`, `sox`, `timidity`, `torchvision` sont absents : **non nécessaires** pour `avm-text-studio` (on remplace `manim` par `Typst`/`STIXTwoMath` + rendu natif Godot, `sox` par `scipy`/`soundfile`/`ffmpeg`).
- `typst` CLI est absent du `PATH` : installation légère du binding Python `typst` (`typst-py`) recommandée au Jalon 2 (aucun binaire LaTeX massif requis, tout en gardant `pdflatex` en dernier recours et `STIXTwoMath-Regular.ttf` + `fontTools` en repli immédiat).

---

## 5. Architecture 4 Couches du Moteur (`res://studio_avm/`)

Tout le code du studio vit dans un module isolé `godot-projet-x/studio_avm/` (`res://studio_avm/`). **Aucune** scène existante (`game/`, `labo/Labo_Slice02.tscn`, `cinema_avm/AvMCinemaMain.tscn`) n'est modifiée.

```mermaid
flowchart LR
  Text["Brief Texte (scène ou épisode)"] --> Dir["Antigravity Director (avm-director)"]
  Dir --> Shots["projects/<ep>/shots/s01..sNN.json"]
  Shots --> Lint["lint_shot.py (portée, pins, occlusions, pacing)"]
  Lint -->|KO| Dir
  Lint -->|OK| Godot["Godot 4.7.2 ShotPlayer (gl_compatibility)"]
  subgraph Engine["StudioRig2D + MathWorld2D (4 couches)"]
    L1["C1: ~12 Primitives paramétriques"] --> L2["C2: Pose-à-Pose + Contraintes IK + Timing Becker"]
    L2 --> L3["C3: 2nd-ordre (f,z,r) + Smears + Impact + Hitstop local"]
    L4["C4: MathWorld2D (SymPy + Typst/STIXTwoMath)"] <--> L2
  end
  Godot --> Engine
  Engine --> Frames["Rendu 24 FPS + planches QA"]
  Frames --> QA{"QA Visuelle Antigravity"}
  QA -->|défaut détecté sur sXX| Dir
  QA -->|validé| Mux["render_episode.py (FFmpeg n9.1 + AAC -16 LUFS)"]
  Mux --> Out["MP4 H.264 BT.709 final"]
```

### Couche 1 — Primitives Paramétriques Vivantes (~12 clips de base)
Calibrées sur les mesures de `test1-rig-tracker-lab` (`tracks_raw.json` / `tracks_pinned.json`), paramétrées par vitesse, amplitude, direction et intensité :
1. `idle_breathe` (appuis décalés, respiration asymétrique, micro-balancement tête)
2. `walk` (foulée posée, transfert bassin)
3. `run_lean` (inclinaison `26°–34°`, phase aérienne franche, balancement bras opposé)
4. `jump_arc` (anticipation, étirement impulsion, regroupement apex, plongée chute selon `vy`)
5. `land_recover` (compression genoux/bassin amortie, zéro colonne en « banane »)
6. `turn_pivot` (pivot dédié `0.07–0.10 s`, zéro écrasement 1D via `scale.x`)
7. `dash_dart` (ligne d'action tendue + sillage vectoriel)
8. `guard_brace` (parade / garde basse ou haute)
9. `windup_strike` (anticipation reculée, fente engagée tout le corps)
10. `throw_followthrough` (lancer arme ou opérateur + suivi amorti)
11. `recoil_knockback` (recul d'impact / étourdissement)
12. `push_strain` (poussée/traction d'un bloc d'équation lourd avec appui arrière tendu)

### Couche 2 — Keyframing Pose-à-Pose à Contraintes & Timing Becker
Au-dessus des primitives, chaque plan peut poser des **clés explicites** issues d'un catalogue initial de **~25 poses de départ** (extensible librement dans `cast/` / `poses/`) et les relier par contraintes :
- **Contraintes exactes :**
  - `pin_foot_L` / `pin_foot_R` (verrouillage au sol ou sur un rail `y = f(x)` sans glissement).
  - `ik_hand -> symbol_handle` : IK 2-os **couplée** à l'inclinaison du bassin/buste et au pas de déplacement si la cible est hors de portée (jamais un bras arraché ou cassé).
  - `two_hand_grip` (porter ou manier un gros symbole `=`, `+`, `Σ`, rayon, bâton).
  - `look_at` (orientation de la tête Astrolabe ou du regard expressif de `e^(iπ)`).
- **Courbes de timing style *Animation vs. Math* :**
  - `SNAP_OUT` (départ explosif, freinage brutal)
  - `ANTICIPATE_OVERSHOOT` (contre-mouvement bref + dépassement amorti)
  - `HOLD_ON_2S` (pause tenue lisible *on 2s* / maintien comique)
  - `LINEAR_BALLISTIC` (trajectoire parabolique pure / projection)
- **Zéro inversion anatomique :** réutilisation du squelette 11 points invariant (`FixedCurvedRig` / `AstrolabeHeroRig` design `364ca84`, demi-membres géométriques nets à tirets variés, articulations lisibles, zéro `scale.y` négatif).

### Couche 3 — Vie Secondaire, Impact et Rythme Cinéma
- **Dynamique du 2nd ordre (`f, z, r` — *t3ssel8r*)** sur bassin, buste, tête Astrolabe et extrémités retardées (*overlapping action*).
- **`smear_arcs` 1 frame** en Bézier détachée du membre principal (le squelette garde des os nets, le *smear* porte le mouvement éclair).
- **Frames d'impact N&B** (`1–2` frames à contraste inversé) + flash géométrique contrôlé.
- **Hitstop strictement local** sur l'horloge du plan (`local_time_scale`, **zéro** `Engine.time_scale` global) + *camera punch* / secousse directionnelle amortie + corde élastique du sol qui réagit aux atterrissages et ondes.

### Couche 4 — `MathWorld2D` (Monde Mathématique Procédural)
- **Symboles adressables (`entity_id`)** : chaque nombre, opérateur, parenthèse ou exposant possède une boîte englobante, un point de saisie (`handle`), un état physique (posé, tenu, projeté, ancré) et une couche Z propre.
- **Rendu vectoriel net** : `typst-py` → contours SVG compilés en cache par hash d'expression (`< 5 ms`/formule), repli automatique sur `STIXTwoMath-Regular.ttf` / `NotoSansMath-Regular.ttf` (`fontTools`). Zéro texture floue aux grands zooms (`0.3×` → `4.0×`).
- **Moteur `SymPy` déterministe** : opérations scénarisables depuis le JSON :
  - `combine` (fusion de termes),
  - `annihilate` (`a - a -> 0` avec onde dorée),
  - `multiply_i` (rotation complexe `90°` réelle),
  - `break_equation` (séparation physique des membres gauche/droite autour de `=`),
  - `taylor_expand` (génération progressive de termes en essaim ordonné).
- **Objets mathématiques sans scintillement** :
  - **Cercle Unité & grille clippée** tracés analytiquement à la résolution caméra courante (zéro aliasing de texture, zéro saut quand la caméra zoome ou quand un personnage passe devant).
  - **Courbes `y = f(x)` praticables** utilisables comme rails de course/glissade avec tangente exacte.
  - **Rivaux vivants expressifs** (ex. `e^(iπ)`, constantes `φ`, `δ`, `ζ`, opérateurs rebelles) dotés de squash/stretch, inclinaison d'acting, yeux vectoriels et contraintes `look_at`.

---

## 6. Format Modulaire par Plans (*Shot-Based*) & Outillage

Pour passer sans friction d'une scène de `20 s` à un épisode de `10 min` :

```text
godot-projet-x/studio_avm/
  engine/            # StudioRig2D, ShotPlayer, MathWorld2D, CameraRig, LocalClock
  poses/             # ~25 poses de base nommées (extensibles)
  tools/
    lint_shot.py     # Contrôle automatisé avant rendu
    render_episode.py# Rendu Godot par plan + concat FFmpeg + mixage -16 LUFS
    math_svg_cache.py# Cache Typst / STIXTwoMath + SymPy
  editor/            # Éditeur léger de retouche de poses (évolution de Test1PoseEditor)
  projects/
    <episode_id>/
      episode.json   # Palette, cast, tempo global, ordre des plans, piste musique
      cast/          # Définitions personnages (Astrolabe, rivaux, constantes)
      poses/         # Poses custom spécifiques à l'épisode
      shots/
        s01.json     # 3–12 s par plan, ~80–150 lignes lisibles et isolées
        s02.json
        ...
      audio/         # Cues frame-exact, stems MIDI/ogg pré-rendus
```

### Ce que vérifie `lint_shot.py` avant chaque rendu
1. **Schéma JSON strict** : IDs d'entités, poses et opérations `SymPy` tous résolus (aucun geste fantôme).
2. **Intégrité cinématique** : aucune inversion d'os/tête à l'envers, longueur d'os dans la tolérance élastique définie, aucune cible `ik_hand` hors portée sans déplacement de bassin/pas.
3. **Contacts & cadrage** : pieds `pin_foot_*` ancrés au sol ou rail `y = f(x)` (tolérance `< 2 px`), personnage principal et équation active à l'intérieur du cadre caméra hors sorties volontaires.
4. **Rythme & lisibilité** : respect du ratio holds/action, chevauchements de texte signalés, temps de lecture minimal pour toute équation clé.

### Boucle QA Visuelle & Retouche Humaine
1. L'agent écrit ou modifie **un seul** fichier `shots/sXX.json`.
2. `lint_shot.py` valide le plan en `< 1 s`.
3. Godot rend uniquement `sXX` (`24 FPS`) et exporte une planche-contact annotée (frames clés + transitions + impacts).
4. Antigravity inspecte visuellement la planche, corrige les placements/timings/smears dans `sXX.json` si besoin, sans jamais re-rendre les autres plans validés.
5. Optionnel : l'utilisateur peut ouvrir `sXX` dans l'éditeur interactif Godot (zoom `F`, pan clic droit, glisser-déposer des poignées) pour affiner un *keyframe* à la main.
6. `render_episode.py` assemble tous les plans validés avec la piste audio 48 kHz (`FFmpeg n9.1`, H.264 BT.709, AAC `-16 LUFS`).

---

## 7. Jalons & Portes de Validation Chiffrées

Aucun jalon suivant ne démarre tant que le précédent n'a pas passé sa porte de vérification.

| Jalon | Livrable | Porte de validation chiffrée |
| --- | --- | --- |
| **Jalon 1 — Moteur de Personnage (`StudioRig2D`)** | Primitives C1 + `ShotPlayer` + `lint_shot.py` + scène d'action JSON autonome de `8 s` (course, arrêt pivot, prise d'appui, frappe avec smear + hitstop local, réception) | `0` erreur/warning Godot, `0` inversion anatomique, `0` glissement de pied `> 2 px` sur les phases `pin_foot`, vitesse de transition cohérente avec la vélocité environnante, lecture fluide validée visuellement |
| **Jalon 2 — `MathWorld2D` (Typst + SymPy + Cercle Unité)** | Compilation vectorielle `typst-py` (repli `STIXTwoMath`), opérations `SymPy` (`combine`, `annihilate`, `multiply_i`, `break_equation`, `taylor_expand`) et reconstruction procédurale du **Cercle Unité + grille clippée** | **Test 2 validé :** distance aux traits de référence `< 2 px` (pas l'IoU sur trait fin), **zéro scintillement** lors d'un mouvement caméra **et** lorsque le personnage passe devant le cercle/la grille, cache SVG `< 5 ms`/formule après premier build |
| **Jalon 3 — Audio, Assemblage & Skill `avm-director`** | Cue-sheet frame-exact sur les `.ogg` 48 kHz / `FluidSynth`, `render_episode.py` (concat + `-16 LUFS` BT.709), skill Antigravity `avm-director` documentant la grammaire texte → `shots/*.json` | Sync audio/impact à `±1 frame` (`41 ms`), loudness mesuré `-16 ± 1 LUFS`, re-rendu d'un seul plan `s02` sans toucher `s01`/`s03` |
| **Jalon 4 — Pilote Original Texte → Vidéo (`25–35 s`)** | Mini-court original complet multi-plans (zéro vidéo de référence), par ex. duel Astrolabe vs. `e^(iπ)` autour d'une équation qui se brise et s'annule | **Test de compréhension aveugle :** un spectateur n'ayant pas lu le script sait raconter exactement ce qui se passe après 2 visionnages + audit visuel frame-par-frame propre (`0` défaut majeur) |

---

## 8. Risques Connus & Mitigations

| Risque | Mitigation concrète |
| --- | --- |
| Pose absurde ou bras déboîté généré par le JSON | `lint_shot.py` bloque le rendu et suggère la pose/distance cible ; l'IK couple systématiquement épaule + inclinaison buste + pas d'appui |
| Effet « animation molle » dû à trop de lissage | Zéro lissage uniforme global ; courbes Becker (`SNAP_OUT`, `HOLD_ON_2S`), *smears* 1 frame et dynamique du 2nd ordre accordée |
| Cadrage ou lisibilité mathématique cassés lors d'un zoom | Taille typographique contrôlée à l'écran, cache vectoriel pur (pas de bitmap), vérification automatique de la boîte englobante dans `lint_shot.py` |
| Installation `typst-py` impossible hors-ligne | Repli immédiat prévu sur `STIXTwoMath-Regular.ttf` / `NotoSansMath-Regular.ttf` via `fontTools` (déjà présents localement) |
| Accumulation de vidéos/images dans Git | Tous les rendus locaux vont dans `captures-studio-avm/` (ajouté à `.gitignore` dès le Jalon 1) ; seuls code, specs, JSON légers et éventuelles planches finales validées sont versionnés |

---

## 9. Périmètre Protégé & Point d'Arrêt

- **Fichiers strictement intouchables :** `godot-projet-x/game/`, `godot-projet-x/labo/Labo_Slice02.tscn`, `captures-labo-slice02/`, `godot-projet-x/cinema_avm/AvMCinemaMain.tscn`.
- **Branche témoin intacte :** `cinema-avm-astrolabe` reste figée au commit `e64d118`.
- **Branche labo tracker isolée :** `test1-rig-tracker-lab` reste figée au commit `f674881`.
- **Prochaine action conditionnelle :** attendre le **GO explicite de l'utilisateur** sur cette spec avant de démarrer le **Jalon 1 (`StudioRig2D` + `ShotPlayer` + `lint_shot.py`)**.
