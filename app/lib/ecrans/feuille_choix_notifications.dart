import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// Réglages › Notifications : une famille par ligne, reçue ou coupée. Le
/// choix suit le compte (tous ses téléphones) ; la fonction `notifier`
/// n'envoie plus une famille coupée. Un interrupteur répond tout de
/// suite ; si l'enregistrement échoue, il revient et le dit.
class FeuilleChoixNotifications extends StatefulWidget {
  const FeuilleChoixNotifications({super.key, required this.choix});

  final ChoixNotifications choix;

  @override
  State<FeuilleChoixNotifications> createState() =>
      _FeuilleChoixNotificationsState();
}

class _FeuilleChoixNotificationsState extends State<FeuilleChoixNotifications> {
  Set<FamilleNotification>? _coupees;
  bool _erreur = false;

  /// Un enregistrement part : les autres interrupteurs attendent (deux
  /// envois croisés pouvaient laisser la base dans l'ancien état).
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    _lire();
  }

  Future<void> _lire() async {
    setState(() => _erreur = false);
    try {
      final coupees = await widget.choix.coupees();
      if (mounted) setState(() => _coupees = coupees);
    } catch (_) {
      if (mounted) setState(() => _erreur = true);
    }
  }

  Future<void> _changer(FamilleNotification famille, bool recue) async {
    final avant = _coupees;
    if (avant == null || _enregistrement) return;
    final apres = {...avant};
    recue ? apres.remove(famille) : apres.add(famille);
    setState(() {
      _coupees = apres;
      _enregistrement = true;
    });
    try {
      await widget.choix.couper(apres);
    } catch (_) {
      if (!mounted) return;
      setState(() => _coupees = avant);
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _enregistrement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final coupees = _coupees;
    return ColoredBox(
      color: c.fond,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
                child: TablPoigneeFeuille(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  TablTokens.espaceS,
                  TablTokens.margeFeuille,
                  TablTokens.espaceXs,
                ),
                child: Text(tr.notifications, style: c.titreEcran),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TablTokens.margeFeuille,
                ),
                child: Text(
                  tr.notificationsChoixDetail,
                  style: c.detail.copyWith(color: c.texteDetail),
                ),
              ),
              if (_erreur)
                Padding(
                  padding: const EdgeInsets.all(TablTokens.margeFeuille),
                  child: Column(
                    children: [
                      Text(
                        messageErreurGenerique,
                        textAlign: TextAlign.center,
                        style: c.corps.copyWith(color: c.texteDetail),
                      ),
                      const SizedBox(height: TablTokens.espaceM),
                      TablBouton(
                        secondaire: true,
                        libelle: tr.reessayer,
                        onPresse: _lire,
                      ),
                    ],
                  ),
                )
              else
                // Avant la réponse, les lignes estompées à leur place.
                AnimatedOpacity(
                  opacity: coupees == null ? 0.4 : 1,
                  duration: TablTokens.duree,
                  child: IgnorePointer(
                    ignoring: coupees == null,
                    child: TablGroupeReglages(
                      lignes: [
                        for (final famille in FamilleNotification.values)
                          TablLigneFeuille(
                            libelle: famille.libelle,
                            detail: famille.detail,
                            fin: TablInterrupteur(
                              valeur: !(coupees?.contains(famille) ?? false),
                              libelle: famille.libelle,
                              onChange: (recue) => _changer(famille, recue),
                            ),
                            onPresse: () => _changer(
                              famille,
                              coupees?.contains(famille) ?? false,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: TablTokens.espaceM),
            ],
          ),
        ),
      ),
    );
  }
}
