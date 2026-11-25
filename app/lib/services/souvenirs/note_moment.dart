import 'presentation_finalisation.dart';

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

/// La note d'un moment : la moyenne de toutes ses étoiles (catégories et
/// plats), `null` quand rien n'est noté. Jamais moyennée entre personnes
/// ni montrée sur la fiche du restaurant.
double? noteDuMoment(Map<String, int> notes) {
  final lignes = lignesNote(notes);
  if (lignes.isEmpty) return null;
  return lignes.fold<int>(0, (somme, l) => somme + l.note) / lignes.length;
}

/// « 4,5 », « 5,0 » : une décimale, à la française.
String libelleNote(double note) =>
    ((note * 10).round() / 10).toStringAsFixed(1).replaceAll('.', ',');

/// Au-dessus du détail : « Notes de Léa », « Vos notes ».
String titreNotes(String auteurPseudo, {required bool estAMoi}) =>
    estAMoi ? 'Vos notes' : 'Notes de $auteurPseudo';
