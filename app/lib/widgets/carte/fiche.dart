import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import '../boutons.dart';
import '../bulles_personnes.dart';
import '../image_reseau.dart';
import '../indicateur_page.dart';
import '../note_publication.dart';

// La fiche d'un restaurant (artefact « Fiche Resto v36 ») : le menu (le
// nom, toutes les notes), les publications, les habitués, les infos et
// la barre du bas. Chaque composant reçoit ses textes prêts à afficher ;
// les calculs sont dans `services/carte/fiche_restaurant.dart`, dont les
// types ont la même forme que ceux-ci.

/// Une catégorie notée : « Cuisine », « 4,5 ».
typedef CategorieMenu = ({String libelle, String note});

/// Un plat noté par quelqu'un, tel qu'il l'a écrit.
typedef PlatNote = ({
  String? auteurId,
  String pseudo,
  String? photoUrl,
  String quand,
  String plat,
  String note,
});

/// Une des dernières visites.
typedef VisiteMenu = ({
  String pseudo,
  String? photoUrl,
  String note,
  String quand,
  bool derniere,
});

/// Une ligne du classement des habitués.
typedef RangHabitue = ({
  String? id,
  String rang,
  String pseudo,
  String? photoUrl,
  String detail,
  int fois,
  bool moi,
  bool premier,
});

/// Une publication, en carte : sa photo, sa note, son auteur et le mois.
typedef CartePublication = ({
  Object cleHero,
  String? photoUrl,
  String note,
  String pseudo,
  String? photoAuteur,
  String quand,
});

/// Ce qui est posé dans le panneau des notes : du papier la journée, un
/// voile d'ivoire la nuit.
Color _panneau(TablCouleurs c) => c.estSombre ? c.bordFin : c.fond;

/// Ce qui est posé sur le panneau (une carte, une note).
Color _surPanneau(TablCouleurs c) => c.estSombre ? c.bordFin : c.plein;

/// Le menu : un carton à double filet, la cuisine et la ville en petites
/// capitales, le nom en serif, un losange, puis le panneau des notes.
class TablMenuFiche extends StatelessWidget {
  const TablMenuFiche({
    super.key,
    required this.nom,
    this.genre = '',
    this.panneau,
  });

  final String nom;

  /// « Végétarien · Liège ».
  final String genre;

  /// Sous le losange : le panneau des notes, ou un message.
  final Widget? panneau;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final etroit = MediaQuery.sizeOf(context).width <= 400;
    Widget filet(double marge, Color couleur) => Positioned.fill(
      child: IgnorePointer(
        child: Padding(
          padding: EdgeInsets.all(marge),
          child: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: couleur)),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        Container(
          decoration: BoxDecoration(
            color: c.plein,
            borderRadius: BorderRadius.circular(6),
            boxShadow: c.ombreCarte,
          ),
          padding: EdgeInsets.fromLTRB(
            etroit ? 18 : 22,
            46,
            etroit ? 18 : 22,
            20,
          ),
          child: Column(
            children: [
              if (genre.isNotEmpty) ...[
                Text(
                  genre.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TablMenuFicheStyles.genre.copyWith(
                    color: c.texteIndication,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                nom,
                textAlign: TextAlign.center,
                style: TablMenuFicheStyles.nom.copyWith(color: c.texte),
              ),
              const SizedBox(height: 14),
              const _Losange(),
              if (panneau case final panneau?) ...[
                const SizedBox(height: 18),
                panneau,
              ],
            ],
          ),
        ),
        filet(8, c.bordFort),
        filet(12, c.bordFin),
      ],
    );
  }
}

/// Deux traits d'accent et un losange entre eux.
class _Losange extends StatelessWidget {
  const _Losange();

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final trait = Expanded(
      child: Container(height: 1, color: c.accent.withValues(alpha: 0.45)),
    );
    return SizedBox(
      width: 140,
      child: Row(
        children: [
          trait,
          const SizedBox(width: 10),
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(width: 6, height: 6, color: c.accent),
          ),
          const SizedBox(width: 10),
          trait,
        ],
      ),
    );
  }
}

/// Le panneau des notes, dans le menu : ses parties l'une sous l'autre,
/// séparées d'un trait fin.
class TablPanneauNotes extends StatelessWidget {
  const TablPanneauNotes({super.key, required this.parties});

