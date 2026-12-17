import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

import '../l10n/textes.dart';
import 'chargement.dart';

// Tout ce qui s'affiche un instant par-dessus un écran (un message, une
// question avant un geste qui compte) vit ici, et seulement ici :
// `test/architecture/messages_test.dart` refuse un `SnackBar`, un
// `AlertDialog` ou un `showDialog` ailleurs.

/// Vrai quand le réseau manque ; posé par l'app au démarrage
/// (`main.dart`), `null` dans les tests.
ValueListenable<bool>? reseauAbsent;

/// Message générique pour une erreur inattendue (réseau, serveur...) — pas
/// une erreur métier typée, qui porte déjà un message présentable.
/// Mieux vaut ça qu'un écran silencieusement figé sans aucun retour. Sans
/// réseau, c'est lui qu'on nomme : « Aucune connexion internet ».
String get messageErreurGenerique => (reseauAbsent?.value ?? false)
    ? tr.aucuneConnexionInternet
    : tr.uneErreurEstSurvenueReessayez;

/// Un message furtif (« Moment supprimé. », « Flash auto ») : une capsule
/// qui descend en haut de l'écran, au-dessus de tout (une feuille ouverte
/// comprise), puis repart seule. Un toucher ou un glissement vers le haut
/// la ferme ; un nouveau message remplace le précédent.
///
/// [action] : un geste proposé à droite (« Annuler »), le temps de le
/// toucher ; le message reste alors plus longtemps.
void afficherMessage(
  BuildContext context,
  String texte, {
  ({String libelle, VoidCallback onPresse})? action,
}) => _MessageFurtif.montrer(context, texte, erreur: false, action: action);

/// Le temps que reste un message : plus long pour une longue phrase.
Duration dureeMessage(String texte) =>
    Duration(milliseconds: (1600 + 45 * texte.length).clamp(2200, 5000));

/// Une erreur dite en passant : le même message, avec son signe. Sans
/// [texte], l'erreur générique.
void afficherErreur(BuildContext context, [String? texte]) =>
    _MessageFurtif.montrer(
      context,
      texte ?? messageErreurGenerique,
      erreur: true,
    );

/// Une question avant un geste qui compte (« Bloquer bibo ? ») : `true`
/// si l'on confirme, `false` si l'on annule ou touche à côté.
/// [destructive] : l'action en rouge. [annuler] : le libellé du refus
/// (« Continuer », quand refuser veut dire rester).
Future<bool> demanderConfirmation(
  BuildContext context, {
  required String titre,
  String? texte,
  required String action,
  String? annuler,
  bool destructive = false,
}) async {
  final confirme = await ouvrirDialogue<bool>(
    context,
    builder: (contexte) => TablDialogue(
      titre: titre,
      texte: texte,
      actions: [
        (
          libelle: action,
          onPresse: () => Navigator.of(contexte).pop(true),
          style: destructive ? StyleAction.destructive : StyleAction.principale,
        ),
        (
          libelle: annuler ?? tr.annulerCancel,
          onPresse: () => Navigator.of(contexte).pop(false),
          style: StyleAction.refus,
        ),
      ],
    ),
  );
  return confirme ?? false;
}

/// Ouvre une [TablDialogue] (ou ce que rend [builder]) au centre de
/// l'écran, sur un voile. [fermable] : `false` tant qu'un geste est en
/// cours et qu'on ne doit pas fermer en touchant à côté.
Future<T?> ouvrirDialogue<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool fermable = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: fermable,
  builder: builder,
);

/// Comment se présente une action d'une [TablDialogue].
enum StyleAction {
  /// Ce que la boîte propose de faire, en gras.
  principale,

  /// Supprimer, retirer : en rouge, en gras.
  destructive,

  /// Ne rien faire (« Annuler », « Continuer »).
  refus,
}

/// Une action : son libellé, son geste (`null` : pas encore permise) et
/// son style.
typedef ActionDialogue = ({
  String libelle,
  VoidCallback? onPresse,
  StyleAction style,
});

/// La boîte de dialogue de Tabl : une carte pleine, son [titre], un
/// [texte] ou un [contenu] (des champs), puis ses [actions] l'une sous
/// l'autre, séparées d'un trait fin — le refus en dernier. [enCours] : un
/// geste se fait, les actions laissent place à une roue.
class TablDialogue extends StatelessWidget {
  const TablDialogue({
    super.key,
    required this.titre,
    this.texte,
    this.contenu,
    required this.actions,
    this.enCours = false,
  });

  final String titre;
  final String? texte;
  final Widget? contenu;
  final List<ActionDialogue> actions;
  final bool enCours;

  /// La largeur de la carte, comme une alerte de l'iPhone.
  static const double largeur = 300;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final texte = this.texte;
    final contenu = this.contenu;
    final rien = texte == null && contenu == null;
    return Dialog(
      backgroundColor: c.plein,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: TablTokens.espaceXl,
        vertical: TablTokens.espaceL,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: largeur),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  TablTokens.espaceL,
                  TablTokens.margeFeuille,
                  rien ? TablTokens.espaceL : TablTokens.espaceS,
                ),
                child: Text(
                  titre,
                  textAlign: TextAlign.center,
                  style: c.titreFeuille,
                ),
              ),
              if (texte != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    0,
                    TablTokens.margeFeuille,
                    TablTokens.espaceL,
                  ),
                  child: Text(
                    texte,
                    textAlign: TextAlign.center,
                    style: c.corps.copyWith(color: c.texteDoux),
                  ),
                ),
              if (contenu != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                    TablTokens.margeFeuille,
                    TablTokens.espaceL,
                  ),
                  child: contenu,
                ),
              if (enCours)
                _Rangee(
                  child: SizedBox.square(
                    dimension: 20,
                    child: TablChargementLune(couleur: c.texteDetail),
                  ),
                )
              else
                for (final a in actions) _RangeeAction(a),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une rangée de la boîte : un trait fin au-dessus, 52 px de haut.
