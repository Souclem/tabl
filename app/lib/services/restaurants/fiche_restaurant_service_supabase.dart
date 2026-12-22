import 'package:supabase_flutter/supabase_flutter.dart';

import '../notifications/notifications_systeme.dart';
import '../social/photo_profil.dart';
import 'fiche_restaurant_service.dart';
import 'infos_restaurant.dart';
import 'proposition.dart';

class FicheRestaurantServiceSupabase implements FicheRestaurantService {
  FicheRestaurantServiceSupabase(this._client);

  final SupabaseClient _client;

  String get _monId => _client.auth.currentSession!.user.id;

  @override
  Future<ComptesInfos> infos(String restaurantId) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'infos_du_restaurant',
      params: {'p_restaurant': restaurantId},
    );
    final cases = <InfoRestaurant, CompteInfo>{};
    final prix = <int, int>{};
    for (final l in lignes.cast<Map<String, dynamic>>()) {
      final cle = l['info'] as String;
      final oui = l['oui'] as int;
      final tranche = cle.startsWith('prix_')
          ? int.tryParse(cle.substring('prix_'.length))
          : null;
      if (tranche != null) {
        prix[tranche] = oui;
      } else if (InfoRestaurant.deCle(cle) case final info?) {
        double? pese(String colonne) => (l[colonne] as num?)?.toDouble();
        cases[info] = CompteInfo(
          oui: oui,
          sur: l['sur'] as int,
          contre: l['contre'] as int? ?? 0,
          ouiFiables: l['oui_fiables'] as int?,
          ouiPoids: pese('oui_poids'),
          surPoids: pese('sur_poids'),
          contrePoids: pese('contre_poids'),
        );
      }
    }
    return ComptesInfos(cases: cases, prix: prix);
  }

  @override
  Future<ReponseInfos?> maReponse(String restaurantId) async {
    final ligne = await _client
        .from('infos_restaurants')
        .select('prix, montrees, vues, contre, repondu_le')
        .eq('restaurant_id', restaurantId)
        .eq('auteur_id', _monId)
        .maybeSingle();
    if (ligne == null) return null;
    Set<InfoRestaurant> infos(Object? cles) => {
      for (final cle in (cles as List? ?? const []).cast<String>())
        ?InfoRestaurant.deCle(cle),
    };
    return ReponseInfos(
      prix: ligne['prix'] as int?,
      montrees: infos(ligne['montrees']),
      vues: infos(ligne['vues']),
      contre: infos(ligne['contre']),
      reponduLe: DateTime.parse(ligne['repondu_le'] as String),
    );
  }

  @override
  Future<void> repondre(String restaurantId, ReponseInfos reponse) async {
    final envoi = reponse.aEnvoyer;
    final jour = DateTime.now().toIso8601String().substring(0, 10);
    // Chaque avis franc est gardé d'abord (une fois par an au plus) : la
    // base refuse une réponse dont un oui ou un « Pas d'accord » ne l'est
    // pas. Jamais effacé : il reste jugé même si je change d'avis.
    final avis = [
      for (final i in envoi.vues)
        {'restaurant_id': restaurantId, 'info': i.name, 'oui': true},
      for (final i in envoi.contre)
        {'restaurant_id': restaurantId, 'info': i.name, 'oui': false},
    ];
    if (avis.isNotEmpty) {
      await _client
          .from('avis_infos')
          .upsert(
            avis,
            onConflict: 'restaurant_id,auteur_id,info,oui,annee',
            ignoreDuplicates: true,
          );
    }
    await _client.from('infos_restaurants').upsert({
      'restaurant_id': restaurantId,
      'auteur_id': _monId,
      'prix': envoi.prix,
      'montrees': [for (final i in envoi.montrees) i.name],
      'vues': [for (final i in envoi.vues) i.name],
      'contre': [for (final i in envoi.contre) i.name],
      'repondu_le': jour,
    }, onConflict: 'restaurant_id,auteur_id');
  }

  @override
  Future<void> proposer(
    String restaurantId, {
    required List<String> a,
    required QuandProposition quand,
  }) async {
    if (a.isEmpty) return;
    final propositions = await _client
        .from('propositions_restaurant')
        .insert([
          for (final id in a.toSet())
            {
              'destinataire_id': id,
              'restaurant_id': restaurantId,
              'quand': quand.valeur,
            },
        ])
        .select('id');
    prevenir(_client, {
      'evenement': 'proposition',
      'propositions': [for (final p in propositions) p['id']],
    });
  }

  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'classement_restaurant',
      params: {'p_restaurant': restaurantId},
    );
    return [
      for (final l in lignes.cast<Map<String, dynamic>>())
        PlaceRestaurant(
          personneId: l['personne'] as String,
          moi: l['personne'] == _monId,
          rang: l['rang'] as int,
          jusqua: l['jusqua'] as int,
          total: l['total'] as int,
        ),
    ];
  }

  @override
  Future<Decouverte?> decouverte(String restaurantId) async {
    final lignes = await _client.rpc<List<dynamic>>(
      'decouverte_restaurant',
      params: {'p_restaurant': restaurantId},
    );
    final l = lignes.cast<Map<String, dynamic>>().firstOrNull;
    if (l == null) return null;
    final auteur = l['auteur'] as String?;
    return Decouverte(
      annee: l['annee'] as int,
      mois: l['mois'] as int?,
      personneId: auteur,
      moi: auteur != null && auteur == _monId,
      pseudo: l['pseudo'] as String?,
      photoUrl: urlPhotoProfil(
        _client,
        l['photo_url'] as String?,
        miniature: true,
      ),
    );
  }

  /// Tous les restaurants de mes abonnements (des centaines de lignes),
  /// pour comparer celui qu'on regarde : lus une fois, puis gardés
  /// [_dureeChiffres], au lieu d'une fois par fiche ouverte.
  ({String de, DateTime le, Future<List<ChiffresRestaurant>> lecture})?
  _chiffres;
  static const _dureeChiffres = Duration(minutes: 10);

  @override
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements() {
    final connus = _chiffres;
    final maintenant = DateTime.now();
    if (connus != null &&
        connus.de == _monId &&
        maintenant.difference(connus.le) < _dureeChiffres) {
      return connus.lecture;
    }
    final lecture = _lireChiffres();
    final lus = (de: _monId, le: maintenant, lecture: lecture);
    _chiffres = lus;
    // Un échec ne se garde pas : la fiche suivante redemande.
    lecture.then<void>(
      (_) {},
      onError: (Object _) {
        if (identical(_chiffres?.lecture, lecture)) _chiffres = null;
      },
    );
    return lecture;
  }

  Future<List<ChiffresRestaurant>> _lireChiffres() async {
    final lignes = await _client.rpc<List<dynamic>>(
      'restaurants_de_mes_abonnements',
    );
    return [
      for (final l in lignes.cast<Map<String, dynamic>>())
        ChiffresRestaurant(
          restaurantId: l['restaurant'] as String,
          venus: l['venus'] as int,
          revenus: l['revenus'] as int,
          ressentis: [
            for (final r in (l['ressentis'] as List<dynamic>? ?? const []))
              r as String,
          ],
        ),
    ];
  }
}
