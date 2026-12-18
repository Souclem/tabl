# Décisions produit

Ce que fait chaque partie de l'app, et pourquoi. Ces choix ont été faits par le
propriétaire du projet : avant de toucher une fonctionnalité, lire sa section,
et ne pas revenir sur une décision sans la lui soumettre. Les règles de code
sont dans `docs/regles.md`.

## En attente d'une décision du propriétaire

- **Inscription par e-mail** : la confirmation est exigée, mais l'envoi du
  mail échoue (SMTP par défaut de Supabase). Le compte n'est alors jamais
  créé, et la connexion qui suit répond « mot de passe incorrect ». Deux
  issues : couper « Confirm email » dans le dashboard (recommandé pour la
  bêta) ou un SMTP perso avec un domaine. Le code gère déjà les messages
  d'erreur (`messageErreurAuth`).
- **Carte des tables (2026-12-15)** : le fond à garder (le bouton
  d'essai, en debug, passe de l'un à l'autre : Nappe + Vol de nuit par
  défaut) ; l'ancienne Constellation (`vue_constellation.dart`, son ciel,
  ses premiers pas) n'est plus atteinte : à retirer une fois la vue Moi
  de loin validée ; les mouvements de la maquette (étiquettes qui
  glissent dans leur bulle) pas faits.
- **Fiche d'un restaurant** : les horaires et le site web des maquettes
  attendent leurs données : pas faits (les temps de trajet sont estimés
  depuis le 2026-12-02, voir « L'itinéraire de la fiche »).
- **Premiers pas : les films des bulles** (l'écran tel qu'il sera, en
  petit et animé, fait des vrais composants avec de fausses valeurs) : pas
  encore faits. Ils ont besoin de photos d'exemple dans l'app : un dossier
  d'assets à approuver.
- **Deep linking** (retour dans l'app depuis un e-mail) : pas fait.
- **Partager une vidéo vers Tabl, avec une IA** : une première version
  sans IA ni serveur est faite le 2026-12-07 (voir « Partager une
  publication vers Tabl »). Si elle rate trop souvent, la suite analysée
  le 2026-12-06, comme les apps qui le font déjà (Mapstr, Corner,
  GeoTok, TokSpot, scroll-spot en code ouvert). Leur chaîne, partout la
  même :
  1. **Recevoir** : l'extension de partage (iOS) ou l'« intent » (Android)
     ne donne qu'un lien, jamais la vidéo.
  2. **Lire**, côté serveur : la légende, le tag de lieu, le texte posé sur
     la vidéo, ce qui est dit (transcription), au besoin des images de la
     vidéo. Vérifié le 2026-12-06 : la page publique d'un TikTok, sans
     compte, donne la légende (souvent « 📍 nom, adresse »), le tag de lieu
     (`poi`, parfois la ville seulement), le texte posé à l'écran
     (`stickersOnItem`) et **les sous-titres de TikTok** (ce qui est dit,
     en français, téléchargeables) : ni téléchargement de la vidéo ni
     transcription à faire. Son oEmbed ne donne plus la légende.
     Instagram et Facebook : sans compte, presque rien (oEmbed sans légende
     ni lieu) ; les apps passent par un compte connecté ou un service payant.
  3. **Comprendre** : un modèle d'IA reçoit tout ce texte (et des images
     de la vidéo si le texte ne suffit pas) et rend une liste de lieux (nom,
     adresse, ville, confiance). Les règles seules ratent dès que le nom
     n'est pas écrit en entier ; aucune app sérieuse ne s'en passe.
  4. **Vérifier** : chaque lieu cherché dans un annuaire (Google Places,
     Foursquare, TripAdvisor), du plus précis au plus large (nom + rue +
     ville, puis nom + ville) ; écarté s'il est loin des autres, fermé, ou
     d'un autre nom. Pour Tabl : Foursquare, déjà la source des restaurants.
  5. **Montrer** : le ou les restaurants trouvés (une vidéo en cite souvent
     cinq) ; on coche, « Ajouter à mes envies ».
  Pour Tabl, en plus : une vidéo déjà analysée (même lien, n'importe quel
  compte) ne l'est pas deux fois ; une limite par jour (« pas d'écriture
  sans fin »). Coût : 2 à 3 centimes par nouvelle vidéo en texte seul.
  Attend le propriétaire : la clé de l'IA (`supabase secrets set`), le choix pour
  Instagram (service payant ou capture d'écran), et un essai depuis les
  serveurs de Supabase (TikTok bloque parfois les centres de données).
- **Onglet Tables : « en construction »** (2026-11-14). L'écran des Tables
  (`EcranTables`) est gardé tel quel ; `_tablesEnConstruction` dans
  `ecran_principal.dart` le rallume. Les autres accès aux Tables
  (« On y va ? » sur une fiche, la carte ouverte depuis une Table)
  restent ouverts ; le filtre « Une Table » de l'Explorer et l'audience
  d'un moment par Table ont été retirés (2026-12-07).
- **Annuaire des restaurants : Foursquare ou Google** (2026-12-08 ; voir
  `docs/annuaire_restaurants.md`). Deux mondes séparés, l'interrupteur en
  base est sur Foursquare. Attendent le propriétaire : les conditions de
  Google en Europe (ni nom ni adresse d'un lieu Google sur une carte,
  seul l'identifiant se garde : aujourd'hui l'essai garde nom et adresse
  et les montre sur la carte Mapbox), à trancher avant d'ouvrir au
  public ; un nouveau build pour que les testeurs aient Google ; si
  Google est retenu, la suppression de ce qui est de Foursquare (geste
  du propriétaire).
- Catégories Foursquare : traduites côté app par `libelleCategorie`
  (table de la taxonomie « Dining and Drinking » + adjectif de cuisine pour
  « X Restaurant »). Une catégorie inconnue reste en anglais : compléter la
  table au besoin.

## Langues (2026-12-10, 2026-12-11)

- Tabl parle français, anglais, néerlandais, allemand, espagnol, italien
  et portugais (du Portugal) : la langue du téléphone, l'anglais pour
  toute autre. Le guide : `docs/traduction.md`.
- **La langue se choisit dans Réglages › Langue, et appartient au compte**
  (décision du propriétaire, 2026-12-11) : table `preferences`, lue par
  son seul propriétaire, jamais une colonne de `profils` (tout le monde la
  lit). On la retrouve sur un autre téléphone. Rien de choisi, ou
  « Automatique » : celle du téléphone. Une copie reste sur l'appareil
  (`LangueChoisie`) pour s'ouvrir dans la bonne langue sans réseau ; un
  choix fait hors ligne part à la session suivante. En changer fait
  repartir l'app de son premier écran (`SelonLaLangue`).
- **Le ton est celui d'Instagram dans chaque langue** (le vouvoiement ne
  vaut que pour le français) : « je », « du », « tú », « tu ».
- Une ville s'enregistre en français, quel que soit le téléphone (elle est
  à tout le monde), et se lit dans la langue de chacun : « Anvers »,
  « Antwerpen », « Amberes ».
- Pas encore de langue à plus de deux formes de pluriel (polonais, russe,
  arabe…) : l'app écrit certains nombres à côté d'un mot fixe
  (« 2 visites », « 5 proches »), qu'il faudrait d'abord passer en
  `{n, plural, …}`.

## Sans réseau (2026-12-14)

- **Comme Instagram** : ce qui a été ouvert ces 7 derniers jours (le Fil,
  un profil, une fiche, une liste, les notifications, la carte) reste
  affiché sans réseau, photos de profil comprises. Tirer pour rafraîchir
  ou toute erreur dit alors « Aucune connexion internet » ; la perte du
  réseau aussi, une fois.
- L'app s'ouvre tout de suite sur le compte retenu, sans attendre la
  base, et le réseau qui manque ne déconnecte jamais.

## Social

- **Suivi asymétrique façon Instagram** (`abonnements` : `suiveur_id` →
  `suivi_id`, statut `en_attente`/`accepte`), jamais d'amitié mutuelle.
- **Profil privé par défaut.** Privé : « Tout le monde » = abonnés acceptés.
  Public : tous les utilisateurs, abonnement sans accord. Passer de privé à
  public accepte les demandes en attente.
- **Suggestions d'amis** : raisons dans l'ordre « me suit » > moments
  partagés (tags) > amis en commun (≥ 1). Jamais « mêmes restos »
  (intrusif), pas encore les contacts. Le « ✕ » est définitif et invisible
  pour l'autre. Affichées dans le Feed après la 4e publication, **à chaque
  Feed qui en a** (2026-12-07 : au plus tous les 3 jours, on ne les voyait
  jamais) ; toujours dans un Feed vide ; en haut de l'écran Abonnés. Pas de repli « profils actifs » pour un nouvel inscrit
  sans liens.

## Version minimale (2026-11-25)

- Une version trop ancienne se bloque sur « Mettez Tabl à jour », avec un
  bouton « Mettre à jour » quand un lien est connu. Vérifié au lancement
  et à chaque retour au premier plan, même déconnecté. Sans réseau, rien
  ne change : une app ouverte le reste, une app bloquée aussi.
- Seul compte le numéro de build (le `+N` de `version:` dans le pubspec),
  le même sur iOS et Android.
- Le réglage : la ligne unique de `version_app` (`build_minimal`,
  `lien_ios`, `lien_android`), relevée à la main par le propriétaire.
- Les builds d'avant cette version ne lisent pas cette ligne : pour eux,
  expirer le build dans TestFlight.

## Confidentialité et conditions (2026-12-10)

