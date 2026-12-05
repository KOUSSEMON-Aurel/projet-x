# **DIRECTIVES ANTIGRAVITY V1.2 — Autonomie Totale : Pipeline Assets GPU/Blender, Audio Réel CC0, Game Feel & Playtest Adversarial (Projet X)**

Date : 4 décembre 2026  
Statut : PRIORITÉ ABSOLUE AVANT TOUT JALON 2 (Géométrie bloqué jusqu'au « Go » humain sur la vidéo et le test 5 min)  
Périmètre : Projet Godot 4.7.2 (godot-projet-x/) — Autonomie complète d'Antigravity (Aurel ne modifie PAS les scènes Godot à la main ; il juge uniquement l'audio et le ressenti final).  
Outils exploités : `godot-mcp-toolkit` (v1.1.2) \+ Godot 4.7.2 CLI (`--headless` & `--write-movie`) \+ Blender 5.3.0 headless \+ Colab GPU (NVIDIA T4 / A100 / L4) \+ Python/FFmpeg \+ Packs Audio CC0.

# **0\. Diagnostic de la Vidéo Playthrough (Pourquoi 70/70 Tests Verts \= Mauvais Ressenti)**

L'analyse image par image et audio de `projet_x_v1_jalon1_playthrough.mp4` (35s) a prouvé que le moteur et la structure tiennent, mais que 6 défauts majeurs cassent complètement le plaisir de jouer :

* **Audio synthétique « boing / pouet » :** Les boucles sinus de `math_audio_engine.gd` donnent un effet cartoon qui ruine l'atmosphère Hollow Knight × Dead Cells × Animation vs. Math en 2 secondes.  
* **Héros raide & cape « cure-dent » :** Le rig `Skeleton2D` aux membres séparés glisse sans poids avec un trait blanc horizontal planté dans le dos, et le slash n'est qu'un PNG figé qui clignote 0.16s ; en combat, `Slash`, `ParryGuard3A` et `Epure2C` s'empilent en un gribouillis illisible.  
* **Inputs mangés pendant le hitstop :** `Engine.time_scale = 0.03` coupe `_physics_process()` où sont lus les `Input.is_action_just_pressed()`, avalant les sauts, dashs et combos enchaînés.  
* **Courbes surfables cassées :** `slope_dir_x * 215.0` freine le héros de 58 % en montée (`153 px/s`) et le fait micro-décoller en descente (`floor_snap_length` par défaut à `1 px`).  
* **Salles plates contournables \+ artefacts de coins :** On traverse `Alg01_Seuil` et `Alg03_ChambreSignes` en marchant tout droit sous les mécanismes sans jamais les utiliser ; des moignons de murs gris coupés (`_paint_wall_column`) pendent dans les coins haut-gauche/haut-droite de chaque salle.  
* **Boss cassé et hors de portée :** *L'Équation Souveraine* flotte trop haut (`y = 326` pour un sol à `640`, avec `floor_y = 610` faux), mais dès qu'on spamme `E` et qu'on empile 3 Constructions `=`, elle s'effondre en boucle et meurt en 5 secondes sans faire ni Fauchage ni Phase 2\.

La cause racine : Antigravity a bien `godot-mcp-toolkit` et `playthrough_bot.gd`, mais il valide uniquement des tests structurels gentils, jamais des tests adversariaux de ressenti, d'anti-spam et de qualité audiovisuelle.

# **1\. Étape 1 (Obligatoire) — Créer les Règles Permanentes (`AGENTS.md` \+ Workflow `/playtest`)**

Avant toute modification du jeu, créer deux fichiers permanents dans le dépôt `godot-projet-x/` afin que chaque future passe respecte automatiquement ces lois :

## **1.1 Créer `godot-projet-x/AGENTS.md`**

