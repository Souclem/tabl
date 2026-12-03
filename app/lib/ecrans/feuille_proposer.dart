import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

/// « On y va ? » (maquette « 39a ») : les têtes des comptes que je suis,
/// une ou plusieurs à choisir, quand (ce soir, demain…), et l'envoi.
/// Chacune reçoit la proposition seule. Pour la fiche et l'Explorer.
///
/// [restaurantId] : l'identifiant du restaurant, qu'il faut peut-être
/// d'abord faire entrer dans Tabl (un lieu de l'annuaire).
Future<void> proposerUnRestaurant(
  BuildContext context, {
  required FicheRestaurantService fiche,
  required Future<String?> Function() restaurantId,
  required String nom,
  required List<ProfilPublic> personnes,
}) async {
  if (personnes.isEmpty) {
    afficherMessage(
      context,
      'Suivez quelqu\'un pour lui proposer une adresse.',
    );
    return;
  }
  final c = TablCouleurs.of(context);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.plein,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _FeuilleProposer(
      fiche: fiche,
      restaurantId: restaurantId,
      nom: nom,
      personnes: personnes,
    ),
  );
}

class _FeuilleProposer extends StatefulWidget {
  const _FeuilleProposer({
    required this.fiche,
    required this.restaurantId,
    required this.nom,
    required this.personnes,
  });

  final FicheRestaurantService fiche;
  final Future<String?> Function() restaurantId;
  final String nom;
  final List<ProfilPublic> personnes;

  @override
  State<_FeuilleProposer> createState() => _FeuilleProposerState();
}

class _FeuilleProposerState extends State<_FeuilleProposer> {
  final _choisis = <String>{};
  var _quand = QuandProposition.ceSoir;
  bool _enCours = false;

  Future<void> _envoyer() async {
    if (_choisis.isEmpty || _enCours) return;
    setState(() => _enCours = true);
    try {
      final id = await widget.restaurantId();
      if (id == null) throw StateError('restaurant introuvable');
      final choisis = [
        for (final p in widget.personnes)
          if (_choisis.contains(p.id)) p,
      ];
      await widget.fiche.proposer(
        id,
        a: [for (final p in choisis) p.id],
        quand: _quand,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      afficherMessage(
        context,
        messageProposition([for (final p in choisis) p.pseudo]),
      );
    } catch (e) {
      debugPrint('FeuilleProposer: $e');
      if (!mounted) return;
      setState(() => _enCours = false);
      afficherErreur(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeFeuille,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('On y va ?', style: c.titreEcran),
                  const SizedBox(height: 2),
                  Text('${widget.nom}, avec qui ?', style: c.detail),
                ],
              ),
            ),
            const SizedBox(height: TablTokens.espaceM),
            Flexible(
              child: GridView.count(
                shrinkWrap: true,
                crossAxisCount: 4,
                mainAxisSpacing: 12,
                crossAxisSpacing: 6,
                childAspectRatio: 0.78,
                padding: const EdgeInsets.symmetric(
                  horizontal: TablTokens.margeFeuille,
                ),
                children: [
                  for (final p in widget.personnes)
                    TablVisageAChoisir(
                      pseudo: p.pseudo,
                      photoUrl: p.photoUrl,
                      choisi: _choisis.contains(p.id),
                      onPresse: () => setState(() {
                        if (!_choisis.remove(p.id)) _choisis.add(p.id);
                      }),
                    ),
                ],
              ),
            ),
            const SizedBox(height: TablTokens.espaceM),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeFeuille,
                0,
                TablTokens.margeFeuille,
                TablTokens.espaceM,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TablPucesFormulaire(
                    puces: [
                      for (final q in QuandProposition.values)
                        (
                          libelle: q.libelle,
                          choisie: q == _quand,
                          onPresse: () => setState(() => _quand = q),
                        ),
                    ],
                  ),
                  const SizedBox(height: TablTokens.espaceM),
                  TablBouton(
                    libelle: libelleProposer(_choisis.length, _quand),
                    enCours: _enCours,
                    onPresse: _choisis.isEmpty ? null : _envoyer,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
