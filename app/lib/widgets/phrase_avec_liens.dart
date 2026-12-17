import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Une phrase dont certains mots se touchent (« … nos Conditions
/// d'utilisation et notre Politique de confidentialité »). Chaque lien
/// est cherché tel quel dans la phrase, dans la langue de l'app ; un lien
/// sans action, ou introuvable, reste du texte.
class TablPhraseAvecLiens extends StatefulWidget {
  const TablPhraseAvecLiens({
    super.key,
    required this.texte,
    required this.liens,
    required this.style,
    this.textAlign = TextAlign.center,
  });

  final String texte;
  final List<({String libelle, VoidCallback? onTap})> liens;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  State<TablPhraseAvecLiens> createState() => _TablPhraseAvecLiensState();
}

class _TablPhraseAvecLiensState extends State<TablPhraseAvecLiens> {
  final _reconnaisseurs = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _reconnaisseurs) {
      r.dispose();
    }
    super.dispose();
  }

  List<InlineSpan> _morceaux() {
    for (final r in _reconnaisseurs) {
      r.dispose();
    }
    _reconnaisseurs.clear();
    final texte = widget.texte;
    final places = [
      for (final lien in widget.liens)
        if (lien.onTap != null && texte.contains(lien.libelle))
          (debut: texte.indexOf(lien.libelle), lien: lien),
    ]..sort((a, b) => a.debut.compareTo(b.debut));

    final morceaux = <InlineSpan>[];
    var curseur = 0;
    for (final place in places) {
      if (place.debut < curseur) continue;
      morceaux.add(TextSpan(text: texte.substring(curseur, place.debut)));
      final reconnaisseur = TapGestureRecognizer()..onTap = place.lien.onTap;
      _reconnaisseurs.add(reconnaisseur);
      morceaux.add(
        TextSpan(
          text: place.lien.libelle,
          recognizer: reconnaisseur,
          style: const TextStyle(decoration: TextDecoration.underline),
        ),
      );
      curseur = place.debut + place.lien.libelle.length;
    }
    morceaux.add(TextSpan(text: texte.substring(curseur)));
    return morceaux;
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(style: widget.style, children: _morceaux()),
    textAlign: widget.textAlign,
  );
}
