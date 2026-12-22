# Publier Tabl sur l'App Store et Google Play

Ce qu'il faut remplir dans App Store Connect et la Play Console, d'après ce
que fait l'app (préparé le 2026-12-17). Les formulaires se remplissent à la
main par le propriétaire ; ce fichier donne les réponses et les textes. Ce
qui manque encore est marqué **À faire**.

## Ce qui manque avant d'envoyer

- **À faire** : publier la politique de confidentialité et les conditions
  d'utilisation (brouillons relus, hors dépôt : `docs/politique_confidentialite.md`,
  `docs/conditions_utilisation.md` et leurs versions anglaises), puis
  mettre leurs adresses dans `LiensLegaux` (`app/lib/services/aide/liens_legaux.dart`) :
  les liens apparaissent alors sur l'accueil, l'inscription et les
  Réglages.
- **À faire** : une page web « supprimer mon compte » (Google Play) : elle
  peut être une section de la politique de confidentialité (« Sans l'app,
  vous pouvez demander la suppression de votre compte à … »).
- **À faire** : une adresse d'assistance (obligatoire chez Apple), par
  exemple une page avec l'e-mail de contact.
- **À faire** : un compte de démonstration pour les relecteurs (e-mail et
  mot de passe, avec quelques abonnements et moments), à donner dans les
  notes de revue, jamais dans ce dépôt.
- **À faire** : l'envoi d'e-mails (SMTP) et le code `{{ .Token }}` dans le
  modèle « Reset Password » de Supabase : sans eux, ni confirmation
  d'inscription ni « Mot de passe oublié ».
- **À faire (Android)** : la clé de signature (`android/key.properties`,
  voir `docs/regles.md`), puis `flutter build appbundle`.
- Captures d'écran : voir plus bas.

## App Store Connect

**Nom** : Tabl
**Sous-titre** (30 caractères) : Les restaurants de vos proches
**Catégories** : Cuisine et boissons ; secondaire : Réseaux sociaux.
**Prix** : gratuit, sans achat intégré.

**Texte promotionnel** (170 caractères) :
> Gardez vos repas en moments, et découvrez où mangent les personnes que
> vous suivez.

**Description** :
> Tabl garde vos repas : une photo, le restaurant, ce que vous en avez
> pensé. Au fil des moments, votre carte se dessine.
>
> - Suivez vos proches et voyez où ils mangent et ce qu'ils en ont pensé.
> - Explorez la carte : les restaurants de votre réseau, autour de vous ou
>   dans la ville où vous partez.
> - Enregistrez les adresses qui vous font envie, rangez-les en listes,
>   épinglez celles des autres.
> - Un repas à la maison ? Gardez aussi sa recette.
> - Vous choisissez qui voit chaque moment : tout le monde, ou seulement
>   quelques personnes.
>
> Pas de publicité, pas de pistage.

**Mots-clés** (100 caractères, sans espaces après les virgules) :
`restaurant,carte,repas,amis,avis,food,resto,bonnes adresses,cuisine,recette,sortie,brunch`

**Langues de la fiche** : français, anglais (puis nl, de, es, it, pt :
l'app est déjà traduite).

**Classification par âge** (questionnaire) : contenu créé par les
utilisateurs et échanges entre utilisateurs : oui ; aucun autre thème
(violence, sexe, jeux d'argent, drogues…) : non. L'âge minimum de l'app
est 16 ans (conditions, case à l'inscription).

**Confidentialité de l'app** (« étiquettes ») — aucun pistage :

| Donnée | Liée à l'identité | Usage |
|---|---|---|
| Adresse e-mail | oui | fonctionnement de l'app |
| Identifiant de l'utilisateur (pseudo, id) | oui | fonctionnement |
| Photos | oui | fonctionnement |
| Autre contenu de l'utilisateur (moments, commentaires, listes, recettes) | oui | fonctionnement |
| Assistance client (« Aide et contact ») | oui | fonctionnement |
| Position approximative | non | fonctionnement (recherche autour de soi) |

Pas de données d'usage, de diagnostic, de contacts, d'historique ni
d'achats. C'est ce que déclare `ios/Runner/PrivacyInfo.xcprivacy`.

**Chiffrement** : seulement le chiffrement standard (HTTPS) :
`ITSAppUsesNonExemptEncryption` = false, déjà dans `Info.plist`.

**Notes pour la revue** (en anglais) :
> Tabl is a social app to keep your meals as "moments" and see where the
> people you follow eat.
> Demo account: [email] / [password].
> - Report a post: "⋯" on a post → "Report". Report a profile: "⋯" on
>   the profile. Block: same menus. Blocked accounts: Profile → Settings.
> - Every report emails the team, which acts within 24 hours (content
>   removed, account suspended).
> - Delete account: Profile → Settings → "Delete my account".
> - Sign in with Apple is offered next to Google sign-in.
> - Location is only requested "while using the app", to sort nearby
>   restaurants.

## Google Play

**Description courte** (80 caractères) :
> Vos repas en moments, et les restaurants des personnes que vous suivez.

**Description complète** : celle de l'App Store.

**Catégorie** : Cuisine et boissons. **Public cible** : 16 ans et plus
(pas destinée aux enfants). **Annonces** : non.

**Sécurité des données** :
- Données recueillies : adresse e-mail, identifiants (compte), photos,
  autres contenus créés, messages à l'assistance, position approximative.
- Partagées avec des tiers : non (les prestataires qui font fonctionner
  l'app ne comptent pas comme un partage).
- Chiffrées en transit : oui.
- L'utilisateur peut demander la suppression : oui, dans l'app (Réglages
  → « Supprimer mon compte ») et par la page web ci-dessus.

**Classification du contenu (IARC)** : les utilisateurs peuvent
communiquer et partager du contenu : oui ; position partagée avec
d'autres : non ; achats : non.

**Accès à l'app** : le compte de démonstration.

## Captures d'écran

- iPhone 6,9 pouces (1320 × 2868) : obligatoires.
- iPad 13 pouces (2064 × 2752) : obligatoires tant que l'app s'installe
  sur iPad (`TARGETED_DEVICE_FAMILY = "1,2"`).
- Google Play : de 2 à 8 captures de téléphone.

Écrans conseillés : le Fil, une publication avec sa photo, la carte de
l'Explorer, la fiche d'un restaurant, les listes du profil, la création
d'un moment. Les tests visuels (`app/integration_test/*_visuel_test.dart`)
savent poser des données de démonstration et écrire leurs captures sur un
simulateur.
