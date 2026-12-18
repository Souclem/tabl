import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'creation_moment.dart';
import 'ecran_ajouter_souvenir.dart';
import 'feuille_choix_restaurant.dart';
import 'premiers_pas.dart';

import '../l10n/textes.dart';

/// « Ajouter plusieurs de manière intelligente » : on choisit les photos
/// de plusieurs repas, Tabl les range en repas (d'après leur date et
/// leur position, jamais leur contenu) et propose pour chacun le
/// restaurant le plus proche. On vérifie repas par repas — rien n'entre
/// dans le profil sans accord —, puis un bilan. Les photos déjà rangées
/// dans un souvenir sont ignorées. Se ferme sur le nombre de souvenirs
/// ajoutés.
class EcranImportSouvenirs extends StatefulWidget {
  const EcranImportSouvenirs({
    super.key,
    required this.souvenirService,
    required this.abonnementService,
    this.tableService,
    this.rechercheLieuService,
    this.positionService,
    this.choisirPhotos = photosDuTelephone,
  });

  final SouvenirService souvenirService;
  final AbonnementService abonnementService;
  final TableService? tableService;
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;
  final ChoisirPhotos choisirPhotos;

  @override
  State<EcranImportSouvenirs> createState() => _EcranImportSouvenirsState();
}

enum _Etape { accueil, lecture, revue, rien, bilan }

/// Un repas retrouvé, et ce qu'on en sait au fil de la revue.
class _Repas {
  _Repas(this.photos);

  List<PhotoChoisie> photos;
  Precompletion suggestion = Precompletion.rien;
  List<Coordonnees> endroits = const [];
  List<List<LieuRestaurant>> proches = const [];
  LieuRestaurant? lieu;

  /// Choisi par l'utilisateur : plus jamais remplacé par une proposition.
  bool lieuChoisi = false;
  bool rechercheEnCours = false;
  bool ajoute = false;
}

