import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/apparence.dart';
import '../../theme/tabl_theme.dart';
import '../../theme/tokens.dart';
import '../carte/segment_mode_carte.dart';
import '../feuille_menu.dart';
import 'commandes_finalisation.dart';
import 'verre_camera.dart';

import '../../l10n/textes.dart';

// Les feuilles de la finalisation (« Où et quand », « Noter »,
// « Avec qui »…), dans le style du prototype « Création V5 » : verre sombre
// posé sur la photo, titre court, rubriques en petites capitales, lignes à
// cocher, et le bouton en bas à droite. Toujours sombres, comme la caméra.

const _c = TablCouleurs.nuit;
const _marge = 20.0;

/// Le cadre d'une feuille : la poignée, le [titre] (et une [note] à droite,
/// « facultatif »), le [contenu] qui défile, le [pied] qui reste toujours
/// visible, puis le bouton [libelleAction] en bas à droite ([enAccent] : en accent
/// plutôt qu'en verre). [chaud] : le verre se réchauffe (« Où et quand »
/// hors restaurant).
class TablCadreFeuilleCreation extends StatelessWidget {
  const TablCadreFeuilleCreation({
    super.key,
    required this.titre,
    required this.contenu,
    this.note,
    this.libelleAction,
    this.onAction,
    this.pied,
    this.enAccent = false,
    this.chaud = false,
    this.hauteurMax = 0.85,
    this.controleurDefilement,
  });

  final String titre;
  final String? note;
  final Widget contenu;
  final Widget? pied;
  final String? libelleAction;
  final VoidCallback? onAction;
  final bool enAccent;
  final bool chaud;

  /// La part de l'écran que la feuille peut prendre au plus.
  final double hauteurMax;

  /// Celui d'une feuille qu'on tire (`DraggableScrollableSheet`) : tirer
  /// le contenu tire la feuille, même quand il tient en entier.
  final ScrollController? controleurDefilement;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final action = libelleAction;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: flouVerre,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: chaud
                ? TablSurPhoto.verreChaud
                : TablSurPhoto.encre.withValues(alpha: teinteVerre),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(
              top: BorderSide(
                color: chaud ? _c.accent.withValues(alpha: 0.45) : _c.bord,
              ),
            ),
          ),
          child: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: media.size.height * hauteurMax,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _EnTeteTirable(
                    controleur: controleurDefilement,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TablPoigneeFeuille(couleur: _c.texteEteint),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            _marge,
                            10,
                            _marge,
                            6,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(
                                  titre,
                                  style: TablTokens.policeCreation.copyWith(
                                    fontSize: 17,
                                    letterSpacing: -0.17,
                                  ),
                                ),
                              ),
                              if (note case final note?)
                                Text(
                                  note,
                                  style: TablTokens.policeCreation.copyWith(
                                    fontSize: 13,
                                    color: _c.texteDetail,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      controller: controleurDefilement,
                      physics: controleurDefilement == null
                          ? null
                          : const AlwaysScrollableScrollPhysics(),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(_marge, 0, _marge, 6),
                      child: contenu,
                    ),
                  ),
                  if (pied case final pied?)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(_marge, 0, _marge, 0),
                      child: pied,
                    ),
                  if (action != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        14,
                        8,
                        14,
                        14 +
                            (media.viewInsets.bottom > 0
                                ? 0
                                : media.padding.bottom),
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TablBoutonPrincipalFinalisation(
                          libelle: action,
                          vitre: !enAccent,
                          onPresse: onAction,
                        ),
                      ),
                    )
                  else
                    SizedBox(height: 14 + media.padding.bottom),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Les cinq visages d'une feuille (« Comment c'était ? », au toucher de
/// « Publier » sans émoji) : un rond chacun, son nom dessous ; celui de
/// [selection] s'allume.
class TablVisagesCreation extends StatelessWidget {
  const TablVisagesCreation({
    super.key,
    required this.emojis,
    required this.libelles,
    required this.selection,
    required this.onSelection,
  });

  final List<String> emojis;
  final List<String> libelles;
  final String? selection;
  final ValueChanged<String> onSelection;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < emojis.length; i++)
            Expanded(
              child: _Visage(
                emoji: emojis[i],
                libelle: libelles[i],
                choisi: emojis[i] == selection,
                onPresse: () => onSelection(emojis[i]),
              ),
            ),
        ],
      ),
    );
  }
}

class _Visage extends StatelessWidget {
  const _Visage({
    required this.emoji,
    required this.libelle,
    required this.choisi,
    required this.onPresse,
  });

