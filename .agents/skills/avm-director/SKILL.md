---
name: avm-director
description: Use when directing, writing, auditing, rendering, or visually reviewing Text-to-Animation films and episodes in the AvM Pure-Python + PyCairo Studio (`avm_cairo_studio/`).
---

# AvM Director — Moteur Vectoriel & Physique `avm_cairo_studio` (Texte → DSL Python → `PyCairo` → MP4 24 FPS)

Ce studio produit des scènes courtes (`8 s – 2 min`) et des épisodes longs (`5 – 10 min`) façon *Animation vs. Math* en **plan-séquence continu sans coupe** (zéro JSON de coordonnées brutes, zéro ralentissement `0.45×`, zéro patinage au sol), en **100 % Python local** (`PyCairo` > `300 FPS` + `fontTools` + `SciPy` + `FFmpeg`, zéro dépendance X11/Godot pour le rendu vidéo, et export JSON 24 FPS prêt pour `Projet X` via `export_godot.py`).

## Architecture (`avm_cairo_studio/`)
- `glyph_bezier.py` : extraction exacte des contours Bézier cubiques (`NotoSans-Regular.ttf` / `NotoSansMath-Regular.ttf` via `fontTools`), exposants propres `e^(iπ) + 1 = 0`, déformations FFD par sommet.
- `euler_actor.py` (`BezierEulerActor`) : acteur `e^(iπ)` en spline cubique articulée (`stroke_w = 11 px`) dont la queue basse se déplie en jambe-ressort (`w_leg`), s'étire pour tenir et fouetter sa lame blanche (`w_arm`), se comprime en fronde (`squash_x` jusqu'à `1.56×`), coiffé d'un `iπ` vectoriel sur ressort du 2nd ordre.
- `motion_db.py` : banque **Root-Motion 1:1** (`data/root_motion_clips.json`) extraite des tracks pinnés `calm` et `duel` réparé par PCHIP (`tracks_raw["combat"]` banni) + `plan_foot_locked_locomotion(x_start, x_end, gy, mode="walk"|"sprint")` à appuis verrouillés monde (`0.00 px` de glissement).
- `kinematics_physics.py` : loi d'espacement Alan Becker (Coil & Hold `4–5f` → Snap explosif `2f` → Hitstop `2f` avec micro-tremblement → Recul ressort / glissade de parade sous friction quadratique), solveur *Weapon-First* garantissant l'intersection géométrique exacte des lames (`0.00 px` d'écart) et `hermite_c1_stitch` pour les transitions continues.
- `cairo_renderer.py` : rendu vectoriel pur `1280×720` (`FORMAT_ARGB32`, sol neutre dithéré `#000000 → RGB(33,33,33)` identique à `test1/ref_frames/`, éventails courbes de lame sur 1–2 frames hors hitstop, bouffée de choc + `RadialGradient` lisse + étincelles fines, Cercle Unité clippé analytique) pipé en direct vers `FFmpeg` H.264 BT.709.
- `audio_sync.py` : mixage sample-accurate des `.ogg` 48 kHz (`godot-projet-x/game/audio/assets/`, lecture seule) + normalisation 2 passes `-16 LUFS`.
- `choreographer.py` (`SceneChoreographer`) : DSL directeur haut niveau (`add_guard_beat`, `add_duel_exchange`, `add_euler_tail_hop_retreat`, caméra ressort continue, gestion automatique VFX/audio).
- `audit_fluidity.py` : audit quantitatif bloquant (`clip_speed ∈ [0.92, 1.15]`, `max_stance_foot_slip_px <= 1.0`, `peak_speed >= 48 px/f`, `snap_contrast >= 3.2`, `clash_blade_gap <= 5.0`, `clash_hip_dist >= 220`, `euler_aspect_ratio_variation >= 0.35`, `0` NaN, `0` inversion).
- `export_godot.py` : export de la timeline 24 FPS résolue vers JSON léger pour intégration future dans `Projet X`.

## Workflow obligatoire pour tout nouvel épisode
1. Écrire le script directeur dans `avm_cairo_studio/scenes/<nom>.py` en combinant `SceneChoreographer`, `plan_foot_locked_locomotion`, `play_root_motion_clip` (toujours `1.0×` natif !) et `add_duel_exchange` (`overhead_cleave`, `rising_uppercut`, `parry_slide`, `duck_spin_counter`, `rapid_thrust`, `aerial_clash`) en **un seul plan-séquence continu**.
2. Lancer le script : `python3 avm_cairo_studio/scenes/<nom>.py`.
   Vérifier `audit["ok"] == true`, `audio["ok"] == true` (`-16 ± 1.2 LUFS`) et `ffprobe` (`24/1`, `1280×720`).
3. **Inspecter obligatoirement la vidéo en mouvement** (`read_file` avec `VideoOptions` à `4–8 FPS`), jamais seulement des images fixes : vérifier l'absence de temps morts, la nervosité des chocs, le contact des lames et la vie de `e^(iπ)`.

## Garde-fous stricts
- Ne jamais modifier `godot-projet-x/game/`, `godot-projet-x/labo/`, `godot-projet-x/cinema_avm/`, `godot-projet-x/studio_avm/` ni `godot-projet-x/project.godot`.
- Tous les rendus `.mp4` / `.wav` / `.json` exportés restent dans `captures-cairo-avm/` (git-ignoré).
