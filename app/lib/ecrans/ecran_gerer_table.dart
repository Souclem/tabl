import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// Gérer une Table (megaprompt Bloc 3, règle 56) : renommer, inviter,
/// retirer un membre, quitter, supprimer — tout existait déjà côté
/// `TableService`, rien n'était branché à un écran avant cet ajout.
///
/// Renommer / inviter / retirer / supprimer sont réservés à un admin
/// actif (la RLS le vérifie de toute façon ; ce filtrage côté UI n'est
/// qu'un confort, jamais la seule barrière) — "Quitter" reste ouvert à
/// tout membre, y compris un admin.
class EcranGererTable extends StatefulWidget {
  const EcranGererTable({
    super.key,
    required this.table,
    required this.tableService,
    required this.abonnementService,
  });

  final GroupeTable table;
  final TableService tableService;
  final AbonnementService abonnementService;

  @override
  State<EcranGererTable> createState() => _EcranGererTableState();
}

class _EcranGererTableState extends State<EcranGererTable> {
  late GroupeTable _table = widget.table;
  late final _nom = TextEditingController(text: _table.nom);
  bool _renommageEnCours = false;

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  Future<void> _rafraichir() async {
    final table = await widget.tableService.table(widget.table.id);
    if (!mounted) return;
    setState(() => _table = table);
  }

  Future<void> _renommer() async {
    final nom = _nom.text.trim();
    if (nom.isEmpty || nom == _table.nom) return;
    setState(() => _renommageEnCours = true);
    try {
      await widget.tableService.renommer(_table.id, nom);
      await _rafraichir();
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => _renommageEnCours = false);
    }
  }

  Future<void> _inviter() async {
    final c = TablCouleurs.of(context);
    final amis = await widget.abonnementService.mesRelations();
    if (!mounted) return;
    final dejaMembres = _table.membres.map((m) => m.profilId).toSet();
    final candidats = amis.where((a) => !dejaMembres.contains(a.id)).toList();
    final choisi = await showModalBottomSheet<ProfilPublic>(
      context: context,
      backgroundColor: c.plein,
      builder: (_) => _SheetChoixAmi(candidats: candidats),
    );
    if (choisi == null || !mounted) return;
    try {
      await widget.tableService.inviter(_table.id, choisi.id);
      await _rafraichir();
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    }
  }

  Future<void> _retirer(MembreTable membre) async {
    final confirme = await _confirmer(
      titre: tr.retirerPseudo(membre.pseudo),
      message: tr.pseudoNAuraPlusAcces(membre.pseudo),
      libelleAction: tr.retirer,
    );
    if (!confirme || !mounted) return;
    try {
      await widget.tableService.retirerMembre(_table.id, membre.profilId);
      await _rafraichir();
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    }
  }

  Future<void> _quitter() async {
    final confirme = await _confirmer(
      titre: tr.quitterNom(_table.nom),
      message: tr.vousNAurezPlusAcces,
      libelleAction: tr.quitter,
    );
    if (!confirme || !mounted) return;
    try {
      await widget.tableService.quitter(_table.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    }
  }

  Future<void> _supprimer() async {
    final confirme = await _confirmer(
      titre: tr.supprimerQuoi(_table.nom),
      message: tr.laTableDisparaitPourTous,
      libelleAction: tr.supprimer,
    );
    if (!confirme || !mounted) return;
    try {
      await widget.tableService.supprimer(_table.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      afficherErreur(context);
    }
  }

  Future<bool> _confirmer({
    required String titre,
    required String message,
    required String libelleAction,
  }) async {
    final confirme = await demanderConfirmation(
      context,
      titre: titre,
      texte: message,
      action: libelleAction,
      destructive: true,
    );
    return confirme;
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final estAdmin = _table.jeSuisAdmin;
    return Scaffold(
      backgroundColor: c.fond,
      body: TablColonne(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.espaceL,
                  TablTokens.espaceM,
                  TablTokens.espaceL,
                  0,
                ),
                child: TablTitreAvecRetour(
                  titre: tr.gererLaTable,
                  onRetour: () => Navigator.of(context).pop(false),
                  ecart: TablTokens.espaceM,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(TablTokens.espaceL),
                  children: [
                    TablChampTexte(
                      libelle: tr.nom,
                      controleur: _nom,
                      longueurMax: longueurMaxNomTable,
                      indication: _table.nom,
                      actif: estAdmin,
                      onChanged: (_) => setState(() {}),
                    ),
                    if (estAdmin) ...[
                      const SizedBox(height: TablTokens.espaceS),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TablBouton(
                          libelle: tr.renommer,
                          enCours: _renommageEnCours,
                          onPresse:
                              _nom.text.trim().isNotEmpty &&
                                  _nom.text.trim() != _table.nom
                              ? _renommer
                              : null,
                        ),
                      ),
                    ],
                    const SizedBox(height: TablTokens.espaceL),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(tr.membres, style: c.titreFeuille),
                        if (estAdmin)
                          TextButton(
                            onPressed: _inviter,
                            child: Text(tr.inviter),
                          ),
                      ],
                    ),
                    const SizedBox(height: TablTokens.espaceXs),
                    for (final membre in _table.membres)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(membre.pseudo, style: c.corps),
                        subtitle: Text(
                          statutDuMembre(membre),
                          style: c.detail.copyWith(color: c.texteDetail),
                        ),
                        trailing: estAdmin && !membre.estAdmin
                            ? IconButton(
                                icon: Icon(Icons.close, color: c.texteDetail),
                                tooltip: tr.retirer,
                                onPressed: () => _retirer(membre),
                              )
                            : null,
                      ),
                    const SizedBox(height: TablTokens.espaceXl),
                    OutlinedButton(
                      onPressed: _quitter,
                      child: Text(tr.quitterLaTable),
                    ),
                    if (estAdmin) ...[
                      const SizedBox(height: TablTokens.espaceS),
                      OutlinedButton(
                        onPressed: _supprimer,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: c.erreur,
                          side: BorderSide(color: c.erreur),
                        ),
                        child: Text(tr.supprimerLaTable),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetChoixAmi extends StatelessWidget {
  const _SheetChoixAmi({required this.candidats});

  final List<ProfilPublic> candidats;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(TablTokens.espaceL),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr.inviter, style: c.titreFeuille),
            const SizedBox(height: TablTokens.espaceS),
            if (candidats.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: TablTokens.espaceM,
                ),
                child: Text(
                  tr.toutesVosRelationsSontDeja,
                  style: c.detail.copyWith(color: c.texteDetail),
                ),
              )
            else
              for (final ami in candidats)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(ami.pseudo, style: c.corps),
                  onTap: () => Navigator.of(context).pop(ami),
                ),
          ],
        ),
      ),
    );
  }
}
