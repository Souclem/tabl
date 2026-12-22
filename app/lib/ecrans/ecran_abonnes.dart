import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_profil_autre.dart';
import 'gestion_suggestions.dart';

import '../l10n/textes.dart';

/// Écran "Abonnés" : répondre aux demandes reçues, voir ses abonnés et
/// ses abonnements (suivi asymétrique type Instagram), et trouver des
/// personnes par pseudo — la recherche remplace les listes tant qu'elle
/// n'est pas vide. Toucher une personne ouvre son profil. Des
/// suggestions de gens à suivre passent au-dessus des listes.
///
/// Pas encore d'invitation par lien.
class EcranAbonnes extends StatefulWidget {
  const EcranAbonnes({
    super.key,
    required this.abonnementService,
    required this.souvenirService,
    this.ongletAbonnes = true,
  });

  /// L'onglet ouvert à l'arrivée : abonnés (par défaut) ou abonnements.
  final bool ongletAbonnes;

  final AbonnementService abonnementService;

  /// Pour ouvrir le profil d'une personne de la liste.
  final SouvenirService souvenirService;

  @override
  State<EcranAbonnes> createState() => _EcranAbonnesState();
}

class _EcranAbonnesState extends State<EcranAbonnes>
    with GestionSuggestions<EcranAbonnes> {
  final _recherche = TextEditingController();

  List<DemandeAbonnement> _demandes = [];
  List<ProfilPublic> _resultats = [];
  List<ProfilPublic> _abonnes = [];
  List<ProfilPublic> _abonnements = [];
  late bool _ongletAbonnes = widget.ongletAbonnes;
  bool _chargementDemandes = true;

  /// Les listes ont été chargées au moins une fois : les rechargements
  /// suivants (après chaque geste) se font sans sablier.
  bool _charge = false;

  /// Une recherche part ou attend sa réponse : pas encore de « personne
  /// de ce nom ».
  bool _rechercheEnCours = false;
  final Set<String> _idsEnCours = {};
  Timer? _debounceRecherche;

  @override
  AbonnementService get abonnementService => widget.abonnementService;

  @override
  Future<void> ouvrirProfilSuggere(String profilId, String pseudo) async {
    await _ouvrirProfil(profilId, pseudo);
    if (mounted) chargerSuggestions();
  }

  /// Suivi depuis une suggestion : les listes et leurs compteurs suivent.
  @override
  void apresSuiviSuggere(StatutAbonnement statut) => _chargerDemandes();

  @override
  void initState() {
    super.initState();
    _chargerDemandes();
    chargerSuggestions();
  }

  @override
  void dispose() {
    _debounceRecherche?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  /// Attend une courte pause dans la frappe avant de chercher : sinon
  /// chaque caractère tapé déclenche un aller-retour réseau séparé.
  void _rechercherAvecDebounce(String requete) {
    // Bascule tout de suite entre listes et résultats de recherche.
    setState(() => _rechercheEnCours = requete.trim().isNotEmpty);
    _debounceRecherche?.cancel();
    if (requete.trim().isEmpty) return;
    _debounceRecherche = Timer(
      const Duration(milliseconds: 350),
      () => _rechercher(requete),
    );
  }

  Future<void> _chargerDemandes() async {
    setState(() => _chargementDemandes = true);
    try {
      final resultats = await Future.wait<Object>([
        widget.abonnementService.demandesRecues(),
        widget.abonnementService.abonnesEtAbonnements(),
      ]);
      if (!mounted) return;
      final listes =
          resultats[1]
              as ({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements});
      setState(() {
        _demandes = resultats[0] as List<DemandeAbonnement>;
        _abonnes = listes.abonnes;
        _abonnements = listes.abonnements;
        _charge = true;
      });
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _chargementDemandes = false);
    }
  }

  Future<void> _rechercher(String requete) async {
    try {
      final resultats = await widget.abonnementService.rechercher(requete);
      if (!mounted || _recherche.text != requete) return;
      setState(() {
        _resultats = resultats;
        _rechercheEnCours = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _rechercheEnCours = false);
      afficherErreur(context);
    }
  }

  /// Le profil d'une personne ; au retour, les listes sont rechargées
  /// (un abonnement a pu changer depuis son profil).
  Future<void> _ouvrirProfil(String id, String pseudo) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranProfilAutre(
          profilId: id,
          pseudo: pseudo,
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
        ),
      ),
    );
    if (!mounted) return;
    await _chargerDemandes();
  }

  Future<void> _suivre(ProfilPublic profil) => _agir(profil.id, () async {
    final statut = await widget.abonnementService.suivre(profil.id);
    _remplacerResultat(profil.id, statut);
    actualiserSuggestion(profil.id, statut);
    await _chargerDemandes();
  });

  Future<void> _arreterDeSuivre(ProfilPublic profil) =>
      _agir(profil.id, () async {
        await widget.abonnementService.arreterDeSuivre(profil.id);
        _remplacerResultat(profil.id, StatutAbonnement.aucun);
        actualiserSuggestion(profil.id, StatutAbonnement.aucun);
        await _chargerDemandes();
      });

  /// Retire un abonné : même opération que refuser sa demande.
  Future<void> _retirerAbonne(ProfilPublic profil) =>
      _agir(profil.id, () async {
        await widget.abonnementService.refuserDemande(profil.id);
        await _chargerDemandes();
      });

  Future<void> _accepter(DemandeAbonnement demande) =>
      _agir(demande.suiveurId, () async {
        await widget.abonnementService.accepterDemande(demande.suiveurId);
        await _chargerDemandes();
      });

  Future<void> _refuser(DemandeAbonnement demande) =>
      _agir(demande.suiveurId, () async {
        await widget.abonnementService.refuserDemande(demande.suiveurId);
        await _chargerDemandes();
      });

  Future<void> _agir(String id, Future<void> Function() action) async {
    setState(() => _idsEnCours.add(id));
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _idsEnCours.remove(id));
    }
  }

  void _remplacerResultat(String id, StatutAbonnement statut) {
    setState(() {
      _resultats = _resultats
          .map((p) => p.id == id ? _avecStatut(p, statut) : p)
          .toList();
    });
  }

  ProfilPublic _avecStatut(ProfilPublic p, StatutAbonnement statut) =>
      p.copierAvec(statut: statut);

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final enRecherche = _recherche.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: c.fond,
      body: TablColonne(
        child: SafeArea(
          bottom: false,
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
                child: TablTitreAvecRetour(
                  titre: tr.abonnes,
                  onRetour: () => Navigator.of(context).pop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeEcran,
                  TablTokens.espaceM,
                  TablTokens.margeEcran,
                  TablTokens.espaceS,
                ),
                child: TablBarreRecherche(
                  controleur: _recherche,
                  indication: tr.trouverDesPersonnes,
                  onChanged: _rechercherAvecDebounce,
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    bottom:
                        MediaQuery.paddingOf(context).bottom +
                        TablTokens.espaceXl,
                  ),
                  children: enRecherche
                      ? _resultatsRecherche()
                      : _demandesEtRelations(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _resultatsRecherche() {
    if (_resultats.isEmpty) {
      return [
        if (_rechercheEnCours)
          const _Sablier()
        else
          TablEtatVide(
            icone: Icons.search_off_rounded,
            titre: tr.personneDeCeNom,
            texte: tr.verifiezLOrthographeDuPseudo,
          ),
      ];
    }
    return [
      _groupe([
        for (final profil in _resultats)
          TablLignePersonne(
            pseudo: profil.pseudo,
            photoUrl: profil.photoUrl,
            precision: _precision(profil),
            onPresse: () => _ouvrirProfil(profil.id, profil.pseudo),
            actions: [?_boutonSuivi(profil)],
          ),
      ]),
    ];
  }

  List<Widget> _demandesEtRelations() {
    final c = TablCouleurs.of(context);
    if (!_charge) {
      // Pas encore lues, ou la lecture a échoué : la lune, ou de quoi
      // réessayer (une liste vide, avant).
      return [
        if (_chargementDemandes)
          const _Sablier()
        else
          Padding(
            padding: const EdgeInsets.all(TablTokens.espaceXl),
            child: Column(
              children: [
                Text(
                  messageErreurGenerique,
                  textAlign: TextAlign.center,
                  style: c.corps.copyWith(color: c.texteDetail),
                ),
                const SizedBox(height: TablTokens.espaceM),
                TablBouton(
                  secondaire: true,
                  libelle: tr.reessayer,
                  onPresse: _chargerDemandes,
                ),
              ],
            ),
          ),
      ];
    }
    final liste = _ongletAbonnes ? _abonnes : _abonnements;
    return [
      if (_demandes.isNotEmpty) ...[
        _Section(
          titre: _demandes.length == 1
              ? tr.demande
              : tr.demandesDemandesNombre(_demandes.length),
        ),
        _groupe([
          for (final demande in _demandes)
            TablLignePersonne(
              pseudo: demande.pseudo,
              photoUrl: demande.photoUrl,
              precision: tr.veutVousSuivre,
              actionsDessous: true,
              onPresse: () => _ouvrirProfil(demande.suiveurId, demande.pseudo),
              actions: [
                TablPetitBouton(
                  libelle: tr.accepter,
                  plein: true,
                  onPresse: _idsEnCours.contains(demande.suiveurId)
                      ? null
                      : () => _accepter(demande),
                ),
                TablPetitBouton(
                  libelle: tr.refuser,
                  onPresse: _idsEnCours.contains(demande.suiveurId)
                      ? null
                      : () => _refuser(demande),
                ),
              ],
            ),
        ]),
        const SizedBox(height: TablTokens.espaceM),
      ],
      if (carteSuggestions case final carte?) ...[
        const SizedBox(height: TablTokens.espaceS),
        carte,
        const SizedBox(height: TablTokens.espaceL),
      ],
      TablOngletsTexte(
        libelles: [
          tr.abonnesAbonnesNombre(_abonnes.length),
          tr.abonnementsAbonnementsNombre(_abonnements.length),
        ],
        index: _ongletAbonnes ? 0 : 1,
        onChoisir: (i) => setState(() => _ongletAbonnes = i == 0),
      ),
      const SizedBox(height: TablTokens.espaceS),
      if (liste.isEmpty)
        _ongletAbonnes
            ? TablEtatVide(
                icone: Icons.people_outline_rounded,
                titre: tr.personneNeVousSuitEncore,
                texte: tr.ceuxQuiVousSuiventApparaitront,
              )
            : TablEtatVide(
                icone: Icons.person_search_rounded,
                titre: tr.vousNeSuivezPersonne,
                texte: tr.cherchezUnPseudoCiDessus,
              )
      else if (_ongletAbonnes)
        _groupe([
          for (final profil in liste)
            TablLignePersonne(
              pseudo: profil.pseudo,
              photoUrl: profil.photoUrl,
              precision: _precisionAbonne(profil),
              onPresse: () => _ouvrirProfil(profil.id, profil.pseudo),
              actions: [
                if (profil.statut == StatutAbonnement.aucun)
                  TablPetitBouton(
                    libelle: tr.suivreEnRetour,
                    plein: true,
                    onPresse: _idsEnCours.contains(profil.id)
                        ? null
                        : () => _suivre(profil),
                  ),
                IconButton(
                  tooltip: tr.options,
                  visualDensity: VisualDensity.compact,
                  onPressed: _idsEnCours.contains(profil.id)
                      ? null
                      : () => _optionsAbonne(profil),
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: c.texteDetail,
                  ),
                ),
              ],
            ),
        ])
      else
        _groupe([
          for (final profil in liste)
            TablLignePersonne(
              pseudo: profil.pseudo,
              photoUrl: profil.photoUrl,
              precision: _precision(profil),
              onPresse: () => _ouvrirProfil(profil.id, profil.pseudo),
              actions: [?_boutonSuivi(profil)],
            ),
        ]),
    ];
  }

  /// Des personnes groupées dans une carte pleine, à la marge de l'écran.
  Widget _groupe(List<Widget> lignes) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: TablTokens.margeEcran),
    child: TablListeGroupee(lignes: lignes),
  );

  /// « Retirer » derrière « ⋯ » : un geste rare, qu'on ne fait pas par
  /// mégarde en parcourant la liste.
  Future<void> _optionsAbonne(ProfilPublic profil) async {
    final retirer = await TablFeuilleMenu.ouvrir<bool>(
      context,
      options: [
        OptionFeuilleMenu(
          valeur: true,
          icone: Icons.person_remove_outlined,
          libelle: tr.retirerDeMesAbonnes,
          detail: tr.pseudoNeVerraPlusVos(profil.pseudo),
          destructive: true,
        ),
      ],
    );
    if (retirer == true && mounted) _retirerAbonne(profil);
  }

  /// Ce que la personne fait de son côté, en plus discret sous son nom.
  String? _precision(ProfilPublic profil) {
    if (profil.statut == StatutAbonnement.demandeRecue) {
      return tr.veutVousSuivre;
    }
    return profil.meSuit ? tr.vousSuit : null;
  }

  /// Un abonné : il me suit déjà, par définition ; ce qui compte, c'est
  /// où j'en suis avec lui.
  String? _precisionAbonne(ProfilPublic profil) => switch (profil.statut) {
    StatutAbonnement.abonne => tr.vousVousSuivez,
    StatutAbonnement.demandeEnvoyee => tr.demandeEnvoyee,
    _ => null,
  };

  /// Suivre, ou où en est mon suivi ; rien si c'est elle qui m'a fait une
  /// demande (elle est dans « Demandes »).
  Widget? _boutonSuivi(ProfilPublic profil) {
    final enCours = _idsEnCours.contains(profil.id);
    return switch (profil.statut) {
      StatutAbonnement.aucun => TablPetitBouton(
        libelle: profil.meSuit ? tr.suivreEnRetour : tr.suivre,
        plein: true,
        onPresse: enCours ? null : () => _suivre(profil),
      ),
      StatutAbonnement.demandeEnvoyee => TablPetitBouton(
        libelle: tr.demandeEnvoyee,
        onPresse: enCours ? null : () => _arreterDeSuivre(profil),
      ),
      StatutAbonnement.abonne => TablPetitBouton(
        libelle: tr.abonne,
        onPresse: enCours ? null : () => _arreterDeSuivre(profil),
      ),
      StatutAbonnement.demandeRecue => null,
    };
  }
}

/// Titre de section, comme dans les notifications.
class _Section extends StatelessWidget {
  const _Section({required this.titre});

  final String titre;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      TablTokens.margeEcran,
      TablTokens.espaceM,
      TablTokens.margeEcran,
      0,
    ),
    child: TablTitreSection(texte: titre),
  );
}

class _Sablier extends StatelessWidget {
  const _Sablier();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(TablTokens.espaceXl),
      child: Center(
        child: SizedBox(width: 22, height: 22, child: TablChargementLune()),
      ),
    );
  }
}
