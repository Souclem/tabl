# Règles du projet

Complète `CLAUDE.md`. Chaque règle vient d'un bug réel ou d'une décision
explicite du propriétaire du projet : elles sont obligatoires, pour un humain
comme pour un agent. Les décisions produit (ce que fait chaque écran, et
pourquoi) sont dans `docs/decisions.md`.

## Méthode

- **Une nouvelle règle générale s'applique rétroactivement** : chercher et
  corriger tout le code existant qui l'enfreint, puis l'ajouter ici.
- **Ne commiter qu'avec `flutter test` vert** (« All tests passed ») et
  `flutter analyze` propre.
- **`dart format` seulement sur les fichiers touchés**, jamais sur un dossier
  (`dart format lib`) : le dépôt n'est pas uniformément formaté.
- **Pas de code dupliqué.** Avant d'écrire un composant, regarder
  `app/lib/widgets/` ; avant un flux, chercher la pièce partagée (création
  d'un moment ou d'un souvenir → `ecrans/creation_moment.dart` ;
  commentaires → `ecrans/gestion_commentaires.dart` ; menu « ⋯ » d'une
  publication → `ecrans/actions_publications.dart`).
- **Pas de nouveau dossier ni de nouveau paquet** sans en discuter.
- **Itérer dans le code Flutter**, pas dans un prototype, sauf demande.
- **Ne pas élargir une demande en cours de route.** Les maquettes plus riches
  rangées dans `instruction/` ne sont pas la spec actuelle.

## Gestes réservés au propriétaire du projet

Jamais de sa propre initiative, sauf geste délégué (voir plus bas) ; on
prépare, puis on signale ce qu'il faut lancer :

- `supabase db push`, `supabase functions deploy`, `supabase secrets set` —
  écrire la migration ou la fonction, puis écrire « à pousser : … ».
- Jamais `supabase config push` : le `config.toml` local (site_url
  127.0.0.1) écraserait la prod.
- Build TestFlight (`flutter build ipa`) et tout changement de `version:` dans
  `pubspec.yaml` : finir le code, commiter, puis dire « ça demandera un
  nouveau build ».
- Scripts qui écrivent dans la vraie base : `scripts/constellation_demo.py`,
  `donnees_demo.py`, `donnees_demo_google.py`, `photos_demo.py`,
  `importer_annuaire.py`, `nettoyer_photos.*`, `miniatures_photos.py`,
  `moderer.py` ; et `exporter_donnees.py`, qui ne fait que lire mais
  rassemble les données personnelles de quelqu'un
  (tous passent par `supabase_cli.py`).
- Push sur `main`.
- Relever `version_app.build_minimal` : ça bloque toutes les versions
  plus anciennes. Seulement une fois le build qui l'atteint disponible
  pour tout le monde.

Pour les agents automatiques (Paperclip…), ces gestes sont bloqués par
`.claude/hooks/garde_fou_agents.py`. Le propriétaire coche ou décoche chaque
garde-fou dans l'app « Garde-fous Tabl » (source : `scripts/garde_fous_app/`,
réglages dans `~/.config/tabl/garde_fous.json`). Un agent ne touche jamais à
ces réglages et ne cherche pas à contourner un refus : il écrit dans sa tâche
ce qui reste à lancer.

**Geste délégué.** Un garde-fou décoché veut dire que le propriétaire délègue
ce geste aux agents : l'agent le fait lui-même au lieu d'écrire « à pousser ».
Inutile de lire les réglages : on essaie, et si le garde-fou refuse, on écrit
ce qui reste à lancer. `supabase db push` est délégué tant que l'app n'est pas
ouverte au public : seulement des migrations approuvées en relecture et
testées sur PGlite, d'abord `--dry-run`, et on vérifie que la liste ne
contient que les migrations attendues. Le lien vers le projet Supabase est
copié dans chaque copie d'agent. Restent interdits même délégués, et le
garde-fou les refuse toujours : `supabase config push`, `supabase db reset`
sur la vraie base (`--linked`, `--db-url`), la suppression d'un projet ou d'une
branche Supabase. Toute autre suppression de données de la vraie base reste
interdite aussi.

## Base de données (Supabase)

- **Pas de logique métier en trigger ni en PL/pgSQL** (voir `CLAUDE.md`).
  Les fonctions SQL `security definer` qui servent la RLS ou une lecture
  sont permises. Elles ne s'exécutent jamais sans compte :
  `revoke execute … from public, anon`, puis `grant … to authenticated`
  (`scripts/tester_hygiene_pglite.mjs` échoue sinon, comme si une table
  rendait `truncate` à anon ou authenticated).
- **Une nouvelle table n'est pas exposée d'office** : `grant` explicite aux
  rôles. Si une fonction Edge la lit ou l'écrit : `grant … to service_role`
  dans la même migration (oubli réel : les notifications étaient muettes).
