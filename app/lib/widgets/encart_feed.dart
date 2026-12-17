import 'package:flutter/material.dart';

import '../theme/encarts_fil.dart';
import 'avatar.dart';
import 'image_reseau.dart';

import '../l10n/textes.dart';

// LES ENCARTS DU FIL — dans le style de leur maquette (« Fil 14 ») :
// des cartes pleines cerclées d'un contour sombre décalé, titres en
// Archivo resserrée et en capitales, étiquettes en Geist Mono. Cinq
// formes : le podium (jaune), la ville (noire), la liste (noire), le
// grand chiffre (crème) et l'astuce (crème). Tout arrive prêt à
// afficher ; les gestes repartent par les callbacks.

/// Une marche du podium : un restaurant et ce qui le classe.
class MarchePodium {
  const MarchePodium({required this.nom, required this.detail, this.onTap});

  final String nom;

  /// « 4 personnes ».
  final String detail;
  final VoidCallback? onTap;
}

/// « Top 3 » : trois restaurants sur un podium, fond jaune.
class TablEncartPodium extends StatelessWidget {
  const TablEncartPodium({
    super.key,
    required this.etiquette,
    required this.coin,
    required this.titre,
    required this.marches,
    this.onFermer,
  });

  final String etiquette;
  final String coin;
  final String titre;

