import 'emotion.dart';
import 'presentation_finalisation.dart';

import '../../l10n/textes.dart';

/// Une ligne du détail de la note : « La cuisine » et ses étoiles (1 à 5).
typedef LigneNote = ({String libelle, int note});

/// Le détail de la note d'un moment, tel que son auteur l'a donné : les
/// catégories notées dans l'ordre de la création, puis les plats dans
/// l'ordre où il les a écrits. Les notes hors de 1 à 5 sont écartées.
List<LigneNote> lignesNote(Map<String, int> notes) {
  bool valide(int? note) => note != null && note >= 1 && note <= 5;
  return [
    for (final categorie in toutesCategoriesEtoiles)
      if (notes[categorie.cle] case final note? when valide(note))
        (libelle: categorie.libelle, note: note),
    for (final cle in clesPlats(notes))
      if (valide(notes[cle])) (libelle: nomPlat(cle), note: notes[cle]!),
  ];
}

/// La note d'un moment, sur 5 : celle de son emoji (😞 1, 😕 2, 🙂 3,
/// 😍 4, 🤩 5), jamais une moyenne de ses étoiles, qui restent le détail.
/// `null` sans emoji (un très ancien moment). Jamais moyennée entre
/// personnes ni montrée sur la fiche du restaurant.
int? noteDuMoment(Emotion? emotion) => switch (emotion) {
  Emotion.decu => 1,
  Emotion.bof => 2,
  Emotion.satisfait || Emotion.neutre => 3,
  Emotion.coupDeCoeur => 4,
  Emotion.inoubliable => 5,
  null => null,
};

/// « 4 » : une note entière, qu'elle vienne de l'emoji ou des étoiles
/// d'un élément.
String libelleNote(int note) => '$note';

/// Au-dessus du détail : « Notes de Léa », « Vos notes ».
String titreNotes(String auteurPseudo, {required bool estAMoi}) =>
    estAMoi ? tr.vosNotes : tr.notesDeAuteurPseudo(auteurPseudo);
