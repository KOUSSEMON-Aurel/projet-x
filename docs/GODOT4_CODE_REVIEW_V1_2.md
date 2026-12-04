# PROJET X — Code Review Consolidée V1.2 (Feel, Audio CC0, Héros 2B Pur & Playtest Adversarial)

- **Branche Git** : `godot/projet-x`
- **Moteur** : Godot 4.7.2-stable (`Forward Plus` Vulkan · HDR 2D · `1280×720`)
- **Portée stricte** : Passe V1.2 uniquement — **Jalon 2 (Géométrie) gelé** en attente de validation humaine d'Aurel.

## Synthèse de Vérification V1.2

| Critère | Résultat | Preuve |
| :--- | :--- | :--- |
| **Suite V1 (`tests/run_v1_tests.gd`)** | **70 / 70 PASS** | 0 erreur, 0 fuite |
| **Suite Adversariale (`tests/adversarial_playtest.gd`)** | **39 / 39 PASS** | 7/7 scénarios validés, 0 erreur, 0 fuite ObjectDB/RID |
| **Audio 100 % CC0 (`math_audio_engine.gd`)** | **23 / 23 `.ogg` actifs** | 0 `_synth_` / `sin(TAU`, `LICENSES.md` complet, `default_bus_layout.tres` (Limiter + Reverb 12 % + ducking 0.45s) |
| **Héros `2B` Pur (`Hero.tscn`)** | **12 anims / 59 frames Cycles** | Encre liquide, volutes, losange blanc creux `◇`, croissants d'encre blanche à mains nues (0 cape, 0 épée, 0 ligne 2C) ; pivot pieds `(128, 224)` ; architecture bi-état `frames_2b_pure` / `frames_2c_resolved` + `set_hero_form()` prête |
| **Pipeline Avant / Après (Section 2.5)** | **100 % respecté** | `tools/asset_manifest.json` + `tools/audit_sheet_v1_2.jpg` & `.png` inspectés visuellement ; import Lossless + Mipmaps sur `hero_sheet/` et `arch/` ; fonds 1B LUT & kit 2.5D validés intacts |
| **Game Feel & Boss Anti-Cheese** | **Validé en physique réelle** | Hitstop buffer 120ms (`jump` & `dash` <= 2 frames), courbes surfables (`370.7` montée / `553.0 px/s` descente, 0 décollage), `Alg01` monolithe non-contournable + `one_way_collision`, Boss `y=435`/`floor=640`, duel spammer `19.4–26.5 s`, immunité effondrement `8 s`, Phase 2 + `SWEEP_ACTIVE` + `TRANSPOSE` garantis |
| **Vidéo & Captures Live Vulkan** | **59–60 FPS · 51.37 s** | `projet_x_v1_2_playthrough.mp4` (`1280×720 H.264 @ 30 FPS`, AAC 48 kHz stéréo `-21.2 dB` moyen / `-0.3 dB` pic) + 6 PNG HD + `audit_sheet_v1_2.jpg` |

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

## Loi 2 — Zéro Pantin Raide, Zéro `_draw()` & Séparation Stricte Héros `2B` / `2C`
- Interdiction absolue de dessiner le héros, les ennemis, les boss, les mécanismes ou les décors via `_draw()`, `draw_line()` ou `draw_rect()`.
- **Direction Héros verrouillée (`2B` PUR pour le Jalon 1 vs `2C` « État Résolu » déblocable)** :
  - **INTERDICTION ABSOLUE sur le héros** : ZÉRO cape en tissu, ZÉRO capuche, ZÉRO épée physique, ZÉRO ligne géométrique `2C` gravée dans la spritesheet `2B`.
  - **Forme de base `2B` PUR** (`ref_hero_2b_pure.jpg`) : silhouette athlétique d'encre noire liquide avec volutes/mèches calligraphiques & gouttes, fin contour blanc craie continu (`#F2F5FA`), tête en losange blanc creux (`◇`), combats 100 % à mains nues projetant de larges croissants d'encre blanche pure — rendue en Blender Cycles (`256×256` px, pieds verrouillés exactement à `(128, 224)`).
  - **Architecture bi-état** : `HeroSprite` (`AnimatedSprite2D`) expose `frames_2b_pure` et le slot `frames_2c_resolved` (plus `set_hero_form()`) prêt pour la transformation « État Résolu » (`ref_hero_2c_resolved.jpg`) à débloquer en Jalon 2 / climax.
- Tout asset respecte le pipeline **Avant / Après** :
  - **Avant** : gabarits, pivots et budget de luminance `1C` (`#07090F`, `#F2F5FA`, `#E6C67A`, seuil HDR `1.15`) verrouillés dans `tools/asset_manifest.json`.
  - **Après** : passage obligatoire dans `tools/postprocess_pipeline.py` (décontamination alpha, recalage pivot, LUT Projet X, planche de contrôle `tools/audit_sheet_v1_2.jpg` & `.png`, import Lossless + Linear Mipmap sur les sprites fins).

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


## `godot-projet-x/.agents/workflows/playtest.md`

