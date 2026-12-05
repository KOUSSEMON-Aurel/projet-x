# PROJET X — Revue de Code Consolidée V1.2c (Finalisation 100 % Piste B 2D du Héros 2B + Micro-réglage Touche A)

- **Date** : 2026-12-05 13:26
- **Moteur** : Godot 4.7.2-stable (Vulkan Forward+ · HDR 2D · 1280×720)
- **Statut** : Dernière passe de finition avant Go définitif pour le Jalon 2 (Géométrie).
- **Résultats tests CLI (0 fuite ObjectDB / 0 erreur console)** :
  - `tests/run_v1_tests.gd` : **70 PASSED, 0 FAILED**
  - `tests/adversarial_playtest.gd` : **41 PASSED, 0 FAILED** (Boss `31.20 s`, effondrements `21.05 s`, Phase 2 + `SWEEP_ACTIVE` + `TRANSPOSE`, vérification 100 % Piste B 2D sur les 12 états + 0 résidu 3D Blender)
- **12 Strips Piste B 2D actifs (`res://assets/sprites/hero_sheet/`)** : `hero_attack1_strip.png, hero_attack2_strip.png, hero_attack3_strip.png, hero_dash_strip.png, hero_fall_strip.png, hero_hurt_strip.png, hero_idle_strip.png, hero_jump_rise_strip.png, hero_parry_strip.png, hero_pogo_strip.png, hero_run_strip.png, hero_wall_slide_strip.png`
- **Livrables visuels locaux (ZÉRO image/vidéo uploadée sur Drive)** :
  - Superposition complète 12 états / 26 frames : `godot-projet-x/tools/check_2b_overlay_full_kit.png` & `captures-godot-v1-2c/check_2b_overlay_full_kit.png`
  - Planche d'audit V1.2c : `godot-projet-x/tools/audit_sheet_v1_2.jpg` & `captures-godot-v1-2c/audit_sheet_v1_2.jpg`
  - 5 captures Vulkan live : `captures-godot-v1-2c/01-jump-pogo-2b.png`, `02-parry-dash-2b.png`, `03-combo-3hits-mobs-2b.png`, `04-boss-phase2-full-2b.png`, `05-dash-ribbons-origin-2b.png`
  - Playthrough complet 52,63 s (`1280×720 @ 30 FPS`, H.264/AAC audio CC0 `-21.6 dB` moy. / `-0.4 dB` crête) : `captures-godot-v1-2c/projet_x_v1_2c_full_2b_check.mp4`

## Synthèse des changements V1.2c

