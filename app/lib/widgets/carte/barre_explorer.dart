import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../theme/tokens.dart';
import '../guide.dart';
import '../verre.dart';

import '../../l10n/textes.dart';

/// Une vue de l'Explorer, dans la capsule de la barre du haut :
/// « Amis » et sa carte, « Enregistrement » et son marque-page…
/// [accent] : son icône en accent (l'étincelle de la Constellation).
typedef VueBarreExplorer = ({String libelle, IconData icone, bool accent});

/// La barre du haut de l'Explorer, sur une ligne : les filtres, la
/// recherche, puis les vues (Amis, Enregistrement, Moi,
/// Constellation). Les filtres, un rond, ne bougent pas. Au repos, la
/// recherche n'est qu'un rond avec sa loupe et les vues prennent le reste :
/// seule la vue choisie dit son nom, les autres sont des icônes. Quand on
/// cherche ([rechercheOuverte]), la recherche s'allonge et les vues se
/// rangent en un rond, l'icône de la vue choisie ; le toucher referme la
/// recherche.
///
/// La même barre sert à l'Explorer et à la page de recherche (qui y pose
/// son champ, [champ]), pour que l'une se fonde dans l'autre.
///
/// Composant pur : les gestes repartent par leurs callbacks.
class TablBarreHautExplorer extends StatelessWidget {
  const TablBarreHautExplorer({
    super.key,
    required this.rechercheOuverte,
    required this.onRechercher,
    required this.onFiltres,
    required this.vues,
    required this.vueChoisie,
    required this.onVue,
    this.filtresActifs = 0,
    this.champ,
  });

  final bool rechercheOuverte;

  /// Un tap sur la recherche ; quand elle a son [champ] (sur la page de
  /// recherche), seulement sur la loupe, pour la refermer.
  final VoidCallback onRechercher;
  final VoidCallback onFiltres;

  final List<VueBarreExplorer> vues;
  final int vueChoisie;

  /// Une vue touchée ; recherche ouverte, le rond des vues rend la vue
  /// choisie (pour refermer la recherche).
  final ValueChanged<int> onVue;
  final int filtresActifs;

  /// Le champ de saisie, sur la page de recherche ; `null` : « Rechercher ».
  final Widget? champ;