  final String emoji;
  final String libelle;
  final bool choisi;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: choisi,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onPresse();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: choisi ? 1.12 : 1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutBack,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: choisi
                      ? _c.accent.withValues(alpha: 0.22)
                      : _c.texte.withValues(alpha: 0.06),
                  border: Border.all(
                    color: choisi ? _c.accent : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 30, height: 1.1),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                libelle,
                maxLines: 1,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: choisi ? _c.texte : _c.texteDetail,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « PRÈS DE VOS PHOTOS » : une rubrique de feuille.
class TablRubriqueCreation extends StatelessWidget {
  const TablRubriqueCreation(this.texte, {super.key, this.premiere = false});

  final String texte;

  /// La première de la feuille : collée au titre.
  final bool premiere;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: premiere ? 2 : 14, bottom: 8),
      child: Text(
        texte.toUpperCase(),
        style: TablTokens.policeCreation.copyWith(
          fontSize: 11,
          letterSpacing: 0.88,
          color: _c.texteIndication,
        ),
      ),
    );
  }
}

/// Le champ de recherche d'une feuille : une pilule de 44 px. Sert aussi
/// à écrire un nom ([icone] autre que la loupe, [actionClavier] « OK »).
class TablRechercheCreation extends StatelessWidget {
  const TablRechercheCreation({
    super.key,
    required this.controleur,
    required this.indication,
    required this.onChanged,
    this.onSoumis,
    this.icone = Icons.search_rounded,
    this.autofocus = false,
    this.actionClavier = TextInputAction.search,
    this.erreur,
    required this.longueurMax,
  });

  final TextEditingController controleur;
  final String indication;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSoumis;
  final IconData icone;
  final bool autofocus;
  final TextInputAction actionClavier;

  /// Sous le champ, en rouge (un nom qui ne va pas).
  final String? erreur;

  /// Au-delà, la saisie s'arrête (sans compteur). Obligatoire : chaque
  /// champ décide. `null` seulement pour ce qui n'est jamais enregistré
  /// par l'app (une recherche ; l'e-mail et le mot de passe, que Supabase
  /// Auth borne lui-même).
  final int? longueurMax;

  @override
  Widget build(BuildContext context) {
    final style = TablTokens.policeCreation.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w400,
    );
    final erreur = this.erreur;
    if (erreur == null) return _champ(style);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _champ(style),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
          child: Text(
            erreur,
            style: TablTokens.policeCreation.copyWith(
              fontSize: 12.5,
              color: _c.erreur,
            ),
          ),
        ),
      ],
    );
  }

  Widget _champ(TextStyle style) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _c.bord,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(icone, size: 18, color: _c.texteDoux),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controleur,
              onChanged: onChanged,
              onSubmitted: onSoumis,
              autofocus: autofocus,
              style: style,
              cursorColor: _c.accent,
              // Un nom s'écrit avec sa majuscule ; une recherche, non.
              textCapitalization: actionClavier == TextInputAction.search
                  ? TextCapitalization.none
                  : TextCapitalization.sentences,
              textInputAction: actionClavier,
              inputFormatters: [
                if (longueurMax case final n?)
                  LengthLimitingTextInputFormatter(n),
              ],
              decoration: TablTheme.champNu(
                indication: indication,
                styleIndication: style.copyWith(color: _c.texteIndication),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// La maison, à droite de la recherche d'« Où et quand » : touchée, la
/// feuille quitte les restaurants ([actif] : en accent).
class TablBoutonMaisonCreation extends StatelessWidget {
  const TablBoutonMaisonCreation({
    super.key,
    required this.actif,
    required this.onPresse,
  });

  final bool actif;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: actif,
      label: tr.pasAuRestaurant,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: _RondRecherche(
          fond: actif ? _c.accent : _c.bordFin,
          bord: actif ? _c.accent : _c.bordFort,
          // La maison change avec un petit rebond (pleine quand elle est
          // touchée).
          enfant: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (enfant, animation) => ScaleTransition(
              scale: Tween<double>(begin: 0.4, end: 1).animate(animation),
              child: RotationTransition(
                turns: Tween<double>(begin: -0.08, end: 0).animate(animation),
                child: FadeTransition(opacity: animation, child: enfant),
              ),
            ),
            child: Icon(
              actif ? Icons.home_rounded : Icons.home_outlined,
              key: ValueKey(actif),
              size: 20,
              color: actif ? TablSurPhoto.encre : _c.texteDetail,
            ),
          ),
        ),
      ),
    );
  }
}

