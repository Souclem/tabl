import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../social/photo_profil.dart';
import '../souvenirs/filtre_reseau.dart';
import '../stockage/liens_signes.dart';
import '../stockage/photos_legeres.dart';
import 'annuaire_restaurants.dart';
import 'lieu_restaurant.dart';
import 'liste_restaurants.dart';

class ListeServiceSupabase implements ListeService {
  ListeServiceSupabase(this._client, {required this._restaurants});

  final SupabaseClient _client;

  /// L'annuaire : il donne son id Tabl à un restaurant trouvé.
  final RegistreRestaurants _restaurants;

  @override
  Future<RestaurantDeListe> restaurantPour(LieuRestaurant lieu) async =>
      RestaurantDeListe(
        restaurantId: lieu.restaurantId ?? await _restaurants.idPour(lieu),
        nom: lieu.nom,
        ville: lieu.ville,
        latitude: lieu.latitude,
        longitude: lieu.longitude,
        categories: lieu.categories,
      );

  String get _monId => _client.auth.currentUser!.id;

  static const _colonnesRestaurant =
      'restaurant_id, restaurants(nom, ville, latitude, longitude, categories)';

  static const _colonnes =
      'id, auteur_id, nom, description, publique, couverture, '
      'regle, regle_valeur, supprimee_le, '
      'auteur:profils!listes_auteur_id_fkey(pseudo, photo_url), '
      'listes_restaurants(rang, $_colonnesRestaurant), '
      'listes_retraits($_colonnesRestaurant)';

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async {
    final (lignes, enregistrees) = await (
      _client
          .from('listes')
          .select(_colonnes)
          .eq('auteur_id', auteurId)
          .order('cree_le', ascending: false),
      _mesEnregistrements(),
    ).wait;
    return [for (final l in lignes) _liste(l, enregistrees)];
  }

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async {
    final lignes = await _client
        .from('listes_enregistrees')
        .select('listes($_colonnes)')
        .eq('profil_id', _monId)
        .order('enregistree_le', ascending: false);
    return [
      for (final l in lignes)
        if (l['listes'] case final Map<String, dynamic> liste)
          _liste(liste, {liste['id'] as String}),
    ];
  }

  @override
  Future<List<ListeRestaurants>> listesDeMesAbonnements() async {
    final (suivis, epinglees) = await (
      mesSuivis(_client, _monId),
      _mesEnregistrements(),
    ).wait;
    if (suivis.isEmpty) return const [];
    final lignes = await _client
        .from('listes')
        .select(_colonnes)
        .inFilter('auteur_id', suivis.toList())
        .eq('publique', true)
        .isFilter('regle', null)
        .isFilter('supprimee_le', null)
        .order('modifiee_le', ascending: false)
        .limit(40);
    return [
      for (final l in lignes)
        if (_liste(l, epinglees) case final liste
            when liste.restaurants.isNotEmpty)
          liste,
    ];
  }

  Future<Set<String>> _mesEnregistrements() async {
    final lignes = await _client
        .from('listes_enregistrees')
        .select('liste_id')
        .eq('profil_id', _monId);
    return {for (final l in lignes) l['liste_id'] as String};
  }

  ListeRestaurants _liste(Map<String, dynamic> l, Set<String> enregistrees) {
    final lignes = [...?l['listes_restaurants'] as List?]
      ..sort((a, b) => (a['rang'] as int).compareTo(b['rang'] as int));
    final id = l['id'] as String;
    return ListeRestaurants(
      id: id,
      auteurId: l['auteur_id'] as String,
      auteurPseudo:
          (l['auteur'] as Map<String, dynamic>?)?['pseudo'] as String? ?? '',
      auteurPhotoUrl: urlPhotoProfil(
        _client,
        (l['auteur'] as Map<String, dynamic>?)?['photo_url'] as String?,
        miniature: true,
      ),
      nom: l['nom'] as String,
      description: l['description'] as String?,
      publique: l['publique'] as bool? ?? false,
      estAMoi: l['auteur_id'] == _monId,
      enregistree: enregistrees.contains(id),
      couverture: (l['couverture'] as List?)?.cast<String>() ?? const [],
      restaurants: [for (final r in lignes) ?_restaurant(r)],
      regle: _regle(l['regle'], l['regle_valeur']),
      retraits: [
        for (final r in l['listes_retraits'] as List? ?? const [])
          ?_restaurant(r),
      ],
      supprimee: l['supprimee_le'] != null,
    );
  }

