import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_profil_autre.dart';
import 'moderation.dart';

import '../l10n/textes.dart';

/// Réglages → « Comptes bloqués » : les comptes que j'ai bloqués, pour
/// les débloquer. Leur profil n'apparaît plus nulle part ailleurs : sans
/// cette liste, un blocage serait sans retour.
class EcranComptesBloques extends StatefulWidget {
  const EcranComptesBloques({
    super.key,
    required this.abonnementService,
    required this.souvenirService,
  });

  final AbonnementService abonnementService;

  /// Pour ouvrir le profil d'un compte de la liste.
  final SouvenirService souvenirService;

  @override
  State<EcranComptesBloques> createState() => _EcranComptesBloquesState();
}

class _EcranComptesBloquesState extends State<EcranComptesBloques> {
  /// `null` : pas encore lue.
  List<ProfilPublic>? _bloques;
  bool _erreur = false;
  final Set<String> _enCours = {};

  AbonnementService get _abonnements => widget.abonnementService;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final bloques = await _abonnements.comptesBloques();
      if (!mounted) return;
      setState(() {
        _bloques = bloques;
        _erreur = false;
      });
    } catch (e) {
      debugPrint('Comptes bloqués : $e');
      if (mounted) setState(() => _erreur = true);
    }
  }

  Future<void> _debloquer(ProfilPublic profil) async {
    setState(() => _enCours.add(profil.id));
    final fait = await debloquerCompte(
      context,
      abonnements: _abonnements,
      profilId: profil.id,
      pseudo: profil.pseudo,
    );
    if (!mounted) return;
    setState(() {
      _enCours.remove(profil.id);
      if (fait) {
        _bloques = [...?_bloques]..removeWhere((p) => p.id == profil.id);
      }
    });
  }

  Future<void> _ouvrirProfil(ProfilPublic profil) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranProfilAutre(
          profilId: profil.id,
          pseudo: profil.pseudo,
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
        ),
      ),
    );
    // Débloqué depuis son profil : la liste suit.
    if (mounted) await _charger();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final bloques = _bloques;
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
                  titre: tr.comptesBloques,
                  onRetour: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: switch ((bloques, _erreur)) {
                  (_, true) => TablEtatVide(
                    icone: Icons.wifi_off_rounded,
                    titre: tr.listeIndisponible,
                    texte: tr.verifiezVotreConnexion,
                    action: TablPetitBouton(
                      libelle: tr.reessayer,
                      onPresse: () {
                        setState(() => _erreur = false);
                        _charger();
                      },
                    ),
                  ),
                  (null, _) => const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: TablChargementLune(),
                    ),
                  ),
                  (final liste?, _) when liste.isEmpty => TablEtatVide(
                    icone: Icons.block_rounded,
                    titre: tr.aucunCompteBloque,
                    texte: tr.unCompteBloqueNeVoit,
                  ),
                  (final liste?, _) => ListView(
                    padding: EdgeInsets.fromLTRB(
                      TablTokens.margeEcran,
                      TablTokens.espaceM,
                      TablTokens.margeEcran,
                      MediaQuery.paddingOf(context).bottom +
                          TablTokens.espaceXl,
                    ),
                    children: [
                      TablListeGroupee(
                        lignes: [
                          for (final profil in liste)
                            TablLignePersonne(
                              pseudo: profil.pseudo,
                              photoUrl: profil.photoUrl,
                              onPresse: () => _ouvrirProfil(profil),
                              actions: [
                                TablPetitBouton(
                                  libelle: tr.debloquer,
                                  onPresse: _enCours.contains(profil.id)
                                      ? null
                                      : () => _debloquer(profil),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
