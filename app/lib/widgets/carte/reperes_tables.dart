import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../theme/carte_tables.dart';

/// Les repères de la carte des tables, prêts à dessiner : ce que la carte
/// reçoit de l'écran à chaque mouvement ([CalqueTables]).

/// Le côté de sa table où se pose une étiquette.
enum SensPointe { haut, bas, droite, gauche }

/// L'étiquette d'une table : « ★ 4,7 », pointée vers elle.
class EtiquetteCarte {
  const EtiquetteCarte({
    required this.cle,
    required this.latitude,
    required this.longitude,
    required this.texte,
    required this.sens,
    this.dx = 0,
    this.nom,
    this.personnes = false,
    this.faite = false,
    this.nouvelle = false,
    this.enregistree = false,
    this.vue = false,
    this.vogue = false,
    this.etendue = false,
    this.grande = false,
    this.attenuee = false,
    this.ordre = 0,
  });

  final String cle;
  final double latitude;
  final double longitude;

  /// La note (« 4,7 »), ou le nombre de personnes ([personnes]).
  final String texte;
  final bool personnes;

  /// Touchée : son nom, devant la note.
  final String? nom;
  final SensPointe sens;

  /// L'étiquette glisse d'autant au-dessus de sa pointe.
  final double dx;
  final bool faite;
  final bool nouvelle;
  final bool enregistree;
  final bool vue;
  final bool vogue;
  final bool etendue;
  final bool grande;
  final bool attenuee;
  final double ordre;
}

/// Une bulle de plusieurs tables, son nombre et la part de celles où je
/// suis allé ; décalée de ([dx], [dy]) depuis son point, son nom en
/// ([nomX], [nomY]).
class BulleCarte {
  const BulleCarte({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.tables,
    required this.faites,
    required this.nouvelles,
    required this.diametre,
    required this.police,
    this.nom,
    this.nomX = 0,
    this.nomY = 0,
    this.attenuee = false,
    this.ordre = 500,
  });

  final String id;
  final double latitude;
  final double longitude;
  final int tables;
  final int faites;
  final int nouvelles;
  final double diametre;
  final double police;
  final String? nom;
  final double nomX;
  final double nomY;
  final bool attenuee;
  final double ordre;
}

/// Un endroit qu'on touche sans le voir (un pays, au niveau Monde).
class CibleCarte {
  const CibleCarte({
    required this.id,
    required this.latitude,
    required this.longitude,
  });

  final String id;
  final double latitude;
  final double longitude;
}

/// Tout ce que montre la carte des tables à un instant.
class CalqueTables {
  const CalqueTables({
    this.etiquettes = const [],
    this.bulles = const [],
    this.cibles = const [],
  });

  static const vide = CalqueTables();

  final List<EtiquetteCarte> etiquettes;
  final List<BulleCarte> bulles;
  final List<CibleCarte> cibles;
}

// --- Les mesures ---------------------------------------------------------------

const _police = 'InstrumentSans';

