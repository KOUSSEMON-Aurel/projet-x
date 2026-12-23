# Projet X v3.0 : Édition Indie & Animation vs. Math (`v3.0.0`)

Jeu d'action-exploration 2D en **monde ouvert continu sans murs** (*Metroidvania mathématique* esprit *Animation vs. Math × Celeste × Hollow Knight × Dead Cells*), dans un **Vide Mathématique pur `#030408`**, construit avec **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).

- **Branche active :** `v3-indie-edition` (scène principale `res://game/MainGame.tscn`, tag `v3.0.0`)
- **Scène témoin préservée :** `res://labo/Labo_Slice02.tscn` (intacte, accessible depuis le menu Pause)
- **Captures & vidéo showcase `60 s @ 60 FPS` :** [captures-v3/](./captures-v3/)

## Nouveautés `v3.0.0` — « Édition Indie & Animation vs. Math »
- **Refonte complète *Animation vs. Math* des 7 Archétypes & 7 Boss (0 barre de vie UI flottante) :** corps sombres obsidienne pleins, doubles tracés lumineux anti-aliasés, yeux expressifs (visée, froncement télégraphe, choc mathématique, spirales étourdies), glyphes calligraphiques `STIXTwoMath`, jauges 4D `w` diégétiques et popups d'équations flottantes (`1 − 1 = 0!`, `−π!`, `×i ↻ 90°`, `i² = −1!`, `a − a = 0!`, `−∫ f(x)dx!`, `Σ ÷ 2!`, `lim → 0 | PARADE!`, `X = 0!`) :
  - **7 Ennemis repensés :** *Compass-Ronin (`π`)*, *Arrow-Knight (`v⃗`)*, *Aegis-Delta (`Δ`)*, *Number-Caterpillar (`1—2—3`)*, *Hyper-Warden (`ℝ⁴`)*, *Sierpinski Trickster (`Σ`)*, *Lorenz Moth (`∞`)*.
  - **7 Boss monumentaux :** *L'Équation Souveraine* (Scales-Titan `=`, marteau `+` & lame `−`), *La Faux Intégrale* (Faucheuse émeraude `∫`), *Le Compas Harmonique* (Duelliste-Astrolabe céleste arpentant l'anneau `r = 265`), *Le Colosse-Tesseract* (Golem cristal 4D avec cadran `w` thoracique), *La Récurrence Σ* (Wyrm corail-or `5-3-2-1-1`), *L'Asymptote* (Fantôme bicéphale surgissant de vortex Möbius) et *L'Hyper-Souverain* (climax multi-phases autour du noyau `X = 0`).