  final List<Widget> parties;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final etroit = MediaQuery.sizeOf(context).width <= 400;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(etroit ? 12 : 14, 16, etroit ? 12 : 14, 18),
      decoration: BoxDecoration(
        color: _panneau(c),
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, partie) in parties.indexed) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Container(height: 1, color: c.bordFin),
              ),
            partie,
          ],
        ],
      ),
    );
  }
}

/// « Note 2026 » et « Toutes années 4,3 · 20 avis », la note en grand,
/// puis les catégories côte à côte.
class TablNoteMenu extends StatelessWidget {
  const TablNoteMenu({
    super.key,
    required this.titre,
    required this.note,
    required this.autre,
    this.categories = const [],
  });

  final String titre;

  /// « 4,6 ».
  final String note;
  final String autre;
  final List<CategorieMenu> categories;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Column(
      children: [
        Row(
          children: [
            Text(titre.toUpperCase(), style: c.rubrique),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                autre,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.petit,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          label: '$note sur 5',
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                note,
                style: TablMenuFicheStyles.note.copyWith(color: c.texte),
              ),
              const SizedBox(width: 4),
              Text(
                '/5',
                style: TablMenuFicheStyles.surCinq.copyWith(
                  color: c.texteDetail,
                ),
              ),
            ],
          ),
        ),
        if (categories.isNotEmpty) ...[
          const SizedBox(height: 14),
          _Categories(categories: categories),
        ],
      ],
    );
  }
}

/// Les catégories en colonnes séparées d'un trait : chaque colonne prend
/// la largeur de son libellé, puis le reste se partage à parts égales
/// (« Qualité-prix » tient en entier à côté de « Lieu »).
class _Categories extends StatelessWidget {
  const _Categories({required this.categories});

  final List<CategorieMenu> categories;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final echelle = MediaQuery.textScalerOf(context);
    final styleNote = TablMenuFicheStyles.noteCategorie.copyWith(
      color: c.texte,
    );
    final styleLibelle = TablMenuFicheStyles.libelleCategorie.copyWith(
      color: c.texteDetail,
    );
    double largeur(String texte, TextStyle style) {
      final peintre = TextPainter(
        text: TextSpan(
          text: texte,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: TextDirection.ltr,
        textScaler: echelle,
        maxLines: 1,
      )..layout();
      final l = peintre.width;
      peintre.dispose();
      return l;
    }

    return LayoutBuilder(
      builder: (context, contraintes) {
        const marge = 4.0;
        final propres = [
          for (final cat in categories)
            math.max(
                  largeur(cat.note, styleNote),
                  largeur(cat.libelle, styleLibelle),
                ) +
                marge,
        ];
        final reste = contraintes.maxWidth - propres.fold(0.0, (a, b) => a + b);
        final part = math.max(0.0, reste) / categories.length;
        final trop = reste < 0;
        return Row(
          children: [
            for (final (i, cat) in categories.indexed)
              _colonne(
                cat,
                trop
                    ? contraintes.maxWidth / categories.length
                    : propres[i] + part,
                premiere: i == 0,
                couleurTrait: c.bord,
                styleNote: styleNote,
                styleLibelle: styleLibelle,
              ),
          ],
        );
      },
    );
  }

  Widget _colonne(
    CategorieMenu cat,
    double largeur, {
    required bool premiere,
    required Color couleurTrait,
    required TextStyle styleNote,
    required TextStyle styleLibelle,
  }) => Container(
    width: largeur,
    decoration: premiere
        ? null
        : BoxDecoration(
            border: Border(left: BorderSide(color: couleurTrait)),
          ),
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(cat.note, style: styleNote),
          const SizedBox(height: 2),
          Text(cat.libelle, maxLines: 1, style: styleLibelle),
        ],
      ),
    ),
  );
}

/// « Ce qui ressort » : ce que chacun a noté lui-même, une carte à la
/// fois, qui change toutes les 3,4 s (jamais quand l'appareil demande
/// moins d'animations). Toucher la carte, ou « Voir les 9 », ouvre toute
/// la liste.
class TablRessortMenu extends StatefulWidget {
  const TablRessortMenu({
    super.key,
    required this.plats,
    required this.libelleTout,
    required this.onTout,
  });