TextPainter _texte(
  String texte, {
  required double taille,
  required Color couleur,
  FontWeight poids = FontWeight.w700,
  double espace = 0,
  double? largeurMax,
  List<Shadow>? ombres,
  String famille = _police,
}) {
  return TextPainter(
    text: TextSpan(
      text: texte,
      style: TextStyle(
        fontFamily: famille,
        fontSize: taille,
        fontWeight: poids,
        letterSpacing: espace,
        color: couleur,
        height: 1,
        shadows: ombres,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: largeurMax == null ? null : '…',
  )..layout(maxWidth: largeurMax ?? double.infinity);
}

/// Le contenu d'une étiquette : [marque-page] [nom] ★ note [vu].
class _Contenu {
  _Contenu(EtiquetteCarte e, ReperesTables r, {required String texteVu})
    : grande = e.grande,
      hauteur = ReperesTables.hauteur(grande: e.grande),
      marge = ReperesTables.marge(grande: e.grande) {
    final taille = ReperesTables.taille(grande: e.grande);
    final couleur = e.faite ? r.texteFaite : r.texteAFaire;
    note = _texte(
      e.texte,
      taille: taille,
      couleur: couleur,
      espace: -0.01 * taille,
    );
    nom = e.nom == null
        ? null
        : _texte(
            e.nom!,
            taille: taille,
            couleur: couleur,
            poids: FontWeight.w600,
            largeurMax: 210,
          );
    vu = e.vue
        ? _texte(
            texteVu,
            taille: ReperesTables.tailleVu,
            couleur: couleur.withValues(alpha: 0.62),
          )
        : null;
    marque = e.enregistree;
    icone = e.personnes ? 12 : 10;
    var l = marge * 2;
    if (marque) l += 11 - 2 + _ecart;
    if (nom != null) l += nom!.width + _ecart;
    l += icone + 3 + note.width;
    if (vu != null) l += _ecart - 1 + vu!.width;
    largeur = l;
  }

  static const _ecart = 5.0;

  final bool grande;
  final double hauteur;
  final double marge;
  late final TextPainter note;
  late final TextPainter? nom;
  late final TextPainter? vu;
  late final bool marque;
  late final double icone;
  late final double largeur;
}

/// La largeur d'une étiquette (sans sa pointe), avant [ReperesTables
/// .echelleVogue] : le placement la demande pour chaque table.
double largeurEtiquette(
  EtiquetteCarte e, {
  required bool sombre,
  required String texteVu,
}) => _Contenu(e, ReperesTables.of(sombre: sombre), texteVu: texteVu).largeur;

/// La largeur du nom d'une bulle.
double largeurNomBulle(String nom) => _texte(
  nom,
  taille: ReperesTables.tailleNomBulle,
  couleur: ReperesTables.jour.texteAFaire,
).width;

// --- Le dessin -----------------------------------------------------------------

/// Une image prête pour la carte : à poser avec son point d'attache
/// ([ancreX], [ancreY], en points depuis son coin haut gauche) sur le
/// point de la table.
class ImageRepere {
  ImageRepere(this.image, this.ancreX, this.ancreY);
  final ui.Image image;
  final double ancreX;
  final double ancreY;
}

const echelleImages = 3.0;

Future<ImageRepere> _dessiner(
  double largeur,
  double hauteur,
  double ancreX,
  double ancreY,
  void Function(Canvas toile) dessin,
) async {
  final enregistreur = ui.PictureRecorder();
  final toile = Canvas(enregistreur)..scale(echelleImages);
  dessin(toile);
  final image = await enregistreur.endRecording().toImage(
    (largeur * echelleImages).ceil(),
    (hauteur * echelleImages).ceil(),
  );
  return ImageRepere(image, ancreX, ancreY);
}

/// L'étiquette d'une table, sa pointe vers elle, et sa capsule « NEW ».
Future<ImageRepere> dessinerEtiquette(
  EtiquetteCarte e, {
  required bool sombre,
  required String texteVu,
  required String texteNouveau,
}) {
  final r = ReperesTables.of(sombre: sombre);
  final c = _Contenu(e, r, texteVu: texteVu);
  final k = e.vogue ? ReperesTables.echelleVogue : 1.0;
  final choisie = e.nom != null;
  // La place autour, pour l'ombre et la capsule.
  const bord = 22.0;
  final w = c.largeur, h = c.hauteur;
  final ecart = choisie ? 9.0 : ReperesTables.ecartTable;
  // La pointe (la table) est à l'origine ; l'étiquette autour d'elle.
  final Rect pilule = switch (e.sens) {
    SensPointe.haut => Rect.fromLTWH(-w / 2 + e.dx, -ecart - h, w, h),
    SensPointe.bas => Rect.fromLTWH(-w / 2 + e.dx, ecart, w, h),
    SensPointe.droite => Rect.fromLTWH(ecart, -h / 2, w, h),
    SensPointe.gauche => Rect.fromLTWH(-ecart - w, -h / 2, w, h),
  };
  final capsule = e.nouvelle ? _capsule(texteNouveau, r) : null;
  var haut = pilule.top, bas = pilule.bottom;
  if (capsule != null) {
    if (e.sens == SensPointe.bas) {
      bas = math.max(bas, pilule.bottom + ReperesTables.depasseNouveau);
    } else {
      haut = math.min(haut, pilule.top - ReperesTables.depasseNouveau);
    }
  }
  final gauche = math.min(pilule.left, -6.0) * k - bord;
  final droite = math.max(pilule.right, 6.0) * k + bord;
  final dessus = math.min(haut, -6.0) * k - bord;
  final dessous = math.max(bas, 6.0) * k + bord;
  return _dessiner(droite - gauche, dessous - dessus, -gauche, -dessus, (t) {
    t
      ..translate(-gauche, -dessus)
      ..scale(k);
    // La lueur de la capsule passe derrière l'étiquette : elle teintait
    // la note.
    final place = Offset(
      pilule.center.dx,
      e.sens == SensPointe.bas
          ? pilule.bottom +
                ReperesTables.depasseNouveau -
                ReperesTables.hauteurNouveau
          : pilule.top - ReperesTables.depasseNouveau,
    );
    capsule?.lueur(t, place);
    _peindreEtiquette(t, e, c, r, pilule, choisie: choisie);
    capsule?.corps(t, place);
  });
}

/// La pointe au-dessus ou en dessous de la table : un carré de 8 tourné
/// d'un quart, à cheval sur le bord ([y]), son coin arrondi vers elle.
Path _pointeDroite(double y, int vers) {
  const demi = ReperesTables.pointe / 2;
  final carre = Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTRB(-demi, -demi, demi, demi),
        bottomRight: const Radius.circular(2),
      ),
    );
  final angle = vers > 0 ? math.pi / 4 : -3 * math.pi / 4;
  return carre.transform(Matrix4Lite.rotation(angle, Offset(0, y)));
}