  static const _rond = TablTokens.hauteurControle;
  static const _espace = TablTokens.espaceS;
  static const _duree = Duration(milliseconds: 420);
  static const _courbe = Cubic(0.32, 1.12, 0.3, 1);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, contraintes) {
        // Ce que laissent les deux ronds : à la recherche ouverte, ou aux
        // vues au repos.
        final grand = contraintes.maxWidth - 2 * _rond - 2 * _espace;
        final recherche = rechercheOuverte ? grand : _rond;
        final largeurVues = rechercheOuverte ? _rond : grand;
        return SizedBox(
          height: _rond,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: 0,
                width: _rond,
                height: _rond,
                child: TablCible(
                  id: 'filtres-explorer',
                  rayon: TablTokens.arrondiBouton,
                  marge: 4,
                  child: _Filtres(actifs: filtresActifs, onPresse: onFiltres),
                ),
              ),
              AnimatedPositioned(
                duration: _duree,
                curve: _courbe,
                left: _rond + _espace,
                top: 0,
                bottom: 0,
                width: recherche,
                child: TablCible(
                  id: 'recherche-explorer',
                  rayon: TablTokens.arrondiBouton,
                  marge: 4,
                  child: _Recherche(
                    largeurOuverte: grand,
                    champ: champ,
                    onPresse: onRechercher,
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: _duree,
                curve: _courbe,
                left: _rond + recherche + 2 * _espace,
                top: 0,
                bottom: 0,
                width: largeurVues,
                child: TablCible(
                  id: 'vues-explorer',
                  rayon: TablTokens.arrondiBouton,
                  marge: 4,
                  child: _Vues(
                    vues: vues,
                    choisie: vueChoisie,
                    rond: rechercheOuverte,
                    largeur: largeurVues,
                    onVue: onVue,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// La capsule des vues : la vue choisie, sur un fond plein, dit son nom ;
/// les autres ne montrent que leur icône. En rond ([rond]), seule
/// l'icône de la vue choisie reste.
///
/// On glisse le doigt d'une vue à l'autre : la sélection suit le doigt, et
/// la vue n'est choisie qu'en lâchant (la Constellation prend tout
/// l'écran : ouverte en chemin, elle couperait le geste).
class _Vues extends StatefulWidget {
  const _Vues({
    required this.vues,
    required this.choisie,
    required this.rond,
    required this.largeur,
    required this.onVue,
  });

  final List<VueBarreExplorer> vues;
  final int choisie;
  final bool rond;
  final double largeur;
  final ValueChanged<int> onVue;

  @override
  State<_Vues> createState() => _VuesState();
}

class _VuesState extends State<_Vues> {
  /// La vue sous le doigt, pendant qu'on glisse ; `null` : on ne glisse pas.
  int? _survolee;

  /// Où finit chaque vue dans la capsule, telle qu'elle est dessinée : le
  /// doigt passe à la suivante en sortant de celle qui est ouverte, et y
  /// reste (elle s'ouvre sous lui).
  List<double> _fins = const [];

  static const _marge = 4.0;
  static const _icone = 36.0;
  static const _iconeMin = 28.0;
  static const _duree = Duration(milliseconds: 420);
  // Sans rebond : une largeur ou une ombre ne passe jamais sous zéro.
  static const _courbe = Curves.easeOutCubic;

  List<VueBarreExplorer> get vues => widget.vues;
  bool get rond => widget.rond;

  int _vueA(double x) {
    // Le bord de la capsule, sa marge, puis les vues.
    final dedans = x - _marge - 1;
    for (var i = 0; i < _fins.length; i++) {
      if (dedans < _fins[i]) return i;
    }
    return _fins.length - 1;
  }

  void _survoler(double x) {
    if (_fins.isEmpty) return;
    final vue = _vueA(x);
    if (vue == (_survolee ?? widget.choisie)) return;
    HapticFeedback.selectionClick();
    setState(() => _survolee = vue);
  }

  void _lacher() {
    final vue = _survolee;
    if (vue == null) return;
    if (vue != widget.choisie) widget.onVue(vue);
    // Une image plus tard : la vue choisie a pris la place de celle qu'on
    // montrait, sans revenir un instant à l'ancienne.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _survolee = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final interieur = widget.largeur - 2 * _marge - 2;
    final n = vues.length;
    final choisie = rond ? widget.choisie : (_survolee ?? widget.choisie);
    // La place qu'il faut au nom de la vue choisie, à sa vraie taille ; s'il
    // manque de place, les icônes des autres se serrent un peu, et s'il en
    // manque encore, la vue choisie n'est plus qu'une icône plutôt qu'un nom
    // illisible.
    final nom = TextPainter(
      text: TextSpan(text: vues[choisie].libelle, style: _Segment.styleNom(c)),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final besoin = _Segment.horsNom + nom.width;
    nom.dispose();
    var icone = n < 2
        ? _icone
        : ((interieur - besoin) / (n - 1)).clamp(_iconeMin, _icone);
    var largeurChoisie = (interieur - (n - 1) * icone).clamp(
      icone,
      double.infinity,
    );
    final nomVisible = largeurChoisie >= besoin * 0.88;
    // Sans son nom, la vue choisie n'a pas à être plus large : toutes se
    // partagent la place.
    if (!nomVisible) icone = largeurChoisie = interieur / n;
    var fin = 0.0;
    _fins = [
      for (var i = 0; i < n; i++) fin += i == choisie ? largeurChoisie : icone,
    ];
    final capsule = _Capsule(
      child: Padding(
        padding: const EdgeInsets.all(_marge),
        child: ClipRect(
          child: OverflowBox(
            alignment: Alignment.centerLeft,
            minWidth: 0,
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < n; i++)
                  // En rond, les autres vues, repliées, ne se touchent ni ne
                  // se lisent.
                  if (rond && i != choisie)
                    ExcludeSemantics(
                      child: IgnorePointer(
                        child: _Segment(
                          vue: vues[i],
                          choisie: false,
                          largeur: 0,
                          avecNom: false,
                          libelle: vues[i].libelle,
                          couleurs: c,
                          onPresse: () {},
                          duree: _duree,
                          courbe: _courbe,
                        ),
                      ),
                    )
                  else
                    _Segment(
                      vue: vues[i],
                      choisie: i == choisie,
                      // En rond, seule la vue choisie reste ; au repos, elle
                      // prend ce que laissent les icônes des autres.
                      largeur: rond
                          ? (i == choisie ? interieur.clamp(0, _icone) : 0)
                          : (i == choisie ? largeurChoisie : icone),
                      avecNom: !rond && i == choisie && nomVisible,
                      fondChoisi: !rond && i == choisie,
                      libelle: rond ? tr.fermerLaRecherche : vues[i].libelle,
                      couleurs: c,
                      onPresse: () => widget.onVue(i),
                      duree: _duree,
                      courbe: _courbe,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
    // En rond (on cherche), rien à glisser.
    if (rond) return capsule;
    return GestureDetector(
      onHorizontalDragStart: (d) => _survoler(d.localPosition.dx),
      onHorizontalDragUpdate: (d) => _survoler(d.localPosition.dx),
      onHorizontalDragEnd: (_) => _lacher(),
      onHorizontalDragCancel: _lacher,
      child: capsule,
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.vue,
    required this.choisie,
    required this.largeur,
    required this.avecNom,
    this.fondChoisi = false,
    required this.libelle,
    required this.couleurs,
    required this.onPresse,
    required this.duree,
    required this.courbe,
  });

  final VueBarreExplorer vue;
  final bool choisie;
  final double largeur;
  final bool avecNom;

  /// Le fond discret de la vue choisie (même sans la place pour son nom).
  final bool fondChoisi;
  final String libelle;
  final TablCouleurs couleurs;

  /// Le nom de la vue choisie.
  static TextStyle styleNom(TablCouleurs c) => c.detail.copyWith(
    color: c.texte,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );

  /// Ce que prend le segment autour de son nom : l'icône, l'espace, l'air
  /// sur les côtés.
  static const horsNom = 19.0 + 6 + 16;
  final VoidCallback onPresse;
  final Duration duree;
  final Curve courbe;

  @override
  Widget build(BuildContext context) {
    final c = couleurs;
    final encre = choisie ? c.texte : c.texteDetail;
    return Semantics(
      button: true,
      selected: choisie,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: AnimatedContainer(
          duration: duree,
          curve: courbe,
          width: largeur,
          height: double.infinity,
          decoration: BoxDecoration(
            // Un fond plat : une ombre serait coupée par la capsule.
            color: fondChoisi
                ? c.texte.withValues(alpha: .08)
                : c.texte.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
          ),
          child: ClipRect(
            child: OverflowBox(
              minWidth: 0,
              maxWidth: double.infinity,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    vue.icone,
                    size: 19,
                    color: vue.accent ? c.accentTexte : encre,
                  ),
                  // Le nom se replie derrière l'icône, en s'effaçant.
                  ClipRect(
                    child: AnimatedAlign(
                      duration: duree,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.centerLeft,
                      widthFactor: avecNom ? 1 : 0,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 250),
                        opacity: avecNom ? 1 : 0,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: (largeur - horsNom + 8).clamp(
                                0,
                                double.infinity,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                vue.libelle,
                                maxLines: 1,
                                softWrap: false,
                                style: styleNom(c),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Une capsule de verre de la barre du haut : la carte bouge dessous.
/// Sans ombre : elle se verrait à travers le verre (comme « Me
/// recentrer »).
class _Capsule extends StatelessWidget {
  const _Capsule({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TablVerre(
      teinte: c.verreNav,
      child: SizedBox.expand(child: child),
    );
  }
}

class _Recherche extends StatelessWidget {
  const _Recherche({
    required this.largeurOuverte,
    required this.champ,
    required this.onPresse,
  });

  final double largeurOuverte;
  final Widget? champ;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final champ = this.champ;
    // La loupe à gauche, puis « Rechercher », qui se serre s'il manque
    // de place ; le champ de la page de recherche garde la largeur de la
    // recherche ouverte, et sa loupe la referme.
    final contenu = _Capsule(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, contraintes) {
            // En rond (au repos) : la loupe au milieu, sans le mot.
            final rond = champ == null && contraintes.maxWidth < 90;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutCubic,
                  left: rond ? (contraintes.maxWidth - 20) / 2 : 13,
                  top: 0,
                  bottom: 0,
                  child: Icon(Icons.search_rounded, size: 20, color: c.texte),
                ),
                if (champ != null)
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 44,
                    child: Semantics(
                      button: true,
                      label: tr.fermerLaRecherche,
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onPresse,
                      ),
                    ),
                  ),
                if (champ != null)
                  Positioned(
                    left: 46,
                    top: 0,
                    bottom: 0,
                    width: (largeurOuverte - 60).clamp(0, double.infinity),
                    child: Align(alignment: Alignment.centerLeft, child: champ),
                  )
                else if (!rond)
                  Positioned(
                    left: 39,
                    right: 8,
                    top: 0,
                    bottom: 0,
                    // Sur un petit téléphone, le mot se serre plutôt que d'être
                    // coupé.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        tr.rechercher,
                        maxLines: 1,
                        softWrap: false,
                        style: c.saisieIndication,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
    if (champ != null) return contenu;
    return Semantics(
      button: true,
      label: tr.rechercher,
      excludeSemantics: true,
      child: GestureDetector(onTap: onPresse, child: contenu),
    );
  }
}

class _Filtres extends StatelessWidget {
  const _Filtres({required this.actifs, required this.onPresse});

  final int actifs;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: true,
      label: actifs == 0 ? tr.filtres : tr.filtresActifsActifs(actifs),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: _Capsule(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(Icons.tune_rounded, size: 21, color: c.texte),
              if (actifs > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$actifs',
                      style: c.rubrique.copyWith(
                        letterSpacing: 0,
                        fontWeight: FontWeight.w700,
                        color: c.surAccent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Constellation » en haut de l'Explorer : passer à ma carte à moi,
/// ville par ville, et en revenir. Allumé quand on y est.
class TablBoutonConstellation extends StatelessWidget {
  const TablBoutonConstellation({
    super.key,
    required this.actif,
    required this.onPresse,
  });

  final bool actif;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final encre = actif ? c.surTexte : c.texte;
    return Semantics(
      button: true,
      selected: actif,
      label: tr.constellation,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          height: TablTokens.hauteurPastille,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: actif ? c.texte : c.plein,
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            border: Border.all(color: actif ? c.texte : c.bord),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.auto_awesome_rounded, size: 15, color: encre),
              const SizedBox(width: 6),
              Text(tr.constellation, style: c.pastille.copyWith(color: encre)),
            ],
          ),
        ),
      ),
    );
  }
}
