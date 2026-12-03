# **DIRECTIVES ANTIGRAVITY V3 — Pivot Godot 4, Voie A & Sprint 1 « L'Arène Pure » (Projet X)**

Date : 3 décembre 2026  
Statut : NOUVELLE DIRECTION OFFICIELLE (remplace les audits Phaser 4 précédents)  
Cible moteur : Godot 4 (4.3+ · GDScript propre · Rendu Forward+ / Compatibilité PC)  
Cible artistique : Voie A — Assets Vectoriels / Illustrés Modulaires HD (SVG/PNG) \+ Skeleton2D / AnimationPlayer \+ WorldEnvironment Glow HDR \+ Shaders 2D  
ADN : La matière vivante et les glyphes physiques d'Animation vs. Math × la nervosité et les impacts de Dead Cells × la gravité monumentale et le pogo de Hollow Knight.

# **0\. Décision Stratégique (Pourquoi on pivote maintenant)**

Les deux passes sur Phaser 4 ont prouvé deux limites structurelles irréductibles qu'aucun polish supplémentaire ne résoudra :

* Faire dessiner un héros humanoïde, un boss et des décors par du code pur (lineTo, strokeRect, courbes codées à l'aveugle) produit systématiquement un rendu rigide « jeu Flash / schéma CAO », même avec des halos ADD et de belles polices.  
* Empiler 5 salles plates (800x360), un écran titre, un Carnet et une sauvegarde sur un combat mou (un boss tourelle immobile qui tire des boules lentes dans des boîtes rectangulaires) tue le plaisir de jouer.

En conséquence, on acte 3 décisions radicales pour la V3 :

* On bascule sur Godot 4 pour bénéficier d'un vrai éditeur de scènes, de Skeleton2D \+ AnimationPlayer, de TileMapLayer, de Line2D, de GPUParticles2D, de shaders GLSL natifs et d'un vrai Glow HDR (WorldEnvironment).  
* On adopte la Voie A (assets vectoriels/illustrés modulaires propres en SVG/PNG animés sur timeline) : INTERDICTION ABSOLUE de dessiner le héros, les boss ou les plateformes avec \_draw() / draw\_line() / draw\_rect().  
* Règle d'or du Sprint 1 : ZÉRO écran titre, ZÉRO Carnet, ZÉRO sauvegarde, ZÉRO carte multi-salles tant qu'UNE seule grande arène de combat (1280x720) n'est pas visuellement impressionnante et jouissive à rejouer 15 fois de suite.

# **1\. Arbitrage : Ce qu'on transfère de l'ancien projet vs ce qu'on jette**

| Statut | Éléments |
| :---- | :---- |
| CONSERVER & PORTER EN GDSCRIPT PUR | La philosophie de séparation core/ vs scènes ; les règles de game feel (coyote time, jump buffer, apex hang-time, dash i-frames, wall-slide/wall-jump, pogo bounce) ; les 4 verbes de combat à 0 ms de latence (Combo, Parade/Absorption 3A, Impulsion 3C, Construction 3B) ; le registre extensible des 4 domaines fondateurs (Algèbre, Géométrie, Suites, Analyse) et leurs gammes musicales douces (7C) ; la palette stricte 1C (Obsidienne \+ Blanc Craie \+ 1 seul accent par domaine). |
| ARCHIVER / ABANDONNER DÉFINITIVEMENT | Phaser 4 et tout le rendu procédural TypeScript (HeroEpureRenderer, MinimalRenderer, GlyphRigRenderer) ; les panneaux/boîtes octogonales autour des lettres du boss (+x, −a dans des cadres reliés par des ficelles) ; les plateformes rectangulaires vides ; les salles étroites de 800x360 ; le boss immobile de type tourelle. |

# **2\. Direction Artistique Voie A dans Godot 4 (Fin de l'effet « Schéma / Wireframe »)**

## **2.1 Palette stricte « Encre, Craie & Accent Unique » (1C)**

* Fond atmosphérique obsidienne profond avec vrai dégradé et profondeur en parallaxe douce (CanvasLayer en parallaxe \+ WorldEnvironment avec Glow HDR réglé finement pour un vrai bloom doux sans baver).  
* Premier plan blanc craie ultra-net (\#F2F5FA).  
* Jamais plus de 2 accents actifs : l'éclat blanc/glace du héros \+ l'accent unique du domaine courant (Or pâle \#E6C67A pour l'Algèbre).

## **2.2 Le Héros « L'Inconnu » (Voie A : Kit SVG Modulaire \+ Skeleton2D \+ AnimationPlayer)**

* Zéro bonhomme dessiné en code. Le héros est assemblé à partir de vraies pièces vectorielles SVG haute définition propres (facilement remplaçables par Aurel dans Inkscape/Figma) :  
  * hero\_head\_diamond.svg : losange creux fin, proportionné (max 25 % de la hauteur), bordure craie nette, intérieur noir profond.  
  * hero\_torso.svg : buste d'encre calligraphique souple et organique.  
  * hero\_arm\_upper.svg / hero\_arm\_lower.svg / hero\_leg\_upper.svg / hero\_leg\_lower.svg : membres effilés organiques.  
  * hero\_slash\_smear\_1.svg / hero\_slash\_smear\_2.svg / hero\_slash\_smear\_3.svg : vrais croissants d'attaque calligraphiques larges et nerveux (smear frames) avec texture d'encre.  
* Cape / traînée vivante : un nœud Line2D avec WidthCurve effilée jusqu'en pointe et suivi physique souple (pas d'aileron noir raide à l'arrêt).  
* Animations obligatoires dans AnimationPlayer (4 à 6 poses clés exagérées par état : anticipation, extension, récupération) : idle, run, jump\_rise, fall, wall\_slide, dash, attack\_1, attack\_2, attack\_3, pogo\_down, parry, hurt.  
* Épures 2C évolutives : à l'état vierge, les frappes n'affichent que des déchirures d'encre blanche pure ; dès qu'une propriété est absorbée dans le noyau, des épures fines (arcs de compas \+ crochets d'Algèbre en Line2D/SVG) jaillissent 0.30s autour du geste.

## **2.3 L'Arène & Le Décor (TileMapLayer sculpté \+ Path2D)**

* Fini les boîtes strokeRect() vides. Créer un tileset modulaire minimaliste en SVG/PNG (tileset\_obsidian\_chalk.svg, 12 à 16 tuiles propres) :  
  * Sols biseautés avec arête supérieure blanc craie brillante et dégradé sombre vers le bas.  
  * Coins nets, coins cassés, dalles suspendues fines, rebords d'accroche, piliers sombres en silhouette, pentes.  
* Courbe surfable native : utiliser un Path2D \+ CollisionPolygon2D (ou StaticBody2D échantillonné) \+ Line2D lumineux à largeur variable pour une vraie parabole ou sinusoïde fluide sur laquelle le héros prend de la vitesse.

## **2.4 Boss & Mobs : « Glyphes Nus & Physiques » (Esprit Animation vs. Math)**

* INTERDICTION ABSOLUE d'enfermer les lettres dans des boîtes, des octogones ou des bulles reliées par des ficelles.  
* Les symboles mathématiques EUX-MÊMES (en vraie typographie serif mathématique haute résolution STIX Two Math / tracés SVG vectoriels nets : \=, \+, −, x, a, 2, 0\) forment le corps, les boucliers et les armes du boss et des mobs.  
* Ils possèdent un vrai langage corporel animé via AnimationPlayer : ils reculent avant de bondir, s'étirent (squash & stretch fort), penchent tout leur poids, frappent le sol avec impact et projettent des éclats GPUParticles2D.

## **2.5 Shaders & Juice natifs Godot 4**

* hit\_flash.gdshader : flash blanc pur de 2 frames sur le sprite/glyphe touché (jamais de flash blanc plein écran agressif).  
* shockwave.gdshader : distorsion circulaire rapide de l'espace lors d'une parade parfaite, d'un bris d'équilibre ou d'une Annulation (= 0).  
* Camera2D avec système de trauma shake directionnel \+ léger lookahead dans la direction du mouvement.  
* Hitstop court (35 ms martial, 80 ms parade/impulsion, 120 ms annulation/bris) avec micro-vibration sur la cible frappée.  
* GPUParticles2D dédiés : éclats de craie directionnels, gouttes d'encre organiques, poussière d'atterrissage/saut, étincelles dorées d'absorption.

# **3\. Refonte du Plaisir de Jouer : Tempo, Échelle & Combat Tactile**

## **3.1 Échelle & Mouvement Nerveux (Viewport 1280x720)**

* L'arène de test fait au moins 1280x720 (ou 1600x760 avec léger suivi de caméra) : assez vaste pour enchaîner dashs, sauts hauts, wall-jumps et pogos.  
* Constantes de feeling recommandées à l'échelle 1280x720 (à affiner manette en main) :  
  * Hauteur visuelle du héros : \~76 à 84 px (hitbox agile \~28x54 px).  
  * Vitesse horizontale : \~340 à 380 px/s avec accélération/décélération sèches.  
  * Hauteur de saut : \~125 à 145 px (saut variable en relâchant la touche \+ apex hang-time).  
  * Dash : \~720 px/s sur 0.15s avec i-frames et ghost trail.  
  * Pogo bounce vers le bas : rebond franc (\~85 % de la hauteur de saut) sur ennemis, projectiles, barres du boss et constructions.

## **3.2 Les 4 Verbes (Contrôles PC \+ Manette, 0 ms de latence, zéro ramassage)**

Configurer l'InputMap Godot pour supporter immédiatement Clavier+Souris, 100 % Clavier et Manette :

* Attaque (Clic Gauche / J / X manette) : Combo martial rapide en 3 temps \+ 4 directions \+ pogo. Vraie portée généreuse, recul physique sur l'ennemi, remplit la jauge de Résonance.  
* Parade / Absorption 3A (Clic Droit / K / LB) : Fenêtre vive (0.24s). Parer un tir ou une charge physique renvoie l'énergie, étourdit l'ennemi et absorbe sa propriété (− ou \=) dans le noyau losange du héros avec un lien lumineux clair.  
* Impulsion 3C (E / U / Y manette) — Réactions PHYSIQUES et DRÔLES (pas juste un tir « \-2 PV ») :  
  * Appliquer − sur un mob qui fonce vers toi inverse brutalement son vecteur vitesse et le projette s'écraser contre le mur ou dans un autre mob (dommages de collision \+ rebond \!).  
  * Appliquer − sur un mob \+ fragilisé (ou collision entre deux signes opposés) déclenche l'Annulation (= 0\) : les deux signes fusionnent brièvement en un « 0 » serif géant qui explose avec shader shockwave, repousse tout autour et recharge fortement la Résonance.  
  * Appliquer \= sur une cible propage le choc ou stabilise un déséquilibre du boss.  
* Construction 3B (F ou A AZERTY / I / RT, à 100 % Résonance) : Pose instantanément dans l'arène une grande barre « \= » solide et lumineuse qui renvoie les projectiles, relie deux ennemis proches (dégâts partagés) et sert de tremplin de pogo.

## **3.3 Un Vrai Boss Physique : « L'Équation Souveraine » (Fini la Tourelle Immobile)**

Le boss occupe toute l'arène. Ses pièces sont des glyphes nus géants (+x, \=, −a, et le satellite 2\) animés dans AnimationPlayer avec une vraie chorégraphie de duel à la Hollow Knight / Animation vs. Math :

* Entrée en scène (1.2s) : les symboles nus fendent l'air et se verrouillent au centre avec onde de choc et clac sonore.  
* Attaque 1 — Écrasement de Terme (Slam) : le terme \+x (ou −a) nu s'élève au-dessus du joueur, télégraphie une colonne en pointillés (0.45s), puis s'abat violemment au sol → double onde de choc rasante à sauter ou pogo-bouncer.  
* Attaque 2 — Fauchage du \= (Sweep) : les deux barres du \= central s'écartent en lames géantes et traversent horizontalement toute l'arène (à esquiver par dash i-frames ou en rebondissant en pogo par-dessus la lame).  
* Attaque 3 — Charge de Compensation (Équilibre) : si le joueur frappe uniquement un côté, le \= bascule fortement et projette le terme opposé en charge physique rapide à travers l'arène (parable pour absorber sa propriété et briser l'équilibre \!).  
* Phase 2 (50 % PV) — Transposition Aérienne & Effondrement :  
  * Les termes nus sautent en grand arc au-dessus du \= en inversant physiquement leur signe (+ \<-\> −) avec flash et clac sonore.  
  * Le satellite « 2 » se détache brièvement pour harceler le joueur en piqué (pogo-bounçable ou annulable).  
  * Récompense du skill : quand le joueur brise l'équilibre du boss ou pare une charge/transposition, le boss s'effondre physiquement au sol pendant 2.5 secondes pour une fenêtre de combo furieuse.

# **4\. Architecture du Projet Godot 4**

Créer un projet Godot 4 propre (dans un dossier dédié godot-projet-x/ ou une nouvelle branche Git godot4/arena-slice) en gardant l'ancien repo Phaser intact comme archive :

* res://project.godot (Viewport 1280x720, stretch mode canvas\_items, aspect keep, InputMap complet)  
* res://core/ (logique GDScript pure, zéro dépendance visuelle)  
  * domain\_registry.gd (registres des domaines, couleurs 1C, gammes musicales MIDI 7C)  
  * property\_system.gd (état noyau 3A, Résonance, règles d'Impulsion 3C et Construction 3B)  
  * combat\_math.gd (résolution annulation \= 0, équilibre boss, inversions de vecteurs)  
* res://assets/  
  * svg/hero/ (pièces modulaires SVG propres \+ smear frames d'attaque)  
  * svg/tileset/ (tileset minimaliste obsidienne/craie 12-16 tuiles)  
  * svg/glyphs/ (vrais glyphes nus serif HD : \=, \+, −, x, a, 2, 0 — zéro boîte autour)  
  * fonts/ (STIX Two Math / STIX Two Text ou équivalent serif mathématique embarqué)  
* res://shaders/  
  * hit\_flash.gdshader  
  * shockwave.gdshader  
* res://entities/  
  * hero/Hero.tscn \+ hero\_controller.gd (CharacterBody2D \+ Skeleton2D \+ AnimationPlayer \+ Line2D cape & épures)  
  * mobs/MobPlus.tscn \+ MobMinus.tscn (mobs agressifs réagissant physiquement à l'inversion et à \= 0\)  
  * boss/BossSovereignEquation.tscn \+ boss\_sovereign\_equation.gd (glyphes nus \+ AnimationPlayer \+ 4 attaques physiques \+ effondrement)  
  * vfx/ConstructionEquality.tscn \+ ImpulseWave.tscn \+ AnnihilationZero.tscn  
* res://audio/  
  * math\_audio\_engine.gd (AudioStreamGenerator ou sons doux quantifiés sur la gamme du domaine, zéro bip brut, nappe ambiante douce \+ silence de 0.45s sur victoire)  
* res://arenas/  
  * ArenaCombatLab.tscn (la scène principale unique du Sprint 1\)

# **5\. Plan d'Exécution Strict — Sprint 1 : « L'Arène Pure »**

Exécuter les étapes dans cet ordre strict, sans sauter d'étape ni ajouter de menus :

1. Initialisation Godot 4 : créer le projet 1280x720, configurer InputMap (PC Clavier+Souris, PC Clavier seul, Manette), créer WorldEnvironment (Glow HDR doux) et la structure res://.  
2. Kit d'Assets Voie A & Shaders : générer les fichiers SVG propres et modulaires (héros, 3 smear frames, tileset 16 tuiles, glyphes serif nus sans boîte) \+ les deux shaders GLSL (hit\_flash, shockwave). Tout asset doit être remplaçable en un clic par Aurel.  
3. Héros Jouable (Hero.tscn) : monter CharacterBody2D \+ Skeleton2D \+ AnimationPlayer (toutes les poses clés) \+ Line2D cape fluide \+ GPUParticles2D \+ épures 2C évolutives. Valider que courir, sauter, dasher, wall-jumper et frapper dans l'arène vide est déjà grisant.  
4. Arène Sculptée & 2 Mobs Physiques (ArenaCombatLab.tscn) : assembler le TileMapLayer (sol, 2 plateformes hautes, murs de wall-jump, 1 courbe surfable Path2D/Line2D, parallaxe douce Algèbre). Ajouter un interrupteur de test (ex. touche F1 \= vague de 2 mobs, touche F2 \= lancer le Boss) pour itérer vite sur le plaisir de jeu. Valider l'inversion physique de vitesse (projeter un mob dans un mur) et l'explosion d'Annulation (= 0).  
5. Boss Physique (BossSovereignEquation.tscn) : implémenter les 4 attaques physiques animées (Slam, Fauchage du \=, Charge de Compensation, Transposition \+ Effondrement au sol) avec glyphes nus, hitstop, camera shake et audio doux 7C.  
6. Revue & Critère Go / No-Go : exporter des captures (et si possible un court clip ou test jouable direct par Aurel).

## **Checklist Go / No-Go du Sprint 1 (OBLIGATOIRE avant toute V1 multi-salles)**

- [ ] Zéro dessin de héros, boss ou plateforme via \_draw() / draw\_line() : 100 % vrais assets SVG/PNG modulaires \+ TileMapLayer \+ Skeleton2D/AnimationPlayer.  
- [ ] Zéro boîte ou cadre octogonal autour des symboles du boss : glyphes serif nus et physiques.  
- [ ] WorldEnvironment Glow HDR \+ shaders hit\_flash et shockwave actifs, 60 FPS stables.  
- [ ] Combat nerveux dans l'arène 1280x720 : vitesse, saut, pogo, dash, parade/absorption 3A, inversion physique de vitesse 3C, Annulation \= 0 et Construction \= fonctionnelle.  
- [ ] Boss L'Équation Souveraine mobile et menaçant (Slam au sol, Fauchage du \=, Charge, Transposition Phase 2, effondrement vulnérable).  
- [ ] Aurel prend réellement du plaisir à relancer le combat dans cette arène unique.

## **Suite (UNIQUEMENT après validation « Go » d'Aurel)**

Une fois l'arène unique validée, on déploiera sur cette base saine : L'Origine, les 4 Domaines Fondateurs continus (Algèbre, Géométrie, Suites, Analyse) avec leurs Nœuds de Superposition en pointillés, le Carnet de Terrain, l'écran titre et le Boss Final.