```markdown
---
description: Procédure standard /playtest — tests structurels, playtest adversarial (7 scénarios), enregistrement vidéo Vulkan avec audio CC0 et auto-inspection visuelle.
---

# Workflow `/playtest` — Projet X (Godot 4.7.2)

Exécuter dans l'ordre strict depuis `/home/aurel/GAME/godot-projet-x` :

## 1. Vérification d'import et tests structurels headless
```bash
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --import --quit
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/run_v1_tests.gd
```
Critère : **100 % PASS**, 0 erreur, 0 fuite.

## 2. Suite de Playtest Adversarial (7 critères bloquants)
```bash
/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://tests/adversarial_playtest.gd
```
*(Ou en mode éditeur ouvert via `godot-mcp-toolkit` : `game_start`, `input_simulate`, `runtime_screenshot`.)*

Les 7 scénarios doivent TOUS passer :
1. **Anti-Mange-Inputs (Hitstop Buffer)** : `jump`/`dash` injectés à `t = 40 ms` pendant un hitstop de `90 ms` s'exécutent dans les 2 frames suivant la fin du hitstop.
2. **Fluidité Courbes Surfables** : vitesse en montée `>= 95 %` de `move_speed` et `is_on_floor() == true` en descente (`Alg01` parabole & `Alg02` sinusoïde).
3. **Anti-Contournement 5A (`Alg01_Seuil`)** : maintenir `move_left` 6s sans activer `EqualityBalance5A` bloque le joueur (`x > 120`) ; l'activer ouvre la sortie Ouest et débloque `alg_balance_pair`.
4. **Anti-Empilement Construction `=`** : 3 constructions consécutives laissent exactement `1` nœud dans `"constructs"`.
5. **Anti-Spam Impulsion 3C** : 5 tentatives en combat actif ne déclenchent que `2` tirs avant recharge mêlée/parade.
6. **Anti-Cheese Boss** : `arena_center.y <= 460`, `floor_y == 640`, durée `>= 18 s`, écart entre deux effondrements `>= 8.0 s`, `phase == 2`, `SWEEP_ACTIVE` et `TRANSPOSE` exécutés avant la mort.
7. **Garde Audio & Visuel** : 0 `_synth_` / `sin(TAU` dans `math_audio_engine.gd`, 100 % des `.ogg`/`.wav` présents + `LICENSES.md`, 0 `_draw()` / `draw_line()` / `draw_rect()`.

Si un seul test échoue : corriger le jeu immédiatement et relancer jusqu'à **100 % PASS**.

## 3. Enregistrement Vidéo Live Vulkan (45–60s avec audio CC0)
```bash
DISPLAY=:0 /home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://tests/PlaythroughVideo.tscn \
  --write-movie /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_raw.avi --fixed-fps 30
ffmpeg -y -i /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_raw.avi \
  -c:v libx264 -pix_fmt yuv420p -crf 20 -preset fast -movflags +faststart -c:a aac -b:a 160k \
  /home/aurel/GAME/captures-godot-v1-2/projet_x_v1_2_playthrough.mp4
```

## 4. Auto-inspection visuelle obligatoire
Extraire une grille de frames de la vidéo et inspecter les captures clés pour vérifier :
- Absence totale de moignons de murs coupés dans les coins.
- Lisibilité du héros (spritesheet animée, cape 3D fluide, zéro sautillement de pivot).
- Séparation nette des VFX (`SlashSmear`, `ParryGuard3A`, `Epure2C`).
- Palette `1C` respectée (zéro jaune citron fluo).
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
      "form": "2B_PURE",
      "tool": "Blender 5.3.0 Cycles (3D->2D Dead Cells method)",
      "reference": "docs/assets-incoming/ref_hero_2b_pure.jpg",
      "future_transformation_2c_reference": "docs/assets-incoming/ref_hero_2c_resolved.jpg",
      "forbidden_elements": ["cape", "hood", "physical_sword", "baked_2c_geometric_lines"],
      "visual_identity": "Liquid black ink athletic body, calligraphic ink tendrils & droplets, hollow white diamond head (◇), bare-handed pure white ink crescents",
      "dual_form_spriteframes_ready": true,
      "cell_size_px": [256, 256],
      "foot_pivot_px": [128, 224],
      "max_pivot_jitter_px": 0,
      "import_filter": "linear_mipmap",
      "import_compress": "lossless",
      "animations": {
        "idle": { "frames": 8, "fps": 10, "loop": true },
        "run": { "frames": 8, "fps": 16, "loop": true },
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


## `godot-projet-x/assets/audio/LICENSES.md`

```markdown
# Licences & Traçabilité Audio — Projet X (100 % CC0 / Domaine Public)

Tous les bruitages (`sfx/*.ogg`) et ambiances musicales (`ambience/*.ogg`) de `res://assets/audio/` proviennent exclusivement de packs audio libres sous licence **CC0 1.0 Universal (Public Domain)**, post-traités en local via `tools/postprocess_audio.py` (trim d'attaque < 5 ms, EQ 40 Hz–6.5 kHz, normalisation -3 dBFS SFX / -18 LUFS ambiances, crossfade 0.55 s).

## Sources CC0 utilisées

| Pack / Piste | Auteur | Licence | URL Source |
| :--- | :--- | :--- | :--- |
| **50 RPG Sound Effects (RPG Audio)** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/50-rpg-sound-effects |
| **51 UI Sound Effects** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks |
| **RPG Sound Pack** | artisticdude | CC0 1.0 Universal | https://opengameart.org/content/rpg-sound-pack |
| **100 CC0 SFX** | Rubberduck | CC0 1.0 Universal | https://opengameart.org/content/100-cc0-sfx |
| **Emerald Tower** | OpenGameArt Community | CC0 1.0 Universal | https://opengameart.org/content/emerald-tower |
| **Mysterious Ambience (song21)** | cynicmusic / OpenGameArt | CC0 1.0 Universal | https://opengameart.org/content/mysterious-ambience-song21 |

## Mapping des fichiers générés

- `sfx/slash_1.ogg`, `slash_2.ogg`, `slash_3.ogg` : RPG Sound Pack (`swing`, `swing2`, `swing3`, `cloth-heavy`) + Kenney RPG (`knifeSlice`, `knifeSlice2`, `chop`)
- `sfx/hit_light.ogg`, `hit_heavy.ogg` : 100 CC0 SFX (`hit_01`, `hit_03`, `wooden_02`, `slam_02`)
- `sfx/pogo.ogg` : 100 CC0 SFX (`metal_05`, `bell_03`)
- `sfx/dash.ogg` : RPG Sound Pack (`cloth-heavy`) + Kenney RPG (`cloth3`)
- `sfx/parry_clang.ogg` : RPG Sound Pack (`metal-ringing`, `sword-unsheathe2`) + 100 CC0 SFX (`bell_01`)
- `sfx/impulse_cast.ogg` : RPG Sound Pack (`spell`) + Kenney RPG (`metalClick`) + 100 CC0 SFX (`slam_01`)
- `sfx/wall_slam.ogg` : 100 CC0 SFX (`slam_05`, `explosion`)
- `sfx/annihilation_zero.ogg` : 100 CC0 SFX (`slam_03`, `gong_01`)
- `sfx/construct_eq.ogg` : Kenney RPG (`metalLatch`) + Kenney UI (`switch14`) + 100 CC0 SFX (`bell_02`)
- `sfx/boss_entry.ogg`, `boss_slam.ogg`, `boss_sweep.ogg`, `boss_transpose.ogg`, `boss_collapse.ogg` : 100 CC0 SFX (`gong_02`, `slam_04/06/07`, `door_close_03`, `metal_09`) + Kenney RPG (`doorClose_4`) + RPG Sound Pack (`sword-unsheathe5`, `swing3`, `magic1`)
- `sfx/victory_chord.ogg` : Emerald Tower (cadence acoustique) + 100 CC0 SFX (`bell_01`)
- `sfx/mechanism_shift.ogg`, `sanctuary_heal.ogg`, `secret_shard.ogg` : Kenney RPG (`metalLatch`, `doorOpen_1`) + 100 CC0 SFX (`bell_01`, `bell_02`, `bell_03`)
- `ambience/origin_pad.ogg` : Emerald Tower (boucle 24 s crossfade 0.55 s, -18 LUFS)
- `ambience/algebra_pad.ogg` : Mysterious Ambience song21 (boucle 20 s crossfade 0.55 s, -18 LUFS)
```


## `godot-projet-x/default_bus_layout.tres`

```ini
[gd_resource type="AudioBusLayout" load_steps=3 format=3]

[sub_resource type="AudioEffectLimiter" id="AudioEffectLimiter_master"]
ceiling_db = -0.8
threshold_db = -1.5

[sub_resource type="AudioEffectReverb" id="AudioEffectReverb_sfx"]
room_size = 0.56
damping = 0.64
spread = 0.72
dry = 1.0
wet = 0.12

[resource]
bus/0/effect/0/effect = SubResource("AudioEffectLimiter_master")
bus/0/effect/0/enabled = true
bus/1/name = &"SFX"
bus/1/solo = false
bus/1/mute = false
bus/1/bypass_fx = false
bus/1/volume_db = 0.0
bus/1/send = &"Master"
bus/1/effect/0/effect = SubResource("AudioEffectReverb_sfx")
bus/1/effect/0/enabled = true
bus/2/name = &"Ambience"
bus/2/solo = false
bus/2/mute = false
bus/2/bypass_fx = false
bus/2/volume_db = -6.0
bus/2/send = &"Master"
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
const HIT_COOLDOWN_MSEC: int = 60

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
	_play_sfx("hit_heavy" if heavy else "hit_light", -3.0 if heavy else -5.5, 0.95, 1.05, false)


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


## `godot-projet-x/core/arena_juice.gd`

```gdscript
class_name ArenaJuice
extends Node

## Gestionnaire central du game feel (Patch 1.5b) :
## - Hitstop calibré en TEMPS RÉEL (wall-clock usec, indépendant de Engine.time_scale !)
## - Micro-vibration sur cible + trauma camera shake directionnel + lookahead borné à l'arène
## - Shader shockwave plein écran, flash blanc 2 frames lambda-safe (lié au nœud cible) et GPUParticles2D.

const HIT_FLASH_SHADER: Shader = preload("res://shaders/hit_flash.gdshader")
const TEX_CHALK_SHARD: Texture2D = preload("res://assets/sprites/vfx/particle_chalk_shard.png")
const TEX_INK_DROP: Texture2D = preload("res://assets/sprites/vfx/particle_ink_drop.png")
const TEX_SPARK_GOLD: Texture2D = preload("res://assets/sprites/vfx/particle_spark_gold.png")

var camera: Camera2D
var shockwave_rect: ColorRect
var bg_rect: ColorRect
var audio: MathAudioEngine

var _trauma: float = 0.0
var _shake_dir: Vector2 = Vector2.ZERO
var _hitstop_timer: float = 0.0
var _last_wall_usec: int = 0
var _shake_target: Node2D = null
var _shake_target_base_pos: Vector2 = Vector2.ZERO
var _shockwave_tween: Tween = null
var _impact_strength: float = 0.0
var _focus_target: float = 0.0
var _focus_current: float = 0.0
var _lookahead_offset: Vector2 = Vector2.ZERO
var room_size: Vector2 = Vector2(1600.0, 760.0)


func set_room_bounds(sz: Vector2) -> void:
	room_size = Vector2(maxf(1280.0, sz.x), maxf(720.0, sz.y))
	_lookahead_offset = Vector2.ZERO
	if is_instance_valid(camera):
		camera.offset = Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_last_wall_usec = Time.get_ticks_usec()


func _exit_tree() -> void:
	clear_hitstop()
	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	_shockwave_tween = null


func setup(cam: Camera2D, shock_rect: ColorRect, bg: ColorRect, audio_engine: MathAudioEngine) -> void:
	camera = cam
	shockwave_rect = shock_rect
	bg_rect = bg
	audio = audio_engine


func is_hitstop_active() -> bool:
	return _hitstop_timer > 0.0


func clear_hitstop() -> void:
	_hitstop_timer = 0.0
	Engine.time_scale = 1.0
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_shake_target = null


func _process(delta: float) -> void:
	# Temps réel wall-clock (insensible à Engine.time_scale = 0.03 -> 36 ms = exactement 36 ms !)
	var now_usec: int = Time.get_ticks_usec()
	var real_delta: float = clampf(float(now_usec - _last_wall_usec) * 0.000001, 0.0, 0.1)
	_last_wall_usec = now_usec

	if get_tree().paused:
		return

	if _hitstop_timer > 0.0:
		_hitstop_timer -= real_delta
		if is_instance_valid(_shake_target):
			_shake_target.position = _shake_target_base_pos + Vector2(
				randf_range(-3.0, 3.0),
				randf_range(-2.4, 2.4)
			)
		if _hitstop_timer <= 0.0:
			clear_hitstop()

	# Trauma directional camera shake (calibré sur real_delta pour rester nerveux)
	if is_instance_valid(camera):
		if _trauma > 0.001:
			_trauma = maxf(0.0, _trauma - real_delta * 2.6)
			var sq: float = _trauma * _trauma
			var jitter := Vector2(
				randf_range(-1.0, 1.0) * 14.0 * sq,
				randf_range(-1.0, 1.0) * 14.0 * sq
			)
			var kick: Vector2 = _shake_dir * (11.0 * sq)
			var raw_off: Vector2 = _lookahead_offset + jitter + kick
			if room_size.x <= 1360.0:
				raw_off.x = jitter.x * 0.45
			else:
				var min_cam_x: float = 720.0
				var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
				if camera.global_position.x < min_cam_x:
					raw_off.x = maxf(0.0, raw_off.x)
				elif camera.global_position.x > max_cam_x:
					raw_off.x = minf(0.0, raw_off.x)
			camera.offset = raw_off
		else:
			camera.offset = camera.offset.lerp(_lookahead_offset, minf(1.0, delta * 10.0))

	_focus_current = lerpf(_focus_current, _focus_target, minf(1.0, real_delta * 2.2))
	_impact_strength = maxf(0.0, _impact_strength - real_delta * 1.9)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("focus_amount", _focus_current)
		mat.set_shader_parameter("impact_strength", _impact_strength)
		mat.set_shader_parameter("time_sec", Time.get_ticks_msec() * 0.001)


func update_hero_tracking(hero_world_pos: Vector2, look_dir_x: float, delta: float) -> void:
	var raw_look_x: float = 0.0
	if room_size.x > 1360.0:
		raw_look_x = look_dir_x * 42.0
		var min_cam_x: float = 720.0
		var max_cam_x: float = maxf(min_cam_x, room_size.x - 720.0)
		if hero_world_pos.x < min_cam_x:
			raw_look_x = maxf(0.0, raw_look_x)
		elif hero_world_pos.x > max_cam_x:
			raw_look_x = minf(0.0, raw_look_x)
	var target_look := Vector2(raw_look_x, -12.0 if room_size.y > 740.0 else 0.0)
	_lookahead_offset = _lookahead_offset.lerp(target_look, minf(1.0, delta * 4.5))
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("hero_uv", Vector2(
			clampf(hero_world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(hero_world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func set_combat_focus(active: bool) -> void:
	_focus_target = 1.0 if active else 0.0


func trigger_hitstop(duration_sec: float, target_visual: Node2D = null) -> void:
	if is_instance_valid(_shake_target):
		_shake_target.position = _shake_target_base_pos
	_hitstop_timer = maxf(_hitstop_timer, duration_sec)
	Engine.time_scale = 0.03
	if is_instance_valid(target_visual):
		_shake_target = target_visual
		_shake_target_base_pos = target_visual.position


func add_camera_shake(amount: float, direction: Vector2 = Vector2.ZERO) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if direction.length_squared() > 0.01:
		_shake_dir = direction.normalized()
	else:
		_shake_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()


func pulse_impact_grid(world_pos: Vector2, strength: float = 1.0) -> void:
	_impact_strength = clampf(maxf(_impact_strength, strength), 0.0, 1.0)
	if is_instance_valid(bg_rect) and bg_rect.material is ShaderMaterial:
		var mat: ShaderMaterial = bg_rect.material as ShaderMaterial
		mat.set_shader_parameter("impact_uv", Vector2(
			clampf(world_pos.x / maxf(1.0, room_size.x), 0.0, 1.0),
			clampf(world_pos.y / maxf(1.0, room_size.y), 0.0, 1.0)
		))


func trigger_shockwave(world_pos: Vector2, max_radius: float = 0.42, force: float = 0.055,
		duration: float = 0.36, tint: Color = DomainRegistry.COLOR_CHALK) -> void:
	pulse_impact_grid(world_pos, 1.0)
	if not is_instance_valid(shockwave_rect) or not (shockwave_rect.material is ShaderMaterial):
		return
	var mat: ShaderMaterial = shockwave_rect.material as ShaderMaterial
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var screen_pos: Vector2 = vp.get_canvas_transform() * world_pos
	var vp_size: Vector2 = vp.get_visible_rect().size
	var uv_center := Vector2(
		clampf(screen_pos.x / maxf(1.0, vp_size.x), 0.05, 0.95),
		clampf(screen_pos.y / maxf(1.0, vp_size.y), 0.05, 0.95)
	)
	mat.set_shader_parameter("center", uv_center)
	mat.set_shader_parameter("ring_tint", tint)
	mat.set_shader_parameter("radius", 0.01)
	mat.set_shader_parameter("force", force)
	shockwave_rect.visible = true

	if _shockwave_tween and _shockwave_tween.is_valid():
		_shockwave_tween.kill()
	# Bind tween directly to shockwave_rect + use WeakRef (zero freed-lambda errors!)
	var weak_rect: WeakRef = weakref(shockwave_rect)
	_shockwave_tween = shockwave_rect.create_tween()
	_shockwave_tween.set_parallel(true)
	_shockwave_tween.tween_method(func(r: float) -> void:
		mat.set_shader_parameter("radius", r)
	, 0.01, max_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_shockwave_tween.tween_method(func(f: float) -> void:
		mat.set_shader_parameter("force", f)
	, force, 0.0, duration).set_ease(Tween.EASE_IN)
	_shockwave_tween.chain().tween_callback(func() -> void:
		var sr: Variant = weak_rect.get_ref()
		if sr is CanvasItem:
			(sr as CanvasItem).visible = false
	)


static func ensure_flash_material(canvas_item: CanvasItem) -> ShaderMaterial:
	if canvas_item.material is ShaderMaterial:
		var existing: ShaderMaterial = canvas_item.material as ShaderMaterial
		if existing.shader == HIT_FLASH_SHADER:
			return existing
	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_amount", 0.0)
	canvas_item.material = mat
	return mat


func flash_node(canvas_item: CanvasItem, color: Color = DomainRegistry.COLOR_CHALK, duration: float = 0.065) -> void:
	if not is_instance_valid(canvas_item) or not canvas_item.is_inside_tree():
		return
	var mat: ShaderMaterial = ensure_flash_material(canvas_item)
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("flash_amount", 1.0)
	# Tween lié directement au canvas_item (s'autodétruit si la cible meurt -> ZÉRO Lambda capture freed!)
	var tw := canvas_item.create_tween()
	tw.tween_interval(duration)
	tw.tween_property(mat, "shader_parameter/flash_amount", 0.0, 0.01)


func spawn_particles(parent: Node, world_pos: Vector2, kind: String, direction: Vector2 = Vector2.UP, count: int = 12) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var p := GPUParticles2D.new()
	p.global_position = world_pos
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.z_index = 25

	var mat := ParticleProcessMaterial.new()
	var dir_n: Vector2 = direction.normalized() if direction.length_squared() > 0.01 else Vector2.UP
	mat.direction = Vector3(dir_n.x, dir_n.y, 0.0)

	match kind:
		"chalk":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.38
			mat.spread = 48.0
			mat.initial_velocity_min = 160.0
			mat.initial_velocity_max = 420.0
			mat.gravity = Vector3(0.0, 680.0, 0.0)
			mat.scale_min = 0.14
			mat.scale_max = 0.28
			mat.color = Color(1.12, 1.15, 1.20, 1.0)
		"gold":
			p.texture = TEX_SPARK_GOLD
			p.lifetime = 0.48
			mat.spread = 180.0
			mat.initial_velocity_min = 90.0
			mat.initial_velocity_max = 320.0
			mat.gravity = Vector3(0.0, 120.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.34
			mat.color = Color(1.06, 0.95, 0.68, 1.0)
		"dust":
			p.texture = TEX_CHALK_SHARD
			p.lifetime = 0.28
			mat.spread = 75.0
			mat.initial_velocity_min = 50.0
			mat.initial_velocity_max = 150.0
			mat.gravity = Vector3(0.0, 260.0, 0.0)
			mat.scale_min = 0.09
			mat.scale_max = 0.17
			mat.color = Color(0.85, 0.89, 0.96, 0.65)
		_:
			p.texture = TEX_INK_DROP
			p.lifetime = 0.44
			mat.spread = 60.0
			mat.initial_velocity_min = 120.0
			mat.initial_velocity_max = 310.0
			mat.gravity = Vector3(0.0, 760.0, 0.0)
			mat.scale_min = 0.16
			mat.scale_max = 0.30
			mat.color = Color(0.95, 0.97, 1.0, 0.95)

	p.process_material = mat
	parent.add_child(p)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(p.lifetime + 0.25)
	tw.tween_callback(p.queue_free)
```


## `godot-projet-x/core/property_system.gd`

```gdscript
class_name PropertySystem
extends RefCounted

## État pur du noyau losange du héros (Parade/Absorption 3A, Impulsion 3C à charges anti-spam, Construction 3B).

enum PropertyType {
	NONE,
	NEGATE, # − (Inversion de vecteur vitesse / Annulation = 0)
	EQUAL,  # = (Propagation / Stabilisation d'équilibre)
}

signal property_changed(new_prop: PropertyType)
signal resonance_changed(value: float, max_value: float)
signal impulse_charges_changed(current: int, maximum: int)

const MAX_RESONANCE: float = 100.0
const CONSTRUCT_COST: float = 100.0
const MAX_IMPULSE_CHARGES: int = 2
const MELEE_HITS_PER_CHARGE: int = 2

var held_property: PropertyType = PropertyType.NONE
var resonance: float = 0.0
var impulse_charges: int = MAX_IMPULSE_CHARGES
var _melee_hit_counter: int = 0
var active_domain: DomainRegistry.DomainId = DomainRegistry.DomainId.ALGEBRA


func absorb_property(prop: PropertyType, bonus_resonance: float = 22.0) -> void:
	if prop == PropertyType.NONE:
		return
	held_property = prop
	property_changed.emit(held_property)
	add_resonance(bonus_resonance)
	on_parry_recharges_impulse()


func set_held_property(prop: PropertyType) -> void:
	held_property = prop
	if prop != PropertyType.NONE:
		impulse_charges = MAX_IMPULSE_CHARGES
		impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)
	property_changed.emit(held_property)


func has_property() -> bool:
	return held_property != PropertyType.NONE


func can_fire_impulse(in_active_combat: bool) -> bool:
	if not has_property():
		return false
	if in_active_combat:
		return impulse_charges > 0
	return true


func spend_impulse_charge(in_active_combat: bool) -> bool:
	if not can_fire_impulse(in_active_combat):
		return false
	if in_active_combat:
		impulse_charges = maxi(0, impulse_charges - 1)
		impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)
	return true


func on_melee_hit_recharges_impulse() -> void:
	if impulse_charges >= MAX_IMPULSE_CHARGES:
		_melee_hit_counter = 0
		return
	_melee_hit_counter += 1
	if _melee_hit_counter >= MELEE_HITS_PER_CHARGE:
		_melee_hit_counter = 0
		impulse_charges = mini(MAX_IMPULSE_CHARGES, impulse_charges + 1)
		impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)


func on_parry_recharges_impulse() -> void:
	var prev: int = impulse_charges
	impulse_charges = mini(MAX_IMPULSE_CHARGES, impulse_charges + 1)
	if impulse_charges != prev:
		impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)


func refill_impulse_charges() -> void:
	impulse_charges = MAX_IMPULSE_CHARGES
	_melee_hit_counter = 0
	impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)


func consume_property() -> PropertyType:
	var prop: PropertyType = held_property
	if held_property != PropertyType.NONE:
		held_property = PropertyType.NONE
		property_changed.emit(held_property)
	return prop


func add_resonance(amount: float) -> void:
	var next_val: float = clampf(resonance + amount, 0.0, MAX_RESONANCE)
	if not is_equal_approx(next_val, resonance):
		resonance = next_val
		resonance_changed.emit(resonance, MAX_RESONANCE)


func can_construct() -> bool:
	return resonance >= CONSTRUCT_COST - 0.01


func spend_construct() -> bool:
	if not can_construct():
		return false
	resonance = 0.0
	resonance_changed.emit(resonance, MAX_RESONANCE)
	return true


func reset() -> void:
	held_property = PropertyType.NONE
	resonance = 0.0
	impulse_charges = MAX_IMPULSE_CHARGES
	_melee_hit_counter = 0
	property_changed.emit(held_property)
	resonance_changed.emit(resonance, MAX_RESONANCE)
	impulse_charges_changed.emit(impulse_charges, MAX_IMPULSE_CHARGES)


static func property_symbol(prop: PropertyType) -> String:
	match prop:
		PropertySystem.PropertyType.NEGATE:
			return "−"
		PropertySystem.PropertyType.EQUAL:
			return "="
		_:
			return ""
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
	if _transpose_tween and _transpose_tween.is_valid():
		_transpose_tween.kill()
	_transpose_tween = create_tween()
	_transpose_tween.set_parallel(true)
	_transpose_tween.tween_method(func(u: float) -> void:
		var arc_h: float = sin(u * PI) * 235.0
		term_left.position = p_left.lerp(p_right, u) + Vector2(0.0, -arc_h)
		term_right.position = p_right.lerp(p_left, u) + Vector2(0.0, arc_h * 0.65)
		term_left.rotation = u * TAU * 0.5
		term_right.rotation = -u * TAU * 0.5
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
	_boss_hurt_cd = 0.24 if state == BossState.COLLAPSED else 0.34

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


## `godot-projet-x/entities/mechanisms/equality_balance_pair.gd`

```gdscript
class_name EqualityBalancePair
extends Node2D

## Mécanisme sculptural Voie A d'Algèbre (5A & 5C) :
##   - Mode normal (inverted_mode = false, Alg01_Seuil 5A) : deux plateformes liées par '=' (a = b => a+Δ = b+Δ).
##     Sauter ou frapper A élève immédiatement A et B de concert avec lien lumineux et kick caméra.
##   - Mode inversé (inverted_mode = true, Alg03_ChambreSignes 5C) : balance en opposition (a = −b).
##     Envoyer une Impulsion 3C [ − ] sur le fulcre '=' bascule la loi en a = b et aligne un pont continu !
## Zéro _draw() : 100 % sprites Blender HD + Line2D lumineux + AnimatableBody2D.

signal balance_activated(solved_inverted_puzzle: bool)

@export var inverted_mode: bool = false
@export var lift_height: float = 108.0
@export var platform_a_base: Vector2 = Vector2(-235.0, 0.0)
@export var platform_b_base: Vector2 = Vector2(235.0, 0.0)
@export var fulcrum_base: Vector2 = Vector2(0.0, 10.0)

var juice: ArenaJuice = null
var _phase: float = 0.0
var _target_phase: float = 0.0
var _hero_on_a: bool = false
var _hero_on_b: bool = false
var _hit_hold_timer: float = 0.0
var _reported_normal: bool = false
var _solved_inverted: bool = false
var _pulse_timer: float = 0.0

@onready var plat_a: AnimatableBody2D = $PlatformA
@onready var plat_b: AnimatableBody2D = $PlatformB
@onready var sensor_a: Area2D = $PlatformA/SensorA
@onready var sensor_b: Area2D = $PlatformB/SensorB
@onready var fulcrum_area: Area2D = $FulcrumArea
@onready var fulcrum_sprite: Sprite2D = $FulcrumArea/FulcrumSprite
@onready var fulcrum_glow: Sprite2D = $FulcrumArea/SoftGlow
@onready var invert_badge: Sprite2D = $FulcrumArea/InvertSignSprite
@onready var link_a: Line2D = $LinkLineA
@onready var link_b: Line2D = $LinkLineB


func _init() -> void:
	# Groupé dès l'instanciation (même hors arbre) pour que l'Impulsion retrouve toujours le mécanisme propriétaire.
	add_to_group("mechanisms")


func _ready() -> void:
	add_to_group("mechanisms")
	plat_a.position = platform_a_base
	plat_b.position = platform_b_base
	fulcrum_area.position = fulcrum_base
	if sensor_a:
		sensor_a.body_entered.connect(func(b: Node) -> void:
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_a):
				_hero_on_a = true
				_on_step_feedback()
		)
		sensor_a.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_a = false
		)
	if sensor_b:
		sensor_b.body_entered.connect(func(b: Node) -> void:
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_b):
				_hero_on_b = true
				_on_step_feedback()
		)
		sensor_b.body_exited.connect(func(b: Node) -> void:
			if b is HeroController:
				_hero_on_b = false
		)
	_refresh_mode_visuals()
	_apply_positions(true)


