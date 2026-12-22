import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';

import '../../l10n/textes.dart';

// « Vous y êtes allé ? Cochez ce que vous avez vu » (maquette « 39a ») : les
// pièces du formulaire de la fiche. Le choisi est d'encre, comme partout.

/// L'en-tête d'une étape : « 1 sur 2 », la question, comment répondre.
class TablEtapeFormulaire extends StatelessWidget {
  const TablEtapeFormulaire({
    super.key,
    required this.etape,
    required this.question,
    required this.aide,
  });

  final String etape;
  final String question;
  final String aide;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etape,
          style: TablMenuFicheStyles.etape.copyWith(color: c.texteDetail),
        ),
        const SizedBox(height: 6),
        Text(
          question,
          style: TablMenuFicheStyles.question.copyWith(color: c.texte),
        ),
        const SizedBox(height: 6),
        Text(aide, style: c.corps.copyWith(color: c.texteDetail)),
      ],
    );
  }
}

/// Le titre d'un groupe de cases.
class TablGroupeFormulaire extends StatelessWidget {
  const TablGroupeFormulaire({
    super.key,
    required this.titre,
    required this.child,
    this.note,
  });

  final String titre;
  final Widget child;

  /// Dessous, en petit.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(titre, style: c.pastille.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        child,
        if (note case final note?) ...[
          const SizedBox(height: 8),
          Text(note, style: c.petit.copyWith(height: 1.4)),
        ],
      ],
    );
  }
}

/// Les tuiles, deux par rangée, de même hauteur.
class TablTuilesFormulaire extends StatelessWidget {
  const TablTuilesFormulaire({super.key, required this.tuiles});

  final List<Widget> tuiles;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < tuiles.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 8),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tuiles[i]),
              const SizedBox(width: 8),
              Expanded(
                child: i + 1 < tuiles.length
                    ? tuiles[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

/// « Je confirme » et « Pas d'accord » sur une info affichée (maquette
/// « 39a ») : deux pilules côte à côte, celle de mon avis pleine. La
/// retoucher retire l'avis.
class TablAvisInfo extends StatelessWidget {
  const TablAvisInfo({
    super.key,
    required this.confirme,
    required this.conteste,
    required this.onConfirmer,
    required this.onContester,
  });

  final bool confirme;
  final bool conteste;
  final VoidCallback onConfirmer;
  final VoidCallback onContester;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    Widget pilule(String libelle, bool choisi, VoidCallback onPresse) =>
        Expanded(
          child: _Choix(
            choisi: choisi,
            onPresse: onPresse,
            arrondi: 27,
            hauteur: 54,
            child: Center(
              child: Text(
                libelle,
                style: c.pastille.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: choisi ? c.surTexte : c.texte,
                ),
              ),
            ),
          ),
        );
    return Row(
      children: [
        pilule(tr.jeConfirme, confirme, onConfirmer),
        const SizedBox(width: 8),
        pilule(tr.pasDAccord, conteste, onContester),
      ],
    );
  }
}

/// Ce qui se coche : le fond d'encre quand c'est choisi, un léger rebond au
/// toucher.
class _Choix extends StatelessWidget {
  const _Choix({
    required this.choisi,
    required this.onPresse,
    required this.arrondi,
    required this.child,
    this.fond,
    this.padding = EdgeInsets.zero,
    this.hauteur = 58,
  });

  final bool choisi;
  final VoidCallback onPresse;
  final double arrondi;
  final Widget child;

