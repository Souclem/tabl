import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config_oauth.dart';
import '../notifications/notifications_systeme.dart';
import '../social/photo_profil.dart';
import 'auth_service.dart';
import 'memoire_compte.dart';
import 'message_erreur_auth.dart';
import 'utilisateur.dart';

import '../../l10n/textes.dart';

/// Authentification adossée à Supabase.
///
/// Supabase gère les comptes (`auth.users`) ; nous gérons le profil public
/// (`public.profils`), qui porte le pseudo.
class AuthServiceSupabase implements AuthService {
  AuthServiceSupabase(this._client, {MemoireCompte? memoire})
    : _memoire = memoire ?? MemoireComptePreferences() {
    // Une session finie (ici ou ailleurs) : le compte n'est plus retenu.
    _client.auth.onAuthStateChange.listen((etat) {
      if (etat.event == AuthChangeEvent.signedOut) {
        unawaited(_memoire.oublier());
      }
    });
  }

  final SupabaseClient _client;

  /// Le compte connecté, retenu pour ouvrir l'app sans attendre le réseau.
  final MemoireCompte _memoire;

  Utilisateur _retenu(Utilisateur utilisateur) {
    unawaited(_memoire.retenir(utilisateur));
    return utilisateur;
  }

  /// Quand l'utilisateur a lui-même mis fin à sa session ici : la fin de
  /// session qui suit n'est pas « perdue ».
  DateTime? _finVoulueLe;

  @override
  late final Stream<void> sessionPerdue = _client.auth.onAuthStateChange
      .where((etat) => etat.event == AuthChangeEvent.signedOut)
      .where((_) {
        final voulue = _finVoulueLe;
        return voulue == null ||
            DateTime.now().difference(voulue) > const Duration(seconds: 30);
      })
      .map((_) {});

  /// Code d'erreur Postgres pour une violation de contrainte d'unicité.
  static const String _codeDoublon = '23505';

  @override
  Future<Utilisateur> connexion({
    required String email,
    required String motDePasse,
  }) async {
    final AuthResponse reponse;
    try {
      reponse = await _client.auth.signInWithPassword(
        email: email,
        password: motDePasse,
      );
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }

    final compte = reponse.user;
    if (compte == null) {
      throw ErreurAuth(tr.connexionImpossibleReessayez);
    }
    return _profilDe(compte);
  }

  @override
  Future<Utilisateur?> utilisateurConnecte() async {
    final compte = _client.auth.currentSession?.user;
    if (compte == null) return null;
    return ouvrirCompte(
      id: compte.id,
      email: compte.email ?? '',
      pseudoDeSecours: compte.userMetadata?['pseudo'] as String?,
      memoire: _memoire,
      lireProfil: () => _profilDe(compte),
      fermerSession: () => _client.auth.signOut(),
      estDefinitif: _refusDefinitif,
    );
  }

  /// La base refuse pour de bon : le profil est introuvable et ne peut
  /// pas être recréé. Une panne passagère du serveur, un jeton échu ne
  /// ferment pas la session (une session révoquée, Supabase la ferme
  /// lui-même).
  static bool _refusDefinitif(Object erreur) => erreur is ErreurAuth;

  @override
  Future<ResultatInscription> inscription({
    required String email,
    required String motDePasse,
    required String pseudo,
  }) async {
    final AuthResponse reponse;
    try {
      reponse = await _client.auth.signUp(
        email: email,
        password: motDePasse,
        // Conservé sur le compte : si la création du profil échoue,
        // le pseudo choisi n'est pas perdu.
        data: {'pseudo': pseudo},
      );
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }

    final compte = reponse.user;
    if (compte == null) {
      throw ErreurAuth(tr.creationDuCompteImpossibleReessayez);
    }
    // L'adresse a déjà un compte : pour ne pas le révéler à n'importe
    // qui, Supabase répond comme à une inscription, mais sans identité
    // ni e-mail envoyé. Attendre une confirmation serait sans fin.
    if (compte.identities?.isEmpty ?? false) {
      throw ErreurAuth(tr.unCompteExisteDejaAvec);
    }

    // Sans session, l'utilisateur doit d'abord confirmer son e-mail :
    // les règles d'accès bloqueraient l'écriture du profil. Elle se fera
    // à la première connexion réussie (voir _profilDe).
    if (reponse.session == null) {
      return const InscriptionEnAttenteConfirmation();
    }

    await _creerProfil(
      id: compte.id,
      pseudo: pseudo,
      messageDoublon: tr.cePseudoEstDejaPris,
    );

    return InscriptionReussie(
      _retenu(
        Utilisateur(
          id: compte.id,
          email: compte.email ?? email,
          pseudo: pseudo,
        ),
      ),
    );
  }

