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
- **Explorer** : étapes 3 (fiche « Éventail ») et 4 (« Où explorer ») de la
  maquette pas encore faites (voir plus bas).
- **Deep linking** (retour dans l'app depuis un e-mail) : pas fait.
- **Onglet Tables : « en construction »** (2026-11-14). L'écran des Tables
  (`EcranTables`) est gardé tel quel ; `_tablesEnConstruction` dans
  `ecran_principal.dart` le rallume. Les autres accès aux Tables
  (« On y va ? » sur une fiche, filtre « Une Table », audience d'un moment)
  restent ouverts.
- **À faire — « Où et quand » : chercher un restaurant sur la carte**, en
  plus de la recherche par nom et des propositions (demandé, pas encore
  fait).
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
  gauche ; à droite, le flash puis « Qui peut voir » (« Tout le monde »).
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
  **Trois brouillons au maximum** : à la limite, aucun nouveau moment n'est
  possible, donc « + » ouvre encore la feuille, avec « Nouveau moment » en
  dernier, grisé, qui dit d'en publier ou d'en supprimer un ;
  le toucher quand même ne crée rien : la ligne grossit, tremble et le
  téléphone vibre. Si les brouillons ne peuvent pas être lus, « + » ne
  crée rien non plus (un message d'erreur) : ce serait peut-être le
  quatrième. Un
  moment qui attend d'être envoyé (« Envoyer dès que possible ») n'est pas
  proposé. S'il en reste davantage sur le téléphone (d'avant la limite), les
  plus anciens sont effacés à l'ouverture de « + ».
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
    chez X ? » ni de pastille « à confirmer ») ; toucher une autre ligne la
    coche et **replie la liste** sur ce choix (« Voir les autres
    restaurants », ou retoucher le choix, la rouvre) ; « OK » ferme. La
    liste va jusqu'à 20 restaurants autour des photos et défile, le moment
    du repas restant fixe en bas. La maison s'anime (petit rebond, listes
    en fondu). **Tout se passe dans la feuille** (2026-11-14) :
    la recherche cherche au fil de la frappe sans ouvrir d'autre feuille,
    et « Pas dans Tabl ? Ajoutez-le » s'écrit sur place (nom déjà repris
    de la recherche, ville, « Placer sur la carte » pour l'épingle). À
    droite de la recherche, **une maison** : touchée, le verre se
    réchauffe et la maison prend l'accent, sans texte d'explication.
    **Un seul champ, « Chez qui, ou où ? » (2026-11-25)** : on y écrit le
    lieu, ou une suggestion l'écrit. Suggestions : une **rangée de ronds
    qui défile de côté** (Chez moi, toutes les personnes que l'on suit —
    photo et pseudo, celles qui étaient à table d'abord —, mes « chez »),
    puis des pastilles (Pique-nique, Au travail, En voyage, Une fête, mes
    autres lieux), sans titre. Toucher écrit « Chez moi », « Chez
    @martin », « Chez Mamie », « Pique-nique » ; écrire filtre les
    suggestions. Ce qui est écrit devient le lieu : « Chez @pseudo » de
    quelqu'un qu'on suit = lui ; « Chez … » = quelqu'un hors Tabl ; le
    reste = ailleurs (« Au bord du lac »). Plus de « Chez… », d'« Autre »
    ni de rubrique « Chez personne ». Vider le champ revient au
    restaurant. La feuille garde sa hauteur quel que soit le nombre
    d'abonnements : les pastilles, le moment du repas (en pied, toujours
    visible) et « OK » restent à l'écran. Le bureau est « ailleurs »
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
  Sans ; rail en ronds de verre de 42 px (« Aa », étincelle, silhouettes) ;
  émojis dans une capsule de verre ; « Plus tard » et l'audience en pilules
  de verre de 40 px ; bouton principal en pilule de 50 px, à sa largeur. La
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
  sous « Voir les N réponses ». J'aime un commentaire = la cloche en
  petit.
- **« A aimé »** : les visages de tous ceux qui ont aimé, le mien d'abord
  quand j'aime, puis les personnes que je suis, 3 au plus.
- **Plusieurs photos** : compteur « 1/3 » en haut à droite + points sous la
  photo (sur la photo, ils étaient invisibles).
