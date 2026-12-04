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
- **Constellation** : globe 3D essayé dans un prototype seulement ; plan des
  villes (rues, eau, parcs) pas fait ; performance sur un vrai iPhone avec
  beaucoup de restos jamais mesurée.
- **Fiche d'un restaurant** : les horaires et le site web des maquettes
  attendent leurs données : pas faits (les temps de trajet sont estimés
  depuis le 2026-12-02, voir « L'itinéraire de la fiche »).
- **Premiers pas : les films des bulles** (l'écran tel qu'il sera, en
  petit et animé, fait des vrais composants avec de fausses valeurs) : pas
  encore faits. Ils ont besoin de photos d'exemple dans l'app : un dossier
  d'assets à approuver.
- **Deep linking** (retour dans l'app depuis un e-mail) : pas fait.
- **Onglet Tables : « en construction »** (2026-11-14). L'écran des Tables
  (`EcranTables`) est gardé tel quel ; `_tablesEnConstruction` dans
  `ecran_principal.dart` le rallume. Les autres accès aux Tables
  (« On y va ? » sur une fiche, filtre « Une Table », audience d'un moment)
  restent ouverts.
- Catégories Foursquare : traduites côté app par `libelleCategorie`
  (table de la taxonomie « Dining and Drinking » + adjectif de cuisine pour
  « X Restaurant »). Une catégorie inconnue reste en anglais : compléter la
  table au besoin.

## Social

- **Suivi asymétrique façon Instagram** (`abonnements` : `suiveur_id` →
  `suivi_id`, statut `en_attente`/`accepte`), jamais d'amitié mutuelle.
- **Profil privé par défaut.** Privé : « Tout le monde » = abonnés acceptés.
  Public : tous les utilisateurs, abonnement sans accord. Passer de privé à
  public accepte les demandes en attente.
- **Suggestions d'amis** : raisons dans l'ordre « me suit » > moments
  partagés (tags) > amis en commun (≥ 1). Jamais « mêmes restos »
  (intrusif), pas encore les contacts. Le « ✕ » est définitif et invisible
  pour l'autre. Affichées dans le Feed après la 4e publication, au plus une
  fois tous les 3 jours par appareil ; toujours dans un Feed vide ; en haut
  de l'écran Abonnés. Pas de repli « profils actifs » pour un nouvel inscrit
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
- Pas encore : la liste des comptes bloqués dans les Réglages (on débloque
  depuis le profil, trouvé par la recherche) ; les Tables et les listes
  publiques ne tiennent pas compte du blocage.

## Publier un moment

- **Un brouillon local, plusieurs photos** : chaque photo prise ou importée
  s'ajoute, à la suite, au brouillon ouvert dans la caméra, quelle que soit
  sa date (pas de regroupement automatique par heure : un deuxième import
  ne remplace jamais les photos déjà là). On en retire une avec le ×.
  La publication passe ensuite par la cloche. Parcours : création → cloche
  (`ParcoursCreation`).
  **La création tient sur un seul écran, posée sur le viseur (2026-11-24,
  `EcranFinalisation.camera`)** : plus de « Continuer » ni de page qui
  monte, rien ne glisse par-dessus la caméra. En haut, « Plus tard » à
  gauche, **le flash au milieu** (2026-12-04, comme l'appareil photo de
  l'iPhone) ; à droite, « Qui peut voir » : une icône seule
  (2026-12-03, comme Facebook), le globe pour « Tout le monde », le
  cadenas en accent pour une audience choisie ; le détail est dans la
  feuille.
  Sous « Plus tard », le lieu proposé (dès l'ouverture, d'après la position
  du téléphone ; d'après la photo quand la première est importée), la date
  et le mot. Le rail à droite (Ajouter un mot, Ce qui ressort, Avec qui, La
  recette chez soi). Les emojis en petit au-dessus du déclencheur, sans
  « Comment c'était ? » : ils grossissent sous le doigt comme le Dock d'un
  Mac et disent leur nom, relâcher choisit. La rangée du déclencheur comme
  avant : Importer à gauche (puis la pile, qui ouvre l'éventail), le
  déclencheur au centre, **« Publier » à droite**, à la place de
  « Continuer ». L'éventail ouvert (ou une photo agrandie), le lieu, le
  rail et les emojis s'effacent le temps du tri. Le brouillon naît à la
  première photo : ce qui est choisi avant y est écrit à ce moment-là. « Modifier » un moment publié garde sa
  page sur les photos.
  **Le viseur, comme sur Instagram (2026-11-30)** : l'image n'occupe plus
  tout l'écran ; elle est arrondie, du haut de l'écran jusqu'à une bande
  noire en bas, et le déclencheur est dans l'image. Dans la bande : au
  centre, le grand angle (« 0,5 » / « 1× », comme l'appareil photo de
  l'iPhone, seulement si le téléphone en a un) ; à droite, retourner la
  caméra (selfie). En selfie, ni grand angle ni flash. Chaque ouverture de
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
    cas. Le plus probable (photos, sinon position du téléphone, qui ne sert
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
    « A ») : un rond cerclé d'accent, côté restaurants seulement. Il ouvre
    la même carte que « Quel restaurant ? » (`CarteChoixRestaurant`) : les
    restaurants près des photos, puis ceux de la zone regardée. **Aux
    couleurs de la charte (2026-12-04)** : un point de l'accent cerclé de
    papier, le nom centré dans une pastille de papier au-dessus, les
    groupes en bulles de l'accent ; celui qu'on touche passe à l'accent,
    comme une pastille choisie (plus de noir et blanc, et le texte n'est
    plus collé au bas de sa pastille — les notes de l'Explorer non plus).
    On en touche un, « Choisir ce restaurant » : c'est le lieu, la carte
    et « Où et quand » se ferment. **Elle arrive en douceur** : la
    feuille monte (420 ms), la carte n'est créée qu'une fois la feuille
    posée (créée pendant, elle figeait l'écran et la feuille sautait en
    haut), puis elle apparaît en fondu en descendant d'un cran vers le
    zoom 17 ; de la liste à la carte de « Quel restaurant ? », un fondu.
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
  « Plus tard », le flash, l'audience, « Importer », les emojis (le choisi
  cerclé d'accent), le pointillé de « Où étiez-vous ? ». Gardent un fond :
  « Publier » (et « Brouillons » à sa place), le déclencheur, les
  messages furtifs. La
  feuille « Brouillons » est toujours sombre, comme la caméra.
- **En-tête et feuilles de la finalisation**, même prototype, sans les
  traits de progression en haut (ça ferait « story » : on publie). En haut,
  sous « Plus tard » : le lieu (voir « Où l'on a mangé »), le moment du
  repas, puis le mot en italique — rien quand il n'y a pas de mot, le rail le propose. Les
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
- **Reprise après fermeture** : fermer la caméra, « Plus tard » ou quitter
  l'app garde le brouillon ; « + » le retrouve. Un envoi en attente repart
  dès que possible (au lancement de l'app ou à son retour au premier plan) :
  publier marche sans réseau.
- **Brouillon ouvert (2026-11-17)** : tant qu'on est dans la caméra ou la
  finalisation d'un brouillon, il est « ouvert » (repère sur le téléphone,
  avec l'étape). L'app fermée là, elle se rouvre directement dessus, à la
  même étape : le premier réflexe en revenant est de terminer le moment.
  Sorti du parcours (fermer, « Plus tard », publié), il redevient un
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
- **Modifier** (menu « ⋯ ») : rouvre la finalisation prérempli, sans la
  cloche ; **photos et date figées** ; les souvenirs ne sont pas encore
  modifiables.
- Pas encore : « Sans photo », import de photos de plus de 24 h.
- **La recette** (2026-11-24) : un repas fait chez soi ou chez quelqu'un
  (jamais au restaurant, ni « ailleurs ») peut porter sa recette, en
  photo, en texte (4 000 caractères au plus), ou les deux. À la création,
  une bulle « La recette » de plus dans le rail, sous « Avec qui » ; elle
  n'apparaît qu'avec un lieu chez soi ou chez quelqu'un. Changer de lieu
  pour un restaurant la garde au brouillon mais ne l'envoie pas. Dans le
  Feed et sur les profils : une pastille de verre « Recette » en bas à
  droite de la photo, qui ouvre la recette dans une feuille. La photo de
  la recette se voit de qui voit le moment, sans métadonnées, comme les
  autres. **Table à part** (`recettes`, une ligne par moment, sa propre
  clé et ses propres droits), jamais des colonnes de `souvenirs` : pour
  pouvoir gérer les recettes indépendamment du moment plus tard. Elle part
  avec le moment. Pas encore : l'ajouter ou la changer en modifiant un
  moment publié.
- **Qui peut voir ?** : une feuille, jamais une page. Trois choix : Tout le
  monde / Seulement… (Tables et/ou personnes) / Tout le monde sauf…
  (personnes). Une Table choisie inclut ses futurs membres. Taguer quelqu'un
  n'élargit jamais l'audience (avertissement « X était avec vous mais ne
  verra pas ce moment ») ; une personne exclue n'est jamais notifiée du tag.
- **Avec qui** (2026-11-25) : 20 personnes au plus (« 20 au plus » à côté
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
  Tout le reste dans **une bulle blanche, de la largeur de la photo, qui
  mord sur son bas**, centrée : **le nom du lieu en grand** (Instrument
  Sans gras ; la maison ou la tête de l'hôte devant, hors restaurant),
  dessous **la ville et la cuisine** (« Châtelain · Japonais »,
  `sousTitreLieu`) ; en haut à droite de la bulle, **combien étaient
  là** (« 👥 1 »), qu'on touche pour la feuille « Qui était là », avec
  leurs têtes ; puis **le mot**, seul (ni pseudo, ni guillemets), sur
  une ligne, en entier si on le touche. Sous un trait, trois gestes
  séparés : **réagir** (voir plus bas), **la bulle et le nombre de
  commentaires**, **le signet
  seul** (pas de « Je pique » : l'icône suffit ; absent sur son propre
  profil). Puis **le dernier commentaire**, et dessous « Voir les N
  commentaires ». Rien à zéro. Plus de phrase « Vous et 1 autre avez
  aimé » sous une publication ; elle reste sur un moment agrandi.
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
  personne. **Comme Facebook (2026-12-03, la capsule du 2026-12-02
  n'était pas claire)** : le bouton montre l'icône « réagir » tant que
  je n'ai pas réagi, puis **mon émoji seul**, à sa place, jamais mêlé à
  ceux des autres. Ce que tout le monde a donné est sur **une ligne à
  part, au-dessus du trait** : les trois émojis les plus donnés dans de
  petits ronds qui se chevauchent, puis **« 12 »**, ou **« Vous et 12
  autres »** quand j'ai réagi (« Vous » seul) ; personne : pas de ligne
  (`resumeReactions`). Toucher le bouton ouvre le choix au-dessus ; un
  autre émoji remplace le mien, retoucher le mien le retire. Les j'aime
  d'avant, et ceux des versions installées, sont des 😍. L'auteur n'est
  prévenu que de la première réaction, jamais d'un émoji changé. En base :
  `reactions.emoji`, limité aux six (migration
  `20261130000000_reactions_emoji.sql`) ; en ajouter un demande d'abord
  une migration. Le j'aime d'un commentaire est un cœur (2026-12-02).
- **Les commentaires sous une publication (2026-11-24)** : aucun = rien.
  Sinon **le dernier** (de ceux qui répondent au moment, pas une réponse)
  avec la tête et le pseudo de son auteur, suivi de « Voir les N
  commentaires » quand il y en a plusieurs (dessous, depuis le
  2026-11-30) ; le toucher ouvre la feuille
  des commentaires, qui les montre tous. L'icône Commenter est la bulle de
  la maquette (ronde, pointe en bas à gauche).

- **Les encarts (2026-11-24, style et statistiques revus le
  2026-12-01)** : de temps en temps, entre deux publications, un encart
  **dans le style de la maquette « Fil 14 »** (cartes pleines cerclées
  d'un contour sombre décalé, titres en Archivo resserrée et en
  capitales, étiquettes en Geist Mono ; hors charte, tout dans
  `theme/encarts_fil.dart`, cinq formes dans `widgets/encart_feed.dart`).
  **Tous dans `services/social/encarts_feed.dart`** : en ajouter ou en
  retirer un, c'est une ligne là. Trois genres : les suggestions de
  personnes (leur rythme ne change pas : après la 4ᵉ publication, au plus
  tous les 3 jours), **deux statistiques au plus sur les personnes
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
  compacte, le prénom la suit à sa droite. Les bandes épinglées (onglets,
  mois du journal) ont le même flou (`TablTokens.flouBandeau`).
- **En dessous, comme Instagram** (maquette « G », 2026-12-03, remplace
  la photo centrée du 2026-11-17) : la photo de profil à gauche, dans un
  anneau sobre de la couleur de la page ; à sa droite, **quatre chiffres
  en ligne, le nombre au-dessus de son mot** : restaurants, expériences,
  abonnés, abonnements (ces deux-là à toucher) ; le prénom dessous, puis
  le bouton (« Suivre »…). **Ni ville ni bio** : une personne n'est pas
  reliée à une ville. Pas de « sur Tabl depuis », pas de bouton Partager.
- **Les onglets sans un mot, comme Instagram** (2026-12-03) : une icône au
  trait chacun, un trait sous celui qu'on regarde ; le nom reste pour les
  lecteurs d'écran. **Dans l'ordre des autres apps** : Souvenirs (une
  grille), **Tags** (une tête et un @), Restaurants (fourchette et
  couteau), Listes (un signet).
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
  2026-11-24 : une seule grille 3 × 3, sans coupure ; la période de la
  rangée du haut — « Octobre 2026 », « Juin – août 2026 » — apparaît sur un
  voile flouté quand la grille atteint le haut de l'écran, et une poignée à
  droite fait remonter le temps ; **toucher une photo ouvre ses moments
  comme dans le Fil** (2026-12-01, comme Instagram : `ouvrirPagePublications`),
  sur celle touchée, en haut de l'écran ; au-dessus, les plus récents,
  dessous, les plus anciens. L'auteur sur chaque photo, comme dans le
  Fil ; sa tête ramène au profil. **On revient au profil en glissant vers
  la droite, de n'importe où sur l'écran** (pas seulement le bord, comme
  Instagram : `ouvrirEnGlissant`), ou par la flèche en haut à gauche ;
  la page arrive de la droite, comme sur iPhone. Le moment agrandi
  d'avant (`ouvrirPageMoment`) reste pour la fiche d'un restaurant et les
  notifications ; **un moment à
  plusieurs photos porte deux carrés superposés dans le coin**, comme un
  carrousel sur Instagram — plus de cœur « coup de cœur », 2026-11-25), **Restaurants** (recherche « Nom ou ville », tris
  Visites / Récents / A à Z, une ligne s'ouvre sur sa dernière visite et
  « Voir le restaurant »), **Listes**.
- **Listes** : des listes de restaurants où l'on est allé, dans l'ordre
  qu'on choisit. Chacune **privée** (moi seul) ou **publique** — elle suit
  alors la confidentialité du profil : abonnés acceptés si le profil est
  privé, tout le monde sinon (`peut_voir_liste`, comme un moment « Tout le
  monde »). Jamais un lieu personnel dans une liste. On enregistre la liste
  publique d'un autre (« Liste de X », « Enregistrer ») ; elle rejoint
  « Mes listes ». Création en deux temps (nom, qui la voit ; puis les
  restaurants), modification (nom, qui la voit, ordre, ajouts, retraits,
  suppression), « Voir sur la carte ». Puis les **guides par ville** (tous
  ses restaurants, ville par ville). **Pas de partage pour l'instant**, pas
  de filtre par moment de la journée.
- Le choix « Qui peut voir ? » d'une liste reprend les options de la
  feuille des moments (`TablOptionAudience`), réduites à ses deux cas.
- **J'aime d'un commentaire = un cœur** (2026-12-02, remplace la cloche
  de service du 2026-11-14) : vide au repos, plein d'accent une fois aimé,
  il saute un peu ; le retoucher le vide.

## Carte et Explorer

- **L'Explorer s'ouvre sur les abonnements ; s'ils n'ont encore aucune
  adresse mais qu'on a les siennes, sur « Mes adresses »** (2026-12-01),
  plutôt que sur une carte floutée ; aussi en sortant de la Constellation.
  Toucher « Abonnements » les montre quand même.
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
    ont moins de 5 adresses à l'écran ; en reculant, il s'en va.
  - Jamais avec un autre filtre que la cuisine : les autres portent sur
    mes proches, mes Tables, mes envies ou le détail des visites.
  - Un compte qui me laisse voir son moment (en pratique, un compte
    public) : tout, comme un abonnement (sa tête, la note de son emoji,
    sa photo ; sur la fiche, ses publications). Les autres (les comptes
    privés, le réglage par défaut) : le restaurant et un nombre (« 3
    personnes »), ni qui, ni quand, ni note. Jamais un « Seulement… », un « Sauf moi », un compte bloqué.
  - Sur la carte, un point plus petit et gris ; dans la liste, une tuile
    sur le papier nu, « Réseau étendu » sous le nom. Dans l'interface,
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
    rond, la loupe), puis une capsule avec **quatre vues** : Abonnements
    (la carte classique), Envies, Mes adresses (où je suis allé, sur la
    carte), Constellation (les mêmes, dans le ciel, plein écran). Seule la
    vue choisie dit son nom ; les autres sont des icônes. Pas cachées dans
    les filtres : on y touche souvent. La vue est retenue d'une ouverture à
    l'autre ; quitter la Constellation ramène à la vue d'où l'on venait.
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
  (« Voir N adresses »). Tri : menu « Trié par » avec descriptions.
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
    le moment en grand.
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

## Constellation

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

## Supprimer son compte

Réglages → « Supprimer mon compte » → fonction Edge `supprimer-compte` (ne
supprime que le compte du jeton) : souvenirs, lieux personnels, fichiers des
buckets, puis le compte ; le reste part en cascade depuis `profils`. Les
`retours` restent, sans auteur.

## Annuaire des restaurants

Un filtre « lieux où l'on mange » a été codé puis **mis en pause** (« pour
l'instant on garde tout ») ; rien n'a été appliqué à la base. Pour le
reprendre : `git revert dfd6712`. Exigence : des règles valables pour le
monde entier, jamais de liste d'exclusion à la main.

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
- De jour, le verre clair de la maquette ; la nuit, son verre sombre.
  Verre, tailles et mouvements sont dans `theme/barre.dart`, hors charte.
- Un point sur les Tables (d'accent, du nouveau) et sur le « + »
  (d'encre, un brouillon à terminer).
- Pas repris de la maquette : la couleur du « + » qui s'étend pour ouvrir
  la caméra.
- **Cachée dans l'Explorer quand sa liste est levée** (2026-12-01, voir
  Carte et Explorer), et dans la Constellation.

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
