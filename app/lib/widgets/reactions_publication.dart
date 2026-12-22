import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../theme/etiquette.dart';
import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Le cœur d'un moment, au bout du mot de l'auteur (maquette F, choisie
/// le 2026-12-22, d'après un testeur : « le bouton like n'est peut-être
/// pas assez clair ») : le cœur au trait, puis le nombre de réactions.
/// Un toucher aime ([parDefaut]) ; retoucher le retire. Un appui long
/// ouvre le choix des émojis au-dessus. Quand j'ai réagi, mon émoji
/// remplace le cœur et le nombre passe en braise. L'écran décide : ce
/// composant ne fait que prévenir par [onChoisir] (l'émoji touché ; le
/// mien, pour le retirer).
///
/// Composant pur : tout arrive prêt à afficher.
class TablReactionsPublication extends StatefulWidget {
  const TablReactionsPublication({
    super.key,
    required this.choix,
    required this.parDefaut,
    required this.onChoisir,
    this.maReaction,
    this.emojis = const [],
    this.compte,
  });

  /// Mon émoji ; `null` : je n'ai pas réagi.
  final String? maReaction;

  /// Les émojis qu'on peut donner, dans l'ordre (l'appui long).
  final List<String> choix;

  /// Celui que donne un toucher.
  final String parDefaut;
  final ValueChanged<String> onChoisir;

  /// Les plus donnés, le mien compris, le plus donné d'abord : lus par
  /// VoiceOver avec le nombre.
  final List<String> emojis;

  /// Combien en tout, le mien compris (« 6 ») ; `null` : personne.
  final String? compte;

  @override
  State<TablReactionsPublication> createState() =>
      _TablReactionsPublicationState();
}

class _TablReactionsPublicationState extends State<TablReactionsPublication> {
  final _choixOuvert = OverlayPortalController();

  void _choisir(String emoji) {
    _choixOuvert.hide();
    HapticFeedback.selectionClick();
    widget.onChoisir(emoji);
  }

  /// Le choix, au-dessus de la zone touchée, sans sortir de l'écran.
  Widget _choix(BuildContext context) {
    final cible = this.context.findRenderObject() as RenderBox?;
    if (cible == null || !cible.attached) return const SizedBox.shrink();
    final ecran = MediaQuery.sizeOf(context);
    final haut = cible.localToGlobal(Offset.zero);
    final largeur = _ChoixEmojis.largeurPour(widget.choix.length);
    final centre = haut.dx + cible.size.width / 2;
    final gauche = (centre - largeur / 2).clamp(
      TablTokens.espaceM,
      ecran.width - largeur - TablTokens.espaceM,
    );
    return Stack(
      children: [
        // Toucher à côté referme, sans rien faire d'autre.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _choixOuvert.hide(),
            onPanDown: (_) => _choixOuvert.hide(),
          ),
        ),
        Positioned(
          left: gauche,
          top: haut.dy - _ChoixEmojis.hauteur - 6,
          child: _ChoixEmojis(
            choix: widget.choix,
            maReaction: widget.maReaction,
            origine: (centre - gauche) / largeur,
            onChoisir: _choisir,
          ),
        ),
      ],
    );
  }

  void _ouvrirLeChoix() {
    HapticFeedback.mediumImpact();
    _choixOuvert.show();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final mien = widget.maReaction;
    final compte = widget.compte;
    final contenu = mien == null
        ? Icon(
            Icons.favorite_border_rounded,
            size: TablEtiquette.coeurReaction,
            color: c.texte,
          )
        : Text(
            mien,
            style: const TextStyle(
              fontSize: TablEtiquette.emojiReaction,
              height: 1.1,
            ),
          );
    // Mon émoji arrive d'un petit bond, comme le cœur d'Instagram.
    final reaction = MediaQuery.disableAnimationsOf(context)
        ? contenu
        : TweenAnimationBuilder<double>(
            key: ValueKey(mien),
            tween: Tween(begin: mien == null ? 1 : 0.6, end: 1),
            duration: const Duration(milliseconds: 480),
            curve: Curves.elasticOut,
            builder: (context, echelle, enfant) =>
                Transform.scale(scale: echelle, child: enfant),
            child: contenu,
          );
    return OverlayPortal(
      controller: _choixOuvert,
      overlayChildBuilder: _choix,
      child: Semantics(
        container: true,
        button: true,
        selected: mien != null,
        label: mien == null ? tr.jAime : tr.votreReactionMien(mien),
        value: compte == null ? null : '${widget.emojis.join(' ')} $compte',
        excludeSemantics: true,
        onTap: () => _choisir(mien ?? widget.parDefaut),
        onLongPress: _ouvrirLeChoix,
        // VoiceOver ne propose pas toujours l'appui long : le choix a son
        // action à lui.
        customSemanticsActions: {
          CustomSemanticsAction(label: tr.choisirUnEmoji): _ouvrirLeChoix,
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _choisir(mien ?? widget.parDefaut),
          onLongPress: _ouvrirLeChoix,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 44,
              minHeight: TablEtiquette.hauteurCapsule,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  reaction,
                  if (compte != null) ...[
                    const SizedBox(width: 5),
                    Text(
                      compte,
                      style: mien == null
                          ? TablEtiquette.compte(c)
                          : TablEtiquette.compteFait(c),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le choix des émojis : une capsule blanche au-dessus des réactions,
/// le mien entouré.
class _ChoixEmojis extends StatelessWidget {
  const _ChoixEmojis({
    required this.choix,
    required this.maReaction,
    required this.origine,
    required this.onChoisir,
  });

  final List<String> choix;
  final String? maReaction;

  /// D'où la capsule s'ouvre, de 0 (bord gauche) à 1 (bord droit).
  final double origine;
  final ValueChanged<String> onChoisir;

  static const hauteur = 54.0;
  static const _case = 44.0;
  static const _marge = 5.0;

  /// Le contour, compté dans la largeur : sans lui, il manquait 2 px et
  /// le dernier émoji débordait.
  static const _bord = 1.0;

  static double largeurPour(int nombre) =>
      nombre * _case + 2 * (_marge + _bord);

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final capsule = Material(
      type: MaterialType.transparency,
      child: Container(
        height: hauteur,
        width: largeurPour(choix.length),
        padding: const EdgeInsets.symmetric(horizontal: _marge),
        decoration: BoxDecoration(
          color: c.plein,
          borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
          border: Border.all(color: c.bordFin, width: _bord),
          boxShadow: c.ombreFlottant,
        ),
        child: Row(
          children: [
            for (final emoji in choix)
              Semantics(
                button: true,
                selected: emoji == maReaction,
                label: emoji == maReaction
                    ? tr.retirerEmoji(emoji)
                    : tr.reagirAvecEmoji(emoji),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChoisir(emoji),
                  child: SizedBox(
                    width: _case,
                    height: hauteur,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: emoji == maReaction
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.accent.withValues(alpha: 0.14),
                              )
                            : null,
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 26, height: 1.1),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return capsule;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (context, t, enfant) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(
          scale: 0.7 + 0.3 * t,
          alignment: Alignment(origine * 2 - 1, 1),
          child: enfant,
        ),
      ),
      child: capsule,
    );
  }
}
