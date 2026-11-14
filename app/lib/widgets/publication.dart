import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'avatar.dart';
import 'bouton_verre.dart';
import 'bouton_reaction.dart';
import 'bulles_personnes.dart';
import 'indicateur_page.dart';
import 'instants/bouton_ajouter_instant.dart';
import 'instants/signal_instants_post.dart';
import 'souvenirs/verre_camera.dart';

/// Où une publication est affichée — seul ce qui diffère d'un endroit à
/// l'autre en dépend, le corps du post (photo, lieu, légende,
/// impressions, J'aime/Commenter) reste identique partout.
enum ContextePublication {
  /// Feed : auteur visible (on y mélange plusieurs personnes), bouton
  /// "Enregistrer".
  feed,

  /// Son propre profil : pas d'auteur (c'est toujours soi), pas
  /// d'"Enregistrer" (on n'ajoute pas sa propre adresse à ses envies).
  profilPerso,

  /// Le profil de quelqu'un d'autre : pas d'auteur (la page le dit
  /// déjà), "Enregistrer" disponible.
  profilAutre,
}

/// Une publication (un moment), charte « verre » : la photo en grand,
/// arrondie, et tout posé dessus en bulles de verre, comme la finalisation ;
/// sous la photo, seulement qui a aimé et les Instants.
///
/// Composant pur : reçoit tout déjà prêt à afficher ([dateLisible],
/// [libelleReactions]...) et renvoie chaque geste par callback.
class TablPublication extends StatelessWidget {
  // Géométrie de la photo, publique pour qu'une vignette puisse s'animer
  // exactement jusqu'à sa place (avis qui s'agrandit sur place).

  /// Hauteur de la ligne au-dessus de la photo : aucune, l'auteur et la
  /// date sont posés sur la photo (charte « verre »).
  static const hauteurEnTete = 0.0;

  /// Marge à gauche et à droite de la photo.
  static const margePhoto = 12.0;

  /// Hauteur de la photo par rapport à sa largeur.
  static const proportionPhoto = 1.25;
  static const arrondiPhoto = 28.0;

  const TablPublication({
    super.key,
    required this.contexte,
    required this.auteurPseudo,
    required this.dateLisible,
    required this.photoUrl,
    this.autresPhotosUrls = const [],
    this.auteurPhotoUrl,
    required this.restaurantNom,
    required this.ville,
    this.lieuPrive = false,
    this.hotePseudo,
    this.hotePhotoUrl,
    required this.jaiReagi,
    required this.libelleReactions,
    this.bullesReactions = const [],
    required this.onReagir,
    required this.onCommenter,
    required this.onOuvrirLieu,
    this.emojiEmotion,
    this.legende,
    this.impressions = const [],
    this.enregistre = false,
    this.audienceRestreinte = false,
    this.onEnregistrer,
    this.onOptions,
    this.onTapAuteur,
    this.instantsTotal = 0,
    this.instantsNonVus = 0,
    this.onOuvrirInstants,
    this.onAjouterInstant,
  }) : assert(
         contexte == ContextePublication.profilPerso || onEnregistrer != null,
         '"Enregistrer" est affiché hors de son propre profil : '
         'onEnregistrer est requis.',
       );

  final ContextePublication contexte;
  final String auteurPseudo;

  /// Photo de profil de l'auteur (Feed seulement).
  final String? auteurPhotoUrl;
  final String dateLisible;
  final String? photoUrl;

  /// Les autres photos du moment, après la principale : on les fait
  /// défiler du doigt.
  final List<String> autresPhotosUrls;
  final String restaurantNom;
  final String ville;

  /// Pas un restaurant (« Chez Léa ») : la maison, jamais l'épingle.
  final bool lieuPrive;

  /// Chez une personne de Tabl : sa photo à la place de la maison.
  final String? hotePseudo;
  final String? hotePhotoUrl;
  final String? emojiEmotion;
  final String? legende;
  final List<String> impressions;
  final bool jaiReagi;

  /// Phrase déjà composée ("Martin et 2 autres ont aimé").
  final String libelleReactions;

  /// Les têtes de ceux qui ont aimé, à côté de la phrase (3 au plus) ;
  /// vide : rien à côté.
  final List<BullePersonne> bullesReactions;

  final bool enregistre;

  /// Petit cadenas à côté de la date : l'audience n'est pas "Tout le
  /// monde" (ne concerne que ses propres posts).
  final bool audienceRestreinte;

  final VoidCallback onReagir;
  final VoidCallback onCommenter;
  final VoidCallback onOuvrirLieu;