/// La carte, entre la recherche d'« Où et quand » et la maison : choisir
/// le restaurant en le touchant sur une carte. Cerclée d'accent.
class TablBoutonCarteCreation extends StatelessWidget {
  const TablBoutonCarteCreation({
    super.key,
    required this.onPresse,
    this.actif = false,
  });

  final VoidCallback onPresse;

  /// La carte est à la place de la liste : plein d'accent, comme la
  /// maison touchée.
  final bool actif;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: TablNuit(
      child: TablBoutonCarte(actif: actif, onPresse: onPresse),
    ),
  );
}

/// Un rond à droite de la recherche d'« Où et quand ».
class _RondRecherche extends StatelessWidget {
  const _RondRecherche({
    required this.fond,
    required this.bord,
    required this.enfant,
  });

  final Color fond;
  final Color bord;
  final Widget enfant;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 250),
    width: 44,
    height: 44,
    margin: const EdgeInsets.only(bottom: 4),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: fond,
      border: Border.all(color: bord),
    ),
    child: enfant,
  );
}

/// Un choix en rond, dans une rangée qui défile de côté (« Chez qui ? ») :
/// une photo ([avatar]) ou une [icone], le [libelle] dessous, et quand il
/// est [choisi], un anneau d'accent et une coche. [semantique] : ce que lit
/// VoiceOver (« Chez emma »), quand le libellé seul ne suffit pas.
class TablRondChoixCreation extends StatelessWidget {
  const TablRondChoixCreation({
    super.key,
    required this.libelle,
    required this.choisi,
    required this.onPresse,
    this.avatar,
    this.icone,
    this.semantique,
  });

  final String libelle;
  final bool choisi;
  final VoidCallback onPresse;
  final Widget? avatar;
  final IconData? icone;
  final String? semantique;

  static const double largeur = 68;
  static const double _diametre = 52;

  /// La hauteur d'une rangée de ronds, libellé compris (qui grandit avec
  /// la taille du texte choisie sur le téléphone).
  static double hauteur(BuildContext context) =>
      _diametre +
      6 +
      4 +
      MediaQuery.textScalerOf(context).scale(12.5 * 1.5) +
      2;