- **Une publication (2026-11-24)** : la photo en haut, sans rien dessus que
  l'auteur et **le mois** (« novembre », jamais le jour), la note et le
  « ⋯ » ; **plus de compteur « 1/3 »** (les points suffisent). **Qui était
  là, discret** : leurs têtes en petit en bas à gauche de la photo (3 au
  plus, puis « +7 »), qu'on touche pour la feuille « Qui était là » ;
  chacun y ouvre son profil. **Toucher la tête de l'auteur ouvre son
  profil** ; sur sa propre publication (ou soi dans « Qui était là »),
  l'onglet Profil. **Ce qui ressort n'est plus en pastilles sous le
  texte** (« Service · Exceptionnel ») : seulement dans les étoiles, sous
  la note.
  Tout le reste dans **une bulle blanche qui mord sur le bas de la
  photo**, rangée comme la maquette « Fil Note en tête v5 » : le lieu,
  puis **les gestes avec leur nombre** — la cloche et « 12 », la bulle
  et « 6 » (rien à zéro), le signet à droite —, puis **le mot, seul**
  (ni pseudo devant, ni guillemets), puis les commentaires. Plus de
  phrase « Vous et 1 autre avez aimé » sous une publication (retours du
  2026-11-24 au soir) ; elle reste sur un moment agrandi.
- **La note en haut à droite de la photo (2026-11-24, maquette « Fil Note
  en tête v5 » ; revue le 2026-11-25)** : la note du moment = **celle de
  son émotion** (😞 1, 😕 2, 🙂 3, 😍 4, 🤩 5), jamais la moyenne de ses
  étoiles : « 4 ★ » dans une pilule de verre, **toujours de la même
  taille** (celle de la pilule de l'auteur). L'émotion étant
  obligatoire, elle est toujours là. Autour de son haut, **une bande
  ivoire fine et arrondie qui épouse le bord de la pilule** (le dessus
  et les deux arrondis, même pour un texte court), le texte d'encre
  suivant la courbe — une couronne, hors de la pilule : la combientième
  fois l'auteur mange là, **« DÉCOUVERTE »**, « 2ᵉ
  FOIS », « 10ᵉ FOIS » — compté parmi ses moments publiés que je peux
  voir (la RLS ne laisse rien deviner des autres), du plus ancien repas
  au plus récent. Pas de bande hors restaurant. Une petite flèche « ⌄ »
  dit qu'on peut toucher la note : elle déplie le détail sous elle, sur
  la photo (« Notes de Léa » : chaque catégorie puis chaque plat, ses
  étoiles et sa note, telles que données, sans moyenne) ; la toucher
  encore le replie. Aucune étoile donnée : ni flèche ni détail. Elle
  n'est jamais moyennée entre personnes ni montrée sur la fiche du
  restaurant.
- **Les commentaires sous une publication (2026-11-24)** : aucun = rien.
  Sinon **le dernier** (de ceux qui répondent au moment, pas une réponse)
  avec la tête et le pseudo de son auteur, précédé de « Voir les N
  commentaires » quand il y en a plusieurs ; le toucher ouvre la feuille
  des commentaires, qui les montre tous. L'icône Commenter est la bulle de
  la maquette (ronde, pointe en bas à gauche).

- **Les encarts (2026-11-24)** : de temps en temps, entre deux
  publications, un encart blanc comme la bulle d'une publication. **Tous
  dans `services/social/encarts_feed.dart`** : en ajouter ou en retirer un,
  c'est une ligne là. Trois genres : les suggestions de personnes (leur
  rythme ne change pas : après la 4ᵉ publication, au plus tous les 3 jours),
  **une ou deux statistiques sur les personnes suivies** (« Cette semaine,
  Léa a découvert 3 adresses », « Le Comptoir a la cote », avec leurs
  photos ; calculées seulement sur les moments déjà visibles dans le Feed,
  jamais un lieu personnel ni un souvenir), et **une astuce par jour**, à
  tour de rôle (Constellation, Envies, souvenirs, Listes, trouver des
  personnes). Le premier après la 4ᵉ publication, puis un toutes les 5 ; le
  ✕ retire un encart pour de bon sur l'appareil (une statistique revient
  la semaine ou le mois suivant). L'astuce « Vu sur TikTok ? » est écrite
  mais éteinte : l'import depuis TikTok n'existe pas encore.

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
- En dessous : photo de profil qui mord sur la couverture, dans un anneau
  sobre de la couleur de la page (pas d'anneau d'accent), prénom,
  **abonnés · abonnements** (à toucher), **restaurants · expériences**.
  **Ni ville ni bio** : une personne n'est pas reliée à une ville. Pas de
  « sur Tabl depuis », pas de bouton Partager.
