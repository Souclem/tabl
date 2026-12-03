# Charte graphique : Papier · Braise

Branche `charte-verre`, depuis le 2026-11-14. Elle s'applique à **toute
l'app** : écrans principaux, feuilles, formulaires, connexion. Avant
d'ajouter une couleur, une police ou une forme qui n'est pas ici : en
discuter.

## 0. Une seule source : `app/lib/theme/tokens.dart`

Tout le style vit dans ce fichier. Aucun écran ni composant n'écrit une
couleur (`Color(0x…)`, `Colors.white`) ni une marge « à la main » : il lit
un jeton. Un texte prend un style de `TablCouleurs` ; une taille écrite à
la main seulement pour un émoji, le parcours de création (sa propre
échelle, `policeCreation`, réglée d'après le prototype) ou le ciel de la
Constellation.

- **Changer la charte = deux lignes**, dans `TablCharte` :

  ```dart
  static const matiere = TablMatiere.papier;  // ou .nuit
  static const teinte = TablTeinte.braise;    // ou .sauge, .bleu, .mono
  ```

  Un test (`test/widgets/theme_apparence_test.dart`) vérifie que les huit
  combinaisons restent lisibles (contraste ≥ 4,5 pour le texte, les
  détails, l'accent et le texte posé sur l'accent).

- Les quatre étages :

  | Classe | Ce qu'elle contient |
  |---|---|
  | `TablMatiere` | un fond (papier ou nuit) : surfaces, textes, bords, verre, ombres |
  | `TablTeinte` | un accent, avec sa valeur de jour, de nuit et sur photo |
  | `TablCouleurs` | les **rôles** que lisent les écrans : `TablCouleurs.of(context)` |
  | `TablTokens` | espacements, arrondis, tailles, police |
  | `TablSurPhoto` | les constantes de nuit pour ce qui est posé sur une photo |

- Dans un widget : `final c = TablCouleurs.of(context);` puis `c.fond`,
  `c.texte`, `c.accent`, `c.titreEcran`… Jamais le nom d'une couleur.

## 1. Les matières

- **Papier** (la charte actuelle) : fond `#F6F3EE`, cartes blanches
  (`plein`), encre `#1A1714`. Calme, lisible en plein jour, la photo des
  repas ressort.
- **Nuit** : fond `#06080C` réchauffé d'une lueur brune, cartes `#221C17`,
  ivoire `#F5F0E8`.
- **Sur une photo, toujours la nuit**, quelle que soit la charte : caméra,
  finalisation, visionneuse, gestes posés sur la photo d'un moment,
  Constellation (un ciel). Les boutons posés sur une couverture sombre du
  profil aussi. On enveloppe la zone dans
  `TablNuit` (`theme/apparence.dart`) ; `TablNuit(active: …)` se pose en
  permanence et ne s'allume que s'il y a une photo (l'arbre garde sa
  forme). Sur tout un écran : `TablNuit(ecranEntier: true)`, qui passe
  aussi la barre d'état en clair.
- **La barre d'état** (heure, batterie) suit la charte par défaut (posée
  une fois dans `TablApp`) ; seul un écran qui a une raison d'en changer le
  dit (une couverture, la caméra, la nuit).

## 2. Les rôles de couleur

| Rôle | Usage |
|---|---|
| `fond` | le fond d'un écran |
| `plein`, `pleinBas` | une carte, une feuille, un champ |
| `texte` | titres, noms, corps |
| `texteDoux` → `texteDetail` → `texteIndication` → `texteEteint` | du plus au moins important : sous-titre, détail, indication d'un champ, désactivé |
| `bordFort`, `bord`, `bordFin`, `trait` | contours et séparations, du plus visible au plus discret |
| `accent`, `accentPresse`, `surAccent` | le bouton principal et le texte posé dessus |
| `accentTexte` | l'accent en texte ou en icône (lisible sur le fond) |
| `accentSurPhoto` | l'accent posé sur une photo |
| `surTexte` | le texte d'une pastille choisie (fond `texte`) |
| `erreur` | supprimer, retirer, un message d'erreur |
| `verreFond`, `verreNav`, `bordVerre`, `voileHaut` | le verre (voir 4) |

- **L'accent (braise) est rare** : le bouton principal d'un écran, ce qui
  est actif ou fait (marque-page gardé, cloche aimée, point « nouveau »).
  Jamais en grand aplat ailleurs. Un bouton secondaire est plein
  (`TablBouton(secondaire: true)`).
- **Un choix fait** : une pastille passe en `texte` avec `surTexte` (encre
  pleine), ou une bulle pleine glisse dans un segment (façon iOS).

## 3. Formes et espaces

- Espacements : multiples de 4 — `espaceXs` 4, `espaceS` 8, `espaceM` 16,
  `espaceL` 24, `espaceXl` 32, `espaceXxl` 48.
- **Marges** : `margeEcran` (16) pour un écran principal, de l'en-tête au
  contenu ; `margeFeuille` (20) pour une feuille ou un formulaire. Tout
  s'aligne sur elles.
- Arrondis : `arrondiS` 8 (vignette), `arrondiM` 16 (champ, menu),
  `arrondiL` 24 (carte), `arrondiPhoto` 28 (photo d'un moment, haut d'une
  feuille), `arrondiBarre` 32, `arrondiBouton` (capsule).
