# Projet X : L'Atlas de l'Astrolabe

Jeu d'action-exploration 2D en **monde ouvert sans murs** (*Metroidvania mathématique* esprit *Animation vs. Math × Celeste × Hollow Knight × Dead Cells*), construit avec **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).

- **Branche active :** `fullgame-rc1` (scène principale `res://game/MainGame.tscn`)
- **Scène témoin préservée :** `res://labo/Labo_Slice02.tscn` (accessible aussi depuis le menu Pause)
- **Captures & vidéo showcase :** [captures-fullgame-rc1/](./captures-fullgame-rc1/)

## Lancement rapide
```bash
/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn
```

### Audits & Benchmarks CLI
```bash
# Audits fonctionnels complets (MathField, 5 pouvoirs, 5 ennemis, 4 Boss + Fin, Save/Load)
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
| **Inverser `j` (`j → −j`)** | `G` (ou `Clic G` en tenant `[ − ]`) | `Y` (Triangle) |
| **Vecteur Projection `v = Δx·i + Δy·j`** | `F` (maintenir → relâcher) | `RT` / `R2` |
| **Glissement Plan `k ∈ {−1, 0, +1}`** | `C` (`B` sens inverse) | `RB` / `R1` |
| **Rotation Complexe `×i` (`90°`)** | `X` | `L3` |
| **Curseur 4D `w ∈ [−1, +1]`** | `Molette` / `1` & `2` / `A` & `T` | — |
| **Soin par Résonance** | `H` (jauge pleine) | `R3` |
| **Zoom Caméra (`1.00×` / `1.45×` / `0.44×`)** | `V` / `Clic Molette` | `LB` / `L1` |
| **Carnet de Terrain & Atlas** | `Tab` / `M` | `Select` |
| **Pause** | `Échap` | `Start` |
| **Aide / Perf / Ralenti `0.25×` / Reset** | `F1` / `F3` / `F4` / `R` | — |

## Architecture (`res://game/`)
- **`core/`** : `GameState` (`user://projet_x_save.json`), `MathField` continu (`[0.08, 1.00]`), `AtlasGeometry` (axes-cordes, segments `[a, b]`, courbes `y = f(x)` Frenet, anneaux polaires `(r, θ)`, zones matricielles, coupes 4D `w`), `AtlasRenderer` batché (`ImmediateMesh` + culling), `GameCamera`.
- **`player/`** : `GameHero` (réutilise `AstrolabeHeroRig.tscn` commit `364ca84`), `LocalFrameController`, `MathOperatorPiece` (`−`, `+`, `×2`, `÷2`, `=`).
- **`entities/`** : 5 anomalies diégétiques sans barre de vie UI (*Cercle-Faucheur*, *Vecteur-Lancier*, *Prisme-Miroir*, *Maillon-Suite*, *Sentinelle-Tesseract*) + 4 Boss majeurs (*L'Équation Souveraine*, *L'Intégrale*, *Le Compas Harmonique*, *L'Hyper-Souverain*) et l'épreuve de synthèse Sud.
- **`world/`** : `AtlasWorldBuilder` (`res://game/data/atlas_world_manifest.json`) et `MathPuzzleNode` (Nœuds de Superposition).
- **`audio/`** : `GameAudio` (crossfade continu piloté par `MathField`, pool 16 SFX anti-mitraillette `60 ms`, banque `.ogg` 48 kHz générée hors-ligne par `tools/generate_fullgame_audio.py`).
- **`ui/`** : `TitleOverlay` (transition sans coupure sur l'Origine), `HudOverlay` minimaliste, `PauseAndCarnet` (carte vectorielle de l'Atlas), `EndingSequence`.
