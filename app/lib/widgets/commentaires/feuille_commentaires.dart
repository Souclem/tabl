import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../apparition.dart';
import '../chargement.dart';
import '../feuille_menu.dart';
import 'fil_commentaire.dart';

import '../../l10n/textes.dart';

/// Les commentaires d'un moment dans une feuille qui monte par-dessus
/// l'écran, comme sur Instagram : la poignée et le titre en haut, les
/// fils qui défilent, le champ en bas, au-dessus du clavier. On la tire
/// vers le haut pour lire plus, vers le bas pour la fermer.
///
/// Pendant le chargement, quatre lignes grises ; les commentaires
/// arrivent ensuite en cascade.
///
/// Composant pur : [controleurDefilement] vient de la feuille qui
/// l'accueille (c'est lui qui la fait suivre le doigt), les fils
/// arrivent prêts à afficher.
class TablFeuilleCommentaires extends StatefulWidget {
  const TablFeuilleCommentaires({
    super.key,
    required this.titre,
    required this.fils,
    required this.saisie,
    this.controleurDefilement,
  });

  /// "3 commentaires".
  final String titre;

  /// `null` pendant le chargement.
  final List<FilAffiche>? fils;

  /// Voir `TablSaisieCommentaire`.
  final Widget saisie;
  final ScrollController? controleurDefilement;

  @override
  State<TablFeuilleCommentaires> createState() =>
      _TablFeuilleCommentairesState();
}

class _TablFeuilleCommentairesState extends State<TablFeuilleCommentaires> {
  /// Les lignes grises ont été montrées : les commentaires arrivent en
  /// cascade, une seule fois.
  bool _attendus = false;
  bool _cascade = false;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final fils = widget.fils;
    if (fils == null) {
      _attendus = true;
    } else if (_attendus) {
      _attendus = false;
      _cascade = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _cascade = false);
    }
    return Column(
      children: [
        Expanded(
          child: CustomScrollView(
            controller: widget.controleurDefilement,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              // Dans le défilement : tirer l'en-tête tire la feuille.
              SliverPersistentHeader(
                pinned: true,
                delegate: _EnTete(titre: widget.titre),
              ),
              if (fils == null)
                const SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                    TablTokens.espaceS,
                    TablTokens.espaceM,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: TablSqueletteCommentaires(),
                  ),
                )
              else if (fils.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(TablTokens.espaceL),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr.aucunCommentairePourLInstant,
                            style: c.lieuPhoto,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: TablTokens.espaceS),
                          Text(tr.lancezLaConversation, style: c.detail),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                    TablTokens.espaceS,
                    TablTokens.espaceM,
                  ),
                  sliver: SliverList.builder(
                    itemCount: fils.length,
                    itemBuilder: (_, i) => TablApparition(
                      anime: _cascade && i < 4,
                      retard: Duration(milliseconds: 50 * i),
                      duree: const Duration(milliseconds: 450),
                      montee: 10,
                      child: TablFilCommentaire(fil: fils[i]),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: c.bordFin),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.espaceM,
              TablTokens.espaceS,
              TablTokens.espaceM,
              TablTokens.espaceS,
            ),
            child: widget.saisie,
          ),
        ),
      ],
    );
  }
}

class _EnTete extends SliverPersistentHeaderDelegate {
  const _EnTete({required this.titre});

  final String titre;

  static const _hauteur = 58.0;

  @override
  double get minExtent => _hauteur;

  @override
  double get maxExtent => _hauteur;

  @override
  bool shouldRebuild(_EnTete ancien) => ancien.titre != titre;

  @override
  Widget build(BuildContext context, double decalage, bool recouvre) {
    final c = TablCouleurs.of(context);
    return ColoredBox(
      color: c.plein,
      child: Column(
        children: [
          const SizedBox(height: 10),
          const TablPoigneeFeuille(),
          const SizedBox(height: 12),
          Text(titre, style: c.nom),
          const Spacer(),
          if (recouvre || decalage > 0) Divider(height: 1, color: c.bordFin),
        ],
      ),
    );
  }
}
