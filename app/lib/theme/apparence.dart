import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/apparence/apparence.dart';
import 'tabl_theme.dart';
import 'tokens.dart';

/// L'apparence choisie, pour tout l'arbre : le jour (la charte,
/// [TablCharte]), la nuit, ou comme le téléphone (voir `TablTheme.mode`).
class TablApparence extends InheritedNotifier<ValueNotifier<Apparence>> {
  const TablApparence({
    super.key,
    required ValueNotifier<Apparence> reglage,
    required super.child,
  }) : super(notifier: reglage);

  static Apparence of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<TablApparence>()
          ?.notifier
          ?.value ??
      Apparence.automatique;

  /// La charte de ce [context] est-elle claire ?
  static bool claire(BuildContext context) =>
      !TablCouleurs.of(context).estSombre;

  static void choisir(BuildContext context, Apparence apparence) {
    final reglage = context
        .getInheritedWidgetOfExactType<TablApparence>()
        ?.notifier;
    reglage?.value = apparence;
  }
}

/// Sous elle, tout prend les couleurs de la nuit, quelle que soit la
/// charte : ce qui est posé sur une photo (la caméra, la finalisation, une
/// couverture) ou sur un ciel (la Constellation). L'accent reste celui de
/// la charte, dans sa valeur de nuit.
///
/// Si [active] est faux, elle ne change rien : on peut la poser en
/// permanence et seulement l'allumer, pour que l'arbre garde sa forme (et
/// la carte, son état).
///
/// [ecranEntier] : posée sur tout un écran (une visionneuse, la
/// finalisation), elle passe aussi la barre d'état en clair. Sans lui, la
/// barre d'état suit la charte (voir `TablApp`).
class TablNuit extends StatelessWidget {
  const TablNuit({
    super.key,
    this.active = true,
    this.ecranEntier = false,
    required this.child,
  });

  final bool active;
  final bool ecranEntier;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final nuit = Theme(
      data: active ? TablTheme.nuit() : Theme.of(context),
      child: child,
    );
    if (!active || !ecranEntier) return nuit;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TablCouleurs.nuit.barreEtat,
      child: nuit,
    );
  }
}

/// Les couleurs propres à l'Explorer, tirées de celles de la charte (ou de
/// la nuit, dans la Constellation) : les tuiles posées sur la carte, la
/// note, la fiche d'un lieu.
@immutable
class PaletteExplorer {
  const PaletteExplorer._(this.c);

  final TablCouleurs c;

  static const charte = PaletteExplorer._(TablCouleurs.charte);
  static const nuit = PaletteExplorer._(TablCouleurs.nuit);

  /// La palette de ce [context] : celle de la nuit sous un [TablNuit].
  static PaletteExplorer of(BuildContext context) =>
      TablCouleurs.of(context).estSombre ? nuit : charte;

  /// Le fond de l'écran.
  Color get fond => c.fond;
  Color get texte => c.texte;
  Color get texteDetail => c.texteDetail;

  /// Une adresse de mes abonnements : une tuile de la couleur du texte.
  Color get tuileCercle => c.estSombre ? c.plein : c.texte;

  /// Très bien noté par mes abonnements : l'accent.
  Color get tuileTresBienNote => c.accent;

  /// J'y suis allé, là où d'autres sont allés aussi : un anneau de la
  /// couleur du texte autour du point, quelle que soit sa couleur.
  Color get anneauMoi => c.texte;

  /// Une adresse où je suis allé moi aussi : une tuile claire, cerclée le
  /// jour.
  Color get tuileVous => c.estSombre ? c.texteDoux : c.plein;
  Color get contourVous => c.estSombre ? Colors.transparent : c.texte;

  /// Une adresse du seul réseau étendu : un point plus petit, gris, et
  /// une pastille de note d'un papier à peine plus sombre que le fond.
  Color get tuileEtendu => c.texteIndication;
  Color get pastilleEtendu => Color.alphaBlend(c.bordFort, c.fond);

  /// Les boutons ronds de la barre flottante du bas.
  Color get barreBouton => c.bord;

  /// Les feuilles posées sur l'écran (« Qui y est allé », recherche).
  Color get surface => c.plein;
  Color get trait => c.bordFin;

  /// La carte d'aperçu d'un lieu, posée en verre sur la carte.
  Color get apercu => c.verreNav;

  /// Les boutons secondaires de cette carte, et le haut du dégradé d'une
  /// photo absente ([repliBas] en est le bas).
  Color get action => Color.alphaBlend(c.bordFin, c.fond);
  Color get repliBas => Color.alphaBlend(c.bordFort, c.fond);

  // --- Sur la carte Mapbox --------------------------------------------------

  /// Le texte d'une pastille de note, selon la teinte de sa tuile.
  Color texteSurTuile(String teinte) => switch (teinte) {
    'tresBienNote' => c.surAccent,
    'vous' => c.estSombre ? c.fond : c.texte,
    'etendu' => c.texte,
    _ => c.estSombre ? c.texte : c.surTexte,
  };

  /// Un groupe de lieux : une bulle pleine, son contour et son nombre.
  Color get groupe => c.plein;
  Color get groupeContour => c.estSombre ? c.bordFort : c.bord;
  Color get groupeTexte => c.texte;

  /// Le tour d'un point de lieu (pas choisi) : il se détache du fond.
  Color get contourPoint => c.estSombre ? c.fond : c.plein;

  /// L'endroit d'une photo : un rond clair cerclé d'accent.
  Color get repere => c.estSombre ? c.texte : c.plein;

  /// Le lieu choisi, ma position : l'accent.
  Color get accent => c.accent;

  // --- La carte où l'on choisit un restaurant ------------------------------

  /// Un restaurant à choisir : un point de l'accent, cerclé de papier.
  Color get pointChoix => c.accent;

  /// Son nom, dans une pastille de papier à peine cerclée et ombrée.
  Color get pastilleNom => c.plein;
  Color get contourPastilleNom => c.bord;
  Color get texteNom => c.texte;

  /// Celui qu'on a touché : sa pastille passe à l'accent, comme une
  /// pastille choisie.
  Color get pastilleNomChoisi => c.accent;
  Color get texteNomChoisi => c.surAccent;

  /// L'ombre légère des pastilles de nom.
  Color get ombrePastille =>
      c.texte.withValues(alpha: c.estSombre ? 0.4 : 0.18);

  /// Des restaurants à choisir trop serrés : une bulle de l'accent, cerclée
  /// de papier, leur nombre dessus.
  Color get groupeChoix => c.accent;
  Color get groupeChoixContour => c.plein;
  Color get groupeChoixTexte => c.surAccent;

  /// Le fond le temps que la carte dessine ses rues, de la couleur de la
  /// carte claire.
  Color get attenteCarte => c.plein;
}
