import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/interrupteur_apparence.dart';
import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Clair ⇄ Sombre : une piste et sa pastille. La toucher (ou la glisser)
/// fait glisser la pastille ; au milieu, la lune se referme en éclipse,
/// cerclée de l'accent, puis l'anneau devient soleil (et l'inverse vers la
/// nuit). Le reste de l'écran suit par [onChange], qui reçoit le centre de
/// l'interrupteur à l'écran : le nouveau thème part de là.
///
/// La pastille part tout de suite, sans attendre le thème (il suit quand
/// l'éclipse est faite).
class TablInterrupteurApparence extends StatelessWidget {
  const TablInterrupteurApparence({
    super.key,
    required this.sombre,
    required this.onChange,
  });

  /// La nuit, en ce moment.
  final bool sombre;

  /// Vers la nuit (`true`) ou le jour, et le centre de l'interrupteur à
  /// l'écran.
  final void Function(bool sombre, Offset centre) onChange;

  @override
  Widget build(BuildContext context) {
    final teintes = _Teintes.de(TablCouleurs.of(context));
    return _Interrupteur(
      valeur: sombre,
      onChange: onChange,
      devance: true,
      libelle: tr.apparence,
      oui: tr.sombre,
      non: tr.clair,
      peintre: (v) => _PeintreAstre(v, teintes),
    );
  }
}

/// Profil privé ⇄ public, du même geste : dans la pastille, un cadenas ;
/// vers le privé, l'anse descend et se ferme d'un petit coup, et la piste
/// prend la teinte de l'accent. De côté, un globe (public) ou un cadenas
/// en trait (privé).
///
/// La pastille suit [prive] : passer en public demande d'abord une
/// confirmation, elle ne bouge qu'une fois la réponse donnée.
class TablInterrupteurPrive extends StatelessWidget {
  const TablInterrupteurPrive({
    super.key,
    required this.prive,
    required this.onChange,
  });

  final bool prive;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final teintes = _Teintes.de(TablCouleurs.of(context));
    return _Interrupteur(
      valeur: prive,
      onChange: (prive, _) => onChange(prive),
      devance: false,
      libelle: tr.profilPrive,
      oui: tr.profilPrive,
      non: tr.profilPublic,
      peintre: (v) => _PeintreCadenas(v, teintes),
    );
  }
}

/// Oui ⇄ non, du même geste que les autres, sans dessin dans la pastille :
/// la piste prend la teinte de l'accent quand c'est oui (une famille de
/// notifications reçue, par exemple).
class TablInterrupteur extends StatelessWidget {
  const TablInterrupteur({
    super.key,
    required this.valeur,
    required this.libelle,
    required this.onChange,
  });

  final bool valeur;

  /// Ce que VoiceOver lit avant « activé » ou « désactivé ».
  final String libelle;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final teintes = _Teintes.de(TablCouleurs.of(context));
    return _Interrupteur(
      valeur: valeur,
      onChange: (v, _) => onChange(v),
      devance: true,
      libelle: libelle,
      oui: tr.active,
      non: tr.desactive,
      peintre: (v) => _PeintreSimple(v, teintes),
    );
  }
}

class _PeintreSimple extends CustomPainter {
  _PeintreSimple(this.v, this.t);

  final double v;
  final _Teintes t;

  @override
  void paint(Canvas canvas, Size taille) =>
      _dessinerPiste(canvas, taille, t, place: v, teinte: v);

  @override
  bool shouldRepaint(_PeintreSimple ancien) => ancien.v != v || ancien.t != t;
}

/// Les couleurs d'un interrupteur, celles de la charte : la piste comme
/// une pastille au repos, la pastille qui glisse comme une puce choisie.
@immutable
class _Teintes {
  const _Teintes({
    required this.piste,
    required this.bordPiste,
    required this.pastille,
    required this.icone,
    required this.deCote,
    required this.accent,
  });

  factory _Teintes.de(TablCouleurs c) => _Teintes(
    piste: c.bordFin,
    bordPiste: c.bordFort,
    pastille: c.texte,
    icone: c.surTexte,
    deCote: c.texteIndication,
    accent: c.accent,
  );

  final Color piste;
  final Color bordPiste;
  final Color pastille;
  final Color icone;
  final Color deCote;
  final Color accent;