- L'inscription et l'accueil disent « vous acceptez nos Conditions
  d'utilisation et notre Politique de confidentialité », mais aucun de ces
  textes n'existe encore. Apple et Google exigent une politique de
  confidentialité en ligne (son adresse dans App Store Connect, la Play
  Console et l'app), et Apple des conditions acceptées à l'inscription
  pour une app où les gens publient (« tolérance zéro » des contenus
  choquants, signaler, bloquer).
- Brouillons écrits d'après le code, gardés sur le Mac du propriétaire et
  hors du dépôt public tant qu'il ne les a pas relus :
  `docs/politique_confidentialite.md` et `docs/conditions_utilisation.md` (tolérance zéro, signaler,
  bloquer, réaction de l'équipe sous 24 heures), à relire et compléter
  par le propriétaire (éditeur, contact, région d'hébergement, âge
  minimum, droit applicable), puis à mettre en ligne. Complétés le
  2026-12-17 (hébergement en Irlande, 16 ans, ce que la suppression
  efface), avec leurs versions anglaises (`privacy_policy_en.md`,
  `terms_en.md`, hors dépôt aussi). Les mentions de l'accueil et de
  l'inscription et deux lignes des Réglages sont prêtes : elles
  deviennent des liens dès que leurs adresses sont dans `LiensLegaux`
  (`TablPhraseAvecLiens`). Ce que demandent les stores, réponses et
  textes : `docs/publication_stores.md`.
- **16 ans au moins** (choix du propriétaire, 2026-12-17 : valable dans
  toute l'Union européenne sans accord des parents) : une case « J'ai 16
  ans ou plus » à l'inscription par e-mail et au choix du pseudo après
  Apple ou Google (`Validation.ageMinimum`) ; sans elle, pas de compte.
  Rien n'est gardé en base.
- **Déclarations d'iOS** (2026-12-17) : la position approximative
  (`LocationAccuracy.medium`, envoyée à Google et Mapbox pour chercher
  autour de soi) est déclarée dans `PrivacyInfo.xcprivacy`. Les textes
  « Always » de la position restent dans `Info.plist` bien que l'app ne
  demande que « pendant l'utilisation » : le code de geolocator y fait
  référence, et App Store Connect refuse un build où ils manquent
  (ITMS-90683). Playfair se télécharge encore chez Google à l'affichage
  (`google_fonts`) : à embarquer dans l'app (il manque le fichier de
  l'italique, à télécharger avec l'accord du propriétaire).
- La réaction sous 24 heures (2026-12-17) : chaque signalement envoie un
  e-mail à l'équipe (propriété `ALERTES` de la feuille,
  `scripts/feuille_retours.gs`, à redéployer), et `scripts/moderer.py`
  (geste du propriétaire) retire un moment ou un commentaire par son
  identifiant, fichiers compris, ou suspend un compte (`ban_duration` de
  Supabase Auth ; ce qu'il a publié reste, à retirer à part). Sans
  `--appliquer`, il ne fait que dire ce qui partirait. Pas de filtre
  automatique des mots : à décider (risque de refuser des mots de
  cuisine).

## Signaler et bloquer (2026-11-25)

Exigé par Apple (règle 1.2) pour une app où les utilisateurs publient.

- **Signaler** : « ⋯ » sur la publication d'un autre, « Signaler » sous son
  commentaire, « ⋯ » sur son profil. Un motif (cinq choix), puis c'est un
  message d'« Aide et contact » de type `signalement` : même table
  `retours`, même feuille de l'équipe, avec l'objet signalé, son id et un
  extrait (`texteSignalement`). Pas de table à part.
- **Bloquer** : « Bloquer … » dans le « ⋯ » d'une publication, ou
  « Bloquer » dans celui du profil, après confirmation. Coupe tout dans les
  deux sens : moments et photos, commentaires et j'aime (même sous les
  moments des autres), demandes d'avis, suivre, taguer, suggestions. Les
  abonnements mutuels sont retirés, personne n'est averti. Son profil dit
  « Compte bloqué », avec « Débloquer » ; débloquer ne rend pas les
  abonnements.
- **Comptes bloqués** (2026-12-10) : Réglages → « Comptes bloqués », la
  liste du plus récent au plus ancien, « Débloquer » après confirmation ;
  toucher un compte ouvre son profil (« Compte bloqué »).
- Les listes publiques suivent le blocage (`peut_voir_liste`,
  20261125080000_listes_bloquees.sql). Pas encore : les Tables, mises de
  côté.

## Publier un moment

- **Un brouillon local, plusieurs photos** : chaque photo prise ou importée
  s'ajoute, à la suite, au brouillon ouvert dans la caméra, quelle que soit
  sa date (pas de regroupement automatique par heure : un deuxième import
  ne remplace jamais les photos déjà là). On en retire une avec le ×.
  La publication passe ensuite par la cloche. Parcours : création → cloche
  (`ParcoursCreation`).
  **La création tient sur un seul écran, posée sur le viseur (2026-11-24,
  `EcranFinalisation.camera`)** : plus de « Continuer » ni de page qui
  monte, rien ne glisse par-dessus la caméra. En haut, **une flèche de
  retour** à gauche (2026-12-06, à la place de « Plus tard », pas clair ;
  le brouillon reste gardé), **le flash au milieu** (2026-12-04, comme l'appareil photo de
  l'iPhone) ; à droite, « Qui peut voir » : une icône seule
  (2026-12-03, comme Facebook), le globe pour « Tout le monde », le
  cadenas en accent pour une audience choisie ; le détail est dans la
  feuille.
  Sous la flèche, le lieu proposé (dès l'ouverture, d'après la position
  du téléphone ; d'après la photo quand la première est importée) et le
  mot ; **la date à droite, sous « Qui peut voir »** (2026-12-07, sur la
  ligne du lieu, qui se réduit pour elle). **Elle ne se change qu'en la
  touchant** (2026-12-07) : la feuille « Quand était-ce ? », le jour et
  le repas, jamais l'heure exacte ; plus dans « Où et quand ». Le rail à droite (Ajouter un mot, Ce qui ressort, Avec qui, La
  recette chez soi). Les emojis en petit au-dessus du déclencheur, sans
  « Comment c'était ? » : ils grossissent sous le doigt comme le Dock d'un
  Mac et disent leur nom, relâcher choisit. La rangée du déclencheur : la
  pile qui ouvre l'éventail à gauche (dès la première photo), le
  déclencheur au centre, **« Publier » à droite**, à la place de
  « Continuer ». L'éventail ouvert (ou une photo agrandie), le lieu, le
  rail et les emojis s'effacent le temps du tri. Le brouillon naît à la
  première photo : ce qui est choisi avant y est écrit à ce moment-là.
  **« Modifier » change tout (2026-12-06)**, sur un moment comme sur un
  souvenir : le lieu, le mot, l'émotion, avec qui, ce qui ressort, les
  étoiles, qui peut voir, **la date** (on la touche dans l'en-tête : la
  feuille « Quand était-ce ? ») et **les photos**. Les photos retirées
  quittent le stockage. Seule sa place dans le Fil ne bouge pas. **La
  recette aussi (2026-12-07)** : elle revient dans le rail, se change,
  s'ajoute ou se retire.
  **Et par exactement le même écran que la création (2026-12-07)** : la
  caméra, les photos du moment dans la pile (on en prend, en importe, en
  retire, les range dans l'éventail, comme à la création ; il en faut
  une au moins, sauf un souvenir publié sans photo), la flèche de
  retour, et « Enregistrer » à la place de « Publier ». Plus de page à
  part sur les photos.
  **Revenir en arrière d'un glissement depuis le bord gauche (2026-12-07,
  le geste de l'iPhone)** : la caméra arrive de la droite et repart comme
  une page de l'iPhone, comme la flèche (le brouillon gardé, le même
  message). Seulement depuis le bord : ailleurs, glisser reste aux
  emojis, à l'objectif, à l'éventail.
  **Le viseur, comme sur Instagram (2026-11-30)** : l'image n'occupe plus
  tout l'écran ; elle est arrondie, du haut de l'écran jusqu'à une bande
  noire en bas, et le déclencheur est dans l'image. Dans la bande : au
  centre, le grand angle (« 0,5 » / « 1× », comme l'appareil photo de
  l'iPhone, seulement si le téléphone en a un) : on touche un objectif,
  ou **on glisse de l'un à l'autre sous la bulle de verre de la barre**
  (2026-12-07), l'objectif lâché est choisi ; à droite, retourner la
  caméra (selfie) ; **à gauche, en symétrie, vos photos** (2026-12-07 ;
  une icône seule, sans le mot « Importer », de même dans l'éventail),
  toujours là, même caméra refusée. En selfie, ni grand angle ni flash. Chaque ouverture de
  la caméra repart sur l'objectif principal (on photographie l'assiette).
  Plus de feuille « Photos du moment » ni d'étape « Choisir les photos » :
  le tri se fait dans l'éventail (× sur une photo), et « Publier » demande
  une à dix photos ; toutes les photos du brouillon sont publiées.
- **« + » et les brouillons (2026-11-25)** : « + » ouvre toujours
  directement la caméra, pour rester instantané. Les brouillons sont dans
  la caméra : tant que le nouveau moment n'a pas de photo, « Publier »
  laisse sa place à « Brouillons » (en verre, leur nombre dans une
  pastille d'accent) ; dès la première photo, « Publier » revient. Le
  toucher ouvre la feuille « Brouillons » par-dessus la caméra (le plus
  récent d'abord ; la corbeille d'une ligne le supprime après
  confirmation ; pas de « Nouveau moment », on en commence déjà un).
  Reprendre un brouillon remplace le nouveau moment sur la même caméra,
  sans la rouvrir. Le bouton ne déborde jamais sur le déclencheur.
  **Plus de page entre « + » et la caméra, ni de limite (2026-12-02)** :
  même avec trois brouillons ou plus, « + » ouvre la caméra (la limite de
  trois faisait encore apparaître la feuille) ; aucun brouillon n'est
  effacé d'office. Si les brouillons ne peuvent pas être lus, la caméra
  s'ouvre quand même. Un
  moment qui attend d'être envoyé (« Envoyer dès que possible ») n'est pas
  proposé.
- **Dix photos au plus par moment** : la caméra laisse en prendre
  davantage, mais « Publier » est grisé au-delà de 10 ; le toucher vibre et
  dit combien en retirer. Le compteur, au-dessus des emojis, le dit aussi
  (« 13 photos · retirez-en 3 pour publier »).
- **Éventail de la caméra** : les photos dans l'ordre de publication (la
  première en haut de l'arc ; au-delà de six, les six dernières). Toucher
  une photo l'agrandit, le × la supprime ; la glisser (tout de suite, ou
  après un appui long) la soulève : on la pose à une autre place (les
  autres s'écartent) ou dans la corbeille.
- **Finalisation** : sur le viseur, restaurant proposé d'après les photos
  localisées sinon la position du téléphone (« à 40 m de vous »), **émotion
  à 5 visages obligatoire**, options en lignes (Avec qui ?, Où et quand,
  Ajouter un mot), « Qui peut voir ». **Les étoiles sont facultatives** et ne
  sont jamais agrégées (pas de moyenne : la note d'un moment est celle de
  son émotion, voir plus bas). **« Publier »
  ne fait que publier** (2026-11-14) : il reste grisé tant qu'il manque le
  lieu, l'émotion ou une photo, et le toucher fait respirer ce qui manque
  (la ligne du lieu, la rangée d'émotions ; sans photo, un message). Il n'ouvre jamais « Où et quand » : le lieu
  se choisit en touchant son nom, en haut à gauche.
- **Où l'on a mangé** (2026-11-14, « la maison discrète ») — décision née
  d'une fuite : un « chez moi » saisi comme restaurant recevait la position
  du téléphone et plaçait le domicile sur la carte des abonnés.
  - **Seul un lieu ouvert au public a une position.** Chez moi, chez
    quelqu'un, ailleurs : un lieu personnel (`restaurants.prive`, avec
    `genre` `domicile` / `chez` / `ailleurs`), sans adresse ni position —
    la contrainte `lieu_personnel_sans_adresse` le garantit en base.
    Jamais la position du téléphone sur un lieu ; un restaurant pas dans
    Tabl n'a de position que si l'on place soi-même son épingle sur une
    carte (« Ce lieu sera visible sur la carte par vos abonnés »), qui part
    de l'endroit des photos. Sans épingle, il n'est sur aucune carte.
  - **La feuille « Où et quand »** : le restaurant d'abord, la majorité des
    cas. **Elle s'ouvre à mi-hauteur des deux côtés** (2026-12-07) ;
    côté restaurant, on la tire vers le haut pour voir plus de la liste ;
    côté maison, elle reste à mi-hauteur. **Toucher un restaurant ferme
    aussitôt**, sans attendre la base (le lieu s'enregistre derrière). Le plus probable (photos, sinon position du téléphone, qui ne sert
    qu'à trier) est **déjà coché, sans question** (plus de « Étiez-vous
    chez X ? » ni de pastille « à confirmer »). **Plus de « OK »
    (2026-12-04)** : toucher un restaurant (liste, recherche, carte,
    « Ajouter ») le choisit et ferme la feuille aussitôt, comme une
    suggestion côté maison ou « OK » du clavier dans « Chez qui, ou
    où ? » ; le moment du repas change sans fermer. Fermée autrement
    (glissée, touchée à côté), elle garde ce qui a changé (le repas, un
    lieu écrit valable, un « Pas dans Tabl » complet). La
    liste va jusqu'à 20 restaurants autour des photos et défile, le moment
    du repas restant fixe en bas. La maison s'anime (petit rebond, listes
    en fondu). **Tout se passe dans la feuille** (2026-11-14) :
    la recherche cherche au fil de la frappe sans ouvrir d'autre feuille,
    et « Pas dans Tabl ? Ajoutez-le » s'écrit sur place (nom déjà repris
    de la recherche, ville, « Placer sur la carte » pour l'épingle). À
    droite de la recherche, **une maison** : touchée, le verre se
    réchauffe et la maison prend l'accent, sans texte d'explication.
    **Entre la recherche et la maison, une carte** (2026-12-03, maquette
    « A ») : un rond cerclé d'accent, côté restaurants seulement. Il montre
    la même carte que « Quel restaurant ? » (`CarteChoixRestaurant`) : les
    restaurants près des photos, puis ceux de la zone regardée. **Dans la
    feuille, à la place de la liste** (2026-12-08, demande du
    propriétaire) : pas d'autre page ; la recherche reste au-dessus, la
    feuille monte, la carte la remplit sans la faire défiler, et le rond
    passe plein d'accent. Le retoucher, ou écrire, ramène la liste.
    **La recherche trouve aussi une ville, un quartier, une adresse**
    (2026-12-08) : sous les restaurants, « Voir sur la carte » (le
    géocodage de la carte, `rechercheEndroit`, trois au plus) ; touché,
    la carte s'y ouvre (une ville au zoom 13,5, un quartier 15, une rue
    17). Le champ dit « Restaurant ou ville ». **« Pas dans Tabl ?
    Ajoutez-le » en tête** de la liste (2026-12-08), avant les
    restaurants. **Aux
    couleurs de la charte (2026-12-04)** : un point de l'accent cerclé de
    papier, le nom centré dans une pastille de papier au-dessus, les
    groupes en bulles de l'accent ; celui qu'on touche passe à l'accent,
    comme une pastille choisie (plus de noir et blanc, et le texte n'est
    plus collé au bas de sa pastille — les notes de l'Explorer non plus).
    On en touche un, « Choisir ce restaurant » : c'est le lieu, « Où et
    quand » se ferme. **Son aperçu est celui de l'Explorer**
    (2026-12-07, maquette 40a) : la même carte blanche qui flotte, le même
    nom, le même bouton d'encre en pilule (`TablBoutonApercu`). **Elle arrive en douceur** : la
    feuille monte (420 ms), la carte n'est créée qu'une fois la feuille
    posée (créée pendant, elle figeait l'écran et la feuille sautait en
    haut), puis elle apparaît en fondu en descendant d'un cran vers le
    zoom 17 ; de la liste à la carte, un fondu (dans « Où et quand », la
    carte attend aussi que la feuille ait fini de monter).
    **Toujours blanche**, même l'app en sombre (2026-12-03), comme
    la carte où l'on place l'épingle. **Chargée comme l'Explorer** (2026-12-03) : la zone
    regardée, élargie de moitié, en une demande (`lieux_zone`),
    redemandée seulement quand on en sort ou qu'on change de cran de
    zoom ; chaque réponse remplace la précédente. **Les lieux serrés en
    bulles chiffrées**, comptées par la base (l'app ne charge jamais
    tout : ~100 lignes par demande, ~25 ms) : des cases de ~96 points
    d'écran, posées sur la Terre (un groupe ne bouge pas quand on
    déplace la carte) ; plus de deux lieux dans une case, une bulle ; on
    la touche, la carte se rapproche de deux crans et la base redécoupe.
    S'ouvre au zoom 17 ; en deçà du zoom 13, rien n'est demandé
    (« Rapprochez-vous » : Bruxelles au zoom 12, 860 ms). Elle part de
    l'endroit des photos, sinon de là où l'on est (attendu un instant si
    le téléphone ne l'a pas encore), sinon du restaurant choisi. Un
    bouton retour en haut à gauche (la carte prend les gestes de la
    feuille), comme sur la carte où l'on place l'épingle. Logique dans
    `services/carte/choix_sur_carte.dart`, testée sans carte.
    **Un seul champ, « Chez qui, ou où ? » (2026-11-25)** : on y écrit le
    lieu, ou une suggestion l'écrit. Suggestions : une **rangée de ronds
    qui défile de côté** (Chez moi, toutes les personnes que l'on suit —
    photo et pseudo, celles qui étaient à table d'abord —, mes « chez »),
    puis des pastilles (Pique-nique, Au travail, En voyage, Une fête, mes
    autres lieux), sans titre. Toucher écrit « Chez moi », « Chez
    @martin », « Chez Mamie », « Pique-nique » (et ferme la feuille,
    2026-12-04) ; écrire filtre les suggestions. Ce qui est écrit devient le lieu : « Chez @pseudo » de
    quelqu'un qu'on suit = lui ; « Chez … » = quelqu'un hors Tabl ; le
    reste = ailleurs (« Au bord du lac »). Plus de « Chez… », d'« Autre »
    ni de rubrique « Chez personne ». Vider le champ revient au
    restaurant. La feuille garde sa hauteur quel que soit le nombre
    d'abonnements : les pastilles et le moment du repas (en pied, toujours
    visible) restent à l'écran. Le bureau est « ailleurs »
    exprès : un lieu de travail répété est aussi sensible qu'un domicile.
  - **Chez moi** se lit « Chez vous » pour soi, « Chez Léa » (le
    pseudo de l'auteur) pour les autres.
  - **Chez quelqu'un de Tabl** : lié à son profil, jamais à une adresse
    (`restaurants.hote_id`, seulement quelqu'un qu'on suit). L'hôte est
    coché d'office dans « Avec qui » (décochable ; comme un tag, ça
    n'élargit pas l'audience), prévenu dans ses notifications (« X a publié
    un moment chez vous », si le moment lui est visible) et peut **retirer
    son nom** (menu « ⋯ ») : le lieu redevient « Chez quelqu'un ». Sur le
    Fil, sa photo à la place de l'épingle ; toucher le lieu ouvre son
    profil. Hors restaurant sans hôte : une maison, jamais l'épingle
    (l'épingle veut dire « sur la carte »).
  - En-tête de la finalisation : sans lieu, « Où étiez-vous ? » en
    pointillé ; sinon le lieu (épingle, maison ou photo de l'hôte) et un
    chevron.
  - Pas encore (proposés, pas demandés) : « à emporter / livré » ; ne rien
    cocher d'office quand aucun restaurant n'est à moins de 80 m ;
    « Chez vous ? » retenu sur le téléphone ; demander « C'est chez
    quelqu'un ? » quand un restaurant saisi à la main s'appelle « chez… »,
    « maison »… ; la notification push de « chez vous » (seulement dans
    l'écran des notifications pour l'instant).
- **Rappels de brouillon** : un brouillon pas encore publié envoie une
  notification 2 h puis 5 h après sa dernière modification (« Votre moment
  chez … »). Programmés quand l'app passe en arrière-plan, retirés quand
  elle revient : ils ne sonnent jamais app ouverte. Annulés dès que le
  moment part (cloche, « Envoyer dès que possible ») ou est publié. Le
  toucher rouvre ce brouillon dans la caméra (« + » s'il n'existe plus).
  Sans paquet : notifications locales iOS par le canal
  natif `tabl/notifications` (`AppDelegate.swift`) — iPhone seulement,
  comme les notifications push.
- **À la maison, d'autres étoiles (2026-11-24)** : chez soi ou chez
  quelqu'un, « Ce qui ressort » propose **La cuisine, Présentation,
  Ambiance** (ni service, ni lieu, ni qualité-prix) ; au restaurant (et
  « ailleurs »), les cinq habituelles. Seules celles du lieu choisi sont
  envoyées (`categoriesEtoilesPour`).
- **Plats notés** (« Ce qui ressort ») : en plus des cinq catégories, on
  écrit le nom d'un plat (ou d'un vin…) et on le note, **cinq au plus** par
  moment, 40 caractères chacun. Un plat écrit sans toucher « Ajouter » est
  gardé à la fermeture. En base : `souvenirs.notes` →
  `{"cuisine": 4, "plats": [{"nom": "Risotto", "note": 5}]}` (seuls les
  plats notés sont envoyés). Jamais agrégés non plus.
- **Style des commandes de création** (caméra, finalisation, feuille
  « Brouillons ») : celui du prototype « Création V5 ». Police Instrument
  Sans ; bouton principal en pilule de 50 px, à sa largeur.
  **Rien ne cache la photo (2026-11-30, comme Instagram)** : ce qui est
  posé sur le viseur n'a pas de fond, seulement le texte et l'icône, avec
  une ombre pour les lire — le rail (« Aa », étincelle, silhouettes),
  la flèche de retour, le flash, l’audience, les emojis (le choisi
  cerclé d'accent), le pointillé de « Où étiez-vous ? ». Gardent un fond :
  « Publier » (et « Brouillons » à sa place), le déclencheur, les
  messages furtifs. La
  feuille « Brouillons » est toujours sombre, comme la caméra.
- **En-tête et feuilles de la finalisation**, même prototype, sans les
  traits de progression en haut (ça ferait « story » : on publie). En haut,
  sous la flèche de retour : le lieu (voir « Où l'on a mangé »), le moment du
  repas, puis le mot en italique — rien quand il n'y a pas de mot, le rail le propose
  (sa barre dit « Décrivez votre expérience… », 2026-12-07). Les
  feuilles « Où et quand », « Ce qui ressort » (« facultatif »), « Avec
  qui » sont en verre sombre : titre court, rubriques en petites capitales,
  lignes à case ronde, bouton en bas à droite (« OK » ; « Passer » ou
  « Valider » pour les étoiles). Verre du prototype : flou 20, couleurs
  saturées, teinte nuit à 36 % — la photo se voit à travers (teinte chaude
  côté maison d'« Où et quand »). Le moment du repas : « Petit-déjeuner » (`matin`, 5 h –
  10 h), « Déjeuner » (`midi`), « Dîner » (`soir`), comme l'en-tête ; pas
  de goûter (non demandé). Le filtre « moment » d'Explorer propose les trois
  (petit-déjeuner ajouté le 2026-11-17). « Ajouter un mot » est une barre posée sur le
  clavier. Une photo supprimée dit seulement « Photo supprimée » avec
  « Annuler » : aucune corbeille n'est montrée, on ne promet donc pas de la
  récupérer plus tard.
- **Ordre du Feed et du profil** : les moments arrivent du plus récemment
  publié au plus ancien (`cree_le`), pas par date du repas : un repas
  ancien (photos de 2009) publié aujourd'hui doit apparaître tout de suite.
  Le journal du profil le range ensuite sous le mois du repas.
- **Publication en deux temps** : le moment est d'abord envoyé invisible
  (brouillon côté base), puis publié d'un coup (commit) une fois toutes les
  photos arrivées. Un envoi interrompu ne montre jamais un moment à moitié.
- **Reprise après fermeture** : fermer la caméra, la flèche de retour ou quitter
  l'app garde le brouillon ; « + » le retrouve. Un envoi en attente repart
  dès que possible (au lancement de l'app ou à son retour au premier plan) :
  publier marche sans réseau.
- **Brouillon ouvert (2026-11-17)** : tant qu'on est dans la caméra ou la
  finalisation d'un brouillon, il est « ouvert » (repère sur le téléphone,
  avec l'étape). L'app fermée là, elle se rouvre directement dessus, à la
  même étape : le premier réflexe en revenant est de terminer le moment.
  Sorti du parcours (fermer, la flèche de retour, publié), il redevient un
  brouillon comme les autres et l'app s'ouvre normalement. Un point
  d'accent sur le « + » dit qu'un moment commencé attend d'être terminé.
- **Pendant la cloche** (2026-11-14) : ni « Modifier » ni « Annuler ».
  Une fois « Publier » touché, la publication va au bout ; les boutons
  n'apparaissent qu'en cas d'échec ou sans réseau (Garder en brouillon,
  Réessayer, Envoyer dès que possible).
- **Après la cloche** (`suiteApresCloche`, câblé dans `EcranPrincipal`) :
  publié ou déjà publié → retour au Fil, rechargé de zéro, le nouveau moment
  en haut, sans message ; brouillon incomplet → on reste sur la
  finalisation ;
  annulé, gardé en brouillon, en attente → rien ne change (on reste sur
  l'onglet d'où l'on est parti) et un message discret dit que le moment est
  gardé sur le téléphone (il n'y a pas encore de bandeau de brouillon dans
  le Fil). Si des Tables n'ont pas pu être associées, le moment est publié
  et un message discret le dit. Pas encore : la puce « n-ième fois ici »
  (rien ne la définit : ni texte, ni règle de comptage).
- **Modifier** (menu « ⋯ ») : rouvre la caméra et la finalisation,
  préremplies, sans la cloche ; tout s'y change, souvenirs compris (voir
  la section Publier). **Plus de « Qui peut voir » dans le menu**
  (2026-12-07) : il se change dans « Modifier ».
- Pas encore : « Sans photo », import de photos de plus de 24 h.
- **La recette** (2026-11-24) : un repas fait chez soi ou chez quelqu'un
  (jamais au restaurant, ni « ailleurs ») peut porter sa recette, en
  photos (**six au plus**, 2026-12-07 ; la base en accepte douze), en
  texte (4 000 caractères au plus), ou les deux. Sa feuille ne dit plus
  « facultatif ». Les photos défilent de côté, chacune se retire (×) ;
  touchées, elles s'ouvrent **en grand, zoomables** (deux doigts, ou
  double-tap pour ×3), et l'on passe de l'une à l'autre en glissant
  (`TablVisionneuseZoom`), à la création comme dans le Fil.
  `recettes.photos` les garde toutes ; `photo_url` reste la première,
  pour les versions installées. Pas encore : lire le texte d'une photo de
  recette (il faudrait un paquet de reconnaissance de texte, Apple Vision
  ou ML Kit, à approuver). À la création,
  une bulle « La recette » de plus dans le rail, sous « Avec qui » ; elle
  n'apparaît qu'avec un lieu chez soi ou chez quelqu'un. Changer de lieu
  pour un restaurant la garde au brouillon mais ne l'envoie pas. Dans le
  Feed et sur les profils : une pastille de verre « Recette » en bas à
  droite de la photo, qui ouvre la recette dans une feuille. La photo de
  la recette se voit de qui voit le moment, sans métadonnées, comme les
  autres. **Table à part** (`recettes`, une ligne par moment, sa propre
  clé et ses propres droits), jamais des colonnes de `souvenirs` : pour
  pouvoir gérer les recettes indépendamment du moment plus tard. Elle part
  avec le moment. Elle se change en modifiant le moment (2026-12-07).
- **Qui peut voir ?** : une feuille, jamais une page, **refaite le
  2026-12-07** dans le verre des feuilles de la création. Trois choix :
  Tout le monde (sans « visible par N personnes ») / Seulement… / Tout
  le monde sauf… — **des personnes seulement, plus de Tables** (les
  audiences de Table déjà publiées restent valables). Les personnes se
  choisissent comme dans « Avec qui » : une recherche, des photos ; les
  choisies en tête (« Peuvent voir », « Ne verront pas ») à la
  réouverture ou quand la recherche change, jamais sous le doigt.
  **Une personne identifiée voit toujours le moment** (2026-12-07, demandé
  par le propriétaire, remplace « le tag n'élargit jamais l'audience ») :
  quelle que soit l'audience, « Seulement… » sans elle, exclue, profil
  privé qu'elle ne suit pas ; jamais à travers un blocage, jamais un
  brouillon. Dans la feuille, sa ligne dit « Identifié · voit le moment »,
  cochée en « Seulement… », jamais exclue en « Tout le monde sauf… », et
  ne se touche pas ; un « Seulement… » qui n'a qu'elle s'enregistre. La
  base le lit à chaque fois (`peut_voir_souvenir`, et le moment est
  candidat dans son Fil même si elle ne suit pas l'auteur) : rien n'est
  recopié dans l'audience, donc retirer le tag (ou « Retirer mon tag »)
  la rend à l'audience choisie, quels que soient les allers-retours.
- **Avec qui** (2026-11-25) : cocher quelqu'un le laisse à sa place
  (2026-12-07, comme WhatsApp ou Instagram) ; les cochés passent en tête
  (« Avec vous ») quand la recherche change ou qu'on rouvre la feuille.
  20 personnes au plus (« 20 au plus » à côté
  du titre, toucher une 21ᵉ vibre ; la base en accepte 30). La personne
  taguée peut s'en retirer : « Retirer mon tag » dans le « ⋯ » du moment,
  sans confirmation (seul l'auteur peut la retaguer).

## Souvenirs (repas passés)

- Même table que les moments (`souvenirs.est_souvenir`). **Jamais dans le
  Feed** (filtré par `feed()`, pas par la RLS) ; visibles sur le profil, la
  carte et la page du restaurant.
- **Pas de souvenir sans photo** ; jusqu'à 10 photos ; mois + année suffisent
  (`jour_connu = false`).
- La photo est au cœur : choisir des photos → aperçu en grand → préremplissage
  (restaurant le plus proche avec sa distance, jour et moment de la 1re
  photo). Pas de « Lequel de ces restaurants ? » : on propose le plus proche,
  modifiable d'un toucher.
- Plusieurs endroits sur les photos : on retient le groupe le plus fourni
  (photos à < 150 m), à égalité celui de la plus ancienne photo.
- **Import de plusieurs repas** : ≤ 60 photos ; même repas si < 3 h et
  < 300 m ; revue repas par repas ; empreinte = métadonnées d'origine, jamais
  l'image.
- **Lieux personnels** (chez soi, chez un ami) : le nom se lit sur les
  souvenirs, jamais d'adresse ni de position ; absents des cartes et de la
  recherche des autres, sans page restaurant. Mêmes règles que pour un
  moment (voir « Où l'on a mangé ») ; l'ajout d'un souvenir passe encore
  par « Quel restaurant ? » (« Créer un lieu personnel »), pas par la
  maison.

## Feed

- **Retoucher l'onglet du Fil** quand il est déjà ouvert le ramène tout en
  haut, comme sur Instagram (2026-12-07).

- **Commentaires façon Instagram** : feuille par-dessus le Feed, réponses sur
  un seul niveau (répondre à une réponse = même fil + « @pseudo »), repliées
  sous « Voir les N réponses ». J'aime un commentaire = un cœur
  (2026-12-02, à la place de la cloche en petit).
- **« A aimé »** : les visages de tous ceux qui ont aimé, le mien d'abord
  quand j'aime, puis les personnes que je suis, 3 au plus.
- **Plusieurs photos** : compteur « 1/3 » en haut à droite + points sous la
  photo (sur la photo, ils étaient invisibles).
- **Une publication (2026-11-30, maquette « Fil 14 » à reproduire à
  l'identique)** : la photo en haut ; dessus, à gauche, **l'auteur et le
  mois** dans une pilule (« Julie nov. 2026 », jamais le jour) ; à
  droite, **le ressenti** et le « ⋯ » (absent de la maquette, gardé :
  signaler et bloquer, modifier sur les siens). **Les trois à la même
  hauteur (44 px) et du même verre** (2026-12-02) : la pilule de
  l'auteur, celle du ressenti (un rond quand il n'a que son émoji), le
  rond du « ⋯ » ; en bas à
  droite, « Recette » quand il y en a une. **Toucher la tête de l'auteur
  ouvre son profil** ; sur sa propre publication (ou soi dans « Qui était
  là »), l'onglet Profil.
  Tout le reste dans **l'étiquette blanche (2026-12-07, maquette
  « Nouvelle étiquette de publication »)**, qui mord de 46 pt sur le bas
  de la photo, presque de sa largeur (tout dans `theme/etiquette.dart`) :
  **le nom du lieu centré, en petites capitales espacées**, un chevron
  (il ouvre la fiche ; la maison ou la tête de l'hôte devant, hors
  restaurant), **le signet en haut à droite** (absent sur son propre
  profil) ; dessous **la ville seule**, avec son épingle, qui ouvre
  **le restaurant sur la carte de l'Explorer**, en page, son étiquette
  en avant (2026-12-07 ; plus l'itinéraire, plus la cuisine ; rien hors
  restaurant). Sous un trait
  fin : à gauche **la capsule des réactions** (voir plus bas), à droite
  **la bulle et le nombre de commentaires**. **Ceux qui étaient là sont
  sur la photo, en bas à gauche** (2026-12-07) : leurs petites têtes qui
  se chevauchent (trois, puis « +N ») ; les toucher ouvre « Qui était
  là ». Puis **le mot, comme un
  premier commentaire** : le pseudo de l'auteur en gras devant, coupé à
  deux lignes par « … plus » (le toucher le déplie) ; puis **les deux
  derniers commentaires**, le pseudo en gras, en entier, sans têtes ni
  « Voir les N commentaires », chacun avec son cœur à droite, qu'on aime
  sur place (`aimerCommentaire`, optimiste) ; les toucher ouvre la
  feuille. Rien à zéro. **Derrière la photo, son halo** : la même photo,
  floutée et plus saturée, qui déborde un peu sur les côtés et s'estompe
  en haut et en bas ; en faisant défiler les photos d'un moment, il passe
  à la suivante en fondu. La photo et ses pilules ne changent pas.
- **Le ressenti en haut à droite de la photo (2026-11-30)** : **plus de
  note globale**. L'émoji de l'émotion de l'auteur (obligatoire, donc
  toujours là) dans une pilule de verre sombre, et à côté (sur la même
  ligne depuis le 2026-12-02) la
  combientième fois l'auteur mange là (**« 1ʳᵉ fois »**, « 2ᵉ fois »,
  « 10ᵉ fois » — compté parmi ses moments publiés que je peux voir, la
  RLS ne laisse rien deviner des autres ; rien hors restaurant), suivie
  du signe ≡ quand des étoiles ont été données. **Le toucher déplie le
  détail des notes** sous lui, sur la photo (« Notes de Léa » : chaque
  catégorie puis chaque plat, ses étoiles et sa note, telles que
  données, sans moyenne) ; le toucher encore le replie. Aucune étoile :
  ni signe ni détail. (Remplace la note « 4 ★ » et sa couronne du
  2026-11-24 ; la fiche d'un restaurant garde « 4 ★ » sur ses cartes.)
- **Réagir avec un émoji (2026-11-30)** : le j'aime d'un moment devient
  **un émoji parmi six, 😋 😍 🔥 🤤 👏 😂** (`emojisReaction`), un par
  personne. **La capsule de l'étiquette (2026-12-07, remplace la ligne
  « Vous et 12 autres » du 2026-12-03)** : personne n'a réagi = **un
  sourire avec un « + »** seul (comme Slack, Discord ou WhatsApp) ; sinon une capsule grise : **mon émoji
  dans une pastille blanche** (le sourire tant que je n'ai pas réagi),
  puis les trois émojis les plus donnés qui se chevauchent et **le
  nombre de toutes les réactions**, la mienne comprise
  (`compteReactions`). Toucher la capsule ouvre le choix au-dessus ; un
  autre émoji remplace le mien, retoucher le mien le retire. Pas encore
  de liste de qui a réagi. Les j'aime
  d'avant, et ceux des versions installées, sont des 😍. L'auteur n'est
  prévenu que de la première réaction, jamais d'un émoji changé. En base :
  `reactions.emoji`, limité aux six (migration
  `20261130000000_reactions_emoji.sql`) ; en ajouter un demande d'abord
  une migration. Le j'aime d'un commentaire est un cœur (2026-12-02).
- **Les commentaires sous une publication** : depuis le 2026-12-07,
  les deux derniers (de ceux qui répondent au moment, pas une réponse),
  voir l'étiquette plus haut ; le Fil sait déjà lesquels j'ai aimés (lus
  avec les commentaires, sans aller-retour de plus). L'icône Commenter
  est la bulle de la maquette (ronde, pointe en bas à gauche).
- **Le chargement (2026-12-07, maquette de l'étiquette)** : rapide, on
  ne voit rien ; au-delà de 150 ms, **deux publications grises à leur
  place exacte**, un reflet qui passe en biais (une pulsation quand
  l'iPhone réduit les animations), jamais une roue. Les premières
  publications arrivent ensuite en fondu, en montant de 10 pt, l'une
  après l'autre ; une photo pas encore là laisse un papier gris qui
  scintille, puis elle arrive en fondu, se défloutant et reculant à
  peine (là tout de suite si elle était sur le téléphone). La feuille
  des commentaires : quatre lignes grises, puis les commentaires en
  cascade. Pour aller plus vite : la dernière liste connue d'abord
  (déjà fait), **les photos des trois publications suivantes chargées
  d'avance**, une photo demandée à deux tailles (elle et son halo)
  téléchargée une seule fois. **En attente** : une miniature floue
  (24 px) faite à l'envoi et lue avec le Fil, à montrer avant la photo
  — elle demande une colonne et une migration (la lire avant qu'elle
  soit poussée casserait le Fil).
- **Modifier son commentaire (2026-12-06)** : « Modifier » à côté de
  « Supprimer », sous les siens seulement. Son texte revient dans le
  champ (« Modifier votre commentaire », une croix pour y renoncer) ;
  l'envoyer le remplace, tout de suite à l'écran. Seul le texte change
  (ni sa date, ni sa place) ; pas de mention « modifié ». En base :
  `grant update (texte)` et la policy « modifier son commentaire »
  (migration `20261206000000_modifier_commentaire.sql`).
- **Agrandir une photo (2026-12-06)** : à deux doigts, comme Instagram,
  partout où une photo est montrée en grand (le Fil, un moment ouvert,
  la recette, les instants) : elle se lève au-dessus de l'écran, suit
  les doigts sur un fond qui s'assombrit, et revient à sa place quand
  on les lève. Un doigt seul fait défiler ou glisser le carrousel. Les
  vignettes (la grille du profil) s'ouvrent d'un toucher, puis
  s'agrandissent. La photo de profil, en haut d'un profil, s'ouvre en
  grand d'un toucher.

- **Les encarts (2026-11-24, style et statistiques revus le
  2026-12-01)** : de temps en temps, entre deux publications, un encart
  **dans le style de la maquette « Fil 14 »** (cartes pleines cerclées
  d'un contour sombre décalé, titres en Archivo resserrée et en
  capitales, étiquettes en Geist Mono ; hors charte, tout dans
  `theme/encarts_fil.dart`, cinq formes dans `widgets/encart_feed.dart`).
  **Tous dans `services/social/encarts_feed.dart`** : en ajouter ou en
  retirer un, c'est une ligne là. Trois genres : les suggestions de
  personnes (après la 4ᵉ publication, à chaque Feed), **deux statistiques au plus sur les personnes
  suivies**, et **une astuce par jour**, à tour de rôle (Constellation,
  Envies, souvenirs, Listes, trouver des personnes ; fond crème). Les
  statistiques, essayées chaque jour dans un autre ordre (un peu au
  hasard) :
  - **Top 3 du Fil** (jaune, podium) : les trois restaurants où le plus de
    personnes suivies ont mangé en 30 jours, deux au moins pour le
    premier ;
  - **Nouvelle ville** (noir) : une personne suivie mange, ces 7 jours,
    dans une ville où aucun de ses repas visibles ne l'avait menée, et ce
    n'est pas sa première (« 7ᵉ ville sur la carte de Victor ») ;
  - **À tester** (noir, liste) : des restaurants adorés (😍 ou 🤩) par deux
    personnes suivies au moins, où je ne suis jamais allé ; « + » les
    enregistre dans mes envies ;
  - **Y retourne** (crème, grand chiffre) : une personne suivie revient
    ces 7 jours dans un restaurant (« 2ᵉ fois chez Kumo ») ;
  - **Cette semaine** (crème, grand chiffre) : la personne suivie qui a
    découvert le plus d'adresses (premières fois) en 7 jours, deux au
    moins.
  Calculées seulement sur ce qu'on a le droit de voir : les moments du
  Feed, jamais un lieu personnel ni un souvenir, et, lus en plus en un
  seul aller-retour (`lireVisitesEncarts`, `visitesDe`), mes repas (pour
  « jamais allé ») et ceux d'au plus deux personnes suivies (pour la
  nouvelle ville). La note n'apparaît pas : le ressenti (émoji) la
  remplace, comme dans les publications. Les textes de la maquette
  changent pour le vocabulaire de l'app (jamais « cercle » ni « amis »,
  vouvoiement : « ceux que vous suivez »). Le premier encart après la 4ᵉ
  publication, puis un toutes les 5. **On les fait glisser de côté**
  (2026-12-03), dans les deux sens et sans buter (après le dernier
  revient le premier) : à chaque place, le sien d'abord, puis les autres
  statistiques et l'astuce (`encartsAGlisser`) ; des points dessous en
  disent le nombre, chaque carte garde sa hauteur
  (`widgets/pages_glissantes.dart`). Les suggestions restent seules :
  leurs personnes défilent déjà de côté. Le ✕ retire un encart pour de bon
  sur l'appareil (une statistique revient avec la semaine, le mois ou le
  moment suivant). L'astuce « Vu sur TikTok ? » est écrite mais éteinte :
  l'import depuis TikTok n'existe pas encore. Pas encore repris de la
  maquette : le « Souvenir » (« 1 an depuis Nona »).

## Les débuts, sans personne à suivre (2026-11-24)

Le Feed, l'Explorer et son profil encore vides ne disent jamais seulement
« rien ici » (`TablDebuts`) : trois cartes qui tombent, une phrase dont le
dernier mot tourne (« Bientôt ici, des dîners · brunchs · cafés… »), une
ligne d'explication et une action principale (« Trouver des personnes »).
**À l'heure d'un repas** (7 h – 10 h 30, 11 h 45 – 14 h 30, 18 h 30 –
22 h 30), une bulle montre le « + » de la barre : « À table pour dîner ?
Partagez-le avec + ». Sur son profil vide, la bulle est toujours là (hors
repas : « Votre premier moment se publie avec + »), sans bouton : le « + »
est juste en dessous. L'Explorer vide montre la carte floutée derrière.

## Premiers pas (2026-12-01)

Une fois connecté, chaque écran s'explique à sa première ouverture : un
voile gris, percé sur l'élément dont on parle, et une bulle courte. But :
amener à **remplir son profil avec ses repas d'avant**, sans attendre
personne, puis à suivre des personnes et à publier (maquette « Tabl ·
Premiers pas », v4).

- **Un fil de sept étapes, toujours dans cet ordre** (« Premiers pas ·
  3/7 ») : le Fil, son profil, l'import de ses repas d'avant, sa
  couverture et son ciel, des personnes, l'Explorer, « Votre prochain
  repas » sur le « + ». La dernière bulle d'un écran montre la suite
  (« Ensuite · 5/7 »). À la fin : « Vos premiers pas sont faits ».
- **Rien qui ne soit pas à l'écran** : une bulle sans sa cible passe. Les
  étapes sans objet aussi (des abonnements : pas « des personnes »).
- **« Touchez »** : la bulle attend qu'on touche l'élément lui-même, à
  travers le voile ; ailleurs, elle tremble. Les autres passent d'un
  toucher n'importe où. « Passer » ferme la visite de cet écran, pas
  celles des autres ; « Plus tard », seulement cette bulle.
- **Le ciel se referme sur l'Explorer** : le fil ramène d'abord au profil
  (relais « Retour à votre profil »), les bulles de l'Explorer
  attendent qu'on y revienne.
- **Hors du fil** : les gestes d'une publication (la première de quelqu'un
  d'autre) et la caméra (à l'arrivée, puis à la première photo).
- **Retenu sur le téléphone, par compte** ; les comptes d'avant voient les
  visites une fois. « Revoir les explications » (Réglages, sous « Aide et
  contact ») les rejoue. Rien ne se montre avant la réponse à la question
  d'iOS sur les notifications, ni avant que la caméra soit prête.
- **Les paliers**, dits une fois, sur son profil : « Votre couverture a
  pris vie » (un restaurant), « Votre Top 3 est complet » (trois), « Un
  nouveau drapeau sur votre couverture » (un pays de plus). La première
  lecture est un point de départ : un compte déjà rempli n'est félicité de
  rien. Le palier passe d'abord, seul ; les bulles attendent qu'il soit
  reparti. Pendant un ajout de souvenirs, elles attendent qu'ils soient
  relus (sinon, une bulle de profil vide sur un profil rempli).
- **Pour que rien ne paraisse vide** : le Fil vide propose « Ajouter mes
  repas d'avant » tant qu'il n'y a aucun souvenir (« Trouver des
  personnes » en lien dessous) ; « + Ajouter ma première adresse » ouvre
  directement l'import (le menu à deux choix reste derrière « Ajouter un
  souvenir »), qui dit « Commencez par vos trois restaurants préférés. » ;
  son bilan compte aussi les pays, et ramène en haut du profil.
- **Où** : tout (bulles, ordre, textes, ce qui est vu) est dans
  `services/onboarding/premiers_pas.dart` ; un écran prend le mixin
  `PremiersPasDeLEcran` (`ecrans/premiers_pas.dart`), un élément qu'on
  montre est enveloppé de `TablCible` (`widgets/guide.dart`).

## Profil

Refait le 2026-11-17 d'après la maquette « Tabl. · Profil » (artefact
Claude), dans la charte — sauf la couverture.