- **14 Assets Optiques Blender 4K/2K Cycles GPU (`game/assets/optical/`) :** 7 sculptures célestes monumentales en parallaxe `0.14×` (`sculpture_origin_orrery`, `algebra_scales`, `analysis_aurora`, `polar_mandala`, `tesseract_crystal`, `fibonacci_nebula`, `mobius_torus`, maîtrisées `4096×4096 → 1024×1024` 4× SSAA mipmappées, `border_alpha_max = 0`) + 7 sprites VFX de combat optiques (`vfx_annihilation_zero`, `slash_crescent`, `impact_star`, `portal_vortex`, `altar_sigil`, `shard_crystal`, `boss_aura`, `2048×2048 → 512×512`), pré-chauffés OpenGL frame 1 (`<= 6` quads additifs/frame).
- **Histoire *Le Théorème Brisé*, Acte 0 interactif, Rival `e` & Fin en 3 Battements :**
  - **Acte 0 à l'Origine `(0, 0)` :** murmure poétique d'ouverture, barrière corrompue `+1` juste à côté de `[ − ]` avec prompt diégétique `[E / Clic D] Saisir −` et aperçu live `1 − 1 = 0!` -> onde d'annihilation dorée, éveil de l'Orrery et poussière d'étoiles guidant vers l'Ouest.
  - **Narration minimaliste :** murmures poétiques à l'entrée des 7 Domaines, aux 5 Autels et à la libération de chaque Axiome, apparitions non-bloquantes du **Rival `e` (*L'Ombre d'Euler*)**, esprits symboliques libérés (`x ∫ i w φ ∞`) orbitant autour de l'Origine, **Carnet Onglet `IV. CHRONIQUE`** et **Épilogue en 3 Battements** (*« Chaque équation a trouvé sa paix... »* → `X = 0` → *« L'Atlas respire à nouveau. »*).
- **Contrôles & Ergonomie sans friction (100 % AZERTY / QWERTY / Manette) :**
  - **Axiome Contextuel (`smart_axiom`) sur `R` / `Clic Molette` / Manette `RB` :** déclenche automatiquement le bon pouvoir débloqué selon le contexte (`j → −j`, `×i`, `Vecteur v`, `Plan k`, alignement `w`), avec Dock compact anti-spoil et pilules diégétiques flottantes.
  - **Saisie / Lancer d'opérateur hybride :** *tap rapide* (`E` / `Clic D` / `LT`) pour porter librement puis *Clic Gauche* / 2ᵉ tap pour lancer, OU *maintien `> 0.18 s`* en ralenti tactique `0.22×` + assistance de visée `±20°` (`210 px`) et aperçu de formule live ; `Échap` / `Shift` annule en douceur.
  - **Manette 4D `w` complète :** `D-Pad ↑/↓` (PC : `Molette` / `1` & `2`, conflits AZERTY `A`/`T` supprimés, reset debug déplacé sur `Shift + R`).
- **13 correctifs QA live (`AUDIT_V3_PASS`) :** préservation de sauvegarde au mouvement sur l'Écran Titre, garde `k_plane` sur les Boss mono-plan (`PLAN k ≠ 0`), double miroir Est abaissé à `y = -165` avec vraie réflexion optique 45°, mêlée + `[−]` sur anneau + rappel sûr du Compas Harmonique, parade de l'onde répulsive de L'Asymptote, garde de proximité `gate_west` (`<= 1100 px`), progression active Fibonacci SW (zéro auto-résolution passive), pierres d'accès Topologie NE, zéro chevauchement HUD, zéro double-éveil Autel en Mode Libre.
- **Audio Studio 48 kHz `.ogg` (55 pistes hors-ligne, `0 %` CPU synthèse) :** 50 pistes `v2.0` + 5 nouveaux SFX *Animation vs. Math* (`annihilation_zero`, `impact_frame`, `formula_snap`, `chapter_chime`, `rival_appear`, crêtes `<= -1.8 dB`, zéro saturation).

## Lancement rapide
```bash
/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn
```

### Audits & Benchmarks CLI
```bash
# Audits fonctionnels complets v3.0 (AUDIT_V3_PASS, AUDIT_V2_PASS, AUDIT_ANIMATIONS_PASS, AUDIT_ALL_PASS)
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd

# Benchmarks réels 15 s (DISPLAY=:0, sans VSync)
DISPLAY=:0 /home/aurel/.local/bin/godot --always-on-top --disable-vsync --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn -- --bench-explore
DISPLAY=:0 /home/aurel/.local/bin/godot --always-on-top --disable-vsync --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn -- --bench-boss
```

## Contrôles (AZERTY / QWERTY / Manette)
| Action | Clavier / Souris | Manette |
| :--- | :--- | :--- |
| **Déplacement** | `Q / D` (`A / D`) ou `← / →` | Stick G / D-Pad `← / →` |
| **Haut / Bas / Visée** | `Z / S` (`W / S`) / `↑ / ↓` / Souris | Stick G |
| **Saut / Double-Saut `^`** | `Espace` | `A` (Croix) |
| **Descendre (segments / Origine Sud)** | `S + Espace` (ou bascule Plan `k`) | `Bas + A` |
| **Esquive (i-frames) / Annuler visée** | `Shift` / `L` | `B` (Rond) |
| **Frappe / Combo 3 / Parade / Pogo / Lancer** | `Clic Gauche` / `J` (`S + Clic G` en l'air = Pogo) | `X` (Carré) |
| **Saisir & Viser Opérateur `[ ]`** | `Clic Droit` / `E` (tap = porter, maintien = ralenti `0.22×`) | `LT` / `L2` |
| **Axiome Contextuel (`smart_axiom`)** | `R` / `Clic Molette` | `RB` / `R1` |
| **Inverser `j` (`j → −j`)** *(Autel Ouest)* | `G` (ou `R` sous plafond) | `Y` (Triangle) |
| **Vecteur Projection `v`** *(Autel Nord)* | `F` (maintenir → relâcher) | `RT` / `R2` |
| **Rotation Complexe `×i` (`90°`)** *(Autel Est)* | `X` (ou `R` près d'un miroir) | `L3` |
| **Glissement Plan `k ∈ {−1, 0, +1}`** *(Autel Sud)* | `C` (`B` sens inverse) | `RB` (contextuel) |
| **Curseur 4D `w ∈ [−1, +1]`** *(Autel Sud Cœur)* | `Molette` / `1` & `2` (ou `R` près d'une coupe) | `D-Pad ↑ / ↓` |
| **Soin par Résonance** *(canalisé `0.45 s`)* | `H` (jauge pleine) | `R3` |
| **Zoom Caméra (`1.00×` / `1.45×` / `0.44×`)** | `V` | `LB` / `L1` |
| **Carnet, Carte, Théorèmes & Chronique** | `Tab` / `M` | `Select` |
| **Plein Écran** | `F11` (ou menu Pause) | — |
| **Pause & Mode Libre** | `Échap` | `Start` |
| **Aide / Perf / Ralenti `0.25×` / Reset Debug** | `F1` / `F3` / `F4` / `Shift + R` | — |

## Architecture (`res://game/`)
- **`core/`** : `GameState` (`user://projet_x_save.json`, v3 rétro-compatible v1/v2 + Chronique), `MathField` continu 7 composantes (`[0.06, 1.00]`), `AtlasGeometry` (axes élastiques, segments, miroirs 45° exacts, courbes Frenet, anneaux polaires, matrices, tranches 4D, marches Fibonacci actives, portails Möbius, segments stochastiques), `MathEcosystem`, `AtlasRenderer` (hiérarchie 3 niveaux : sculptures Blender `Sprite2D` + formules parallaxes, géométrie lumineuse & encoches `w` / tethers, VFX optiques & popups d'équations zéro-alloc), `GameCamera` (impacts d'annihilation & micro-hitstop zoom).
- **`player/`** : `GameHero` (`AstrolabeHeroRig.tscn` design `364ca84` préservé, aim-assist `±20°`, saisie hybride, `trigger_smart_axiom`), `LocalFrameController` (tether magnétique + trajectoire + fantôme Astrolabe), `MathOperatorPiece`.
- **`entities/`** : 30 anomalies *AvM* (7 archétypes expressifs, corps obsidienne + yeux + glyphes + `math_callout`) + 6 Boss de Domaines + *L'Hyper-Souverain* (`hits_all_k_planes`).
- **`assets/optical/`** : 14 PNG optiques Blender Cycles 4K/2K mipmappés (`render_blender_optical_assets.py`).
- **`world/`** : `AtlasWorldBuilder` (`atlas_world_manifest.json` v3), `PowerAltarNode`, `AnchorBeacon`, `AxiomGate`, `TheoremShard`, `MathPuzzleNode`.
- **`audio/`** : `GameAudio` (55 `.ogg` 48 kHz générés hors-ligne par `tools/generate_fullgame_audio.py`, spatialisation ennemis & 5 SFX v3).
- **`ui/`** : `TitleOverlay`, `HudOverlay` (zéro chevauchement, Murmure Narratif cinématique, Dock Pouvoirs anti-spoil), `PauseAndCarnet` (4 onglets dont `IV. CHRONIQUE` + Contrôles 100 % synchronisés), `EndingSequence` (Orrery Blender + 6 filaments + 3 battements poétiques).

## Validation & Benchmarks `v3.0.0` (Intel Iris Xe, `DISPLAY=:0`)
- **Audits automatisés (`run_fullgame_audit.gd`) :** **`AUDIT_V3_PASS`**, **`AUDIT_V2_PASS`**, **`AUDIT_ANIMATIONS_PASS`**, **`AUDIT_ALL_PASS`** (`polar_clear = 130.0 px`, `susp_clear = 200.0 px`, `blender = 14/14`, `55/55` `.ogg`, `0` erreur, `0` warning, `0` fuite `ObjectDB`, `Labo_Slice02.tscn` intact).
- **Profilage Moteur 3 602 frames (Tour complet 7 domaines, 7 Boss AvM, 14 assets Blender, Carnet & Fin) :** **CPU `1.57 ms/frame`** + **GPU `0.55 ms/frame`** = **`2.12 ms/frame` combiné (`~471 FPS` plafond moteur)**, `0` erreur.
- **Benchmarks live 15 s (`DISPLAY=:0`, batterie en décharge `EPP=power` @ `684 MHz` CPU / `300 MHz` GPU) :** Boss VSync OFF **`254.66 FPS`** (`avg 3.93 ms`, `P99 11.07 ms`), Explore VSync OFF **`203.24–224.65 FPS`** (`avg 4.45–4.92 ms`), VSync ON **`59.97–60.00 FPS`** (`avg 16.67 ms`, `0` erreur ; témoin intact `Labo_Slice02` mesuré à `323.61 FPS` sous la même bride batterie).
- **Livrables vérifiés ([captures-v3/](./captures-v3/)) :** 5 planches/captures `1280×720` (`01_title_and_act0_origin_v3.png`, `02_avm_mobs_and_interactions_v3.png`, `03_blender_domains_v3.png`, `04_avm_bosses_and_story_v3.png`, `05_grand_dezoom_atlas_v3.png`) + `projet_x_v3_showcase.mp4` (`60.03 s @ 60 FPS`, H.264 BT.709 + AAC stéréo 48 kHz, `mean = -17.1 dB`, `peak = -1.8 dB`, zéro saturation).
