# Projet X v2.0 : L'Atlas Vivant (`v2.0.0`)

Jeu d'action-exploration 2D en **monde ouvert continu sans murs** (*Metroidvania mathématique* esprit *Animation vs. Math × Celeste × Hollow Knight × Dead Cells*), dans un **Vide Mathématique pur `#030408`**, construit avec **Godot 4.7.2-stable** (`gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720`).

- **Branche active :** `v2-atlas-expanded` (scène principale `res://game/MainGame.tscn`, tag `v2.0.0`)
- **Scène témoin préservée :** `res://labo/Labo_Slice02.tscn` (intacte, accessible depuis le menu Pause)
- **Captures & vidéo showcase `60 s @ 60 FPS` :** [captures-v2/](./captures-v2/)

## Nouveautés `v2.0.0` — « L'Atlas Vivant »
- **Monde ouvert étendu (`~12 200 × 4 200 px`, 7 domaines continus) :** `MathField` étendu à 7 composantes continues (`[0.06, 1.00]`) reliant **Origine**, **Algèbre** (Ouest), **Analyse** (Nord), **Trigonométrie & Polaire** (Est), **3D (`k`) / Matrices / 4D (`w`)** (Sud), ainsi que 2 nouveaux domaines majeurs : **Suites & Fractales** (Sud-Ouest : marches musicales Fibonacci `1-1-2-3-5`, Spirale d'Or) et **Topologie, Asymptotes & Chaos** (Nord-Est : portails couplés de Möbius conservant l'élan, segments stochastiques figés par l'observation).
- **Progression Metroidvania, 10 Balises & 12 Fragments de Théorème :** départ nu à l'Origine `(0, 0)` avec uniquement `[ − ]` à droite ; **5 Autels d'Éveil** (`j → −j`, `Vecteur v`, `×i`, `Plan k`, `Curseur 4D w`) + *Mode Libre* optionnel en Pause ; **10 Balises-Sanctuaires** avec voyage rapide cliquable dans le Carnet (`Tab`) ; **6 Puzzles Actifs & Barrières d'Axiome** (incluant double miroir optique `×i` Est, cascade Fibonacci Sud-Ouest, portail Möbius & verrouillage stochastique Nord-Est, tranches 4D Sud `<= 880 px`) ; **12 Fragments de Théorème** avec paliers `3 / 6 / 9 / 12` (`+1 PV max`, résonance `+35 %` & portée `+50 px`, Double-Projection Vectorielle, `+1 PV max` & Aura d'Harmonie).
- **Animations Studio & Game Feel (`AstrolabeHeroRig`, design `364ca84` préservé) :** 13 clips Mocap 2D CMU, demi-membres géométriques nets à tirets variés (zéro courbe « nouille »), **combo 3 coups distincts** (tranche horizontale, revers ascendant, anticipation `0.035 s` + estoc lance dorée `64 px`), esquive aérodynamique profilée, **Pogo aérien `v`** avec rebond + recharge vectorielle, **Soin canalisé `0.45 s`** interruptible, marche/saut inversé au plafond `j → −j`, poses dédiées (`×i`, `k`, Autel, Rappel Asymptotique), micro-vie en `Idle`, suivi du regard et `DeathShardsPool` géométrique.
- **Décor Vivant dans le Vide Pur `#030408` :** zéro mur opaque, zéro temple/boîte, zéro barre de vie UI flottante. `MathEcosystem` (48 créatures géométriques passives réactives au vent du héros, 36 lignes de courant, 36 poussières d'étoiles parallaxes), **7 landmarks monumentaux animés** en parallaxe `0.14×` et halos additifs batchés (`<= 6` quads).
- **Bestiaire (30 anomalies, 7 archétypes) & 6 Boss + Finale :** 7 archétypes diégétiques avec recul élastique et contres mathématiques (*Cercle-Faucheur*, *Vecteur-Lancier*, *Prisme-Miroir*, *Maillon-Suite*, *Sentinelle-Tesseract*, *Écho-Fractal*, *Attracteur de Chaos*), **6 Boss de Domaines** (*L'Équation Souveraine*, *L'Intégrale*, *Le Compas Harmonique*, *Le Colosse-Tesseract*, *La Récurrence Σ*, et le gardien optionnel *L'Asymptote*) + **L'Hyper-Souverain** et séquence de fin `X = 0` (variante 100 % Or & Turquoise).
- **Audio Studio 48 kHz `.ogg` (50 pistes hors-ligne, `0 %` CPU synthèse) :** réverbération stéréo Schroeder/Freeverb sans clic de boucle, 7 nappes harmoniques d'exploration (`< 780 Hz`, zéro percussion, `-14.0 dB` RMS), cordes/taiko graves en Boss (Phase 1 & 2), 40 SFX multi-variations (`jump`/`dodge`/`parry`), pas différenciés par surface (`axis`/`curve`/`polar`/`4d`), gamme dorienne réactive et spatialisation ennemis (`<= 240 px` 0 dB → muet `> 760 px`, cooldown `140 ms`).
- **Carnet v2 (`Tab`) :** police mathématique complète `STIXTwoMath-Regular` (`0` glyphe manquant), carte vectorielle 7 domaines avec médaillon `5+1` Sceaux et 10 balises cliquables, onglet `II. Lois & Pouvoirs` et onglet `III. Théorèmes (X/12)`.

## Lancement rapide
```bash
/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn
```

### Audits & Benchmarks CLI
```bash
# Audits fonctionnels complets v2.0 (AUDIT_V2_PASS, AUDIT_ANIMATIONS_PASS, AUDIT_ALL_PASS)
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd

# Benchmarks réels 15 s (DISPLAY=:0, sans VSync)
DISPLAY=:0 /home/aurel/.local/bin/godot --always-on-top --disable-vsync --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn -- --bench-explore
DISPLAY=:0 /home/aurel/.local/bin/godot --always-on-top --disable-vsync --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn -- --bench-boss
```

## Contrôles (AZERTY / QWERTY / Manette)
| Action | Clavier / Souris | Manette |
| :--- | :--- | :--- |
| **Déplacement** | `Q / D` (`A / D`) ou `← / →` | Stick G / D-Pad |
| **Haut / Bas / Visée** | `Z / S` (`W / S`) / `↑ / ↓` / Souris | Stick G |
| **Saut / Double-Saut `^`** | `Espace` | `A` (Croix) |
| **Descendre (segments / Origine Sud)** | `S + Espace` (ou bascule Plan `k`) | `Bas + A` |
| **Esquive (i-frames)** | `Shift` | `B` (Rond) |
| **Frappe / Combo 3 / Parade / Pogo** | `Clic Gauche` / `J` (`S + Clic G` en l'air = Pogo) | `X` (Carré) |
| **Saisir & Viser Opérateur `[ ]`** | `Clic Droit` / `E` (maintenir → relâcher) | `LT` / `L2` |
| **Inverser `j` (`j → −j`)** *(Autel Ouest)* | `G` (ou `Clic G` en tenant `[ − ]`) | `Y` (Triangle) |
| **Vecteur Projection `v`** *(Autel Nord)* | `F` (maintenir → relâcher) | `RT` / `R2` |
| **Rotation Complexe `×i` (`90°`)** *(Autel Est)* | `X` | `L3` |
| **Glissement Plan `k ∈ {−1, 0, +1}`** *(Autel Sud)* | `C` (`B` sens inverse) | `RB` / `R1` |
| **Curseur 4D `w ∈ [−1, +1]`** *(Autel Sud Cœur)* | `Molette` / `1` & `2` / `A` & `T` | — |
| **Soin par Résonance** *(canalisé `0.45 s`)* | `H` (jauge pleine) | `R3` |
| **Zoom Caméra (`1.00×` / `1.45×` / `0.44×`)** | `V` / `Clic Molette` | `LB` / `L1` |
| **Carnet, Carte 7 Domaines & Théorèmes** | `Tab` / `M` | `Select` |
| **Plein Écran** | `F11` (ou menu Pause) | — |
| **Pause & Mode Libre** | `Échap` | `Start` |
| **Aide / Perf / Ralenti `0.25×` / Reset** | `F1` / `F3` / `F4` / `R` | — |

## Architecture (`res://game/`)
- **`core/`** : `GameState` (`user://projet_x_save.json`, v2 rétro-compatible v1), `MathField` continu 7 composantes (`[0.06, 1.00]`), `AtlasGeometry` (axes élastiques, segments, courbes Frenet, anneaux polaires, matrices, tranches 4D, marches fractales, portails Möbius, segments stochastiques), `MathEcosystem`, `AtlasRenderer` batché (`Slice02VectorBatch` + `ImmediateMesh` + culling + échelonnement 8 phases), `GameCamera` (look-ahead directionnel, zoom logarithmique, micro-impacts).
- **`player/`** : `GameHero` (`AstrolabeHeroRig.tscn` design `364ca84` enrichi additivement), `LocalFrameController` (fantôme Astrolabe zéro-alloc + Frenet + repères), `MathOperatorPiece`.
- **`entities/`** : 30 anomalies (7 archétypes diégétiques sans barre de vie UI) + 6 Boss de Domaines (*L'Équation Souveraine*, *L'Intégrale*, *Le Compas Harmonique*, *Le Colosse-Tesseract*, *La Récurrence Σ*, *L'Asymptote*) + *L'Hyper-Souverain*.
- **`world/`** : `AtlasWorldBuilder` (`atlas_world_manifest.json` v2), `PowerAltarNode`, `AnchorBeacon`, `AxiomGate`, `TheoremShard`, `MathPuzzleNode`.
- **`audio/`** : `GameAudio` (crossfade 7 domaines + Duel + Boss P1/P2 + pool 24 SFX multi-variations, 50 `.ogg` 48 kHz générés hors-ligne par `tools/generate_fullgame_audio.py`).
- **`ui/`** : `TitleOverlay`, `HudOverlay` (anti-spoil, prismes PV, anneau Résonance, ligne Boss 2 px), `PauseAndCarnet` (carte 7 domaines + voyage rapide 10 balises + onglet Théorèmes `12/12`), `EndingSequence`.

## Validation & Benchmarks `v2.0.0` (Intel Iris Xe, `DISPLAY=:0`, batterie `powersave`)
- **Audits automatisés (`run_fullgame_audit.gd`) :** `AUDIT_V2_PASS`, `AUDIT_ANIMATIONS_PASS`, `AUDIT_ALL_PASS` (`polar_clear = 130.0 px >= 60`, `susp_clear = 200.0 px >= 200`, `0` erreur, `0` warning, `0` fuite `ObjectDB`, `Labo_Slice02.tscn` intact).
- **Bench Exploration (15 s, VSync OFF) :** **`377.59 FPS`** (`avg = 2.65 ms`, `P99 = 7.77 ms <= 8.0`, `max_spike = 12.30 ms <= 16.6`, `0` erreur/fuite).
- **Bench Boss (15 s, VSync OFF) :** **`428.28 FPS`** (`avg = 2.33 ms`, `P99 = 7.12 ms <= 8.0`, `max_spike = 12.75 ms <= 16.6`, `0` erreur/fuite).
- **Bench Exploration (15 s, VSync ON) :** **`59.99 FPS`** (`avg = 16.67 ms`, `P99 = 18.66 ms <= 19.5`, `max_spike = 19.40 ms <= 22.0`, `0` erreur/fuite).
- **Livrables vérifiés ([captures-v2/](./captures-v2/)) :** 5 planches/captures `1280×720` (`01_title_and_living_origin.png`, `02_animations_v2_sheet.png`, `03_new_domains_fractal_and_topo.png`, `04_six_bosses_and_carnet_v2.png`, `05_grand_dezoom_atlas_v2.png`) + `projet_x_v2_showcase.mp4` (`60.03 s @ 60 FPS`, H.264 + AAC stéréo 48 kHz, `mean = -17.7 dB`, `peak = -1.5 dB`, zéro saturation).