- **La couverture, ce sont ses chiffres** (plus de photo de couverture, plus
  d'onglet Bilan) : des pages qu'on fait glisser — Top 3 restaurants, Top 3
  villes, Pays visités (drapeaux), Cuisine préférée (pas de saison, retirée
  le 2026-11-17 : peu parlante) ; une page sans rien à montrer n'apparaît
  pas. **La hauteur d'une photo de couverture** (environ un tiers de
  l'écran), pas plus : le titre de la page tient sur la ligne des boutons,
  les points sont en bas à gauche, à côté de la photo de profil. Calculée sur **tous** ses repas
  publiés (`visitesDe`), pas seulement les 50 moments chargés. Les lieux
  personnels (chez moi, chez quelqu'un) comptent dans les expériences et les
  saisons, jamais dans les restaurants, les villes ni les pays. Le pays vient
  des contours du monde de la Constellation (`chargerPaysDuMonde`).
- **Six styles au choix**, « ⋯ » → « Personnaliser ma couverture » (feuille
  « Ma couverture » copiée de la maquette : vignettes trois par ligne, le
  choix s'applique tout de suite derrière la feuille, qui reste ouverte) : trois
  affiches (ivoire et rouge, moutarde, bleu nuit) et trois ardoises (verte,
  noire craie jaune, bordeaux). Retenu dans `profils.style_couverture`, vu
  de tous. **La couverture garde le style de la maquette, hors charte** :
  ses palettes, ses polices (Archivo, Instrument Serif, Geist Mono) et ses
  drapeaux vivent dans `theme/couverture.dart`, nulle part ailleurs. Aucun
  style secret ni payant.
- Sans aucun restaurant (son profil) : les places du Top 3 en pointillés et
  « + Ajouter ma première adresse ».
- **« + Souvenir » en haut à droite de la page (2026-12-04)**, son profil :
  sous la couverture, à côté de la photo, au-dessus du prénom et
  d'abonnés · abonnements (plus en tête de l'album, où il faisait tache) ;
  il s'efface avec les chiffres quand on défile. Il ouvre « Comment
  retrouver vos souvenirs ? ».
- Sur la couverture, son profil : une capsule **« Ma carte » | « ⋯ »**
  (la Constellation de l'Explorer ; Personnaliser ma couverture, Réglages).
  Le menu du « ⋯ » s'ouvre **juste sous le bouton**, depuis son coin,
  jamais en feuille au bas de l'écran.
- **« Sa carte » sur le profil de quelqu'un (2026-11-17)**, au même endroit,
  quand ses moments me sont ouverts : l'Explorer s'ouvre par-dessus (retour
  vers son profil), filtré sur cette personne (puce à son nom). Même si je
  ne la suis pas, si son profil est public : `lieux_carte` prend ses
  moments, toujours passés par `peut_voir_souvenir`.
- **En défilant (2026-11-17)**, la photo de profil et le prénom ne sont
  jamais remplacés : la même photo glisse et rétrécit jusqu'à la barre
  compacte, le prénom la suit à sa droite. **La bande des onglets garde
  le blanc mat du profil** (2026-12-07) : rien ne transparaît des photos
  dessous. Seul le mois épinglé de l'album (mois et année) est sur un
  voile flou (`TablTokens.flouBandeau`).
- **En dessous, comme Instagram** (maquette « G », 2026-12-03, remplace
  la photo centrée du 2026-11-17) : la photo de profil à gauche, dans un
  anneau sobre de la couleur de la page ; à sa droite, **quatre chiffres
  en ligne, le nombre au-dessus de son mot** : restaurants, expériences,
  abonnés, abonnements (ces deux-là à toucher) ; le prénom dessous, puis
  le bouton (« Suivre »…). **Ni ville ni bio** : une personne n'est pas
  reliée à une ville. Pas de « sur Tabl depuis », pas de bouton Partager.
- **Les onglets sans un mot, comme Instagram** (2026-12-03) : une icône
  chacun, un trait sous celui qu'on regarde ; le nom reste pour les
  lecteurs d'écran. **Dans l'ordre des autres apps** : Souvenirs (neuf
  carrés), **Tags** (une tête et un @), Restaurants (une fourchette et
  un couteau), Listes (deux listes l'une sur l'autre) — **les dessins
  du 2026-12-07** : au trait quand on ne le regarde pas, **plein,
  couleurs inversées** sur celui qu'on regarde (ce qui était foncé
  devient clair, ce qui était clair devient foncé). **On glisse le doigt
  le long des onglets comme sur la barre de navigation, sans bulle** : le
  trait suit le doigt, l'icône dessous se remplit, elle est choisie au
  lâcher ; un toucher reste un toucher.
- **Tags (2026-12-03, demandé le 2026-12-02)** : les moments publiés par
  d'autres où la personne a été identifiée (« Avec qui »), dans le même
  album que ses Souvenirs, **la tête de qui l'a publié en bas à gauche de
  chaque photo**, sans texte. **Seulement les moments d'un auteur au
  profil public, visibles par « Tout le monde »** (décision du
  2026-12-03 : on ne voit pas qui a un profil privé, alors ce qu'un compte
  privé réserve à ses abonnés ne se retrouve jamais sur le profil d'un
  autre, même pour qui le suit ; ni « Tout le monde sauf… », ni
  « Seulement… »). Les mêmes pour tous, son propre profil compris : on y
  voit ce que les autres voient de soi. Un tag retiré n'y est plus ; un
  profil privé que je ne suis pas reste fermé, Tags compris. Lus à la
  première ouverture de l'onglet (`momentsOuTague`), choisis par la base
  (`moments_ou_tague` : les tags du profil d'abord, puis
  `peut_voir_souvenir` ; ~7 ms, contre ~800 ms en requête simple,
  mesuré le 2026-12-04), 50 au plus.
- Onglets : **Souvenirs** (les photos, **comme l'album Photos** depuis le
  2026-11-24 : une seule grille de trois colonnes, sans coupure, **en
  rectangles debout comme la photo du Fil** (4:5, 2026-12-06, retour de
  l'équipe : les carrés coupaient les photos) ; la période de la
  rangée du haut — « Octobre 2026 », « Juin – août 2026 » — apparaît sur un
  voile flouté quand la grille atteint le haut de l'écran, et une poignée à
  droite fait remonter le temps ; **toucher une photo ouvre ses moments
  comme dans le Fil** (2026-12-01, comme Instagram : `ouvrirPagePublications`),
  sur celle touchée, en haut de l'écran ; au-dessus, les plus récents,
  dessous, les plus anciens. L'auteur sur chaque photo, comme dans le
  Fil ; sa tête ramène au profil. **On revient au profil en glissant vers
  la droite, de n'importe où sur l'écran** (pas seulement le bord, comme
  Instagram : `ouvrirEnGlissant`), ou par la flèche en haut à gauche ;
  la page arrive de la droite, comme sur iPhone. **La même page pour la
  fiche d'un restaurant et les notifications** (2026-12-07) : le moment
  agrandi d'avant (`ouvrirPageMoment`) n'existe plus ; **un moment à
  plusieurs photos porte deux carrés superposés dans le coin**, comme un
  carrousel sur Instagram — plus de cœur « coup de cœur », 2026-11-25), **Restaurants** (recherche « Nom ou ville », tris
  Visites / Récents / A à Z, une ligne s'ouvre sur sa dernière visite et
  « Voir le restaurant »), **Listes**.
- **Listes** : des listes de restaurants où l'on est allé, dans l'ordre
  qu'on choisit. Chacune **privée** (moi seul) ou **publique** — elle suit
  alors la confidentialité du profil : abonnés acceptés si le profil est
  privé, tout le monde sinon (`peut_voir_liste`, comme un moment « Tout le
  monde »). Jamais un lieu personnel dans une liste. On enregistre la liste
  publique d'un autre (« Liste de X », le marque-page) ; elle rejoint
  « Mes listes ». Création en deux temps (nom, qui la voit ; puis les
  restaurants), modification (nom, qui la voit, ordre, ajouts, retraits,
  suppression), « Voir sur la carte ». **Pas de partage pour l'instant**,
  pas de filtre par moment de la journée.
- **Les listes par ville et par cuisine se modifient** (2026-12-12,
  décisions du propriétaire) : elles gardent leur règle (un nouveau
  restaurant italien entre seul dans « Italien »), mais dès que leur
  auteur les touche, elles sont enregistrées (`listes.regle`) :
  - **ajouter** n'importe lequel de ses restaurants ou de ses adresses
    enregistrées (« À tester ») ;
  - **retirer** une adresse la masque pour de bon, même s'il y retourne ;
    elle reste visible en bas de sa page, sous « Retirées », pour la
    remettre (`listes_retraits`) ;
  - **ranger** à la main, **changer la photo** de son en-tête,
    **privée** ou publique ;
  - **supprimer** : elle part dans « Listes supprimées », en bas de mes
    listes, d'où on la rétablit (`supprimee_le`).
  Pas de renommage. Chez un autre, une liste qu'il a rendue privée ou
  supprimée ne se recalcule pas (`listes_masquees`).
- **Ma liste se modifie dans sa page, sans mode « Modifier »** (2026-12-12,
  demande du propriétaire), faite maison comme par règle ; chaque geste
  s'enregistre aussitôt :
  - **ranger** : maintenir une adresse, puis la glisser (quand la liste est
    dans son ordre à elle, sans pastille) ;
  - **retirer** : la faire glisser d'un côté ou de l'autre ; « Annuler »
    dans le message la remet ; VoiceOver a l'action « Retirer » ;
  - **ajouter** : le petit « + » rond à droite de « 4 adresses », sous le
    titre. Le choix se fait en liste (sa photo, son nom, sa cuisine, sa
    ville) ou sur la carte : on touche une épingle, « Ajouter » ;
  - sous le titre, plus de « Mes abonnés » : le nombre d'adresses, et un
    cadenas seulement si elle est privée ;
  - « Nouvelle liste » est la dernière carte de « Mes listes », de la
    taille des autres (après l'Enregistrement et mes listes), au lieu
    d'un « + » à côté du titre. Elle ouvre une feuille courte : le nom en
    grand (comme le titre qu'il sera), « Moi seul » ou « Mes abonnés » en
    deux pastilles, « Créer » ; la liste s'ouvre vide, et ses restaurants
    s'ajoutent par « + » (plus de deuxième étape, ni de description) ;
  - le choix des restaurants passe en carte par le rond de la publication
    (« Où et quand »), à droite de la recherche ; la carte s'ouvre déjà
    cadrée sur tous les restaurants (`zoomPourVoir`), et chaque ligne a sa
    petite photo (`imageAdresse`) ;
  - le menu « ⋯ » : « Rendre privée » ou « Rendre publique » (un
    toucher), « Changer les photos », « Supprimer la liste », et
    « Renommer » pour une liste faite maison ;
  - les adresses retirées d'une liste par règle restent en bas de sa page,
    sous « Retirées », avec « Remettre ».
  Au passage : aucune liste n'avait jamais pu être créée (la base
  refusait à son auteur de relire la liste qu'il venait d'écrire) ;
  corrigé dans la même migration (20261212020000_listes_par_regle).
- **« Voir sur la carte » d'une liste ouvre l'Explorer** (2026-12-12,
  avant : une carte à part, des points sans nom) : la liste y est un
  filtre, une pastille à son nom qu'on retire pour revenir à toute la
  carte ; tous ses restaurants, même là où aucun proche n'est allé, avec
  ce que mes proches en disent ; la carte cadrée sur eux. Les autres
  filtres s'y ajoutent. Côté base : `lieux_carte(p_restaurants)`
  (20261212010000_carte_d_une_liste).
- **Les listes refaites (2026-12-15, d'après la maquette « Tabl. ·
  Listes » de Claude Design)** :
  - **Plus aucune photo de Wikipédia ni de cuisine** : ni recherche, ni
    copie en base, ni images dans l'app. Une liste sans photo montre sa
    couleur et ses premières adresses (« + 2 autres adresses ») ; les
    couleurs : `theme/listes.dart`.
  - **Les listes automatiques (2026-12-17, version « 01 · Slide » de la
    maquette)** : un bloc sombre sous les listes, l'interrupteur « Par
    ville » ⇄ « Par cuisine » (on le touche, ou on fait glisser le bloc),
    le titre et « ✦ n listes », puis une ligne par ville (le drapeau de
    son pays) ou par cuisine, son nombre d'adresses et une flèche ; la
    toucher ouvre sa page. Les autres versions de la maquette (Carrousel,
    2 colonnes, affiches…) n'ont pas été retenues.
    Six lignes, puis « Voir les 12 villes » (« Voir moins » pour
    replier) ; pendant une recherche, tout ce qui répond se voit.
  - **Les rubriques ne se mélangent pas (2026-12-17)** : « Mes listes »
    (l'Enregistrement, les listes que j'ai créées, plus tard celles de
    mes Tables), puis « Listes épinglées » (celles des autres), puis
    « Listes de vos abonnements », puis le bloc des villes et cuisines.
  - **La recherche ne se montre que par sa loupe**, à droite de « Mes
    listes » (dès 8 listes) ; la croix la referme et vide le texte.
  - **« Listes de vos abonnements »**, sur mon profil, après les
    miennes : les listes publiques des personnes que je suis, avec la
    photo de leur auteur (jamais « amis » dans l'interface).
  - **« Épingler »** la liste d'un autre (choix du propriétaire, plutôt
    qu'« Enregistrer », pris par l'Enregistrement, ou « S'abonner ») :
    elle rejoint les miennes, avec la photo de son auteur et une épingle.
    En base, toujours `listes_enregistrees`.
  - **Une liste faite maison est libre** : on y met aussi des
    restaurants où l'on n'est jamais allé (« Envie à deux », « Avec les
    copains ») : « + » propose mes restaurants, mes adresses enregistrées,
    et la recherche trouve tous les autres (l'annuaire à partir de trois
    lettres, jamais un lieu personnel).
  - **La couverture** propose les photos de toutes mes publications,
    celles de ses adresses d'abord, et une case « Une photo du
    téléphone » : n'importe quelle photo, envoyée sans ses métadonnées
    (bucket `couvertures`).
- **Les listes en images (2026-12-11, maquette « Listes, les images »)** :
  trois rangées qui glissent de côté. Ce qui vient de moi garde mes
  photos ; les listes toutes faites ont une image de Tabl.
  - **Mes listes** : d'abord « Enregistrement » (mes adresses gardées,
    « À tester » là où je ne suis pas allé), puis les miennes. Couverture :
    **une grande photo et deux petites** (choix du propriétaire), le nom
    dessous, jamais sur la photo. **Une seule photo par adresse** : la
    photo principale de mon moment le plus aimé là-bas ; les trois adresses
    les plus aimées font la couverture ; à égalité, l'ordre de la liste.
    « ⋯ » → « Changer les photos » en choisit trois au plus
    (`listes.couverture`), « Automatique » les rend à l'app. Qui regarde la
    liste d'un autre n'en voit que les photos qu'il a le droit de voir.
    Sans aucune photo : sa couleur et ses premières adresses (2026-12-15).
  - **Villes** : toutes ses adresses, ville par ville, **seulement les
    visitées** (choix du propriétaire).
  - **Cuisines** : par type de restaurant (`TypeCuisine`, 24 types). Un
    simple « Restaurant », ou une cuisine sans type (africaine,
    péruvienne…), n'est que dans la liste de sa ville.
  - **Dans une liste** : les images en haut, puis les adresses comme dans
    l'Explorer (tuile 40a en ligne), chacune avec sa photo, « Votre note »
    (« Note de Léa » chez Léa, celle des proches sinon) et les proches qui
    y sont allés. Une ville se filtre par cuisine, une cuisine par ville,
    des mieux notées aux autres.
  - La recherche n'apparaît qu'à partir de huit listes.
- Le choix « Qui peut voir ? » d'une liste reprend les options de la
  feuille des moments (`TablOptionAudience`), réduites à ses deux cas.
- **J'aime d'un commentaire = un cœur** (2026-12-02, remplace la cloche
  de service du 2026-11-14) : vide au repos, plein d'accent une fois aimé,
  il saute un peu ; le retoucher le vide.

## Carte et Explorer

- **L'Explorer s'ouvre sur les abonnements ; s'ils n'ont encore aucune
  adresse mais qu'on a les siennes, sur « Mes adresses »** (2026-12-01),
  plutôt que sur une carte floutée. Toucher « Amis » les montre quand même.
- La carte ne montre de base **que les restaurants où au moins une
  personne suivie est allée**. De loin, des bulles chiffrées
  (regroupement Mapbox natif, valable partout dans le monde) ; de près,
  chaque resto.
- **Le réseau étendu (2026-12-01)** : les abonnements de mes abonnements
  (ni moi, ni ceux que je suis déjà). Pas montré de base ; il s'ajoute à
  la vue Abonnements :
  - demandé dans les filtres (interrupteur « Réseau étendu », « Les
    adresses des abonnements de vos abonnements » ; sa puce le retire),
    à tout zoom ;
  - de lui-même de près (zoom 14, un quartier), là où mes abonnements
    ont moins de 5 adresses à l'écran. **Il reste en bougeant, et s'en va
    quand mes abonnements en ont de nouveau 8 à l'écran** (2026-12-07 ;
    entre les deux, il ne clignote pas). Venu de lui-même, **un message
    le dit** (« Peu d'adresses ici : le réseau étendu s'ajoute »,
    « Annuler ») et **sa puce** apparaît sous la barre ; la toucher le
    retire, et il ne revient plus seul tant qu'on ne le redemande pas
    dans les filtres.
  - Jamais avec un autre filtre que la cuisine : les autres portent sur
    mes proches, mes Tables, mes envies ou le détail des visites.
  - Un compte qui me laisse voir son moment (en pratique, un compte
    public) : tout, comme un abonnement (sa tête, la note de son emoji,
    sa photo ; sur la fiche, ses publications). Les autres (les comptes
    privés, le réglage par défaut) : le restaurant et un nombre (« 3
    personnes »), ni qui, ni quand, ni note. Jamais un « Seulement… », un « Sauf moi », un compte bloqué.
  - Sur la carte, un point plus petit et gris ; dans la liste, une tuile
    sur le papier nu, « Réseau étendu » sous le nom.
- **Le code couleur de la carte (2026-12-07)**, légendé en bas des
  filtres : le point de mes abonnements ; **l'accent pour « Très bien
  notés »** (la note de mes abonnements, 4,5 et plus ; remplace « là où
  mes proches retournent ») ; le petit point gris du réseau étendu ;
  **un anneau d'encre autour du point là où je suis allé**, qui se
  combine avec chaque couleur (très bien noté et j'y suis allé : les
  deux se voient). Là où je suis seul à être allé (mes adresses) : ma
  couleur, sans anneau. Le même anneau dans la recherche. Dans l'interface,
    jamais « amis d'amis ».
  - Sa fiche : faite de ses publications visibles, « N personnes de
    votre réseau étendu y sont allées », sans « Demander leur avis »
    (c'est à ses abonnements qu'on le demande). D'où qu'on ouvre une fiche
    où mes abonnements ne sont pas allés (Fil, recherche, profil), elle
    les demande aussi ; N est alors le nombre d'auteurs visibles
    (2026-12-02).
- **Explorer refait (2026-11-17, maquette « Explorer · carte et liste »)** :
  plus de bascule Carte | Grille, on est toujours sur la carte. Peu de texte :
  ni nom de ville, ni nombre d'adresses, ni titre de section.
  - **En haut, sur une ligne (2026-11-17, variante « Tout sur une seule
    ligne »)** : les filtres (un rond, qui ne bouge pas), la recherche (un
    rond, la loupe), puis une capsule avec **trois vues** : **Amis** (les
    adresses de mes abonnements), **Enregistrement** (mes envies), **Moi**
    (où je suis allé). La Constellation n'est plus une vue (2026-12-15) :
    c'est Moi vue de loin (voir « La carte des tables »). Noms choisis par le
    propriétaire le 2026-12-07 (avant : Abonnements, Envies, Mes adresses) ;
    « Amis » est la seule exception au vocabulaire Instagram. Seule la
    vue choisie dit son nom ; les autres sont des icônes. On touche une
    vue, ou on glisse le doigt sur la capsule (2026-12-09) : la sélection
    suit le doigt, et la vue n'est choisie qu'en lâchant. Glisser sur la
    carte la déplace : on ne change pas de vue en glissant ailleurs. Pas
    cachées dans les filtres : on y touche souvent. La vue est retenue d'une ouverture à
    l'autre (la Constellation retenue d'avant s'ouvre sur Moi).
    Toucher la recherche l'allonge et range les vues en un rond (l'icône de
    la vue choisie) ; toucher ce rond ou la loupe, ou glisser vers le
    haut, referme la recherche. Les filtres actifs, en puces, dessous.
  - **La liste est une feuille qui flotte sur la carte, à trois crans**
    (2026-12-01) : repliée (sa poignée seule, la barre de navigation posée
    dessus), entrouverte (une seule adresse, en grand), ouverte (cette
    adresse en tête, le tri « Trié par », puis les autres en tuiles, deux
    par rangée). **La barre de navigation ne se montre que liste
    repliée** ; dans son onglet, l'Explorer s'ouvre donc liste repliée
    (ouvert par-dessus un autre écran, sans barre : entrouverte).
    L'adresse en avant : celle touchée sur la carte, sinon la première de
    la zone dans l'ordre du tri. Toucher une tuile la fait monter en tête
    (la liste reste ouverte) ; glisser l'adresse en avant de côté passe à
    la suivante ou à la précédente, dans l'ordre du tri, en boucle (après
    la dernière, la première) ; toucher la carte ailleurs replie la liste
    et oublie le lieu touché.
  - **L'adresse en avant, exactement la maquette « 40a, du moins au plus
    utile » (2026-12-01)** : son nom, cuisine · quartier · distance ; à
    droite sa note, et dessous « Note 2026 » (la moyenne de l'année ;
    « Note », toutes années, s'il n'y en a pas cette année) ; quatre
    visages et « 12 proches » ; puis quatre boutons, de plus en plus gros
    vers le pouce droit : Proposer (à l'une de ses Tables ; sans Table, un
    message dit que ça arrive), Itinéraire (avec la distance), Garder
    (noir et doré une fois gardée), Ouvrir la fiche. Toucher le nom ouvre
    aussi la fiche (2026-12-02 ; avant, il faisait ce que fait la
    poignée). Un restaurant n'a pas de photo.
  - **Les tuiles** : des carrés, le même dessin en plus petit (trois
    visages, la note sans son titre) ; un seul bouton, Garder. Touchée,
    une tuile grandit jusqu'à la place du haut pendant que l'ancienne
    s'efface, et les autres glissent à leur nouvelle case (rien ne bouge
    quand l'appareil demande moins d'animations).
  - Hors charte, comme la couverture du profil : couleurs, tailles et
    gestes de la maquette sont dans `theme/apercu_carte.dart`. Seule la
    police diffère (celle de l'app : la licence de Satoshi ne permet pas
    de la déposer dans un dépôt public) ; la nuit, les mêmes rôles
    prennent les couleurs de la charte.
