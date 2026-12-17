import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../boutons.dart';
import '../bulles_personnes.dart';
import '../image_reseau.dart';

import '../../l10n/textes.dart';

/// Une notification : la tête de qui l'a faite (deux têtes pour
/// plusieurs j'aime), la phrase — les noms en gras —, quand, et à droite
/// la vignette du moment concerné ou de quoi répondre à une demande.
/// Une notification nouvelle a un petit point d'accent.
///
/// Composant pur : la phrase arrive en morceaux prêts, les gestes
/// repartent par callbacks. Une tête ou un nom touchés : le profil de la
/// personne ([BullePersonne.onPresse], [onPresseActeur]), pas la
/// notification.
class TablLigneNotification extends StatefulWidget {
  const TablLigneNotification({
    super.key,
    required this.visages,
    required this.phrase,
    required this.quand,
    required this.onPresse,
    this.nouvelle = false,
    this.vignetteUrl,
    this.onAccepter,
    this.onRefuser,
    this.libelleAccepter,
    this.onPresseActeur,
  });

  /// Une ou deux têtes.
  final List<BullePersonne> visages;

  /// Les morceaux de la phrase, les noms en gras ; [personne] : le rang
  /// de qui il nomme.
  final List<({String texte, bool gras, int? personne})> phrase;

  /// Un nom touché dans la phrase : son profil.
  final ValueChanged<int>? onPresseActeur;

  /// "3 h", "hier".
  final String quand;
  final bool nouvelle;

  /// La photo du moment concerné.
  final String? vignetteUrl;
  final VoidCallback onPresse;

  /// Une demande : de quoi y répondre (« Accepter » et « Refuser » pour
  /// un suivi, « Répondre » pour un avis).
  final VoidCallback? onAccepter;
  final VoidCallback? onRefuser;
  final String? libelleAccepter;

  @override
  State<TablLigneNotification> createState() => _TablLigneNotificationState();
}

class _TablLigneNotificationState extends State<TablLigneNotification> {
  /// Un par nom touchable de la phrase.
  final _noms = <int, TapGestureRecognizer>{};

  @override
  void dispose() {
    for (final r in _noms.values) {
      r.dispose();
    }
    super.dispose();
  }

  TapGestureRecognizer? _nomTouche(int? personne) {
    final ouvrir = widget.onPresseActeur;
    if (personne == null || ouvrir == null) return null;
    return (_noms[personne] ??= TapGestureRecognizer())
      ..onTap = () => ouvrir(personne);
  }

  @override
  Widget build(BuildContext context) {
    final visages = widget.visages;
    final phrase = widget.phrase;
    final quand = widget.quand;
    final nouvelle = widget.nouvelle;
    final vignetteUrl = widget.vignetteUrl;
    final onPresse = widget.onPresse;
    final onAccepter = widget.onAccepter;
    final onRefuser = widget.onRefuser;
    final libelleAccepter = widget.libelleAccepter;
    final c = TablCouleurs.of(context);
    final style = c.corps.copyWith(height: 1.35, color: c.texteDoux);
    // « Accepter » et « Refuser » passent sous la phrase : à sa droite, ils
    // la serraient sur quatre lignes de quelques lettres.
    final deuxReponses = onAccepter != null && onRefuser != null;
    final accepter = TablPetitBouton(
      libelle: libelleAccepter ?? tr.accepter,
      plein: true,
      onPresse: onAccepter,
    );
    return InkWell(
      onTap: onPresse,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeEcran,
          vertical: 12,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 46,
              height: 44,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (visages.length > 1)
                    Positioned(
                      left: 12,
                      top: 10,
                      child: TablBullesPersonnes(
                        bulles: [visages[1]],
                        taille: 34,
                      ),
                    ),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: TablBullesPersonnes(
                      bulles: [visages.first],
                      taille: visages.length > 1 ? 34 : 44,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        for (final m in phrase)
                          TextSpan(
                            text: m.texte,
                            style: m.gras
                                ? style.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: c.texte,
                                  )
                                : null,
                            recognizer: _nomTouche(m.personne),
                          ),
                        TextSpan(
                          // La date ne se coupe jamais en deux lignes.
                          text: '  ${quand.replaceAll(' ', '\u00A0')}',
                          style: c.petit.copyWith(color: c.texteDetail),
                        ),
                      ],
                    ),
                    style: style,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (deuxReponses) ...[
                    const SizedBox(height: TablTokens.espaceS),
                    Wrap(
                      spacing: TablTokens.espaceS,
                      runSpacing: TablTokens.espaceS,
                      children: [
                        accepter,
                        TablPetitBouton(
                          libelle: tr.refuser,
                          onPresse: onRefuser,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (nouvelle) ...[
              const SizedBox(width: TablTokens.espaceS),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.accentTexte,
                ),
              ),
            ],
            if (onAccepter != null && !deuxReponses) ...[
              const SizedBox(width: 12),
              accepter,
            ] else if (vignetteUrl != null) ...[
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(TablTokens.arrondiS),
                child: TablImageReseau(
                  vignetteUrl,
                  width: 46,
                  height: 46,
                  erreur: const SizedBox(width: 46, height: 46),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