  @override
  bool operator ==(Object autre) =>
      autre is _Teintes &&
      autre.piste == piste &&
      autre.bordPiste == bordPiste &&
      autre.pastille == pastille &&
      autre.icone == icone &&
      autre.deCote == deCote &&
      autre.accent == accent;

  @override
  int get hashCode =>
      Object.hash(piste, bordPiste, pastille, icone, deCote, accent);
}

/// Ce qu'ont en commun les interrupteurs : toucher ou glisser, la
/// pastille qui va d'un bout à l'autre ([peintre] dessine tout selon sa
/// place, de 0 à 1), et ce que lit VoiceOver.
class _Interrupteur extends StatefulWidget {
  const _Interrupteur({
    required this.valeur,
    required this.onChange,
    required this.devance,
    required this.libelle,
    required this.oui,
    required this.non,
    required this.peintre,
  });

  final bool valeur;
  final void Function(bool valeur, Offset centre) onChange;

  /// La pastille part dès qu'on touche (l'apparence, dont le thème suit
  /// plus tard) ; sinon elle attend que [valeur] change.
  final bool devance;
  final String libelle;
  final String oui;
  final String non;
  final CustomPainter Function(double v) peintre;

  @override
  State<_Interrupteur> createState() => _InterrupteurState();
}

class _InterrupteurState extends State<_Interrupteur>
    with SingleTickerProviderStateMixin {
  /// 0 : la pastille à gauche ; 1 : à droite.
  late final _place = AnimationController(
    vsync: this,
    duration: TablInterrupteurApparenceStyle.duree,
    value: widget.valeur ? 1 : 0,
  );

  /// Où va la pastille : elle peut devancer [_Interrupteur.valeur].
  late bool _cible = widget.valeur;

  @override
  void didUpdateWidget(_Interrupteur ancien) {
    super.didUpdateWidget(ancien);
    // Seulement quand la valeur change vraiment (d'ailleurs, ou une fois
    // confirmée) : la pastille qui a devancé l'apparence ne revient pas en
    // arrière le temps que le thème suive.
    if (widget.valeur != ancien.valeur && widget.valeur != _cible) {
      _aller(widget.valeur);
    }
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  void _aller(bool valeur) {
    _cible = valeur;
    if (MediaQuery.disableAnimationsOf(context)) {
      _place.value = valeur ? 1 : 0;
    } else if (valeur) {
      _place.forward();
    } else {
      _place.reverse();
    }
  }

  void _basculer([bool? vers]) {
    final valeur = vers ?? !_cible;
    if (valeur == _cible) return;
    HapticFeedback.selectionClick();
    if (widget.devance) _aller(valeur);
    final boite = context.findRenderObject() as RenderBox?;
    final centre = boite == null
        ? Offset.zero
        : boite.localToGlobal(boite.size.center(Offset.zero));
    widget.onChange(valeur, centre);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: _cible,
    label: widget.libelle,
    value: _cible ? widget.oui : widget.non,
    onTap: _basculer,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _basculer,
      // Glisser la pastille : vers la droite, vers la gauche.
      onHorizontalDragEnd: (fin) {
        final vitesse = fin.primaryVelocity ?? 0;
        if (vitesse.abs() > 100) _basculer(vitesse > 0);
      },
      child: SizedBox(
        width: TablInterrupteurApparenceStyle.largeur,
        height: TablInterrupteurApparenceStyle.hauteur,
        child: AnimatedBuilder(
          animation: _place,
          builder: (context, _) => CustomPaint(
            painter: widget.peintre(
              TablInterrupteurApparenceStyle.courbe.transform(_place.value),
            ),
          ),
        ),
      ),
    ),
  );
}

typedef _S = TablInterrupteurApparenceStyle;