- **Grants par colonne** sur certaines tables (`abonnements`,
  `demandes_avis`, `membres_table`, `souvenirs`, `profils`, `tables`,
  `listes`…) : une nouvelle colonne que l'app modifie demande son
  `grant update (colonne)`, sinon « permission denied ». Jamais `id` ni
  `cree_le` : les limites d'écriture comptent par `cree_le`
  (`scripts/tester_hygiene_pglite.mjs` échoue sinon).
- **Ce qu'on tape dans une recherche passe par `echapperJokers`**
  (`services/recherche_texte.dart`) avant un `ilike` : `%` et `_` y sont
  des jokers (chercher « % » ramenait tous les comptes).
- **Une fonction Edge ne rend jamais le message d'une erreur interne** :
  il va dans ses journaux (`console.error`), l'app reçoit son genre.
- **Une policy ne relit jamais sa propre table**, même dans un `exists` :
  Postgres refuse alors toutes les requêtes de la table (42P17). Passer par
  une fonction `security definer` (`est_membre_table`,
  `est_commentaire_racine`). Arrivé deux fois.
- **Recréer une fonction SQL : partir de sa dernière version** et garder son
  mode de sécurité. `lieux_carte` doit rester `security definer` (sinon
  timeout, Explorer bloqué).
- **FK `on delete set null` ⇒ colonne nullable**, sinon la suppression de
  compte échoue.
- **Table de liaison : sa propre clé `id`** (+ contrainte unique). Avec une
  clé primaire faite de deux FK, PostgREST voit un plusieurs-à-plusieurs et
  les jointures `profils(…)` deviennent ambiguës (casse les apps installées).
  Côté app, toujours nommer la FK : `profils!commentaires_auteur_id_fkey`.
- **Stockage** : une policy de lecture qui suit un chemin stocké en base exige
  `(storage.foldername(name))[1]` = l'auteur de la ligne (exception `demo/`).
- **Une colonne par laquelle une policy cherche a son index** : la policy
  des photos cherche le moment par `souvenirs.photo_url`, sans index, et
  chaque photo signée relisait tous les moments de l'app (79 fois la
  table entière à chaque ouverture, 2026-12-17). Ce que l'app demande
  vraiment se voit dans `pg_stat_statements` et `pg_stat_user_tables`
  (`seq_tup_read`) avant et après une ouverture, pas seulement dans la
  liste de ses requêtes : signer des photos n'y figure pas.
- **La visibilité d'un moment a une source unique** : la règle est écrite
  dans `souvenirs_visibles(ids)`, qui répond pour beaucoup de moments d'un
  coup ; `peut_voir_souvenir(id)` la demande pour un seul (RLS, Fil,
  photos). Une fonction qui lit beaucoup de moments (la carte) passe ses
  candidats à `souvenirs_visibles` une seule fois, jamais
  `peut_voir_souvenir` ligne par ligne (4 à 8 s au lieu de 60 ms sur la
  vraie base, 2026-12-17), et filtre `r.source` d'abord. Elle n'a exprès
  ni `security definer` ni `search_path` (Postgres la fond ainsi dans la
  requête) et ne s'exécute que depuis nos fonctions. Vérifié par
  `scripts/tester_visibilite_pglite.mjs`. Une personne identifiée (`souvenirs_amis_tagues`) voit toujours
  un moment publié, quelle que soit l'audience, sauf blocage : le tag est
  lu à chaque fois, jamais recopié dans `souvenirs_audience` (sinon le
  retirer ne la retirerait pas). Un écran ne dit jamais « ne verra pas »
  à propos d'une personne identifiée. Une fonction qui lit beaucoup de moments (`fil_du_reseau`,
  `lieux_carte`) choisit d'abord ses candidats dans un CTE `materialized`
  (mon réseau, ce qui m'est adressé), puis leur applique la règle, à eux
  seuls : le planificateur la croit bon marché et l'appelait sur toute la
  table (3,6 s au lieu de 30 ms). Mesurer avec `explain analyze`
  avant de pousser. Deux exceptions, voulues par le propriétaire
  (2026-12-01) : `lieux_reseau_etendu` et `classement_restaurant` comptent,
  sans rien en montrer, les moments « Tout le monde » des comptes privés ;
  tout ce qu'elles montrent (tête, note, photo, une ligne du classement)
  ne concerne que moi, mes abonnements, ou passe par `peut_voir_souvenir`.
  De même `decouverte_restaurant` (« Découvert par », 2026-12-02) : le
  premier moment peut être celui d'un compte privé, montré sans nom ni
  photo, avec l'année seule (le mois seulement quand je peux voir le
  moment) ; jamais un « Seulement… » qui ne m'est pas adressé.
  `restaurants_de_mes_abonnements` (les badges) ne compte, elle, que ce
  que `peut_voir_souvenir` me laisse voir.
