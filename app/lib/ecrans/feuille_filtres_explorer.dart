import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// Tous les filtres de l'Explorer dans une feuille claire, une ligne par
/// filtre (« A · Carnet », maquette de Martin) : une seule ligne ouverte
/// à la fois. Chaque choix s'applique aussitôt à la carte ([onChanger],
/// 2026-12-07 : plus de « Valider ») ; [compter] dit en direct combien
/// d'adresses restent, et le bouton du bas ne fait que fermer.
///
/// Moment, période, cuisine, des proches (plusieurs à la fois), coups de
/// cœur, là où l'on revient, réseau étendu. Ni « Une Table » ni « Mon
/// histoire » (retirés le 2026-12-07).
Future<void> ouvrirFiltresExplorer(
  BuildContext context, {
  required FiltresCarte filtres,
  required List<ProfilPublic> personnes,
  required Future<int> Function(FiltresCarte filtres) compter,
  required ValueChanged<FiltresCarte> onChanger,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TablCouleurs.of(context).plein,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _FeuilleFiltres(
      filtres: filtres,
      personnes: personnes,
      compter: compter,
      onChanger: onChanger,
    ),
  );
}

/// Les lignes qui se déplient.
enum _Ligne { moment, periode, cuisine, proches }

class _FeuilleFiltres extends StatefulWidget {
  const _FeuilleFiltres({
    required this.filtres,
    required this.personnes,
    required this.compter,
    required this.onChanger,
  });

  final FiltresCarte filtres;
  final List<ProfilPublic> personnes;
  final Future<int> Function(FiltresCarte filtres) compter;
  final ValueChanged<FiltresCarte> onChanger;

  @override
  State<_FeuilleFiltres> createState() => _FeuilleFiltresState();
}

class _FeuilleFiltresState extends State<_FeuilleFiltres> {
  late FiltresCarte _f = widget.filtres;
  _Ligne? _ouverte;
  final _recherche = TextEditingController();

  /// Les proches montrés en tête : ceux choisis, tels qu'à l'ouverture
  /// de la ligne ou au dernier changement de la recherche (jamais sous le
  /// doigt, comme « Avec qui »).
  Set<String> _prochesEnTete = const {};

  /// Les adresses qui restent avec ces filtres ; `null` tant qu'on ne le
  /// sait pas.
  int? _compte;
  Timer? _attente;
  int _demande = 0;

  /// Un choix fait il y a moins de 250 ms, pas encore appliqué.
  bool _choixEnAttente = false;

  static const _moments = ['matin', 'midi', 'soir'];

  @override
  void initState() {
    super.initState();
    _compter(toutDeSuite: true);
  }