func _hero_is_landing_on(hero_body: HeroController, plat: AnimatableBody2D) -> bool:
	# N'active pas la montée tant que le héros traverse encore la dalle par le bas en sautant !
	return hero_body.velocity.y >= -45.0 and hero_body.global_position.y <= plat.global_position.y + 4.0


func _on_step_feedback() -> void:
	_pulse_timer = 0.45
	if not inverted_mode:
		_hit_hold_timer = maxf(_hit_hold_timer, 2.2)
		if not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
	if juice:
		juice.add_camera_shake(0.12, Vector2.UP)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func on_mechanism_hit(_part_id: String, _damage: int, _hit_dir: Vector2, _hero_node: Node) -> void:
	_hit_hold_timer = 2.6
	_pulse_timer = 0.65
	if not inverted_mode and not _reported_normal:
		_reported_normal = true
		balance_activated.emit(false)
	if juice:
		juice.add_camera_shake(0.20, Vector2.UP)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 10)
		if juice.audio:
			juice.audio.play_mechanism_shift()


func apply_impulse_property(prop: PropertySystem.PropertyType, _dir: Vector2, _hero_node: Node) -> void:
	if prop == PropertySystem.PropertyType.NEGATE and inverted_mode:
		solve_inverted_bridge()
	elif prop == PropertySystem.PropertyType.EQUAL:
		_hit_hold_timer = 3.2
		_pulse_timer = 0.75
		if not inverted_mode and not _reported_normal:
			_reported_normal = true
			balance_activated.emit(false)
		if juice:
			juice.trigger_shockwave(fulcrum_area.global_position, 0.34, 0.036, 0.28, DomainRegistry.COLOR_GOLD)
			if juice.audio:
				juice.audio.play_construct_equals()