/// La pointe à côté de la table : le bout de l'étiquette est rond
/// ([rayon]), elle part de sa courbe, sans cran. [x] : le bout ; [vers] :
/// son côté.
Path _pointeDeCote(double x, double rayon, int vers) {
  const demi = 5.4;
  final base = x - vers * (rayon - math.sqrt(rayon * rayon - demi * demi));
  final bout = x + vers * (ReperesTables.pointe / math.sqrt2);
  final avant = bout - vers * 1.8;
  return Path()
    ..moveTo(base, -demi)
    ..lineTo(avant, -1.45)
    ..quadraticBezierTo(bout, 0, avant, 1.45)
    ..lineTo(base, demi)
    ..lineTo(base - vers * 4, 0)
    ..close();
}

void _peindreEtiquette(
  Canvas t,
  EtiquetteCarte e,
  _Contenu c,
  ReperesTables r,
  Rect pilule, {
  required bool choisie,
}) {
  final fond = e.faite ? r.fondFaite : r.fondAFaire;
  final contour = e.faite ? r.contourFaite : r.contourAFaire;
  final rayon = Radius.circular(c.hauteur / 2);
  final forme = Path()..addRRect(RRect.fromRectAndRadius(pilule, rayon));
  final silhouette = Path.combine(PathOperation.union, forme, switch (e.sens) {
    SensPointe.haut => _pointeDroite(pilule.bottom, 1),
    SensPointe.bas => _pointeDroite(pilule.top, -1),
    SensPointe.droite => _pointeDeCote(pilule.left, c.hauteur / 2, -1),
    SensPointe.gauche => _pointeDeCote(pilule.right, c.hauteur / 2, 1),
  });
  final etendue = e.etendue;
  final opacite = etendue ? 0.62 : 1.0;

  // L'ombre, plus marquée en vogue et quand elle est choisie.
  final ombre = choisie
      ? (r.ombreVogue, 26.0, 12.0)
      : e.vogue
      ? (r.ombreVogue, 16.0, 6.0)
      : (r.ombre, 10.0, 3.0);
  t.drawPath(
    silhouette.shift(Offset(0, ombre.$3)),
    Paint()
      ..color = ombre.$1.withValues(alpha: ombre.$1.a * opacite)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, ombre.$2 / 2.6),
  );
  // La nuit, une table où je suis allé luit.
  if (e.faite && r.lueurFaite != null) {
    t.drawPath(
      silhouette,
      Paint()
        ..color = r.lueurFaite!
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
  }
  if (contour != null && contour.a > 0) {
    t.drawPath(
      silhouette,
      Paint()
        ..color = contour.withValues(alpha: contour.a * (etendue ? 0.8 : 1))
        ..style = PaintingStyle.stroke
        ..strokeWidth = (choisie ? 2 : ReperesTables.trait) * 2
        ..strokeJoin = StrokeJoin.round,
    );
  }
  t.drawPath(
    silhouette,
    Paint()..color = fond.withValues(alpha: fond.a * opacite),
  );

  // Le contenu, de gauche à droite.
  final couleur = e.faite ? r.texteFaite : r.texteAFaire;
  var x = pilule.left + c.marge;
  final milieu = pilule.center.dy;
  if (c.marque) {
    _marquePage(t, Rect.fromLTWH(x, milieu - 5.5, 11, 11), couleur);
    x += 11 - 2 + _Contenu._ecart;
  }
  if (c.nom case final nom?) {
    nom.paint(t, Offset(x, milieu - nom.height / 2));
    x += nom.width + _Contenu._ecart;
  }
  final icone = Rect.fromLTWH(x, milieu - c.icone / 2, c.icone, c.icone);
  if (e.personnes) {
    _personnes(t, icone, couleur.withValues(alpha: 0.75));
  } else {
    _etoile(t, icone, couleur.withValues(alpha: 0.7));
  }
  x += c.icone + 3;
  c.note.paint(t, Offset(x, milieu - c.note.height / 2));
  x += c.note.width;
  if (c.vu case final vu?) {
    x += _Contenu._ecart - 1;
    vu.paint(t, Offset(x, milieu - vu.height / 2 + 0.5));
  }
}

