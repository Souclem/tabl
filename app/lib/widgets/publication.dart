import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/apparence.dart';
import '../theme/etiquette.dart';
import '../theme/tokens.dart';
import 'avatar.dart';
import 'bouton_verre.dart';
import 'bulles_personnes.dart';
import 'chargement.dart';
import 'guide.dart';
import 'indicateur_page.dart';
import 'note_publication.dart';
import 'pointilles.dart';
import 'reactions_publication.dart';
import 'instants/bouton_ajouter_instant.dart';
import 'instants/signal_instants_post.dart';
import 'souvenirs/verre_camera.dart';
import 'icone_animee.dart';
import 'image_reseau.dart';
import 'visionneuse_zoom.dart';
import 'zoom_photo.dart';

import '../l10n/textes.dart';

/// Un commentaire montré sous une publication, prêt à afficher : son
/// cœur se touche sur place.
typedef ApercuCommentaire = ({
  String pseudo,
  String texte,
  bool jaiAime,
  VoidCallback onAimer,
  // Son pseudo touché : son profil ; `null` : il ouvre les commentaires.
  VoidCallback? onTapAuteur,
});

/// Où une publication est affichée — seul ce qui diffère d'un endroit à
/// l'autre en dépend, le corps du post (photo, lieu, légende,
/// J'aime/Commenter) reste identique partout.
enum ContextePublication {
  /// Le Feed, et les moments du profil de quelqu'un d'autre : le signet
  /// « Enregistrer ».
  feed,

  /// Les moments de son propre profil : pas d'« Enregistrer » (on
  /// n'ajoute pas sa propre adresse à ses envies).
  profilPerso,
}

