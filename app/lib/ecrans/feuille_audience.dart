import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'feuille_avec_qui.dart';

import '../l10n/textes.dart';

/// Ouvre la feuille « Qui peut voir ? » — la même à la création d'une
/// publication et depuis le « ⋯ » d'un post déjà publié, jamais une page
/// à part. Retourne l'audience choisie, ou `null` si la feuille est
/// fermée sans enregistrer.
///
/// Dans le verre des feuilles de la publication (2026-12-07) : trois
/// choix — Tout le monde, Seulement…, Tout le monde sauf… — et, pour les
/// deux derniers, les personnes à cocher comme dans « Avec qui »
/// ([ChoixPersonnes] : leur photo, une recherche). Les Tables n'y sont
/// plus tant qu'elles ne servent pas.
///
/// [amisTaguesIds] : amis tagués comme présents. Ils voient toujours le
/// moment ([ContexteAudience.personnesVisibles]) : leur ligne le dit, et ne se coche
/// ni ne se décoche.
///
/// [donnees] : déjà chargées par l'appelant s'il en a besoin lui aussi
/// (le formulaire de publication), sinon chargées ici.
Future<AudienceSouvenir?> ouvrirFeuilleAudience(
  BuildContext context, {
  required AudienceSouvenir audienceInitiale,
  required AbonnementService abonnementService,
  TableService? tableService,
  Future<DonneesAudience>? donnees,
  Set<String> amisTaguesIds = const {},
}) {
  return showModalBottomSheet<AudienceSouvenir>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: TablSurPhoto.voileFeuille,
    builder: (_) => _FeuilleAudience(
      audienceInitiale: audienceInitiale,
      donnees:
          donnees ?? chargerDonneesAudience(abonnementService, tableService),
      amisTaguesIds: amisTaguesIds,
    ),
  );
}

/// Tout ce qu'il faut pour afficher la feuille, chargé en une fois.
Future<DonneesAudience> chargerDonneesAudience(
  AbonnementService abonnementService,
  TableService? tableService,
) async {
  final resultats = await Future.wait<Object>([
    abonnementService.monProfilEstPrive(),
    abonnementService.mesAbonnesIds(),
    abonnementService.mesRelations(),
    tableService?.mesTables() ?? Future.value(<ResumeTable>[]),
  ]);
  final tables = resultats[3] as List<ResumeTable>;
  final membres =
      await tableService?.membresActifsParTable([
        for (final t in tables) t.id,
      ]) ??
      const <String, Set<String>>{};
  return DonneesAudience(
    contexte: ContexteAudience(
      profilPrive: resultats[0] as bool,
      abonnesIds: resultats[1] as Set<String>,
      membresParTable: membres,
    ),
    relations: resultats[2] as List<ProfilPublic>,
    tables: tables,
  );
}

class DonneesAudience {
  const DonneesAudience({
    required this.contexte,
    required this.relations,
    required this.tables,
  });

  final ContexteAudience contexte;
  final List<ProfilPublic> relations;
  final List<ResumeTable> tables;
}

class _FeuilleAudience extends StatefulWidget {
  const _FeuilleAudience({
    required this.audienceInitiale,
    required this.donnees,
    required this.amisTaguesIds,
  });

  final AudienceSouvenir audienceInitiale;
  final Future<DonneesAudience> donnees;
  final Set<String> amisTaguesIds;

  @override
  State<_FeuilleAudience> createState() => _FeuilleAudienceState();
}

class _FeuilleAudienceState extends State<_FeuilleAudience> {
  late AudienceSouvenir _audience = widget.audienceInitiale;

  void _choisirMode(ModeAudience mode) {
    if (mode == _audience.mode) return;
    // Les personnes choisies n'ont pas le même sens d'un mode à l'autre
    // (autorisées vs exclues) : on repart d'une liste vide.
    setState(() => _audience = AudienceSouvenir(mode: mode));
  }

  void _basculerPersonne(String id) {
    final ids = {..._audience.personneIds};
    if (!ids.remove(id)) ids.add(id);
    setState(() => _audience = _audience.copierAvec(personneIds: ids));
  }

  @override
  Widget build(BuildContext context) {
    return TablCadreFeuilleCreation(
      titre: tr.quiPeutVoir,
      libelleAction: tr.enregistrer,
      enAccent: true,
      onAction: _audience.estValideAvec(widget.amisTaguesIds)
          ? () => Navigator.of(context).pop(_audience.normalisee())
          : null,
      contenu: FutureBuilder<DonneesAudience>(
        future: widget.donnees,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            debugPrint('FeuilleAudience: ${snapshot.error}');
            return _Message(texte: messageErreurGenerique);
          }
          final donnees = snapshot.data;
          if (donnees == null) {
            return const Padding(
              padding: EdgeInsets.all(TablTokens.espaceL),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _contenu(donnees);
        },
      ),
    );
  }

  Widget _contenu(DonneesAudience donnees) {
    final mode = _audience.mode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TablOptionCreation(
          titre: tr.toutLeMonde,
          icone: Icons.public_rounded,
          coche: mode == ModeAudience.toutLeMonde,
          onPresse: () => _choisirMode(ModeAudience.toutLeMonde),
        ),
        TablOptionCreation(
          titre: tr.seulement,
          detail: tr.desPersonnes,
          icone: Icons.person_outline_rounded,
          coche: mode == ModeAudience.seulement,
          onPresse: () => _choisirMode(ModeAudience.seulement),
        ),
        TablOptionCreation(
          titre: tr.toutLeMondeSauf,
          detail: tr.desPersonnes,
          icone: Icons.person_off_outlined,
          coche: mode == ModeAudience.sauf,
          onPresse: () => _choisirMode(ModeAudience.sauf),
        ),
        if (mode != ModeAudience.toutLeMonde)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ChoixPersonnes(
              // Un autre mode, une autre liste : rien en tête.
              key: ValueKey(mode),
              personnes: donnees.relations,
              selection: _audience.personneIds,
              onBasculer: _basculerPersonne,
              // Identifiées : elles le voient, dans un mode comme dans
              // l'autre (cochées pour « Seulement… », jamais exclues).
              verrouilles: widget.amisTaguesIds,
              cocheVerrouille: mode == ModeAudience.seulement,
              titreEnTete: mode == ModeAudience.seulement
                  ? tr.peuventVoir
                  : tr.neVerrontPas,
              aucune: tr.personnePourLInstantSuivez,
            ),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(TablTokens.espaceL),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: TablTokens.policeCreation.copyWith(
          fontSize: 13.5,
          fontWeight: FontWeight.w400,
          color: TablCouleurs.nuit.texteDetail,
        ),
      ),
    );
  }
}