class _Rangee extends StatelessWidget {
  const _Rangee({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.trait)),
      ),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: TablTokens.hauteurControle,
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RangeeAction extends StatelessWidget {
  const _RangeeAction(this.action);

  final ActionDialogue action;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final permise = action.onPresse != null;
    final couleur = !permise
        ? c.texteEteint
        : switch (action.style) {
            StyleAction.principale => c.accentTexte,
            StyleAction.destructive => c.erreur,
            StyleAction.refus => c.texteDoux,
          };
    return Semantics(
      button: true,
      enabled: permise,
      child: _Rangee(
        onTap: action.onPresse,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.margeFeuille,
          ),
          child: Text(
            action.libelle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: c.bouton.copyWith(
              color: couleur,
              fontWeight: action.style == StyleAction.refus
                  ? FontWeight.w400
                  : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Le message affiché, posé dans le calque le plus haut de l'app.
class _MessageFurtif {
  static OverlayEntry? _courant;

  static void montrer(
    BuildContext context,
    String texte, {
    required bool erreur,
    ({String libelle, VoidCallback onPresse})? action,
  }) {
    final calque = Overlay.maybeOf(context, rootOverlay: true);
    if (calque == null) {
      debugPrint('Message sans écran : $texte');
      return;
    }
    // Les couleurs de l'endroit d'où part le message : une capsule
    // d'encre sur le papier, ivoire dans la caméra (la nuit).
    final c = TablCouleurs.of(context);
    _retirer();
    // La même à chaque redessin : sinon le message rejouait son entrée dès
    // qu'autre chose s'ouvrait.
    final cle = UniqueKey();
    late final OverlayEntry entree;
    entree = OverlayEntry(
      builder: (_) => _Capsule(
        key: cle,
        couleurs: c,
        texte: texte,
        erreur: erreur,
        action: action,
        onFermee: () {
          if (identical(_courant, entree)) _courant = null;
          if (entree.mounted) entree.remove();
        },
      ),
    );
    _courant = entree;
    calque.insert(entree);
  }

  static void _retirer() {
    final courant = _courant;
    _courant = null;
    if (courant != null && courant.mounted) courant.remove();
  }
}

class _Capsule extends StatefulWidget {
  const _Capsule({
    super.key,
    required this.couleurs,
    required this.texte,
    required this.erreur,
    required this.action,
    required this.onFermee,
  });

  final TablCouleurs couleurs;
  final String texte;
  final bool erreur;
  final ({String libelle, VoidCallback onPresse})? action;
  final VoidCallback onFermee;

  @override
  State<_Capsule> createState() => _CapsuleState();
}

class _CapsuleState extends State<_Capsule>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 200),
  );
  Timer? _minuteur;
  var _fermeture = false;

  /// Le temps de lire, ou celui de faire le geste s'il y en a un.
  Duration get _duree => widget.action != null
      ? const Duration(seconds: 5)
      : dureeMessage(widget.texte);

  @override
  void initState() {
    super.initState();
    _animation.forward();
    _minuteur = Timer(_duree, _fermer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _animation.duration = Duration.zero;
      _animation.reverseDuration = Duration.zero;
    }
  }

  Future<void> _fermer() async {
    if (_fermeture) return;
    _fermeture = true;
    _minuteur?.cancel();
    if (mounted) await _animation.reverse();
    widget.onFermee();
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.couleurs;
    final action = widget.action;
    // Sur l'encre, l'accent clair ; sur l'ivoire (la nuit), l'accent foncé.
    final couleurAction = c.estSombre ? c.teinte.jourTexte : c.teinte.nuitTexte;
    final courbe = CurvedAnimation(
      parent: _animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Positioned(
      left: TablTokens.margeEcran,
      right: TablTokens.margeEcran,
      top: MediaQuery.paddingOf(context).top + TablTokens.espaceS,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: FadeTransition(
            opacity: courbe,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0, -0.6),
                end: Offset.zero,
              ).animate(courbe),
              child: GestureDetector(
                onTap: _fermer,
                onVerticalDragEnd: (d) {
                  if ((d.primaryVelocity ?? 0) < 0) _fermer();
                },
                child: Semantics(
                  liveRegion: true,
                  container: true,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Container(
                      constraints: const BoxConstraints(
                        maxWidth: 420,
                        minHeight: TablTokens.tailleRond,
                      ),
                      // Avec une action, son bouton (44 px) donne la
                      // hauteur : pas de marge en plus, la capsule reste
                      // une capsule.
                      padding: EdgeInsets.fromLTRB(
                        widget.erreur ? 14 : 18,
                        action == null ? 10 : 0,
                        action == null ? 18 : 4,
                        action == null ? 10 : 0,
                      ),
                      decoration: BoxDecoration(
                        color: c.texte,
                        borderRadius: BorderRadius.circular(
                          TablTokens.tailleRond / 2,
                        ),
                        boxShadow: c.ombreFlottant,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.erreur) ...[
                            Icon(
                              Icons.error_outline_rounded,
                              size: 20,
                              color: c.surTexte,
                            ),
                            const SizedBox(width: 10),
                          ],
                          Flexible(
                            child: Text(
                              widget.texte,
                              style: c.corps.copyWith(
                                color: c.surTexte,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (action != null)
                            TextButton(
                              onPressed: () {
                                action.onPresse();
                                _fermer();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: couleurAction,
                                minimumSize: const Size(
                                  TablTokens.tailleRond,
                                  TablTokens.tailleRond,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                action.libelle,
                                style: c.bouton.copyWith(
                                  color: couleurAction,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