- Onglets : **Souvenirs** (les photos, **comme l'album Photos** depuis le
  2026-11-24 : une seule grille 3 × 3, sans coupure ; la période de la
  rangée du haut — « Octobre 2026 », « Juin – août 2026 » — apparaît sur un
  voile flouté quand la grille atteint le haut de l'écran, et une poignée à
  droite fait remonter le temps ; toucher
  une photo ouvre le moment en grand, `ouvrirPageMoment` — gardé tel quel
  le 2026-11-17, pas de publications dépliées ici ; **un moment à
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
- **J'aime = la cloche de service** (2026-11-14, remplace les deux verres
  qui trinquent) : au tap, le dôme se soulève, un cœur d'accent jaillit, puis
  la cloche retombe et se remplit d'accent, le cœur gravé dedans. Retaper la
  vide, sans animation.

## Carte et Explorer

- La carte ne montre **que les restaurants où au moins une personne suivie
  est allée**. De loin, des bulles chiffrées (regroupement Mapbox natif,
  valable partout dans le monde) ; de près, chaque resto.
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
  - **La liste est une feuille posée sur la carte, à trois crans** : repliée
    (sa poignée seule), entrouverte (une seule adresse, en grand), ouverte
    (le tri « Trié par », cette adresse en tête puis les autres en tuiles,
    deux par rangée, note dans l'encoche). L'adresse en avant : celle
    touchée sur la carte, sinon la première de la zone dans l'ordre du tri.
    Toucher une tuile la fait monter en tête (la liste reste ouverte) ;
    glisser l'adresse en avant de côté passe à la suivante ou à la
    précédente, dans l'ordre du tri, en boucle (après la dernière, la
    première) ; toucher la carte ailleurs replie la
    liste et oublie le lieu touché.
  - **Un restaurant n'a pas de photo** : l'adresse en avant montre son nom,
    sa note, cuisine · distance, les visages des proches et une phrase, puis
    Itinéraire et le marque-page ; un tap ouvre la fiche. Pas de
    « Proposer à une Table » tant que les groupes ne sont pas faits.
  - Couleurs : les cartes de la liste sont d'un papier chaud teinté de
    l'accent (`tuileChaude`, `carteEnAvant`), plus le blanc.
- **Un lieu qui passe en avant recentre la carte dessus** (2026-11-14,
  étendu le 2026-11-17 aux tuiles et au glissé) : au milieu de la largeur,
  au milieu de ce qui reste visible au-dessus de la liste entrouverte. Toucher une bulle chiffrée zoome dessus jusqu'à ce qu'elle
  s'ouvre.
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
- **Fiche « Éventail » (faite)** : bandeau nuit (photo, nom, retour,
  marque-page en accent quand l'adresse est gardée, qui remplace « Garder »),
  puis les proches qui y sont allés en cartes en éventail (≤ 4 proches → 4
  cartes, au-delà 3 cartes + « +min(n−3, 10) » qui ouvre « Qui y est
  allé » ; une carte ouvre le profil), « On y va ? » (propose à l'une de
  ses Tables ; masqué sans Table) et Itinéraire (application de plans, via
  `url_launcher` ; coordonnées si on les a, sinon nom + adresse), puis
  Demander · Carte. Fiche sombre en dur (pas encore migrée au thème).
  Depuis l'Explorer, elle se pose sur la carte en `opaque: false`.
  Reste à faire : (4) « Où explorer » (rayon Automatique/1/3/10/25 km),
  titre « Autour de moi · 1 km ». Visages : ≤ 4 proches → 4 visages, au-delà
  3 visages + « +min(n−3, 10) ».
- Note /5 calculée côté app à partir des ressentis, pas en SQL.
- Réseau étendu, Premium, Créateurs/Pros : pas pour l'instant.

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

## Barre de navigation (2026-11-24)

La barre en verre garde ses icônes, chacune avec son nom dessous (Feed,
Tables, Explorer, Profil, Publier) : l'onglet choisi est en accent.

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
