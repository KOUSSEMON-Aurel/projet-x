---
name: avm-director
description: Use when directing, writing, auditing, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Pure-Python + PyCairo Studio (`avm_cairo_studio/`).
---

# AvM Director — Moteur Vectoriel, Physique & Combat Boss `avm_cairo_studio` v3.1 (Texte → DSL Python → `PyCairo` → MP4 24 FPS)

Ce studio produit des scènes courtes (`8 s – 2 min`) et des épisodes longs (`5 – 10 min`) façon *Animation vs. Math* en **plan-séquence continu sans coupe** (zéro JSON de coordonnées brutes, zéro ralentissement `0.45×`, zéro patinage au sol, zéro flip IK, zéro arme flottante), en **100 % Python local** (`PyCairo` ~`160–390 FPS` + `fontTools` + `SciPy` + `FFmpeg`, zéro dépendance X11/Godot pour le rendu vidéo, et export JSON 24 FPS `v3` prêt pour `Projet X` via `export_godot.py`).

## Lois physiques, algébriques & de combat v3.1 (non négociables)
1. **Prise réelle & ordre de profondeur 2.5D :**
   - La garde `+` est tenue **strictement sur sa tige inférieure** (`[-26..+14]` autour du centre de `+`, `HAND_R_HANDLE_OFF = 8.0`, `HAND_L_HANDLE_OFF = 20.0`), soudée aux mains via `welded_hilt` / `welded_offhand_hilt` (`max_grip_hand_error_px == 0.0`). Les équipements Boss (`= f(∞)`, bouclier `[`, dôme parapluie `i`) suivent la même loi via `HeroGearState.compute_hand_targets()` (`hero_gear_grip_error_px == 0.0`).
   - Ordre de rendu 2.5D strict dans `cairo_renderer.py` : `Boss/Rayons → jambe arrière → arme secondaire → bras arrière → corps/tête → arme principale / Arc 2 × 2 / HeroGear → bras avant` (avec `COL_SEP` qui referme la main **par-dessus** le manche ou le piston `∞`).
   - Exclusion analytique tête-arme (`head_weapon_collisions == 0`).
2. **Préhension vivante, masse & conservation algébrique stricte (`e^(iπ) = −1`) :**
   - Queue de `e^(iπ)` enroulée par-dessus le manche de son arme (`'1'` ou massue `'4'`), `body_rot` complet, formes `'4' → '3' → '2' → '1'`.
   - Chaque choc `(+1) + (−1) = 0` consomme réellement les deux `1` (`+1 → "+"` nu réarmable via `add_pickup_one_onto_plus`), et l'escalade finale déroule `double +1 → +2 → × → Arc recurve 2 × 2 → flèche horizontale '4'`.
3. **Les 5 lois de combat Boss Alan Becker (`titan_boss_actor.py`) :**
   - **Prise à la base & allonge monumentale :** la hallebarde `∫_0^∞` (`1 930 px` : `STAFF_BACK_LEN = 210`, `STAFF_FWD_LEN = 1 720`) est saisie près de sa base `0` (`staff_grip_off_L = 55`, `staff_grip_off_R = 225`, `titan_staff_grip_error_px == 0.0`) pour projeter un **mur-grille de Riemann clippé multi-couches de `1 720 px`** du ciel jusqu'au sol.
   - **Loi balistique anti-mollesse (`coil → 2f u^3.4 whip → hard hitstop`) :** jamais de `smoothstep` sur les coups ! Armement tendu (`8–14 frames`) → fouetté accéléré pur `u ** 3.4` / `u ** 3.6` en `2–3 frames` (`titan_peak_tip_speed_px_f >= 500.0 px/f`) → arrêt net en hitstop (`2–3 frames`) à l'impact.
   - **Causalité physique exacte (`0 px` d'écart) :** chaque impact Boss (réflexion miroir analytique d'un rayon continu `f(∞)`, fauchage au sol traversant le héros, avalanche de nombres au sol + estoc dans `[`, mur-grille cathédrale sur le dôme `i`) vérifie `titan_impact_gap_max_px <= 32.0`.
   - **Échelle grand-angle David vs Goliath (`cam_zoom = 0.31`) :** conserver le rapport `~9:1` entre le Titan (`~1 120 px`) et le Héros (`~112 px`) en arène de combat large.
   - **Silhouette extérieure des bras + engagement du corps :** bras IK 2-os en arche extérieure autour de la couronne `Σ` (zéro texte emmêlé devant `e^(iπ)`), textes toujours à l'endroit (`_readable_rot`), et flexion dynamique en S des 5 étages `/ 2` (`titan_spine_shear_range_px >= 90.0`).

