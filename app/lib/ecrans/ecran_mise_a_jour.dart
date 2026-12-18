import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';

import '../l10n/textes.dart';

/// Par-dessus toute l'app : vérifie la version minimale au lancement et à
/// chaque retour au premier plan, et pose [EcranMiseAJour] devant les
/// écrans tant que l'app installée est trop ancienne. Les écrans restent
/// dessous, jamais recréés (l'Explorer garde sa carte).
class GardeVersion extends StatefulWidget {
  const GardeVersion({super.key, required this.child});

  final Widget child;

  @override
  State<GardeVersion> createState() => _GardeVersionState();
}

class _GardeVersionState extends State<GardeVersion>
    with WidgetsBindingObserver {
  bool _bloquee = false;
  Uri? _lien;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _verifier());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) _verifier();
  }

  Future<void> _verifier() async {
    if (!mounted) return;
    final version = FournisseurServices.of(context).version;
    final (exigence, installe) = await (
      version.exigence(),
      version.buildInstalle(),
    ).wait;
    if (!mounted) return;
    final bloquee = appBloquee(
      bloqueeAvant: _bloquee,
      buildInstalle: installe,
      exigence: exigence,
    );
    final lien = exigence?.lien ?? _lien;
    if (bloquee == _bloquee && lien == _lien) return;
    setState(() {
      _bloquee = bloquee;
      _lien = lien;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lien = _lien;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_bloquee)
          EcranMiseAJour(
            onMettreAJour: lien == null
                ? null
                : () => FournisseurServices.of(context).version.ouvrir(lien),
          ),
      ],
    );
  }
}

/// Toute l'app derrière : seule la mise à jour reste possible.
class EcranMiseAJour extends StatelessWidget {
  const EcranMiseAJour({super.key, required this.onMettreAJour});

  /// `null` : aucun lien connu, pas de bouton.
  final VoidCallback? onMettreAJour;

  @override
  Widget build(BuildContext context) {
    final action = onMettreAJour;
    return Scaffold(
      body: TablColonne(
        child: Center(
          child: TablEtatVide(
            icone: Icons.system_update_rounded,
            titre: tr.mettezTablAJour,
            texte: tr.cetteVersionNEstPlus,
            action: action == null
                ? null
                : TablBouton(libelle: tr.mettreAJour, onPresse: action),
          ),
        ),
      ),
    );
  }
}