- **Une fonction SQL se mesure par son appel**, jamais par son contenu
  recopié avec des valeurs : Postgres la prépare sans connaître ses
  paramètres, et choisit un autre plan (la carte : 60 ms recopiée, 2,5 s
  appelée, 2026-12-17). `scripts/mesurer_requetes.py` mesure toutes les
  requêtes de l'app sur la vraie base, en lecture seule. Trois causes,
  trois remèdes : des filtres facultatifs (`p_x is null or …`) s'écrivent
  d'un seul bloc, `case when … then true else false end` (un par un,
  Postgres croit qu'il ne restera qu'une ligne, et recalcule tout pour
  chacune) ; des moments cherchés de plusieurs façons (mes abonnements,
  ce qui m'est adressé, où l'on m'a identifié) se réunissent par `union`,
  chacun par son index, jamais par des `or`, qui relisent les moments de
  toute l'app ; `peut_voir_souvenir` sur beaucoup de lignes devient
  `souvenirs_visibles`, une fois. Une requête saine ne ralentit pas quand
  l'app grandit et que mon réseau ne change pas :
  `scripts/mesurer_croissance_pglite.mjs` (la même personne dans une app
  vingt fois plus grande).
- **Seul un lieu ouvert au public a une position.** Chez moi, chez
  quelqu'un, ailleurs = lieu personnel (`restaurants.prive` + `genre`,
  contrainte `lieu_personnel_sans_adresse`). Jamais la position du
  téléphone enregistrée sur un lieu (elle ne sert qu'à trier) ; un
  restaurant saisi à la main n'a de position que par l'épingle placée par
  l'utilisateur (fuite réelle : un « chez moi » sur la carte). Lire l'hôte
  par `profils!restaurants_hote_id_fkey` (deux liens vers `profils`).
- **Deux mondes séparés, un seul interrupteur** (Foursquare, Google ;
  décisions du propriétaire, 2026-12-08) : l'interrupteur est en base,
  pour toute l'app (`annuaire_actif`, lu par `source_active()`), et
  chaque restaurant appartient au monde où il a été créé
  (`restaurants.source`, jamais vide, posée par la base), ceux écrits à
  la main et les lieux personnels compris. Rien n'est commun, sauf les
  comptes et les abonnements. Une nouvelle table qui pointe vers un
  restaurant reçoit la policy restrictive « un seul annuaire a la fois »
  (`for all`, `using` et `with check`
  `restaurant_de_l_annuaire(restaurant_id)` : ni lire ni écrire vers
  l'autre monde) ; une fonction
  `security definer` qui lit plusieurs restaurants ou moments filtre
  `r.source = (select public.source_active())` (ou passe par
  `peut_voir_souvenir`, qui le fait, sans raccourci « mes moments »).
  L'app ne choisit pas son monde : elle suit la base
  (`AnnuaireSelonLaBase`). Exemple : `scripts/tester_sources_separees_pglite.mjs` ;
  guide : `docs/annuaire_restaurants.md`.
- **Un moment peut n'avoir aucun restaurant** (2026-12-22, « Publier
  quand même ») : il n'est d'aucun monde et ne va sur aucune carte ni
  fiche. Une fonction qui montre des moments les relie par `left join`
  et `(s.restaurant_id is null or r.source = …)` ; celles des
  restaurants gardent leur jointure interne. Côté app, le
  `restaurant_id` d'un moment se lit `String?`. Exemple :
  `scripts/tester_moment_sans_restaurant_pglite.mjs`.
- **Un restaurant est à tout le monde** : ce qui vient d'une personne
  (le lien de la publication d'où vient une envie…) vit sur sa ligne à
  elle (`restaurants_sauvegardes`), jamais sur `restaurants` (décision du
  propriétaire, 2026-12-07).
- **Vers l'extérieur** (Google Sheet, notifications…) : fonction Edge
  TypeScript appelée par l'app, jamais un webhook ni un trigger.
- **Pas d'écriture sans fin** : une table où l'app écrit au nom d'un
  utilisateur et qui coûte (stockage, notifications envoyées à d'autres)
  a sa limite, une policy restrictive « pas d'écriture sans fin » qui
  appelle `ecriture_permise('<table>')` (un cas de plus dans la fonction,
  partir de sa dernière version), et un index (auteur, `cree_le`). Les
  fichiers déposés sont comptés par le stockage (`'fichiers'`). Un bucket
  public limite sa taille et ses types.
- **Tout texte écrit par l'app a sa longueur maximale, dans l'app et en
  base**, liste ou JSON compris. En base : `check (char_length(col) <= N)`,
  nommée `<table>_<colonne>_longueur` ; `scripts/tester_longueurs_pglite.mjs`
  échoue si une colonne de texte que l'app peut écrire n'en a pas. Dans
  l'app : `longueurMax` est obligatoire sur `TablChampTexte` et
  `TablRechercheCreation` (`null` seulement pour une recherche, l'e-mail
  ou le mot de passe), limites dans `services/` ; un `TextField` nu a
  `maxLength`/`inputFormatters` ou un commentaire « Longueur : » qui dit
  où elle est vérifiée (`test/architecture/longueurs_saisie_test.dart`).
  Il n'y a pas d'autre serveur : l'API de Supabase écrit droit dans la
  base, et les fonctions Edge n'écrivent aucun texte saisi. La base garde
  de la marge sur l'app : une version installée n'est jamais refusée.
- **Bloquer ferme tout, dans les deux sens** : `peut_voir_souvenir` tient
  compte de `bloque_avec(auteur)`, et toute nouvelle façon d'atteindre
  quelqu'un (suivre, taguer, inviter…) ou de voir ce qu'il écrit hors d'un
  moment reçoit la policy restrictive « rien entre comptes bloques »
  (`bloque_avec`). Exemple : `scripts/tester_blocages_pglite.mjs`.
- **Tester toute policy sur PGlite avant de la donner à pousser.**
  `flutter test` ne voit jamais la RLS ni les grants (services simulés), et
  il n'y a pas de Docker local. Rejouer toutes les migrations sur PGlite
  (`@electric-sql/pglite`) avec de faux éléments Supabase : rôles
  `authenticated`/`service_role`, `auth.uid()` lisant
  `request.jwt.claim.sub`, `storage.objects` + `storage.foldername`,
  `unaccent` remplacé. Puis tester les accès permis et refusés. Le faux
  Supabase est dans `scripts/faux_supabase_pglite.mjs` (`bancSupabase()`),
  à reprendre plutôt que recopier (exemple : `tester_limites_pglite.mjs`).

## iOS et Android

- **Une API à « raison requise » dans le code natif se déclare** dans le
  `PrivacyInfo.xcprivacy` de sa cible (`ios/Runner/`, `ios/Partage/`) :
  `UserDefaults` du groupe d'apps (raison `1C8F.1`), horodatage de
  fichiers, espace disque… Sans elle, App Store Connect refuse le build.
  Une donnée nouvelle envoyée à la base (e-mail, photos, textes) se
  déclare aussi dans `NSPrivacyCollectedDataTypes`.
- **Rien ne part dans la sauvegarde d'Android** (`allowBackup="false"`,
  `res/xml/regles_sauvegarde.xml`) : la session de connexion ne doit pas
  suivre une sauvegarde vers un autre téléphone.
- **Pas de permission qui ne sert pas** : un paquet qui en ajoute une
  (le micro de l'appareil photo, alors que Tabl ne filme pas) la voit
  retirée dans le manifeste (`tools:node="remove"`), et la demande
  d'iOS reste au vouvoiement (« vos photos »).
- **Android compile avec Kotlin intégré à AGP 9**
  (`android.builtInKotlin=true`, `android/gradle.properties`) : la carte
  Mapbox l'exige. Un paquet qui applique encore lui-même `kotlin-android`
  casse alors la compilation (« no longer required … since AGP 9.0 ») :
  le mettre à jour (`sign_in_with_apple` 8.2, 2026-12-10). Vérifier par
  `flutter build apk --debug` après chaque nouveau paquet.
- **La langue de l'app, même dans ce que Flutter et iOS écrivent
  eux-mêmes** : `locale` (posée par `SelonLaLangue`), `supportedLocales`
  et `localizationsDelegates` du `MaterialApp` (Copier, Coller, les
  sélecteurs, VoiceOver) ; `CFBundleLocalizations` et un
  `InfoPlist.strings` par langue pour les demandes d'autorisation d'iOS.
- **Une autorisation refusée a toujours son chemin vers les réglages** :
  iOS ne la redemande jamais lui-même. Le message qui le dit propose
  « Ouvrir les Réglages » (`ouvrirReglagesTelephone`, `app-settings:` sur
  iPhone, canal `tabl/reglages` sur Android).
- **La version Android publiée est signée par la clé du propriétaire** :
  `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`,
  `keyPassword`) et son `.jks`, jamais commités (`.gitignore`) ;
  `app/build.gradle.kts` les lit, sinon il signe avec la clé de
  développement (bonne pour essayer, refusée par Google Play). Créer la
  clé (geste du propriétaire) : `keytool -genkey -v -keystore
  ~/tabl-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias
  upload`. Pour Google Play : `flutter build appbundle` (un `.aab`, plus
  léger à télécharger que l'APK de toutes les architectures). Ne pas
  passer `--no-pub` à un build release : la liste des plugins resterait
  celle du debug (`integration_test` introuvable).
- **Sur un iPad, le contenu garde la largeur où il se lit** : l'app
  s'installe sur iPad (`TARGETED_DEVICE_FAMILY = "1,2"`, toutes les
  orientations). Chaque écran passe le `body` de son `Scaffold` par
  `TablColonne` (640 points au plus, centrés ; rien ne change sur un
  téléphone) ; la carte de l'Explorer reste d'un bord à l'autre, sa
  liste et sa barre dans la colonne ; seuls la caméra, les photos en
  plein écran et le cadre des onglets s'en passent
  (`test/architecture/colonne_ipad_test.dart`). Une position calculée
  sur la largeur de l'écran prend celle de la colonne
  (`math.min(…, TablTokens.largeurColonne)`). Pour voir :
  `integration_test/ipad_visuel_test.dart` sur le simulateur « Tabl
  iPad ».
- **Une erreur ne laisse jamais le gris de Flutter** dans l'app publiée
  (`TablErreurAffichage`, posé par `main.dart`) ; une erreur non
  rattrapée est écrite dans la console.

## Photos

- **Tout envoi passe par `sansMetadonnees`**
  (`services/stockage/sans_metadonnees.dart`). Lire date et GPS
  (`lireMetadonnees`) avant, sur le téléphone ; jamais le contenu de l'image.
- **Une photo de moment, de recette, d'instant ou de couverture part
  allégée** (`allegerPhoto`, `services/stockage/photos_legeres.dart`, qui
  passe par `sansMetadonnees`) : 1 440 px au plus sur son petit côté, et
  sa miniature de 600 px déposée à côté (`cheminVignette` : son nom suivi
  de « -vignette.jpg », qui se voit comme elle, `photo_d_origine`). Là où
  la photo est petite (l'album, les listes, les vignettes, les
  notifications, les mosaïques des Tables), on charge la miniature :
  `photoPetite`, `lienPetit`, `liensSignesPetits` ; la photo seulement
  si elle n'en a pas (avant le 2026-12-17 ; leurs miniatures :
  `scripts/miniatures_photos.py`, geste du propriétaire). Une photo
  supprimée emporte sa miniature (`avecVignettes`).
- **Buckets privés (`souvenirs`, `instants`) : toujours `liensSignes(…)`**
  (`services/stockage/liens_signes.dart`), jamais `createSignedUrl` à la main
  (liens expirés = photos vides partout). Les liens restent sur le
  téléphone, par compte, effacés à la déconnexion : une photo se signe
  tous les quatre jours, pas à chaque ouverture (la demande la plus chère
  du lancement).
- **La couverture d'une liste prise dans le téléphone** va dans le bucket
  privé `couvertures`, sous `<auteur>/<liste>/…`, et `listes.couverture`
  la nomme `couvertures/<chemin>` (`prefixeCouverture`) ; la voit qui voit
  la liste. Une photo envoyée puis pas gardée repart du stockage
  (`retirerCouvertures`).
- **Toute photo venue du réseau passe par `TablImageReseau`**
  (`widgets/image_reseau.dart`), jamais `Image.network` ni `NetworkImage` :
  décodée à la taille où elle s'affiche (l'album en pleine résolution
  vidait la mémoire des images, des photos restaient vides), et les photos
  des buckets privés gardées sur le téléphone (un lancement ne les
  retélécharge pas) ; les photos de profil aussi, mais montrées de
  là seulement sans réseau (elles changent sous la même adresse).
  Vérifié par `test/architecture/`.
