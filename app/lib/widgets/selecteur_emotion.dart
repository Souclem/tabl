import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import 'souvenirs/verre_camera.dart';

/// Sélecteur d'émotion à la finalisation d'un moment : "Comment
/// c'était ?", de vrais emoji, celui choisi grossit légèrement pour se
/// détacher des autres (voir
/// `instruction/Clément (2)/scraps/clement.txt`, B9). On touche un
/// visage, ou on pose le doigt puis on glisse de l'un à l'autre.
///
/// Composant pur : ne connaît aucune notion d'"émotion" métier, juste une
/// liste d'emoji parmi lesquels un seul peut être sélectionné — c'est
/// l'écran appelant qui fait le lien avec son propre modèle.
class TablSelecteurEmotion extends StatelessWidget {
  const TablSelecteurEmotion({
    super.key,
    required this.emojis,
    required this.selection,
    required this.onSelection,
    this.libelles = const [],
    this.montrerNoms = false,
    this.enCapsule = false,
    this.enLoupe = false,
  }) : assert(!enCapsule || !enLoupe, 'Une capsule ou une loupe.');

  final List<String> emojis;

  /// L'emoji actuellement sélectionné, ou `null`.
  final String? selection;

  /// Appelé au toucher, et à chaque nouveau visage survolé en glissant
  /// (jamais pour celui déjà choisi).
  final ValueChanged<String> onSelection;

  /// Le nom de chaque emoji, dans le même ordre ; affiché sous celui qui
  /// est choisi. Vide : aucun nom.
  final List<String> libelles;

  /// Tous les noms d'un coup, et la rangée « respire » : on rappelle
  /// qu'un choix manque.
  final bool montrerNoms;

  /// Posé sur une photo (finalisation) : les visages dans une capsule de
  /// verre, chacun dans une case de 54 px, les noms dessous.
  final bool enCapsule;

  /// Posé sur la caméra (la création sur un seul écran) : une petite
  /// rangée, sans titre ni fond, qui grossit sous le doigt comme le Dock
  /// d'un Mac ; le nom du visage survolé apparaît au-dessus, relâcher le
  /// choisit.
  final bool enLoupe;

  static const double _largeurCase = 54;

  void _glisser(double dx, double largeur) {
    final rang = (dx / (largeur / emojis.length)).floor().clamp(
      0,
      emojis.length - 1,
    );
    if (emojis[rang] != selection) onSelection(emojis[rang]);
  }

