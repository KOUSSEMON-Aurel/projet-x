---
name: avm-director
description: Use when directing, writing, auditing, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Pure-Python + PyCairo Studio (`avm_cairo_studio/`).
---

# AvM Director — Moteur Vectoriel & Physique `avm_cairo_studio` v2 (Texte → DSL Python → `PyCairo` → MP4 24 FPS)

Ce studio produit des scènes courtes (`8 s – 2 min`) et des épisodes longs (`5 – 10 min`) façon *Animation vs. Math* en **plan-séquence continu sans coupe** (zéro JSON de coordonnées brutes, zéro ralentissement `0.45×`, zéro patinage au sol, zéro flip IK), en **100 % Python local** (`PyCairo` ~`300+ FPS` + `fontTools` + `SciPy` + `FFmpeg`, zéro dépendance X11/Godot pour le rendu vidéo, et export JSON 24 FPS `v2` prêt pour `Projet X` via `export_godot.py`).

## Architecture (`avm_cairo_studio/`)
- `glyph_bezier.py` : extraction exacte des contours Bézier cubiques (`NotoSans-Regular.ttf` / `NotoSansMath-Regular.ttf` via `fontTools`), exposants propres `e^(iπ) + 1 = 0`, déformations FFD par sommet.
- `euler_actor.py` (`BezierEulerActor`) : acteur `e^(iπ)` en spline cubique typographique (`BASE_H = 74`, `STROKE_W = 8.8 px`, terminaisons plates `LINE_CAP_BUTT`, squash borné `[0.82, 1.24]`), lame chiffre `'1'` pure à crochet ouvert `50°` (zéro garde transversale `"te"`), métamorphose vivante de la queue en grands chiffres-ressorts `'3'` / `'2'` (`86 px`) soudés par tige verticale, et exposant `iπ` sur ressort du 2nd ordre raide borné (`<= 11 px`, exclusion du dôme).
- `motion_db.py` : proportions agiles *AvM* (`HEAD_R = 24.5`, `STROKE_W = 9.8`, `STANDING_HIP_H = 68`, `GUARD_HIP_H = 58`, `CROUCH_HIP_H = 44`), banque **Root-Motion 1:1** (`data/root_motion_clips.json`) extraite des tracks pinnés `calm` et `duel` réparé par PCHIP (`tracks_raw["combat"]` banni), `solve_two_bone_soft` à continuité temporelle de coude (`prev_mid`) et garde anti-inversion genou, plus `plan_foot_locked_locomotion(x_start, x_end, gy, mode="walk"|"sprint")` à appuis verrouillés monde (`0.00 px` de glissement).
- `kinematics_physics.py` : loi d'espacement Alan Becker par ancres partagées `P_start -> P_coil -> P_clash -> P_end` (zéro discontinuité entre phases), garde martiale large en `A` (jambe arrière tendue `94–99 %`, genou avant fléchi), arc extérieur naturel de la garde devant l'épaule, pôles de coude alignés sur la gravité (zéro flip IK), solveur *Weapon-First* garantissant l'intersection géométrique exacte des lames (`0.00 px` d'écart) et `hermite_c1_stitch`.
- `cairo_renderer.py` : rendu vectoriel pur `1280×720` (`FORMAT_ARGB32`, sol neutre dithéré `#000000 → RGB(33,33,33)` identique à `test1/ref_frames/`), membres en double cubique Cardinale tendue (`tau = 0.21`), armes mathématiques typographiques (`+1` garde `+` à bouts plats + interstice `4.5 px` + lame `'1'` à crochet `50°`, double `+1` via `offhand_sword`, et grande lame `+2` avec vrai glyphe `NotoSans` `'2'`), smears en croissant effilé (`<= 53°`), grands glyphes translucides `0` / `1` derrière les chocs, bouffées de choc + `RadialGradient` lisse + Cercle Unité clippé analytique, pipé en direct vers `FFmpeg` H.264 BT.709.
- `audio_sync.py` : mixage sample-accurate des `.ogg` 48 kHz (`godot-projet-x/game/audio/assets/`, lecture seule) + normalisation 2 passes `-16 LUFS`.
- `choreographer.py` (`SceneChoreographer`) : DSL directeur haut niveau (`add_guard_beat`, `add_duel_exchange`, `add_euler_tail_hop_retreat`, `add_euler_number_morph_hop` `'3' -> '1' + '2'`, `add_dual_catch_and_plus2_cleave` capture double `+1` → fusion `+2` → coup lourd flashant `1`, caméra ressort continue, génération automatique des `0`/`1` d'annulation, VFX et audio).
- `audit_fluidity.py` : audit quantitatif bloquant v2 (`clip_speed ∈ [0.92, 1.15]`, `max_stance_foot_slip_px <= 0.5`, `max_core_jump_px <= 38.0`, `max_mid_joint_jump_px <= 54.0`, `ik_knee_inversions == 0`, `peak_speed >= 48 px/f`, `snap_contrast >= 3.2`, `clash_blade_gap <= 5.0`, `clash_hip_dist >= 200`, `euler_aspect_ratio_variation >= 0.35`, `max_crown_detach_px <= 62.0`, `0` NaN, `0` inversion).
- `export_godot.py` : export de la timeline 24 FPS `avm_cairo_baked_timeline_v2` (`sword.kind`, `offhand_sword`, `euler.tail_glyph`, `zero_glyphs`) vers JSON léger pour intégration future dans `Projet X`.

## Workflow obligatoire pour tout nouvel épisode
1. Écrire le script directeur dans `avm_cairo_studio/scenes/<nom>.py` en combinant `SceneChoreographer`, `plan_foot_locked_locomotion`, `play_root_motion_clip` (toujours `1.0×` natif !), `add_duel_exchange`, `add_euler_number_morph_hop` et `add_dual_catch_and_plus2_cleave` en **un seul plan-séquence continu**.
2. Lancer le script : `python3 avm_cairo_studio/scenes/<nom>.py`.
   Vérifier `audit["ok"] == true`, `audio["ok"] == true` (`-16 ± 1.2 LUFS`) et `ffprobe` (`24/1`, `1280×720`).
3. **Inspecter obligatoirement la vidéo en mouvement** (`read_file` avec `VideoOptions` à `4–6 FPS`, `MediaResolution="high"` sur les extraits courts), jamais seulement des images fixes : vérifier la typographie `+1`/`+2`/`e^(iπ)`, les transformations algébriques (`0`/`1`, `3→2`, fusion `+2`), la fluidité sans saut de coude/genou et l'absence de temps morts.

## Garde-fous stricts
- Ne jamais modifier `godot-projet-x/game/`, `godot-projet-x/labo/`, `godot-projet-x/cinema_avm/`, `godot-projet-x/studio_avm/` ni `godot-projet-x/project.godot`.
- Tous les rendus `.mp4` / `.wav` / `.json` exportés restent dans `captures-cairo-avm/` (git-ignoré).