func solve_inverted_bridge() -> void:
	if not inverted_mode:
		return
	inverted_mode = false
	_solved_inverted = true
	_hit_hold_timer = 9999.0
	_pulse_timer = 1.0
	_refresh_mode_visuals()
	balance_activated.emit(true)
	if juice:
		juice.trigger_hitstop(0.065, fulcrum_sprite)
		juice.add_camera_shake(0.45, Vector2.UP)
		juice.trigger_shockwave(fulcrum_area.global_position, 0.46, 0.048, 0.36, DomainRegistry.COLOR_GOLD)
		juice.spawn_particles(get_parent(), fulcrum_area.global_position, "gold", Vector2.UP, 24)
		juice.spawn_particles(get_parent(), plat_a.global_position, "chalk", Vector2.UP, 12)
		juice.spawn_particles(get_parent(), plat_b.global_position, "chalk", Vector2.UP, 12)
		if juice.audio:
			juice.audio.play_parry_absorb()


func is_bridge_aligned() -> bool:
	return not inverted_mode


func _refresh_mode_visuals() -> void:
	if invert_badge:
		invert_badge.visible = inverted_mode
	if fulcrum_glow:
		fulcrum_glow.modulate = Color(0.92, 0.76, 0.45, 0.44) if inverted_mode else Color(0.92, 0.95, 1.0, 0.36)


func _physics_process(delta: float) -> void:
	# Re-vérifie continuellement si le héros vient de se poser sur A ou B après avoir traversé la dalle en saut
	if sensor_a and not _hero_on_a:
		for b in sensor_a.get_overlapping_bodies():
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_a):
				_hero_on_a = true
				_on_step_feedback()
				break
	if sensor_b and not _hero_on_b:
		for b in sensor_b.get_overlapping_bodies():
			if b is HeroController and _hero_is_landing_on(b as HeroController, plat_b):
				_hero_on_b = true
				_on_step_feedback()
				break

	if _hit_hold_timer > 0.0 and not _solved_inverted:
		_hit_hold_timer = maxf(0.0, _hit_hold_timer - delta)
	_pulse_timer = maxf(0.0, _pulse_timer - delta)

	if _solved_inverted:
		_target_phase = 1.0
	elif not inverted_mode:
		_target_phase = 1.0 if (_hero_on_a or _hero_on_b or _hit_hold_timer > 0.0) else 0.0
	else:
		# Mode inversé (a = −b) : monter sur un plateau l'enfonce pendant que son jumeau s'éloigne en sens opposé !
		if _hero_on_a:
			_target_phase = -1.0
		elif _hero_on_b:
			_target_phase = 1.0
		else:
			_target_phase = 0.0

	_phase = move_toward(_phase, _target_phase, delta * 1.85)
	_apply_positions(false, delta)
	_update_link_lines()


func _apply_positions(snap: bool, delta: float = 0.016) -> void:
	var target_a: Vector2
	var target_b: Vector2
	if not inverted_mode:
		# a = b => a + Δ = b + Δ : les deux plateaux montent/s'alignent de concert !
		var dy: float = -lift_height * clampf(_phase, 0.0, 1.0)
		target_a = platform_a_base + Vector2(0.0, dy)
		target_b = platform_b_base + Vector2(0.0, dy)
	else:
		# a = −b : décalage asymétrique permanent empêchant le pont droit (A trop bas, B trop haut, ou inversé)
		var base_split: float = lift_height * 0.58
		target_a = platform_a_base + Vector2(0.0, base_split * (0.75 - _phase * 0.45))
		target_b = platform_b_base + Vector2(0.0, -base_split * (0.75 - _phase * 0.45))

	if snap:
		plat_a.position = target_a
		plat_b.position = target_b
	else:
		# Vitesse constante fluide (280 px/s) : zéro traversée one_way_collision lors de la montée !
		var step: float = 280.0 * delta
		plat_a.position = plat_a.position.move_toward(target_a, step)
		plat_b.position = plat_b.position.move_toward(target_b, step)


func _update_link_lines() -> void:
	var f_pt: Vector2 = fulcrum_area.position + Vector2(0.0, -34.0)
	var pa_pt: Vector2 = plat_a.position + Vector2(0.0, 6.0)
	var pb_pt: Vector2 = plat_b.position + Vector2(0.0, 6.0)

	var glow_boost: float = 0.34 + clampf(_pulse_timer, 0.0, 1.0) * 0.55
	if _solved_inverted:
		glow_boost = maxf(glow_boost, 0.72)

	if link_a:
		link_a.clear_points()
		link_a.add_point(pa_pt)
		link_a.add_point((pa_pt + f_pt) * 0.5 + Vector2(0.0, 16.0))
		link_a.add_point(f_pt)
		link_a.default_color = Color(0.92, 0.95, 1.0, glow_boost) if not inverted_mode else Color(0.90, 0.78, 0.50, 0.46)
		link_a.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if link_b:
		link_b.clear_points()
		link_b.add_point(f_pt)
		link_b.add_point((pb_pt + f_pt) * 0.5 + Vector2(0.0, -16.0 if inverted_mode else 16.0))
		link_b.add_point(pb_pt)
		link_b.default_color = Color(0.90, 0.78, 0.50, glow_boost)
		link_b.width = 2.4 + clampf(_pulse_timer, 0.0, 1.0) * 2.2

	if invert_badge and invert_badge.visible:
		var t: float = Time.get_ticks_msec() * 0.004
		invert_badge.position.y = -88.0 + sin(t) * 5.0
```


## `godot-projet-x/world/world_manager.gd`

```gdscript
class_name WorldManager
extends Node2D

## Gestionnaire du Continuum V1 Jalon 1 :
##   - Charge bord-à-bord les 6 salles continues (OriginCore ↔ Alg01..Alg05) sans aucun portail.
##   - Conserve l'état persistant du héros (PV, Résonance, propriété stockée).
##   - Pilote la sauvegarde JSON, le Carnet de Terrain 2x3/2x4, le Menu Pause, l'audio 7C et l'Onde d'Axiome.

static var pending_boot_mode: String = "new" # "new" ou "continue"

@onready var room_slot: Node2D = $CurrentRoomSlot
@onready var hero: HeroController = $Hero
@onready var camera: Camera2D = $Hero/Camera2D
@onready var juice: ArenaJuice = $ArenaJuice
@onready var audio: MathAudioEngine = $MathAudioEngine
@onready var bg_rect: ColorRect = $BackgroundLayer/BgVoidRect
@onready var shockwave_rect: ColorRect = $PostFXLayer/ShockwaveRect
@onready var transition_rect: ColorRect = $TransitionLayer/FadeRect

# HUD minimaliste diégétique (masqué lorsque le Carnet est ouvert)
@onready var hud_layer: CanvasLayer = $HudLayer
@onready var hp_label: Label = $HudLayer/TopLeft/HpPips
@onready var prop_badge: Label = $HudLayer/TopLeft/PropBadge
@onready var impulse_charges_lbl: Label = $HudLayer/TopLeft/ImpulseCharges
@onready var res_fill: ColorRect = $HudLayer/TopLeft/ResonanceBg/ResonanceFill
@onready var boss_hud: Control = $HudLayer/BossHud
@onready var boss_hp_fill: ColorRect = $HudLayer/BossHud/HpBg/HpFill
@onready var boss_needle: ColorRect = $HudLayer/BossHud/EqBg/EqNeedle
@onready var room_banner: Label = $HudLayer/RoomBanner
@onready var carnet_toast: Label = $HudLayer/CarnetToast

# Overlays propres (Carnet + Pause + Commandes)
@onready var carnet_overlay: CarnetOverlay = $OverlayLayer/CarnetOverlay
@onready var pause_menu: Control = $OverlayLayer/PauseMenu
@onready var controls_panel: Control = $OverlayLayer/ControlsPanel

var save_mgr: SaveManager = SaveManager.new()
var current_room: ContinuumRoom = null
var _is_transitioning: bool = false
var _is_paused: bool = false
var _carnet_open: bool = false
var _banner_timer: float = 0.0
var _toast_timer: float = 0.0
var _edge_grace_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$CurrentRoomSlot.process_mode = Node.PROCESS_MODE_PAUSABLE
	$Hero.process_mode = Node.PROCESS_MODE_PAUSABLE

	juice.setup(camera, shockwave_rect, bg_rect, audio)
	hero.juice = juice
	hero.hp_changed.connect(_on_hero_hp_changed)
	hero.hero_died.connect(_on_hero_died)
	hero.property_absorbed.connect(_on_hero_property_absorbed)
	hero.equality_constructed.connect(_on_hero_equality_constructed)
	hero.property_system.property_changed.connect(_on_property_changed)
	hero.property_system.resonance_changed.connect(_on_resonance_changed)
	hero.property_system.impulse_charges_changed.connect(_on_impulse_charges_changed)

	boss_hud.visible = false
	shockwave_rect.visible = false
	pause_menu.visible = false
	controls_panel.visible = false
	carnet_overlay.visible = false
	carnet_toast.visible = false
	transition_rect.color.a = 0.0

	_wire_pause_menu()
	carnet_overlay.closed.connect(_on_carnet_closed)

	# Démarrage selon choix Écran Titre (Continuer vs Nouvelle Équation)
	if pending_boot_mode == "continue" and save_mgr.load_from_file():
		hero.first_absorption_slow = not save_mgr.has_ever_absorbed
		hero.property_system.set_held_property(save_mgr.get_property_enum())
		load_room_immediate(save_mgr.current_room_id, save_mgr.checkpoint_pos if save_mgr.current_room_id == save_mgr.checkpoint_room_id else Vector2.ZERO)
	else:
		save_mgr.reset_new_game()
		hero.first_absorption_slow = true
		hero.property_system.reset()
		save_mgr.save_to_file()
		load_room_immediate("OriginCore", Vector2.ZERO)

	_on_hero_hp_changed(hero.hp, hero.max_hp)
	_on_property_changed(hero.property_system.held_property)
	_on_resonance_changed(hero.property_system.resonance, PropertySystem.MAX_RESONANCE)
	_on_impulse_charges_changed(hero.property_system.impulse_charges, PropertySystem.MAX_IMPULSE_CHARGES)


