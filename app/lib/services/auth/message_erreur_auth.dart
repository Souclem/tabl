import '../../l10n/textes.dart';

/// Ce que l'on dit d'un refus du serveur d'authentification. Supabase
/// répond en anglais, parfois en termes techniques : on se fie d'abord à
/// son [code] (stable), au texte du [message] seulement pour les
/// réponses qui n'en ont pas. Jamais le message brut : il est en
/// anglais.
String messageErreurAuth({String? code, required String message}) {
  final m = message.toLowerCase();
  bool est(String c, [String? extrait]) =>
      code == c || (extrait != null && m.contains(extrait));

  if (est('invalid_credentials', 'invalid login credentials')) {
    return tr.eMailOuMotDe;
  }
  if (est('email_not_confirmed', 'email not confirmed')) {
    return tr.confirmezDAbordVotreAdresse;
  }
  if (est('user_already_exists', 'already registered') ||
      est('email_exists', 'already exists')) {
    return tr.unCompteExisteDejaAvec;
  }
  // Le code de « Mot de passe oublié » : faux, déjà servi ou trop vieux
  // (« Token has expired or is invalid ») ; avant l'adresse
  // invalide, dont le message dit aussi « is invalid ».
  if (est('otp_expired', 'token has expired') || est('otp_disabled')) {
    return tr.codeFauxOuExpire;
  }
  if (est('email_address_invalid', 'is invalid')) {
    return tr.cetteAdresseEMailN;
  }
  if (est('same_password', 'different from the old')) {
    return tr.choisissezUnAutreMotDePasse;
  }
  if (est('weak_password', 'password should')) {
    return tr.motDePasseTropSimple;
  }
  // L'envoi de l'e-mail de confirmation est refusé : adresse non
  // autorisée par le service d'envoi, trop d'e-mails récents, ou envoi
  // en échec (« Error sending confirmation email », code générique
  // unexpected_failure). Rien que l'utilisateur puisse corriger lui-même.
  if (est('email_address_not_authorized', 'not authorized') ||
      est('over_email_send_rate_limit', 'email rate limit') ||
      m.contains('error sending')) {
    return tr.impossibleDEnvoyerLE;
  }
  if (est('over_request_rate_limit', 'rate limit')) {
    return tr.tropDeTentativesRecentesReessayez;
  }
  if (est('signup_disabled', 'signups not allowed')) {
    return tr.lesInscriptionsSontFermeesPour;
  }
  return tr.connexionImpossiblePourLeMoment;
}