/// La piste et la pastille, à plat : rend le rectangle de la pastille, où
/// dessiner ce qu'elle porte. [place] : de 0 (à gauche) à 1 (à droite) ;
/// [teinte] : la part d'accent mêlée à la piste (profil privé).
Rect _dessinerPiste(
  Canvas canvas,
  Size taille,
  _Teintes t, {
  required double place,
  double teinte = 0,
  void Function(Offset gauche, Offset droite)? deCote,
}) {
  final piste = RRect.fromRectAndRadius(
    Offset.zero & taille,
    Radius.circular(taille.height / 2),
  );
  canvas.drawRRect(
    piste,
    Paint()
      ..color = teinte <= 0
          ? t.piste
          : Color.alphaBlend(t.accent.withValues(alpha: 0.3 * teinte), t.piste),
  );
  canvas.drawRRect(
    piste.deflate(0.25),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = t.bordPiste,
  );
  final cy = taille.height / 2;
  deCote?.call(
    Offset(_S.marge + _S.largeurPastille / 2, cy),
    Offset(taille.width - _S.marge - _S.largeurPastille / 2, cy),
  );
  final course = taille.width - 2 * _S.marge - _S.largeurPastille;
  final rect = Rect.fromLTWH(
    _S.marge + course * place,
    (taille.height - _S.hauteurPastille) / 2,
    _S.largeurPastille,
    _S.hauteurPastille,
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      rect,
      const Radius.circular(_S.hauteurPastille / 2),
    ),
    Paint()..color = t.pastille,
  );
  return rect;
}

/// [nuit] : 0 le jour, 1 la nuit ; la place de la pastille et l'astre en
/// découlent.
class _PeintreAstre extends CustomPainter {
  _PeintreAstre(this.nuit, this.t);

  final double nuit;
  final _Teintes t;

  /// La pastille s'attarde au milieu, le temps de l'éclipse.
  double get _place {
    final x = 2 * nuit - 1;
    return 0.5 + 0.5 * x.sign * math.pow(x.abs(), 1.8);
  }

  /// L'astre : 0 le soleil, ½ l'éclipse, 1 la lune.
  double get _astre => ((nuit - 0.15) / 0.7).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size taille) {
    final pastille = _dessinerPiste(
      canvas,
      taille,
      t,
      place: _place,
      // De côté, l'autre astre, en trait : le soleil à gauche la nuit, la
      // lune à droite le jour.
      deCote: (gauche, droite) {
        _soleilEnTrait(
          canvas,
          gauche,
          t.deCote.withValues(alpha: t.deCote.a * nuit),
        );
        _luneEnTrait(
          canvas,
          droite,
          t.deCote.withValues(alpha: t.deCote.a * (1 - nuit)),
        );
      },
    );
    _astreAuCentre(canvas, pastille.center);
  }

  /// Soleil, éclipse ou lune, selon [_astre] ; l'éclipse cerclée de
  /// l'accent.
  void _astreAuCentre(Canvas canvas, Offset centre) {
    const r = _S.rayonIcone;
    final e = _astre;
    void couronne(double force) {
      if (force <= 0) return;
      canvas.drawCircle(
        centre,
        r * 0.98,
        Paint()
          ..color = t.accent.withValues(alpha: 0.9 * force)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(
        centre,
        r * 0.9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = t.accent.withValues(alpha: force),
      );
    }

    if (e >= 0.5) {
      // De l'éclipse (k = 0) à la lune (k = 1) : l'ombre glisse de côté.
      final k = (e - 0.5) / 0.5;
      couronne(1 - k);
      final ombre = centre + Offset(r * 0.62, -r * 0.42) * k;
      canvas.saveLayer(Rect.fromCircle(center: centre, radius: r * 2), Paint());
      canvas.drawCircle(centre, r, Paint()..color = t.icone);
      canvas.drawCircle(
        ombre,
        r * (0.9 + 0.08 * k),
        Paint()..blendMode = BlendMode.dstOut,
      );
      canvas.restore();
    } else {
      // De l'éclipse (k = 0) au soleil (k = 1) : le disque s'éclaire et
      // rapetisse, les rayons sortent de la couronne.
      final k = (0.5 - e) / 0.5;
      couronne(1 - k);
      canvas.drawCircle(
        centre,
        r * (0.86 - 0.3 * k),
        Paint()..color = t.icone.withValues(alpha: k),
      );
      final rayon = Paint()
        ..color = t.icone.withValues(alpha: k)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final dir = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          centre + dir * r * 0.82,
          centre + dir * r * (0.82 + 0.45 * k),
          rayon,
        );
      }
    }
  }

  void _soleilEnTrait(Canvas canvas, Offset centre, Color couleur) {
    if (couleur.a == 0) return;
    const r = _S.rayonIconeDeCote;
    final trait = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centre, r * 0.45, trait);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final dir = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(centre + dir * r * 0.75, centre + dir * r, trait);
    }
  }

  void _luneEnTrait(Canvas canvas, Offset centre, Color couleur) {
    if (couleur.a == 0) return;
    const r = _S.rayonIconeDeCote;
    final lune = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
      Path()..addOval(
        Rect.fromCircle(
          center: centre + const Offset(r * 0.55, -r * 0.4),
          radius: r * 0.85,
        ),
      ),
    );
    canvas.drawPath(
      lune,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PeintreAstre ancien) =>
      ancien.nuit != nuit || ancien.t != t;
}