  /// Dans l'ordre du classement (la première est la 1ʳᵉ) ; affichées
  /// 2ᵉ, 1ʳᵉ, 3ᵉ.
  final List<MarchePodium> marches;
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    const encre = TablEncartsFil.encre;
    return _Cadre(
      fond: TablEncartsFil.jaune,
      rembourrage: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Etiquettes(
            gauche: etiquette,
            droite: coin,
            couleur: encre,
            couleurDroite: encre.withValues(alpha: 0.55),
            onFermer: onFermer,
          ),
          const SizedBox(height: 8),
          Text(titre.toUpperCase(), style: TablEncartsFil.titre(34, encre)),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, rang) in [2, 1, 3].indexed)
                if (rang <= marches.length) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _Marche(rang: rang, marche: marches[rang - 1]),
                  ),
                ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Marche extends StatelessWidget {
  const _Marche({required this.rang, required this.marche});

  final int rang;
  final MarchePodium marche;

  @override
  Widget build(BuildContext context) {
    const encre = TablEncartsFil.encre;
    final premier = rang == 1;
    return Semantics(
      button: marche.onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: marche.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SansCoupure(
              marche.nom.toUpperCase(),
              textAlign: TextAlign.center,
              style: TablEncartsFil.titre(
                premier ? 26 : 20,
                encre,
                hauteur: 0.92,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              marche.detail.toUpperCase(),
              textAlign: TextAlign.center,
              style: TablEncartsFil.etiquette(
                TablEncartsFil.brique,
                taille: 9.5,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: switch (rang) {
                1 => 118,
                2 => 84,
                _ => 60,
              },
              width: double.infinity,
              padding: const EdgeInsets.only(top: 8),
              alignment: Alignment.topCenter,
              decoration: const BoxDecoration(
                color: encre,
                borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
              ),
              child: Text(
                '$rang',
                style: TablEncartsFil.titre(
                  premier ? 64 : 46,
                  TablEncartsFil.jaune,
                  graisse: 900,
                  hauteur: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Nouvelle ville » : une ville en grand, et le restaurant qui l'a
/// ouverte, fond noir.
class TablEncartVille extends StatelessWidget {
  const TablEncartVille({
    super.key,
    required this.pseudo,
    required this.photoPersonne,
    required this.etiquette,
    required this.coin,
    required this.numero,
    required this.ville,
    required this.legende,
    required this.photoLieu,
    required this.nomLieu,
    required this.detailLieu,
    required this.libelleAction,
    this.onAction,
    this.onFermer,
    this.onPresseAuteur,
  });

  final String pseudo;
  final String? photoPersonne;

  /// Sa tête ou l'étiquette qui la nomme : son profil.
  final VoidCallback? onPresseAuteur;
  final String etiquette;
  final String coin;

  /// Le grand chiffre en creux, derrière la ville.
  final String numero;
  final String ville;
  final String legende;
  final String? photoLieu;
  final String nomLieu;
  final String detailLieu;
  final String libelleAction;
  final VoidCallback? onAction;
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    const creme = TablEncartsFil.creme;
    return _Cadre(
      fond: TablEncartsFil.noir,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Etiquettes(
            pseudo: pseudo,
            photoPersonne: photoPersonne,
            onPresseAuteur: onPresseAuteur,
            gauche: etiquette,
            droite: coin,
            couleur: creme,
            couleurDroite: TablEncartsFil.or,
            onFermer: onFermer,
          ),
          const SizedBox(height: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -4,
                top: -16,
                child: ExcludeSemantics(
                  child: Text(
                    numero,
                    style: TablEncartsFil.chiffreEnCreux(140),
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      ville.toUpperCase(),
                      style: TablEncartsFil.titre(
                        84,
                        TablEncartsFil.or,
                        hauteur: 0.82,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    legende.toUpperCase(),
                    style: TablEncartsFil.etiquette(
                      TablEncartsFil.cremeDoux,
                      taille: 10,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LigneDuBas(
            filet: TablEncartsFil.filetClair,
            photo: photoLieu,
            texte: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nomLieu.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TablEncartsFil.titre(
                    22,
                    creme,
                    graisse: 800,
                    hauteur: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detailLieu,
                  style: TablEncartsFil.texte(
                    TablEncartsFil.cremeDoux,
                    taille: 12.5,
                  ),
                ),
              ],
            ),
            bouton: _Pilule(
              libelle: libelleAction,
              fond: TablEncartsFil.or,
              encre: TablEncartsFil.noir,
              onTap: onAction,
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne de la liste : un restaurant, ce qu'on en dit, et « + »
/// pour l'enregistrer.
class LigneEncartListe {
  const LigneEncartListe({
    required this.photoUrl,
    required this.nom,
    required this.detail,
    required this.emoji,
    required this.enregistre,
    this.onTap,
    this.onEnregistrer,
  });

  final String? photoUrl;
  final String nom;

  /// « 3 avis ».
  final String detail;

  /// Le ressenti qui le classe (😍, 🤩).
  final String emoji;

  /// Déjà dans mes envies : le « + » devient ✓.
  final bool enregistre;
  final VoidCallback? onTap;
  final VoidCallback? onEnregistrer;
}

/// « À tester » : quelques restaurants, fond noir, un titre en deux
/// temps (le second en or).
class TablEncartListe extends StatelessWidget {
  const TablEncartListe({
    super.key,
    required this.etiquette,
    required this.coin,
    required this.titre,
    required this.titreAccent,
    required this.texte,
    required this.lignes,
    this.onFermer,
  });

  final String etiquette;
  final String coin;
  final String titre;
  final String titreAccent;
  final String texte;
  final List<LigneEncartListe> lignes;
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    const creme = TablEncartsFil.creme;
    return _Cadre(
      fond: TablEncartsFil.noir,
      rembourrage: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Etiquettes(
            gauche: etiquette,
            droite: coin,
            couleur: creme,
            couleurDroite: TablEncartsFil.or,
            onFermer: onFermer,
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${titre.toUpperCase()}\n'),
                TextSpan(
                  text: titreAccent.toUpperCase(),
                  style: const TextStyle(color: TablEncartsFil.or),
                ),
              ],
            ),
            style: TablEncartsFil.titre(
              40,
              creme,
            ).copyWith(letterSpacing: -0.4),
          ),
          const SizedBox(height: 8),
          Text(
            texte,
            style: TablEncartsFil.texte(TablEncartsFil.cremeDoux, taille: 12.5),
          ),
          const SizedBox(height: 12),
          for (final ligne in lignes) _LigneListe(ligne: ligne),
        ],
      ),
    );
  }
}

class _LigneListe extends StatelessWidget {
  const _LigneListe({required this.ligne});

  final LigneEncartListe ligne;

  @override
  Widget build(BuildContext context) {
    const creme = TablEncartsFil.creme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: TablEncartsFil.filetClair, width: 2),
        ),
      ),
      child: Row(
        children: [
          _Vignette(url: ligne.photoUrl, taille: TablEncartsFil.vignettePetite),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              button: ligne.onTap != null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: ligne.onTap,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ligne.nom.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TablEncartsFil.titre(
                        23,
                        creme,
                        graisse: 800,
                        hauteur: 1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      ligne.detail.toUpperCase(),
                      style: TablEncartsFil.etiquette(
                        TablEncartsFil.cremeDoux,
                        taille: 9.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(ligne.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: ligne.enregistre ? tr.retirerDeMesEnvies : tr.enregistrer,
            child: GestureDetector(
              onTap: ligne.onEnregistrer,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: TablEncartsFil.hauteurBouton,
                height: TablEncartsFil.hauteurBouton,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: ligne.enregistre
                      ? TablEncartsFil.or
                      : TablEncartsFil.fondBoutonSombre,
                ),
                child: Icon(
                  ligne.enregistre ? Icons.check_rounded : Icons.add_rounded,
                  size: 18,
                  color: ligne.enregistre ? TablEncartsFil.noir : creme,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un grand chiffre rouge et ce qu'il compte (« 2ᵉ fois chez Kumo »),
/// fond crème.
class TablEncartChiffre extends StatelessWidget {
  const TablEncartChiffre({
    super.key,
    this.pseudo,
    this.photoPersonne,
    required this.etiquette,
    required this.coin,
    required this.chiffre,
    this.exposant,
    required this.mots,
    this.photo,
    required this.texte,
    this.libelleAction,
    this.onAction,
    this.onFermer,
    this.onPresseAuteur,
  });

  /// La personne dont il parle : sa tête devant l'étiquette ; la toucher
  /// ouvre son profil ([onPresseAuteur]).
  final String? pseudo;
  final String? photoPersonne;
  final VoidCallback? onPresseAuteur;
  final String etiquette;
  final String coin;
  final String chiffre;

  /// « e », en petit après le chiffre.
  final String? exposant;

  /// À droite du chiffre, sur deux lignes au plus (« fois chez\nKumo »).
  final String mots;
  final String? photo;
  final String texte;

  /// Montré seulement avec [onAction].
  final String? libelleAction;
  final VoidCallback? onAction;
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    const encre = TablEncartsFil.encre;
    const rouge = TablEncartsFil.rouge;
    final action = libelleAction;
    return _Cadre(
      fond: TablEncartsFil.creme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Etiquettes(
            pseudo: pseudo,
            photoPersonne: photoPersonne,
            onPresseAuteur: onPresseAuteur,
            gauche: etiquette,
            droite: coin,
            couleur: encre,
            couleurDroite: encre.withValues(alpha: 0.55),
            onFermer: onFermer,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chiffre,
                    style: TablEncartsFil.titre(120, rouge, hauteur: 0.8),
                  ),
                  if (exposant case final e?)
                    Text(e, style: TablEncartsFil.titre(54, rouge, hauteur: 1)),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _SansCoupure(
                    mots.toUpperCase(),
                    style: TablEncartsFil.titre(36, encre),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LigneDuBas(
            filet: encre,
            photo: photo,
            texte: Text(texte, style: TablEncartsFil.texte(encre)),
            bouton: action == null || onAction == null
                ? null
                : _Pilule(
                    libelle: action,
                    fond: encre,
                    encre: TablEncartsFil.creme,
                    onTap: onAction,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Une astuce qui explique l'app, fond crème.
class TablEncartAstuce extends StatelessWidget {
  const TablEncartAstuce({
    super.key,
    required this.etiquette,
    this.emoji,
    required this.titre,
    required this.texte,
    this.libelleAction,
    this.onAction,
    this.onFermer,
  });

  final String etiquette;
  final String? emoji;
  final String titre;
  final String texte;

  /// Montré seulement avec [onAction].
  final String? libelleAction;
  final VoidCallback? onAction;
  final VoidCallback? onFermer;

  @override
  Widget build(BuildContext context) {
    const encre = TablEncartsFil.encre;
    final action = libelleAction;
    return _Cadre(
      fond: TablEncartsFil.creme,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Etiquettes(
            gauche: etiquette,
            emoji: emoji,
            couleur: encre,
            onFermer: onFermer,
          ),
          const SizedBox(height: 10),
          Text(titre.toUpperCase(), style: TablEncartsFil.titre(34, encre)),
          const SizedBox(height: 8),
          Text(texte, style: TablEncartsFil.texte(encre)),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerLeft,
              child: _Pilule(
                libelle: action,
                fond: encre,
                encre: TablEncartsFil.creme,
                onTap: onAction,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// --- Les pièces communes ---------------------------------------------------

/// La carte pleine, et son contour sombre décalé de 3 px.
class _Cadre extends StatelessWidget {
  const _Cadre({
    required this.fond,
    required this.child,
    this.rembourrage = const EdgeInsets.fromLTRB(18, 18, 18, 16),
  });

  final Color fond;
  final EdgeInsets rembourrage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const ecart = TablEncartsFil.ecartContour;
    const contour = TablEncartsFil.contour;
    return Padding(
      padding: TablEncartsFil.marge,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: TablEncartsFil.encre, width: contour),
          borderRadius: BorderRadius.circular(
            TablEncartsFil.rayon + ecart + contour,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ecart),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(TablEncartsFil.rayon),
            child: ColoredBox(
              color: fond,
              child: Padding(padding: rembourrage, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// La ligne du haut : à gauche l'étiquette (avec la tête de la personne
/// dont il parle), à droite le coin, puis le ✕.
class _Etiquettes extends StatelessWidget {
  const _Etiquettes({
    required this.gauche,
    required this.couleur,
    this.droite,
    this.couleurDroite,
    this.emoji,
    this.pseudo,
    this.photoPersonne,
    this.onFermer,
    this.onPresseAuteur,
  });

  final String gauche;
  final String? droite;
  final Color couleur;
  final Color? couleurDroite;
  final String? emoji;
  final String? pseudo;
  final String? photoPersonne;
  final VoidCallback? onFermer;

  /// Sa tête, ou l'étiquette qui la nomme : son profil.
  final VoidCallback? onPresseAuteur;

  @override
  Widget build(BuildContext context) {
    final droite = this.droite;
    final pseudo = this.pseudo;
    return Row(
      children: [
        Expanded(
          child: TablVersProfil(
            pseudo: pseudo ?? '',
            onPresse: pseudo == null ? null : onPresseAuteur,
            child: Row(
              children: [
                if (pseudo != null) ...[
                  TablAvatar(
                    pseudo: pseudo,
                    photoUrl: photoPersonne,
                    rayon: 11,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    gauche.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TablEncartsFil.etiquette(couleur),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (droite != null)
          Text(
            droite.toUpperCase(),
            style: TablEncartsFil.etiquette(couleurDroite ?? couleur),
          ),
        if (emoji case final e?) Text(e, style: const TextStyle(fontSize: 18)),
        if (onFermer != null)
          Semantics(
            button: true,
            label: tr.nePlusAfficher,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onFermer,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 0, 6),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: (couleurDroite ?? couleur).withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Un titre qui ne se coupe jamais au milieu d'un mot (« COMPTOI / R ») :
/// sa police rétrécit jusqu'à ce que son plus long mot tienne.
class _SansCoupure extends StatelessWidget {
  const _SansCoupure(
    this.texte, {
    required this.style,
    this.textAlign = TextAlign.start,
  });

  final String texte;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final echelleTexte = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, contraintes) {
        var plusLong = 0.0;
        for (final mot in texte.split(RegExp(r'\s+'))) {
          final mesure = TextPainter(
            text: TextSpan(text: mot, style: style),
            textDirection: TextDirection.ltr,
            textScaler: echelleTexte,
            maxLines: 1,
          )..layout();
          if (mesure.width > plusLong) plusLong = mesure.width;
          mesure.dispose();
        }
        final echelle = plusLong > contraintes.maxWidth
            ? contraintes.maxWidth / plusLong * 0.98
            : 1.0;
        return Text(
          texte,
          textAlign: textAlign,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(fontSize: style.fontSize! * echelle),
        );
      },
    );
  }
}

/// Sous un filet : une vignette, un texte et un bouton.
class _LigneDuBas extends StatelessWidget {
  const _LigneDuBas({
    required this.filet,
    required this.photo,
    required this.texte,
    this.bouton,
  });

  final Color filet;
  final String? photo;
  final Widget texte;
  final Widget? bouton;

  @override
  Widget build(BuildContext context) {
    final bouton = this.bouton;
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: filet, width: 2)),
      ),
      child: Row(
        children: [
          _Vignette(url: photo, taille: TablEncartsFil.vignette),
          const SizedBox(width: 12),
          Expanded(child: texte),
          if (bouton != null) ...[const SizedBox(width: 12), bouton],
        ],
      ),
    );
  }
}

/// La photo d'un restaurant, carrée aux coins arrondis.
class _Vignette extends StatelessWidget {
  const _Vignette({required this.url, required this.taille});

  final String? url;
  final double taille;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(TablEncartsFil.rayonVignette),
      child: SizedBox.square(
        dimension: taille,
        child: url == null
            ? const ColoredBox(color: TablEncartsFil.cremeFantome)
            : TablImageReseau(url, width: taille, height: taille),
      ),
    );
  }
}

/// Un bouton en pilule (« Voir »).
class _Pilule extends StatelessWidget {
  const _Pilule({
    required this.libelle,
    required this.fond,
    required this.encre,
    this.onTap,
  });

  final String libelle;
  final Color fond;
  final Color encre;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: TablEncartsFil.hauteurBouton,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: fond,
          borderRadius: BorderRadius.circular(TablEncartsFil.hauteurBouton / 2),
        ),
        child: Text(libelle, style: TablEncartsFil.bouton(encre)),
      ),
    ),
  );
}