- **Un lieu qui passe en avant recentre la carte dessus** (2026-11-14,
  étendu le 2026-11-17 aux tuiles et au glissé) : au milieu de la largeur,
  au milieu de ce qui reste visible au-dessus de la liste entrouverte.
  Toucher une bulle chiffrée zoome dessus jusqu'à ce qu'elle s'ouvre.
- Filtres : feuille, une
  ligne par filtre, une seule ouverte, compte en direct
  (« Voir N adresses »). **Chaque choix s'applique aussitôt à la carte**
  (2026-12-07), sans « Valider » : le bouton du bas et « Fermer » ne
  font que fermer. Lignes : Moment, Période, Cuisine, **Des proches**
  (plusieurs à la fois : une recherche, leurs photos quatre par rangée,
  un anneau et une coche sur les choisis ; une puce par proche) ;
  interrupteurs Coups de cœur, Là où on revient, Réseau étendu. **Plus
  de « Une Table » ni de « Mon histoire »** (le filtre de Table reste pour
  la carte ouverte depuis une Table). Plusieurs proches : `lieux_carte`
  prend `p_personnes` (migration `20261207010000`) ; un seul passe
  encore par `p_personne`, pour la base pas encore poussée. Tri : menu « Trié par » avec descriptions.
- **Recherche** : sa page reprend la barre du haut, recherche ouverte ;
  on cherche d'abord un **endroit** (villes connues puis géocodage Mapbox :
  villes, quartiers, rues, adresses, codes postaux), 1er résultat =
  « Chercher les restaurants dont le nom est « … » ». Un endroit choisi
  où personne n'est allé : la carte recule, centrée sur lui, jusqu'aux 3
  adresses les plus proches (à moins de 25 km ; au-delà, elle reste sur
  l'endroit et dit « rien ici »).
- **Fiche d'un restaurant (2026-11-30, artefact « Fiche Resto v36 » ;
  2026-12-01, « 39a »)**, qui remplace la fiche « Éventail ». En page, la même d'où qu'on vienne ;
  depuis l'Explorer, elle se pose sur la carte en `opaque: false`. Dans
  l'ordre :
  - **Le menu** : un carton à double filet, la cuisine et la ville en
    petites capitales (Geist Mono), le nom en Instrument Serif, un
    losange d'accent — hors charte comme la couverture du profil, tout
    dans `theme/menu_fiche.dart`, avec l'or du classement. Dedans, toutes
    les notes :
    - **« Note 2026 »** : la moyenne des notes des moments de mes
      proches de l'année (la note d'un moment, celle de son emoji), et
      à côté « Toutes années 4,3 · 20 avis » ; aucune cette année :
      « Note », toutes années. Mes moments n'y comptent pas ; sans avis
      de proches, « Votre note », dite comme telle (2026-12-02).
    - **Les cinq catégories** du restaurant (Cuisine, Ambiance, Service,
      Lieu, Qualité-prix), moyennées sur les mêmes moments, seulement
      celles qu'au moins un proche a notées. « Cuisine » plutôt que « La
      cuisine » : les cinq tiennent sur un téléphone.
    - **Ce qui ressort** : les plats notés (ou un vin, le parking…), une
      ligne par personne et par moment, **jamais regroupés** (une faute
      de frappe, un « s » de plus : « Côte de porc » et « Côtes de porc »
      restent deux lignes). Les cinq plus récents défilent, une carte
      toutes les 3,4 s (jamais quand l'appareil demande moins
      d'animations, ni fiche recouverte) ; toucher la carte ou « Voir les
      N » ouvre la liste de tous, du plus récent au plus ancien ; une
      ligne ouvre le profil de son auteur.
    - **Dernières visites** : les cinq dernières (les miennes comprises,
      « Vous »), **la plus récente à gauche** (ordre déchronologique) et
      toutes pareilles (2026-12-02 : plus de note en encre pour la
      dernière, on ne comprenait pas la différence) ; dessous
      toujours le mois et l'année sur deux chiffres, « nov. 26 »
      (2026-12-02 ; « nov. 2026 » ne tenait pas, plus de « il y a 9 j »). « En forme » (ou « En baisse ») :
      les trois dernières notes ont un demi-point de plus (de moins) que
      les précédentes, quatre notes au moins.
  - **Publications N** : en cartes qu'on fait défiler de côté (la photo,
    la note de l'emoji, la tête de l'auteur, le mois) ; une carte ouvre
    les publications comme dans le Fil, sur celle-ci (la page des
    publications d'un profil, 2026-12-07).
  - **Le classement** (maquette « 39a », 2026-12-01) : mes proches et moi,
    par nombre de visites (à égalité, le plus ancien) ; les cinq premiers,
    et moi plus loin, chacun sur sa piste. « Ici, c'est chez Mathieu »
    (« chez vous »), dans un bloc de nuit et d'or, dès que quelqu'un y est
    allé deux fois ; avant, tout le monde est à égalité : pas de
    classement, sauf si une place dans l'app dit quelque chose.
    Seuls les moments comptent : un souvenir (un repas ajouté après
    coup) ne compte pas dans le classement, ici comme dans toute l'app,
    ce serait de la triche (2026-12-02). Il compte pour « y sont allés ». Sous chaque nom, **sa place parmi tous ceux qui y sont
    allés dans l'app** (« 65e · Top 1 % ») ; en bas, la mienne, « sur 48 210
    personnes ». Le palier est le plus petit où il tient, de 1, 2, 5, 10 et
    20 % ; les ex æquo comptent (mille personnes à une visite ne sont pas
    « Top 1 % ») ; rien quand tout le monde est ex æquo.
    Le compte (`classement_restaurant`) prend chaque visite que je peux voir
    ou qui est « Tout le monde », comptes privés compris : ils ne sont qu'un
    nombre, seuls mes abonnements et moi avons une ligne. Les comptes
    bloqués n'y sont pas.
  - **Le prix et ce qu'on y a vu**, dans le menu, sous les notes : « €€ » et
    les infos sûres, cochées ; les toucher les liste, « Vu sur place ».
    **Jamais combien de personnes les ont vues** (décision du 2026-12-03) :
    chacun voit une info, et dit s'il est d'accord (« Je confirme »,
    « Pas d'accord »). Sous une info, seulement mon avis s'il y en a un.
    Voir « Ce qu'on a vu » plus bas.
  - **« N proches y sont allés »**, dans le menu : leurs têtes, cerclées
    d'or pour les habitués (deux visites), la liste de qui y est allé, et
    « Demander leur avis ».
  - **L'adresse**, sous le menu, et l'Itinéraire (application de plans, via
    `url_launcher` ; coordonnées si on les a, sinon nom + adresse).
  - **Peu de monde** (le lancement de l'app, 2026-12-02) : ce qui n'apprend
    rien n'est pas montré. Pas de « Dernières visites » à une seule visite,
    pas de « Voir les 1 », pas de note vide, pas de place quand on est seul
    (« 1er sur 1 ») ; sans Table, l'itinéraire n'est que dans la barre.
    Tous les cas : `integration_test/fiches_vides_visuel_test.dart`.
  - **« Découvert par »** (maquette « Tabl · Découvert par », style
    « ligne » choisi le 2026-12-02, au lieu du tampon) : une ligne sous le
    losange, au nom de qui a publié le premier moment ici sur Tabl
    (`decouverte_restaurant`) : sa tête cerclée d'accent, « Découvert par
    **Julie** · mars 2026 » (« par **vous** »). Un souvenir ne compte pas,
    comme dans le classement. Quelqu'un que je ne peux pas voir : un
    drapeau, « Découvert sur Tabl · 2026 », sans nom ni mois. Personne :
    un rond en pointillés et son « + », « Découvert par **vous** ? ».
    Illisible : pas de ligne.
  - **« On y va ? » (2026-12-02, maquette « 39a »)** : la barre du bas de
    la fiche montre les têtes de deux comptes que je suis, « On y va ? » et
    « Ce soir, ce week-end… ». La feuille : les têtes de mes abonnements
    (ceux qui me suivent aussi d'abord), une ou plusieurs à choisir, quand
    (Ce soir, Demain, Ce week-end, Plus tard), « Proposer · ce soir ».
    Chacun reçoit la proposition seul, dans ses notifications (« Léa vous
    propose d'aller chez Bibo ce soir : on y va ? », qui ouvre la fiche) et
    en notification du téléphone. Seulement à quelqu'un que je suis, jamais
    un lieu personnel, bloquer coupe tout, 30 par heure au plus. Pas encore
    de réponse (« Partant ») ni de Tables : on propose à des personnes. Même
    feuille depuis « Proposer » de l'Explorer. Le texte dit « quelqu'un »,
    jamais « ami ».
  - **L'itinéraire de la fiche (2026-12-02, maquette « 39a »)** : une carte
    sous le menu : la ville en gras, la rue, la distance à droite ; dessous,
    « à pied » ou « en voiture » avec la durée, et « Itinéraire » qui ouvre
    Plans (ou Google Maps) dans le mode choisi. À pied d'office jusqu'à 2 km.
    Durées estimées à vol d'oiseau ×1,3 (4,8 km/h à pied ; 25 km/h en
    voiture, plus 2 minutes pour se garer) : l'application de plans donne
    la vraie. Sans position, pas de distance ni de durée.
  - **Les badges** (maquette « Tabl · Découvert par », 2026-12-02) :
    relatifs à celui qui regarde, jamais au restaurant seul : ils se
    comparent aux restaurants où **mes abonnements** sont allés (les gens
    que je suis, pas mes abonnés : confirmé par le propriétaire le
    2026-12-03)
    (`restaurants_de_mes_abonnements`, seulement les moments que je peux
    voir, jamais un souvenir ni les miens). Deux sceaux ronds, un peu
    penchés, dans les coins du haut du menu, dans le double filet ; seul,
    il va à droite. **Mieux noté** (à gauche, encre noire) : la moyenne
    des ressentis de mes abonnements, au moins 3 avis ici et au moins 10
    restaurants à comparer ; « TOP 1 », 2 ou 3, sinon le plus petit
    palier où il tient, de 1, 5, 10 et 25 % (« TOP 5 % », le « % » en petit
    pour tenir dans le rond, 2026-12-02). **On
    y revient** (à droite, or) : la part de mes abonnements venus ici qui
    y sont retournés (« 4/6 »), au moins 3 venus, 10 restaurants à
    comparer, dans les 10 % les plus hautes. Les ex æquo comptent (tout
    le monde à égalité : personne en tête). Les toucher dit ce qu'ils
    veulent dire. Les seuils vivent dans
    `services/carte/fiche_restaurant.dart`.
  - **Le menu vide** (version B, 2026-12-02) : personne n'y a publié de
    moment sur Tabl → « Personne n'y est encore allé. », « Publiez le
    premier moment sur Tabl : la découverte sera à votre nom. » et « Ajouter mon
    moment ici » (la création, ce restaurant déjà choisi) ; d'autres y sont
    allés, pas mes abonnements → le texte d'avant et le même bouton, en
    contour. Les moments publics de n'importe qui sur Tabl : non ; ceux
    du réseau étendu (les abonnements de mes abonnements), s'ils sont
    publics : oui, d'où qu'on ouvre la fiche (décision du 2026-12-02).
  - **Un restaurant très fréquenté** : seuls les 50 derniers moments sont
    chargés en entier ; au-delà, `visitesDuRestaurant` relit toutes les
    visites allégées, et les comptes (notes, proches, classement) sortent
    d'elles (2026-12-02 : la carte disait 40 proches, la fiche 23).
  - **Rien ne tourne pendant le chargement** : la page est là, la note à
    « 0,0 », puis les notes montent jusqu'à leur valeur, les parties
    arrivent en fondu ; le classement s'anime quand on y défile. Sans
    animation quand l'appareil le demande.
  - En haut, le retour et la Carte en ronds de verre ; en bas, « On y
    va ? » (proposer à l'une de ses Tables, leurs emojis devant ; sans
    Table, l'Itinéraire à sa place) et « Enregistrer » (l'envie, en
    accent une fois gardée).
- **Ce qu'on a vu dans un restaurant (2026-12-01)** : au bas de la fiche,
  à qui y est allé (un moment publié), un formulaire en deux étapes : le
  prix d'un plat et avec qui on y était, puis les cases à cocher. Demandé
  une fois, puis après une nouvelle visite ; la nouvelle réponse remplace
  l'ancienne. Une fois envoyé : « Merci ! », et il se replie.
  - **Avec qui on y était reste sur le téléphone** : ça ne sert qu'à
    choisir les cases montrées d'abord (fauteuil, enfants… sont des choses
    de la vie privée).
  - **Ce qui est assez sûr pour être affiché** (`infoSure`,
    `services/restaurants/infos_restaurant.dart`) : il faut **tout**.
    (1) Trois personnes au moins l'ont coché (cinq jusqu'au 2026-12-02).
    (2) Leur part, prise
    prudemment (borne basse de Wilson à 90 % : 5 sur 20 comptent pour
    15 %, 300 sur 1 000 pour 28 %), atteint 10 %. La part reste faible
    parce qu'on ne coche que ce qu'on a remarqué ; elle se compte sur
    **ceux à qui la case a été montrée et qui ont répondu**, jamais sur
    tous les visiteurs. 5 sur 20 : oui ; 5 sur 30 : non ; 50 sur 1 000 :
    non. Qui n'a coché aucune case ne pèse pas contre elles. (3) Elle
    n'est pas contestée (la fiabilité, plus bas).
  - Quand une erreur a des conséquences (sans gluten, halal, casher,
    accessibilité), il faut trois personnes aussi, mais 20 %.
  - Calme et animé ne s'affichent jamais ensemble : la plus grande part.
    Le prix est la tranche du milieu, dès trois réponses. Une réponse de
    plus de deux ans ne compte plus.
  - **Personne ne lit la réponse d'un autre** : la base ne rend que des
    comptes, et rien tant que trois personnes n'ont pas coché.
  - **La fiabilité de chacun** (idée du propriétaire, chiffres validés
    le 2026-12-02 ; failles corrigées le 2026-12-03 à sa demande ; migration
    `20261203010000_fiabilite.sql`, banc `scripts/tester_fiabilite_pglite.mjs`,
    un test par faille).
    - *Trois réponses possibles sur une case* : **oui** (cochée au
      formulaire, ou « Je confirme »), **non** (montrée, pas cochée : un
      non faible, on a pu ne pas y faire attention), **contre** (« Pas
      d'accord », sur une info affichée : un non franc). « Je confirme » et
      « Pas d'accord » sont dans la feuille « Vu sur place », sur chaque
      info, pour ceux qui y sont allés (maquette « 39a ») : toucher une
      info, puis l'un des deux ; le retoucher retire l'avis. Seulement
      après avoir répondu au formulaire de la visite, sinon l'avis
      tiendrait lieu de réponse et le formulaire ne serait plus demandé.
    - *Y être allé* : un **moment** publié. Un souvenir (repas ajouté après
      coup) n'ouvre pas les réponses : il les ouvrait partout, à n'importe
      quel compte.
    - *Chaque avis franc est gardé* (`avis_infos`) : on ajoute, on ne change
      ni ne retire jamais. Retirer ou retourner son avis change la fiche,
      pas le jugement : **le premier avis reste jugé tel qu'il était**. La
      base refuse une réponse dont un oui ou un contre n'est pas gardé.
    - *Affichée* (dans l'app) : au moins **3 personnes fiables** disent oui
      (fiable : pas tombé sous le poids d'un nouveau venu ; trois menteurs
      repérés ne suffisent plus) ; la part de oui, prudente (borne basse de
      Wilson à 90 %), atteint 10 % (20 % pour les infos sensibles) ; elle
      n'est pas **contestée** (au moins 3 contre, et au moins la moitié des
      avis francs). Chaque réponse pèse sa fiabilité **et son âge** : elle
      perd la moitié de son poids tous les 6 mois (le restaurant a pu
      changer).
    - *Verdict d'un avis* : celui que rendent **les autres** (jamais soi)
      dans les **6 mois autour** de l'avis, chacun comptant pour un :
      **vraie** dès 3 oui et moins de la moitié de contre ; **fausse** dès
      3 contre et au moins la moitié ; sinon personne n'est jugé. Un avis
      est donc jugé par ce qui était vrai à son époque : dire qu'une
      terrasse a disparu n'est jamais puni par les « oui » de l'an passé.
    - *Qui a eu raison* : oui sur une vraie, contre sur une fausse →
      juste, **sauf si 3 autres l'avaient déjà dit avant** (suivre, ou
      confirmer tout ce qui est affiché, ne rapporte rien). Oui sur une
      fausse → faux (suivre une erreur coûte). Contre sur une vraie → faux
      seulement presque seul (les contre, le sien compris, font au plus
      10 % des avis francs) ; sinon pas jugé. Un non faible ne compte
      jamais. Les **infos subjectives** (calme, animé, musique, romantique,
      décontracté, réservation conseillée, belle carte des vins) sont
      affichées mais jamais jugées : un midi calme et un samedi animé sont
      vrais tous les deux.
    - *Le score*, de 0 à 100 : (justes + 3) / (jugées + 4), 75 au départ.
    - *Le poids* : **0,75 pour un nouveau venu** (moins de 5 réponses
      jugées : recréer un compte ne rend pas plus fort) ; ensuite score /
      75, entre 0,1 et 1,33.
    - *Complices* : trois comptes qui disent la même chose ne se jugent
      pas entre eux (sans soi, il n'en reste que deux). Il en faut quatre,
      chacun avec un vrai moment au restaurant : le risque reste, mais
      coûte cher.
    - Une réponse de plus de deux ans ne compte plus, nulle part. Personne
      ne voit la réponse ni le score d'un autre, ni combien de personnes
      ont vu une info (2026-12-03). Pas encore d'écran « ma fiabilité ».
    - *Calcul* : dans la base, à la lecture (`fiabilite_des`, fermée à tous
      les comptes). Gardé chaque nuit dans `fiabilites` par la fonction
      Edge `fiabilite` (tâche planifiée, clé de service) ; un score de plus
      de deux jours est ignoré et la fiche recalcule elle-même.
      La tâche planifiée n'est pas encore créée (2026-12-03 : inutile tant
      qu'il y a peu de monde, la fiche recalcule et rien ne se voit).
    - *Les nombres* se changent dans `reglages_fiabilite()` (une migration
      qui la recrée) ; l'affichage (3 personnes, 10 %, 20 %, la moitié) en
      haut des réglages de `services/restaurants/infos_restaurant.dart`.
      Le 3 est aux deux endroits : les changer ensemble.
- **Pas de « Où explorer »** (étape 4 de la maquette, rayon
  Automatique/1/3/10/25 km) : maquetté puis écarté par le propriétaire
  le 2026-12-03. La liste reste celle de ce que montre la carte.
- **Note /5 calculée côté app, pas en SQL** : la moyenne des notes des
  moments (😞 1, 😕 2, 🙂 3, 😍 4, 🤩 5), partout (fiche, Explorer,
  pastilles de la carte). Jusqu'au 2026-11-30, 😍 valait 5 et 🙂 3,5.
- Premium, Créateurs/Pros : pas pour l'instant (le réseau étendu est
  venu le 2026-12-01, voir plus haut).

### La carte des tables (2026-12-15, maquette « Carte des tables » v12/v13)

- **Le fond est celui de la maquette**, écrit par l'app
  (`widgets/carte/style_fond_carte.dart`, couleurs dans
  `theme/carte_tables.dart`) : Nappe le jour, Vol de nuit la nuit ;
  Ardoise, Encre, Terracotta, Sorbet et Tabl (v9) restent à essayer
  (un petit bouton, en debug seulement). Les dégradés posés sur
  Terracotta et Sorbet ne sont pas repris (ils teintaient les
  étiquettes). Pas de Fraunces : Mapbox ne la sert pas.
- **Tout est dessiné dans la carte native**, jamais par-dessus : chaque
  étiquette, bulle ou nom est une image que l'app dessine (ses polices),
  posée sur son point ; l'app ne décide que ce qui se montre et où
  (`services/carte/carte_des_tables.dart`, à chaque mouvement). Une
  couche Flutter au-dessus traînait derrière le doigt.
- **Une bulle est à sa vraie place, ou elle n'est pas là** (demande du
  propriétaire, 2026-12-17) : jamais poussée à côté pour faire de la place
  (la maquette le faisait ; avec de vraies communes, Chaudfontaine se
  retrouvait aux Pays-Bas). Deux bulles qui se toucheraient n'en font
  qu'une ; de près, au milieu de leurs tables. Elles se séparent quand on
  s'approche, ou quand on touche la bulle.
- **Une bulle porte le nom de ce qu'elle réunit** (demande du propriétaire,
  2026-12-17 : ses restaurants partout dans Bruxelles s'appelaient
  « Anderlecht ») : le quartier, sinon la commune si presque toutes ses
  tables y sont (neuf sur dix), sinon la grande ville si elle en réunit
  l'essentiel (« Bruxelles », en son centre ; Zaventem en est), sinon le
  pays quand il est là en entier sans qu'une ville domine (« Belgique »).
  Deux communes voisines à côté de Bruxelles gardent le nom de la plus
  grande. Pas de provinces : personne ne cherche un restaurant par
  province. La même règle nomme les étoiles de la vue Moi
  (`services/carte/endroits_de_loin.dart`). Les grandes villes et jusqu'où
  elles s'étendent : `assets/carte/grandes_villes.json`, fabriqué par
  `scripts/villes_carte.py` (Natural Earth, domaine public).
