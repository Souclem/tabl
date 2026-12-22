import '../../l10n/textes.dart';

/// Qui peut voir une publication — trois modes exclusifs, jamais
/// combinés, pour qu'on comprenne toujours d'un coup d'œil qui voit
/// quoi (décision produit du 2026-10-16).
enum ModeAudience {
  /// Tous ceux qui ont le droit de voir le profil : les abonnés si le
  /// profil est privé, tous les utilisateurs de Tabl s'il est public.
  toutLeMonde('tout_le_monde'),

  /// Uniquement des Tables et/ou des personnes choisies.
  seulement('seulement'),

  /// Tout le monde, sauf des personnes choisies.
  sauf('sauf');

  const ModeAudience(this.valeur);

  /// Valeur de la colonne `souvenirs.visibilite`.
  final String valeur;

  static ModeAudience depuisValeur(String? valeur) => ModeAudience.values
      .firstWhere((m) => m.valeur == valeur, orElse: () => toutLeMonde);
}

/// L'audience choisie pour une publication.
///
/// [tableIds] ne compte qu'en mode [ModeAudience.seulement] ;
/// [personneIds] désigne les personnes autorisées en
/// [ModeAudience.seulement] et les personnes exclues en
/// [ModeAudience.sauf]. Les listes non pertinentes pour le mode sont
/// vidées par [normalisee] avant tout enregistrement.
class AudienceSouvenir {
  const AudienceSouvenir({
    required this.mode,
    this.tableIds = const {},
    this.personneIds = const {},
  });

  static const toutLeMonde = AudienceSouvenir(mode: ModeAudience.toutLeMonde);

  final ModeAudience mode;
  final Set<String> tableIds;
  final Set<String> personneIds;

  /// "Seulement…" sans personne ni Table ne montrerait le post à
  /// personne : on ne laisse pas enregistrer ça.
  bool get estValide =>
      mode != ModeAudience.seulement ||
      tableIds.isNotEmpty ||
      personneIds.isNotEmpty;

  /// [estValide], avec les personnes identifiées ([tagues]) : elles
  /// voient toujours le moment ([ContexteAudience.personnesVisibles]), un
  /// « Seulement… »
  /// qui n'a qu'elles leur est bien montré.
  bool estValideAvec(Set<String> tagues) =>
      estValide || (mode == ModeAudience.seulement && tagues.isNotEmpty);

  /// La même audience, débarrassée de ce qui ne compte pas pour son mode.
  AudienceSouvenir normalisee() => switch (mode) {
    ModeAudience.toutLeMonde => toutLeMonde,
    ModeAudience.seulement => this,
    ModeAudience.sauf => AudienceSouvenir(
      mode: ModeAudience.sauf,
      personneIds: personneIds,
    ),
  };

  AudienceSouvenir copierAvec({
    ModeAudience? mode,
    Set<String>? tableIds,
    Set<String>? personneIds,
  }) {
    return AudienceSouvenir(
      mode: mode ?? this.mode,
      tableIds: tableIds ?? this.tableIds,
      personneIds: personneIds ?? this.personneIds,
    );
  }
}

/// Ce qu'il faut savoir sur le compte courant pour calculer la portée
/// d'une audience — chargé une fois à l'ouverture de la feuille "Qui
/// peut voir ?", puis tous les calculs sont instantanés.
class ContexteAudience {
  const ContexteAudience({
    required this.profilPrive,
    required this.abonnesIds,
    required this.membresParTable,
  });

  final bool profilPrive;

  /// Abonnés acceptés (ceux qui me suivent).
  final Set<String> abonnesIds;

  /// Membres actifs de chacune de mes Tables, moi exclu.
  final Map<String, Set<String>> membresParTable;

  /// Les personnes qui verront la publication, ou `null` si c'est "tous
  /// les utilisateurs de Tabl" (profil public, hors "Seulement…") — pas
  /// un nombre qu'on peut afficher.
  ///
  /// Les identifiées ([tagues], « Avec qui ») en sont toujours, quelle que
  /// soit l'audience, exclusion comprise (2026-12-07) : on ne dit jamais à
  /// quelqu'un qu'il était là sans le lui montrer. C'est la base qui en
  /// décide (`peut_voir_souvenir`, migration 20261207020000) en lisant le
  /// tag à chaque fois : retirer le tag le rend à l'audience choisie, rien
  /// n'est recopié dans l'audience.
  Set<String>? personnesVisibles(
    AudienceSouvenir audience, {
    Set<String> tagues = const {},
  }) {
    switch (audience.mode) {
      case ModeAudience.seulement:
        return {
          ...audience.personneIds,
          for (final id in audience.tableIds) ...?membresParTable[id],
          ...tagues,
        };
      case ModeAudience.toutLeMonde:
      case ModeAudience.sauf:
        if (!profilPrive) return null;
        return {
          ...audience.mode == ModeAudience.sauf
              ? abonnesIds.difference(audience.personneIds)
              : abonnesIds,
          ...tagues,
        };
    }
  }
}

/// Libellé court d'une audience, pour la ligne "👁 …" du formulaire de
/// publication.
String libelleAudience(
  AudienceSouvenir audience, {
  required Map<String, String> nomsTables,
  required Map<String, String> pseudos,
}) {
  switch (audience.mode) {
    case ModeAudience.toutLeMonde:
      return tr.toutLeMonde;
    case ModeAudience.sauf:
      final n = audience.personneIds.length;
      return n == 0 ? tr.toutLeMonde : tr.toutLeMondeSaufNbPersonnes(n);
    case ModeAudience.seulement:
      final noms = [
        for (final id in audience.tableIds) ?nomsTables[id],
        for (final id in audience.personneIds) ?pseudos[id],
      ];
      if (noms.isEmpty) return tr.seulement;
      if (noms.length <= 2) return tr.seulementPseudo(noms.join(', '));
      return tr.seulementValeurValeur2(
        noms.take(2).join(', '),
        noms.length - 2,
      );
  }
}
