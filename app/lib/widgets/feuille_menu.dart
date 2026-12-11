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
    this.detail,
    this.destructive = false,
    this.fin,
    this.onPresse,
  });

  final String libelle;
  final IconData? icone;
  final String? emoji;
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
