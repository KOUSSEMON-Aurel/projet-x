# Projet X : L'Atlas de l'Astrolabe (`1.0`)

Jeu d'action-exploration 2D en **monde ouvert sans murs** (*Metroidvania mathématique* esprit *Animation vs. Math × Celeste × Hollow Knight × Dead Cells*), construit avec **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).

- **Branche active :** `fullgame-rc1` (scène principale `res://game/MainGame.tscn`)
- **Scène témoin préservée :** `res://labo/Labo_Slice02.tscn` (accessible aussi depuis le menu Pause)
- **Captures & vidéo showcase `45 s @ 60 FPS` :** [captures-fullgame-rc1/](./captures-fullgame-rc1/)

## Nouveautés `1.0`
- **Progression Metroidvania :** départ nu à l'Origine `(0, 0)` avec uniquement `[ − ]` à droite ; **5 Autels d'Éveil** physiques débloquant les pouvoirs de Repère Local (`j → −j`, `Vecteur v`, `×i`, `Plan k`, `Curseur 4D w`), plus un toggle *Mode Libre (Tout débloqué)* en Pause (`OFF` par défaut).
- **6 Balises-Sanctuaires d'Ancrage :** soin complet, sauvegarde automatique, respawn immédiat devant le Boss et **voyage rapide cliquable** dans le Carnet (`Tab`).
- **4 Puzzles Mathématiques Actifs & Barrières d'Axiome :** dilatation/balance Ouest, inversion de courbe & 2 nœuds de résonance Nord, miroir optique `×i` Est, alignement `k` & `w` Sud, plus **16 anomalies** réparties dans l'Atlas resserré (`~7000 × 2400 px`).
- **Bande-son atmosphérique `.ogg` 48 kHz :** 5 nappes harmoniques lentes filtrées `< 750 Hz` sans percussion en exploration (Ré dorien, La mineur, Fa lydien, Mi suspendu, Do# grave), basse pulsée douce en duel, cordes/taiko graves + couche Phase 2/3 en Boss, et 4 SFX d'événements nobles.
- **Mise en scène & polish :** intros cinématiques de Boss (`1.1 s`, cercle d'arène progressif, nom + sous-titre), patterns enrichis, séquence de Fin avec silence `0.6 s`, géodésiques dorées et ascension vers `(0, -240)`, vrai fantôme Astrolabe tireté pour le Vecteur `v`, surf sur courbes (`+28 %`), capture orbitale magnétique sur anneaux polaires et signatures vectorielles parallaxes par domaine.

## Lancement rapide
```bash
/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn
```

### Audits & Benchmarks CLI
```bash
# Audits fonctionnels complets 1.0 (MathField, Progression/Autels, 6 Balises/Respawn, 4 Puzzles/Barrières, 5 Pouvoirs, 16 Ennemis, 4 Boss + Final + Fin, Save/Load)
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd

# Benchmarks réels 15 s (DISPLAY=:0, sans VSync)
DISPLAY=:0 /home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x --disable-vsync res://game/MainGame.tscn -- --bench-explore
DISPLAY=:0 /home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x --disable-vsync res://game/MainGame.tscn -- --bench-boss
```

## Contrôles (AZERTY / QWERTY / Manette)
| Action | Clavier / Souris | Manette |
| :--- | :--- | :--- |
| **Déplacement** | `Q / D` (`A / D`) ou `← / →` | Stick G / D-Pad |
| **Haut / Bas / Visée** | `Z / S` (`W / S`) / `↑ / ↓` / Souris | Stick G |
| **Saut / Double-Saut `^`** | `Espace` | `A` (Croix) |
| **Descendre (segments / Origine Sud)** | `S + Espace` (ou bascule Plan `k`) | `Bas + A` |
| **Esquive (i-frames)** | `Shift` | `B` (Rond) |
| **Frappe / Parade / Pogo** | `Clic Gauche` / `J` | `X` (Carré) |
| **Saisir & Viser Opérateur `[ ]`** | `Clic Droit` / `E` (maintenir → relâcher) | `LT` / `L2` |
| **Inverser `j` (`j → −j`)** *(Autel Ouest)* | `G` (ou `Clic G` en tenant `[ − ]`) | `Y` (Triangle) |
| **Vecteur Projection `v`** *(Autel Nord)* | `F` (maintenir → relâcher) | `RT` / `R2` |
| **Rotation Complexe `×i` (`90°`)** *(Autel Est)* | `X` | `L3` |
| **Glissement Plan `k ∈ {−1, 0, +1}`** *(Autel Sud)* | `C` (`B` sens inverse) | `RB` / `R1` |
| **Curseur 4D `w ∈ [−1, +1]`** *(Autel Sud Cœur)* | `Molette` / `1` & `2` / `A` & `T` | — |
| **Soin par Résonance** | `H` (jauge pleine) | `R3` |
| **Zoom Caméra (`1.00×` / `1.45×` / `0.44×`)** | `V` / `Clic Molette` | `LB` / `L1` |
| **Carnet, Carte & Voyage Rapide** | `Tab` / `M` | `Select` |
| **Pause & Mode Libre** | `Échap` | `Start` |
| **Aide / Perf / Ralenti `0.25×` / Reset** | `F1` / `F3` / `F4` / `R` | — |

## Architecture (`res://game/`)
- **`core/`** : `GameState` (`user://projet_x_save.json`), `MathField` continu (`[0.08, 1.00]`), `AtlasGeometry`, `AtlasRenderer` batché (`ImmediateMesh` + parallaxes domaines + filaments d'Origine + culling), `GameCamera`.
- **`player/`** : `GameHero` (`AstrolabeHeroRig.tscn` commit `364ca84`), `LocalFrameController` (vrai fantôme Astrolabe tireté + Frenet), `MathOperatorPiece`.
- **`entities/`** : 16 anomalies (5 archétypes diégétiques sans barre de vie UI) + 4 Boss majeurs (*L'Équation Souveraine*, *L'Intégrale*, *Le Compas Harmonique*, *L'Hyper-Souverain*) + *Synthèse 3D / 4D*.
- **`world/`** : `AtlasWorldBuilder` (`atlas_world_manifest.json`), `PowerAltarNode`, `AnchorBeacon`, `AxiomGate`, `MathPuzzleNode`.
- **`audio/`** : `GameAudio` (crossfade `MathField` + couche Boss P2/P3 + pool 16 SFX, 22 `.ogg` 48 kHz générés hors-ligne par `tools/generate_fullgame_audio.py`).
- **`ui/`** : `TitleOverlay`, `HudOverlay` (bandeaux Autel / Intro Boss / ligne 2 px), `PauseAndCarnet` (voyage rapide + Mode Libre), `EndingSequence`.

## `v1.0.0` Gold Master
- Secteur Est dégagé (≥ 40 px d'air, audit `AUDIT_EAST_GEOMETRY`), marche/saut au plafond `j → −j` (pivot torse), SFX ennemis spatialisés (`≤ 240 px` 0 dB → muet `> 760 px`, anti-mitraillette 140 ms), HUD progressif anti-spoil, plein écran `F11`.
- Rendu : acteurs/marqueurs batchés centralement, culling par secteur, bench `441 FPS` exploration / `377 FPS` boss (VSync OFF, batterie).