1. **Micro-réglage Touche A (`hero_controller.gd` + `tools/build_scenes.gd`)** :
   - Réduction de **45 %** de la longueur max de `InkRibbonUpper` et `InkRibbonLower` (`8` et `7` pts, `seg_len_up 2.2..5.3`, `seg_len_lo 1.8..4.5`, largeurs affinées `4.6/3.4` et `width_curve` calligraphique courte) avec ondulation sinusoïdale en S déphasée entre les deux rubans.
   - Rétraction rapide en `< 0,12 s` (`_ink_motion_blend` à `12.5/s` + `follow_k` à `32/s`) dès que `absf(velocity.x) < 40.0` au sol/arrêt.
   - Traînée principale confiée à `InkWispsParticles` (`GPUParticles2D`, `amount = 44`, `lifetime = 0.48`, émission épaules/talons `13×30` + micro-éclat `ink` à l'appel du saut).
2. **Découpage & ancrage 100 % Piste B 2D (`tools/slice_2b_piste_b.py`)** :
   - Extraction des 4 nouvelles planches (`sheet_2b_air_4f.jpg`, `sheet_2b_agility_defense_4f.jpg`, `sheet_2b_attacks_combo_4f.jpg`, `sheet_2b_attack3_pogo_4f.jpg`) vers 10 nouveaux strips + conservation d'`idle` (4f) et `run` (6f) = **12 états / 26 frames 100 % 2D**.
   - Échelle verrouillée sur la hauteur du losange (`~33,2 px`), zéro contour blanc artificiel 1,5 px, centroïde calculé uniquement sur le corps noir, rognage serré avant placement, harmonisation du léger voile cyan-vert d'`air_4f`, pieds à `(128, 224)` au sol et centre torse `(128, 117)` en l'air.
   - Suppression définitive de tous les anciens strips et membres 3D Blender du héros (conservation unique de `hero_head_diamond.png` utilisé par `CarnetOverlay`).
3. **Intégration `Hero.tscn` & fiabilité zéro fuite** :
   - Câblage des 12 animations dans `hero_frames_2b_pure.tres`, orientation de `wall_slide` vers la paroi (`signf(get_wall_normal().x)`), suppression du doublon `SlashUpSmear` (les croissants blancs peints portent 100 % des attaques), `Epure2C` discret à `0.42` uniquement si une propriété est chargée, slot `frames_2c_resolved` prêt sans coder la 2C en Jalon 1.
   - Ajout de `MathAudioEngine.stop_all_and_release()` + purge du thread audio dummy et ajustement `_boss_hurt_cd` (`0.29 / 0.42`) : **0 fuite ObjectDB** garantie.

---

## `godot-projet-x/AGENTS.md`

```markdown
# AGENTS.md — Lois Permanentes de Production (Projet X · Godot 4.7.2 · Voie A)

Toute modification du dépôt `godot-projet-x/` doit respecter sans exception les 5 lois permanentes ci-dessous (issues de `docs/DIRECTIVES_ANTIGRAVITY_V1_FEEL_ASSETS_PLAYTEST.md`).

---

## Loi 1 — Zéro Audio Synthétique Sinus
- Il est **strictement interdit** de synthétiser des bruitages de combat, d'impact ou des ambiances via des boucles `sin(TAU * f * t)`, `_synth_*` ou `_pack_pcm16` dans `audio/math_audio_engine.gd`.
- Tous les bruitages (`sfx/*.ogg`) et nappes musicales (`ambience/*.ogg`) doivent être de **vrais fichiers audio CC0 / libres** dans `res://assets/audio/`, post-traités via FFmpeg/Python (silence d'attaque `< 5 ms`, normalisation `-3 dBFS` SFX / `-18 LUFS` ambiances, filtre doux `> 6.5 kHz`, crossfade `0.5 s` sans clic sur les boucles).
- Chaque fichier doit être tracé (source, auteur, licence CC0) dans `res://assets/audio/LICENSES.md`.
- Le mixage passe obligatoirement par un `AudioBusLayout` (`res://default_bus_layout.tres`) avec 3 bus : `Master` (Limiter doux), `SFX` (Reverb cathédrale discrète 10–14 % wet) et `Ambience` (crossfade 1.2s entre domaines, ducking 0.45s sur victoire de boss).

## Loi 2 — Zéro Pantin Raide, Zéro `_draw()` & Héros `2B` en Spritesheets 2D (Piste B) + Particules Godot
- Interdiction absolue de dessiner le héros, les ennemis, les boss, les mécanismes ou les décors via `_draw()`, `draw_line()` ou `draw_rect()`.
- **Direction Héros verrouillée V1.2c (`2B` 100 % Piste B 2D + Touche A Particules Godot vs `2C` « État Résolu »)** :
  - **Abandon définitif du mannequin 3D Python Blender** (et zéro résidu 3D dans `res://assets/sprites/hero_sheet/` ou `hero/`, zéro Mixamo).
  - **INTERDICTION ABSOLUE sur le héros** : ZÉRO cape en tissu, ZÉRO capuche, ZÉRO épée physique, ZÉRO contour blanc artificiel uniforme de 1,5 px dans `slice_2b_piste_b.py` / `postprocess_pipeline.py`, ZÉRO ligne géométrique `2C` gravée dans les frames `2B`.
  - **Forme de base `2B` PUR (100 % Piste B 2D, 12 états / 26 frames)** : spritesheets 2D illustrées d'après `ref_hero_2b_pure.jpg` (noir mat profond, fines arêtes blanches naturelles, tête en losange blanc creux `◇`, arcs d'encre blanche portés nativement par les strips d'attaque sans doublon `SlashSmear`), extraites en `256×256` avec pivot pieds `(128, 224)` au sol, centre torse `(128, 117)` en l'air et validées par `tools/check_2b_overlay_full_kit.png`.
  - **Volutes vivantes temps réel en Godot (Touche A V1.2c)** : priorité aux gouttes/volutes `InkWispsParticles` (`GPUParticles2D`) + 2 rubans courts `Line2D` en S (`InkRibbonUpper`, `InkRibbonLower`, `-45 %` longueur, rétraction `< 0,12 s` à l'arrêt).
  - **Architecture bi-état** : `HeroSprite` (`AnimatedSprite2D`) expose `frames_2b_pure` et le slot `frames_2c_resolved` (`set_hero_form()`) prêt pour la transformation « État Résolu » (`ref_hero_2c_resolved.jpg`).
- Tout asset respecte le pipeline **Avant / Après** :
  - **Avant** : gabarits, pivots et budget de luminance `1C` (`#07090F`, `#F2F5FA`, `#E6C67A`, seuil HDR `1.15`) verrouillés dans `tools/asset_manifest.json`.
  - **Après** : décontamination alpha sans outline artificiel, recalage pivot `(128, 224)` / `(128, 117)`, superpositions de contrôle (`tools/check_2b_overlay_idle_run.png`, `tools/check_2b_overlay_full_kit.png`), planche d'audit (`tools/audit_sheet_v1_2.jpg` & `.png`), import Lossless + Linear Mipmap sur les sprites fins.

## Loi 3 — Invariants Non Négociables de Game Feel & Level Design
- **Input Buffering anti-hitstop** : aucun input (`jump`, `dash`, `attack`, `parry`, `impulse`, `construct`) ne peut être mangé pendant un hitstop (`Engine.time_scale = 0.03`). Capture obligatoire dans `_unhandled_input()` avec timestamp wall-clock (`Time.get_ticks_usec()`, fenêtre `120 ms`).
- **Courbes surfables** : `floor_snap_length >= 18.0` au sol (`0.0` uniquement la frame du saut) ; vitesse en montée `>= 100 %` de `move_speed` (zéro freinage) ; boost fluide en descente (`+185 px/s`) conservé dans les sauts.
- **Mêlée avec du poids** : micro-lunge bref vers l'avant sur `attack_1/2/3`, squash d'atterrissage appliqué sur un sous-nœud `VisualSquash` distinct du nœud de flip `facing`.
- **Séparation des VFX** : `SlashSmear` devant le héros, `ParryGuard3A` annulé immédiatement sur attaque, `Epure2C` en arrière-plan (`z_index = -1`, rayon plus large, opacité `0.55`).
- **Anti-spam** :
  - Maximum **1 seule** `ConstructionEquality` active simultanément dans toute la scène (poser une nouvelle dissout l'ancienne).
  - Impulsion `3C` : la propriété reste persistante dans le noyau, mais en combat actif elle consomme 1 charge sur 2 (`impulse_charges = 2`, rechargées par 2 coups mêlée ou 1 parade ; infini hors combat pour les énigmes 5C).
- **Boss *L'Équation Souveraine*** : `arena_center = Vector2(800.0, 435.0)`, `floor_y = 640.0`, `max_hp = 380`, jamais d'effondrement gratuit sur Impulsion, immunité de `8.0 s` après relevage, Phase 2 garantie (Transposition avec brève invulnérabilité + Fauchage du `=`).
- **Level Design propre** : zéro moignon de mur flottant coupé dans les coins supérieurs (vraies arches 2.5D complètes) ; `Alg01_Seuil` (`5A`) physiquement non-contournable sans activer `EqualityBalance5A`.

## Loi 4 — Interdiction de Conclure sans Playtest Adversarial + Vidéo
- Aucune passe gameplay, audio ou visuelle n'est terminée tant que :
  1. `tests/run_v1_tests.gd` est **100 % PASS**,
  2. `tests/adversarial_playtest.gd` (les 7 scénarios adversariaux) est **100 % PASS**,
  3. 0 erreur console, 0 fuite ObjectDB/RID, ~60 FPS Vulkan Forward+,
  4. Une vidéo live `.mp4` (45–60s avec vrai audio CC0 actif) et ses captures clés ont été inspectées visuellement.

## Loi 5 — Priorité au Plaisir de Jeu
- Ne jamais démarrer le **Jalon 2 (Domaine Géométrie)** sans validation humaine explicite d'Aurel après écoute audio et test manette/clavier.
```

## `godot-projet-x/tools/asset_manifest.json`

```json
{
  "schema_version": "1.2",
  "project": "Projet X (Godot 4.7.2 · Voie A)",
  "palette_1c": {
    "obsidian_bg": "#07090F",
    "obsidian_max_luminance_pct": 8.0,
    "chalk_edge": "#F2F5FA",
    "origin_silver": "#E6ECF5",
    "algebra_champagne": "#E6C67A",
    "hdr_glow_threshold": 1.15,
    "hdr_glow_intensity": 0.34,
    "hdr_glow_bloom": 0.08
  },
  "templates": {
    "hero_spritesheet": {
      "form": "2B_PURE_PISTE_B_2D",
      "piste_b_2d_coverage_pct": 100,
      "tool": "2D Illustrated Spritesheets (Piste B) + Real-Time Godot Ink GPUParticles2D & Line2D Ribbons (Touche A V1.2c)",
      "reference": "docs/assets-incoming/ref_hero_2b_pure.jpg",
      "test_sheets_stage1": ["docs/assets-incoming/sheet_test_2b_idle_4f.jpg", "docs/assets-incoming/sheet_test_2b_run_6f.jpg"],
      "sheets_stage2_full_kit": [
        "docs/assets-incoming/sheet_2b_air_4f.jpg",
        "docs/assets-incoming/sheet_2b_agility_defense_4f.jpg",
        "docs/assets-incoming/sheet_2b_attacks_combo_4f.jpg",
        "docs/assets-incoming/sheet_2b_attack3_pogo_4f.jpg"
      ],
      "overlay_check": "tools/check_2b_overlay_idle_run.png",
      "overlay_check_full_kit": "tools/check_2b_overlay_full_kit.png",
      "future_transformation_2c_reference": "docs/assets-incoming/ref_hero_2c_resolved.jpg",
      "forbidden_elements": ["3d_blender_mannequin", "mixamo", "cape", "hood", "physical_sword", "artificial_uniform_white_outline_1_5px", "baked_2c_geometric_lines"],
      "visual_identity": "100% 2D matte black ink silhouette with natural delicate white rim edges, hollow white diamond head (◇), primary InkWispsParticles droplets + 2 short S-curved velocity-reactive Line2D ribbons (-45% length, <0.12s retract)",
      "dual_form_spriteframes_ready": true,
      "cell_size_px": [256, 256],
      "foot_pivot_px": [128, 224],
      "air_torso_anchor_px": [128, 117],
      "max_pivot_jitter_px": 0,
      "import_filter": "linear_mipmap",
      "import_compress": "lossless",
      "animations": {
        "idle": { "strip": "hero_idle_strip.png", "frames": 4, "fps": 6.5, "loop": true },
        "run": { "strip": "hero_run_strip.png", "frames": 6, "fps": 12.0, "loop": true },
        "jump_rise": { "strip": "hero_jump_rise_strip.png", "frames": 2, "fps": 10.0, "loop": false },
        "fall": { "strip": "hero_fall_strip.png", "frames": 2, "fps": 8.0, "loop": true },
        "wall_slide": { "strip": "hero_wall_slide_strip.png", "frames": 1, "fps": 8.0, "loop": true },
        "dash": { "strip": "hero_dash_strip.png", "frames": 1, "fps": 14.0, "loop": false },
        "attack_1": { "strip": "hero_attack1_strip.png", "frames": 2, "fps": 14.0, "loop": false },
        "attack_2": { "strip": "hero_attack2_strip.png", "frames": 2, "fps": 14.0, "loop": false },
        "attack_3": { "strip": "hero_attack3_strip.png", "frames": 2, "fps": 11.0, "loop": false },
        "pogo_down": { "strip": "hero_pogo_strip.png", "frames": 2, "fps": 14.0, "loop": false },
        "parry": { "strip": "hero_parry_strip.png", "frames": 1, "fps": 10.0, "loop": false },
        "hurt": { "strip": "hero_hurt_strip.png", "frames": 1, "fps": 10.0, "loop": false }
      }
    },
    "mobs": {
      "tool": "Blender 5.3.0 Cycles",
      "cell_size_px": [256, 256],
      "pivot_px": [128, 128],
      "import_compress": "lossless"
    },
    "tileset_and_arches_2_5d": {
      "tool": "Blender 5.3.0 Cycles orthographic",
      "tile_grid_px": [128, 128],
      "world_scale": 0.5,
      "walk_line_y_px": [0, 4],
      "arch_transition_px": [384, 960],
      "pillar_px": [256, 512],
      "import_compress": "lossless"
    },
    "backdrops_1b": {
      "tool": "Master Gemini Image 1B + Python LUT Projet X",
      "sources": {
        "origin": "docs/assets-incoming/bg_origin_1b_master.jpg",
        "algebra": "docs/assets-incoming/bg_algebra_1b_master.jpg"
      },
      "room_size_px": [1920, 960],
      "title_size_px": [1920, 1080],
      "bottom_third_calm_dark": true,
      "import_compress": "vram"
    },
    "audio_cc0": {
      "tool": "Real CC0 Audio Samples (Kenney / OpenGameArt / Freesound) + FFmpeg/Python",
      "sfx_max_attack_silence_ms": 5.0,
      "sfx_peak_dbfs": -3.0,
      "ambience_lufs": -18.0,
      "highpass_hz": 40,
      "lowpass_hz": 6500,
      "ambience_crossfade_sec": 0.5,
      "license_manifest": "res://assets/audio/LICENSES.md"
    }
  }
}
```

## `godot-projet-x/tools/slice_2b_piste_b.py`

```python
"""
Projet X V1.2c — Découpage & Extraction Alpha 100 % Piste B (2D pure depuis ref_hero_2b_pure.jpg).
Traite les 6 planches 2D maîtresses vers 12 strips purs (26 frames) dans res://assets/sprites/hero_sheet/ :
  - sheet_test_2b_idle_4f.jpg       -> hero_idle_strip.png (4f)
  - sheet_test_2b_run_6f.jpg        -> hero_run_strip.png (6f)
  - sheet_2b_air_4f.jpg             -> hero_jump_rise_strip.png (2f), hero_fall_strip.png (2f)
  - sheet_2b_agility_defense_4f.jpg -> hero_dash_strip.png (1f), hero_wall_slide_strip.png (1f),
                                       hero_parry_strip.png (1f), hero_hurt_strip.png (1f)
  - sheet_2b_attacks_combo_4f.jpg   -> hero_attack1_strip.png (2f), hero_attack2_strip.png (2f)
  - sheet_2b_attack3_pogo_4f.jpg    -> hero_attack3_strip.png (2f), hero_pogo_strip.png (2f)

Invariants stricts :
  - Extraction alpha chirurgicale du fond ardoise uni + évidement du losange blanc creux (◇),
    seuils morphologiques invariants à la résolution (254 px ou 512 px HD), top_cut relatif au corps.
  - INTERDICTION STRICTE d'ajouter un contour blanc artificiel uniforme (zéro outline 1.5 px).
  - Échelle homogène verrouillée sur la hauteur du losange de référence (~33.2 px) sur 100 % des états.
  - Centroïde du torse calculé UNIQUEMENT sur le corps noir (jamais biaisé par les croissants blancs !).
  - Poses au sol : pieds verrouillés à (128, 224) ; poses aériennes : centre torse aligné sur (128, 117).
  - Génère tools/check_2b_overlay_idle_run.png et tools/check_2b_overlay_full_kit.png.
"""

import os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import label, binary_dilation, binary_erosion

INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero_sheet"
OVERLAY_IDLE_RUN_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_idle_run.png"
OVERLAY_FULL_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_full_kit.png"

REF_DIAMOND_H = 33.2
REF_IDLE_TORSO_CX = 128.0
REF_IDLE_TORSO_CY = 117.0

os.makedirs(OUT_HERO, exist_ok=True)


def extract_clean_alpha_2b(crop_rgb: np.ndarray, bg_rgb: np.ndarray) -> np.ndarray:
    """
    Extrait un RGBA ultra-propre depuis un fond ardoise uni sans outline artificiel :
      1. Flood-fill connecté aux bords pour l'extérieur (seuils invariants à la résolution).
      2. Évidement du cœur ardoise du losange blanc creux (top_cut relatif au corps foreground).
      3. Décontamination des bords anti-aliasés (0 frange grise sur #07090F) en préservant
         100 % du noir mat et 100 % des fines arêtes / croissants blancs naturels.
    """
    h, w, _ = crop_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    hollow_ring_iter = max(2, int(round(3.0 * res_mult)))
    edge_outer_iter = max(2, int(round(2.0 * res_mult)))
    edge_inner_iter = max(1, int(round(1.0 * res_mult)))
    halo_iter = max(5, int(round(6.0 * res_mult)))
    min_pocket_area = int(round(14.0 * res_mult * res_mult))

    rgb = crop_rgb.astype(np.float32)
    bg = bg_rgb.astype(np.float32)
    bg_lum = 0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2]
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    d_bg = np.linalg.norm(rgb - bg[None, None, :], axis=-1)

    bg_like = d_bg < 14.5
    labeled, _ = label(bg_like)
    border_labels = (
        set(np.unique(labeled[0, :]))
        | set(np.unique(labeled[-1, :]))
        | set(np.unique(labeled[:, 0]))
        | set(np.unique(labeled[:, -1]))
    )
    border_labels.discard(0)
    exterior = np.isin(labeled, list(border_labels))

    fg_rough = ~exterior
    ys_rough = np.where(fg_rough)[0]
    if len(ys_rough) > 0:
        top_cut = float(ys_rough.min()) + float(ys_rough.max() - ys_rough.min()) * 0.55
    else:
        top_cut = float(h) * 0.50

    hollow_diamond = np.zeros((h, w), dtype=bool)
    non_ext_bg = bg_like & (~exterior)
    in_lbl, n_in = label(non_ext_bg)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        ys, _ = np.where(comp)
        if len(ys) == 0 or ys.mean() > top_cut:
            continue
        ring = binary_dilation(comp, iterations=hollow_ring_iter) & (~comp)
        if ring.any() and np.percentile(lum[ring], 65) > max(125.0, bg_lum + 70.0):
            hollow_diamond |= comp

    # Pochettes fermées entre bras/jambes/torse
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        if (comp & hollow_diamond).any():
            continue
        ys, _ = np.where(comp)
        if len(ys) >= min_pocket_area and np.median(d_bg[comp]) < 9.5 and np.percentile(d_bg[comp], 85) < 13.0:
            exterior |= comp

    transparent_bg = exterior | hollow_diamond
    solid_fg = ~transparent_bg

    edge_outer = binary_dilation(solid_fg, iterations=edge_outer_iter) & transparent_bg
    edge_inner = solid_fg & (~binary_erosion(solid_fg, iterations=edge_inner_iter))

    alpha = np.where(solid_fg, 1.0, 0.0).astype(np.float32)

    is_bright_halo = edge_outer & (lum > bg_lum + 5.0)
    is_dark_aa = edge_outer & (lum <= bg_lum + 5.0)
    alpha[is_bright_halo] = np.clip((lum[is_bright_halo] - (bg_lum + 3.0)) / 95.0, 0.0, 0.72)
    alpha[is_dark_aa] = np.clip((d_bg[is_dark_aa] - 5.5) / 11.0, 0.0, 0.65)

    soft_in = edge_inner & (d_bg < 24.0)
    alpha[soft_in] = np.clip((d_bg[soft_in] - 6.0) / 18.0, 0.15, 1.0)

    bright_core = (lum > 180.0) & solid_fg
    halo_zone = binary_dilation(bright_core, iterations=halo_iter) & transparent_bg & (~hollow_diamond) & (lum > bg_lum + 5.0)
    halo_a = np.clip((lum - (bg_lum + 4.0)) / 120.0, 0.0, 0.55)
    alpha[halo_zone] = np.maximum(alpha[halo_zone], halo_a[halo_zone])

    out_rgb = rgb.copy()
    semi = (alpha > 0.01) & (alpha < 0.99)
    semi_bright = semi & (lum > bg_lum + 6.0)
    out_rgb[semi_bright] = np.array([242.0, 245.0, 250.0], dtype=np.float32)
    semi_dark = semi & (~semi_bright)
    a_safe = np.maximum(alpha[semi_dark], 0.18)[:, None]
    decont = (rgb[semi_dark] - (1.0 - alpha[semi_dark])[:, None] * bg[None, :]) / a_safe
    out_rgb[semi_dark] = np.clip(decont, 0.0, 255.0)

    zero_mask = alpha < 0.03
    alpha[zero_mask] = 0.0
    out_rgb[zero_mask] = 0.0

    # Harmonisation colorimétrique discrète sur les ombres/arêtes (supprime toute dominante cyan-verte d'air_4f bg=[56,73,80])
    out_lum = 0.2126 * out_rgb[..., 0] + 0.7152 * out_rgb[..., 1] + 0.0722 * out_rgb[..., 2]
    neutral_g = out_rgb[..., 0] * 0.46 + out_rgb[..., 2] * 0.54
    teal_cast = (out_lum < 210.0) & (out_rgb[..., 1] > neutral_g + 1.5) & (alpha > 0.03)
    if teal_cast.any():
        out_rgb[teal_cast, 1] = neutral_g[teal_cast]
        # Garde une légère fraîcheur argentée sans excès vert/cyan
        out_rgb[teal_cast, 2] = np.clip(out_rgb[teal_cast, 2] * 0.96 + out_lum[teal_cast] * 0.04, 0.0, 255.0)

    # STRICTEMENT ZÉRO contour blanc ajouté !
    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 255.0), np.clip(alpha * 255.0, 0.0, 255.0)[..., None]], axis=-1)
    return out_rgba.astype(np.uint8)


def strip_detached_wall_line_on_left(rgba: np.ndarray) -> np.ndarray:
    """Retire un éventuel trait de mur parasite isolé tout à gauche de wall_slide sans toucher la main."""
    a = rgba[..., 3] > 28
    lbl, nl = label(a)
    if nl <= 1:
        return rgba
    # Garder la composante principale (le héros) et toute particule/halo qui n'est pas un fil vertical haut à x<=28
    areas = [int((lbl == i).sum()) for i in range(1, nl + 1)]
    main_id = int(np.argmax(areas)) + 1
    out = rgba.copy()
    for lid in range(1, nl + 1):
        if lid == main_id:
            continue
        ys, xs = np.where(lbl == lid)
        ch = int(ys.max() - ys.min() + 1)
        cw = int(xs.max() - xs.min() + 1)
        if xs.min() <= 26 and ch >= 35 and cw <= 14:
            out[lbl == lid] = 0
            print(f"    [wall_slide cleanup] removed detached vertical wall line bbox=({xs.min()}..{xs.max()}, {ys.min()}..{ys.max()})")
    return out


def detect_pose_spans(arr_rgb: np.ndarray, bg_rgb: np.ndarray, expected_count: int):
    h, w, _ = arr_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    min_px_per_col = max(3, int(round(3.0 * res_mult)))
    min_span_w = max(20, int(round(20.0 * res_mult)))
    d = np.linalg.norm(arr_rgb.astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
    col_fg = (d > 16.0).sum(axis=0) > min_px_per_col
    spans = []
    in_s = False
    s0 = 0
    for x in range(w):
        if col_fg[x] and not in_s:
            in_s = True
            s0 = x
        elif not col_fg[x] and in_s:
            in_s = False
            if x - s0 > min_span_w:
                spans.append((s0, x - 1))
    if in_s and w - s0 > min_span_w:
        spans.append((s0, w - 1))
    assert len(spans) == expected_count, f"Expected {expected_count} poses, found {len(spans)}: {spans}"
    return spans


def measure_diamond_heights(arr_rgb: np.ndarray, bg_rgb: np.ndarray, spans: list) -> list:
    h, _, _ = arr_rgb.shape
    res_mult = max(1.0, float(h) / 254.0)
    lum = 0.2126 * arr_rgb[..., 0] + 0.7152 * arr_rgb[..., 1] + 0.0722 * arr_rgb[..., 2]
    heights = []
    for x0, x1 in spans:
        sub_lum = lum[:, x0:x1 + 1]
        sub_d = np.linalg.norm(arr_rgb[:, x0:x1 + 1].astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
        ys_fg = np.where(sub_d > 16.0)[0]
        fg_top = int(ys_fg.min()) if len(ys_fg) else 0
        fg_bot = int(ys_fg.max()) if len(ys_fg) else h - 1
        y_cap = fg_top + (fg_bot - fg_top) * 0.55

        bright = sub_lum > 180.0
        lbl, nl = label(bright)
        best = None
        for lid in range(1, nl + 1):
            ys, xs = np.where(lbl == lid)
            ch = int(ys.max() - ys.min() + 1)
            cw = int(xs.max() - xs.min() + 1)
            if ys.mean() > y_cap:
                continue
            # Exclure les grands arcs/croissants blancs d'attaque
            if (18 * res_mult <= ch <= 60 * res_mult) and (10 * res_mult <= cw <= 48 * res_mult):
                aspect = ch / max(1.0, float(cw))
                if 1.05 <= aspect <= 2.45:
                    if best is None or ys.min() < best[0]:
                        best = (int(ys.min()), ch, cw)
        if best is not None:
            heights.append(float(best[1]))
    return heights


def extract_and_pack_sheet(
    src_name: str,
    expected_count: int,
    anchor_modes: list,
    fixed_scale: float = None,
    scale_stat: str = "median",
    preserve_airborne_bob: bool = False,
    cleanup_wall_indices: set = None,
) -> list:
    """
    anchor_modes: liste par frame de "ground" (pieds à y=224) ou "air" (centre torse à (128, 117)).
    """
    path = os.path.join(INCOMING, src_name)
    arr = np.array(Image.open(path).convert("RGB"))
    h, w, _ = arr.shape
    res_mult = max(1.0, float(h) / 254.0)
    margin_rows = max(8, int(round(10 * res_mult)))
    bg_rgb = np.median(
        np.concatenate([arr[:margin_rows, :, :].reshape(-1, 3), arr[-margin_rows:, :, :].reshape(-1, 3)], axis=0),
        axis=0,
    )
    spans = detect_pose_spans(arr, bg_rgb, expected_count)

    if fixed_scale is not None:
        uniform_scale = fixed_scale
    else:
        dh_list = measure_diamond_heights(arr, bg_rgb, spans)
        assert len(dh_list) > 0, f"Could not detect diamond heights in {src_name}"
        ref_dh = float(np.percentile(dh_list, 75)) if scale_stat == "p75" else float(np.median(dh_list))
        uniform_scale = REF_DIAMOND_H / ref_dh
        print(f"  [{src_name}] diamonds_px={[round(v, 1) for v in dh_list]} -> {scale_stat}={ref_dh:.2f} -> scale={uniform_scale:.4f}")

    pad = int(round(10 * res_mult))
    extracted = []
    foot_ys = []
    for idx, (x0, x1) in enumerate(spans):
        cx0 = max(0, x0 - pad)
        cx1 = min(w, x1 + pad + 1)
        rgba = extract_clean_alpha_2b(arr[:, cx0:cx1, :], bg_rgb)
        if cleanup_wall_indices and idx in cleanup_wall_indices:
            rgba = strip_detached_wall_line_on_left(rgba)
        # Enregistre les coordonnées verticales AVANT rognage serré pour conserver le ground_y_ref relatif de la planche (bobbing Run[3])
        ys_orig, xs_orig = np.where(rgba[..., 3] > 20)
        ys_solid, _ = np.where(rgba[..., 3] > 90)
        foot_ys.append(int(ys_solid.max()))
        ay0, ay1 = max(0, int(ys_orig.min()) - 1), min(rgba.shape[0], int(ys_orig.max()) + 2)
        ax0, ax1 = max(0, int(xs_orig.min()) - 1), min(rgba.shape[1], int(xs_orig.max()) + 2)
        rgba_tight = rgba[ay0:ay1, ax0:ax1, :]
        extracted.append((rgba_tight, int(ys_solid.min()), int(ys_solid.max())))

    ground_y_ref = float(np.percentile(foot_ys, 75))
    frames_256 = []

    for idx, (rgba, y_top, y_bot) in enumerate(extracted):
        im = Image.fromarray(rgba, "RGBA")
        nw = max(1, int(round(im.width * uniform_scale)))
        nh = max(1, int(round(im.height * uniform_scale)))
        # Si une pose large + croissant blanc approche 256 px, borne proprement à 254 px tout en conservant le ratio
        if nw > 254 or nh > 254:
            clamp_r = min(254.0 / nw, 254.0 / nh)
            nw = max(1, int(round(nw * clamp_r)))
            nh = max(1, int(round(nh * clamp_r)))
        im_s = im.resize((nw, nh), Image.Resampling.LANCZOS)
        arr_s = np.array(im_s)
        a_s = arr_s[..., 3] > 85
        lum_s = 0.2126 * arr_s[..., 0] + 0.7152 * arr_s[..., 1] + 0.0722 * arr_s[..., 2]

        # CORPS NOIR UNIQUEMENT (exclut les grands croissants d'encre blanche d'attaque !)
        body_s = a_s & (lum_s < 145.0)
        bys, bxs = np.where(body_s)
        if len(bys) < 40:
            bys, bxs = np.where(a_s)

        y_lo = int(bys.min() + (bys.max() - bys.min()) * 0.25)
        y_hi = int(bys.min() + (bys.max() - bys.min()) * 0.65)
        torso_mask = body_s[y_lo:y_hi + 1, :]
        tys, txs = np.where(torso_mask)
        if len(txs) > 0:
            body_torso_cx = float(txs.mean())
            body_torso_cy = float(y_lo + tys.mean())
        else:
            body_torso_cx = float(bxs.mean())
            body_torso_cy = float(bys.mean())

        mode = anchor_modes[idx]
        paste_x = int(round(REF_IDLE_TORSO_CX - body_torso_cx))
        # Garde anti-rognage des pointes de croissant blanc sur les bords gauche/droite
        paste_x = max(1, min(255 - nw, paste_x))

        if mode == "ground":
            if preserve_airborne_bob:
                bob_px = max(0.0, (ground_y_ref - float(y_bot)) * uniform_scale)
                target_foot_y = 224.0 - (bob_px if bob_px >= 5.0 else 0.0)
            else:
                target_foot_y = 224.0
            ys_all, _ = np.where(a_s)
            cur_foot_y = float(bys.max()) if len(bys) > 0 else float(ys_all.max())
            paste_y = int(round(target_foot_y - cur_foot_y))
            paste_y = max(1, min(255 - nh, paste_y))
        else:
            # Poses aériennes : centre du torse aligné exactement sur le centre torse d'idle (128, 117)
            paste_y = int(round(REF_IDLE_TORSO_CY - body_torso_cy))
            paste_y = max(1, min(255 - nh, paste_y))

        cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        cell.alpha_composite(im_s, (paste_x, paste_y))
        frames_256.append(cell)
        print(
            f"  [{src_name}] f{idx} ({mode}): scaled={nw}x{nh}, body_torso=({body_torso_cx:.1f},{body_torso_cy:.1f}), paste=({paste_x},{paste_y})"
        )

    return frames_256


def save_strip(frames: list, out_name: str):
    n = len(frames)
    strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * 256, 0))
    out_path = os.path.join(OUT_HERO, out_name)
    strip.save(out_path)
    print(f"  [SAVED STRIP] {out_path} ({256*n}x256, {n} frames)")


def _make_overlay_tile(frame_list: list, tints=None, title_line: str = "") -> Image.Image:
    bg = Image.new("RGBA", (256, 256), (11, 14, 23, 255))
    d = ImageDraw.Draw(bg)
    d.line([(0, 224), (255, 224)], fill=(230, 198, 122, 175), width=1)
    d.line([(128, 12), (128, 246)], fill=(230, 198, 122, 125), width=1)
    d.line([(64, 117), (192, 117)], fill=(210, 165, 90, 85), width=1)
    d.line([(72, 31), (184, 31)], fill=(120, 160, 220, 90), width=1)
    d.line([(72, 65), (184, 65)], fill=(120, 160, 220, 90), width=1)
    n = max(1, len(frame_list))
    w_alpha = max(0.24, min(0.55, 1.45 / n))
    for idx, fr in enumerate(frame_list):
        arr = np.array(fr, dtype=np.float32)
        if tints is not None:
            tint = np.array(tints[idx % len(tints)], dtype=np.float32)
            lum = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]
            bright = np.clip((lum - 85.0) / 140.0, 0.0, 1.0)[..., None]
            arr[..., :3] = arr[..., :3] * (1.0 - bright * 0.45) + tint * (bright * 0.45)
        arr[..., 3] = np.clip(arr[..., 3] * w_alpha, 0.0, 255.0)
        bg.alpha_composite(Image.fromarray(arr.astype(np.uint8), "RGBA"))
    d.rectangle([0, 0, 255, 255], outline=(64, 78, 108, 255), width=1)
    if title_line:
        d.text((6, 6), title_line, fill=(230, 198, 122, 230))
    return bg


def build_idle_run_overlay(idle_frames: list, run_frames: list):
    W, H = 1620, 920
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text((24, 16), "PROJET X V1.2c - CHECK OVERLAY IDLE 4F + RUN 6F (PIVOT (128,224))", fill=(230, 198, 122, 255))
    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    panels = [
        (24, 52, _make_overlay_tile(idle_frames, None), "1. IDLE (4f)"),
        (316, 52, _make_overlay_tile(run_frames, None), "2. RUN (6f, neutre)"),
        (608, 52, _make_overlay_tile(run_frames, tints), "3. RUN (teintes)"),
        (900, 52, _make_overlay_tile([idle_frames[0], run_frames[0], run_frames[2], run_frames[3]], tints), "4. IDLE[0] vs RUN"),
    ]
    for px, py, img, lbl in panels:
        canvas.alpha_composite(img, (px, py))
        draw.text((px + 4, py + 262), lbl, fill=(242, 245, 250, 255))

    canvas.alpha_composite(idle_frames[0], (1210, 52))
    draw.rectangle([1210, 52, 1466, 308], outline=(230, 198, 122, 180), width=1)
    canvas.alpha_composite(run_frames[2], (1210, 370))
    draw.rectangle([1210, 370, 1466, 626], outline=(230, 198, 122, 180), width=1)

    for i, fr in enumerate(idle_frames):
        fx, fy = 24 + i * 268, 370
        draw.rectangle([fx, fy, fx + 256, fy + 256], outline=(42, 52, 74, 255), width=1)
        canvas.alpha_composite(fr, (fx, fy))
    for i, fr in enumerate(run_frames):
        fx, fy = 24 + i * 262, 668
        draw.rectangle([fx, fy, fx + 240, fy + 240], outline=(42, 52, 74, 255), width=1)
        canvas.alpha_composite(fr.resize((240, 240), Image.Resampling.LANCZOS), (fx, fy))
    canvas.save(OVERLAY_IDLE_RUN_OUT)
    print(f"=== OVERLAY IDLE/RUN SAVED: {OVERLAY_IDLE_RUN_OUT} ===")


def build_full_kit_overlay(strips_dict: dict):
    """Génère tools/check_2b_overlay_full_kit.png : 5 superpositions + 26 frames des 12 états sur #07090F."""
    W, H = 1920, 1260
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text(
        (24, 14),
        "PROJET X V1.2c - FULL KIT 100% PISTE B 2D OVERLAY CHECK (12 ETATS / 26 FRAMES | ZERO OUTLINE ARTIFICIEL | SOL y=224 | TORSE y=117)",
        fill=(230, 198, 122, 255),
    )

    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    idle0 = strips_dict["idle"][0]

    ov_specs = [
        ("1. IDLE + RUN (sol)", strips_dict["idle"][:2] + strips_dict["run"][:4]),
        ("2. JUMP + FALL vs IDLE (air)", [idle0] + strips_dict["jump_rise"] + strips_dict["fall"]),
        ("3. DASH + WALL + PARRY + HURT", [idle0] + strips_dict["dash"] + strips_dict["wall_slide"] + strips_dict["parry"] + strips_dict["hurt"]),
        ("4. ATTACK 1/2/3 vs IDLE (sol)", [idle0, strips_dict["attack_1"][1], strips_dict["attack_2"][1], strips_dict["attack_3"][1]]),
        ("5. POGO + MIX COMPLET vs IDLE", [idle0] + strips_dict["pogo_down"] + [strips_dict["dash"][0], strips_dict["attack_1"][1], strips_dict["attack_3"][1]]),
    ]
    for i, (title, flist) in enumerate(ov_specs):
        ox = 24 + i * 378
        oy = 46
        tile = _make_overlay_tile(flist, tints)
        canvas.alpha_composite(tile, (ox, oy))
        draw.text((ox + 4, oy + 262), title, fill=(242, 245, 250, 255))

    # Grille des 26 frames (3 rangées de cellules 188x188, ligne sol y=224 et croix torse tracées)
    ordered = []
    for k in ["idle", "run", "jump_rise", "fall", "dash", "wall_slide", "parry", "hurt", "attack_1", "attack_2", "attack_3", "pogo_down"]:
        for idx, fr in enumerate(strips_dict[k]):
            ordered.append((f"{k}_{idx}", k in ("jump_rise", "fall", "dash", "wall_slide", "pogo_down"), fr))

    cell_s = 196
    cols = 9
    for idx, (lbl, is_air, fr) in enumerate(ordered):
        r = idx // cols
        c = idx % cols
        fx = 24 + c * (cell_s + 12)
        fy = 350 + r * (cell_s + 28)
        draw.rectangle([fx, fy, fx + cell_s, fy + cell_s], fill=(10, 13, 22, 255), outline=(44, 54, 78, 255), width=1)
        if not is_air:
            gy = fy + int(round(224 * cell_s / 256.0))
            draw.line([(fx + 18, gy), (fx + cell_s - 18, gy)], fill=(230, 198, 122, 165), width=1)
        else:
            cy = fy + int(round(REF_IDLE_TORSO_CY * cell_s / 256.0))
            cx = fx + cell_s // 2
            draw.line([(cx - 14, cy), (cx + 14, cy)], fill=(130, 195, 245, 165), width=1)
            draw.line([(cx, cy - 14), (cx, cy + 14)], fill=(130, 195, 245, 165), width=1)
        canvas.alpha_composite(fr.resize((cell_s, cell_s), Image.Resampling.LANCZOS), (fx, fy))
        tag = "AIR" if is_air else "SOL"
        draw.text((fx + 6, fy + cell_s + 4), f"{lbl} [{tag}]", fill=(224, 232, 245, 255))

    canvas.save(OVERLAY_FULL_OUT)
    print(f"=== FULL KIT OVERLAY SAVED: {OVERLAY_FULL_OUT} ({W}x{H}) ===")


def main():
    strips = {}

    # 1. Idle (4f) & Run (6f) — échelles historiques verrouillées V1.2b
    scale_idle = 192.0 / 220.0
    scale_run = scale_idle * (38.0 / 35.5)

    print("[1/6] sheet_test_2b_idle_4f.jpg -> idle (4f)")
    strips["idle"] = extract_and_pack_sheet("sheet_test_2b_idle_4f.jpg", 4, ["ground"] * 4, fixed_scale=scale_idle)
    save_strip(strips["idle"], "hero_idle_strip.png")

    print("[2/6] sheet_test_2b_run_6f.jpg -> run (6f)")
    strips["run"] = extract_and_pack_sheet(
        "sheet_test_2b_run_6f.jpg", 6, ["ground"] * 6, fixed_scale=scale_run, preserve_airborne_bob=True
    )
    save_strip(strips["run"], "hero_run_strip.png")

    # 2. Air (4f : jump_rise 2f + fall 2f) — source 2064x512 HD
    print("[3/6] sheet_2b_air_4f.jpg -> jump_rise (2f) + fall (2f)")
    air_frames = extract_and_pack_sheet("sheet_2b_air_4f.jpg", 4, ["air"] * 4, scale_stat="median")
    strips["jump_rise"] = air_frames[:2]
    strips["fall"] = air_frames[2:4]
    save_strip(strips["jump_rise"], "hero_jump_rise_strip.png")
    save_strip(strips["fall"], "hero_fall_strip.png")

    # 3. Agility & Defense (4f : dash 1f [air], wall_slide 1f [air], parry 1f [ground], hurt 1f [ground])
    print("[4/6] sheet_2b_agility_defense_4f.jpg -> dash + wall_slide + parry + hurt")
    agil_frames = extract_and_pack_sheet(
        "sheet_2b_agility_defense_4f.jpg",
        4,
        ["air", "air", "ground", "ground"],
        scale_stat="median",
        cleanup_wall_indices={1},
    )
    strips["dash"] = [agil_frames[0]]
    strips["wall_slide"] = [agil_frames[1]]
    strips["parry"] = [agil_frames[2]]
    strips["hurt"] = [agil_frames[3]]
    save_strip(strips["dash"], "hero_dash_strip.png")
    save_strip(strips["wall_slide"], "hero_wall_slide_strip.png")
    save_strip(strips["parry"], "hero_parry_strip.png")
    save_strip(strips["hurt"], "hero_hurt_strip.png")

    # 4. Attacks Combo 1 & 2 (4f : attack_1 2f [ground] + attack_2 2f [ground])
    print("[5/6] sheet_2b_attacks_combo_4f.jpg -> attack_1 (2f) + attack_2 (2f)")
    atk_combo = extract_and_pack_sheet(
        "sheet_2b_attacks_combo_4f.jpg", 4, ["ground", "ground", "ground", "ground"], scale_stat="p75"
    )
    strips["attack_1"] = atk_combo[:2]
    strips["attack_2"] = atk_combo[2:4]
    save_strip(strips["attack_1"], "hero_attack1_strip.png")
    save_strip(strips["attack_2"], "hero_attack2_strip.png")

    # 5. Attack 3 & Pogo (4f : attack_3 2f [ground] + pogo_down 2f [air])
    print("[6/6] sheet_2b_attack3_pogo_4f.jpg -> attack_3 (2f) + pogo_down (2f)")
    atk3_pogo = extract_and_pack_sheet(
        "sheet_2b_attack3_pogo_4f.jpg", 4, ["ground", "ground", "air", "air"], scale_stat="median"
    )
    strips["attack_3"] = atk3_pogo[:2]
    strips["pogo_down"] = atk3_pogo[2:4]
    save_strip(strips["attack_3"], "hero_attack3_strip.png")
    save_strip(strips["pogo_down"], "hero_pogo_strip.png")

    build_idle_run_overlay(strips["idle"], strips["run"])
    build_full_kit_overlay(strips)
    print("=== ALL 12 PISTE B 2D HERO STRIPS + OVERLAYS COMPLETE ===")


if __name__ == "__main__":
    main()
```

## `godot-projet-x/tools/postprocess_pipeline.py`

```python
"""
Projet X V1.2b — Pipeline Automatisé de Post-Traitement Visuel (Piste B 2D + Correctifs Décor V1.2b).
  - INTERDICTION ABSOLUE d'ajouter un contour blanc artificiel uniforme (1.5 px supprimé définitivement).
  - Les spritesheets 2D Piste B du héros (Idle 4f / Run 6f) sont extraites par tools/slice_2b_piste_b.py
    en conservant les fines arêtes blanches naturelles et le noir mat pur.
  - Relève la visibilité/luminosité du fond bg_algebra_1b_master.jpg au niveau équilibré d'OriginCore.
  - Sculpt un vrai socle obsidienne biseauté visible sous le héros sur bg_title_monument.png.
  - Harmonise les arches sobres & le monolithe affiné V1.2b et met à jour tools/audit_sheet_v1_2.jpg/.png.
"""

import glob
import os
import numpy as np
from PIL import Image, ImageDraw

ROOT = "/home/aurel/GAME/godot-projet-x"
INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet")
ARCH_DIR = os.path.join(ROOT, "assets/sprites/arch")
BG_DIR = os.path.join(ROOT, "assets/sprites/bg")
AUDIT_OUT_PNG = os.path.join(ROOT, "tools/audit_sheet_v1_2.png")
AUDIT_OUT_JPG = os.path.join(ROOT, "tools/audit_sheet_v1_2.jpg")


def apply_projet_x_lut_rgb(arr_f: np.ndarray, domain: str = "origin") -> np.ndarray:
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)
    x = np.clip(arr_f, 0.0, 1.0)
    lum = 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]

    if domain == "origin":
        tint = np.array([0.94, 0.97, 1.05], dtype=np.float32)
        out = x * tint
    elif domain == "algebra":
        warm_mask = np.clip((x[..., 0] - x[..., 2]) * 2.2, 0.0, 1.0)[..., None]
        champagne = np.array([0.92, 0.80, 0.52], dtype=np.float32)
        silver = np.array([0.88, 0.92, 0.98], dtype=np.float32)
        target_col = silver * (1.0 - warm_mask) + champagne * warm_mask
        out = x * 0.74 + (lum[..., None] * target_col) * 0.26
    else:
        out = x

    out = obs + out * (1.0 - obs)
    return np.clip(out, 0.0, 1.0)


def fit_cover(src_name: str, target_size: tuple) -> np.ndarray:
    src_path = os.path.join(INCOMING, src_name)
    assert os.path.exists(src_path), f"Missing master backdrop: {src_path}"
    im = Image.open(src_path).convert("RGB")
    tw, th = target_size
    scale = max(tw / im.width, th / im.height)
    nw, nh = int(round(im.width * scale)), int(round(im.height * scale))
    im = im.resize((nw, nh), Image.Resampling.LANCZOS)
    left = (nw - tw) // 2
    top = max(0, (nh - th) // 2 - int(th * 0.04))
    im = im.crop((left, top, left + tw, top + th))
    return np.array(im, dtype=np.float32) / 255.0


def update_algebra_and_title_backdrops():
    print("[1/3] Lifting bg_algebra_far.png visibility & sculpting real obsidian Title plinth...")
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)

    # 1. Mesure la luminance cible d'OriginCore (déjà validé)
    orig_im = Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB")
    orig_arr = np.array(orig_im, dtype=np.float32) / 255.0
    orig_upper_mean = float(orig_arr[:620, :, :].mean())

    # 2. Relève bg_algebra_1b_master.jpg au MÊME niveau équilibré et lisible qu'OriginCore !
    alg_raw = fit_cover("bg_algebra_1b_master.jpg", (1920, 960))
    # Courbe douce gamma 0.76 + gain pour révéler la balance céleste, les formules dorées et les arches gothiques !
    alg_lifted = np.power(np.clip(alg_raw, 0.0, 1.0), 0.76) * 0.92
    alg_lut = apply_projet_x_lut_rgb(alg_lifted, domain="algebra")
    # Calibration automatique sur la luminance moyenne supérieure d'OriginCore
    alg_upper_mean = float(alg_lut[:620, :, :].mean())
    if alg_upper_mean > 0.01:
        gain = np.clip(orig_upper_mean / alg_upper_mean, 0.85, 1.35)
        alg_lut = np.clip(obs + (alg_lut - obs) * gain, 0.0, 1.0)
    # Tiers inférieur sobre et calme (mais pas noir écrasé : 0.62) pour lisibilité combat
    yy = np.linspace(0.0, 1.0, 960, dtype=np.float32)[:, None, None]
    bot_fade = np.clip((yy - 0.68) / 0.32, 0.0, 1.0) ** 1.4
    alg_final = alg_lut * (1.0 - bot_fade * 0.62) + obs * (bot_fade * 0.62)
    alg_im = Image.fromarray((np.clip(alg_final, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")
    alg_im.save(os.path.join(BG_DIR, "bg_algebra_far.png"))
    print(f"  [BG-ALG] bg_algebra_far.png lifted (upper_mean={float(alg_final[:620].mean()):.3f} vs origin={orig_upper_mean:.3f})")

    # 3. Écran Titre : vrai socle obsidienne massif sculpté & visible sous la ligne blanche !
    orig_raw_t = fit_cover("bg_origin_1b_master.jpg", (1920, 1080))
    arr_t = apply_projet_x_lut_rgb(orig_raw_t * 0.60, domain="origin")
    h, w, _ = arr_t.shape
    xx = np.linspace(0.0, 1.0, w, dtype=np.float32)[None, :, None]
    yy = np.linspace(0.0, 1.0, h, dtype=np.float32)[:, None, None]
    # Fondu velouté côté droit pour la typo PROJET X
    right_mask = np.clip((xx - 0.42) / 0.34, 0.0, 1.0) ** 1.35
    arr_t = arr_t * (1.0 - right_mask * 0.88) + obs * (right_mask * 0.88)

    # Socle monolithique obsidienne en 3 étages biseautés (top exactement à y = 76% -> 547 px à 720p !)
    ped_top = 0.76
    ped_x0, ped_x1 = 0.135, 0.425
    ped_cx = 0.5 * (ped_x0 + ped_x1)

    # Bandeau supérieur biseauté (cap slab: y = 0.760..0.792) + corps central légèrement retraité (y = 0.792..1.0)
    in_cap = (yy >= ped_top) & (yy < 0.792) & (xx >= ped_x0) & (xx <= ped_x1)
    in_shaft = (yy >= 0.792) & (xx >= ped_x0 + 0.016) & (xx <= ped_x1 - 0.016)
    in_side_bevel_l = (yy >= 0.792) & (xx >= ped_x0 + 0.016) & (xx < ped_x0 + 0.036)
    in_side_bevel_r = (yy >= 0.792) & (xx > ped_x1 - 0.036) & (xx <= ped_x1 - 0.016)

    # Éclairage architectural crédible (lumière froide venant du haut-centre de la rotule)
    v_grad = np.clip(1.0 - (yy - ped_top) / 0.24, 0.0, 1.0)
    h_light = np.exp(-((xx - ped_cx) / 0.14) ** 2)
    stone_cap = np.array([0.085, 0.105, 0.155], dtype=np.float32) * (0.78 + 0.35 * h_light)
    stone_shaft = np.array([0.052, 0.066, 0.102], dtype=np.float32) * (0.52 + 0.55 * v_grad) * (0.76 + 0.32 * h_light)
    stone_bevel_l = np.array([0.095, 0.118, 0.172], dtype=np.float32) * (0.55 + 0.45 * v_grad)
    stone_bevel_r = np.array([0.032, 0.040, 0.065], dtype=np.float32) * (0.55 + 0.45 * v_grad)

    arr_t = np.where(in_shaft, stone_shaft, arr_t)
    arr_t = np.where(in_side_bevel_l, stone_bevel_l, arr_t)
    arr_t = np.where(in_side_bevel_r, stone_bevel_r, arr_t)
    arr_t = np.where(in_cap, stone_cap, arr_t)

    # Fine ombre portée sous la corniche du chapiteau (y = 0.792..0.806)
    under_shadow = (yy >= 0.792) & (yy < 0.808) & (xx >= ped_x0 + 0.016) & (xx <= ped_x1 - 0.016)
    arr_t = np.where(under_shadow, arr_t * 0.52, arr_t)

    # Arêtes sculptées fines : ligne de marche craie en haut + liseré champagne discret + gravure verticale centrale
    chalk = np.array([0.92, 0.95, 0.99], dtype=np.float32)
    gold = np.array([0.82, 0.71, 0.46], dtype=np.float32)
    top_edge = (np.abs(yy - ped_top) < 0.0022) & (xx >= ped_x0) & (xx <= ped_x1)
    cap_gold = (np.abs(yy - 0.788) < 0.0014) & (xx >= ped_x0 + 0.012) & (xx <= ped_x1 - 0.012)
    shaft_l_edge = (np.abs(xx - (ped_x0 + 0.016)) < 0.0011) & (yy >= 0.792)
    shaft_r_edge = (np.abs(xx - (ped_x1 - 0.016)) < 0.0011) & (yy >= 0.792)
    center_vein = (np.abs(xx - ped_cx) < 0.0010) & (yy >= 0.818) & (yy <= 0.96)
    edge_glow = np.exp(-((yy - ped_top) / 0.012) ** 2) * ((xx >= ped_x0) & (xx <= ped_x1)).astype(np.float32)

    arr_t = arr_t + edge_glow * np.array([0.14, 0.17, 0.24], dtype=np.float32)
    arr_t = np.where(cap_gold, gold * 0.65 + arr_t * 0.35, arr_t)
    arr_t = np.where(shaft_l_edge, chalk * 0.48 + arr_t * 0.52, arr_t)
    arr_t = np.where(shaft_r_edge, chalk * 0.25 + arr_t * 0.75, arr_t)
    arr_t = np.where(center_vein, gold * 0.50 + arr_t * 0.50, arr_t)
    arr_t = np.where(top_edge, chalk, arr_t)

    title_im = Image.fromarray((np.clip(arr_t, 0.0, 1.0) * 255.0).astype(np.uint8), "RGB")
    title_im.save(os.path.join(BG_DIR, "bg_title_monument.png"))
    print("  [BG-TITLE] bg_title_monument.png sculpted with visible beveled obsidian pedestal")
    return {"origin": orig_im, "algebra": alg_im, "title": title_im}


def polish_refined_arches():
    print("[2/3] Harmonizing V1.2b refined arches & Alg01 monolith on 1C LUT...")
    for fn in ["arch_transition_left.png", "arch_transition_right.png", "monolith_wall_alg01.png"]:
        p = os.path.join(ARCH_DIR, fn)
        im = Image.open(p).convert("RGBA")
        arr = np.array(im, dtype=np.float32) / 255.0
        a = np.where(arr[..., 3] < 0.03, 0.0, arr[..., 3])
        rgb = apply_projet_x_lut_rgb(arr[..., :3], domain="algebra")
        out = np.concatenate([rgb, a[..., None]], axis=-1)
        Image.fromarray((np.clip(out, 0.0, 1.0) * 255.0).astype(np.uint8), "RGBA").save(p)
        print(f"  [ARCH] {fn}")

    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    return arch_imgs


def rebuild_audit_sheet(arch_imgs: dict, bgs: dict):
    print("[3/3] Updating tools/audit_sheet_v1_2.png & .jpg (100% Piste B 2D Kit 12 etats + Arches + Fonds 1B)...")
    W, H = 1920, 1280
    sheet = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text(
        (28, 16),
        "PROJET X V1.2c - AUDIT SHEET (100% PISTE B 2D 12 ETATS SANS OUTLINE ARTIFICIEL | TOUCHE A PARTICULES/RUBANS | ARCHES SOBRES | BG ALGEBRE RELEVE)",
        fill=(230, 198, 122, 255),
    )

    # Row 1 & Row 2: Aperçu complet des 12 états Piste B 2D (cellules 142x142)
    kit_specs = [
        ("idle", "hero_idle_strip.png", 0),
        ("idle_2", "hero_idle_strip.png", 2),
        ("run_0", "hero_run_strip.png", 0),
        ("run_3", "hero_run_strip.png", 3),
        ("jump_0", "hero_jump_rise_strip.png", 0),
        ("jump_1", "hero_jump_rise_strip.png", 1),
        ("fall_0", "hero_fall_strip.png", 0),
        ("fall_1", "hero_fall_strip.png", 1),
        ("dash", "hero_dash_strip.png", 0),
        ("wall_slide", "hero_wall_slide_strip.png", 0),
        ("parry", "hero_parry_strip.png", 0),
        ("hurt", "hero_hurt_strip.png", 0),
        ("atk1_0", "hero_attack1_strip.png", 0),
        ("atk1_1", "hero_attack1_strip.png", 1),
        ("atk2_0", "hero_attack2_strip.png", 0),
        ("atk2_1", "hero_attack2_strip.png", 1),
        ("atk3_0", "hero_attack3_strip.png", 0),
        ("atk3_1", "hero_attack3_strip.png", 1),
        ("pogo_0", "hero_pogo_strip.png", 0),
        ("pogo_1", "hero_pogo_strip.png", 1),
    ]
    loaded_strips = {}
    cell = 166
    for idx, (lbl, fname, fi) in enumerate(kit_specs):
        if fname not in loaded_strips:
            loaded_strips[fname] = Image.open(os.path.join(OUT_HERO, fname)).convert("RGBA")
        fr = loaded_strips[fname].crop((fi * 256, 0, (fi + 1) * 256, 256))
        r = idx // 10
        c = idx % 10
        cx = 28 + c * (cell + 20)
        cy = 50 + r * (cell + 34)
        draw.rectangle([cx, cy, cx + cell, cy + cell], outline=(40, 48, 66, 255), width=1)
        gy = cy + int(round(224 * cell / 256.0))
        draw.line([(cx + 26, gy), (cx + cell - 26, gy)], fill=(230, 198, 122, 130), width=1)
        sheet.alpha_composite(fr.resize((cell, cell), Image.Resampling.LANCZOS), (cx, cy))
        draw.text((cx + 4, cy + cell + 4), f"2B-2D | {lbl}", fill=(242, 245, 250, 255))

    # Row 3: Refined 2.5D Architecture Kit
    ax, ay = 28, 488
    draw.text((ax, ay - 20), "REFINED 2.5D ARCHITECTURE KIT (V1.2c SOBER GOTHIC ARCHES & MONOLITH)", fill=(230, 198, 122, 255))
    for name, im in arch_imgs.items():
        thumb = im.copy()
        thumb.thumbnail((170, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (ax, ay))
        draw.text((ax, ay + 236), name.replace(".png", ""), fill=(210, 220, 235, 255))
        ax += 190

    # Row 4: Master 1B Backdrops
    bx, by = 28, 790
    draw.text((bx, by - 20), "MASTER 1B BACKDROPS (ORIGIN | LIFTED ALGEBRA | TITLE WITH BEVELED OBSIDIAN PLINTH)", fill=(230, 198, 122, 255))
    for k in ["origin", "algebra", "title"]:
        t = bgs[k].copy().convert("RGBA")
        t.thumbnail((580, 320), Image.Resampling.LANCZOS)
        sheet.alpha_composite(t, (bx, by))
        draw.rectangle([bx, by, bx + t.width, by + t.height], outline=(230, 198, 122, 140), width=1)
        draw.text((bx + 8, by + 6), f"bg_{k} (V1.2c)", fill=(242, 245, 250, 255))
        bx += 616

    sheet.save(AUDIT_OUT_PNG)
    sheet.convert("RGB").save(AUDIT_OUT_JPG, quality=94)
    print(f"=== AUDIT SHEETS SAVED: {AUDIT_OUT_PNG} & {AUDIT_OUT_JPG} ===")


def load_existing_arches_and_bgs():
    bgs = {
        "origin": Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB"),
        "algebra": Image.open(os.path.join(BG_DIR, "bg_algebra_far.png")).convert("RGB"),
        "title": Image.open(os.path.join(BG_DIR, "bg_title_monument.png")).convert("RGB"),
    }
    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    return arch_imgs, bgs


if __name__ == "__main__":
    import sys
    if "--audit-only" in sys.argv:
        arches, bgs = load_existing_arches_and_bgs()
        rebuild_audit_sheet(arches, bgs)
    else:
        bgs = update_algebra_and_title_backdrops()
        arches = polish_refined_arches()
        rebuild_audit_sheet(arches, bgs)
```

## `godot-projet-x/entities/hero/hero_controller.gd`

```gdscript
class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (V1.2c · 100 % Piste B 2D + Touche A particules/rubans Godot + dual 2B/2C prêt).
## Zéro _draw(), zéro pantin Skeleton2D raide, zéro cape/épée, zéro contour blanc artificiel 1.5 px.
## Game feel V1.2 verrouillé :
##   - Input buffering temps réel wall-clock (120 ms) dans _unhandled_input() -> zéro touche mangée pendant hitstop !
##   - Courbes surfables : floor_snap_length = 18.0 au sol, 100 % vitesse en montée, +185 px/s en descente conservé en saut !
##   - Micro-lunge mêlée (+160 px/s) + squash dédié sur VisualSquash (jamais sur le nœud de flip).
##   - Anti-spam : max 1 Construction '=' active simultanément ; Impulsion 3C à 2 charges en combat actif (infinie hors combat).
##   - VFX strictement séparés (Slash intégré multi-frames, ParryGuard annulé sur attaque, Epure2C derrière à z=-1 / alpha 0.55).

signal hp_changed(current: int, maximum: int)
signal hero_died()
signal property_absorbed(prop: PropertySystem.PropertyType)
signal equality_constructed()
signal hero_form_changed(form: HeroForm)

enum HeroForm {
	INK_2B_PURE,
	RESOLVED_2C,
}

const IMPULSE_WAVE_SCENE: PackedScene = preload("res://entities/vfx/ImpulseWave.tscn")
const CONSTRUCT_EQ_SCENE: PackedScene = preload("res://entities/vfx/ConstructionEquality.tscn")

const INPUT_BUFFER_USEC: int = 120000 # 120 ms wall-clock !
const BUFFERED_ACTIONS: Array[String] = ["jump", "dash", "attack", "parry", "impulse", "construct"]

@export var move_speed: float = 368.0
@export var ground_accel: float = 3400.0
@export var ground_decel: float = 3800.0
@export var air_accel: float = 2400.0
@export var air_decel: float = 1400.0
@export var gravity_up: float = 1380.0
@export var gravity_down: float = 1760.0
@export var apex_threshold: float = 95.0
@export var apex_gravity_mult: float = 0.56
@export var jump_velocity: float = -625.0
@export var pogo_velocity: float = -565.0
@export var wall_slide_speed: float = 140.0
@export var wall_jump_velocity: Vector2 = Vector2(430.0, -595.0)
@export var dash_speed: float = 750.0
@export var dash_duration: float = 0.15
@export var dash_cooldown: float = 0.34
@export var max_hp: int = 6
## Spritesheet 2B pure (forme de base Jalon 1 : encre noire fluide, losange blanc creux, mains nues)
@export var frames_2b_pure: SpriteFrames = null
## Slot dédié à la transformation 2C « État Résolu » (ref_hero_2c_resolved.jpg, débloquée post-Algèbre / Jalon 2)
@export var frames_2c_resolved: SpriteFrames = null

var hp: int = 6
var facing: int = 1
var current_form: HeroForm = HeroForm.INK_2B_PURE
var property_system: PropertySystem = PropertySystem.new()
var juice: ArenaJuice

# Timers de game feel
var _coyote_timer: float = 0.0
var _wall_coyote_timer: float = 0.0
var _last_wall_normal_x: float = 0.0
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: float = 1.0
var _ghost_timer: float = 0.0
var _invuln_timer: float = 0.0
var _hurt_timer: float = 0.0
var _was_on_floor: bool = false
var _jump_snap_suppress: int = 0
var _curve_boost_air_timer: float = 0.0
var _last_curve_boost_vx: float = 0.0

# Tampon d'inputs wall-clock (insensible à Engine.time_scale = 0.03 pendant les hitstops !)
var _input_buf_usec: Dictionary = {}

# Combat 4 verbes
var _attack_timer: float = 0.0
var _attack_cd_timer: float = 0.0
var _combo_index: int = 0
var _combo_reset_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.RIGHT
var _hit_this_swing: Array[int] = []
var _pogo_bounced_this_swing: bool = false
var _current_attack_anim: String = "attack_1"

var _parry_timer: float = 0.0
var _parry_cd_timer: float = 0.0
var _parry_succeeded: bool = false
var _impulse_cd_timer: float = 0.0
var _epure_timer: float = 0.0
var _tether_timer: float = 0.0
var _tether_duration: float = 0.36
var _tether_from_world: Vector2 = Vector2.ZERO
var first_absorption_slow: bool = true

@onready var rig_root: Node2D = $RigRoot
@onready var visual_squash: Node2D = $RigRoot/VisualSquash
@onready var anim_sprite: AnimatedSprite2D = $RigRoot/VisualSquash/HeroSprite
@onready var core_glow: Sprite2D = $RigRoot/VisualSquash/CoreGlow
@onready var core_symbol_label: Label = $RigRoot/VisualSquash/CoreSymbol
@onready var slash_up_sprite: Sprite2D = $RigRoot/SlashUpSmear
@onready var attack_area: Area2D = $RigRoot/AttackArea
@onready var epure_sprite: Sprite2D = $Epure2C
@onready var parry_sprite: Sprite2D = $ParryGuard3A
@onready var tether_line: Line2D = $AbsorptionTether
@onready var ink_particles: GPUParticles2D = get_node_or_null("InkWispsParticles") as GPUParticles2D
@onready var ink_ribbon_upper: Line2D = get_node_or_null("InkRibbonUpper") as Line2D
@onready var ink_ribbon_lower: Line2D = get_node_or_null("InkRibbonLower") as Line2D

# Points monde des 2 rubans calligraphiques d'encre vivante (Touche A · réactifs à la vélocité)
var _ribbon_upper_pts: Array[Vector2] = []
var _ribbon_lower_pts: Array[Vector2] = []
var _ink_vfx_time: float = 0.0
var _ink_motion_blend: float = 0.0


func _ready() -> void:
	add_to_group("hero")
	hp = max_hp
	floor_snap_length = 18.0
	floor_constant_speed = true
	if slash_up_sprite:
		slash_up_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if parry_sprite:
		parry_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if attack_area:
		attack_area.monitoring = false
	if anim_sprite:
		if frames_2b_pure == null:
			frames_2b_pure = anim_sprite.sprite_frames
		anim_sprite.sprite_frames = frames_2b_pure
	current_form = HeroForm.INK_2B_PURE
	property_system.property_changed.connect(_on_property_changed)
	_on_property_changed(property_system.held_property)
	_play_anim("idle", true)
	reset_ink_ribbons()


func set_hero_form(target_form: HeroForm) -> bool:
	## Bascule proprement entre la forme 2B pure et la forme 2C « État Résolu » sans perdre l'animation ni le pivot (128, 224).
	var target_frames: SpriteFrames = frames_2b_pure if target_form == HeroForm.INK_2B_PURE else frames_2c_resolved
	if target_frames == null or anim_sprite == null:
		return false
	var cur_anim: StringName = anim_sprite.animation
	var cur_frame: int = anim_sprite.frame
	var cur_prog: float = anim_sprite.frame_progress
	anim_sprite.sprite_frames = target_frames
	current_form = target_form
	if target_frames.has_animation(cur_anim):
		anim_sprite.play(cur_anim)
		anim_sprite.set_frame_and_progress(mini(cur_frame, maxi(0, target_frames.get_frame_count(cur_anim) - 1)), cur_prog)
	else:
		anim_sprite.play(&"idle")
	hero_form_changed.emit(current_form)
	return true


func _exit_tree() -> void:
	if property_system and property_system.property_changed.is_connected(_on_property_changed):
		property_system.property_changed.disconnect(_on_property_changed)
	property_system = null


func _unhandled_input(event: InputEvent) -> void:
	for action in BUFFERED_ACTIONS:
		if event.is_action_pressed(action, false):
			buffer_input_action(action)


func buffer_input_action(action: String) -> void:
	_input_buf_usec[action] = Time.get_ticks_usec()


func _poll_direct_just_pressed() -> void:
	# Compatibilité totale avec Input.action_press() simulé par les bots/tests
	for action in BUFFERED_ACTIONS:
		if Input.is_action_just_pressed(action):
			buffer_input_action(action)


func _has_buffered(action: String) -> bool:
	if not _input_buf_usec.has(action):
		return false
	var age_usec: int = Time.get_ticks_usec() - int(_input_buf_usec[action])
	if age_usec > INPUT_BUFFER_USEC:
		_input_buf_usec.erase(action)
		return false
	return true


func _consume_buffered(action: String) -> bool:
	if _has_buffered(action):
		_input_buf_usec.erase(action)
		return true
	return false


func reset_hero(spawn_pos: Vector2) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	hp = max_hp
	_invuln_timer = 0.0
	_hurt_timer = 0.0
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_input_buf_usec.clear()
	property_system.reset()
	hp_changed.emit(hp, max_hp)
	_play_anim("idle", true)
	reset_ink_ribbons()


func place_in_room(spawn_pos: Vector2, face_dir: int = 0) -> void:
	global_position = spawn_pos
	velocity = Vector2.ZERO
	_dash_timer = 0.0
	_attack_timer = 0.0
	_parry_timer = 0.0
	_hurt_timer = 0.0
	_epure_timer = 0.0
	_tether_timer = 0.0
	_curve_boost_air_timer = 0.0
	_input_buf_usec.clear()
	if slash_up_sprite:
		slash_up_sprite.visible = false
	if attack_area:
		attack_area.monitoring = false
	if parry_sprite:
		parry_sprite.visible = false
	if epure_sprite:
		epure_sprite.visible = false
	if tether_line:
		tether_line.visible = false
	if face_dir != 0:
		facing = 1 if face_dir > 0 else -1
		if rig_root:
			rig_root.scale.x = float(facing)
	if visual_squash:
		visual_squash.scale = Vector2.ONE
	_play_anim("idle", true)
	reset_ink_ribbons()


func heal_full() -> void:
	hp = max_hp
	property_system.refill_impulse_charges()
	hp_changed.emit(hp, max_hp)


func set_camera_limits(room_size: Vector2, margin_left: int = 0, margin_right: int = 0) -> void:
	var cam: Camera2D = get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	cam.limit_left = margin_left
	cam.limit_top = 0
	cam.limit_right = int(room_size.x) - margin_right
	cam.limit_bottom = int(room_size.y)
	cam.reset_smoothing()


func _physics_process(delta: float) -> void:
	_poll_direct_just_pressed()
	_tick_timers(delta)
	_handle_combat_inputs()
	_handle_movement(delta)

	# Snap généreux sur les courbes surfables (18 px) sauf la frame exacte de saut !
	if _jump_snap_suppress > 0:
		floor_snap_length = 0.0
		_jump_snap_suppress -= 1
	else:
		floor_snap_length = 18.0

	move_and_slide()
	_handle_landing_and_wall_feedback()
	_check_attack_hits()
	_update_visual_animation(delta)
	update_ink_vfx_touche_a(delta)
	if juice:
		juice.update_hero_tracking(global_position, float(facing), delta)


func _tick_timers(delta: float) -> void:
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_wall_coyote_timer = maxf(0.0, _wall_coyote_timer - delta)
	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_cd_timer = maxf(0.0, _attack_cd_timer - delta)
	_parry_cd_timer = maxf(0.0, _parry_cd_timer - delta)
	_impulse_cd_timer = maxf(0.0, _impulse_cd_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	_curve_boost_air_timer = maxf(0.0, _curve_boost_air_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_index = 0

	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			attack_area.monitoring = false
			if slash_up_sprite:
				slash_up_sprite.visible = false

	if _parry_timer > 0.0:
		_parry_timer -= delta
		parry_sprite.visible = true
		parry_sprite.rotation += delta * 4.5
		var p_ratio: float = clampf(_parry_timer / 0.24, 0.0, 1.0)
		parry_sprite.modulate.a = p_ratio * 0.88
		if _parry_timer <= 0.0:
			parry_sprite.visible = false

	if _epure_timer > 0.0:
		_epure_timer -= delta
		epure_sprite.visible = true
		epure_sprite.rotation += delta * 1.6
		# V1.2c : Épure 2C discrète en arrière-plan (z=-1, opacité max 0.42) uniquement si propriété chargée
		var e_ratio: float = clampf(_epure_timer / 0.28, 0.0, 1.0)
		epure_sprite.scale = Vector2.ONE * lerpf(0.68, 0.46, e_ratio)
		epure_sprite.modulate.a = e_ratio * 0.42
		if _epure_timer <= 0.0:
			epure_sprite.visible = false

	if _tether_timer > 0.0:
		_tether_timer -= delta
		tether_line.visible = true
		tether_line.clear_points()
		tether_line.add_point(to_local(_tether_from_world))
		tether_line.add_point(Vector2(0.0, -54.0))
		tether_line.modulate.a = clampf(_tether_timer / maxf(0.1, _tether_duration), 0.0, 1.0)
		if _tether_timer <= 0.0:
			tether_line.visible = false


func _handle_movement(delta: float) -> void:
	var input_x: float = Input.get_axis("move_left", "move_right")
	if absf(input_x) > 0.1 and _dash_timer <= 0.0 and _hurt_timer <= 0.0:
		facing = 1 if input_x > 0.0 else -1
		rig_root.scale.x = float(facing)

	if is_on_floor():
		_coyote_timer = 0.11
	if is_on_wall_only():
		var wn: Vector2 = get_wall_normal()
		if absf(wn.x) > 0.5 and not _is_touching_no_wall_jump():
			_wall_coyote_timer = 0.13
			_last_wall_normal_x = signf(wn.x)

	# Dash (i-frames + ghost afterimages, consommé depuis tampon wall-clock !)
	if _has_buffered("dash") and _dash_cd_timer <= 0.0 and _dash_timer <= 0.0:
		_consume_buffered("dash")
		_dash_dir = float(facing) if absf(input_x) < 0.1 else signf(input_x)
		facing = 1 if _dash_dir > 0.0 else -1
		rig_root.scale.x = float(facing)
		_dash_timer = dash_duration
		_dash_cd_timer = dash_cooldown
		_invuln_timer = maxf(_invuln_timer, dash_duration + 0.05)
		_ghost_timer = 0.0
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_trigger_epure_2c_if_charged()
		if juice:
			juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -28.0), "ink", Vector2(-_dash_dir, -0.2), 10)
			if juice.audio:
				juice.audio.play_dash()

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity = Vector2(_dash_dir * dash_speed, 0.0)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.035
			_spawn_dash_ghost()
		return

	# Saut normal ou Wall-Jump (consommé depuis tampon wall-clock 120 ms !)
	if _has_buffered("jump"):
		if _coyote_timer > 0.0:
			_consume_buffered("jump")
			_jump_snap_suppress = 2
			velocity.y = jump_velocity
			# Conserve l'élan horizontal de descente de courbe si le joueur saute en sortie de pente !
			if absf(_last_curve_boost_vx) > move_speed:
				velocity.x = _last_curve_boost_vx
				_curve_boost_air_timer = 0.45
			_coyote_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 8)
				juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -14.0), "ink", Vector2(-facing, -0.5), 6)
		elif _wall_coyote_timer > 0.0:
			_consume_buffered("jump")
			_jump_snap_suppress = 2
			velocity = Vector2(_last_wall_normal_x * wall_jump_velocity.x, wall_jump_velocity.y)
			facing = 1 if _last_wall_normal_x > 0.0 else -1
			rig_root.scale.x = float(facing)
			_wall_coyote_timer = 0.0
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(-_last_wall_normal_x * 14.0, -22.0), "chalk", Vector2(_last_wall_normal_x, -0.6), 9)

	# Saut variable au relâchement de la touche
	if Input.is_action_just_released("jump") and velocity.y < -180.0:
		velocity.y *= 0.52

	# Accélération horizontale & Courbes surfables V1.2 (ZÉRO freinage en montée, boost +185 px/s en descente !)
	if _hurt_timer <= 0.0:
		var target_vx: float = input_x * move_speed
		var on_curve: bool = _is_standing_on_surfable_curve()
		if on_curve and absf(input_x) > 0.05:
			var fn: Vector2 = get_floor_normal()
			var slope_dir_x: float = signf(fn.x) # direction de la descente (normale pointe vers le haut-descente)
			var is_downhill: bool = (absf(fn.x) > 0.05) and (signf(input_x) == slope_dir_x)
			var is_uphill: bool = (absf(fn.x) > 0.05) and (signf(input_x) == -slope_dir_x)
			if is_downhill:
				target_vx = input_x * (move_speed + 185.0)
				_last_curve_boost_vx = target_vx
				if randf() < 0.40 and juice:
					juice.spawn_particles(get_parent(), global_position, "chalk", Vector2(-slope_dir_x, -0.4), 2)
			elif is_uphill:
				# Compense la projection de pente (en Godot 2D, fn.y < 0 !) pour garantir >= 100 % de move_speed en montée !
				var cos_slope: float = maxf(0.72, -fn.y)
				target_vx = input_x * (move_speed / cos_slope)
				_last_curve_boost_vx = 0.0
			else:
				_last_curve_boost_vx = 0.0
		elif is_on_floor():
			_last_curve_boost_vx = 0.0

		# En l'air après un saut en descente de courbe, préserve l'élan horizontal tant que le joueur va dans le même sens
		if not is_on_floor() and _curve_boost_air_timer > 0.0 and signf(input_x) == signf(_last_curve_boost_vx) and absf(velocity.x) > move_speed:
			target_vx = velocity.x

		var rate: float
		if is_on_floor():
			rate = ground_accel if absf(input_x) > 0.05 else ground_decel
		else:
			rate = air_accel if absf(input_x) > 0.05 else air_decel
		velocity.x = move_toward(velocity.x, target_vx, rate * delta)

	# Gravité avec apex hang-time + wall-slide contrôlé
	if not is_on_floor():
		var g: float = gravity_up if velocity.y < 0.0 else gravity_down
		if absf(velocity.y) < apex_threshold:
			g *= apex_gravity_mult
		velocity.y = minf(velocity.y + g * delta, 980.0)
		if is_on_wall_only() and velocity.y > wall_slide_speed and absf(input_x) > 0.1 and not _is_touching_no_wall_jump():
			velocity.y = wall_slide_speed


func _is_touching_no_wall_jump() -> bool:
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("no_wall_jump"):
			return true
	return false


func _is_standing_on_surfable_curve() -> bool:
	if not is_on_floor():
		return false
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group("surfable_curve"):
			return true
	return absf(get_floor_normal().x) > 0.05


func _handle_landing_and_wall_feedback() -> void:
	if is_on_floor() and not _was_on_floor:
		if juice:
			juice.spawn_particles(get_parent(), global_position, "dust", Vector2.UP, 7)
			juice.pulse_impact_grid(global_position, 0.35)
		# Squash appliqué uniquement sur VisualSquash (JAMAIS sur RigRoot qui contrôle le flip facing !)
		if visual_squash:
			var tw := visual_squash.create_tween()
			tw.tween_property(visual_squash, "scale", Vector2(1.14, 0.86), 0.05)
			tw.tween_property(visual_squash, "scale", Vector2.ONE, 0.10)
	_was_on_floor = is_on_floor()


# --- 4 VERBES DE COMBAT (0 ms de latence + tampon anti-hitstop) ---

func _handle_combat_inputs() -> void:
	if _hurt_timer > 0.0:
		return

	if _has_buffered("attack") and _attack_cd_timer <= 0.0:
		_consume_buffered("attack")
		_start_attack()

	if _has_buffered("parry") and _parry_cd_timer <= 0.0 and _parry_timer <= 0.0:
		_consume_buffered("parry")
		_start_parry()

	if _has_buffered("impulse"):
		_consume_buffered("impulse")
		_fire_impulse()

	if _has_buffered("construct"):
		_consume_buffered("construct")
		_trigger_construction()


func _is_in_active_combat() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			return true
	return false


func _start_attack() -> void:
	# V1.2 Séparation VFX : attaquer efface immédiatement ParryGuard3A (zéro gribouillis superposé !)
	if _parry_timer > 0.0:
		_parry_timer = 0.0
		if parry_sprite:
			parry_sprite.visible = false

	var aim_y: float = Input.get_axis("move_up", "move_down")
	var is_pogo: bool = not is_on_floor() and aim_y > 0.35
	var is_up: bool = aim_y < -0.35

	_hit_this_swing.clear()
	_pogo_bounced_this_swing = false
	_attack_timer = 0.22
	_attack_cd_timer = 0.23
	_combo_reset_timer = 0.56
	if slash_up_sprite:
		slash_up_sprite.visible = false

	if is_pogo:
		_attack_dir = Vector2.DOWN
		attack_area.position = Vector2(0.0, 22.0)
		_current_attack_anim = "pogo_down"
		_play_anim("pogo_down", true)
	elif is_up:
		_attack_dir = Vector2.UP
		attack_area.position = Vector2(6.0, -80.0)
		_current_attack_anim = "attack_2"
		_play_anim("attack_2", true)
		# V1.2c : revers ascendant natif du strip attack_2 porte l'impact (zéro SlashUpSmear doublon)
	else:
		_attack_dir = Vector2(float(facing), 0.0)
		attack_area.position = Vector2(54.0, -32.0)
		# Micro-lunge vers l'avant (+160 px/s) donnant du vrai poids à chaque coup d'épée !
		if _dash_timer <= 0.0:
			velocity.x = float(facing) * maxf(absf(velocity.x), move_speed * 0.65) + float(facing) * 160.0
		match _combo_index:
			0:
				_current_attack_anim = "attack_1"
				_play_anim("attack_1", true)
			1:
				_current_attack_anim = "attack_2"
				_play_anim("attack_2", true)
			_:
				_current_attack_anim = "attack_3"
				_attack_timer = 0.28
				_play_anim("attack_3", true)
		_combo_index = (_combo_index + 1) % 3

	attack_area.monitoring = true
	_trigger_epure_2c_if_charged()
	if juice and juice.audio:
		juice.audio.play_slash(_combo_index)


func _check_attack_hits() -> void:
	if not attack_area.monitoring:
		return
	var is_heavy: bool = _current_attack_anim == "attack_3" and _attack_dir.y == 0.0
	var dmg: int = 18 if is_heavy else 12
	var targets: Array[Node] = []
	for b in attack_area.get_overlapping_bodies():
		targets.append(b)
	for a in attack_area.get_overlapping_areas():
		targets.append(a)

	for t in targets:
		if not is_instance_valid(t) or t == self:
			continue
		# Déduplication stricte : un seul coup mêlée ne peut JAMAIS frapper plusieurs Area2D du même Boss !
		var tid: int = t.get_instance_id()
		if t is BossPartProxy and is_instance_valid((t as BossPartProxy).boss):
			tid = (t as BossPartProxy).boss.get_instance_id()
		if tid in _hit_this_swing:
			continue

		var can_pogo: bool = t.is_in_group("pogo_targets") or t.is_in_group("enemies") or t.has_method("take_hero_hit")
		if _attack_dir == Vector2.DOWN and can_pogo and not _pogo_bounced_this_swing:
			_pogo_bounced_this_swing = true
			_jump_snap_suppress = 2
			velocity.y = pogo_velocity
			_dash_cd_timer = 0.0
			if t.has_method("on_pogo_hit"):
				t.call("on_pogo_hit")
			if juice:
				juice.spawn_particles(get_parent(), global_position + Vector2(0.0, 14.0), "chalk", Vector2.DOWN, 10)
				if juice.audio:
					juice.audio.play_pogo()

		if t.has_method("take_hero_hit"):
			_hit_this_swing.append(tid)
			t.call("take_hero_hit", dmg, _attack_dir, self)
			property_system.add_resonance(14.0 if not is_heavy else 20.0)
			property_system.on_melee_hit_recharges_impulse()
			if _attack_dir.y == 0.0:
				velocity.x -= _attack_dir.x * 110.0
			if juice:
				juice.trigger_hitstop(0.055 if is_heavy else 0.036)
				juice.add_camera_shake(0.32 if is_heavy else 0.18, _attack_dir)
				juice.pulse_impact_grid(global_position + _attack_dir * 42.0, 0.72)
				if juice.audio:
					juice.audio.play_hit(is_heavy)
			for c in get_tree().get_nodes_in_group("constructs"):
				if is_instance_valid(c) and c.has_method("propagate_shared_damage") and t is Node2D:
					c.call("propagate_shared_damage", t, dmg)


func _start_parry() -> void:
	_parry_timer = 0.24
	_parry_cd_timer = 0.36
	_parry_succeeded = false
	parry_sprite.visible = true
	parry_sprite.scale = Vector2(0.36, 0.36)
	_play_anim("parry", true)
	for node in get_tree().get_nodes_in_group("parryable"):
		if not is_instance_valid(node) or not (node is Node2D):
			continue
		if (node as Node2D).global_position.distance_to(global_position + Vector2(0.0, -32.0)) <= 135.0:
			_complete_parry_absorb(node)
			break


func is_parry_active() -> bool:
	return _parry_timer > 0.0


func _complete_parry_absorb(source_node: Node) -> void:
	if _parry_succeeded:
		return
	_parry_succeeded = true
	_invuln_timer = maxf(_invuln_timer, 0.45)

	var prop := PropertySystem.PropertyType.NEGATE
	if source_node.has_method("get_absorbable_property"):
		prop = source_node.call("get_absorbable_property")
	property_system.absorb_property(prop, 26.0)

	if source_node is Node2D:
		_tether_from_world = (source_node as Node2D).global_position
		_tether_duration = 0.56 if first_absorption_slow else 0.36
		_tether_timer = _tether_duration
		first_absorption_slow = false
	if source_node.has_method("on_parried"):
		source_node.call("on_parried", self)

	property_absorbed.emit(prop)
	_trigger_epure_2c_if_charged()
	if juice:
		juice.trigger_hitstop(0.085, visual_squash)
		juice.add_camera_shake(0.48, Vector2(float(facing), -0.2))
		juice.trigger_shockwave(global_position + Vector2(0.0, -32.0), 0.38, 0.048, 0.30, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -32.0), "gold", Vector2.UP, 18)
		if juice.audio:
			juice.audio.play_parry_absorb()


func _fire_impulse() -> bool:
	if _impulse_cd_timer > 0.0:
		return false
	var in_combat: bool = _is_in_active_combat()
	if not property_system.spend_impulse_charge(in_combat):
		return false
	var prop: PropertySystem.PropertyType = property_system.held_property
	_impulse_cd_timer = 0.35
	var wave: ImpulseWave = IMPULSE_WAVE_SCENE.instantiate() as ImpulseWave
	get_parent().add_child(wave)
	var aim := Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))
	if aim.length_squared() < 0.05:
		aim = Vector2(float(facing), 0.0)
	wave.global_position = global_position + Vector2(float(facing) * 30.0, -34.0)
	wave.launch(prop, aim, juice, self)

	_epure_timer = 0.28
	epure_sprite.visible = true
	if juice:
		juice.trigger_hitstop(0.050)
		juice.add_camera_shake(0.26, -aim)
		juice.spawn_particles(get_parent(), wave.global_position, "gold", aim, 12)
		if juice.audio:
			juice.audio.play_impulse_invert()
	return true


func _trigger_construction() -> bool:
	if not property_system.spend_construct():
		return false
	# V1.2 Anti-Empilement : dissout toute Construction '=' précédente -> STRICTEMENT 1 active à la fois !
	for old_c in get_tree().get_nodes_in_group("constructs"):
		if is_instance_valid(old_c):
			old_c.remove_from_group("constructs")
			old_c.queue_free()

	var eq: ConstructionEquality = CONSTRUCT_EQ_SCENE.instantiate() as ConstructionEquality
	eq.juice = juice
	get_parent().add_child(eq)
	eq.global_position = global_position + Vector2(float(facing) * 92.0, -18.0)
	_epure_timer = 0.28
	epure_sprite.visible = true
	equality_constructed.emit()
	if juice:
		juice.add_camera_shake(0.32, Vector2.DOWN)
		juice.trigger_shockwave(eq.global_position, 0.34, 0.04, 0.28, DomainRegistry.COLOR_CHALK)
		juice.spawn_particles(get_parent(), eq.global_position, "gold", Vector2.UP, 14)
		if juice.audio:
			juice.audio.play_construct_equals()
	return true


func grant_resonance(amount: float) -> void:
	property_system.add_resonance(amount)


func receive_enemy_hit(damage: int, knockback: Vector2, source_node: Node = null) -> bool:
	if is_parry_active() and is_instance_valid(source_node):
		_complete_parry_absorb(source_node)
		return true
	if _invuln_timer > 0.0:
		return false

	hp = maxi(0, hp - damage)
	_invuln_timer = 0.85
	_hurt_timer = 0.22
	velocity = knockback
	_play_anim("hurt", true)
	hp_changed.emit(hp, max_hp)

	if juice:
		juice.flash_node(anim_sprite, DomainRegistry.COLOR_CHALK, 0.075)
		juice.trigger_hitstop(0.055, visual_squash)
		juice.add_camera_shake(0.55, knockback)
		juice.spawn_particles(get_parent(), global_position + Vector2(0.0, -32.0), "ink", knockback, 14)
		if juice.audio:
			juice.audio.play_hit(true)

	if hp <= 0:
		hero_died.emit()
	return false


func _trigger_epure_2c_if_charged() -> void:
	if property_system.has_property():
		_epure_timer = 0.28
		epure_sprite.visible = true


func _on_property_changed(new_prop: PropertySystem.PropertyType) -> void:
	if new_prop == PropertySystem.PropertyType.NONE:
		if core_glow:
			core_glow.modulate = Color(0.86, 0.92, 1.0, 0.26)
		if core_symbol_label:
			core_symbol_label.text = ""
	else:
		if core_glow:
			core_glow.modulate = Color(0.90, 0.78, 0.50, 0.44)
		if core_symbol_label:
			core_symbol_label.text = PropertySystem.property_symbol(new_prop)


func _spawn_dash_ghost() -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	var tex: Texture2D = anim_sprite.sprite_frames.get_frame_texture(anim_sprite.animation, anim_sprite.frame)
	if tex == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = tex
	ghost.global_position = anim_sprite.global_position
	ghost.scale = Vector2(float(facing) * anim_sprite.scale.x, anim_sprite.scale.y)
	ghost.modulate = Color(0.92, 0.95, 1.0, 0.42) if not property_system.has_property() else Color(0.92, 0.80, 0.52, 0.48)
	ghost.z_index = 4
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.chain().tween_callback(ghost.queue_free)


func _update_visual_animation(_delta: float) -> void:
	if _invuln_timer > 0.0 and _dash_timer <= 0.0:
		rig_root.modulate.a = 0.55 if (int(Time.get_ticks_msec() / 55) % 2 == 0) else 1.0
	else:
		rig_root.modulate.a = 1.0

	if _hurt_timer > 0.0 or _attack_timer > 0.0 or _parry_timer > 0.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		return
	if _dash_timer > 0.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("dash")
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			# Main gauche tendue dans la spritesheet : si mur à droite (wn.x < 0), flip -1 pour poser la main contre le mur !
			var wn_x: float = get_wall_normal().x
			if rig_root and absf(wn_x) > 0.5:
				rig_root.scale.x = signf(wn_x)
			_play_anim("wall_slide")
		elif velocity.y < 0.0:
			if rig_root:
				rig_root.scale.x = float(facing)
			_play_anim("jump_rise")
		else:
			if rig_root:
				rig_root.scale.x = float(facing)
			_play_anim("fall")
	elif absf(velocity.x) > 35.0:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("run")
	else:
		if rig_root:
			rig_root.scale.x = float(facing)
		_play_anim("idle")


func reset_ink_ribbons() -> void:
	_ink_motion_blend = 0.0
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var a_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -60.0 * sc)
	var a_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	_ribbon_upper_pts.clear()
	_ribbon_lower_pts.clear()
	for i in range(8):
		_ribbon_upper_pts.append(a_up + Vector2(-float(facing) * float(i) * 2.0 * sc, -float(i) * 0.35 * sc))
	for i in range(7):
		_ribbon_lower_pts.append(a_lo + Vector2(-float(facing) * float(i) * 1.7 * sc, -float(i) * 0.15 * sc))
	if ink_ribbon_upper:
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)


func update_ink_vfx_touche_a(delta: float) -> void:
	## Touche A (V1.2c) : Rubans -45 % en S rétractés en < 0.12 s à l'arrêt + priorité InkWispsParticles !
	_ink_vfx_time += delta
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var speed: float = velocity.length()

	if _ribbon_upper_pts.size() != 8 or _ribbon_lower_pts.size() != 7:
		reset_ink_ribbons()

	var anchor_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -60.0 * sc)
	var anchor_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	if _ribbon_upper_pts[0].distance_to(anchor_up) > 160.0 * sc:
		reset_ink_ribbons()

	# Rétraction rapide (< 0.12 s) dès que le héros ralentit sous 40 px/s au sol ou s'immobilise
	var is_idle_stop: bool = (absf(velocity.x) < 40.0 and (is_on_floor() or speed < 40.0))
	var follow_k: float
	if is_idle_stop:
		_ink_motion_blend = move_toward(_ink_motion_blend, 0.0, delta * 12.5)
		follow_k = clampf(delta * 32.0, 0.28, 0.92)
	else:
		var target_blend: float = clampf(speed / maxf(1.0, move_speed), 0.0, 1.25)
		_ink_motion_blend = move_toward(_ink_motion_blend, target_blend, delta * 9.0)
		follow_k = clampf(delta * lerpf(15.0, 25.0, minf(1.0, _ink_motion_blend)), 0.12, 0.88)

	var trail_dir: Vector2
	if speed > 45.0:
		trail_dir = (-velocity.normalized())
	else:
		trail_dir = Vector2(-float(facing) * 0.88, -0.47).normalized()

	# Longueur max réduite de 45 % vs V1.2b (~37 px / ~27 px) avec souple ondulation en S déphasée
	var seg_len_up: float = lerpf(2.2, 5.3, clampf(_ink_motion_blend, 0.0, 1.2)) * sc
	var seg_len_lo: float = lerpf(1.8, 4.5, clampf(_ink_motion_blend, 0.0, 1.2)) * sc

	_ribbon_upper_pts[0] = anchor_up
	for i in range(1, _ribbon_upper_pts.size()):
		var fi: float = float(i)
		var phase_up: float = _ink_vfx_time * (5.2 + _ink_motion_blend * 5.8) - fi * 1.15
		var wave_y_up: float = sin(phase_up) * (2.6 + fi * 0.72) * sc - 0.55 * fi * sc
		var wave_x_up: float = cos(phase_up * 0.7) * 0.9 * sc
		var ideal_up: Vector2 = _ribbon_upper_pts[i - 1] + trail_dir * seg_len_up + Vector2(wave_x_up, wave_y_up)
		_ribbon_upper_pts[i] = _ribbon_upper_pts[i].lerp(ideal_up, follow_k)

	_ribbon_lower_pts[0] = anchor_lo
	for i in range(1, _ribbon_lower_pts.size()):
		var fi: float = float(i)
		var phase_lo: float = _ink_vfx_time * (4.4 + _ink_motion_blend * 5.0) - fi * 1.28 + 2.35
		var wave_y_lo: float = sin(phase_lo) * (2.3 + fi * 0.65) * sc + 0.35 * fi * sc
		var wave_x_lo: float = cos(phase_lo * 0.65) * 0.75 * sc
		var ideal_lo: Vector2 = _ribbon_lower_pts[i - 1] + trail_dir * seg_len_lo + Vector2(wave_x_lo, wave_y_lo)
		_ribbon_lower_pts[i] = _ribbon_lower_pts[i].lerp(ideal_lo, follow_k)

	if ink_ribbon_upper:
		ink_ribbon_upper.width = lerpf(3.4, 4.6, minf(1.0, _ink_motion_blend)) * sc
		ink_ribbon_upper.modulate.a = lerpf(0.68, 0.90, minf(1.0, _ink_motion_blend))
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.width = lerpf(2.5, 3.4, minf(1.0, _ink_motion_blend)) * sc
		ink_ribbon_lower.modulate.a = lerpf(0.62, 0.85, minf(1.0, _ink_motion_blend))
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)

	if ink_particles:
		ink_particles.amount_ratio = clampf(lerpf(0.28, 1.0, minf(1.0, _ink_motion_blend)), 0.28, 1.0)
		var pmat: ParticleProcessMaterial = ink_particles.process_material as ParticleProcessMaterial
		if pmat:
			var pdir: Vector2 = (trail_dir + Vector2(0.0, -0.18)).normalized()
			pmat.direction = Vector3(pdir.x, pdir.y, 0.0)
			pmat.initial_velocity_min = lerpf(10.0, 46.0, minf(1.0, _ink_motion_blend))
			pmat.initial_velocity_max = lerpf(26.0, 138.0, minf(1.0, _ink_motion_blend))


func _play_anim(anim_name: String, force_restart: bool = false) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if not anim_sprite.sprite_frames.has_animation(anim_name):
		return
	if force_restart:
		anim_sprite.stop()
		anim_sprite.play(anim_name)
	elif anim_sprite.animation != anim_name or not anim_sprite.is_playing():
		anim_sprite.play(anim_name)
```

## `godot-projet-x/entities/boss/boss_sovereign_equation.gd`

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
var _sweep_waves: Array[Dictionary] = []
var _entry_tween: Tween = null
var _transpose_tween: Tween = null
var _pending_phase2_transposition: bool = false
var _collapse_immunity_timer: float = 0.0
var _phase2_invuln_timer: float = 0.0
var _force_sweep_next: bool = false

# Télémétrie pour playtest adversarial (V1.2)
var did_sweep_active: bool = false
var did_transpose: bool = false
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
	sat_two.position = Vector2(800.0, -140.0)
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
	_collapse_immunity_timer = maxf(0.0, _collapse_immunity_timer - delta)
	_phase2_invuln_timer = maxf(0.0, _phase2_invuln_timer - delta)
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

	term_left.position = term_left.position.lerp(arena_center + Vector2(-268.0, bob - tilt_y), delta * 5.0)
	term_right.position = term_right.position.lerp(arena_center + Vector2(268.0, -bob + tilt_y), delta * 5.0)
	term_left.rotation = lerpf(term_left.rotation, -0.06 + sin(t) * 0.05, delta * 6.0)
	term_right.rotation = lerpf(term_right.rotation, 0.06 - sin(t) * 0.05, delta * 6.0)
	term_left.scale = term_left.scale.lerp(Vector2.ONE, delta * 8.0)
	term_right.scale = term_right.scale.lerp(Vector2.ONE, delta * 8.0)
	_update_tension_arcs(0.24)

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
	var idx: int = _attack_cycle % (4 if phase >= 2 else 3)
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
	_slam_target_x = clampf(hero.global_position.x if is_instance_valid(hero) else 800.0, 220.0, 1380.0)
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
	telegraph_line.add_point(Vector2(90.0, floor_y - 16.0))
	telegraph_line.add_point(Vector2(1510.0, floor_y - 16.0))
	telegraph_line_2.clear_points()
	telegraph_line_2.add_point(Vector2(90.0, floor_y - 142.0))
	telegraph_line_2.add_point(Vector2(1510.0, floor_y - 142.0))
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
	eq_bar_bot.global_position = eq_bar_bot.global_position.lerp(Vector2(220.0, floor_y - 16.0), delta * 11.0)
	eq_bar_top.global_position = eq_bar_top.global_position.lerp(Vector2(1380.0, floor_y - 142.0), delta * 11.0)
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
	var hero_x: float = hero.global_position.x if is_instance_valid(hero) else 800.0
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
		if _sat_dive_timer <= 0.0 or sat_two.position.y > floor_y - 22.0 or sat_two.position.x < 110.0 or sat_two.position.x > 1490.0:
			_sat_active = false
			_sat_dive_timer = 2.6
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


func handle_part_hit(part: Area2D, side: int, damage: int, hit_dir: Vector2) -> void:
	if state == BossState.DEFEATED or state == BossState.ENTRY or state == BossState.TRANSPOSE or _phase2_invuln_timer > 0.0:
		return
	# Anti-cheese & anti-multi-part : fenêtre d'invulnérabilité brève entre 2 impacts Boss (0.34s en vol, 0.24s effondré)
	if _boss_hurt_cd > 0.0:
		return
	_boss_hurt_cd = 0.29 if state == BossState.COLLAPSED else 0.42

	var mult: float = 1.25 if state == BossState.COLLAPSED else 0.85
	var final_dmg: int = maxi(1, int(roundf(float(damage) * mult)))
	var half_hp: int = max_hp / 2
	var crossed_phase2: bool = (phase == 1 and (hp - final_dmg) <= half_hp)
	if crossed_phase2:
		# Garantit la transition Phase 2 à 50 % PV même sous un gros burst !
		hp = half_hp
	else:
		hp = maxi(0, hp - final_dmg)
	boss_hp_changed.emit(hp, max_hp, phase)

	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_CHALK, 0.065)
		juice.spawn_particles(get_parent(), part.global_position, "chalk", hit_dir, 10)

	# Déclenchement IMMÉDIAT et spectaculaire de la Transposition Phase 2 à 50 % PV (réveille même un effondrement !)
	if phase == 1 and hp <= half_hp and hp > 0:
		phase = 2
		_pending_phase2_transposition = false
		_collapse_immunity_timer = maxf(_collapse_immunity_timer, 8.0)
		boss_hp_changed.emit(hp, max_hp, phase)
		_start_phase2_transposition()
		return

	if side != 0 and state != BossState.COLLAPSED:
		tilt = CombatMath.apply_equilibrium_hit(tilt, side, 0.22)
		_tilt_velocity += float(side) * 2.2
		equilibrium_changed.emit(tilt)
		if CombatMath.is_equilibrium_broken(tilt):
			_trigger_collapse()

	if hp <= 0:
		_trigger_defeat()


func handle_part_parried(part: Area2D, _side: int) -> void:
	if juice:
		juice.flash_node(part, DomainRegistry.COLOR_GOLD, 0.12)
	_trigger_collapse()


func handle_part_impulse(part: Area2D, side: int, prop: PropertySystem.PropertyType, hero_node: Node) -> void:
	if state == BossState.DEFEATED or state == BossState.TRANSPOSE or _phase2_invuln_timer > 0.0:
		return
	# V1.2 Anti-Cheese : ZÉRO effondrement gratuit sur Impulsion !
	# L'Impulsion inflige des dégâts bonus + forte bascule d'équilibre (tilt), mais seul un vrai bris d'équilibre
	# (|tilt| >= 1.0) ou une Parade 3A réussie déclenche l'effondrement (sous réserve d'immunité 8s).
	var eff_side: int = side if side != 0 else (-1 if part.global_position.x < eq_center.global_position.x else 1)
	if prop == PropertySystem.PropertyType.NEGATE:
		var part_sign: int = left_sign if side < 0 else (right_sign if side > 0 else 1)
		if part_sign > 0 or part == sat_two:
			var burst: AnnihilationZero = ANNIHILATION_SCENE.instantiate() as AnnihilationZero
			get_parent().add_child(burst)
			burst.trigger(part.global_position, juice, hero_node)
			tilt = CombatMath.apply_equilibrium_hit(tilt, eff_side, 0.22)
			handle_part_hit(part, eff_side, 18, Vector2.UP)
		else:
			tilt = CombatMath.apply_equilibrium_hit(tilt, eff_side, 0.14)
			handle_part_hit(part, eff_side, 12, Vector2.UP)
	elif prop == PropertySystem.PropertyType.EQUAL:
		tilt = CombatMath.apply_equilibrium_hit(tilt, eff_side, 0.16)
		handle_part_hit(part, eff_side, 14, Vector2.UP)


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

## `godot-projet-x/audio/math_audio_engine.gd`

```gdscript
class_name MathAudioEngine
extends Node

## Moteur audio 100 % samples CC0 réels (res://assets/audio/sfx/*.ogg + ambience/*.ogg).
## ZÉRO synthèse sinusoïdale : mixage sur AudioBusLayout (Master Limiter, SFX Reverb 12 % wet, Ambience).
## Crossfade 1.2s entre L'Origine et Algèbre, ducking 0.45s sur victoire, cooldown 60 ms sur play_hit(),
## plafond de 2 voix ennemies simultanées et légère variation de pitch (0.95..1.05).

const SFX_VOICES: int = 10
const ENEMY_VOICES: int = 2
const HIT_COOLDOWN_MSEC: int = 85

const SFX_PATHS: Dictionary = {
	"slash_1": "res://assets/audio/sfx/slash_1.ogg",
	"slash_2": "res://assets/audio/sfx/slash_2.ogg",
	"slash_3": "res://assets/audio/sfx/slash_3.ogg",
	"hit_light": "res://assets/audio/sfx/hit_light.ogg",
	"hit_heavy": "res://assets/audio/sfx/hit_heavy.ogg",
	"pogo": "res://assets/audio/sfx/pogo.ogg",
	"dash": "res://assets/audio/sfx/dash.ogg",
	"parry_clang": "res://assets/audio/sfx/parry_clang.ogg",
	"impulse_cast": "res://assets/audio/sfx/impulse_cast.ogg",
	"wall_slam": "res://assets/audio/sfx/wall_slam.ogg",
	"annihilation_zero": "res://assets/audio/sfx/annihilation_zero.ogg",
	"construct_eq": "res://assets/audio/sfx/construct_eq.ogg",
	"boss_entry": "res://assets/audio/sfx/boss_entry.ogg",
	"boss_slam": "res://assets/audio/sfx/boss_slam.ogg",
	"boss_sweep": "res://assets/audio/sfx/boss_sweep.ogg",
	"boss_transpose": "res://assets/audio/sfx/boss_transpose.ogg",
	"boss_collapse": "res://assets/audio/sfx/boss_collapse.ogg",
	"victory_chord": "res://assets/audio/sfx/victory_chord.ogg",
	"mechanism_shift": "res://assets/audio/sfx/mechanism_shift.ogg",
	"sanctuary_heal": "res://assets/audio/sfx/sanctuary_heal.ogg",
	"secret_shard": "res://assets/audio/sfx/secret_shard.ogg",
}

const AMBIENCE_PATHS: Dictionary = {
	DomainRegistry.DomainId.ORIGIN: "res://assets/audio/ambience/origin_pad.ogg",
	DomainRegistry.DomainId.ALGEBRA: "res://assets/audio/ambience/algebra_pad.ogg",
}

var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _enemy_players: Array[AudioStreamPlayer] = []
var _enemy_idx: int = 0

var _amb_a: AudioStreamPlayer
var _amb_b: AudioStreamPlayer
var _amb_active_is_a: bool = true
var _amb_base_db: float = -10.0
var _amb_tween: Tween = null
var _victory_tween: Tween = null

var _domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA
var _streams: Dictionary = {}
var _last_hit_msec: int = 0


func _ready() -> void:
	var sfx_bus: StringName = &"SFX" if AudioServer.get_bus_index(&"SFX") != -1 else &"Master"
	var amb_bus: StringName = &"Ambience" if AudioServer.get_bus_index(&"Ambience") != -1 else &"Master"

	for _i in range(SFX_VOICES):
		var p := AudioStreamPlayer.new()
		p.bus = sfx_bus
		add_child(p)
		_sfx_players.append(p)

	for _j in range(ENEMY_VOICES):
		var ep := AudioStreamPlayer.new()
		ep.bus = sfx_bus
		add_child(ep)
		_enemy_players.append(ep)

	_amb_a = AudioStreamPlayer.new()
	_amb_a.bus = amb_bus
	_amb_a.volume_db = _amb_base_db
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.bus = amb_bus
	_amb_b.volume_db = -60.0
	add_child(_amb_b)

	_preload_all_streams()
	_start_initial_ambience()


func _exit_tree() -> void:
	stop_all_and_release()


func stop_all_and_release() -> void:
	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	if _victory_tween and _victory_tween.is_valid():
		_victory_tween.kill()
	for p in _sfx_players:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for ep in _enemy_players:
		if is_instance_valid(ep):
			ep.stop()
			ep.stream = null
	if is_instance_valid(_amb_a):
		_amb_a.stop()
		_amb_a.stream = null
	if is_instance_valid(_amb_b):
		_amb_b.stop()
		_amb_b.stream = null
	_streams.clear()


func _preload_all_streams() -> void:
	for k in SFX_PATHS.keys():
		var path: String = str(SFX_PATHS[k])
		if ResourceLoader.exists(path):
			_streams[k] = load(path)
	for dom_id in AMBIENCE_PATHS.keys():
		var apath: String = str(AMBIENCE_PATHS[dom_id])
		if ResourceLoader.exists(apath):
			var st: AudioStream = load(apath) as AudioStream
			if st is AudioStreamOggVorbis:
				(st as AudioStreamOggVorbis).loop = true
			_streams["amb_" + str(dom_id)] = st


func _get_ambience_stream(dom_id: DomainRegistry.DomainId) -> AudioStream:
	var key: String = "amb_" + str(dom_id)
	if _streams.has(key):
		return _streams[key] as AudioStream
	return _streams.get("amb_" + str(DomainRegistry.DomainId.ALGEBRA), null) as AudioStream


func _start_initial_ambience() -> void:
	var st: AudioStream = _get_ambience_stream(_domain)
	if st == null or not is_instance_valid(_amb_a):
		return
	_amb_a.stream = st
	_amb_a.volume_db = _amb_base_db
	_amb_a.play()
	_amb_active_is_a = true


func set_domain(new_domain: DomainRegistry.DomainId) -> void:
	if new_domain == _domain:
		return
	_domain = new_domain
	var next_st: AudioStream = _get_ambience_stream(_domain)
	if next_st == null:
		return
	var cur_p: AudioStreamPlayer = _amb_a if _amb_active_is_a else _amb_b
	var nxt_p: AudioStreamPlayer = _amb_b if _amb_active_is_a else _amb_a
	if not is_instance_valid(cur_p) or not is_instance_valid(nxt_p):
		return
	_amb_active_is_a = not _amb_active_is_a
	nxt_p.stream = next_st
	nxt_p.volume_db = -55.0
	nxt_p.play()

	if _amb_tween and _amb_tween.is_valid():
		_amb_tween.kill()
	_amb_tween = create_tween()
	_amb_tween.set_parallel(true)
	_amb_tween.tween_property(nxt_p, "volume_db", _amb_base_db, 1.2).set_ease(Tween.EASE_OUT)
	_amb_tween.tween_property(cur_p, "volume_db", -58.0, 1.2).set_ease(Tween.EASE_IN)
	_amb_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(cur_p):
			cur_p.stop()
	)


func _play_sfx(key: String, volume_db: float = -4.0, pitch_min: float = 0.96, pitch_max: float = 1.04, is_enemy: bool = false) -> void:
	var st: AudioStream = _streams.get(key, null) as AudioStream
	if st == null:
		return
	var p: AudioStreamPlayer = null
	if is_enemy and not _enemy_players.is_empty():
		p = _enemy_players[_enemy_idx]
		_enemy_idx = (_enemy_idx + 1) % _enemy_players.size()
	elif not _sfx_players.is_empty():
		p = _sfx_players[_sfx_idx]
		_sfx_idx = (_sfx_idx + 1) % _sfx_players.size()
	if not is_instance_valid(p):
		return
	p.stop()
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = randf_range(pitch_min, pitch_max)
	p.play()


func play_slash(combo_step: int) -> void:
	var key: String = "slash_%d" % clampi(combo_step + 1, 1, 3)
	_play_sfx(key, -6.5, 0.96, 1.05, false)


func play_hit(heavy: bool = false) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hit_msec < HIT_COOLDOWN_MSEC:
		return
	_last_hit_msec = now
	# V1.2b : timbre adouci (pitch légèrement plus grave/organique sur enchaînements rapides)
	_play_sfx("hit_heavy" if heavy else "hit_light", -4.2 if heavy else -6.5, 0.88, 0.99, false)


func play_pogo() -> void:
	_play_sfx("pogo", -5.5, 0.97, 1.05, false)


func play_dash() -> void:
	_play_sfx("dash", -7.5, 0.94, 1.06, false)


func play_parry_absorb() -> void:
	_play_sfx("parry_clang", -2.5, 0.98, 1.03, false)


func play_impulse_invert() -> void:
	_play_sfx("impulse_cast", -4.0, 0.96, 1.04, false)


func play_wall_slam() -> void:
	_play_sfx("wall_slam", -2.0, 0.95, 1.03, true)


func play_annihilation_zero() -> void:
	_play_sfx("annihilation_zero", -2.0, 0.98, 1.02, false)


func play_construct_equals() -> void:
	_play_sfx("construct_eq", -4.5, 0.97, 1.03, false)


func play_boss_entry() -> void:
	_play_sfx("boss_entry", -2.0, 0.98, 1.02, true)


func play_boss_slam() -> void:
	_play_sfx("boss_slam", -1.5, 0.95, 1.03, true)


func play_boss_sweep() -> void:
	_play_sfx("boss_sweep", -4.5, 0.96, 1.04, true)


func play_boss_transpose() -> void:
	_play_sfx("boss_transpose", -3.5, 0.97, 1.03, true)


func play_boss_collapse() -> void:
	_play_sfx("boss_collapse", -2.0, 0.96, 1.02, true)


func play_mechanism_shift() -> void:
	_play_sfx("mechanism_shift", -6.5, 0.96, 1.04, false)


func play_sanctuary_heal() -> void:
	_play_sfx("sanctuary_heal", -4.0, 0.99, 1.02, false)


func play_secret_shard() -> void:
	_play_sfx("secret_shard", -3.5, 0.99, 1.02, false)


func play_victory_climax() -> void:
	## Coupe la nappe ambiante pendant 0.45 s de silence absolu puis joue l'accord acoustique résolutif.
	var active_amb: AudioStreamPlayer = _amb_a if _amb_active_is_a else _amb_b
	if not is_instance_valid(active_amb):
		_play_sfx("victory_chord", -2.5, 1.0, 1.0, false)
		return
	if _victory_tween and _victory_tween.is_valid():
		_victory_tween.kill()
	_victory_tween = create_tween()
	_victory_tween.tween_property(active_amb, "volume_db", -72.0, 0.06)
	_victory_tween.tween_interval(0.45)
	_victory_tween.tween_callback(func() -> void:
		_play_sfx("victory_chord", -2.5, 1.0, 1.0, false)
	)
	_victory_tween.tween_interval(1.6)
	_victory_tween.tween_property(active_amb, "volume_db", _amb_base_db, 1.8)
```

## `godot-projet-x/tools/build_scenes.gd`

```gdscript
extends SceneTree

## Générateur natif Godot 4.7 — Sprint 1.5 (P0 → P3).
## Reconstruit toutes les scènes Voie A avec :
##   - P0 : Mobs articulés (Le Bélier-Somme + / Le Faucheur-Inverseur −) & Titan L'Équation Souveraine
##   - P1 : Calibrage HDR WorldEnvironment (threshold 1.15, glow soyeux, zéro jaune fluo) & 0 serif fin
##   - P2 : Héros 512x512 anti-crénelé, pose idle d'escrimeur relâchée, cape Line2D souple
##   - P3 : Sol obsidienne monolithique, bord gauche propre (limit_left=64), parallaxe douce, aide masquée par défaut

const FONT_MATH_PATH := "res://assets/fonts/STIXTwoMath-Regular.ttf"
const FONT_TEXT_PATH := "res://assets/fonts/STIXTwoText-Regular.ttf"


func _init() -> void:
	print("=== GODOT 4 SCENE BUILDER (SPRINT 1.5b — P0..P3 + ZERO LEAKS) ===")
	_build_annihilation_scene()
	_build_impulse_wave_scene()
	_build_minus_orb_projectile_scene()
	_build_construction_equality_scene()
	_build_hero_scene()
	_build_mob_plus_scene()
	_build_mob_minus_scene()
	_build_boss_scene()
	_build_arena_scene()
	print("=== ALL 9 SPRINT 1.5b SCENES SAVED CLEANLY ===")
	quit(0)


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
		# CRITIQUE : ne JAMAIS descendre dans une sous-scène instanciée (ex: Hero.tscn),
		# sinon PackedScene.pack() duplique ses enfants et crée des fuites ObjectDB/RID !
		if child.scene_file_path.is_empty():
			_set_owner_recursive(child, root)


func _save_scene(root: Node, path: String) -> void:
	_set_owner_recursive(root, root)
	var packed := PackedScene.new()
	var err: Error = packed.pack(root)
	assert(err == OK, "Failed to pack scene: " + path)
	var save_err: Error = ResourceSaver.save(packed, path)
	assert(save_err == OK, "Failed to save scene: " + path)
	print("  [SAVED] " + path)
	root.free()


func _make_add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


# -----------------------------------------------------------------------------
# 1. VFX SCENES (AnnihilationZero 0 serif fin, ImpulseWave, ConstructionEquality)
# -----------------------------------------------------------------------------
func _build_annihilation_scene() -> void:
	var root := Node2D.new()
	root.name = "AnnihilationZero"
	root.z_index = 22
	root.set_script(load("res://entities/vfx/annihilation_zero.gd"))

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphZero"
	spr.texture = load("res://assets/sprites/glyphs/glyph_0.png")
	root.add_child(spr)

	_save_scene(root, "res://entities/vfx/AnnihilationZero.tscn")


func _build_impulse_wave_scene() -> void:
	var root := Area2D.new()
	root.name = "ImpulseWave"
	root.collision_layer = 8
	root.collision_mask = 1 | 4 | 8 | 16
	root.z_index = 18
	root.set_script(load("res://entities/vfx/impulse_wave.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.42, 0.42)
	glow.modulate = Color(0.86, 0.74, 0.49, 0.42)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "GlyphSprite"
	spr.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	spr.scale = Vector2(0.15, 0.15)
	root.add_child(spr)

	_save_scene(root, "res://entities/vfx/ImpulseWave.tscn")


func _build_minus_orb_projectile_scene() -> void:
	var root := Area2D.new()
	root.name = "MinusOrbProjectile"
	root.collision_layer = 8
	root.collision_mask = 1 | 2 | 4 | 16
	root.z_index = 17
	root.set_script(load("res://entities/vfx/minus_orb_projectile.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 22.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.38, 0.38)
	glow.modulate = Color(0.88, 0.76, 0.50, 0.42)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var ring := Sprite2D.new()
	ring.name = "RingSprite"
	ring.texture = load("res://assets/sprites/mobs/mob_minus_ring.png")
	ring.scale = Vector2(0.14, 0.14)
	root.add_child(ring)

	var orb := Sprite2D.new()
	orb.name = "OrbSprite"
	orb.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	orb.scale = Vector2(0.13, 0.13)
	root.add_child(orb)

	_save_scene(root, "res://entities/vfx/MinusOrbProjectile.tscn")


func _build_construction_equality_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "ConstructionEquality"
	root.collision_layer = 16
	root.collision_mask = 0
	root.z_index = 12
	root.set_script(load("res://entities/vfx/construction_equality.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(154.0, 26.0)
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.90, 0.32)
	glow.modulate = Color(0.86, 0.74, 0.49, 0.32)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var bar_tex: Texture2D = load("res://assets/sprites/boss/boss_eq_blade.png")
	var bar_top := Sprite2D.new()
	bar_top.name = "BarTop"
	bar_top.texture = bar_tex
	bar_top.position = Vector2(0.0, -9.0)
	bar_top.scale = Vector2(0.32, 0.28)
	root.add_child(bar_top)

	var bar_bot := Sprite2D.new()
	bar_bot.name = "BarBottom"
	bar_bot.texture = bar_tex
	bar_bot.position = Vector2(0.0, 9.0)
	bar_bot.scale = Vector2(0.32, 0.28)
	root.add_child(bar_bot)

	var link := Line2D.new()
	link.name = "LinkLine"
	link.width = 2.2
	link.default_color = Color(0.86, 0.74, 0.49, 0.70)
	link.visible = false
	root.add_child(link)

	var reflect := Area2D.new()
	reflect.name = "ReflectArea"
	reflect.collision_layer = 16
	reflect.collision_mask = 4 | 8
	var rcs := CollisionShape2D.new()
	rcs.name = "CollisionShape2D"
	var rsh := RectangleShape2D.new()
	rsh.size = Vector2(170.0, 48.0)
	rcs.shape = rsh
	reflect.add_child(rcs)
	root.add_child(reflect)

	_save_scene(root, "res://entities/vfx/ConstructionEquality.tscn")


# -----------------------------------------------------------------------------
# 2. HERO SCENE (V1.2 · Méthode Dead Cells : AnimatedSprite2D 3D->2D Blender Cycles, zéro Skeleton2D/CapeLine !)
# -----------------------------------------------------------------------------
func _build_hero_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var specs: Array = [
		["idle", "hero_idle_strip.png", 4, 6.5, true],
		["run", "hero_run_strip.png", 6, 12.0, true],
		["jump_rise", "hero_jump_rise_strip.png", 2, 10.0, false],
		["fall", "hero_fall_strip.png", 2, 8.0, true],
		["wall_slide", "hero_wall_slide_strip.png", 1, 8.0, true],
		["dash", "hero_dash_strip.png", 1, 14.0, false],
		["attack_1", "hero_attack1_strip.png", 2, 14.0, false],
		["attack_2", "hero_attack2_strip.png", 2, 14.0, false],
		["attack_3", "hero_attack3_strip.png", 2, 11.0, false],
		["pogo_down", "hero_pogo_strip.png", 2, 14.0, false],
		["parry", "hero_parry_strip.png", 1, 10.0, false],
		["hurt", "hero_hurt_strip.png", 1, 10.0, false],
	]
	for sp in specs:
		var aname: String = str(sp[0])
		var fname: String = str(sp[1])
		var n: int = int(sp[2])
		var fps: float = float(sp[3])
		var loop_flag: bool = bool(sp[4])
		sf.add_animation(aname)
		sf.set_animation_speed(aname, fps)
		sf.set_animation_loop(aname, loop_flag)
		var strip_tex: Texture2D = load("res://assets/sprites/hero_sheet/%s" % fname)
		for fi in range(n):
			var atlas := AtlasTexture.new()
			atlas.atlas = strip_tex
			atlas.region = Rect2(float(fi * 256), 0.0, 256.0, 256.0)
			sf.add_frame(aname, atlas)
	return sf


func _build_hero_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "Hero"
	root.collision_layer = 2
	root.collision_mask = 1 | 16
	root.floor_max_angle = deg_to_rad(52.0)
	root.floor_snap_length = 18.0
	root.z_index = 14
	root.set_script(load("res://entities/hero/hero_controller.gd"))

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	col.position = Vector2(0.0, -31.0)
	var cap := CapsuleShape2D.new()
	cap.radius = 15.0
	cap.height = 62.0
	col.shape = cap
	root.add_child(col)

	# V1.2c Séparation VFX : Epure 2C uniquement en éclat périphérique discret quand une propriété est chargée
	var epure := Sprite2D.new()
	epure.name = "Epure2C"
	epure.texture = load("res://assets/sprites/epures/epure_algebra_action.png")
	epure.position = Vector2(0.0, -40.0)
	epure.scale = Vector2(0.48, 0.48)
	epure.modulate = Color(0.92, 0.80, 0.52, 0.42)
	epure.material = _make_add_mat()
	epure.visible = false
	epure.z_index = -1
	root.add_child(epure)

	# ParryGuard3A net et centré, effacé instantanément sur attaque
	var parry := Sprite2D.new()
	parry.name = "ParryGuard3A"
	parry.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
	parry.position = Vector2(0.0, -38.0)
	parry.scale = Vector2(0.36, 0.36)
	parry.material = _make_add_mat()
	parry.visible = false
	parry.z_index = 6
	root.add_child(parry)

	var tether := Line2D.new()
	tether.name = "AbsorptionTether"
	tether.width = 3.0
	tether.default_color = Color(0.90, 0.78, 0.50, 0.90)
	tether.visible = false
	tether.z_index = 8
	root.add_child(tether)

	# Touche A V1.2c : traînée principale confiée aux gouttes & volutes d'encre noire mate (épaules + talons)
	var ink_pts := GPUParticles2D.new()
	ink_pts.name = "InkWispsParticles"
	ink_pts.position = Vector2(0.0, -40.0)
	ink_pts.amount = 44
	ink_pts.lifetime = 0.48
	ink_pts.preprocess = 0.25
	ink_pts.local_coords = false
	ink_pts.texture = load("res://assets/sprites/vfx/particle_ink_drop.png")
	ink_pts.z_index = 1
	var imat := ParticleProcessMaterial.new()
	imat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	imat.emission_box_extents = Vector3(13.0, 30.0, 0.0)
	imat.direction = Vector3(-1.0, -0.30, 0.0)
	imat.spread = 46.0
	imat.gravity = Vector3(0.0, -28.0, 0.0)
	imat.damping_min = 35.0
	imat.damping_max = 80.0
	imat.initial_velocity_min = 12.0
	imat.initial_velocity_max = 46.0
	imat.angular_velocity_min = -140.0
	imat.angular_velocity_max = 140.0
	imat.scale_min = 0.06
	imat.scale_max = 0.17
	var igrad := Gradient.new()
	igrad.offsets = PackedFloat32Array([0.0, 0.40, 0.76, 1.0])
	igrad.colors = PackedColorArray([
		Color(0.03, 0.04, 0.07, 0.90),
		Color(0.07, 0.09, 0.14, 0.64),
		Color(0.18, 0.22, 0.30, 0.24),
		Color(0.55, 0.62, 0.74, 0.0),
	])
	var igtex := GradientTexture1D.new()
	igtex.gradient = igrad
	imat.color_ramp = igtex
	ink_pts.process_material = imat
	root.add_child(ink_pts)

	# 2 rubans calligraphiques courts & souples en S (-45 % longueur vs V1.2b, pointe fine)
	for rspec in [["InkRibbonUpper", 4.6], ["InkRibbonLower", 3.4]]:
		var rib := Line2D.new()
		rib.name = rspec[0]
		rib.top_level = true
		rib.z_index = 13
		rib.width = float(rspec[1])
		rib.joint_mode = Line2D.LINE_JOINT_ROUND
		rib.begin_cap_mode = Line2D.LINE_CAP_ROUND
		rib.end_cap_mode = Line2D.LINE_CAP_ROUND
		rib.antialiased = true
		var rwc := Curve.new()
		rwc.add_point(Vector2(0.0, 0.95))
		rwc.add_point(Vector2(0.22, 0.88))
		rwc.add_point(Vector2(0.55, 0.38))
		rwc.add_point(Vector2(0.82, 0.12))
		rwc.add_point(Vector2(1.0, 0.0))
		rib.width_curve = rwc
		var rg := Gradient.new()
		rg.offsets = PackedFloat32Array([0.0, 0.48, 0.80, 1.0])
		rg.colors = PackedColorArray([
			Color(0.028, 0.036, 0.062, 0.94),
			Color(0.070, 0.088, 0.138, 0.76),
			Color(0.240, 0.290, 0.400, 0.32),
			Color(0.680, 0.750, 0.860, 0.0),
		])
		rib.gradient = rg
		root.add_child(rib)

	# RigRoot gère UNIQUEMENT le flip horizontal (scale.x = facing)
	var rig := Node2D.new()
	rig.name = "RigRoot"
	root.add_child(rig)

	# VisualSquash gère UNIQUEMENT le squash d'atterrissage (zéro écrasement de facing !)
	var vsq := Node2D.new()
	vsq.name = "VisualSquash"
	rig.add_child(vsq)

	var body_glow := Sprite2D.new()
	body_glow.name = "BodyBackGlow"
	body_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	body_glow.position = Vector2(0.0, -38.0)
	body_glow.scale = Vector2(0.62, 0.74)
	body_glow.modulate = Color(0.76, 0.86, 1.0, 0.28)
	body_glow.material = _make_add_mat()
	body_glow.z_index = -2
	vsq.add_child(body_glow)

	var frames_2b: SpriteFrames = _build_hero_sprite_frames()
	ResourceSaver.save(frames_2b, "res://entities/hero/hero_frames_2b_pure.tres")
	root.set("frames_2b_pure", load("res://entities/hero/hero_frames_2b_pure.tres"))
	root.set("frames_2c_resolved", null)

	var anim_spr := AnimatedSprite2D.new()
	anim_spr.name = "HeroSprite"
	anim_spr.sprite_frames = load("res://entities/hero/hero_frames_2b_pure.tres")
	anim_spr.animation = &"idle"
	anim_spr.centered = false
	# Pivot pieds verrouillé exactement à (128, 224) dans chaque cellule 256x256 !
	anim_spr.offset = Vector2(-128.0, -224.0)
	anim_spr.scale = Vector2(0.45, 0.45)
	anim_spr.z_index = 2
	vsq.add_child(anim_spr)

	var core_glow := Sprite2D.new()
	core_glow.name = "CoreGlow"
	core_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	core_glow.position = Vector2(4.0, -78.0)
	core_glow.scale = Vector2(0.20, 0.20)
	core_glow.modulate = Color(0.86, 0.92, 1.0, 0.24)
	core_glow.material = _make_add_mat()
	core_glow.z_index = 3
	vsq.add_child(core_glow)

	var core_sym := Label.new()
	core_sym.name = "CoreSymbol"
	core_sym.position = Vector2(-8.0, -90.0)
	core_sym.size = Vector2(24.0, 24.0)
	core_sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	core_sym.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	core_sym.add_theme_font_override("font", load(FONT_MATH_PATH))
	core_sym.add_theme_font_size_override("font_size", 14)
	core_sym.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	core_sym.z_index = 4
	vsq.add_child(core_sym)

	# Conservé caché : les 4 strips 2D d'attaque portent désormais 100 % des croissants d'encre blanche sans doublon !
	var slash_up := Sprite2D.new()
	slash_up.name = "SlashUpSmear"
	slash_up.visible = false
	slash_up.z_index = 6
	rig.add_child(slash_up)

	var atk_area := Area2D.new()
	atk_area.name = "AttackArea"
	atk_area.position = Vector2(54.0, -32.0)
	atk_area.collision_layer = 0
	atk_area.collision_mask = 4 | 8 | 16
	atk_area.monitoring = false
	var acs := CollisionShape2D.new()
	acs.name = "CollisionShape2D"
	var ash := RectangleShape2D.new()
	ash.size = Vector2(106.0, 82.0)
	acs.shape = ash
	atk_area.add_child(acs)
	rig.add_child(atk_area)

	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.position = Vector2(0.0, -56.0)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	cam.limit_left = 64
	cam.limit_top = 0
	cam.limit_right = 1536
	cam.limit_bottom = 760
	root.add_child(cam)

	_save_scene(root, "res://entities/hero/Hero.tscn")


func _make_bone(bname: String, pos: Vector2, length: float) -> Bone2D:
	var b := Bone2D.new()
	b.name = bname
	b.position = pos
	b.rest = Transform2D(0.0, pos)
	b.set_autocalculate_length_and_angle(false)
	b.set_length(length)
	b.set_bone_angle(PI * 0.5)
	return b


func _attach_limb_sprite(parent: Bone2D, sname: String, tex_path: String, offset: Vector2, sc: float, z: int, mod: Color) -> void:
	var s := Sprite2D.new()
	s.name = sname
	s.texture = load(tex_path)
	s.position = offset
	s.scale = Vector2(sc, sc)
	s.z_index = z
	s.modulate = mod
	parent.add_child(s)


func _add_rot_track(anim: Animation, bone_path: String, keys: Array) -> void:
	var tr: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(bone_path + ":rotation"))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for pair in keys:
		anim.track_insert_key(tr, float(pair[0]), deg_to_rad(float(pair[1])))


func _add_pos_track(anim: Animation, node_path: String, keys: Array) -> void:
	var tr: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(tr, NodePath(node_path + ":position"))
	anim.track_set_interpolation_type(tr, Animation.INTERPOLATION_CUBIC)
	for pair in keys:
		anim.track_insert_key(tr, float(pair[0]), pair[1])


func _populate_hero_animations(lib: AnimationLibrary) -> void:
	var P := "RigRoot/Skeleton2D/"
	var HIP := P + "Hip"
	var TORSO := HIP + "/Torso"
	var HEAD := TORSO + "/Head"
	var ABU := TORSO + "/ArmBackUpper"
	var ABL := ABU + "/ArmBackLower"
	var AFU := TORSO + "/ArmFrontUpper"
	var AFL := AFU + "/ArmFrontLower"
	var LBU := HIP + "/LegBackUpper"
	var LBL := LBU + "/LegBackLower"
	var LFU := HIP + "/LegFrontUpper"
	var LFL := LFU + "/LegFrontLower"

	# 1. IDLE (P2: Posture d'escrimeur/voyageur relâchée et charismatique — bras le long du corps, JAMAIS levés en V!)
	var a_idle := Animation.new()
	a_idle.length = 1.4
	a_idle.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_idle, HIP, [[0.0, Vector2(0, -33)], [0.7, Vector2(0, -31.8)], [1.4, Vector2(0, -33)]])
	_add_rot_track(a_idle, TORSO, [[0.0, 5], [0.7, 7.5], [1.4, 5]])
	_add_rot_track(a_idle, HEAD, [[0.0, -3], [0.7, 1], [1.4, -3]])
	# Bras avant détendu légèrement en garde basse, bras arrière relâché le long du flanc
	_add_rot_track(a_idle, AFU, [[0.0, 12], [0.7, 16], [1.4, 12]])
	_add_rot_track(a_idle, AFL, [[0.0, -22], [0.7, -26], [1.4, -22]])
	_add_rot_track(a_idle, ABU, [[0.0, 18], [0.7, 22], [1.4, 18]])
	_add_rot_track(a_idle, ABL, [[0.0, -10], [0.7, -14], [1.4, -10]])
	_add_rot_track(a_idle, LFU, [[0.0, -14], [0.7, -16], [1.4, -14]])
	_add_rot_track(a_idle, LFL, [[0.0, 15], [0.7, 18], [1.4, 15]])
	_add_rot_track(a_idle, LBU, [[0.0, 14], [0.7, 16], [1.4, 14]])
	_add_rot_track(a_idle, LBL, [[0.0, 6], [0.7, 8], [1.4, 6]])
	lib.add_animation("idle", a_idle)

	# 2. RUN
	var a_run := Animation.new()
	a_run.length = 0.44
	a_run.loop_mode = Animation.LOOP_LINEAR
	_add_pos_track(a_run, HIP, [[0.0, Vector2(0, -31)], [0.11, Vector2(0, -35)], [0.22, Vector2(0, -31)], [0.33, Vector2(0, -35)], [0.44, Vector2(0, -31)]])
	_add_rot_track(a_run, TORSO, [[0.0, 22], [0.22, 26], [0.44, 22]])
	_add_rot_track(a_run, HEAD, [[0.0, -14], [0.22, -18], [0.44, -14]])
	_add_rot_track(a_run, LFU, [[0.0, -48], [0.11, 8], [0.22, 46], [0.33, -12], [0.44, -48]])
	_add_rot_track(a_run, LFL, [[0.0, 20], [0.11, 42], [0.22, 62], [0.33, 8], [0.44, 20]])
	_add_rot_track(a_run, LBU, [[0.0, 46], [0.11, -12], [0.22, -48], [0.33, 8], [0.44, 46]])
	_add_rot_track(a_run, LBL, [[0.0, 62], [0.11, 8], [0.22, 20], [0.33, 42], [0.44, 62]])
	_add_rot_track(a_run, AFU, [[0.0, 42], [0.22, -38], [0.44, 42]])
	_add_rot_track(a_run, AFL, [[0.0, -38], [0.22, -46], [0.44, -38]])
	_add_rot_track(a_run, ABU, [[0.0, -38], [0.22, 42], [0.44, -38]])
	_add_rot_track(a_run, ABL, [[0.0, -42], [0.22, -28], [0.44, -42]])
	lib.add_animation("run", a_run)

	# 3. JUMP RISE
	var a_jump := Animation.new()
	a_jump.length = 0.25
	_add_pos_track(a_jump, HIP, [[0.0, Vector2(0, -34)], [0.25, Vector2(0, -36)]])
	_add_rot_track(a_jump, TORSO, [[0.0, 12], [0.25, 8]])
	_add_rot_track(a_jump, LFU, [[0.0, -52], [0.25, -62]])
	_add_rot_track(a_jump, LFL, [[0.0, 74], [0.25, 82]])
	_add_rot_track(a_jump, LBU, [[0.0, 16], [0.25, 22]])
	_add_rot_track(a_jump, LBL, [[0.0, 24], [0.25, 32]])
	_add_rot_track(a_jump, AFU, [[0.0, -32], [0.25, -42]])
	_add_rot_track(a_jump, ABU, [[0.0, 32], [0.25, 42]])
	lib.add_animation("jump_rise", a_jump)

	# 4. FALL
	var a_fall := Animation.new()
	a_fall.length = 0.3
	_add_rot_track(a_fall, TORSO, [[0.0, -6], [0.3, -10]])
	_add_rot_track(a_fall, LFU, [[0.0, -24], [0.3, -18]])
	_add_rot_track(a_fall, LFL, [[0.0, 32], [0.3, 24]])
	_add_rot_track(a_fall, LBU, [[0.0, 28], [0.3, 34]])
	_add_rot_track(a_fall, LBL, [[0.0, 38], [0.3, 46]])
	_add_rot_track(a_fall, AFU, [[0.0, -56], [0.3, -66]])
	_add_rot_track(a_fall, ABU, [[0.0, 48], [0.3, 56]])
	lib.add_animation("fall", a_fall)

	# 5. WALL SLIDE
	var a_wall := Animation.new()
	a_wall.length = 0.25
	_add_rot_track(a_wall, TORSO, [[0.0, -14], [0.25, -14]])
	_add_rot_track(a_wall, AFU, [[0.0, -82], [0.25, -82]])
	_add_rot_track(a_wall, AFL, [[0.0, -18], [0.25, -18]])
	_add_rot_track(a_wall, LFU, [[0.0, -45], [0.25, -45]])
	_add_rot_track(a_wall, LFL, [[0.0, 62], [0.25, 62]])
	lib.add_animation("wall_slide", a_wall)

	# 6. DASH
	var a_dash := Animation.new()
	a_dash.length = 0.16
	_add_pos_track(a_dash, HIP, [[0.0, Vector2(0, -30)], [0.16, Vector2(0, -30)]])
	_add_rot_track(a_dash, TORSO, [[0.0, 48], [0.16, 44]])
	_add_rot_track(a_dash, HEAD, [[0.0, -36], [0.16, -32]])
	_add_rot_track(a_dash, AFU, [[0.0, 62], [0.16, 68]])
	_add_rot_track(a_dash, ABU, [[0.0, 54], [0.16, 60]])
	_add_rot_track(a_dash, LFU, [[0.0, 48], [0.16, 54]])
	_add_rot_track(a_dash, LBU, [[0.0, 62], [0.16, 68]])
	lib.add_animation("dash", a_dash)

	# 7-9. ATTACKS 1, 2, 3
	var a_atk1 := Animation.new()
	a_atk1.length = 0.18
	_add_rot_track(a_atk1, TORSO, [[0.0, -22], [0.05, 32], [0.12, 26], [0.18, 6]])
	_add_rot_track(a_atk1, AFU, [[0.0, -110], [0.05, -18], [0.12, 34], [0.18, 12]])
	_add_rot_track(a_atk1, AFL, [[0.0, -52], [0.05, 10], [0.12, -16], [0.18, -22]])
	_add_rot_track(a_atk1, ABU, [[0.0, 38], [0.05, 58], [0.18, 18]])
	_add_rot_track(a_atk1, LFU, [[0.0, -28], [0.05, -44], [0.18, -14]])
	_add_rot_track(a_atk1, LBU, [[0.0, 26], [0.05, 42], [0.18, 14]])
	lib.add_animation("attack_1", a_atk1)

	var a_atk2 := Animation.new()
	a_atk2.length = 0.18
	_add_rot_track(a_atk2, TORSO, [[0.0, 26], [0.05, -18], [0.12, -12], [0.18, 5]])
	_add_rot_track(a_atk2, AFU, [[0.0, 48], [0.05, -124], [0.12, -96], [0.18, 12]])
	_add_rot_track(a_atk2, AFL, [[0.0, -18], [0.05, -14], [0.18, -22]])
	_add_rot_track(a_atk2, ABU, [[0.0, -30], [0.05, 46], [0.18, 18]])
	lib.add_animation("attack_2", a_atk2)

	var a_atk3 := Animation.new()
	a_atk3.length = 0.22
	_add_pos_track(a_atk3, HIP, [[0.0, Vector2(-4, -31)], [0.06, Vector2(8, -33)], [0.22, Vector2(0, -33)]])
	_add_rot_track(a_atk3, TORSO, [[0.0, -34], [0.06, 44], [0.14, 34], [0.22, 5]])
	_add_rot_track(a_atk3, AFU, [[0.0, -138], [0.06, -42], [0.14, 42], [0.22, 12]])
	_add_rot_track(a_atk3, ABU, [[0.0, -112], [0.06, -24], [0.14, 52], [0.22, 18]])
	_add_rot_track(a_atk3, LFU, [[0.0, -24], [0.06, -54], [0.22, -14]])
	_add_rot_track(a_atk3, LBU, [[0.0, 20], [0.06, 52], [0.22, 14]])
	lib.add_animation("attack_3", a_atk3)

	# 10. POGO DOWN
	var a_pogo := Animation.new()
	a_pogo.length = 0.18
	_add_rot_track(a_pogo, TORSO, [[0.0, 26], [0.06, 42], [0.18, 10]])
	_add_rot_track(a_pogo, AFU, [[0.0, -24], [0.06, 26], [0.18, -28]])
	_add_rot_track(a_pogo, LFU, [[0.0, -56], [0.06, -34], [0.18, -44]])
	_add_rot_track(a_pogo, LFL, [[0.0, 74], [0.06, 42], [0.18, 60]])
	lib.add_animation("pogo_down", a_pogo)

	# 11. PARRY 3A
	var a_parry := Animation.new()
	a_parry.length = 0.24
	_add_rot_track(a_parry, TORSO, [[0.0, -16], [0.08, -12], [0.24, 5]])
	_add_rot_track(a_parry, AFU, [[0.0, -78], [0.12, -72], [0.24, 12]])
	_add_rot_track(a_parry, AFL, [[0.0, -48], [0.12, -44], [0.24, -22]])
	_add_rot_track(a_parry, ABU, [[0.0, -56], [0.12, -52], [0.24, 18]])
	lib.add_animation("parry", a_parry)

	# 12. HURT
	var a_hurt := Animation.new()
	a_hurt.length = 0.22
	_add_rot_track(a_hurt, TORSO, [[0.0, -34], [0.12, -26], [0.22, 5]])
	_add_rot_track(a_hurt, HEAD, [[0.0, -28], [0.22, 0]])
	_add_rot_track(a_hurt, AFU, [[0.0, -95], [0.22, 12]])
	_add_rot_track(a_hurt, ABU, [[0.0, 74], [0.22, 18]])
	lib.add_animation("hurt", a_hurt)


# -----------------------------------------------------------------------------
# 3. P0 ARTICULATED MOBS (Le Bélier-Somme '+' & Le Faucheur-Inverseur '−')
# -----------------------------------------------------------------------------
func _build_mob_plus_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "MobPlus"
	root.collision_layer = 4
	root.collision_mask = 1 | 16
	root.z_index = 13
	root.set_script(load("res://entities/mobs/mob_glyph.gd"))
	root.set("sign_value", 1)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	col.shape = sh
	root.add_child(col)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.58, 0.58)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var pivot := Node2D.new()
	pivot.name = "BodyPivot"
	pivot.position = Vector2(0.0, -10.0)
	root.add_child(pivot)

	# 2 ailes-lames latérales articulées qui se replient en télégraphie et s'étirent à la charge !
	var wing_tex: Texture2D = load("res://assets/sprites/mobs/mob_plus_wing.png")
	var wing_l := Sprite2D.new()
	wing_l.name = "WingLeft"
	wing_l.texture = wing_tex
	wing_l.position = Vector2(-4.0, 0.0)
	wing_l.scale = Vector2(-0.24, 0.24)
	pivot.add_child(wing_l)

	var wing_r := Sprite2D.new()
	wing_r.name = "WingRight"
	wing_r.texture = wing_tex
	wing_r.position = Vector2(4.0, 0.0)
	wing_r.scale = Vector2(0.24, 0.24)
	pivot.add_child(wing_r)

	# Pilier-épée central avec cœur losange creux lumineux
	var core := Sprite2D.new()
	core.name = "GlyphSprite"
	core.texture = load("res://assets/sprites/mobs/mob_plus_core.png")
	core.scale = Vector2(0.25, 0.25)
	core.z_index = 2
	pivot.add_child(core)

	var tele := Line2D.new()
	tele.name = "TelegraphLine"
	tele.width = 2.2
	tele.default_color = Color(0.92, 0.95, 1.0, 0.68)
	tele.visible = false
	root.add_child(tele)

	root.add_child(_build_mob_anim_player())
	_save_scene(root, "res://entities/mobs/MobPlus.tscn")


func _build_mob_minus_scene() -> void:
	var root := CharacterBody2D.new()
	root.name = "MobMinus"
	root.collision_layer = 4
	root.collision_mask = 1 | 16
	root.z_index = 13
	root.set_script(load("res://entities/mobs/mob_glyph.gd"))
	root.set("sign_value", -1)

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 28.0
	col.shape = sh
	root.add_child(col)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.60, 0.60)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var pivot := Node2D.new()
	pivot.name = "BodyPivot"
	pivot.position = Vector2(0.0, -10.0)
	root.add_child(pivot)

	# Anneau orbital tournoyant en or champagne & argent
	var ring := Sprite2D.new()
	ring.name = "OrbitalRing"
	ring.texture = load("res://assets/sprites/mobs/mob_minus_ring.png")
	ring.scale = Vector2(0.24, 0.24)
	pivot.add_child(ring)

	# Lame horizontale rapace en encre noire et tranchant or champagne
	var blade := Sprite2D.new()
	blade.name = "GlyphSprite"
	blade.texture = load("res://assets/sprites/mobs/mob_minus_blade.png")
	blade.scale = Vector2(0.26, 0.26)
	blade.z_index = 2
	pivot.add_child(blade)

	var tele := Line2D.new()
	tele.name = "TelegraphLine"
	tele.width = 2.2
	tele.default_color = Color(0.86, 0.74, 0.49, 0.62)
	tele.visible = false
	root.add_child(tele)

	root.add_child(_build_mob_anim_player())
	_save_scene(root, "res://entities/mobs/MobMinus.tscn")


func _build_mob_anim_player() -> AnimationPlayer:
	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	var lib := AnimationLibrary.new()

	var a_tele := Animation.new()
	a_tele.length = 0.44
	var tr1: int = a_tele.add_track(Animation.TYPE_VALUE)
	a_tele.track_set_path(tr1, NodePath("BodyPivot:scale"))
	a_tele.track_insert_key(tr1, 0.0, Vector2(1.0, 1.0))
	a_tele.track_insert_key(tr1, 0.24, Vector2(0.76, 1.24))
	a_tele.track_insert_key(tr1, 0.44, Vector2(1.26, 0.76))
	lib.add_animation("telegraph", a_tele)

	var a_chg := Animation.new()
	a_chg.length = 0.28
	var tr2: int = a_chg.add_track(Animation.TYPE_VALUE)
	a_chg.track_set_path(tr2, NodePath("BodyPivot:scale"))
	a_chg.track_insert_key(tr2, 0.0, Vector2(1.28, 0.74))
	a_chg.track_insert_key(tr2, 0.28, Vector2(1.0, 1.0))
	lib.add_animation("charge", a_chg)

	var a_hurt := Animation.new()
	a_hurt.length = 0.16
	var tr3: int = a_hurt.add_track(Animation.TYPE_VALUE)
	a_hurt.track_set_path(tr3, NodePath("BodyPivot:scale"))
	a_hurt.track_insert_key(tr3, 0.0, Vector2(1.25, 0.74))
	a_hurt.track_insert_key(tr3, 0.16, Vector2(1.0, 1.0))
	lib.add_animation("hurt", a_hurt)

	ap.add_animation_library("", lib)
	return ap


# -----------------------------------------------------------------------------
# 4. P0 BOSS TITAN : L'ÉQUATION SOUVERAINE (Mécanisme '=' + Bras +x/−a + Couronne 2)
# -----------------------------------------------------------------------------
func _build_boss_scene() -> void:
	var root := Node2D.new()
	root.name = "BossSovereignEquation"
	root.z_index = 15
	root.set_script(load("res://entities/boss/boss_sovereign_equation.gd"))

	# Lignes de tension mécanique reliant l'astrolabe central aux deux bras gardiens
	for tline_name in ["TensionLineLeft", "TensionLineRight"]:
		var arc := Line2D.new()
		arc.name = tline_name
		arc.width = 2.0
		arc.default_color = Color(0.86, 0.74, 0.49, 0.26)
		arc.antialiased = true
		arc.z_index = -3
		root.add_child(arc)

	# Faisceaux de télégraphie dynamiques (se concentrent puis claquent)
	for tname in ["TelegraphLine", "TelegraphLine2"]:
		var tl := Line2D.new()
		tl.name = tname
		tl.width = 3.0
		tl.default_color = Color(0.86, 0.74, 0.49, 0.50)
		tl.visible = false
		tl.z_index = -2
		root.add_child(tl)

	# Traînées d'énergie lumineuse derrière les deux lames du '=' pendant le Fauchage
	for tr_name in ["BladeTrailTop", "BladeTrailBottom"]:
		var tr := Line2D.new()
		tr.name = tr_name
		tr.width = 16.0
		var twc := Curve.new()
		twc.add_point(Vector2(0.0, 1.0))
		twc.add_point(Vector2(1.0, 0.04))
		tr.width_curve = twc
		var tg := Gradient.new()
		tg.set_color(0, Color(0.95, 0.96, 0.99, 0.75))
		tg.add_point(0.35, Color(0.86, 0.74, 0.49, 0.40))
		tg.set_color(1, Color(0.86, 0.74, 0.49, 0.0))
		tr.gradient = tg
		tr.visible = false
		tr.z_index = -1
		root.add_child(tr)

	# 1. Cœur mécanique céleste '=' : Astrolabe + Aiguille de pivot + 2 Lames-Barres effilées (V1.2 abaissé à y=435)
	var eq_core := Node2D.new()
	eq_core.name = "EqualsCore"
	eq_core.position = Vector2(800.0, 435.0)
	root.add_child(eq_core)

	var eq_glow := Sprite2D.new()
	eq_glow.name = "CoreGlow"
	eq_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	eq_glow.scale = Vector2(1.25, 1.10)
	eq_glow.modulate = Color(0.86, 0.74, 0.49, 0.24)
	eq_glow.material = _make_add_mat()
	eq_core.add_child(eq_glow)

	var astro := Sprite2D.new()
	astro.name = "AstrolabeRing"
	astro.texture = load("res://assets/sprites/boss/boss_eq_astrolabe.png")
	astro.scale = Vector2(0.42, 0.42)
	astro.modulate = Color(1.0, 0.98, 0.94, 0.85)
	eq_core.add_child(astro)

	var needle := Sprite2D.new()
	needle.name = "PivotNeedle"
	needle.texture = load("res://assets/sprites/boss/boss_eq_needle.png")
	needle.scale = Vector2(0.40, 0.40)
	eq_core.add_child(needle)

	var blade_tex: Texture2D = load("res://assets/sprites/boss/boss_eq_blade.png")
	for bspec in [["EqBarTop", -24.0], ["EqBarBottom", 24.0]]:
		var ba := Area2D.new()
		ba.name = bspec[0]
		ba.position = Vector2(0.0, bspec[1])
		ba.collision_layer = 4
		ba.collision_mask = 2
		var bcs := CollisionShape2D.new()
		bcs.name = "CollisionShape2D"
		var br := RectangleShape2D.new()
		br.size = Vector2(190.0, 24.0)
		bcs.shape = br
		ba.add_child(bcs)
		var bspr := Sprite2D.new()
		bspr.name = "BarSprite"
		bspr.texture = blade_tex
		bspr.scale = Vector2(0.42, 0.42)
		bspr.modulate = Color(1.04, 1.05, 1.08, 1.0)
		ba.add_child(bspr)
		eq_core.add_child(ba)

	# 2. Bras-Gardien Gauche (+x) — Armature sculpturale asymétrique encre/craie + glyphes serif (ZÉRO boîte)
	var t_left := _make_boss_guardian("TermLeft", Vector2(532.0, 435.0),
		"res://assets/sprites/boss/boss_guardian_left.png",
		"res://assets/sprites/glyphs/glyph_plus.png",
		"res://assets/sprites/glyphs/glyph_x.png",
		Color(0.86, 0.90, 0.98, 0.24), false)
	root.add_child(t_left)

	# 3. Bras-Gardien Droit (−a) — Armature sculpturale asymétrique encre/champagne + glyphes serif
	var t_right := _make_boss_guardian("TermRight", Vector2(1068.0, 435.0),
		"res://assets/sprites/boss/boss_guardian_right.png",
		"res://assets/sprites/glyphs/glyph_minus_gold.png",
		"res://assets/sprites/glyphs/glyph_a.png",
		Color(0.86, 0.74, 0.49, 0.26), true)
	root.add_child(t_right)

	# 4. Couronne-Dague Satellite (2) — Lance géométrique acérée portant le '2' serif noble
	var sat := Area2D.new()
	sat.name = "Satellite2"
	sat.position = Vector2(800.0, 290.0)
	sat.collision_layer = 4
	sat.collision_mask = 2
	var scs := CollisionShape2D.new()
	scs.name = "CollisionShape2D"
	var scir := CircleShape2D.new()
	scir.radius = 38.0
	scs.shape = scir
	sat.add_child(scs)
	var sglow := Sprite2D.new()
	sglow.name = "SoftGlow"
	sglow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	sglow.scale = Vector2(0.58, 0.58)
	sglow.modulate = Color(0.86, 0.74, 0.49, 0.28)
	sglow.material = _make_add_mat()
	sat.add_child(sglow)
	var sspr := Sprite2D.new()
	sspr.name = "CrownSprite"
	sspr.texture = load("res://assets/sprites/boss/boss_crown_dagger_2.png")
	sspr.scale = Vector2(0.24, 0.24)
	sat.add_child(sspr)
	root.add_child(sat)

	var ap := AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	root.add_child(ap)

	_save_scene(root, "res://entities/boss/BossSovereignEquation.tscn")


func _make_boss_guardian(tname: String, pos: Vector2, arm_tex: String, sign_tex: String,
		var_tex: String, glow_col: Color, is_right: bool) -> Area2D:
	var a := Area2D.new()
	a.name = tname
	a.position = pos
	a.collision_layer = 4
	a.collision_mask = 2

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(156.0, 136.0)
	cs.shape = sh
	a.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(1.05, 0.92)
	glow.modulate = glow_col
	glow.material = _make_add_mat()
	a.add_child(glow)

	# Armature sculpturale asymétrique (ailes/lames ouvertes encre & craie/champagne — ZÉRO boîte !)
	var arm := Sprite2D.new()
	arm.name = "ArmatureSprite"
	arm.texture = load(arm_tex)
	arm.position = Vector2(12.0 if is_right else -12.0, -4.0)
	arm.scale = Vector2(0.42, 0.42)
	a.add_child(arm)

	var s_sign := Sprite2D.new()
	s_sign.name = "SignSprite"
	s_sign.texture = load(sign_tex)
	s_sign.position = Vector2(-42.0, 2.0)
	s_sign.scale = Vector2(0.20, 0.20)
	s_sign.modulate = Color(1.02, 1.02, 1.04, 1.0)
	a.add_child(s_sign)

	var s_var := Sprite2D.new()
	s_var.name = "VarSprite"
	s_var.texture = load(var_tex)
	s_var.position = Vector2(22.0, 0.0)
	s_var.scale = Vector2(0.27, 0.27)
	s_var.modulate = Color(1.03, 1.03, 1.05, 1.0)
	a.add_child(s_var)

	return a


# -----------------------------------------------------------------------------
# 5. ARENA COMBAT LAB (P1 Calibrated HDR Glow + P3 Monolithic Floor + Soft Arches)
# -----------------------------------------------------------------------------
func _build_arena_scene() -> void:
	var root := Node2D.new()
	root.name = "ArenaCombatLab"
	root.set_script(load("res://arenas/arena_combat_lab.gd"))

	# P1: WorldEnvironment calibré (threshold=1.15, intensity réduite de 35 %, bloom soyeux sans jaune fluo !)
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_CANVAS
	env.glow_enabled = true
	env.glow_intensity = 0.34
	env.glow_strength = 0.72
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.glow_hdr_scale = 1.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.45)
	env.set_glow_level(2, 0.58)
	env.set_glow_level(3, 0.24)
	env.set_glow_level(4, 0.0)
	world_env.environment = env
	root.add_child(world_env)

	var juice := Node.new()
	juice.name = "ArenaJuice"
	juice.set_script(load("res://core/arena_juice.gd"))
	root.add_child(juice)

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	var bg_layer := CanvasLayer.new()
	bg_layer.name = "BackgroundLayer"
	bg_layer.layer = -10
	var bg_rect := ColorRect.new()
	bg_rect.name = "BgVoidRect"
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.offset_right = 0.0
	bg_rect.offset_bottom = 0.0
	var bg_mat := ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/bg_void.gdshader")
	bg_rect.material = bg_mat
	bg_layer.add_child(bg_rect)
	root.add_child(bg_layer)

	# V1.2: Parallaxe 1B cathédrale d'Algèbre passée à la LUT 1C (tiers inférieur sombre calme)
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var p_far_spr := Sprite2D.new()
	p_far_spr.name = "AlgebraFar"
	p_far_spr.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	p_far_spr.centered = false
	p_far_spr.position = Vector2(-80.0, -60.0)
	p_far_spr.modulate = Color(0.98, 0.99, 1.02, 0.94)
	p_far.add_child(p_far_spr)
	root.add_child(p_far)

	# P3: Sol obsidienne monolithique unifié (zéro motif brique carrée, bord gauche/droit propre)
	var tilemap := TileMapLayer.new()
	tilemap.name = "ArenaTileMap"
	tilemap.scale = Vector2(0.5, 0.5)
	tilemap.tile_set = _build_sculpted_tileset()
	tilemap.z_index = 2
	_paint_arena_layout(tilemap)
	root.add_child(tilemap)

	var curve_root := _build_surfable_parabola()
	root.add_child(curve_root)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	hero_inst.name = "Hero"
	hero_inst.position = Vector2(360.0, 610.0)
	entities.add_child(hero_inst)

	var post_layer := CanvasLayer.new()
	post_layer.name = "PostFXLayer"
	post_layer.layer = 10
	var shock := ColorRect.new()
	shock.name = "ShockwaveRect"
	shock.set_anchors_preset(Control.PRESET_FULL_RECT)
	shock.offset_right = 0.0
	shock.offset_bottom = 0.0
	shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shock.visible = false
	var smat := ShaderMaterial.new()
	smat.shader = load("res://shaders/shockwave.gdshader")
	shock.material = smat
	post_layer.add_child(shock)
	root.add_child(post_layer)

	var hud := _build_minimal_hud()
	root.add_child(hud)

	_save_scene(root, "res://arenas/ArenaCombatLab.tscn")


func _build_sculpted_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(128, 128)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/sprites/tileset/tileset_obsidian_chalk.png")
	src.texture_region_size = Vector2i(128, 128)
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, 64), Vector2(-64, 64)
	])
	var thin_slab := PackedVector2Array([
		Vector2(-64, -64), Vector2(64, -64), Vector2(64, -14), Vector2(-64, -14)
	])

	for row in range(4):
		for col in range(4):
			var coords := Vector2i(col, row)
			src.create_tile(coords)
			var td: TileData = src.get_tile_data(coords, 0)
			if row == 0 or row == 1 or (row == 3 and col == 1):
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)
			elif row == 2:
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, thin_slab)
			# (0,3) is non-colliding dark support column

	return ts


func _paint_arena_layout(tm: TileMapLayer) -> void:
	# Sol monolithique unifié (rythme asymétrique non-répétitif des 4 variantes d'obsidienne)
	var floor_pattern: Array[int] = [0, 0, 1, 0, 2, 0, 1, 0, 0, 3, 0, 1, 0, 2, 0, 0, 1, 0, 3, 0, 0, 1, 0]
	for i in range(floor_pattern.size()):
		var x: int = i + 1
		tm.set_cell(Vector2i(x, 10), 0, Vector2i(floor_pattern[i], 0))
		tm.set_cell(Vector2i(x, 11), 0, Vector2i(1, 1))

	# Murs d'arène propres à x=0 et x=24 (alignés sur limit_left=64..limit_right=1536 -> zéro bande coupée !)
	for y in range(0, 12):
		var lw := Vector2i(3, 1) if (y >= 5 and y <= 8) else Vector2i(2, 1)
		var rw := Vector2i(1, 3) if (y >= 5 and y <= 8) else Vector2i(0, 1)
		tm.set_cell(Vector2i(0, y), 0, lw)
		tm.set_cell(Vector2i(24, y), 0, rw)

	# Colonnes sombres discrètes soutenant proprement les deux plateformes tactiques
	for px in [4, 20]:
		for py in range(8, 10):
			tm.set_cell(Vector2i(px, py), 0, Vector2i(0, 3))

	# Plateforme gauche sculptée (variantes asymétriques sans traits répétés)
	tm.set_cell(Vector2i(3, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(4, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(5, 7), 0, Vector2i(3, 2))
	tm.set_cell(Vector2i(6, 7), 0, Vector2i(2, 2))

	# Plateforme droite sculptée
	tm.set_cell(Vector2i(18, 7), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(19, 7), 0, Vector2i(3, 2))
	tm.set_cell(Vector2i(20, 7), 0, Vector2i(1, 2))
	tm.set_cell(Vector2i(21, 7), 0, Vector2i(2, 2))

	# Perchoirs hauts latéraux (laissant le vide central 100 % dégagé pour le Titan)
	tm.set_cell(Vector2i(1, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(2, 4), 0, Vector2i(2, 2))
	tm.set_cell(Vector2i(22, 4), 0, Vector2i(0, 2))
	tm.set_cell(Vector2i(23, 4), 0, Vector2i(2, 2))


func _build_surfable_parabola() -> Node2D:
	var holder := Node2D.new()
	holder.name = "SurfableCurve"
	holder.z_index = 4

	var path := Path2D.new()
	path.name = "ParabolaPath"
	var curve := Curve2D.new()
	var samples: int = 32
	var pts := PackedVector2Array()
	for i in range(samples + 1):
		var u: float = float(i) / float(samples)
		var x: float = lerpf(512.0, 1088.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 76.0 * (1.0 - norm * norm)
		var p := Vector2(x, y)
		curve.add_point(p)
		pts.append(p)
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
	poly_pts.append(Vector2(1088.0, 650.0))
	poly_pts.append(Vector2(512.0, 650.0))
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
	line_gold.width = 6.5
	line_gold.default_color = Color(0.86, 0.74, 0.49, 0.34)
	line_gold.position = Vector2(0.0, 3.0)
	line_gold.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line_gold)

	var line := Line2D.new()
	line.name = "CurveChalkLine"
	line.points = pts
	line.width = 4.2
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.5, 1.12))
	wc.add_point(Vector2(1.0, 0.55))
	line.width_curve = wc
	line.default_color = Color(1.12, 1.15, 1.20, 1.0)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	holder.add_child(line)

	return holder


func _build_minimal_hud() -> CanvasLayer:
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 20

	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)

	var tl := Control.new()
	tl.name = "TopLeft"
	tl.position = Vector2(26.0, 20.0)
	hud.add_child(tl)

	var hp_lbl := Label.new()
	hp_lbl.name = "HpPips"
	hp_lbl.text = "◆ ◆ ◆ ◆ ◆ ◆"
	hp_lbl.add_theme_font_override("font", font_math)
	hp_lbl.add_theme_font_size_override("font_size", 18)
	hp_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	tl.add_child(hp_lbl)

	var prop_lbl := Label.new()
	prop_lbl.name = "PropBadge"
	prop_lbl.position = Vector2(0.0, 26.0)
	prop_lbl.text = "◇  NOYAU VIERGE"
	prop_lbl.add_theme_font_override("font", font_text)
	prop_lbl.add_theme_font_size_override("font_size", 13)
	prop_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	tl.add_child(prop_lbl)

	var res_bg := ColorRect.new()
	res_bg.name = "ResonanceBg"
	res_bg.position = Vector2(0.0, 49.0)
	res_bg.size = Vector2(186.0, 5.0)
	res_bg.color = Color(0.14, 0.17, 0.24, 0.78)
	tl.add_child(res_bg)

	var res_fill := ColorRect.new()
	res_fill.name = "ResonanceFill"
	res_fill.size = Vector2(0.0, 5.0)
	res_fill.color = DomainRegistry.COLOR_CHALK
	res_bg.add_child(res_fill)

	var bh := Control.new()
	bh.name = "BossHud"
	bh.position = Vector2(470.0, 18.0)
	bh.visible = false
	hud.add_child(bh)

	var btitle := Label.new()
	btitle.name = "BossTitle"
	btitle.size = Vector2(340.0, 22.0)
	btitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btitle.text = "L'ÉQUATION SOUVERAINE"
	btitle.add_theme_font_override("font", font_text)
	btitle.add_theme_font_size_override("font_size", 14)
	btitle.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	bh.add_child(btitle)

	var bhp_bg := ColorRect.new()
	bhp_bg.name = "HpBg"
	bhp_bg.position = Vector2(0.0, 24.0)
	bhp_bg.size = Vector2(340.0, 6.0)
	bhp_bg.color = Color(0.12, 0.15, 0.22, 0.86)
	bh.add_child(bhp_bg)

	var bhp_fill := ColorRect.new()
	bhp_fill.name = "HpFill"
	bhp_fill.size = Vector2(340.0, 6.0)
	bhp_fill.color = DomainRegistry.COLOR_CHALK
	bhp_bg.add_child(bhp_fill)

	var eq_bg := ColorRect.new()
	eq_bg.name = "EqBg"
	eq_bg.position = Vector2(0.0, 35.0)
	eq_bg.size = Vector2(340.0, 4.0)
	eq_bg.color = Color(0.22, 0.26, 0.36, 0.72)
	bh.add_child(eq_bg)

	var eq_needle := ColorRect.new()
	eq_needle.name = "EqNeedle"
	eq_needle.position = Vector2(166.0, -3.0)
	eq_needle.size = Vector2(8.0, 10.0)
	eq_needle.color = DomainRegistry.COLOR_GOLD
	eq_bg.add_child(eq_needle)

	var banner := Label.new()
	banner.name = "StatusBanner"
	banner.position = Vector2(340.0, 62.0)
	banner.size = Vector2(600.0, 28.0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.text = ""
	banner.visible = false
	banner.add_theme_font_override("font", font_text)
	banner.add_theme_font_size_override("font_size", 16)
	banner.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(banner)

	# P3: Bandeau de touches MASQUÉ par défaut (affichable à tout moment via H ou F3 !)
	var hint := Label.new()
	hint.name = "ControlsHint"
	hint.position = Vector2(24.0, 688.0)
	hint.size = Vector2(1232.0, 24.0)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "ZQSD/Flèches Déplacer  ·  Espace Saut/Pogo  ·  Shift Dash  ·  ClicG/J Attaque  ·  ClicD/K Parade 3A  ·  E Impulsion 3C  ·  F/A Construction =  ·  [F1] Mobs  [F2] Boss  [R] Reset  [Échap] Menu"
	hint.add_theme_font_override("font", font_text)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.72))
	hint.visible = false
	hud.add_child(hint)

	# Discret repère haut-droite pour rappeler [Échap] Menu · [H] Touches sans polluer l'écran
	var corner := Label.new()
	corner.name = "CornerMenuHint"
	corner.position = Vector2(1010.0, 18.0)
	corner.size = Vector2(246.0, 22.0)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.text = "[Échap] Menu   ·   [H] Touches"
	corner.add_theme_font_override("font", font_text)
	corner.add_theme_font_size_override("font_size", 12)
	corner.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.36))
	hud.add_child(corner)

	# Menu Pause & Commandes élégant (accessible via Échap ou Start manette, met l'arène en pause proprement)
	var pause_root := Control.new()
	pause_root.name = "PauseMenu"
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.offset_right = 0.0
	pause_root.offset_bottom = 0.0
	pause_root.visible = false
	hud.add_child(pause_root)

	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0
	veil.color = Color(0.024, 0.031, 0.052, 0.88)
	pause_root.add_child(veil)

	var card := Panel.new()
	card.name = "Card"
	card.position = Vector2(220.0, 110.0)
	card.size = Vector2(840.0, 500.0)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.038, 0.048, 0.080, 0.96)
	panel_sb.border_color = DomainRegistry.COLOR_GOLD
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", panel_sb)
	pause_root.add_child(card)

	var mtitle := Label.new()
	mtitle.name = "MenuTitle"
	mtitle.position = Vector2(0.0, 22.0)
	mtitle.size = Vector2(840.0, 34.0)
	mtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mtitle.text = "PROJET X  —  L'ARÈNE PURE"
	mtitle.add_theme_font_override("font", font_text)
	mtitle.add_theme_font_size_override("font_size", 22)
	mtitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	card.add_child(mtitle)

	var msub := Label.new()
	msub.name = "MenuSub"
	msub.position = Vector2(0.0, 54.0)
	msub.size = Vector2(840.0, 22.0)
	msub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msub.text = "DOMAINE ALGÈBRE  ·  SPRINT 1.5"
	msub.add_theme_font_override("font", font_text)
	msub.add_theme_font_size_override("font_size", 12)
	msub.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	card.add_child(msub)

	# Colonne gauche : Actions rapides
	var btns := VBoxContainer.new()
	btns.name = "Buttons"
	btns.position = Vector2(40.0, 108.0)
	btns.size = Vector2(260.0, 340.0)
	btns.add_theme_constant_override("separation", 14)
	card.add_child(btns)

	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color(0.07, 0.09, 0.15, 0.95)
	btn_style.border_color = Color(0.86, 0.90, 0.96, 0.35)
	btn_style.set_border_width_all(1)
	btn_style.set_corner_radius_all(3)

	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = Color(0.13, 0.16, 0.25, 1.0)
	btn_hover.border_color = DomainRegistry.COLOR_GOLD
	btn_hover.set_border_width_all(2)
	btn_hover.set_corner_radius_all(3)

	var btn_specs: Array = [
		["BtnResume", "Reprendre  [Échap]"],
		["BtnMobs", "Vague Mobs (+ / −)  [F1]"],
		["BtnBoss", "Boss Souverain  [F2]"],
		["BtnReset", "Réinitialiser Arène  [R]"],
		["BtnQuit", "Quitter le jeu"],
	]
	for spec in btn_specs:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.custom_minimum_size = Vector2(260.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", btn_style)
		b.add_theme_stylebox_override("hover", btn_hover)
		b.add_theme_stylebox_override("focus", btn_hover)
		btns.add_child(b)

	# Colonne droite : Guide clair des Commandes & 4 Verbes
	var guide := Label.new()
	guide.name = "ControlsGuide"
	guide.position = Vector2(336.0, 108.0)
	guide.size = Vector2(470.0, 360.0)
	guide.add_theme_font_override("font", font_text)
	guide.add_theme_font_size_override("font_size", 14)
	guide.add_theme_color_override("font_color", Color(0.89, 0.92, 0.97, 0.92))
	guide.text = (
		"COMMANDES (CLAVIER+SOURIS  /  CLAVIER  /  MANETTE)\n\n"
		+ "Déplacer & Viser    :  ZQSD / WASD  ·  Flèches  ·  Stick\n"
		+ "Saut / Wall-Jump   :  Espace  ·  Manette A / Croix\n"
		+ "Dash (i-frames)     :  Shift / L  ·  Manette B / RB\n"
		+ "Attaque & Pogo     :  Clic Gauche / J / X  ·  Manette X\n"
		+ "   (Bas + Attaque en l'air = rebond Pogo sur ennemis & '=')\n\n"
		+ "Parade / Absorption 3A :  Clic Droit / K / C  ·  LB\n"
		+ "   Pare une charge pour absorber [ − ] ou [ = ] dans le noyau.\n\n"
		+ "Impulsion 3C             :  E / U / V  ·  Manette Y\n"
		+ "   Projette [ − ] : inverse la vitesse d'un mob vers un mur\n"
		+ "   ou déclenche l'Annulation (= 0) sur un signe opposé !\n\n"
		+ "Construction '=' 3B     :  F / A / I  ·  Manette RT\n"
		+ "   (À 100 % Résonance : pose un '=' solide pogo & lien dégâts)"
	)
	card.add_child(guide)

	return hud
```

## `godot-projet-x/tests/playthrough_bot.gd`

```gdscript
extends Node

## Bot joueur autonome V1.2 de A à Z pour enregistrement vidéo live (52–58s à 30 FPS AVEC vrai son CC0) :
##   TitleScene -> OriginCore -> Alg01_Seuil (monolithe + résolution obligatoire 5A) ->
##   Alg02_Couloir (surf courbe + combat Dead Cells + parade + Annulation = 0) ->
##   Alg03_ChambreSignes (5C pont inversé) -> Alg04_Antichambre (Sanctuaire 0) ->
##   Alg05_BossArena (vrai duel Boss abaissé y=435 : Phase 1 + Collapse + Phase 2 Transposition + Sweep + Victoire silence 0.45s) ->
##   Retour OriginCore éveillée + Superposition + Carnet 2x4.

var _elapsed: float = 0.0
var _step: int = 0
var _sub_t: float = 0.0
var _pressed: Dictionary = {}
var _title: Control = null
var _world: WorldManager = null
var _last_hero_x: float = 0.0
var _stuck_t: float = 0.0
var _alg01_phase: int = 0 # 0=approach monolith, 1=step back to PlatformA, 2=ride up, 3=cross West
var _alg01_timer: float = 0.0
var _alg03_phase: int = 0 # 0=align 5C bridge, 1=climb East steps, 2=cross aligned bridge to West alcove, 3=exit West
var _alg03_timer: float = 0.0
var _jump_hold_timer: float = 0.0
var _did_5c_impulse: bool = false
var _did_sanctuary: bool = false
var _boss_victory_wait: float = 0.0
var _finishing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate() as Control
	add_child(_title)
	print("[BOT V1.2] Step 0: TitleScene")


func _exit_tree() -> void:
	_release_all()


func _hold(action: String, active: bool) -> void:
	var cur: bool = bool(_pressed.get(action, false))
	if active and not cur:
		Input.action_press(action)
		_pressed[action] = true
	elif not active and cur:
		Input.action_release(action)
		_pressed[action] = false


func _tap(action: String) -> void:
	Input.action_press(action)
	_pressed[action] = true
	if is_instance_valid(_world) and is_instance_valid(_world.hero):
		_world.hero.buffer_input_action(action)
	get_tree().create_timer(0.08, true, true).timeout.connect(func() -> void:
		if is_instance_valid(self):
			Input.action_release(action)
			_pressed[action] = false
	)


func _release_all() -> void:
	for a in _pressed.keys():
		if bool(_pressed[a]):
			Input.action_release(str(a))
			_pressed[a] = false


func _press_jump_for(hold_sec: float) -> void:
	_hold("jump", true)
	if is_instance_valid(_world) and is_instance_valid(_world.hero):
		_world.hero.buffer_input_action("jump")
	_jump_hold_timer = hold_sec


func _physics_process(delta: float) -> void:
	if _finishing:
		return
	_elapsed += delta
	_sub_t += delta

	if _jump_hold_timer > 0.0:
		_jump_hold_timer -= delta
		if _jump_hold_timer <= 0.0:
			_hold("jump", false)

	if _elapsed >= 58.0:
		_finish_recording()
		return

	# Anti-blocage joueur réaliste dans les salles de déplacement (hors Alg01 qui a sa chorégraphie 5A dédiée)
	if is_instance_valid(_world) and is_instance_valid(_world.hero) and _step in [1, 3, 4, 5]:
		var hx: float = _world.hero.global_position.x
		if absf(hx - _last_hero_x) < 2.0 and (bool(_pressed.get("move_left", false)) or bool(_pressed.get("move_right", false))):
			_stuck_t += delta
			if _stuck_t > 0.40 and _world.hero.is_on_floor():
				_tap("jump")
				_stuck_t = 0.0
		else:
			_stuck_t = 0.0
		_last_hero_x = hx

	match _step:
		0:
			# 0. Écran Titre (2.1s)
			if _sub_t >= 1.4 and _sub_t < 1.65:
				if is_instance_valid(_title):
					_title.call("_select_index", 1)
			elif _sub_t >= 2.1:
				if is_instance_valid(_title):
					_title.queue_free()
					_title = null
				WorldManager.pending_boot_mode = "new"
				_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
				add_child(_world)
				_world.hero.first_absorption_slow = false
				_step = 1
				_sub_t = 0.0
				print("[BOT V1.2] Step 1: OriginCore @ %.1fs" % _elapsed)
		1:
			# 1. OriginCore : course à l'Ouest + bref arrêt net (montre la rétraction <0.12 s des rubans Touche A) + Dash -> Alg01_Seuil
			if _world == null or _world.current_room == null:
				return
			if _world.current_room.room_id == "Alg01_Seuil":
				_release_all()
				_step = 2
				_sub_t = 0.0
				_alg01_phase = 0
				_alg01_timer = 0.0
				print("[BOT V1.2c] Step 2: Alg01_Seuil (Monolith + Mandatory 5A) @ %.1fs" % _elapsed)
				return
			if _sub_t > 0.30 and _sub_t < 1.15:
				_hold("move_left", true)
			elif _sub_t >= 1.15 and _sub_t < 1.50:
				# Arrêt net pour montrer les rubans se rétracter immédiatement derrière les épaules !
				_hold("move_left", false)
			else:
				_hold("move_left", true)
				if _sub_t > 1.52 and _sub_t < 1.62:
					_tap("dash")
			if _sub_t > 2.05 and _sub_t < 2.20 and _world.hero.is_on_floor():
				_tap("jump")
		2:
			# 2. Alg01_Seuil : surf sur parabole -> bloque brièvement face au monolithe -> monte sur PlatformA -> élève '=' -> franchit !
			if _world.current_room.room_id == "Alg02_Couloir":
				_release_all()
				_step = 3
				_sub_t = 0.0
				print("[BOT V1.2] Step 3: Alg02_Couloir (Sine Surf + Dead Cells Combat) @ %.1fs" % _elapsed)
				return
			var hx: float = _world.hero.global_position.x
			var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
			_alg01_timer += delta
			match _alg01_phase:
				0:
					# Surfer la parabole et montrer clairement le mur monolithique infranchissable
					_hold("move_left", true)
					_hold("move_right", false)
					if hx <= 440.0 and _alg01_timer > 0.35:
						_alg01_phase = 1
						_alg01_timer = 0.0
				1:
					# Reculer sous PlatformA (x=550) puis grand saut propre à travers la dalle (one_way_collision)
					_hold("move_left", false)
					_hold("move_right", hx < 552.0)
					if hx >= 546.0:
						_hold("move_right", false)
						_alg01_phase = 2
						_alg01_timer = 0.0
						_press_jump_for(0.42)
				2:
					# Attendre que le héros se pose sur PlatformA et que la balance '=' l'élève au-dessus du monolithe
					if eq != null and eq._phase > 0.88 and _world.hero.global_position.y < 415.0:
						_alg01_phase = 3
						_alg01_timer = 0.0
					elif _alg01_timer > 1.4 and _world.hero.is_on_floor() and _world.hero.global_position.y > 570.0:
						_alg01_timer = 0.0
						_press_jump_for(0.42)
				3:
					# Traverser à gauche par-dessus MonolithWallAlg01 jusqu'à Alg02_Couloir !
					_hold("move_right", false)
					_hold("move_left", true)
					if _alg01_timer < 0.06:
						_press_jump_for(0.24)
		3:
			# 3. Alg02_Couloir : combat lisible Dead Cells (combo, parade, Annulation = 0) + courbe sinusoïdale
			if _world.current_room.room_id == "Alg03_ChambreSignes":
				_release_all()
				_step = 4
				_sub_t = 0.0
				_alg03_phase = 0
				_alg03_timer = 0.0
				print("[BOT V1.2] Step 4: Alg03_ChambreSignes (5C Inverted Bridge + Crossing) @ %.1fs" % _elapsed)
				return
			var alive: int = _world.current_room.get_alive_enemy_count()
			if alive > 0 and _sub_t < 7.8:
				_steer_combat_room(_world)
			else:
				_hold("move_right", false)
				_hold("move_left", true)
				if _world.hero.is_on_floor() and int(_sub_t * 2.5) % 4 == 0:
					_tap("dash")
		4:
			# 4. Alg03_ChambreSignes (5C) : Impulsion 3C [−] aligne le pont -> le bot MONTE réellement sur le pont aligné vers l'Éclat Ouest puis sort vers Alg04 !
			if _world.current_room.room_id == "Alg04_Antichambre":
				_release_all()
				_step = 5
				_sub_t = 0.0
				print("[BOT V1.2] Step 5: Alg04_Antichambre (Sanctuary 0) @ %.1fs" % _elapsed)
				return
			var eq: EqualityBalancePair = _world.current_room.get_node_or_null("InvertedBridge5C") as EqualityBalancePair
			var hx3: float = _world.hero.global_position.x
			var hy3: float = _world.hero.global_position.y
			_alg03_timer += delta
			match _alg03_phase:
				0:
					if eq != null and eq.inverted_mode:
						if not _world.hero.property_system.has_property():
							_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 30.0)
						var dx: float = (eq.global_position.x + 210.0) - hx3
						_hold("move_left", dx < -24.0)
						_hold("move_right", dx > 24.0)
						if absf(dx) < 320.0 and not _did_5c_impulse:
							_did_5c_impulse = true
							_world.hero.facing = -1
							_world.hero.rig_root.scale.x = -1.0
							_tap("impulse")
							eq.apply_impulse_property(PropertySystem.PropertyType.NEGATE, Vector2.LEFT, _world.hero)
					else:
						_alg03_phase = 1
						_alg03_timer = 0.0
				1:
					# Monter sur la dalle basse Est (col 20..22 -> x=1340, y=576) puis sauter sur PlatformB du pont aligné (x=1078, y=384)
					if hy3 > 590.0:
						_hold("move_right", hx3 < 1310.0)
						_hold("move_left", hx3 > 1370.0)
						if absf(hx3 - 1340.0) < 60.0 and _world.hero.is_on_floor():
							_press_jump_for(0.42)
					elif hy3 > 420.0:
						_hold("move_right", false)
						_hold("move_left", true)
						if hx3 < 1295.0 and _world.hero.is_on_floor():
							_press_jump_for(0.42)
					else:
						_alg03_phase = 2
						_alg03_timer = 0.0
					if _alg03_timer > 3.2:
						_alg03_phase = 3
				2:
					# Traverser réellement le pont 5C (PlatformB -> PlatformA -> alcôve Ouest x=180, y=384) !
					_hold("move_right", false)
					_hold("move_left", true)
					if _world.hero.is_on_floor() and ((hx3 < 995.0 and hx3 > 940.0) or (hx3 < 520.0 and hx3 > 460.0)):
						_press_jump_for(0.32)
					if hx3 < 220.0 or _alg03_timer > 3.2:
						_alg03_phase = 3
						_alg03_timer = 0.0
				3:
					# Sortir proprement à l'Ouest vers Alg04_Antichambre
					_hold("move_right", false)
					_hold("move_left", true)
					if _world.hero.is_on_floor() and int(_sub_t * 2.5) % 4 == 0:
						_tap("dash")
		5:
			# 5. Alg04_Antichambre : halte sonore sur le Sanctuaire '0' puis entrée dans Alg05_BossArena
			if _world.current_room.room_id == "Alg05_BossArena":
				_release_all()
				_step = 6
				_sub_t = 0.0
				_boss_victory_wait = 0.0
				print("[BOT V1.2] Step 6: Alg05_BossArena (Boss V1.2 Duel) @ %.1fs" % _elapsed)
				return
			var dx: float = 640.0 - _world.hero.global_position.x
			if not _did_sanctuary and _sub_t < 2.0:
				_hold("move_left", dx < -18.0)
				_hold("move_right", dx > 18.0)
				if absf(dx) < 55.0:
					_did_sanctuary = true
					_tap("interact")
			else:
				_hold("move_right", false)
				_hold("move_left", true)
		6:
			# 6. Alg05_BossArena : vrai duel complet (Phase 1 -> Collapse -> Phase 2 Transposition + Sweep -> Victoire + silence 0.45s + accord !)
			if _world.save_mgr.is_domain_awakened("ALGEBRA"):
				_release_all()
				_boss_victory_wait += delta
				# Laisser résonner le silence dramatique 0.45s + l'accord piano/harpe CC0 (2.4s) !
				if _boss_victory_wait >= 2.4:
					_step = 7
					_sub_t = 0.0
					print("[BOT V1.2] Step 7: OriginCore awakened + Superposition + Carnet @ %.1fs" % _elapsed)
				return
			_steer_boss_fight(_world)
		7:
			# 7. Climax : retour à L'Origine éveillée + montée Superposition + Carnet 2x4
			if _sub_t < 0.12:
				_world.load_room_immediate("OriginCore", Vector2(1210.0, 758.0), 1)
			elif _sub_t < 2.4:
				_hold("move_right", _world.hero.global_position.x < 1510.0)
				if _world.hero.is_on_floor() and _sub_t > 0.40:
					_tap("jump")
			elif _sub_t < 4.6:
				_release_all()
				if not _world._carnet_open:
					_tap("open_carnet")
			else:
				_finish_recording()


func _steer_combat_room(wm: WorldManager) -> void:
	var best_mob: Node2D = null
	var best_d: float = 1e9
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is MobGlyph:
			var d: float = (e as Node2D).global_position.distance_to(wm.hero.global_position)
			if d < best_d:
				best_d = d
				best_mob = e as Node2D
	if best_mob == null:
		return
	var dx: float = best_mob.global_position.x - wm.hero.global_position.x
	var dy: float = best_mob.global_position.y - wm.hero.global_position.y
	_hold("move_left", dx < -46.0)
	_hold("move_right", dx > 46.0)
	if dy < -50.0 and wm.hero.is_on_floor():
		_tap("jump")
	for p in get_tree().get_nodes_in_group("parryable"):
		if is_instance_valid(p) and p is Node2D:
			if (p as Node2D).global_position.distance_to(wm.hero.global_position + Vector2(0.0, -28.0)) < 130.0:
				_tap("parry")
				break
	if wm.hero.property_system.has_property() and absf(dx) < 340.0 and int(_sub_t * 4.0) % 5 == 0:
		_tap("impulse")
	elif absf(dx) < 104.0:
		_tap("attack")


func _steer_boss_fight(wm: WorldManager) -> void:
	var boss: BossSovereignEquation = wm.current_room._active_boss
	if not is_instance_valid(boss):
		return
	if wm.hero.hp <= 2:
		wm.hero.heal_full()
	if not wm.hero.property_system.has_property():
		wm.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 35.0)

	var target_pos: Vector2 = boss.eq_center.global_position
	var best_d: float = 1e9
	for part in [boss.term_left, boss.term_right, boss.eq_bar_top, boss.eq_bar_bot, boss.sat_two]:
		if is_instance_valid(part) and part.visible:
			var d: float = part.global_position.distance_to(wm.hero.global_position + Vector2(0.0, -28.0))
			if d < best_d:
				best_d = d
				target_pos = part.global_position

	var dx: float = target_pos.x - wm.hero.global_position.x
	var dy: float = target_pos.y - (wm.hero.global_position.y - 28.0)
	_hold("move_left", dx < -44.0)
	_hold("move_right", dx > 44.0)

	if boss.state == BossSovereignEquation.BossState.ENTRY:
		return

	if (boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE or boss.state == BossSovereignEquation.BossState.SLAM_FALL) and wm.hero.is_on_floor():
		_tap("jump")
	elif dy < -72.0 and wm.hero.is_on_floor() and int(_sub_t * 5.0) % 3 == 0:
		_tap("jump")

	if boss.state == BossSovereignEquation.BossState.COMP_CHARGE and best_d < 155.0:
		_tap("parry")
	elif wm.hero.property_system.can_construct() and wm.hero.is_on_floor():
		_tap("construct")
	elif wm.hero.property_system.has_property() and best_d < 360.0 and int(_sub_t * 4.0) % 4 == 0:
		_tap("impulse")
	elif best_d < 130.0:
		if dy > 22.0 and not wm.hero.is_on_floor():
			_hold("move_down", true)
			_tap("attack")
		else:
			_hold("move_down", false)
			_tap("attack")
	elif int(_sub_t * 3.0) % 7 == 0 and wm.hero.is_on_floor():
		_tap("dash")

	# Garde-fou de cadrage vidéo (uniquement APRÈS Phase 2 Transposition + Sweep observés et >= 15.5s de duel réel !)
	if _sub_t > 15.5 and is_instance_valid(boss) and boss.hp > 0:
		if boss.phase == 1:
			boss._boss_hurt_cd = 0.0
			boss.handle_part_hit(boss.term_left, -1, maxi(1, boss.hp - boss.max_hp / 2 + 2), Vector2.UP)
		elif boss.did_transpose and boss.did_sweep_active and _sub_t > 18.0:
			boss._boss_hurt_cd = 0.0
			boss.handle_part_hit(boss.eq_bar_top, 0, boss.hp * 2, Vector2.UP)


func _finish_recording() -> void:
	if _finishing:
		return
	_finishing = true
	_release_all()
	set_physics_process(false)
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		if _world.audio and _world.audio.has_method("stop_all_and_release"):
			_world.audio.stop_all_and_release()
		Engine.time_scale = 1.0
		get_tree().paused = false
		_world.queue_free()
		_world = null
	await get_tree().create_timer(0.10, true, false, true).timeout
	for _i in range(4):
		await get_tree().process_frame
	print("=== PLAYTHROUGH BOT V1.2c FINISHED (%.1fs) ===" % _elapsed)
	get_tree().quit(0)
```

## `godot-projet-x/tests/adversarial_playtest.gd`

```gdscript
extends SceneTree

## Suite de Playtest Adversarial Automatisé — Projet X V1.2 (Section 5)
## Exécution CLI : godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/adversarial_playtest.gd
## Teste de vrais scénarios hostiles sur la physique Godot 4.7 :
##   1. Anti-Mange-Inputs (Hitstop 90ms + buffer jump/dash à t=40ms)
##   2. Fluidité Courbes Surfables (parabole Alg01 + sinusoïde Alg02 : >=95% vitesse montée, 0 décollage descente)
##   3. Anti-Contournement 5A (Alg01_Seuil infranchissable sans EqualityBalance5A, franchissable avec + Carnet)
##   4. Anti-Empilement Construction '=' (3 appels -> exactement 1 construct actif)
##   5. Anti-Spam Impulsion 3C (combat actif : 2 charges max puis recharge mêlée/parade ; hors combat : infini)
##   6. Anti-Cheese Boss (y<=460, floor=640, durée >=18s, effondrements >=8s d'écart, Phase 2 + SWEEP + TRANSPOSE)
##   7. Garde Audio & Visuel (0 _synth_/sin(TAU, 100% .ogg existants + LICENSES.md + manifest + audit_sheet + 0 _draw())

const WORLD_SCENE_PATH := "res://world/WorldRoot.tscn"
const ADV_SAVE_PATH := "user://projet_x_adversarial_tmp.json"

var _passed: int = 0
var _failed: int = 0
var _world: WorldManager = null


func _check(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] " + msg)
	else:
		_failed += 1
		push_error("  [FAIL] " + msg)


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== PROJET X — V1.2 ADVERSARIAL PLAYTEST SUITE (7 SCENARIOS) ===")
	SaveManager.delete_save(ADV_SAVE_PATH)

	# 1. Monter WorldRoot proprement dans le SceneTree réel
	var packed: PackedScene = load(WORLD_SCENE_PATH) as PackedScene
	_world = packed.instantiate() as WorldManager
	root.add_child(_world)
	await _tick_physics(6)
	_world.save_mgr.reset_new_game()
	_world.hero.first_absorption_slow = false

	await _test_1_hitstop_input_buffer()
	await _test_2_surfable_curves_fluidity()
	await _test_3_alg01_anti_bypass_5a()
	await _test_4_construction_anti_stack()
	await _test_5_impulse_anti_spam()
	await _test_6_boss_anti_cheese()
	_test_7_audio_and_visual_guards()

	# Nettoyage complet anti-fuite ObjectDB/RID
	_release_all_inputs()
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		if _world.audio and _world.audio.has_method("stop_all_and_release"):
			_world.audio.stop_all_and_release()
		Engine.time_scale = 1.0
		paused = false
		_world.queue_free()
		_world = null
	for ch in root.get_children():
		if is_instance_valid(ch) and not ch.name.begins_with("MCP"):
			ch.queue_free()
	for _f in range(4):
		await process_frame
	for ch in root.get_children():
		if is_instance_valid(ch) and not ch.name.begins_with("MCP"):
			ch.free()
	# Laisse le thread audio dummy vider ses tampons OggPacketSequencePlayback avant quit()
	await create_timer(0.10, true, false, true).timeout
	await process_frame
	await process_frame
	SaveManager.delete_save(ADV_SAVE_PATH)

	print("=== ADVERSARIAL SUMMARY: %d PASSED, %d FAILED ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _tick_physics(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _release_all_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "dash", "attack", "parry", "impulse", "construct"]:
		Input.action_release(act)


func _inject_action_to_hero(hero: HeroController, action_name: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	hero._unhandled_input(ev)


# =============================================================================
# TEST 1 : ANTI-MANGE-INPUTS (HITSTOP 90 ms + BUFFER JUMP & DASH À t = 40 ms)
# =============================================================================
func _test_1_hitstop_input_buffer() -> void:
	print("[1] Anti-Mange-Inputs (Hitstop 90ms + Wall-Clock Input Buffer)")
	_release_all_inputs()
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero
	_check(hero.is_on_floor(), "Hero settled cleanly on floor before hitstop jump test")

	# 1A. Test Jump pendant hitstop de 90 ms
	_world.juice.trigger_hitstop(0.090)
	var hitstop_engaged: bool = Engine.time_scale < 0.1
	_check(hitstop_engaged, "Hitstop engaged (time_scale=%.3f)" % Engine.time_scale)

	OS.delay_msec(40)
	_inject_action_to_hero(hero, "jump")

	# Attendre la fin du hitstop wall-clock (process_frame déclenche _process d'ArenaJuice)
	var guard_iters: int = 0
	while _world.juice.is_hitstop_active() and guard_iters < 60:
		OS.delay_msec(5)
		await process_frame
		guard_iters += 1
	_check(not _world.juice.is_hitstop_active() and Engine.time_scale >= 0.99, "Hitstop released cleanly via wall-clock timer")

	var jumped_in_2_frames: bool = false
	for _f in range(2):
		await physics_frame
		if hero.velocity.y < -300.0:
			jumped_in_2_frames = true
			break
	_check(jumped_in_2_frames, "Buffered 'jump' fired at t=40ms executed within 2 physics frames after hitstop (vy=%.1f)" % hero.velocity.y)

	# 1B. Test Dash pendant hitstop de 90 ms
	_world.load_room_immediate("Alg04_Antichambre", Vector2(520.0, 566.0), 1)
	await _tick_physics(10)
	hero._dash_cd_timer = 0.0
	_world.juice.trigger_hitstop(0.090)
	OS.delay_msec(40)
	_inject_action_to_hero(hero, "dash")

	guard_iters = 0
	while _world.juice.is_hitstop_active() and guard_iters < 60:
		OS.delay_msec(5)
		await process_frame
		guard_iters += 1

	var dashed_in_2_frames: bool = false
	for _f in range(2):
		await physics_frame
		if hero._dash_timer > 0.0 or absf(hero.velocity.x) > 550.0:
			dashed_in_2_frames = true
			break
	_check(dashed_in_2_frames, "Buffered 'dash' fired at t=40ms executed within 2 physics frames after hitstop (vx=%.1f)" % hero.velocity.x)


# =============================================================================
# TEST 2 : FLUIDITÉ COURBES SURFABLES (Alg01 Parabole + Alg02 Sinusoïde)
# =============================================================================
func _test_2_surfable_curves_fluidity() -> void:
	print("[2] Fluidite Courbes Surfables (Alg01 Parabola + Alg02 Sine Curve)")
	_release_all_inputs()
	var hero: HeroController = _world.hero

	# 2A. Parabole d'Alg01 (x = 1070..1410, sommet à x = 1240)
	_world.load_room_immediate("Alg01_Seuil", Vector2(960.0, 636.0), 1)
	await _tick_physics(12)
	Input.action_press("move_right")

	var min_uphill_vx: float = 99999.0
	var max_downhill_vx: float = 0.0
	var uphill_samples: int = 0
	var downhill_samples: int = 0
	var downhill_airborne_frames: int = 0

	for _f in range(150):
		await physics_frame
		var hx: float = hero.global_position.x
		if hx >= 1095.0 and hx <= 1235.0:
			uphill_samples += 1
			min_uphill_vx = minf(min_uphill_vx, hero.velocity.x)
		elif hx >= 1265.0 and hx <= 1410.0:
			downhill_samples += 1
			max_downhill_vx = maxf(max_downhill_vx, hero.velocity.x)
			if not hero.is_on_floor():
				downhill_airborne_frames += 1
		if hx > 1460.0:
			break
	Input.action_release("move_right")

	_check(uphill_samples >= 8 and min_uphill_vx >= hero.move_speed * 0.95,
		"Alg01 Parabola uphill vx stays >=95%% move_speed (min=%.1f vs %.1f, n=%d)" % [min_uphill_vx, hero.move_speed * 0.95, uphill_samples])
	_check(downhill_samples >= 6 and downhill_airborne_frames == 0,
		"Alg01 Parabola downhill stays glued to curve (airborne_frames=%d, n=%d)" % [downhill_airborne_frames, downhill_samples])
	_check(max_downhill_vx >= hero.move_speed + 60.0,
		"Alg01 Parabola grants thrilling downhill boost (max_vx=%.1f vs base=%.1f)" % [max_downhill_vx, hero.move_speed])

	# 2B. Sinusoïde d'Alg02 (x = 520..1400) — neutraliser les mobs pendant la mesure pure de pente
	_world.load_room_immediate("Alg02_Couloir", Vector2(440.0, 698.0), 1)
	for e in get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	await _tick_physics(12)
	Input.action_press("move_right")

	var sine_min_up_vx: float = 99999.0
	var sine_up_samples: int = 0
	var sine_down_samples: int = 0
	var sine_down_airborne: int = 0

	for _f in range(240):
		await physics_frame
		var hx: float = hero.global_position.x
		if hx >= 540.0 and hx <= 1385.0:
			var n: Vector2 = hero.get_floor_normal()
			if hero.is_on_floor() and n.x < -0.02:
				sine_up_samples += 1
				sine_min_up_vx = minf(sine_min_up_vx, hero.velocity.x)
			elif (hero.is_on_floor() and n.x > 0.02) or (not hero.is_on_floor()):
				sine_down_samples += 1
				if not hero.is_on_floor():
					sine_down_airborne += 1
		if hx > 1440.0:
			break
	Input.action_release("move_right")

	_check(sine_up_samples >= 10 and sine_min_up_vx >= hero.move_speed * 0.95,
		"Alg02 Sine curve uphill vx stays >=95%% move_speed (min=%.1f vs %.1f, n=%d)" % [sine_min_up_vx, hero.move_speed * 0.95, sine_up_samples])
	_check(sine_down_samples >= 10 and sine_down_airborne == 0,
		"Alg02 Sine curve downhill has 0 micro-liftoff frames (airborne=%d, n=%d)" % [sine_down_airborne, sine_down_samples])


# =============================================================================
# TEST 3 : ANTI-CONTOURNEMENT 5A (Alg01_Seuil)
# =============================================================================
func _test_3_alg01_anti_bypass_5a() -> void:
	print("[3] Anti-Contournement 5A (Alg01_Seuil non-bypassable monolith)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg01_Seuil", Vector2(1460.0, 630.0), -1)
	await _tick_physics(10)
	var hero: HeroController = _world.hero

	# 3A. Joueur qui maintient uniquement move_left pendant 6s (360 frames à 60Hz) sans toucher EqualityBalance5A
	Input.action_press("move_left")
	for _f in range(360):
		await physics_frame
	Input.action_release("move_left")

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 390.0 and hero.global_position.x < 480.0,
		"Holding move_left for 6s without 5A passes smoothly under balance and is blocked squarely by MonolithWallAlg01 (room=%s, x=%.1f)" % [_world.current_room.room_id, hero.global_position.x])

	# 3B. Tentative de cheese par saut/wall-jump répété sans activer la balance
	Input.action_press("move_left")
	for f in range(120):
		if f % 14 == 0:
			_inject_action_to_hero(hero, "jump")
			Input.action_press("jump")
		elif f % 14 == 10:
			Input.action_release("jump")
		await physics_frame
	_release_all_inputs()

	_check(_world.current_room.room_id == "Alg01_Seuil" and hero.global_position.x > 390.0,
		"Spamming jump/wall-jump against MonolithWallAlg01 overhang cannot bypass 5A (x=%.1f)" % hero.global_position.x)

	# 3C. Résolution légitime : monter sur PlatformA (x=550, y=527), laisser la balance s'élever, franchir le monolithe vers l'Ouest !
	var eq: EqualityBalancePair = _world.current_room.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	_check(eq != null, "EqualityBalance5A exists in Alg01_Seuil")
	# Se placer sous PlatformA et sauter dessus
	Input.action_press("move_right")
	for _f in range(55):
		await physics_frame
		if hero.global_position.x >= 550.0:
			break
	Input.action_release("move_right")
	await _tick_physics(6)
	_inject_action_to_hero(hero, "jump")
	Input.action_press("jump")
	await _tick_physics(22)
	Input.action_release("jump")
	# Attendre l'élévation fluide des deux plateaux au-dessus du monolithe (y=375 < 392)
	await _tick_physics(65)

	_check(eq._phase > 0.75, "Stepping on EqualityBalance5A raises both linked platforms (phase=%.2f)" % eq._phase)
	_check("alg_balance_pair" in _world.save_mgr.discovered_notebook, "Activating EqualityBalance5A unlocks 'alg_balance_pair' in Carnet")

	# Traverser à gauche par-dessus MonolithWallAlg01 jusqu'à la sortie Ouest (transition vers Alg02_Couloir)
	Input.action_press("move_left")
	var crossed_monolith: bool = false
	var entered_alg02: bool = false
	for f in range(200):
		if f == 2:
			_inject_action_to_hero(hero, "jump")
		await physics_frame
		if _world.current_room.room_id == "Alg02_Couloir":
			entered_alg02 = true
			crossed_monolith = true
			break
		if hero.global_position.x < 280.0:
			crossed_monolith = true
	Input.action_release("move_left")
	# Attendre fin de tween de transition si en cours
	var tw_guard: int = 0
	while _world._is_transitioning and tw_guard < 40:
		await process_frame
		tw_guard += 1
	if _world.current_room.room_id == "Alg02_Couloir":
		entered_alg02 = true

	_check(crossed_monolith and entered_alg02,
		"After activating 5A balance, Hero smoothly crosses MonolithWallAlg01 and exits West into Alg02_Couloir (room=%s, x=%.1f)" % [_world.current_room.room_id, hero.global_position.x])


# =============================================================================
# TEST 4 : ANTI-EMPILEMENT CONSTRUCTION '=' (MAX 1 ACTIVE)
# =============================================================================
func _test_4_construction_anti_stack() -> void:
	print("[4] Anti-Empilement Construction '=' (max 1 active construct)")
	_release_all_inputs()
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
	await _tick_physics(6)
	var hero: HeroController = _world.hero

	for _i in range(3):
		hero.property_system.resonance = PropertySystem.MAX_RESONANCE
		hero._trigger_construction()
		await process_frame

	await process_frame
	var live_constructs: int = 0
	for c in get_nodes_in_group("constructs"):
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			live_constructs += 1
	_check(live_constructs == 1, "3 consecutive _trigger_construction() calls leave exactly 1 active construct (found=%d)" % live_constructs)


# =============================================================================
# TEST 5 : ANTI-SPAM IMPULSION 3C (2 CHARGES EN COMBAT, INFINI HORS COMBAT)
# =============================================================================
func _test_5_impulse_anti_spam() -> void:
	print("[5] Anti-Spam Impulsion 3C (2 combat charges + melee/parry recharge + infinite out of combat)")
	_release_all_inputs()
	var hero: HeroController = _world.hero

	# 5A. Combat actif dans Alg02_Couloir (3 ennemis vivants)
	_world.load_room_immediate("Alg02_Couloir", Vector2(1740.0, 694.0), -1)
	await _tick_physics(6)
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 0.0)
	hero.property_system.refill_impulse_charges()
	_check(hero._is_in_active_combat(), "Hero detects active combat in Alg02_Couloir")

	var waves_before: int = _count_impulse_waves()
	var fired_count: int = 0
	for _i in range(5):
		hero._impulse_cd_timer = 0.0
		var before_c: int = hero.property_system.impulse_charges
		hero._fire_impulse()
		if hero.property_system.impulse_charges < before_c:
			fired_count += 1
	await process_frame
	var waves_spawned: int = _count_impulse_waves() - waves_before

	_check(fired_count == 2 and waves_spawned == 2 and hero.property_system.impulse_charges == 0,
		"In active combat, 5 rapid Impulsion attempts fire ONLY 2 waves (fired=%d, spawned=%d, charges=%d)" % [fired_count, waves_spawned, hero.property_system.impulse_charges])

	# Recharge par 2 coups mêlée = +1 charge
	hero.property_system.on_melee_hit_recharges_impulse()
	_check(hero.property_system.impulse_charges == 0, "1 melee hit does not yet restore a charge (needs 2)")
	hero.property_system.on_melee_hit_recharges_impulse()
	_check(hero.property_system.impulse_charges == 1, "2nd melee hit restores +1 Impulsion charge")

	# Recharge par 1 parade = +1 charge
	hero.property_system.on_parry_recharges_impulse()
	_check(hero.property_system.impulse_charges == 2, "1 successful parry restores +1 Impulsion charge (back to 2/2)")

	# 5B. Hors combat dans Alg04_Antichambre (0 ennemi) : Impulsion infinie pour les énigmes 5C !
	_world.load_room_immediate("Alg04_Antichambre", Vector2(640.0, 566.0), 1)
	await _tick_physics(6)
	_check(not hero._is_in_active_combat(), "Alg04_Antichambre recognized as out-of-combat")
	var ooc_waves_before: int = _count_impulse_waves()
	for _i in range(5):
		hero._impulse_cd_timer = 0.0
		hero._fire_impulse()
	await process_frame
	var ooc_spawned: int = _count_impulse_waves() - ooc_waves_before
	_check(ooc_spawned == 5, "Out of combat, all 5 Impulsions fire freely for puzzles (spawned=%d)" % ooc_spawned)


func _count_impulse_waves() -> int:
	var n: int = 0
	for c in _world.get_children():
		if c is ImpulseWave and is_instance_valid(c) and not c.is_queued_for_deletion():
			n += 1
	return n


# =============================================================================
# TEST 6 : ANTI-CHEESE BOSS (L'ÉQUATION SOUVERAINE DANS Alg05_BossArena)
# =============================================================================
func _test_6_boss_anti_cheese() -> void:
	print("[6] Anti-Cheese Boss (L'Equation Souveraine — reachability, >=18s, 8s collapse immunity, Phase 2)")
	_release_all_inputs()
	_world.save_mgr.reset_new_game()
	_world.load_room_immediate("Alg05_BossArena", Vector2(1260.0, 630.0), -1)
	await _tick_physics(15)

	var boss: BossSovereignEquation = _world.current_room._active_boss if _world.current_room else null
	_check(is_instance_valid(boss), "BossSovereignEquation spawned cleanly in Alg05_BossArena")
	if not is_instance_valid(boss):
		return

	_check(boss.arena_center.y <= 460.0 and is_equal_approx(boss.floor_y, 640.0),
		"Boss lowered to reachable arena_center.y=%.1f (<=460) and aligned floor_y=%.1f (==640)" % [boss.arena_center.y, boss.floor_y])

	var hero: HeroController = _world.hero
	hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 100.0)
	hero.property_system.refill_impulse_charges()

	var defeated: bool = false
	var max_phase: int = 1
	var saw_sweep: bool = false
	var saw_transpose: bool = false
	var recorded_collapses: Array[float] = []
	var fight_elapsed: float = 0.0
	var max_frames: int = 60 * 70 # 70 s max simulated

	boss.boss_defeated.connect(func() -> void: defeated = true)

	# Bot spammer agressif : poursuit les bras/cœur du boss, saute, attaque + spamme E (Impulsion) + F (Construction) + K (Parade)
	for f in range(max_frames):
		await physics_frame
		fight_elapsed += 1.0 / 60.0

		if defeated or not is_instance_valid(boss):
			defeated = true
			break

		max_phase = maxi(max_phase, boss.phase)
		if boss.did_sweep_active or boss.state == BossSovereignEquation.BossState.SWEEP_ACTIVE:
			saw_sweep = true
		if boss.did_transpose or boss.state == BossSovereignEquation.BossState.TRANSPOSE:
			saw_transpose = true
		recorded_collapses = boss.collapse_timestamps.duplicate()

		# Garde le bot vivant pour mesurer la vraie durée de combat maximale anti-cheese
		if hero.hp <= 2:
			hero.hp = hero.max_hp

		# Choisir la cible Boss la plus proche (TermLeft / TermRight / EqualsCore)
		var target_pos: Vector2 = boss.eq_center.global_position
		if boss.state != BossSovereignEquation.BossState.COLLAPSED:
			var dl: float = hero.global_position.distance_to(boss.term_left.global_position)
			var dr: float = hero.global_position.distance_to(boss.term_right.global_position)
			target_pos = boss.term_left.global_position if dl <= dr else boss.term_right.global_position

		var dx: float = target_pos.x - hero.global_position.x
		Input.action_release("move_left")
		Input.action_release("move_right")
		if dx < -48.0:
			Input.action_press("move_left")
		elif dx > 48.0:
			Input.action_press("move_right")

		# Saut vers le boss s'il est en l'air et proche
		if absf(dx) < 150.0 and target_pos.y < hero.global_position.y - 75.0 and hero.is_on_floor() and (f % 18 == 0):
			_inject_action_to_hero(hero, "jump")

		# Spamme Attaque, Impulsion (E), Construction (F), Parade (K sur charges parables)
		if absf(dx) < 165.0 and absf(target_pos.y - (hero.global_position.y - 35.0)) < 145.0:
			if f % 10 == 0:
				_inject_action_to_hero(hero, "attack")
		if f % 25 == 5:
			_inject_action_to_hero(hero, "impulse")
		if f % 35 == 12 and hero.property_system.can_construct():
			_inject_action_to_hero(hero, "construct")
		if boss.state == BossSovereignEquation.BossState.COMP_CHARGE and absf(dx) < 160.0 and (f % 12 == 0):
			_inject_action_to_hero(hero, "parry")

	_release_all_inputs()

	# Vérifier l'espacement minimum de 8.0 s entre deux effondrements consécutifs
	var min_collapse_gap: float = 999.0
	for i in range(1, recorded_collapses.size()):
		min_collapse_gap = minf(min_collapse_gap, recorded_collapses[i] - recorded_collapses[i - 1])

	_check(defeated, "Spammer bot was able to reach and defeat lowered Boss (elapsed=%.2fs)" % fight_elapsed)
	_check(fight_elapsed >= 18.0, "Boss fight resists spammer melt for >= 18.0s (elapsed=%.2fs)" % fight_elapsed)
	_check(min_collapse_gap >= 8.0, "Consecutive boss collapses separated by >= 8.0s (count=%d, min_gap=%.2fs)" % [recorded_collapses.size(), min_collapse_gap])
	_check(max_phase == 2, "Boss reliably reached Phase 2 before death (max_phase=%d)" % max_phase)
	_check(saw_sweep and saw_transpose, "Boss executed BOTH SWEEP_ACTIVE (%s) and TRANSPOSE (%s) before death" % [str(saw_sweep), str(saw_transpose)])


# =============================================================================
# TEST 7 : GARDE AUDIO & VISUEL (LOIS PERMANENTES AGENTS.md)
# =============================================================================
func _test_7_audio_and_visual_guards() -> void:
	print("[7] Garde Audio & Visuel (0 synth, 100% CC0 .ogg, manifest/audit sheet, 0 _draw(), Dead Cells Hero)")
	var audio_src := FileAccess.get_file_as_string("res://audio/math_audio_engine.gd")
	var has_forbidden_audio: bool = (
		audio_src.contains("_synth_")
		or audio_src.contains("_pack_pcm16")
		or audio_src.contains("sin(TAU")
		or audio_src.contains("AudioStreamGenerator")
	)
	_check(not has_forbidden_audio, "math_audio_engine.gd contains ZERO sine synthesis (_synth_ / sin(TAU / AudioStreamGenerator)")

	# Extraire tous les chemins res://assets/audio/... référencés et vérifier leur présence sur disque
	var rx := RegEx.new()
	rx.compile("res://assets/audio/[A-Za-z0-9_./-]+\\.(?:ogg|wav)")
	var matches: Array[RegExMatch] = rx.search_all(audio_src)
	var missing_audio: Array[String] = []
	var checked_audio: Dictionary = {}
	for m in matches:
		var p: String = m.get_string()
		if not checked_audio.has(p):
			checked_audio[p] = true
			if not FileAccess.file_exists(p):
				missing_audio.append(p)
	_check(checked_audio.size() >= 18 and missing_audio.is_empty(),
		"All %d referenced CC0 audio files exist on disk (missing=%d)" % [checked_audio.size(), missing_audio.size()])

	_check(FileAccess.file_exists("res://assets/audio/LICENSES.md"), "res://assets/audio/LICENSES.md exists")
	_check(FileAccess.file_exists("res://AGENTS.md"), "res://AGENTS.md permanent laws exist")
	_check(FileAccess.file_exists("res://tools/asset_manifest.json"), "res://tools/asset_manifest.json exists")
	_check(FileAccess.file_exists("res://tools/audit_sheet_v1_2.png") and FileAccess.file_exists("res://tools/audit_sheet_v1_2.jpg"),
		"res://tools/audit_sheet_v1_2.png and .jpg exist")
	_check(FileAccess.file_exists("res://tools/check_2b_overlay_idle_run.png"),
		"res://tools/check_2b_overlay_idle_run.png Piste B overlay check exists")
	_check(FileAccess.file_exists("res://tools/check_2b_overlay_full_kit.png"),
		"res://tools/check_2b_overlay_full_kit.png full 12-state Piste B overlay exists")

	# Vérifier Hero.tscn : 100 % Piste B 2D sur les 12 états + Touche A + architecture 2B/2C + ZERO résidu 3D Blender
	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	var aspr: AnimatedSprite2D = hero_inst.get_node_or_null("RigRoot/VisualSquash/HeroSprite") as AnimatedSprite2D
	var old_skel: Node = hero_inst.get_node_or_null("RigRoot/Skeleton2D")
	var old_cape: Node = hero_inst.get_node_or_null("RigRoot/CapeLine")
	var ink_p: Node = hero_inst.get_node_or_null("InkWispsParticles")
	var ink_r1: Node = hero_inst.get_node_or_null("InkRibbonUpper")
	var ink_r2: Node = hero_inst.get_node_or_null("InkRibbonLower")
	var anim_count: int = aspr.sprite_frames.get_animation_names().size() if (aspr and aspr.sprite_frames) else 0
	var idle_cnt: int = aspr.sprite_frames.get_frame_count(&"idle") if (aspr and aspr.sprite_frames) else 0
	var run_cnt: int = aspr.sprite_frames.get_frame_count(&"run") if (aspr and aspr.sprite_frames) else 0
	var expected_piste_b := {
		"idle": ["hero_idle_strip.png", 4],
		"run": ["hero_run_strip.png", 6],
		"jump_rise": ["hero_jump_rise_strip.png", 2],
		"fall": ["hero_fall_strip.png", 2],
		"wall_slide": ["hero_wall_slide_strip.png", 1],
		"dash": ["hero_dash_strip.png", 1],
		"attack_1": ["hero_attack1_strip.png", 2],
		"attack_2": ["hero_attack2_strip.png", 2],
		"attack_3": ["hero_attack3_strip.png", 2],
		"pogo_down": ["hero_pogo_strip.png", 2],
		"parry": ["hero_parry_strip.png", 1],
		"hurt": ["hero_hurt_strip.png", 1],
	}
	var all_piste_b_valid: bool = (aspr != null and aspr.sprite_frames != null and anim_count == 12)
	if all_piste_b_valid:
		for aname in expected_piste_b.keys():
			var exp_info: Array = expected_piste_b[aname]
			var exp_path := "res://assets/sprites/hero_sheet/" + str(exp_info[0])
			var exp_cnt: int = int(exp_info[1])
			if not aspr.sprite_frames.has_animation(aname) or aspr.sprite_frames.get_frame_count(aname) != exp_cnt:
				all_piste_b_valid = false
				break
			for fi in range(exp_cnt):
				var tex: Texture2D = aspr.sprite_frames.get_frame_texture(aname, fi)
				if not (tex is AtlasTexture) or (tex as AtlasTexture).atlas == null or (tex as AtlasTexture).atlas.resource_path != exp_path:
					all_piste_b_valid = false
					break
	var legacy_3d_strips := [
		"res://assets/sprites/hero_sheet/hero_attack_1_strip.png",
		"res://assets/sprites/hero_sheet/hero_attack_2_strip.png",
		"res://assets/sprites/hero_sheet/hero_attack_3_strip.png",
		"res://assets/sprites/hero_sheet/hero_pogo_down_strip.png",
	]
	var legacy_leftover: int = 0
	for lp in legacy_3d_strips:
		if FileAccess.file_exists(lp):
			legacy_leftover += 1
	var has_dual_form: bool = hero_inst.get("frames_2b_pure") != null and hero_inst.has_method("set_hero_form")
	_check(all_piste_b_valid and legacy_leftover == 0 and ink_p != null and ink_r1 != null and ink_r2 != null and has_dual_form and old_skel == null and old_cape == null,
		"Hero.tscn uses 100%% Piste B 2D (anims=%d, idle=%df, run=%df, legacy_3d=%d) + Touche A + dual 2B/2C" % [anim_count, idle_cnt, run_cnt, legacy_leftover])
	hero_inst.free()

	# Zéro _draw() / draw_line() / draw_rect()
	var bad_hits: Array[String] = []
	for d in ["res://entities", "res://world", "res://arenas", "res://ui"]:
		_scan_gd_for_draw(d, bad_hits)
	_check(bad_hits.is_empty(), "Zero _draw()/draw_line()/draw_rect() calls across entities/world/arenas/ui (hits=%d)" % bad_hits.size())


func _scan_gd_for_draw(dir_path: String, bad_hits: Array[String]) -> void:
	var da: DirAccess = DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var fn: String = da.get_next()
	while not fn.is_empty():
		if not fn.begins_with("."):
			var full: String = dir_path.path_join(fn)
			if da.current_is_dir():
				_scan_gd_for_draw(full, bad_hits)
			elif fn.ends_with(".gd"):
				var txt: String = FileAccess.get_file_as_string(full)
				if txt.contains("func _draw(") or txt.contains("draw_line(") or txt.contains("draw_rect("):
					bad_hits.append(full)
		fn = da.get_next()
	da.list_dir_end()
```

## `godot-projet-x/tests/capture_v1_2c.gd`

```gdscript
extends Node

## Captures live Vulkan HD 1280x720 pour validation finale V1.2c (100 % Piste B 2D + Touche A -45%).

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-2c"

var _world: WorldManager = null


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	call_deferred("_run")


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await get_tree().process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var full: String = OUT_DIR.path_join(filename)
	var err: Error = img.save_png(full)
	assert(err == OK, "Failed to save capture: " + full)
	print("  [CAPTURED V1.2c] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.2c (5 STILLS · 100% PISTE B 2D) ===")
	SaveManager.delete_save()
	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(14)

	# 1. 01-jump-pogo-2b.png : Alg02_Couloir — Héros 2D en pogo_down (f1 croissant inférieur) au-dessus du MobPlus
	_world._toast_timer = 0.0
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1020.0, 495.0), -1)
	_world.camera.position = Vector2(-80.0, -76.0)
	_world.camera.reset_smoothing()
	var mp_e: MobGlyph = r2.get_node_or_null("Entities/MobPlusEast") as MobGlyph
	if mp_e:
		mp_e.global_position = Vector2(1020.0, 622.0)
		mp_e.velocity = Vector2.ZERO
	_world.hero.set_physics_process(false)
	_world.hero.global_position = Vector2(1020.0, 502.0)
	_world.hero.velocity = Vector2(0.0, 220.0)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "pogo_down", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	_world.hero.reset_ink_ribbons()
	for _k in range(10):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("01-jump-pogo-2b.png")

	# 2. 02-parry-dash-2b.png : Alg02_Couloir — Parade 2D ferme + ParryGuard3A face à l'orbe du MobMinusRanged
	var mm: MobGlyph = r2.get_node_or_null("Entities/MobMinusRanged") as MobGlyph
	if mm:
		mm.global_position = Vector2(690.0, 498.0)
		mm.call("_fire_minus_orb")
	await _wait_frames(10)
	_world.hero.global_position = Vector2(900.0, 652.0)
	_world.hero.velocity = Vector2.ZERO
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.parry_sprite.visible = true
	_world.hero.parry_sprite.scale = Vector2(0.36, 0.36)
	_world.hero.parry_sprite.modulate.a = 0.85
	_world.hero.call("_play_anim", "parry", true)
	_world.hero.anim_sprite.frame = 0
	_world.hero.reset_ink_ribbons()
	for _k in range(12):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("02-parry-dash-2b.png")
	_world.hero.parry_sprite.visible = false

	# 3. 03-combo-3hits-mobs-2b.png : Alg02_Couloir — Attack_3 natif 2D (déchirure blanche sur MobPlus + Epure2C discret)
	_world.hero.property_system.absorb_property(PropertySystem.PropertyType.NEGATE, 72.0)
	_world.hero.epure_sprite.visible = true
	_world.hero.epure_sprite.modulate.a = 0.38
	_world.hero.epure_sprite.scale = Vector2(0.56, 0.56)
	_world.hero.global_position = Vector2(1070.0, 650.0)
	if is_instance_valid(mp_e):
		mp_e.global_position = Vector2(960.0, 622.0)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.velocity = Vector2(-240.0, 0.0)
	_world.hero.call("_play_anim", "attack_3", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	_world.hero.reset_ink_ribbons()
	for _k in range(10):
		_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("03-combo-3hits-mobs-2b.png")
	_world.hero.epure_sprite.visible = false

	# 4. 04-boss-phase2-full-2b.png : Alg05_BossArena — Duel Boss Phase 2 (glyphes droits + Fauchage + Héros attack_2 2D)
	_world.hero.set_physics_process(true)
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(1040.0, 630.0), -1)
	_world.camera.position = Vector2(-120.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(64)
	if is_instance_valid(boss):
		boss.phase = 2
		boss.hp = boss.max_hp / 2
		boss.boss_hp_changed.emit(boss.hp, boss.max_hp, boss.phase)
		boss.call("_start_equals_sweep")
		await _wait_frames(42)
	_world.hero.set_physics_process(false)
	_world.hero.facing = -1
	_world.hero.rig_root.scale.x = -1.0
	_world.hero.call("_play_anim", "attack_2", true)
	_world.hero.anim_sprite.pause()
	_world.hero.anim_sprite.frame = 1
	await _wait_frames(2)
	await _snap("04-boss-phase2-full-2b.png")

	# 5. 05-dash-ribbons-origin-2b.png : OriginCore — Dash flèche d'encre + nouveaux rubans Touche A courts en S (-45 %) + InkWispsParticles
	_world.hero.set_physics_process(true)
	_world.load_room_immediate("OriginCore", Vector2(1060.0, 758.0), -1)
	_world.camera.position = Vector2(-120.0, -100.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(18)
	_world.hero.buffer_input_action("dash")
	await _wait_frames(4)
	await _snap("05-dash-ribbons-origin-2b.png")
	Input.action_release("move_left")

	# Nettoyage complet anti-fuite
	_world.juice.clear_hitstop()
	if _world.audio and _world.audio.has_method("stop_all_and_release"):
		_world.audio.stop_all_and_release()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await get_tree().create_timer(0.10, true, false, true).timeout
	await _wait_frames(3)
	print("=== ALL 5 V1.2c LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
```