- Une image vide sans erreur visible : les `errorBuilder` avalent l'erreur →
  `debugPrint` temporaire pour la voir.

## Textes et interface

- **Style (branche `charte-verre`)** : toute l'app suit
  `docs/charte_verre.md` (Papier · Braise). Aucune couleur écrite à la
  main : tout vient de `theme/tokens.dart` (`TablCouleurs.of(context)`,
  `TablSurPhoto`), et la charte se change en deux lignes (`TablCharte`).
  Un texte prend un style de `TablCouleurs` (`c.corps`, `c.nom`,
  `c.saisie`…) ; une taille à la main seulement pour un émoji, le parcours
  de création (sa propre échelle, `policeCreation`), le ciel de la
  Constellation, la couverture du profil (hors charte, tout dans
  `theme/couverture.dart`), la fiche d'un restaurant (son menu, son
  classement et son formulaire, tout dans `theme/menu_fiche.dart`), les encarts du Fil (style de leur
  maquette, tout dans `theme/encarts_fil.dart`), un restaurant sur
  la carte (le sien, tout dans `theme/apercu_carte.dart`), la carte des
  tables (ses fonds, ses étiquettes et ses bulles, tout dans
  `theme/carte_tables.dart`), l'étiquette
  d'une publication (la sienne, tout dans `theme/etiquette.dart`) ou la barre de
  navigation (la sienne, tout dans `theme/barre.dart`), et les images des listes
  (leurs couleurs et leurs tailles, dans `theme/listes.dart`). Marges et espaces : `TablTokens`. Sur une photo, toujours la nuit
  (`TablNuit`). Instrument Sans ; Playfair seulement pour le logo « Tabl. » de
  l'accueil et le mot d'un moment entre « » (dans une publication du Fil,
  le mot et « Tabl. » sont en Instrument Sans, comme la maquette).

