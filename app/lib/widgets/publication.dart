import 'package:flutter/material.dart';

import '../theme/apparence.dart';
import '../theme/tokens.dart';
import 'avatar.dart';
import 'bouton_verre.dart';
import 'bouton_reaction.dart';
import 'bulles_personnes.dart';
import 'indicateur_page.dart';
import 'instants/bouton_ajouter_instant.dart';
import 'instants/signal_instants_post.dart';
import 'souvenirs/verre_camera.dart';
import 'image_reseau.dart';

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

/// Une publication (un moment) : la photo en grand, arrondie, avec
/// seulement l'auteur et la date posés dessus ; tout le reste (le lieu,
/// le mot, les impressions, qui était là, qui a aimé, les gestes) dans une
/// bulle blanche sous la photo, qui remonte un peu dessus. Les Instants
/// viennent dessous.
///
/// Composant pur : reçoit tout déjà prêt à afficher ([dateLisible],
/// [libelleReactions]...) et renvoie chaque geste par callback.
class TablPublication extends StatelessWidget {
  // Géométrie de la photo, publique pour qu'une vignette puisse s'animer
  // exactement jusqu'à sa place (avis qui s'agrandit sur place).

  /// Hauteur de la ligne au-dessus de la photo : aucune, l'auteur et la
  /// date sont posés sur la photo.
  static const hauteurEnTete = 0.0;

  /// Marge à gauche et à droite de la photo : celle de l'écran.
  static const margePhoto = TablTokens.espaceM;

  /// Hauteur de la photo par rapport à sa largeur.
  static const proportionPhoto = 1.25;
  static const arrondiPhoto = TablTokens.arrondiPhoto;

  /// La bulle blanche remonte de cette hauteur sur la photo…
  static const chevauchementBulle = 30.0;

  /// … et rentre de cette largeur de chaque côté.
  static const retraitBulle = 10.0;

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
    this.presents = const [],
    this.libellePresents,
    this.libelleCommentaires,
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
    this.onVoirRecette,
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

  /// Les personnes taguées ; seules les 3 premières têtes sont montrées,
  /// la phrase [libellePresents] dit le reste.
  final List<BullePersonne> presents;

  /// "avec Léa, Hugo et 8 autres" ; `null` : personne de tagué.
  final String? libellePresents;

  /// "Voir les 23 commentaires" ; `null` : aucun commentaire.
  final String? libelleCommentaires;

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

  /// La pastille « Recette », en bas à droite de la photo ; `null` : le
  /// moment n'a pas de recette.
  final VoidCallback? onVoirRecette;

  bool get _afficheAuteur => contexte == ContextePublication.feed;

  bool get _afficheEnregistrer => contexte != ContextePublication.profilPerso;

  @override
  Widget build(BuildContext context) {
    final aDesInstants = instantsTotal > 0 && onOuvrirInstants != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: TablTokens.espaceL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, contraintes) {
              final hauteurPhoto =
                  (contraintes.maxWidth - 2 * margePhoto) * proportionPhoto;
              return Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: margePhoto,
                    right: margePhoto,
                    height: hauteurPhoto,
                    child: _Photo(publication: this),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      margePhoto + retraitBulle,
                      hauteurPhoto - chevauchementBulle,
                      margePhoto + retraitBulle,
                      0,
                    ),
                    child: _Bulle(publication: this),
                  ),
                ],
              );
            },
          ),
          if (aDesInstants || onAjouterInstant != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                margePhoto + retraitBulle + TablTokens.espaceXs,
                TablTokens.espaceS + 2,
                margePhoto,
                0,
              ),
              child: Row(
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
            ),
        ],
      ),
    );
  }
}

/// La photo du moment, avec seulement l'auteur, la date, le compteur des
/// photos et le menu « ⋯ » posés dessus, dans des bulles de verre ; en bas
/// à droite, la pastille « Recette » quand il y en a une.
class _Photo extends StatefulWidget {
  const _Photo({required this.publication});

  final TablPublication publication;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  int _page = 0;

  Widget _image(String url) => TablImageReseau(url);

