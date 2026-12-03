import 'package:flutter/material.dart';

/// Dit à [builder] quand son contenu arrive à l'écran, une seule fois :
/// une animation ne se joue pas tant qu'on n'a pas défilé jusqu'à elle.
/// Vrai tout de suite quand l'appareil demande moins d'animations.
class TablAuRegard extends StatefulWidget {
  const TablAuRegard({super.key, required this.builder, this.margeBas = 110});

  final Widget Function(BuildContext context, bool vu) builder;

  /// Ce qui cache le bas de l'écran (la barre de la fiche).
  final double margeBas;

  @override
  State<TablAuRegard> createState() => _TablAuRegardState();
}

class _TablAuRegardState extends State<TablAuRegard> {
  bool _vu = false;
  ScrollPosition? _position;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vu) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _vu = true;
      return;
    }
    _position?.removeListener(_regarder);
    _position = Scrollable.maybeOf(context, axis: Axis.vertical)?.position
      ?..addListener(_regarder);
    WidgetsBinding.instance.addPostFrameCallback((_) => _regarder());
  }

  void _regarder() {
    if (_vu || !mounted) return;
    final boite = context.findRenderObject();
    if (boite is! RenderBox || !boite.hasSize) return;
    final haut = boite.localToGlobal(Offset.zero).dy;
    if (haut > MediaQuery.sizeOf(context).height - widget.margeBas) return;
    _position?.removeListener(_regarder);
    setState(() => _vu = true);
  }

  @override
  void dispose() {
    _position?.removeListener(_regarder);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _vu);
}

/// Un nombre qui monte de zéro jusqu'à sa valeur (« 4,6 », « 12 »), puis
/// de l'ancienne à la nouvelle quand elle change. Ce qui n'est pas un
/// nombre (« – ») s'affiche tel quel.
class TablNombreQuiMonte extends StatefulWidget {
  const TablNombreQuiMonte(
    this.texte, {
    super.key,
    this.style,
    this.actif = true,
    this.retard = Duration.zero,
    this.duree = const Duration(milliseconds: 1200),
  });

  final String texte;
  final TextStyle? style;

  /// `false` : reste à zéro en attendant (voir [TablAuRegard]).
  final bool actif;
  final Duration retard;
  final Duration duree;

  @override
  State<TablNombreQuiMonte> createState() => _TablNombreQuiMonteState();
}

class _TablNombreQuiMonteState extends State<TablNombreQuiMonte>
    with SingleTickerProviderStateMixin {
  static final _nombre = RegExp(r'^\d+(,\d+)?$');

  late final _montee = AnimationController(vsync: this);
  double _de = 0;
  double _vers = 0;

  double get _valeur {
    final total = widget.retard + widget.duree;
    final debut = total == Duration.zero
        ? 0.0
        : widget.retard.inMicroseconds / total.inMicroseconds;
    final t = Interval(
      debut,
      1,
      curve: Curves.easeOutQuart,
    ).transform(_montee.value);
    return _de + (_vers - _de) * t;
  }

  static double? _lire(String texte) =>
      _nombre.hasMatch(texte) ? double.parse(texte.replaceAll(',', '.')) : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _aller();
  }

  @override
  void didUpdateWidget(TablNombreQuiMonte ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.texte != widget.texte || ancien.actif != widget.actif) _aller();
  }

  void _aller() {
    final cible = _lire(widget.texte);
    if (cible == null || !widget.actif) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _vers = cible;
      _montee.value = 1;
      return;
    }
    if (cible == _vers && (_montee.isAnimating || _montee.value == 1)) return;
    _de = _valeur;
    _vers = cible;
    _montee
      ..duration = widget.retard + widget.duree
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _montee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (_lire(widget.texte) == null) return Text(widget.texte, style: style);
    final virgule = widget.texte.indexOf(',');
    final decimales = virgule < 0 ? 0 : widget.texte.length - virgule - 1;
    return Semantics(
      label: widget.texte,
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: _montee,
        builder: (context, _) => Text(
          _valeur.toStringAsFixed(decimales).replaceAll('.', ','),
          maxLines: 1,
          style: style,
        ),
      ),
    );
  }
}