  static RegleListe? _regle(Object? genre, Object? valeur) {
    if (genre is! String || valeur is! String) return null;
    final g = GenreRegle.values.where((g) => g.name == genre).firstOrNull;
    return g == null ? null : (genre: g, valeur: valeur);
  }

  /// Une ligne qui porte `restaurant_id` et son `restaurants(…)` ; `null` :
  /// un restaurant que je ne vois plus.
  RestaurantDeListe? _restaurant(dynamic ligne) => switch (ligne) {
    {
      'restaurant_id': final String id,
      'restaurants': final Map<String, dynamic> r,
    } =>
      RestaurantDeListe(
        restaurantId: id,
        nom: r['nom'] as String? ?? '',
        ville: r['ville'] as String? ?? '',
        latitude: (r['latitude'] as num?)?.toDouble(),
        longitude: (r['longitude'] as num?)?.toDouble(),
        categories: (r['categories'] as List?)?.cast<String>() ?? const [],
      ),
    _ => null,
  };

  @override
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  }) async {
    final ligne = await _client
        .from('listes')
        .insert({
          'auteur_id': _monId,
          'nom': nom.trim(),
          'description': _description(description),
          'publique': publique,
        })
        .select('id')
        .single();
    final id = ligne['id'] as String;
    await _ranger(id, restaurants);
    final pseudo = await _client
        .from('profils')
        .select('pseudo')
        .eq('id', _monId)
        .single();
    return ListeRestaurants(
      id: id,
      auteurId: _monId,
      auteurPseudo: pseudo['pseudo'] as String? ?? '',
      nom: nom.trim(),
      description: _description(description),
      publique: publique,
      restaurants: restaurants,
      estAMoi: true,
    );
  }

  @override
  Future<void> modifier(ListeRestaurants liste) async {
    await _client
        .from('listes')
        .update({
          'nom': liste.nom.trim(),
          'description': _description(liste.description),
          'publique': liste.publique,
          'modifiee_le': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', liste.id);
    // Ceux qui n'y sont plus partent ; les autres prennent leur rang.
    final gardes = [for (final r in liste.restaurants) r.restaurantId];
    var retrait = _client
        .from('listes_restaurants')
        .delete()
        .eq('liste_id', liste.id);
    if (gardes.isNotEmpty) {
      retrait = retrait.not('restaurant_id', 'in', '(${gardes.join(',')})');
    }
    await retrait;
    await _ranger(liste.id, liste.restaurants);
    if (liste.regle != null) await _retirer(liste.id, liste.retraits);
  }

  /// Ceux qui sont remis repartent ; les nouveaux retraits s'ajoutent.
  Future<void> _retirer(
    String listeId,
    List<RestaurantDeListe> retraits,
  ) async {
    final ids = [for (final r in retraits) r.restaurantId];
    var remis = _client
        .from('listes_retraits')
        .delete()
        .eq('liste_id', listeId);
    if (ids.isNotEmpty) {
      remis = remis.not('restaurant_id', 'in', '(${ids.join(',')})');
    }
    await remis;
    if (ids.isEmpty) return;
    await _client
        .from('listes_retraits')
        .upsert(
          [
            for (final id in ids) {'liste_id': listeId, 'restaurant_id': id},
          ],
          onConflict: 'liste_id,restaurant_id',
          ignoreDuplicates: true,
        );
  }

  @override
  Future<ListeRestaurants> creerParRegle(
    RegleListe regle, {
    required List<RestaurantDeListe> restaurants,
    List<RestaurantDeListe> retraits = const [],
    bool publique = true,
  }) async {
    final ligne = await _client
        .from('listes')
        .insert({
          'auteur_id': _monId,
          // Jamais montré : une liste par règle porte le nom de sa ville
          // ou de sa cuisine, dans la langue de chacun.
          'nom': regle.valeur.trim().substring(
            0,
            regle.valeur.trim().length.clamp(1, longueurMaxNomListe),
          ),
          'publique': publique,
          'regle': regle.genre.name,
          'regle_valeur': regle.valeur,
        })
        .select('id')
        .single();
    final id = ligne['id'] as String;
    await (_ranger(id, restaurants), _retirer(id, retraits)).wait;
    return ListeRestaurants(
      id: id,
      auteurId: _monId,
      auteurPseudo: '',
      nom: regle.valeur,
      publique: publique,
      estAMoi: true,
      restaurants: restaurants,
      regle: regle,
      retraits: retraits,
    );
  }

  @override
  Future<void> supprimerParRegle(
    String listeId, {
    required bool supprimee,
  }) async {
    await _client
        .from('listes')
        .update({
          'supprimee_le': supprimee
              ? DateTime.now().toUtc().toIso8601String()
              : null,
        })
        .eq('id', listeId);
  }

  @override
  Future<Set<RegleListe>> listesMasquees(String auteurId) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'listes_masquees',
      params: {'p_auteur': auteurId},
    );
    return {
      for (final l in lignes.cast<Map<String, dynamic>>())
        ?_regle(l['regle'], l['regle_valeur']),
    };
  }

  Future<void> _ranger(String listeId, List<RestaurantDeListe> restaurants) {
    if (restaurants.isEmpty) return Future.value();
    return _client.from('listes_restaurants').upsert([
      for (var i = 0; i < restaurants.length; i++)
        {
          'liste_id': listeId,
          'restaurant_id': restaurants[i].restaurantId,
          'rang': i,
        },
    ], onConflict: 'liste_id,restaurant_id');
  }

  String? _description(String? texte) {
    final t = texte?.trim();
    return t == null || t.isEmpty ? null : t;
  }

  @override
  Future<void> supprimer(String listeId) =>
      _client.from('listes').delete().eq('id', listeId);

  @override
  Future<void> enregistrer(String listeId, {required bool enregistrer}) async {
    if (enregistrer) {
      // Déjà enregistrée : rien à faire (sans droit de modifier la ligne).
      await _client
          .from('listes_enregistrees')
          .upsert(
            {'profil_id': _monId, 'liste_id': listeId},
            onConflict: 'profil_id,liste_id',
            ignoreDuplicates: true,
          );
    } else {
      await _client
          .from('listes_enregistrees')
          .delete()
          .eq('profil_id', _monId)
          .eq('liste_id', listeId);
    }
  }

  /// La fonction en prend cinq cents à la fois.
  static const _parDemande = 500;

  @override
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  ) async {
    final ids = restaurants.toSet().toList();
    final lots = await Future.wait([
      for (var i = 0; i < ids.length; i += _parDemande)
        _client.rpc<List<dynamic>>(
          'adresses_de_liste',
          params: {
            'p_profil': profilId,
            'p_restaurants': ids.skip(i).take(_parDemande).toList(),
          },
        ),
    ]);
    final lignes = [for (final l in lots) ...l.cast<Map<String, dynamic>>()];
    final urls = await photos(
      avecVignettes([for (final l in lignes) ?l['photo'] as String?]),
    );
    List<String> textes(Object? valeur) =>
        (valeur as List?)?.cast<String>() ?? const [];
    return {
      for (final l in lignes)
        l['restaurant_id'] as String: AdresseDeListe(
          restaurantId: l['restaurant_id'] as String,
          cheminPhoto: l['photo'] as String?,
          photoUrl: urls[l['photo']],
          vignetteUrl: switch (l['photo']) {
            final String chemin => urls[cheminVignette(chemin)],
            _ => null,
          },
          souvenirPhoto: l['souvenir'] as String?,
          jaime: l['jaime'] as int? ?? 0,
          ressentis: textes(l['ressentis']),
          proches: l['proches'] as int? ?? 0,
          visages: [
            for (final (i, pseudo) in textes(l['visages_pseudos']).indexed)
              (
                pseudo: pseudo,
                photoUrl: urlPhotoProfil(
                  _client,
                  textes(l['visages_photos']).elementAtOrNull(i),
                  miniature: true,
                ),
              ),
          ],
          idsVisages: textes(l['visages_ids']),
          ressentisProches: textes(l['ressentis_proches']),
          datesRessentisProches: [
            for (final d in l['ressentis_proches_dates'] as List? ?? const [])
              d == null ? null : DateTime.parse(d as String),
          ],
        ),
    };
  }

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async {
    final tous = chemins.toSet();
    final duTelephone = {
      for (final c in tous)
        if (c.startsWith(prefixeCouverture))
          c.substring(prefixeCouverture.length),
    };
    final (publications, couvertures) = await (
      liensSignes(
        _client,
        'souvenirs',
        tous.where((c) => !c.startsWith(prefixeCouverture)),
      ),
      duTelephone.isEmpty
          ? Future.value(const <String, String>{})
          : liensSignes(_client, 'couvertures', duTelephone),
    ).wait;
    return {
      ...publications,
      for (final MapEntry(:key, :value) in couvertures.entries)
        '$prefixeCouverture$key': value,
    };
  }

  @override
  Future<PhotoDeListe> deposerCouverture(
    String listeId,
    Uint8List photo,
  ) async {
    // Un nom nouveau à chaque fois, dans mon dossier et celui de la liste
    // (la règle du stockage, docs/regles.md).
    final chemin =
        '$_monId/$listeId/${DateTime.now().millisecondsSinceEpoch}.jpg';
    // Allégée, sa miniature à côté (la couverture est petite).
    final allegee = await allegerPhoto(photo);
    final couvertures = _client.storage.from('couvertures');
    await Future.wait([
      couvertures.uploadBinary(
        chemin,
        allegee.photo,
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      ),
      if (allegee.vignette case final vignette?)
        couvertures.uploadBinary(
          cheminVignette(chemin),
          vignette,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        ),
    ]);
    final cle = '$prefixeCouverture$chemin';
    final url = (await photos([cle]))[cle];
    if (url == null) throw StateError('Couverture déposée mais illisible');
    return (chemin: cle, url: url);
  }

  @override
  Future<void> retirerCouvertures(Iterable<String> chemins) async {
    final partis = [
      for (final c in chemins)
        if (c.startsWith(prefixeCouverture))
          c.substring(prefixeCouverture.length),
    ];
    if (partis.isEmpty) return;
    await _client.storage.from('couvertures').remove(avecVignettes(partis));
  }

  @override
  Future<List<RestaurantDeListe>> enregistrement() async {
    final lignes = await _client
        .from('restaurants_sauvegardes')
        .select(
          'restaurant_id, '
          'restaurants(nom, ville, latitude, longitude, categories)',
        )
        .eq('profil_id', _monId)
        .order('cree_le', ascending: false);
    return [for (final l in lignes) ?_restaurant(l)];
  }

  @override
  Future<List<PhotoDeListe>> mesPhotos(Iterable<String> restaurants) async {
    final ids = restaurants.toSet();
    final lignes = await _client
        .from('souvenirs')
        .select(
          'photo_url, date_visite, restaurant_id, '
          'souvenirs_photos(chemin, rang), reactions(count)',
        )
        .eq('auteur_id', _monId)
        .eq('statut', 'publie')
        .order('date_visite', ascending: false)
        .limit(300);
    bool dedans(Map<String, dynamic> l) => ids.contains(l['restaurant_id']);
    int jaime(Map<String, dynamic> l) => switch (l['reactions']) {
      [{'count': final int n}, ...] => n,
      _ => 0,
    };
    // Les plus récents d'abord à égalité : l'ordre reçu.
    final rangs = {for (final (i, l) in lignes.indexed) l: i};
    // Celles de la liste d'abord, les plus aimées en tête ; puis les
    // autres, les plus récentes d'abord (l'ordre reçu).
    final tries = [...lignes]
      ..sort((a, b) {
        if (dedans(a) != dedans(b)) return dedans(a) ? -1 : 1;
        final ecart = dedans(a) ? jaime(b).compareTo(jaime(a)) : 0;
        return ecart != 0 ? ecart : rangs[a]!.compareTo(rangs[b]!);
      });
    final chemins = <String>{
      for (final l in tries) ...[
        ?l['photo_url'] as String?,
        for (final p in [
          ...?l['souvenirs_photos'] as List?,
        ]..sort((a, b) => (a['rang'] as int).compareTo(b['rang'] as int)))
          p['chemin'] as String,
      ],
    };
    final urls = await photos(chemins);
    return [
      for (final c in chemins)
        if (urls[c] case final url?) (chemin: c, url: url),
    ];
  }

  @override
  Future<void> choisirCouverture(String listeId, List<String> chemins) =>
      _client
          .from('listes')
          .update({'couverture': chemins.take(photosMaxCouverture).toList()})
          .eq('id', listeId);
}
