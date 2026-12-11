import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';

import '../l10n/textes.dart';

/// Les premiers pas d'un écran : à mettre sur son `State`.
///
/// Quand l'écran passe devant (son onglet, sa page au-dessus), quand ses
/// données arrivent ([essayerPremiersPas]) ou quand les premiers pas
/// démarrent, la visite due s'ouvre, s'il y en a une. Les bulles, leur
/// ordre et ce qui a été vu : `PremiersPas` (services/).
mixin PremiersPasDeLEcran<T extends StatefulWidget> on State<T> {
  /// Quel écran : l'Explorer, par exemple, devient le ciel en
  /// Constellation.
  EcranGuide get ecranGuide;

  /// Ce que l'écran sait ; `null` : pas encore chargé, rien ne s'ouvre.
  SituationGuide? get situationGuide;

  PremiersPas? _premiersPas;
  bool _devant = false;

  /// L'écran est devant : son onglet choisi, aucune page par-dessus.
  bool get devant => _devant;

  /// Ceux de l'app ; `null` : pas de [FournisseurServices] au-dessus.
  PremiersPas? get premiersPas => _premiersPas;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final premiersPas = FournisseurServices.maybeOf(context)?.premiersPas;
    if (!identical(premiersPas, _premiersPas)) {
      _premiersPas?.removeListener(essayerPremiersPas);
      _premiersPas = premiersPas?..addListener(essayerPremiersPas);
    }
    // Un onglet caché (TickerMode) ou une page par-dessus : pas devant.
    final devant =
        TickerMode.valuesOf(context).enabled &&
        (ModalRoute.of(context)?.isCurrent ?? true);
    if (devant != _devant) {
      _devant = devant;
      if (devant) {
        quandDevant();
        essayerPremiersPas();
      }
    }
  }

  /// L'écran repasse devant (son onglet choisi, la page du dessus
  /// refermée) : de quoi relire ce qui a pu changer ailleurs.
  void quandDevant() {}

  @override
  void dispose() {
    _premiersPas?.removeListener(essayerPremiersPas);
    super.dispose();
  }

  /// Ce que sait l'écran a changé (ses données sont arrivées, son mode a
  /// changé) : la visite due s'ouvre, après l'image (les cibles posées).
  void essayerPremiersPas() {
    final premiersPas = _premiersPas;
    if (!mounted || premiersPas == null) return;
    final connue = situationGuide;
    // Ce que sait un écran sert aux autres, même caché (le profil dit ses
    // souvenirs au Fil).
    if (connue != null) premiersPas.apprendre(connue);
    if (!_devant || connue == null || !premiersPas.demarre) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final situation = situationGuide;
      if (!mounted || !_devant || situation == null) return;
      ouvrirPremiersPas(context, premiersPas, ecranGuide, situation: situation);
    });
  }

  /// Un geste qui ouvre sa propre visite (la première photo).
  void premiersPasApres(DeclencheurGuide declencheur) {
    final premiersPas = _premiersPas;
    final situation = situationGuide;
    if (!mounted || premiersPas == null || situation == null) return;
    ouvrirPremiersPas(
      context,
      premiersPas,
      ecranGuide,
      declencheur: declencheur,
      situation: situation,
    );
  }
}

/// Ouvre la visite due sur [ecran], par-dessus tout (la barre comprise).
void ouvrirPremiersPas(
  BuildContext context,
  PremiersPas premiersPas,
  EcranGuide ecran, {
  DeclencheurGuide declencheur = DeclencheurGuide.arrivee,
  SituationGuide situation = const SituationGuide(),
}) {
  final visite = premiersPas.aOuvrir(
    ecran,
    declencheur: declencheur,
    situation: situation,
  );
  if (visite == null) return;
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entree;
  entree = OverlayEntry(
    builder: (_) => _VisiteEnCours(
      premiersPas: premiersPas,
      onFin: (finis) {
        entree.remove();
        // Depuis l'écran : le calque lui-même ne se trouve pas au-dessus
        // de lui, et le message ne partait pas.
        if (finis && context.mounted) {
          afficherMessage(context, tr.vosPremiersPasSontFaits);
        }
      },
    ),
  );
  overlay.insert(entree);
}

/// La visite ouverte : le voile percé sur la cible de la bulle, qui la
/// suit si elle bouge (défilement, animation).
class _VisiteEnCours extends StatefulWidget {
  const _VisiteEnCours({required this.premiersPas, required this.onFin});

  final PremiersPas premiersPas;

  /// La visite est fermée ; `true` : les premiers pas sont finis.
  final ValueChanged<bool> onFin;

  @override
  State<_VisiteEnCours> createState() => _VisiteEnCoursState();
}

