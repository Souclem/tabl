import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';

/// Champ de saisie de Tabl.
///
/// Composant PUR : il affiche ce qu'on lui donne et signale les frappes.
/// Il ne valide rien lui-même — le message d'erreur lui est fourni tout
/// prêt via [erreur], parce que décider qu'un e-mail est invalide est une
/// règle métier, pas une question d'apparence.
class TablChampTexte extends StatelessWidget {
  const TablChampTexte({
    super.key,
    required this.libelle,
    this.controleur,
    this.indication,
    this.erreur,
    this.masque = false,
    this.typeClavier,
    this.actionClavier,
    this.iconePrefixe,
    this.suffixe,
    this.onChanged,
    this.onSoumis,
    this.actif = true,
    this.lignes = 1,
    required this.longueurMax,
  });

  /// Libellé affiché au-dessus du champ.
  final String libelle;

  final TextEditingController? controleur;

  /// Texte gris affiché tant que le champ est vide.
  final String? indication;

  /// Message d'erreur à afficher sous le champ. `null` = pas d'erreur.
  final String? erreur;

  /// Masque la saisie (mot de passe).
  final bool masque;

  final TextInputType? typeClavier;
  final TextInputAction? actionClavier;
  final IconData? iconePrefixe;

  /// Widget affiché à droite dans le champ (ex : œil pour révéler
  /// le mot de passe).
  final Widget? suffixe;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSoumis;
  final bool actif;

  /// Nombre de lignes du champ. `1` (défaut) = champ simple ; plus pour
  /// une zone de texte multiligne (ex. une légende).
  final int lignes;

  /// Au-delà, la saisie s'arrête (sans compteur). Obligatoire : chaque
  /// champ décide. `null` seulement pour ce qui n'est jamais enregistré
  /// par l'app (une recherche ; l'e-mail et le mot de passe, que Supabase
  /// Auth borne lui-même).
  final int? longueurMax;

  @override
  Widget build(BuildContext context) {
    final enErreur = erreur != null;
    final c = TablCouleurs.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sans libellé (le titre autour dit déjà ce qu'on y tape) : pas
        // d'espace vide au-dessus du champ.
        if (libelle.isNotEmpty) ...[
          Text(
            libelle,
            style: c.detail.copyWith(
              fontWeight: FontWeight.w600,
              color: c.texteDoux,
            ),
          ),
          const SizedBox(height: TablTokens.espaceS),
        ],
        TextField(
          controller: controleur,
          obscureText: masque,
          keyboardType: typeClavier,
          textInputAction: actionClavier,
          enabled: actif,
          style: c.saisie,
          cursorColor: c.accentTexte,
          onChanged: onChanged,
          onSubmitted: onSoumis,
          maxLines: lignes,
          inputFormatters: [
            if (longueurMax case final n?) LengthLimitingTextInputFormatter(n),
          ],
          decoration: InputDecoration(
            hintText: indication,
            hintStyle: c.saisieIndication,
            filled: true,
            fillColor: c.plein,
            prefixIcon: iconePrefixe != null
                ? Icon(iconePrefixe, size: 20, color: c.texteDetail)
                : null,
            suffixIcon: suffixe,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: TablTokens.espaceM,
              vertical: 15,
            ),
            enabledBorder: enErreur
                ? _bordure(c.erreur, epaisseur: 1.5)
                : _bordure(c.trait),
            focusedBorder: _bordure(
              enErreur ? c.erreur : c.accentTexte,
              epaisseur: 1.5,
            ),
            disabledBorder: _bordure(c.bordFin),
            border: _bordure(c.trait),
            // On gère l'erreur nous-mêmes en dessous, pour maîtriser
            // l'espacement et le style.
            errorStyle: const TextStyle(height: 0, fontSize: 0),
          ),
        ),
        if (enErreur) ...[
          const SizedBox(height: TablTokens.espaceXs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline_rounded, size: 14, color: c.erreur),
              const SizedBox(width: TablTokens.espaceXs),
              Expanded(
                child: Text(erreur!, style: c.petit.copyWith(color: c.erreur)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  OutlineInputBorder _bordure(Color couleur, {double epaisseur = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(TablTokens.arrondiM),
      borderSide: BorderSide(color: couleur, width: epaisseur),
    );
  }
}