  /// Ceux qui défilent.
  final List<PlatNote> plats;

  /// « Voir les 9 ».
  final String libelleTout;
  final VoidCallback onTout;

  @override
  State<TablRessortMenu> createState() => _TablRessortMenuState();
}

class _TablRessortMenuState extends State<TablRessortMenu> {
  /// Un minuteur, pas une animation : rien n'est redessiné entre deux
  /// cartes.
  Timer? _minuteur;
  int _index = 0;

  /// La fiche est à l'écran (pas recouverte par une autre page).
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
    _demarrer();
  }

  @override
  void didUpdateWidget(TablRessortMenu ancien) {
    super.didUpdateWidget(ancien);
    if (_index >= widget.plats.length) _index = 0;
    _demarrer();
  }

  void _demarrer() {
    final defile =
        widget.plats.length > 1 && !MediaQuery.disableAnimationsOf(context);
    if (!defile) {
      _minuteur?.cancel();
      _minuteur = null;
    } else {
      _minuteur ??= Timer.periodic(const Duration(milliseconds: 3400), (_) {
        if (!mounted || !_visible) return;
        setState(() => _index = (_index + 1) % widget.plats.length);
      });
    }
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final plats = widget.plats;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Ce qui ressort'.toUpperCase(), style: c.rubrique),
            ),
            _PiluleContour(
              texte: widget.libelleTout,
              icone: Icons.chevron_right_rounded,
              iconeApres: true,
              onPresse: widget.onTout,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Semantics(
          button: true,
          hint: widget.libelleTout,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTout,
            child: SizedBox(
              height: 76,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 700),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                layoutBuilder: (actuel, anciens) => Stack(
                  fit: StackFit.expand,
                  children: [...anciens, ?actuel],
                ),
                transitionBuilder: (enfant, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.16),
                      end: Offset.zero,
                    ).animate(animation),
                    child: enfant,
                  ),
                ),
                child: _CartePlat(key: ValueKey(_index), plat: plats[_index]),
              ),
            ),
          ),
        ),
        if (plats.length > 1) ...[
          const SizedBox(height: 10),
          TablIndicateurPage(total: plats.length, index: _index),
        ],
      ],
    );
  }
}

class _CartePlat extends StatelessWidget {
  const _CartePlat({super.key, required this.plat});

  final PlatNote plat;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final etroit = MediaQuery.sizeOf(context).width <= 400;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: etroit ? 12 : 14),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _surPanneau(c),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.bordFin),
      ),
      child: TablLignePlat(plat: plat),
    );
  }
}

/// Un plat noté : la tête et le nom de qui l'a noté, quand, puis le plat
/// en serif italique, des points de conduite et sa note, comme sur un
/// menu.
class TablLignePlat extends StatelessWidget {
  const TablLignePlat({super.key, required this.plat, this.onPresse});

  final PlatNote plat;

  /// Ouvre le profil de qui l'a noté ; `null` : pas touchable.
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final etroit = MediaQuery.sizeOf(context).width <= 400;
    final stylePlat = TablMenuFicheStyles.plat.copyWith(
      color: c.texte,
      fontSize: etroit ? 19.5 : null,
    );
    final ligne = Row(
      children: [
        TablAvatar(pseudo: plat.pseudo, photoUrl: plat.photoUrl, rayon: 18),
        SizedBox(width: etroit ? 10 : 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      plat.pseudo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.pastille.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(plat.quand, style: c.petit.copyWith(height: 1.2)),
                ],
              ),
              const SizedBox(height: 3),
              _LigneMenu(plat: plat.plat, note: plat.note, style: stylePlat),
            ],
          ),
        ),
      ],
    );
    if (onPresse == null) return ligne;
    return InkWell(onTap: onPresse, child: ligne);
  }
}

/// « Côte de porc ······ 5/5 » : le plat prend sa largeur (coupé s'il le
/// faut), les points remplissent le reste.
class _LigneMenu extends StatelessWidget {
  const _LigneMenu({
    required this.plat,
    required this.note,
    required this.style,
  });