func _wire_pause_menu() -> void:
	var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
	var btn_carnet: Button = pause_menu.get_node_or_null("Card/Buttons/BtnCarnet") as Button
	var btn_controls: Button = pause_menu.get_node_or_null("Card/Buttons/BtnControls") as Button
	var btn_title: Button = pause_menu.get_node_or_null("Card/Buttons/BtnTitle") as Button
	var btn_quit: Button = pause_menu.get_node_or_null("Card/Buttons/BtnQuit") as Button
	var btn_ctrl_back: Button = controls_panel.get_node_or_null("Card/BtnCloseControls") as Button

	if btn_resume:
		btn_resume.pressed.connect(func() -> void: set_paused(false))
	if btn_carnet:
		btn_carnet.pressed.connect(func() -> void:
			set_paused(false)
			set_carnet_open(true)
		)
	if btn_controls:
		btn_controls.pressed.connect(func() -> void:
			pause_menu.visible = false
			controls_panel.visible = true
			if btn_ctrl_back:
				btn_ctrl_back.grab_focus()
		)
	if btn_ctrl_back:
		btn_ctrl_back.pressed.connect(func() -> void:
			controls_panel.visible = false
			pause_menu.visible = true
			if btn_resume:
				btn_resume.grab_focus()
		)
	if btn_title:
		btn_title.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().change_scene_to_file("res://ui/TitleScene.tscn")
		)
	if btn_quit:
		btn_quit.pressed.connect(func() -> void:
			_save_current_progress()
			if juice:
				juice.clear_hitstop()
			get_tree().paused = false
			get_tree().quit(0)
		)


