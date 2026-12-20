# AGENTS.md — Projet X v2.0 : L'Atlas Vivant (`v2.0.0` — Branche `v2-atlas-expanded`)

## Objectif
Version `v2.0.0` complète jouable de bout en bout (**`res://game/MainGame.tscn`**) bâtie sur le socle figé `Labo_Slice02` (`res://labo/Labo_Slice02.tscn`, conservé intact comme témoin) dans un **Vide Mathématique pur `#030408` esprit *Animation vs. Math***.

## Règles Strictes (non négociables)
1. **Vide Mathématique pur & zéro décor temple/boîte :**
   - Fond `#030408` uniquement, avec `MathEcosystem` (48 créatures géométriques passives, 36 courants, 36 poussières d'étoiles), 7 landmarks monumentaux animés en parallaxe `0.14×` (`10–25 %`) et halos additifs batchés (`<= 6` quads). Zéro mur opaque, zéro boîte fermée, zéro pilier/corniche/câble, zéro texture PNG de pierre/brume, zéro barre de vie UI flottante.
   - Ne jamais casser `res://labo/Labo_Slice02.tscn` ni `captures-labo-slice02/`.
2. **Héros `AstrolabeHeroRig` (`~88 px`, design commit `364ca84` enrichi additivement) :**
   - Conserver intégralement la Mocap 2D CMU (13 clips), la dynamique du 2nd ordre, les demi-membres géométriques nets à tirets variés (zéro courbe « nouille »), les ombres cinétiques `#3B4F6E`, la boussole diégétique sur la tête, le fantôme Astrolabe zéro-alloc du Vecteur `v` et le pivot torse sans `scale.y` négatif (surf Frenet `+28 %`, orbite polaire magnétique `(r, θ)`, marche/saut au plafond `j → −j`, combo 3 coups + lance dorée `64 px`, esquive profilée, Pogo `v`, soin canalisé `0.45 s` interruptible, suivi du regard).
3. **Monde Ouvert 7 Domaines & Progression Metroidvania `v2.0` :**
   - Atlas continu `~12 200 × 4 200 px` (`MathField` 7 composantes `[0.06, 1.00]` : Origine, Algèbre, Analyse, Polaire, 3D/4D, Suites & Fractales SW, Topologie & Chaos NE).
   - Départ nu à l'Origine `(0, 0)` avec uniquement `[ − ]` à droite ; **5 Autels d'Éveil** (`PowerAltarNode`) ou *Mode Libre* optionnel en Pause ; **10 Balises-Sanctuaires** (`AnchorBeacon` : soin, sauvegarde, respawn, voyage rapide Carnet `Tab`) ; **6 Puzzles Actifs & Barrières d'Axiome** (`AxiomGate`, incluant double miroir Est, marches Fibonacci SW, portails Möbius & segments stochastiques NE, garde tranches 4D Sud `<= 880 px`) ; **12 Fragments de Théorème** (`TheoremShard`, paliers `3/6/9/12`) ; **30 anomalies** (7 archétypes) + **6 Boss de Domaines** + **L'Hyper-Souverain** (`X = 0`).
4. **Zéro Lag / Performance :**
   - Renderer `gl_compatibility`, `viewport/hdr_2d = false`, `physics_interpolation = true`, `1280×720` (`canvas_items`).
   - Batching zéro-allocation (`Slice02VectorBatch` AA + `ImmediateMesh` `PRIMITIVE_LINES`, jamais `draw_multiline_colors` sur des centaines de segments dans `gl_compatibility`), culling strict par frustum, budget max 1 `PlaneK` par tick sur déplacement caméra, échelonnement ambiant 8 phases (`15 / 7.5 Hz`), acteurs centralisés `30 Hz` / marqueurs `15 Hz`.
   - Audio 100 % pré-rendu `.ogg` 48 kHz hors-ligne (`50` fichiers générés via `res://game/tools/generate_fullgame_audio.py`, réverbe stéréo Schroeder/Freeverb, 7 nappes harmoniques `< 780 Hz` sans percussion en exploration à `-14.0 dB` RMS, cordes/taiko graves en Boss, spatialisation ennemis `<= 240 px` 0 dB → muet `> 760 px` + anti-mitraillette `140 ms`, `0 %` CPU synthèse en jeu).
   - **Zéro `Engine.time_scale` global** : hitstop, ralenti tactique (`0.18×` / `0.22×`), ralenti debug `F4` (`0.25×`) et pause utilisent strictement une horloge locale.
5. **Tests techniques uniquement (zéro bot de fun) :**
   - Audits automatisés (`--audit-all` / `run_fullgame_audit.gd`) + benchmarks réels non-headless `DISPLAY=:0` (15 s) : `>= 340 FPS` exploration / `>= 290 FPS` boss sans VSync, `P99 <= 8.0 ms`, `max_spike <= 16.6 ms`, `~60.0 FPS` VSync ON (`P99 <= 19.5 ms`), `0` erreur/warning, `0` fuite `ObjectDB`.
6. **Pause humaine obligatoire :**
   - Livrer sur GitHub (`v2-atlas-expanded` + tag `v2.0.0`, zéro synchro Drive, zéro accumulation média), donner la commande de lancement et attendre le verdict humain.

## Stack & Commandes
- **Moteur :** Godot `4.7.2-stable` (`/home/aurel/.local/bin/godot`)
- **Scène principale (`v2-atlas-expanded`) :** `res://game/MainGame.tscn`
- **Scène témoin :** `res://labo/Labo_Slice02.tscn`
- **Lancement :** `/home/aurel/.local/bin/godot --path /home/aurel/GAME/godot-projet-x res://game/MainGame.tscn`
- **Audit CLI :** `/home/aurel/.local/bin/godot --headless --path /home/aurel/GAME/godot-projet-x --script res://game/tools/run_fullgame_audit.gd`

## `v2.0.0` Validé (Intel Iris Xe, `DISPLAY=:0`, batterie `powersave`)
- **Audits :** `AUDIT_V2_PASS`, `AUDIT_ANIMATIONS_PASS`, `AUDIT_ALL_PASS` (`polar_clear = 130.0 px`, `susp_clear = 200.0 px`, `0` erreur/warning/fuite, Save/Load v2 + rétrocompatibilité v1, `Labo_Slice02.tscn` intact).
- **Benchmarks 15 s :** **`377.59 FPS`** Exploration VSync OFF (`avg 2.65 ms`, `P99 7.77 ms`, `spike 12.30 ms`), **`428.28 FPS`** Boss VSync OFF (`avg 2.33 ms`, `P99 7.12 ms`, `spike 12.75 ms`), **`59.99 FPS`** VSync ON (`P99 18.66 ms`, `spike 19.40 ms`).
- **Captures & vidéo (`captures-v2/`) :** 5 PNG `1280×720` + `projet_x_v2_showcase.mp4` (`60.03 s @ 60 FPS`, AAC 48 kHz stéréo, `mean -17.7 dB`, `peak -1.5 dB`).
