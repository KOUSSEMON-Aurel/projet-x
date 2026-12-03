# **DIRECTIVES ANTIGRAVITY — Audit Graphique, Gameplay & Polish V2 (Projet X)**

Date : 3 décembre 2026  
Portée : Audit complet du dossier Game (src-review/, docs/, captures/) — Phase 0 « Démo Éveil — Algèbre »  
Objectif : Corriger l'écart visuel et ludique entre l'implémentation actuelle (rendu « fil-de-fer / schéma CAO ») et la cible validée (Hollow Knight × Dead Cells × Animation vs. Math).

# **Matrice Récapitulative des Priorités**

| Priorité | Périmètre Technique | Composants Ciblés | Objectif Majeur |
| :---- | :---- | :---- | :---- |
| P0 | Bugs bloquants & Glitches | HeroEpureRenderer, MinimalRenderer, PlayScene | Éliminer les crashes de rendu, flashs violents et freeze |
| P1 | Pipeline Graphique & Monde | ProceduralTextureFactory, MinimalRenderer, TitleScene | Remplacer le fil-de-fer par du vectoriel haute résolution |
| P2 | Boss & Dynamique de Combat | GlyphRig, GlyphRigRenderer, Combat Loop | Rendre le Boss monumental et activer la réaction (= 0\) |
| P3 | Polish, Tutos & Environnement | Audio, Éléments de scène (alg-01, alg-02) | Lisibilité silencieuse, retour haptique et boucle démo |

# **0\. Diagnostic Général**

La base architecturelle dans src/core/ (DomainTypes.ts, PropertySystem.ts, GlyphRig.ts, ContinuumSchema.ts, ContinuumValidator.ts, tests Vitest) est propre et bien découplée. Le problème principal vient de la traduction visuelle et du game feel dans src/game/ :

