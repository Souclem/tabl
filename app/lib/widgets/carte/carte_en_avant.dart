import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../avatar.dart';
import 'icones_apercu.dart';

import '../../l10n/textes.dart';

/// L'adresse en avant de l'Explorer, dans la liste entrouverte, exactement
/// comme dans sa maquette (variante 40a) : son nom, sa cuisine, son quartier
/// et sa distance ; sa note à droite ; les visages de ceux qui y sont allés
/// et leur nombre ; puis quatre boutons, du moins au plus utile, pour le
/// pouce droit — Proposer, Itinéraire, Garder, Ouvrir la fiche.
///
/// Toucher son nom ouvre la fiche, comme « Ouvrir la fiche » ([onOuvrir]).
///
/// Composant pur : tout arrive prêt à afficher.
class TablCarteEnAvant extends StatelessWidget {
  const TablCarteEnAvant({
    super.key,
    required this.nom,
    required this.detail,
    required this.qui,
    required this.envie,
    required this.onProposer,
    required this.onEnvie,
    required this.onOuvrir,
    this.note,
    this.titreNote,
    this.visages = const [],
    this.onVisage,
    this.distance,
    this.onItineraire,
  });

  final String nom;

  /// "Bistronomie · Le Carré · 150 m".
  final String detail;

  /// "4,6", et ce qu'elle résume ("Note 2026") ; `null` : pas de note.
  final String? note;
  final String? titreNote;

  /// Quatre au plus.
  final List<({String pseudo, String? photoUrl})> visages;

  /// Une tête touchée, par sa place dans [visages] : son profil.
  final ValueChanged<int>? onVisage;

  /// "12 proches".
  final String qui;

  /// "150 m", dans le bouton Itinéraire ; `null` : l'icône seule.
  final String? distance;
  final bool envie;
  final VoidCallback onProposer;

