import 'package:flutter/material.dart';

import '../theme/apparence.dart';
import '../theme/tokens.dart';
import 'avatar.dart';
import 'bouton_verre.dart';
import 'bouton_reaction.dart';
import 'bulles_personnes.dart';
import 'indicateur_page.dart';
import 'note_publication.dart';
import 'instants/bouton_ajouter_instant.dart';
import 'instants/signal_instants_post.dart';
import 'souvenirs/verre_camera.dart';
import 'image_reseau.dart';

/// Le commentaire montré sous une publication, prêt à afficher.
typedef ApercuCommentaire = ({String pseudo, String? photoUrl, String texte});

/// Où une publication est affichée — seul ce qui diffère d'un endroit à
/// l'autre en dépend, le corps du post (photo, lieu, légende,
/// J'aime/Commenter) reste identique partout.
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
/// les gestes et leurs nombres, le mot, les commentaires) dans une
/// bulle blanche sous la photo, qui remonte un peu dessus. Les Instants
/// viennent dessous.
///
/// Composant pur : reçoit tout déjà prêt à afficher ([dateLisible],
/// [compteJaime]...) et renvoie chaque geste par callback.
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
    this.compteJaime,
    this.compteCommentaires,
    this.presents = const [],
    this.libellePresents,
    this.onVoirPresents,
    this.libelleCommentaires,
    required this.onReagir,
    required this.onCommenter,
    required this.onOuvrirLieu,
    this.emojiEmotion,
    this.legende,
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
    this.note,
    this.couronne,
    this.titreNotes = '',
    this.lignesNote = const [],
    this.commentaire,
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

  /// Le mot de l'auteur, seul, sans pseudo ni guillemets.
  final String? legende;
  final bool jaiReagi;

  /// Combien ont aimé (« 12 »), à côté de la cloche ; `null` : personne.
  final String? compteJaime;

  /// Combien de commentaires (« 6 »), à côté de la bulle ; `null` : aucun.
  final String? compteCommentaires;

  /// Les personnes taguées : leurs têtes, discrètes, en bas à gauche de
  /// la photo (3 au plus, puis « +7 »).
  final List<BullePersonne> presents;

  /// "avec Léa, Hugo et 8 autres", pour les lecteurs d'écran ; `null` :
  /// personne de tagué.
  final String? libellePresents;

  /// Toucher les têtes : la liste de ceux qui étaient là.
  final VoidCallback? onVoirPresents;

  /// "Voir les 23 commentaires", au-dessus de [commentaire] ; `null` :
  /// aucun commentaire, ou le seul est déjà montré.
  final String? libelleCommentaires;

  /// Le commentaire montré sous les gestes ; le toucher les ouvre tous.
  /// `null` : aucun commentaire.
  final ApercuCommentaire? commentaire;

  /// « 4 », la note de l'emoji, en haut à droite de la photo ; `null` :
  /// pas d'emoji (un très ancien moment).
  final String? note;

  /// Au-dessus de la note, en arc : « Découverte », « 2ᵉ fois » ;
  /// `null` : pas de couronne (hors restaurant).
  final String? couronne;

  /// Au-dessus du détail de la note : « Notes de Léa ».
  final String titreNotes;

  /// Le détail de la note, montré en touchant la note.
  final List<LigneNoteAffichee> lignesNote;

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

/// La photo du moment, avec seulement l'auteur et le mois, la note et le
/// menu « ⋯ » posés dessus, dans des bulles de verre ; en bas à gauche, les
/// têtes de ceux qui étaient là ; en bas à droite, la pastille « Recette »
/// quand il y en a une.
class _Photo extends StatefulWidget {
  const _Photo({required this.publication});

  final TablPublication publication;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  int _page = 0;

  /// Le détail de la note est ouvert sous le sceau.
  bool _detailOuvert = false;

  Widget _image(String url) => TablImageReseau(url);

