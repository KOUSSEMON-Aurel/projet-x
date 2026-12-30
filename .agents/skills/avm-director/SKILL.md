---
name: avm-director
description: Use when directing, writing, auditing, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Pure-Python + PyCairo Studio (`avm_cairo_studio/`).
---

# AvM Director — Moteur Vectoriel, Physique & Algébrique `avm_cairo_studio` v3 (Texte → DSL Python → `PyCairo` → MP4 24 FPS)

Ce studio produit des scènes courtes (`8 s – 2 min`) et des épisodes longs (`5 – 10 min`) façon *Animation vs. Math* en **plan-séquence continu sans coupe** (zéro JSON de coordonnées brutes, zéro ralentissement `0.45×`, zéro patinage au sol, zéro flip IK, zéro arme flottante), en **100 % Python local** (`PyCairo` ~`330–390 FPS` + `fontTools` + `SciPy` + `FFmpeg`, zéro dépendance X11/Godot pour le rendu vidéo, et export JSON 24 FPS `v3` prêt pour `Projet X` via `export_godot.py`).

## Lois physiques & algébriques v3 (non négociables)
1. **Prise réelle & ordre de profondeur 2.5D :**
   - La garde `+` est tenue **strictement sur sa tige inférieure** (`[-26..+14]` autour du centre de `+`, `HAND_R_HANDLE_OFF = 8.0`, `HAND_L_HANDLE_OFF = 20.0`), soudée aux mains via `welded_hilt` / `welded_offhand_hilt` (`max_grip_hand_error_px == 0.0`).
   - Ordre de rendu 2.5D strict dans `cairo_renderer.py` : `jambe arrière → arme main secondaire → bras arrière → colonne/tête/jambe avant → arme principale / Arc 2 × 2 → bras avant` (avec liseré de séparation sombre `COL_SEP` qui referme visiblement la main avant **par-dessus** le manche).
   - Exclusion analytique tête-arme (`solve_hero_from_weapon`) garantissant `head_weapon_collisions == 0`.
2. **Préhension vivante, masse & rotation complète de `e^(iπ)` (`euler_actor.py`) :**
   - La queue de `e` s'enroule physiquement **par-dessus** le manche de son arme (lame `'1'`, massue lourde `'4'` à manche soudé, ou lance `-`) avec `COL_SEP`.
   - Rotation du corps entier `body_rot` autour du centre de gravité `(0, -34 - leg_lift)` (escrime horizontale, plongeon parabolique, tonneau `180°` sur impact) + répulsion radiale du dôme `iπ` (`<= 14 px`).
   - Métamorphoses numériques `'4' → '3' → '2' → '1'` (`86 px`) sur la queue-ressort, couplées à une physique d'impulsion newtonienne 2D (projection aérienne sur `lunge_45_rebound`, mise au tapis `4:1` sur le dos en gardant `+` nu, blocage en charge au-dessus de la tête `overhead_load_block`).