- **Le contour d'un pays** : Mapbox dessine plusieurs fois ceux dont une
  frontière est disputée (la Grèce, la Turquie, le Maroc, le Japon…), une
  par point de vue ; on garde celui de « US », cherché dans la liste
  (`unSeulPointDeVue`). La Grèce n'était pas entourée (2026-12-17).
- **La carte se lit en une fois, et vite** (2026-12-17) : toutes les
  adresses du mode en une seule demande (83 Ko pour 734 adresses), rien de
  plus quand on déplace la carte ou qu'on dézoome. Lire zone par zone
  ferait bien plus de demandes. D'une vue à l'autre (Amis, Moi), ce qui a
  déjà été lu revient tout de suite, et n'est relu qu'après 30 secondes.
- **Le fond Nappe n'a plus sa trame de tissu** (2026-12-17) : Mapbox
  agrandit une texture entre deux zooms, la carte se voyait quadrillée. Il
  garde le grain du lin.
- **Rien n'apparaît ni ne disparaît d'un coup** (demande du propriétaire,
  2026-12-17) : une étiquette ou une bulle qui entre à l'écran, en sort, se
  retourne ou s'ouvre sort de son point en fondu et y rentre de même, en un
  quart de seconde (`widgets/carte/fondu_reperes.dart`).