## Architecture (`avm_cairo_studio/`)
- `glyph_bezier.py` : extraction Bézier cubique (`NotoSans` / `NotoSansMath` via `fontTools`), exposants `e^(iπ) + 1 = 0`, FFD par sommet.
- `euler_actor.py` (`BezierEulerActor`) : acteur `e^(iπ)` typographique, boucle de préhension enroulée, `blade_kind` (`"1" | "4" | "minus_tail"`), `body_rot`, formes `'4'/'3'/'2'`, couronne `iπ`.
- `titan_boss_actor.py` (`TitanBossActor`, `TitanBossState`, `HeroGearState`) : Titan d'Euler articulé (fractions germes `( + )/2 + ( − )/2i`, 5 étages `/ 2` en cisaillement S, torse Taylor, couronne `Σ` + `e^(iπ)` pilote, 2 bras IK de formules à pinces `Σ`, hallebarde `∫_0^∞` de `1 930 px` + mur-grille de Riemann clippé 8 tranches, stries diagonales d'onde, rayons & avalanches de nombres) + équipements Héros (`= f(∞)`, `[`, dôme parapluie `i`).
- `motion_db.py`, `kinematics_physics.py`, `choreographer.py` : proportions agiles *AvM* (`HEAD_R = 24.5`), Root-Motion 1:1, solveur *Weapon-First*, DSL directeur.
- `cairo_renderer.py` : rendu vectoriel pur `1280×720` (`FORMAT_ARGB32`, sol neutre dithéré plein cadre, layering 2.5D en 2 passes, encodage `FFmpeg` H.264 BT.709).
- `audio_sync.py` : mixage sample-accurate des `.ogg` 48 kHz (`godot-projet-x/game/audio/assets/`, lecture seule) + normalisation 2 passes `-16 LUFS`.
- `audit_fluidity.py` : **audit quantitatif bloquant à 17 barrières** (10 barrières Duel/v3 + 7 barrières Boss/Combat/Gear incluant `titan_peak_tip_speed_px_f >= 500`, `titan_impact_gap_max_px <= 32`, `titan_staff_grip_error_px <= 6`, `hero_gear_grip_error_px <= 2.5`, `titan_spine_shear_range_px >= 90`).
- `export_godot.py` : export timeline 24 FPS `avm_cairo_baked_timeline_v3` (`hero`, `sword`, `bow_2x2`, `euler`, `titan_boss`, `hero_gear`).
- `scenes/` : `spike_duel_8s.py` (`8 s`), `pilot_euler_continuous_30s.py` (`30 s`), `boss_formation_24s.py` (`24 s`, reproduction `09:45.0`–`10:09.0` + comparatif `boss_vs_original_24s.mp4`).

## Workflow obligatoire pour tout nouvel épisode
1. Écrire le script directeur dans `avm_cairo_studio/scenes/<nom>.py` en un seul plan-séquence continu.
2. Lancer en module : `python3 -m avm_cairo_studio.scenes.<nom>`. Vérifier `audit["ok"] == true` (`errors: []`), `audio["ok"] == true` (`-16 ± 1.2 LUFS`) et `ffprobe` (`24/1`, `1280×720`).
3. **Inspecter obligatoirement chaque vidéo rendue** via **un seul appel `read_file` vidéo par tour (`<= 50 frames`, `MediaResolution="high"` sur les passages clés)** pour visualiser toutes les frames en `part_0` sans omission.

## Garde-fous stricts
- Ne jamais modifier `godot-projet-x/game/`, `godot-projet-x/labo/`, `godot-projet-x/cinema_avm/`, `godot-projet-x/studio_avm/` ni `godot-projet-x/project.godot`.
- Tous les rendus `.mp4` / `.wav` / `.json` exportés restent dans `captures-cairo-avm/` (git-ignoré) ; supprimer les `__pycache__` avant chaque commit.
