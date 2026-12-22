import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import '../l10n/textes.dart';

/// « Publier » touché sans émoji (retours des testeurs, 2026-12-22) : la
/// feuille « Comment c'était ? » monte, avec les cinq visages. Son bouton
/// publie : « Publier quand même » sans émoji, « Publier » dès qu'un
/// visage est touché. Glissée vers le bas, elle ramène à la photo sans
/// publier, en gardant le visage choisi. Le restaurant, s'il manque aussi,
/// a sa propre feuille, après celle-ci (jamais les deux dans la même).
Future<({Emotion? emotion, bool publier})> ouvrirFeuilleEmotionAvantDePublier(
  BuildContext context,
) async {
  Emotion? choisie;
  final publier = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: TablSurPhoto.voileFeuille,
    builder: (_) => _FeuilleEmotion(onChoix: (e) => choisie = e),
  );
  return (emotion: choisie, publier: publier ?? false);
}

class _FeuilleEmotion extends StatefulWidget {
  const _FeuilleEmotion({required this.onChoix});

  final ValueChanged<Emotion> onChoix;

  @override
  State<_FeuilleEmotion> createState() => _FeuilleEmotionState();
}

class _FeuilleEmotionState extends State<_FeuilleEmotion> {
  Emotion? _choix;

  void _choisir(String emoji) {
    final choisie = Emotion.depuisEmoji(emoji);
    if (choisie == null) return;
    setState(() => _choix = choisie);
    widget.onChoix(choisie);
  }

  @override
  Widget build(BuildContext context) {
    final choisi = _choix != null;
    return TablCadreFeuilleCreation(
      titre: tr.commentCEtait,
      contenu: TablVisagesCreation(
        emojis: [for (final e in Emotion.proposees) e.emoji],
        libelles: [for (final e in Emotion.proposees) e.libelle],
        selection: _choix?.emoji,
        onSelection: _choisir,
      ),
      libelleAction: choisi ? tr.publier : tr.publierQuandMeme,
      enAccent: choisi,
      onAction: () => Navigator.of(context).pop(true),
    );
  }
}