- **De près, une étiquette par table** (« ★ 4,5 », sinon le nombre de
  proches) dont la pointe se retourne : au-dessus de la table, sinon
  dessous, sinon à côté, jamais sous la recherche ni sous la liste. Faite
  par moi : blanche ; enregistrée : un marque-page ; ouverte depuis moins
  de 24 heures : « vu ». En vogue (5 repas de proches en 30 jours) : plus grande. Ni
  coup de cœur ni « on y retourne » (la flèche ressemblait à
  « rafraîchir »).
- **NEW** : une petite capsule orange au-dessus de l'étiquette (et un
  chiffre orange sur une bulle), au lieu d'une étiquette orange, trop peu
  lisible. Une table est nouvelle quand un proche y a mangé **depuis que
  je le suis**, et que personne de mon réseau n'y était allé avant :
  suivre quelqu'un ne rend pas nouveaux les restaurants où il était déjà
  allé (2026-12-17). La base le dit (`arrivee_le` de `lieux_carte`,
  d'après la date de l'abonnement). Elle le reste **tant que je ne l'ai
  pas ouverte**, 30 jours au plus (`joursNouveaute`). Un restaurant où
  j'ai mangé n'est jamais nouveau.
- **« Vu »** : 24 heures après l'avoir ouverte, pas jusqu'à minuit ; le
  téléphone le retient (`services/carte/nouveautes_carte.dart`).
- **Le réseau étendu** prend la même forme, en plus pâle, avec le nombre
  de personnes au lieu d'une note ; il passe après mes abonnements.
- **De loin** : des bulles qui comptent les tables (le blanc qui monte
  dit la part que j'ai faite), par quartier puis par ville, avec leur
  nom. Toucher une bulle descend juste assez pour l'ouvrir.
- **Jamais de bulle « 1 »** (demande du propriétaire, 2026-12-17) : un
  restaurant seul montre tout de suite sa note, à tous les zooms, et se
  touche comme de près ; il n'y a rien à ouvrir. Si sa note n'a pas la
  place, il rejoint la bulle la plus proche, qui en compte alors au moins
  deux.
- **Du monde entier, vue Amis** : une petite lumière là où mes proches
  ont mangé (jamais une tache : des tables voisines n'en font qu'une, un
  peu plus vive, et se séparent en zoomant), et un contour rouge autour de
  ces pays. Les noms de la carte passent par-dessus.
- **De loin, vue Moi : la Constellation (refaite le 2026-12-17, « on doit
  avoir waouh »)**. De près, la carte de tous les jours (notes, bulles).
  En s'éloignant, du zoom 9 au zoom 8, le soir puis la nuit tombent sur
  la carte, et chaque restaurant devient une étoile. Celles d'une ville
  tournent en petite galaxie ; les galaxies se réunissent en s'éloignant,
  se séparent en zoomant. Plus loin encore, la Terre est ronde, dans
  l'espace. Toujours la nuit, même dans l'app claire. Toucher une galaxie
  l'ouvre. « Ma carte » (profil, Fil) s'ouvre sur la Terre entière. La vue
  Amis garde sa carte à plat.
- **Peu de liens, et ils fusionnent (2026-12-17, ses retours)** : le
  maillage « Dense » en montrait trop. `liensLegers` garde le réseau le
  plus court, plus quelques boucles (`n / 5` au plus). Il n'est tracé
  qu'une fois, de près ; chaque niveau plus loin le replie
  (`LienDuCiel.dans`) : en s'éloignant, des liens se rejoignent et n'en
  font plus qu'un, aucun ne s'efface sur place. Les galaxies aussi.
- **La Terre roule dans tous les sens**, pôles compris
  (`widgets/carte/globe_libre.dart`), en deçà du zoom 3,5 : Mapbox s'arrêtait à
  20° de l'équateur (`ConstrainMode.HEIGHT_ONLY`). Lâchée, elle continue
  sur son élan ; un peu penchée, elle se redresse. De près, le nord
  revient en haut.
- **De loin, le nom du pays** (« Belgique », pas « Liège ») : en deçà du
  zoom 3 si la galaxie tient plus de la moitié de mes tables du pays,
  jusqu'au zoom 5 si elle les tient presque toutes (`_nomDeLoin`).
- **Brun et or, pas bleu (2026-12-17)** : le bleu de la nuit gênait ; les
  couleurs sont celles de l'app, choisies sur la vraie carte parmi quatre
  (`NuitDuCiel`).
- **Plus loin que la Terre, la galaxie (2026-12-17, son idée)** : les
  doigts pincent encore alors que Mapbox ne peut plus reculer, et ma Terre
  devient une planète parmi celles des personnes que je suis. Pas une
  grille de boules (« trop symétrique ») : une galaxie en profondeur, bras,
  nébuleuses et étoiles, qu'un doigt fait tourner ; deux doigts s'y
  promènent et s'approchent. Tout le monde y est (150 au plus).
- **Les liens disent qui va aux mêmes endroits** (`maGalaxie`,
  `services/carte/planetes.dart`) : deux restaurants en commun au moins ;
  deux liens par personne, cinq pour moi. Plus il est fort, plus on est
  près et plus le filament brille. Les personnes liées partagent la
  couleur de leur nébuleuse. La base n'y nomme que quatre personnes par
  restaurant : un lien ou une étoile peut manquer.
- **Photo et pseudo des planètes proches seulement** : au loin, la planète
  seule, pour ne pas surcharger ; on s'approche et ils viennent
  (`_proche`). Ici, la tête n'ouvre pas le profil, elle mène à la planète.
- **Chaque personne a sa Constellation** : la vue Amis filtrée sur une
  seule personne, sans autre filtre (`FiltresCarte.personneSeule`), passe à
  la nuit quand on s'éloigne, comme la vue Moi, avec sa photo et son pseudo
  en titre. Toucher sa planète (ou s'en approcher assez) y vole et pose ce
  filtre ; de là, reculer repart de sa planète à elle. La mienne ramène à
  la vue Moi. Plusieurs personnes filtrées : la carte d'Amis, à plat.
- **Entre les planètes, l'immersion est totale** (sa demande,
  2026-12-17) : boutons du haut, liste des restaurants et barre de
  navigation s'en vont ; ils reviennent quand on se pose sur une planète.
  Devant une Constellation (un globe), ils restent. Le retour du téléphone
  repose d'abord sur la planète d'où l'on vient.
- Qui fait quoi : `widgets/carte/galaxie.dart` (gestes, vols),
  `nebuleuse.dart` et `assets/galaxie.frag` (le gaz, un vrai volume
  calculé par la puce graphique), `planete.dart` et `assets/planete.frag`
  (les boules, leur jour et leur nuit), `cosmos.dart` (ce qu'ils
  demandent : programmes et bruit ; tant que ce n'est pas prêt, on reste
  devant sa Terre). Le gaz est calculé moins fin que l'écran, et moins
  encore sur un téléphone qui peine (`Nebuleuse.alleger`). À mesurer avec
  `--dart-define=SEULEMENT=planetes --dart-define=SUIVIS=80`, et sur un
  vrai téléphone : le simulateur dessine avec la puce du Mac. Dans un test
  sans puce graphique, `Cosmos.galaxie = null` (des minutes par image).
- Jamais un fil chronologique (refusé) ; la poussière d'or
  y va de la ville découverte en premier vers l'autre, et les étoiles
  s'allument dans l'ordre où je les ai découvertes.
- Qui fait quoi : `services/carte/ciel_de_moi.dart` range les restaurants
  en galaxies, un niveau par zoom ; `widgets/carte/calques_tables.dart`
  pose la nuit et la Terre ronde sur la carte Mapbox ;
  `widgets/carte/ciel_de_nuit.dart` dessine les étoiles par-dessus, sans
  prendre les gestes ; `widgets/carte/projection_ciel.dart` refait le
  calcul de Mapbox pour que tout tombe juste (comparé à Mapbox par
  `integration_test/constellation_visuel_test.dart`, à revoir si le paquet
  Mapbox change).
- **Fluidité** : les liens et le bord de la Terre partent en une seule
  maille, et un nom est gardé en image (son ombre floue, refaite à chaque
  instant, coûtait à elle seule 10 ms par image). À mesurer avec
  `--dart-define=SEULEMENT=film` avant d'ajouter un effet.
- **L'adresse en avant dans la liste porte son nom sur la carte** ; les
  autres ne s'estompent que si on l'a touchée (sinon la carte était
  toujours délavée : il y a toujours une adresse en avant).

## Constellation

- **Remplacée par la vue Moi de loin (2026-12-15, refaite le 2026-12-17 :
  voir « La carte des tables »)** : ce qui suit décrit l'ancien plein
  écran, plus atteint.
- Ciel dessiné par l'app en plein écran (`widgets/carte/ciel_constellation.dart`,
  logique dans `services/carte/ciel_constellation.dart`), immersion : seuls
  le titre, les compteurs et le bouton Constellation restent.
- Liens **Dense** (le mode « Chrono » a été refusé : tout était relié à la
  ville principale). Carte toujours affichée sous le ciel.
- **Même endroit en entrant et en sortant (2026-11-17)** : touchée dans la
  barre, la Constellation s'ouvre exactement où était la carte (centre et
  zoom) ; en sortant, la carte reste où était le ciel. Ouverte d'ailleurs
  (« Ma carte » du profil), elle cadre toutes les étoiles.
- **De près, on voit la carte (2026-11-17)** : à partir du zoom 9,5, le ciel
  s'ouvre sur le plan Mapbox (sans noms), même en bougeant (la carte suit le
  ciel à chaque image) ; les bords restent sombres.
- Hiérarchie pays → régions → villes → restos ; un groupe s'ouvre quand il a
  la place à l'écran. Plus de différence entre ville et restaurant : les
  étoiles trop proches n'en font qu'une, au nom de la plus grande, et se
  dédoublent en zoomant (effet très apprécié). 5 noms au plus à l'écran,
  sans « +N ».
- Une ville peut recouvrir le nom d'une plus petite, jamais d'une plus
  grande ; même vitesse de flottement pour toutes les étoiles.

## Aide et contact

Réglages → « Aide et contact » : type + texte + 3 captures → table `retours`
→ fonction Edge `transmettre-retours` → Google Sheet de l'équipe (Apps Script
`scripts/feuille_retours.gs`). Le suivi (statut, priorité…) vit dans la
feuille, pas en base.

