# AGENTS.md — Projet X : L'Atlas de l'Astrolabe (Branche `fullgame-rc1`)

## Objectif
Branche de production complète du jeu jouable de bout en bout (**`res://game/MainGame.tscn`**) bâtie sur le socle figé `Labo_Slice02` (`res://labo/Labo_Slice02.tscn`, qui reste intact comme témoin) dans un **Vide Mathématique pur `#030408` esprit *Animation vs. Math***.

## Règles Strictes (non négociables)
1. **Vide Mathématique pur & zéro décor temple/boîte :**
   - Fond `#030408` uniquement. Interdiction absolue de murs opaques, boîtes rectangulaires fermées, piliers, corniches, câbles, textures PNG de pierre/brume ou barres de vie UI flottantes au-dessus des ennemis.
   - Ne jamais casser `res://labo/Labo_Slice02.tscn` ni `captures-labo-slice02/`.
2. **Héros `AstrolabeHeroRig` (`~88 px`, design commit `364ca84`) :**
   - Conserver intégralement la Mocap 2D CMU, la dynamique du 2nd ordre, les demi-membres géométriques nets à tirets variés, les ombres cinétiques `#3B4F6E`, la boussole diégétique sur la tête et le pivot sans `scale.y` négatif (courbes Frenet `(T, N)`, anneaux polaires `(r, θ)`, inversion `j → −j`).
3. **Zéro Lag / Performance :**
   - Renderer `gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720` (`canvas_items`).
   - Batching zéro-allocation (`Slice02VectorBatch` AA + `ImmediateMesh` `PRIMITIVE_LINES`, jamais `draw_multiline_colors` sur des centaines de segments dans `gl_compatibility`), culling par frustum et caches statiques par plan `k`.
   - Audio 100 % pré-rendu `.ogg` 48 kHz hors-ligne (`res://game/tools/generate_fullgame_audio.py`, `0 %` CPU synthèse en jeu).
   - **Zéro `Engine.time_scale` global** : hitstop, ralenti tactique (`0.18×` / `0.22×`), ralenti debug `F4` (`0.25×`) et pause utilisent strictement une horloge locale.
4. **Tests techniques uniquement (zéro bot de fun) :**
   - Audits automatisés (`--audit-all` / `run_fullgame_audit.gd`) + benchmarks réels non-headless `DISPLAY=:0` (15 s) : `>= 350 FPS` exploration / `>= 280 FPS` boss sans VSync (rendu brut `< 1 ms/frame`), `P99 <= 8.0–9.5 ms`, `0` erreur/warning, `0` fuite `ObjectDB`.
5. **Pause humaine obligatoire :**
   - Livrer sur GitHub (`fullgame-rc1`, zéro synchro Drive, zéro accumulation média), donner la commande de lancement et attendre le verdict humain.

## Stack & Commandes
- **Moteur :** Godot `4.7.2-stable` (`/home/aurel/.local/bin/godot`)
- **Scène principale (`fullgame-rc1`) :** `res://game/MainGame.tscn`
- **Scène témoin :** `res://labo/Labo_Slice02.tscn`
- **Lancement :** `/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn`
- **Audit CLI :** `/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd`
