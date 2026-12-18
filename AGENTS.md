# AGENTS.md — Projet X : L'Atlas de l'Astrolabe (`1.0` — Branche `fullgame-rc1`)

## Objectif
Version finie `1.0` jouable de bout en bout (**`res://game/MainGame.tscn`**) bâtie sur le socle figé `Labo_Slice02` (`res://labo/Labo_Slice02.tscn`, conservé intact comme témoin) dans un **Vide Mathématique pur `#030408` esprit *Animation vs. Math***.

## Règles Strictes (non négociables)
1. **Vide Mathématique pur & zéro décor temple/boîte :**
   - Fond `#030408` uniquement, avec signatures vectorielles parallaxes `ImmediateMesh` par domaine (`10–25 %`, zéro mur opaque, zéro boîte fermée, zéro pilier/corniche/câble, zéro texture PNG de pierre/brume, zéro barre de vie UI flottante).
   - Ne jamais casser `res://labo/Labo_Slice02.tscn` ni `captures-labo-slice02/`.
2. **Héros `AstrolabeHeroRig` (`~88 px`, design commit `364ca84`) :**
   - Conserver intégralement la Mocap 2D CMU, la dynamique du 2nd ordre, les demi-membres géométriques nets à tirets variés, les ombres cinétiques `#3B4F6E`, la boussole diégétique sur la tête, le vrai fantôme Astrolabe du Vecteur `v` et le pivot sans `scale.y` négatif (surf sur courbes Frenet `+28 %`, capture orbitale magnétique `(r, θ)`, inversion `j → −j`).
3. **Progression Metroidvania `1.0` :**
   - Départ nu à l'Origine `(0, 0)` avec uniquement `[ − ]` à droite ; les 5 pouvoirs de Repère Local s'éveillent sur les **5 Autels d'Éveil** (`PowerAltarNode`) ou via le toggle optionnel *Mode Libre* en Pause.
   - **6 Balises-Sanctuaires** (`AnchorBeacon` : soin, sauvegarde, respawn immédiat, voyage rapide cliquable dans le Carnet `Tab`) et **4 Puzzles Actifs** dissolvant leurs **4 Barrières d'Axiome** (`AxiomGate`).
4. **Zéro Lag / Performance :**
   - Renderer `gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720` (`canvas_items`).
   - Batching zéro-allocation (`Slice02VectorBatch` AA + `ImmediateMesh` `PRIMITIVE_LINES`, jamais `draw_multiline_colors` sur des centaines de segments dans `gl_compatibility`), culling par frustum et caches statiques par plan `k`.
   - Audio 100 % pré-rendu `.ogg` 48 kHz hors-ligne (`res://game/tools/generate_fullgame_audio.py`, nappes harmoniques `< 750 Hz` sans percussion en exploration, cordes/taiko graves en Boss, `0 %` CPU synthèse en jeu).
   - **Zéro `Engine.time_scale` global** : hitstop, ralenti tactique (`0.18×` / `0.22×`), ralenti debug `F4` (`0.25×`) et pause utilisent strictement une horloge locale.
5. **Tests techniques uniquement (zéro bot de fun) :**
   - Audits automatisés (`--audit-all` / `run_fullgame_audit.gd`) + benchmarks réels non-headless `DISPLAY=:0` (15 s) : `>= 320 FPS` exploration / `>= 280 FPS` boss sans VSync (rendu brut `< 1 ms/frame`), `P99 <= 8.0–9.0 ms`, `0` erreur/warning, `0` fuite `ObjectDB`.
6. **Pause humaine obligatoire :**
   - Livrer sur GitHub (`fullgame-rc1`, zéro synchro Drive, zéro accumulation média), donner la commande de lancement et attendre le verdict humain.

## Stack & Commandes
- **Moteur :** Godot `4.7.2-stable` (`/home/aurel/.local/bin/godot`)
- **Scène principale (`fullgame-rc1`) :** `res://game/MainGame.tscn`
- **Scène témoin :** `res://labo/Labo_Slice02.tscn`
- **Lancement :** `/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn`
- **Audit CLI :** `/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd`

## `v1.0.0` Gold Master
- Secteur Est dégagé (≥ 40 px d'air, audit `AUDIT_EAST_GEOMETRY`), marche/saut au plafond `j → −j` (pivot torse), SFX ennemis spatialisés (`≤ 240 px` 0 dB → muet `> 760 px`, anti-mitraillette 140 ms), HUD progressif anti-spoil, plein écran `F11`.
- Rendu : acteurs/marqueurs batchés centralement, culling par secteur, bench `441 FPS` exploration / `377 FPS` boss (VSync OFF, batterie).
