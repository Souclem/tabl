# Traduire Tabl

L'app parle la langue du téléphone si elle la connaît (français, anglais),
sinon l'anglais (`choisirLangue`, `app/lib/l10n/textes.dart`). L'outil est
celui de Flutter (`flutter gen-l10n`, fichiers `.arb`).

## Les fichiers

| Fichier (`app/lib/l10n/`) | Rôle |
|---|---|
| `textes_fr.arb` | la référence : tous les textes, en français |
| `textes_en.arb` | les mêmes clés, en anglais |
| `textes.dart` | `tr`, le choix de la langue, les mois, les ordinaux, les nombres |
| `traductions*.dart` | générés, ne jamais les modifier à la main |

## Ajouter ou changer un texte

1. La clé dans `textes_fr.arb` **et** `textes_en.arb`.
2. `cd app && flutter gen-l10n` (`flutter run` le fait aussi).
3. Dans le code : `tr.maCle`, `tr.maCle(pseudo)`. `tr` se lit partout,
   écrans, widgets et services, sans `context`.

Une valeur : `"bloquer": "Bloquer {pseudo}"`. Un nombre : toujours
`{n, plural, one{{n} ville} other{{n} villes}}`, jamais un `s` ajouté dans
le code (le français met 0 au singulier, l'anglais au pluriel). Une phrase
entière par clé : deux bouts collés dans le code n'ont pas le même ordre
dans une autre langue. Une date, un ordinal, un nombre à virgule passent
par `tr.dateJourMois`, `ordinal`, `nombreDecimal`.

Un texte lu à chaque affichage est un getter (`String get x => tr.y`),
jamais une constante ni un `final` : il resterait dans la première langue.

## Ce qui n'est pas traduit

- Ce que les gens écrivent, et les noms des restaurants.
- Ce que la base garde : « Chez moi », « Chez quelqu'un », les catégories
  de l'annuaire (en anglais), les villes. L'app les traduit **à
  l'affichage** (`nomPersonnelLisible`, `libelleCategorie`,
  `nomVilleLisible`, `nomDuPays`).
- Les noms de régions de la Constellation (4 000, dans `regions.json`) :
  seuls le pays et la sorte (« Province ») le sont.

## Ailleurs que dans l'app

- **Demandes d'autorisation d'iOS** : `ios/Runner/<langue>.lproj/InfoPlist.strings`.
- **Notifications** : `MESSAGES` dans `supabase/functions/notifier`, dans
  la langue du téléphone qui reçoit (`appareils.langue`).

## Ajouter une langue

1. Copier `textes_en.arb` en `textes_<langue>.arb`, changer `@@locale`,
   traduire.
2. `textes.dart` : `finOrdinale` et `nombreDecimal` pour cette langue.
3. iOS : `<langue>.lproj/InfoPlist.strings` dans le projet Xcode, la langue
   dans `CFBundleLocalizations`.
4. `notifier` : le type `Langue`, `langueDe`, et chaque texte.
5. Ce qui déborde : `flutter test --dart-define=LANGUE_TESTS=<langue>
   test/ecrans test/widgets`, compter les « overflowed ».

`test/architecture/textes_traduits_test.dart` échoue si un texte manque
dans une langue, ou s'il est écrit en dur dans le code.