3. **Conservation algébrique stricte (`e^(iπ) = −1`) :**
   - Chaque choc `(+1) + (−1) = 0` **consomme réellement les deux `1`** : le héros se retrouve désarmé avec son `+` nu (qu'il réarme en attrapant un `'1'` via `add_pickup_one_onto_plus`), et `e^(iπ)` décrémente son stock (`4 → 3 → 2 → 1 → 0`).
   - Escalade finale authentique (`add_parallel_dual_plus1_to_bow_2x2_shot`) : double `+1` parallèle → fusion `+2` → rotation `+ → ×` → **Arc recurve `2 × 2`** (sans fil artificiel : les deux `'2'` en miroir horizontal et `'×'` s'étirent élastiquement vers l'arrière) → tir de la flèche horizontale `'4'` avec suivi du bras arrière en T.

## Architecture (`avm_cairo_studio/`)
- `glyph_bezier.py` : extraction exacte des contours Bézier cubiques (`NotoSans-Regular.ttf` / `NotoSansMath-Regular.ttf` via `fontTools`), exposants propres `e^(iπ) + 1 = 0`, déformations FFD par sommet.
- `euler_actor.py` (`BezierEulerActor`) : acteur `e^(iπ)` typographique (`BASE_H = 74`, `STROKE_W = 8.8 px`), boucle de préhension enroulée sur le manche, `blade_kind` (`"1" | "4" | "minus_tail"`), `body_rot` complet, formes `'4'/'3'/'2'`, et couronne `iπ` sur ressort du 2nd ordre.
- `motion_db.py` : proportions agiles *AvM* (`HEAD_R = 24.5`, `STROKE_W = 9.8`, `STANDING_HIP_H = 68`, `GUARD_HIP_H = 58`, `CROUCH_HIP_H = 44`), banque **Root-Motion 1:1** (`data/root_motion_clips.json`), `solve_two_bone_soft` à continuité de coude et `plan_foot_locked_locomotion` (`0.00 px` de glissement).
- `kinematics_physics.py` : solveur *Weapon-First* à prise soudée (`welded_hilt`, `welded_offhand_hilt`, `SwordState.held`), exclusion analytique tête Astrolabe, archétypes newtoniens (`lunge_45_rebound`, `overhead_load_block`, `low_rearm_slash`, `aerial_clash`, `parry_slide`, `rising_uppercut`, `duck_spin_counter`) à conservation algébrique (`post_clash_hero_kind`, `post_clash_euler_blade`, `post_clash_euler_tail`) et `hermite_c1_stitch`.
- `cairo_renderer.py` : rendu vectoriel pur `1280×720` (`FORMAT_ARGB32`, sol neutre dithéré `#000000 → RGB(33,33,33)`), layering 2.5D en 2 passes, armes `+` / `+1` / `+2` / `offhand_sword`, `Bow2x2State` (`_draw_bow_2x2`), smears en croissant (`<= 53°`), grands glyphes `0`/`1`, Cercle Unité clippé analytique, encodage `FFmpeg` H.264 BT.709.
- `audio_sync.py` : mixage sample-accurate des `.ogg` 48 kHz (`godot-projet-x/game/audio/assets/`, lecture seule) + normalisation 2 passes `-16 LUFS`.
- `choreographer.py` (`SceneChoreographer`) : DSL directeur (`add_guard_beat`, `add_duel_exchange`, `add_pickup_one_onto_plus`, `add_euler_pump_4_and_heavy_smash_knockdown`, `add_parallel_dual_plus1_to_bow_2x2_shot`, `add_euler_tail_hop_retreat`, `conservation_log`, `bow_track`).
- `audit_fluidity.py` : **audit quantitatif bloquant v3 à 10 barrières** (`algebraic_conservation_errors == 0`, `head_weapon_collisions == 0`, `max_grip_hand_error_px <= 2.5`, `clip_speed ∈ [0.92, 1.15]`, `max_stance_foot_slip_px <= 0.5`, `max_core_jump_px <= 44.0`, `max_mid_joint_jump_px <= 54.0`, `ik_knee_inversions == 0`, `max_clash_blade_gap_px <= 8.0`, `euler_body_rot_range_rad >= 0.80`, `0` NaN, `0` inversion).
- `export_godot.py` : export timeline 24 FPS `avm_cairo_baked_timeline_v3` (`bow_2x2`, `euler.body_rot`, `euler.blade_kind`, `sword.kind`, `offhand_sword`, `euler.tail_glyph`, `zero_glyphs`) vers JSON léger pour intégration future dans `Projet X`.

## Workflow obligatoire pour tout nouvel épisode
1. Écrire le script directeur dans `avm_cairo_studio/scenes/<nom>.py` en combinant `SceneChoreographer`, `plan_foot_locked_locomotion`, `play_root_motion_clip` (`1.0×` natif), `add_duel_exchange`, `add_pickup_one_onto_plus`, `add_euler_pump_4_and_heavy_smash_knockdown` et `add_parallel_dual_plus1_to_bow_2x2_shot` en **un seul plan-séquence continu**.
2. Lancer en module : `python3 -m avm_cairo_studio.scenes.<nom>`.
   Vérifier `audit["ok"] == true` (`errors: []`), `audio["ok"] == true` (`-16 ± 1.2 LUFS`) et `ffprobe` (`24/1`, `1280×720`).
3. **Inspecter obligatoirement chaque vidéo rendue** via **un seul appel `read_file` vidéo par tour (`<= 50 frames`, `MediaResolution="high"` sur les passages clés)** afin que toutes les images reviennent dans `part_0` sans omission : vérifier la prise 2.5D sur la tige basse de `+`, l'absence de collision arme/tête, la conservation `+1 − 1 = 0 → "+"`, la boucle de préhension et `body_rot` de `e^(iπ)`, ainsi que l'orientation de l'Arc `2 × 2` et la décoche en T.

## Garde-fous stricts
- Ne jamais modifier `godot-projet-x/game/`, `godot-projet-x/labo/`, `godot-projet-x/cinema_avm/`, `godot-projet-x/studio_avm/` ni `godot-projet-x/project.godot`.
- Tous les rendus `.mp4` / `.wav` / `.json` exportés restent dans `captures-cairo-avm/` (git-ignoré) ; supprimer les `__pycache__` avant chaque commit.
