import '../restaurants/lieu_restaurant.dart';
import '../social/profil_public.dart';
import 'precompletion_souvenir.dart';

import '../../l10n/textes.dart';

import '../recherche_texte.dart';

/// Le repas qu'on dit avoir fait quand l'heure de la prise ne dit rien de
/// sûr (« Où et quand ») : le matin à 8 h 30, midi à 12 h 30, le soir à
/// 20 h.
const _heureMatin = (heure: 8, minute: 30);
const _heureMidi = (heure: 12, minute: 30);
const _heureSoir = (heure: 20, minute: 0);

/// Le moment stocké (`matin` / `midi` / `soir`) d'un moment en création.
String momentDuBrouillon(DateTime priseLe) => momentDuJour(priseLe);

/// L'heure de repas à garder quand on choisit [moment] : inchangée si la
/// prise est déjà de ce moment, sinon le même jour à l'heure habituelle du
/// repas.
DateTime priseLePourMoment(DateTime priseLe, String moment) {
  if (momentDuBrouillon(priseLe) == moment) return priseLe;
  final heure = switch (moment) {
    'matin' => _heureMatin,
    'midi' => _heureMidi,
    _ => _heureSoir,
  };
  return DateTime(
    priseLe.year,
    priseLe.month,
    priseLe.day,
    heure.heure,
    heure.minute,
  );
}

/// Les personnes dont le pseudo contient [texte] (sans accent ni casse) ;
/// toutes si [texte] est vide.
List<ProfilPublic> filtrerPersonnes(
  List<ProfilPublic> personnes,
  String texte,
) {
  final cherche = normaliserPourRecherche(texte.trim());
  if (cherche.isEmpty) return personnes;
  return [
    for (final p in personnes)
      if (normaliserPourRecherche(p.pseudo).contains(cherche)) p,
  ];
}

/// « Chez qui ? » dans « Où et quand » : les personnes que je suis,
/// celles qui étaient à table ([prioritairesIds]) d'abord, puis par
/// pseudo. Sans recherche, [max] au plus (`null` : toutes), plus celle
/// déjà choisie ([choisieId]) si elle n'y est pas ; avec, toutes celles
/// qui correspondent.
List<ProfilPublic> personnesChezQui(
  List<ProfilPublic> suivis, {
  String recherche = '',
  Set<String> prioritairesIds = const {},
  String? choisieId,
  int? max,
}) {
  final triees = [...filtrerPersonnes(suivis, recherche)]
    ..sort((a, b) {
      final avant =
          (prioritairesIds.contains(a.id) ? 0 : 1) -
          (prioritairesIds.contains(b.id) ? 0 : 1);
      if (avant != 0) return avant;
      return normaliserPourRecherche(
        a.pseudo,
      ).compareTo(normaliserPourRecherche(b.pseudo));
    });
  if (max == null || recherche.trim().isNotEmpty || triees.length <= max) {
    return triees;
  }
  final premieres = triees.take(max).toList();
  final choisie = triees.where((p) => p.id == choisieId).firstOrNull;
  if (choisie != null && !premieres.contains(choisie)) premieres.add(choisie);
  return premieres;
}

final _mention = RegExp(r'^chez\s+@(\S+)$', caseSensitive: false);

/// Ce qu'une suggestion de la maison écrit dans le champ « Chez qui, ou
/// où ? » : « Chez moi », « Chez @martin » (quelqu'un de Tabl), « Chez
/// Mamie », « Pique-nique ».
String texteChezQui(LieuRestaurant lieu) {
  if (lieu.genre == GenreLieu.domicile) return nomDomicile;
  final hote = lieu.hotePseudo;
  if (hote != null) return tr.chezHote(hote);
  return lieu.nom;
}

/// Ce que le champ cherche parmi les personnes et mes lieux : « chez
/// @ma » → « ma ».
String rechercheChezQui(String texte) =>
    texte.trim().replaceFirst(chezEnTete, '').replaceFirst('@', '').trim();

/// Le champ « Chez qui, ou où ? » devenu un lieu personnel : « Chez moi » ;
/// « Chez @martin », quelqu'un de [suivis] ; « Chez Mamie » (ou « Chez
/// @quelquun » que je ne suis pas), quelqu'un hors Tabl ; tout le reste est
/// ailleurs (« Pique-nique », « Au bord du lac »). Un nom déjà dans
/// [mesLieux] : c'est lui. Vide : aucun lieu, et pas d'erreur.
({LieuRestaurant? lieu, String? erreur}) lieuChezQui(
  String texte, {
  List<ProfilPublic> suivis = const [],
  List<LieuRestaurant> mesLieux = const [],
}) {
  final t = texte.trim();
  if (t.isEmpty) return (lieu: null, erreur: null);
  if (normaliserPourRecherche(t) == normaliserPourRecherche(nomDomicile)) {
    return (lieu: const LieuRestaurant.domicile(), erreur: null);
  }
  final pseudo = _mention.firstMatch(t)?.group(1);
  if (pseudo != null) {
    final hote = suivis
        .where(
          (p) =>
              normaliserPourRecherche(p.pseudo) ==
              normaliserPourRecherche(pseudo),
        )
        .firstOrNull;
    if (hote != null) {
      return (
        lieu: LieuRestaurant.chezQuelquun(
          hoteId: hote.id,
          hotePseudo: hote.pseudo,
          hotePhotoUrl: hote.photoUrl,
        ),
        erreur: null,
      );
    }
  }
  final chez = chezEnTete.hasMatch(t);
  return lieuPersonnelSaisi(
    chez ? t.replaceFirst('@', '') : t,
    chez ? GenreLieu.chez : GenreLieu.ailleurs,
    mesLieux: mesLieux,
  );
}
