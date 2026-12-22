import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/menu_fiche.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import '../bulles_personnes.dart';
import '../image_reseau.dart';
import '../indicateur_page.dart';
import '../nombre_qui_monte.dart';
import '../note_publication.dart';
import 'fiche_infos.dart';
import 'badge_fiche.dart';

import '../../l10n/textes.dart';

// La fiche d'un restaurant (artefacts « Fiche Resto v36 », puis « 39a ») :
// le menu (le nom, toutes les notes), les publications et la barre du bas ;
// le reste est dans `fiche_infos.dart`, `fiche_classement.dart` et
// `fiche_formulaire.dart`. Chaque composant reçoit ses textes prêts à afficher ;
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
  String? note,
  String quand,
});

/// Une publication, en carte : sa photo, sa note, son auteur et le mois.
typedef CartePublication = ({
  String? photoUrl,
  String? note,
  String pseudo,
  String? photoAuteur,
  String quand,
});

/// Ce qui est posé sur le panneau (une carte, une note).
Color _surPanneau(TablCouleurs c) => c.estSombre ? c.bordFin : c.plein;

/// Le menu : un carton à double filet, la cuisine et la ville en petites
/// capitales, le nom en serif, un losange, « Découvert par… », puis le
/// panneau des notes et ce qui vient dessous (le prix et les infos, les
/// proches). Ses badges ([TablBadgeFiche]) dans ses coins du haut, dans
/// le cadre du filet.
class TablMenuFiche extends StatelessWidget {
  const TablMenuFiche({
    super.key,
    required this.nom,
    this.genre = '',
    this.decouverte,
    this.badgeGauche,
    this.badgeDroite,
    this.panneau,
    this.suite = const [],
  });

  final String nom;

  /// Sous le losange : la ligne « Découvert par » ([TablDecouvertPar])
  /// ; tant qu'elle se lit, sa place (un vide de sa hauteur).
  final Widget? decouverte;

  /// Dans les coins du haut.
  final Widget? badgeGauche;
  final Widget? badgeDroite;

  /// « Végétarien · Liège ».
  final String genre;

  /// Sous le losange : le panneau des notes, ou un message.
  final Widget? panneau;

  /// Sous le panneau.
  final List<Widget> suite;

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
    final decouverte = this.decouverte;
    // Un badge dans le coin du double filet, à l'intérieur du cadre.
    const coin = 8.0;
    Widget badge(Widget enfant) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      transitionBuilder: (enfant, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 1.3, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: enfant,
        ),
      ),
      child: enfant,
    );
    final avecBadges = badgeGauche != null || badgeDroite != null;
    final marge = etroit ? 18.0 : 22.0;
    // Ce qui est à hauteur des badges s'écarte d'eux, des deux côtés
    // pour rester centré.
    final horsBadges = avecBadges
        ? coin + TablBadgeFiche.taille + 4 - marge
        : 0.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: c.plein,
            borderRadius: BorderRadius.circular(6),
            boxShadow: c.ombreCarte,
          ),
          padding: EdgeInsets.fromLTRB(
            marge,
            // Les badges ne mordent jamais sur le nom : sans cuisine ni
            // ville à côté d'eux, il passe dessous.
            !avecBadges
                ? 46
                : genre.isNotEmpty
                ? 60
                : coin + TablBadgeFiche.taille + 8,
            marge,
            20,
          ),
          child: Column(
            children: [
              if (genre.isNotEmpty) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horsBadges),
                  child: Text(
                    genre.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: TablMenuFicheStyles.genre.copyWith(
                      color: c.texteIndication,
                    ),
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
              if (decouverte != null) ...[
                const SizedBox(height: 14),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: decouverte,
                ),
              ],
              if (panneau case final panneau?) ...[
                const SizedBox(height: 18),
                panneau,
              ],
              for (final partie in suite) ...[
                const SizedBox(height: 14),
                partie,
              ],
            ],
          ),
        ),
        filet(8, c.bordFort),
        filet(12, c.bordFin),
        // Un badge arrive comme on l'appose : un peu plus grand, puis à
        // sa place.
        if (badgeGauche case final gauche?)
          Positioned(left: coin, top: coin, child: badge(gauche)),
        if (badgeDroite case final droite?)
          Positioned(right: coin, top: coin, child: badge(droite)),
      ],
    );
  }
}

