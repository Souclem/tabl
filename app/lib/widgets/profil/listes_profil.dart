import 'package:flutter/material.dart';

import '../../theme/apercu_carte.dart';
import '../../theme/apparence.dart';
import '../../theme/listes.dart';
import '../../theme/tokens.dart';
import '../avatar.dart';
import '../image_reseau.dart';
import 'drapeau.dart';

/// Le titre d'une rubrique de l'onglet Listes : « Mes listes », et à
/// droite son bouton, s'il en a un : plein ([bouton]) ou discret, une
/// icône seule ([boutonDiscret], la loupe qui ouvre la recherche).
class TablEnTeteRubrique extends StatelessWidget {
  const TablEnTeteRubrique({
    super.key,
    required this.titre,
    this.bouton,
    this.boutonDiscret,
  });

  final String titre;
  final ({IconData icone, String libelle, VoidCallback onPresse})? bouton;
  final ({IconData icone, String libelle, VoidCallback onPresse})?
  boutonDiscret;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final bouton = this.bouton;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeEcran,
        TablTokens.espaceS,
        TablTokens.espaceS,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: TablTokens.tailleRond),
        child: Row(
          children: [
            Expanded(child: Text(titre, style: c.nom)),
            if (boutonDiscret case final discret?)
              IconButton(
                tooltip: discret.libelle,
                onPressed: discret.onPresse,
                icon: Icon(discret.icone, size: 22, color: c.texte),
              ),
            if (bouton != null)
              TablBoutonRondPlein(
                icone: bouton.icone,
                libelle: bouton.libelle,
                onPresse: bouton.onPresse,
              ),
          ],
        ),
      ),
    );
  }
}

/// Un petit bouton rond plein, une icône seule (le « + » de « Mes listes »,
/// celui d'une liste) ; [libelle] : son nom pour VoiceOver.
class TablBoutonRondPlein extends StatelessWidget {
  const TablBoutonRondPlein({
    super.key,
    required this.icone,
    required this.libelle,
    required this.onPresse,
  });

  final IconData icone;
  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return IconButton(
      tooltip: libelle,
      onPressed: onPresse,
      icon: DecoratedBox(
        decoration: BoxDecoration(color: c.texte, shape: BoxShape.circle),
        child: Padding(
          padding: const EdgeInsets.all(7),
          child: Icon(icone, size: 20, color: c.surTexte),
        ),
      ),
    );
  }
}

/// Une photo d'une liste (sa couverture, une adresse), qui remplit sa
/// place. Sans elle (ou si elle ne se charge pas) : un fond de papier et
/// des couverts.
class TablImageDeListe extends StatelessWidget {
  const TablImageDeListe(this.url, {super.key});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final vide = ColoredBox(
      color: c.bordFin,
      child: Center(
        child: Icon(Icons.restaurant_rounded, size: 24, color: c.texteEteint),
      ),
    );
    final url = this.url;
    if (url == null) return vide;
    return TablImageReseau(
      url,
      attente: ColoredBox(color: c.bordFin),
      erreur: vide,
    );
  }
}

/// La couleur de la [rang]-ième liste sans photo d'une rangée (voir
/// [TablImagesListes.couleurs]) ; [depart] décale la rangée.
Color couleurDeListe(int rang, {int depart = 0}) =>
    TablImagesListes.couleur(rang, depart: depart);

/// Une liste sans photo, comme la maquette « Tabl. · Listes »
/// (2026-12-15) : sa [couleur], un léger relief, son [icone] dans un coin
/// et, posé dessus, [enfant].
class TablFondListe extends StatelessWidget {
  const TablFondListe({
    super.key,
    required this.couleur,
    this.icone,
    this.enfant,
  });

  final Color couleur;
  final IconData? icone;
  final Widget? enfant;

  @override
  Widget build(BuildContext context) {
    final icone = this.icone;
    final enfant = this.enfant;
    return DecoratedBox(
      decoration: BoxDecoration(color: couleur),
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: TablImagesListes.relief),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (icone != null)
              Positioned(
                top: 12,
                left: 12,
                child: Icon(icone, size: 20, color: TablSurPhoto.ivoire80),
              ),
            ?enfant,
          ],
        ),
      ),
    );
  }
}

/// La couverture d'une liste sans photo : sa couleur, et les noms de ses
/// premières adresses, puis [reste] (« + 2 autres adresses »).
class TablCouvertureNoms extends StatelessWidget {
  const TablCouvertureNoms({
    super.key,
    required this.couleur,
    required this.noms,
    this.reste,
  });

  final Color couleur;
  final List<String> noms;
  final String? reste;