func set_paused(paused: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_is_paused = paused
	if paused and _carnet_open:
		_carnet_open = false
		carnet_overlay.visible = false
	controls_panel.visible = false
	pause_menu.visible = paused
	get_tree().paused = paused or _carnet_open
	hud_layer.visible = not _carnet_open
	if paused:
		var btn_resume: Button = pause_menu.get_node_or_null("Card/Buttons/BtnResume") as Button
		if btn_resume:
			btn_resume.grab_focus()


func set_carnet_open(open: bool) -> void:
	if juice:
		juice.clear_hitstop()
	Engine.time_scale = 1.0
	_carnet_open = open
	if open:
		_is_paused = false
		pause_menu.visible = false
		controls_panel.visible = false
		carnet_overlay.refresh_from_save(save_mgr)
		carnet_overlay.visible = true
	else:
		carnet_overlay.visible = false
	# Règle Section 3.4 : le Carnet masque COMPLÈTEMENT le HUD et la barre du boss lorsqu'il est ouvert !
	hud_layer.visible = not open
	get_tree().paused = _is_paused or _carnet_open


func _on_carnet_closed() -> void:
	set_carnet_open(false)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("open_carnet") and not _is_transitioning:
		set_carnet_open(not _carnet_open)
		return

	if Input.is_action_just_pressed("pause_menu") and not _is_transitioning:
		if _carnet_open:
			set_carnet_open(false)
		elif controls_panel.visible:
			controls_panel.visible = false
			pause_menu.visible = true
		else:
			set_paused(not _is_paused)
		return

	if _banner_timer > 0.0:
		_banner_timer -= delta
		room_banner.visible = true
		room_banner.modulate.a = clampf(_banner_timer * 1.1, 0.0, 1.0)
	else:
		room_banner.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		carnet_toast.visible = true
		carnet_toast.modulate.a = clampf(_toast_timer * 1.2, 0.0, 1.0)
	else:
		carnet_toast.visible = false


func _physics_process(delta: float) -> void:
	if _is_transitioning or _is_paused or _carnet_open or current_room == null:
		return
	if _edge_grace_timer > 0.0:
		_edge_grace_timer -= delta
		return

	# Détection de transition bord-à-bord continue (ZÉRO portail)
	if not current_room.edge_west_room.is_empty() and hero.global_position.x <= 34.0:
		transition_to_room(current_room.edge_west_room, "east")
	elif not current_room.edge_east_room.is_empty() and hero.global_position.x >= current_room.room_size.x - 34.0:
		transition_to_room(current_room.edge_east_room, "west")


func transition_to_room(target_room_id: String, entered_from_side: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	if juice:
		juice.clear_hitstop()

	var tw := create_tween()
	tw.tween_property(transition_rect, "color:a", 1.0, 0.14).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
		var spawn: Vector2 = meta["spawn_default"]
		var face: int = 1
		if entered_from_side == "east":
			spawn = meta["spawn_from_east"]
			face = -1
		elif entered_from_side == "west":
			spawn = meta["spawn_from_west"]
			face = 1
		load_room_immediate(target_room_id, spawn, face)
		_save_current_progress()
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.14).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func load_room_immediate(target_room_id: String, spawn_override: Vector2 = Vector2.ZERO, face_dir: int = 0) -> ContinuumRoom:
	if juice:
		juice.clear_hitstop()

	# Nettoyage propre des projectiles / constructions flottants
	for grp in ["constructs", "parryable"]:
		for n in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(n) and (n is MinusOrbProjectile or n is ConstructionEquality):
				n.queue_free()

	if is_instance_valid(current_room):
		current_room.queue_free()
		current_room = null

	boss_hud.visible = false

	var meta: Dictionary = NotebookCatalog.get_room_meta(target_room_id)
	var scene_res: PackedScene = load(str(meta["scene"])) as PackedScene
	var inst: ContinuumRoom = scene_res.instantiate() as ContinuumRoom
	room_slot.add_child(inst)
	current_room = inst

	save_mgr.current_room_id = target_room_id
	save_mgr.mark_visited(target_room_id)

	# Connexion des événements de salle
	current_room.mob_count_changed.connect(_on_room_mob_count_changed)
	current_room.mechanism_discovered.connect(_on_mechanism_discovered)
	current_room.checkpoint_reached.connect(_on_checkpoint_reached)
	current_room.secret_reached.connect(_on_secret_reached)
	current_room.boss_spawned.connect(_on_room_boss_spawned)
	current_room.boss_victory_triggered.connect(_on_boss_victory_axiom_wave)

	var spawn_pos: Vector2 = spawn_override if spawn_override != Vector2.ZERO else (meta["spawn_default"] as Vector2)
	hero.place_in_room(spawn_pos, face_dir)
	var ml: int = 64 if current_room.has_west_wall else 0
	var mr: int = 74 if current_room.has_east_wall else 0
	hero.set_camera_limits(current_room.room_size, ml, mr)
	juice.set_room_bounds(current_room.room_size)
	audio.set_domain(current_room.domain_id)
	hero.property_system.refill_impulse_charges()

	current_room.configure_room(hero, juice, save_mgr)
	juice.set_combat_focus(current_room.auto_combat_focus and current_room.get_alive_enemy_count() > 0)
	if not current_room.is_boss_room:
		_show_room_banner(current_room.room_title)
	return current_room


func _on_room_mob_count_changed(remaining: int) -> void:
	if remaining <= 0:
		juice.set_combat_focus(false)


func _on_mechanism_discovered(entry_id: String) -> void:
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
		_save_current_progress()


func _on_checkpoint_reached(room_id: String, pos: Vector2) -> void:
	save_mgr.set_checkpoint(room_id, pos)
	_save_current_progress()
	_show_carnet_toast("0  ·  ÉQUILIBRE SAUVEGARDÉ")


func _on_secret_reached(secret_id: String) -> void:
	if save_mgr.mark_secret(secret_id):
		_save_current_progress()
		_show_room_banner("BELVÉDÈRE D'ORIGINE  ·  ÉCLAT RECUEILLI")


func _on_room_boss_spawned(boss: BossSovereignEquation) -> void:
	juice.set_combat_focus(true)
	boss_hud.visible = true
	boss.boss_hp_changed.connect(_on_boss_hp_changed)
	boss.equilibrium_changed.connect(_on_boss_eq_changed)
	_on_boss_hp_changed(boss.hp, boss.max_hp, boss.phase)
	_on_boss_eq_changed(0.0)


func _on_boss_victory_axiom_wave() -> void:
	boss_hud.visible = false
	juice.set_combat_focus(false)
	save_mgr.mark_boss_defeated("sovereign_equation")
	save_mgr.awaken_domain("ALGEBRA")
	save_mgr.discover_notebook("boss_sovereign_equation")
	save_mgr.discover_notebook("axiom_wave_algebra")
	_save_current_progress()
	_show_room_banner("ONDE D'AXIOME  ·  ALGÈBRE ÉVEILLÉE")
	_show_carnet_toast("1er SCEAU ÉVEILLÉ  ·  RETOUR À L'ORIGINE")


func _on_hero_property_absorbed(prop: PropertySystem.PropertyType) -> void:
	save_mgr.has_ever_absorbed = true
	save_mgr.set_property_from_enum(prop)
	var entry_id: String = "prop_invert" if prop == PropertySystem.PropertyType.NEGATE else "prop_balance"
	if save_mgr.discover_notebook(entry_id):
		var e: Dictionary = NotebookCatalog.get_entry(entry_id)
		_show_carnet_toast("CARNET  ·  %s" % str(e.get("title", entry_id)))
	_save_current_progress()


func _on_hero_equality_constructed() -> void:
	if save_mgr.discover_notebook("construct_equality"):
		_show_carnet_toast("CARNET  ·  Construction =")
		_save_current_progress()


func _on_hero_died() -> void:
	if _is_transitioning:
		return
	if juice:
		juice.clear_hitstop()
	save_mgr.deaths += 1
	_save_current_progress()
	_show_room_banner("RETOUR AU PIVOT...")
	_is_transitioning = true
	var tw := create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(transition_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		hero.heal_full()
		load_room_immediate(save_mgr.checkpoint_room_id, save_mgr.checkpoint_pos)
	)
	tw.tween_property(transition_rect, "color:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		_is_transitioning = false
		_edge_grace_timer = 0.25
	)


func _save_current_progress() -> void:
	save_mgr.set_property_from_enum(hero.property_system.held_property)
	save_mgr.save_to_file()


func _on_hero_hp_changed(cur: int, maximum: int) -> void:
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	hp_label.text = pips.strip_edges()


func _on_property_changed(prop: PropertySystem.PropertyType) -> void:
	var sym: String = PropertySystem.property_symbol(prop)
	if sym.is_empty():
		prop_badge.text = "◇  NOYAU VIERGE"
		prop_badge.modulate = Color(0.86, 0.90, 0.96, 0.78)
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = false
	else:
		prop_badge.text = "◆  PROPRIÉTÉ  [ %s ]" % sym
		prop_badge.modulate = DomainRegistry.COLOR_GOLD
		if impulse_charges_lbl:
			impulse_charges_lbl.visible = true
			_on_impulse_charges_changed(hero.property_system.impulse_charges, PropertySystem.MAX_IMPULSE_CHARGES)


func _on_impulse_charges_changed(cur: int, maximum: int) -> void:
	if impulse_charges_lbl == null:
		return
	var pips := ""
	for i in range(maximum):
		pips += "◆ " if i < cur else "◇ "
	impulse_charges_lbl.text = "IMPULSION  " + pips.strip_edges()


func _on_resonance_changed(val: float, max_val: float) -> void:
	var ratio: float = clampf(val / maxf(1.0, max_val), 0.0, 1.0)
	res_fill.size.x = 186.0 * ratio
	res_fill.color = DomainRegistry.COLOR_GOLD if ratio >= 0.99 else DomainRegistry.COLOR_CHALK


func _on_boss_hp_changed(cur: int, maximum: int, _phase: int) -> void:
	var ratio: float = clampf(float(cur) / maxf(1.0, float(maximum)), 0.0, 1.0)
	boss_hp_fill.size.x = 340.0 * ratio


func _on_boss_eq_changed(tilt_val: float) -> void:
	boss_needle.position.x = 170.0 + clampf(tilt_val, -1.0, 1.0) * 155.0 - 4.0


func _show_room_banner(text: String) -> void:
	room_banner.text = text
	room_banner.visible = true
	room_banner.modulate.a = 1.0
	_banner_timer = 2.1


func _show_carnet_toast(text: String) -> void:
	carnet_toast.text = text
	carnet_toast.visible = true
	carnet_toast.modulate.a = 1.0
	_toast_timer = 2.4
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
	await process_frame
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

	# Vérifier Hero.tscn : AnimatedSprite2D 2B Pur (12 anims) + architecture bi-état 2B/2C prête et ZÉRO Skeleton2D/CapeLine
	var hero_inst: Node = (load("res://entities/hero/Hero.tscn") as PackedScene).instantiate()
	var aspr: AnimatedSprite2D = hero_inst.get_node_or_null("RigRoot/VisualSquash/HeroSprite") as AnimatedSprite2D
	var old_skel: Node = hero_inst.get_node_or_null("RigRoot/Skeleton2D")
	var old_cape: Node = hero_inst.get_node_or_null("RigRoot/CapeLine")
	var anim_count: int = aspr.sprite_frames.get_animation_names().size() if (aspr and aspr.sprite_frames) else 0
	var has_dual_form: bool = hero_inst.get("frames_2b_pure") != null and hero_inst.has_method("set_hero_form")
	_check(aspr != null and anim_count == 12 and has_dual_form and old_skel == null and old_cape == null,
		"Hero.tscn uses Pure 2B AnimatedSprite2D (12 anims, dual 2B/2C SpriteFrames ready) and ZERO Skeleton2D/CapeLine (anims=%d)" % anim_count)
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


## `godot-projet-x/tools/postprocess_pipeline.py`

```python
"""
Projet X V1.2 — Pipeline Automatisé de Post-Traitement Visuel (Section 2.5C · Héros 2B Pur).
  1. Traite les 59 frames Blender Cycles du Héros 2B PUR (encre liquide noire, volutes, losange creux,
     croissants d'encre blanche à mains nues — ZÉRO cape, ZÉRO épée, ZÉRO ligne 2C).
     Décontamination alpha, contour craie fin continu (#F2F5FA), verrouillage strict pivot pieds (128, 224),
     export en strips propres dans res://assets/sprites/hero_sheet/.
  2. Conserve intacts (déjà validés) les 5 sprites d'architecture 2.5D et les 3 fonds 1B LUT.
  3. Met à jour les planches de contrôle tools/audit_sheet_v1_2.png et tools/audit_sheet_v1_2.jpg sur fond #07090F.
"""

import json
import os
import glob
import shutil
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt

ROOT = "/home/aurel/GAME/godot-projet-x"
INCOMING = "/home/aurel/GAME/docs/assets-incoming"
RAW_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet_raw")
OUT_HERO = os.path.join(ROOT, "assets/sprites/hero_sheet")
ARCH_DIR = os.path.join(ROOT, "assets/sprites/arch")
BG_DIR = os.path.join(ROOT, "assets/sprites/bg")
MANIFEST_PATH = os.path.join(ROOT, "tools/asset_manifest.json")
AUDIT_OUT_PNG = os.path.join(ROOT, "tools/audit_sheet_v1_2.png")
AUDIT_OUT_JPG = os.path.join(ROOT, "tools/audit_sheet_v1_2.jpg")

os.makedirs(OUT_HERO, exist_ok=True)
os.makedirs(BG_DIR, exist_ok=True)

with open(MANIFEST_PATH, "r", encoding="utf-8") as f:
    MANIFEST = json.load(f)


def apply_projet_x_lut_rgb(arr_f: np.ndarray, domain: str = "origin") -> np.ndarray:
    """Harmonise noirs (#07090F), blancs craie (#F2F5FA) et accent domaine (argent ou champagne #E6C67A)."""
    # Remap pure black floor to obsidian #07090F (0.0275, 0.0353, 0.0588)
    obs = np.array([0.0275, 0.0353, 0.0588], dtype=np.float32)
    # Gentle S-curve contrast keeping shadows deep and readable
    x = np.clip(arr_f, 0.0, 1.0)
    lum = 0.2126 * x[..., 0] + 0.7152 * x[..., 1] + 0.0722 * x[..., 2]

    if domain == "origin":
        # Cool crisp obsidian & silver (#E6ECF5)
        tint = np.array([0.94, 0.97, 1.05], dtype=np.float32)
        out = x * tint
    elif domain == "algebra":
        # Obsidian shadows + delicate desaturated champagne gold (#E6C67A) on warm mids/highs
        warm_mask = np.clip((x[..., 0] - x[..., 2]) * 2.2, 0.0, 1.0)[..., None]
        champagne = np.array([0.902, 0.776, 0.478], dtype=np.float32)
        silver = np.array([0.88, 0.91, 0.97], dtype=np.float32)
        # Keep saturation refined (never neon lemon yellow!)
        target_col = silver * (1.0 - warm_mask) + champagne * warm_mask
        out = x * 0.72 + (lum[..., None] * target_col) * 0.28
    else:
        out = x

    # Floor blacks cleanly into #07090F
    out = obs + out * (1.0 - obs)
    return np.clip(out, 0.0, 1.0)


def process_hero_frame(path: str, lock_feet_ground: bool) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    arr = np.array(im, dtype=np.float32) / 255.0
    rgb = arr[..., :3]
    alpha = arr[..., 3]

    # 1. Strict alpha cleanup & edge fringe decontamination
    alpha = np.where(alpha < 0.03, 0.0, alpha)
    alpha = np.clip((alpha - 0.03) / 0.97, 0.0, 1.0)

    # 2. Separate pure white ink crescents & hollow diamond head from dark liquid-ink body+tendrils
    lum = 0.2126 * rgb[..., 0] + 0.7152 * rgb[..., 1] + 0.0722 * rgb[..., 2]
    is_solid_ink = (alpha > 0.48) & (lum < 0.76)
    # Thin crisp hand-inked chalk outline (~1.45 px) around liquid-ink silhouette & tendrils
    dist_out = distance_transform_edt(~is_solid_ink)
    outline_a = np.clip((1.55 - dist_out) / 0.95, 0.0, 1.0) * (1.0 - np.clip((lum - 0.65) * 3.0, 0.0, 1.0))
    outline_a = np.where(dist_out <= 0.0, 0.0, outline_a)

    # Enrich wet-ink body contrast (glossy pitch-black core with cool silver specular highlights)
    body_rgb = rgb.copy()
    dark_region = is_solid_ink & (lum < 0.24)
    body_rgb[dark_region] = body_rgb[dark_region] * 0.50 + np.array([0.018, 0.023, 0.040], dtype=np.float32) * 0.50

    # Composite crisp pure chalk (#F2F5FA) outline cleanly around the liquid-ink silhouette
    chalk = np.array([0.949, 0.961, 0.980], dtype=np.float32)
    out_rgb = body_rgb.copy()
    out_a = alpha.copy()

    # Keep pure white ink crescents & hollow diamond crisp chalk white (zero gold tint on 2B pure!)
    bright_white = (alpha > 0.35) & (lum >= 0.76)
    out_rgb[bright_white] = out_rgb[bright_white] * 0.35 + chalk * 0.65

    apply_out = outline_a * (1.0 - np.clip(alpha * 1.4, 0.0, 1.0))
    blend_edge = outline_a * np.clip(alpha, 0.0, 1.0) * (1.0 - np.clip((lum - 0.42) * 2.5, 0.0, 1.0)) * 0.72

    out_rgb = out_rgb * (1.0 - blend_edge[..., None]) + chalk * blend_edge[..., None]
    out_rgb = np.where(apply_out[..., None] > 0.02, chalk, out_rgb)
    out_a = np.maximum(out_a, outline_a * 0.92)

    out_rgba = np.concatenate([np.clip(out_rgb, 0.0, 1.0), np.clip(out_a, 0.0, 1.0)[..., None]], axis=-1)
    frame_im = Image.fromarray((out_rgba * 255.0).astype(np.uint8), "RGBA")

    # 3. Verify & strictly lock grounded feet pivot to exact y = 224 (0 px vertical jitter!)
    if lock_feet_ground:
        a_np = np.array(frame_im)[..., 3]
        # Exclude wide low slash glow from foot bottom detection: inspect center foot column x=76..180
        foot_band = a_np[:, 76:180] > 80
        ys = np.where(foot_band.any(axis=1))[0]
        if len(ys) > 0:
            cur_bottom_y = int(ys[-1])
            dy = 224 - cur_bottom_y
            if abs(dy) <= 18 and dy != 0:
                shifted = Image.new("RGBA", frame_im.size, (0, 0, 0, 0))
                shifted.paste(frame_im, (0, dy))
                frame_im = shifted

    return frame_im


def process_all_hero_sheets():
    print("[1/3] Post-processing 59 Pure 2B Hero Cycles frames -> spritesheets...")
    anims = MANIFEST["templates"]["hero_spritesheet"]["animations"]
    grounded_anims = {"idle", "run", "attack_1", "attack_2", "attack_3", "parry", "hurt"}
    sample_frames = {}

    for anim_name, cfg in anims.items():
        n = int(cfg["frames"])
        strip = Image.new("RGBA", (256 * n, 256), (0, 0, 0, 0))
        lock_g = anim_name in grounded_anims
        for fi in range(n):
            raw_p = os.path.join(RAW_HERO, f"{anim_name}_{fi:02d}.png")
            if not os.path.exists(raw_p):
                raw_p = os.path.join(RAW_HERO, f"hero_{anim_name}_{fi:02d}.png")
            assert os.path.exists(raw_p), f"Missing raw Cycles hero frame: {raw_p}"
            proc = process_hero_frame(raw_p, lock_feet_ground=lock_g)
            strip.paste(proc, (fi * 256, 0))
            if fi == min(2, n - 1) or (anim_name == "idle" and fi == 0):
                sample_frames[anim_name] = proc
        strip_path = os.path.join(OUT_HERO, f"hero_{anim_name}_strip.png")
        strip.save(strip_path)
        print(f"  [SHEET 2B] hero_{anim_name}_strip.png ({256*n}x256, {n} frames)")
    # Nettoie les frames brutes temporaires pour garder le projet Godot propre
    if os.path.isdir(RAW_HERO):
        shutil.rmtree(RAW_HERO)
    return sample_frames


def load_validated_arch_and_bgs():
    print("[2/3] Loading already-validated 2.5D Arches & 1B LUT Backdrops (READ-ONLY, untouched)...")
    arch_imgs = {}
    for p in sorted(glob.glob(os.path.join(ARCH_DIR, "*.png"))):
        arch_imgs[os.path.basename(p)] = Image.open(p).convert("RGBA")
    bgs = {
        "origin": Image.open(os.path.join(BG_DIR, "bg_origin_cathedral.png")).convert("RGB"),
        "algebra": Image.open(os.path.join(BG_DIR, "bg_algebra_far.png")).convert("RGB"),
        "title": Image.open(os.path.join(BG_DIR, "bg_title_monument.png")).convert("RGB"),
    }
    return arch_imgs, bgs


def build_audit_sheet(sample_frames: dict, arch_imgs: dict, bgs: dict):
    print("[3/3] Generating updated audit sheets tools/audit_sheet_v1_2.png & .jpg...")
    W, H = 1920, 1180
    sheet = Image.new("RGBA", (W, H), (7, 9, 15, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((28, 18), "PROJET X V1.2 - AUDIT SHEET (HERO 2B PUR: ENCRE LIQUIDE | LOSANGE CREUX | MAINS NUES | PIVOT (128,224) | ARCHES 2.5D & FONDS 1B LUT VALIDES)", fill=(230, 198, 122, 255))

    # Row 1 & 2: All 12 Pure 2B Hero Animations (6 per row) with gold pivot crosshair at exact (128, 224)
    anim_order = ["idle", "run", "jump_rise", "fall", "wall_slide", "dash", "attack_1", "attack_2", "attack_3", "pogo_down", "parry", "hurt"]
    for idx, aname in enumerate(anim_order):
        col = idx % 6
        row = idx // 6
        cx = 28 + col * 312
        cy = 56 + row * 280
        draw.rectangle([cx, cy, cx + 256, cy + 256], outline=(40, 48, 66, 255), width=1)
        draw.line([(cx + 128, cy + 214), (cx + 128, cy + 234)], fill=(230, 198, 122, 160), width=1)
        draw.line([(cx + 96, cy + 224), (cx + 160, cy + 224)], fill=(230, 198, 122, 160), width=1)
        if aname in sample_frames:
            sheet.alpha_composite(sample_frames[aname], (cx, cy))
        draw.text((cx + 6, cy + 238), f"2B | {aname}", fill=(242, 245, 250, 255))

    # Row 3 left: Validated 2.5D Architecture Kit
    ax = 28
    ay = 640
    draw.text((ax, ay - 20), "2.5D ARCHITECTURE KIT (BLENDER CYCLES - VALIDATED)", fill=(230, 198, 122, 255))
    for name, im in arch_imgs.items():
        thumb = im.copy()
        thumb.thumbnail((170, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(thumb, (ax, ay))
        draw.text((ax, ay + 236), name.replace(".png", ""), fill=(210, 220, 235, 255))
        ax += 190

    # Row 4: Validated Master 1B Backdrops (LUT 1C)
    bx = 28
    by = 918
    draw.text((bx, by - 20), "MASTER 1B BACKDROPS (PROJET X 1C LUT - VALIDATED)", fill=(230, 198, 122, 255))
    for k in ["origin", "algebra", "title"]:
        t = bgs[k].copy().convert("RGBA")
        t.thumbnail((460, 230), Image.Resampling.LANCZOS)
        sheet.alpha_composite(t, (bx, by))
        draw.rectangle([bx, by, bx + t.width, by + t.height], outline=(230, 198, 122, 140), width=1)
        draw.text((bx + 8, by + 6), f"bg_{k} (LUT 1C)", fill=(242, 245, 250, 255))
        bx += 490

    sheet.save(AUDIT_OUT_PNG)
    sheet.convert("RGB").save(AUDIT_OUT_JPG, quality=94)
    print(f"=== AUDIT SHEETS SAVED: {AUDIT_OUT_PNG} & {AUDIT_OUT_JPG} ({W}x{H}) ===")


if __name__ == "__main__":
    sf = process_all_hero_sheets()
    ai, bgs = load_validated_arch_and_bgs()
    build_audit_sheet(sf, ai, bgs)
```


## `godot-projet-x/tools/postprocess_audio.py`

```python
"""
Projet X V1.2 — Pipeline Audio CC0 (Section 2.1 & 2.5C).
Traite exclusivement de vrais samples audio CC0 (Kenney, artisticdude, Rubberduck, OpenGameArt) :
  - Trim d'attaque < 5 ms avant le pic initial (latence zéro)
  - Filtre passe-haut 40 Hz + passe-bas doux 6.5 kHz
  - Normalisation -3.0 dBFS pic pour les SFX, -18 LUFS pour les ambiances
  - Crossfade 0.5s sans clic sur les boucles d'ambiance (origin_pad.ogg, algebra_pad.ogg)
  - Génération de res://assets/audio/LICENSES.md
"""

import os
import subprocess
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RAW_ROOT = "/tmp/px_cc0_audio"
OUT_ROOT = "/home/aurel/GAME/godot-projet-x/assets/audio"
SFX_DIR = os.path.join(OUT_ROOT, "sfx")
AMB_DIR = os.path.join(OUT_ROOT, "ambience")
os.makedirs(SFX_DIR, exist_ok=True)
os.makedirs(AMB_DIR, exist_ok=True)

SR = 44100


def load_audio_mono(rel_path: str, rate_mult: float = 1.0) -> np.ndarray:
    full = os.path.join(RAW_ROOT, rel_path)
    assert os.path.exists(full), f"Missing CC0 source: {full}"
    tmp_wav = "/tmp/_px_dec.wav"
    cmd = ["ffmpeg", "-y", "-v", "error", "-i", full, "-ac", "1", "-ar", str(SR), tmp_wav]
    subprocess.run(cmd, check=True)
    _, data = wavfile.read(tmp_wav)
    if data.dtype == np.int16:
        arr = data.astype(np.float32) / 32768.0
    elif data.dtype == np.int32:
        arr = data.astype(np.float32) / 2147483648.0
    else:
        arr = data.astype(np.float32)
    if abs(rate_mult - 1.0) > 0.005:
        n_out = max(64, int(len(arr) / rate_mult))
        idx = np.linspace(0, len(arr) - 1, n_out)
        arr = np.interp(idx, np.arange(len(arr)), arr).astype(np.float32)
    return arr


def load_audio_stereo(rel_path: str, start_sec: float = 0.0, dur_sec: float = 24.5) -> np.ndarray:
    full = os.path.join(RAW_ROOT, rel_path)
    assert os.path.exists(full), f"Missing CC0 ambience source: {full}"
    tmp_wav = "/tmp/_px_amb_dec.wav"
    cmd = [
        "ffmpeg", "-y", "-v", "error",
        "-ss", str(start_sec), "-t", str(dur_sec),
        "-i", full, "-ac", "2", "-ar", str(SR), tmp_wav,
    ]
    subprocess.run(cmd, check=True)
    _, data = wavfile.read(tmp_wav)
    arr = data.astype(np.float32) / 32768.0
    if arr.ndim == 1:
        arr = np.stack([arr, arr], axis=1)
    return arr


def trim_attack(arr: np.ndarray, pre_ms: float = 2.5, thresh_ratio: float = 0.03) -> np.ndarray:
    peak = float(np.max(np.abs(arr))) if len(arr) else 0.0
    if peak < 1e-6:
        return arr
    above = np.where(np.abs(arr) >= peak * thresh_ratio)[0]
    if len(above) == 0:
        return arr
    first = int(above[0])
    pre = int(SR * pre_ms / 1000.0)
    start = max(0, first - pre)
    # Trim silent tail too (< 0.2% peak)
    above_tail = np.where(np.abs(arr) >= peak * 0.003)[0]
    end = min(len(arr), int(above_tail[-1]) + int(SR * 0.03)) if len(above_tail) else len(arr)
    out = arr[start:end].copy()
    # Micro 1.5ms fade-in/out to prevent clicks
    fi = min(int(SR * 0.0015), len(out) // 4)
    fo = min(int(SR * 0.015), len(out) // 3)
    if fi > 1:
        out[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
    if fo > 1:
        out[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
    return out


def eq_band(arr: np.ndarray, hp_hz: float = 40.0, lp_hz: float = 6500.0) -> np.ndarray:
    sos_hp = butter(2, hp_hz / (SR * 0.5), btype="highpass", output="sos")
    sos_lp = butter(2, min(lp_hz, SR * 0.45) / (SR * 0.5), btype="lowpass", output="sos")
    if arr.ndim == 1:
        return sosfilt(sos_lp, sosfilt(sos_hp, arr)).astype(np.float32)
    out = np.zeros_like(arr)
    for ch in range(arr.shape[1]):
        out[:, ch] = sosfilt(sos_lp, sosfilt(sos_hp, arr[:, ch]))
    return out.astype(np.float32)


def mix_layers(layers: list, max_dur: float = 1.6) -> np.ndarray:
    """Each item: (arr, gain, delay_sec)."""
    max_len = min(int(SR * max_dur), max(int(d * SR) + len(a) for a, _, d in layers))
    buf = np.zeros(max_len, dtype=np.float32)
    for a, g, d in layers:
        st = int(d * SR)
        if st >= max_len:
            continue
        seg = a[: max_len - st]
        buf[st : st + len(seg)] += seg * float(g)
    return buf


def save_ogg(arr: np.ndarray, out_path: str, peak_dbfs: float = -3.0, quality: str = "6") -> None:
    peak = float(np.max(np.abs(arr))) if arr.size else 0.0
    if peak > 1e-6:
        target = 10.0 ** (peak_dbfs / 20.0)
        arr = arr * (target / peak)
    arr = np.clip(arr, -0.99, 0.99)
    pcm = (arr * 32767.0).astype(np.int16)
    tmp = "/tmp/_px_out.wav"
    wavfile.write(tmp, SR, pcm)
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", quality, out_path],
        check=True,
    )


def save_ambience_loop(rel_src: str, out_path: str, start_sec: float, loop_dur: float = 22.0, lp_hz: float = 5800.0) -> None:
    xfade = 0.55
    raw = load_audio_stereo(rel_src, start_sec=start_sec, dur_sec=loop_dur + xfade)
    raw = eq_band(raw, hp_hz=45.0, lp_hz=lp_hz)
    n_xf = int(SR * xfade)
    n_loop = len(raw) - n_xf
    body = raw[:n_loop].copy()
    tail = raw[n_loop : n_loop + n_xf]
    # Seamless equal-power crossfade tail into start of loop (zero click!)
    t = np.linspace(0.0, 1.0, n_xf, dtype=np.float32)[:, None]
    fade_in = np.sin(t * np.pi * 0.5)
    fade_out = np.cos(t * np.pi * 0.5)
    body[:n_xf] = body[:n_xf] * fade_in + tail * fade_out

    # Normalize to -18 LUFS using ffmpeg loudnorm pass
    tmp_in = "/tmp/_px_amb_loop.wav"
    pcm = (np.clip(body, -0.99, 0.99) * 32767.0).astype(np.int16)
    wavfile.write(tmp_in, SR, pcm)
    subprocess.run(
        [
            "ffmpeg", "-y", "-v", "error", "-i", tmp_in,
            "-af", "loudnorm=I=-18:TP=-2.0:LRA=9",
            "-c:a", "libvorbis", "-q:a", "6", out_path,
        ],
        check=True,
    )


def build_sfx(name: str, layers_spec: list, max_dur: float = 1.4, lp_hz: float = 6400.0) -> None:
    layers = []
    for rel, rate, gain, delay in layers_spec:
        a = trim_attack(load_audio_mono(rel, rate_mult=rate), pre_ms=2.0)
        layers.append((a, gain, delay))
    mixed = mix_layers(layers, max_dur=max_dur)
    mixed = trim_attack(eq_band(mixed, hp_hz=42.0, lp_hz=lp_hz), pre_ms=2.5)
    out = os.path.join(SFX_DIR, name)
    save_ogg(mixed, out, peak_dbfs=-3.0)
    print(f"  [SFX] {name:24s} ({len(mixed)/SR*1000.0:6.1f} ms)")


print("=== POST-PROCESSING REAL CC0 AUDIO ASSETS (PROJET X V1.2) ===")

# Combat Hero SFX (zero cartoon boing!)
build_sfx("slash_1.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing.wav", 1.12, 0.95, 0.0),
    ("kenney_rpg/OGG/knifeSlice.ogg", 1.05, 0.45, 0.0),
], max_dur=0.28, lp_hz=6200.0)

build_sfx("slash_2.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing2.wav", 1.15, 0.95, 0.0),
    ("kenney_rpg/OGG/knifeSlice2.ogg", 1.08, 0.48, 0.0),
], max_dur=0.28, lp_hz=6400.0)

build_sfx("slash_3.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/swing3.wav", 0.88, 1.0, 0.0),
    ("oga_rpg_pack/RPG Sound Pack/inventory/cloth-heavy.wav", 0.92, 0.55, 0.01),
    ("kenney_rpg/OGG/chop.ogg", 0.90, 0.40, 0.02),
], max_dur=0.38, lp_hz=5800.0)

build_sfx("hit_light.ogg", [
    ("oga_100_cc0/hit_01.ogg", 1.05, 0.95, 0.0),
    ("oga_100_cc0/wooden_02.ogg", 0.96, 0.55, 0.0),
], max_dur=0.24, lp_hz=5600.0)

build_sfx("hit_heavy.ogg", [
    ("oga_100_cc0/hit_03.ogg", 0.85, 0.95, 0.0),
    ("oga_100_cc0/slam_02.ogg", 0.80, 0.72, 0.0),
], max_dur=0.34, lp_hz=5200.0)

build_sfx("pogo.ogg", [
    ("oga_100_cc0/metal_05.ogg", 1.18, 0.85, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.15, 0.42, 0.0),
], max_dur=0.30, lp_hz=6400.0)

build_sfx("dash.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/inventory/cloth-heavy.wav", 1.32, 0.95, 0.0),
    ("kenney_rpg/OGG/cloth3.ogg", 1.15, 0.65, 0.0),
], max_dur=0.24, lp_hz=4800.0)

build_sfx("parry_clang.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/inventory/metal-ringing.wav", 1.04, 1.0, 0.0),
    ("oga_100_cc0/bell_01.ogg", 1.08, 0.65, 0.01),
    ("oga_rpg_pack/RPG Sound Pack/battle/sword-unsheathe2.wav", 1.10, 0.45, 0.0),
], max_dur=0.75, lp_hz=6400.0)

build_sfx("impulse_cast.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/spell.wav", 0.84, 0.85, 0.0),
    ("kenney_rpg/OGG/metalClick.ogg", 0.88, 0.55, 0.0),
    ("oga_100_cc0/slam_01.ogg", 0.95, 0.45, 0.0),
], max_dur=0.42, lp_hz=5600.0)

build_sfx("wall_slam.ogg", [
    ("oga_100_cc0/slam_05.ogg", 0.78, 1.0, 0.0),
    ("oga_100_cc0/explosion.ogg", 0.88, 0.55, 0.01),
], max_dur=0.55, lp_hz=4600.0)

build_sfx("annihilation_zero.ogg", [
    ("oga_100_cc0/slam_03.ogg", 0.75, 0.88, 0.0),
    ("oga_100_cc0/gong_01.ogg", 0.98, 0.95, 0.04),
], max_dur=1.15, lp_hz=5800.0)

build_sfx("construct_eq.ogg", [
    ("kenney_rpg/OGG/metalLatch.ogg", 0.95, 0.95, 0.0),
    ("kenney_ui/switch14.wav", 0.88, 0.60, 0.02),
    ("oga_100_cc0/bell_02.ogg", 0.82, 0.55, 0.03),
], max_dur=0.58, lp_hz=5800.0)

# Boss SFX (monumental cathedral weight)
build_sfx("boss_entry.ogg", [
    ("oga_100_cc0/gong_02.ogg", 0.82, 1.0, 0.0),
    ("oga_100_cc0/slam_06.ogg", 0.72, 0.75, 0.0),
], max_dur=1.45, lp_hz=5200.0)

build_sfx("boss_slam.ogg", [
    ("oga_100_cc0/slam_07.ogg", 0.70, 1.0, 0.0),
    ("kenney_rpg/OGG/doorClose_4.ogg", 0.76, 0.65, 0.01),
], max_dur=0.65, lp_hz=4400.0)

build_sfx("boss_sweep.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/sword-unsheathe5.wav", 0.92, 0.95, 0.0),
    ("oga_rpg_pack/RPG Sound Pack/battle/swing3.wav", 0.85, 0.75, 0.02),
], max_dur=0.52, lp_hz=6000.0)

build_sfx("boss_transpose.ogg", [
    ("oga_rpg_pack/RPG Sound Pack/battle/magic1.wav", 0.90, 0.85, 0.0),
    ("oga_100_cc0/bell_02.ogg", 1.04, 0.70, 0.02),
], max_dur=0.72, lp_hz=6000.0)

build_sfx("boss_collapse.ogg", [
    ("oga_100_cc0/door_close_03.ogg", 0.72, 1.0, 0.0),
    ("oga_100_cc0/slam_04.ogg", 0.76, 0.85, 0.03),
    ("oga_100_cc0/metal_09.ogg", 0.80, 0.55, 0.05),
], max_dur=0.85, lp_hz=4800.0)

# Victory chord (real acoustic orchestral/piano cadence from CC0 Emerald Tower + soft bell)
vic_clip = load_audio_mono("emerald_tower.ogg", rate_mult=1.0)[int(SR * 0.4) : int(SR * 2.8)]
bell_v = trim_attack(load_audio_mono("oga_100_cc0/bell_01.ogg", rate_mult=0.92), pre_ms=2.0)
vic_mix = mix_layers([(vic_clip, 0.88, 0.0), (bell_v, 0.42, 0.0)], max_dur=2.2)
# Smooth cathedral swell & release
fi = int(SR * 0.08)
fo = int(SR * 0.65)
vic_mix[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)
vic_mix[-fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)
save_ogg(eq_band(vic_mix, hp_hz=45.0, lp_hz=5800.0), os.path.join(SFX_DIR, "victory_chord.ogg"), peak_dbfs=-3.0)
print(f"  [SFX] {'victory_chord.ogg':24s} ({len(vic_mix)/SR*1000.0:6.1f} ms)")

# World Mechanisms & Sanctuary SFX
build_sfx("mechanism_shift.ogg", [
    ("kenney_rpg/OGG/metalLatch.ogg", 0.86, 0.85, 0.0),
    ("kenney_rpg/OGG/doorOpen_1.ogg", 0.90, 0.65, 0.02),
], max_dur=0.45, lp_hz=5400.0)

build_sfx("sanctuary_heal.ogg", [
    ("oga_100_cc0/bell_01.ogg", 1.02, 0.82, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.0, 0.52, 0.08),
], max_dur=1.1, lp_hz=6000.0)

build_sfx("secret_shard.ogg", [
    ("oga_100_cc0/bell_02.ogg", 1.10, 0.85, 0.0),
    ("oga_100_cc0/bell_03.ogg", 1.25, 0.68, 0.09),
], max_dur=1.1, lp_hz=6400.0)

# Seamless Loop Ambiences (-18 LUFS, 0.55s equal-power crossfade)
save_ambience_loop("emerald_tower.ogg", os.path.join(AMB_DIR, "origin_pad.ogg"), start_sec=2.0, loop_dur=24.0, lp_hz=5600.0)
print("  [AMB] origin_pad.ogg           (24.0 s seamless loop, -18 LUFS)")
save_ambience_loop("mysterious_ambience.mp3", os.path.join(AMB_DIR, "algebra_pad.ogg"), start_sec=1.0, loop_dur=20.0, lp_hz=5400.0)
print("  [AMB] algebra_pad.ogg          (20.0 s seamless loop, -18 LUFS)")

# Write LICENSES.md
licenses_md = """# Licences & Traçabilité Audio — Projet X (100 % CC0 / Domaine Public)

Tous les bruitages (`sfx/*.ogg`) et ambiances musicales (`ambience/*.ogg`) de `res://assets/audio/` proviennent exclusivement de packs audio libres sous licence **CC0 1.0 Universal (Public Domain)**, post-traités en local via `tools/postprocess_audio.py` (trim d'attaque < 5 ms, EQ 40 Hz–6.5 kHz, normalisation -3 dBFS SFX / -18 LUFS ambiances, crossfade 0.55 s).

## Sources CC0 utilisées

| Pack / Piste | Auteur | Licence | URL Source |
| :--- | :--- | :--- | :--- |
| **50 RPG Sound Effects (RPG Audio)** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/50-rpg-sound-effects |
| **51 UI Sound Effects** | Kenney (`kenney.nl`) | CC0 1.0 Universal | https://opengameart.org/content/51-ui-sound-effects-buttons-switches-and-clicks |
| **RPG Sound Pack** | artisticdude | CC0 1.0 Universal | https://opengameart.org/content/rpg-sound-pack |
| **100 CC0 SFX** | Rubberduck | CC0 1.0 Universal | https://opengameart.org/content/100-cc0-sfx |
| **Emerald Tower** | OpenGameArt Community | CC0 1.0 Universal | https://opengameart.org/content/emerald-tower |
| **Mysterious Ambience (song21)** | cynicmusic / OpenGameArt | CC0 1.0 Universal | https://opengameart.org/content/mysterious-ambience-song21 |

## Mapping des fichiers générés

- `sfx/slash_1.ogg`, `slash_2.ogg`, `slash_3.ogg` : RPG Sound Pack (`swing`, `swing2`, `swing3`, `cloth-heavy`) + Kenney RPG (`knifeSlice`, `knifeSlice2`, `chop`)
- `sfx/hit_light.ogg`, `hit_heavy.ogg` : 100 CC0 SFX (`hit_01`, `hit_03`, `wooden_02`, `slam_02`)
- `sfx/pogo.ogg` : 100 CC0 SFX (`metal_05`, `bell_03`)
- `sfx/dash.ogg` : RPG Sound Pack (`cloth-heavy`) + Kenney RPG (`cloth3`)
- `sfx/parry_clang.ogg` : RPG Sound Pack (`metal-ringing`, `sword-unsheathe2`) + 100 CC0 SFX (`bell_01`)
- `sfx/impulse_cast.ogg` : RPG Sound Pack (`spell`) + Kenney RPG (`metalClick`) + 100 CC0 SFX (`slam_01`)
- `sfx/wall_slam.ogg` : 100 CC0 SFX (`slam_05`, `explosion`)
- `sfx/annihilation_zero.ogg` : 100 CC0 SFX (`slam_03`, `gong_01`)
- `sfx/construct_eq.ogg` : Kenney RPG (`metalLatch`) + Kenney UI (`switch14`) + 100 CC0 SFX (`bell_02`)
- `sfx/boss_entry.ogg`, `boss_slam.ogg`, `boss_sweep.ogg`, `boss_transpose.ogg`, `boss_collapse.ogg` : 100 CC0 SFX (`gong_02`, `slam_04/06/07`, `door_close_03`, `metal_09`) + Kenney RPG (`doorClose_4`) + RPG Sound Pack (`sword-unsheathe5`, `swing3`, `magic1`)
- `sfx/victory_chord.ogg` : Emerald Tower (cadence acoustique) + 100 CC0 SFX (`bell_01`)
- `sfx/mechanism_shift.ogg`, `sanctuary_heal.ogg`, `secret_shard.ogg` : Kenney RPG (`metalLatch`, `doorOpen_1`) + 100 CC0 SFX (`bell_01`, `bell_02`, `bell_03`)
- `ambience/origin_pad.ogg` : Emerald Tower (boucle 24 s crossfade 0.55 s, -18 LUFS)
- `ambience/algebra_pad.ogg` : Mysterious Ambience song21 (boucle 20 s crossfade 0.55 s, -18 LUFS)
"""
with open(os.path.join(OUT_ROOT, "LICENSES.md"), "w", encoding="utf-8") as f:
    f.write(licenses_md)
print("=== ALL 23 REAL CC0 AUDIO ASSETS + LICENSES.md READY ===")
```
