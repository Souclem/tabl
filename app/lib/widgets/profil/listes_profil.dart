import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../verre.dart';

import '../../l10n/textes.dart';

/// Le titre d'une rubrique de l'onglet Listes : « Mes listes 4 », et à
/// droite son action (« Tout voir »).
class TablEnTeteRubrique extends StatelessWidget {
  const TablEnTeteRubrique({
    super.key,
    required this.titre,
    this.compte,
    this.sousTitre,
    this.action,
  });

  final String titre;

  /// « 4 », discret après le titre.
  final String? compte;

  /// « Toutes vos adresses, ville par ville. »
  final String? sousTitre;
  final ({String libelle, VoidCallback onPresse})? action;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final action = this.action;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeEcran,
        TablTokens.espaceL,
        TablTokens.espaceS,
        TablTokens.espaceS,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(titre, style: c.titreFeuille),
              if (compte != null) ...[
                const SizedBox(width: TablTokens.espaceS),
                Text(compte!, style: c.detail),
              ],
              const Spacer(),
              if (action != null)
                TextButton(
                  onPressed: action.onPresse,
                  child: Text(
                    action.libelle,
                    style: c.detail.copyWith(color: c.accentTexte),
                  ),
                ),
            ],
          ),
          if (sousTitre != null) Text(sousTitre!, style: c.detail),
        ],
      ),
    );
  }
}

/// Une liste en carte : son nom, ses trois premiers restaurants, « 4
/// restaurants · Liège » ; un cadenas si elle est privée, « de Léa » si
/// c'est celle d'un autre.
class TablCarteListe extends StatelessWidget {
  const TablCarteListe({
    super.key,
    required this.nom,
    required this.apercu,
    required this.resume,
    required this.onPresse,
    this.privee = false,
    this.auteur,
  });

  final String nom;

  /// Les noms de ses premiers restaurants (trois au plus s'affichent).
  final List<String> apercu;

  /// « 4 restaurants · Liège ».
  final String resume;
  final bool privee;

  /// « de Léa » : une liste enregistrée ; `null` : la mienne.
  final String? auteur;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: nom,
      child: TablCartePleine(
        onTap: onPresse,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: c.nom,
                  ),
                ),
                if (privee)
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: c.texteDetail,
                  ),
              ],
            ),
            if (auteur != null)
              Text(
                auteur!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.petit,
              ),
            const SizedBox(height: TablTokens.espaceS),
            for (var i = 0; i < apercu.length && i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  '${i + 1}. ${apercu[i]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: c.detail.copyWith(color: c.texte),
                ),
              ),
            const Spacer(),
            Text(
              resume,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: c.petit,
            ),
          ],
        ),
      ),
    );
  }
}

/// « Nouvelle liste », à côté des listes.
class TablCarteNouvelleListe extends StatelessWidget {
  const TablCarteNouvelleListe({super.key, required this.onPresse});

  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: tr.nouvelleListe,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPresse,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TablTokens.arrondiL),
            border: Border.all(color: c.bordFort),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add_rounded, color: c.accentTexte, size: 28),
              const SizedBox(height: TablTokens.espaceXs),
              Text(tr.nouvelleListe, style: c.detail),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une ville des guides : « Liège », « 12 adresses », et ses premiers
/// restaurants.
class TablLigneGuide extends StatelessWidget {
  const TablLigneGuide({
    super.key,
    required this.ville,
    required this.detail,
    required this.onPresse,
  });

  final String ville;

  /// « 12 adresses · Tuttara, Bibo… ».
  final String detail;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onPresse,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.margeEcran,
            vertical: 12,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: c.pleinBas,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.location_city_rounded,
                  size: 20,
                  color: c.accentTexte,
                ),
              ),
              const SizedBox(width: TablTokens.espaceM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ville, style: c.nom),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.detail,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.texteDetail),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un restaurant d'une liste, numéroté ; en modification, ses boutons
/// pour le remonter et le retirer.
class TablLigneListe extends StatelessWidget {
  const TablLigneListe({
    super.key,
    required this.rang,
    required this.nom,
    required this.ville,
    this.onPresse,
    this.onMonter,
    this.onRetirer,
  });

  final int rang;
  final String nom;
  final String ville;

  /// Ouvre le restaurant ; `null` en modification.
  final VoidCallback? onPresse;

  /// En modification : le remonter d'un rang (`null` pour le premier).
  final VoidCallback? onMonter;

  /// En modification : le retirer de la liste.
  final VoidCallback? onRetirer;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final enModification = onRetirer != null;
    return InkWell(
      onTap: onPresse,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TablTokens.margeEcran,
          10,
          enModification ? TablTokens.espaceXs : TablTokens.margeEcran,
          10,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Text(
                '$rang',
                style: c.titreFeuille.copyWith(color: c.accentTexte),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.nom,
                  ),
                  if (ville.trim().isNotEmpty) Text(ville, style: c.detail),
                ],
              ),
            ),
            if (enModification) ...[
              IconButton(
                tooltip: tr.remonter,
                onPressed: onMonter,
                icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                color: c.texte,
                disabledColor: c.texteIndication,
              ),
              IconButton(
                tooltip: tr.retirer,
                onPressed: onRetirer,
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                color: c.erreur,
              ),
            ] else if (onPresse != null)
              Icon(Icons.chevron_right_rounded, color: c.texteDetail),
          ],
        ),
      ),
    );
  }
}