* Le « 100 % vectoriel dans Phaser 4 » a été codé comme une série de Phaser.Graphics.lineBetween(), strokeRect() et trapèzes droits dessinés à chaque frame. Résultat : rendu rigide, filaire, sans volume organique, sans vraie lumière douce ni typographie mathématique noble.  
* Le décor manque de profondeur atmosphérique (fond \#07090F totalement plat, faux glow à bords durs, échafaudages X-truss encombrants sous les plateformes, barres d'avant-plan rectangulaires plates).  
* Le Boss (L'Équation Souveraine) est trop petit, apparaît déjà posé sans cinématique d'assemblage, n'a aucune pièce détachable active (bien que detachable: true existe dans GlyphRig.ts), et utilise des lettres dessinées à la main en segments droits au lieu de vraie typographie mathématique serif.  
* Le combat reste encore trop proche d'un retrait classique de PV avec des bugs mineurs (bug closePath() dans HeroEpureRenderer.ts, flash blanc plein écran agressif, hitstop sans micro-shake, Carnet mal aligné).

# **0.5. Constats Visuels sur les 6 Captures Réelles (Ce qui fonctionne vs Bugs visuels critiques)**

**Ce qui fonctionne déjà très bien (À CONSERVER) :**

* Typographie et mise en page de la colonne droite sur l'écran titre (PROJET X, ÉVEIL · ALGÈBRE, sélection entre crochets).  
* HUD haut-gauche minimaliste (noyau losange \+ 5 éclats de vie blancs), très lisible.  
* Ambiance monumentale du Cœur de L'Origine en arrière-plan (cercles concentriques \+ 4 sceaux).  
* Lisibilité immédiate des Nœuds de Superposition en pointillés et des plateformes liées dorées.  
* Croissant blanc d'attaque (slash), dynamique et lisible.

**Bugs visuels critiques observés pixel par pixel sur les captures :**

* **Tête losange du héros démesurée et soufflée en blanc massif** (visible sur 01-title-scene, 02-origin-core, 03-alg-01-balance, 04-alg-02-combat et 05-alg-boss) : la superposition des traits épais (lineStyle 12 / 6.5 / 5 / 3.4) sur un petit losange crée une masse blanche géante presque pleine, plus large que les épaules du personnage, posée sur un corps minuscule.  
* **Silhouette du héros trop « robot / fil-de-fer » sur 01-title-scene :** torse trapézoïdal rigide, bras cassés en angle droit, crochets \[ \] qui se superposent directement sur les avant-bras/mains, et gouttes d'encre qui ressemblent à des bulles de savon (cercles creux).  
* **Bande noire verticale parasite** à l'extrême droite de chaque écran de jeu (fgFrameGfx), qui donne l'impression d'un bug de découpe de caméra.  
* **Collisions de mise en scène :** dans 03-alg-01-balance, le médaillon central \= chevauche le coin supérieur droit du pilier noir (alg01-mid-pillar) ; dans 02-origin-core, le symbole du Belvédère en haut à droite est coupé par le bord de l'écran.  
* **Effet « faux glow » épais qui déforme les entités :** dans 04-alg-02-combat, le mob \+ ressemble à un pictogramme de croix médicale dans un cercle ; dans 05-alg-boss, le noyau \= du boss ressemble à deux grosses barres floues empilées et les termes \[+X\] / \[-A\] ont un aspect lettres-bâtons rigides.  
* **Grille cartésienne de combat trop lumineuse et dense en jaune** (04-alg-02-combat et 05-alg-boss) : elle crée une cage visuelle bruyante derrière le héros.  
* **Carnet (06-carnet-map) :** la 2e entrée passe déjà sur 2 lignes (décalage imminent des icônes), le HUD et la barre du boss transparaissent derrière la fenêtre modale, et les 5 cases de carte sont vides sans indication de zone.

# **1\. Priorité P0 — Bugs Techniques & Défauts Immédiats à Corriger**

* **HeroEpureRenderer.ts (bug Graphics) :** dans le rendu de l'ouverture de parade (combat.parryActiveTimer \> 0), remplacer g.closePath() par eg.closePath().  
* **MinimalRenderer.ts (bug modulo négatif) :** dans le calcul de mx des particules motes, corriger le modulo JS qui peut devenir négatif (((m.x \+ offset) % width \+ width) % width).  
* **PlayScene.ts (bug mise en page du Carnet dans refreshCarnetOverlay) :**  
  * Ne plus utiliser un seul Phaser.GameObjects.Text avec wordWrap face à des icônes dessinées à pas fixe (iy \= 224 \+ idx \* 32\) : dès qu'une ligne passe sur 2 lignes, icônes et textes se décalent.  
  * Remplacer par une grille de cartes individuelles (2 colonnes × 3-4 lignes), chacune contenant : son mini-schéma vectoriel animé, son titre court, sa règle en 1 ligne max et la note mathématique discrète.  
  * Masquer cornerHint (\[Tab\] Carnet) quand showCarnet \=== true pour éviter les superpositions.  
  * Augmenter l'opacité du fond modal (0.94+) et masquer temporairement le HUD et la barre de boss quand showCarnet \=== true pour éviter toute transparence parasite.  
  * Ajouter de petits labels discrets (Origine, Seuil, Couloir, Signes, Boss) sous les 5 cases de la carte.  
  * Charger une police serif mathématique fiable (ex. STIX Two Text ou Cormorant Garamond via CSS/Google Fonts ou fallback propre) afin que les symboles Δ, ±, ≠, −, ◇ s'affichent sans caractère cassé.  
* **PlayScene.ts (flash stroboscopique agressif) :** supprimer le changement brutal de cameras.main.setBackgroundColor(0xf2f5fa) sur invertFlashTimer. Remplacer par un flash localisé autour du point d'impact (cercle blanc expansif \+ onde fine \+ flash d'écran limité à 14 % d'opacité max).  
* **PlayScene.ts (hitstop figé) :** pendant hitstopTimer \> 0, ne pas tout geler sans retour visuel ; appliquer un micro-shake (±2 px) uniquement sur l'entité frappée et maintenir les particules d'impact visibles.  
* **alg-01.json / MinimalRenderer.ts (chevauchement pilier/fulcre) :** centrer ou abaisser alg01-mid-pillar sous le médaillon \= afin que le pilier serve de socle propre au fulcre \= au lieu de le chevaucher de biais.  
* **origin-core.json (découpe Belvédère) :** décaler légèrement belvedereZone vers la gauche pour que l'emblème circulaire ne soit plus coupé au bord droit de l'écran.

# **2\. Priorité P1 — Refonte du Pipeline de Rendu**

Règle technique clé : arrêter de tout dessiner avec des appels bruts lineBetween() / fillRect(). Passer à un pipeline hybride Canvas 2D Procédural haute résolution (généré au boot en résolution 2x/3x via scene.textures.createCanvas()) \+ Courbes de Bézier \+ Glow WebGL doux.

## **2.1 Nouveau module recommandé : src/game/render/ProceduralTextureFactory.ts**

Générer au démarrage des textures vectorielles nettes et anti-aliasées (sans aucun asset PNG peint) :

* **Sprites de halo radial doux** (radial-glow-white, radial-glow-gold, radial-glow-cyan) créés avec ctx.createRadialGradient() : à utiliser en mode ADD pour tous les glows (noyau du héros, fulcre \=, projectiles, sceaux) à la place des traits épais à 0.14 d'alpha qui créent des bords durs.  
* **Glyphes typographiques mathématiques haute résolution** (3x) rendus sur Canvas 2D avec une vraie police mathématique serif italique (STIX Two Math / Georgia Italic gras) \+ léger shadowBlur doux pour : x, a, \+, −, \=, Σ, ∫, ∞, ◇.  
* **Particules calligraphiques** (goutte d'encre organique effilée, éclat de craie, losange creux) en textures réutilisables au lieu de cercles/lignes bruts.

## **2.2 Atmosphère & Monde (MinimalRenderer.ts)**

* Supprimer les échafaudages X-truss (colonnes \+ croix sous chaque petite plateforme r.height \<= 24\) qui surchargent l'écran et cassent le minimalisme.  
* Supprimer les deux bandes rectangulaires plates fgFrameGfx de 12 px sur les bords. Si un premier plan est conservé, utiliser de fines silhouettes d'arches ou de traits de repère en dégradé très subtil.  
* Ajouter un vrai fond atmosphérique en dégradé radial/vertical subtil (d'obsidienne \#0B0F1A au centre vers \#04060B aux bords) \+ une vignette légère pour donner la profondeur Hollow Knight sans bruit visuel.  
* **Grille réactive de combat :** baisser drastiquement l'opacité maximale de la grille (0.08 à 0.14 max au lieu de 0.25-0.38) et utiliser un blanc/gris très doux plutôt qu'un jaune vif qui gêne la lecture du héros.  
* Repenser le rendu des sols et plateformes :  
  * Arête supérieure blanc craie ultra-nette avec halo doux additif (texture de glow étirée).  
  * Corps de plateforme rempli d'un dégradé vertical (noir profond en haut qui se fond doucement dans le vide en bas) plutôt que des boîtes fermées par un rectangle complet strokeRect().  
  * Graduations de règle plus fines et espacées uniquement sur les rebords clés (pas sur chaque bloc de 56 px).  
* Parallaxe : corriger le sens du parallaxe (scrollFactor inférieur à 1 au lieu de \+ cameraScrollX \* 0.65) et remplacer les grandes diagonales raides par des cercles/balances monumentaux doux avec variation d'épaisseur et halo très subtil.

## **2.3 Le Héros « L'Inconnu » (HeroEpureRenderer.ts \+ TitleScene.ts)**

* Agrandir légèrement la présence visuelle du héros (hauteur visuelle \~42-46 px en espace monde au lieu de 37 px, tout en gardant la hitbox agile).  
* Remplacer drawTaperedLimb (trapèzes droits) et le torse à 4 sommets par un rendu organique à courbes de Bézier quadratiques/cubiques (ou une silhouette calligraphique fluide pré-générée par segments articulés sur Canvas 2D) : épaules souples, taille fine, membres effilés en goutte d'encre, aura sombre légèrement détachée du fond grâce à un très léger contre-jour pâle derrière le dos.  
* Remplacer les 3 traits droits de flammes d'épaule et la traînée wisps en segments brisés par un vrai ruban effilé lissé (polygone continu calculé le long d'une spline de Catmull-Rom / Bézier) qui s'affine jusqu'à une pointe vive.  
* **Proportions du héros & Noyau losange (◇) :** réduire nettement la taille du losange de tête (environ 25 % de la hauteur totale du héros max, bordure blanche fine et nette de 1.5 à 2 px, centre noir bien creux, halo séparé en texture ADD derrière) pour éliminer la masse blanche soufflée ; écarter les crochets \[ \] d'au moins \+18 px au-delà des mains sur TitleScene ; remplacer les cercles creux des droplets par de vraies mèches/gouttes d'encre pleines et effilées ; superposer la texture radial-glow douce derrière le losange pour lui donner un vrai éclat vivant (blanc pur à l'état vierge, or pâle quand une propriété Algèbre est absorbée).  
* Épures d'action 2C :  
  * État vierge (activeDomain \=== null) : croissant d'encre blanche organique \+ éclaboussures calligraphiques, zéro symbole mathématique.  
  * État actif : rendre les épures 2C plus lisibles et élégantes (double rayon de compas fin \+ graduations d'angle \+ crochets nets \[ \] pour Algèbre), et préparer dès maintenant les 3 autres styles d'épures (geometry, sequences, analysis) dans le switch pour la V1.  
* TitleScene.ts : réutiliser le même style calligraphique haute qualité (courbes de Bézier \+ halo doux \+ astrolabe/balance élégante) au lieu des trapèzes géants codés en dur.

# **3\. Priorité P2 — Mobs, Boss « L'Équation Souveraine » & Identité Animation vs. Math**

## **3.1 Boss : Présence Monumentale, Assemblage & Modules Détachables (GlyphRig.ts \+ GlyphRigRenderer.ts)**

* Doubler la présence visuelle du Boss :  
  * Grand noyau central \= monumental (\~100-110 px de large) avec double barre épaisse, halo or pâle additif, disques orbitaux et aiguille d'équilibre centrale immédiatement lisible.  
  * Modules gauche et droite (\[ \+x \] et \[ −a \]) beaucoup plus sculpturaux (\~72×48 px) : structure vectorielle à facettes noires/blanches avec bordures taillées (comme la référence minimaliste validée) \+ vraie typographie mathématique serif haute résolution à l'intérieur.  
* Ajouter une séquence d'assemblage d'entrée (1.4s) lors de l'arrivée dans alg-boss.json :  
  * Verrouiller temporairement le bord Est de l'arène avec une barrière lumineuse fine tant que le boss est vivant.  
  * Faire converger les 4 modules depuis l'extérieur de l'arène avec accélération magnétique, clac sonore (MathAudioEngine) et onde de choc au verrouillage du \=.  
* Activer la mécanique detachable (actuellement morte dans GlyphRig.ts) :  
  * Lors d'un bris d'équilibre (equilibriumBreak) ou du passage en Phase 2, détacher brièvement un module secondaire (term-aux ou un terme satellite) qui devient une unité autonome harcelante pendant 6 à 8 secondes, puis se réaimante dans la nouvelle formation.  
* Rendre la barre de vie du boss plus diégétique : remplacer la barre classique trop longue en bas (440 px) par une fine ligne d'équilibre graduée avec pivot central réactif à balanceTilt et des marques de phase nettes.

## **3.2 Mobs Vivants & Réaction d'Annulation Mathématique (= 0\)**

* Donner une vraie personnalité animée aux mobs (term-plus et inverter-minus) :  
  * Utiliser la vraie typographie mathématique serif \+ une armature géométrique fine qui s'étire (squash & stretch fort : 0.65 / 1.45) pendant la télégraphie et laisse une traînée de vitesse lors de la charge.  
  * Sur inverter-minus, afficher un halo doré pulsant autour de son projectile − pour signaler sans texte qu'il est paré/absorbable (3A).  
* Ajouter la réaction d'Annulation (= 0\) :  
  * Lorsqu'une Impulsion − frappe un mob positif (+) déjà fragilisé ou lorsqu'un projectile renvoyé de signe opposé percute un mob (ex. − sur \+), déclencher une réaction visuelle d'annulation : les deux signes fusionnent brièvement en un « 0 » lumineux, hitstop de 110 ms, onde de choc qui blesse les ennemis proches et bonus de Résonance.  
  * Même sans calcul mental : le combat martial classique suffit toujours à tuer les mobs, mais jouer avec l'inversion et la parade est 2 à 3 fois plus rapide et spectaculaire.

# **4\. Priorité P3 — Lisibilité Silencieuse & Finition de la Boucle Démo**

* **alg-01 (Équilibre silencieux 5A) :** rendre la réaction de la balance \= encore plus expressive (légère secousse de caméra \+ traînée lumineuse reliant la plateforme A à la plateforme B à travers le signe \= dès que X saute dessus).  
* **alg-02 (Apprentissage silencieux de la Parade 3A et de l'Impulsion 3C) :**  
  * Lors de la toute première absorption dans une partie, ralentir très légèrement (0.2s) le flux du lien lumineux (AbsorptionTether) vers le noyau losange ◇ afin que l'œil comprenne instantanément que la propriété est maintenant stockée dans la tête du héros.  
  * Si le joueur stocke une propriété mais n'utilise pas Impulsion, faire pulser subtilement son noyau losange.  
* **Audio (MathAudioEngine.ts) :** ajouter un léger fond ambiant harmonique très doux (nappe sinusoïdale filtrée basse, volume \~0.04) adapté au domaine courant, qui s'efface proprement pendant le silence de 450 ms de playAxiomClimax(), pour éviter le silence complet un peu sec entre deux actions.

# **5\. Checklist de Validation avant de passer aux Domaines 2–4 (V1 complète)**

Antigravity devra valider tous ces points et régénérer les 6 captures dans Game/captures/ après correction :

- [ ] Bug g.closePath() corrigé dans HeroEpureRenderer.ts \+ bug modulo corrigé dans MinimalRenderer.ts.  
- [ ] ProceduralTextureFactory.ts en place : glows radiaux doux additifs \+ vraie typographie mathématique serif 3x (zéro lettres bâtons en lineBetween).  
- [ ] Zéro échafaudage X-truss sous les plateformes, zéro barres latérales fgFrameGfx plates, fond obsidienne avec dégradé atmosphérique subtil.  
- [ ] Héros 2B/2C fluide en courbes de Bézier avec ruban d'encre lissé (aussi sur TitleScene.ts) et noyau ◇ lumineux.  
- [ ] Boss L'Équation Souveraine agrandi, monumental, avec cinématique d'assemblage d'entrée, arène verrouillée et module détachable fonctionnel.  
- [ ] Réaction visuelle d'Annulation (= 0\) fonctionnelle en combat \+ flash localisé (plus de flash blanc plein écran brutal) \+ micro-shake pendant le hitstop.  
- [ ] Carnet (Tab/M) refait en grille de cartes sans aucun décalage icône/texte ni superposition avec \[Tab\] Carnet.  
- [ ] Tous les tests Vitest passent au vert (npm test) \+ 60 FPS stables.  
- [ ] Proportions du héros corrigées (tête losange creuse et fine proportionnée au corps, zéro masse blanche géante, zéro collision bras/crochets sur TitleScene, gouttes d'encre organiques).  
- [ ] Médaillon \= d'alg-01 aligné proprement sans chevaucher le pilier, et emblème du Belvédère entièrement visible dans origin-core.  
- [ ] Grille de combat adoucie (opacité max 0.14) et HUD/barre de boss totalement masqués quand le Carnet est ouvert.

Une fois ces 6 nouvelles captures déposées dans Game/captures/, lancer une revue visuelle finale avant d'attaquer la construction des Domaines 2 (Géométrie), 3 (Suites) et 4 (Analyse).