  @override
  void dispose() {
    // Un choix encore en attente s'applique quand même, une fois l'arbre
    // déverrouillé (la carte se redessine).
    if (_choixEnAttente) {
      final filtres = _f;
      final appliquer = widget.onChanger;
      scheduleMicrotask(() => appliquer(filtres));
    }
    _attente?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  void _changer(FiltresCarte f) {
    setState(() => _f = f);
    _choixEnAttente = true;
    _compter(appliquer: true);
  }

  /// Fermer : un choix en attente s'applique tout de suite.
  void _fermer() {
    if (_choixEnAttente) {
      _choixEnAttente = false;
      _attente?.cancel();
      widget.onChanger(_f);
    }
    Navigator.of(context).pop();
  }

  /// Une courte pause après chaque choix : plusieurs touchers à la suite
  /// n'appliquent et ne comptent qu'une fois.
  void _compter({bool toutDeSuite = false, bool appliquer = false}) {
    _attente?.cancel();
    _attente = Timer(
      toutDeSuite ? Duration.zero : const Duration(milliseconds: 250),
      () async {
        final filtres = _f;
        if (appliquer) {
          _choixEnAttente = false;
          widget.onChanger(filtres);
        }
        final numero = ++_demande;
        try {
          final compte = await widget.compter(filtres);
          if (mounted && numero == _demande) setState(() => _compte = compte);
        } catch (e) {
          debugPrint('Filtres : compte : $e');
        }
      },
    );
  }

  void _ouvrir(_Ligne ligne) => setState(() {
    _ouverte = _ouverte == ligne ? null : ligne;
    _recherche.clear();
    _prochesEnTete = Set.of(_f.personnesIds);
  });

  TablLigneCarnet _ligne(
    _Ligne ligne,
    String libelle,
    String valeur, {
    required bool actif,
    required Widget Function() contenu,
  }) => TablLigneCarnet(
    libelle: libelle,
    valeur: valeur,
    actif: actif,
    ouverte: _ouverte == ligne,
    onPresse: () => _ouvrir(ligne),
    contenu: _ouverte == ligne ? contenu() : const SizedBox.shrink(),
  );

  @override
  Widget build(BuildContext context) {
    final f = _f;
    final familles = famillesCuisine.keys.toList();
    final pseudos = [
      for (final p in widget.personnes)
        if (f.personnesIds.contains(p.id)) p.pseudo,
    ];
    final compte = _compte;
    return Padding(
      // Le champ « Chercher un proche » reste au-dessus du clavier.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SafeArea(
          top: false,
          child: TablFeuilleCarnet(
            compte: compte == null ? null : nombreAdresses(compte),
            libelleVoir: compte == null
                ? tr.voirLesAdresses
                : compte == 0
                ? tr.aucuneAdresse
                : tr.voirValeur(nombreAdresses(compte)),
            onVoir: _fermer,
            onFermer: _fermer,
            onToutEffacer: f.nombreActifs == 0
                ? null
                : () => _changer(FiltresCarte.aucun),
            lignes: [
              _ligne(
                _Ligne.moment,
                tr.moment,
                valeurMoment(f.moment),
                actif: f.moment != null,
                contenu: () => TablTuilesCarnet(
                  options: [
                    for (final m in _moments)
                      (
                        libelle: valeurMoment(m),
                        icone: switch (m) {
                          'matin' => Icons.free_breakfast_outlined,
                          'midi' => Icons.wb_sunny_outlined,
                          _ => Icons.nightlight_outlined,
                        },
                      ),
                  ],
                  choisies: {
                    for (var i = 0; i < _moments.length; i++)
                      if (f.moment == _moments[i]) i,
                  },
                  onBasculer: (i) => _changer(
                    f.copierAvec(
                      moment: () =>
                          f.moment == _moments[i] ? null : _moments[i],
                    ),
                  ),
                ),
              ),
              _ligne(
                _Ligne.periode,
                tr.periode,
                valeurPeriode(f.periode),
                actif: f.periode != PeriodeCarte.tout,
                contenu: () => TablSegmentsCarnet(
                  options: [for (final p in PeriodeCarte.values) p.libelle],
                  choisi: f.periode.index,
                  onChoisir: (i) =>
                      _changer(f.copierAvec(periode: PeriodeCarte.values[i])),
                ),
              ),
              _ligne(
                _Ligne.cuisine,
                tr.cuisine,
                valeurCuisine(f.familles),
                actif: f.familles.isNotEmpty,
                contenu: () => TablPastillesCarnet(
                  options: [for (final x in familles) libelleFamilleCuisine(x)],
                  choisies: {
                    for (var i = 0; i < familles.length; i++)
                      if (f.familles.contains(familles[i])) i,
                  },
                  onBasculer: (i) => _changer(
                    f.copierAvec(
                      familles: f.familles.contains(familles[i])
                          ? ({...f.familles}..remove(familles[i]))
                          : {...f.familles, familles[i]},
                    ),
                  ),
                ),
              ),
              if (widget.personnes.isNotEmpty)
                _ligne(
                  _Ligne.proches,
                  tr.desProches,
                  valeurProches(pseudos),
                  actif: f.personnesIds.isNotEmpty,
                  contenu: () => _rechercheProches(f),
                ),
              TablInterrupteurCarnet(
                libelle: tr.coupsDeCoeur,
                actif: f.coupsDeCoeur,
                onChanger: () =>
                    _changer(f.copierAvec(coupsDeCoeur: !f.coupsDeCoeur)),
              ),
              TablInterrupteurCarnet(
                libelle: tr.laOuOnRevient,
                actif: f.laOuOnRevient,
                onChanger: () =>
                    _changer(f.copierAvec(laOuOnRevient: !f.laOuOnRevient)),
              ),
              TablInterrupteurCarnet(
                libelle: libelleReseauEtendu,
                detail: detailReseauEtendu,
                actif: f.reseauEtendu,
                onChanger: () =>
                    _changer(f.copierAvec(reseauEtendu: !f.reseauEtendu)),
              ),
              const TablLegendeCarte(),
            ],
          ),
        ),
      ),
    );
  }

  /// « Des proches » : leurs photos, plusieurs à cocher ; sans rien
  /// taper, ceux choisis d'abord, puis les premiers proches ; en tapant,
  /// ceux dont le prénom commence par la saisie d'abord.
  Widget _rechercheProches(FiltresCarte f) {
    final requete = _recherche.text.trim();
    final trouves = prochesCorrespondants(
      widget.personnes,
      requete,
      max: requete.isEmpty ? 8 : 12,
    );
    final enTete = [
      if (requete.isEmpty)
        for (final p in widget.personnes)
          if (_prochesEnTete.contains(p.id)) p,
    ];
    final proches = [
      ...enTete,
      for (final p in trouves.proches)
        if (!enTete.contains(p)) p,
    ];
    final autres = trouves.autres;
    return TablRechercheProche(
      controleur: _recherche,
      // La recherche change : ceux choisis passent en tête.
      onChanged: (_) =>
          setState(() => _prochesEnTete = Set.of(_f.personnesIds)),
      aide: proches.isEmpty
          ? tr.aucunProcheNeSAppelle(requete)
          : autres == 0
          ? null
          : requete.isEmpty
          ? tr.etAutresAutresTapezUn(autres)
          : tr.etAutresAutresPrecisez(autres),
      proches: [
        for (final p in proches)
          ProcheAffiche(
            pseudo: p.pseudo,
            photoUrl: p.photoUrl,
            lettresSoulignees: debutCorrespondant(p.pseudo, requete),
            choisi: f.personnesIds.contains(p.id),
            onPresse: () => _changer(
              f.copierAvec(
                personnesIds: f.personnesIds.contains(p.id)
                    ? ({...f.personnesIds}..remove(p.id))
                    : {...f.personnesIds, p.id},
              ),
            ),
          ),
      ],
    );
  }
}