/// « Découvert par Julie · mars 2026 », sous le nom du restaurant : la
/// tête de la personne venue la première, cerclée d'accent, puis la
/// phrase, son nom en gras. Libre ([libre]) : un rond en pointillés et
/// son « + », « Découvert par vous ? » ; sans [personne] ni [libre] (je
/// ne peux pas voir qui) : un drapeau.
class TablDecouvertPar extends StatelessWidget {
  const TablDecouvertPar({
    super.key,
    required this.debut,
    required this.fin,
    required this.libelle,
    this.nom,
    this.libre = false,
    this.personne,
    this.onPresse,
  });

  /// La personne touchée (sa tête, la phrase qui la nomme) : son profil ;
  /// `null` : rien à ouvrir (personne, ou quelqu'un que je ne peux voir).
  final VoidCallback? onPresse;

  /// Sa hauteur, réservée tant qu'elle se lit.
  static const hauteur = 26.0;

  final String debut;
  final String? nom;
  final String fin;

  /// Ce que lit le lecteur d'écran.
  final String libelle;
  final bool libre;
  final ({String pseudo, String? photoUrl})? personne;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final personne = this.personne;
    final nom = this.nom;
    const diametre = 24.0;
    final rond = personne != null
        ? Container(
            padding: const EdgeInsets.all(1.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.accent, width: 1.5),
            ),
            // Profil : toute la ligne est dans TablVersProfil, plus bas.
            child: TablAvatar(
              pseudo: personne.pseudo,
              photoUrl: personne.photoUrl,
              rayon: diametre / 2 - 3,
            ),
          )
        : SizedBox.square(
            dimension: diametre,
            child: CustomPaint(
              painter: _RondDecouverte(
                couleur: libre ? c.texteIndication : c.accent,
                pointilles: libre,
              ),
              child: Icon(
                libre ? Icons.add_rounded : Icons.flag_rounded,
                size: 14,
                color: libre ? c.texteIndication : c.accentTexte,
              ),
            ),
          );
    final style = TablMenuFicheStyles.decouverte.copyWith(
      color: libre ? c.texteIndication : c.texteDetail,
    );
    return Semantics(
      label: libelle,
      button: onPresse != null,
      excludeSemantics: true,
      child: TablVersProfil(
        pseudo: personne?.pseudo ?? '',
        onPresse: personne == null ? null : onPresse,
        child: SizedBox(
          height: hauteur,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: diametre,
                child: Center(child: rond),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: debut),
                      if (nom != null)
                        TextSpan(
                          text: nom,
                          style: TextStyle(
                            color: libre ? c.texteIndication : c.texte,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      TextSpan(text: fin),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le rond d'une ligne « Découvert par » sans visage : plein, ou en
/// pointillés quand la place est libre.
class _RondDecouverte extends CustomPainter {
  _RondDecouverte({required this.couleur, required this.pointilles});

  final Color couleur;
  final bool pointilles;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = couleur;
    final r = size.width / 2 - 1;
    final centre = size.center(Offset.zero);
    if (!pointilles) {
      canvas.drawCircle(centre, r, p);
      return;
    }
    final rect = Rect.fromCircle(center: centre, radius: r);
    const pas = 2 * math.pi / 16;
    for (var i = 0; i < 16; i++) {
      canvas.drawArc(rect, i * pas, pas * 0.55, false, p);
    }
  }

  @override
  bool shouldRepaint(_RondDecouverte ancien) =>
      ancien.couleur != couleur || ancien.pointilles != pointilles;
}

/// Le menu quand mes abonnements n'y sont pas allés : un titre (personne
/// n'y a publié de moment), un texte, et la création, ce restaurant déjà
/// choisi ([onAjouter]) ; [contour] : le bouton en second plan.
class TablMenuVide extends StatelessWidget {
  const TablMenuVide({
    super.key,
    required this.texte,
    this.titre,
    this.libelleAjouter,
    this.onAjouter,
    this.contour = false,
  });

  final String? titre;
  final String texte;
  final String? libelleAjouter;
  final VoidCallback? onAjouter;
  final bool contour;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final titre = this.titre;
    final libelle = libelleAjouter;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        gradient: TablMenuFicheStyles.degradePanneau(c),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          if (titre != null) ...[
            Text(
              titre,
              textAlign: TextAlign.center,
              style: c.nom.copyWith(color: c.texte),
            ),
            const SizedBox(height: 6),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 270),
            child: Text(
              texte,
              textAlign: TextAlign.center,
              style: c.corps.copyWith(color: c.texteDetail),
            ),
          ),
          if (libelle != null && onAjouter != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: TablBoutonFiche(
                libelle: libelle,
                icone: Icons.add_rounded,
                contour: contour,
                hauteur: 50,
                onPresse: onAjouter,
              ),
            ),
          ],
        ],
      ),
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
        gradient: TablMenuFicheStyles.degradePanneau(c),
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
/// puis les catégories côte à côte. Les notes montent de zéro : en
/// attendant les avis, « 0,0 » tient la place.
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
          label: tr.noteSur5(note),
          excludeSemantics: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              TablNombreQuiMonte(
                note,
                style: TablMenuFicheStyles.note.copyWith(color: c.texte),
                retard: const Duration(milliseconds: 200),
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
                retard: Duration(milliseconds: 350 + i * 110),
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
    required Duration retard,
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
          TablNombreQuiMonte(cat.note, style: styleNote, retard: retard),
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
    this.onPresseAuteur,
  });

  /// Ceux qui défilent.
  final List<PlatNote> plats;

  /// La tête ou le nom de qui l'a noté : son profil (le reste de la
  /// carte ouvre toute la liste).
  final ValueChanged<PlatNote>? onPresseAuteur;

  /// « Voir les 9 » ; `null` : il n'y en a pas d'autre.
  final String? libelleTout;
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
              child: Text(tr.ceQuiRessort.toUpperCase(), style: c.rubrique),
            ),
            if (widget.libelleTout case final libelle?)
              _PiluleContour(
                texte: libelle,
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
                child: _CartePlat(
                  key: ValueKey(_index),
                  plat: plats[_index],
                  onPresseAuteur: switch (widget.onPresseAuteur) {
                    final ouvrir? => () => ouvrir(plats[_index]),
                    null => null,
                  },
                ),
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
  const _CartePlat({super.key, required this.plat, this.onPresseAuteur});

  final PlatNote plat;
  final VoidCallback? onPresseAuteur;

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
      child: TablLignePlat(plat: plat, onPresseAuteur: onPresseAuteur),
    );
  }
}