  @override
  Future<void> envoyerCodeMotDePasse(String email) async {
    try {
      // Le code (`{{ .Token }}`) est dans le modèle d'e-mail « Reset
      // Password » du dashboard : pas de lien à ouvrir dans l'app, qui
      // n'a pas de liens profonds.
      await _client.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }
  }

  @override
  Future<Utilisateur> changerMotDePasseAvecCode({
    required String email,
    required String code,
    required String nouveauMotDePasse,
  }) async {
    User? compte;
    try {
      // Le code ne sert qu'une fois : déjà accepté (le nouveau mot de
      // passe avait été refusé, trop simple ou identique à l'ancien), la
      // session qu'il a ouverte suffit pour réessayer.
      final dejaVerifie = _client.auth.currentUser;
      if (dejaVerifie != null &&
          dejaVerifie.email?.toLowerCase() == email.toLowerCase()) {
        compte = dejaVerifie;
      } else {
        final reponse = await _client.auth.verifyOTP(
          email: email,
          token: code,
          type: OtpType.recovery,
        );
        compte = reponse.user;
      }
      if (compte == null) throw ErreurAuth(tr.codeFauxOuExpire);
      await _client.auth.updateUser(
        UserAttributes(password: nouveauMotDePasse),
      );
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }
    return _profilDe(compte);
  }

  @override
  Future<ResultatConnexionOAuth?> connexionApple() async {
    final rawNonce = _genererNonce();
    final nonceHache = sha256.convert(utf8.encode(rawNonce)).toString();

    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: nonceHache,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw ErreurAuth(tr.connexionAvecAppleImpossibleReessayez);
    }

    final identityToken = credential.identityToken;
    if (identityToken == null) {
      throw ErreurAuth(tr.connexionAvecAppleImpossibleReessayez);
    }

