import 'package:flutter/material.dart';

import '../../theme/apparence.dart';
import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';

import '../../l10n/textes.dart';

/// La feuille des filtres de l'Explorer, sur papier clair (« A ·
/// Carnet », maquette de Martin) : le titre et le nombre d'adresses en
/// haut, une ligne par filtre, puis « Tout effacer » et « Voir 12
/// adresses ». Rien ne s'applique avant ce bouton ; « Fermer » renonce.
///
/// Composant pur : les lignes arrivent toutes faites ([lignes]), les
/// libellés prêts à afficher.
class TablFeuilleCarnet extends StatelessWidget {
  const TablFeuilleCarnet({
    super.key,
    required this.lignes,
    required this.libelleVoir,
    required this.onVoir,
    required this.onFermer,
    this.compte,
    this.onToutEffacer,
  });

  /// "12 adresses" ; `null` pendant qu'on compte.
  final String? compte;

  /// Des [TablLigneCarnet] et [TablInterrupteurCarnet], de haut en bas.
  final List<Widget> lignes;

  /// "Voir 12 adresses", "Aucune adresse".
  final String libelleVoir;
  final VoidCallback onVoir;
  final VoidCallback onFermer;

  /// `null` : aucun filtre à effacer.
  final VoidCallback? onToutEffacer;

