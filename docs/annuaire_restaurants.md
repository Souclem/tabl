# Annuaire des restaurants : Foursquare ou Google

Tabl peut prendre ses restaurants dans deux annuaires : **Foursquare**
(Foursquare OS Places, copié dans la base) ou **Google** (Google Places,
consulté en direct). Ce guide dit comment ça marche, comment passer de l'un
à l'autre, et ce qu'il faut respecter en touchant au code.

Les décisions et leurs raisons sont dans `docs/decisions.md` (section
« Annuaire des restaurants ») ; la règle de code est dans `docs/regles.md`
(« Deux mondes séparés, un seul interrupteur »).

## En bref

- **Deux mondes complètement séparés** (décision du propriétaire,
  2026-12-08). Rien n'est commun, sauf les comptes et les abonnements.
- **Un seul interrupteur, en base, pour toute l'app.** Tout le monde est
  toujours dans le même monde.
- **Chaque restaurant appartient au monde où il a été créé** : ceux d'un
  annuaire, ceux écrits à la main (« Pas dans Tabl ? ») et les lieux
  personnels (« Chez moi »…).
- **Rien n'est effacé en basculant** : ce qui est de l'autre monde est
  caché, et revient quand on rebascule.

## Basculer (propriétaire seulement)

Dans le tableau de bord Supabase, éditeur SQL :

```sql
-- Passer à Google
update public.annuaire_actif set source = 'google', change_le = now();

-- Revenir à Foursquare
update public.annuaire_actif set source = 'foursquare', change_le = now();

-- Voir où l'on est
select source, change_le from public.annuaire_actif;
```

- La base change aussitôt. Une app ouverte change au prochain retour au
  premier plan ; une app fermée, à son ouverture.
- **Google demande une app qui le connaît** : un build qui contient la
  clé `GOOGLE_PLACES_CLE`. Une app plus ancienne (build 12 et avant)
  voit bien le monde Google de la base, mais ne cherche pas dans Google :
  faire un nouveau build avant de basculer pour de bon.
- Personne ne peut basculer depuis l'app : elle ne fait que lire
  l'interrupteur.

## Ce que l'on voit dans chaque monde

| | Monde Foursquare | Monde Google |
|---|---|---|
| Restaurants | ceux de Foursquare, et ceux écrits à la main ou personnels créés en mode Foursquare (tous ceux d'avant le 2026-12-08) | ceux de Google, et ceux écrits à la main ou personnels créés en mode Google (au début : aucun) |
| Moments (les siens compris), envies, listes, propositions, avis, fiche | ceux de ses restaurants | ceux de ses restaurants |
| Fil, carte, Explorer, compteurs du profil, recherche | ce monde seulement | ce monde seulement |
| Comptes, profils, abonnements | communs | communs |

- Un même restaurant chez Foursquare et chez Google, ce sont deux
  restaurants : rien ne les relie.
- Un même nom écrit à la main dans chaque monde donne deux restaurants ;
  « Chez moi » aussi, un par monde.
- Un brouillon commencé avant la bascule ne publie pas dans l'autre monde
  en cachette : sa publication échoue, on choisit un autre restaurant.

## Comment c'est fait

### En base

- **L'interrupteur** : la table `annuaire_actif`, une seule ligne
  (`source` = `foursquare` ou `google`). Lisible par tous, sans compte ;
  écrite par personne depuis l'app. La fonction `source_active()` la lit
  (Foursquare si la ligne manque).
- **Le monde d'un restaurant** : `restaurants.source`, jamais vide, posée
  par la base à la création (le monde en cours). L'app ne l'envoie pas ;
  une autre valeur est refusée (policy « creer dans le monde en cours »),
  et un lien d'annuaire reste dans son monde (contrainte
  `restaurants_source_du_lien`).
- **Une table d'identifiants par annuaire** : `lieux_reference`
  (Foursquare, copié dans la base, sa licence le permet) et
  `lieux_google` (le seul `place_id` de Google, 20 nouveaux par heure et
  par compte).
- **Ni lire ni écrire vers l'autre monde** : la policy restrictive « un
  seul annuaire a la fois » (`restaurant_de_l_annuaire(restaurant_id)`,
  pour lire et pour écrire) sur `restaurants` et les huit tables qui
  pointent vers un restaurant : `souvenirs`, `restaurants_sauvegardes`,
  `listes_restaurants`, `demandes_avis`, `table_propositions`,
  `propositions_restaurant`, `infos_restaurants`, `avis_infos`.
- **Les fonctions qui lisent beaucoup** filtrent le monde en cours :
  `peut_voir_souvenir`, `fil_du_reseau`, `lieux_carte`,
  `lieux_reseau_etendu`, `compteurs_profil`. La recherche
  (`rechercher_lieux`, `lieux_proches`, `lieux_zone`) suit la RLS et ne
  lit `lieux_reference` qu'en mode Foursquare.