Écrire ce fichier exact (en l'adaptant aux chemins réels du repo) :

* **Loi 1 — Zéro Audio Synthétique Sinus :** Il est strictement interdit de synthétiser des bruitages de combat ou d'impact via des boucles `sin(TAU * f * t)` / `_synth_sweep` dans `math_audio_engine.gd`. Tous les sons et musiques doivent être de vrais fichiers `.ogg` / `.wav` sous licence CC0 / libre dans `res://assets/audio/`, documentés dans `res://assets/audio/LICENSES.md`, mixés sur un vrai `AudioBusLayout` Godot (bus `SFX`, `Ambience`, `Reverb`).  
* **Loi 2 — Zéro Pantin Raide & Zéro `_draw()` :** Interdiction absolue de dessiner le héros, les ennemis, les boss ou les décors via `_draw()` / `draw_line()` / `draw_rect()`. Le héros utilise de vraies spritesheets HD animées frame-by-frame (méthode Dead Cells : modélisation \+ animation 3D \+ cloth/cape dans Blender Cycles GPU sur Colab ou local, rendu orthographique 2D propre, 8 à 12 frames par action).  
* **Loi 3 — Invariants Non Négociables de Game Feel :**  
  * Aucun input (`jump`, `dash`, `attack`, `parry`, `impulse`, `construct`) ne peut être perdu pendant un hitstop : capture obligatoire dans `_unhandled_input()` avec tampon temps réel wall-clock (`0.12s`).  
  * Sur les courbes surfables : `floor_snap_length >= 16.0` hors saut ; vitesse en montée \>= 100 % de `move_speed` (zéro freinage) ; boost fluide en descente conservé dans les sauts.  
  * Maximum 1 seule Construction `=` active à la fois dans toute la scène (poser une nouvelle dissout l'ancienne).  
  * Impulsion `3C` en combat : la propriété reste dans le noyau, mais consomme 1 charge sur 2 (rechargées par 2 coups mêlée ou 1 parade ; infini hors combat pour les énigmes 5C).  
  * Boss *L'Équation Souveraine* : accessible au saut depuis le sol (`arena_center.y = 435`, `floor_y = 640`), ne s'effondre JAMAIS sur une simple Impulsion gratuite, possède 8.0s d'immunité après un effondrement, et garantit une vraie Phase 2 (Transposition \+ Fauchage du `=`).  
  * Level Design : zéro moignon de mur flottant coupé dans les coins d'écran ; les énigmes d'apprentissage (`Alg01_Seuil`) doivent être physiquement nécessaires pour franchir la salle (impossible de marcher tout droit dessous).  
* **Loi 4 — Interdiction de Conclure sans Playtest Adversarial \+ Vidéo :** Aucune tâche gameplay/visuel n'est considérée terminée tant que `tests/run_v1_tests.gd` ET `tests/adversarial_playtest.gd` ne sont pas 100 % PASS et qu'une vidéo live `.mp4` (avec audio actif) n'a pas été inspectée visuellement frame par frame.  
* **Loi 5 — Priorité au Plaisir de Jeu :** Ne jamais démarrer le Jalon 2 (Géométrie) sans validation explicite d'Aurel après visionnage de la vidéo et test manette/clavier.

## **1.2 Créer `.agents/workflows/playtest.md`**

Définir la procédure standard `/playtest` qui enchaîne automatiquement :

* Exécution de `godot --headless --path . --script res://tests/run_v1_tests.gd`.  
* Exécution de `godot --path . --script res://tests/adversarial_playtest.gd` (ou pilotage via `godot-mcp-toolkit` : `game_start`, `input_simulate`, `runtime_screenshot`) validant les 7 critères adversariaux (Section 5).  
* Enregistrement d'une vidéo live Vulkan de 45 à 60s avec audio (`--write-movie` \+ mix audio réel ou capture système propre) montrant : Écran Titre → L'Origine → résolution obligatoire d'Alg01 → combat propre Alg02 → énigme Alg03 → vrai duel Boss Phase 1 \+ Fauchage \+ Phase 2 Transposition \+ victoire → retour Belvédère.  
* Auto-inspection des captures clés extraites de la vidéo : vérifier l'absence de moignons de murs, la lisibilité du héros, la séparation des effets de combat et la fluidité de la cape.

# **2\. Étape 2 — Refonte Audio 100 % Samples Réels CC0 (Éradication des « Pouet / Boing »)**

Objectif : transformer instantanément 40 % du ressenti du jeu sans intervention d'Aurel.

## **2.1 Acquisition Autonome & Post-Traitement Propre**

* Créer `res://assets/audio/sfx/`, `res://assets/audio/ambience/` et `res://assets/audio/LICENSES.md`.  
* Télécharger en CLI des vrais samples libres de droits CC0 (aucune clé payante) depuis les packs gratuits Kenney Audio (ex. *Impact Sounds*, *Interface Sounds*, *RPG Audio*, *Sci-Fi Sounds* disponibles en zip direct CC0) et/ou OpenGameArt CC0 / Freesound CC0 (ou si nécessaire, utiliser Colab GPU avec un modèle audio open source / foley physique réel, uniquement exporté en `.ogg`/`.wav` propres et écoutables — JAMAIS de sinus bruts).  
* Post-traiter chaque sample via script Python (`ffmpeg` / `scipy` / `sox`) : trim des silences en tête (\< 5 ms de latence d'attaque), normalisation `-3 dBFS`, EQ propre (couper les fréquences agressives \> 6 kHz), et création de 2 à 3 micro-variantes de pitch/timbre par action clé.

| Événement | Fichier cible (res://assets/audio/) | Caractère sonore exigé (ZÉRO cartoon) |
| :---- | :---- | :---- |
| Slash combo 1 / 2 / 3 | `sfx/slash_1.ogg`, `slash_2.ogg`, `slash_3.ogg` | Coup de lame/pinceau d'air sec et nerveux (plus grave et lourd sur le 3e coup) |
| Impact mêlée léger / lourd | `sfx/hit_light.ogg`, `hit_heavy.ogg` | Claquement sec bois/pierre \+ sub-thud court (zéro boing) |
| Pogo bounce | `sfx/pogo.ogg` | Rebond cristallin net et métallique léger |
| Dash | `sfx/dash.ogg` | Souffle d'encre rapide et filtré (bas-médium) |
| Parade / Absorption 3A | `sfx/parry_clang.ogg` | Vrai clang résonant cristallin \+ harmonique chaude (moment gratifiant façon Hollow Knight / Sekiro) |
| Impulsion 3C / Wall-Slam | `sfx/impulse_cast.ogg`, `sfx/wall_slam.ogg` | Pulsion grave sèche \+ fracas lourd de pierre/monolithe sur mur |
| Annulation (= 0\) | `sfx/annihilation_zero.ogg` | Implosion sourde brève suivie d'un gong/cloche harmonique pur |
| Construction (=) | `sfx/construct_eq.ogg` | Verrouillage mécanique précis (cliquetis d'horlogerie \+ résonance grave) |
| Boss (Entrée, Slam, Fauchage, Transposition, Effondrement, Victoire) | `sfx/boss_entry.ogg`, `boss_slam.ogg`, `boss_sweep.ogg`, `boss_transpose.ogg`, `boss_collapse.ogg`, `sfx/victory_chord.ogg` | Frappes monumentales lourdes, sifflement de lame métallique, effondrement profond, et accord de piano/cordes feutré après 0.45s de silence absolu |
| Ambiances Origine & Algèbre | `ambience/origin_pad.ogg`, `ambience/algebra_pad.ogg` | Vraies nappes musicales feutrées et respirantes (piano/cordes/vent discret en boucle sans clic), zéro bourdonnement sinusoïdal robotique |

## **2.2 Refonte de `audio/math_audio_engine.gd` \+ `default_bus_layout.tres`**

* Supprimer toutes les fonctions `_synth_*` et `_pack_pcm16`.  
* Configurer un `AudioBusLayout` Godot 4 avec 3 bus propres : `Master` (avec léger `AudioEffectLimiter`), `SFX` (avec un `AudioEffectReverb` très discret à 10-14 % wet pour ancrer les coups dans la cathédrale), et `Ambience` (crossfade fluide de 1.2s entre L'Origine et Algèbre, ducking propre pendant les 0.45s de silence de victoire).  
* Conserver les garde-fous anti-fatigue : cooldown `60 ms` sur `play_hit()`, random pitch subtil (`0.95..1.05`) et plafond de 2 voix ennemies simultanées.

## **2.5. Cartographie Complète des Outils & Pipeline « Avant / Pendant / Après » les Assets**

Règle d'architecture de production : ne PAS demander à un seul outil de tout faire. Chaque outil disponible (Antigravity, génération d'images IA, Blender 5.3.0, Colab GPU, samples CC0, Python/FFmpeg) a une spécialité stricte.

### **A. Matrice d'Affectation des Outils (Quoi utiliser pour quoi)**

| Type d'asset | Outil optimal à utiliser | Outil à INTERDIRE pour cet usage |
| :---- | :---- | :---- |
| Fonds atmosphériques 1B (L'Origine, Algèbre, Écran Titre) & Textures d'encre/pierre | Génération d'images IA haute qualité (outil natif Antigravity / images validées fournies dans `docs/references/`) \+ post-traitement LUT Python | Scripts SDF basiques ou aplats `fillRect()` sans grain ni profondeur |
| Spritesheets animées du Héros (idle, run, jump, dash, attack\_1..3, parry) | Blender 5.3.0 / Cycles GPU sur Colab (méthode Dead Cells : 1 seul modèle 3D riggé \+ simulation de cape tissu \+ rendu orthographique multi-frames parfaitement cohérent) | Génération d'images IA frame par frame (provoque des déformations/scintillements entre frames) et `Skeleton2D` raide |
| Mobs articulés (+, −) & Boss L'Équation Souveraine | Blender Cycles (HD, biseaux nets, vraie typographie STIX Two Math extrudée, rendu orthographique anti-crénelé) | Boîtes octogonales, WordArt plat ou dessin `_draw()` |
| Tuiles modulaires (TileMapLayer) & Arches 2.5D | Blender Cycles orthographique calé sur grille exacte 128x128 (raccords parfaits au pixel près) | Images IA non-tuilables qui cassent les raccords de collision |
| Bruitages de combat SFX (slash, impact, parade, wall-slam, pogo, clic \=) | Vrais samples audio CC0 téléchargés (Kenney / OpenGameArt / Freesound) \+ post-traitement FFmpeg/Python | Synthèse sinus en GDScript (`_synth_*`) et générateurs musicaux/vidéo (inadaptés aux impacts courts \< 100 ms) |
| Nappes ambiantes & Musique de domaine / Boss | Boucles musicales CC0 ou pistes instrumentales générées (piano feutré / cordes / atmosphère) rendues bouclables en crossfade propre via FFmpeg | Drones sinusoïdaux robotiques bruts |
| Cinématiques / Trailer futur (post-V1) | Google Flow / Veo uniquement pour des bandes-annonces ou cinématiques hors-gameplay | Jamais pour des sprites temps réel ni du gameplay |

### **B. AVANT la création des assets — Phase de Délimitation Stricte (Spec & Gabarits)**

Avant de générer ou rendre le moindre asset, Antigravity doit verrouiller un fichier manifeste `tools/asset_manifest.json` fixant :

1. **Gabarits & Points de pivot obligatoires :**  
   * Héros spritesheet : cellules `256x256` px exactes, pieds posés exactement à `(128, 224)` sur 100 % des frames (zéro sautillement entre idle, run et attack).  
   * Mobs : `256x256` px centrés sur `(128, 128)`.  
   * Tuiles `TileMapLayer` : grille exacte `128x128` px (affichée à scale `0.5` \= `64x64` monde), ligne de marche blanche alignée exactement sur `y = 0..4` px.  
   * Fonds parallaxe : `1920x1080` (titre) et `1920x960` (salles), tiers inférieur sobre et sombre pour garantir 100 % de lisibilité du combat.  
2. **Budget de luminance & Palette 1C verrouillée :**  
   * Noir obsidienne `#07090F` (luminance \< 8 %) pour les fonds.  
   * Blanc craie `#F2F5FA` pour les arêtes jouables et le positif (`+`).  
   * Or pâle champagne `#E6C67A` (jamais saturé jaune fluo) pour le négatif (`−`), l'Algèbre et les éléments parables.  
   * Respect strict du seuil `glow_hdr_threshold = 1.15` : seules les crêtes d'énergie dépassent `1.0`.  
3. **Vérification des outils natifs d'Antigravity :** au démarrage, inventorier aussi si un outil natif de génération d'image est disponible dans Antigravity ou si des images de référence/fonds validés ont été déposés dans `docs/references/` ou `assets/incoming/` par Aurel (les utiliser en priorité s'ils sont présents).

### **C. APRÈS la création des assets — Pipeline Automatisé de Post-Traitement (`tools/postprocess_pipeline.py`)**

Tout asset (qu'il vienne de Blender, Colab GPU, génération d'images IA ou packs CC0) DOIT passer par cette chaîne automatisée avant d'entrer dans Godot :

1. **Post-traitement Visuel (Python / Pillow / NumPy / rembg) :**  
   * *Alpha propre garanti :* suppression stricte de tout fond résiduel, décontamination des bords (anti-frange grise/noire autour des contours blancs) et vérification alpha \= 0 dans les coins.  
   * *Alignement & Centrage automatique :* recalage exact des frames de spritesheet sur le pivot de référence `(128, 224)` et vérification qu'aucune frame n'est rognée sur les bords.  
   * *Harmonisation colorimétrique (LUT Projet X) :* passe globale qui recale les noirs, les blancs craie et les dorés de chaque asset sur la même palette 1C (évite l'effet « collage de styles différents »).  
   * *Planche de contrôle automatique :* génération de `tools/audit_sheet_v1_2.png` regroupant tous les sprites, tuiles et fonds sur fond `#07090F` pour inspection visuelle avant assemblage Godot.  
   * *Import Godot propre :* vérifier que les `.import` utilisent `filter=Linear Mipmap`, `compress/mode=Lossless` pour les sprites/UI fins (zéro artefact de compression sur les traits blancs) et `VRAM` propre pour les grands fonds.  
2. **Post-traitement Audio (FFmpeg / Python) :**  
   * *Zero-latency trim :* couper tout silence d'attaque au début des SFX (\< 5 ms avant le pic initial) pour que le son claque exactement sur la frame de frappe.  
   * *Normalisation & EQ :* normaliser les SFX à `-3 dBFS` pic, les ambiances à `-18 LUFS`, appliquer un filtre passe-haut léger (`40 Hz`) et adoucir les aigus agressifs (`> 6.5 kHz`).  
   * *Bouclage parfait sans clic :* appliquer un fondu croisé (crossfade `0.5s`) sur les nappes d'ambiance (`origin_pad.ogg`, `algebra_pad.ogg`) pour un bouclage invisible.  
   * *Traçabilité :* générer/mettre à jour `res://assets/audio/LICENSES.md` listant source, auteur et licence CC0 de chaque fichier.

# **3\. Étape 3 — Pipeline Assets Nouvelle Génération (Colab GPU \+ Blender 5.3.0 : Qualité Jeu Indé Commercial)**

L'objectif est de véritablement exploiter la puissance GPU de Colab \+ Blender 5.3.0 au lieu de bricoler des membres séparés en `Skeleton2D` et des murs en blocs carrés.

## **3.1 Le Héros « L'Inconnu » — Méthode Dead Cells (Spritesheets Animées 3D → 2D)**

* **DÉCISION FINALE VERROUILLÉE — SÉPARATION STRICTE 2B (FORME DE BASE) vs 2C (TRANSFORMATION « ÉTAT RÉSOLU ») :**  
  * Les fonds 1B (LUT) et le kit d'architecture 2.5D de `audit_sheet_v1_2.jpg` sont **VALIDÉS et à CONSERVER tels quels**.  
  * **INTERDICTION ABSOLUE sur le héros :** ZÉRO cape en tissu, ZÉRO capuche, ZÉRO épée physique, ET **ZÉRO mélange permanent des lignes 2C sur la spritesheet 2B**. Les deux formes de la planche originale sont deux états visuels distincts qui ne se parasitent jamais.  
* **1\. Forme de base pour tout le Jalon 1 (`2B` PUR — modèle `ref_hero_2b_pure.jpg`) :**  
  * **Anatomie Blender Cycles :** Uniquement le personnage central (`2B`) de la planche originale — silhouette athlétique d'encre noire organique fluide et nerveuse, mèches/volutes d'encre calligraphique qui s'enroulent autour des épaules et des jambes \+ gouttes d'encre détachées, contour lumineux blanc craie fin et continu (shader Fresnel/Toon) pour une lisibilité parfaite sur fond sombre, et tête en losange blanc creux lumineux (`◇`) flottant proprement au-dessus des épaules.  
  * **Combat à mains nues calligraphiques :** Zéro épée tenue en main. Les frappes `attack_1`, `attack_2`, `attack_3` et `pogo_down` sont des gestes martiaux nerveux projetant de larges déchirures/croissants d'encre blanche pure depuis le bras.  
  * **Zéro trait géométrique dans la spritesheet 2B :** aucune ligne de compas, aucune flèche ni aucun crochet ne doit être gravé dans les frames 2B (pour que le héros reste 100 % vierge et ultra-lisible). Quand une propriété est absorbée dans le noyau, seuls le symbole dans le losange et un léger halo/épure séparé discret réagissent.  
  * **Spritesheets HD à rendre dans Blender Cycles (`256x256` par frame, pivot pieds exactement à `(128, 224)`) :** `idle` (8f, volutes d'encre vivantes), `run` (8f, mèches d'encre filant derrière), `jump_rise` (4f), `fall` (4f), `wall_slide` (4f), `dash` (4f, flèche d'encre), `attack_1` (5f), `attack_2` (5f), `attack_3` (6f), `pogo_down` (4f), `parry` (4f, garde martiale), `hurt` (3f).  
* **2\. Forme de transformation déblocable (`2C` PUR — « État Résolu », modèle `ref_hero_2c_resolved.jpg`) :**  
* **Rôle narratif & gameplay :** Le 3e personnage (`2C`, guerrier entièrement constitué de lignes de construction blanches au compas et de vecteurs fins) n'est PAS une simple décoration collée sur 2B : c'est une **véritable transformation jouable** (« État Résolu ») qui se débloque comme récompense de progression (après l'Onde d'Axiome de fin du Domaine Algèbre / entrée en Géométrie, et tenue en climax sur le Boss Final).  
  * **Fonctionnement :** Une fois débloquée, à 100 % de Résonance le héros peut basculer temporairement de sa forme d'encre `2B` vers sa vraie forme `2C` (vitesse et tranchant amplifiés, couleur d'accent du domaine actif), avant de retomber en encre `2B` quand la jauge se vide.  
  * **Priorité de production :** Pour cette passe V1.2 (Jalon 1), ne rendre dans Blender Cycles **QUE la spritesheet `2B` pure** (et préparer l'architecture `AnimatedSprite2D` pour accueillir un second `SpriteFrames` `2C` dès le déblocage / Jalon 2). Ne pas re-rendre les tuiles 2.5D, les fonds LUT ni l'audio CC0 déjà validés.

## **3.1b — Correctif Visuel V1.2b : Héros 2B en Spritesheets 2D (Piste B) \+ Particules Godot \+ 4 Fixes Décor/Boss**

L'audit vidéo V1.2 a validé le **son CC0** et le **gameplay/boss**, mais rejeté le rendu « mannequin 3D Blender \+ tentacules rigides \+ contour uniforme 1,5 px » du héros ainsi que 4 bugs visuels de décor.

* **1\. Pivot Héros `2B` — Piste B (Spritesheets 2D illustrées) \+ Touche A (Particules Godot) :**  
  * **Abandon définitif du mannequin 3D Python dans Blender** pour le corps du héros (ne pas utiliser Mixamo non plus : licences non strictement CC0).  
  * **Porte de validation Étape 1 (Idle \+ Course UNIQUEMENT d'abord) :**  
    * 1\. Récupérer les 2 planches 2D générées depuis `ref_hero_2b_pure.jpg` dans `Game/assets-incoming/` (`sheet_test_2b_idle_4f.jpg` et `sheet_test_2b_run_6f.jpg`).  
    * 2\. Les découper en cellules `256×256` avec extraction alpha propre (respectant le noir mat du corps ET le losange blanc lumineux) et **INTERDICTION d'ajouter un contour blanc artificiel uniforme de 1,5 px** dans `postprocess_pipeline.py` (conserver les fines arêtes blanches naturelles de l'illustration).  
    * 3\. Recaler chaque frame au pivot pieds `(128, 224)` et générer une **image de superposition (`tools/check_2b_overlay_idle_run.png`)** superposant les frames `idle` et `run` en semi-transparence pour vérifier que les proportions, la taille du losange et la silhouette restent cohérentes avant de générer les autres poses (`jump`, `fall`, `wall_slide`, `dash`, `attack_1..3`, `pogo_down`, `parry`, `hurt`).  
  * **Volutes & gouttes d'encre en temps réel dans Godot (Touche A) :** ajouter sur `Hero.tscn` (derrière le sprite) un nœud `GPUParticles2D` de gouttes/brumes d'encre noire \+ 2 fins rubans `Line2D` calligraphiques souples réagissant à la vélocité du héros (lents en idle, filant derrière en course/dash) — zéro tentacule rigide dessiné sur le corps.  
* **2\. Les 4 correctifs visuels & audio V1.2b obligatoires :**  
  * **Fond Algèbre & Écran Titre :** Relever la visibilité/luminance du fond `bg_algebra_1b_master.jpg` au même niveau équilibré que `OriginCore` (la balance céleste et les arches doivent rester lisibles en jeu sans gêner le combat). Sur `TitleScene.tscn`, placer un vrai socle obsidienne massif visible sous la ligne blanche au lieu d'une ligne flottant dans le noir.  
  * **Arches 2.5D (Bug HUD \+ Design) & Blocs gris `Alg02` :** Placer le HUD (`HudLayer`) strictement **au-dessus** de toute arche/décor (zéro arche qui coupe les losanges de vie ou `[Échap] Pause`). Remplacer les piliers « peigne/escalier industriel » par de fines arches/colonnes sobres cohérentes avec le fond gothique-mathématique, et supprimer définitivement les 3 blocs carrés gris empilés résiduels visibles dans `Alg02_Couloir`.  
  * **Boss Transposition & Monolithe `Alg01` :** Pendant `TRANSPOSE`, conserver les glyphes `+x` et `−a` toujours droits et lisibles (faire tourner l'armature autour d'eux sans renverser le texte la tête en bas). Affiner le rendu du monolithe `=` d'`Alg01` (biseaux plus fins et dégradé obsidienne intégré au fond, moins « bloc rectangulaire brut »).  
  * **Finition Audio & Bot `Alg03` :** Adoucir légèrement le timbre métallique sec lors des enchaînements rapides sur le boss (`hit_light`/`hit_heavy`), et dans `playthrough_bot.gd` faire réellement traverser le pont `5C` aligné dans `Alg03` pour montrer l'accès à l'Éclat Ouest.

## **3.1c — PASSE V1.2c : Finalisation 100 % Piste B (2D pure) du Héros 2B \+ Micro-réglage Touche A**

**Statut :** Validation de l'étape bloquante V1.2b (`idle` 4f \+ `run` 6f \+ 4 correctifs décor/HUD/Boss). Cette passe V1.2c complète les 4 planches 2D restantes pour supprimer définitivement 100 % des anciens strips 3D Blender du héros avant le Go définitif pour le Jalon 2 (Géométrie).  
**Garde-fous permanents inchangés :** ZÉRO `_draw()`, ZÉRO contour blanc artificiel de 1,5 px, ZÉRO cape/capuche/épée, ZÉRO son synthétique sinus, ZÉRO upload d'images ou de vidéos sur Drive (uniquement le code Markdown consolidé dans `Game/src-review/godot4/`).

* **1\. Micro-réglage Touche A — Rubans d'encre organiques (`hero_controller.gd` \+ `Hero.tscn`) :**  
  * Sur le clip V1.2b, `InkRibbonUpper` et `InkRibbonLower` s'étirent trop loin et trop droit horizontalement en course (« effet deux longues aiguilles parallèles ») et mettent trop de temps à se rétracter à l'arrêt.  
* Réduire la longueur maximale des deux rubans `Line2D` de 45 % par rapport à V1.2b, affiner la courbe d'épaisseur vers une pointe calligraphique courte, et accentuer l'ondulation sinusoïdale verticale (`sin(t * freq + phase)`) pour obtenir une courbe souple en S.  
  * Dès que `abs(velocity.x) < 40.0` (et `is_on_floor()`), accélérer nettement la rétraction/fondu vers la longueur Idle compacte en moins de `0,12 s`.  
  * Basculer l'essentiel de la traînée de mouvement sur `InkWispsParticles` (`GPUParticles2D`) : fines gouttes et petites volutes d'encre noire mate se détachant des épaules et des talons en course, saut et dash.  
* **2\. Découpage & recalage des 4 nouvelles planches 2D (`tools/slice_2b_piste_b.py`) :**  
  * Récupérer la version la plus récente des 4 planches dans `Game/assets-incoming/` :  
    * 1\. `sheet_2b_air_4f.jpg` (4 frames) : frames `0..1` \-\> `hero_jump_rise_strip.png` (`jump_rise`, 2f) ; frames `2..3` \-\> `hero_fall_strip.png` (`fall`, 2f).  
    * 2\. `sheet_2b_agility_defense_4f.jpg` (4 frames) : frame `0` \-\> `hero_dash_strip.png` (`dash`, 1f) ; frame `1` \-\> `hero_wall_slide_strip.png` (`wall_slide`, 1f) ; frame `2` \-\> `hero_parry_strip.png` (`parry`, 1f) ; frame `3` \-\> `hero_hurt_strip.png` (`hurt`, 1f).  
    * 3\. `sheet_2b_attacks_combo_4f.jpg` (4 frames) : frames `0..1` \-\> `hero_attack1_strip.png` (`attack_1`, 2f) ; frames `2..3` \-\> `hero_attack2_strip.png` (`attack_2`, 2f).  
    * 4\. `sheet_2b_attack3_pogo_4f.jpg` (4 frames) : frames `0..1` \-\> `hero_attack3_strip.png` (`attack_3`, 2f) ; frames `2..3` \-\> `hero_pogo_strip.png` (`pogo_down`, 2f).  
  * Extraction alpha identique à V1.2b (retrait propre du fond ardoise et de l'intérieur du losange creux, préservation du noir mat et des fines arêtes blanches naturelles, zéro outline artificiel).  
  * Échelle verrouillée sur la hauteur du losange de référence (`~33 px`) sur 100 % des frames.  
  * Ancrage en `256×256` : pieds exactement à `(128, 224)` pour les poses au sol (`attack_1`, `attack_2`, `attack_3`, `parry`, `hurt`) ; centre de masse aligné sur le centre du torse/losange d'`idle` pour les poses aériennes (`jump_rise`, `fall`, `dash`, `wall_slide`, `pogo_down`).  
  * Supprimer définitivement tous les anciens strips 3D Blender du héros dans `res://assets/sprites/hero_sheet/` pour garantir 0 % de mélange 2D/3D.  
* **3\. Intégration dans `Hero.tscn` & `hero_controller.gd` :**  
  * Câbler les 12 animations Piste B 2D dans `SpriteFrames` (`idle`, `run`, `jump_rise`, `fall`, `dash`, `wall_slide`, `parry`, `hurt`, `attack_1`, `attack_2`, `attack_3`, `pogo_down`).  
  * Laisser l'arc d'encre blanche peint dans les strips d'attaque porter l'impact principal ; masquer ou réduire fortement l'ancien `SlashSmear` séparé s'il crée un doublon visuel. Conserver `Epure2C` uniquement comme léger éclat périphérique lorsqu'une propriété est stockée dans le noyau.  
  * Préserver l'architecture `SpriteFrames` prête à recevoir plus tard la transformation `2C` (« État Résolu ») sans l'implémenter encore dans le Jalon 1\.  
* **4\. Contrôle qualité, tests & livrables V1.2c :**  
  * Générer `tools/check_2b_overlay_full_kit.png` (superposition complète de tous les états 2B sur la même ligne de référence) et mettre à jour `audit_sheet_v1_2.jpg`.  
  * Exécuter 100 % des tests CLI avec 0 fuite ObjectDB : `run_v1_tests.gd` (70/70 PASS) \+ `adversarial_playtest.gd` (40/40 PASS \+ assertion que 100 % des animations du `SpriteFrames` héros proviennent de la Piste B 2D).  
  * Enregistrer en local uniquement (dans `captures-godot-v1-2c/`, zéro upload Drive) : 5 captures Vulkan live \+ 1 playthrough complet de 45–60 s avec audio CC0 (`projet_x_v1_2c_full_2b_check.mp4`).  
  * Pousser sur GitHub et synchroniser uniquement `GODOT4_CODE_REVIEW_V1_2C.md` dans `Game/src-review/godot4/` sur Drive.

## **3.2 Lisibilité des Effets de Combat (Fin du Gribouillis Superposé)**

Séparer strictement les rayons et profondeurs (`z_index`) des 3 effets autour du héros :

* `SlashSmear` : positionné devant le héros dans la direction d'attaque (animé sur 4-5 frames).  
* `ParryGuard3A` : cercle net centré sur le héros uniquement pendant les `0.24s` de parade (s'efface immédiatement sur attaque).  
* `Epure2C` : tracé architectural fin en arrière-plan (`z_index = -1`, rayon plus large que le héros, opacité `0.55` qui s'efface en s'étendant sur `0.28s`), uniquement quand une propriété est stockée. Jamais un fouillis de 3 anneaux collés au même endroit.

## **3.3 Boss, Mobs & Décors 2.5D Sculptés (Colab GPU \+ Blender)**

* **Décors & Architecture (Fin des Moignons de Murs et des Couloirs Plats) :**  
  * Supprimer tous les moignons de murs flottants dans les coins supérieurs des salles (`_paint_wall_column` partiels coupés dans le vide).  
  * Rendre dans Blender Cycles (GPU Colab) un vrai kit d'architecture 2.5D modulaire en obsidienne biseautée \+ arêtes craie nettes :  
    * Grandes arches de transition complètes (gauche/droite) qui encadrent élégamment les passages bord-à-bord entre salles.  
    * Colonnes brisées, corniches sculptées, ponts fins biseautés, dalles avec vraie profondeur d'ombre vers le bas et fissures lumineuses champagne discrètes.  
  * Enrichir les parallaxes GPU Colab en ajoutant du relief architectural cohérent par salle (L'Origine : grande rotule céleste ; Algèbre : sanctuaire de balances et d'arches monumentales à plusieurs profondeurs).  
* **Boss L'Équation Souveraine & Mobs (Finition Blender Cycles GPU) :**  
  * Conserver l'excellente silhouette validée au Sprint 1.5 (`+x`, cœur mécanique `=`, `−a`, couronne-dague `2`, Bélier-Somme `+`, Faucheur-Inverseur `−`), mais monter leur qualité de rendu en Cycles GPU haute définition (vrais biseaux lumineux, métal obsidienne subtil, animer de vraies frames de charge/impact sur les ailes du Bélier-Somme et l'anneau du Faucheur).

# **4\. Étape 4 — Les 6 Correctifs Chirurgicaux de Game Feel, Combat & Level Design**

À appliquer dans `core/`, `entities/` et `world/` avant de lancer le Playtest Adversarial :

| \# | Zone | Correctif exact obligatoire |
| :---- | :---- | :---- |
| 1 | **Input Buffering anti-hitstop** (`hero_controller.gd` \+ `arena_juice.gd`) | Capturer `jump`, `dash`, `attack`, `parry`, `impulse`, `construct` dans `_unhandled_input()` en enregistrant un timestamp wall-clock (`Time.get_ticks_usec()`). Dans `_physics_process()`, consommer tout tampon de moins de `120 ms`. Résultat : 0 touche mangée même si le joueur appuie en plein milieu d'un hitstop `Engine.time_scale = 0.03`. |
| 2 | **Courbes surfables grisantes** (`hero_controller.gd`) | Régler `floor_snap_length = 18.0` au sol (remis à `0.0` uniquement sur la frame du saut). Interdiction de freiner en montée : en montée sur une courbe, conserver `100 %` de `move_speed` ; en descente, appliquer un boost fluide (`+185 px/s`) et conserver cet élan horizontal si le joueur saute en sortie de courbe. |
| 3 | **Mêlée avec du poids** (`hero_controller.gd`) | Ajouter un vrai micro-lunge vers l'avant (`+160 px/s` bref) sur `attack_1/2/3`, un recul net sur les mobs touchés, et ne jamais laisser un tween de squash à l'atterrissage écraser `facing` (appliquer le squash sur un sous-nœud `VisualSquash`, pas sur le nœud de flip horizontal). |
| 4 | **Anti-Spam Construction & Impulsion** (`property_system.gd` \+ `hero_controller.gd` \+ HUD) | Construction `=` (3B) : maximum 1 seule `ConstructionEquality` active à la fois dans le monde (en poser une nouvelle dissout proprement l'ancienne). Impulsion (3C) : la propriété absorbée reste persistante dans le noyau, mais en combat actif (ennemis/boss présents dans la salle) Impulsion utilise 2 charges max (`impulse_charges = 2`, affichées par 2 petits losanges champagne sous le noyau), rechargées par 2 coups mêlée ou 1 parade (hors-combat : infini pour les énigmes 5C). |
| 5 | **Boss L'Équation Souveraine équilibré & à portée** (`boss_sovereign_equation.gd` \+ `Alg05_BossArena`) | Abaisser `arena_center = Vector2(800.0, 435.0)` et corriger `floor_y = 640.0` (aligné au vrai sol de l'arène) pour que le joueur puisse frapper et pogo le boss en permanence. Porter `max_hp = 380`. Retirer tout `_trigger_collapse()` gratuit dans `handle_part_impulse()` : l'Impulsion inflige des dégâts bonus \+ bascule l'équilibre (`tilt`), mais le boss ne s'effondre QUE sur Parade réussie OU bris complet d'équilibre (`|tilt| >= 1.0`). Ajouter une immunité à l'effondrement de `8.0s` après relevage (`_collapse_immunity_timer`), et forcer la transition Phase 2 (Transposition \+ Fauchage) à `50 % PV` avec invulnérabilité brève durant la transposition. |
| 6 | **Vrai Level Design non-contournable** (`OriginCore`, `Alg01`, `Alg02`, `Alg03`) | Supprimer les moignons de murs flottants dans les coins supérieurs et poser de vraies arches propres. Dans `Alg01_Seuil` (5A obligatoire) : placer une vraie fosse/mur infranchissable (`~220 px` de haut ou gouffre) côté Ouest de la balance `=` afin que le joueur doive monter sur la plateforme A ou frapper `=` pour élever la plateforme B et franchir l'obstacle (impossible de passer dessous en marchant tout droit). Dans `Alg02_Couloir` : ajouter du relief de saut/wall-jump autour de la courbe sinusoïdale. Dans `Alg03_ChambreSignes` : s'assurer que le pont inversé 5C mène de façon claire et fluide vers l'alcôve récompensée tout en laissant la Voie Libre propre. |

# **5\. Étape 5 — Suite de Playtest Adversarial Automatisé (`tests/adversarial_playtest.gd`)**

Créer un script de test comportemental exécuté sur le vrai moteur Godot (godot \--path /home/aurel/GAME/godot-projet-x \--script res://tests/adversarial\_playtest.gd, et compatible avec `godot-mcp-toolkit` quand l'éditeur est ouvert) qui fait échouer la validation si l'un de ces 7 scénarios échoue :

* **Test Anti-Mange-Inputs (Hitstop Buffer) :** Déclencher un hitstop de `90 ms`, simuler `jump` et `dash` à `t = 40 ms` pendant le hitstop, vérifier que le héros exécute l'action dans les `2` frames suivant la fin du hitstop.  
* **Test Fluidité Courbes Surfables :** Faire courir le héros de gauche à droite sur la parabole d'`Alg01` et la sinusoïde d'`Alg02` ; vérifier que la vitesse horizontale en montée ne tombe JAMAIS sous `95 %` de `move_speed` et que `is_on_floor()` reste vrai tout au long de la descente (zéro micro-décollage).  
* **Test Anti-Contournement 5A (`Alg01_Seuil`) :** Simuler un joueur qui maintient uniquement `move_left` sans jamais toucher `EqualityBalance5A` ; vérifier qu'il est bloqué avant la sortie Ouest (`x > 120` après 6s). Puis activer `EqualityBalance5A` et vérifier qu'il atteint la sortie Ouest et débloque `alg_balance_pair` dans le Carnet.  
* **Test Anti-Empilement Construction `=` :** Déclencher 3 fois `_trigger_construction()` de suite ; vérifier qu'il reste exactement `1` nœud dans le groupe `"constructs"`.  
* **Test Anti-Spam Impulsion 3C :** En combat actif (`Alg02` ou `Alg05`), tenter de tirer 5 Impulsions de suite sans coup mêlée ; vérifier que seules `2` partent avant recharge par mêlée/parade.  
* **Test Anti-Cheese Boss (L'Équation Souveraine) :** Lancer un bot qui attaque/spamme `E` et `F` face au boss dans `Alg05_BossArena` ; vérifier que :  
  * Le boss est atteignable depuis le sol par un saut simple (`arena_center.y <= 460`, `floor_y == 640`).  
  * Le combat dure au moins `18 secondes` (impossible de faire fondre le boss en 5s).  
  * Deux effondrements ne peuvent pas se produire à moins de `8.0s` d'écart.  
  * Le boss atteint réellement `phase == 2` et exécute au moins une fois `SWEEP_ACTIVE` et `TRANSPOSE` avant sa mort.  
* **Garde Audio & Visuel :** Scanner `audio/math_audio_engine.gd` pour vérifier 0 occurrence de `_synth_` / `sin(TAU`, vérifier que tous les fichiers `.ogg`/`.wav` référencés existent sur disque dans `res://assets/audio/` avec `LICENSES.md`, et vérifier 0 occurrence de `_draw()` / `draw_line()` / `draw_rect()`.

# **6\. Protocole de Livraison & Validation Finale (Avant le « Go » Jalon 2\)**

Une fois `run_v1_tests.gd` ET `adversarial_playtest.gd` à 100 % PASS (0 erreur console, 0 fuite ObjectDB/RID, \~60 FPS Vulkan) :

* Enregistrer une nouvelle vidéo playthrough complète de 45 à 60 secondes avec le vrai son CC0 (`projet_x_v1_2_playthrough.mp4`) montrant : Écran Titre → L'Origine → résolution obligatoire de la balance `=` dans `Alg01` → combat fluide et lisible dans `Alg02` (vrai spritesheet animé \+ cape fluide \+ Annulation `= 0`) → énigme `5C` dans `Alg03` → Sanctuaire `0` → vrai duel Boss (Slam \+ Fauchage \+ Parade/Effondrement \+ Phase 2 Transposition \+ victoire avec silence 0.45s \+ accord piano) → retour à L'Origine éveillée.  
* Synchroniser sur Google Drive (`Game/`) :  
  * `Game/captures/godot4-v1-2/` : La vidéo `projet_x_v1_2_playthrough.mp4` \+ 6 captures nettes (Héros spritesheet en course/attaque, Alg01 obstacle `=`, Alg02 combat lisible, Alg05 Boss abaissé en Phase 2, Carnet complet).  
  * `Game/src-review/godot4/GODOT4_CODE_REVIEW_V1_2.md` : Export consolidé Markdown incluant `AGENTS.md`, `math_audio_engine.gd`, `hero_controller.gd`, `boss_sovereign_equation.gd`, `arena_juice.gd`, `adversarial_playtest.gd`, `assets/audio/LICENSES.md`, ainsi que la vérification que le pipeline de pré/post-traitement a été strictement respecté (génération et inclusion validée de `tools/asset_manifest.json` et `tools/audit_sheet_v1_2.png`).  
* Attendre le verdict humain d'Aurel (écoute audio 5 min \+ test manette/clavier 5 min) avant toute ligne de code du Jalon 2 (Géométrie).