  @override
  Widget build(BuildContext context) {
    final compte = this.compte;
    final c = TablCouleurs.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 7),
            width: 38,
            height: 5,
            decoration: BoxDecoration(
              color: c.bordFort,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 10, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(tr.filtres, style: c.titreEcran.copyWith(color: c.texte)),
              const SizedBox(width: 10),
              Expanded(
                child: compte == null
                    ? const SizedBox.shrink()
                    : Text(
                        compte,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.corps.copyWith(
                          color: c.texteDetail,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
              ),
              TextButton(
                onPressed: onFermer,
                style: TextButton.styleFrom(foregroundColor: c.texteDetail),
                child: Text(
                  tr.fermer,
                  style: c.corps.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.texteDetail,
                  ),
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < lignes.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.bordFin),
                  lignes[i],
                ],
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.bordFin)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Row(
              children: [
                // Toute la place que « Voir… » laisse : avec un `Spacer` à
                // côté, il n'en avait que la moitié, et se coupait.
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: onToutEffacer,
                      style: TextButton.styleFrom(
                        foregroundColor: c.texteDetail,
                      ),
                      child: Text(
                        tr.toutEffacer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.corps.copyWith(
                          fontWeight: FontWeight.w600,
                          color: onToutEffacer == null
                              ? c.texteEteint
                              : c.texteDetail,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: TablTokens.espaceS),
                FilledButton(
                  onPressed: onVoir,
                  style: FilledButton.styleFrom(
                    backgroundColor: c.texte,
                    foregroundColor: c.fond,
                    minimumSize: const Size(0, 52),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    libelleVoir,
                    style: TablTokens.bouton.copyWith(
                      color: c.fond,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Un filtre sur une ligne : son nom, sa valeur à droite, un chevron ;
/// un toucher déplie de quoi le régler ([contenu]). Un point d'accent dit
/// qu'il est actif.
class TablLigneCarnet extends StatelessWidget {
  const TablLigneCarnet({
    super.key,
    required this.libelle,
    required this.valeur,
    required this.ouverte,
    required this.onPresse,
    required this.contenu,
    this.actif = false,
  });

  final String libelle;

  /// "Toutes", "Italien +2".
  final String valeur;
  final bool actif;
  final bool ouverte;
  final VoidCallback onPresse;

  /// Ce qui se déplie ; construit seulement quand la ligne est ouverte.
  final Widget contenu;

  static const _courbe = Cubic(0.2, 1, 0.3, 1);

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: ouverte,
          child: InkWell(
            onTap: onPresse,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Row(
                children: [
                  Text(libelle, style: c.nom),
                  if (actif)
                    Container(
                      margin: const EdgeInsets.only(left: 7, bottom: 2),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: c.accentTexte,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      valeur,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.pastille.copyWith(
                        fontWeight: actif ? FontWeight.w600 : FontWeight.w400,
                        color: actif ? c.texte : c.texteDetail,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedRotation(
                    turns: ouverte ? 0.5 : 0,
                    duration: const Duration(milliseconds: 350),
                    curve: _courbe,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: c.texteDetail,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 400),
          curve: _courbe,
          alignment: Alignment.topCenter,
          child: ouverte
              ? Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 16),
                  child: contenu,
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// Un filtre qui s'allume ou s'éteint (« Dans mes envies »).
class TablInterrupteurCarnet extends StatelessWidget {
  const TablInterrupteurCarnet({
    super.key,
    required this.libelle,
    required this.actif,
    required this.onChanger,
    this.detail,
  });

  final String libelle;

  /// Une ligne sous le libellé, quand il ne dit pas tout seul ce qu'il
  /// fait.
  final String? detail;
  final bool actif;
  final VoidCallback onChanger;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final detail = this.detail;
    return Semantics(
      toggled: actif,
      label: libelle,
      hint: detail,
      excludeSemantics: true,
      child: InkWell(
        onTap: onChanger,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Row(
            children: [
              Expanded(
                child: detail == null
                    ? Text(libelle, style: c.nom)
                    : Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(libelle, style: c.nom),
                            const SizedBox(height: 2),
                            Text(detail, style: c.detail),
                          ],
                        ),
                      ),
              ),
              const SizedBox(width: TablTokens.espaceS),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 46,
                height: 28,
                padding: const EdgeInsets.all(3),
                alignment: actif ? Alignment.centerRight : Alignment.centerLeft,
                // Un interrupteur : la piste de la couleur du texte une fois
                // activé (la règle du choisi), le pouce par-dessus.
                decoration: BoxDecoration(
                  color: actif ? c.texte : c.bordFort,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: c.surTexte,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: c.matiere.ombre.withValues(alpha: 0.2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Un choix parmi quelques-uns, en cases de même largeur sur un fond de
/// lin (« 3 derniers mois · 1 an · Tout »).
class TablSegmentsCarnet extends StatelessWidget {
  const TablSegmentsCarnet({
    super.key,
    required this.options,
    required this.choisi,
    required this.onChoisir,
  });

  final List<String> options;
  final int choisi;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.fond,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Semantics(
                button: true,
                selected: i == choisi,
                label: options[i],
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => onChoisir(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == choisi
                          ? c.plein
                          : c.plein.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(13),
                      boxShadow: i == choisi ? c.ombreCarte : null,
                    ),
                    child: Text(
                      options[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.detail.copyWith(
                        fontWeight: FontWeight.w600,
                        color: i == choisi ? c.texte : c.texteDetail,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Des pastilles à choisir, une ou plusieurs (cuisines, Tables).
class TablPastillesCarnet extends StatelessWidget {
  const TablPastillesCarnet({
    super.key,
    required this.options,
    required this.choisies,
    required this.onBasculer,
  });

  final List<String> options;
  final Set<int> choisies;
  final ValueChanged<int> onBasculer;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < options.length; i++)
          _Pastille(
            libelle: options[i],
            choisie: choisies.contains(i),
            onPresse: () => onBasculer(i),
          ),
      ],
    );
  }
}

/// De grandes cases avec une icône, pour le moment du repas.
class TablTuilesCarnet extends StatelessWidget {
  const TablTuilesCarnet({
    super.key,
    required this.options,
    required this.choisies,
    required this.onBasculer,
  });

  final List<({String libelle, IconData icone})> options;
  final Set<int> choisies;
  final ValueChanged<int> onBasculer;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: choisies.contains(i),
              label: options[i].libelle,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: () => onBasculer(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  // 56 px, plus si le texte du téléphone est plus grand.
                  constraints: const BoxConstraints(minHeight: 56),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: _fondChoix(c, choisies.contains(i), 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        options[i].icone,
                        size: 20,
                        color: _encreChoix(c, choisies.contains(i)),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        options[i].libelle,
                        style: c.petit.copyWith(
                          fontWeight: FontWeight.w600,
                          color: _encreChoix(c, choisies.contains(i)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Un proche, prêt à afficher dans [TablRechercheProche].
class ProcheAffiche {
  const ProcheAffiche({
    required this.pseudo,
    required this.onPresse,
    this.photoUrl,
    this.lettresSoulignees = 0,
    this.choisi = false,
  });

  final String pseudo;
  final String? photoUrl;

  /// Combien de lettres du début du pseudo correspondent à la recherche.
  final int lettresSoulignees;
  final bool choisi;
  final VoidCallback onPresse;
}

/// « Des proches » : une loupe, ce qu'on tape, puis les proches qui y
/// correspondent en photos, quatre par rangée (2026-12-07) ; on en coche
/// autant qu'on veut, chacun choisi porte un anneau et une coche.
class TablRechercheProche extends StatelessWidget {
  const TablRechercheProche({
    super.key,
    required this.controleur,
    required this.onChanged,
    required this.proches,
    this.aide,
  });

  final TextEditingController controleur;
  final ValueChanged<String> onChanged;
  final List<ProcheAffiche> proches;

  /// Sous la liste : "Et 3 autres · précisez", "Aucun proche ne
  /// s'appelle « x »."
  final String? aide;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 44,
          padding: const EdgeInsets.only(left: 14, right: 4),
          decoration: BoxDecoration(
            color: c.pleinBas,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: c.bord),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded, size: 18, color: c.texteDetail),
              const SizedBox(width: 9),
              Expanded(
                child: TextField(
                  // Longueur : une recherche, rien n'est enregistré.
                  controller: controleur,
                  onChanged: onChanged,
                  autocorrect: false,
                  cursorColor: c.texte,
                  style: c.saisie,
                  decoration: TablTheme.champNu(
                    indication: tr.chercherUnProche,
                    styleIndication: c.saisieIndication,
                    marge: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (controleur.text.isNotEmpty)
                IconButton(
                  tooltip: tr.effacerLaRecherche,
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    controleur.clear();
                    onChanged('');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    size: 16,
                    color: c.texteDetail,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, contraintes) {
            const parRangee = 4;
            const ecart = 8.0;
            final largeur =
                (contraintes.maxWidth - ecart * (parRangee - 1)) / parRangee;
            return Wrap(
              spacing: ecart,
              runSpacing: 10,
              children: [
                for (final p in proches)
                  SizedBox(
                    width: largeur,
                    child: _TuileProche(proche: p),
                  ),
              ],
            );
          },
        ),
        if (aide != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 2),
            child: Text(aide!, style: c.petit.copyWith(color: c.texteDetail)),
          ),
      ],
    );
  }
}

/// Un proche en photo, son prénom dessous ; choisi, un anneau de la
/// couleur du texte et une coche.
class _TuileProche extends StatelessWidget {
  const _TuileProche({required this.proche});

  final ProcheAffiche proche;

  static const double _rayon = 26;

  @override
  Widget build(BuildContext context) {
    final p = proche;
    final c = TablCouleurs.of(context);
    final n = p.lettresSoulignees.clamp(0, p.pseudo.length);
    return Semantics(
      button: true,
      selected: p.choisi,
      label: p.pseudo,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: p.onPresse,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: (_rayon + 4) * 2,
              height: (_rayon + 4) * 2,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: p.choisi ? c.texte : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    // Profil : un filtre, la toucher choisit ce proche.
                    child: TablAvatar(
                      pseudo: p.pseudo,
                      photoUrl: p.photoUrl,
                      rayon: _rayon,
                    ),
                  ),
                  if (p.choisi)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: c.texte,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.plein, width: 2),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: 12,
                          color: c.surTexte,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Text.rich(
              TextSpan(
                style: c.petit.copyWith(
                  color: c.texte,
                  fontWeight: p.choisi ? FontWeight.w700 : FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: p.pseudo.substring(0, n),
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: c.accentTexte,
                      decorationThickness: 2,
                    ),
                  ),
                  TextSpan(text: p.pseudo.substring(n)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _Pastille extends StatelessWidget {
  const _Pastille({
    required this.libelle,
    required this.choisie,
    required this.onPresse,
  });

  final String libelle;
  final bool choisie;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: choisie,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: _fondChoix(c, choisie, 18),
          // Une Row plutôt qu'un alignement : la pastille garde la largeur
          // de son texte au lieu de prendre toute la ligne.
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                libelle,
                style: c.pastille.copyWith(
                  fontWeight: FontWeight.w600,
                  color: choisie ? c.surTexte : c.texte,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

BoxDecoration _fondChoix(TablCouleurs c, bool choisi, double arrondi) =>
    BoxDecoration(
      color: choisi ? c.texte : c.pleinBas,
      borderRadius: BorderRadius.circular(arrondi),
      border: choisi ? null : Border.all(color: c.bord),
    );

Color _encreChoix(TablCouleurs c, bool choisi) =>
    choisi ? c.surTexte : c.texteDetail;

/// Le code couleur de la carte, en bas des filtres : qui y est allé, et
/// l'anneau de là où vous êtes allé, qui se combine avec chaque couleur.
class TablLegendeCarte extends StatelessWidget {
  const TablLegendeCarte({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final palette = PaletteExplorer.of(context);
    Widget entree(Widget point, String libelle) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(width: 18, height: 18, child: Center(child: point)),
        const SizedBox(width: 6),
        Text(libelle, style: c.petit.copyWith(color: c.texteDetail)),
      ],
    );
    Widget rond(Color couleur, double taille) => Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        color: couleur,
        shape: BoxShape.circle,
        border: Border.all(color: palette.contourPoint, width: 1.5),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          entree(rond(palette.tuileCercle, 12), tr.vosAbonnementsMajuscule),
          entree(rond(palette.tuileTresBienNote, 12), tr.tresBienNotes),
          entree(rond(palette.tuileEtendu, 9), tr.reseauEtendu),
          entree(
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: palette.anneauMoi, width: 1.5),
              ),
              child: rond(palette.tuileCercle, 10),
            ),
            tr.vousYEtesAlle,
          ),
        ],
      ),
    );
  }
}
