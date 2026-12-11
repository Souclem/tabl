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
  `donnees_demo.py`, `photos_demo.py`, `importer_annuaire.py`,
  `nettoyer_photos.*` (tous passent par `supabase_cli.py`).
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
- **`peut_voir_souvenir()` est la source unique** de la visibilité d'un
  moment. Une personne identifiée (`souvenirs_amis_tagues`) voit toujours
  un moment publié, quelle que soit l'audience, sauf blocage : le tag est
  lu à chaque fois, jamais recopié dans `souvenirs_audience` (sinon le
  retirer ne la retirerait pas). Un écran ne dit jamais « ne verra pas »
  à propos d'une personne identifiée. Une fonction qui lit beaucoup de moments (`fil_du_reseau`,
  `lieux_carte`) choisit d'abord ses candidats dans un CTE `materialized`
  (mon réseau, ce qui m'est adressé), puis appelle `peut_voir_souvenir`
  sur eux seuls : le planificateur la croit bon marché et l'appelait sur
  toute la table (3,6 s au lieu de 30 ms). Mesurer avec `explain analyze`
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
- **Une erreur ne laisse jamais le gris de Flutter** dans l'app publiée
  (`TablErreurAffichage`, posé par `main.dart`) ; une erreur non
  rattrapée est écrite dans la console.

## Photos

- **Tout envoi passe par `sansMetadonnees`**
  (`services/stockage/sans_metadonnees.dart`). Lire date et GPS
  (`lireMetadonnees`) avant, sur le téléphone ; jamais le contenu de l'image.
- **Buckets privés (`souvenirs`, `instants`) : toujours `liensSignes(…)`**
  (`services/stockage/liens_signes.dart`), jamais `createSignedUrl` à la main
  (liens expirés = photos vides partout).
- **Toute photo venue du réseau passe par `TablImageReseau`**
  (`widgets/image_reseau.dart`), jamais `Image.network` ni `NetworkImage` :
  décodée à la taille où elle s'affiche (l'album en pleine résolution
  vidait la mémoire des images, des photos restaient vides), et les photos
  des buckets privés gardées sur le téléphone (un lancement ne les
  retélécharge pas). Vérifié par `test/architecture/`.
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
  la carte (le sien, tout dans `theme/apercu_carte.dart`), l'étiquette
  d'une publication (la sienne, tout dans `theme/etiquette.dart`) ou la barre de
  navigation (la sienne, tout dans `theme/barre.dart`). Marges et espaces : `TablTokens`. Sur une photo, toujours la nuit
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
  « Parijs » pour tous). Un message que l'app écrit pour d'autres (la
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
  correction).
- **Actions d'un moment : icônes sans libellé.** Mais jamais sans nom
  pour VoiceOver et TalkBack : un bouton fait d'une icône seule a son
  `tooltip` (« Retour », « Envoyer »…) ou un `Semantics(label: …)`
  (`test/architecture/boutons_icone_nommes_test.dart` pour les
  `IconButton`).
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
- **Une session qui prend fin ailleurs ramène à l'accueil** (révoquée,
  expirée, compte supprimé sur un autre téléphone) : `AuthService
  .sessionPerdue`, écouté par `EcranPrincipal`, au lieu d'écrans dont
  chaque requête échoue.
- **Ce qui se vérifie en boucle reste léger** : la cloche demande
  `nombreDeNouveautes()` (les dix plus récentes, sans photos), jamais la
  liste entière.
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