  @override
  Widget build(BuildContext context) {
    final reste = this.reste;
    return TablFondListe(
      couleur: couleur,
      enfant: Padding(
        padding: const EdgeInsets.all(12),
        child: TablNuit(
          // Une couverture a sa taille : le texte n'y grandit qu'un peu.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: Builder(
              builder: (context) {
                final c = TablCouleurs.of(context);
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final nom in noms)
                      Text(
                        nom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.petit.copyWith(
                          color: c.texte,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (reste != null)
                      Text(
                        reste,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.petit.copyWith(color: c.texteDetail),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// La couverture d'une liste : une grande photo et deux petites ; deux, ou
/// une seule, s'il n'y en a pas plus.
class TablCouvertureListe extends StatelessWidget {
  const TablCouvertureListe({super.key, required this.images});

  /// Trois au plus, la grande en premier.
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    final petites = images.skip(1).take(2).toList();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 2, child: TablImageDeListe(images.firstOrNull)),
        if (petites.isNotEmpty) ...[
          const SizedBox(width: TablImagesListes.joint),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, image) in petites.indexed) ...[
                  if (i > 0) const SizedBox(height: TablImagesListes.joint),
                  Expanded(child: TablImageDeListe(image)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// « Enregistrement » : le marque-page d'or sur l'encre, comme une adresse
/// gardée dans l'Explorer.
class TablCouvertureEnregistrement extends StatelessWidget {
  const TablCouvertureEnregistrement({super.key, this.images = const []});

  /// Ses photos, comme une liste ; vide : le signet seul, en grand.
  final List<String> images;

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) {
      return ColoredBox(
        color: TablApercuCarte.jour.encre,
        child: Center(
          child: Icon(
            Icons.bookmark_rounded,
            size: 44,
            color: TablApercuCarte.jour.or,
          ),
        ),
      );
    }
    // Les photos, et le signet doré dans un coin : c'est l'Enregistrement.
    return Stack(
      fit: StackFit.expand,
      children: [
        TablCouvertureListe(images: images),
        Positioned(
          top: TablTokens.espaceS,
          left: TablTokens.espaceS,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: TablApercuCarte.jour.encre,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.bookmark_rounded,
                size: 16,
                color: TablApercuCarte.jour.or,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Une liste : sa [couverture], et dessous son nom et le nombre de ses
/// adresses — jamais sur la photo, qui n'est pas toujours calme.
class TablCarteListe extends StatelessWidget {
  const TablCarteListe({
    super.key,
    required this.couverture,
    required this.nom,
    required this.detail,
    required this.onPresse,
    this.visibilite,
    this.auteur,
    this.onPresseAuteur,
  });

  final Widget couverture;
  final String nom;

  /// La liste d'un autre : son auteur, en photo dans un coin de la
  /// couverture ; `null` : la mienne.
  final ({String pseudo, String? photoUrl})? auteur;

  /// Sa photo ou son nom touchés : son profil.
  final VoidCallback? onPresseAuteur;

  /// « 4 adresses », « de Léa · 4 adresses ».
  final String detail;

  /// Un cadenas ou un globe, et ce qu'il veut dire (« Moi seul ») ; `null` :
  /// la liste d'un autre.
  final ({IconData icone, String libelle})? visibilite;
  final VoidCallback onPresse;

  /// L'écart avec la carte suivante, dans une rangée.
  static const ecart = TablImagesListes.ecart;

  /// Sa hauteur sous la couverture, à la taille de texte du téléphone.
  static double hauteur(BuildContext context) {
    final c = TablCouleurs.of(context);
    final echelle = MediaQuery.textScalerOf(context);
    double ligne(TextStyle s) =>
        echelle.scale(s.fontSize!) * (s.height ?? 1.3) + 2;
    return TablImagesListes.couverture +
        TablTokens.espaceS +
        ligne(c.nom) +
        ligne(c.petit) +
        TablTokens.espaceXs;
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final visibilite = this.visibilite;
    return Semantics(
      button: true,
      container: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: TablImagesListes.couverture,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(
                  TablImagesListes.arrondiCouverture,
                ),
                child: SizedBox.square(
                  dimension: TablImagesListes.couverture,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      couverture,
                      if (auteur case final auteur?)
                        Positioned(
                          top: TablTokens.espaceS,
                          left: TablTokens.espaceS,
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              color: TablSurPhoto.ivoire,
                              shape: BoxShape.circle,
                            ),
                            child: TablVersProfil(
                              pseudo: auteur.pseudo,
                              onPresse: onPresseAuteur,
                              child: Padding(
                                padding: const EdgeInsets.all(2),
                                child: TablAvatar(
                                  pseudo: auteur.pseudo,
                                  photoUrl: auteur.photoUrl,
                                  rayon: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: TablTokens.espaceS),
              Text(
                nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.nom,
              ),
              Row(
                children: [
                  if (visibilite != null) ...[
                    Icon(
                      visibilite.icone,
                      size: 13,
                      color: c.texteDetail,
                      semanticLabel: visibilite.libelle,
                    ),
                    const SizedBox(width: TablTokens.espaceXs),
                  ],
                  Expanded(
                    // « de Léa · 4 adresses » : son nom mène à son profil.
                    child: TablVersProfil(
                      pseudo: auteur?.pseudo ?? '',
                      onPresse: auteur == null ? null : onPresseAuteur,
                      child: Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.petit,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La couverture de « Nouvelle liste », la dernière de « Mes listes » :
/// un « + » sur le fond des cases vides.
class TablCouvertureNouvelleListe extends StatelessWidget {
  const TablCouvertureNouvelleListe({super.key});

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return ColoredBox(
      color: c.bordFin,
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(color: c.texte, shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(TablTokens.espaceS),
            child: Icon(Icons.add_rounded, size: 28, color: c.surTexte),
          ),
        ),
      ),
    );
  }
}

/// Une ligne des listes automatiques : une ville (avec le drapeau de son
/// pays, [codePays] pouvant être inconnu) ou une cuisine (sans drapeau).
typedef LigneListeAuto = ({
  String nom,
  int nombre,
  bool avecDrapeau,
  String? codePays,
  bool privee,
  String semantique,
  VoidCallback onPresse,
});

/// Les listes automatiques (maquette « Tabl. · Listes », version
/// « 01 · Slide », 2026-12-17) : un bloc sombre ; en haut, l'interrupteur
/// « Par ville » ⇄ « Par cuisine » (on le touche, ou on fait glisser le
/// bloc) ; le titre et le nombre de listes ; puis une ligne par ville (le
/// drapeau de son pays) ou par cuisine, son nombre d'adresses et une
/// flèche.
class TablListesAutomatiques extends StatefulWidget {
  const TablListesAutomatiques({
    super.key,
    required this.villes,
    required this.cuisines,
    required this.libelleVilles,
    required this.libelleCuisines,
    required this.compteVilles,
    required this.compteCuisines,
    required this.voirToutVilles,
    required this.voirToutCuisines,
    required this.voirMoins,
    this.limite = 6,
  });

  final List<LigneListeAuto> villes;
  final List<LigneListeAuto> cuisines;

  /// « Par ville », « Par cuisine ».
  final String libelleVilles;
  final String libelleCuisines;

  /// « 11 listes ».
  final String compteVilles;
  final String compteCuisines;

  /// Au-delà de [limite] lignes, les autres attendent un bouton
  /// (« Voir les 12 villes »), qui devient « Voir moins ». `null` : tout,
  /// tout de suite (une recherche en cours).
  final int? limite;
  final String voirToutVilles;
  final String voirToutCuisines;
  final String voirMoins;

  @override
  State<TablListesAutomatiques> createState() => _TablListesAutomatiquesState();
}

class _TablListesAutomatiquesState extends State<TablListesAutomatiques> {
  /// 0 : les villes ; 1 : les cuisines.
  late int _cote = widget.villes.isEmpty ? 1 : 0;

  /// Le sens de la dernière bascule, pour que les lignes glissent du bon
  /// côté.
  int _sens = 1;

  /// Toutes les lignes montrées, au-delà de la limite.
  bool _deplie = false;

  bool get _deuxCotes => widget.villes.isNotEmpty && widget.cuisines.isNotEmpty;

  void _aller(int cote) {
    if (!_deuxCotes || cote == _cote) return;
    setState(() {
      _sens = cote > _cote ? 1 : -1;
      _cote = cote;
      _deplie = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.villes.isEmpty && widget.cuisines.isEmpty) {
      return const SizedBox.shrink();
    }
    final cote = _deuxCotes ? _cote : (widget.villes.isEmpty ? 1 : 0);
    final toutes = cote == 0 ? widget.villes : widget.cuisines;
    final limite = widget.limite;
    final coupe = limite != null && toutes.length > limite;
    final lignes = coupe && !_deplie ? toutes.take(limite) : toutes;
    return GestureDetector(
      // Glisser le bloc : vers la gauche les cuisines, vers la droite les
      // villes.
      onHorizontalDragEnd: (fin) {
        final vitesse = fin.primaryVelocity ?? 0;
        if (vitesse < -200) _aller(1);
        if (vitesse > 200) _aller(0);
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          TablImagesListes.margeAutomatiques,
          TablTokens.espaceL,
          TablImagesListes.margeAutomatiques,
          TablTokens.espaceM,
        ),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
        decoration: BoxDecoration(
          color: TablImagesListes.fondAutomatiques,
          borderRadius: BorderRadius.circular(
            TablImagesListes.arrondiAutomatiques,
          ),
          boxShadow: const [TablImagesListes.ombreAutomatiques],
        ),
        clipBehavior: Clip.antiAlias,
        child: TablNuit(
          child: Builder(
            builder: (context) {
              final c = TablCouleurs.of(context);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_deuxCotes)
                    _Interrupteur(
                      gauche: widget.libelleVilles,
                      droite: widget.libelleCuisines,
                      cote: cote,
                      onChoisir: _aller,
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Text(
                            cote == 0
                                ? widget.libelleVilles
                                : widget.libelleCuisines,
                            style: c.titreEcran,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: TablImagesListes.fondInterrupteur,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              '✦ ${cote == 0 ? widget.compteVilles : widget.compteCuisines}',
                              style: c.petit.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedSize(
                    duration: TablImagesListes.dureeAutomatiques,
                    curve: TablImagesListes.courbeAutomatiques,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: TablImagesListes.dureeAutomatiques,
                      switchInCurve: TablImagesListes.courbeAutomatiques,
                      switchOutCurve: TablImagesListes.courbeAutomatiques,
                      layoutBuilder: (actuel, anciens) => Stack(
                        alignment: Alignment.topCenter,
                        children: [...anciens, ?actuel],
                      ),
                      transitionBuilder: (enfant, animation) {
                        final entre = enfant.key == ValueKey(cote);
                        final depart = Offset((entre ? 1.0 : -1.0) * _sens, 0);
                        return ClipRect(
                          child: SlideTransition(
                            position: Tween(
                              begin: entre ? depart : -depart,
                              end: Offset.zero,
                            ).animate(animation),
                            child: enfant,
                          ),
                        );
                      },
                      child: Column(
                        key: ValueKey(cote),
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final l in lignes) _LigneAuto(l),
                          if (coupe)
                            _BoutonVoirTout(
                              libelle: _deplie
                                  ? widget.voirMoins
                                  : cote == 0
                                  ? widget.voirToutVilles
                                  : widget.voirToutCuisines,
                              onPresse: () =>
                                  setState(() => _deplie = !_deplie),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Sous les premières lignes : « Voir les 12 villes », puis « Voir moins ».
class _BoutonVoirTout extends StatelessWidget {
  const _BoutonVoirTout({required this.libelle, required this.onPresse});

  final String libelle;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onPresse,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TablImagesListes.fondInterrupteur,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(libelle, style: c.bouton),
          ),
        ),
      ),
    );
  }
}

/// « Par ville | Par cuisine » : la pastille claire glisse sous le côté
/// choisi.
class _Interrupteur extends StatelessWidget {
  const _Interrupteur({
    required this.gauche,
    required this.droite,
    required this.cote,
    required this.onChoisir,
  });

  final String gauche;
  final String droite;
  final int cote;
  final ValueChanged<int> onChoisir;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    Widget libelle(String texte, int i) => Expanded(
      child: Semantics(
        button: true,
        selected: cote == i,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChoisir(i),
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: TablImagesListes.dureeAutomatiques,
              style: c.pastille.copyWith(
                fontWeight: FontWeight.w700,
                color: cote == i ? TablImagesListes.fondAutomatiques : c.texte,
              ),
              child: Text(texte, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
        ),
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: TablImagesListes.fondInterrupteur,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: TablImagesListes.dureeAutomatiques,
              curve: TablImagesListes.courbeAutomatiques,
              alignment: cote == 0
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.texte,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 32),
            child: Row(children: [libelle(gauche, 0), libelle(droite, 1)]),
          ),
        ],
      ),
    );
  }
}

/// Une ville (son drapeau) ou une cuisine : son nom, un cadenas si elle
/// est privée, son nombre d'adresses et une flèche ; un filet au-dessus.
class _LigneAuto extends StatelessWidget {
  const _LigneAuto(this.ligne);

  final LigneListeAuto ligne;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: ligne.semantique,
      excludeSemantics: true,
      child: InkWell(
        onTap: ligne.onPresse,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(
                color: TablImagesListes.filetAutomatiques,
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              if (ligne.avecDrapeau) ...[
                TablDrapeau(
                  code: ligne.codePays,
                  hauteur: 15,
                  contour: c.bordFort,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Text(
                  ligne.nom,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: c.titreFeuille,
                ),
              ),
              if (ligne.privee) ...[
                const SizedBox(width: 6),
                Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: c.texteIndication,
                ),
              ],
              const SizedBox(width: 6),
              Text(
                '${ligne.nombre}',
                style: c.corps.copyWith(
                  color: c.texteIndication,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.texteEteint),
            ],
          ),
        ),
      ),
    );
  }
}
