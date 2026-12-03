import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// Le bouton « réagir » d'un moment, comme le « J'aime » de Facebook :
/// l'icône « réagir » tant que je n'ai pas réagi, puis mon émoji à sa
/// place, seul (jamais mêlé à ceux des autres : on voit tout de suite
/// lequel on a donné). Le toucher ouvre le choix des émojis au-dessus ;
/// toucher l'un d'eux réagit, retoucher le mien le retire (l'écran en
/// décide : ce composant ne fait que prévenir par [onChoisir]). Ce que
/// les autres ont donné est dit à part, par [TablResumeReactions].
///
/// Composant pur : tout arrive prêt à afficher.
class TablReactionsPublication extends StatefulWidget {
  const TablReactionsPublication({
    super.key,
    required this.choix,
    required this.onChoisir,
    this.maReaction,
  });

  /// Mon émoji ; `null` : je n'ai pas réagi.
  final String? maReaction;

  /// Les émojis qu'on peut donner, dans l'ordre.
  final List<String> choix;
  final ValueChanged<String> onChoisir;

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

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final mien = widget.maReaction;
    final contenu = mien == null
        ? Icon(Icons.add_reaction_outlined, size: 23, color: c.texte)
        : Text(mien, style: const TextStyle(fontSize: 23, height: 1.1));
    return OverlayPortal(
      controller: _choixOuvert,
      overlayChildBuilder: _choix,
      child: Tooltip(
        message: mien == null ? 'Réagir' : 'Votre réaction',
        child: Semantics(
          button: true,
          label: mien == null ? 'Réagir' : 'Votre réaction : $mien',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _choixOuvert.toggle,
            child: SizedBox(
              width: 48,
              height: 44,
              child: Center(
                // Mon émoji arrive d'un petit bond, comme le cœur
                // d'Instagram.
                child: MediaQuery.disableAnimationsOf(context)
                    ? contenu
                    : TweenAnimationBuilder<double>(
                        key: ValueKey(mien),
                        tween: Tween(begin: mien == null ? 1 : 0.6, end: 1),
                        duration: const Duration(milliseconds: 480),
                        curve: Curves.elasticOut,
                        builder: (context, echelle, enfant) =>
                            Transform.scale(scale: echelle, child: enfant),
                        child: contenu,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ce que tout le monde a donné, comme la ligne au-dessus des boutons de
/// Facebook : les émojis les plus donnés, dans de petits ronds un peu les
/// uns sur les autres, puis « Vous et 2 autres » (ou « 12 »).
class TablResumeReactions extends StatelessWidget {
  const TablResumeReactions({
    super.key,
    required this.emojis,
    required this.texte,
  });

  /// Les plus donnés, le plus donné d'abord (3 au plus).
  final List<String> emojis;

  /// « Vous et 2 autres », « Vous », « 12 ».
  final String texte;

  static const _rond = 22.0;
  static const _pas = 15.0;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      label: '${emojis.join(' ')} $texte',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (emojis.isNotEmpty) ...[
            SizedBox(
              width: _pas * (emojis.length - 1) + _rond,
              height: _rond,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (i, emoji) in emojis.indexed.toList().reversed)
                    Positioned(
                      left: _pas * i,
                      child: Container(
                        width: _rond,
                        height: _rond,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.tuileChaude,
                          // Le fond de la carte autour : chaque rond se
                          // détache de celui qu'il chevauche.
                          border: Border.all(color: c.plein, width: 1.5),
                        ),
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 13, height: 1.15),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(texte, style: c.detail),
        ],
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
                    ? 'Retirer $emoji'
                    : 'Réagir avec $emoji',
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
