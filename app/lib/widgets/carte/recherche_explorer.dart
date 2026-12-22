import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';

import '../../l10n/textes.dart';

/// Ce que dit d'une adresse la couleur de son point.
enum GenreAdresse {
  /// Mes abonnements y sont allés.
  cercle,

  /// Mes abonnements l'ont très bien noté.
  tresBienNote,

  /// J'y suis allé moi aussi.
  vous,

  /// Seul le réseau étendu y est allé.
  etendu,
}

/// Le titre d'une section de la recherche (« Restaurants de votre
/// cercle », « Ailleurs », « Vos proches »).
class TablTitreRecherche extends StatelessWidget {
  const TablTitreRecherche(this.titre, {super.key});

  final String titre;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        TablTokens.espaceM,
        TablTokens.margeFeuille,
        TablTokens.espaceS,
      ),
      child: Text(
        titre.toUpperCase(),
        style: TablCouleurs.of(context).rubrique,
      ),
    );
  }
}

/// Une adresse trouvée : un point de la couleur de son genre, son nom, et
/// en dessous qui y va, la cuisine et la ville.
class TablLigneAdresse extends StatelessWidget {
  const TablLigneAdresse({
    super.key,
    required this.nom,
    required this.resume,
    required this.genre,
    required this.onPresse,
    this.jySuisAlle = false,
  });

  /// J'y suis allé, là où d'autres sont allés aussi : un anneau autour
  /// du point, comme sur la carte.
  final bool jySuisAlle;

  final String nom;
  final String resume;
  final GenreAdresse genre;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final palette = PaletteExplorer.of(context);
    final c = TablCouleurs.of(context);
    final point = switch (genre) {
      GenreAdresse.cercle => palette.tuileCercle,
      GenreAdresse.tresBienNote => palette.tuileTresBienNote,
      GenreAdresse.vous => palette.tuileVous,
      GenreAdresse.etendu => palette.tuileEtendu,
    };
    return InkWell(
      onTap: onPresse,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeFeuille,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bordFin)),
        ),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: jySuisAlle
                  ? BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.anneauMoi, width: 1.5),
                    )
                  : null,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: point,
                  shape: BoxShape.circle,
                  border: genre == GenreAdresse.vous
                      ? Border.all(color: palette.contourVous, width: 1.5)
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 15),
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
                  Text(
                    resume,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: c.detail,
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

/// Un proche trouvé : sa tête, son prénom, et de quoi voir ses adresses.
class TablLigneProcheRecherche extends StatelessWidget {
  const TablLigneProcheRecherche({
    super.key,
    required this.pseudo,
    required this.onPresse,
    this.photoUrl,
  });

  final String pseudo;
  final String? photoUrl;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return InkWell(
      onTap: onPresse,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeFeuille,
          vertical: TablTokens.espaceS,
        ),
        child: Row(
          children: [
            // Profil : toute la ligne choisit ce proche (onPresse).
            TablAvatar(pseudo: pseudo, photoUrl: photoUrl, rayon: 18),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pseudo, style: c.nom),
                  Text(tr.voirSesAdresses, style: c.detail),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le champ de la page de recherche, posé dans la barre du haut de
/// l'Explorer ouverte (`TablBarreHautExplorer.champ`).
class TablChampRechercheExplorer extends StatelessWidget {
  const TablChampRechercheExplorer({
    super.key,
    required this.controleur,
    required this.onChanged,
    required this.indication,
  });

  final TextEditingController controleur;
  final ValueChanged<String> onChanged;

  /// "Une ville, un quartier, une adresse".
  final String indication;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TextField(
      // Longueur : une recherche, rien n'est enregistré.
      controller: controleur,
      autofocus: true,
      autocorrect: false,
      onChanged: onChanged,
      cursorColor: c.accentTexte,
      style: c.saisie,
      decoration: TablTheme.champNu(
        indication: indication,
        styleIndication: c.saisieIndication,
        marge: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }
}

/// Un endroit proposé par la recherche (une ville, un quartier, une
/// adresse, « Autour de moi »), ou la proposition de chercher des
/// restaurants par leur nom.
class TablLigneEndroit extends StatelessWidget {
  const TablLigneEndroit({
    super.key,
    required this.icone,
    required this.nom,
    required this.onPresse,
    this.detail,
    this.enAvant = false,
  });

  final IconData icone;
  final String nom;
  final String? detail;
  final VoidCallback onPresse;

  /// La proposition du haut (« Chercher les restaurants… ») : en gras.
  final bool enAvant;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return InkWell(
      onTap: onPresse,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeFeuille,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: c.bordFin)),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: c.bordFin,
                shape: BoxShape.circle,
              ),
              child: Icon(icone, size: 17, color: c.texte),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nom,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: c.nom.copyWith(
                      fontWeight: enAvant ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.detail,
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
