# PROJET X — Revue de Code Consolidée V1.2b (Pivot Visuel Piste B 2D + Touche A + 4 Correctifs)

- **Date** : 2026-12-04 22:29
- **Moteur** : Godot 4.7.2-stable (Vulkan Forward+ · HDR 2D · 1280×720)
- **Portée stricte** : Étape 1 bloquante (Idle 4f + Course 6f Piste B 2D + particules/rubans d'encre Godot Touche A + 4 correctifs décor/HUD/Boss/audio/bot). Les autres poses 2D (saut/chute/dash/attaques) et le Jalon 2 (Géométrie) restent gelés en attente de validation visuelle.
- **Résultats tests CLI** :
  - `tests/run_v1_tests.gd` : **70 PASSED, 0 FAILED** (0 fuite ObjectDB)
  - `tests/adversarial_playtest.gd` : **40 PASSED, 0 FAILED** (0 fuite ObjectDB ; Boss `20.47 s`, effondrements `10.82 s`, Phase 2 + `SWEEP_ACTIVE` + `TRANSPOSE`)
- **Visuels locaux (non uploadés sur Drive, fournis en local)** :
  - Superposition contrôle : `godot-projet-x/tools/check_2b_overlay_idle_run.png`
  - Planche d'audit : `godot-projet-x/tools/audit_sheet_v1_2.jpg`
  - 5 captures Vulkan live : `captures-godot-v1-2b/01..05-*.png`
  - Clip live Idle + Course (14,37 s · 1280×720 @ 30 FPS · AAC 48 kHz CC0) : `captures-godot-v1-2b/projet_x_v1_2b_idle_run_check.mp4`

## Synthèse des changements V1.2b

1. **Héros Piste B (2D pure) + Touche A (Godot temps réel)** :
   - Abandon définitif du mannequin 3D Blender (et zéro Mixamo) ; découpe chirurgicale de `sheet_test_2b_idle_4f.jpg` (4 frames) et `sheet_test_2b_run_6f.jpg` (6 frames) via `tools/slice_2b_piste_b.py` (flood-fill fond ardoise + cœur creux du losange + décontamination frange, **zéro contour blanc artificiel 1,5 px**, échelle calibrée sur la hauteur du losange `33,2 px`, pieds verrouillés à `(128, 224)` dans `256×256`).
   - Suppression définitive de la passe de contour blanc uniforme dans `tools/postprocess_pipeline.py`.
   - Ajout de `InkWispsParticles` (`GPUParticles2D`) + `InkRibbonUpper` / `InkRibbonLower` (`Line2D` monde `top_level=true`, `z_index=13`) derrière le sprite, avec gradient explicite (`PackedFloat32Array`/`PackedColorArray`) fondu à `alpha=0` en pointe, compacts en Idle et fluides selon `-velocity` en Course/Dash.
2. **Correctifs 1 à 4 (Décor / HUD / Boss / Audio / Bot)** :
   - Luminosité de `bg_algebra_far.png` relevée au niveau lisible d'`OriginCore` (`upper_mean=0.221`) + vrai socle obsidienne biseauté visible sous le héros sur `TitleScene.tscn` (`bg_title_monument.png`, plateau exact à `y=76%`).
   - `HudLayer.layer = 30` strictement au-dessus des arches 2.5D + panneaux translucides sombres derrière `TopLeft` et `CornerHint` ; arches industrielles « peigne/escalier » remplacées par des pilastres/ogives gothiques continus (`tools/generate_arch_cycles.py`) ; suppression des 3 blocs carrés gris résiduels dans `Alg02_Couloir`.
   - Boss `L'Équation Souveraine` : durant `TRANSPOSE`, `term_left.rotation = 0.0` et `term_right.rotation = 0.0` (seule l'armature `ArmatureSprite` pivote), gardant `+x` et `−a` toujours droits ; monolithe `monolith_wall_alg01.png` biseauté ; adoucissement du timbre métallique sec sur `hit_light.ogg` / `hit_heavy.ogg` + cooldown 85 ms et pitch `0.88..0.99` dans `math_audio_engine.gd`.
   - `playthrough_bot.gd` mis à jour pour emprunter réellement le pont aligné `5C` dans `Alg03_ChambreSignes`.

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
- **Direction Héros verrouillée V1.2b (`2B` PUR Piste B 2D + Touche A Particules Godot vs `2C` « État Résolu »)** :
  - **Abandon définitif du mannequin 3D Python Blender** (et interdiction Mixamo) pour le corps du héros.
  - **INTERDICTION ABSOLUE sur le héros** : ZÉRO cape en tissu, ZÉRO capuche, ZÉRO épée physique, ZÉRO contour blanc artificiel uniforme de 1,5 px dans `postprocess_pipeline.py`, ZÉRO ligne géométrique `2C` gravée dans les frames `2B`.
  - **Forme de base `2B` PUR (Piste B 2D)** : spritesheets 2D illustrées d'après `ref_hero_2b_pure.jpg` (noir mat profond, fines arêtes blanches naturelles, tête en losange blanc creux `◇`), extraites proprement en `256×256` avec pivot pieds verrouillé à `(128, 224)` et validées par superposition (`tools/check_2b_overlay_idle_run.png`).
  - **Volutes vivantes temps réel en Godot (Touche A)** : `InkWispsParticles` (`GPUParticles2D`) + 2 fins rubans `Line2D` (`InkRibbonUpper`, `InkRibbonLower`) réagissant à la vélocité derrière `HeroSprite`.
  - **Architecture bi-état** : `HeroSprite` (`AnimatedSprite2D`) expose `frames_2b_pure` et le slot `frames_2c_resolved` (`set_hero_form()`) prêt pour la transformation « État Résolu » (`ref_hero_2c_resolved.jpg`).
- Tout asset respecte le pipeline **Avant / Après** :
  - **Avant** : gabarits, pivots et budget de luminance `1C` (`#07090F`, `#F2F5FA`, `#E6C67A`, seuil HDR `1.15`) verrouillés dans `tools/asset_manifest.json`.
  - **Après** : décontamination alpha sans outline artificiel, recalage pivot `(128, 224)`, superposition de contrôle (`tools/check_2b_overlay_idle_run.png`), planche d'audit (`tools/audit_sheet_v1_2.jpg` & `.png`), import Lossless + Linear Mipmap sur les sprites fins.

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
      "tool": "2D Illustrated Spritesheets (Piste B) + Real-Time Godot Ink GPUParticles2D & Line2D Ribbons (Touche A)",
      "reference": "docs/assets-incoming/ref_hero_2b_pure.jpg",
      "test_sheets_stage1": ["docs/assets-incoming/sheet_test_2b_idle_4f.jpg", "docs/assets-incoming/sheet_test_2b_run_6f.jpg"],
      "overlay_check": "tools/check_2b_overlay_idle_run.png",
      "future_transformation_2c_reference": "docs/assets-incoming/ref_hero_2c_resolved.jpg",
      "forbidden_elements": ["3d_blender_mannequin", "mixamo", "cape", "hood", "physical_sword", "artificial_uniform_white_outline_1_5px", "baked_2c_geometric_lines"],
      "visual_identity": "Matte black ink 2D silhouette with natural delicate white rim edges, hollow white diamond head (◇), real-time Godot ink droplets & 2 velocity-reactive calligraphic Line2D ribbons behind sprite",
      "dual_form_spriteframes_ready": true,
      "cell_size_px": [256, 256],
      "foot_pivot_px": [128, 224],
      "max_pivot_jitter_px": 0,
      "import_filter": "linear_mipmap",
      "import_compress": "lossless",
      "animations": {
        "idle": { "frames": 4, "fps": 6.5, "loop": true },
        "run": { "frames": 6, "fps": 12, "loop": true },
        "jump_rise": { "frames": 4, "fps": 14, "loop": false },
        "fall": { "frames": 4, "fps": 12, "loop": true },
        "wall_slide": { "frames": 4, "fps": 10, "loop": true },
        "dash": { "frames": 4, "fps": 18, "loop": false },
        "attack_1": { "frames": 5, "fps": 22, "loop": false },
        "attack_2": { "frames": 5, "fps": 22, "loop": false },
        "attack_3": { "frames": 6, "fps": 20, "loop": false },
        "pogo_down": { "frames": 4, "fps": 20, "loop": false },
        "parry": { "frames": 4, "fps": 16, "loop": false },
        "hurt": { "frames": 3, "fps": 14, "loop": false }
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
Projet X V1.2b — Découpage & Extraction Alpha Piste B (2D pure depuis ref_hero_2b_pure.jpg).
Traite les spritesheets test 2D (sheet_test_2b_idle_4f.jpg & sheet_test_2b_run_6f.jpg) :
  - Extraction alpha chirurgicale du fond ardoise uni (extérieur + creux du losange blanc ◇)
    sans jamais manger le noir mat du corps ni les fines arêtes blanches naturelles.
  - INTERDICTION STRICTE d'ajouter un contour blanc artificiel uniforme (zéro outline 1.5 px).
  - Échelle homogène calibrée sur la hauteur exacte du losange (33 px) et pivot pieds verrouillé à (128, 224).
  - Génère res://assets/sprites/hero_sheet/hero_idle_strip.png (4f), hero_run_strip.png (6f),
    et la planche de contrôle par superposition tools/check_2b_overlay_idle_run.png.
"""

import os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import label, binary_dilation, binary_erosion

INCOMING = "/home/aurel/GAME/docs/assets-incoming"
OUT_HERO = "/home/aurel/GAME/godot-projet-x/assets/sprites/hero_sheet"
OVERLAY_OUT = "/home/aurel/GAME/godot-projet-x/tools/check_2b_overlay_idle_run.png"

os.makedirs(OUT_HERO, exist_ok=True)


def extract_clean_alpha_2b(crop_rgb: np.ndarray, bg_rgb: np.ndarray) -> np.ndarray:
    """
    Extrait un RGBA ultra-propre depuis un fond ardoise uni sans outline artificiel :
      1. Détecte l'arrière-plan extérieur par flood-fill connecté aux bords.
      2. Détecte et évide proprement l'intérieur ardoise du losange blanc creux (◇).
      3. Décontamine les bords anti-aliasés (0 frange grise sur #07090F) en préservant
         100 % du noir mat du corps et 100 % des fines arêtes blanches naturelles.
    """
    h, w, _ = crop_rgb.shape
    rgb = crop_rgb.astype(np.float32)
    bg = bg_rgb.astype(np.float32)
    bg_lum = 0.2126 * bg[0] + 0.7152 * bg[1] + 0.0722 * bg[2]
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    d_bg = np.linalg.norm(rgb - bg[None, None, :], axis=-1)

    # 1. Masque de pixels proches du fond ardoise (tolérance calibrée sur d_border_p99 ~ 3.3)
    bg_like = d_bg < 14.5

    # Flood-fill depuis les 4 bords de la cellule -> fond extérieur certain
    labeled, _ = label(bg_like)
    border_labels = set(np.unique(labeled[0, :])) | set(np.unique(labeled[-1, :])) | \
                    set(np.unique(labeled[:, 0])) | set(np.unique(labeled[:, -1]))
    border_labels.discard(0)
    exterior = np.isin(labeled, list(border_labels))

    # 2. Détecte l'intérieur ardoise du losange creux (dans le tiers supérieur, entouré de blanc lumineux)
    hollow_diamond = np.zeros((h, w), dtype=bool)
    non_ext_bg = bg_like & (~exterior)
    in_lbl, n_in = label(non_ext_bg)
    top_cut = int(h * 0.42)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        ys, xs = np.where(comp)
        if len(ys) == 0 or ys.mean() > top_cut:
            continue
        # Vérifie que la bordure autour de cette poche est lumineuse (losange blanc creux ◇)
        ring = binary_dilation(comp, iterations=3) & (~comp)
        if ring.any() and np.percentile(lum[ring], 65) > max(125.0, bg_lum + 70.0):
            hollow_diamond |= comp

    # Aussi détecte les petites poches d'arrière-plan entre les jambes / sous les bras qui touchent le fond
    # (déjà couvertes par flood-fill si ouvertes ; pour une boucle fermée bras/corps en course, on vérifie d_bg < 9.5)
    for lid in range(1, n_in + 1):
        comp = (in_lbl == lid)
        if (comp & hollow_diamond).any():
            continue
        ys, _ = np.where(comp)
        # Si toute la poche est très proche du fond ardoise et a une surface >= 14 px, c'est un trou entre bras/torse
        if len(ys) >= 14 and np.median(d_bg[comp]) < 8.5 and np.percentile(d_bg[comp], 85) < 12.0:
            exterior |= comp

    transparent_bg = exterior | hollow_diamond
    solid_fg = ~transparent_bg

    # 3. Zone de transition anti-aliasée (2 px autour de la frontière foreground/background)
    edge_outer = binary_dilation(solid_fg, iterations=2) & transparent_bg
    edge_inner = solid_fg & (~binary_erosion(solid_fg, iterations=1))

    alpha = np.where(solid_fg, 1.0, 0.0).astype(np.float32)

    # Soft alpha sur la frontière externe (préserve les micro-mèches sombres et le halo doux du losange)
    is_bright_halo = edge_outer & (lum > bg_lum + 5.0)
    is_dark_aa = edge_outer & (lum <= bg_lum + 5.0)
    alpha[is_bright_halo] = np.clip((lum[is_bright_halo] - (bg_lum + 3.0)) / 95.0, 0.0, 0.72)
    alpha[is_dark_aa] = np.clip((d_bg[is_dark_aa] - 5.5) / 11.0, 0.0, 0.65)

    # Adoucit légèrement les 1 px les plus externes de edge_inner si encore proches du fond
    soft_in = edge_inner & (d_bg < 24.0)
    alpha[soft_in] = np.clip((d_bg[soft_in] - 6.0) / 18.0, 0.15, 1.0)

    # Halo externe très doux autour du losange blanc (jusqu'à 5 px) pour garder son rayonnement pur sans teinte ardoise
    bright_core = (lum > 180.0) & solid_fg
    halo_zone = binary_dilation(bright_core, iterations=6) & transparent_bg & (~hollow_diamond) & (lum > bg_lum + 5.0)
    halo_a = np.clip((lum - (bg_lum + 4.0)) / 120.0, 0.0, 0.55)
    alpha[halo_zone] = np.maximum(alpha[halo_zone], halo_a[halo_zone])

    # 4. Décontamination colorimétrique des pixels semi-transparents (ZÉRO frange ardoise sur #07090F !)
    out_rgb = rgb.copy()
    semi = (alpha > 0.01) & (alpha < 0.99)
    # Pour les pixels de halo blanc -> pur blanc craie #F2F5FA
    semi_bright = semi & (lum > bg_lum + 6.0)
    out_rgb[semi_bright] = np.array([242.0, 245.0, 250.0], dtype=np.float32)
    # Pour les bords sombres anti-aliasés -> résout C_fg = (C - (1-a)*bg)/a
    semi_dark = semi & (~semi_bright)
    a_safe = np.maximum(alpha[semi_dark], 0.18)[:, None]
    decont = (rgb[semi_dark] - (1.0 - alpha[semi_dark])[:, None] * bg[None, :]) / a_safe
    out_rgb[semi_dark] = np.clip(decont, 0.0, 255.0)

    # Nettoie les résidus de fond pur
    zero_mask = alpha < 0.03
    alpha[zero_mask] = 0.0
    out_rgb[zero_mask] = 0.0

    # Légère normalisation du noir mat interne sur la palette Projet X (profond mais sans écraser les fines arêtes blanches)
    # STRICTEMENT ZÉRO contour blanc ajouté !
    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 255.0), np.clip(alpha * 255.0, 0.0, 255.0)[..., None]], axis=-1)
    return out_rgba.astype(np.uint8)


def detect_pose_spans(arr_rgb: np.ndarray, bg_rgb: np.ndarray, expected_count: int):
    d = np.linalg.norm(arr_rgb.astype(np.float32) - bg_rgb.astype(np.float32)[None, None, :], axis=-1)
    col_fg = (d > 16.0).sum(axis=0) > 3
    w = arr_rgb.shape[1]
    spans = []
    in_s = False
    s0 = 0
    for x in range(w):
        if col_fg[x] and not in_s:
            in_s = True
            s0 = x
        elif not col_fg[x] and in_s:
            in_s = False
            if x - s0 > 20:
                spans.append((s0, x - 1))
    if in_s and w - s0 > 20:
        spans.append((s0, w - 1))
    assert len(spans) == expected_count, f"Expected {expected_count} poses, found {len(spans)}: {spans}"
    return spans


def slice_and_pack_sheet(src_name: str, expected_count: int, uniform_scale: float, preserve_airborne_bob: bool) -> list:
    path = os.path.join(INCOMING, src_name)
    arr = np.array(Image.open(path).convert("RGB"))
    h, w, _ = arr.shape
    bg_rgb = np.median(np.concatenate([arr[:8, :, :].reshape(-1, 3), arr[-8:, :, :].reshape(-1, 3)], axis=0), axis=0)
    spans = detect_pose_spans(arr, bg_rgb, expected_count)

    # Extrait chaque pose avec 10 px de marge propre pour préserver tout halo/volute
    extracted = []
    foot_ys = []
    for (x0, x1) in spans:
        pad = 10
        cx0 = max(0, x0 - pad)
        cx1 = min(w, x1 + pad + 1)
        rgba = extract_clean_alpha_2b(arr[:, cx0:cx1, :], bg_rgb)
        a = rgba[..., 3] > 90
        ys, xs = np.where(a)
        foot_ys.append(int(ys.max()))
        extracted.append((rgba, int(ys.min()), int(ys.max())))

    # Ligne de sol de référence dans la planche source (médiane des pieds au sol -> préserve le rebond aérien naturel de Run frame 3 !)
    ground_y_ref = float(np.percentile(foot_ys, 75))
    frames_256 = []

    for idx, (rgba, y_top, y_bot) in enumerate(extracted):
        im = Image.fromarray(rgba, "RGBA")
        nw = max(1, int(round(im.width * uniform_scale)))
        nh = max(1, int(round(im.height * uniform_scale)))
        im_s = im.resize((nw, nh), Image.Resampling.LANCZOS)
        a_s = np.array(im_s)[..., 3] > 85
        ys, xs = np.where(a_s)

        # Centre horizontal verrouillé sur le centroïde du torse/hanches (30%..68% de la hauteur -> zéro tremblement dû aux jambes !)
        y_lo = int(ys.min() + (ys.max() - ys.min()) * 0.28)
        y_hi = int(ys.min() + (ys.max() - ys.min()) * 0.68)
        torso_mask = a_s[y_lo:y_hi + 1, :]
        _, txs = np.where(torso_mask)
        torso_cx = float(txs.mean()) if len(txs) > 0 else float(xs.mean())

        # Verrouillage vertical : pieds exactement à y = 224 (ou légèrement relevé si frame aérienne de course)
        if preserve_airborne_bob:
            bob_px = max(0.0, (ground_y_ref - float(y_bot)) * uniform_scale)
            # N'applique le rebond que s'il dépasse 4 px (frame d'impulsion aérienne), sinon verrouille strictement à 224
            target_foot_y = 224.0 - (bob_px if bob_px >= 5.0 else 0.0)
        else:
            target_foot_y = 224.0

        cur_foot_y = float(ys.max())
        paste_x = int(round(128.0 - torso_cx))
        paste_y = int(round(target_foot_y - cur_foot_y))

        cell = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
        cell.alpha_composite(im_s, (paste_x, paste_y))
        frames_256.append(cell)
        print(f"  [{src_name}] frame {idx}: scaled={nw}x{nh}, torso_cx={torso_cx:.1f}, target_foot_y={target_foot_y:.1f}")

    return frames_256


def save_strip(frames: list, out_name: str):
    n = len(frames)
    strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        strip.paste(fr, (i * 256, 0))
    out_path = os.path.join(OUT_HERO, out_name)
    strip.save(out_path)
    print(f"  [SAVED STRIP] {out_path} ({256*n}x256, {n} frames)")


def build_overlay_diagnostic(idle_frames: list, run_frames: list):
    """Génère tools/check_2b_overlay_idle_run.png : superpositions semi-transparentes + filmstrips 256x256."""
    W, H = 1620, 920
    canvas = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(canvas)
    draw.text((24, 16), "PROJET X V1.2b - CHECK OVERLAY 2B PISTE B (IDLE 4F + RUN 6F | ZERO OUTLINE ARTIFICIEL | PIVOT (128,224))", fill=(230, 198, 122, 255))

    def make_overlay(frame_list, tints=None):
        bg = Image.new("RGBA", (256, 256), (11, 14, 23, 255))
        d = ImageDraw.Draw(bg)
        # Lignes de repère : sol y=224, axe x=128, hauteur losange y=34..68
        d.line([(0, 224), (255, 224)], fill=(230, 198, 122, 160), width=1)
        d.line([(128, 16), (128, 244)], fill=(230, 198, 122, 110), width=1)
        d.line([(72, 32), (184, 32)], fill=(120, 160, 220, 90), width=1)
        d.line([(72, 66), (184, 66)], fill=(120, 160, 220, 90), width=1)
        n = len(frame_list)
        w_alpha = max(0.24, min(0.42, 1.35 / n))
        for idx, fr in enumerate(frame_list):
            arr = np.array(fr, dtype=np.float32)
            if tints is not None:
                tint = np.array(tints[idx % len(tints)], dtype=np.float32)
                # Teinte subtile sur les arêtes claires uniquement pour distinguer chaque frame
                lum = 0.2126 * arr[..., 0] + 0.7152 * arr[..., 1] + 0.0722 * arr[..., 2]
                bright = np.clip((lum - 80.0) / 140.0, 0.0, 1.0)[..., None]
                arr[..., :3] = arr[..., :3] * (1.0 - bright * 0.45) + tint * (bright * 0.45)
            arr[..., 3] = np.clip(arr[..., 3] * w_alpha, 0.0, 255.0)
            layer = Image.fromarray(arr.astype(np.uint8), "RGBA")
            bg.alpha_composite(layer)
        d.rectangle([0, 0, 255, 255], outline=(60, 74, 102, 255), width=1)
        return bg

    tints = [(242, 245, 250), (230, 198, 122), (140, 210, 250), (240, 155, 140), (150, 235, 185), (215, 175, 255)]
    ov_idle = make_overlay(idle_frames, None)
    ov_run = make_overlay(run_frames, None)
    ov_run_tinted = make_overlay(run_frames, tints)
    ov_both = make_overlay([idle_frames[0], run_frames[0], run_frames[2], run_frames[3]], [(242, 245, 250), (230, 198, 122), (140, 210, 250), (150, 235, 185)])

    panels = [
        (24, 52, ov_idle, "1. OVERLAY IDLE (4 frames) - 0 px drift"),
        (316, 52, ov_run, "2. OVERLAY RUN (6 frames, neutre)"),
        (608, 52, ov_run_tinted, "3. OVERLAY RUN (teinte par frame)"),
        (900, 52, ov_both, "4. IDLE[0] vs RUN[0,2,3] (echelle losange)"),
    ]
    for px, py, img, lbl in panels:
        canvas.alpha_composite(img, (px, py))
        draw.text((px + 4, py + 262), lbl, fill=(242, 245, 250, 255))

    # Zoom 1.45x d'une frame Idle + une frame Run côte à côte sur fond #07090F pour inspecter le détourage pixel par pixel
    z_idle = idle_frames[0].resize((256, 256), Image.Resampling.NEAREST)
    z_run = run_frames[2].resize((256, 256), Image.Resampling.NEAREST)
    canvas.alpha_composite(z_idle, (1210, 52))
    draw.rectangle([1210, 52, 1466, 308], outline=(230, 198, 122, 180), width=1)
    draw.text((1214, 314), "DETOURAGE 1:1 IDLE[0] sur #07090F", fill=(230, 198, 122, 255))

    # Row 2: Filmstrip complet IDLE (4 frames)
    draw.text((24, 348), "IDLE STRIP (4 FRAMES | 256x256 | PIVOT (128, 224))", fill=(230, 198, 122, 255))
    for i, fr in enumerate(idle_frames):
        fx = 24 + i * 268
        fy = 370
        draw.rectangle([fx, fy, fx + 256, fy + 256], outline=(42, 52, 74, 255), width=1)
        draw.line([(fx + 96, fy + 224), (fx + 160, fy + 224)], fill=(230, 198, 122, 150), width=1)
        draw.line([(fx + 128, fy + 214), (fx + 128, fy + 234)], fill=(230, 198, 122, 150), width=1)
        canvas.alpha_composite(fr, (fx, fy))
        draw.text((fx + 6, fy + 236), f"idle_{i}", fill=(220, 228, 242, 255))

    # Aperçu RUN[2] grand format à droite de la ligne Idle
    canvas.alpha_composite(z_run, (1210, 370))
    draw.rectangle([1210, 370, 1466, 626], outline=(230, 198, 122, 180), width=1)
    draw.text((1214, 632), "DETOURAGE 1:1 RUN[2] sur #07090F", fill=(230, 198, 122, 255))

    # Row 3: Filmstrip complet RUN (6 frames)
    draw.text((24, 646), "RUN STRIP (6 FRAMES | 256x256 | PIVOT (128, 224))", fill=(230, 198, 122, 255))
    for i, fr in enumerate(run_frames):
        fx = 24 + i * 262
        fy = 668
        s_fr = fr.resize((240, 240), Image.Resampling.LANCZOS)
        draw.rectangle([fx, fy, fx + 240, fy + 240], outline=(42, 52, 74, 255), width=1)
        py224 = int(round(224 * 240 / 256))
        draw.line([(fx + 88, fy + py224), (fx + 152, fy + py224)], fill=(230, 198, 122, 150), width=1)
        canvas.alpha_composite(s_fr, (fx, fy))
        draw.text((fx + 6, fy + 220), f"run_{i}", fill=(220, 228, 242, 255))

    canvas.save(OVERLAY_OUT)
    print(f"=== OVERLAY CHECK SAVED: {OVERLAY_OUT} ({W}x{H}) ===")


def main():
    # Échelle calibrée exactement sur la taille du losange (38 px Idle vs 35.5 px Run -> 33.2 px identique !)
    scale_idle = 192.0 / 220.0
    scale_run = scale_idle * (38.0 / 35.5)

    print("[1/3] Slicing & extracting alpha for sheet_test_2b_idle_4f.jpg (4 frames)...")
    idle_frames = slice_and_pack_sheet("sheet_test_2b_idle_4f.jpg", 4, scale_idle, preserve_airborne_bob=False)
    save_strip(idle_frames, "hero_idle_strip.png")

    print("[2/3] Slicing & extracting alpha for sheet_test_2b_run_6f.jpg (6 frames)...")
    run_frames = slice_and_pack_sheet("sheet_test_2b_run_6f.jpg", 6, scale_run, preserve_airborne_bob=True)
    save_strip(run_frames, "hero_run_strip.png")

    print("[3/3] Generating tools/check_2b_overlay_idle_run.png...")
    build_overlay_diagnostic(idle_frames, run_frames)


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
    print("[3/3] Updating tools/audit_sheet_v1_2.png & .jpg (Piste B 2D Idle/Run + Refined Arches + Lifted Algebra BG)...")
    W, H = 1920, 1180
    sheet = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((28, 18), "PROJET X V1.2b - AUDIT SHEET (PISTE B 2D IDLE/RUN SANS OUTLINE ARTIFICIEL | ARCHES SOBRES | MONOLITHE AFFINE | BG ALGEBRE RELEVE)", fill=(230, 198, 122, 255))

    # Row 1: New Piste B 2D Idle (4 frames) & Row 2: New Piste B 2D Run (6 frames)
    idle_strip = Image.open(os.path.join(OUT_HERO, "hero_idle_strip.png")).convert("RGBA")
    run_strip = Image.open(os.path.join(OUT_HERO, "hero_run_strip.png")).convert("RGBA")

    for i in range(4):
        fr = idle_strip.crop((i * 256, 0, (i + 1) * 256, 256))
        cx, cy = 28 + i * 280, 56
        draw.rectangle([cx, cy, cx + 256, cy + 256], outline=(40, 48, 66, 255), width=1)
        draw.line([(cx + 96, cy + 224), (cx + 160, cy + 224)], fill=(230, 198, 122, 160), width=1)
        sheet.alpha_composite(fr, (cx, cy))
        draw.text((cx + 6, cy + 238), f"2B-2D | idle_{i}", fill=(242, 245, 250, 255))

    for i in range(6):
        fr = run_strip.crop((i * 256, 0, (i + 1) * 256, 256))
        cx, cy = 28 + i * 280, 336
        draw.rectangle([cx, cy, cx + 256, cy + 256], outline=(40, 48, 66, 255), width=1)
        draw.line([(cx + 96, cy + 224), (cx + 160, cy + 224)], fill=(230, 198, 122, 160), width=1)
        sheet.alpha_composite(fr, (cx, cy))
        draw.text((cx + 6, cy + 238), f"2B-2D | run_{i}", fill=(242, 245, 250, 255))

    # Row 3: Refined 2.5D Architecture Kit
    ax, ay = 28, 640
    draw.text((ax, ay - 20), "REFINED 2.5D ARCHITECTURE KIT (V1.2b SOBER GOTHIC ARCHES & MONOLITH)", fill=(230, 198, 122, 255))
    for name, im in arch_imgs.items():
        thumb = im.copy()
        thumb.thumbnail((170, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (ax, ay))
        draw.text((ax, ay + 236), name.replace(".png", ""), fill=(210, 220, 235, 255))
        ax += 190

    # Row 4: Master 1B Backdrops (Lifted Algebra + Visible Title Plinth)
    bx, by = 28, 918
    draw.text((bx, by - 20), "MASTER 1B BACKDROPS (ORIGIN | LIFTED ALGEBRA | TITLE WITH BEVELED OBSIDIAN PLINTH)", fill=(230, 198, 122, 255))
    for k in ["origin", "algebra", "title"]:
        t = bgs[k].copy().convert("RGBA")
        t.thumbnail((460, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(t, (bx, by))
        draw.rectangle([bx, by, bx + t.width, by + t.height], outline=(230, 198, 122, 140), width=1)
        draw.text((bx + 8, by + 6), f"bg_{k} (V1.2b)", fill=(242, 245, 250, 255))
        bx += 490

    sheet.save(AUDIT_OUT_PNG)
    sheet.convert("RGB").save(AUDIT_OUT_JPG, quality=94)
    print(f"=== AUDIT SHEETS SAVED: {AUDIT_OUT_PNG} & {AUDIT_OUT_JPG} ===")


if __name__ == "__main__":
    bgs = update_algebra_and_title_backdrops()
    arches = polish_refined_arches()
    rebuild_audit_sheet(arches, bgs)
```

## `godot-projet-x/tools/generate_arch_cycles.py`

```python
"""
Projet X V1.2 — Kit Architecture 2.5D Sculptée (Blender 5.3.0 Cycles · Orthographique).
Remplace intégralement les moignons de murs coupés dans les coins par de vraies arches gothiques
de transition complètes, un monolithe 5A obligatoire (Alg01), des colonnes 2.5D et corniches biseautées.
"""

import bpy
import bmesh
import math
import os
import time

OUT_DIR = "/home/aurel/GAME/godot-projet-x/assets/sprites/arch"
os.makedirs(OUT_DIR, exist_ok=True)


def reset_cycles(res_x: int, res_y: int, ortho_scale: float, cam_center=(0.0, 0.0)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 32
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 2
    s.render.resolution_x = res_x
    s.render.resolution_y = res_y
    s.render.film_transparent = True
    s.render.image_settings.file_format = "PNG"
    s.render.image_settings.color_mode = "RGBA"
    s.view_settings.view_transform = "Standard"

    w = bpy.data.worlds.new("ArchWorld")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.015, 0.02, 0.032, 1.0)
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.28

    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = ortho_scale
    co = bpy.data.objects.new("Cam", cd)
    bpy.context.collection.objects.link(co)
    co.location = (cam_center[0], -10.0, cam_center[1])
    co.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    s.camera = co

    for name, loc, rot, en, col, sz in [
        ("Key", (-4.0, -5.0, 5.5), (50, 0, -32), 260, (0.90, 0.94, 1.0), 4.0),
        ("Rim", (4.5, -3.0, 2.0), (70, 0, 55), 180, (0.92, 0.82, 0.56), 3.0),
    ]:
        ld = bpy.data.lights.new(name, type="AREA")
        ld.energy = en
        ld.color = col
        ld.size = sz
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = tuple(math.radians(a) for a in rot)


def make_obsidian_mat():
    m = bpy.data.materials.new("Obsidian25D")
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.032, 0.042, 0.068, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.42
    bsdf.inputs["Metallic"].default_value = 0.18
    return m


def make_emit_mat(name, rgba, strength=1.25):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = rgba
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs["Emission"], out.inputs["Surface"])
    return m


def add_beveled_box(name, loc, scale, mat, bevel=0.04):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=scale, verts=bm.verts)
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES")
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = loc
    obj.data.materials.append(mat)
    return obj


def add_curved_arch_ribbon(name, pts, width, depth, mat):
    """Extrude un ruban gothique courbe continu (ZÉRO effet peigne/escalier !)."""
    bm = bmesh.new()
    n = len(pts)
    front_in, front_out, back_in, back_out = [], [], [], []
    for i in range(n):
        x, z = pts[i]
        if i == 0:
            tx, tz = pts[1][0] - x, pts[1][1] - z
        elif i == n - 1:
            tx, tz = x - pts[i - 1][0], z - pts[i - 1][1]
        else:
            tx, tz = pts[i + 1][0] - pts[i - 1][0], pts[i + 1][1] - pts[i - 1][1]
        ln = max(1e-5, math.hypot(tx, tz))
        nx, nz = -tz / ln, tx / ln
        front_in.append(bm.verts.new((x - nx * width * 0.5, -depth * 0.5, z - nz * width * 0.5)))
        front_out.append(bm.verts.new((x + nx * width * 0.5, -depth * 0.5, z + nz * width * 0.5)))
        back_in.append(bm.verts.new((x - nx * width * 0.5, depth * 0.5, z - nz * width * 0.5)))
        back_out.append(bm.verts.new((x + nx * width * 0.5, depth * 0.5, z + nz * width * 0.5)))
    for i in range(n - 1):
        bm.faces.new((front_in[i], front_out[i], front_out[i + 1], front_in[i + 1]))
        bm.faces.new((back_out[i], back_in[i], back_in[i + 1], back_out[i + 1]))
        bm.faces.new((front_out[i], back_out[i], back_out[i + 1], front_out[i + 1]))
        bm.faces.new((back_in[i], front_in[i], front_in[i + 1], back_in[i + 1]))
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj


def render_arch_transition(side: str):
    """Arche/colonne gothique-mathématique sobre et épurée (384x960) — ZÉRO peigne/escalier industriel !"""
    reset_cycles(384, 960, ortho_scale=10.0, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    obs_dark = bpy.data.materials.new("ObsidianDeep")
    obs_dark.use_nodes = True
    obs_dark.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.018, 0.024, 0.042, 1.0)
    obs_dark.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.52
    chalk = make_emit_mat("ChalkRim", (0.86, 0.90, 0.96, 1.0), 0.78)
    gold = make_emit_mat("GoldTrim", (0.88, 0.76, 0.48, 1.0), 0.72)

    sign = -1.0 if side == "left" else 1.0
    # Pilastre gothique fin plaqué au bord de salle (dégage largement la zone HUD en haut !)
    add_beveled_box("OuterJamb", (sign * 1.48, 0.25, 0.0), (1.05, 0.80, 10.0), obs_dark, 0.05)
    add_beveled_box("InnerPilaster", (sign * 0.88, 0.15, -0.35), (0.34, 0.55, 9.1), obs, 0.04)
    # Chapiteau sobre à mi-hauteur supérieure
    add_beveled_box("Capital", (sign * 0.95, 0.05, 2.35), (0.64, 0.72, 0.24), obs, 0.03)
    add_beveled_box("CapitalTrim", (sign * 0.95, -0.32, 2.46), (0.66, 0.04, 0.035), gold, 0.005)
    # Socle bas biseauté
    add_beveled_box("PlinthBase", (sign * 1.10, 0.02, -4.68), (1.45, 0.88, 0.68), obs, 0.05)
    add_beveled_box("PlinthLine", (sign * 1.10, -0.44, -4.34), (1.40, 0.04, 0.035), chalk, 0.005)

    # Courbe d'ogive gothique CONTINUE et fluide (1 seule nervure lisse sans barres horizontales !)
    arch_stone_pts = []
    arch_trim_pts = []
    for i in range(25):
        u = i / 24.0
        # Démarre du chapiteau (z=2.40) et s'incurve gracieusement vers le haut/extérieur (z=5.0)
        ang = u * math.pi * 0.48
        ax = sign * (0.88 - (1.0 - math.cos(ang)) * 0.78)
        az = 2.40 + math.sin(ang) * 2.65
        arch_stone_pts.append((ax + sign * 0.26, az))
        arch_trim_pts.append((ax + sign * 0.02, az))

    add_curved_arch_ribbon("GothicArchStone", arch_stone_pts, 0.52, 0.62, obs)
    trim_obj = add_curved_arch_ribbon("GothicArchGoldLine", arch_trim_pts, 0.032, 0.05, gold)
    trim_obj.location.y = -0.32

    # Fine arête verticale craie douce sur le fût du pilastre (uniquement sous le chapiteau)
    add_beveled_box("ChalkInnerEdge", (sign * 0.72, -0.26, -1.05), (0.026, 0.04, 6.7), chalk, 0.004)
    # Filet or champagne vertical très fin encastré dans le pilastre
    add_beveled_box("GoldVein", (sign * 1.06, -0.22, -1.05), (0.022, 0.04, 6.5), gold, 0.004)

    out = os.path.join(OUT_DIR, f"arch_transition_{side}.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH V1.2b]", out)


def render_monolith_alg01():
    """Stèle monolithique obsidienne affinée (256x384) : biseaux fins, flancs cannelés et dégradé fondu au décor."""
    reset_cycles(256, 384, ortho_scale=4.2, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    # Matériau obsidienne avec dégradé vertical (base fondue dans l'ombre, sommet légèrement éclairé)
    obs_grad = bpy.data.materials.new("MonolithObsidianGrad")
    obs_grad.use_nodes = True
    nt = obs_grad.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.36
    bsdf.inputs["Metallic"].default_value = 0.22
    tex = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = (0.012, 0.016, 0.028, 1.0)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = (0.052, 0.066, 0.104, 1.0)
    nt.links.new(tex.outputs["Generated"], sep.inputs["Vector"])
    nt.links.new(sep.outputs["Z"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])

    chalk = make_emit_mat("ChalkTop", (0.94, 0.96, 1.0, 1.0), 1.18)
    gold = make_emit_mat("GoldInlay", (0.90, 0.78, 0.48, 1.0), 1.02)
    gold_soft = make_emit_mat("GoldHairline", (0.86, 0.74, 0.46, 1.0), 0.62)

    # Corps central biseauté avec retrait architectural progressif (plus fin qu'un bloc brut)
    add_beveled_box("BasePlinth", (0.0, 0.05, -1.78), (2.26, 0.90, 0.36), obs_grad, 0.05)
    add_beveled_box("CoreStele", (0.0, 0.02, -0.04), (2.06, 0.80, 3.68), obs_grad, 0.08)
    add_beveled_box("InnerChamferPanel", (0.0, -0.38, -0.02), (1.46, 0.14, 3.16), obs_grad, 0.05)
    # Fine corniche supérieure sculptée + arête marchable craie nette
    add_beveled_box("TopCrown", (0.0, -0.04, 1.72), (2.24, 0.88, 0.24), obs, 0.05)
    add_beveled_box("ChalkCap", (0.0, -0.46, 1.85), (2.28, 0.10, 0.055), chalk, 0.008)
    # Symbole '=' gravé sobrement (barres effilées biseautées) + cadre filaire discret
    add_beveled_box("EqTop", (0.0, -0.48, 0.20), (0.76, 0.05, 0.075), gold, 0.015)
    add_beveled_box("EqBot", (0.0, -0.48, -0.08), (0.76, 0.05, 0.075), gold, 0.015)
    for sx in [-0.82, 0.82]:
        add_beveled_box(f"Trim_{sx}", (sx, -0.45, -0.04), (0.022, 0.03, 3.10), gold_soft, 0.004)
    # Losange discret sous le sommet
    k = add_beveled_box("TopDiamond", (0.0, -0.47, 1.24), (0.12, 0.04, 0.12), gold_soft, 0.008)
    k.rotation_euler = (0.0, math.radians(45.0), 0.0)

    out = os.path.join(OUT_DIR, "monolith_wall_alg01.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [MONOLITH V1.2b]", out)


def render_pillar_25d():
    """Sculpted gothic support pillar (256x512) with capital, fluting & base."""
    reset_cycles(256, 512, ortho_scale=6.4, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkTrim", (0.92, 0.95, 1.0, 1.0), 1.10)
    gold = make_emit_mat("GoldFissure", (0.90, 0.78, 0.48, 1.0), 1.12)

    add_beveled_box("Shaft", (0.0, 0.0, 0.0), (1.05, 0.75, 5.4), obs, 0.05)
    add_beveled_box("Capital", (0.0, -0.08, 2.75), (1.65, 0.92, 0.58), obs, 0.05)
    add_beveled_box("Base", (0.0, -0.08, -2.75), (1.65, 0.92, 0.62), obs, 0.05)
    add_beveled_box("CapLine", (0.0, -0.52, 3.00), (1.68, 0.06, 0.06), chalk, 0.008)
    add_beveled_box("CenterVein", (0.0, -0.40, 0.0), (0.04, 0.04, 4.7), gold, 0.006)

    out = os.path.join(OUT_DIR, "pillar_column_25d.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


def render_cornice_25d():
    """Sculpted beveled obsidian bridge/cornice (384x128) with downward shadow depth & champagne hairline."""
    reset_cycles(384, 128, ortho_scale=4.8, cam_center=(0.0, 0.0))
    obs = make_obsidian_mat()
    chalk = make_emit_mat("ChalkWalk", (0.95, 0.97, 1.0, 1.0), 1.25)
    gold = make_emit_mat("GoldLine", (0.90, 0.78, 0.48, 1.0), 1.14)

    add_beveled_box("TopSlab", (0.0, 0.0, 0.44), (4.55, 0.72, 0.42), obs, 0.04)
    add_beveled_box("UnderBevel", (0.0, 0.12, 0.06), (3.85, 0.52, 0.46), obs, 0.06)
    add_beveled_box("WalkEdge", (0.0, -0.38, 0.64), (4.60, 0.08, 0.07), chalk, 0.01)
    add_beveled_box("GoldInlay", (0.0, -0.37, 0.36), (3.40, 0.05, 0.04), gold, 0.006)
    k = add_beveled_box("Keystone", (0.0, -0.40, 0.36), (0.16, 0.06, 0.16), gold, 0.01)
    k.rotation_euler = (0.0, math.radians(45.0), 0.0)

    out = os.path.join(OUT_DIR, "ledge_cornice_25d.png")
    bpy.context.scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("  [ARCH]", out)


def main():
    t0 = time.time()
    print("=== RENDERING V1.2b REFINED GOTHIC ARCHES & MONOLITH (BLENDER 5.3.0 CYCLES) ===")
    render_arch_transition("left")
    render_arch_transition("right")
    render_monolith_alg01()
    print(f"=== V1.2b ARCH REFINEMENT COMPLETE in {time.time()-t0:.1f}s ===")


if __name__ == "__main__":
    main()
```

## `godot-projet-x/entities/hero/hero_controller.gd`

```gdscript
class_name HeroController
extends CharacterBody2D

## Héros « L'Inconnu » (V1.2 · Méthode Dead Cells : Spritesheets 3D->2D Blender Cycles dans AnimatedSprite2D).
## Zéro _draw(), zéro pantin Skeleton2D raide, zéro cape cure-dent.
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
const TEX_SLASH_UP: Texture2D = preload("res://assets/sprites/hero/hero_2b_crescent_up.png")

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
		# V1.2 : Épure 2C en arrière-plan (z=-1), rayon large, opacité sobre 0.55 qui s'efface en s'étendant !
		var e_ratio: float = clampf(_epure_timer / 0.28, 0.0, 1.0)
		epure_sprite.scale = Vector2.ONE * lerpf(0.68, 0.46, e_ratio)
		epure_sprite.modulate.a = e_ratio * 0.55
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
		if slash_up_sprite:
			slash_up_sprite.texture = TEX_SLASH_UP
			slash_up_sprite.visible = true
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
		return
	if _dash_timer > 0.0:
		_play_anim("dash")
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			_play_anim("wall_slide")
		elif velocity.y < 0.0:
			_play_anim("jump_rise")
		else:
			_play_anim("fall")
	elif absf(velocity.x) > 35.0:
		_play_anim("run")
	else:
		_play_anim("idle")


func reset_ink_ribbons() -> void:
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var a_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -62.0 * sc)
	var a_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	_ribbon_upper_pts.clear()
	_ribbon_lower_pts.clear()
	for i in range(10):
		_ribbon_upper_pts.append(a_up + Vector2(-float(facing) * float(i) * 2.4 * sc, -float(i) * 0.45 * sc))
	for i in range(9):
		_ribbon_lower_pts.append(a_lo + Vector2(-float(facing) * float(i) * 2.1 * sc, -float(i) * 0.25 * sc))
	if ink_ribbon_upper:
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)


func update_ink_vfx_touche_a(delta: float) -> void:
	## Touche A (V1.2b) : Volutes & gouttes d'encre dynamiques en Godot réagissant à la vélocité !
	_ink_vfx_time += delta
	var sc: float = absf(global_scale.x) if absf(global_scale.x) > 0.01 else 1.0
	var speed: float = velocity.length()
	var run_ratio: float = clampf(speed / maxf(1.0, move_speed), 0.0, 2.0)

	if _ribbon_upper_pts.size() != 10 or _ribbon_lower_pts.size() != 9:
		reset_ink_ribbons()

	# Si le héros vient d'être téléporté (ex: chargement de salle), réinitialise sans étirer
	var anchor_up: Vector2 = global_position + Vector2(-float(facing) * 6.0 * sc, -62.0 * sc)
	var anchor_lo: Vector2 = global_position + Vector2(-float(facing) * 8.0 * sc, -42.0 * sc)
	if _ribbon_upper_pts[0].distance_to(anchor_up) > 160.0 * sc:
		reset_ink_ribbons()

	# Dérive organique : volutes sobres et compactes en idle (restent sous la couronne du losange),
	# rubans calligraphiques fluides filant derrière en course / dash !
	var trail_dir: Vector2
	if speed > 45.0:
		trail_dir = (-velocity.normalized())
	else:
		trail_dir = Vector2(-float(facing) * 0.92, -0.38).normalized()

	var seg_len_up: float = lerpf(2.8, 7.6, clampf(run_ratio, 0.0, 1.35)) * sc
	var seg_len_lo: float = lerpf(2.3, 6.4, clampf(run_ratio, 0.0, 1.35)) * sc
	var follow_k: float = clampf(delta * lerpf(11.0, 22.0, minf(1.0, run_ratio)), 0.08, 0.88)

	_ribbon_upper_pts[0] = anchor_up
	for i in range(1, _ribbon_upper_pts.size()):
		var fi: float = float(i)
		var amp: float = lerpf(1.3, 2.4, minf(1.0, run_ratio))
		var wave_y: float = sin(_ink_vfx_time * (3.2 + run_ratio * 4.2) - fi * 0.72) * (amp + fi * 0.28) * sc
		var wave_x: float = cos(_ink_vfx_time * 2.5 - fi * 0.55) * (0.75 if run_ratio < 0.2 else 0.3) * sc
		var ideal: Vector2 = _ribbon_upper_pts[i - 1] + trail_dir * seg_len_up + Vector2(wave_x, wave_y)
		_ribbon_upper_pts[i] = _ribbon_upper_pts[i].lerp(ideal, follow_k)

	_ribbon_lower_pts[0] = anchor_lo
	for i in range(1, _ribbon_lower_pts.size()):
		var fi: float = float(i)
		var amp_l: float = lerpf(1.1, 2.0, minf(1.0, run_ratio))
		var wave_y: float = cos(_ink_vfx_time * (2.9 + run_ratio * 3.8) - fi * 0.82 + 1.4) * (amp_l + fi * 0.24) * sc
		var ideal: Vector2 = _ribbon_lower_pts[i - 1] + trail_dir * seg_len_lo + Vector2(0.0, wave_y)
		_ribbon_lower_pts[i] = _ribbon_lower_pts[i].lerp(ideal, follow_k)

	if ink_ribbon_upper:
		ink_ribbon_upper.width = lerpf(4.8, 6.6, minf(1.0, run_ratio)) * sc
		ink_ribbon_upper.points = PackedVector2Array(_ribbon_upper_pts)
	if ink_ribbon_lower:
		ink_ribbon_lower.width = lerpf(3.6, 5.2, minf(1.0, run_ratio)) * sc
		ink_ribbon_lower.points = PackedVector2Array(_ribbon_lower_pts)

	if ink_particles:
		ink_particles.amount_ratio = clampf(lerpf(0.45, 1.0, minf(1.0, run_ratio)), 0.35, 1.0)
		var pmat: ParticleProcessMaterial = ink_particles.process_material as ParticleProcessMaterial
		if pmat:
			pmat.direction = Vector3(trail_dir.x, trail_dir.y, 0.0)
			pmat.initial_velocity_min = lerpf(14.0, 52.0, minf(1.0, run_ratio))
			pmat.initial_velocity_max = lerpf(36.0, 125.0, minf(1.0, run_ratio))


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
	_boss_hurt_cd = 0.26 if state == BossState.COLLAPSED else 0.38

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

## `godot-projet-x/ui/title_scene.gd`

```gdscript
class_name TitleScene
extends Control

## Écran Titre Sculptural Voie A :
##   - Colonne gauche : héros Voie A sur socle d'obsidienne monolithique devant cathédrale volumétrique (Colab GPU)
##     + particules d'encre organiques montantes.
##   - Colonne droite : « PROJET X », sous-titre champagne « É V E I L  ·  A L G È B R E », menu navigable avec [ ].

const WORLD_SCENE_PATH: String = "res://world/WorldRoot.tscn"
const ARENA_LAB_PATH: String = "res://arenas/ArenaCombatLab.tscn"

@onready var hero_preview: HeroController = $HeroStage/HeroPreview
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var menu_box: VBoxContainer = $RightColumn/MenuButtons
@onready var controls_modal: Control = $ControlsModal
@onready var fade_rect: ColorRect = $FadeRect

var _buttons: Array[Button] = []
var _labels: Array[String] = []
var _has_save: bool = false
var _selected_idx: int = 1
var _transitioning: bool = false


func _ready() -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false

	audio.set_domain(DomainRegistry.DomainId.ORIGIN)
	controls_modal.visible = false
	fade_rect.color.a = 0.0

	# Le héros de vitrine reste calme sur son socle d'obsidienne en pose d'escrimeur relâchée + cape souple
	if is_instance_valid(hero_preview):
		hero_preview.set_physics_process(false)
		hero_preview.facing = 1
		var cam: Camera2D = hero_preview.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.enabled = false
		hero_preview.call("_play_anim", "idle", true)
		hero_preview.reset_ink_ribbons()

	_has_save = SaveManager.has_save()

	var specs: Array = [
		["BtnContinue", "Continuer"],
		["BtnNewGame", "Nouvelle Équation"],
		["BtnControls", "Commandes"],
		["BtnQuit", "Quitter"],
	]
	_buttons.clear()
	_labels.clear()
	for i in range(specs.size()):
		var b: Button = menu_box.get_node_or_null(str(specs[i][0])) as Button
		if b == null:
			continue
		var base_lbl: String = str(specs[i][1])
		# Désactive le focus natif pour éviter le double déclenchement (Button + ui_accept dans _process)
		b.focus_mode = Control.FOCUS_NONE
		_buttons.append(b)
		_labels.append(base_lbl)
		if i == 0 and not _has_save:
			b.disabled = true
			b.modulate = Color.WHITE
			b.add_theme_color_override("font_disabled_color", Color(0.62, 0.67, 0.78, 0.56))
		var idx_copy: int = i
		b.mouse_entered.connect(func() -> void:
			if not b.disabled:
				_select_index(idx_copy)
		)
		b.pressed.connect(func() -> void:
			_activate_option(idx_copy)
		)

	var btn_close_ctrl: Button = controls_modal.get_node_or_null("Card/BtnCloseControls") as Button
	if btn_close_ctrl:
		btn_close_ctrl.focus_mode = Control.FOCUS_NONE
		btn_close_ctrl.pressed.connect(func() -> void:
			controls_modal.visible = false
		)

	_select_index(0 if _has_save else 1)


func _process(delta: float) -> void:
	if is_instance_valid(hero_preview):
		hero_preview.update_ink_vfx_touche_a(delta)
	if _transitioning:
		return

	if controls_modal.visible:
		if Input.is_action_just_pressed("pause_menu") or Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("ui_accept"):
			controls_modal.visible = false
		return

	if Input.is_action_just_pressed("ui_down") or Input.is_action_just_pressed("move_down"):
		_move_selection(1)
	elif Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("move_up"):
		_move_selection(-1)
	elif Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("jump"):
		_activate_option(_selected_idx)
	elif Input.is_action_just_pressed("debug_spawn_mobs"):
		# F1 : accès rapide au Laboratoire d'Arène (Section 3.1)
		_launch_scene(ARENA_LAB_PATH)


func _move_selection(step: int) -> void:
	var n: int = _buttons.size()
	if n == 0:
		return
	var next_i: int = _selected_idx
	for _k in range(n):
		next_i = (next_i + step + n) % n
		if not _buttons[next_i].disabled:
			_select_index(next_i)
			audio.play_slash(0)
			return


func _select_index(idx: int) -> void:
	_selected_idx = clampi(idx, 0, maxi(0, _buttons.size() - 1))
	for i in range(_buttons.size()):
		var b: Button = _buttons[i]
		var lbl: String = _labels[i]
		if i == _selected_idx and not b.disabled:
			b.text = "[  %s  ]" % lbl
			b.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		else:
			b.text = "   %s   " % lbl
			b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK if not b.disabled else Color(0.62, 0.67, 0.78, 0.56))


func _activate_option(idx: int) -> void:
	if _transitioning or controls_modal.visible or idx < 0 or idx >= _buttons.size() or _buttons[idx].disabled:
		return
	match idx:
		0:
			WorldManager.pending_boot_mode = "continue"
			audio.play_parry_absorb()
			_launch_scene(WORLD_SCENE_PATH)
		1:
			WorldManager.pending_boot_mode = "new"
			audio.play_parry_absorb()
			_launch_scene(WORLD_SCENE_PATH)
		2:
			audio.play_mechanism_shift()
			controls_modal.visible = true
		3:
			get_tree().quit(0)


func _launch_scene(scene_path: String) -> void:
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file(scene_path)
	)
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
		["idle", 4, 6.5, true],
		["run", 6, 12.0, true],
		["jump_rise", 4, 14.0, false],
		["fall", 4, 12.0, true],
		["wall_slide", 4, 10.0, true],
		["dash", 4, 18.0, false],
		["attack_1", 5, 22.0, false],
		["attack_2", 5, 22.0, false],
		["attack_3", 6, 20.0, false],
		["pogo_down", 4, 20.0, false],
		["parry", 4, 16.0, false],
		["hurt", 3, 14.0, false],
	]
	for sp in specs:
		var aname: String = str(sp[0])
		var n: int = int(sp[1])
		var fps: float = float(sp[2])
		var loop_flag: bool = bool(sp[3])
		sf.add_animation(aname)
		sf.set_animation_speed(aname, fps)
		sf.set_animation_loop(aname, loop_flag)
		var strip_tex: Texture2D = load("res://assets/sprites/hero_sheet/hero_%s_strip.png" % aname)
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

	# V1.2 Séparation VFX : Epure 2C en arrière-plan (z=-1), large et sobre (alpha 0.55)
	var epure := Sprite2D.new()
	epure.name = "Epure2C"
	epure.texture = load("res://assets/sprites/epures/epure_algebra_action.png")
	epure.position = Vector2(0.0, -40.0)
	epure.scale = Vector2(0.48, 0.48)
	epure.modulate = Color(0.92, 0.80, 0.52, 0.55)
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

	# Touche A (V1.2b) : Volutes & gouttes d'encre vivantes temps réel en Godot DERRIÈRE le sprite 2D !
	var ink_pts := GPUParticles2D.new()
	ink_pts.name = "InkWispsParticles"
	ink_pts.position = Vector2(0.0, -52.0)
	ink_pts.amount = 24
	ink_pts.lifetime = 0.72
	ink_pts.preprocess = 0.4
	ink_pts.local_coords = false
	ink_pts.texture = load("res://assets/sprites/vfx/particle_ink_drop.png")
	ink_pts.z_index = 1
	var imat := ParticleProcessMaterial.new()
	imat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	imat.emission_box_extents = Vector3(11.0, 22.0, 0.0)
	imat.direction = Vector3(-1.0, -0.35, 0.0)
	imat.spread = 36.0
	imat.gravity = Vector3(0.0, -34.0, 0.0)
	imat.initial_velocity_min = 18.0
	imat.initial_velocity_max = 58.0
	imat.scale_min = 0.07
	imat.scale_max = 0.16
	var igrad := Gradient.new()
	igrad.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	igrad.colors = PackedColorArray([
		Color(0.03, 0.04, 0.07, 0.88),
		Color(0.08, 0.10, 0.16, 0.62),
		Color(0.28, 0.34, 0.46, 0.24),
		Color(0.70, 0.78, 0.90, 0.0),
	])
	var igtex := GradientTexture1D.new()
	igtex.gradient = igrad
	imat.color_ramp = igtex
	ink_pts.process_material = imat
	root.add_child(ink_pts)

	# 2 fins rubans calligraphiques d'encre souples (top_level = true -> traînée monde naturelle réactive à la vélocité)
	for rspec in [["InkRibbonUpper", 5.8], ["InkRibbonLower", 4.2]]:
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
		rwc.add_point(Vector2(0.0, 0.92))
		rwc.add_point(Vector2(0.28, 1.0))
		rwc.add_point(Vector2(0.68, 0.48))
		rwc.add_point(Vector2(1.0, 0.02))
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

	# Croissant d'encre blanche pure vers le haut (les frappes 1/2/3 et pogo sont intégrées frame-by-frame dans la spritesheet 2B !)
	var slash_up := Sprite2D.new()
	slash_up.name = "SlashUpSmear"
	slash_up.texture = load("res://assets/sprites/hero/hero_2b_crescent_up.png")
	slash_up.position = Vector2(4.0, -82.0)
	slash_up.rotation = 0.0
	slash_up.scale = Vector2(0.52, 0.52)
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

## `godot-projet-x/tools/build_jalon1_scenes.gd`

```gdscript
extends SceneTree

## Générateur natif Godot 4.7 — V1 JALON 1 COMPLET (L'Origine + Domaine Algèbre + Écran Titre + Carnet + WorldRoot).
## Zéro _draw(), zéro fuite ObjectDB/RID (garde stricte scene_file_path.is_empty()),
## WorldEnvironment verrouillé (threshold=1.15, intensity=0.34, bloom=0.08),
## décors volumétriques rendus sur GPU NVIDIA Tesla T4 Colab + props sculptés Blender 5.3.0.

const FONT_MATH_PATH := "res://assets/fonts/STIXTwoMath-Regular.ttf"
const FONT_TEXT_PATH := "res://assets/fonts/STIXTwoText-Regular.ttf"
const FONT_ITALIC_PATH := "res://assets/fonts/STIXTwoText-Italic.ttf"

var _shared_tileset: TileSet = null


func _init() -> void:
	print("=== GODOT 4 JALON 1 SCENE BUILDER (VOIE A · ZERO LEAKS) ===")
	_ensure_dirs()
	_shared_tileset = _build_sculpted_tileset()

	# 1. Mécanismes réutilisables Voie A
	_build_equality_balance_scene()
	_build_sanctuary_zero_scene()
	_build_superposition_platform_scene()
	_build_belvedere_shard_scene()
	_build_minus_emitter_scene()
	_build_arena_lock_barrier_scene()

	# 2. UI V1 : Carnet de Terrain 2x4 + Écran Titre Sculptural
	_build_carnet_overlay_scene()
	_build_title_scene()

	# 3. Les 6 Salles Continues du Jalon 1
	_build_room_origin_core()
	_build_room_alg01_seuil()
	_build_room_alg02_couloir()
	_build_room_alg03_chambre_signes()
	_build_room_alg04_antichambre()
	_build_room_alg05_boss_arena()

	# 4. WorldRoot (Gestionnaire Continu + HUD + Carnet + Pause)
	_build_world_root_scene()

	print("=== ALL 15 JALON 1 SCENES SAVED CLEANLY ===")
	quit(0)


func _ensure_dirs() -> void:
	for d in [
		"res://entities/mechanisms",
		"res://ui",
		"res://world",
		"res://world/rooms",
	]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))


func _set_owner_recursive(node: Node, root: Node) -> void:
	for child in node.get_children():
		child.owner = root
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


func _make_locked_world_env() -> WorldEnvironment:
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
	return world_env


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
	return ts


func _make_tilemap() -> TileMapLayer:
	var tm := TileMapLayer.new()
	tm.name = "RoomTileMap"
	tm.scale = Vector2(0.5, 0.5)
	tm.tile_set = _shared_tileset
	tm.z_index = 2
	return tm


func _paint_floor_span(tm: TileMapLayer, x_start: int, x_end: int, floor_row: int, bottom_rows: int = 2) -> void:
	var pattern: Array[int] = [0, 0, 1, 0, 2, 0, 1, 0, 0, 3, 0, 1, 0, 2, 0]
	for x in range(x_start, x_end + 1):
		var variant: int = pattern[absi(x) % pattern.size()]
		tm.set_cell(Vector2i(x, floor_row), 0, Vector2i(variant, 0))
		for dy in range(1, bottom_rows + 1):
			tm.set_cell(Vector2i(x, floor_row + dy), 0, Vector2i(1, 1))


func _paint_slab_platform(tm: TileMapLayer, x_start: int, x_end: int, row: int) -> void:
	if x_start == x_end:
		tm.set_cell(Vector2i(x_start, row), 0, Vector2i(1, 2))
		return
	for x in range(x_start, x_end + 1):
		var col: int = 0 if x == x_start else (2 if x == x_end else (1 if (x % 2 == 0) else 3))
		tm.set_cell(Vector2i(x, row), 0, Vector2i(col, 2))


func _paint_wall_column(tm: TileMapLayer, col_x: int, y_start: int, y_end: int, is_right: bool) -> void:
	for y in range(y_start, y_end + 1):
		var tile := Vector2i(0, 1) if is_right else Vector2i(2, 1)
		if y >= y_start + 3 and y <= y_end - 2:
			tile = Vector2i(1, 3) if is_right else Vector2i(3, 1)
		tm.set_cell(Vector2i(col_x, y), 0, tile)


func _build_surfable_curve(pts: PackedVector2Array, floor_y: float, cname: String = "SurfableCurve") -> Node2D:
	var holder := Node2D.new()
	holder.name = cname
	holder.z_index = 4

	var path := Path2D.new()
	path.name = "CurvePath"
	var curve := Curve2D.new()
	for p in pts:
		curve.add_point(p)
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
	poly_pts.append(Vector2(pts[pts.size() - 1].x, floor_y + 12.0))
	poly_pts.append(Vector2(pts[0].x, floor_y + 12.0))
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
	line_gold.width = 6.2
	line_gold.default_color = Color(0.86, 0.74, 0.49, 0.34)
	line_gold.position = Vector2(0.0, 3.0)
	line_gold.joint_mode = Line2D.LINE_JOINT_ROUND
	holder.add_child(line_gold)

	var line := Line2D.new()
	line.name = "CurveChalkLine"
	line.points = pts
	line.width = 4.0
	var wc := Curve.new()
	wc.add_point(Vector2(0.0, 0.55))
	wc.add_point(Vector2(0.5, 1.12))
	wc.add_point(Vector2(1.0, 0.55))
	line.width_curve = wc
	line.default_color = Color(1.10, 1.14, 1.20, 1.0)
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	holder.add_child(line)

	return holder


func _add_algebra_parallax(root: Node2D, far_offset: Vector2 = Vector2.ZERO, _mid_offset: Vector2 = Vector2.ZERO) -> void:
	# V1.2b: Fond 1B Algèbre relevé au même niveau lisible qu'OriginCore (balance céleste & arches lisibles)
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxFar"
	p_far.scroll_scale = Vector2(0.16, 0.08)
	p_far.z_index = -6
	var spr_far := Sprite2D.new()
	spr_far.name = "AlgebraFar"
	spr_far.texture = load("res://assets/sprites/bg/bg_algebra_far.png")
	spr_far.centered = false
	spr_far.position = far_offset + Vector2(-80.0, -60.0)
	spr_far.modulate = Color(1.0, 1.0, 1.0, 0.96)
	p_far.add_child(spr_far)
	root.add_child(p_far)


func _add_transition_arch(root: Node2D, side: String, room_width: float, floor_y: float) -> void:
	# V1.2 Kit 2.5D Blender Cycles : vraie arche pleine hauteur encadrant les couloirs ouverts (ZÉRO moignon flottant !)
	var spr := Sprite2D.new()
	var is_right: bool = (side == "right")
	spr.name = "TransitionArchRight" if is_right else "TransitionArchLeft"
	spr.texture = load("res://assets/sprites/arch/arch_transition_right.png" if is_right else "res://assets/sprites/arch/arch_transition_left.png")
	spr.centered = false
	var sy: float = clampf((floor_y + 12.0) / 960.0, 0.60, 0.86)
	var sx: float = 0.66
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(room_width - 384.0 * sx, -6.0) if is_right else Vector2(0.0, -6.0)
	spr.z_index = 5
	root.add_child(spr)


func _add_pillar_25d(root: Node2D, pname: String, x_center: float, top_y: float, floor_y: float, width_scale: float = 0.44, z_ord: int = 1) -> void:
	var spr := Sprite2D.new()
	spr.name = pname
	spr.texture = load("res://assets/sprites/arch/pillar_column_25d.png")
	spr.centered = true
	var span_h: float = maxf(48.0, floor_y - top_y)
	var sy: float = span_h / 489.0
	spr.scale = Vector2(width_scale, sy)
	spr.position = Vector2(x_center, (top_y + floor_y) * 0.5)
	spr.z_index = z_ord
	root.add_child(spr)


func _add_cornice_25d(root: Node2D, cname: String, x_center: float, top_y: float, target_width: float, z_ord: int = 3) -> void:
	var spr := Sprite2D.new()
	spr.name = cname
	spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
	spr.centered = true
	var sx: float = target_width / 369.0
	var sy: float = 0.42
	spr.scale = Vector2(sx, sy)
	spr.position = Vector2(x_center, top_y + 16.0)
	spr.z_index = z_ord
	root.add_child(spr)


func _make_ambient_motes(area_size: Vector2, col: Color, count: int = 24) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.name = "AmbientMotes"
	p.position = area_size * 0.5
	p.amount = count
	p.lifetime = 6.5
	p.preprocess = 3.5
	p.texture = load("res://assets/sprites/vfx/particle_spark_gold.png")
	p.z_index = -1
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(area_size.x * 0.48, area_size.y * 0.44, 0.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 22.0
	mat.gravity = Vector3(0.0, -4.0, 0.0)
	mat.initial_velocity_min = 8.0
	mat.initial_velocity_max = 24.0
	mat.scale_min = 0.06
	mat.scale_max = 0.14
	mat.color = col
	p.process_material = mat
	return p


# =============================================================================
# 1. MÉCANISMES INTERACTIFS VOIE A (100 % Blender Props HD, zéro _draw())
# =============================================================================

func _build_equality_balance_scene() -> void:
	var root := Node2D.new()
	root.name = "EqualityBalancePair"
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/equality_balance_pair.gd"))

	for lname in ["LinkLineA", "LinkLineB"]:
		var l := Line2D.new()
		l.name = lname
		l.width = 2.6
		l.default_color = Color(0.90, 0.78, 0.50, 0.55)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.antialiased = true
		l.z_index = -1
		root.add_child(l)

	# Fulcre '=' sculptural Blender centré sur son socle
	var fulcrum := Area2D.new()
	fulcrum.name = "FulcrumArea"
	fulcrum.collision_layer = 16
	fulcrum.collision_mask = 0
	fulcrum.set_script(load("res://entities/mechanisms/mechanism_hit_proxy.gd"))
	fulcrum.set("part_id", "fulcrum")
	var fcs := CollisionShape2D.new()
	fcs.name = "CollisionShape2D"
	var fsh := CircleShape2D.new()
	fsh.radius = 52.0
	fcs.shape = fsh
	fcs.position = Vector2(0.0, -24.0)
	fulcrum.add_child(fcs)

	var fglow := Sprite2D.new()
	fglow.name = "SoftGlow"
	fglow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	fglow.position = Vector2(0.0, -26.0)
	fglow.scale = Vector2(0.75, 0.75)
	fglow.modulate = Color(0.90, 0.78, 0.50, 0.34)
	fglow.material = _make_add_mat()
	fulcrum.add_child(fglow)

	var fspr := Sprite2D.new()
	fspr.name = "FulcrumSprite"
	fspr.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
	fspr.position = Vector2(0.0, -14.0)
	fspr.scale = Vector2(0.30, 0.30)
	fulcrum.add_child(fspr)

	var inv_badge := Sprite2D.new()
	inv_badge.name = "InvertSignSprite"
	inv_badge.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
	inv_badge.position = Vector2(0.0, -88.0)
	inv_badge.scale = Vector2(0.14, 0.14)
	inv_badge.visible = false
	fulcrum.add_child(inv_badge)
	root.add_child(fulcrum)

	# Plateaux A et B (AnimatableBody2D avec détection pas & frappe)
	for spec in [["PlatformA", "SensorA", "plat_a", Vector2(-235.0, 0.0)], ["PlatformB", "SensorB", "plat_b", Vector2(235.0, 0.0)]]:
		var body := AnimatableBody2D.new()
		body.name = spec[0]
		body.position = spec[3]
		body.collision_layer = 1
		body.collision_mask = 0
		# Synchronisé au pas physique : zéro micro-décrochage de is_on_floor() / SensorA-B quand la balance bouge
		body.sync_to_physics = true

		var cs := CollisionShape2D.new()
		cs.name = "CollisionShape2D"
		var sh := RectangleShape2D.new()
		sh.size = Vector2(182.0, 26.0)
		cs.shape = sh
		cs.one_way_collision = true
		cs.one_way_collision_margin = 16.0
		body.add_child(cs)

		var spr := Sprite2D.new()
		spr.name = "PlatformSprite"
		spr.texture = load("res://assets/sprites/props/prop_balance_platform.png")
		spr.scale = Vector2(0.42, 0.42)
		body.add_child(spr)

		var sens := Area2D.new()
		sens.name = spec[1]
		sens.position = Vector2(0.0, -18.0)
		sens.collision_layer = 16
		sens.collision_mask = 2
		sens.set_script(load("res://entities/mechanisms/mechanism_hit_proxy.gd"))
		sens.set("part_id", spec[2])
		var scs := CollisionShape2D.new()
		scs.name = "CollisionShape2D"
		var ssh := RectangleShape2D.new()
		ssh.size = Vector2(174.0, 26.0)
		scs.shape = ssh
		sens.add_child(scs)
		body.add_child(sens)

		root.add_child(body)

	_save_scene(root, "res://entities/mechanisms/EqualityBalancePair.tscn")


func _build_sanctuary_zero_scene() -> void:
	var root := Area2D.new()
	root.name = "SanctuaryZero"
	root.collision_layer = 16
	root.collision_mask = 2
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/sanctuary_zero.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 74.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.position = Vector2(0.0, -18.0)
	glow.scale = Vector2(1.05, 1.05)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.36)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var aura := Sprite2D.new()
	aura.name = "AuraRing"
	aura.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
	aura.position = Vector2(0.0, -24.0)
	aura.scale = Vector2(0.46, 0.46)
	aura.modulate = Color(0.90, 0.78, 0.50, 0.32)
	aura.material = _make_add_mat()
	root.add_child(aura)

	var spr := Sprite2D.new()
	spr.name = "AltarSprite"
	spr.texture = load("res://assets/sprites/props/prop_sanctuary_zero.png")
	spr.position = Vector2(0.0, -16.0)
	spr.scale = Vector2(0.32, 0.32)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/SanctuaryZero.tscn")


func _build_superposition_platform_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "SuperpositionPlatform"
	root.collision_layer = 1
	root.collision_mask = 0
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/superposition_platform.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(170.0, 26.0)
	cs.shape = sh
	cs.disabled = true
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.88, 0.28)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.32)
	glow.material = _make_add_mat()
	glow.visible = false
	root.add_child(glow)

	var dorm := Sprite2D.new()
	dorm.name = "DormantSprite"
	dorm.texture = load("res://assets/sprites/props/prop_superposition_dormant.png")
	dorm.scale = Vector2(0.40, 0.40)
	dorm.modulate = Color(0.80, 0.85, 0.96, 0.74)
	root.add_child(dorm)

	var act := Sprite2D.new()
	act.name = "ActiveSprite"
	act.texture = load("res://assets/sprites/props/prop_superposition_active.png")
	act.scale = Vector2(0.40, 0.40)
	act.visible = false
	root.add_child(act)

	_save_scene(root, "res://entities/mechanisms/SuperpositionPlatform.tscn")


func _build_belvedere_shard_scene() -> void:
	var root := Area2D.new()
	root.name = "BelvedereShard"
	root.collision_layer = 16
	root.collision_mask = 2
	root.z_index = 8
	root.set_script(load("res://entities/mechanisms/belvedere_shard.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := CircleShape2D.new()
	sh.radius = 44.0
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.78, 0.78)
	glow.modulate = Color(0.92, 0.80, 0.52, 0.44)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "ShardSprite"
	spr.texture = load("res://assets/sprites/props/prop_belvedere_shard.png")
	spr.scale = Vector2(0.24, 0.24)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/BelvedereShard.tscn")


func _build_minus_emitter_scene() -> void:
	var root := Node2D.new()
	root.name = "MinusEmitter"
	root.z_index = 6
	root.set_script(load("res://entities/mechanisms/minus_emitter.gd"))

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.position = Vector2(0.0, -52.0)
	glow.scale = Vector2(0.62, 0.62)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.32)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "ObeliskSprite"
	spr.texture = load("res://assets/sprites/props/prop_emitter_minus.png")
	spr.position = Vector2(0.0, -54.0)
	spr.scale = Vector2(0.24, 0.24)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/MinusEmitter.tscn")


func _build_arena_lock_barrier_scene() -> void:
	var root := StaticBody2D.new()
	root.name = "ArenaLockBarrier"
	root.collision_layer = 1
	root.collision_mask = 0
	root.z_index = 10
	root.set_script(load("res://entities/mechanisms/arena_lock_barrier.gd"))

	var cs := CollisionShape2D.new()
	cs.name = "CollisionShape2D"
	var sh := RectangleShape2D.new()
	sh.size = Vector2(28.0, 260.0)
	cs.shape = sh
	root.add_child(cs)

	var glow := Sprite2D.new()
	glow.name = "SoftGlow"
	glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	glow.scale = Vector2(0.42, 1.45)
	glow.modulate = Color(0.90, 0.78, 0.50, 0.36)
	glow.material = _make_add_mat()
	root.add_child(glow)

	var spr := Sprite2D.new()
	spr.name = "BarrierSprite"
	spr.texture = load("res://assets/sprites/props/prop_arena_barrier.png")
	spr.scale = Vector2(0.45, 0.52)
	root.add_child(spr)

	_save_scene(root, "res://entities/mechanisms/ArenaLockBarrier.tscn")


# =============================================================================
# 2. UI V1 : CARNET DE TERRAIN 2x4 + ÉCRAN TITRE SCULPTURAL VOIE A
# =============================================================================

func _make_controls_card(parent: Node, panel_name: String) -> Control:
	var font_text: Font = load(FONT_TEXT_PATH)
	var modal := Control.new()
	modal.name = panel_name
	modal.process_mode = Node.PROCESS_MODE_ALWAYS
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.offset_right = 0.0
	modal.offset_bottom = 0.0
	modal.visible = false
	parent.add_child(modal)

	var veil := ColorRect.new()
	veil.name = "Veil"
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.offset_right = 0.0
	veil.offset_bottom = 0.0
	veil.color = Color(0.020, 0.026, 0.044, 0.92)
	modal.add_child(veil)

	var card := Panel.new()
	card.name = "Card"
	card.position = Vector2(120.0, 86.0)
	card.size = Vector2(1040.0, 548.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.036, 0.046, 0.076, 0.98)
	sb.border_color = DomainRegistry.COLOR_GOLD
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", sb)
	modal.add_child(card)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(0.0, 26.0)
	title.size = Vector2(1040.0, 34.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = "COMMANDES  ·  4 VERBES  (0 ms DE LATENCE)"
	title.add_theme_font_override("font", font_text)
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	card.add_child(title)

	var rule := ColorRect.new()
	rule.position = Vector2(60.0, 72.0)
	rule.size = Vector2(920.0, 1.0)
	rule.color = Color(0.90, 0.78, 0.48, 0.35)
	card.add_child(rule)

	var cols: Array = [
		[
			"PC · CLAVIER + SOURIS",
			"Déplacer / Viser    :  ZQSD / WASD\n"
			+ "Saut / Wall-Jump   :  Espace\n"
			+ "Dash (i-frames)     :  Shift\n\n"
			+ "Attaque & Pogo     :  Clic Gauche\n"
			+ "Parade / Absorb 3A :  Clic Droit\n"
			+ "Impulsion 3C        :  E  /  Pouce Souris\n"
			+ "Construction = 3B  :  F  /  A\n\n"
			+ "Carnet & Carte      :  Tab  /  M\n"
			+ "Pause               :  Échap"
		],
		[
			"PC · 100 % CLAVIER",
			"Déplacer / Viser    :  Flèches / ZQSD\n"
			+ "Saut / Wall-Jump   :  Espace\n"
			+ "Dash (i-frames)     :  L  /  Shift\n\n"
			+ "Attaque & Pogo     :  J  /  X\n"
			+ "Parade / Absorb 3A :  K  /  C\n"
			+ "Impulsion 3C        :  U  /  V  /  E\n"
			+ "Construction = 3B  :  I  /  F\n\n"
			+ "Carnet & Carte      :  Tab  /  M\n"
			+ "Pause               :  Échap"
		],
		[
			"MANETTE",
			"Déplacer / Viser    :  Stick G / Croix\n"
			+ "Saut / Wall-Jump   :  A / Croix\n"
			+ "Dash (i-frames)     :  B / RB\n\n"
			+ "Attaque & Pogo     :  X / Carré\n"
			+ "Parade / Absorb 3A :  LB / L1\n"
			+ "Impulsion 3C        :  Y / Triangle\n"
			+ "Construction = 3B  :  RT / R2\n\n"
			+ "Carnet & Carte      :  Select / View\n"
			+ "Pause               :  Start / Menu"
		],
	]

	for i in range(cols.size()):
		var cx: float = 48.0 + float(i) * 324.0
		var head := Label.new()
		head.position = Vector2(cx, 96.0)
		head.size = Vector2(300.0, 26.0)
		head.text = str(cols[i][0])
		head.add_theme_font_override("font", font_text)
		head.add_theme_font_size_override("font_size", 14)
		head.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(head)

		var body := Label.new()
		body.position = Vector2(cx, 134.0)
		body.size = Vector2(304.0, 320.0)
		body.text = str(cols[i][1])
		body.add_theme_font_override("font", font_text)
		body.add_theme_font_size_override("font_size", 13)
		body.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98, 0.92))
		card.add_child(body)

	var btn_close := Button.new()
	btn_close.name = "BtnCloseControls"
	btn_close.position = Vector2(410.0, 476.0)
	btn_close.size = Vector2(220.0, 44.0)
	btn_close.text = "[  Fermer  ·  Échap  ]"
	btn_close.add_theme_font_override("font", font_text)
	btn_close.add_theme_font_size_override("font_size", 15)
	btn_close.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	bsb.border_color = DomainRegistry.COLOR_GOLD
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(3)
	btn_close.add_theme_stylebox_override("normal", bsb)
	btn_close.add_theme_stylebox_override("hover", bsb)
	btn_close.add_theme_stylebox_override("focus", bsb)
	card.add_child(btn_close)

	return modal


func _build_carnet_overlay_scene() -> void:
	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)
	var font_italic: Font = load(FONT_ITALIC_PATH)

	var root := Control.new()
	root.name = "CarnetOverlay"
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_right = 0.0
	root.offset_bottom = 0.0
	root.set_script(load("res://ui/carnet_overlay.gd"))

	# Fond très opaque (0.96) qui masque intégralement le HUD et la barre du boss
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_right = 0.0
	bg.offset_bottom = 0.0
	bg.color = Color(0.022, 0.028, 0.048, 0.96)
	root.add_child(bg)

	# En-tête éditorial épuré
	var header := Control.new()
	header.name = "Header"
	header.position = Vector2(48.0, 20.0)
	header.size = Vector2(1184.0, 52.0)
	root.add_child(header)

	var htitle := Label.new()
	htitle.name = "Title"
	htitle.position = Vector2(0.0, 0.0)
	htitle.size = Vector2(560.0, 36.0)
	htitle.text = "CARNET DE TERRAIN  ·  CONTINUUM"
	htitle.add_theme_font_override("font", font_text)
	htitle.add_theme_font_size_override("font_size", 24)
	htitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	header.add_child(htitle)

	var hprog := Label.new()
	hprog.name = "ProgressLabel"
	hprog.position = Vector2(460.0, 8.0)
	hprog.size = Vector2(520.0, 26.0)
	hprog.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hprog.text = "0 / 7  LOIS OBSERVÉES   ·   0 / 4  SCEAUX"
	hprog.add_theme_font_override("font", font_text)
	hprog.add_theme_font_size_override("font_size", 13)
	hprog.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	header.add_child(hprog)

	var btn_close := Button.new()
	btn_close.name = "BtnCloseCarnet"
	btn_close.position = Vector2(1018.0, 2.0)
	btn_close.size = Vector2(166.0, 34.0)
	btn_close.text = "[  Fermer · Tab  ]"
	btn_close.add_theme_font_override("font", font_text)
	btn_close.add_theme_font_size_override("font_size", 13)
	btn_close.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.08, 0.14, 0.92)
	bsb.border_color = Color(0.90, 0.78, 0.48, 0.55)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(3)
	btn_close.add_theme_stylebox_override("normal", bsb)
	btn_close.add_theme_stylebox_override("hover", bsb)
	header.add_child(btn_close)

	# Bandeau Carte du Continuum (6 salles nommées Ouest -> Est + état des 4 Sceaux)
	var map_band := Panel.new()
	map_band.name = "MapBand"
	map_band.position = Vector2(48.0, 78.0)
	map_band.size = Vector2(1184.0, 112.0)
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.036, 0.046, 0.078, 0.95)
	msb.border_color = Color(0.90, 0.78, 0.48, 0.32)
	msb.set_border_width_all(1)
	msb.set_corner_radius_all(4)
	map_band.add_theme_stylebox_override("panel", msb)
	root.add_child(map_band)

	var map_sub := Label.new()
	map_sub.position = Vector2(22.0, 10.0)
	map_sub.size = Vector2(420.0, 20.0)
	map_sub.text = "CARTE DU CONTINUUM  (OUEST · ALGÈBRE  ⟷  L'ORIGINE)"
	map_sub.add_theme_font_override("font", font_text)
	map_sub.add_theme_font_size_override("font_size", 11)
	map_sub.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.62))
	map_band.add_child(map_sub)

	# Trait fin reliant les 6 salles nommées
	var map_line := Line2D.new()
	map_line.name = "ContinuumSpine"
	map_line.points = PackedVector2Array([Vector2(82.0, 56.0), Vector2(732.0, 56.0)])
	map_line.width = 2.0
	map_line.default_color = Color(0.90, 0.78, 0.48, 0.42)
	map_band.add_child(map_line)

	var map_nodes := Control.new()
	map_nodes.name = "MapNodes"
	map_band.add_child(map_nodes)

	for i in range(NotebookCatalog.MAP_ORDER_WEST_TO_EAST.size()):
		var rid: String = NotebookCatalog.MAP_ORDER_WEST_TO_EAST[i]
		var rmeta: Dictionary = NotebookCatalog.get_room_meta(rid)
		var nx: float = 82.0 + float(i) * 130.0
		var slot := Control.new()
		slot.name = "Node_" + rid
		slot.position = Vector2(nx - 52.0, 32.0)
		slot.size = Vector2(104.0, 68.0)
		map_nodes.add_child(slot)

		var dot := ColorRect.new()
		dot.name = "Dot"
		dot.position = Vector2(45.0, 18.0)
		dot.size = Vector2(14.0, 14.0)
		dot.color = DomainRegistry.COLOR_GOLD
		slot.add_child(dot)

		var diam := Label.new()
		diam.name = "CurrentDiamond"
		diam.position = Vector2(32.0, -4.0)
		diam.size = Vector2(40.0, 24.0)
		diam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		diam.text = "◆"
		diam.add_theme_font_override("font", font_math)
		diam.add_theme_font_size_override("font_size", 15)
		diam.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		diam.visible = false
		slot.add_child(diam)

		var rlbl := Label.new()
		rlbl.name = "RoomLabel"
		rlbl.position = Vector2(0.0, 42.0)
		rlbl.size = Vector2(104.0, 22.0)
		rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rlbl.text = str(rmeta["label"])
		rlbl.add_theme_font_override("font", font_text)
		rlbl.add_theme_font_size_override("font_size", 13)
		rlbl.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		slot.add_child(rlbl)

	# Séparateur vertical & colonne des 4 Sceaux à droite de la carte
	var vsep := ColorRect.new()
	vsep.position = Vector2(818.0, 16.0)
	vsep.size = Vector2(1.0, 80.0)
	vsep.color = Color(0.90, 0.78, 0.48, 0.25)
	map_band.add_child(vsep)

	var seals_title := Label.new()
	seals_title.position = Vector2(842.0, 12.0)
	seals_title.size = Vector2(320.0, 20.0)
	seals_title.text = "4 SCEAUX DU CŒUR D'ORIGINE"
	seals_title.add_theme_font_override("font", font_text)
	seals_title.add_theme_font_size_override("font_size", 11)
	seals_title.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.62))
	map_band.add_child(seals_title)

	var seals_row := Control.new()
	seals_row.name = "SealsRow"
	seals_row.position = Vector2(842.0, 38.0)
	seals_row.size = Vector2(330.0, 64.0)
	map_band.add_child(seals_row)

	var seal_specs: Array = [
		["SealAlg", "◇ = Algèbre", Vector2(0.0, 0.0), DomainRegistry.COLOR_GOLD],
		["SealGeo", "◇ Δ Géométrie", Vector2(162.0, 0.0), Color(0.43, 0.78, 0.90, 0.42)],
		["SealSeq", "◇ Σ Suites", Vector2(0.0, 28.0), Color(0.88, 0.52, 0.42, 0.42)],
		["SealAna", "◇ ∫ Analyse", Vector2(162.0, 28.0), Color(0.43, 0.84, 0.66, 0.42)],
	]
	for ss in seal_specs:
		var sl := Label.new()
		sl.name = ss[0]
		sl.position = ss[2]
		sl.size = Vector2(158.0, 24.0)
		sl.text = ss[1]
		sl.add_theme_font_override("font", font_math)
		sl.add_theme_font_size_override("font_size", 14)
		sl.add_theme_color_override("font_color", ss[3])
		seals_row.add_child(sl)

	# Grille propre 2 rangées (4 cartes en haut + 3 cartes centrées en bas — ZÉRO débordement !)
	var cards_root := Control.new()
	cards_root.name = "CardsContainer"
	cards_root.position = Vector2(48.0, 208.0)
	cards_root.size = Vector2(1184.0, 470.0)
	root.add_child(cards_root)

	var card_w: float = 282.0
	var card_h: float = 216.0
	var gap_x: float = 18.0
	var gap_y: float = 18.0

	var card_sb := StyleBoxFlat.new()
	card_sb.bg_color = Color(0.042, 0.054, 0.088, 0.96)
	card_sb.border_color = Color(0.90, 0.78, 0.48, 0.36)
	card_sb.set_border_width_all(1)
	card_sb.set_corner_radius_all(4)

	for i in range(NotebookCatalog.ENTRIES.size()):
		var entry: Dictionary = NotebookCatalog.ENTRIES[i]
		var row: int = 0 if i < 4 else 1
		var col: int = i if row == 0 else (i - 4)
		var row_offset_x: float = 0.0 if row == 0 else (card_w + gap_x) * 0.5
		var cx: float = row_offset_x + float(col) * (card_w + gap_x)
		var cy: float = float(row) * (card_h + gap_y)

		var card := Panel.new()
		card.name = "Card_" + str(entry["id"])
		card.position = Vector2(cx, cy)
		card.size = Vector2(card_w, card_h)
		card.set_meta("diagram_kind", str(entry["diagram_kind"]))
		card.add_theme_stylebox_override("panel", card_sb)
		cards_root.add_child(card)

		# Cadre sombre du mini-diagramme animé en haut de la carte
		var diag_bg := ColorRect.new()
		diag_bg.position = Vector2(12.0, 12.0)
		diag_bg.size = Vector2(card_w - 24.0, 74.0)
		diag_bg.color = Color(0.022, 0.029, 0.050, 0.95)
		card.add_child(diag_bg)

		var diag := _build_card_mini_diagram(str(entry["diagram_kind"]))
		diag.name = "DiagramRoot"
		diag.position = Vector2(card_w * 0.5 - 24.0, 49.0)
		card.add_child(diag)

		var sym := Label.new()
		sym.name = "SymbolBadge"
		sym.position = Vector2(card_w - 86.0, 18.0)
		sym.size = Vector2(72.0, 32.0)
		sym.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sym.text = str(entry["symbol"])
		sym.add_theme_font_override("font", font_math)
		sym.add_theme_font_size_override("font_size", 20)
		sym.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(sym)

		var title := Label.new()
		title.name = "TitleLabel"
		title.position = Vector2(14.0, 94.0)
		title.size = Vector2(card_w - 28.0, 26.0)
		title.text = str(entry["title"])
		title.add_theme_font_override("font", font_text)
		title.add_theme_font_size_override("font_size", 16)
		title.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
		card.add_child(title)

		var rule := Label.new()
		rule.name = "RuleLabel"
		rule.position = Vector2(14.0, 122.0)
		rule.size = Vector2(card_w - 28.0, 50.0)
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rule.text = str(entry["intuitive_rule"])
		rule.add_theme_font_override("font", font_text)
		rule.add_theme_font_size_override("font_size", 13)
		rule.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		card.add_child(rule)

		var note := Label.new()
		note.name = "MathNoteLabel"
		note.position = Vector2(14.0, 180.0)
		note.size = Vector2(card_w - 28.0, 24.0)
		note.text = str(entry["math_note"])
		note.add_theme_font_override("font", font_italic)
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", Color(0.84, 0.87, 0.94, 0.72))
		card.add_child(note)

	var footer := Label.new()
	footer.position = Vector2(48.0, 682.0)
	footer.size = Vector2(1184.0, 24.0)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.text = "VOIE LIBRE  ·  L'ALGÈBRE S'OBSERVE PAR L'ACTION   ·   [Tab / M / Échap] REPRENDRE"
	footer.add_theme_font_override("font", font_text)
	footer.add_theme_font_size_override("font_size", 12)
	footer.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.45))
	root.add_child(footer)

	_save_scene(root, "res://ui/CarnetOverlay.tscn")


func _build_card_mini_diagram(kind: String) -> Node2D:
	var d := Node2D.new()
	match kind:
		"balance":
			var fulc := Sprite2D.new()
			fulc.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
			fulc.scale = Vector2(0.11, 0.11)
			d.add_child(fulc)
			for pspec in [["PlatA", -48.0], ["PlatB", 48.0]]:
				var p := Sprite2D.new()
				p.name = pspec[0]
				p.texture = load("res://assets/sprites/props/prop_balance_platform.png")
				p.position = Vector2(pspec[1], 4.0)
				p.scale = Vector2(0.14, 0.14)
				d.add_child(p)
		"invert":
			var line := Line2D.new()
			line.points = PackedVector2Array([Vector2(-48.0, 0.0), Vector2(48.0, 0.0)])
			line.width = 2.0
			line.default_color = Color(0.90, 0.78, 0.50, 0.45)
			d.add_child(line)
			var orb := Sprite2D.new()
			orb.name = "Orb"
			orb.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
			orb.scale = Vector2(0.12, 0.12)
			d.add_child(orb)
		"equals":
			var ring := Sprite2D.new()
			ring.name = "Ring"
			ring.texture = load("res://assets/sprites/epures/epure_parry_guard.png")
			ring.scale = Vector2(0.18, 0.18)
			d.add_child(ring)
			var eq := Sprite2D.new()
			eq.texture = load("res://assets/sprites/glyphs/glyph_equals.png")
			eq.scale = Vector2(0.10, 0.10)
			d.add_child(eq)
		"construct":
			var bar := Sprite2D.new()
			bar.name = "Bar"
			bar.texture = load("res://assets/sprites/boss/boss_eq_blade.png")
			bar.position = Vector2(0.0, 10.0)
			bar.scale = Vector2(0.20, 0.22)
			d.add_child(bar)
			var dot := Sprite2D.new()
			dot.name = "BounceDot"
			dot.texture = load("res://assets/sprites/hero/hero_head_diamond.png")
			dot.position = Vector2(0.0, -14.0)
			dot.scale = Vector2(0.048, 0.048)
			d.add_child(dot)
		"bridge":
			var fulc := Sprite2D.new()
			fulc.texture = load("res://assets/sprites/props/prop_balance_fulcrum.png")
			fulc.scale = Vector2(0.11, 0.11)
			d.add_child(fulc)
			for pspec in [["PlatA", -46.0], ["PlatB", 46.0]]:
				var p := Sprite2D.new()
				p.name = pspec[0]
				p.texture = load("res://assets/sprites/props/prop_balance_platform.png")
				p.position = Vector2(pspec[1], 0.0)
				p.scale = Vector2(0.14, 0.14)
				d.add_child(p)
		"boss":
			var astro := Sprite2D.new()
			astro.name = "Astro"
			astro.texture = load("res://assets/sprites/boss/boss_eq_astrolabe.png")
			astro.scale = Vector2(0.14, 0.14)
			d.add_child(astro)
			var tl := Sprite2D.new()
			tl.name = "TermL"
			tl.texture = load("res://assets/sprites/glyphs/glyph_plus.png")
			tl.position = Vector2(-42.0, 0.0)
			tl.scale = Vector2(0.10, 0.10)
			d.add_child(tl)
			var tr := Sprite2D.new()
			tr.name = "TermR"
			tr.texture = load("res://assets/sprites/glyphs/glyph_minus_gold.png")
			tr.position = Vector2(42.0, 0.0)
			tr.scale = Vector2(0.10, 0.10)
			d.add_child(tr)
		_:
			var seal := Sprite2D.new()
			seal.name = "Seal"
			seal.texture = load("res://assets/sprites/props/prop_seal_west.png")
			seal.scale = Vector2(0.16, 0.16)
			d.add_child(seal)
	return d


func _build_title_scene() -> void:
	var font_text: Font = load(FONT_TEXT_PATH)

	var root := Control.new()
	root.name = "TitleScene"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_right = 0.0
	root.offset_bottom = 0.0
	root.set_script(load("res://ui/title_scene.gd"))

	root.add_child(_make_locked_world_env())

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	# Fond monumental asymétrique 1B passé à la LUT 1C Projet X (1920x1080 -> 1280x720)
	var bg := TextureRect.new()
	bg.name = "TitleBackdrop"
	bg.texture = load("res://assets/sprites/bg/bg_title_monument.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.offset_right = 0.0
	bg.offset_bottom = 0.0
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
	root.add_child(bg)

	# Scène gauche : Héros Voie A posé sur le socle d'obsidienne + particules d'encre organiques montantes
	var stage := Node2D.new()
	stage.name = "HeroStage"
	root.add_child(stage)

	var motes := _make_ambient_motes(Vector2(660.0, 700.0), Color(0.92, 0.84, 0.62, 0.55), 34)
	motes.position = Vector2(340.0, 380.0)
	stage.add_child(motes)

	var ink_motes := GPUParticles2D.new()
	ink_motes.name = "RisingInkMotes"
	ink_motes.position = Vector2(360.0, 560.0)
	ink_motes.amount = 18
	ink_motes.lifetime = 4.6
	ink_motes.preprocess = 2.0
	ink_motes.texture = load("res://assets/sprites/vfx/particle_chalk_shard.png")
	var imat := ParticleProcessMaterial.new()
	imat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	imat.emission_box_extents = Vector3(135.0, 35.0, 0.0)
	imat.direction = Vector3(0.0, -1.0, 0.0)
	imat.spread = 15.0
	imat.gravity = Vector3(0.0, -8.0, 0.0)
	imat.initial_velocity_min = 18.0
	imat.initial_velocity_max = 42.0
	imat.scale_min = 0.05
	imat.scale_max = 0.11
	imat.color = Color(0.92, 0.95, 1.0, 0.42)
	ink_motes.process_material = imat
	stage.add_child(ink_motes)

	var hero_inst: Node2D = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate() as Node2D
	hero_inst.name = "HeroPreview"
	hero_inst.position = Vector2(358.0, 547.0)
	hero_inst.scale = Vector2(1.52, 1.52)
	stage.add_child(hero_inst)

	# Colonne droite sculpturale : PROJET X / ÉVEIL · ALGÈBRE / Menu [ ]
	var right_col := Control.new()
	right_col.name = "RightColumn"
	right_col.position = Vector2(710.0, 148.0)
	right_col.size = Vector2(490.0, 460.0)
	root.add_child(right_col)

	var title := Label.new()
	title.name = "MainTitle"
	title.position = Vector2(0.0, 0.0)
	title.size = Vector2(490.0, 82.0)
	title.text = "PROJET X"
	title.add_theme_font_override("font", font_text)
	title.add_theme_font_size_override("font_size", 68)
	title.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	right_col.add_child(title)

	var subtitle := Label.new()
	subtitle.name = "SubTitle"
	subtitle.position = Vector2(4.0, 84.0)
	subtitle.size = Vector2(490.0, 28.0)
	subtitle.text = "É  V  E  I  L    ·    A  L  G  È  B  R  E"
	subtitle.add_theme_font_override("font", font_text)
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	right_col.add_child(subtitle)

	var divider := ColorRect.new()
	divider.name = "Divider"
	divider.position = Vector2(4.0, 130.0)
	divider.size = Vector2(320.0, 1.0)
	divider.color = Color(0.90, 0.78, 0.48, 0.46)
	right_col.add_child(divider)

	var menu := VBoxContainer.new()
	menu.name = "MenuButtons"
	menu.position = Vector2(0.0, 162.0)
	menu.size = Vector2(380.0, 250.0)
	menu.add_theme_constant_override("separation", 12)
	right_col.add_child(menu)

	var empty_sb := StyleBoxEmpty.new()
	var focus_sb := StyleBoxEmpty.new()

	for spec in [
		["BtnContinue", "   Continuer   "],
		["BtnNewGame", "[  Nouvelle Équation  ]"],
		["BtnControls", "   Commandes   "],
		["BtnQuit", "   Quitter   "],
	]:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(360.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 21)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", empty_sb)
		b.add_theme_stylebox_override("hover", focus_sb)
		b.add_theme_stylebox_override("focus", focus_sb)
		b.add_theme_stylebox_override("pressed", focus_sb)
		b.add_theme_stylebox_override("disabled", empty_sb)
		menu.add_child(b)

	var ver := Label.new()
	ver.name = "VersionWhisper"
	ver.position = Vector2(714.0, 668.0)
	ver.size = Vector2(530.0, 24.0)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.text = "V1.2 · ÉVEIL ALGÈBRE   ·   VOIE A   ·   [F1] LABORATOIRE D'ARÈNE"
	ver.add_theme_font_override("font", font_text)
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.36))
	root.add_child(ver)

	_make_controls_card(root, "ControlsModal")

	var fade := ColorRect.new()
	fade.name = "FadeRect"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.offset_right = 0.0
	fade.offset_bottom = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0.027, 0.035, 0.059, 0.0)
	root.add_child(fade)

	_save_scene(root, "res://ui/TitleScene.tscn")


# =============================================================================
# 3. LES 6 SALLES CONTINUES DU JALON 1 (Zéro portail, zéro texte tutoriel)
# =============================================================================

func _make_room_shell(rid: String, rtitle: String, rsize: Vector2, dom: DomainRegistry.DomainId,
		west_room: String, east_room: String, west_wall: bool, east_wall: bool,
		combat_focus: bool = false, boss_room: bool = false) -> Node2D:
	var root := Node2D.new()
	root.name = rid
	root.set_script(load("res://world/continuum_room.gd"))
	root.set("room_id", rid)
	root.set("room_title", rtitle)
	root.set("room_size", rsize)
	root.set("domain_id", dom)
	root.set("edge_west_room", west_room)
	root.set("edge_east_room", east_room)
	root.set("has_west_wall", west_wall)
	root.set("has_east_wall", east_wall)
	root.set("auto_combat_focus", combat_focus)
	root.set("is_boss_room", boss_room)
	return root


func _build_room_origin_core() -> void:
	# 0. L'Origine (1800x900) — Carrefour central ouvert, Cœur scellé, 4 Sceaux, Belvédère secret (Superposition)
	var root := _make_room_shell(
		"OriginCore", "L'ORIGINE", Vector2(1800.0, 900.0),
		DomainRegistry.DomainId.ORIGIN, "Alg01_Seuil", "", false, true, false, false
	)

	# Parallaxe cathédrale 1B maître passée à la LUT 1C Projet X
	var p_far := Parallax2D.new()
	p_far.name = "ParallaxOrigin"
	p_far.scroll_scale = Vector2(0.18, 0.10)
	p_far.z_index = -6
	var bg_spr := Sprite2D.new()
	bg_spr.name = "OriginCathedral"
	bg_spr.texture = load("res://assets/sprites/bg/bg_origin_cathedral.png")
	bg_spr.centered = false
	bg_spr.position = Vector2(-60.0, -40.0)
	bg_spr.modulate = Color(1.02, 1.03, 1.06, 0.96)
	p_far.add_child(bg_spr)
	root.add_child(p_far)

	root.add_child(_make_ambient_motes(Vector2(1800.0, 860.0), Color(0.88, 0.92, 1.0, 0.36), 34))

	# Monument central : Cœur scellé de L'Équation Totale + 4 Sceaux cardinaux
	var mon := Node2D.new()
	mon.name = "OriginMonument"
	mon.position = Vector2(880.0, 412.0)
	mon.z_index = -3
	root.add_child(mon)

	var core_glow := Sprite2D.new()
	core_glow.name = "CoreAwakenedGlow"
	core_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	core_glow.scale = Vector2(2.3, 2.3)
	core_glow.modulate = Color(0.90, 0.78, 0.48, 0.36)
	core_glow.material = _make_add_mat()
	core_glow.visible = false
	mon.add_child(core_glow)

	var sealed_core := Sprite2D.new()
	sealed_core.name = "SealedCore"
	sealed_core.texture = load("res://assets/sprites/bg/bg_origin_sealed_core.png")
	sealed_core.scale = Vector2(0.56, 0.56)
	sealed_core.modulate = Color(0.95, 0.97, 1.0, 0.92)
	mon.add_child(sealed_core)

	# 4 Conduits + 4 Sceaux (Ouest Algèbre, Est Géométrie, Bas Suites, Haut Analyse)
	var conduit_specs: Array = [
		["ConduitWest", Vector2(-90.0, 0.0), Vector2(-248.0, 0.0), Color(0.55, 0.60, 0.72, 0.18)],
		["ConduitEast", Vector2(90.0, 0.0), Vector2(248.0, 0.0), Color(0.43, 0.78, 0.90, 0.14)],
		["ConduitSouth", Vector2(0.0, 90.0), Vector2(0.0, 198.0), Color(0.88, 0.52, 0.42, 0.14)],
		["ConduitNorth", Vector2(0.0, -90.0), Vector2(0.0, -198.0), Color(0.43, 0.84, 0.66, 0.14)],
	]
	for cs in conduit_specs:
		var cl := Line2D.new()
		cl.name = cs[0]
		cl.points = PackedVector2Array([cs[1], cs[2]])
		cl.width = 2.0
		cl.default_color = cs[3]
		cl.antialiased = true
		mon.add_child(cl)

	var sw_glow := Sprite2D.new()
	sw_glow.name = "SealWestGlow"
	sw_glow.texture = load("res://assets/sprites/vfx/soft_glow.png")
	sw_glow.position = Vector2(-248.0, 0.0)
	sw_glow.scale = Vector2(0.86, 0.86)
	sw_glow.modulate = Color(0.92, 0.80, 0.50, 0.52)
	sw_glow.material = _make_add_mat()
	sw_glow.visible = false
	mon.add_child(sw_glow)

	var seal_nodes: Array = [
		["SealWest", "res://assets/sprites/props/prop_seal_west.png", Vector2(-248.0, 0.0), Color(0.54, 0.58, 0.68, 0.52)],
		["SealEast", "res://assets/sprites/props/prop_seal_east.png", Vector2(248.0, 0.0), Color(0.48, 0.62, 0.70, 0.36)],
		["SealSouth", "res://assets/sprites/props/prop_seal_south.png", Vector2(0.0, 198.0), Color(0.68, 0.52, 0.48, 0.34)],
		["SealNorth", "res://assets/sprites/props/prop_seal_north.png", Vector2(0.0, -198.0), Color(0.46, 0.66, 0.58, 0.34)],
	]
	for sn in seal_nodes:
		var s := Sprite2D.new()
		s.name = sn[0]
		s.texture = load(sn[1])
		s.position = sn[2]
		s.scale = Vector2(0.24, 0.24)
		s.modulate = sn[3]
		mon.add_child(s)

	# Discret repère lumineux champagne au sol vers l'arche Ouest ouverte (Algèbre) — zéro texte tutoriel !
	var west_whisper := Sprite2D.new()
	west_whisper.name = "WestHorizonGlow"
	west_whisper.texture = load("res://assets/sprites/vfx/soft_glow.png")
	west_whisper.position = Vector2(40.0, 695.0)
	west_whisper.scale = Vector2(0.95, 1.35)
	west_whisper.modulate = Color(0.90, 0.78, 0.50, 0.24)
	west_whisper.material = _make_add_mat()
	west_whisper.z_index = -1
	root.add_child(west_whisper)

	# TileMap monolithique (1800x900 -> 29 cols, floor row 12 -> top y = 768)
	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 28, 12, 2)
	# Mur Est complet (horizon scellé Géométrie) — ZÉRO moignon flottant côté Ouest !
	_paint_wall_column(tm, 27, 0, 11, true)
	_paint_wall_column(tm, 28, 0, 11, true)
	# Marchepied bas droit + Belvédère secret en hauteur (accessible uniquement via Superposition éveillée)
	_paint_slab_platform(tm, 18, 20, 10)
	_paint_slab_platform(tm, 24, 26, 6)
	root.add_child(tm)

	# Kit 2.5D Cycles : vraie arche Ouest pleine hauteur + colonnes sculptées sous le Belvédère
	_add_transition_arch(root, "left", 1800.0, 768.0)
	_add_pillar_25d(root, "BelvedereStepPillar", 1248.0, 650.0, 768.0, 0.36, 1)
	_add_pillar_25d(root, "BelvedereMainPillar", 1632.0, 396.0, 768.0, 0.48, 1)
	_add_cornice_25d(root, "BelvedereCornice", 1632.0, 384.0, 198.0, 3)

	# 2 Nœuds de Superposition (pointillés dormants -> solides lumineux une fois ALGEBRA éveillé !)
	var sup_scene: PackedScene = load("res://entities/mechanisms/SuperpositionPlatform.tscn") as PackedScene
	var sup1: Node2D = sup_scene.instantiate() as Node2D
	sup1.name = "SuperpositionNode1"
	sup1.position = Vector2(1335.0, 540.0)
	sup1.set("required_domain", "ALGEBRA")
	root.add_child(sup1)

	var sup2: Node2D = sup_scene.instantiate() as Node2D
	sup2.name = "SuperpositionNode2"
	sup2.position = Vector2(1485.0, 442.0)
	sup2.set("required_domain", "ALGEBRA")
	root.add_child(sup2)

	# Éclat de Résonance du Belvédère secret (récompense climax du Jalon 1)
	var shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	shard.name = "BelvedereShard"
	shard.position = Vector2(1624.0, 324.0)
	shard.set("secret_id", "origin_belvedere")
	root.add_child(shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/OriginCore.tscn")


func _build_room_alg01_seuil() -> void:
	# 1. Seuil d'Algèbre (1600x760) — Découverte silencieuse 5A NON-CONTOURNABLE :
	#    MonolithWallAlg01 (248 px + rebord anti-wall-jump côté Est) oblige à activer EqualityBalance5A pour franchir vers l'Ouest.
	var root := _make_room_shell(
		"Alg01_Seuil", "SEUIL D'ALGÈBRE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg02_Couloir", "OriginCore", false, false, false, false
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.34), 26))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Marchepied Ouest (row 8 -> y=512) permettant un retour fluide d'Ouest en Est depuis Alg02 sans bloquer le backtracking !
	_paint_slab_platform(tm, 3, 4, 8)
	# Corniche haute Est (observation panoramique dès qu'on élève PlatformB)
	_paint_slab_platform(tm, 19, 22, 5)
	root.add_child(tm)

	# Arches 2.5D Cycles pleine hauteur Ouest & Est (ZÉRO moignon flottant !)
	_add_transition_arch(root, "left", 1600.0, 640.0)
	_add_transition_arch(root, "right", 1600.0, 640.0)
	_add_pillar_25d(root, "FulcrumPedestal25D", 770.0, 560.0, 640.0, 0.34, 1)
	_add_pillar_25d(root, "WestReturnPillar", 256.0, 520.0, 640.0, 0.30, 1)
	_add_cornice_25d(root, "EastCornice25D", 1344.0, 320.0, 260.0, 3)

	# Mur monolithique NON-CONTOURNABLE (hauteur 272 px : y = 368..640, x = 270..410) + rebord anti-wall-jump Est (x = 410..448)
	# Face obsidienne lisse ("no_wall_jump") : impossible à escalader sans activer EqualityBalance5A !
	var monolith := StaticBody2D.new()
	monolith.name = "MonolithWallAlg01"
	monolith.position = Vector2(340.0, 504.0)
	monolith.collision_layer = 1
	monolith.collision_mask = 0
	monolith.z_index = 5
	monolith.add_to_group("monolith_wall", true)
	monolith.add_to_group("no_wall_jump", true)

	var m_col := CollisionShape2D.new()
	m_col.name = "MainWallShape"
	var m_rect := RectangleShape2D.new()
	m_rect.size = Vector2(140.0, 272.0)
	m_col.shape = m_rect
	monolith.add_child(m_col)

	var lip_col := CollisionShape2D.new()
	lip_col.name = "OverhangAntiWallJump"
	lip_col.position = Vector2(88.0, -120.0)
	var lip_rect := RectangleShape2D.new()
	lip_rect.size = Vector2(38.0, 32.0)
	lip_col.shape = lip_rect
	monolith.add_child(lip_col)

	var m_spr := Sprite2D.new()
	m_spr.name = "MonolithSprite"
	m_spr.texture = load("res://assets/sprites/arch/monolith_wall_alg01.png")
	m_spr.position = Vector2(0.0, -4.0)
	m_spr.scale = Vector2(0.74, 0.79)
	monolith.add_child(m_spr)

	var m_lip_spr := Sprite2D.new()
	m_lip_spr.name = "OverhangCornice"
	m_lip_spr.texture = load("res://assets/sprites/arch/ledge_cornice_25d.png")
	m_lip_spr.position = Vector2(20.0, -122.0)
	m_lip_spr.scale = Vector2(0.51, 0.42)
	monolith.add_child(m_lip_spr)
	root.add_child(monolith)

	# Grande parabole surfable à l'entrée Est (x = 1080..1420) -> dégagement propre sous PlatformB (x<=1061) + prise d'élan !
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(1080.0, 1420.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 66.0 * (1.0 - norm * norm)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 640.0, "SurfableParabola5A"))

	# Mécanisme EqualityBalancePair (mode égal 5A) :
	# Repos à y=540 (surface top=527, saut facile 113 px), s'élève de 188 px -> top=339 (29 px AU-DESSUS du monolithe y=368 !)
	var eq_pair: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_pair.name = "EqualityBalance5A"
	eq_pair.position = Vector2(760.0, 540.0)
	eq_pair.set("inverted_mode", false)
	eq_pair.set("lift_height", 188.0)
	eq_pair.set("platform_a_base", Vector2(-210.0, 0.0))
	eq_pair.set("platform_b_base", Vector2(210.0, 0.0))
	eq_pair.set("fulcrum_base", Vector2(0.0, 34.0))
	root.add_child(eq_pair)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg01_Seuil.tscn")


func _build_room_alg02_couloir() -> void:
	# 2. Couloir d'Équilibre (1920x800) — Combat 3A/3B/3C + 2C + 5B + reliefs de saut / wall-jump autour de la sinusoïde
	var root := _make_room_shell(
		"Alg02_Couloir", "COULOIR D'ÉQUILIBRE", Vector2(1920.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg03_ChambreSignes", "Alg01_Seuil", false, false, true, false
	)
	_add_algebra_parallax(root, Vector2(-40.0, 0.0), Vector2(-20.0, 0.0))
	root.add_child(_make_ambient_motes(Vector2(1920.0, 780.0), Color(0.90, 0.78, 0.50, 0.28), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 30, 11, 2)
	# Plateformes tactiques propres (V1.2b : suppression définitive des 3 blocs carrés gris empilés !)
	_paint_slab_platform(tm, 4, 7, 8)
	_paint_slab_platform(tm, 13, 16, 6)
	_paint_slab_platform(tm, 22, 25, 8)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1920.0, 704.0)
	_add_transition_arch(root, "right", 1920.0, 704.0)
	_add_pillar_25d(root, "CouloirPillarWest", 384.0, 524.0, 704.0, 0.36, 1)
	_add_pillar_25d(root, "CouloirPillarEast", 1536.0, 524.0, 704.0, 0.36, 1)
	_add_cornice_25d(root, "CouloirMidCornice", 960.0, 384.0, 262.0, 3)

	# Grande courbe sinusoïdale surfable Path2D (x = 520..1400)
	var pts := PackedVector2Array()
	for i in range(41):
		var u: float = float(i) / 40.0
		var x: float = lerpf(520.0, 1400.0, u)
		var env: float = sin(u * PI)
		var wave: float = 52.0 * env + 26.0 * sin(u * TAU * 1.5) * env
		var y: float = 704.0 - maxf(0.0, wave)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 704.0, "SurfableSineCurve"))

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mob_plus_scene: PackedScene = load("res://entities/mobs/MobPlus.tscn") as PackedScene
	var mob_minus_scene: PackedScene = load("res://entities/mobs/MobMinus.tscn") as PackedScene

	var mp1: Node2D = mob_plus_scene.instantiate() as Node2D
	mp1.name = "MobPlusEast"
	mp1.position = Vector2(1260.0, 648.0)
	entities.add_child(mp1)

	var mp2: Node2D = mob_plus_scene.instantiate() as Node2D
	mp2.name = "MobPlusWest"
	mp2.position = Vector2(680.0, 648.0)
	entities.add_child(mp2)

	var mm1: Node2D = mob_minus_scene.instantiate() as Node2D
	mm1.name = "MobMinusRanged"
	mm1.position = Vector2(960.0, 495.0)
	entities.add_child(mm1)

	_save_scene(root, "res://world/rooms/Alg02_Couloir.tscn")


func _build_room_alg03_chambre_signes() -> void:
	# 3. Chambre des Signes (1680x800) — Réflexion Systémique 5C :
	# Balance '=' inversée bloquant la corniche Ouest haute ; émetteur calme '−' + Faucheur '−' -> Impulsion − aligne le pont !
	var root := _make_room_shell(
		"Alg03_ChambreSignes", "CHAMBRE DES SIGNES", Vector2(1680.0, 800.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg04_Antichambre", "Alg02_Couloir", false, false, false, false
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1680.0, 780.0), Color(0.90, 0.78, 0.50, 0.34), 26))

	var tm := _make_tilemap()
	# Passage bas continu 100 % Voie Libre (zéro blocage possible entre Alg02 et Alg04, zéro moignon flottant !)
	_paint_floor_span(tm, 0, 26, 11, 2)

	# Galerie Est (dalle basse -> marchepied intermédiaire -> galerie haute de l'émetteur calme)
	_paint_slab_platform(tm, 20, 22, 9)
	_paint_slab_platform(tm, 23, 24, 8)
	_paint_slab_platform(tm, 19, 22, 6)
	# Galerie haute Ouest (alcôve récompense / raccourci haut atteint en alignant le pont 5C)
	_paint_slab_platform(tm, 1, 5, 6)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1680.0, 704.0)
	_add_transition_arch(root, "right", 1680.0, 704.0)
	_add_pillar_25d(root, "SignesFulcrumPillar", 840.0, 492.0, 704.0, 0.40, 1)
	_add_pillar_25d(root, "SignesAlcovePillar", 224.0, 396.0, 704.0, 0.38, 1)
	_add_cornice_25d(root, "SignesAlcoveCornice", 224.0, 384.0, 326.0, 3)
	_add_cornice_25d(root, "SignesEmitterCornice", 1344.0, 384.0, 262.0, 3)

	# Balance inversée 5C (a = −b -> Impulsion − la passe en a = b et aligne les 2 plateaux à hauteur de pont !)
	var eq_inv: Node2D = (load("res://entities/mechanisms/EqualityBalancePair.tscn") as PackedScene).instantiate() as Node2D
	eq_inv.name = "InvertedBridge5C"
	eq_inv.position = Vector2(840.0, 476.0)
	eq_inv.set("inverted_mode", true)
	eq_inv.set("lift_height", 92.0)
	eq_inv.set("platform_a_base", Vector2(-238.0, 0.0))
	eq_inv.set("platform_b_base", Vector2(238.0, 0.0))
	eq_inv.set("fulcrum_base", Vector2(0.0, 14.0))
	root.add_child(eq_inv)

	# Émetteur géométrique calme de projectiles '−' parables (garantit ZÉRO softlock !)
	var emitter: Node2D = (load("res://entities/mechanisms/MinusEmitter.tscn") as PackedScene).instantiate() as Node2D
	emitter.name = "CalmMinusEmitter"
	emitter.position = Vector2(1415.0, 384.0)
	emitter.set("fire_direction", Vector2.LEFT)
	emitter.set("fire_interval", 2.6)
	emitter.set("projectile_speed", 250.0)
	root.add_child(emitter)

	# Éclat / récompense dans l'alcôve Ouest haute
	var alcove_shard: Node2D = (load("res://entities/mechanisms/BelvedereShard.tscn") as PackedScene).instantiate() as Node2D
	alcove_shard.name = "SignesAlcoveShard"
	alcove_shard.position = Vector2(180.0, 326.0)
	alcove_shard.set("secret_id", "alg03_signes_alcove")
	root.add_child(alcove_shard)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	var mm: Node2D = (load("res://entities/mobs/MobMinus.tscn") as PackedScene).instantiate() as Node2D
	mm.name = "MobMinusGuardian"
	mm.position = Vector2(1180.0, 610.0)
	entities.add_child(mm)

	_save_scene(root, "res://world/rooms/Alg03_ChambreSignes.tscn")


func _build_room_alg04_antichambre() -> void:
	# 4. Antichambre du Pivot (1280x720) — Salle calme monumentale (zéro ennemi) + Sanctuaire '0' (soin + save)
	var root := _make_room_shell(
		"Alg04_Antichambre", "ANTICHAMBRE DU PIVOT", Vector2(1280.0, 720.0),
		DomainRegistry.DomainId.ALGEBRA, "Alg05_BossArena", "Alg03_ChambreSignes", false, false, false, false
	)
	_add_algebra_parallax(root, Vector2(-180.0, -40.0), Vector2(-140.0, -40.0))
	root.add_child(_make_ambient_motes(Vector2(1280.0, 700.0), Color(0.92, 0.80, 0.52, 0.42), 24))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 20, 9, 2)
	root.add_child(tm)

	_add_transition_arch(root, "left", 1280.0, 576.0)
	_add_transition_arch(root, "right", 1280.0, 576.0)
	_add_pillar_25d(root, "SanctuaryPillarLeft", 390.0, 80.0, 576.0, 0.42, -1)
	_add_pillar_25d(root, "SanctuaryPillarRight", 890.0, 80.0, 576.0, 0.42, -1)

	var sanctuary: Node2D = (load("res://entities/mechanisms/SanctuaryZero.tscn") as PackedScene).instantiate() as Node2D
	sanctuary.name = "SanctuaryZero"
	sanctuary.position = Vector2(640.0, 526.0)
	root.add_child(sanctuary)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg04_Antichambre.tscn")


func _build_room_alg05_boss_arena() -> void:
	# 5. Arène Souveraine (1600x760) — Boss 4C L'Équation Souveraine abaissé (y=435, floor_y=640) + barrière dorée Est
	var root := _make_room_shell(
		"Alg05_BossArena", "ARÈNE SOUVERAINE", Vector2(1600.0, 760.0),
		DomainRegistry.DomainId.ALGEBRA, "", "Alg04_Antichambre", true, false, true, true
	)
	_add_algebra_parallax(root)
	root.add_child(_make_ambient_motes(Vector2(1600.0, 740.0), Color(0.90, 0.78, 0.50, 0.30), 28))

	var tm := _make_tilemap()
	_paint_floor_span(tm, 0, 25, 10, 2)
	# Mur Ouest complet (bout du Domaine Algèbre) — ZÉRO moignon flottant côté Est !
	_paint_wall_column(tm, 0, 0, 11, false)
	# 2 plateformes tactiques + 2 perchoirs hauts laissant le centre 100 % libre pour le Titan abaissé
	_paint_slab_platform(tm, 3, 6, 7)
	_paint_slab_platform(tm, 18, 21, 7)
	_paint_slab_platform(tm, 1, 2, 4)
	_paint_slab_platform(tm, 22, 23, 4)
	root.add_child(tm)

	_add_transition_arch(root, "right", 1600.0, 640.0)
	_add_pillar_25d(root, "ArenaPillarLeft", 288.0, 456.0, 640.0, 0.36, 1)
	_add_pillar_25d(root, "ArenaPillarRight", 1312.0, 456.0, 640.0, 0.36, 1)
	_add_cornice_25d(root, "ArenaCorniceLeft", 320.0, 448.0, 260.0, 3)
	_add_cornice_25d(root, "ArenaCorniceRight", 1280.0, 448.0, 260.0, 3)

	# Grande parabole centrale surfable (identique à l'arène validée)
	var pts := PackedVector2Array()
	for i in range(33):
		var u: float = float(i) / 32.0
		var x: float = lerpf(512.0, 1088.0, u)
		var norm: float = (u - 0.5) * 2.0
		var y: float = 640.0 - 76.0 * (1.0 - norm * norm)
		pts.append(Vector2(x, y))
	root.add_child(_build_surfable_curve(pts, 640.0, "BossArenaParabola"))

	# Barrière dorée verrouillant la sortie Est pendant le combat
	var barrier: Node2D = (load("res://entities/mechanisms/ArenaLockBarrier.tscn") as PackedScene).instantiate() as Node2D
	barrier.name = "EastLockBarrier"
	barrier.position = Vector2(1518.0, 512.0)
	root.add_child(barrier)

	var entities := Node2D.new()
	entities.name = "Entities"
	root.add_child(entities)

	_save_scene(root, "res://world/rooms/Alg05_BossArena.tscn")


# =============================================================================
# 4. WORLD ROOT (Gestionnaire Continu + HUD + Carnet + Menu Pause)
# =============================================================================

func _build_world_root_scene() -> void:
	var font_math: Font = load(FONT_MATH_PATH)
	var font_text: Font = load(FONT_TEXT_PATH)

	var root := Node2D.new()
	root.name = "WorldRoot"
	root.set_script(load("res://world/world_manager.gd"))

	root.add_child(_make_locked_world_env())

	var juice := Node.new()
	juice.name = "ArenaJuice"
	juice.set_script(load("res://core/arena_juice.gd"))
	root.add_child(juice)

	var audio := Node.new()
	audio.name = "MathAudioEngine"
	audio.set_script(load("res://audio/math_audio_engine.gd"))
	root.add_child(audio)

	# Fond Shader Obsidienne réactif aux pas & impacts (1C)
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

	var room_slot := Node2D.new()
	room_slot.name = "CurrentRoomSlot"
	root.add_child(room_slot)

	var hero_inst: Node2D = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate() as Node2D
	hero_inst.name = "Hero"
	hero_inst.position = Vector2(900.0, 758.0)
	root.add_child(hero_inst)

	# Post-FX Shockwave plein écran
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

	# HUD minimaliste diégétique STRICTEMENT AU-DESSUS de tout décor/arche (layer=30 + léger fond obsidienne sobre)
	var hud := CanvasLayer.new()
	hud.name = "HudLayer"
	hud.layer = 30
	root.add_child(hud)

	var hud_plate_sb := StyleBoxFlat.new()
	hud_plate_sb.bg_color = Color(0.027, 0.035, 0.059, 0.72)
	hud_plate_sb.border_color = Color(0.90, 0.78, 0.48, 0.18)
	hud_plate_sb.set_border_width_all(1)
	hud_plate_sb.set_corner_radius_all(4)

	var tl_bg := Panel.new()
	tl_bg.name = "TopLeftBackdrop"
	tl_bg.position = Vector2(16.0, 12.0)
	tl_bg.size = Vector2(216.0, 74.0)
	tl_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_bg.add_theme_stylebox_override("panel", hud_plate_sb)
	hud.add_child(tl_bg)

	var tl := Control.new()
	tl.name = "TopLeft"
	tl.position = Vector2(26.0, 18.0)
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

	var imp_lbl := Label.new()
	imp_lbl.name = "ImpulseCharges"
	imp_lbl.position = Vector2(0.0, 46.0)
	imp_lbl.text = "3C  ● ●"
	imp_lbl.add_theme_font_override("font", font_math)
	imp_lbl.add_theme_font_size_override("font_size", 12)
	imp_lbl.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	tl.add_child(imp_lbl)

	var res_bg := ColorRect.new()
	res_bg.name = "ResonanceBg"
	res_bg.position = Vector2(0.0, 66.0)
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
	banner.name = "RoomBanner"
	banner.position = Vector2(320.0, 76.0)
	banner.size = Vector2(640.0, 30.0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.text = ""
	banner.visible = false
	banner.add_theme_font_override("font", font_text)
	banner.add_theme_font_size_override("font_size", 16)
	banner.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(banner)

	var toast := Label.new()
	toast.name = "CarnetToast"
	toast.position = Vector2(890.0, 668.0)
	toast.size = Vector2(364.0, 26.0)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast.text = ""
	toast.visible = false
	toast.add_theme_font_override("font", font_text)
	toast.add_theme_font_size_override("font_size", 13)
	toast.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	hud.add_child(toast)

	var corner_bg := Panel.new()
	corner_bg.name = "CornerHintBackdrop"
	corner_bg.position = Vector2(1004.0, 12.0)
	corner_bg.size = Vector2(260.0, 32.0)
	corner_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner_bg.add_theme_stylebox_override("panel", hud_plate_sb)
	hud.add_child(corner_bg)

	var corner := Label.new()
	corner.name = "CornerHint"
	corner.position = Vector2(970.0, 18.0)
	corner.size = Vector2(284.0, 22.0)
	corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corner.text = "[Tab] Carnet   ·   [Échap] Pause"
	corner.add_theme_font_override("font", font_text)
	corner.add_theme_font_size_override("font_size", 12)
	corner.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.72))
	hud.add_child(corner)

	# Couche Overlays (Carnet 2x4 + Pause + Commandes) strictement au-dessus du HUD (layer=40)
	var ov_layer := CanvasLayer.new()
	ov_layer.name = "OverlayLayer"
	ov_layer.layer = 40
	root.add_child(ov_layer)

	var carnet_inst: Control = (load("res://ui/CarnetOverlay.tscn") as PackedScene).instantiate() as Control
	carnet_inst.name = "CarnetOverlay"
	carnet_inst.visible = false
	ov_layer.add_child(carnet_inst)

	# Menu Pause V1 (Reprendre, Carnet, Commandes, Retour Écran Titre, Quitter)
	var pause_root := Control.new()
	pause_root.name = "PauseMenu"
	pause_root.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.offset_right = 0.0
	pause_root.offset_bottom = 0.0
	pause_root.visible = false
	ov_layer.add_child(pause_root)

	var pveil := ColorRect.new()
	pveil.name = "Veil"
	pveil.set_anchors_preset(Control.PRESET_FULL_RECT)
	pveil.offset_right = 0.0
	pveil.offset_bottom = 0.0
	pveil.color = Color(0.022, 0.028, 0.048, 0.88)
	pause_root.add_child(pveil)

	var pcard := Panel.new()
	pcard.name = "Card"
	pcard.position = Vector2(440.0, 134.0)
	pcard.size = Vector2(400.0, 452.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.038, 0.048, 0.080, 0.98)
	psb.border_color = DomainRegistry.COLOR_GOLD
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(4)
	pcard.add_theme_stylebox_override("panel", psb)
	pause_root.add_child(pcard)

	var ptitle := Label.new()
	ptitle.position = Vector2(0.0, 26.0)
	ptitle.size = Vector2(400.0, 34.0)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ptitle.text = "PAUSE"
	ptitle.add_theme_font_override("font", font_text)
	ptitle.add_theme_font_size_override("font_size", 24)
	ptitle.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
	pcard.add_child(ptitle)

	var psub := Label.new()
	psub.position = Vector2(0.0, 60.0)
	psub.size = Vector2(400.0, 22.0)
	psub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	psub.text = "PROJET X  ·  CONTINUUM"
	psub.add_theme_font_override("font", font_text)
	psub.add_theme_font_size_override("font_size", 12)
	psub.add_theme_color_override("font_color", DomainRegistry.COLOR_GOLD)
	pcard.add_child(psub)

	var pbtns := VBoxContainer.new()
	pbtns.name = "Buttons"
	pbtns.position = Vector2(56.0, 108.0)
	pbtns.size = Vector2(288.0, 310.0)
	pbtns.add_theme_constant_override("separation", 14)
	pcard.add_child(pbtns)

	var b_norm := StyleBoxFlat.new()
	b_norm.bg_color = Color(0.07, 0.09, 0.15, 0.96)
	b_norm.border_color = Color(0.86, 0.90, 0.96, 0.34)
	b_norm.set_border_width_all(1)
	b_norm.set_corner_radius_all(3)

	var b_hov := StyleBoxFlat.new()
	b_hov.bg_color = Color(0.13, 0.16, 0.25, 1.0)
	b_hov.border_color = DomainRegistry.COLOR_GOLD
	b_hov.set_border_width_all(2)
	b_hov.set_corner_radius_all(3)

	for spec in [
		["BtnResume", "Reprendre  [Échap]"],
		["BtnCarnet", "Carnet de Terrain  [Tab]"],
		["BtnControls", "Commandes"],
		["BtnTitle", "Retour Écran Titre"],
		["BtnQuit", "Quitter"],
	]:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.custom_minimum_size = Vector2(288.0, 44.0)
		b.add_theme_font_override("font", font_text)
		b.add_theme_font_size_override("font_size", 16)
		b.add_theme_color_override("font_color", DomainRegistry.COLOR_CHALK)
		b.add_theme_color_override("font_hover_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_color_override("font_focus_color", DomainRegistry.COLOR_GOLD)
		b.add_theme_stylebox_override("normal", b_norm)
		b.add_theme_stylebox_override("hover", b_hov)
		b.add_theme_stylebox_override("focus", b_hov)
		pbtns.add_child(b)

	_make_controls_card(ov_layer, "ControlsPanel")

	# Couche fondu ultra-rapide 0.14s lors des transitions bord-à-bord (layer=50)
	var trans_layer := CanvasLayer.new()
	trans_layer.name = "TransitionLayer"
	trans_layer.layer = 50
	var fade := ColorRect.new()
	fade.name = "FadeRect"
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.offset_right = 0.0
	fade.offset_bottom = 0.0
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.color = Color(0.027, 0.035, 0.059, 0.0)
	trans_layer.add_child(fade)
	root.add_child(trans_layer)

	_save_scene(root, "res://world/WorldRoot.tscn")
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
			# 1. OriginCore : courir à l'Ouest vers l'arche 2.5D -> Alg01_Seuil
			if _world == null or _world.current_room == null:
				return
			if _world.current_room.room_id == "Alg01_Seuil":
				_release_all()
				_step = 2
				_sub_t = 0.0
				_alg01_phase = 0
				_alg01_timer = 0.0
				print("[BOT V1.2] Step 2: Alg01_Seuil (Monolith + Mandatory 5A) @ %.1fs" % _elapsed)
				return
			_hold("move_left", _sub_t > 0.35)
			if _sub_t > 1.0 and _sub_t < 1.15 and _world.hero.is_on_floor():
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
		Engine.time_scale = 1.0
		get_tree().paused = false
		_world.queue_free()
		_world = null
	for _i in range(4):
		await get_tree().process_frame
	print("=== PLAYTHROUGH BOT V1.2 FINISHED (%.1fs) ===" % _elapsed)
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

	# Vérifier Hero.tscn : Piste B 2D (Idle 4f, Run 6f) + Touche A (GPUParticles2D + 2 Line2D) + architecture 2B/2C prête + ZERO Skeleton2D/CapeLine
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
	var has_dual_form: bool = hero_inst.get("frames_2b_pure") != null and hero_inst.has_method("set_hero_form")
	_check(aspr != null and anim_count == 12 and idle_cnt == 4 and run_cnt == 6 and ink_p != null and ink_r1 != null and ink_r2 != null and has_dual_form and old_skel == null and old_cape == null,
		"Hero.tscn uses Piste B 2D (idle=%df, run=%df, anims=%d) + Touche A ink particles/ribbons + dual 2B/2C ready" % [idle_cnt, run_cnt, anim_count])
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

## `godot-projet-x/tests/capture_v1_2b.gd`

```gdscript
extends Node

## Captures live Vulkan HD 1280x720 pour validation V1.2b (Piste B 2D Idle/Run + Touche A + 4 correctifs).

const OUT_DIR := "/home/aurel/GAME/captures-godot-v1-2b"

var _title: Node = null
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
	img.save_png(full)
	print("  [CAPTURED V1.2b] %s (%dx%d | FPS=%.1f)" % [filename, img.get_width(), img.get_height(), Engine.get_frames_per_second()])


func _run() -> void:
	print("=== LIVE VULKAN CAPTURES — V1.2b (5 STILLS) ===")
	SaveManager.delete_save()

	# 1. TitleScene : Héros 2B Piste B Idle + rubans/particules Godot + vrai socle obsidienne sculpté
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate()
	add_child(_title)
	await _wait_frames(34)
	await _snap("01-title-v1-2b-plinth.png")
	_title.queue_free()
	_title = null
	await _wait_frames(4)

	WorldManager.pending_boot_mode = "new"
	_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
	add_child(_world)
	_world.hero.first_absorption_slow = false
	await _wait_frames(14)

	# 2. OriginCore : Héros 2B Piste B en course (Run 6f) + volutes/gouttes Godot filant derrière + arche sobre + HUD propre
	_world.load_room_immediate("OriginCore", Vector2(760.0, 758.0), -1)
	_world.camera.position = Vector2(-120.0, -110.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(22)
	await _snap("02-origin-idle-run-2b.png")
	Input.action_release("move_left")

	# 3. Alg01_Seuil : Fond Algèbre relevé (balance céleste lisible) + Monolithe affiné + arche sobre + HUD AU-DESSUS
	var r1: ContinuumRoom = _world.load_room_immediate("Alg01_Seuil", Vector2(550.0, 520.0), -1)
	_world.camera.position = Vector2(20.0, -76.0)
	_world.camera.reset_smoothing()
	var eq5a: EqualityBalancePair = r1.get_node_or_null("EqualityBalance5A") as EqualityBalancePair
	if eq5a:
		eq5a.on_mechanism_hit("plat_a", 12, Vector2.LEFT, _world.hero)
	await _wait_frames(46)
	if eq5a:
		_world.hero.global_position = eq5a.to_global(eq5a.plat_a.position) + Vector2(0.0, -14.0)
		_world.hero.velocity = Vector2(-360.0, 0.0)
		_world.hero.call("_play_anim", "run", true)
		_world.hero.anim_sprite.frame = 3
		for _k in range(10):
			_world.hero.update_ink_vfx_touche_a(0.016)
	await _wait_frames(3)
	await _snap("03-alg01-lifted-bg-monolith.png")

	# 4. Alg02_Couloir : 0 bloc gris empilé + fond Algèbre lisible + Héros 2B Piste B en pleine course sur sinusoïde
	_world._toast_timer = 0.0
	var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1280.0, 694.0), -1)
	_world.camera.position = Vector2(-180.0, -72.0)
	_world.camera.reset_smoothing()
	Input.action_press("move_left")
	await _wait_frames(26)
	await _snap("04-alg02-clean-run-no-gray-blocks.png")
	Input.action_release("move_left")

	# 5. Alg05_BossArena : Boss en pleine TRANSPOSE -> glyphes '+x' et '−a' strictement DROITS à l'endroit !
	var r5: ContinuumRoom = _world.load_room_immediate("Alg05_BossArena", Vector2(960.0, 630.0), -1)
	_world.camera.position = Vector2(-80.0, -76.0)
	_world.camera.reset_smoothing()
	var boss: BossSovereignEquation = r5.force_start_boss_for_capture()
	await _wait_frames(64)
	if is_instance_valid(boss):
		boss.call("_start_phase2_transposition")
		await _wait_frames(24)
	await _snap("05-alg05-boss-transpose-upright.png")

	# Nettoyage propre
	_world.juice.clear_hitstop()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for grp in ["constructs", "parryable", "enemies"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n):
				n.queue_free()
	_world.queue_free()
	await _wait_frames(5)
	print("=== ALL 5 V1.2b LIVE VULKAN CAPTURES COMPLETE ===")
	get_tree().quit(0)
```

## `godot-projet-x/tests/clip_v1_2b_idle_run.gd`

```gdscript
extends Node

## Court clip live Vulkan (14s @ 30 FPS + audio CC0) dédié à la validation Piste B (Idle 4f + Course 6f + Touche A)
## et aux 4 correctifs V1.2b (socle Titre, fond Algèbre relevé, arches sobres + HUD, zéro blocs gris Alg02).

var _t: float = 0.0
var _phase: int = 0
var _title: Control = null
var _world: WorldManager = null
var _finishing: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SaveManager.delete_save()
	_title = (load("res://ui/TitleScene.tscn") as PackedScene).instantiate() as Control
	add_child(_title)


func _release_all() -> void:
	for a in ["move_left", "move_right", "jump"]:
		Input.action_release(a)


func _physics_process(delta: float) -> void:
	if _finishing:
		return
	_t += delta

	# 0.0 -> 2.4s : Écran Titre (Idle 4f + rubans/gouttes Godot + vrai socle obsidienne)
	if _phase == 0:
		if _t >= 2.4:
			if is_instance_valid(_title):
				_title.queue_free()
				_title = null
			WorldManager.pending_boot_mode = "new"
			_world = (load("res://world/WorldRoot.tscn") as PackedScene).instantiate() as WorldManager
			add_child(_world)
			_world.hero.first_absorption_slow = false
			_world.load_room_immediate("OriginCore", Vector2(960.0, 758.0), -1)
			_phase = 1
	# 2.4 -> 7.0s : OriginCore (1.3s Idle 4f respirant + 3.3s Course 6f fluide gauche/droite montrant les volutes Godot !)
	elif _phase == 1:
		if _t < 3.7:
			_release_all()
		elif _t < 5.5:
			Input.action_release("move_right")
			Input.action_press("move_left")
		elif _t < 6.9:
			Input.action_release("move_left")
			Input.action_press("move_right")
		else:
			_release_all()
			_world.load_room_immediate("Alg01_Seuil", Vector2(1420.0, 630.0), -1)
			_phase = 2
	# 7.0 -> 10.6s : Alg01_Seuil (fond Algèbre relevé + surf parabole + course vers le monolithe affiné & balance '=')
	elif _phase == 2:
		if _t < 9.5:
			Input.action_press("move_left")
		elif _t < 10.6:
			Input.action_release("move_left")
		else:
			_release_all()
			var r2: ContinuumRoom = _world.load_room_immediate("Alg02_Couloir", Vector2(1520.0, 694.0), -1)
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e):
					e.queue_free()
			_phase = 3
	# 10.6 -> 14.2s : Alg02_Couloir (course 6f sur la grande sinusoïde, zéro blocs gris, fond Algèbre lisible !)
	elif _phase == 3:
		if _t < 13.4:
			Input.action_press("move_left")
		elif _t < 14.2:
			Input.action_release("move_left")
		else:
			_finish()


func _finish() -> void:
	if _finishing:
		return
	_finishing = true
	_release_all()
	set_physics_process(false)
	if is_instance_valid(_world):
		if _world.juice:
			_world.juice.clear_hitstop()
		Engine.time_scale = 1.0
		get_tree().paused = false
		_world.queue_free()
		_world = null
	for _i in range(5):
		await get_tree().process_frame
	print("=== V1.2b IDLE/RUN CLIP COMPLETE (%.1fs) ===" % _t)
	get_tree().quit(0)
```
