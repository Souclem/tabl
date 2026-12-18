import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';
import 'ouvrir_profil.dart';

/// Répondre à « Tu me conseilles d'y aller ? », d'après le prototype : la
/// question reçue, trois réponses en un toucher, un mot si on veut, et
/// c'est envoyé — en privé, seul celui qui demande le lira. Se ferme sur
/// `true` une fois la réponse envoyée.
class EcranRepondreAvis extends StatefulWidget {
  const EcranRepondreAvis({
    super.key,
    required this.avisService,
    required this.demandeId,
    required this.demandeur,
    required this.question,
    this.demandeurPhotoUrl,
    this.restaurantNom,
    this.demandeurId,
  });

  final AvisService avisService;
  final String demandeId;

  /// "Martin".
  final String demandeur;
  final String? demandeurPhotoUrl;

  /// Son compte : sa tête ou son nom touchés ouvrent son profil.
  final String? demandeurId;

  /// "Tu me conseilles d'aller chez Osteria Bella ?".
  final String question;
  final String? restaurantNom;

  @override
  State<EcranRepondreAvis> createState() => _EcranRepondreAvisState();
}

class _EcranRepondreAvisState extends State<EcranRepondreAvis> {
  ReponseAvis? _reponse;
  final _mot = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    _mot.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    final reponse = _reponse;
    if (reponse == null) return;
    setState(() => _enCours = true);
    try {
      await widget.avisService.repondre(
        widget.demandeId,
        reponse,
        mot: _mot.text,
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      Navigator.of(context).pop(true);
      afficherMessage(context, tr.reponseEnvoyeeADemandeur(widget.demandeur));
    } catch (e) {
      debugPrint('EcranRepondreAvis: $e');
      if (!mounted) return;
      setState(() => _enCours = false);
      afficherErreur(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final reponse = _reponse;
    return Scaffold(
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TablBoutonRetour(
                    onPresse: () => Navigator.of(context).pop(),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceL,
                    TablTokens.margeFeuille,
                    TablTokens.espaceL,
                  ),
                  children: [
                    TablVersProfil(
                      pseudo: widget.demandeur,
                      onPresse: switch (widget.demandeurId) {
                        final id? => () => ouvrirProfilDePersonne(
                          context,
                          id: id,
                          pseudo: widget.demandeur,
                        ),
                        null => null,
                      },
                      child: Row(
                        children: [
                          TablAvatar(
                            pseudo: widget.demandeur,
                            photoUrl: widget.demandeurPhotoUrl,
                            rayon: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tr.demandeurVousDemande(widget.demandeur),
                              style: c.corps.copyWith(
                                fontWeight: FontWeight.w600,
                                color: c.texte,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: TablTokens.espaceM),
                    Text(
                      tr.entreGuillemets(widget.question),
                      style: c.titreSerif.copyWith(
                        fontSize: 26,
                        height: 1.25,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: TablTokens.espaceXl),
                    Text(tr.repondezEnUnToucherVotre, style: c.detail),
                    const SizedBox(height: TablTokens.espaceM - 4),
                    for (final r in ReponseAvis.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TablChoixReponse(
                          emoji: r.emoji,
                          libelle: r.libelle,
                          choisie: reponse == r,
                          onPresse: () {
                            HapticFeedback.selectionClick();
                            setState(() => _reponse = r);
                          },
                        ),
                      ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      alignment: Alignment.topCenter,
                      child: reponse == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(
                                top: TablTokens.espaceM,
                              ),
                              child: TablChampTexte(
                                libelle: tr.ajouterUnMotQuestion,
                                controleur: _mot,
                                longueurMax: longueurMaxMotAvis,
                                indication: reponse == ReponseAvis.depend
                                    ? tr.unePhraseSuffitAExpliquer
                                    : tr.facultatif,
                                lignes: 2,
                              ),
                            ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TablBouton(
                      libelle: tr.envoyerMaReponse,
                      enCours: _enCours,
                      onPresse: reponse == null ? null : _envoyer,
                    ),
                    TablBoutonTexte(
                      libelle: tr.plusTard,
                      onPresse: () => Navigator.of(context).pop(),
                    ),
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