  @override
  Widget build(BuildContext context) {
    final p = widget.publication;
    final photos = [?p.photoUrl, ...p.autresPhotosUrls];
    final onOptions = p.onOptions;
    final onVoirRecette = p.onVoirRecette;
    final note = p.note;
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
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                      if (note != null) ...[
                        const SizedBox(width: 6),
                        TablSceauNote(
                          note: note,
                          couronne: p.couronne,
                          ouvert: _detailOuvert,
                          // Rien de noté élément par élément : rien à
                          // déplier.
                          onPresse: p.lignesNote.isEmpty
                              ? null
                              : () => setState(
                                  () => _detailOuvert = !_detailOuvert,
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
                // Le détail de la note glisse sous le sceau ; le toucher
                // le referme.
                if (note != null && p.lignesNote.isNotEmpty)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 12 + TablSceauNote.hauteur + 8,
                    child: IgnorePointer(
                      ignoring: !_detailOuvert,
                      child: AnimatedSlide(
                        offset: _detailOuvert
                            ? Offset.zero
                            : const Offset(0, -0.06),
                        duration: TablTokens.dureeCourte,
                        curve: Curves.easeOutCubic,
                        child: AnimatedOpacity(
                          opacity: _detailOuvert ? 1 : 0,
                          duration: TablTokens.dureeCourte,
                          child: GestureDetector(
                            onTap: () => setState(() => _detailOuvert = false),
                            child: TablDetailNote(
                              titre: p.titreNotes,
                              lignes: p.lignesNote,
                            ),
                          ),
                        ),
                      ),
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
                if (p.presents.isNotEmpty)
                  Positioned(
                    left: 12,
                    bottom: TablPublication.chevauchementBulle + 8,
                    child: _PilulePresents(
                      presents: p.presents,
                      libelle: p.libellePresents,
                      onPresse: p.onVoirPresents,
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

/// La bulle blanche sous la photo : le lieu et l'émotion, le mot, puis
/// qui a aimé et les gestes (icônes seules), et les commentaires. Ce qui
/// ressort n'y est pas : seulement dans les étoiles, sous la note.
class _Bulle extends StatelessWidget {
  const _Bulle({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final legende = p.legende;
    final emoji = p.emojiEmotion;
    final libelleCommentaires = p.libelleCommentaires;
    final commentaire = p.commentaire;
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
            // Comme la maquette : les gestes et leurs nombres, puis le mot.
            Transform.translate(
              // La cloche s'aligne sur l'épingle du lieu, pas sa zone
              // touchable.
              offset: const Offset(-10, 0),
              child: Row(
                children: [
                  TablBoutonReaction(
                    actif: p.jaiReagi,
                    onPresse: p.onReagir,
                    taille: 25,
                  ),
                  if (p.compteJaime case final compte?)
                    Transform.translate(
                      offset: const Offset(-6, 0),
                      child: Text(compte, style: c.compteur),
                    ),
                  _ActionCompteur(
                    icone: const TablIconeCommentaire(),
                    libelle: 'Commenter',
                    compte: p.compteCommentaires,
                    onPresse: p.onCommenter,
                  ),
                  const Spacer(),
                  if (onEnregistrer != null)
                    Transform.translate(
                      offset: const Offset(10, 0),
                      child: _ActionIcone(
                        icone: Icon(
                          p.enregistre
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                        ),
                        libelle: p.enregistre ? 'Enregistrée' : 'Enregistrer',
                        actif: p.enregistre,
                        onPresse: onEnregistrer,
                      ),
                    ),
                ],
              ),
            ),
            if (legende != null)
              Padding(
                padding: const EdgeInsets.only(right: 10, bottom: 8),
                child: Text(
                  legende,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: c.mot.copyWith(height: 1.3),
                ),
              ),
            // « Voir les N commentaires », puis le dernier : le toucher les
            // ouvre tous.
            if (libelleCommentaires != null)
              GestureDetector(
                onTap: p.onCommenter,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    0,
                    0,
                    10,
                    commentaire == null ? 8 : 6,
                  ),
                  child: Text(libelleCommentaires, style: c.detail),
                ),
              ),
            if (commentaire != null)
              GestureDetector(
                onTap: p.onCommenter,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 0, 10, 10),
                  child: _LigneCommentaire(commentaire: commentaire),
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
          icone: const TablIconeCommentaire(),
          libelle: 'Commenter',
          onPresse: onCommenter,
        ),
        const Spacer(),
        if (onEnregistrer != null)
          _ActionIcone(
            icone: Icon(
              enregistre
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
            ),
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
        Expanded(
          child: Text(
            libelle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: c.detail,
          ),
        ),
      ],
    );
  }
}

/// En bas à gauche de la photo : les têtes de ceux qui étaient là, en
/// petit (3 au plus, puis « +7 ») ; les toucher ouvre la liste.
class _PilulePresents extends StatelessWidget {
  const _PilulePresents({
    required this.presents,
    required this.libelle,
    required this.onPresse,
  });

  final List<BullePersonne> presents;
  final String? libelle;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final reste = presents.length - 3;
    return Semantics(
      button: onPresse != null,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: _Pilule(
          padding: EdgeInsets.fromLTRB(4, 4, reste > 0 ? 10 : 4, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TablBullesPersonnes(
                bulles: presents.take(3).toList(),
                taille: 22,
              ),
              if (reste > 0) ...[
                const SizedBox(width: 6),
                Text(
                  '+$reste',
                  style: c.petit.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.texte,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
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

  /// Une [Icon] ou [TablIconeCommentaire] : taille et couleur viennent
  /// d'ici.
  final Widget icone;
  final String libelle;
  final bool actif;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return IconButton(
      onPressed: onPresse,
      tooltip: libelle,
      icon: IconTheme.merge(
        data: IconThemeData(
          size: 23,
          color: actif ? c.accentTexte : c.texteDetail,
        ),
        child: icone,
      ),
    );
  }
}

/// Un geste suivi de son nombre (la bulle, puis « 6 ») ; les deux se
/// touchent ensemble. Sans nombre, l'icône seule.
class _ActionCompteur extends StatelessWidget {
  const _ActionCompteur({
    required this.icone,
    required this.libelle,
    required this.compte,
    required this.onPresse,
  });

  final Widget icone;
  final String libelle;
  final String? compte;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final compte = this.compte;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        label: libelle,
        value: compte,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Padding(
              // Moins à gauche : le nombre qui précède reste proche.
              padding: const EdgeInsets.fromLTRB(6, 0, 10, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme.merge(
                    data: IconThemeData(size: 23, color: c.texteDetail),
                    child: icone,
                  ),
                  if (compte != null) ...[
                    const SizedBox(width: 5),
                    Text(compte, style: c.compteur),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le commentaire montré sous une publication : la tête de son auteur,
/// son pseudo en gras puis le texte, sur deux lignes au plus.
class _LigneCommentaire extends StatelessWidget {
  const _LigneCommentaire({required this.commentaire});

  final ApercuCommentaire commentaire;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: TablAvatar(
            pseudo: commentaire.pseudo,
            photoUrl: commentaire.photoUrl,
            rayon: 11,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: commentaire.pseudo,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: ' ${commentaire.texte}'),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: c.detail.copyWith(color: c.texte),
          ),
        ),
      ],
    );
  }
}

/// La bulle de commentaire, dessinée comme dans la maquette « Fil Note en
/// tête » : une bulle ronde dont la pointe part en bas à gauche. Prend la
/// taille et la couleur de l'[IconTheme].
class TablIconeCommentaire extends StatelessWidget {
  const TablIconeCommentaire({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final taille = theme.size ?? 24;
    return CustomPaint(
      size: Size.square(taille),
      painter: _PeintreBulle(theme.color ?? TablCouleurs.of(context).texte),
    );
  }
}

class _PeintreBulle extends CustomPainter {
  _PeintreBulle(this.couleur);

  final Color couleur;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessinée sur 24 × 24, puis mise à la taille demandée.
    canvas.scale(size.width / 24);
    final bulle = Path()
      ..moveTo(12, 4)
      ..cubicTo(16.7, 4, 20.5, 7.1, 20.5, 11)
      ..cubicTo(20.5, 14.9, 16.7, 18, 12, 18)
      ..cubicTo(11.1, 18, 10.2, 17.9, 9.4, 17.7)
      ..lineTo(5, 19.5)
      ..lineTo(6.2, 16.1)
      ..cubicTo(4.5, 14.8, 3.5, 13, 3.5, 11)
      ..cubicTo(3.5, 7.1, 7.3, 4, 12, 4)
      ..close();
    canvas.drawPath(
      bulle,
      Paint()
        ..color = couleur
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PeintreBulle avant) => avant.couleur != couleur;
}
