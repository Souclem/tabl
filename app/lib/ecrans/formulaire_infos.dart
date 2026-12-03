import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

/// « Vous y êtes allé ? Cochez ce que vous avez vu » : en deux étapes, au
/// bas de la fiche d'un restaurant (maquette « 39a »). Le prix d'un plat et
/// avec qui on y était (qui ne sert qu'à choisir les cases, et reste sur le
/// téléphone), puis les cases. Envoyé, il remercie et se replie.
class FormulaireInfos extends StatefulWidget {
  const FormulaireInfos({
    super.key,
    required this.onEnvoyer,
    required this.onFini,
    this.precedente,
  });

  /// Ce qu'on avait répondu, à reprendre.
  final ReponseInfos? precedente;
  final Future<void> Function(ReponseInfos reponse) onEnvoyer;

  /// Replié : il n'a plus à être là.
  final VoidCallback onFini;

  @override
  State<FormulaireInfos> createState() => _FormulaireInfosState();
}

enum _Moment { formulaire, merci, replie }

class _FormulaireInfosState extends State<FormulaireInfos> {
  static const _dureeMerci = Duration(milliseconds: 1700);
  static const _dureeRepli = Duration(milliseconds: 600);

  late int? _prix = widget.precedente?.prix;
  late final Set<InfoRestaurant> _vues = {...?widget.precedente?.vues};
  final Set<ContexteVisite> _contextes = {};
  int _etape = 1;
  bool _toutVoir = false;
  bool _envoi = false;
  _Moment _moment = _Moment.formulaire;
  Timer? _minuteur;

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  void _allerA(int etape) {
    setState(() {
      _etape = etape;
      // Ce qu'on avait coché la dernière fois reste visible.
      final montrees = _montrees();
      if (_vues.any((i) => !montrees.contains(i))) _toutVoir = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: 0.12,
        duration: TablTokens.dureeLongue,
        curve: Curves.easeOutCubic,
      );
    });
  }

  Set<InfoRestaurant> _montrees() => {
    ...infosABoire,
    ...infosDAbord(_contextes).infos,
    if (_toutVoir)
      for (final g in autresInfos(_contextes)) ...g.infos,
    ...infosAuMenu,
  };

  void _cocher(InfoRestaurant info) => setState(() {
    if (!_vues.remove(info)) _vues.add(info);
  });

  Future<void> _envoyer() async {
    if (_envoi) return;
    setState(() => _envoi = true);
    try {
      await widget.onEnvoyer(
        ReponseInfos(
          prix: _prix,
          vues: _vues,
          montrees: _montrees(),
          // Mes « Pas d'accord » restent, sauf sur ce que je viens de cocher.
          contre: {...?widget.precedente?.contre}.difference(_vues),
        ),
      );
      if (!mounted) return;
      setState(() => _moment = _Moment.merci);
      _minuteur = Timer(_dureeMerci, () {
        setState(() => _moment = _Moment.replie);
        _minuteur = Timer(_dureeRepli, widget.onFini);
      });
    } catch (e) {
      debugPrint('FormulaireInfos: $e');
      if (mounted) afficherErreur(context);
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final replie = _moment == _Moment.replie;
    return AnimatedOpacity(
      opacity: replie ? 0 : 1,
      duration: const Duration(milliseconds: 450),
      child: AnimatedScale(
        scale: replie ? 0.92 : 1,
        duration: _dureeRepli,
        curve: Curves.easeInOutCubic,
        child: AnimatedSize(
          duration: _dureeRepli,
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: replie
              ? const SizedBox(width: double.infinity)
              : TablCarteFiche(
                  arrondi: 26,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: AnimatedSwitcher(
                    duration: TablTokens.dureeLongue,
                    switchInCurve: Curves.easeOutCubic,
                    layoutBuilder: (actuel, anciens) => Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        // L'ancienne s'efface sans tenir la place.
                        for (final ancien in anciens)
                          Positioned(left: 0, right: 0, top: 0, child: ancien),
                        ?actuel,
                      ],
                    ),
                    child: switch (_moment) {
                      _Moment.formulaire => KeyedSubtree(
                        key: ValueKey(_etape),
                        child: _etape == 1 ? _premiere() : _seconde(),
                      ),
                      _ => const TablMerciFiche(key: ValueKey('merci')),
                    },
                  ),
                ),
        ),
      ),
    );
  }

  Widget _colonne(List<Widget> parties) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, partie) in parties.indexed) ...[
        if (i > 0) const SizedBox(height: 16),
        partie,
      ],
    ],
  );

  Widget _premiere() => _colonne([
    const TablEtapeFormulaire(
      etape: '1 sur 2',
      question: 'Vous y étiez comment ?',
      aide: 'Touchez ce qui vous concerne.',
    ),
    TablPrixFormulaire(
      tranches: tranchesPrix,
      choisie: _prix == null ? null : _prix! - 1,
      onChoisir: (i) => setState(() => _prix = _prix == i + 1 ? null : i + 1),
    ),
    TablGroupeFormulaire(
      titre: 'Vous étiez avec qui ?',
      child: TablTuilesFormulaire(
        tuiles: [
          for (final contexte in ContexteVisite.values)
            TablTuileChoix(
              icone: switch (contexte) {
                ContexteVisite.enfants => Icons.family_restroom_rounded,
                ContexteVisite.groupe => Icons.groups_outlined,
                ContexteVisite.fauteuil => Icons.accessible_rounded,
                ContexteVisite.chien => Icons.pets_rounded,
                ContexteVisite.seul => Icons.person_outline_rounded,
                ContexteVisite.amoureux => Icons.favorite_border_rounded,
              },
              libelle: contexte.libelle,
              choisie: _contextes.contains(contexte),
              onPresse: () => setState(() {
                if (!_contextes.remove(contexte)) _contextes.add(contexte);
              }),
            ),
        ],
      ),
    ),
    TablBoutonFiche(
      libelle: _contextes.isEmpty && _prix == null ? 'Passer' : 'Continuer',
      contour: _contextes.isEmpty && _prix == null,
      hauteur: 54,
      onPresse: () => _allerA(2),
    ),
  ]);

  Widget _seconde() {
    final dAbord = infosDAbord(_contextes);
    final vide = _prix == null && _vues.isEmpty;
    return _colonne([
      const TablEtapeFormulaire(
        etape: '2 sur 2',
        question: 'Qu\'avez-vous remarqué ?',
        aide: 'Touchez ce que vous avez vu.',
      ),
      TablGroupeFormulaire(titre: 'À boire', child: _puces(infosABoire)),
      TablGroupeFormulaire(titre: dAbord.titre, child: _tuiles(dAbord.infos)),
      if (_toutVoir)
        for (final g in autresInfos(_contextes))
          TablGroupeFormulaire(titre: g.titre, child: _tuiles(g.infos))
      else
        Center(
          child: TablBoutonTexte(
            libelle: 'Voir d\'autres infos',
            onPresse: () => setState(() => _toutVoir = true),
          ),
        ),
      TablGroupeFormulaire(
        titre: 'Au menu',
        note: 'Halal et casher : votre avis, pas une certification.',
        child: _puces(infosAuMenu),
      ),
      Row(
        children: [
          TablBoutonFiche(
            libelle: 'Retour',
            contour: true,
            hauteur: 54,
            onPresse: () => _allerA(1),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TablBoutonFiche(
              libelle: vide ? 'Cochez au moins une case' : 'Envoyer',
              hauteur: 54,
              onPresse: vide || _envoi ? null : _envoyer,
            ),
          ),
        ],
      ),
    ]);
  }

  Widget _puces(List<InfoRestaurant> infos) => TablPucesFormulaire(
    puces: [
      for (final info in infos)
        (
          libelle: info.libelle,
          choisie: _vues.contains(info),
          onPresse: () => _cocher(info),
        ),
    ],
  );

  Widget _tuiles(List<InfoRestaurant> infos) => TablTuilesFormulaire(
    tuiles: [
      for (final info in infos)
        TablTuileChoix(
          icone: iconeInfoFiche(info.name),
          libelle: info.libelle,
          choisie: _vues.contains(info),
          onPresse: () => _cocher(info),
        ),
    ],
  );
}