- **Messages et confirmations : `widgets/messages.dart`, seulement.**
  Un message furtif : `afficherMessage` (une action possible :
  « Annuler ») ou `afficherErreur` (sans texte : l'erreur générique) —
  une capsule en haut de l'écran, au-dessus de tout, feuille ouverte
  comprise. Une question avant un geste : `demanderConfirmation` ; une
  boîte avec des champs : `TablDialogue` dans `ouvrirDialogue`. Jamais
  `SnackBar`, `ScaffoldMessenger`, `AlertDialog` ni `showDialog` ailleurs
  (chaque écran avait le sien, dans le style de Material) :
  `test/architecture/messages_test.dart`.
- **Aucun texte affiché n'est écrit dans le code** : il vient de
  `lib/l10n/textes_<langue>.arb`, dans toutes les langues, par `tr.…`
  (décision du propriétaire, 2026-12-10 ; guide : `docs/traduction.md`).
  Un pluriel s'écrit `{n, plural, …}`, jamais `'s'` dans le code ; une
  valeur gardée en base n'est jamais traduite, seulement son affichage.
  Les guillemets, les ordinaux, les milliers, un libellé mis en
  minuscules changent aussi avec la langue : `tr.entreGuillemets`,
  `ordinal`, `nombreLisible`, `aLaSuite` (« Abendessen » garde sa
  capitale).
  Un texte se traduit en sachant où il s'affiche (titre, bouton, état,
  voix), jamais depuis sa seule ligne : « Publication d'un souvenir »,
  un titre, était devenu « Publicando un recuerdo ».
  Vérifié par `test/architecture/textes_traduits_test.dart`.
