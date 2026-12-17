import '../../l10n/textes.dart';

/// Règles de validation des formulaires d'authentification.
///
/// Elles vivent dans le métier, pas dans l'UI : décider qu'un mot de passe
/// de 5 caractères est trop court est une décision produit. L'écran se
/// contente d'afficher le message qu'on lui renvoie.
///
/// Convention : chaque fonction renvoie `null` si la valeur est correcte,
/// sinon le message à montrer à l'utilisateur.
class Validation {
  const Validation._();

  /// Longueur minimale d'un mot de passe.
  static const int longueurMinMotDePasse = 8;

  /// L'âge à partir duquel on peut créer un compte (choix du
  /// propriétaire, 2026-12-17 : valable dans toute l'Union européenne
  /// sans accord des parents).
  static const int ageMinimum = 16;

  /// Longueur minimale d'un pseudo.
  static const int longueurMinPseudo = 3;

  static const int longueurMaxPseudo = 20;

  static final RegExp _formatEmail = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  static final RegExp _formatPseudo = RegExp(r'^[a-zA-Z0-9_.-]+$');

  static String? email(String valeur) {
    final v = valeur.trim();
    if (v.isEmpty) return tr.entreTonAdresseEMail;
    if (!_formatEmail.hasMatch(v)) return tr.cetteAdresseEMailN;
    return null;
  }

  static String? motDePasse(String valeur) {
    if (valeur.isEmpty) return tr.entreUnMotDePasse;
    if (valeur.length < longueurMinMotDePasse) {
      return tr.auMoinsLongueurMinMot(longueurMinMotDePasse);
    }
    return null;
  }

  /// Utilisé à la connexion : on vérifie seulement que le champ est rempli.
  /// Rejeter un mot de passe trop court ici renseignerait un attaquant sur
  /// nos règles sans aucun bénéfice.
  static String? motDePasseRempli(String valeur) {
    if (valeur.isEmpty) return tr.entreTonMotDePasse;
    return null;
  }

  /// Le code de « Mot de passe oublié » : des chiffres, six par défaut
  /// (Supabase en permet jusqu'à dix).
  static String? codeEmail(String valeur) {
    final v = valeur.replaceAll(' ', '');
    if (v.isEmpty) return tr.entrezLeCodeRecu;
    if (!_formatCode.hasMatch(v)) return tr.ceCodeNEstPasValide;
    return null;
  }

  static final RegExp _formatCode = RegExp(r'^\d{6,10}$');

  /// La case « J'ai 16 ans ou plus », à l'inscription.
  static String? age({required bool confirme}) =>
      confirme ? null : tr.tablReserveAuxPlusDe(ageMinimum);

  static String? pseudo(String valeur) {
    final v = valeur.trim();
    if (v.isEmpty) return tr.choisisUnPseudo;
    if (v.length < longueurMinPseudo) {
      return tr.auMoinsLongueurMinMot(longueurMinPseudo);
    }
    if (v.length > longueurMaxPseudo) {
      return tr.auPlusLongueurMaxPseudo(longueurMaxPseudo);
    }
    if (!_formatPseudo.hasMatch(v)) {
      return tr.lettresChiffresTiretPointEt;
    }
    return null;
  }

  static String? confirmationMotDePasse(
    String motDePasse,
    String confirmation,
  ) {
    if (confirmation.isEmpty) return tr.confirmeTonMotDePasse;
    if (motDePasse != confirmation) {
      return tr.lesDeuxMotsDePasse;
    }
    return null;
  }
}