  @override
  Widget build(BuildContext context) {
    if (enCapsule) return _capsule();
    if (enLoupe) {
      return _RangeeLoupe(
        emojis: emojis,
        libelles: libelles,
        selection: selection,
        respire: montrerNoms,
        onSelection: onSelection,
      );
    }
    return LayoutBuilder(
      builder: (context, contraintes) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (d) =>
            _glisser(d.localPosition.dx, contraintes.maxWidth),
        onHorizontalDragUpdate: (d) =>
            _glisser(d.localPosition.dx, contraintes.maxWidth),
        child: Row(
          children: [
            for (var i = 0; i < emojis.length; i++)
              Expanded(
                child: _BoutonEmotion(
                  emoji: emojis[i],
                  libelle: i < libelles.length ? libelles[i] : null,
                  actif: emojis[i] == selection,
                  nomVisible: montrerNoms || emojis[i] == selection,
                  respire: montrerNoms,
                  onPresse: () => onSelection(emojis[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _capsule() {
    final cases = [
      for (var i = 0; i < emojis.length; i++)
        SizedBox(
          width: _largeurCase,
          child: _CaseCapsule(
            emoji: emojis[i],
            libelle: i < libelles.length ? libelles[i] : null,
            actif: emojis[i] == selection,
            estompe: selection != null && emojis[i] != selection,
            nomVisible: montrerNoms || emojis[i] == selection,
            respire: montrerNoms,
            onPresse: () => onSelection(emojis[i]),
          ),
        ),
    ];
    final largeurCases =
        _largeurCase * emojis.length + 4.0 * (emojis.length - 1);
    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 58,
            child: const IgnorePointer(
              child: VerreCamera(arrondi: 30, child: SizedBox.expand()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) =>
                  _glisser(d.localPosition.dx, largeurCases),
              onHorizontalDragUpdate: (d) =>
                  _glisser(d.localPosition.dx, largeurCases),
              child: SizedBox(
                width: largeurCases,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: cases,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un visage de la capsule : 54 × 58, le nom 14 px sous la capsule.
class _CaseCapsule extends StatelessWidget {
  const _CaseCapsule({
    required this.emoji,
    required this.libelle,
    required this.actif,
    required this.estompe,
    required this.nomVisible,
    required this.respire,
    required this.onPresse,
  });

  final String emoji;
  final String? libelle;
  final bool actif;
  final bool estompe;
  final bool nomVisible;
  final bool respire;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    return Semantics(
      button: true,
      selected: actif,
      label: libelle,
      excludeSemantics: libelle != null,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 58,
              child: Center(
                child: AnimatedScale(
                  scale: actif ? 1.18 : (respire ? 1.1 : 1.0),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          c.texte.withValues(alpha: actif ? 0.22 : 0),
                          c.bordFin,
                        ],
                        stops: const [0, 0.68],
                      ),
                    ),
                    child: AnimatedOpacity(
                      opacity: estompe ? 0.55 : 1,
                      duration: const Duration(milliseconds: 250),
                      child: Text(
                        emoji,
                        style: const TextStyle(fontSize: 30, height: 1),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (libelle != null)
              AnimatedOpacity(
                opacity: nomVisible ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                child: Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    libelle!,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: TablTokens.policeCreation.copyWith(
                      fontSize: 10,
                      color: actif ? c.accentTexte : c.texteDoux,
                      shadows: TablSurPhoto.ombreTexte,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BoutonEmotion extends StatelessWidget {
  const _BoutonEmotion({
    required this.emoji,
    required this.libelle,
    required this.actif,
    required this.nomVisible,
    required this.respire,
    required this.onPresse,
  });

  final String emoji;
  final String? libelle;
  final bool actif;
  final bool nomVisible;
  final bool respire;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      selected: actif,
      label: libelle,
      excludeSemantics: libelle != null,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: actif ? 1.35 : (respire ? 1.12 : 1.0),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.all(TablTokens.espaceS),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: actif
                      ? c.accent.withValues(alpha: 0.14)
                      : Colors.transparent,
                ),
                child: Text(emoji, style: const TextStyle(fontSize: 32)),
              ),
            ),
            if (libelle != null)
              AnimatedOpacity(
                opacity: nomVisible ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                child: Padding(
                  padding: const EdgeInsets.only(top: TablTokens.espaceXs),
                  child: Text(
                    libelle!,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: c.detail.copyWith(
                      fontSize: 12,
                      color: actif ? c.accentTexte : c.texteDetail,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// La rangée en loupe : des visages de [_taille] au repos ; sous le doigt,
/// celui qu'on survole grossit jusqu'à [_grossissement] fois et ses voisins
/// un peu, en s'écartant. Relâcher choisit celui sous le doigt.
class _RangeeLoupe extends StatefulWidget {
  const _RangeeLoupe({
    required this.emojis,
    required this.libelles,
    required this.selection,
    required this.respire,
    required this.onSelection,
  });

  final List<String> emojis;
  final List<String> libelles;
  final String? selection;
  final bool respire;
  final ValueChanged<String> onSelection;

  @override
  State<_RangeeLoupe> createState() => _RangeeLoupeState();
}

class _RangeeLoupeState extends State<_RangeeLoupe> {
  static const double _taille = 36;
  static const double _ecart = 6;
  static const double _grossissement = 1.9;

  /// Jusqu'où, de part et d'autre du doigt, les visages grossissent.
  static const double _portee = 62;

  /// La place gardée de chaque côté, pour que la rangée grossie tienne.
  static const double _marge = 44;

  /// La hauteur du nom, au-dessus du visage grossi.
  static const double _hauteurNom = 24;

  /// Où est le doigt, dans la rangée ; `null` : aucun doigt.
  double? _doigt;
  int? _survole;

  double get _largeurRepos =>
      widget.emojis.length * _taille + (widget.emojis.length - 1) * _ecart;

  /// Le centre du visage [i] au repos, dans la zone qui reçoit le doigt.
  double _centre(int i) => _marge + i * (_taille + _ecart) + _taille / 2;

  double _facteur(int i) {
    final doigt = _doigt;
    if (doigt == null) {
      if (widget.respire) return 1.25;
      return widget.emojis[i] == widget.selection ? 1.15 : 1;
    }
    final distance = (doigt - _centre(i)).abs();
    return 1 + (_grossissement - 1) * math.max(0, 1 - distance / _portee);
  }

  /// Le visage sous le doigt : le plus proche, même un peu à côté de la
  /// rangée (le doigt cache ce qu'il touche).
  int _sous(double x) {
    var proche = 0;
    for (var i = 1; i < widget.emojis.length; i++) {
      if ((x - _centre(i)).abs() < (x - _centre(proche)).abs()) proche = i;
    }
    return proche;
  }

  void _bouger(double x) {
    final survole = _sous(x);
    if (survole != _survole) HapticFeedback.selectionClick();
    setState(() {
      _doigt = x;
      _survole = survole;
    });
  }

  void _lacher() {
    final choisi = _survole;
    setState(() {
      _doigt = null;
      _survole = null;
    });
    if (choisi != null) widget.onSelection(widget.emojis[choisi]);
  }

  void _annuler() => setState(() {
    _doigt = null;
    _survole = null;
  });

  /// Le bord gauche de chaque visage, à sa taille du moment [tailles]. Les
  /// visages restent jointifs ; le point sous le doigt ne bouge pas (comme
  /// le Dock : celui qu'on voit sous le doigt est celui qu'on choisira).
  /// Sans doigt, la rangée reste centrée.
  List<double> _gauches(List<double> tailles) {
    final n = tailles.length;
    final bords = <double>[];
    var x = 0.0;
    for (var i = 0; i < n; i++) {
      bords.add(x);
      x += tailles[i] + _ecart;
    }
    final largeur = x - _ecart;
    final doigt = _doigt;
    double decalage;
    if (doigt == null) {
      decalage = _marge + (_largeurRepos - largeur) / 2;
    } else {
      // Où tombe le doigt dans la rangée au repos, et le même point dans la
      // rangée grossie : chaque visage et chaque écart s'étirent à part.
      final auRepos = doigt - _marge;
      final pas = _taille + _ecart;
      final rang = (auRepos / pas).floor().clamp(0, n - 1);
      final dans = auRepos - rang * pas;
      final double grossi;
      if (auRepos < 0) {
        grossi = auRepos;
      } else if (dans <= _taille || rang == n - 1) {
        grossi = bords[rang] + dans * tailles[rang] / _taille;
      } else {
        grossi = bords[rang] + tailles[rang] + (dans - _taille);
      }
      decalage = doigt - grossi;
    }
    return [for (final b in bords) b + decalage];
  }

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.nuit;
    final n = widget.emojis.length;
    final tailles = [for (var i = 0; i < n; i++) _taille * _facteur(i)];
    final gauches = _gauches(tailles);
    return Center(
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _bouger(e.localPosition.dx),
        onPointerMove: (e) => _bouger(e.localPosition.dx),
        onPointerUp: (_) => _lacher(),
        onPointerCancel: (_) => _annuler(),
        child: SizedBox(
          width: _largeurRepos + 2 * _marge,
          height: _taille * _grossissement + _hauteurNom,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < n; i++)
                AnimatedPositioned(
                  duration: _duree,
                  curve: Curves.easeOut,
                  left: gauches[i],
                  bottom: 0,
                  child: _VisageLoupe(
                    emoji: widget.emojis[i],
                    libelle: i < widget.libelles.length
                        ? widget.libelles[i]
                        : null,
                    taille: tailles[i],
                    actif: widget.emojis[i] == widget.selection,
                    nomVisible: _survole == i,
                    couleurs: c,
                    onPresse: () => widget.onSelection(widget.emojis[i]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le temps qu'un visage de la loupe met à changer de taille et de place.
const _duree = Duration(milliseconds: 110);

/// Un visage de la loupe, à sa taille du moment ; son nom au-dessus quand
/// le doigt est dessus.
class _VisageLoupe extends StatelessWidget {
  const _VisageLoupe({
    required this.emoji,
    required this.libelle,
    required this.taille,
    required this.actif,
    required this.nomVisible,
    required this.couleurs,
    required this.onPresse,
  });

  final String emoji;
  final String? libelle;
  final double taille;
  final bool actif;
  final bool nomVisible;
  final TablCouleurs couleurs;

  /// Pour les lecteurs d'écran : le doigt, lui, passe par la rangée.
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = couleurs;
    return Semantics(
      button: true,
      selected: actif,
      label: libelle,
      excludeSemantics: libelle != null,
      onTap: onPresse,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          AnimatedContainer(
            duration: _duree,
            curve: Curves.easeOut,
            width: taille,
            height: taille,
            alignment: Alignment.center,
            // Sans fond derrière, comme tout ce qui est posé sur le viseur :
            // seul le visage choisi est cerclé d'accent.
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: actif ? c.accentSurPhoto : Colors.transparent,
                width: 1.5,
              ),
            ),
            // L'emoji suit le rond pendant qu'il grossit.
            child: FractionallySizedBox(
              widthFactor: 0.72,
              heightFactor: 0.72,
              child: FittedBox(
                child: Text(
                  emoji,
                  style: const TextStyle(
                    fontSize: 40,
                    height: 1,
                    shadows: TablSurPhoto.ombreTexte,
                  ),
                ),
              ),
            ),
          ),
          if (libelle != null)
            Positioned(
              bottom: taille + 6,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: nomVisible ? 1 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.verreFond,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: Text(
                        libelle!,
                        maxLines: 1,
                        softWrap: false,
                        style: c.petit.copyWith(
                          fontWeight: FontWeight.w600,
                          color: actif ? c.accentSurPhoto : c.texte,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