- **Ce qui s'enregistre pour tout le monde ne dépend pas de la langue du
  téléphone** : Google est toujours interrogé en français (la ville d'un
  restaurant va sur `restaurants`), et un écran qui montre une ville passe
  par `nomVilleLisible` (sinon un téléphone néerlandais enregistrait
  « Parijs » pour tous). Même en français, Google garde le nom officiel
  d'une ville flamande (« Brugge ») : la ville passe par
  `nomFrancaisVille` avant d'être gardée, comme pour l'annuaire
  (2026-12-12). Un message que l'app écrit pour d'autres (la
  discussion d'une sortie, un signalement pour l'équipe) se garde en
  français (`trReference`) et se redit dans la langue de chacun
  (`messageDeSortieLisible`).
- **Vouvoiement** partout en français, sauf l'onglet Bilan du profil
  (« tu ») ; dans les autres langues, le ton d'Instagram (« je », « du »,
  « tú », « tu »).
- **Vocabulaire Instagram** : abonnés, abonnements, « Tout le monde ». Jamais
  « cercle », « amis », « connexion » dans l'interface (seuls les textes
  d'accueil, d'inscription et de connexion peuvent dire « entre amis »,
  et la vue « Amis » de l'Explorer, nom choisi par le propriétaire le
  2026-12-07).
- **Le modèle social est un suivi asymétrique**, jamais une amitié mutuelle.
- **Légende d'un moment** : dans une publication, sans guillemets
  (`texteLegende()`), le pseudo de l'auteur en gras devant, comme un
  premier commentaire (l'étiquette, 2026-12-07) ;
  ailleurs entre « » via `legendeAffichee()`. Les widgets reçoivent le
  texte déjà formaté.
- **Date d'un repas passé** via `dateLisibleSouvenir(jourConnu:)` (« mars
  2023 » quand le jour est inconnu) ; sous l'auteur d'une publication, le
  mois seulement (`moisLisibleSouvenir()`).