/// « Où cherchez-vous ? » : autour de moi, ou l'une des villes où mon
/// cercle a des adresses, avec leur nombre. Renvoie la ville choisie,
/// [autourDeMoi] pour « Autour de moi », `null` si la feuille est fermée.
Future<Object?> ouvrirOuChercher(
  BuildContext context, {
  required List<VilleCercle> villes,
  required String? villeActuelle,
  required bool positionConnue,
  required String Function(int nombre) compte,
}) {
  return showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TablCouleurs.of(context).pleinBas,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (contexte) {
      final c = TablCouleurs.of(contexte);
      Widget ligne({
        required IconData icone,
        required String titre,
        required String sousTitre,
        required bool actuelle,
        required Object valeur,
      }) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          // Le choix en cours : une carte bordée de la couleur du texte.
          child: Material(
            color: c.pleinBas,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              side: BorderSide(
                color: actuelle ? c.texte : c.bord,
                width: actuelle ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              ),
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.bordFin,
                ),
                child: Icon(icone, size: 18, color: c.texte),
              ),
              title: Text(titre, style: c.nom),
              subtitle: Text(
                sousTitre,
                style: c.petit.copyWith(color: c.texteDetail),
              ),
              trailing: actuelle
                  ? Icon(Icons.check_rounded, color: c.texte)
                  : null,
              onTap: () => Navigator.of(contexte).pop(valeur),
            ),
          ),
        );
      }

      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(contexte).height * 0.75,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              0,
              TablTokens.margeFeuille,
              TablTokens.espaceM,
            ),
            children: [
              TablTitreSection(texte: tr.ouCherchezVous),
              if (positionConnue)
                ligne(
                  icone: Icons.near_me_outlined,
                  titre: tr.autourDeMoi,
                  sousTitre: tr.lesAdressesPresDeVous,
                  actuelle: false,
                  valeur: autourDeMoi,
                ),
              for (final v in villes)
                ligne(
                  icone: Icons.place_outlined,
                  titre: v.nom,
                  sousTitre: compte(v.compte),
                  actuelle: v.nom == villeActuelle,
                  valeur: v,
                ),
              if (villes.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: TablTokens.espaceM,
                  ),
                  child: Text(tr.pasEncoreDeVilleIci, style: c.detail),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Ce que renvoie « Où cherchez-vous ? » pour « Autour de moi ».
const autourDeMoi = 'autour';