  final String plat;
  final String note;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final noteTexte = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: note, style: c.nom.copyWith(height: 1.1)),
          TextSpan(
            text: '/5',
            style: c.petit.copyWith(fontWeight: FontWeight.w500, height: 1.1),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, contraintes) {
        // Mesuré avec le style tel que le texte le prendra (celui du
        // thème autour, puis le sien).
        final peintre = TextPainter(
          text: TextSpan(
            text: plat,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          textDirection: TextDirection.ltr,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final naturelle = peintre.width.ceilToDouble() + 2;
        peintre.dispose();
        // La note (« 5/5 ») tient en 40 px ; les points en 12 au moins.
        final place = math.max(0.0, contraintes.maxWidth - 40 - 12 - 16);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            SizedBox(
              width: math.min(naturelle, place),
              child: Text(
                plat,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: CustomPaint(
                  size: const Size.fromHeight(3),
                  painter: _Pointilles(c.bordFort),
                ),
              ),
            ),
            const SizedBox(width: 8),
            noteTexte,
          ],
        );
      },
    );
  }
}

class _Pointilles extends CustomPainter {
  _Pointilles(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    final peinture = Paint()..color = couleur;
    for (var x = 1.0; x < size.width; x += 6) {
      canvas.drawCircle(Offset(x, size.height / 2), 1, peinture);
    }
  }

  @override
  bool shouldRepaint(_Pointilles ancien) => ancien.couleur != couleur;
}

/// « Dernières visites » : les cinq dernières, la plus récente à droite
/// (sa note en encre), et « En forme » quand les notes montent.
class TablVisitesMenu extends StatelessWidget {
  const TablVisitesMenu({
    super.key,
    required this.visites,
    this.tendance,
    this.hausse = true,
  });

  final List<VisiteMenu> visites;

  /// « En forme », « En baisse » ; `null` : rien.
  final String? tendance;
  final bool hausse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final tendance = this.tendance;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Dernières visites'.toUpperCase(), style: c.rubrique),
            ),
            if (tendance != null)
              _PiluleContour(
                texte: tendance,
                icone: hausse
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
              ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, contraintes) {
            final colonne = contraintes.maxWidth / 5;
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final v in visites)
                  SizedBox(
                    width: colonne,
                    child: Semantics(
                      label: '${v.pseudo}, ${v.note}, ${v.quand}',
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          TablAvatar(
                            pseudo: v.pseudo,
                            photoUrl: v.photoUrl,
                            rayon: 20,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            constraints: const BoxConstraints(minWidth: 46),
                            height: 26,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: v.derniere ? c.texte : _surPanneau(c),
                              borderRadius: BorderRadius.circular(
                                TablTokens.arrondiBouton,
                              ),
                              border: v.derniere
                                  ? null
                                  : Border.all(color: c.bordFin),
                            ),
                            child: Text(
                              v.note,
                              style: c.pastille.copyWith(
                                fontWeight: FontWeight.w600,
                                color: v.derniere ? c.surTexte : c.texte,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              v.quand,
                              maxLines: 1,
                              style: c.petit.copyWith(height: 1.2),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Une petite pilule à contour : « Voir les 9 › », « ↗ En forme ».
class _PiluleContour extends StatelessWidget {
  const _PiluleContour({
    required this.texte,
    required this.icone,
    this.iconeApres = false,
    this.onPresse,
  });

  final String texte;
  final IconData icone;
  final bool iconeApres;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final style = c.petit.copyWith(
      fontWeight: FontWeight.w600,
      height: 1.2,
      color: onPresse == null ? c.texteDoux : c.texte,
    );
    final icon = Icon(icone, size: 15, color: style.color);
    final pilule = Container(
      height: 26,
      padding: EdgeInsets.fromLTRB(
        iconeApres ? 11 : 8,
        0,
        iconeApres ? 6 : 10,
        0,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
        border: Border.all(color: c.bord),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!iconeApres) ...[icon, const SizedBox(width: 4)],
          Text(texte, style: style),
          if (iconeApres) ...[const SizedBox(width: 1), icon],
        ],
      ),
    );
    if (onPresse == null) return pilule;
    // La zone touchable déborde de la pilule : 44 px de haut.
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
          child: pilule,
        ),
      ),
    );
  }
}

/// Le titre d'une partie de la fiche : « Publications 20 », ou « Ici,
/// c'est chez Mathieu » et son détail dessous.
class TablTitreSectionFiche extends StatelessWidget {
  const TablTitreSectionFiche({
    super.key,
    required this.titre,
    this.compte,
    this.detail,
  });

