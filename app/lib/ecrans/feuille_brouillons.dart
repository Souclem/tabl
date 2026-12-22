import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// Le choix fait dans « Brouillons » : le [brouillon] à reprendre.
typedef ChoixBrouillon = ({Brouillon? brouillon});

/// La feuille « Brouillons » (sombre, comme la caméra), ouverte depuis la
/// caméra : les [aReprendre]. La corbeille d'une ligne supprime le
/// brouillon, après confirmation. Rend `null` si la feuille est fermée sans
/// choix.
Future<ChoixBrouillon?> ouvrirFeuilleBrouillons(
  BuildContext context, {
  required BrouillonsLocaux brouillons,
  required List<Brouillon> aReprendre,
  DateTime Function()? maintenant,
}) {
  const c = TablCouleurs.nuit;
  return showModalBottomSheet<ChoixBrouillon>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.fond,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _FeuilleBrouillons(
      brouillons: brouillons,
      aReprendre: aReprendre,
      maintenant: maintenant ?? DateTime.now,
    ),
  );
}

class _FeuilleBrouillons extends StatefulWidget {
  const _FeuilleBrouillons({
    required this.brouillons,
    required this.aReprendre,
    required this.maintenant,
  });

  final BrouillonsLocaux brouillons;
  final List<Brouillon> aReprendre;
  final DateTime Function() maintenant;

  @override
  State<_FeuilleBrouillons> createState() => _FeuilleBrouillonsState();
}

class _FeuilleBrouillonsState extends State<_FeuilleBrouillons> {
  late final _liste = [...widget.aReprendre];

  Future<void> _supprimer(String id) async {
    final brouillon = _liste.firstWhere((b) => b.id == id);
    final confirme = await demanderConfirmation(
      context,
      titre: tr.supprimerCeBrouillon,
      texte: detailSuppressionBrouillon(brouillon),
      action: tr.supprimer,
      destructive: true,
    );
    if (confirme != true || !mounted) return;
    try {
      await widget.brouillons.supprimerBrouillon(id);
    } catch (e) {
      debugPrint('FeuilleBrouillons: suppression : $e');
      if (mounted) afficherErreur(context);
      return;
    }
    if (mounted) setState(() => _liste.removeWhere((b) => b.id == id));
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final maintenant = widget.maintenant();
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 14),
              child: TablPoigneeFeuille(couleur: c.texteEteint),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: Text(
                tr.brouillons,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 17,
                  letterSpacing: -0.17,
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 16),
                child: TablListeBrouillons(
                  brouillons: [
                    for (final b in _liste)
                      (
                        id: b.id,
                        image: widget.brouillons.imagePhoto(
                          b.id,
                          b.photos.first.id,
                        ),
                        titre: titreBrouillon(b),
                        detail: detailBrouillon(b, maintenant: maintenant),
                      ),
                  ],
                  libelleSupprimer: tr.supprimerCeBrouillonSeul,
                  onReprendre: (id) => Navigator.of(
                    context,
                  ).pop((brouillon: _liste.firstWhere((b) => b.id == id))),
                  onSupprimer: _supprimer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