class _VisiteEnCoursState extends State<_VisiteEnCours>
    with SingleTickerProviderStateMixin {
  PremiersPas get _p => widget.premiersPas;

  late final Ticker _suivi = createTicker(_suivre);

  /// Le trou du voile : la cible de la bulle, ou celle de la précédente
  /// le temps de trouver la suivante (le trou glisse de l'une à l'autre).
  ZoneCible? _zone;

  /// La cible de cette bulle est trouvée : si elle disparaît, l'écran a
  /// changé (la visite reviendra).
  bool _cibleVue = false;

  /// Le voile est posé (dès la première cible trouvée).
  bool _voile = false;
  Duration _debutEtape = Duration.zero;
  Duration _maintenant = Duration.zero;

  /// La bulle se montre (fondu d'entrée, puis entre deux bulles).
  bool _visible = false;
  bool _fini = false;
  int _refus = 0;

  /// Le temps laissé à une cible pour apparaître (défilement, page qui
  /// arrive) ; ensuite, la bulle passe, comme dans la maquette.
  static const _attente = Duration(milliseconds: 900);

  /// Perdue moins longtemps que ça (une liste qui se redessine) : la visite
  /// l'attend.
  static const _absence = Duration(milliseconds: 400);
  Duration? _perdueDepuis;

  @override
  void initState() {
    super.initState();
    TablCible.surToucher = _cibleTouchee;
    _commencerEtape();
    unawaited(_suivi.start());
  }

  @override
  void dispose() {
    if (TablCible.surToucher == _cibleTouchee) TablCible.surToucher = null;
    _suivi.dispose();
    super.dispose();
  }

  void _commencerEtape() {
    _cibleVue = false;
    _perdueDepuis = null;
    _debutEtape = _maintenant;
    _visible = false;
    final visite = _p.visite;
    if (visite != null) unawaited(TablCible.amener(visite.etape.cible));
  }

  void _suivre(Duration temps) {
    _maintenant = temps;
    final visite = _p.visite;
    if (_fini) return;
    if (visite == null) return _fermer(false);
    final zone = TablCible.trouver(visite.etape.cible);
    if (zone == null) {
      if (_cibleVue) {
        final perdue = _perdueDepuis ??= temps;
        if (temps - perdue > _absence) {
          // La page a changé sous la visite (retour arrière…).
          _p.interrompre();
          _fermer(false);
        }
        return;
      }
      if (temps - _debutEtape > _attente) _apres(_p.suivant());
      return;
    }
    _perdueDepuis = null;
    final change =
        _zone?.rect != zone.rect ||
        _zone?.rayon != zone.rayon ||
        !_cibleVue ||
        !_visible;
    if (!change) return;
    setState(() {
      _cibleVue = true;
      _voile = true;
      _zone = zone;
      // Le temps que le défilement s'arrête avant de montrer la bulle.
      if (temps - _debutEtape > const Duration(milliseconds: 120)) {
        _visible = true;
      }
    });
  }

  void _apres(SuiteGuide suite) {
    switch (suite) {
      case SuiteGuide.bulleSuivante:
        setState(_commencerEtape);
      case SuiteGuide.fermee:
        _fermer(false);
      case SuiteGuide.premiersPasFinis:
        _fermer(true);
    }
  }

  void _fermer(bool finis) {
    if (_fini) return;
    _fini = true;
    _suivi.stop();
    widget.onFin(finis);
  }

  void _cibleTouchee(String id) {
    final visite = _p.visite;
    if (_fini || visite == null || !_visible) return;
    final etape = visite.etape;
    if (!etape.toucher || etape.cible != id) return;
    // L'élément fait ce qu'il fait d'habitude (ouvrir une page…) : la
    // visite avance sans le retenir.
    _apres(_p.cibleTouchee());
  }

  void _toucherVoile() {
    final etape = _p.visite?.etape;
    if (etape == null || !_visible) return;
    if (etape.toucher && _cibleVue) {
      setState(() => _refus++);
    } else {
      _apres(_p.suivant());
    }
  }

  void _passer() {
    _p.passer();
    _fermer(false);
  }

  @override
  Widget build(BuildContext context) {
    final visite = _p.visite;
    if (visite == null) return const SizedBox.shrink();
    final etape = visite.etape;
    final s = _p.situation;
    final numerotees = visite.numerotees;
    final numero = etape.numero;
    final toucher = etape.toucher;
    final bulle = TablBulleGuide(
      key: ValueKey(etape.id),
      titre: etape.titre(s),
      texte: etape.texte(s),
      etiquette: numero != null
          ? '${etape.relais ? tr.ensuite : tr.premiersPas} · $numero/$nombreEtapesGuide'
          : etape.relais
          ? tr.ensuite
          : null,
      points: etape.relais ? 0 : numerotees.length,
      point: numerotees.indexOf(etape),
      libellePasser: etape.relais ? tr.plusTard : tr.passer,
      onPasser: _passer,
      libelleSuivant: toucher
          ? null
          : (visite.derniere ? tr.compris : tr.suivant),
      onSuivant: toucher ? null : () => _apres(_p.suivant()),
      indice: etape.indice?.call(),
    );
    return AnimatedOpacity(
      opacity: _voile ? 1 : 0,
      duration: const Duration(milliseconds: 260),
      child: TablVoileGuide(
        zone: _zone,
        toucher: toucher && _cibleVue,
        refus: _refus,
        onToucherVoile: _toucherVoile,
        bulleVisible: _visible,
        bulle: bulle,
      ),
    );
  }
}
