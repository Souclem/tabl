import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';
import '../navigation/fournisseur_services.dart';
import '../navigation/langue_de_l_app.dart';

/// Les Réglages, en feuille depuis le profil (refaits le 2026-12-17 :
/// « le menu des réglages n'est pas très beau ») : des cartes groupées
/// comme sur l'iPhone, sans titres de rubrique. D'abord l'apparence
/// (l'interrupteur) et la langue, choisie sur place ; puis le
/// compte ; puis l'aide ; enfin se déconnecter.
class FeuilleReglages extends StatelessWidget {
  const FeuilleReglages({
    super.key,
    required this.profilPrive,
    required this.onProfilPrive,
    required this.deconnexionEnCours,
    required this.onComptesBloques,
    required this.onAide,
    required this.onRevoirExplications,
    required this.onSeDeconnecter,
    required this.onSupprimerCompte,
    this.onConditions,
    this.onConfidentialite,
    this.onNotifications,
  });

  /// `null` : pas encore lu (la ligne attend).
  final bool? profilPrive;
  final ValueChanged<bool> onProfilPrive;
  final bool deconnexionEnCours;
  final VoidCallback onComptesBloques;
  final VoidCallback onAide;
  final VoidCallback onRevoirExplications;
  final VoidCallback onSeDeconnecter;
  final VoidCallback onSupprimerCompte;

  /// Les textes légaux en ligne ; `null` tant qu'ils ne sont pas publiés.
  final VoidCallback? onConditions;
  final VoidCallback? onConfidentialite;

  /// Réglages › Notifications : les familles reçues ou coupées.
  final VoidCallback? onNotifications;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final prive = profilPrive;
    Widget chevron() =>
        Icon(Icons.chevron_right_rounded, color: c.texteIndication);
    // Le fond, peint ici : il suit le thème même quand il change feuille
    // ouverte (une couleur donnée à l'ouverture restait l'ancienne).
    return ColoredBox(
      color: c.fond,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
                child: TablPoigneeFeuille(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  TablTokens.espaceS,
                  TablTokens.margeFeuille,
                  TablTokens.espaceXs,
                ),
                child: Text(tr.reglages, style: c.titreEcran),
              ),
              TablGroupeReglages(
                lignes: [
                  // Clair ⇄ Sombre, sur place : l'interrupteur, et
                  // le nouveau thème qui se répand depuis lui.
                  _ReglageApparence(
                    apparence: TablApparence.of(context),
                    sombre: c.estSombre,
                  ),
                  const _ReglageLangue(),
                ],
              ),
              TablGroupeReglages(
                lignes: [
                  if (prive != null)
                    _InterrupteurProfilPrive(
                      prive: prive,
                      onChange: onProfilPrive,
                    ),
                  if (onNotifications case final ouvrir?)
                    TablLigneFeuille(
                      icone: Icons.notifications_none_rounded,
                      libelle: tr.notifications,
                      fin: chevron(),
                      onPresse: ouvrir,
                    ),
                  TablLigneFeuille(
                    icone: Icons.block_rounded,
                    libelle: tr.comptesBloques,
                    fin: chevron(),
                    onPresse: onComptesBloques,
                  ),
                ],
              ),
              TablGroupeReglages(
                lignes: [
                  TablLigneFeuille(
                    icone: Icons.support_agent_rounded,
                    libelle: tr.aideEtContact,
                    detail: tr.unBugUneIdeeUne,
                    fin: chevron(),
                    onPresse: onAide,
                  ),
                  TablLigneFeuille(
                    icone: Icons.lightbulb_outline_rounded,
                    libelle: tr.revoirLesExplications,
                    onPresse: onRevoirExplications,
                  ),
                  if (onConditions case final ouvrir?)
                    TablLigneFeuille(
                      icone: Icons.description_outlined,
                      libelle: tr.conditionsDUtilisation,
                      fin: chevron(),
                      onPresse: ouvrir,
                    ),
                  if (onConfidentialite case final ouvrir?)
                    TablLigneFeuille(
                      icone: Icons.privacy_tip_outlined,
                      libelle: tr.politiqueDeConfidentialite,
                      fin: chevron(),
                      onPresse: ouvrir,
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeEcran,
                  TablTokens.espaceM,
                  TablTokens.margeEcran,
                  0,
                ),
                // Se déconnecter n'est pas l'action qu'on vient faire ici :
                // un bouton plein, pas l'accent.
                child: TablBouton(
                  secondaire: true,
                  libelle: tr.seDeconnecter,
                  enCours: deconnexionEnCours,
                  onPresse: onSeDeconnecter,
                ),
              ),
              TextButton(
                onPressed: onSupprimerCompte,
                child: Text(
                  tr.supprimerMonCompte,
                  style: c.detail.copyWith(color: c.erreur),
                ),
              ),
              const SizedBox(height: TablTokens.espaceS),
            ],
          ),
        ),
      ),
    );
  }
}