  @override
  Widget build(BuildContext context) {
    final p = widget.publication;
    final photos = [?p.photoUrl, ...p.autresPhotosUrls];
    final onOptions = p.onOptions;
    final onVoirRecette = p.onVoirRecette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(TablPublication.arrondiPhoto),
      // Sur la photo, toujours la nuit : le verre sombre et le texte
      // ivoire restent lisibles sur n'importe quelle image.
      child: TablNuit(
        child: Builder(
          builder: (context) {
            final c = TablCouleurs.of(context);
            return Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: c.plein),
                if (photos.length > 1)
                  PageView(
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [for (final url in photos) _image(url)],
                  )
                else if (photos.isNotEmpty)
                  _image(photos.first),
                // Le voile ne fait que se voir : touchable, il retiendrait
                // le doigt et les photos ne défileraient plus.
                const Positioned.fill(child: IgnorePointer(child: _Voile())),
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
                              style: c.petit.copyWith(
                                fontWeight: FontWeight.w600,
                                color: c.texte,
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
                // Les points des photos, juste au-dessus de la bulle.
                if (photos.length > 1)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: TablPublication.chevauchementBulle + 10,
                    child: IgnorePointer(
                      child: Center(
                        child: TablIndicateurPage(
                          total: photos.length,
                          index: _page,
                        ),
                      ),
                    ),
                  ),
                if (onVoirRecette != null)
                  Positioned(
                    right: 12,
                    bottom: TablPublication.chevauchementBulle + 8,
                    child: Semantics(
                      button: true,
                      label: 'Voir la recette',
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onVoirRecette,
                        child: _Pilule(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.menu_book_outlined,
                                size: 14,
                                color: c.texte,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Recette',
                                style: c.petit.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: c.texte,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// La bulle blanche sous la photo : le lieu et l'émotion, le mot, les
/// impressions, qui était là, puis qui a aimé et les gestes (icônes
/// seules), et le lien vers les commentaires.
class _Bulle extends StatelessWidget {
  const _Bulle({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final legende = p.legende;
    final emoji = p.emojiEmotion;
    final libellePresents = p.libellePresents;
    final libelleCommentaires = p.libelleCommentaires;
    final onEnregistrer = p._afficheEnregistrer ? p.onEnregistrer : null;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.plein,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        border: Border.all(color: c.bordFin),
        boxShadow: c.ombreCarte,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: p.onOuvrirLieu,
                      behavior: HitTestBehavior.opaque,
                      child: _Lieu(publication: p),
                    ),
                  ),
                  if (emoji != null) ...[
                    const SizedBox(width: TablTokens.espaceS),
                    Text(emoji, style: const TextStyle(fontSize: 22)),
                  ],
                ],
              ),
            ),
            if (legende != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 10),
                child: Text(
                  legende,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: c.mot.copyWith(height: 1.3),
                ),
              ),
            // Les impressions sur une seule ligne, qu'on fait glisser du
            // doigt : la bulle garde sa hauteur, même avec toutes les notes.
            if (p.impressions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 10),
                  child: Row(
                    children: [
                      for (final (i, impression) in p.impressions.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        _PastilleClaire(texte: impression),
                      ],
                    ],
                  ),
                ),
              ),
            if (libellePresents != null)
              Padding(
                padding: const EdgeInsets.only(top: 12, right: 10),
                child: Row(
                  children: [
                    if (p.presents.isNotEmpty) ...[
                      TablBullesPersonnes(
                        bulles: p.presents.take(3).toList(),
                        taille: 24,
                      ),
                      const SizedBox(width: TablTokens.espaceS),
                    ],
                    Flexible(
                      child: Text(
                        libellePresents,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: c.detail.copyWith(color: c.texteDoux),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 10, right: 10),
              child: SizedBox(
                height: 1,
                width: double.infinity,
                child: ColoredBox(color: c.bordFin),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: TablLigneReactions(
                    libelle: p.libelleReactions,
                    bulles: p.bullesReactions,
                  ),
                ),
                TablBoutonReaction(
                  actif: p.jaiReagi,
                  onPresse: p.onReagir,
                  taille: 25,
                ),
                _ActionIcone(
                  icone: Icons.mode_comment_outlined,
                  libelle: 'Commenter',
                  onPresse: p.onCommenter,
                ),
                if (onEnregistrer != null)
                  _ActionIcone(
                    icone: p.enregistre
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    libelle: p.enregistre ? 'Enregistrée' : 'Enregistrer',
                    actif: p.enregistre,
                    onPresse: onEnregistrer,
                  ),
              ],
            ),
            if (libelleCommentaires != null)
              GestureDetector(
                onTap: p.onCommenter,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 0, 10, 8),
                  child: Text(libelleCommentaires, style: c.detail),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Le lieu dans la bulle : l'épingle (la maison hors restaurant, ou la tête
/// de l'hôte), le nom, et la ville dessous.
class _Lieu extends StatelessWidget {
  const _Lieu({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: switch (p.hotePseudo) {
            final hote? => SizedBox.square(
              dimension: 20,
              child: TablAvatar(
                pseudo: hote,
                photoUrl: p.hotePhotoUrl,
                rayon: 10,
              ),
            ),
            null => Icon(
              p.lieuPrive ? Icons.home_outlined : Icons.location_on_outlined,
              size: 19,
              color: c.accentTexte,
            ),
          },
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.restaurantNom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: c.nom,
              ),
              if (p.ville.isNotEmpty)
                Text(
                  p.ville,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: c.detail,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Une impression ("La cuisine · Exceptionnelle") dans la bulle blanche.
class _PastilleClaire extends StatelessWidget {
  const _PastilleClaire({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.fond,
        borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
        border: Border.all(color: c.bordFin),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          texte,
          style: c.petit.copyWith(
            fontWeight: FontWeight.w500,
            color: c.texteDoux,
          ),
        ),
      ),
    );
  }
}

/// Sombre en haut, sous l'auteur ; la photo libre ailleurs.
class _Voile extends StatelessWidget {
  const _Voile();

  @override
  Widget build(BuildContext context) {
    const nuit = TablSurPhoto.encre;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            nuit.withValues(alpha: 0.45),
            nuit.withValues(alpha: 0),
            nuit.withValues(alpha: 0),
            nuit.withValues(alpha: 0.25),
          ],
          stops: const [0, 0.22, 0.8, 1],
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
  Widget build(BuildContext context) => VerreCamera(
    arrondi: TablTokens.arrondiBouton,
    padding: padding,
    child: child,
  );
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
    final c = TablCouleurs.of(context);
    final auteur = auteurPseudo;
    final detail = c.petit.copyWith(
      fontWeight: FontWeight.w500,
      color: c.texteDoux,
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
                  style: c.pastille.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              Text('  ·  ', style: detail),
            ],
            if (audienceRestreinte) ...[
              Icon(Icons.lock_outline_rounded, size: 12, color: c.texteDoux),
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
    // Posée sur la photo : une capsule de verre sombre, comme les
    // pastilles de la création.
    final c = TablCouleurs.nuit;
    return _Pilule(
      child: Text(
        texte,
        style: c.petit.copyWith(
          fontWeight: FontWeight.w500,
          color: c.texteDoux,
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
        Flexible(child: Text(libelle, style: c.detail)),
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
      icon: Icon(icone, size: 23, color: actif ? c.accentTexte : c.texteDetail),
    );
  }
}