- **Les personnes s'affichent avec leur photo**, pas seulement leur pseudo.
- **Le texte peut grandir** (réglage « Taille du texte » du téléphone) :
  pas de hauteur fixe autour d'un texte (`constraints: BoxConstraints(
  minHeight: …)` plutôt que `height:`), et une rangée de textes côte à
  côte a son `Flexible` ou devient un `Wrap`. Pour mesurer : poser
  un moment, dans `test/flutter_test_config.dart`,
  `platformDispatcher.textScaleFactorTestValue = 1.35` (le plus grand
  texte ordinaire d'iOS), puis compter les « overflowed » de
  `flutter test test/ecrans test/widgets` (82 le 2026-12-10, 0 après
  correction ; 16 le 2026-12-18, 0 après correction). Depuis le
  2026-12-18 : `bash scripts/verifier_grand_texte.sh`
  (`--dart-define=TAILLE_TEXTE=1.35`), aussi à chaque push sur GitHub.
- **Actions d'un moment : icônes sans libellé.** Mais jamais sans nom
  pour VoiceOver et TalkBack : un bouton fait d'une icône seule a son
  `tooltip` (« Retour », « Envoyer »…) ou un `Semantics(label: …)`
  (`test/architecture/boutons_icone_nommes_test.dart` pour les
  `IconButton`).
- **Une tête ou un pseudo touchés ouvrent toujours le profil** de la
  personne, jamais ce qui l'entoure (la publication, le restaurant, la
  liste ; décision du propriétaire, 2026-12-17) : `TablVersProfil`
  (`widgets/avatar.dart`) autour de la tête ou du nom, et
  `ouvrirProfilDePersonne` (`ecrans/ouvrir_profil.dart`) ou
  `ouvrirProfilDe` (`ActionsPublications`) pour l'ouvrir. La mienne
  ouvre mon onglet Profil (`MonProfil`, posé avec les services). Un
  pseudo dans une phrase a son `TapGestureRecognizer`. Exceptions, dites
  par « // Profil : … » au-dessus : un choix de personnes dans un
  formulaire, l'en-tête du profil où l'on est déjà, une ligne entière qui
  ouvre déjà le profil. Vérifié par
  `test/architecture/tetes_vers_profil_test.dart`.
- **Jamais une roue de chargement** : ce qui arrive a ses formes grises
  à sa place (`TablReflet`) ; sinon la petite lune qui passe par ses
  phases (`TablChargementLune`, `widgets/chargement.dart`, qui n'apparaît
  qu'après 150 ms) ; tirer pour rafraîchir, `TablRafraichir`. Vérifié par
  `test/architecture/chargements_test.dart`.
- **Jamais d'écran vide ni de geste sans réponse** (le point du
  2026-12-17) : un écran déjà vu s'affiche tout de suite dans sa
  dernière version, puis se relit (`dejaVu`, `profilDejaVu`) ; une
  relecture ratée garde ce qui est à l'écran et le dit. Un geste répond
  aussitôt (l'écran change, le message s'affiche), la base suit, et tout
  revient avec l'erreur si elle échoue ; un second toucher pendant
  l'attente ne relance rien. Ce qui arrive tard au milieu d'une page
  prend sa place peu à peu (`TablApparition(deplie: true)`) ; une photo
  arrive en fondu. Une erreur propose « Réessayer ».
- **Les animations reprennent un mouvement, jamais un autre style** :
  d'un exemple montré (une vidéo, une autre app), on garde le geste
  (glisser, se remplir, s'éclipser, se répandre) et on l'habille de la
  charte, à plat ; pas de verre en relief, de reflets ni de dégradés
  (décision du propriétaire, 2026-12-17).
- **Toute UI de visibilité passe par la feuille « Qui peut voir ? ».**
- **Mapbox** : une couleur dans une expression = chaîne `rgba(…)`, jamais un
  entier ARGB. `clair` est obligatoire sur `TablCarteMapbox` : l'écran
  dit toujours son style (l'Explorer suit l'apparence, `!c.estSombre` ;
  la carte où l'on choisit un restaurant est toujours blanche). Une carte
  de nuit par défaut dans l'app de jour rendait les restaurants
  invisibles, points sombres sur sombre. Une pastille étirée autour d'un
  texte (`iconTextFit`) n'a jamais d'`iconOffset` : il la décale par
  rapport au texte (les noms et les notes collés au bas de leur
  pastille) ; on place le texte (`textOffset`), elle suit. Une carte
  dans une feuille qui monte n'est créée qu'une fois la feuille posée
  (`CarteChoixRestaurant`) : créée pendant, elle figeait l'écran et la
  feuille sautait en haut sans glisser.
- **Premiers pas** : une bulle, son ordre, ses conditions et son texte
  vivent dans `services/onboarding/premiers_pas.dart`, jamais dans un
  écran. Un élément montré est enveloppé de `TablCible`, avec le nom de
  cible de l'étape ; le déplacer ou le retirer demande de revoir l'étape
  (sans sa cible, une bulle passe sans rien dire). Vérifié par
  `test/architecture/cibles_premiers_pas_test.dart`.
- **Explorer** : ne jamais envelopper l'écran de façon conditionnelle (ça
  recrée la carte Mapbox) ; une page posée par-dessus la carte est
  `opaque: false`. Ce qu'il montre et comment il réagit (lieux, zone,
  adresse en avant, cran de la liste, fermeture différée, envie optimiste)
  vit dans `services/carte/explorateur.dart` et se teste là, sans carte ;
  `ecran_carte.dart` affiche et amène la caméra où le module le dit.

## Services de l'app

- **L'app se branche sur Supabase à un seul endroit** : `main.dart`
  construit `ServicesSupabase` (`services/services_tabl.dart`, chaque
  service créé à sa première demande) et le pose au-dessus de tous les
  écrans avec `FournisseurServices` (`navigation/`). Un écran reçoit un
  service en paramètre ou le lit dans `FournisseurServices.of(context)` ;
  jamais `…Supabase(TablBackend.client)` dans `ecrans/` (la cloche du Feed
  en était devenue intestable). Un écran ne prend pas un service
  seulement pour le passer à l'écran suivant.
- **`…_supabase.dart` lit et écrit, il ne rédige pas** : un libellé, une
  date lisible, « où en est une Table » vivent dans un fichier
  `presentation_….dart` du même dossier, testé sans base.
- **Chaque aller-retour vers Supabase coûte ~250 ms**, quelle que soit la
  requête (mesuré le 2026-11-24 ; la base, elle, est rapide). On les
  envoie ensemble (`(…).wait`), jamais l'un après l'autre sans raison, et
  on ne relit pas ce qu'on a déjà (la liste de mes suivis est gardée pour
  la session, `mesSuivis`).
- **Une liste de moments se charge par `chargerMoments`** (mixin
  `ActionsPublications`) : jamais `souvenirs = null` pour recharger (ça
  remettait une roue et le Feed en haut à chaque retour d'un profil). La
  dernière liste connue (`SouvenirService.dejaVu`, `MemoireMoments`)
  s'affiche pendant la relecture ; le Feed et son propre profil restent
  sur le disque 3 jours au plus (les liens signés), par compte. À la
  déconnexion, tout part : les listes (service des souvenirs) et les
  photos (`ImageEnCache.toutEffacer`).
- **Aucune requête n'attend sans fin** : le client HTTP de Supabase
  (`ClientAvecDelai`, posé par `TablBackend.demarrer`) coupe une lecture
  après 30 s, une fonction Edge après 90 s, un fichier qui part après
  5 min, avec une `ClientException` (une erreur réseau pour
  `estErreurReseau`).
- **Sans réseau, l'app montre ce qu'elle a vu dernièrement**, comme
  Instagram (2026-12-14) : chaque lecture de la base qui aboutit est
  gardée sur le téléphone 7 jours (`MemoireReseau`, dans
  `ClientAvecDelai`), par compte, effacée à la déconnexion ; elle ne
  sert que si le réseau manque, et l'app le dit (« Aucune connexion
  internet », `EtatReseau`). Seules les lectures sont gardées : une table
  lue, des liens signés, une fonction de `fonctionsDeLecture`, déclarée
  `stable` dans sa migration ; une fonction qui écrit va dans
  `fonctionsQuiEcrivent` (`test/architecture/fonctions_hors_ligne_test.dart`
  refuse une fonction non classée). **Le réseau qui manque ne ferme
  jamais la session** (il déconnectait tout le monde hors ligne) : le
  compte est retenu (`MemoireCompte`) et l'app s'ouvre dessus sans
  attendre ; seul un profil introuvable la ferme. Un jeton échu part
  quand même sans réseau (`ClientDonnees`) : sinon le client de Supabase
  abandonnait chaque requête avant de l'envoyer, après dix secondes
  d'essais. Pour essayer : `flutter run --dart-define=TABL_SANS_RESEAU=true`
  (en debug seulement).
- **Aucun lien n'ouvre de session** : `Supabase.initialize` a
  `detectSessionInUri: false` (`services/tabl_backend.dart`). Sinon un lien
  `tabl://…` portant des jetons connectait l'app au compte de celui qui
  l'avait fabriqué, et ce qu'on publiait arrivait chez lui (audit du
  2026-12-18). Une connexion par lien, un jour, se vérifie dans l'app,
  jamais par ce réglage.