## Proposer de noter l'app (2026-12-18)

La fenêtre d'Apple et de Google (accord du propriétaire, 2026-12-17) :
seulement après un moment publié, à partir du troisième, et jamais plus
d'une fois tous les quatre mois (`DemandeDeNote`, compté sur le
téléphone). Le système décide seul s'il la montre (Apple : trois fois
par an au plus, jamais dans TestFlight). Sans paquet : le paquet
`in_app_review` applique encore `kotlin-android`, que Kotlin intégré à
AGP 9 refuse ; le canal `tabl/note` appelle StoreKit (AppDelegate.swift)
et la bibliothèque de Google Play (MainActivity.kt,
`com.google.android.play:review`).

## La session dans le trousseau (2026-12-18)

Les jetons de connexion vivent dans le trousseau d'iOS et le Keystore
d'Android (`flutter_secure_storage`, accordé le 2026-12-17 ;
`SessionDansLeTrousseau`, posée par `TablBackend.demarrer`), plus dans
les préférences ordinaires : seulement sur ce téléphone, jamais dans une
sauvegarde. La session d'une version d'avant y passe à la première
ouverture : personne n'est déconnecté par la mise à jour. Le trousseau
d'iOS survit à la suppression de l'app : une installation neuve oublie
la session qu'il gardait.

## Tests sur GitHub (2026-12-18)

`.github/workflows/tests.yml` (accord du propriétaire) : à chaque push,
l'analyse et les tests Flutter, et chaque `scripts/tester_*_pglite.mjs`
(la base rejouée sur PGlite, jamais la vraie). Aucun secret. Pas encore
vu tourner : au premier push, regarder l'onglet Actions de GitHub.

## Copie de ses données (RGPD, 2026-12-18)

Pour l'instant sur demande, par e-mail (la politique de confidentialité
le dit) : `scripts/exporter_donnees.py <pseudo>` (geste du propriétaire)
rassemble tout ce qui en base désigne le compte (trouvé par les clés
étrangères : une nouvelle table y entre d'elle-même) et ses fichiers, dans
`scripts/.exports/` (non commité), à envoyer puis effacer. Pas ce qui
dirait le choix d'un autre (qui l'a bloquée, écartée, ou mise dans
l'audience d'un moment). Pas encore essayé sur un vrai compte : à faire
par le propriétaire sur le sien. Plus tard, si les demandes viennent : un
bouton dans les Réglages (un partage de fichier, natif, sans paquet).

## Réglages › Notifications (2026-12-18)

Cinq familles, chacune reçue ou coupée par un interrupteur : Abonnés
(nouvel abonné, demande de suivi, demande acceptée), J'aime (moments et
commentaires), Commentaires (et réponses), Avis (demandés, reçus),
Sorties (« On y va ? »). Le choix suit le compte, sur tous ses
téléphones (`preferences.notifications_coupees`) ; la fonction
`notifier` n'envoie pas une famille coupée. Ce qui arrive dans la cloche
de l'app ne change pas : seules les notifications du téléphone sont
coupées. Attend : `20261218030000_notifications_choisies.sql` à pousser
et `notifier` à déployer.

## iPad (2026-12-18)

