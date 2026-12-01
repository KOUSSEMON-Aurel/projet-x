# Projet X — Document de conception (v0.2)

Metroidvania mathématique · exploration à la Hollow Knight · esprit Level Devil · Web/PWA (Phaser 4 + TypeScript) · 29 novembre 2026

Ce document rassemble tout ce qui a été décidé jusqu'ici, et liste tout ce qu'il faudra développer. Les points marqués \[À TRANCHER\] sont les dernières décisions ouvertes (voir section 14). Le titre est provisoire.

## 1. Vision

**Pitch.** Tu incarnes X, une inconnue sans valeur, perdue dans un monde bâti avec des mathématiques. Les sols, les murs et les monstres obéissent à des règles que personne ne t'explique. Tu observes, tu échoues, tu comprends, et chaque règle comprise devient un pouvoir qui t'ouvre de nouvelles zones.

**Piliers de design.**

- **Comprendre, pas calculer.** Jamais de calcul mental imposé. Chaque notion se découvre visuellement avant d'être nommée.
- **Les règles mentent, puis deviennent logiques.** L'esprit Level Devil : le piège surprend, mais il est toujours juste après coup. Le joueur pense « ah, évidemment ! », jamais « c'est injuste ».
- **Le monde est une équation.** Terrain, ennemis et boss sont des objets mathématiques vivants.
- **Exploration non linéaire.** Une carte connectée, du retour en arrière, des capacités qui ouvrent des portes.
- **Diversité maximale.** Chaque zone a son domaine, son ambiance, son rythme et son type de gameplay.
- **Une révélation finale** sur l'identité de X.

## 2. Boucle de jeu

- **Boucle courte (quelques minutes).** Rencontrer un obstacle ou un monstre, tester, échouer, repérer le motif, appliquer la règle, réussir.
- **Boucle moyenne (une zone).** Explorer, trouver la capacité de la zone, l'utiliser pour résoudre puzzles et combats, affronter le boss, débloquer l'accès à une autre zone.
- **Boucle longue (le jeu).** Revenir sur d'anciennes zones avec de nouvelles capacités, découvrir des secrets, remplir le carnet, atteindre la révélation.

## 3. Le héros : X

**Identité retenue : l'Inconnue (`x`).** X n'est ni un chevalier humain générique ni deux bâtons nus : c'est une **silhouette spectrale d'encre et de brume** traversée par un noyau cristallin cyan lumineux, des éclats géométriques d'obsidienne et d'or, et une écharpe calligraphique fluide (physique Verlet). Chaque capacité acquise sculpte concrètement son apparence (halo miroir de Symétrie, astrolabe doré de Rotation…). À la fin, X découvre qu'il est la solution qui équilibre le monde.

**Déplacements de base.** Marche, saut à hauteur variable, esquive, attaque de base, accroche murale à débloquer. Le « game feel » doit être excellent dès le prototype.

**Capacités mathématiques** (chacune a un usage en exploration ET en combat) :

