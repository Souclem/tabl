import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'memoire_reseau.dart';
import 'souvenirs/suivi_publication.dart' show estErreurReseau;

/// Pour essayer l'app sans réseau, en debug seulement :
/// `flutter run --dart-define=TABL_SANS_RESEAU=true` ; chaque requête vers
/// la base échoue alors comme une coupure (les photos aussi, voir
/// `ImageEnCache`).
const essaiSansReseau = kDebugMode && bool.fromEnvironment('TABL_SANS_RESEAU');

/// Le client HTTP de Supabase, avec un délai pour chaque requête : sur un
/// réseau qui ne répond plus (Wi-Fi d'hôtel, tunnel), une requête échoue
/// au lieu de laisser une roue tourner sans fin ; l'écran le dit, et l'on
/// peut réessayer. L'erreur est une `ClientException`, comme une coupure :
/// une publication hors ligne attend alors le réseau (`estErreurReseau`).
///
/// Avec une [memoire], chaque lecture de la base qui aboutit y est gardée
/// (voir [cleDeLecture]) ; quand le réseau manque, la dernière réponse
/// gardée est rendue à la place de l'erreur : l'écran montre ce qu'on a
/// vu dernièrement, comme Instagram. [etat] suit le réseau (« Aucune
/// connexion internet ») ; tant qu'il manque, une lecture déjà gardée
/// n'attend plus que [lectureSansReseau] avant de la ressortir.
class ClientAvecDelai extends http.BaseClient {
  ClientAvecDelai({
    http.Client? interieur,
    this.lecture = const Duration(seconds: 30),
    this.fonction = const Duration(seconds: 90),
    this.envoiFichier = const Duration(minutes: 5),
    this.lectureSansReseau = const Duration(seconds: 6),
    this.memoire,
    this.etat,
  }) : _interieur = interieur ?? http.Client();

  final http.Client _interieur;

  /// Une lecture, une écriture en base, la connexion.
  final Duration lecture;

  /// Une fonction Edge (supprimer un compte, l'IA…).
  final Duration fonction;

  /// Une photo ou une vidéo qui part (un Instant peut peser lourd).
  final Duration envoiFichier;

  /// Une lecture déjà gardée, quand le réseau manquait à la précédente.
  final Duration lectureSansReseau;

  /// Les lectures gardées ; `null` : rien n'est gardé (les tests).
  final MemoireReseau? memoire;

  /// Le réseau répond-il ? `null` : personne ne suit.
  final EtatReseau? etat;

  Duration delaiPour(http.BaseRequest requete) {
    final chemin = requete.url.path;
    if (chemin.contains('/functions/v1/')) return fonction;
    final fichier =
        chemin.contains('/storage/v1/object/') &&
        !chemin.contains('/storage/v1/object/sign') &&
        !chemin.contains('/storage/v1/object/list') &&
        requete.method != 'GET';
    return fichier ? envoiFichier : lecture;
  }

  /// Une ligne ajoutée, changée ou retirée dans la base (une fonction de la
  /// base est une lecture, à part l'enregistrement du téléphone).
  static bool _ecritUneTable(http.BaseRequest requete) {
    final chemin = requete.url.path;
    return chemin.contains('/rest/v1/') &&
        !chemin.contains('/rest/v1/rpc/') &&
        requete.method != 'GET' &&
        requete.method != 'HEAD';
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest requete) async {
    final memoire = this.memoire;
    final cle = memoire == null ? null : cleDeLecture(requete);
    var delai = delaiPour(requete);
    if (cle != null &&
        (etat?.sansReseau.value ?? false) &&
        delai > lectureSansReseau &&
        await memoire!.connait(cle)) {
      delai = lectureSansReseau;
    }
    try {
      if (essaiSansReseau) {
        throw http.ClientException(
          'SocketException: essai sans réseau',
          requete.url,
        );
      }
      final reponse = await _interieur
          .send(requete)
          .timeout(
            delai,
            onTimeout: () => throw http.ClientException(
              'Pas de réponse après ${delai.inSeconds} s',
              requete.url,
            ),
          );
      etat?.reussite();
      if (_ecritUneTable(requete)) etat?.ecriture();
      final statut = reponse.statusCode;
      if (cle == null || (statut != 200 && statut != 206)) return reponse;
      final corps = await reponse.stream.toBytes();
      unawaited(
        memoire!.garder(
          cle,
          ReponseGardee(
            statut: statut,
            entetes: reponse.headers,
            corps: corps,
            lueLe: memoire.maintenant(),
          ),
        ),
      );
      return http.StreamedResponse(
        Stream.value(corps),
        statut,
        contentLength: corps.length,
        request: reponse.request,
        headers: reponse.headers,
        isRedirect: reponse.isRedirect,
        persistentConnection: reponse.persistentConnection,
        reasonPhrase: reponse.reasonPhrase,
      );
    } catch (e) {
      if (!estErreurReseau(e)) rethrow;
      etat?.echec();
      final gardee = cle == null ? null : await memoire!.lire(cle);
      if (gardee == null) rethrow;
      return gardee.enReponse(requete);
    }
  }

  @override
  void close() => _interieur.close();
}
