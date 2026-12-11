import 'package:flutter/widgets.dart';

import '../l10n/textes.dart';
import '../services/apparence/langue_choisie.dart';

/// La langue choisie dans les Réglages, pour tout l'arbre ; `null` : comme
/// le téléphone.
class TablLangue extends InheritedNotifier<LangueChoisie> {
  const TablLangue({
    super.key,
    required LangueChoisie reglage,
    required super.child,
  }) : super(notifier: reglage);

  static Locale? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TablLangue>()?.notifier?.value;

  static Future<void> choisir(BuildContext context, Locale? langue) async =>
      context.getInheritedWidgetOfExactType<TablLangue>()?.notifier?.choisir(
        langue,
      );
}

/// Bâtit l'app dans la langue choisie ([reglage]), sinon dans celle du
/// téléphone. Quand elle change — dans les Réglages, ou celle du téléphone
/// pendant que l'app tourne —, l'app repart de son premier écran : `tr` se
/// lit sans `context`, un écran déjà là garderait des textes de l'ancienne.
class SelonLaLangue extends StatefulWidget {
  const SelonLaLangue({super.key, this.reglage, required this.builder});

  final LangueChoisie? reglage;
  final Widget Function(Locale langue) builder;

  @override
  State<SelonLaLangue> createState() => _SelonLaLangueState();
}

class _SelonLaLangueState extends State<SelonLaLangue>
    with WidgetsBindingObserver {
  late final _reglage = widget.reglage ?? LangueChoisie(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reglage.addListener(_relire);
  }

  @override
  void dispose() {
    _reglage.removeListener(_relire);
    if (widget.reglage == null) _reglage.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _relire() => setState(() {});

  @override
  void didChangeLocales(List<Locale>? locales) => _relire();

  @override
  Widget build(BuildContext context) {
    final choisie = _reglage.value;
    final langue = choisirLangue(
      choisie == null
          ? WidgetsBinding.instance.platformDispatcher.locales
          : [choisie],
    );
    return KeyedSubtree(
      key: ValueKey(langue),
      child: TablLangue(reglage: _reglage, child: widget.builder(langue)),
    );
  }
}
