# Traduire Tabl

L'app parle la langue choisie dans Réglages › Langue (gardée au compte,
`LangueChoisie`), sinon celle du téléphone si elle la connaît (français,
anglais, néerlandais, allemand, espagnol, italien, portugais), sinon
l'anglais (`choisirLangue`, `app/lib/l10n/textes.dart`). L'outil est
celui de Flutter (`flutter gen-l10n`, fichiers `.arb`).

## Les fichiers

| Fichier (`app/lib/l10n/`) | Rôle |
|---|---|
| `textes_fr.arb` | la référence : tous les textes, en français |
| `textes_<langue>.arb` | les mêmes clés, dans chaque langue (en, nl, de, es, it, pt) |
| `textes.dart` | `tr`, le choix de la langue, les mois, les ordinaux, les nombres |
| `traductions*.dart` | générés, ne jamais les modifier à la main |

## Ajouter ou changer un texte

1. La clé dans `textes_fr.arb` **et** dans chaque `textes_<langue>.arb`.
2. `cd app && flutter gen-l10n` (`flutter run` le fait aussi).
3. Dans le code : `tr.maCle`, `tr.maCle(pseudo)`. `tr` se lit partout,
   écrans, widgets et services, sans `context`.

Une valeur : `"bloquer": "Bloquer {pseudo}"`. Un nombre : toujours
`{n, plural, one{{n} ville} other{{n} villes}}`, jamais un `s` ajouté dans
le code (le français met 0 au singulier, l'anglais au pluriel). Une phrase
entière par clé : deux bouts collés dans le code n'ont pas le même ordre
dans une autre langue. Une date, un ordinal, un nombre à virgule passent
par `tr.dateJourMois`, `ordinal`, `nombreDecimal`.

Des guillemets : `tr.entreGuillemets(texte)`. Un libellé à la suite d'un
autre (« Hier · dîner ») : `aLaSuite`, jamais `toLowerCase()` (l'allemand
garde ses capitales). Une ville : `nomVilleLisible`.

Un texte lu à chaque affichage est un getter (`String get x => tr.y`),
jamais une constante ni un `final` : il resterait dans la première langue.

## Le ton et les mots

Ceux d'Instagram dans chaque langue : « je » en néerlandais, « du » en
allemand, « tú » en espagnol, « tu » en italien et en portugais (du
Portugal). Le vouvoiement ne vaut que pour le français.

| Français | en | nl | de | es | it | pt |
|---|---|---|---|---|---|---|
| abonnés / abonnements | followers / following | volgers / volgend | Follower / gefolgt | seguidores / seguidos | follower / seguiti | seguidores / a seguir |
| proches | people close to you | naasten | deine Leute | tu gente | contatti | pessoas próximas |
| une Table | a Table | een Tafel | ein Tisch | una Mesa | un Tavolo | uma Mesa |
| une adresse | a place | een adres | ein Ort | un sitio | un posto | um sítio |
| enregistrements, envies | saved places | opgeslagen | gespeichert | guardados | salvati | guardados |
| publier | post | delen | teilen | publicar | pubblicare | publicar |
| note | rating | score | Bewertung | nota | voto | nota |

L'italien ne dit jamais « ci sei stato » (il faudrait savoir à qui on
parle) : « ci hai mangiato ».

Un mot glissé dans une phrase peut changer de genre : « Votre premier »
suivi de dîner, brunch, café devient « Los geht’s mit: », « Para empezar: ».

## Ce qui n'est pas traduit

- Ce que les gens écrivent, et les noms des restaurants.
- Ce que la base garde : « Chez moi », « Chez quelqu'un », les catégories
  de l'annuaire (en anglais), les villes (en français : Google est
  toujours interrogé en français, quel que soit le téléphone). L'app les traduit **à
  l'affichage** (`nomPersonnelLisible`, `libelleCategorie`,
  `nomVilleLisible`, `nomDuPays`).
- Les noms de régions de la Constellation (4 000, dans `regions.json`) :
  seuls le pays et la sorte (« Province ») le sont.

## Ailleurs que dans l'app

- **Demandes d'autorisation d'iOS** : `ios/Runner/<langue>.lproj/InfoPlist.strings`.
- **Notifications** : `MESSAGES` dans `supabase/functions/notifier`, dans
  la langue du téléphone qui reçoit (`appareils.langue`).

## Ajouter une langue

Une langue à deux formes de pluriel (un, plusieurs) s'ajoute telle quelle.
Le polonais, le russe ou l'arabe en ont plus : il faut d'abord passer en
`{n, plural, …}` les textes où l'app met un nombre à côté d'un mot fixe
(`nombreAdresses`, `uniteVisites`, « proches y sont allés »…).


1. Copier `textes_en.arb` en `textes_<langue>.arb`, changer `@@locale`,
   `nomDeLaLangue` (le nom que les Réglages montrent), traduire — en
   regardant où chaque texte s'affiche (`grep -rn "tr.maCle" lib`) : un mot
   court change de sens selon l'écran (« Présentation » est une note de
   l'assiette, « Moment » un filtre par repas).
2. `textes.dart` : `finOrdinale`, `ordinalEnDeux`, `nombreDecimal`,
   `separateurDesMilliers` et `aLaSuite` pour cette langue ; une ligne dans
   `test/services/langue_test.dart` et `test/main_test.dart`.
3. iOS : `<langue>.lproj/InfoPlist.strings` dans le projet Xcode, la langue
   dans `CFBundleLocalizations`.
4. `notifier` : `LANGUES`, et chaque texte (TypeScript refuse un oubli).
5. Ce qui déborde : `flutter test --dart-define=LANGUE_TESTS=<langue>
   test/ecrans test/widgets`, compter les « overflowed ».

`test/architecture/textes_traduits_test.dart` échoue si un texte manque
dans une langue, ou s'il est écrit en dur dans le code.