- Migrations : `20261208000000_sources_separees.sql`, puis
  `20261208010000_mondes_separes.sql` (toutes deux poussées le
  2026-12-08).

### Dans l'app (`app/lib/services/restaurants/`)

| Fichier | Rôle |
|---|---|
| `annuaire_restaurants.dart` | `SourceAnnuaire` (les mondes) et le contrat : `AnnuaireRestaurants` = chercher (`RechercheLieuService`) + enregistrer (`RegistreRestaurants`) ; `ApiLieux` pour une API en direct |
| `annuaire_foursquare.dart`, `annuaire_google.dart` | une implémentation par annuaire, qui ne dépend que d'interfaces |
| `api_google_places.dart`, `lieux_google_supabase.dart` | l'API de Google (8 s au plus par appel), la table `lieux_google` |
| `restaurants_tabl.dart`, `restaurants_tabl_supabase.dart` | la table `restaurants`, commune aux implémentations |
| `annuaire_selon_la_base.dart` | `AnnuaireSelonLaBase` : l'annuaire du monde que la base a choisi, qui change avec l'interrupteur |
| `interrupteur_annuaire_supabase.dart` | lire l'interrupteur ; retenir le dernier monde sur le téléphone |

- `annuaireRestaurants` (`services/services_tabl.dart`) est le seul
  endroit où l'on crée un annuaire ; `main.dart` ouvre
  `AnnuaireSelonLaBase` et passe ce même annuaire à tous les services.
- Au lancement : le dernier monde connu sur ce téléphone (Foursquare la
  première fois), sans attendre ; puis l'interrupteur, relu à chaque
  retour au premier plan. Sans réseau, rien ne change.
- `app/lib/config_annuaire.dart` ne contient plus que ce dont Google a
  besoin : la clé (`GOOGLE_PLACES_CLE`, dans `app/.env`, jamais commitée)
  et, pour les essais, l'adresse du faux serveur (`GOOGLE_PLACES_URL`).
  Le monde ne se choisit plus là.
- Avec Google, la carte de choix d'un restaurant n'appelle Google qu'à
  partir du zoom 13 (chaque appel se paie).

## À respecter en touchant au code

- Une nouvelle table qui pointe vers un restaurant : la policy
  restrictive « un seul annuaire a la fois », `for all`, avec `using` et
  `with check`.
- Une fonction `security definer` qui lit plusieurs restaurants ou
  moments : `r.source = (select public.source_active())`, ou passer par
  `peut_voir_souvenir`.
- L'app n'envoie jamais `source`, ne choisit jamais son monde, et ne
  relie jamais un restaurant d'un monde à un restaurant de l'autre.

## Ajouter un annuaire

1. Son nom dans `SourceAnnuaire`, et dans la base : la contrainte
   `annuaire_actif_source_connue` et la contrainte
   `restaurants_source_du_lien`.
2. Son implémentation d'`AnnuaireRestaurants` (et d'`ApiLieux` s'il se
   consulte en direct), une ligne dans `annuaireRestaurants`.
3. En base : sa table d'identifiants et sa colonne sur `restaurants`,
   comme `lieux_google`.
4. Elle doit passer le contrat commun :
   `app/test/services/annuaire_restaurants_contrat_test.dart`.

## Tester

```
# La séparation des mondes, sur une fausse base (PGlite)
node scripts/tester_sources_separees_pglite.mjs

# La vitesse du Fil et de la carte, avant et après les migrations
node scripts/mesurer_sources_separees_pglite.mjs

# L'app
cd app && flutter test test/services/annuaire_restaurants_contrat_test.dart \
  test/services/annuaire_selon_la_base_test.dart
```

- Essayer Google sans clé : `python3 scripts/faux_google_places.py` joue
  Google sur le Mac ; l'app le vise avec `GOOGLE_PLACES_CLE=essai` et
  `GOOGLE_PLACES_URL=http://127.0.0.1:8798/v1`, l'interrupteur sur
  Google. De bout en bout : `app/integration_test/annuaire_google_visuel_test.dart`
  (jamais sur le téléphone de tous les jours : il réinstalle l'app).

## Ce qui reste à décider

- **Les conditions de Google** : en Europe, sur une carte (quelle
  qu'elle soit), seuls la position et l'identifiant d'un lieu sont
  permis, ni son nom ni son adresse ; et seul l'identifiant se garde.
  Aujourd'hui, un restaurant Google garde son nom et son adresse dans
  `restaurants`, et l'Explorer les montre sur une carte Mapbox. Essai
  seulement : à trancher avant d'ouvrir l'app au public.
- **Si Google est retenu** : le propriétaire supprimera ce qui est de
  Foursquare.
- **Un nouveau build** pour que les testeurs aient Google.
- **Le coût** de Google, à chaque appel. Réduit le 2026-12-09 (règle
  « Google ne s'appelle que si c'est nécessaire », `docs/regles.md`) :
  sur le banc de 144 publications, 335 recherches au lieu de 621, pour
  les mêmes restaurants trouvés.