/// La capsule « NEW » : une goutte d'émail de l'orange de Tabl, posée à
/// cheval sur le bord de l'étiquette. Son dégradé descend du clair au
/// foncé, un fil de lumière court sur son bord haut, et un éclat la
/// traverse en biais. Rend de quoi dessiner sa lueur, puis elle-même,
/// centrée sur `x`, son haut en `y`.
({void Function(Canvas, Offset) lueur, void Function(Canvas, Offset) corps})
_capsule(String texte, ReperesTables r) {
  final lettres = _texte(
    texte,
    taille: ReperesTables.tailleNouveau,
    couleur: r.texteNouveau,
    espace: 0.06 * ReperesTables.tailleNouveau,
  );
  const h = ReperesTables.hauteurNouveau;
  final w = math.max(lettres.width + 12, h + 6);
  RRect forme(Offset o) => RRect.fromRectAndRadius(
    Rect.fromLTWH(o.dx - w / 2, o.dy, w, h),
    const Radius.circular(h / 2),
  );
  void lueur(Canvas t, Offset o) => t.drawRRect(
    forme(o).inflate(1.5),
    Paint()
      ..color = r.lueurNouveau
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  void corps(Canvas t, Offset o) {
    final contour = forme(o);
    final rect = contour.outerRect;
    t.drawRRect(
      contour.shift(const Offset(0, 1.5)),
      Paint()
        ..color = ReperesTables.ombreNouveau
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    // Son trait, puis son émail.
    t.drawRRect(
      contour.inflate(ReperesTables.trait),
      Paint()..color = r.contourNouveau,
    );
    t.drawRRect(
      contour,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          [
            r.nouveauHaut,
            Color.lerp(r.nouveauHaut, r.nouveauBas, 0.62)!,
            r.nouveauBas,
          ],
          const [0, 0.5, 1],
        ),
    );
    t
      ..save()
      ..clipRRect(contour);
    // L'éclat, en biais, vers la droite : doux des deux côtés.
    final eclat = Offset(rect.left + w * 0.74, rect.center.dy);
    const biais = Offset(5.5, 2.6);
    t.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          eclat - biais,
          eclat + biais,
          [
            ReperesTables.eclatNouveau.withValues(alpha: 0),
            ReperesTables.eclatNouveau,
            ReperesTables.eclatNouveau.withValues(alpha: 0),
          ],
          const [0, 0.5, 1],
        ),
    );
    t.restore();
    // Le fil de lumière du bord haut, qui s'éteint à mi-hauteur.
    t.drawRRect(
      contour.deflate(0.45),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..shader = ui.Gradient.linear(rect.topCenter, rect.center, [
          ReperesTables.filNouveau,
          ReperesTables.filNouveau.withValues(alpha: 0),
        ]),
    );
    lettres.paint(
      t,
      Offset(o.dx - lettres.width / 2 + 0.3, o.dy + (h - lettres.height) / 2),
    );
  }

  return (lueur: lueur, corps: corps);
}

