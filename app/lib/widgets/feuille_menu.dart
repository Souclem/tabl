import 'package:flutter/material.dart';

import '../theme/tokens.dart';

import '../l10n/textes.dart';

/// Une option d'une [TablFeuilleMenu] : la toucher ferme la feuille et
/// rend sa [valeur].
class OptionFeuilleMenu<T> {
  const OptionFeuilleMenu({
    required this.valeur,
    required this.libelle,
    this.icone,
    this.emoji,
    this.detail,
    this.destructive = false,
    this.choisie = false,
  });

  final T valeur;
  final String libelle;

  /// Dans le rond : une [icone], ou un [emoji] (l'emoji d'une Table).
  final IconData? icone;
  final String? emoji;

  /// Une phrase sous le libellé : ce que l'option fait vraiment.
  final String? detail;

  /// Supprimer, retirer : le libellé et l'icône passent en rouge.
  final bool destructive;

  /// Le choix en cours (l'apparence choisie) : une coche à droite.
  final bool choisie;
}

/// Une feuille d'options : le menu « ⋯ » d'un moment, retirer un abonné,
/// choisir une Table. Une poignée, un [titre] et un [detail] facultatifs,
/// puis une ligne par option : un rond avec l'icône, le libellé, son
/// détail dessous. Toute la ligne se touche (56 px au moins).
///
/// S'ouvre avec [TablFeuilleMenu.ouvrir], qui rend la valeur de l'option
/// touchée, ou `null` si l'on a fermé la feuille.
class TablFeuilleMenu<T> extends StatelessWidget {
  const TablFeuilleMenu({
    super.key,
    required this.options,
    this.titre,
    this.detail,
  });

  final List<OptionFeuilleMenu<T>> options;
  final String? titre;
  final String? detail;

  static Future<T?> ouvrir<T>(
    BuildContext context, {
    required List<OptionFeuilleMenu<T>> options,
    String? titre,
    String? detail,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        TablFeuilleMenu<T>(options: options, titre: titre, detail: detail),
  );

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final titre = this.titre;
    final detail = this.detail;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
              child: TablPoigneeFeuille(),
            ),
            if (titre != null || detail != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeFeuille,
                  TablTokens.espaceS,
                  TablTokens.margeFeuille,
                  TablTokens.espaceS,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (titre != null) Text(titre, style: c.titreFeuille),
                    if (detail != null) ...[
                      const SizedBox(height: TablTokens.espaceXs),
                      Text(detail, style: c.detail),
                    ],
                  ],
                ),
              ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: TablTokens.espaceS),
                children: [
                  for (final option in options) _LigneOption<T>(option),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// La poignée d'une feuille, centrée en haut : de quoi comprendre qu'on
/// la glisse vers le bas pour la fermer. Sans marge : la feuille place
/// son espace autour. [couleur] : pour une feuille dont les couleurs ne
/// viennent pas du thème (la création, toujours de nuit).
class TablPoigneeFeuille extends StatelessWidget {
  const TablPoigneeFeuille({super.key, this.couleur});

  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 36,
        height: 5,
        decoration: BoxDecoration(
          color: couleur ?? TablCouleurs.of(context).texteEteint,
          borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
        ),
      ),
    );
  }
}

class _LigneOption<T> extends StatelessWidget {
  const _LigneOption(this.option);

  final OptionFeuilleMenu<T> option;

  @override
  Widget build(BuildContext context) => TablLigneFeuille(
    libelle: option.libelle,
    icone: option.icone,
    emoji: option.emoji,
    detail: option.detail,
    destructive: option.destructive,
    fin: option.choisie
        ? Icon(
            Icons.check_rounded,
            color: TablCouleurs.of(context).accentTexte,
            semanticLabel: tr.choisi,
          )
        : null,
    onPresse: () => Navigator.of(context).pop(option.valeur),
  );
}

/// Une ligne d'une feuille : un rond avec l'[icone] (ou l'[emoji]), le
/// [libelle], son [detail] dessous, et à droite ce qu'on veut ([fin] : un
/// chevron, un interrupteur). Toute la ligne se touche (56 px au moins).
/// Les options d'une [TablFeuilleMenu], les réglages.
class TablLigneFeuille extends StatelessWidget {
  const TablLigneFeuille({
    super.key,
    required this.libelle,
    this.icone,
    this.emoji,
    this.image,
    this.detail,
    this.destructive = false,
    this.fin,
    this.onPresse,
  });

