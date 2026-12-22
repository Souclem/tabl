import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_principal.dart';
import '../navigation/fournisseur_services.dart';

import '../l10n/textes.dart';

/// Affiché après un premier login Apple/Google : ces comptes n'ont pas de
/// pseudo (contrairement à l'inscription par e-mail, qui le demande dès le
/// départ). Le compte Supabase existe déjà — il ne manque que le profil
/// public.
class EcranChoixPseudo extends StatefulWidget {
  const EcranChoixPseudo({super.key, required this.id, required this.email});
  final String id;
  final String email;

  @override
  State<EcranChoixPseudo> createState() => _EcranChoixPseudoState();
}

class _EcranChoixPseudoState extends State<EcranChoixPseudo> {
  AuthService get _auth => FournisseurServices.of(context).auth;

  final _pseudo = TextEditingController();

  String? _erreurPseudo;
  String? _erreurAge;
  bool _ageConfirme = false;
  bool _enCours = false;

  @override
  void dispose() {
    _pseudo.dispose();
    super.dispose();
  }

  Future<void> _continuer() async {
    final erreurPseudo = Validation.pseudo(_pseudo.text);
    final erreurAge = Validation.age(confirme: _ageConfirme);
    setState(() {
      _erreurPseudo = erreurPseudo;
      _erreurAge = erreurAge;
    });
    if (erreurPseudo != null || erreurAge != null) return;

    setState(() => _enCours = true);
    try {
      final utilisateur = await _auth.completerProfil(
        id: widget.id,
        email: widget.email,
        pseudo: _pseudo.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(EcranPrincipal.route(utilisateur: utilisateur));
    } on ErreurAuth catch (e) {
      if (!mounted) return;
      afficherErreur(context, e.message);
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EnveloppeFormulaire(
      titre: tr.choisisTonPseudo,
      sousTitre: tr.cEstCommeCaQue,
      children: [
        TablChampTexte(
          libelle: tr.nomDUtilisateur,
          controleur: _pseudo,
          longueurMax: Validation.longueurMaxPseudo,
          indication: 'camille',
          erreur: _erreurPseudo,
          actionClavier: TextInputAction.done,
          iconePrefixe: Icons.person_outline_rounded,
          actif: !_enCours,
          onChanged: (_) {
            if (_erreurPseudo != null) setState(() => _erreurPseudo = null);
          },
          onSoumis: (_) => _continuer(),
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablCaseACocher(
          libelle: tr.jAiAuMoinsAge(Validation.ageMinimum),
          cochee: _ageConfirme,
          erreur: _erreurAge,
          actif: !_enCours,
          onChange: (v) => setState(() {
            _ageConfirme = v;
            _erreurAge = null;
          }),
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablBouton(
          libelle: tr.continuer,
          enCours: _enCours,
          onPresse: _continuer,
        ),
      ],
    );
  }
}