  /// Ignoré sur son propre profil.
  final VoidCallback? onEnregistrer;

  /// Menu "⋯" de ses propres moments (Feed, son profil) ; `null` :
  /// aucun.
  final VoidCallback? onOptions;

  /// Tap sur l'avatar ou le pseudo de l'auteur (ouvre son profil) ;
  /// `null` : pas touchable.
  final VoidCallback? onTapAuteur;

  /// 0 : pas d'Instant actif, aucun signal affiché.
  final int instantsTotal;
  final int instantsNonVus;
  final VoidCallback? onOuvrirInstants;

  /// `null` si ce n'est pas son post, ou si la fenêtre de création est
  /// fermée (megaprompt Bloc 2, règles 3-4).
  final VoidCallback? onAjouterInstant;

  bool get _afficheAuteur => contexte == ContextePublication.feed;

  bool get _afficheEnregistrer => contexte != ContextePublication.profilPerso;

  @override
  Widget build(BuildContext context) {
    final aDesInstants = instantsTotal > 0 && onOuvrirInstants != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Carte(publication: this),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              margePhoto + TablTokens.espaceS,
              10,
              margePhoto + TablTokens.espaceS,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TablLigneReactions(
                  libelle: libelleReactions,
                  bulles: bullesReactions,
                ),
                if (aDesInstants || onAjouterInstant != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (aDesInstants)
                        TablSignalInstants(
                          total: instantsTotal,
                          nonVus: instantsNonVus,
                          onPresse: onOuvrirInstants!,
                        ),
                      if (aDesInstants && onAjouterInstant != null)
                        const SizedBox(width: TablTokens.espaceM),
                      if (onAjouterInstant != null)
                        TablBoutonAjouterInstant(onPresse: onAjouterInstant!),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Le blanc cassé du texte posé sur une photo, et son ombre.
const _surPhoto = Color(0xFFF8F4EE);
const _ombre = [Shadow(blurRadius: 10, color: Color(0x7307111F))];

/// Le moment, charte « verre » : comme la finalisation, la photo en grand
/// et tout posé dessus — l'auteur et la date dans une bulle de verre en
/// haut, le lieu et le mot en bas à gauche, les gestes en bulles de verre
/// à droite.
class _Carte extends StatefulWidget {
  const _Carte({required this.publication});

  final TablPublication publication;

  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> {
  int _page = 0;

  Widget _image(String url) => Image.network(
    url,
    fit: BoxFit.cover,
    errorBuilder: (context, error, stack) => const SizedBox(),
  );

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final p = widget.publication;
    final photos = [?p.photoUrl, ...p.autresPhotosUrls];
    final legende = p.legende;
    final emoji = p.emojiEmotion;
    final onOptions = p.onOptions;
    final onEnregistrer = p._afficheEnregistrer ? p.onEnregistrer : null;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TablPublication.margePhoto,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TablPublication.arrondiPhoto),
        child: AspectRatio(
          aspectRatio: 1 / TablPublication.proportionPhoto,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: c.surface),
              if (photos.length > 1)
                PageView(
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [for (final url in photos) _image(url)],
                )
              else if (photos.isNotEmpty)
                _image(photos.first),
              // Les voiles ne font que se voir : touchables, ils
              // retiendraient le doigt et les photos ne défileraient plus.
              const Positioned.fill(child: IgnorePointer(child: _Voiles())),
              Positioned(
                left: 12,
                right: 12,
                top: 12,
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _PiluleAuteur(
                          auteurPseudo: p._afficheAuteur
                              ? p.auteurPseudo
                              : null,
                          auteurPhotoUrl: p.auteurPhotoUrl,
                          dateLisible: p.dateLisible,
                          audienceRestreinte: p.audienceRestreinte,
                          onTapAuteur: p.onTapAuteur,
                        ),
                      ),
                    ),
                    if (photos.length > 1) ...[
                      const SizedBox(width: 6),
                      IgnorePointer(
                        child: _Pilule(
                          child: Text(
                            '${_page + 1}/${photos.length}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _surPhoto,
                            ),
                          ),
                        ),
                      ),
                    ],
                    if (onOptions != null) ...[
                      const SizedBox(width: 6),
                      TablBoutonVerre(
                        icone: Icons.more_horiz_rounded,
                        libelle: 'Options',
                        onPresse: onOptions,
                      ),
                    ],
                  ],
                ),
              ),
              // Le lieu, la ville, le mot et les impressions, en bas à
              // gauche, comme l'en-tête de la finalisation.
              Positioned(
                left: 18,
                right: 76,
                bottom: photos.length > 1 ? 26 : 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: p.onOuvrirLieu,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // L'épingle veut dire « sur la carte » : hors
                          // restaurant, la maison ou la photo de l'hôte.
                          if (p.hotePseudo case final hote?)
                            SizedBox.square(
                              dimension: 20,
                              child: TablAvatar(
                                pseudo: hote,
                                photoUrl: p.hotePhotoUrl,
                                rayon: 10,
                              ),
                            )
                          else
                            Icon(
                              p.lieuPrive
                                  ? Icons.home_outlined
                                  : Icons.location_on_outlined,
                              size: 17,
                              color: c.primaire,
                              shadows: _ombre,
                            ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              p.restaurantNom,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TablTokens.policeCreation.copyWith(
                                fontSize: 19,
                                letterSpacing: -0.2,
                                color: _surPhoto,
                                shadows: _ombre,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p.ville.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 24, top: 1),
                        child: Text(
                          p.ville,
                          style: TablTokens.policeCreation.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: _surPhoto.withValues(alpha: 0.74),
                            shadows: _ombre,
                          ),
                        ),
                      ),
                    if (legende != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          legende,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: c.titreSerif.copyWith(
                            fontSize: 18,
                            height: 1.25,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            color: _surPhoto,
                            shadows: _ombre,
                          ),
                        ),
                      ),
                    if (p.impressions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final impression in p.impressions.take(2))
                              TablPuceImpression(texte: impression),
                            if (p.impressions.length > 2)
                              _Pilule(
                                child: Text(
                                  '+${p.impressions.length - 2}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: _surPhoto,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // Les gestes, en bulles de verre à droite, comme le rail de
              // la finalisation.
              Positioned(
                right: 12,
                bottom: photos.length > 1 ? 24 : 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (emoji != null) ...[
                      _BulleVerre(
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 21),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _BulleVerre(
                      child: TablBoutonReaction(
                        actif: p.jaiReagi,
                        onPresse: p.onReagir,
                        taille: 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TablBoutonVerre(
                      icone: Icons.mode_comment_outlined,
                      libelle: 'Commenter',
                      onPresse: p.onCommenter,
                    ),
                    if (onEnregistrer != null) ...[
                      const SizedBox(height: 10),
                      TablBoutonVerre(
                        icone: p.enregistre
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        libelle: p.enregistre ? 'Enregistrée' : 'Enregistrer',
                        doree: p.enregistre,
                        onPresse: onEnregistrer,
                      ),
                    ],
                  ],
                ),
              ),
              if (photos.length > 1)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 9,
                  child: IgnorePointer(
                    child: Center(
                      child: TablIndicateurPage(
                        total: photos.length,
                        index: _page,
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

/// Sombre en haut (sous l'auteur) et en bas (sous le lieu et le mot), la
/// photo libre au milieu.
class _Voiles extends StatelessWidget {
  const _Voiles();

  @override
  Widget build(BuildContext context) {
    const nuit = Color(0xFF07111F);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            nuit.withValues(alpha: 0.5),
            nuit.withValues(alpha: 0),
            nuit.withValues(alpha: 0),
            nuit.withValues(alpha: 0.55),
            nuit.withValues(alpha: 0.9),
          ],
          stops: const [0, 0.22, 0.45, 0.72, 1],
        ),
      ),
    );
  }
}

/// Une capsule de verre posée sur la photo.
class _Pilule extends StatelessWidget {
  const _Pilule({
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.sombre;
    return ClipRRect(
      borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
      child: BackdropFilter(
        filter: flouVerre,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: c.fond.withValues(alpha: teinteVerre),
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
            border: Border.all(color: c.texte.withValues(alpha: 0.14)),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Un rond de verre de 44 px, comme [TablBoutonVerre], pour ce qui n'est
/// pas une simple icône (l'émotion, la cloche animée).
class _BulleVerre extends StatelessWidget {
  const _BulleVerre({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const c = TablCouleurs.sombre;
    return ClipOval(
      child: BackdropFilter(
        filter: flouVerre,
        child: Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.fond.withValues(alpha: 0.45),
            border: Border.all(color: c.texte.withValues(alpha: 0.14)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// En haut de la photo : l'auteur (Feed seulement) et la date, dans une
/// bulle de verre ; le cadenas quand l'audience n'est pas « Tout le
/// monde ».
class _PiluleAuteur extends StatelessWidget {
  const _PiluleAuteur({
    required this.auteurPseudo,
    required this.auteurPhotoUrl,
    required this.dateLisible,
    required this.audienceRestreinte,
    required this.onTapAuteur,
  });

  /// `null` : auteur masqué (un profil), la date seule.
  final String? auteurPseudo;
  final String? auteurPhotoUrl;
  final String dateLisible;
  final bool audienceRestreinte;
  final VoidCallback? onTapAuteur;

  @override
  Widget build(BuildContext context) {
    final auteur = auteurPseudo;
    final detail = TablTokens.policeCreation.copyWith(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: _surPhoto.withValues(alpha: 0.74),
    );
    return GestureDetector(
      onTap: onTapAuteur,
      behavior: HitTestBehavior.opaque,
      child: _Pilule(
        padding: EdgeInsets.fromLTRB(auteur != null ? 4 : 12, 4, 12, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (auteur != null) ...[
              TablAvatar(pseudo: auteur, photoUrl: auteurPhotoUrl, rayon: 14),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  auteur,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TablTokens.policeCreation.copyWith(
                    fontSize: 14,
                    color: _surPhoto,
                  ),
                ),
              ),
              Text('  ·  ', style: detail),
            ],
            if (audienceRestreinte) ...[
              Icon(
                Icons.lock_outline_rounded,
                size: 12,
                color: _surPhoto.withValues(alpha: 0.74),
              ),
              const SizedBox(width: 4),
            ],
            Text(dateLisible, style: detail),
          ],
        ),
      ),
    );
  }
}

/// Une impression ("Assiette · Exceptionnelle") en petite pastille.
class TablPuceImpression extends StatelessWidget {
  const TablPuceImpression({super.key, required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    // Charte « verre » : une capsule de verre, comme les pastilles de la
    // création.
    return _Pilule(
      child: Text(
        texte,
        style: TablTokens.policeCreation.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: _surPhoto.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

/// La rangée d'actions sous un moment : J'aime, Commenter, et
/// Enregistrer à droite quand [onEnregistrer] est fourni.
class TablActionsPublication extends StatelessWidget {
  const TablActionsPublication({
    super.key,
    required this.jaiReagi,
    required this.onReagir,
    required this.onCommenter,
    this.enregistre = false,
    this.onEnregistrer,
  });

  final bool jaiReagi;
  final VoidCallback onReagir;
  final VoidCallback onCommenter;
  final bool enregistre;

  /// `null` : pas de bouton Enregistrer (son propre moment).
  final VoidCallback? onEnregistrer;

  @override
  Widget build(BuildContext context) {
    // Rien que des icônes : le geste se comprend tout seul. Le nom de
    // chaque action reste dans l'info-bulle et pour les lecteurs d'écran.
    return Row(
      children: [
        TablBoutonReaction(actif: jaiReagi, onPresse: onReagir),
        _ActionIcone(
          icone: Icons.mode_comment_outlined,
          libelle: 'Commenter',
          onPresse: onCommenter,
        ),
        const Spacer(),
        if (onEnregistrer != null)
          _ActionIcone(
            icone: enregistre
                ? Icons.bookmark_rounded
                : Icons.bookmark_border_rounded,
            libelle: enregistre ? 'Enregistrée' : 'Enregistrer',
            actif: enregistre,
            onPresse: onEnregistrer!,
          ),
      ],
    );
  }
}

/// Sous les actions d'un moment : qui l'a aimé, en une phrase, avec
/// leurs têtes devant.
class TablLigneReactions extends StatelessWidget {
  const TablLigneReactions({
    super.key,
    required this.libelle,
    this.bulles = const [],
  });

  /// "Martin, Sarah et 12 autres ont aimé".
  final String libelle;

  /// 3 au plus ; vide : la phrase seule.
  final List<BullePersonne> bulles;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      children: [
        if (bulles.isNotEmpty) ...[
          TablBullesPersonnes(bulles: bulles, taille: 22),
          const SizedBox(width: TablTokens.espaceS),
        ],
        Flexible(
          child: Text(
            libelle,
            style: c.legende.copyWith(
              color: c.texteDoux.withValues(alpha: 0.9),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionIcone extends StatelessWidget {
  const _ActionIcone({
    required this.icone,
    required this.libelle,
    required this.onPresse,
    this.actif = false,
  });

  final IconData icone;
  final String libelle;
  final bool actif;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return IconButton(
      onPressed: onPresse,
      tooltip: libelle,
      icon: Icon(icone, size: 23, color: actif ? c.primaire : c.texteDoux),
    );
  }
}