/// Le cadenas : [prive] de 0 (public, ouvert, à gauche) à 1 (privé, fermé,
/// à droite).
class _PeintreCadenas extends CustomPainter {
  _PeintreCadenas(this.prive, this.t);

  final double prive;
  final _Teintes t;

  /// L'anse : levée (0) ou fermée (1) ; elle descend sur la fin de la
  /// course, dépasse un peu, et remonte d'un cheveu : le « clic ».
  double get _ferme {
    final v = ((prive - 0.45) / 0.55).clamp(0.0, 1.0);
    return Curves.easeOutBack.transform(v);
  }

  @override
  void paint(Canvas canvas, Size taille) {
    final pastille = _dessinerPiste(
      canvas,
      taille,
      t,
      place: prive,
      teinte: prive,
      deCote: (gauche, droite) {
        _globe(canvas, gauche, t.deCote.withValues(alpha: t.deCote.a * prive));
        _cadenas(
          canvas,
          droite,
          t.deCote.withValues(alpha: t.deCote.a * (1 - prive)),
          ferme: 1,
          rayon: _S.rayonIconeDeCote,
          plein: false,
        );
      },
    );
    _cadenas(
      canvas,
      pastille.center,
      t.icone,
      ferme: _ferme,
      rayon: _S.rayonIcone,
      plein: true,
      trou: t.pastille,
    );
  }

  /// Un cadenas centré sur [centre] : son corps, et l'anse levée de
  /// `(1 - ferme)` (décalée sur la droite quand elle est ouverte).
  void _cadenas(
    Canvas canvas,
    Offset centre,
    Color couleur, {
    required double ferme,
    required double rayon,
    required bool plein,
    Color? trou,
  }) {
    if (couleur.a == 0) return;
    final r = rayon;
    final corps = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: centre + Offset(0, r * 0.32),
        width: r * 1.7,
        height: r * 1.25,
      ),
      Radius.circular(r * 0.28),
    );
    final ouvert = 1 - ferme;
    final anse = Path();
    final largeurAnse = r * 1.05;
    final hautAnse = corps.top - r * 0.85 - r * 0.55 * ouvert;
    final gauche = centre.dx - largeurAnse / 2 + r * 0.35 * ouvert.clamp(0, 1);
    final droite = gauche + largeurAnse;
    final basGauche = corps.top + r * 0.1 - r * 0.55 * ouvert;
    anse
      ..moveTo(gauche, basGauche)
      ..lineTo(gauche, hautAnse + largeurAnse / 2)
      ..arcToPoint(
        Offset(droite, hautAnse + largeurAnse / 2),
        radius: Radius.circular(largeurAnse / 2),
      )
      ..lineTo(droite, corps.top + r * 0.1);
    canvas.drawPath(
      anse,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = plein ? 1.9 : 1.4
        ..strokeCap = StrokeCap.round,
    );
    if (plein) {
      canvas.drawRRect(corps, Paint()..color = couleur);
      if (trou != null) {
        canvas.drawCircle(
          corps.center.translate(0, -r * 0.08),
          r * 0.16,
          Paint()..color = trou,
        );
      }
    } else {
      canvas.drawRRect(
        corps,
        Paint()
          ..color = couleur
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _globe(Canvas canvas, Offset centre, Color couleur) {
    if (couleur.a == 0) return;
    const r = _S.rayonIconeDeCote;
    final trait = Paint()
      ..color = couleur
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(centre, r, trait);
    canvas.drawOval(
      Rect.fromCenter(center: centre, width: r * 0.95, height: r * 2),
      trait,
    );
    canvas.drawLine(centre.translate(-r, 0), centre.translate(r, 0), trait);
  }

  @override
  bool shouldRepaint(_PeintreCadenas ancien) =>
      ancien.prive != prive || ancien.t != t;
}
