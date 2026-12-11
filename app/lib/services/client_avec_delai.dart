import 'package:http/http.dart' as http;

/// Le client HTTP de Supabase, avec un délai pour chaque requête : sur un
/// réseau qui ne répond plus (Wi-Fi d'hôtel, tunnel), une requête échoue
/// au lieu de laisser une roue tourner sans fin ; l'écran le dit, et l'on
/// peut réessayer. L'erreur est une `ClientException`, comme une coupure :
/// une publication hors ligne attend alors le réseau (`estErreurReseau`).
class ClientAvecDelai extends http.BaseClient {
  ClientAvecDelai({
    http.Client? interieur,
    this.lecture = const Duration(seconds: 30),
    this.fonction = const Duration(seconds: 90),
    this.envoiFichier = const Duration(minutes: 5),
  }) : _interieur = interieur ?? http.Client();

  final http.Client _interieur;

  /// Une lecture, une écriture en base, la connexion.
  final Duration lecture;

  /// Une fonction Edge (supprimer un compte, l'IA…).
  final Duration fonction;

  /// Une photo ou une vidéo qui part (un Instant peut peser lourd).
  final Duration envoiFichier;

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

  @override
  Future<http.StreamedResponse> send(http.BaseRequest requete) {
    final delai = delaiPour(requete);
    return _interieur
        .send(requete)
        .timeout(
          delai,
          onTimeout: () => throw http.ClientException(
            'Pas de réponse après ${delai.inSeconds} s',
            requete.url,
          ),
        );
  }

  @override
  void close() => _interieur.close();
}