- **Une session qui prend fin ailleurs ramène à l'accueil** (révoquée,
  expirée, compte supprimé sur un autre téléphone) : `AuthService
  .sessionPerdue`, écouté par `EcranPrincipal`, au lieu d'écrans dont
  chaque requête échoue.
- **Au lancement, seulement ce qu'on voit** : un onglet ne se construit
  qu'ouvert (ou approché). Le profil se chargeait d'avance, en même temps
  que le Fil : la moitié des 46 demandes de chaque ouverture, chacune avec
  sa connexion, sur un petit serveur qui les met en file (2026-12-17).
  Seuls les premiers pas le demandent d'avance
  (`PremiersPas.attendLeProfil`). La liste montrée en attendant la fraîche
  ne demande rien pour elle-même (les Instants du Fil).
- **Ce qui se vérifie en boucle reste léger** : la cloche demande
  `nombreDeNouveautes()`, un nombre compté par la base
  (`nombre_de_nouveautes`), jamais la liste ; et plus rien une fois à
  « 9+ ».
- **On ne relit pas ce qui n'a pas pu changer** : la carte, au retour
  d'une fiche, n'est relue que si ce téléphone a écrit quelque chose
  entre-temps (`EtatReseau.ecritures`) ou si elle date de plus de deux
  minutes ; les chiffres des badges (tous les restaurants de mes
  abonnements) servent dix minutes à toutes les fiches.
- **Google ne s'appelle que si c'est nécessaire** : chaque appel se paie
  (décision du propriétaire, 2026-12-09). Tout appel passe par `ApiLieux`
  derrière `ApiLieuxEnMemoire` (`services_tabl.dart`) : ce qui vient d'être
  demandé (même texte, mêmes alentours, même zone) est servi de mémoire,
  30 minutes, jamais sur le disque (les conditions de Google ne
  permettent de garder que l'identifiant d'un lieu, et sa position 30
  jours). Pas de Google sous trois lettres tapées. Le repérage d'une
  publication cherche ses noms par vagues (le plus probable seul
  d'abord) et ce qui est à l'adresse seulement s'il n'a rien donné. Une
  nouvelle façon de chercher se mesure sur le banc
  (`ANNUAIRE=google` : « Recherches dans l'annuaire »).

## Tests

- `app/test/architecture/mur_ui_metier_test.dart` vérifie que `widgets/`
  n'importe jamais `services/` ;
  `services_branches_une_fois_test.dart` qu'aucun écran ne construit un
  service ni ne touche `TablBackend`.
- **Un faux service hérite de la base simulée partagée**
  (`app/test/services/services_simules.dart` : `SouvenirServiceSimule`,
  `AbonnementServiceSimule`…, vides) et ne redéfinit que ce qui compte pour
  le test ; jamais une copie de l'interface entière (il y en avait vingt).
  Pour un écran qui lit les services de l'app : `FournisseurServices` +
  `ServicesSimules`.
- Les services sont simulés dans les tests : RLS, grants et fonctions SQL se
  vérifient sur PGlite (voir plus haut).