  final String titre;

  /// « 20 », à côté du titre.
  final String? compte;

  /// « 8 visites depuis 2024 », dessous.
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final detail = this.detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            text: titre,
            children: [
              if (compte case final compte?)
                TextSpan(
                  text: '  $compte',
                  style: c.titreFeuille.copyWith(
                    fontWeight: FontWeight.w500,
                    color: c.texteDetail,
                  ),
                ),
            ],
          ),
          style: c.titreFeuille,
        ),
        if (detail != null) Text(detail, style: c.detail),
      ],
    );
  }
}

/// Les publications, en cartes qu'on fait défiler de côté : la photo, sa
/// note posée dessus, la tête de l'auteur et le mois.
class TablPublicationsFiche extends StatelessWidget {
  const TablPublicationsFiche({
    super.key,
    required this.publications,
    required this.onOuvrir,
    this.marge = TablTokens.margeEcran,
  });

  final List<CartePublication> publications;
  final void Function(int index) onOuvrir;

  /// La marge de l'écran, à gauche de la première carte.
  final double marge;

  static const double _largeur = 150;
  static const double _hauteurPhoto = 196;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return SizedBox(
      height: _hauteurPhoto + 52,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: marge),
        clipBehavior: Clip.none,
        itemCount: publications.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final p = publications[i];
          final photoUrl = p.photoUrl;
          return Semantics(
            button: true,
            label: 'Publication de ${p.pseudo}, ${p.quand}, note ${p.note}',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onOuvrir(i),
              child: SizedBox(
                width: _largeur,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: _hauteurPhoto,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: c.ombreCarte,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Hero(
                              tag: p.cleHero,
                              child: photoUrl == null
                                  ? ColoredBox(
                                      color: c.bordFin,
                                      child: Icon(
                                        Icons.restaurant_rounded,
                                        color: c.texteEteint,
                                      ),
                                    )
                                  : TablImageReseau(
                                      photoUrl,
                                      width: _largeur,
                                      height: _hauteurPhoto,
                                    ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: TablSceauNote(note: p.note),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        TablAvatar(
                          pseudo: p.pseudo,
                          photoUrl: p.photoAuteur,
                          rayon: 12,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.pseudo,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: c.pastille.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                p.quand,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: c.petit.copyWith(height: 1.2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Une carte pleine de la fiche.
class _CarteFiche extends StatelessWidget {
  const _CarteFiche({required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: c.plein,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        border: Border.all(color: c.bordFin),
        boxShadow: c.ombreCarte,
      ),
      child: child,
    );
  }
}

/// Le classement des habitués : rang, tête, depuis quand, les visites en
/// bâtons (par paquets de cinq) et leur nombre ; ma ligne sur papier
/// chaud.
class TablClassementFiche extends StatelessWidget {
  const TablClassementFiche({super.key, required this.rangs, this.onPresse});

  final List<RangHabitue> rangs;

  /// Ouvre le profil d'un habitué (jamais pour moi).
  final void Function(RangHabitue rang)? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return _CarteFiche(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (final (i, r) in rangs.indexed)
            _ligne(c, r, trait: i > 0 && !r.moi && !rangs[i - 1].moi),
        ],
      ),
    );
  }

  Widget _ligne(TablCouleurs c, RangHabitue r, {required bool trait}) {
    final contenu = Row(
      children: [
        SizedBox(
          width: 18,
          child: Text(
            r.rang,
            textAlign: TextAlign.center,
            style: c.petit.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        Container(
          decoration: r.premier
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: c.texte, spreadRadius: 3.5),
                    BoxShadow(color: c.plein, spreadRadius: 2),
                  ],
                )
              : null,
          child: TablAvatar(pseudo: r.pseudo, photoUrl: r.photoUrl, rayon: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.pseudo, style: c.nom.copyWith(height: 1.25)),
              Text(
                r.detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.petit.copyWith(height: 1.3),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        CustomPaint(
          size: Size(_Batons.largeur(r.fois), 16),
          painter: _Batons(r.fois, c.texteDoux),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 24,
          child: Text(
            '${r.fois}',
            textAlign: TextAlign.right,
            style: c.titreFeuille.copyWith(height: 1.2),
          ),
        ),
      ],
    );
    final touchable = onPresse != null && r.id != null;
    final ligne = r.moi
        ? Container(
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            constraints: const BoxConstraints(minHeight: 60),
            decoration: BoxDecoration(
              color: c.tuileChaude,
              borderRadius: BorderRadius.circular(TablTokens.arrondiM),
              border: Border.all(color: c.bordFin),
            ),
            child: contenu,
          )
        : Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            constraints: const BoxConstraints(minHeight: 60),
            decoration: trait
                ? BoxDecoration(
                    border: Border(top: BorderSide(color: c.bordFin)),
                  )
                : null,
            child: contenu,
          );
    if (!touchable) return ligne;
    return InkWell(onTap: () => onPresse!(r), child: ligne);
  }
}

/// Les visites en bâtons : quatre traits et un cinquième en travers, par
/// paquets de cinq ; trois paquets au plus (le nombre est à côté).
class _Batons extends CustomPainter {
  _Batons(this.fois, this.couleur);

  final int fois;
  final Color couleur;

  static const _paquet = 24.0;
  static const _paquetsMax = 3;

  static double largeur(int fois) =>
      (math.min(fois, _paquetsMax * 5) / 5).ceil() * _paquet;

  @override
  void paint(Canvas canvas, Size size) {
    final trait = Paint()
      ..color = couleur
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    final h = size.height;
    for (var i = 0; i < math.min(fois, _paquetsMax * 5); i++) {
      final k = i % 5;
      final x0 = (i ~/ 5) * _paquet + 2;
      if (k < 4) {
        final x = x0 + k * 4.5;
        canvas.drawLine(Offset(x, 2), Offset(x, h - 2), trait);
      } else {
        canvas.drawLine(Offset(x0 - 2, h - 3), Offset(x0 + 15.5, 3), trait);
      }
    }
  }

  @override
  bool shouldRepaint(_Batons ancien) =>
      ancien.fois != fois || ancien.couleur != couleur;
}

/// Une ligne des infos : une icône, un titre, un détail, un chevron
/// quand elle s'ouvre.
class LigneInfoFiche {
  const LigneInfoFiche({
    required this.icone,
    required this.titre,
    this.detail,
    this.onPresse,
  });

  final IconData icone;
  final String titre;
  final String? detail;
  final VoidCallback? onPresse;
}

/// Les infos du restaurant, en lignes dans une carte.
class TablInfosFiche extends StatelessWidget {
  const TablInfosFiche({super.key, required this.lignes});

  final List<LigneInfoFiche> lignes;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return _CarteFiche(
      child: Column(
        children: [
          for (final (i, l) in lignes.indexed)
            InkWell(
              onTap: l.onPresse,
              borderRadius: BorderRadius.circular(TablTokens.arrondiL),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: i == 0
                    ? null
                    : BoxDecoration(
                        border: Border(top: BorderSide(color: c.bordFin)),
                      ),
                child: Row(
                  children: [
                    Icon(l.icone, size: 20, color: c.texteDoux),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.titre, style: c.nom),
                          if (l.detail case final detail?)
                            Text(detail, style: c.detail),
                        ],
                      ),
                    ),
                    if (l.onPresse != null)
                      Icon(
                        Icons.chevron_right_rounded,
                        color: c.texteIndication,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Les proches qui y sont allés : leurs têtes, combien, et « Demander
/// leur avis ».
class TablProchesFiche extends StatelessWidget {
  const TablProchesFiche({
    super.key,
    required this.visages,
    required this.titre,
    this.detail,
    this.onVoir,
    this.onDemander,
  });

  final List<BullePersonne> visages;

  /// « 12 proches y sont allés ».
  final String titre;

  /// « dont 4 habitués ».
  final String? detail;

  /// La liste de qui y est allé.
  final VoidCallback? onVoir;

  /// `null` : pas de bouton.
  final VoidCallback? onDemander;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final detail = this.detail;
    return _CarteFiche(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onVoir,
            child: Row(
              children: [
                TablBullesPersonnes(bulles: visages, taille: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titre, style: c.nom),
                      if (detail != null) Text(detail, style: c.detail),
                    ],
                  ),
                ),
                if (onVoir != null)
                  Icon(Icons.chevron_right_rounded, color: c.texteIndication),
              ],
            ),
          ),
          if (onDemander != null) ...[
            const SizedBox(height: 14),
            TablBouton(
              libelle: 'Demander leur avis',
              icone: Icons.chat_bubble_outline_rounded,
              secondaire: true,
              onPresse: onDemander,
            ),
          ],
        ],
      ),
    );
  }
}

