import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import 'couverture_table.dart';

import '../../l10n/textes.dart';

/// Une row de "Vos Tables" (megaprompt Bloc 3, règles 6-9, 74) : visuel
/// compact, nom, nombre de membres, UNE seule information utile — jamais
/// un empilement de compteurs sur la même ligne.
class TablLigneTable extends StatelessWidget {
  const TablLigneTable({
    super.key,
    required this.nom,
    required this.nombreMembres,
    required this.etatTexte,
    required this.actionRequise,
    required this.onTap,
    this.emoji,
    this.visuelUrls = const [],
  });

  final String nom;
  final String? emoji;
  final List<String> visuelUrls;
  final int nombreMembres;
  final String etatTexte;
  final bool actionRequise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final sousTitre = nombreMembres == 1
        ? tr.n1Personne
        : tr.nombreMembresActifsPersonnes(nombreMembres);
    return Semantics(
      label: tr.nomTableDeNombreMembres(nom, nombreMembres, etatTexte),
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceS),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: TablCouvertureTable(
                  urls: visuelUrls,
                  arrondi: TablTokens.espaceS,
                ),
              ),
              const SizedBox(width: TablTokens.espaceM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      emoji == null ? nom : '$nom $emoji',
                      style: c.titreFeuille,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sousTitre,
                      style: c.detail.copyWith(color: c.texteDetail),
                    ),
                    Text(
                      etatTexte,
                      style: c.detail.copyWith(
                        color: actionRequise ? c.accentTexte : c.texteDetail,
                        fontWeight: actionRequise
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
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
