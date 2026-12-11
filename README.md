# Tabl

Application mobile sociale de restauration : on garde ses repas en
moments, on suit ses proches, on découvre leurs restaurants.
Flutter (iOS + Android) + Supabase.

## Lancer

```
cd app && flutter run --dart-define-from-file=.env   # app/.env n'est jamais commité
flutter analyze                                      # à la racine
cd app && flutter test
```

## Documentation

| Document | Contenu |
|---|---|
| `CLAUDE.md` | structure du dépôt, où va quoi, conventions |
| `docs/regles.md` | règles obligatoires, nées de bugs réels ; gestes réservés au propriétaire |
| `docs/decisions.md` | ce que fait chaque partie de l'app, et pourquoi ; ce qui attend une décision |
| `docs/charte_verre.md` | charte graphique (Papier · Braise) |
| `docs/annuaire_restaurants.md` | annuaire des restaurants : Foursquare ou Google, deux mondes, un interrupteur |
| `docs/traduction.md` | les langues de l'app : où sont les textes, en ajouter une |
