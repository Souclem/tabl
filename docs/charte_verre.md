# Charte graphique « verre »

Branche `charte-verre`, depuis le 2026-11-14. Une charte à l'essai : on la
compare à d'autres, chacune sur sa branche, avant d'en retenir une.

**D'où elle vient** : le parcours de publication (caméra, finalisation,
feuilles « Où et quand », « Avec qui »…). Style iOS, des bulles, du verre
dépoli posé sur ce qui défile.

**Où elle s'applique** : les écrans principaux — Fil, Explorer, Tables,
Profil, Notifications — et la création d'un moment. Pas encore : les menus
et feuilles secondaires (réglages, abonnés, commentaires…), qui gardent leur
style tant que la charte n'est pas retenue.

Tout écran principal la respecte. Avant d'ajouter une couleur, une police
ou une forme qui n'est pas ici : en discuter.

## 1. L'ambiance : toujours la nuit

- **Un thème unique** : toute l'app vit dans la nuit, comme la caméra et
  la finalisation. Pas de thème clair à faire ni à maintenir pour cette
  charte, et plus de réglage Apparence dans les réglages
  (`TablApparence.claire` rend toujours `false`).
- Le fond d'un écran principal est `TablFondNuit` : nuit `#06080C`,
  réchauffée en haut à gauche par une lueur brune (`#2E1E10` → `#14100C`).
  Jamais un aplat clair, jamais un fond blanc ou beige.

## 2. Le verre

- **Tout ce qui flotte au-dessus du contenu est en verre**, et le contenu
  défile dessous : barre du haut, barre de navigation, boutons posés sur une
  photo, feuilles.
- La recette, une seule : `flouVerre` (flou 20, couleurs saturées à 1,5)
  puis une teinte nuit `#07111F` — à 36 % (`teinteVerre`) pour une surface
  ou une feuille posée sur une photo, à 46 % pour une barre du haut. Un
  bord ivoire à 12 % (8 % pour le trait sous une barre).
- Les pièces à utiliser, plutôt que d'en refaire :
  - `TablEcranVerre` : un écran principal (fond de nuit, barre de verre de
    64 px sous la zone sûre, corps qui défile dessous et commence à
    `TablEcranVerre.haut(context)`) ;
  - `TablBarreVerre` : une barre de verre seule ;
  - `VerreCamera` : une surface de verre (carte, encadré) ;
  - `TablCadreFeuilleCreation` : une feuille ;
  - `TablBoutonVerre` : un bouton rond de 44 px (icône, pastille dorée) ;
  - `TablBarreNavigation` : la barre du bas.

## 2 bis. Les écrans principaux, un par un

- **Fil** : chaque moment est une grande photo arrondie (28 px,
  proportion 1,25), comme la finalisation. Tout est posé dessus : l'auteur
  et la date dans une capsule de verre en haut, le lieu, la ville, le mot
  entre « » et les impressions en bas à gauche, les gestes (émotion,
  J'aime, commenter, enregistrer) en ronds de verre à droite. Sous la
  photo, seulement qui a aimé et les Instants.
- **Explorer** : tuiles en verre sur la nuit ; le genre se lit au bord
  (ivoire discret : mon cercle ; ivoire franc : j'y suis allé ; verre doré :
  mes proches y retournent). Barre du bas, recherche et en-tête de la
  grille en verre.
- **Profil** : chiffres dans un bloc de verre, rubriques dans une capsule
  de verre où une bulle claire glisse, périodes en pastilles de verre (or
  une fois choisie).
- **Notifications** : chaque section est un groupe de verre arrondi, ses
  lignes séparées d'un trait ivoire à 8 %, comme une liste iOS.
- **Tables** : fond de nuit, l'icône dans un rond de verre.

## 3. Les bulles (formes)

- Boutons et pastilles : capsules (`arrondiBouton`, 999). Boutons ronds :
  44 px.
- Feuilles : 28 px d'arrondi en haut. Photos et cartes : 22 à 28 px.
- Pas d'angle vif, pas de carte opaque pleine posée sur le fond.
- Une liste se lit en lignes (rond à gauche, titre, détail, coche ronde à
  droite : `TablOptionCreation`), séparées par un trait ivoire à 8 %.
- Les choix courts sont des pastilles (`TablPastilleCreation`) ; une liste
  de personnes, une rangée de ronds qui défile de côté
  (`TablRondChoixCreation`).

## 4. La typographie

- **Instrument Sans partout**, embarquée dans l'app (`TablTokens.police`,
  `assets/polices/InstrumentSans-*.ttf`, graisses 400 à 700).
- L'échelle :

  | Rôle | Taille | Graisse | Remarque |
  |---|---|---|---|
  | Titre d'écran | 26 | 600 | interlettrage −0,3 (`titreAffichage`) |
  | Titre de feuille, de section | 17 | 600 | interlettrage −0,17 |
  | Nom (personne, lieu) | 15–17 | 600 | |
  | Corps | 15 | 400 | interligne 1,45 (`corps`) |
  | Détail | 13–13,5 | 400 | ivoire à 60–66 % |
  | Rubrique | 11–12 | 600 | petites capitales (`TablRubriqueCreation`) |

- **Playfair Display seulement pour le logo « Tabl. » et les mots entre
  « »** (`titreSerif`, en italique pour un mot). Nulle part ailleurs.
- Bricolage Grotesque ne reste que dans la Constellation (un ciel, pas un
  écran principal).

## 5. Les couleurs

- Texte : ivoire `#F5F0E8`, à 100 % (titres), 80 %, 66 % (détails), 60 %,
  26 % (éteint).
- Or `#D9AC67` : ce qui est choisi, actif, ou attend (pastille). Jamais
  en grand aplat, sauf le bouton principal d'un parcours (« Publier »).
- Nuit `#07111F` : le texte posé sur l'or.
- Erreur : `#E0685C`.
- Aucune autre couleur d'interface. Les couleurs viennent de
  `TablCouleurs` / `TablTokens`, jamais d'un `Color(0x…)` écrit dans un
  écran.

## 6. Les icônes

- Material, arrondies ou en contour, 19 à 22 px, ivoire ; or quand c'est
  actif ou fait (marque-page gardé).
- Les actions d'un moment : des icônes sans libellé (voir `regles.md`).

## 7. Le texte sur une photo

- Toujours lisible : un voile sombre dégradé derrière la zone de texte
  (comme l'en-tête de la finalisation) et une ombre portée légère
  (flou 10, nuit à 45 %).

## 8. Le mouvement

- 160 à 320 ms, `easeOutCubic` ; `easeOutBack` pour un petit rebond (la
  maison de « Où et quand »). Les changements de contenu passent en fondu,
  les changements de taille en douceur (`AnimatedSize`).
- Rien ne bouge quand le téléphone demande de réduire les animations
  (`MediaQuery.disableAnimationsOf`).

## Avant de livrer un écran

- Fond de nuit, et ce qui flotte est en verre ?
- Une seule police (Instrument Sans), Playfair seulement pour « Tabl. » et
  les « » ?
- Formes en bulle, pas d'angle vif ?
- Couleurs prises dans `TablCouleurs`, l'or réservé au choisi ?
- Lisible sur une photo claire ? Animations coupées si on les réduit ?