class _EcranImportSouvenirsState extends State<EcranImportSouvenirs>
    with PremiersPasDeLEcran<EcranImportSouvenirs> {
  _Etape _etape = _Etape.accueil;

  @override
  EcranGuide get ecranGuide => EcranGuide.importRepas;

  /// L'astuce, seulement avant de choisir.
  @override
  SituationGuide? get situationGuide =>
      _etape == _Etape.accueil ? const SituationGuide() : null;

  /// Pendant la lecture : combien de photos lues, sur combien.
  int _lues = 0;
  int _total = 0;

  List<_Repas> _repas = [];
  int _dejaImportees = 0;
  int _inexploitables = 0;
  final List<({LieuRestaurant lieu, DateSouvenir date})> _ajoutes = [];

  /// Les contours du monde, pour compter les pays du bilan : lus pendant
  /// qu'on choisit ; `null` tant qu'ils ne le sont pas.
  PaysDe? _paysDe;

  @override
  void initState() {
    super.initState();
    unawaited(_lirePays());
  }

  Future<void> _lirePays() async {
    try {
      final paysDe = await chargerPaysDuMonde();
      if (mounted) setState(() => _paysDe = paysDe);
    } catch (e) {
      // Sans eux, le bilan ne compte pas les pays.
      debugPrint('EcranImportSouvenirs: pays : $e');
    }
  }

  /// Les photos déjà rangées dans des souvenirs, demandées dès
  /// l'ouverture : elles arrivent pendant qu'on choisit.
  late Future<Set<String>> _empreintes = _chargerEmpreintes();

  Future<Set<String>> _chargerEmpreintes() async {
    try {
      return await widget.souvenirService.empreintesImportees();
    } catch (e) {
      // Sans elles, on importe quand même : au pire, un doublon.
      debugPrint('EcranImportSouvenirs: empreintes : $e');
      return const {};
    }
  }

  Future<void> _choisirPhotos() async {
    setState(() {
      _etape = _Etape.lecture;
      _lues = 0;
      _total = 0;
    });
    final List<Uint8List> octets;
    try {
      octets = await widget.choisirPhotos(nombreMaxPhotosImport);
    } catch (e) {
      debugPrint('EcranImportSouvenirs: photos : $e');
      if (!mounted) return;
      setState(() => _etape = _Etape.accueil);
      afficherErreur(context);
      return;
    }
    if (!mounted) return;
    if (octets.isEmpty) {
      setState(() => _etape = _Etape.accueil);
      return;
    }

    setState(() => _total = octets.length);
    final photos = <PhotoChoisie>[];
    for (final o in octets) {
      photos.add((octets: o, metadonnees: await lireMetadonnees(o)));
      if (!mounted) return;
      setState(() => _lues = photos.length);
    }
    final rangement = rangerEnRepas(photos, empreintes: await _empreintes);
    if (!mounted) return;
    setState(() {
      _repas = [for (final r in rangement.repas) _Repas(r)];
      _dejaImportees = rangement.dejaImportees;
      _inexploitables = rangement.inexploitables;
      _etape = _repas.isEmpty ? _Etape.rien : _Etape.revue;
    });
    for (final r in _repas) {
      _completer(r);
    }
  }

  /// Ce que les photos d'un repas disent (jour, moment, endroits), et le
  /// restaurant le plus proche, sauf s'il a été choisi.
  Future<void> _completer(_Repas repas) async {
    final suggestion = precompleter([
      for (final p in repas.photos) p.metadonnees,
    ], maintenant: DateTime.now());
    final position = suggestion.position;
    final endroits = [?position, ...suggestion.autresEndroits.take(2)];
    setState(() {
      repas.suggestion = suggestion;
      repas.endroits = endroits;
    });
    final service = widget.rechercheLieuService;
    if (service == null || endroits.isEmpty) {
      setState(() => repas.proches = const []);
      return;
    }
    setState(() => repas.rechercheEnCours = true);
    try {
      final proches = await Future.wait([
        for (var i = 0; i < endroits.length; i++)
          service.lieuxProches(
            latitude: endroits[i].latitude,
            longitude: endroits[i].longitude,
            limite: i == 0 ? 8 : 4,
          ),
      ]);
      if (!mounted || !identical(repas.endroits, endroits)) return;
      setState(() {
        repas.proches = proches;
        if (!repas.lieuChoisi) repas.lieu = proches.first.firstOrNull;
      });
    } catch (e) {
      debugPrint('EcranImportSouvenirs: lieux proches : $e');
    } finally {
      if (mounted) setState(() => repas.rechercheEnCours = false);
    }
  }

  Future<void> _changerLieu(_Repas repas) async {
    final choisi = await choisirRestaurant(
      context,
      rechercheLieuService: widget.rechercheLieuService,
      positionService: widget.positionService,
      endroits: repas.endroits,
      prochesParEndroit: repas.proches,
      choisi: repas.lieu,
    );
    if (choisi == null || !mounted) return;
    setState(() {
      repas.lieu = choisi;
      repas.lieuChoisi = true;
    });
  }

  /// Ce qu'on peut faire d'une photo d'un repas : la retirer, la passer
  /// au repas d'à côté, ou en faire un repas à part.
  Future<void> _toucherPhoto(_Repas repas, int index) async {
    final rang = _repas.indexOf(repas);
    final precedent = rang > 0 ? _repas[rang - 1] : null;
    final suivant = rang < _repas.length - 1 ? _repas[rang + 1] : null;
    final choix = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: TablCouleurs.of(context).plein,
      showDragHandle: true,
      builder: (contexte) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              child: Image.memory(
                repas.photos[index].octets,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: TablTokens.espaceS),
            if (precedent != null && !precedent.ajoute)
              _choix(
                contexte,
                'precedent',
                Icons.arrow_upward_rounded,
                tr.avecLeRepasDAvant,
              ),
            if (suivant != null && !suivant.ajoute)
              _choix(
                contexte,
                'suivant',
                Icons.arrow_downward_rounded,
                tr.avecLeRepasDApres,
              ),
            if (repas.photos.length > 1)
              _choix(
                contexte,
                'apart',
                Icons.call_split_rounded,
                tr.enFaireUnRepasA,
              ),
            _choix(
              contexte,
              'retirer',
              Icons.remove_circle_outline_rounded,
              tr.retirerCettePhoto,
            ),
          ],
        ),
      ),
    );
    if (choix == null || !mounted) return;
    final photo = repas.photos[index];
    final touches = <_Repas>{repas};
    setState(() {
      repas.photos = [...repas.photos]..removeAt(index);
      switch (choix) {
        case 'precedent':
          precedent!.photos = _parHeure([...precedent.photos, photo]);
          touches.add(precedent);
        case 'suivant':
          suivant!.photos = _parHeure([...suivant.photos, photo]);
          touches.add(suivant);
        case 'apart':
          final nouveau = _Repas([photo]);
          _repas.insert(rang + 1, nouveau);
          touches.add(nouveau);
      }
      _repas.removeWhere((r) => r.photos.isEmpty);
    });
    for (final r in touches) {
      if (_repas.contains(r)) _completer(r);
    }
  }

  Widget _choix(
    BuildContext contexte,
    String valeur,
    IconData icone,
    String libelle,
  ) {
    final c = TablCouleurs.of(contexte);
    return ListTile(
      leading: Icon(icone, color: c.texte),
      title: Text(libelle, style: c.corps),
      onTap: () => Navigator.of(contexte).pop(valeur),
    );
  }

  static List<PhotoChoisie> _parHeure(List<PhotoChoisie> photos) {
    final sansDate = DateTime(9999);
    return photos..sort(
      (a, b) => (a.metadonnees.prisLe ?? sansDate).compareTo(
        b.metadonnees.prisLe ?? sansDate,
      ),
    );
  }

  /// La suite : jour, moment, ressenti, mots, audience — sur l'écran
  /// d'un souvenir, déjà rempli.
  Future<void> _ajouter(_Repas repas) async {
    final ajoute = await Navigator.of(context).push<NouveauSouvenir>(
      MaterialPageRoute(
        builder: (_) => EcranAjouterSouvenir(
          souvenirService: widget.souvenirService,
          abonnementService: widget.abonnementService,
          photos: repas.photos,
          lieuPropose: repas.lieu,
          tableService: widget.tableService,
          rechercheLieuService: widget.rechercheLieuService,
          positionService: widget.positionService,
          choisirPhotos: widget.choisirPhotos,
        ),
      ),
    );
    if (ajoute == null || !mounted) return;
    HapticFeedback.lightImpact();
    setState(() {
      repas.ajoute = true;
      repas.lieu = ajoute.lieu;
      _ajoutes.add((lieu: ajoute.lieu, date: ajoute.date));
    });
  }

  void _ignorer(_Repas repas) => setState(() => _repas.remove(repas));

  bool get _resteAVerifier => _repas.any((r) => !r.ajoute);

  /// Quitter en pleine revue : ce qui est ajouté reste, le reste est
  /// abandonné — on le dit avant.
  Future<void> _quitter() async {
    if (_etape == _Etape.revue && _resteAVerifier) {
      final quitter = await demanderConfirmation(
        context,
        titre: tr.quitterLImportation,
        texte: tr.vosSouvenirsAjoutesSontConserves,
        action: tr.quitter,
        annuler: tr.continuerLaRevue,
      );
      if (quitter != true || !mounted) return;
    }
    Navigator.of(context).pop(_ajoutes.length);
  }

  void _terminer() {
    if (_ajoutes.isEmpty) {
      Navigator.of(context).pop(0);
      return;
    }
    setState(() => _etape = _Etape.bilan);
  }

  void _recommencer() {
    setState(() {
      _etape = _Etape.accueil;
      _repas = [];
      _empreintes = _chargerEmpreintes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (aQuitte, _) {
        if (!aQuitte) _quitter();
      },
      child: Scaffold(
        backgroundColor: c.fond,
        body: TablColonne(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.espaceM,
                    TablTokens.espaceS,
                    TablTokens.espaceM,
                    0,
                  ),
                  child: Row(
                    children: [
                      TablBoutonVerre(
                        icone: _etape == _Etape.accueil
                            ? Icons.arrow_back_rounded
                            : Icons.close_rounded,
                        libelle: tr.fermer,
                        onPresse: _quitter,
                      ),
                      const Spacer(),
                      if (_etape == _Etape.revue)
                        // « repas » ne prend pas de s.
                        Text(
                          tr.repasNombreRepas(_repas.length),
                          style: c.detail,
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch (_etape) {
                    _Etape.accueil => _accueil(),
                    _Etape.lecture => _lecture(),
                    _Etape.revue => _revue(),
                    _Etape.rien => _rien(),
                    _Etape.bilan => _bilan(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titre(String surtitre, String titre, {String? texte}) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TablSurtitreSouvenir(texte: surtitre),
        const SizedBox(height: TablTokens.espaceS),
        Text(titre, style: c.titreAccueil.copyWith(height: 1.15)),
        if (texte != null) ...[
          const SizedBox(height: TablTokens.espaceS),
          Text(texte, style: c.detail),
        ],
      ],
    );
  }

  Widget _accueil() {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        TablTokens.espaceL,
        TablTokens.margeFeuille,
        TablTokens.espaceM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titre(tr.importerDesPhotos, tr.troisTempsEtRienSans),
          const SizedBox(height: TablTokens.espaceL),
          TablEtapesImport(
            etapes: [
              (
                icone: Icons.photo_library_outlined,
                titre: tr.vousChoisissezDesPhotos,
                texte: tr.cellesDeVosRepasJusqu(nombreMaxPhotosImport),
              ),
              (
                icone: Icons.place_outlined,
                titre: tr.tablLesRangeEnRepas,
                texte: tr.dApresLeurDateLeur,
              ),
              (
                icone: Icons.check_rounded,
                titre: tr.vousVerifiez,
                texte: tr.rienNEntreDansVotre,
              ),
            ],
          ),
          const Spacer(),
          // Trois suffisent pour un Top 3 complet.
          Text(
            tr.commencezParVosTroisRestaurants,
            textAlign: TextAlign.center,
            style: c.corps.copyWith(color: c.texteDoux),
          ),
          const SizedBox(height: TablTokens.espaceM),
          TablCible(
            id: 'choisir-photos',
            rayon: TablTokens.arrondiBouton,
            marge: 5,
            child: TablBouton(
              libelle: tr.choisirDesPhotos,
              onPresse: _choisirPhotos,
            ),
          ),
          const SizedBox(height: TablTokens.espaceS),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline_rounded, size: 13, color: c.texteDetail),
              const SizedBox(width: 6),
              // Le texte peut grandir : il passe à la ligne.
              Flexible(
                child: Text(
                  tr.lesPhotosDejaImporteesSeront,
                  style: c.petit,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lecture() {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.all(TablTokens.margeFeuille),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            tr.lectureDeVosPhotos,
            textAlign: TextAlign.center,
            style: c.titreEcran,
          ),
          const SizedBox(height: TablTokens.espaceL),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              minHeight: 3,
              value: _total == 0 ? null : _lues / _total,
              color: c.texte,
              backgroundColor: c.plein,
            ),
          ),
          const SizedBox(height: TablTokens.espaceM),
          Text(
            _total == 0
                ? tr.preparationDeVosPhotos
                : tr.luesPhotosLuesSurTotal(_lues, _total),
            textAlign: TextAlign.center,
            style: c.detail,
          ),
        ],
      ),
    );
  }

  Widget _revue() {
    final c = TablCouleurs.of(context);
    final mentions = [
      if (_dejaImportees > 0)
        _dejaImportees == 1
            ? tr.n1PhotoDejaImporteeA
            : tr.dejaImporteesPhotosDejaImportees(_dejaImportees),
      if (_inexploitables > 0)
        _inexploitables == 1
            ? tr.n1PhotoSansDateNi
            : tr.inexploitablesPhotosSansDateNi(_inexploitables),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              TablTokens.espaceM,
              TablTokens.margeFeuille,
              TablTokens.espaceL,
            ),
            children: [
              _titre(
                tr.souvenirsDApresVosPhotos,
                tr.repasRetrouves,
                texte: tr.unRepasParCarteVerifiez,
              ),
              const SizedBox(height: TablTokens.espaceL),
              for (final r in _repas) ...[
                TablCarteRepas(
                  key: ObjectKey(r),
                  quand: _quand(r),
                  photos: [for (final p in r.photos) p.octets],
                  mention: mentionSansPosition(r.photos),
                  nomLieu: r.lieu?.nom,
                  detailLieu: r.lieu != null
                      ? detailLieuSouvenir(
                          r.lieu!,
                          repere: r.endroits.isEmpty
                              ? null
                              : RepereDistance.photo,
                        )
                      : r.rechercheEnCours
                      ? tr.rechercheDuRestaurant
                      : r.endroits.isEmpty
                      ? tr.cesPhotosNOntPas
                      : tr.aucunRestaurantTrouvePresDe,
                  ajoute: r.ajoute,
                  onToucherPhoto: (i) => _toucherPhoto(r, i),
                  onChangerLieu: () => _changerLieu(r),
                  onAjouter: r.lieu == null ? null : () => _ajouter(r),
                  onIgnorer: () => _ignorer(r),
                ),
                const SizedBox(height: TablTokens.espaceM),
              ],
              for (final m in mentions)
                Padding(
                  padding: const EdgeInsets.only(top: TablTokens.espaceXs),
                  child: Text(m, textAlign: TextAlign.center, style: c.petit),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeFeuille,
            TablTokens.espaceS,
            TablTokens.margeFeuille,
            TablTokens.espaceM,
          ),
          child: TablBouton(
            libelle: _ajoutes.isEmpty
                ? tr.terminer
                : tr.terminerValeur(tr.nbSouvenirs(_ajoutes.length)),
            onPresse: _terminer,
          ),
        ),
      ],
    );
  }

  /// "3 novembre 2023 · Dîner", ou "Date inconnue".
  String _quand(_Repas r) {
    final date = r.suggestion.date;
    if (date == null) return tr.dateInconnue;
    return [
      date.libelle,
      ?libelleMomentRepas(r.suggestion.moment ?? ''),
    ].join(' · ');
  }

  Widget _rien() {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.all(TablTokens.margeFeuille),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Center(child: TablPileDePhotos(hauteur: 90)),
          const SizedBox(height: TablTokens.espaceL),
          Text(
            tr.aucunRepasRetrouve,
            textAlign: TextAlign.center,
            style: c.titreEcran,
          ),
          const SizedBox(height: TablTokens.espaceS),
          Text(
            _dejaImportees > 0 && _inexploitables == 0
                ? tr.cesPhotosSontDejaDans
                : tr.cesPhotosNOntNi,
            textAlign: TextAlign.center,
            style: c.detail,
          ),
          const Spacer(),
          TablBouton(libelle: tr.choisirDAutresPhotos, onPresse: _recommencer),
        ],
      ),
    );
  }

  Widget _bilan() {
    final bilan = bilanImport(_ajoutes, paysDe: _paysDe);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        TablTokens.espaceL,
        TablTokens.margeFeuille,
        TablTokens.espaceM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _titre(tr.votreBilanPrive, tr.vosSouvenirsOntTrouveLeur),
          const SizedBox(height: TablTokens.espaceXl),
          TablBilanImport(
            chiffres: [
              (
                nombre: '${bilan.souvenirs}',
                libelle: bilan.souvenirs == 1
                    ? tr.souvenirAjoute
                    : tr.souvenirsAjoutes,
              ),
              (
                nombre: '${bilan.restaurants}',
                libelle: bilan.restaurants == 1
                    ? tr.restaurantMinuscule
                    : tr.restaurantsMinuscule,
              ),
              if (bilan.pays > 0)
                (nombre: '${bilan.pays}', libelle: tr.paysBilan(bilan.pays)),
            ],
            periode: bilan.periode,
          ),
          const Spacer(),
          TablBouton(
            libelle: tr.voirMesSouvenirs,
            onPresse: () => Navigator.of(context).pop(_ajoutes.length),
          ),
          const SizedBox(height: TablTokens.espaceS),
          TablBoutonTexte(
            libelle: tr.importerDAutresPhotos,
            onPresse: _recommencer,
          ),
        ],
      ),
    );
  }
}