void _etoile(Canvas t, Rect r, Color couleur) {
  const points = [
    (12.0, 2.4), (14.95, 8.6), (21.7, 9.45), (16.72, 14.11), (18.02, 20.84), //
    (12.0, 17.55), (5.98, 20.84), (7.28, 14.11), (2.3, 9.45), (9.05, 8.6),
  ];
  final k = r.width / 24;
  final chemin = Path();
  for (final (i, (x, y)) in points.indexed) {
    final p = Offset(r.left + x * k, r.top + y * k);
    i == 0 ? chemin.moveTo(p.dx, p.dy) : chemin.lineTo(p.dx, p.dy);
  }
  t.drawPath(chemin..close(), Paint()..color = couleur);
}

void _marquePage(Canvas t, Rect r, Color couleur) {
  final k = r.width / 24;
  Offset p(double x, double y) => Offset(r.left + x * k, r.top + y * k);
  final chemin = Path()
    ..moveTo(p(6.2, 2.5).dx, p(6.2, 2.5).dy)
    ..lineTo(p(17.8, 2.5).dx, p(17.8, 2.5).dy)
    ..quadraticBezierTo(
      p(19.5, 2.5).dx,
      p(19.5, 2.5).dy,
      p(19.5, 4.2).dx,
      p(19.5, 4.2).dy,
    )
    ..lineTo(p(19.5, 22).dx, p(19.5, 22).dy)
    ..lineTo(p(12, 16.6).dx, p(12, 16.6).dy)
    ..lineTo(p(4.5, 22).dx, p(4.5, 22).dy)
    ..lineTo(p(4.5, 4.2).dx, p(4.5, 4.2).dy)
    ..quadraticBezierTo(
      p(4.5, 2.5).dx,
      p(4.5, 2.5).dy,
      p(6.2, 2.5).dx,
      p(6.2, 2.5).dy,
    )
    ..close();
  t.drawPath(chemin, Paint()..color = couleur);
}

/// Deux personnes, pour le réseau étendu (combien y sont allées).
void _personnes(Canvas t, Rect r, Color couleur) {
  final k = r.width / 24;
  Offset o(double x, double y) => Offset(r.left + x * k, r.top + y * k);
  final devant = Paint()..color = couleur;
  final derriere = Paint()..color = couleur.withValues(alpha: couleur.a * 0.7);
  final corps = Path()
    ..moveTo(o(2.5, 20).dx, o(2.5, 20).dy)
    ..quadraticBezierTo(
      o(3.6, 14.5).dx,
      o(3.6, 14.5).dy,
      o(9, 14.5).dx,
      o(9, 14.5).dy,
    )
    ..quadraticBezierTo(
      o(14.4, 14.5).dx,
      o(14.4, 14.5).dy,
      o(15.5, 20).dx,
      o(15.5, 20).dy,
    )
    ..close();
  final corps2 = Path()
    ..moveTo(o(14.5, 13.6).dx, o(14.5, 13.6).dy)
    ..quadraticBezierTo(
      o(20.8, 13.4).dx,
      o(20.8, 13.4).dy,
      o(21.6, 19.2).dx,
      o(21.6, 19.2).dy,
    )
    ..lineTo(o(16.8, 19.2).dx, o(16.8, 19.2).dy)
    ..close();
  t
    ..drawCircle(o(17, 7.5), 3 * k, derriere)
    ..drawPath(corps2, derriere)
    ..drawCircle(o(9, 8), 3.6 * k, devant)
    ..drawPath(corps, devant);
}