/// La langue, sur place : la ligne s'ouvre sur toutes les langues de Tabl,
/// chacune dans la sienne avec « Bon appétit » dans la sienne. En choisir
/// une : la coche y passe, puis l'écran se voile, « Guten Appetit »
/// s'écrit, et l'app revient traduite, sur le profil ([TablLangue.choisir]).
class _ReglageLangue extends StatefulWidget {
  const _ReglageLangue();

  @override
  State<_ReglageLangue> createState() => _ReglageLangueState();
}

class _ReglageLangueState extends State<_ReglageLangue> {
  bool _ouvert = false;

  /// Chaque ligne de la liste, pour savoir où poser le fond ; la pile
  /// qui les contient.
  final _lignes = <Locale?, GlobalKey>{};
  final _pile = GlobalKey();

  /// Où est la ligne choisie, dans la pile ; `null` : pas encore mesurée.
  Rect? _cadre;

  GlobalKey _cle(Locale? langue) => _lignes[langue] ??= GlobalKey();

  /// Après la mise en page : la place de la ligne choisie (le fond y
  /// glisse).
  void _mesurer(Locale? choisie) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ouvert) return;
      final pile = _pile.currentContext?.findRenderObject() as RenderBox?;
      final ligne =
          _lignes[choisie]?.currentContext?.findRenderObject() as RenderBox?;
      if (pile == null || ligne == null || !pile.hasSize || !ligne.hasSize) {
        return;
      }
      final haut = ligne.localToGlobal(Offset.zero, ancestor: pile);
      final cadre = haut & ligne.size;
      if (cadre != _cadre) setState(() => _cadre = cadre);
    });
  }

  /// La coche passe tout de suite sur celle qu'on touche.
  ({Locale? langue})? _touchee;

  Future<void> _choisir(Locale? langue) async {
    final actuelle = TablLangue.of(context);
    if (langue == actuelle) {
      setState(() => _ouvert = false);
      return;
    }
    setState(() => _touchee = (langue: langue));
    final c = TablCouleurs.of(context);
    // Le temps de voir la coche arriver.
    await Future<void>.delayed(TablTokens.dureeCourte);
    if (!mounted) return;
    FournisseurServices.monProfilDe(context)?.rouvrirApresLangue();
    await TablLangue.choisir(
      context,
      langue,
      voile: (fond: c.fond, style: c.titreEcran),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final actuelle = _touchee == null
        ? TablLangue.of(context)
        : _touchee!.langue;
    bool choisie(Locale? l) => l == actuelle;
    if (_ouvert) _mesurer(actuelle);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TablLigneFeuille(
          icone: Icons.translate_rounded,
          libelle: tr.langue,
          fin: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(switch (TablLangue.of(context)) {
                null => tr.automatique,
                final langue => nomDeLangue(langue),
              }, style: c.detail),
              const SizedBox(width: TablTokens.espaceXs),
              AnimatedRotation(
                turns: _ouvert ? 0.25 : 0,
                duration: TablTokens.dureeCourte,
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: c.texteIndication,
                ),
              ),
            ],
          ),
          onPresse: () => setState(() {
            _ouvert = !_ouvert;
            // Rouverte : le fond se repose d'abord, sans glisser.
            if (!_ouvert) _cadre = null;
          }),
        ),
        AnimatedSize(
          duration: TablTokens.dureeCourte,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: !_ouvert
              ? const SizedBox(width: double.infinity)
              : Stack(
                  key: _pile,
                  children: [
                    // Un fond derrière la langue choisie : il glisse jusqu'à
                    // celle qu'on touche.
                    if (_cadre case final cadre?)
                      AnimatedPositioned(
                        duration: TablInterrupteurApparenceStyle.dureeBascule,
                        curve: Curves.easeInOutCubic,
                        left: TablTokens.margeFeuille + 36 - TablTokens.espaceS,
                        right: TablTokens.espaceS,
                        top: cadre.top + 3,
                        height: cadre.height - 6,
                        // À plat, comme une puce au repos.
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: TablCouleurs.of(context).bordFin,
                            borderRadius: BorderRadius.circular(
                              TablTokens.arrondiM,
                            ),
                          ),
                        ),
                      ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TablLigneLangue(
                          key: _cle(null),
                          icone: Icons.smartphone_rounded,
                          nom: tr.commeVotreTelephone,
                          phrase: '',
                          choisie: choisie(null),
                          onPresse: () => _choisir(null),
                        ),
                        for (final langue in languesDeTabl)
                          TablLigneLangue(
                            key: _cle(langue),
                            nom: nomDeLangue(langue),
                            phrase: lookupTraductions(langue).bonAppetit,
                            choisie: choisie(langue),
                            onPresse: () => _choisir(langue),
                          ),
                        const SizedBox(height: TablTokens.espaceXs),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// L'apparence, dans les Réglages : l'interrupteur Clair ⇄ Sombre (le
/// thème part de lui, en cercle, quand l'éclipse est faite), et dessous
/// « Comme votre téléphone ».
class _ReglageApparence extends StatelessWidget {
  const _ReglageApparence({required this.apparence, required this.sombre});

  final Apparence apparence;

  /// Le thème en ce moment (« Comme votre téléphone » compris).
  final bool sombre;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final auto = apparence == Apparence.automatique;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        TablTokens.espaceS,
        TablTokens.margeFeuille,
        TablTokens.espaceS,
      ),
      // L'interrupteur à droite du titre ; « Comme votre téléphone »
      // dessous, sous le titre (côte à côte, ils débordaient).
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.bordFin,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.contrast_rounded, size: 18, color: c.texte),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(tr.apparence, style: c.nom)),
              const SizedBox(width: TablTokens.espaceS),
              TablInterrupteurApparence(
                sombre: sombre,
                onChange: (versLaNuit, centre) => TablApparence.choisir(
                  context,
                  versLaNuit ? Apparence.sombre : Apparence.clair,
                  depuis: centre,
                  attente: TablInterrupteurApparenceStyle.attenteBascule,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 36 + 12),
            child: Align(
              alignment: Alignment.centerLeft,
              // À sa taille : la pastille prendrait toute la ligne.
              child: IntrinsicWidth(
                child: Builder(
                  builder: (contexte) => TablPuceFiltre(
                    libelle: tr.commeVotreTelephone,
                    actif: auto,
                    onPresse: () {
                      final boite = contexte.findRenderObject() as RenderBox?;
                      TablApparence.choisir(
                        context,
                        auto
                            ? (sombre ? Apparence.sombre : Apparence.clair)
                            : Apparence.automatique,
                        depuis: boite?.localToGlobal(
                          boite.size.center(Offset.zero),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InterrupteurProfilPrive extends StatelessWidget {
  const _InterrupteurProfilPrive({required this.prive, required this.onChange});

  final bool prive;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    return TablLigneFeuille(
      icone: prive ? Icons.lock_outline_rounded : Icons.public_rounded,
      libelle: tr.profilPrive,
      detail: prive
          ? tr.seulesLesPersonnesQueVous
          : tr.tousLesUtilisateursDeTablPeuvent,
      // Le cadenas : l’anse se ferme vers le privé.
      fin: TablInterrupteurPrive(prive: prive, onChange: onChange),
      onPresse: () => onChange(!prive),
    );
  }
}
