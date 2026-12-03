# **DIRECTIVES ANTIGRAVITY — Sprint 1.5 : Corrections Visuelles & Identité Boss/Mobs (Godot 4\)**

Date : 3 décembre 2026  
Portée : Revue pixel par pixel des 5 captures de Game/captures/godot4-sprint1/ (01-arena-hero-mobs à 05-boss-equals-sweep)  
Objectif : Corriger l'écart d'identité sur les mobs et le boss, éliminer le jaune citron fluo, affiner le héros et le décor, et synchroniser les scripts .gd pour revue de code avant de valider le Go du Sprint 1\.

# **Synthèse du Plan d'Action Sprint 1.5**

| Domaine | Priorité | Synthèse du Constat | Correction Majeure Exigée |
| :---- | :---- | :---- | :---- |
| Boss & Mobs | P0 | Glyphes bruts sans corps ni anatomie | Entités acérées sculptées (Blender/SVG) articulées sur squelettes vivants |
| Glow & Teintes | P1 | Jaune citron criard, halo HDR baveux | Palette or pâle champagne (\#E6C67A), rehaussement seuil HDR à 1.15 |
| Héros | P2 | Pose idle rigide, cape Line2D manquante | Posture escrimeur détendue, cape physique réactive, assets anticrénelés |
| Environnement | P3 | Répétition tuiles, artefacts de bordure | Obsidienne monolithique, suppression bande gauche, fond parallaxe doux |
| Livrables | Obligatoire | Revue incomplète des mécaniques | Dépôt Drive de 5 captures calibrées et des 5 scripts GDScript centraux |

# **0\. Ce qui est VALIDÉ dans le Sprint 1 Godot 4 (NE PAS CASSER)**

* **Shader shockwave \+ Annulation (= 0\) sur 03-construction-and-annihilation :** la distorsion circulaire qui courbe physiquement la parabole et le décor fonctionne très bien et donne enfin un vrai impact Dead Cells × Animation vs. Math.  
* **Slash calligraphique \+ Épure 2C sur 02-hero-slash-smear-2c :** le croissant lumineux combiné au cercle de compas et aux crochets autour du héros est très lisible et dynamique.  
* **Échelle de l'arène (1280x720) et grande parabole surfable centrale :** l'espace respire nettement mieux que dans Phaser 4\.  
* **HUD minimaliste haut-gauche et barre de boss :** 5 éclats blancs, statut de noyau et barre de Résonance propres et lisibles, complétés par la barre d'équilibre du boss en haut.

# **1\. Priorité P0 — Recadrage Critique : Boss & Mobs (Ni « Boîtes Octogonales », Ni « WordArt Flottant »)**

## **Le problème observé sur 01, 04 et 05**

Dans la passe Phaser, les lettres étaient enfermées dans des panneaux octogonaux laids. Dans cette première passe Godot, le balancier est parti trop loin à l'opposé :

* Les mobs \+ et − sont devenus une croix épaisse blanche et un pavé jaune fluo posés bruts sur la courbe, sans corps ni menace.  
* L'Équation Souveraine est devenue du texte géant flottant dans le vide (+x \= −a avec un 2 jaune au-dessus), figé comme un diaporama pendant que deux barres blanches traversent l'écran sur des fils jaunes.

Ce qu'on veut (fidèle au GDD V2 et à Animation vs. Math) : aucune boîte/panneau autour des symboles, MAIS une vraie anatomie d'encre et de craie articulée dont le symbole mathématique est le squelette vivant.

## **Spécifications Anatomiques des Entités**

| Entité | Rôle Visuel | Traitement Actuel (Rejeté) | Anatomie Cible (Sprint 1.5) |
| :---- | :---- | :---- | :---- |
| Mob \+ | Le Bélier-Somme | Croix épaisse plate blanche | Créature-arme acérée en encre sombre et arêtes blanches en croix-épée articulée, noyau central fin, lames latérales rétractiles pour le squash & stretch |
| Mob − | Le Faucheur-Inverseur | Rectangle jaune fluo brut | Lame horizontale effilée en encre noire et or champagne, cerclée d'un anneau orbital, basculant comme un rapace avant le dash |
| Boss (=) | Cœur Mécanique | Barres blanches traversantes | Pivot céleste monumental à arêtes biseautées, compas orbitaux et fléau mobile réagissant aux impacts |
| Boss (+x / −a) | Gardiens Latéraux | Glyphes serif inertes | Bras-armatures articulés d'encre et de lames géométriques prolongeant le symbole ; plongent violemment au sol lors des Slams |
| Boss (2) | Satellite Électif | Chiffre 2 jaune massif | Couronne-dague géométrique acérée en suspension, plongeant en piqué comme une lance |

## **1.1 Refonte visuelle & animée des Mobs (Blender / SVG HD \+ AnimationPlayer)**

* **Mob \+ (« Le Bélier-Somme ») :** Remplacer la croix épaisse plate par une créature-arme acérée en encre sombre et arêtes blanches en forme de croix-épée articulée, avec un noyau blanc fin au centre et deux crochets/lames latéraux qui se replient en arrière pendant la télégraphie et s'étirent à la charge (vrai squash & stretch \+ langage corporel).  
* **Mob − (« Le Faucheur-Inverseur ») :** Remplacer le rectangle jaune fluo par une lame horizontale fine et tranchante (encre noire \+ tranchant or pâle champagne), cerclée d'un fin anneau orbital, qui s'incline comme un rapace avant de fendre l'air ou de tirer un projectile parable.

## **1.2 Refonte monumentale du Boss « L'Équation Souveraine »**

Reconstruire le boss comme un vrai titan minimaliste articulé (dans l'esprit du concept minimaliste validé \+ Animation vs. Math), composé de 4 entités sculpturales vivantes reliées par une physique d'équilibre :

* **Cœur central (=) :** Véritable mécanisme céleste monumental — deux longues barres sculptées biseautées (blanc craie \+ cœur sombre/or pâle), entourées d'anneaux de compas rotatifs fins et d'une aiguille de pivot centrale qui penche physiquement avec du poids quand un côté est frappé.  
* **Corps gauche (+x) et Corps droit (−a) :** Chacun est un gardien/bras articulé — une armature élégante d'encre et de lames biseautées asymétriques qui prolongent ou encadrent organiquement le grand glyphe serif \+x ou −a (JAMAIS enfermé dans une boîte ou un octogone). Quand le boss exécute son Slam ou sa Charge, c'est tout ce bras-gardien qui se cabre, plonge violemment au sol avec éclats et tremble à l'impact.  
* **Satellite (2) :** Remplacer le gros chiffre 2 jaune flottant par une couronne-dague géométrique acérée gravitant au-dessus du pivot (avec le 2 serif fin inscrit avec élégance), qui fond en piqué comme une lance lorsqu'elle se détache.  
* **Mise en scène du Fauchage du \= (05-boss-equals-sweep) :**  
* Ne plus laisser \+x et −a figés en l'air pendant que deux rectangles traversent sur des fils jaunes.  
* Les deux corps \+x et −a doivent reculer et s'écarter sous la tension, la télégraphie doit être un fin faisceau lumineux qui se concentre puis claque, et les deux lames du \= doivent avoir une vraie silhouette tranchante avec traînée d'énergie lumineuse derrière elles (jamais coupées brutalement au bord de l'écran sans effet de sortie).

# **2\. Priorité P1 — Calibrage Couleur & Glow HDR (Éliminer le Jaune Citron Fluo)**

Problème observé sur 01, 02, 03, 04 et 05 : le Glow HDR sursature toutes les teintes dorées en jaune citron criard (le mob −, le chiffre 2, le slash, le gros 0 d'Annulation).

## **Paramètres de Rendu WorldEnvironment**

| Propriété | Réglage Défectueux (01-05) | Calibrage Corrigé (Sprint 1.5) | Objectif Visuel |
| :---- | :---- | :---- | :---- |
| Accent Algèbre | \#FFFF33 (Saturé) | \#E6C67A / \#D4B475 (Or champagne) | Élimination totale de la dominante fluo |
| HDR Threshold | Inférieur à 1.0 | 1.05 à 1.20 | Halo cantonné aux crêtes d'énergie |
| Bloom Intensity | Surdosée | Réduite de 35 % | Suppression de la dispersion laiteuse |
| Annulation (= 0\) | Bloc 0 jaune empâté | 0 serif blanc fin, liseré or pâle | Clarté mathématique vectorielle pure |

Correctifs obligatoires dans WorldEnvironment et les matériaux :

* **Palette Or pâle champagne stricte :** Caler l'accent Algèbre sur un or pâle désaturé (\#E6C67A / \#D4B475) et ne jamais multiplier ses canaux RGB au point de le faire virer au jaune saturé (\#FFFF33).  
* **Réglage fin du Glow HDR (WorldEnvironment) :**  
* Monter glow\_hdr\_threshold (ex. 1.05 à 1.2) et réduire glow\_intensity / glow\_bloom pour obtenir un halo soyeux, subtil et maîtrisé, jamais baveux ni fluo.  
* Limiter les émissions HDR (\> 1.0) aux seules arêtes fines, noyaux et impacts.  
* **Effet d'Annulation (= 0\) sur 03-construction-and-annihilation :**  
* Remplacer le gros 0 jaune épais et baveux par un grand « 0 » fin en typographie mathématique serif blanche bordée d'un léger halo or pâle, net au centre de la shockwave, qui se dissout en fines particules vectorielles.

# **3\. Priorité P2 — Héros « L'Inconnu » (Posture, Cape & Netteté)**

Problèmes observés sur 01, 02, 04 et 05 : à l'arrêt, le héros lève les deux bras en petit V rigide. Sa cape forme un triangle noir plat et raide qui pointe en diagonale même à l'arrêt. Légers escaliers/crénelages blancs sur son contour.

Correctifs obligatoires dans Hero.tscn et les assets Blender/SVG :

* **Pose Idle naturelle et charismatique :** Posture d'escrimeur/voyageur posé et agile (style Hollow Knight / référence 2B), bras relâchés ou en garde souple le long du corps, respiration calme, jamais les deux bras levés en l'air au repos.  
* **Vraie cape/écharpe fluide en Line2D :** 8 à 12 points simulés avec gravité douce et amortissement — au repos, elle retombe souplement vers le bas avec un léger souffle ; en course, saut ou dash, elle s'étire en ruban calligraphique nerveux.  
* **Netteté des sprites/textures :** Exporter les pièces du héros en résolution 2x/3x propre avec antialiasing soigné (et filtrage linéaire propre dans Godot) pour éliminer les pixels blancs crénelés sur la silhouette.  
* **Épures 2C :** Conserver le très bon rendu de 02-hero-slash-smear-2c, en veillant à ce que le slash vierge reste blanc craie pur (zéro teinte jaune fluo) et que l'épure Algèbre utilise l'or pâle champagne calibré.

# **4\. Priorité P3 — Nettoyage de l'Arène & Profondeur Atmosphérique**

Problèmes observés sur 01 à 05 : bande de tuiles coupées/répétées collée tout le long du bord gauche de l'écran (artefact TileMapLayer). Sol et plateformes trop répétitifs (blocs carrés identiques avec petits traits réguliers, donnant un look grillage/bloc technique). Piliers d'arrière-plan trop rigides (grands rectangles vides en fil-de-fer fin). Bandeau texte de touches en bas d'écran trop présent visuellement pendant les captures.

Correctifs obligatoires dans ArenaCombatLab.tscn :

* **Supprimer totalement la bande de tuiles parasite :** Nettoyer le bord gauche de l'écran en conservant des limites de caméra propres et des murs d'arène nets uniquement là où ils sont voulus.  
* **Casser la répétition du TileMapLayer :** Créer 3 à 4 variantes de dalles de largeur/rythme différents, assombrir davantage les joints verticaux internes pour que le sol se lise comme une masse d'obsidienne monolithique surmontée d'une arête blanc craie lumineuse, pas comme un mur de briques carrées.  
* **Enrichir le fond en parallaxe (style 1B) :** Remplacer les piliers rectangulaires filaires par de grandes silhouettes monumentales douces d'Algèbre (arches sombres en dégradé, grande balance céleste et cercles fins à faible opacité 10-14 % qui reculent doucement en combat).  
* **Masquer le bandeau d'aide des touches :** Cacher par défaut le bandeau textuel en bas d'écran (ou le rendre affichable uniquement via un toggle F3/H) pour que l'arène soit 100 % propre et diégétique.

# **5\. Synchronisation Drive pour Revue de Code (OBLIGATOIRE)**

Lors de la livraison de cette passe Sprint 1.5, copier dans le dossier Drive Game/ :

## **Plan de Dépôt des Fichiers**

| Destination Drive | Fichier / Asset | Rôle dans l'Évaluation |
| :---- | :---- | :---- |
| Game/captures/godot4-sprint1-5/ | 01-arena-idle-mobs.png | Validation idle héros, arène unifiée, mobs articulés |
| Game/captures/godot4-sprint1-5/ | 02-hero-combat-2c.png | Validation slash pur craie et épure or champagne |
| Game/captures/godot4-sprint1-5/ | 03-annihilation-zero.png | Validation glyphe 0 serif et shockwave sans halo fluo |
| Game/captures/godot4-sprint1-5/ | 04-boss-sovereign-titan.png | Validation anatomie titan (cœur \=, bras \+x/−a, dague 2\) |
| Game/captures/godot4-sprint1-5/ | 05-boss-attack-action.png | Validation fauchage cinétique, tension des bras |
| Game/src-review/godot4/ | hero\_controller.gd | Audit physique joueur, dash et simulation de cape |
| Game/src-review/godot4/ | boss\_sovereign\_equation.gd | Audit patterns, inertie du pivot et télégraphies |
| Game/src-review/godot4/ | property\_system.gd | Audit logique des propriétés et algèbre de combat |
| Game/src-review/godot4/ | combat\_math.gd | Audit calculs vectoriels, paraboles et collisions |
| Game/src-review/godot4/ | arena\_combat\_lab.gd | Audit gestion de scène, parallaxe et shaders |

# **6\. Checklist de Validation Sprint 1.5 (Avant le « Go » définitif)**

- [ ] Mobs \+ et − redessinés en vraies entités acérées et animées (fini la croix plate et le pavé jaune).  
- [ ] Boss L'Équation Souveraine reconstruit en vrai titan minimaliste articulé (cœur \= mécanique \+ deux corps/bras sculpturaux portant \+x et −a sans boîte octogonale \+ couronne-dague 2), avec vraie animation de corps pendant le Fauchage et le Slam.  
- [ ] Zéro jaune citron fluo : vrai Or pâle champagne (\#E6C67A) \+ Glow HDR soyeux et calibré \+ 0 serif fin sur l'Annulation.  
- [ ] Héros en pose idle naturelle (bras relâchés/garde), cape Line2D souple qui retombe au repos, zéro crénelage blanc.  
- [ ] Bord gauche de l'arène nettoyé, dalles du sol unifiées en monolithe obsidienne/craie, piliers filaires remplacés par une parallaxe monumentale douce, aide touches masquable.  
- [ ] 5 nouvelles captures déposées dans Game/captures/godot4-sprint1-5/ \+ scripts .gd copiés dans Game/src-review/godot4/.