  @override
  Widget build(BuildContext context) {
    final avatar = this.avatar;
    return Semantics(
      button: true,
      selected: choisi,
      label: semantique ?? libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: largeur,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: _diametre + 6,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: choisi ? _c.accent : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Container(
                        width: _diametre - 4,
                        height: _diametre - 4,
                        alignment: Alignment.center,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: _c.bord,
                          shape: BoxShape.circle,
                        ),
                        child: avatar != null
                            ? SizedBox.expand(child: avatar)
                            : Icon(icone, size: 20, color: _c.texte),
                      ),
                    ),
                    if (choisi)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _c.texte,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: TablSurPhoto.encre,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: TablSurPhoto.encre,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                libelle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 12.5,
                  height: 1.5,
                  fontWeight: choisi ? FontWeight.w600 : FontWeight.w400,
                  color: _c.texte.withValues(alpha: choisi ? 1 : 0.8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une ligne à choisir : un rond (initiales, photo ou « + »), le [titre] et
/// son [detail], et la case ronde à droite ([coche] `null` : pas de case).
class TablOptionCreation extends StatelessWidget {
  const TablOptionCreation({
    super.key,
    required this.titre,
    required this.onPresse,
    this.detail,
    this.initiales,
    this.avatar,
    this.icone,
    this.coche,
  });

  final String titre;
  final String? detail;

  /// Dans le rond, au choix : les [initiales], un [avatar] (une personne,
  /// avec sa photo), une [icone].
  final String? initiales;
  final Widget? avatar;
  final IconData? icone;
  final bool? coche;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final coche = this.coche;
    final avatar = this.avatar;
    return Semantics(
      button: true,
      checked: coche,
      label: titre,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPresse,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: _c.bordFin)),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _c.bord,
                  shape: BoxShape.circle,
                ),
                child: avatar != null
                    ? SizedBox.expand(child: avatar)
                    : icone != null
                    ? Icon(icone, size: 17, color: _c.texte)
                    : Text(
                        initiales ?? '',
                        style: TablTokens.policeCreation.copyWith(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TablTokens.policeCreation.copyWith(fontSize: 15),
                    ),
                    if (detail case final detail?) ...[
                      const SizedBox(height: 1),
                      Text(
                        detail,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TablTokens.policeCreation.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: _c.texteDetail,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (coche != null) ...[
                const SizedBox(width: 12),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: coche ? _c.texte : Colors.transparent,
                    border: coche
                        ? null
                        : Border.all(color: _c.texteEteint, width: 1.5),
                  ),
                  child: coche
                      ? const Icon(
                          Icons.check_rounded,
                          size: 14,
                          color: TablSurPhoto.encre,
                        )
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Une pastille à choisir (« Déjeuner ») : choisie, elle passe en ivoire
/// avec une coche.
class TablPastilleCreation extends StatelessWidget {
  const TablPastilleCreation({
    super.key,
    required this.libelle,
    required this.choisie,
    required this.onPresse,
  });

  final String libelle;
  final bool choisie;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final encre = choisie ? TablSurPhoto.encre : _c.texte;
    return Semantics(
      button: true,
      selected: choisie,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          // 34 px, plus si le texte du téléphone est plus grand ; un libellé
          // trop long pour la largeur finit par « … ».
          constraints: const BoxConstraints(minHeight: 34),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
          decoration: BoxDecoration(
            color: choisie ? _c.texte : _c.bordFin,
            borderRadius: BorderRadius.circular(17),
            border: choisie ? null : Border.all(color: _c.bordFort, width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (choisie) ...[
                Icon(Icons.check_rounded, size: 14, color: encre),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  libelle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TablTokens.policeCreation.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: encre,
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

/// La barre d'« Ajouter un mot », posée juste au-dessus du clavier : le
/// champ, le compte des caractères quand il approche de la limite, et
/// « OK ».
class TablBarreMot extends StatelessWidget {
  const TablBarreMot({
    super.key,
    required this.controleur,
    required this.indication,
    required this.onChanged,
    required this.onValider,
    this.compteur,
    this.erreur,
  });

  final TextEditingController controleur;
  final String indication;
  final ValueChanged<String> onChanged;
  final VoidCallback onValider;

  /// « 280 / 300 », quand la limite approche.
  final String? compteur;
  final String? erreur;

  @override
  Widget build(BuildContext context) {
    final style = TablTokens.policeCreation.copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w400,
      height: 22 / 16,
    );
    final erreur = this.erreur;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (erreur != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
              child: Text(
                erreur,
                style: TablTokens.policeCreation.copyWith(
                  fontSize: 12.5,
                  color: _c.erreur,
                  shadows: TablSurPhoto.ombreTexte,
                ),
              ),
            ),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: BackdropFilter(
              filter: flouVerre,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 5, 5, 5),
                decoration: BoxDecoration(
                  color: TablSurPhoto.encre.withValues(alpha: teinteVerre),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: _c.bord),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: TextField(
                          // Longueur : le compteur, puis ValidationSouvenir.mot refuse l'envoi.
                          controller: controleur,
                          autofocus: true,
                          minLines: 1,
                          maxLines: 4,
                          onChanged: onChanged,
                          style: style,
                          cursorColor: _c.accent,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: TablTheme.champNu(
                            indication: indication,
                            styleIndication: style.copyWith(
                              color: _c.texteIndication,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (compteur case final compteur?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 4, 12),
                        child: Text(
                          compteur,
                          style: TablTokens.policeCreation.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w400,
                            color: _c.texteDetail,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Semantics(
                      button: true,
                      label: tr.ok,
                      excludeSemantics: true,
                      child: GestureDetector(
                        onTap: onValider,
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _c.texte,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            tr.ok,
                            style: TablTokens.policeCreation.copyWith(
                              fontSize: 15,
                              color: TablSurPhoto.encre,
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
        ],
      ),
    );
  }
}

/// La poignée et le titre d'une feuille qui se tire
/// ([TablCadreFeuilleCreation.controleurDefilement]) : le doigt posé là
/// la monte ou la descend, comme sur son contenu (seul le contenu
/// répondait, et l'on tire d'abord la poignée).
class _EnTeteTirable extends StatefulWidget {
  const _EnTeteTirable({required this.controleur, required this.child});

  final ScrollController? controleur;
  final Widget child;

  @override
  State<_EnTeteTirable> createState() => _EnTeteTirableState();
}

class _EnTeteTirableState extends State<_EnTeteTirable> {
  Drag? _glisse;

  void _finir() => _glisse = null;

  @override
  Widget build(BuildContext context) {
    final controleur = widget.controleur;
    if (controleur == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (d) {
        if (controleur.hasClients) {
          _glisse = controleur.position.drag(d, _finir);
        }
      },
      onVerticalDragUpdate: (d) => _glisse?.update(d),
      onVerticalDragEnd: (d) {
        _glisse?.end(d);
        _finir();
      },
      onVerticalDragCancel: () {
        _glisse?.cancel();
        _finir();
      },
      child: widget.child,
    );
  }
}