Le propriétaire veut une version iPad (plutôt que réserver l'app à
l'iPhone). Comme Instagram sur iPad : le Fil, les profils, les listes,
la fiche d'un restaurant, les formulaires gardent une colonne de 640
points centrée, sur le fond de l'app ; la carte de l'Explorer occupe tout
l'écran, sa barre et sa liste restent dans la colonne. Les feuilles
(Material 3) ont déjà cette largeur. Pas encore : une mise en page à deux
colonnes (liste à gauche, carte ou publication à droite), à décider.

## Mot de passe oublié (2026-12-17)

« Mot de passe oublié ? » sous le mot de passe de la connexion : l'adresse
(celle déjà tapée suit), puis **un code reçu par e-mail** et le nouveau mot
de passe, sur le même écran ; une fois changé, la session est ouverte.
Un code plutôt qu'un lien : l'app n'a pas de liens profonds. L'écran ne
dit jamais si l'adresse a un compte (« Si un compte existe avec… »).
Attend le propriétaire : le modèle d'e-mail « Reset Password » du
dashboard doit contenir `{{ .Token }}`, et l'envoi d'e-mails un vrai SMTP
(voir « Inscription par e-mail » en tête).

## Supprimer son compte

Réglages → « Supprimer mon compte » → fonction Edge `supprimer-compte` (ne
supprime que le compte du jeton) : souvenirs, lieux personnels, fichiers des
buckets (souvenirs et leurs miniatures, instants, avatars, couvertures de
listes, captures d'« Aide et contact »), puis le compte ; le reste part en
cascade depuis `profils`. Les `retours` restent, sans auteur ni captures
(2026-12-17 : les couvertures et les captures restaient). Google Play
demande aussi une page web pour demander la suppression sans l'app : elle
sera avec les textes légaux, une fois en ligne.

## Partager une publication vers Tabl (2026-12-07)

Depuis TikTok, Instagram, Facebook, YouTube (Shorts), Snapchat, Google
Maps, Pinterest, X, Threads ou n'importe quel lien : « Partager » → Tabl.
La feuille « Depuis TikTok » s'ouvre et **tombe directement sur le
restaurant le plus probable**, déjà dans « Enregistrement » (mes envies),
avec « Voir la fiche » et « Ce n'est pas le bon restaurant » (2026-12-07 :
« le but, c'est qu'on tombe directement dessus, et si ce n'est pas le bon,
qu'on puisse changer »).

- **Sans IA, pour l'instant** (choix du propriétaire) : des règles
  (`services/restaurants/reperage_publication.dart`), et la personne se
  reprend d'un geste. Rien n'est envoyé à un serveur de Tabl : le
  téléphone lit lui-même la page publique de la publication. Une IA
  (lire la légende, voire la vidéo) reste une piste ouverte, à décider.
- **Situer la publication**, du plus sûr au moins sûr : la position d'un
  lien Google Maps ; une **adresse** (celle du lieu tagué de TikTok, ou
  écrite dans la légende : avec son code postal, « Ch.D’Haecht 45,
  1210 », « 9b Quai Antoine Riboud, 69002 LYON » ; ou sans, après une
  épingle ou suivie de « à Liège »), écrite en entier avant d'être
  géocodée (« Chaussée d’Haecht 45, 1210 Bruxelles », « Cr » → « Cours » :
  Mapbox ne lit pas les abréviations et, sans commune, cherchait au
  Canada), et refusée si le résultat ne porte aucun des mots de la rue
  (un seul suffit : la légende écrit « Ramparts » pour « Remparts ») ;
  quand la ville est devinée, l'adresse est aussi essayée seule, en même
  temps (#matcha n'est pas une ville) ; sinon une **ville** : celle du
  lieu tagué ou de l'adresse (sûre), ou devinée dans le texte (« à
  Bruxelles », « SUR BRUXELLES », « in Brussels », « au cœur de »,
  « Brussels' oldest », « … | Brussels », « Wagon, Lille », #bruxelles ;
  jamais « Rue de Gand », #food, #fyp, #brusselsfood…), crue seulement si
  c'est une ville (ni une rue, ni un pays), qu'elle porte ce nom ou
  qu'elle est à moins de 300 km de moi (« Brussels » répond
  « Bruxelles » ; « Leon » répondrait León, en Espagne).
- **Le plus probable** (`restaurantProbable`) : à une adresse, celui de
  ce nom à moins de 300 m, sinon aucun (il n'est pas encore dans Tabl :
  on choisit dans la liste ou sur la carte, centrées sur l'adresse) ;
  dans une ville, à moins de 20 km, le nom le plus ressemblant puis le
  plus près du centre ; sans endroit, le plus ressemblant puis le
  premier de la recherche. Jamais un autre nom : le même, l'un qui
  commence par l'autre (« Kabuki » / « Kabuki Japanese Kitchen »), sans
  l'article (« L’ILLUSION » / « Illusion »), ou très ressemblant
  (« Bouillon Brussel » / « Bouillon Bruxelles »).
- **Se reprendre** : « Ce n'est pas le bon restaurant » le retire des
  envies (seulement s'il vient d'y entrer) et ouvre la liste, le mauvais
  en dernier, avec « Liste / Carte » comme à la création : la carte se
  pose sur l'adresse (zoom 17) ou la ville (zoom 14).
- **Ce qui est lu** : TikTok, la page de la vidéo (son oEmbed ne donne
  plus la légende) : le **lieu tagué** quand il peut être un restaurant
  (`lieuTagueRestaurant` : une adresse avec un numéro de rue, pas
  seulement un code postal, et pas un endroit public : « Bruxelles-
  Central », « Karreveld », « Pont Gray-Couronne » ; d'eux, on ne garde
  que la commune), mis en tête, puis la légende. Et **ce que dit la
  vidéo** (2026-12-09) : la transcription que TikTok fait lui-même, dans
  la langue de la vidéo (`subtitleInfos`, source `ASR`, jamais une
  traduction `MT`), donnée par sa page publique, sans compte. Une vidéo
  sur trois environ en a une (24 sur 69 du banc) ; les autres n'ont que
  de la musique. On n'en garde que les noms annoncés (« on t'emmène chez
  umami », « ça s'appelle brut », « direction la table rustique ») :
  sans majuscules sûres, les mots qui suivent, jusqu'à ce que la phrase
  reprenne. Après toute la légende (une voix transcrite écorche les noms :
  « le bistromantin »), avec deux places gardées ; seule, elle retrouve
  le nom de 10 vidéos sur 24. Lue **depuis le téléphone**, comme le
  reste : aucune clé à cacher, rien à déployer, et TikTok ferme plus vite
  sa porte à un serveur qui lit pour tous. Seule une IA, plus tard, irait
  dans une fonction Edge de Supabase, pour garder sa clé. YouTube : le titre (oEmbed). Les autres : les balises de la
  page, sans les compteurs d'Instagram (« 4 785 likes, 79 comments… »),
  et sans ce que montre une page fermée à qui n'a pas de compte
  (« Connectez-vous… », « Instagram ») ; d'une page Instagram ou
  Facebook, son nom, sinon celui écrit dans le lien
  (`facebook.com/ChezLeon1893` → « Chez Leon »). Instagram, en plus
  (2026-12-08, un reel du Bistrot d'Ans que rien ne trouvait) : la page
  du compte qui publie. Quand sa bio donne une adresse avec un numéro de
  rue, c'est le restaurant qui publie lui-même : son nom (sinon son
  pseudo) et cette adresse deviennent le lieu, comme un lieu tagué de
  TikTok (`lieuDuCompteInstagram`). Jamais pour un créateur, ni quand la
  légende donne déjà une adresse. Un pseudo et un nom faits des mêmes
  lettres sont le même nom (« lebistrotans » et « Le Bistrot Ans »).
  Un lien court (`vm.tiktok.com`, `maps.app.goo.gl`…) est suivi jusqu'au
  vrai, et c'est lui qu'on garde.
- **Les pistes, de la plus sûre à la moins sûre** (`pistesRestaurant`,
  huit au plus) : le lieu d'un lien Google Maps ; ce qui suit 📍/📌 (pas
  une adresse, pas une phrase : « 📍 À sa tête… ») ou y est collé
  (« Smala📍 », « MR NAAN : 📍 ») ; « chez X », « chez @X »,
  « check out X » ; « le restaurant X », « Restaurant: X » ; « on a testé
  X », « viens découvrir X », « on vous parle de X », « je vous présente
  X » ; « … : X » au bout d'une ligne ou devant un émoji ; plusieurs mots
  que reprend un mot-dièse (« LA MAISON DU GRILL » #lamaisondugrill) ;
  le compte TikTok du restaurant lui-même (il se cite en mot-dièse et
  dit « notre ») ; les comptes mentionnés, aussi sans la ville ni le
  domaine au bout (« @pozbrussels » → « poz », « @Mr Naan liège » →
  « Mr Naan », « @Ozashi.be » → « Ozashi ») ; un mot que reprend un
  mot-dièse (pas « à Marcinelle #Marcinelle ») ; un nom à majuscule
  intérieure (« PâtesTime »), en capitales, plusieurs mots à majuscule
  (pas une rue) ; les premiers morceaux courts de la première ligne
  (sans la ville qui les termine, aussi sans le genre devant : « Brunch
  Cliff » → « Cliff »). Jamais : une adresse, un code postal et sa
  commune, des mots génériques seuls (« Adresse FOOD ultra GOOD »,
  « SUSHI BAR HALAL »), une ville, un lien écrit sans « https:// », le
  compte d'un créateur qui publie (« onlyfoodlyon », « yum.liege ») ;
  un morceau au hasard sans majuscule seulement faute de mieux (« Merci »
  tomberait sur un restaurant de ce nom).
  Elles sont cherchées toutes ensemble ; la première qui tombe sur un
  restaurant décide, et reste dans le champ pour se reprendre.
- **Banc de vraies publications** (`test/services/partages_reels_test.dart`,
  2026-12-08) : 144 publications réelles au 2026-12-09 (TikTok et
  Instagram surtout, YouTube, Facebook) avec, pour chacune, le nom à
  lire, la ville et si l'adresse doit être trouvée. Leur texte et les réponses de Mapbox sont
  enregistrés (`partages_reels.json`) : le banc tourne avec les autres
  tests, sans réseau. Pour lire celles qui manquent et redemander à
  Mapbox : `flutter test test/services/partages_reels_test.dart
  --dart-define=RESEAU=true --dart-define-from-file=.env`
  (`--dart-define=RELIRE=true` : toutes relues)
  (`--dart-define=DETAILS=true` : les noms qui ne sont pas en tête). Sans
  annuaire, il ne mesure que la lecture ; avec
  `--dart-define=ANNUAIRE=google` (et la clé dans `.env`), il cherche
  aussi dans Google comme l'app et compte le restaurant **retenu
  d'office** ou **parmi les 3 premiers** (`--dart-define=RESULTATS=…` :
  le détail). La base locale (`SUPABASE_LOCAL`, 127.0.0.1:8797) doit
  répondre : un petit serveur qui répond `[]` à tout suffit.
  Résultats : premier lot (53), avant 27 réussies, après 53 ; second lot
  (24, jamais vu pendant le réglage) : 20 du premier coup, 23 ensuite
  (la 24ᵉ n'est plus publique) ; le bon nom en tête des recherches pour
  63 publications sur 64 qui le disent (13 sur 20 du premier coup pour
  le second lot).
  **Lot TikTok du 2026-12-09** (40 vidéos jamais vues, 38 lisibles sans
  compte) : du premier coup, dans Google, 22 retenus d'office et 25
  parmi les 3 premiers sur 38 ; après réglage, 30 et 34. Deux noms ne
  sont écrits nulle part lisiblement (« W », « panda Walk » dit pour
  Panda Wok : proposé par ce qui est à l'adresse). Ratés restants :
  restaurant absent de Google ou rebaptisé (Ô Welsh, El Puerto devenu
  L'espadon), bar classé « salle d'événements » (Chasse ma Brune).
  **Lot Instagram du 2026-12-09** (41 reels et publications, trouvés
  dans des articles d'Elle Belgique : les moteurs de recherche ne
  donnent pas les liens des reels) : du premier coup, 11 sur 40 bien
  lus (nom et ville) ; après réglage, 40 noms lus et, dans Google, 38
  retenus d'office sur 41. Un restaurant y publie souvent sans se
  nommer ni dire où (« Nos terrasses sont prêtes ☀️ ») : c'est **son
  compte** qui le dit (voir plus bas). Ratés restants : un club privé
  absent de Google (The Merode), un restaurant que Google appelle
  encore de son ancien nom (Charly's Diner, « CHARLY'S (POPOTES) »), un
  restaurant qui cite son aîné (Eight, « After Seven comes Eight »).
  Ensemble (143 publications) : 121 retenus d'office, 127 parmi les 3
  premiers.
- **Ce qu'on a appris de ces lots (2026-12-09)** : le compte qui publie
  sur Instagram (`og:url`, son nom affiché dans `og:title` ou
  `twitter:title`) est une piste, sauf un créateur : en tête quand la
  légende ne cite aucun autre compte, sinon après elle ; sa ville aussi
  (« danieli.liege », « perbaccogent », « ARNO ristorante Ghent »).
  Google répond « Gangnam-gu, Séoul » à « Gangnam » même autour de
  Mons : rien de retenu, les deux premiers noms repartent avec la ville
  (« Gangnam Mons »), seulement dans ce cas (chaque appel coûte). Une
  chaîne (« HUGGYS Liège », « HUGGYS Bruxelles 1 ») : le plus près de
  la ville, sinon du téléphone. À une adresse précise sans nom qui
  tombe juste : ce qui s'y trouve, au plus près. Jamais un hypermarché
  ni un hôtel (leur boulangerie, leur bar), même autour d'un point.
  Essayé le 2026-12-07 sur le simulateur, en partageant depuis Safari
  (le bouton « Partager » de YouTube ouvre aussi la feuille d'iOS) :
  TikTok Les Brigittines (lieu tagué) et Zeyya (nom + « au cœur de
  Bruxelles ») trouvés d'office ; YouTube Short « Chez Leon » et page
  Facebook de Chez Léon : le bon Chez Léon ; page Instagram de Bouillon
  Bruxelles : trouvée ; TikTok L'ILLUSION : adresse située, mais pas
  encore dans la base. Snapchat n'a pas été essayé (pas de publication
  publique d'un restaurant sous la main). Dans l'app TikTok, le panneau
  de partage mène à la feuille d'iOS par « Plus ».
- **Le lien appartient à l'enregistrement**, pas au restaurant : c'est
  *mon* envie qui vient de *cette* publication (`source_url`,
  `source_plateforme` sur `restaurants_sauvegardes`). Déjà dans mes envies :
  « Déjà dans vos enregistrements. », le premier lien reste (pas de droit
  de le modifier).
- **Retour à la publication** : sur la fiche d'un restaurant de mes envies
  venu d'un partage, « Voir sur TikTok » (ou Instagram…) ouvre la
  publication dans son app. Retiré des envies : le bouton part avec.
- **Mécanique** : iOS, une extension de partage (`ios/Partage/`, sans
  paquet) range le texte partagé dans le groupe d'apps `group.be.tabl.app`
  puis ouvre `tabl://partage` ; Android, `MainActivity` garde le texte de
  l'« intent ». Dart le prend par le canal `tabl/partages`
  (`PartageService.prendreRecus`), au lancement et au retour dans l'app.
  `FlutterDeepLinkingEnabled` est à `false` : `tabl://partage` ne fait que
  réveiller l'app.
- **À faire : ajouter depuis un lien copié** (demandé par le
  propriétaire, 2026-12-09). Aujourd'hui, seul « Partager » → Tabl ouvre
  la feuille. Quand on a seulement copié le lien (« Copier le lien » dans
  TikTok, Instagram…), Tabl devrait pouvoir s'en servir aussi, par le même
  chemin (`lirePartage`, puis la feuille « Depuis TikTok »). Où le mettre
  reste à décider : un bouton « Coller un lien » (dans « Enregistrement »,
  ou sur le « + »), ou Tabl qui propose le lien copié à l'ouverture (iOS
  demande alors la permission de lire le presse-papiers).
- **Jamais un restaurant ajouté à la main depuis une publication**
  (décision du propriétaire, 2026-12-09) : on n'ajoute un restaurant à
  la main que si on y est allé. Une publication vue ne suffit pas (pas
  précis, et le restaurant n'existe peut-être plus) : quand l'annuaire ne
  le trouve pas, la feuille laisse chercher, sans proposer de le créer.
- **L'IA en dernier recours** (demandée par le propriétaire,
  2026-12-09, codée le 2026-12-10) : seulement quand les règles n'ont
  rien retenu (un nom montré à l'écran mais jamais écrit, mal transcrit
  : « panda Walk »). L'app envoie le texte public de la publication
  (légende, ce que dit la vidéo, compte, lieu tagué) et les noms déjà
  cherchés à la fonction Edge `identifier-restaurant`, qui demande à
  Claude Haiku 5.5 le nom de l'enseigne et sa ville (≈ 0,03 centime) ;
  l'app les cherche ensuite dans l'annuaire comme ses propres pistes
  (`IdentificationIA`, `ReperageRestaurant._parIA`). Rien du compte de
  celui qui partage ne part chez Anthropic. Au plus 30 appels par compte
  et par jour (table `appels_ia`, réservée à la fonction). Hors ligne,
  limite atteinte ou IA non configurée : comme sans elle. À lancer par
  le propriétaire : la migration `20261209000000_appels_ia.sql`,
  `supabase secrets set ANTHROPIC_API_KEY=…`,
  `supabase functions deploy identifier-restaurant`.
  Mesurée le 2026-12-10 sur le banc (143 publications, vrai Google, même
  consigne : `ANTHROPIC_API_KEY` dans `app/.env`, lue par le banc) :
  31 appels (≈ 1 centime) ; retenus d'office 121 → 126, parmi les 3
  premiers 127 → 130 (+ « W » trouvé, que le banc ne compte pas). Quand
  la publication ne nomme aucun restaurant, elle rend une liste vide.
  Elle reçoit ce qui est à l'adresse de la publication (« panda walk » →
  Panda Wok), mais un nom qu'elle donne doit se lire dans la publication
  (`nomTireDeLaPublication`) : sans cela, elle avait pris « Chicken Spot »,
  la porte à côté de La Braza, que Google n'a plus. Ratés restants : le
  restaurant absent de Google ou rebaptisé, ce que l'IA ne peut pas
  changer.

## Icône de l'app (2026-12-07)

Le mot « tabl. », sans E. Source et façon de la régénérer :
`scripts/icone_app.html`.

## Annuaire des restaurants

Guide pratique (basculer, ce que voit chaque monde, fichiers, tests) :
`docs/annuaire_restaurants.md`.

Un filtre « lieux où l'on mange » a été codé puis **mis en pause** (« pour
l'instant on garde tout ») ; rien n'a été appliqué à la base. Pour le
reprendre : `git revert dfd6712`. Exigence : des règles valables pour le
monde entier, jamais de liste d'exclusion à la main.

**L'annuaire se change sans toucher aux écrans, et deux annuaires ne se
mélangent jamais** (2026-12-08 : « si demain je veux en tester une
troisième ou une quatrième, juste en changeant l'implémentation » ; « si
je suis sur Google, je ne dépends plus du tout de Foursquare »).
**Un seul interrupteur, en base, pour toute l'app** (2026-12-08 : « je
dois pouvoir passer de l'un à l'autre très facilement ») : la table
`annuaire_actif`, une ligne, que seul le propriétaire bascule (tableau
de bord Supabase : `update public.annuaire_actif set source = 'google',
change_le = now();`). Tout le monde est toujours dans le même monde ;
l'app le relit à chaque lancement et à chaque retour au premier plan
(`AnnuaireSelonLaBase`, le dernier monde connu gardé sur le téléphone).
Basculer vers Google demande une app qui le connaît (la clé
`GOOGLE_PLACES_CLE` dans le build).
- **Deux mondes complètement séparés** (2026-12-08 : « je ne veux pas
  qu'on soit à cheval sur les deux » ; « pour la maintenabilité, il faut
  vraiment que les deux soient séparés »). Chaque restaurant appartient
  au monde où il a été créé : ceux d'un annuaire, ceux écrits à la main
  (« Pas dans Tabl ? ») et les lieux personnels (« Chez moi »…). La base
  ne montre que ceux du monde en cours, leurs moments (les siens
  compris), envies, listes, propositions et avis ; la carte, le Fil et
  les compteurs aussi. Rien n'est commun, sauf les comptes et les
  abonnements. En mode Google, on repart de zéro ; en revenant à
  Foursquare, tout revient. Un restaurant de Foursquare et son double
  chez Google sont deux restaurants. Si Google est retenu, le
  propriétaire supprimera ce qui est de Foursquare.
- **Comment.** `restaurants` reste ce vers quoi tout pointe ; sa
  `source` (jamais vide) est posée par la base à la création, le monde
  en cours ; l'app ne l'envoie pas et ne peut pas en choisir une autre.
  Un lien vers un annuaire reste dans son monde (contrainte
  `restaurants_source_du_lien`). Chaque annuaire a sa table :
  `lieux_reference` (Foursquare, copié dans la base, sa licence le
  permet), `lieux_google` (le seul `place_id`). Rien ne s'écrit vers
  l'autre monde : un brouillon commencé avant la bascule part en échec
  (on change de restaurant), il ne publie pas en cachette. Migrations
  `20261208000000_sources_separees` et `20261208010000_mondes_separes`
  (qui remplace le « commun aux deux » d'abord choisi, et l'en-tête
  `x-tabl-source` par lequel chaque app disait son annuaire), testées
  par `scripts/tester_sources_separees_pglite.mjs`, mesurées par
  `scripts/mesurer_sources_separees_pglite.mjs`.
- **Des interfaces, une implémentation par annuaire** (demande du
  2026-12-08 : « comme en Java, des interfaces qu'on implémente, pour
  avoir un tout, tester facilement et passer de l'un à l'autre »). Le
  contrat : `AnnuaireRestaurants` (`annuaire_restaurants.dart`) =
  chercher (`RechercheLieuService`, pour les écrans) + enregistrer
  (`RegistreRestaurants`, pour les moments, le partage, les Tables, la
  carte) ; le compilateur refuse une implémentation incomplète. Deux
  implémentations, `AnnuaireFoursquare` et `AnnuaireGoogle`, qui ne
  dépendent que d'interfaces : `RestaurantsTabl` (le dépôt de la table
  `restaurants`, partagé, sur Supabase : `RestaurantsTablSupabase`),
  `ApiLieux` (l'API en direct : `ApiGooglePlaces`) et `LieuxGoogle` (la
  table `lieux_google` : `LieuxGoogleSupabase`). Testées sans réseau ni
  base, avec des faux (`RestaurantsTablSimule`). La création : une
  seule fonction, `annuaireRestaurants` (`services_tabl.dart`), appelée
  par `AnnuaireSelonLaBase` pour le monde de l'interrupteur ; `main.dart`
  passe ce même annuaire à tous les services.
- **Chercher.** Foursquare : les fonctions SQL cherchent ses lieux avec
  les restaurants de Tabl, en une requête. Google : l'API et, en même
  temps, les restaurants de Tabl, que la base filtre ; elle ne lit plus
  `lieux_reference`. Sans doublon (même nom à moins de 150 m), le nom le
  plus proche de ce qui est tapé d'abord ; une panne de Google laisse
  les restaurants de Tabl ; sur la carte de choix, Google seulement à
  partir du zoom 13 (chaque appel se paie).
- **Brancher une nouvelle source** : son nom dans `SourceAnnuaire`, son
  implémentation d'`AnnuaireRestaurants` (et de `ApiLieux` si elle se
  consulte en direct), une ligne dans `annuaireRestaurants` ; en base,
  sa table d'identifiants et sa colonne sur `restaurants` (comme
  `lieux_google`), et sa place dans `source`.
- **Google Places** (API « New ») : Text Search pour un nom (autour de
  moi, en français, seulement les lieux où l'on mange ou boit), Nearby
  Search autour d'un point ou d'une zone. La clé est dans l'app : la
  restreindre à « Places API (New) » et à l'app iOS `be.tabl.app`.
  **Pour l'essai seulement** : un restaurant Google garde encore son
  nom, son adresse et sa position sur sa ligne `restaurants` (toute
  l'app les lit là) ; les conditions de Google ne permettent de garder
  que l'identifiant (la position 30 jours). En Europe (compte facturé
  dans l'EEE, conditions du 8 juillet 2025), sur une carte, quelle
  qu'elle soit, Google compris, seuls la position et l'identifiant d'un
  lieu sont permis : ni son nom ni son adresse ; hors carte, ses données
  ne servent qu'à des usages listés, dont l'autocomplétion et
  « identifier un lieu dans une publication d'un réseau social ». Seule
  exception : les composants de Google (Places UI Kit), qui n'existent
  pas pour Flutter. À trancher avant de l'ouvrir au public.
- **Essayer Google sans clé** (Google n'a pas de bac à sable) :
  `python3 scripts/faux_google_places.py` joue Google sur le Mac (mêmes
  adresses, en-têtes et réponses, des lieux inventés autour de Liège ;
  les clés `refusee`, `panne`, `lente` simulent les ennuis). L'app le
  vise avec `GOOGLE_PLACES_CLE=essai`,
  `GOOGLE_PLACES_URL=http://127.0.0.1:8798/v1`, une fois l'interrupteur
  de la base sur Google. De bout en bout :
  `integration_test/annuaire_google_visuel_test.dart` (la vraie feuille
  « Où et quand », le vrai client HTTP, la base simulée). Le contrat
  commun des annuaires : `test/services/annuaire_restaurants_contrat_test.dart`,
  qu'une nouvelle source doit passer. Un appel à Google abandonne au bout
  de 8 s (`ApiGooglePlaces.delaiMax`).
- Les fonctions qui partent d'un restaurant déjà ouvert (fiche,
  classement, « Découvert par », badges) ne filtrent pas : on n'y
  arrive que par un restaurant de l'annuaire en cours.

## Barre de navigation (2026-12-01, maquette « Navigation Lab 5.0 »)

La maquette « Porcelaine, + au milieu », aux couleurs de la charte (son
vert n'allait pas avec l'app) : une capsule de verre qui flotte au-dessus du contenu, **Fil, Tables, +,
Explorer, Profil**, dans cet ordre. L'onglet choisi est dans une pilule
d'encre, son icône suivie de son nom ; les autres, l'icône seule.
- **Le « + » ne bouge jamais** : un disque d'accent au milieu exact de
  l'écran. La pilule ne prend sur la place de son voisin que dans sa
  moitié. À l'appui, « l'Auréole » : le disque s'enfonce à peine, un
  cercle d'accent très fin se dessine autour tant que le doigt est posé.
- **Au défilement**, elle se resserre autour du « + » en suivant le doigt
  (le nom de l'onglet s'efface), et revient quand on remonte, en haut de
  la page ou en changeant d'onglet.
  **Jamais plus vite qu'en 320 ms d'un bout à l'autre** (2026-12-07) :
  même un défilement très rapide laisse voir le mouvement, comme sur
  Instagram. **Sur la carte de l'Explorer aussi** : elle se resserre
  quand on déplace ou zoome la carte du doigt, et reprend sa taille un
  instant après que la carte s'est arrêtée.
- De jour, **un fond blanc plein** (2026-12-07) : ce qui défile derrière
  ne se voit pas, flouté, sous les icônes ; la nuit, son verre sombre.
  Verre, tailles et mouvements sont dans `theme/barre.dart`, hors charte.
- Un point sur les Tables (d'accent, du nouveau) et sur le « + »
  (d'encre, un brouillon à terminer).
- Pas repris de la maquette : la couleur du « + » qui s'étend pour ouvrir
  la caméra.
- **Cachée dans l'Explorer quand sa liste est levée** (2026-12-01, voir
  Carte et Explorer), et dans la Constellation.
- **La bulle, comme sur l'iPhone (2026-12-06)** : on maintient la barre
  puis on glisse sur les onglets ; une bulle de verre suit le doigt, en
  loupe, et l'onglet sous le doigt est choisi au lâcher. Un toucher reste
  un toucher ; le « + » n'a pas de bulle. **Une seule bulle**
  (2026-12-07) : tant qu'elle est là, la pilule d'encre s'efface ; au
  lâcher, elle renaît sous l'onglet choisi, sans glisser.
- **Glisser d'une page à l'autre (2026-12-06, comme Snapchat)** : depuis
  le bord gauche ou droit de l'écran, on fait glisser jusqu'à l'onglet
  d'avant ou d'après (le « + » sauté) ; la page suit le doigt et se pose
  avec un ressort, ou revient si on n'est pas allé assez loin. Un
  toucher près du bord reste un toucher. L'Explorer (sa carte) ne se
  construit qu'une fois posé.

## Le haut du Fil (2026-11-30, maquette « Fil 14 »)

« Tabl. » en Instrument Sans gras, **le bouton d'ajout d'abonnements**
(remis le 2026-12-02, à gauche de la cloche ; un point quand des
demandes attendent ; il ouvre Abonnés), et la cloche avec **le nombre de
nouvelles notifications** (« 4 », « 9+ »). Plus de « Ces 30 derniers
jours » (jamais branché).

## Apparence : une seule charte (2026-11-14)

- **Plus de réglage Apparence** : l'app a une seule charte à la fois,
  choisie dans `TablCharte` (`theme/tokens.dart`) — une matière (papier ou
  nuit) et une teinte (braise, sauge, bleu, mono). Aujourd'hui : **Papier ·
  Braise**. Changer ces deux lignes change toute l'app ; un test vérifie
  que chaque combinaison reste lisible (contraste ≥ 4,5).
  Le réglage reste retenu (`Apparence`) mais n'a plus d'effet visible.
- **Sur une photo, toujours la nuit** : caméra, finalisation, visionneuse,
  gestes posés sur la photo d'un moment. La
  Constellation (un ciel) aussi. Le détail est dans `docs/charte_verre.md`.
- Un écran lit ses couleurs par `TablCouleurs.of(context)`, jamais une
  couleur écrite à la main ; l'Explorer garde sa palette (`PaletteExplorer`),
  tirée de celle de la charte.
- **L'interrupteur Clair ⇄ Sombre (2026-12-17)**, d'après l'animation
  du « dark mode toggle » de Matteo (@matteodotsui, vidéo du 2026-12-12)
  que le propriétaire a donnée en exemple de « petits trucs qui rendent
  l'utilisation extraordinaire » — **l'animation, pas son aspect** : le
  verre en relief (dégradés, reflets, ombres) a été refusé le même jour,
  « ça ne colle pas avec la DA ». Donc dans la charte : une piste plate
  (la couleur d'une pastille au repos), une pastille pleine d'encre qui
  glisse (`TablInterrupteurApparence`). Elle s'arrête au milieu le temps
  que la lune se referme en éclipse, cerclée de l'accent, puis l'anneau
  devient soleil ; le thème change alors et se répand en cercle depuis
  l'interrupteur sur tout l'écran, bord flou, une lueur vers le jour
  (`TablBasculeApparence`, posée par `TablApp`). Dessous, « Comme votre
  téléphone ». Sans animations (réglage du téléphone) : tout change d'un
  coup. Profil privé : le même geste, un cadenas dont l'anse se ferme
  (`TablInterrupteurPrive`). Filmé sur Tabl Testeur :
  `integration_test/apparence_visuel_test.dart` (`FILMER=true` +
  `simctl io … recordVideo`).
- **Les Réglages refaits (2026-12-17)** (« le menu des réglages n'est
  pas très beau ») : des cartes groupées comme sur l'iPhone, sans titres
  de rubrique (`FeuilleReglages`, `TablGroupeReglages`) — l'apparence et
  la langue ; le compte (profil privé, comptes bloqués) ; l'aide ; puis
  se déconnecter. La feuille peint son fond : il suit le thème quand il
  change feuille ouverte.
- **Les petits gestes (2026-12-17)**, dans la charte : plus aucune roue
  de chargement, une petite lune qui passe par ses phases à l'encre
  (`TablChargementLune`) ; le signet Enregistrer d'une publication se
  remplit de l'accent de bas en haut, en gonflant un peu ; l'épingle
  d'une liste tombe et se plante d'un rebond (`TablIconeAnimee`).
  Proposés ensuite au propriétaire, pas encore faits : la pastille de la
  barre de navigation qui glisse d'un onglet à l'autre, et tirer pour
  rafraîchir le Fil avec la lune.
- **Le point sur les chargements (2026-12-17)**, demandé par le
  propriétaire (« qu'il ait l'impression que quelque chose se passe, pas
  un freeze ») : corrigés — la déconnexion sans réponse, Publier qui
  lançait deux cloches, les repas d'avant en double si l'on quittait
  pendant l'envoi, la double ouverture d'une notification, l'échec muet
  d'un instant supprimé, le voile de la langue qui attendait le réseau.
  Le profil d'un autre et les notifications s'affichent tout de suite
  dans leur dernière version ; la fiche d'un restaurant ne saute plus et
  son « 0,0 » de départ a le reflet des formes grises ; l'onglet Tags
  n'est plus vide ; écran de lancement aux couleurs de l'app (iOS,
  Android) ; « Réessayer » sur le Fil et les abonnés. Supprimer un moment,
  garder un restaurant, signaler, bloquer, voter une info : aussitôt.
  Les publications « dès que possible » repartent au retour du réseau et
  leur issue est dite. Tirer pour rafraîchir : la lune. Restent, faute
  d'accord : photos réduites avant l'envoi et miniatures des grilles
  (paquet `flutter_image_compress`).
- **La langue se choisit sur place** : la ligne s'ouvre sur chaque langue
  dans la sienne, avec « Bon appétit » dans la sienne (`bonAppetit`). En
  choisir une : la coche y passe, l'écran se voile, « Guten Appetit »
  s'écrit, et l'app (qui repart de zéro, `SelonLaLangue`) revient dessous
  sur le profil plutôt que sur le Fil (`TablVoileLangue`,
  `MonProfil.rouvrirApresLangue`).
