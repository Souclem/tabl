import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import 'carte_en_avant.dart';

/// Une autre adresse de la liste ouverte : un carré, le même dessin que
/// l'adresse en avant ([TablCarteEnAvant]) en plus petit — le nom, la
/// cuisine et la distance, les visages et leur nombre, la note —, avec un
/// seul bouton, Garder. La toucher la fait passer en avant, où sont les
/// autres.
///
/// Composant pur : tout arrive prêt à afficher.
class TablTuileLieu extends StatelessWidget {
  const TablTuileLieu({
    super.key,
    required this.nom,
    required this.detail,
    required this.qui,
    required this.onPresse,
    required this.onEnvie,
    this.visages = const [],
    this.onVisage,
    this.note,
    this.envie = false,
    this.etendu = false,
  });

  final String nom;

  /// "Japonais · 50 m".
  final String detail;

  /// Trois au plus, puis combien ils sont ("12 proches").
  final List<({String pseudo, String? photoUrl})> visages;

  /// Une tête touchée, par sa place dans [visages] : son profil.
  final ValueChanged<int>? onVisage;
  final String qui;

  /// "4,0" ; `null` : pas de note.
  final String? note;
  final bool envie;

  /// Du réseau étendu : le papier nu, seulement cerclé.
  final bool etendu;
  final VoidCallback onPresse;
  final VoidCallback onEnvie;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    final fond = etendu ? a.fond : a.pastille;
    final note = this.note;
    return AspectRatio(
      aspectRatio: 1,
      child: Semantics(
        container: true,
        button: true,
        child: GestureDetector(
          onTap: onPresse,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fond,
              borderRadius: BorderRadius.circular(TablApercuCarte.arrondiTuile),
              border: etendu ? Border.all(color: a.pastille, width: 1.5) : null,
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.15,
              child: Padding(
                padding: const EdgeInsets.all(TablApercuCarte.rembourrageTuile),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              nom,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: a.nomTuile,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: a.detailTuile,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: TablApercuCarte.visageTuile,
                      child: Row(
                        children: [
                          if (visages.isNotEmpty) ...[
                            TablVisagesApercu(
                              visages: visages,
                              taille: TablApercuCarte.visageTuile,
                              anneau: fond,
                              onPresse: onVisage,
                            ),
                            const SizedBox(width: 7),
                          ],
                          Expanded(
                            child: Text(
                              qui,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: a.quiTuile,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: TablApercuCarte.boutonTuile,
                      child: Row(
                        children: [
                          Expanded(
                            child: note == null
                                ? const SizedBox.shrink()
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: TablNoteSurCinq(
                                      note: note,
                                      style: a.noteTuile,
                                      styleSurCinq: a.surCinqTuile,
                                    ),
                                  ),
                          ),
                          TablBoutonGarderApercu(
                            gardee: envie,
                            onPresse: onEnvie,
                            taille: TablApercuCarte.boutonTuile,
                            tailleIcone: 19,
                            fond: etendu ? a.pastille : a.fond,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