- Ce qui se touche fait **44 px au moins** : `tailleRond` 44,
  `hauteurBouton` 50, `hauteurControle` 52 (champ), `hauteurPastille` 34
  (dans une zone de 44), une ligne de feuille 56.
- Ombres : `ombreCarte` (posée sur d'autres), `ombreBouton`,
  `ombreFlottant` (photo soulevée).

## 4. Le verre

- **Seulement au-dessus de quelque chose** : une photo, la carte, la
  caméra, ou un contenu qui défile dessous (la barre de navigation, l'en-
  tête du Fil). Sur un fond uni, du verre ne ressemble qu'à une case grise :
  on pose une carte pleine (`TablCartePleine`).
- Pièces : `TablVerre`, `TablBoutonVerre` (rond de 44 px),
  `TablBarreNavigation`, `TablVoileHaut`, `VerreCamera` et
  `TablCadreFeuilleCreation` (la création, de nuit).

## 5. La typographie

- **Instrument Sans partout** (`TablTokens.police`, embarquée, 400 à 700).
- **Playfair Display seulement pour le logo « Tabl. » et les mots entre
  « »** (`c.logo`, `c.mot`). Nulle part ailleurs. Le haut du Fil
  (`c.marque`) et le mot d'une publication du Fil (seul, sans « ») sont
  en Instrument Sans, comme la maquette « Fil 14 ».
- L'échelle, dans `TablCouleurs` :

  | Style | Taille | Usage |
  |---|---|---|
  | `titreAccueil` | 32 | accueil, grand titre d'un formulaire |
  | `titreEcran` | 26 | titre d'un écran, d'une feuille de décision |
  | `lieuPhoto` | 19 | le lieu posé sur une photo |
  | `titreFeuille` | 17 | titre d'une carte, d'un bloc |
  | `bouton` | 16 | libellé d'un bouton |
  | `nom` | 15, 600 | une personne, un lieu, une option |
  | `corps` | 15 | le texte courant |
  | `pastille` | 14 | pastilles, onglets |
  | `detail` | 13 | ce qui précise |
  | `petit` | 12,5 | date, compteur |
  | `rubrique` | 11, capitales | titre de section (`TablTitreSection`) |
  | `saisie`, `saisieIndication` | 16 | le texte d'un champ, son indication |

- **16 px dans un champ de saisie** (`c.saisie`) : en dessous, l'iPhone
  zoome.

## 6. Les pièces partagées

Avant d'en écrire une, regarder `app/lib/widgets/` :

- `TablBouton` (principal ou `secondaire`), `TablBoutonRetour`,
  `TablBoutonVerre` ;
- `TablChampTexte` (formulaire), `TablTheme.champNu(…)` (un champ sans
  cadre, posé dans une pilule ou une barre) ;
- `TablCartePleine`, `TablListeGroupee` (lignes groupées dans une carte,
  séparées d'un trait fin), `TablTitreSection` ;
- `TablFeuilleMenu.ouvrir(…)` (une feuille d'options, rend la valeur
  choisie), `TablLigneFeuille` (une ligne : rond, libellé, détail, et à
  droite un chevron ou un interrupteur), `TablPoigneeFeuille` ;
- `TablEtatVide` (rien à montrer : une phrase, un geste) ;
- `afficherMessage` / `afficherErreur` (une capsule d'encre en haut de
  l'écran, ivoire la nuit), `demanderConfirmation` et `TablDialogue` (une
  carte pleine, les actions l'une sous l'autre, l'action détruisante en
  `erreur`, le refus en dernier) : tout dans `widgets/messages.dart`.

## 7. Icônes, photos, mouvement

- Icônes Material arrondies ou en contour, 18 à 22 px, couleur `texte` ;
  `accentTexte` quand c'est actif ou fait. Les actions d'un moment : des
  icônes sans libellé (voir `regles.md`).
- Le texte sur une photo est toujours lisible : un voile dégradé
  (`TablSurPhoto.voile`) et une ombre (`TablSurPhoto.ombreTexte`).
- 160 à 320 ms, `easeOutCubic` ; rien ne bouge si le téléphone demande de
  réduire les animations (`MediaQuery.disableAnimationsOf`).
- Exception assumée : le ciel de la Constellation est une illustration
  dessinée, avec ses propres couleurs d'étoiles.

## Avant de livrer un écran

- **Exception : la couverture du profil** (ses chiffres) garde le style de
  sa maquette — six palettes, Archivo, Instrument Serif, Geist Mono, les
  drapeaux. Tout est dans `theme/couverture.dart` (`PaletteCouverture`,
  `Drapeau`), jamais ailleurs ; le reste du profil suit la charte.
- **Exception : les encarts du Fil** gardent le style de la maquette
  « Fil 14 » — cartes jaunes, noires ou crème au contour sombre décalé,
  Archivo resserrée et Geist Mono. Tout est dans `theme/encarts_fil.dart`
  (`TablEncartsFil`), jamais ailleurs.
- Aucune couleur ni marge écrite à la main, chaque texte dans un style de
  `TablCouleurs` ? (Tout vient de `tokens.dart`.)
- Aligné sur `margeEcran` ou `margeFeuille`, de haut en bas ?
- L'accent réservé à l'action principale et à ce qui est actif ?
- Du verre seulement au-dessus d'une photo ou d'un contenu qui défile ?
- Lisible si l'on change `TablCharte` (nuit, autre teinte) ?
- Barre d'état lisible ? Cibles de 44 px ? Animations coupées si on les
  réduit ?