/// La barre du bas : « On y va ? » (proposer à une de ses Tables, leurs
/// emojis devant), ou Itinéraire sans Table ; puis « Enregistrer », en
/// accent une fois gardé.
class TablBarreFiche extends StatelessWidget {
  const TablBarreFiche({
    super.key,
    required this.gardee,
    required this.onGarder,
    this.onYVa,
    this.emojisTables = const [],
    this.onItineraire,
    this.detailItineraire,
  });

  final bool gardee;
  final VoidCallback onGarder;

  /// `null` : pas de « On y va ? » (aucune Table).
  final VoidCallback? onYVa;

  /// Les emojis de mes Tables (deux au plus sont montrés).
  final List<String> emojisTables;

  /// À la place de « On y va ? », quand il n'y en a pas.
  final VoidCallback? onItineraire;
  final String? detailItineraire;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final principal = onYVa != null
        ? _PiluleBarre(
            devant: _Emojis(emojis: emojisTables.take(2).toList()),
            titre: 'On y va ?',
            detail: 'Proposer à une Table',
            onPresse: onYVa!,
          )
        : onItineraire != null
        ? _PiluleBarre(
            devant: _RondIcone(icone: Icons.directions_rounded),
            titre: 'Itinéraire',
            detail: detailItineraire,
            onPresse: onItineraire!,
          )
        : null;
    final fond = gardee ? c.accent : c.texte;
    final encre = gardee ? c.surAccent : c.surTexte;
    return Row(
      children: [
        if (principal != null) Expanded(child: principal) else const Spacer(),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          toggled: gardee,
          label: 'Enregistrer',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onGarder,
            child: AnimatedContainer(
              duration: TablTokens.duree,
              width: 80,
              height: 68,
              decoration: BoxDecoration(
                color: fond,
                borderRadius: BorderRadius.circular(34),
                boxShadow: c.ombreFlottant,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    gardee
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 21,
                    color: encre,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    gardee ? 'Enregistré' : 'Enregistrer',
                    style: c.libelleOnglet.copyWith(color: encre),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Une pilule de verre de 68 px : quelque chose devant, un titre, un
/// détail et un chevron d'accent.
class _PiluleBarre extends StatelessWidget {
  const _PiluleBarre({
    required this.devant,
    required this.titre,
    required this.onPresse,
    this.detail,
  });

  final Widget devant;
  final String titre;
  final String? detail;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final detail = this.detail;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        boxShadow: c.ombreFlottant,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Material(
            color: c.verreNav,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(34),
              side: BorderSide(color: c.bord),
            ),
            child: InkWell(
              onTap: onPresse,
              child: SizedBox(
                height: 68,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
                  child: Row(
                    children: [
                      devant,
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              titre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: c.nom.copyWith(height: 1.2),
                            ),
                            if (detail != null)
                              Text(
                                detail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: c.petit.copyWith(height: 1.25),
                              ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: c.accent),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Les emojis de mes Tables, dans des ronds qui se chevauchent.
class _Emojis extends StatelessWidget {
  const _Emojis({required this.emojis});

  final List<String> emojis;

  @override
  Widget build(BuildContext context) {
    if (emojis.isEmpty) return const _RondIcone(icone: Icons.groups_rounded);
    final c = TablCouleurs.of(context);
    const taille = 36.0;
    const pas = 24.0;
    return SizedBox(
      width: taille + pas * (emojis.length - 1),
      height: taille,
      child: Stack(
        children: [
          for (var i = emojis.length - 1; i >= 0; i--)
            Positioned(
              left: pas * i,
              child: Container(
                width: taille,
                height: taille,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: c.tuileChaude,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.plein, width: 2),
                ),
                child: Text(emojis[i], style: const TextStyle(fontSize: 17)),
              ),
            ),
        ],
      ),
    );
  }
}

class _RondIcone extends StatelessWidget {
  const _RondIcone({required this.icone});

  final IconData icone;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: c.tuileChaude, shape: BoxShape.circle),
      child: Icon(icone, size: 20, color: c.texte),
    );
  }
}