- **Symétrie** (Ruines géométriques) : te téléporter de l'autre côté d'un axe ; retourne aussi certains ennemis.
- **Rotation** (Ruines géométriques) : faire pivoter un bloc ou une plateforme autour d'un point.
- **Translation** (Forêt des suites) : décaler un objet d'un pas régulier, utile pour prolonger un motif.
- **Lecture des chances** (Cavernes des probabilités) : affiche les probabilités des pièges et des ennemis.
- **Échelle** (Cité des fonctions) : agrandir ou rétrécir un objet, étirer une courbe.
- **Inverse** (Atelier des équations) : inverser la gravité, un courant ou l'effet d'une attaque.
- **Zéro** (Marché des nombres) : annuler un obstacle ou un ennemi, usage limité.
- **Limite** (Abysses de l'infini) : s'approcher d'une asymptote sans la toucher pour la traverser.
- **Rotation imaginaire** (Dimension imaginaire) : basculer entre deux couches du monde.

## 4. Le monde

**Structure proposée.** La carte est organisée comme un repère : un hub central, **l'Origine**, d'où partent quatre grands secteurs (les quadrants). La **Dimension imaginaire** est une couche secrète accessible en fin de jeu. \[À TRANCHER\]

**Zones.** Priorité V1 (jeu de base), V2 (extension du monde), V3 (contenu avancé ou secret).

**V1**

- **Ruines géométriques.** Pierres, angles, symétries. Miroirs, rotations, plateformes symétriques. Zone-tutoriel. Boss : le Miroir, qui copie tes mouvements en symétrie.
- **Forêt des suites.** Arbres fractals. Les plateformes suivent une suite, il faut prédire la prochaine. Boss : le Gardien de la Suite, dont les attaques suivent un motif de type Fibonacci.
- **Cavernes des probabilités.** Dés, cristaux instables. Pièges aléatoires dont on peut lire les chances. Boss : le Croupier.
- **Cité des fonctions.** Courbes et pentes. Le sol est une courbe, tu surfes sur des paraboles et tu utilises la pente. Boss : le Grand Graphe, dont le sol change de fonction pendant le combat.

**V2**

- **Marché des nombres.** Étals de chiffres. Diviser et factoriser les obstacles, les nombres premiers sont indivisibles. Boss : le Premier.
- **Atelier des équations.** Balances et engrenages. Équilibrer une équation pour ouvrir une porte. Boss : la Grande Balance.
- **Océan des ondes.** Sinus et cosinus. Plateformes qui ondulent, il faut jouer sur la phase. Gameplay rythmique. Boss : le Tsunami, une onde géante dont la phase change.
- **Tour de la logique.** Portes et circuits. Énigmes vrai/faux, conditions. Boss : le Circuit.
- **Marais des paradoxes.** Faux raisonnements. Le sol existe parce qu'une preuve est fausse, et disparaît quand tu repères l'erreur. Boss : le Sophiste. (Fusion possible avec la Tour de la logique.)

**V3**

- **Abysses de l'infini.** Boucles, limites, asymptotes. Boss : l'Asymptote.
- **Labyrinthe des réseaux.** Graphes, plus court chemin, ponts à ne traverser qu'une fois. Gameplay d'infiltration.
- **Horloge sans fin.** Arithmétique modulaire : tout reboucle après N.
- **Galerie des surfaces.** Topologie : ruban de Möbius, tore, sortir à gauche pour rentrer à droite.
- **Salle des matrices.** Transformer tout le décor d'un coup (étirer, tourner, écraser).
- **Dimension imaginaire.** Plan complexe, monde parallèle. Zone finale, liée à la révélation.

## 5. Bestiaire

**Gabarit de fiche monstre** (à remplir pour chaque créature) : nom · domaine · règle (ce qu'il fait) · comportement · faiblesse (la condition de vulnérabilité, toujours liée à sa propriété mathématique) · zone · variantes mutantes.

**Faune de zone** (exemples) :

- **Diviseurs** : se coupent en morceaux quand tu les touches (Marché des nombres).
- **Premiers** : ne se coupent pas, très résistants. Mini-boss.
- **Zéro** : annule tout ce qu'il touche, y compris tes attaques.
- **Inconnues (x)** : masquées, elles se révèlent quand tu résous leur énigme.
- **Miroirs** : copient tes mouvements en symétrie (Ruines géométriques).
- **Tangentes** : te frôlent en un seul point, timing précis (Cité des fonctions).
- **Asymptotes** : murs qui avancent sans jamais te toucher (Abysses de l'infini).
- **Dés** : imprévisibles, mais leur loi est lisible (Cavernes des probabilités).

**Monstres transversaux.** Quelques familles reviennent dans chaque zone et mutent selon le domaine : la même créature se comporte autrement en probabilités et en suites. Elles montrent au joueur que les maths sont un langage commun.

**Hybrides (fin de jeu).** Créatures qui combinent deux règles (fractale + aléatoire, symétrie + modulo). Récompense de la maîtrise.

**Boss.** Chaque boss est un problème à résoudre en combat, pas une barre de vie à vider. Premier tiers du combat : observer. Deuxième : appliquer. Troisième : exécuter sous pression. Le boss final est décrit en section 7.

## 6. Systèmes de jeu

- **Combat.** Simple et lisible : attaque, esquive, une touche de capacité. La profondeur vient de la faiblesse de chaque ennemi, pas de combos complexes.
- **Carnet à double lecture.** Journal qui se remplit automatiquement quand le joueur découvre une règle, comme le journal de Hollow Knight. Chaque entrée propose d'abord un schéma visuel simple et intuitif (pour tout le monde, jamais de cours), plus un encart discret optionnel avec le vrai nom et la propriété mathématique pour les curieux. Il sert aussi d'indices progressifs.
- **Difficulté à 3 couches (sans menu de difficulté mathématique).**
  1. *Chemin principal (fin standard)* : 100 % intuitif et grand public, zéro calcul mental ni prérequis scolaire.
  2. *Profondeur progressive (zones optionnelles, secrets, hybrides, vraie fin)* : les règles se combinent entre elles pour offrir un vrai défi aux passionnés sans bloquer les autres joueurs.
  3. *Aides d'accessibilité d'action (façon Celeste)* : indices progressifs via le carnet, options pour élargir les fenêtres d'esquive ou ajuster légèrement la vitesse du jeu, et signalement visuel clair après un échec pour comprendre la règle.
- **Mort et sauvegarde.** Points de sauvegarde sur le modèle metroidvania, mort douce (pas de grosse perte) pour préserver l'esprit « j'apprends en échouant ».
- **Progression.** Capacités (obligatoires), améliorations de santé ou d'énergie (optionnelles), collectibles cachés, entrées de carnet.
- **Sous-jeux optionnels.** Casino des probabilités, énigmes de logique, courses sur courbes, défis de graphes. Récompenses cosmétiques ou lore.
- **Tutoriel invisible.** Pas de texte : chaque nouvelle règle est présentée dans une salle sans danger avant d'être testée sous pression.

## 7. Histoire et fins

**Trame par défaut.**

- Acte 1 : X s'éveille à l'Origine et apprend à observer.
- Acte 2 : X traverse les quadrants, collecte des « valeurs » et comprend que les boss gardent des morceaux d'un raisonnement.
- Acte 3 : X rejoint la Dimension imaginaire, affronte le boss final (l'Énoncé, le problème lui-même) et découvre ce qu'il est.

**Fins.** Fin standard (révélation partielle) et vraie fin, qui exige un carnet complet. La compréhension est ainsi récompensée plutôt que la simple progression.

**Narration.** Environnementale : pas de gros textes, un compagnon discret ou un mentor muet, des fragments à découvrir.

## 8. Direction artistique

- **Style visuel retenu : Art peint dark-fantasy × Géométrie vivante (*Hollow Knight* × *Dead Cells* × *Animation vs. Math*).** Les décors de cathédrales/ruines, pierres sculptées, héros `X`, monstres et boss sont des **assets illustrés peints** accompagnés de **Normal Maps Sobel** (`tools/assets/process_art.py`), sublimés en temps réel par **Phaser 4 WebGL (`960×540`)** : éclairage dynamique 2D (`setLighting` + `setSelfShadow`), torches vacillantes, *god rays* additifs, brume basse, colonnes sombres au premier plan, écharpe Verlet, croissants d'épée calligraphiques et lignes de construction mathématiques vivantes.
- **Périmètre vitrine actif :** focalisation sur **L'Origine + Zone 1 (Ruines géométriques) + Boss Le Miroir** jusqu'à obtenir un rendu et des sensations impeccables avant d'ouvrir les zones 2–4.
- **Identité par zone.** Une palette et une forme dominante par zone (angles pour la géométrie, courbes pour les fonctions, fractales pour les suites).
- **Évolution du héros.** Le design de X change à chaque capacité obtenue.
- **Animation.** Fluide et expressive, avec priorité aux animations clés (héros, boss, capacités). Le reste reste simple.
- **UI.** Sobre et lisible, typographie et icônes inspirées des symboles mathématiques.

## 9. Audio

- Une musique par zone, avec des motifs liés au thème (mélodie construite sur une suite, nappes sinusoïdales dans l'Océan des ondes).
- Musique adaptative : elle évolue pendant les boss ou quand le joueur comprend une règle.
- Effets sonores au service de la lisibilité : chaque règle a une signature sonore reconnaissable.

## 10. Technique

- **Plateforme** : Web / PWA en premier (jouable par simple lien sur PC et téléphone), hébergement gratuit (Cloudflare Pages, Netlify ou itch.io).
- **Moteur & stack** : **Phaser 4 + TypeScript + Vite**, avec **Vitest** pour les tests unitaires et la validation automatique. (Utilisation des `skills/` officiels Phaser 4 pour guider l'IA.)
- **Architecture & physique** :
  - Séparation stricte entre la logique mathématique/physique pure (code TypeScript testable sans navigateur) et le rendu Phaser.
  - **Contrôleur de personnage maison sur segments/courbes** dès la Phase 1 (nécessaire pour les pentes et paraboles que l'Arcade Physics de base ne gère pas).
  - Couche d'entrées unifiée (clavier, manette, tactile simplifié) avec aides de confort (*coyote time*, *jump buffering*).
- **Niveaux & outils internes** : salles décrites en fichiers texte/JSON générés par code, accompagnées d'un **validateur automatique d'accessibilité** (anti-softlock, liaisons entre sorties) et d'un mode debug (hitbox, valeurs, trajectoires).
- **Sauvegarde & Neon** : le jeu fonctionne **100 % hors ligne** avec sauvegarde locale (`localStorage` / `IndexedDB`). **Neon** (PostgreSQL) est différé à plus tard (Phase 3+) pour la synchro cloud ou les stats optionnelles, uniquement via une petite API serverless (jamais d'accès DB direct depuis le client).
- **Exactitude mathématique** : chaque mécanique doit être vérifiée par tests automatisés et relecture.

## 11. Liste complète de ce qui doit être développé

- **Gameplay** : contrôleur du héros · 9 capacités · système de combat · IA ennemie par règles · boss en phases · sauvegarde et points de passage · carnet · menus et options.
- **Contenu** : 4 zones V1 puis les suivantes · salles de chaque zone (ordre de grandeur : 15 à 25 par zone, à ajuster) · bestiaire · boss · sous-jeux · secrets.
- **Art** : héros et ses évolutions · monstres et boss · décors et tilesets par zone · effets visuels des capacités · UI et icônes · séquences de narration légères.
- **Audio** : musiques par zone · effets sonores des règles · sons du héros.
- **Outils** : éditeur de salles · outils de debug · pipeline d'export des assets.
- **Qualité** : tests de lisibilité des règles (le joueur comprend-il sans explication ?) · équilibrage · accessibilité · relecture mathématique.
- **Publication** : page de présentation · trailer · démo jouable · version de lancement.

## 12. Plan de production

- **Phase 0 : cadrage.** Finaliser les derniers choix (titre, zones V1) et initialiser le projet `Phaser 4 + TypeScript + Vite + Vitest` avec `AGENTS.md`. Critère de réussite : pouvoir résumer le jeu en trois phrases.
- **Phase 1 : prototype technique & boîtes grises.** Contrôleur fluide (clavier, manette, tactile), test de collision sur **terrain en courbe**, capacité **Symétrie**, 3 à 5 salles JSON avec validateur automatique. Critère : ça tourne à 60 FPS sur PC et vrai téléphone, la manipulation est agréable et la règle se comprend sans explication.
- **Phase 2 : tranche verticale.** Une zone complète (Ruines géométriques) avec 2 capacités, quelques monstres, un mini-boss (le Miroir), un premier niveau de finition visuelle et sonore et un carnet minimal. Critère : une personne extérieure y joue 20 à 30 minutes et comprend les règles.
- **Phase 3 : jeu V1.** Les 4 zones V1, les boss, le hub, la sauvegarde, le carnet complet, la fin standard. Critère : le jeu est terminable de bout en bout.
- **Phase 4 : extension.** Zones V2, hybrides, sous-jeux, vraie fin.
- **Phase 5 : finition et sortie.** Équilibrage, accessibilité, traduction, démo, trailer, lancement.

Les durées dépendent de ton temps disponible et du fait d'être seul ou en équipe : à estimer après la tranche verticale.

## 13. Risques et garde-fous

- **Portée trop vaste.** Un metroidvania est énorme. Garde-fou : tranche verticale d'abord, aucune zone V2 avant que la V1 soit jouable.
- **Dispersion des domaines.** Chaque zone a UNE idée forte, pas dix.
- **Style 3D rendu en pixel.** Pipeline coûteux. Garde-fou : démarrer en pixel art 2D.
- **Jeu trop scolaire.** Si le joueur calcule au lieu de comprendre, c'est raté. Garde-fou : test de lisibilité sans explication.
- **Erreurs mathématiques.** Relecture par quelqu'un du domaine.
- **Difficulté injuste.** Vérifier que chaque piège est logique après coup.
- **Animation chronophage.** Concentrer l'effort sur ce qui compte : héros, boss, capacités.

## 14. Décisions tranchées et ouvertes

**Décisions tranchées (v0.2) :**
- Identité de X : **l'Inconnue (`x`)**.
- Plateforme et moteur : **Web / PWA** avec **Phaser 4 + TypeScript + Vite + Vitest** (Neon différé derrière API serverless).
- Style visuel de départ : **géométrique / procédural généré par code** (évolution possible plus tard).
- Équipe et workflow : **Solo + IA (Antigravity)** — l'IA code, génère et valide les salles JSON ; le créateur teste et ajuste le *game feel*.
- Niveau mathématique : **difficulté à 3 couches** (chemin principal 100 % intuitif, profondeur optionnelle par combinaisons de règles, carnet à double lecture + aides d'accessibilité).

**Décisions encore ouvertes \[À TRANCHER\] :**
1. Titre du jeu.
2. Validation finale des 4 zones V1 (proposition : Ruines géométriques, Forêt des suites, Cavernes des probabilités, Cité des fonctions).
3. Organisation exacte de la carte en quadrants autour de l'Origine.

## 15. Prochaine étape concrète

Initialiser le squelette `Phaser 4 + TypeScript + Vite + Vitest` (+ `AGENTS.md` et skills Phaser 4) dans `/home/aurel/GAME`, puis lancer la **Phase 1** : contrôleur de joueur fluide avec terrain en courbe de test, entrées clavier/manette/tactile, et la capacité **Symétrie** sur 3 à 5 salles JSON validées automatiquement.