  /// `null` : on ne sait pas où il est, pas d'itinéraire.
  final VoidCallback? onItineraire;
  final VoidCallback onEnvie;
  final VoidCallback onOuvrir;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    final note = this.note;
    final titreNote = this.titreNote;
    final onItineraire = this.onItineraire;
    final distance = this.distance;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: TablApercuCarte.rembourrage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GestureDetector(
              onTap: onOuvrir,
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nom,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: a.nom,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: a.detail,
                        ),
                      ],
                    ),
                  ),
                  if (note != null) ...[
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        TablNoteSurCinq(
                          note: note,
                          style: a.note,
                          styleSurCinq: a.surCinq,
                        ),
                        if (titreNote != null) ...[
                          const SizedBox(height: 2),
                          Text(titreNote, style: a.titreNote),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: TablApercuCarte.ecart),
            SizedBox(
              height: TablApercuCarte.visage,
              child: Row(
                children: [
                  if (visages.isNotEmpty) ...[
                    TablVisagesApercu(
                      visages: visages,
                      taille: TablApercuCarte.visage,
                      anneau: a.fond,
                      onPresse: onVisage,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      qui,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: a.qui,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: TablApercuCarte.ecart),
            Row(
              children: [
                TablBoutonApercu(
                  libelle: tr.proposerSuggest,
                  onPresse: onProposer,
                  largeur: TablApercuCarte.boutonProposer,
                  hauteur: TablApercuCarte.boutonProposer,
                  fond: a.pastille,
                  child: TablIconeApercu(
                    IconeApercu.proposer,
                    taille: 19,
                    couleur: a.encre,
                  ),
                ),
                const SizedBox(width: TablApercuCarte.ecartBoutons),
                if (onItineraire != null) ...[
                  TablBoutonApercu(
                    libelle: tr.itineraire,
                    onPresse: onItineraire,
                    hauteur: TablApercuCarte.boutonItineraire,
                    fond: a.pastille,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TablIconeApercu(
                            IconeApercu.itineraire,
                            taille: 19,
                            couleur: a.encre,
                          ),
                          if (distance != null) ...[
                            const SizedBox(width: 4),
                            Text(distance, maxLines: 1, style: a.distance),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: TablApercuCarte.ecartBoutons),
                ],
                TablBoutonGarderApercu(
                  gardee: envie,
                  onPresse: onEnvie,
                  taille: TablApercuCarte.boutonGarder,
                  tailleIcone: 24,
                  fond: a.pastille,
                  contour: true,
                ),
                const SizedBox(width: TablApercuCarte.ecartBoutons),
                Expanded(
                  child: TablBoutonApercu(
                    libelle: tr.ouvrirLaFiche,
                    onPresse: onOuvrir,
                    hauteur: TablApercuCarte.boutonGarder,
                    fond: a.encre,
                    // Une longue distance ou un petit téléphone : le texte
                    // rétrécit plutôt que d'être coupé.
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(tr.ouvrirLaFiche, style: a.ouvrir),
                            const SizedBox(width: 6),
                            Text('›', style: a.ouvrir.copyWith(color: a.or)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// « 4,6/5 », le « /5 » posé sur la ligne de la note.
class TablNoteSurCinq extends StatelessWidget {
  const TablNoteSurCinq({
    super.key,
    required this.note,
    required this.style,
    required this.styleSurCinq,
  });

  final String note;
  final TextStyle style;
  final TextStyle styleSurCinq;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(note, style: style),
      const SizedBox(width: 2),
      Text('/5', style: styleSurCinq),
    ],
  );
}

/// Des visages en file, chacun mordant sur le précédent, séparés par un
/// anneau de la couleur du fond.
class TablVisagesApercu extends StatelessWidget {
  const TablVisagesApercu({
    super.key,
    required this.visages,
    required this.taille,
    required this.anneau,
    this.onPresse,
  });

  final List<({String pseudo, String? photoUrl})> visages;
  final double taille;
  final Color anneau;

  /// Une tête touchée : son profil ([TablVersProfil]) ; `null` : les
  /// têtes vont avec ce qui les entoure.
  final ValueChanged<int>? onPresse;

  @override
  Widget build(BuildContext context) {
    // Le même recouvrement, à la taille des visages.
    final pas =
        taille * (1 - TablApercuCarte.chevauchement / TablApercuCarte.visage);
    return SizedBox(
      width: taille + pas * (visages.length - 1),
      height: taille,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, v) in visages.indexed)
            Positioned(
              left: pas * i,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: anneau,
                      spreadRadius: TablApercuCarte.anneau,
                    ),
                  ],
                ),
                child: TablVersProfil(
                  pseudo: v.pseudo,
                  onPresse: onPresse == null ? null : () => onPresse!(i),
                  child: TablAvatar(
                    pseudo: v.pseudo,
                    photoUrl: v.photoUrl,
                    rayon: taille / 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Le signet : gardée, il se remplit et prend l'encre, doré.
class TablBoutonGarderApercu extends StatelessWidget {
  const TablBoutonGarderApercu({
    super.key,
    required this.gardee,
    required this.onPresse,
    required this.taille,
    required this.tailleIcone,
    required this.fond,
    this.contour = false,
  });

  final bool gardee;
  final VoidCallback onPresse;
  final double taille;
  final double tailleIcone;

  /// Tant qu'elle n'est pas gardée.
  final Color fond;

  /// Cerclé d'encre.
  final bool contour;

  @override
  Widget build(BuildContext context) {
    final a = TablApercuCarte.of(context);
    return TablBoutonApercu(
      libelle: gardee ? tr.retirerDeMesEnvies : tr.garderPourPlusTard,
      onPresse: onPresse,
      largeur: taille,
      hauteur: taille,
      fond: gardee ? a.encre : fond,
      contour: contour ? a.encre : null,
      child: TablIconeApercu(
        gardee ? IconeApercu.gardee : IconeApercu.garder,
        taille: tailleIcone,
        couleur: gardee ? a.or : a.encre,
      ),
    );
  }
}

/// Un bouton de l'aperçu : une capsule pleine (ronde quand elle est aussi
/// large que haute).
/// Un bouton de l'aperçu, en pilule : les quatre de l'adresse en avant,
/// et « Choisir ce restaurant » sur la carte où l'on choisit.
class TablBoutonApercu extends StatelessWidget {
  const TablBoutonApercu({
    super.key,
    required this.libelle,
    required this.onPresse,
    required this.hauteur,
    required this.fond,
    required this.child,
    this.largeur,
    this.contour,
  });

  final String libelle;
  final VoidCallback onPresse;
  final double? largeur;
  final double hauteur;
  final Color fond;
  final Color? contour;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final contour = this.contour;
    return Semantics(
      container: true,
      button: true,
      label: libelle,
      onTap: onPresse,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: TablApercuCarte.dureeCouleur,
          width: largeur,
          height: hauteur,
          decoration: BoxDecoration(
            color: fond,
            borderRadius: BorderRadius.circular(hauteur / 2),
            border: contour == null
                ? null
                : Border.all(
                    color: contour,
                    width: TablApercuCarte.contourGarder,
                  ),
          ),
          child: Center(widthFactor: largeur == null ? 1 : null, child: child),
        ),
      ),
    );
  }
}