    final AuthResponse reponse;
    try {
      reponse = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: identityToken,
        nonce: rawNonce,
      );
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }

    final compte = reponse.user;
    if (compte == null) {
      throw ErreurAuth(tr.connexionAvecAppleImpossibleReessayez);
    }
    return _resultatConnexionOAuth(compte);
  }

  @override
  Future<ResultatConnexionOAuth?> connexionGoogle() async {
    final googleSignIn = GoogleSignIn.instance;
    await googleSignIn.initialize(
      clientId: ConfigOAuth.googleClientIdIOS,
      serverClientId: ConfigOAuth.googleClientIdWeb,
    );

    final GoogleSignInAccount compteGoogle;
    try {
      compteGoogle = await googleSignIn.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ErreurAuth(tr.connexionAvecGoogleImpossibleReessayez);
    }

    final idToken = compteGoogle.authentication.idToken;
    if (idToken == null) {
      throw ErreurAuth(tr.connexionAvecGoogleImpossibleReessayez);
    }

    final AuthResponse reponse;
    try {
      reponse = await _client.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on AuthException catch (e) {
      throw ErreurAuth(_messageLisible(e));
    }

    final compte = reponse.user;
    if (compte == null) {
      throw ErreurAuth(tr.connexionAvecGoogleImpossibleReessayez);
    }
    return _resultatConnexionOAuth(compte);
  }

  @override
  Future<Utilisateur> completerProfil({
    required String id,
    required String email,
    required String pseudo,
  }) async {
    await _creerProfil(
      id: id,
      pseudo: pseudo,
      messageDoublon: tr.cePseudoEstDejaPris,
    );
    return _retenu(Utilisateur(id: id, email: email, pseudo: pseudo));
  }

  @override
  Future<void> deconnexion() async {
    // Tant qu'on est encore connecté : la ligne de l'appareil est à moi.
    await oublierCetAppareil(_client);
    _finVoulueLe = DateTime.now();
    await _memoire.oublier();
    await _client.auth.signOut();
  }

  @override
  Future<void> supprimerCompte() async {
    // Seule la fonction Edge a le droit de supprimer un compte ; elle
    // lève une `FunctionException` si elle n'a pas abouti.
    await _client.functions.invoke('supprimer-compte');
    _finVoulueLe = DateTime.now();
    try {
      await _client.auth.signOut();
    } catch (e) {
      // Le compte n'existe plus : le serveur peut refuser de fermer une
      // session déjà caduque. La session locale, elle, est effacée.
      debugPrint('AuthService: déconnexion après suppression : $e');
    }
  }

  /// Chaîne aléatoire servant de nonce brut pour Sign in with Apple (sa
  /// version hachée en SHA-256 est envoyée à Apple ; la version brute, à
  /// Supabase, qui vérifie que les deux correspondent — protection contre
  /// le rejeu d'un identityToken intercepté).
  String _genererNonce([int longueur = 32]) {
    const caracteres =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._';
    final aleatoire = Random.secure();
    return List.generate(
      longueur,
      (_) => caracteres[aleatoire.nextInt(caracteres.length)],
    ).join();
  }

  /// Ligne `profils` d'un compte, ou `null` si elle n'existe pas encore.
  Future<Map<String, dynamic>?> _ligneProfil(String id) {
    return _client
        .from('profils')
        .select('pseudo, photo_url')
        .eq('id', id)
        .maybeSingle();
  }

  /// Récupère le profil associé à un compte.
  ///
  /// Un compte sans profil est possible : la création se fait en deux
  /// temps (voir [inscription]). On répare alors le trou avec le pseudo
  /// mémorisé sur le compte, plutôt que de bloquer la connexion.
  Future<Utilisateur> _profilDe(User compte) async {
    final ligne = await _ligneProfil(compte.id);

    if (ligne != null) {
      return _retenu(
        Utilisateur(
          id: compte.id,
          email: compte.email ?? '',
          pseudo: ligne['pseudo'] as String,
          photoUrl: urlPhotoProfil(_client, ligne['photo_url'] as String?),
        ),
      );
    }

    final pseudoMemorise = compte.userMetadata?['pseudo'] as String?;
    if (pseudoMemorise == null) {
      throw ErreurAuth(tr.profilIntrouvableContacteLeSupport);
    }

    // Le pseudo choisi à l'inscription a pu être pris par quelqu'un
    // d'autre entre-temps (le compte, lui, existe déjà : confirmé par
    // Supabase) — d'où un message différent de celui de l'inscription.
    await _creerProfil(
      id: compte.id,
      pseudo: pseudoMemorise,
      messageDoublon: tr.cePseudoEstDejaPrisContacte,
    );
    return _retenu(
      Utilisateur(
        id: compte.id,
        email: compte.email ?? '',
        pseudo: pseudoMemorise,
      ),
    );
  }

  /// Variante de [_profilDe] pour les connexions Apple/Google : un compte
  /// sans profil n'y est pas une erreur (il n'y a pas de pseudo mémorisé
  /// possible, contrairement à l'inscription par e-mail) mais le signal
  /// qu'il faut demander un pseudo avant de continuer.
  Future<ResultatConnexionOAuth> _resultatConnexionOAuth(User compte) async {
    final ligne = await _ligneProfil(compte.id);
    if (ligne == null) {
      return ProfilAConfigurer(id: compte.id, email: compte.email ?? '');
    }
    return ConnexionOAuthReussie(
      _retenu(
        Utilisateur(
          id: compte.id,
          email: compte.email ?? '',
          pseudo: ligne['pseudo'] as String,
          photoUrl: urlPhotoProfil(_client, ligne['photo_url'] as String?),
        ),
      ),
    );
  }

  /// Crée la ligne `profils` d'un compte. Lance [ErreurAuth] avec
  /// [messageDoublon] si le pseudo est déjà pris par quelqu'un d'autre.
  Future<void> _creerProfil({
    required String id,
    required String pseudo,
    required String messageDoublon,
  }) async {
    try {
      await _client.from('profils').insert({'id': id, 'pseudo': pseudo});
    } on PostgrestException catch (e) {
      if (e.code == _codeDoublon) {
        throw ErreurAuth(messageDoublon);
      }
      rethrow;
    }
  }

  /// Ce qu'on affiche d'un refus de Supabase ; l'original, en anglais,
  /// part dans les journaux pour comprendre ce qui s'est passé.
  String _messageLisible(AuthException e) {
    debugPrint('AuthService: ${e.statusCode} ${e.code} ${e.message}');
    return messageErreurAuth(code: e.code, message: e.message);
  }
}
