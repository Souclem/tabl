/// Les réactions à un moment : un émoji par personne, choisi parmi
/// [emojisReaction], qu'on change ou qu'on retire.
library;

/// Les émojis qu'on peut donner à un moment, dans l'ordre du choix. La
/// base n'accepte que ceux-là (`reactions_emoji_permis`) : en ajouter un
/// demande d'abord une migration.
const emojisReaction = ['😋', '😍', '🔥', '🤤', '👏', '😂'];

/// L'émoji des j'aime d'avant les émojis, et de ceux des versions
/// installées qui n'en envoient pas (le défaut de la colonne en base).
const emojiReactionParDefaut = '😍';

/// Combien d'émojis s'affichent devant le nombre de réactions.
const nombreMaxEmojisAffiches = 3;

/// Ma réaction après avoir touché [touche] dans le choix : le même émoji
/// la retire, un autre la remplace.
String? reactionApres(String? actuelle, String touche) =>
    actuelle == touche ? null : touche;

/// Les émojis montrés devant le nombre de réactions : les plus donnés
/// d'abord, à égalité dans l'ordre du choix, [nombreMaxEmojisAffiches]
/// au plus.
List<String> emojisEnTete(Map<String, int> parEmoji) {
  final rang = {for (final (i, e) in emojisReaction.indexed) e: i};
  final donnes = [
    for (final MapEntry(:key, :value) in parEmoji.entries)
      if (value > 0) key,
  ];
  donnes.sort((a, b) {
    final ecart = parEmoji[b]!.compareTo(parEmoji[a]!);
    return ecart != 0
        ? ecart
        : (rang[a] ?? emojisReaction.length).compareTo(
            rang[b] ?? emojisReaction.length,
          );
  });
  return donnes.take(nombreMaxEmojisAffiches).toList();
}

/// Les réactions comptées par émoji, après que ma réaction est passée de
/// [avant] à [apres] (l'un ou l'autre `null` : aucune).
Map<String, int> reactionsApresChangement(
  Map<String, int> parEmoji, {
  required String? avant,
  required String? apres,
}) {
  final comptes = {...parEmoji};
  if (avant != null) {
    final reste = (comptes[avant] ?? 1) - 1;
    if (reste > 0) {
      comptes[avant] = reste;
    } else {
      comptes.remove(avant);
    }
  }
  if (apres != null) comptes[apres] = (comptes[apres] ?? 0) + 1;
  return comptes;
}