/// Une bulle : un verre noir, le blanc qui monte avec ce que j'ai fait, son
/// nombre, et la pastille orange qui compte les nouveaux.
Future<ImageRepere> dessinerBulle(BulleCarte b, {required bool sombre}) {
  final r = ReperesTables.of(sombre: sombre);
  final s = b.diametre;
  final toutFait = b.faites >= b.tables;
  final pastille = b.nouvelles > 0 && !toutFait
      ? _texte('${b.nouvelles}', taille: 11, couleur: r.texteNouveau)
      : null;
  final lp = pastille == null
      ? 0.0
      : math.max(ReperesTables.hauteurPastille, pastille.width + 8);
  const bord = 14.0;
  final droite = math.max(s / 2, s / 2 - 7 + lp) + bord;
  final dessus = s / 2 + (pastille == null ? 0 : 8) + bord;
  final cote = s / 2 + bord;
  return _dessiner(cote + droite, dessus + cote, cote, dessus, (t) {
    t.translate(cote, dessus);
    // Son ombre, sa lueur la nuit quand j'ai tout fait.
    t.drawCircle(
      const Offset(0, 3),
      s / 2,
      Paint()
        ..color = r.ombre.withValues(alpha: r.sombre ? 0.5 : 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    if (toutFait && r.lueurBulleFaite != null) {
      t.drawCircle(
        Offset.zero,
        s / 2 + 2,
        Paint()
          ..color = r.lueurBulleFaite!
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    // Son trait : blanc sur le verre noir, noir quand il est tout blanc.
    final trait = toutFait
        ? (r.sombre ? null : (r.fondAFaire, 2.0))
        : (r.contourBulle, ReperesTables.trait);
    if (trait != null) {
      t.drawCircle(Offset.zero, s / 2 + trait.$2, Paint()..color = trait.$1);
    }
    t.drawCircle(
      Offset.zero,
      s / 2,
      Paint()..color = toutFait ? r.niveauBulle : r.fondBulle,
    );
    TextPainter nombre(Color couleur) => _texte(
      '${b.tables}',
      taille: b.police,
      couleur: couleur,
      espace: -0.01 * b.police,
    );
    void poser(TextPainter n) =>
        n.paint(t, Offset(-n.width / 2, -n.height / 2));
    poser(nombre(toutFait ? r.texteFaite : r.texteAFaire));
    // Le blanc monte avec ce que j'ai fait (au moins un trait dès une
    // table), et le nombre devient noir là où il passe : toujours net.
    if (!toutFait && b.faites > 0) {
      final part = math.max(b.faites / b.tables, 0.16);
      t
        ..save()
        ..clipRect(Rect.fromLTRB(-s, s / 2 - s * part, s, s))
        // Un rien plus large que le verre : sinon son bord noir dessinait
        // un fin cheveu sous le blanc.
        ..drawCircle(Offset.zero, s / 2 + 0.6, Paint()..color = r.niveauBulle);
      poser(nombre(r.texteFaite));
      t.restore();
    }
    if (pastille != null) {
      final rect = Rect.fromLTWH(
        s / 2 - 7,
        -s / 2 - 8,
        lp,
        ReperesTables.hauteurPastille,
      );
      final forme = RRect.fromRectAndRadius(rect, const Radius.circular(9));
      t.drawRRect(
        forme.shift(const Offset(0, 2)),
        Paint()
          ..color = ReperesTables.ombrePastille
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
      t.drawRRect(
        forme.inflate(ReperesTables.trait),
        Paint()..color = r.contourNouveau,
      );
      t.drawRRect(
        forme,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
            r.nouveauHaut,
            r.nouveauBas,
          ]),
      );
      pastille.paint(
        t,
        Offset(
          rect.center.dx - pastille.width / 2,
          rect.center.dy - pastille.height / 2,
        ),
      );
    }
  });
}

/// Le nom d'une bulle (une ville, un quartier), avec un halo de la couleur
/// de la terre ; attaché par son coin haut gauche.
Future<ImageRepere> dessinerNomBulle(String nom, PaletteFond fond) {
  final halo = fond.terre;
  final texte = _texte(
    fond.bullesEnCapitales ? nom.toUpperCase() : nom,
    taille: ReperesTables.tailleNomBulle,
    couleur: fond.nomsBulles,
    espace: fond.bullesEnCapitales ? 0.12 * 11 : 0,
    ombres: [
      Shadow(color: halo, blurRadius: 2),
      Shadow(color: halo, blurRadius: 3),
      Shadow(color: halo, blurRadius: 5),
    ],
  );
  const bord = 6.0;
  return _dessiner(texte.width + bord * 2, 15 + bord * 2, bord, bord, (t) {
    t.translate(bord, bord);
    texte.paint(t, Offset(0, (15 - texte.height) / 2));
  });
}

/// Une rotation de [angle] autour de [centre], pour un [Path].
abstract final class Matrix4Lite {
  static Float64List rotation(double angle, Offset centre) {
    final c = math.cos(angle), s = math.sin(angle);
    return Float64List.fromList([
      c, s, 0, 0, //
      -s, c, 0, 0,
      0, 0, 1, 0,
      centre.dx, centre.dy, 0, 1,
    ]);
  }
}