/// Un plat noté : la tête et le nom de qui l'a noté, quand, puis le plat
/// en serif italique, des points de conduite et sa note, comme sur un
/// menu.
class TablLignePlat extends StatelessWidget {
  const TablLignePlat({
    super.key,
    required this.plat,
    this.onPresse,
    this.onPresseAuteur,
  });

  final PlatNote plat;

  /// Toute la ligne ; `null` : pas touchable.
  final VoidCallback? onPresse;

  /// Sa tête ou son nom seulement : son profil, quoi que fasse la ligne.
  final VoidCallback? onPresseAuteur;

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
        TablVersProfil(
          pseudo: plat.pseudo,
          onPresse: onPresseAuteur,
          child: TablAvatar(
            pseudo: plat.pseudo,
            photoUrl: plat.photoUrl,
            rayon: 18,
          ),
        ),
        SizedBox(width: etroit ? 10 : 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TablVersProfil(
                        pseudo: plat.pseudo,
                        onPresse: onPresseAuteur,
                        child: Text(
                          plat.pseudo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: c.pastille.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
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

/// « Côte de porc ······ 5/5 » : le plat prend sa largeur (un long nom
/// s'écrit plus petit, puis se coupe), les points remplissent le reste.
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
        final reduction = (place / naturelle).clamp(0.72, 1.0);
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
                textScaler: TextScaler.linear(
                  MediaQuery.textScalerOf(context).scale(reduction),
                ),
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

/// « Dernières visites » : les cinq dernières, la plus récente à gauche,
/// toutes pareilles, et « En forme » quand les notes montent.
class TablVisitesMenu extends StatelessWidget {
  const TablVisitesMenu({
    super.key,
    required this.visites,
    this.tendance,
    this.hausse = true,
    this.onPresseVisite,
  });

  final List<VisiteMenu> visites;

  /// Une tête touchée : le profil de qui est venu.
  final ValueChanged<int>? onPresseVisite;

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
              child: Text(tr.dernieresVisites.toUpperCase(), style: c.rubrique),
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
            final notees = visites.any((v) => v.note != null);
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final (i, v) in visites.indexed)
                  SizedBox(
                    width: colonne,
                    child: Semantics(
                      label: [v.pseudo, ?v.note, v.quand].join(', '),
                      button: onPresseVisite != null,
                      excludeSemantics: true,
                      child: Column(
                        children: [
                          TablVersProfil(
                            pseudo: v.pseudo,
                            onPresse: switch (onPresseVisite) {
                              final ouvrir? => () => ouvrir(i),
                              null => null,
                            },
                            child: TablAvatar(
                              pseudo: v.pseudo,
                              photoUrl: v.photoUrl,
                              rayon: 20,
                            ),
                          ),
                          if (notees) const SizedBox(height: 6),
                          if (v.note case final note?)
                            Container(
                              constraints: const BoxConstraints(minWidth: 46),
                              height: 26,
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _surPanneau(c),
                                borderRadius: BorderRadius.circular(
                                  TablTokens.arrondiBouton,
                                ),
                                border: Border.all(color: c.bordFin),
                              ),
                              child: TablNombreQuiMonte(
                                note,
                                retard: Duration(milliseconds: 500 + i * 110),
                                duree: const Duration(milliseconds: 700),
                                style: c.pastille.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: c.texte,
                                ),
                              ),
                            ),
                          if (notees && v.note == null)
                            const SizedBox(height: 26),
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

/// Le titre d'une partie de la fiche : « Publications 20 ».
class TablTitreSectionFiche extends StatelessWidget {
  const TablTitreSectionFiche({super.key, required this.titre, this.compte});

  final String titre;

  /// « 20 », à côté du titre.
  final String? compte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Text.rich(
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
    this.onOuvrirAuteur,
  });

  final List<CartePublication> publications;
  final void Function(int index) onOuvrir;

  /// La tête ou le nom de l'auteur, sous la carte : son profil.
  final void Function(int index)? onOuvrirAuteur;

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
            label: [
              tr.publicationDePseudo(p.pseudo),
              p.quand,
              if (p.note case final note?) tr.noteNote(note),
            ].join(', '),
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
                            photoUrl == null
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
                            if (p.note case final note?)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: TablSceauNote(note: note),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 9),
                    TablVersProfil(
                      pseudo: p.pseudo,
                      onPresse: switch (onOuvrirAuteur) {
                        final ouvrir? => () => ouvrir(i),
                        null => null,
                      },
                      child: Row(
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

/// La barre du bas (maquette « 39a ») : « On y va ? », les têtes de deux
/// personnes à qui le proposer devant ; puis « Enregistrer », en accent
/// une fois gardé.
class TablBarreFiche extends StatelessWidget {
  const TablBarreFiche({
    super.key,
    required this.gardee,
    required this.onGarder,
    this.onYVa,
    this.visages = const [],
  });

  final bool gardee;
  final VoidCallback onGarder;

  /// `null` : pas de « On y va ? ».
  final VoidCallback? onYVa;

  /// Des personnes à qui le proposer (deux au plus sont montrées) ;
  /// vide : une icône à la place.
  final List<BullePersonne> visages;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final principal = onYVa == null
        ? null
        : _PiluleBarre(
            devant: AnimatedSwitcher(
              duration: TablTokens.duree,
              child: visages.isEmpty
                  ? const _RondIcone(icone: Icons.send_rounded)
                  : TablBullesPersonnes(
                      key: const ValueKey('visages'),
                      bulles: visages.take(2).toList(),
                    ),
            ),
            titre: tr.onYVa,
            detail: tr.ceSoirCeWeekEnd,
            onPresse: onYVa!,
          );
    final fond = gardee ? c.accent : c.texte;
    final encre = gardee ? c.surAccent : c.surTexte;
    return Row(
      children: [
        if (principal != null) Expanded(child: principal) else const Spacer(),
        const SizedBox(width: 10),
        Semantics(
          button: true,
          toggled: gardee,
          label: tr.enregistrer,
          excludeSemantics: true,
          child: GestureDetector(
            onTap: onGarder,
            child: AnimatedContainer(
              duration: TablTokens.duree,
              width: 80,
              // 68 px, plus si le texte du téléphone est plus grand.
              constraints: const BoxConstraints(minHeight: 68),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: fond,
                borderRadius: BorderRadius.circular(34),
                boxShadow: c.ombreFlottant,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      gardee ? tr.enregistre : tr.enregistrer,
                      style: c.libelleOnglet.copyWith(color: encre),
                    ),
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
