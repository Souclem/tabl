import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// « Avec qui ? » : qui était à table. Une recherche, ceux avec qui l'on a
/// été [recentsIds] récemment en tête, puis les [personnes] suivies ou qui
/// suivent, une par ligne, avec leur photo et une case ronde
/// ([ChoixPersonnes]). Chaque personne touchée est cochée ou décochée
/// aussitôt : [onChange] reçoit la sélection entière à chaque geste, « OK »
/// ne fait que fermer. Au-delà de [nombreMaxTagues], toucher une personne
/// de plus vibre sans la cocher.
Future<void> ouvrirFeuilleAvecQui(
  BuildContext context, {
  required List<ProfilPublic> personnes,
  required Set<String> selection,
  required ValueChanged<Set<String>> onChange,
  List<String> recentsIds = const [],
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: TablSurPhoto.voileFeuille,
    builder: (_) => _FeuilleAvecQui(
      personnes: personnes,
      selection: Set.of(selection),
      recentsIds: recentsIds,
      onChange: onChange,
    ),
  );
}

class _FeuilleAvecQui extends StatefulWidget {
  const _FeuilleAvecQui({
    required this.personnes,
    required this.selection,
    required this.recentsIds,
    required this.onChange,
  });

  final List<ProfilPublic> personnes;
  final Set<String> selection;
  final List<String> recentsIds;
  final ValueChanged<Set<String>> onChange;

  @override
  State<_FeuilleAvecQui> createState() => _FeuilleAvecQuiState();
}

class _FeuilleAvecQuiState extends State<_FeuilleAvecQui> {
  void _basculer(String id) {
    final selection = widget.selection;
    if (!selection.contains(id) && selection.length >= nombreMaxTagues) {
      HapticFeedback.mediumImpact();
      return;
    }
    setState(() {
      if (!widget.selection.remove(id)) widget.selection.add(id);
    });
    widget.onChange(Set.of(widget.selection));
  }

  @override
  Widget build(BuildContext context) {
    return TablCadreFeuilleCreation(
      titre: tr.avecQui,
      note: noteAvecQui(widget.selection.length),
      libelleAction: tr.ok,
      onAction: () => Navigator.of(context).pop(),
      contenu: ChoixPersonnes(
        personnes: widget.personnes,
        selection: widget.selection,
        onBasculer: _basculer,
        recentsIds: widget.recentsIds,
        aucune: tr.personneATaguerPourL,
      ),
    );
  }
}

/// Choisir des personnes, dans une feuille de la publication : une
/// recherche, puis une ligne par personne, avec sa photo et une case
/// ronde. « Avec qui » et « Qui peut voir ? » (2026-12-07).
///
/// Les personnes cochées montent en tête ([titreEnTete]), mais jamais
/// sous le doigt : une ligne touchée reste où elle est, cochée, comme dans
/// Instagram ou WhatsApp ; la liste se réordonne quand la recherche change
/// (effacée, elles sont en tête) ou à la prochaine ouverture. En
/// cherchant, les cochées passent d'abord parmi les résultats.
class ChoixPersonnes extends StatefulWidget {
  const ChoixPersonnes({
    super.key,
    required this.personnes,
    required this.selection,
    required this.onBasculer,
    required this.aucune,
    this.recentsIds = const [],
    this.titreEnTete,
    this.verrouilles = const {},
    this.cocheVerrouille = true,
  });

  /// Celles qui ne se touchent pas ici (les identifiées, dans « Qui peut
  /// voir ? ») : cochées ou non selon [cocheVerrouille], « Identifié ·
  /// voit le moment » sous leur nom.
  final Set<String> verrouilles;
  final bool cocheVerrouille;

  final List<ProfilPublic> personnes;
  final Set<String> selection;
  final ValueChanged<String> onBasculer;

  /// Ce qu'on lit quand il n'y a personne à choisir.
  final String aucune;

  /// « Récemment à table avec vous », sous celles cochées.
  final List<String> recentsIds;
  final String? titreEnTete;

  @override
  State<ChoixPersonnes> createState() => _ChoixPersonnesState();
}

class _ChoixPersonnesState extends State<ChoixPersonnes> {
  final _recherche = TextEditingController();

  /// Celles montrées en tête : les cochées, telles qu'à l'ouverture ou au
  /// dernier changement de la recherche.
  late Set<String> _enTete = Set.of(widget.selection);

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  Widget _option(ProfilPublic p) {
    final verrouillee = widget.verrouilles.contains(p.id);
    return TablOptionCreation(
      titre: p.pseudo,
      detail: verrouillee ? tr.identifieVoitLeMoment : null,
      // Profil : on choisit avec qui, la toucher la coche.
      avatar: TablAvatar(pseudo: p.pseudo, photoUrl: p.photoUrl, rayon: 18),
      coche: verrouillee
          ? widget.cocheVerrouille
          : widget.selection.contains(p.id),
      onPresse: verrouillee
          ? HapticFeedback.lightImpact
          : () => widget.onBasculer(p.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final personnes = widget.personnes;
    final legende = TablTokens.policeCreation.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      color: c.texteDetail,
    );
    if (personnes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(widget.aucune, style: legende),
      );
    }
    final cherche = _recherche.text.trim().isNotEmpty;
    final trouvees = filtrerPersonnes(personnes, _recherche.text);
    final parId = {for (final p in personnes) p.id: p};
    final enTete = [for (final id in _enTete) ?parId[id]];
    final recents = [
      for (final id in widget.recentsIds)
        if (!_enTete.contains(id)) ?parId[id],
    ];
    final List<ProfilPublic> liste = cherche
        ? [
            for (final p in trouvees)
              if (_enTete.contains(p.id)) p,
            for (final p in trouvees)
              if (!_enTete.contains(p.id)) p,
          ]
        : [
            for (final p in trouvees)
              if (!widget.recentsIds.contains(p.id) && !_enTete.contains(p.id))
                p,
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TablRechercheCreation(
          controleur: _recherche,
          longueurMax: null,
          indication: tr.chercherUnePersonne,
          // La recherche change : les cochées passent en tête.
          onChanged: (_) => setState(() => _enTete = Set.of(widget.selection)),
        ),
        if (!cherche && enTete.isNotEmpty) ...[
          TablRubriqueCreation(widget.titreEnTete ?? tr.avecVous),
          for (final p in enTete) _option(p),
        ],
        if (!cherche && recents.isNotEmpty) ...[
          TablRubriqueCreation(tr.recemmentATableAvecVous),
          for (final p in recents) _option(p),
        ],
        if (cherche || liste.isNotEmpty)
          TablRubriqueCreation(
            cherche ? tr.resultats : tr.vosAbonnesEtAbonnements,
          ),
        if (cherche && liste.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(tr.aucunePersonneTrouvee, style: legende),
          ),
        for (final p in liste) _option(p),
      ],
    );
  }
}