  final String libelle;
  final IconData? icone;
  final String? emoji;

  /// Une petite image à la place de l'icône : la photo d'un restaurant.
  final Widget? image;
  final String? detail;

  /// Supprimer, retirer : le libellé et l'icône passent en rouge.
  final bool destructive;
  final Widget? fin;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final encre = destructive ? c.erreur : c.texte;
    final detail = this.detail;
    final emoji = this.emoji;
    final fin = this.fin;
    return MergeSemantics(
      child: InkWell(
        onTap: onPresse,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.margeFeuille,
            vertical: TablTokens.espaceS,
          ),
          child: Row(
            children: [
              if (image case final image?)
                ClipRRect(
                  borderRadius: BorderRadius.circular(TablTokens.espaceS),
                  child: SizedBox.square(dimension: 36, child: image),
                )
              else
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: destructive
                        ? c.erreur.withValues(alpha: 0.1)
                        : c.bordFin,
                    shape: BoxShape.circle,
                  ),
                  child: emoji != null
                      ? Text(emoji, style: c.corps.copyWith(height: 1))
                      : Icon(icone, size: 18, color: encre),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(libelle, style: c.nom.copyWith(color: encre)),
                    if (detail != null) ...[
                      const SizedBox(height: 2),
                      Text(detail, style: c.detail),
                    ],
                  ],
                ),
              ),
              if (fin != null) ...[
                const SizedBox(width: TablTokens.espaceS),
                fin,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Des réglages qui vont ensemble, sur une carte (comme les Réglages de
/// l'iPhone) : les lignes, un filet fin entre deux, qui part sous le texte.
class TablGroupeReglages extends StatelessWidget {
  const TablGroupeReglages({super.key, required this.lignes});

  final List<Widget> lignes;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TablTokens.margeEcran,
        vertical: TablTokens.espaceS,
      ),
      child: Material(
        color: c.plein,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, ligne) in lignes.indexed) ...[
              if (i > 0)
                Padding(
                  // Sous le texte, pas sous le rond de l'icône.
                  padding: const EdgeInsets.only(
                    left: TablTokens.margeFeuille + 36 + 12,
                  ),
                  child: Divider(height: 0.5, thickness: 0.5, color: c.bordFin),
                ),
              ligne,
            ],
          ],
        ),
      ),
    );
  }
}

/// Une langue à choisir : son nom dans sa langue, et « Bon appétit » dans
/// la sienne ; la coche de celle en cours arrive en grandissant.
class TablLigneLangue extends StatelessWidget {
  const TablLigneLangue({
    super.key,
    required this.nom,
    required this.phrase,
    required this.choisie,
    required this.onPresse,
    this.icone,
  });

  /// « Deutsch ».
  final String nom;

  /// « Guten Appetit » ; vide : rien.
  final String phrase;
  final bool choisie;
  final VoidCallback onPresse;

  /// « Comme votre téléphone » : un téléphone devant.
  final IconData? icone;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final icone = this.icone;
    return Semantics(
      button: true,
      selected: choisie,
      child: InkWell(
        onTap: onPresse,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeFeuille + 36 + 12,
            TablTokens.espaceS,
            TablTokens.margeFeuille,
            TablTokens.espaceS,
          ),
          child: Row(
            children: [
              if (icone != null) ...[
                Icon(icone, size: 16, color: c.texteDetail),
                const SizedBox(width: TablTokens.espaceS),
              ],
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: TablTokens.espaceS,
                  children: [
                    Text(
                      nom,
                      style: c.corps.copyWith(
                        color: c.texte,
                        fontWeight: choisie ? FontWeight.w600 : null,
                      ),
                    ),
                    if (phrase.isNotEmpty)
                      Text(
                        phrase,
                        style: c.detail.copyWith(fontStyle: FontStyle.italic),
                      ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: TablTokens.dureeCourte,
                transitionBuilder: (enfant, animation) => ScaleTransition(
                  scale: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutBack,
                  ),
                  child: enfant,
                ),
                child: choisie
                    ? Icon(
                        Icons.check_rounded,
                        key: const ValueKey('choisie'),
                        size: 20,
                        color: c.accentTexte,
                      )
                    : const SizedBox(key: ValueKey('non'), width: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