  /// Le fond quand ce n'est pas choisi ; `null` : cerclé.
  final Color? fond;
  final EdgeInsets padding;
  final double hauteur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisi,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: choisi ? 1 : 0),
          duration: TablTokens.duree,
          curve: Curves.easeOut,
          builder: (context, t, enfant) => Transform.scale(
            scale: 1 - 0.03 * math.sin(math.pi * t),
            child: enfant,
          ),
          child: AnimatedContainer(
            duration: TablTokens.duree,
            constraints: BoxConstraints(minHeight: hauteur),
            padding: padding,
            decoration: BoxDecoration(
              color: choisi ? c.texte : fond ?? c.plein,
              borderRadius: BorderRadius.circular(arrondi),
              border: Border.all(
                color: choisi
                    ? c.texte
                    : fond == null
                    ? c.bord
                    : fond!,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// L'or d'une icône choisie, sur l'encre ; la nuit, l'encre est claire.
Color _surChoisi(TablCouleurs c) =>
    c.estSombre ? c.surTexte : TablMenuFicheStyles.orSurEncre;

/// Une tuile à cocher : son icône et son nom.
class TablTuileChoix extends StatelessWidget {
  const TablTuileChoix({
    super.key,
    required this.libelle,
    required this.choisie,
    required this.onPresse,
    this.icone,
  });

  final String libelle;
  final IconData? icone;
  final bool choisie;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return _Choix(
      choisi: choisie,
      onPresse: onPresse,
      arrondi: 18,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Icon(
              icone,
              size: 23,
              color: choisie ? _surChoisi(c) : c.texteDoux,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              libelle,
              style: c.pastille.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.2,
                color: choisie ? c.surTexte : c.texte,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Des pastilles à cocher, à la ligne.
class TablPucesFormulaire extends StatelessWidget {
  const TablPucesFormulaire({super.key, required this.puces});

  final List<({String libelle, bool choisie, VoidCallback onPresse})> puces;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final p in puces)
          _Choix(
            choisi: p.choisie,
            onPresse: p.onPresse,
            arrondi: 22,
            hauteur: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            child: Text(
              p.libelle,
              style: c.pastille.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: p.choisie ? c.surTexte : c.texte,
              ),
            ),
          ),
      ],
    );
  }
}

/// Le prix d'un plat : quatre tranches côte à côte, une seule choisie.
class TablPrixFormulaire extends StatelessWidget {
  const TablPrixFormulaire({
    super.key,
    required this.tranches,
    required this.choisie,
    required this.onChoisir,
  });

  final List<({String symbole, String libelle})> tranches;

  /// `null` : aucune.
  final int? choisie;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.bordFin),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  tr.lePrixDUnPlat,
                  style: c.nom.copyWith(height: 1.2),
                ),
              ),
              Text(tr.aLaCarteHorsMenu, style: c.petit),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (i, t) in tranches.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _Choix(
                    choisi: i == choisie,
                    onPresse: () => onChoisir(i),
                    arrondi: TablTokens.arrondiM,
                    fond: c.estSombre ? c.bordFin : c.fond,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            t.symbole,
                            style: TablMenuFicheStyles.prix.copyWith(
                              fontSize: 17,
                              letterSpacing: 0.5,
                              color: i == choisie ? c.surTexte : c.texte,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            t.libelle,
                            maxLines: 1,
                            style: c.petit.copyWith(
                              fontWeight: FontWeight.w600,
                              height: 1.1,
                              color: i == choisie
                                  ? _surChoisi(c)
                                  : c.texteDetail,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// « Merci ! » : un disque d'encre, une coche d'or, des étoiles qui
/// s'écartent.
class TablMerciFiche extends StatelessWidget {
  const TablMerciFiche({super.key});

  static const _etoiles = [
    Offset(-46, -22),
    Offset(44, -28),
    Offset(52, 16),
    Offset(-52, 20),
    Offset(6, -46),
  ];

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 34),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 900),
        builder: (context, t, _) {
          final disque = Curves.elasticOut.transform(math.min(1, t * 1.1));
          final etoiles = Curves.easeOutCubic.transform(t);
          return Column(
            children: [
              SizedBox(
                height: 72,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    for (final place in _etoiles)
                      Transform.translate(
                        offset: place * etoiles,
                        child: Opacity(
                          opacity: math.sin(math.pi * math.min(1, t)),
                          child: const Icon(
                            Icons.star_rate_rounded,
                            size: 14,
                            color: TablMenuFicheStyles.anneau,
                          ),
                        ),
                      ),
                    Transform.scale(
                      scale: disque,
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: TablMenuFicheStyles.encre,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          size: 34,
                          color: TablMenuFicheStyles.orSurEncre,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Opacity(
                opacity: math.min(1, t * 2),
                child: Text(
                  tr.merci,
                  style: TablMenuFicheStyles.question.copyWith(color: c.texte),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
