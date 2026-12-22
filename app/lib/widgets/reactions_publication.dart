import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/etiquette.dart';
import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Les réactions d'un moment, dans une capsule grise (l'étiquette du
/// Fil, 2026-12-07) : ma réaction dans une pastille blanche, puis les
/// émojis les plus donnés et leur nombre. Personne n'a encore réagi : le
/// sourire « + » seul, sans capsule. La toucher ouvre le choix des
/// émojis au-dessus ; toucher l'un d'eux réagit, retoucher le mien le
/// retire (l'écran en décide : ce composant ne fait que prévenir par
/// [onChoisir]).
///
/// Composant pur : tout arrive prêt à afficher.
class TablReactionsPublication extends StatefulWidget {
  const TablReactionsPublication({
    super.key,
    required this.choix,
    required this.onChoisir,
    this.maReaction,
    this.emojis = const [],
    this.compte,
  });

  /// Mon émoji ; `null` : je n'ai pas réagi.
  final String? maReaction;

  /// Les émojis qu'on peut donner, dans l'ordre.
  final List<String> choix;
  final ValueChanged<String> onChoisir;

  /// Les plus donnés, le mien compris, le plus donné d'abord (3 au plus).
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

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final mien = widget.maReaction;
    final compte = widget.compte;
    final contenu = mien == null
        ? const _SourireReagir()
        : Text(
            mien,
            style: const TextStyle(
              fontSize: TablEtiquette.emojiPastille,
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
      child: Tooltip(
        message: mien == null ? tr.reagir : tr.votreReaction,
        child: Semantics(
          button: true,
          label: mien == null ? tr.reagir : tr.votreReactionMien(mien),
          value: compte == null ? null : '${widget.emojis.join(' ')} $compte',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _choixOuvert.toggle,
            child: compte == null
                // Personne : le sourire seul, sans capsule.
                ? SizedBox.square(
                    dimension: TablEtiquette.hauteurCapsule,
                    child: Center(child: reaction),
                  )
                : Container(
                    height: TablEtiquette.hauteurCapsule,
                    padding: const EdgeInsets.all(TablEtiquette.margeCapsule),
                    decoration: BoxDecoration(
                      color: TablEtiquette.capsule(c),
                      borderRadius: BorderRadius.circular(
                        TablEtiquette.hauteurCapsule / 2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: TablEtiquette.pastille,
                          height: TablEtiquette.pastille,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.plein,
                            shape: BoxShape.circle,
                            boxShadow: TablEtiquette.ombrePastille(c),
                          ),
                          child: reaction,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 0, 10, 0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _EmojisDeTous(emojis: widget.emojis),
                              const SizedBox(width: 5),
                              Text(compte, style: TablEtiquette.compte(c)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// Les émojis les plus donnés, serrés, chacun empiétant un peu sur le
/// précédent.
class _EmojisDeTous extends StatelessWidget {
  const _EmojisDeTous({required this.emojis});

  final List<String> emojis;

  @override
  Widget build(BuildContext context) {
    if (emojis.isEmpty) return const SizedBox.shrink();
    const pas = TablEtiquette.caseEmoji - TablEtiquette.recouvrementEmoji;
    return SizedBox(
      width: pas * (emojis.length - 1) + TablEtiquette.caseEmoji,
      height: TablEtiquette.caseEmoji,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, emoji) in emojis.indexed)
            Positioned(
              left: pas * i,
              width: TablEtiquette.caseEmoji,
              height: TablEtiquette.caseEmoji,
              child: Center(
                child: Text(
                  emoji,
                  style: const TextStyle(
                    fontSize: TablEtiquette.emojiTous,
                    height: 1.15,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// « Réagir » : un sourire au trait, ouvert en haut à droite sur un
/// petit « + », comme Slack, Discord ou GitHub ; du trait et de la
/// couleur de la bulle des commentaires.
class _SourireReagir extends StatelessWidget {
  const _SourireReagir();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(TablEtiquette.sourire),
      painter: _PeintreReagir(TablCouleurs.of(context).texte),
    );
  }
}

class _PeintreReagir extends CustomPainter {
  _PeintreReagir(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessiné sur 24 × 24, puis mis à la taille demandée.
    canvas.scale(size.width / 24);
    final trait = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    // Le visage, ouvert là où sort le « + ».
    const debut = -15 * math.pi / 180;
    const ouverture = 60 * math.pi / 180;
    canvas
      ..drawArc(
        Rect.fromCircle(center: const Offset(11, 13), radius: 8.2),
        debut,
        2 * math.pi - ouverture,
        false,
        trait,
      )
      ..drawCircle(const Offset(8.2, 11.2), 1.15, Paint()..color = couleur)
      ..drawCircle(const Offset(13.8, 11.2), 1.15, Paint()..color = couleur)
      ..drawPath(
        Path()
          ..moveTo(7.6, 15.2)
          ..cubicTo(9.2, 17.6, 12.8, 17.6, 14.4, 15.2),
        trait,
      )
      ..drawLine(const Offset(19.2, 2.1), const Offset(19.2, 7.5), trait)
      ..drawLine(const Offset(16.5, 4.8), const Offset(21.9, 4.8), trait);
  }

  @override
  bool shouldRepaint(_PeintreReagir avant) => avant.couleur != couleur;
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
