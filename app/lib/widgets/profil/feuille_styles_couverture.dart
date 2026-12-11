import 'package:flutter/material.dart';

import '../../theme/couverture.dart';
import '../../theme/tokens.dart';
import '../feuille_menu.dart';

import '../../l10n/textes.dart';

/// Un style proposé dans « Ma couverture ».
typedef StyleCouvertureVue = ({String libelle, PaletteCouverture palette});

/// « Ma couverture » : les six styles en vignettes, trois par ligne. En
/// toucher un le choisit tout de suite ([onChoisir] : la couverture
/// change derrière la feuille), qui reste ouverte ; on la ferme par la
/// croix ou en la glissant.
class TablFeuilleStylesCouverture extends StatefulWidget {
  const TablFeuilleStylesCouverture({
    super.key,
    required this.styles,
    required this.choisi,
    required this.mot,
    required this.chiffre,
    required this.onChoisir,
  });

  final List<StyleCouvertureVue> styles;
  final int choisi;

  /// Ce qu'écrit chaque vignette : son premier restaurant et ses visites.
  final String mot;
  final int chiffre;

  final ValueChanged<int> onChoisir;

  static Future<void> ouvrir(
    BuildContext context, {
    required List<StyleCouvertureVue> styles,
    required int choisi,
    required String mot,
    required int chiffre,
    required ValueChanged<int> onChoisir,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => TablFeuilleStylesCouverture(
      styles: styles,
      choisi: choisi,
      mot: mot,
      chiffre: chiffre,
      onChoisir: onChoisir,
    ),
  );

  @override
  State<TablFeuilleStylesCouverture> createState() =>
      _TablFeuilleStylesCouvertureState();
}

class _TablFeuilleStylesCouvertureState
    extends State<TablFeuilleStylesCouverture> {
  late int _choisi = widget.choisi;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final n = widget.styles.length;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TablPoigneeFeuille(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: Text(tr.maCouverture, style: c.titreFeuille)),
                  Tooltip(
                    message: tr.fermer,
                    child: Material(
                      color: c.texte.withValues(alpha: 0.07),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.close_rounded,
                            size: 17,
                            color: c.texte,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      tr.lesVotres,
                      style: c.nom.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(n > 1 ? tr.nStyles(n) : tr.nStyle(n), style: c.detail),
                ],
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, contraintes) {
                  final largeur = (contraintes.maxWidth - 2 * 10) / 3;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 16,
                    children: [
                      for (var i = 0; i < n; i++)
                        SizedBox(
                          width: largeur,
                          child: _Vignette(
                            style: widget.styles[i],
                            choisie: i == _choisi,
                            mot: widget.mot,
                            chiffre: widget.chiffre,
                            onPresse: () {
                              if (i == _choisi) return;
                              setState(() => _choisi = i);
                              widget.onChoisir(i);
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une vignette : « TOP 3 », le nom et le chiffre dans les couleurs et la
/// police du style, deux traits ; une coche sur celui qu'on a.
class _Vignette extends StatefulWidget {
  const _Vignette({
    required this.style,
    required this.choisie,
    required this.mot,
    required this.chiffre,
    required this.onPresse,
  });

  final StyleCouvertureVue style;
  final bool choisie;
  final String mot;
  final int chiffre;
  final VoidCallback onPresse;

  @override
  State<_Vignette> createState() => _VignetteState();
}

class _VignetteState extends State<_Vignette> {
  bool _presse = false;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final p = widget.style.palette;
    final choisie = widget.choisie;
    final police = p.affiche
        ? TextStyle(
            fontFamily: PaletteCouverture.archivo,
            fontVariations: const [
              FontVariation('wght', 800),
              FontVariation('wdth', 66),
            ],
            color: p.encre,
            height: 0.9,
          )
        : TextStyle(
            fontFamily: PaletteCouverture.serif,
            fontStyle: FontStyle.italic,
            color: p.encre,
            height: 0.9,
          );
    final trait = p.encre.withValues(alpha: 0.35);
    return Semantics(
      button: true,
      selected: choisie,
      label: widget.style.libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: widget.onPresse,
        onTapDown: (_) => setState(() => _presse = true),
        onTapUp: (_) => setState(() => _presse = false),
        onTapCancel: () => setState(() => _presse = false),
        child: AnimatedScale(
          scale: _presse ? 0.96 : 1,
          duration: const Duration(milliseconds: 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 3 / 4,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: p.fond,
                    borderRadius: BorderRadius.circular(14),
                    border: choisie
                        ? null
                        : Border.all(color: c.texte.withValues(alpha: 0.1)),
                    boxShadow: [
                      if (choisie) BoxShadow(color: c.texte, spreadRadius: 2.5),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: MediaQuery.withNoTextScaling(
                      child: Stack(
                        children: [
                          Positioned(
                            left: 10,
                            top: 12,
                            child: Text(
                              tr.top3,
                              style: TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.05,
                                color: p.encre.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            right: 8,
                            top: 26,
                            child: Text(
                              p.affiche ? widget.mot.toUpperCase() : widget.mot,
                              maxLines: 2,
                              overflow: TextOverflow.clip,
                              style: police.copyWith(
                                fontSize: p.affiche ? 19 : 21,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            bottom: 30,
                            child: Text(
                              '${widget.chiffre}',
                              style: police.copyWith(
                                fontSize: 22,
                                color: p.accent,
                                height: 1,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: 20,
                            height: 1.5,
                            child: ColoredBox(color: trait),
                          ),
                          Positioned(
                            left: 10,
                            right: 10,
                            bottom: 12,
                            height: 1.5,
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: 0.3,
                              child: ColoredBox(color: trait),
                            ),
                          ),
                          if (choisie)
                            Positioned(
                              right: 7,
                              top: 7,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: c.texte,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.check_rounded,
                                  size: 14,
                                  color: c.fond,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.style.libelle,
                maxLines: 2,
                style: c.detail.copyWith(
                  color: c.texte,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                choisie
                    ? tr.activeVariante
                    : (p.affiche ? tr.affiche : tr.ardoise),
                style: c.petit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
