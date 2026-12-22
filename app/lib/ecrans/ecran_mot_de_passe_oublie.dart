import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_principal.dart';
import '../navigation/fournisseur_services.dart';

import '../l10n/textes.dart';

/// « Mot de passe oublié ? » : l'adresse e-mail, puis le code reçu et le
/// nouveau mot de passe, sur le même écran. Un code plutôt qu'un lien :
/// l'app n'a pas de liens profonds, et le code se tape sur le téléphone
/// où l'on est. Une fois changé, la session est ouverte.
class EcranMotDePasseOublie extends StatefulWidget {
  const EcranMotDePasseOublie({super.key, this.email = ''});

  /// L'adresse déjà tapée sur l'écran de connexion.
  final String email;

  @override
  State<EcranMotDePasseOublie> createState() => _EcranMotDePasseOublieState();
}

class _EcranMotDePasseOublieState extends State<EcranMotDePasseOublie> {
  AuthService get _auth => FournisseurServices.of(context).auth;

  late final _email = TextEditingController(text: widget.email.trim());
  final _code = TextEditingController();
  final _motDePasse = TextEditingController();

  String? _erreurEmail;
  String? _erreurCode;
  String? _erreurMotDePasse;
  bool _motDePasseVisible = false;
  bool _enCours = false;

  /// L'adresse à laquelle le code est parti : la seconde étape.
  String? _codeEnvoyeA;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _envoyerCode({bool renvoi = false}) async {
    if (_enCours) return;
    final email = _email.text.trim();
    final erreur = Validation.email(email);
    setState(() => _erreurEmail = erreur);
    if (erreur != null) return;

    setState(() => _enCours = true);
    try {
      await _auth.envoyerCodeMotDePasse(email);
      if (!mounted) return;
      setState(() => _codeEnvoyeA = email);
      if (renvoi) afficherMessage(context, tr.codeRenvoye);
    } on ErreurAuth catch (e) {
      if (mounted) afficherErreur(context, e.message);
    } catch (_) {
      if (mounted) afficherErreur(context);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _changer() async {
    final email = _codeEnvoyeA;
    if (_enCours || email == null) return;
    final code = _code.text.replaceAll(' ', '');
    final erreurCode = Validation.codeEmail(code);
    final erreurMotDePasse = Validation.motDePasse(_motDePasse.text);
    setState(() {
      _erreurCode = erreurCode;
      _erreurMotDePasse = erreurMotDePasse;
    });
    if (erreurCode != null || erreurMotDePasse != null) return;

    setState(() => _enCours = true);
    try {
      final utilisateur = await _auth.changerMotDePasseAvecCode(
        email: email,
        code: code,
        nouveauMotDePasse: _motDePasse.text,
      );
      if (!mounted) return;
      afficherMessage(context, tr.motDePasseChange);
      Navigator.of(context).pushAndRemoveUntil(
        EcranPrincipal.route(utilisateur: utilisateur),
        (_) => false,
      );
    } on ErreurAuth catch (e) {
      if (mounted) afficherErreur(context, e.message);
    } catch (_) {
      if (mounted) afficherErreur(context);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  void _autreAdresse() => setState(() {
    _codeEnvoyeA = null;
    _code.clear();
    _erreurCode = null;
  });

  @override
  Widget build(BuildContext context) {
    final envoyeA = _codeEnvoyeA;
    return EnveloppeFormulaire(
      titre: tr.nouveauMotDePasse,
      sousTitre: envoyeA == null
          ? tr.recevezUnCodePourChoisir
          : tr.codeEnvoyeSiCompte(envoyeA),
      onRetour: () => Navigator.of(context).maybePop(),
      children: envoyeA == null ? _etapeAdresse() : _etapeCode(),
    );
  }

  List<Widget> _etapeAdresse() => [
    TablChampTexte(
      libelle: tr.eMail,
      controleur: _email,
      longueurMax: null,
      indication: tr.emailExemple,
      erreur: _erreurEmail,
      typeClavier: TextInputType.emailAddress,
      actionClavier: TextInputAction.done,
      iconePrefixe: Icons.mail_outline_rounded,
      actif: !_enCours,
      onChanged: (_) {
        if (_erreurEmail != null) setState(() => _erreurEmail = null);
      },
      onSoumis: (_) => _envoyerCode(),
    ),
    const SizedBox(height: TablTokens.espaceXl),
    TablBouton(
      libelle: tr.recevoirUnCode,
      enCours: _enCours,
      onPresse: _envoyerCode,
    ),
  ];

  List<Widget> _etapeCode() => [
    TablChampTexte(
      libelle: tr.codeRecuParEMail,
      controleur: _code,
      // Six chiffres par défaut, dix au plus, des espaces tolérés.
      longueurMax: 14,
      erreur: _erreurCode,
      typeClavier: TextInputType.number,
      actionClavier: TextInputAction.next,
      iconePrefixe: Icons.pin_outlined,
      actif: !_enCours,
      onChanged: (_) {
        if (_erreurCode != null) setState(() => _erreurCode = null);
      },
    ),
    const SizedBox(height: TablTokens.espaceL),
    TablChampMotDePasse(
      libelle: tr.nouveauMotDePasse,
      controleur: _motDePasse,
      erreur: _erreurMotDePasse,
      visible: _motDePasseVisible,
      onToggleVisible: () =>
          setState(() => _motDePasseVisible = !_motDePasseVisible),
      actif: !_enCours,
      onChanged: (_) {
        if (_erreurMotDePasse != null) {
          setState(() => _erreurMotDePasse = null);
        }
      },
      onSoumis: (_) => _changer(),
    ),
    const SizedBox(height: TablTokens.espaceXl),
    TablBouton(
      libelle: tr.changerLeMotDePasse,
      enCours: _enCours,
      onPresse: _changer,
    ),
    const SizedBox(height: TablTokens.espaceM),
    Center(
      child: TablBoutonTexte(
        libelle: tr.renvoyerLeCode,
        onPresse: _enCours ? null : () => _envoyerCode(renvoi: true),
      ),
    ),
    Center(
      child: TablBoutonTexte(
        libelle: tr.modifierLAdresse,
        discret: true,
        onPresse: _enCours ? null : _autreAdresse,
      ),
    ),
  ];
}