/// Une publication (un moment) : la photo en grand, arrondie, avec
/// l'auteur et le mois posés dessus à gauche, le ressenti à droite, et
/// derrière elle son halo (elle-même, floutée, qui déborde) ; tout le
/// reste dans l'étiquette blanche sous la photo, qui remonte un peu
/// dessus (maquette « Nouvelle étiquette de publication », 2026-12-07) :
/// le nom et le signet, la ville, les réactions et les commentaires, puis
/// le mot de l'auteur et les derniers commentaires. Les Instants viennent
/// dessous.
///
/// Composant pur : reçoit tout déjà prêt à afficher ([dateLisible],
/// [resumeReactions]...) et renvoie chaque geste par callback.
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

  /// L'étiquette remonte de cette hauteur sur la photo…
  static const chevauchementBulle = TablEtiquette.chevauchement;

  /// … et rentre de cette largeur de chaque côté.
  static const retraitBulle = TablEtiquette.retrait;

  /// La place de la photo dans une publication large de [largeur] : pour
  /// la charger d'avance, ou dessiner sa forme en attendant.
  static Size taillePhoto(double largeur) {
    final cote = largeur - 2 * margePhoto;
    return Size(cote, cote * proportionPhoto);
  }

  const TablPublication({
    super.key,
    required this.contexte,
    required this.auteurPseudo,
    required this.dateLisible,
    required this.photoUrl,
    this.autresPhotosUrls = const [],
    this.auteurPhotoUrl,
    required this.restaurantNom,
    this.ville = '',
    this.onVoirSurLaCarte,
    this.lieuPrive = false,
    this.hotePseudo,
    this.hotePhotoUrl,
    this.maReaction,
    this.emojisReactions = const [],
    required this.choixReactions,
    required this.reactionParDefaut,
    this.compteReactions,
    this.compteCommentaires,
    this.presents = const [],
    this.libellePresents,
    this.onVoirPresents,
    required this.onReagir,
    required this.onCommenter,
    required this.onOuvrirLieu,
    this.onOuEtaitCe,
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
    this.ciblesPremiersPas = false,
    this.visite,
    this.titreNotes = '',
    this.lignesNote = const [],
    this.commentaires = const [],
  }) : assert(
         contexte == ContextePublication.profilPerso ||
             onEnregistrer != null ||
             restaurantNom == '',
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

  /// Sous le nom, avec l'épingle : « Châtelain » ; vide : rien (un lieu
  /// personnel n'a pas de ville).
  final String ville;

  /// Toucher la ville : le restaurant sur la carte de l'Explorer ;
  /// `null` : la ville n'est pas touchable.
  final VoidCallback? onVoirSurLaCarte;

  /// Pas un restaurant (« Chez Léa ») : la maison, jamais l'épingle.
  final bool lieuPrive;

  /// Chez une personne de Tabl : sa photo à la place de la maison.
  final String? hotePseudo;
  final String? hotePhotoUrl;

  /// Le ressenti de l'auteur (« 😍 »), en haut à droite de la photo ;
  /// `null` : un très ancien moment, sans ressenti.
  final String? emojiEmotion;

  /// Le mot de l'auteur, seul, sans pseudo ni guillemets.
  final String? legende;

  /// Mon émoji ; `null` : je n'ai pas réagi.
  final String? maReaction;

  /// Les émojis les plus donnés, le mien compris, le plus donné d'abord
  /// (3 au plus) : lus par VoiceOver avec le nombre.
  final List<String> emojisReactions;

  /// Les émojis qu'on peut donner (un appui long sur le cœur).
  final List<String> choixReactions;

  /// Celui que donne un toucher sur le cœur.
  final String reactionParDefaut;

  /// Combien de réactions, la mienne comprise (« 6 »), à côté du cœur ;
  /// `null` : personne n'a réagi, le cœur seul.
  final String? compteReactions;

  /// Combien de commentaires (« 6 »), à côté de la bulle ; `null` : aucun.
  final String? compteCommentaires;

  /// Les personnes taguées : leurs têtes en bas à gauche de la photo ;
  /// les toucher ouvre la liste.
  final List<BullePersonne> presents;

  /// "avec Léa, Hugo et 8 autres", pour les lecteurs d'écran ; `null` :
  /// personne de tagué.
  final String? libellePresents;

  /// Toucher les têtes : la liste de ceux qui étaient là.
  final VoidCallback? onVoirPresents;

  /// Les derniers commentaires, sous le mot de l'auteur, le plus ancien
  /// d'abord ; en toucher un les ouvre tous. Vide : aucun.
  final List<ApercuCommentaire> commentaires;

  /// Sous le ressenti : « 1ʳᵉ fois », « 2ᵉ fois » ; `null` : hors
  /// restaurant.
  final String? visite;

  /// Au-dessus du détail des notes : « Notes de Léa ».
  final String titreNotes;

  /// Le détail des notes, montré en touchant le ressenti.
  final List<LigneNoteAffichee> lignesNote;

  final bool enregistre;

  /// Petit cadenas à côté de la date : l'audience n'est pas "Tout le
  /// monde" (ne concerne que ses propres posts).
  final bool audienceRestreinte;

  /// Un émoji touché dans le choix des réactions.
  final ValueChanged<String> onReagir;
  final VoidCallback onCommenter;
  final VoidCallback onOuvrirLieu;

  /// Un moment publié sans restaurant ([restaurantNom] vide) : l'étiquette
  /// n'a pas de nom. Vu par son auteur, « Où était-ce ? » en pointillé à
  /// sa place, qui appelle ceci (Modifier). `null` : rien à sa place.
  final VoidCallback? onOuEtaitCe;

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

  /// Ses gestes (le ressenti, réagir, le signet) peuvent être montrés par
  /// les premiers pas : la publication de quelqu'un d'autre, dans le Fil.
  final bool ciblesPremiersPas;

  /// [enfant], cible des premiers pas si [ciblesPremiersPas].
  Widget _cible(
    String id,
    Widget enfant, {
    double rayon = 14,
    double marge = 2,
  }) => ciblesPremiersPas
      ? TablCible(id: id, rayon: rayon, marge: marge, child: enfant)
      : enfant;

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
                    child: _Etiquette(publication: this),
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

/// La photo du moment, avec seulement l'auteur et le mois, le ressenti et
/// le menu « ⋯ » posés dessus, dans des bulles de verre ; en bas à droite,
/// la pastille « Recette » quand il y en a une.
class _Photo extends StatefulWidget {
  const _Photo({required this.publication});

  final TablPublication publication;

  @override
  State<_Photo> createState() => _PhotoState();
}

class _PhotoState extends State<_Photo> {
  int _page = 0;

  /// Le détail des notes est ouvert sous le ressenti.
  bool _detailOuvert = false;

  /// Une photo, qu'on agrandit à deux doigts ; touchée, elle s'ouvre en
  /// grand, sur fond noir, avec les autres photos du moment (retour d'un
  /// testeur, 2026-12-20). En attendant qu'elle arrive, le papier et son
  /// reflet, aux couleurs de l'écran ([jour]).
  Widget _image(List<String> photos, int index, TablCouleurs jour) => Semantics(
    button: true,
    label: tr.voirLaPhotoEnGrand,
    child: GestureDetector(
      // Toute la photo, même pas encore arrivée.
      behavior: HitTestBehavior.opaque,
      onTap: () => TablVisionneuseZoom.ouvrir(
        context,
        nombre: photos.length,
        depart: index,
        photo: (_, i) => TablImageReseau(photos[i], fit: BoxFit.contain),
      ),
      child: TablZoomPhoto(
        arrondi: TablPublication.arrondiPhoto,
        child: TablImageReseau(
          photos[index],
          attente: TablAttentePhoto(couleurs: jour),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = widget.publication;
    final photos = [?p.photoUrl, ...p.autresPhotosUrls];
    final onOptions = p.onOptions;
    final onVoirRecette = p.onVoirRecette;
    final emoji = p.emojiEmotion;
    final jour = TablCouleurs.of(context);
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // Le halo suit la photo montrée, et passe à la suivante en fondu.
        if (photos.isNotEmpty)
          Positioned(
            left: -TablEtiquette.debordHalo,
            right: -TablEtiquette.debordHalo,
            top: 0,
            bottom: 0,
            child: FractionallySizedBox(
              heightFactor: 1 - 2 * TablEtiquette.retraitHalo,
              child: AnimatedSwitcher(
                duration: TablEtiquette.dureeHalo,
                layoutBuilder: (actuel, precedents) => Stack(
                  fit: StackFit.expand,
                  children: [...precedents, ?actuel],
                ),
                child: _Halo(
                  key: ValueKey(photos[_page.clamp(0, photos.length - 1)]),
                  url: photos[_page.clamp(0, photos.length - 1)],
                ),
              ),
            ),
          ),
        _cadre(context, p, photos, onOptions, onVoirRecette, emoji, jour),
      ],
    );
  }

  Widget _cadre(
    BuildContext context,
    TablPublication p,
    List<String> photos,
    VoidCallback? onOptions,
    VoidCallback? onVoirRecette,
    String? emoji,
    TablCouleurs jour,
  ) {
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
                    children: [
                      for (final (i, _) in photos.indexed)
                        _image(photos, i, jour),
                    ],
                  )
                else if (photos.isNotEmpty)
                  _image(photos, 0, jour),
                // Le voile ne fait que se voir : touchable, il retiendrait
                // le doigt et les photos ne défileraient plus.
                const Positioned.fill(child: IgnorePointer(child: _Voile())),
                Positioned(
                  left: 12,
                  right: 12,
                  top: 12,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: _PiluleAuteur(
                            auteurPseudo: p.auteurPseudo,
                            auteurPhotoUrl: p.auteurPhotoUrl,
                            dateLisible: p.dateLisible,
                            audienceRestreinte: p.audienceRestreinte,
                            onTapAuteur: p.onTapAuteur,
                          ),
                        ),
                      ),
                      if (emoji != null) ...[
                        const SizedBox(width: 6),
                        p._cible(
                          'pub-ressenti',
                          rayon: TablSceauRessenti.hauteur / 2,
                          marge: 4,
                          TablSceauRessenti(
                            emoji: emoji,
                            visite: p.visite,
                            ouvert: _detailOuvert,
                            // Rien de noté : rien à déplier.
                            onPresse: p.lignesNote.isEmpty
                                ? null
                                : () => setState(
                                    () => _detailOuvert = !_detailOuvert,
                                  ),
                          ),
                        ),
                      ],
                      if (onOptions != null) ...[
                        const SizedBox(width: 6),
                        TablBoutonVerre(
                          icone: Icons.more_horiz_rounded,
                          libelle: tr.options,
                          onPresse: onOptions,
                        ),
                      ],
                    ],
                  ),
                ),
                // Le détail des notes glisse sous le ressenti ; le
                // toucher le referme.
                if (emoji != null && p.lignesNote.isNotEmpty)
                  Positioned(
                    left: 12,
                    right: 12,
                    top: 12 + TablSceauRessenti.hauteur + 8,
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
                // Ceux qui étaient là, en bas à gauche : leurs têtes qui se
                // chevauchent ; les toucher ouvre la liste.
                if (p.presents.isNotEmpty)
                  Positioned(
                    left: 12,
                    bottom: TablPublication.chevauchementBulle + 8,
                    child: _Presents(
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
                      label: tr.voirLaRecette,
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
                                tr.recette,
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

/// L'étiquette sous la photo, d'un beige clair un peu transparent : le
/// nom, centré, et le signet en haut à droite ; la ville et son épingle ;
/// sous un filet, le cœur et la bulle, puis le mot de l'auteur sur la
/// même ligne ; puis les derniers commentaires, sans têtes.
class _Etiquette extends StatelessWidget {
  const _Etiquette({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final legende = p.legende;
    final onEnregistrer = p._afficheEnregistrer ? p.onEnregistrer : null;
    // Le cœur et la bulle devant le mot de l'auteur, sur sa première
    // ligne (maquette I, 2026-12-22) ; sans mot, seuls à gauche.
    final gestes = Transform.translate(
      offset: Offset(
        -TablEtiquette.debordGestes,
        legende == null ? 0 : -TablEtiquette.remonteGestes,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          p._cible(
            'pub-reagir',
            rayon: TablEtiquette.hauteurCapsule / 2,
            TablReactionsPublication(
              maReaction: p.maReaction,
              choix: p.choixReactions,
              parDefaut: p.reactionParDefaut,
              emojis: p.emojisReactions,
              compte: p.compteReactions,
              onChoisir: p.onReagir,
            ),
          ),
          _Commentaires(compte: p.compteCommentaires, onPresse: p.onCommenter),
        ],
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TablEtiquette.fond(c),
        borderRadius: BorderRadius.circular(TablEtiquette.rayon),
        boxShadow: TablEtiquette.ombre(c),
      ),
      child: Padding(
        padding: TablEtiquette.rembourrage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Padding(
                  // Le nom reste centré sur l'étiquette, à l'écart du
                  // signet.
                  padding: const EdgeInsets.symmetric(
                    horizontal: TablEtiquette.margeNom,
                  ),
                  child: Column(
                    children: [
                      if (p.restaurantNom.isNotEmpty)
                        _Nom(publication: p)
                      else if (p.onOuEtaitCe case final onPresse?)
                        _OuEtaitCe(onPresse: onPresse),
                      if (p.ville.isNotEmpty)
                        _Ville(ville: p.ville, onPresse: p.onVoirSurLaCarte)
                      else
                        const SizedBox(height: 8),
                    ],
                  ),
                ),
                if (onEnregistrer != null)
                  Positioned(
                    top: -4,
                    right: -2,
                    child: p._cible(
                      'pub-signet',
                      _Signet(
                        enregistre: p.enregistre,
                        onPresse: onEnregistrer,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Divider(
              height: TablEtiquette.filet,
              thickness: TablEtiquette.filet,
              color: c.bordFin,
            ),
            Padding(
              padding: TablEtiquette.margeTexte,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      gestes,
                      if (legende != null)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(
                              top: TablEtiquette.descenteMot,
                            ),
                            child: _Mot(
                              pseudo: p.auteurPseudo,
                              texte: legende,
                              onTapPseudo: p.onTapAuteur,
                            ),
                          ),
                        ),
                    ],
                  ),
                  for (final commentaire in p.commentaires)
                    _LigneCommentaire(
                      commentaire: commentaire,
                      onOuvrir: p.onCommenter,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Le nom du lieu, en petites capitales, et son chevron : le toucher
/// ouvre sa page. Devant, la maison hors restaurant, ou la tête de l'hôte.
class _Nom extends StatelessWidget {
  const _Nom({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final devant = switch (p.hotePseudo) {
      // Profil : chez quelqu'un, le nom entier ouvre le profil de l'hôte
      // (ouvrirRestaurant, un lieu personnel n'a pas de page).
      final hote? => SizedBox.square(
        dimension: 18,
        child: TablAvatar(pseudo: hote, photoUrl: p.hotePhotoUrl, rayon: 9),
      ),
      null when p.lieuPrive => Icon(
        Icons.home_outlined,
        size: 16,
        color: c.accentTexte,
      ),
      null => null,
    };
    return Semantics(
      button: true,
      label: p.restaurantNom,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: p.onOuvrirLieu,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (devant != null) ...[devant, const SizedBox(width: 6)],
              Flexible(
                child: Text(
                  // Des capitales : une affaire de style, comme le gras.
                  p.restaurantNom.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TablEtiquette.nom(c),
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                Icons.chevron_right_rounded,
                size: TablEtiquette.chevron + 2,
                color: c.texteEteint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Où était-ce ? » en pointillé, à la place du nom : le moment est
/// publié sans restaurant, et c'est le mien (2026-12-22).
class _OuEtaitCe extends StatelessWidget {
  const _OuEtaitCe({required this.onPresse});

  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Center(
      child: Semantics(
        container: true,
        button: true,
        label: tr.ouEtaitCe,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: CustomPaint(
            painter: TablPointilles(
              couleur: c.texteDetail,
              epaisseur: TablEtiquette.epaisseurPointilles,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: TablEtiquette.hauteurOuEtaitCe,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 14, 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: TablEtiquette.epingle + 1,
                      color: c.texte,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        tr.ouEtaitCe,
                        style: TablEtiquette.ouEtaitCe(c),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La ville, sous le nom, avec son épingle : la toucher montre le
/// restaurant sur la carte.
class _Ville extends StatelessWidget {
  const _Ville({required this.ville, required this.onPresse});

  final String ville;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: onPresse != null,
      label: ville,
      hint: onPresse == null ? null : tr.voirSurLaCarte,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: TablEtiquette.hauteurVille,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.place_outlined,
                  size: TablEtiquette.epingle,
                  color: c.accent,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    ville,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TablEtiquette.ville(c),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le signet, en haut à droite de l'étiquette : plein, de l'accent, une
/// fois l'adresse gardée.
class _Signet extends StatelessWidget {
  const _Signet({required this.enregistre, required this.onPresse});

  final bool enregistre;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final libelle = enregistre ? tr.enregistree : tr.enregistrer;
    return Tooltip(
      message: libelle,
      child: Semantics(
        button: true,
        selected: enregistre,
        label: libelle,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: SizedBox.fromSize(
            size: TablEtiquette.zoneSignet,
            // Gardé : il se remplit de l'accent, de bas en haut.
            child: Center(
              child: TablIconeAnimee(
                vide: Icons.bookmark_border_rounded,
                pleine: Icons.bookmark_rounded,
                active: enregistre,
                taille: TablEtiquette.signet,
                couleurVide: c.texte,
                couleurPleine: c.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Le mot de l'auteur, comme le premier commentaire : son pseudo en gras,
/// puis le texte, coupé après deux lignes par « … plus » ; le toucher le
/// montre en entier. Le pseudo touché : son profil.
class _Mot extends StatefulWidget {
  const _Mot({required this.pseudo, required this.texte, this.onTapPseudo});

  final String pseudo;
  final String texte;
  final VoidCallback? onTapPseudo;

  @override
  State<_Mot> createState() => _MotState();
}

class _MotState extends State<_Mot> {
  bool _deplie = false;
  final _pseudoTouche = TapGestureRecognizer();

  @override
  void dispose() {
    _pseudoTouche.dispose();
    super.dispose();
  }

  TextSpan _span(TablCouleurs c, String texte, {bool coupe = false}) {
    final style = TablEtiquette.texte(c);
    _pseudoTouche.onTap = widget.onTapPseudo;
    return TextSpan(
      style: style,
      children: [
        TextSpan(
          text: widget.pseudo,
          style: const TextStyle(fontWeight: FontWeight.w600),
          recognizer: widget.onTapPseudo == null ? null : _pseudoTouche,
        ),
        TextSpan(text: ' $texte'),
        if (coupe) ...[
          const TextSpan(text: '…\u00A0'),
          TextSpan(text: tr.plusMinuscule, style: TablEtiquette.plus(c)),
        ],
      ],
    );
  }

  /// Combien de lettres du texte tiennent dans deux lignes, « … plus »
  /// compris, coupé à la fin d'un mot ; `null` : il tient en entier.
  int? _coupure(TablCouleurs c, double largeur, TextScaler echelle) {
    bool deborde(InlineSpan span) {
      final mesure = TextPainter(
        text: span,
        maxLines: TablEtiquette.lignesMot,
        textDirection: TextDirection.ltr,
        textScaler: echelle,
      )..layout(maxWidth: largeur);
      final resultat = mesure.didExceedMaxLines;
      mesure.dispose();
      return resultat;
    }

    final lettres = widget.texte.characters.toList();
    if (!deborde(_span(c, widget.texte))) return null;
    var bas = 0;
    var haut = lettres.length;
    while (bas < haut) {
      final milieu = (bas + haut + 1) ~/ 2;
      if (deborde(_span(c, lettres.take(milieu).join(), coupe: true))) {
        haut = milieu - 1;
      } else {
        bas = milieu;
      }
    }
    // À la fin d'un mot, sans ponctuation qui pend avant « … ».
    var fin = bas;
    final espace = lettres.take(bas).toList().lastIndexOf(' ');
    if (espace > 0) fin = espace;
    while (fin > 0 && ',.;:'.contains(lettres[fin - 1])) {
      fin--;
    }
    return fin;
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final echelle = MediaQuery.textScalerOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _deplie = !_deplie),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: AnimatedSize(
          duration: TablTokens.dureeCourte,
          alignment: Alignment.topCenter,
          child: _deplie
              ? Text.rich(_span(c, widget.texte))
              : LayoutBuilder(
                  builder: (context, contraintes) {
                    final fin = _coupure(c, contraintes.maxWidth, echelle);
                    return Text.rich(
                      fin == null
                          ? _span(c, widget.texte)
                          : _span(
                              c,
                              widget.texte.characters.take(fin).toString(),
                              coupe: true,
                            ),
                      maxLines: TablEtiquette.lignesMot,
                      overflow: TextOverflow.clip,
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// Sur la photo, en bas à gauche : les têtes de ceux qui étaient là,
/// qui se chevauchent (trois au plus, puis « +2 ») ; les toucher ouvre la
/// liste.
class _Presents extends StatelessWidget {
  const _Presents({
    required this.presents,
    required this.libelle,
    required this.onPresse,
  });

  static const _visibles = 3;
  static const _taille = 30.0;

  final List<BullePersonne> presents;
  final String? libelle;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final autres = presents.length - _visibles;
    return Semantics(
      button: onPresse != null,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TablBullesPersonnes(
              bulles: [
                for (final p in presents.take(_visibles))
                  BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
              ],
              taille: _taille,
            ),
            if (autres > 0) ...[
              const SizedBox(width: 4),
              _Pilule(
                child: Text(
                  '+$autres',
                  style: c.petit.copyWith(
                    fontWeight: FontWeight.w600,
                    color: c.texte,
                  ),
                ),
              ),
            ],
          ],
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

/// Une capsule de verre posée sur la photo, du même verre que le
/// ressenti et le « ⋯ ».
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
    teinte: TablSurPhoto.verreRond,
    padding: padding,
    child: child,
  );
}

/// En haut de la photo : l'auteur (Feed seulement) et, dessous, le mois,
/// dans une bulle de verre ; le cadenas quand l'audience n'est pas
/// « Tout le monde ».
class _PiluleAuteur extends StatelessWidget {
  const _PiluleAuteur({
    required this.auteurPseudo,
    required this.auteurPhotoUrl,
    required this.dateLisible,
    required this.audienceRestreinte,
    required this.onTapAuteur,
  });

  final String auteurPseudo;
  final String? auteurPhotoUrl;
  final String dateLisible;
  final bool audienceRestreinte;
  final VoidCallback? onTapAuteur;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TablVersProfil(
      pseudo: auteurPseudo,
      onPresse: onTapAuteur,
      child: SizedBox(
        height: TablSceauRessenti.hauteur,
        child: _Pilule(
          padding: const EdgeInsets.fromLTRB(6, 0, 12, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TablAvatar(
                pseudo: auteurPseudo,
                photoUrl: auteurPhotoUrl,
                rayon: 16,
              ),
              const SizedBox(width: 8),
              // Le mois sous le pseudo : sur une ligne, à côté du ressenti
              // et du « ⋯ », le pseudo n'avait plus la place.
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      auteurPseudo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.nom.copyWith(height: 1.15),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (audienceRestreinte) ...[
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 11,
                            color: c.texteDoux,
                          ),
                          const SizedBox(width: 3),
                        ],
                        Text(
                          dateLisible,
                          maxLines: 1,
                          style: c.petit.copyWith(
                            color: c.texteDoux,
                            height: 1.15,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// La bulle des commentaires et leur nombre (« 4 ») : les toucher les
/// ouvre tous. Sans commentaire, la bulle seule.
class _Commentaires extends StatelessWidget {
  const _Commentaires({required this.compte, required this.onPresse});

  final String? compte;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final compte = this.compte;
    return Tooltip(
      message: tr.commenter,
      child: Semantics(
        button: true,
        label: tr.commenter,
        value: compte,
        excludeSemantics: true,
        child: GestureDetector(
          onTap: onPresse,
          behavior: HitTestBehavior.opaque,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: 44,
              minHeight: TablEtiquette.hauteurCapsule,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconTheme.merge(
                    data: IconThemeData(
                      size: TablEtiquette.bulle,
                      color: c.texte,
                    ),
                    child: const TablIconeCommentaire(),
                  ),
                  if (compte != null) ...[
                    const SizedBox(width: 4),
                    Text(compte, style: TablEtiquette.compte(c)),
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

/// Un des derniers commentaires : le pseudo en gras puis le texte, en
/// entier ; le toucher les ouvre tous, son pseudo ouvre son profil. Son
/// cœur, à droite, s'aime sur place.
class _LigneCommentaire extends StatefulWidget {
  const _LigneCommentaire({required this.commentaire, required this.onOuvrir});

  final ApercuCommentaire commentaire;
  final VoidCallback onOuvrir;

  @override
  State<_LigneCommentaire> createState() => _LigneCommentaireState();
}

class _LigneCommentaireState extends State<_LigneCommentaire> {
  final _pseudoTouche = TapGestureRecognizer();

  @override
  void dispose() {
    _pseudoTouche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final commentaire = widget.commentaire;
    final onOuvrir = widget.onOuvrir;
    _pseudoTouche.onTap = commentaire.onTapAuteur;
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onOuvrir,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: commentaire.pseudo,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      recognizer: commentaire.onTapAuteur == null
                          ? null
                          : _pseudoTouche,
                    ),
                    TextSpan(text: ' ${commentaire.texte}'),
                  ],
                ),
                style: TablEtiquette.texte(c),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        // Le cœur déborde un peu dans la marge, comme dans la maquette.
        Transform.translate(
          offset: const Offset(6, 0),
          child: _Coeur(
            pseudo: commentaire.pseudo,
            aime: commentaire.jaiAime,
            onPresse: commentaire.onAimer,
          ),
        ),
      ],
    );
  }
}

class _Coeur extends StatelessWidget {
  const _Coeur({
    required this.pseudo,
    required this.aime,
    required this.onPresse,
  });

  final String pseudo;
  final bool aime;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final icone = Icon(
      aime ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: TablEtiquette.coeur,
      color: aime ? c.accent : c.texteIndication,
    );
    return Semantics(
      button: true,
      selected: aime,
      label: aime
          ? tr.nePlusAimerLeCommentaire(pseudo)
          : tr.aimerLeCommentaireDePseudo(pseudo),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onPresse,
        behavior: HitTestBehavior.opaque,
        child: SizedBox.fromSize(
          size: TablEtiquette.zoneCoeur,
          child: Center(
            // Aimé : un petit bond.
            child: !aime || MediaQuery.disableAnimationsOf(context)
                ? icone
                : TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.6, end: 1),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.elasticOut,
                    builder: (context, echelle, enfant) =>
                        Transform.scale(scale: echelle, child: enfant),
                    child: icone,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Derrière la photo : elle-même, floutée et plus saturée, qui déborde à
/// gauche et à droite et s'estompe en haut et en bas. Le fond prend un
/// peu la couleur du plat, sans jamais toucher la publication voisine.
class _Halo extends StatelessWidget {
  const _Halo({super.key, required this.url});

  final String url;

  static final _saturation = _matriceSaturation(TablEtiquette.saturationHalo);

  @override
  Widget build(BuildContext context) {
    // Le masque ne compte que par son opacité.
    const masque = TablSurPhoto.encre;
    const o = TablEtiquette.opaciteHalo;
    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TablEtiquette.rayonHalo),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (zone) => LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              for (final a in const [0.0, o, o, 0.0])
                masque.withValues(alpha: a),
            ],
            stops: TablEtiquette.fonduHalo,
          ).createShader(zone),
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: TablEtiquette.flouHalo,
              sigmaY: TablEtiquette.flouHalo,
              tileMode: TileMode.decal,
            ),
            child: ColorFiltered(
              colorFilter: ColorFilter.matrix(_saturation),
              child: TablImageReseau(
                url,
                largeurMax: TablEtiquette.largeurHalo,
                attente: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La matrice qui sature les couleurs de [s] fois (celle de
/// `saturate()` en CSS).
List<double> _matriceSaturation(double s) => [
  0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, 0, 0, //
  0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s, 0, 0, //
  0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s, 0, 0, //
  0, 0, 0, 1, 0,
];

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
