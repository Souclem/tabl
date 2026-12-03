import 'package:flutter/material.dart';

import '../theme/apparence.dart';
import '../theme/tokens.dart';
import 'avatar.dart';
import 'bouton_verre.dart';
import 'bulles_personnes.dart';
import 'guide.dart';
import 'indicateur_page.dart';
import 'note_publication.dart';
import 'reactions_publication.dart';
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
  /// Le Feed, et les moments du profil de quelqu'un d'autre : le signet
  /// « Enregistrer ».
  feed,

  /// Les moments de son propre profil : pas d'« Enregistrer » (on
  /// n'ajoute pas sa propre adresse à ses envies).
  profilPerso,
}

/// Une publication (un moment) : la photo en grand, arrondie, avec
/// l'auteur et le mois posés dessus à gauche, le ressenti à droite ; tout
/// le reste (le lieu, le mot, les réactions, les commentaires et le
/// signet, puis le dernier commentaire) dans une bulle blanche sous la
/// photo, qui remonte un peu dessus. Les Instants viennent dessous.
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

  /// La bulle blanche remonte de cette hauteur sur la photo…
  static const chevauchementBulle = 22.0;

  /// … et rentre de cette largeur de chaque côté (aucune : elle a la
  /// largeur de la photo).
  static const retraitBulle = 0.0;

  const TablPublication({
    super.key,
    required this.contexte,
    required this.auteurPseudo,
    required this.dateLisible,
    required this.photoUrl,
    this.autresPhotosUrls = const [],
    this.auteurPhotoUrl,
    required this.restaurantNom,
    required this.sousTitre,
    this.lieuPrive = false,
    this.hotePseudo,
    this.hotePhotoUrl,
    this.maReaction,
    this.emojisReactions = const [],
    required this.choixReactions,
    this.resumeReactions,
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
    this.ciblesPremiersPas = false,
    this.visite,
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

  /// Sous le nom : « Châtelain · Japonais » ; vide : rien.
  final String sousTitre;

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

  /// Les émojis les plus donnés, le plus donné d'abord (3 au plus), dans
  /// la ligne des réactions.
  final List<String> emojisReactions;

  /// Les émojis qu'on peut donner.
  final List<String> choixReactions;

  /// La ligne des réactions, après leurs émojis : « Vous et 2 autres »,
  /// « Vous », « 12 » ; `null` : personne n'a réagi, pas de ligne.
  final String? resumeReactions;

  /// Combien de commentaires (« 6 »), à côté de la bulle ; `null` : aucun.
  final String? compteCommentaires;

  /// Les personnes taguées : leur nombre, en haut à droite de la bulle ;
  /// leurs têtes dans la liste qu'il ouvre.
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

  Widget _image(String url) => TablImageReseau(url);

  @override
  Widget build(BuildContext context) {
    final p = widget.publication;
    final photos = [?p.photoUrl, ...p.autresPhotosUrls];
    final onOptions = p.onOptions;
    final onVoirRecette = p.onVoirRecette;
    final emoji = p.emojiEmotion;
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
                          libelle: 'Options',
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

/// La bulle blanche sous la photo, centrée : le lieu et ce qu'on en
/// sait, le nombre de ceux qui étaient là à droite, le mot ; sous un
/// trait, les réactions, les commentaires et le signet ; puis le dernier
/// commentaire.
class _Bulle extends StatelessWidget {
  const _Bulle({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final legende = p.legende;
    final libelleCommentaires = p.libelleCommentaires;
    final commentaire = p.commentaire;
    final onEnregistrer = p._afficheEnregistrer ? p.onEnregistrer : null;
    final avecPresents = p.presents.isNotEmpty;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.plein,
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        border: Border.all(color: c.bordFin),
        boxShadow: c.ombreCarte,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                Padding(
                  // Le lieu reste centré sur la bulle, à l'écart du nombre
                  // de ceux qui étaient là.
                  padding: EdgeInsets.symmetric(
                    horizontal: avecPresents ? 54 : 0,
                  ),
                  child: GestureDetector(
                    onTap: p.onOuvrirLieu,
                    behavior: HitTestBehavior.opaque,
                    child: _Lieu(publication: p),
                  ),
                ),
                if (avecPresents)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _NombrePresents(
                      nombre: p.presents.length,
                      libelle: p.libellePresents,
                      onPresse: p.onVoirPresents,
                    ),
                  ),
              ],
            ),
            if (legende != null) ...[
              const SizedBox(height: 10),
              _Mot(texte: legende),
            ],
            // Comme Facebook : ce que tout le monde a donné, au-dessus des
            // boutons ; le bouton, lui, ne montre que ma réaction.
            if (p.resumeReactions case final resume?) ...[
              const SizedBox(height: 10),
              Center(
                child: TablResumeReactions(
                  emojis: p.emojisReactions,
                  texte: resume,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(height: 1, thickness: 1, color: c.bordFin),
            const SizedBox(height: 4),
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: Center(
                      child: p._cible(
                        'pub-reagir',
                        TablReactionsPublication(
                          maReaction: p.maReaction,
                          choix: p.choixReactions,
                          onChoisir: p.onReagir,
                        ),
                      ),
                    ),
                  ),
                  const _Separateur(),
                  Expanded(
                    child: Center(
                      child: _ActionCompteur(
                        icone: const TablIconeCommentaire(),
                        libelle: 'Commenter',
                        compte: p.compteCommentaires,
                        onPresse: p.onCommenter,
                      ),
                    ),
                  ),
                  if (onEnregistrer != null) ...[
                    const _Separateur(),
                    Expanded(
                      child: Center(
                        child: p._cible(
                          'pub-signet',
                          _ActionIcone(
                            icone: Icon(
                              p.enregistre
                                  ? Icons.bookmark_rounded
                                  : Icons.bookmark_border_rounded,
                            ),
                            libelle: p.enregistre
                                ? 'Enregistrée'
                                : 'Enregistrer',
                            actif: p.enregistre,
                            onPresse: onEnregistrer,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Le dernier commentaire, puis « Voir les N commentaires » : le
            // toucher les ouvre tous.
            if (commentaire != null)
              GestureDetector(
                onTap: p.onCommenter,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: _LigneCommentaire(commentaire: commentaire),
                ),
              ),
            if (libelleCommentaires != null)
              GestureDetector(
                onTap: p.onCommenter,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  // Sous le texte du commentaire, pas sous sa tête.
                  padding: EdgeInsets.fromLTRB(
                    commentaire == null ? 4 : 4 + _LigneCommentaire.retrait,
                    8,
                    4,
                    2,
                  ),
                  child: Text(libelleCommentaires, style: c.detail),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Le lieu en tête de la bulle, centré : son nom en grand (la maison
/// devant hors restaurant, ou la tête de l'hôte), et dessous la ville et
/// la cuisine.
class _Lieu extends StatelessWidget {
  const _Lieu({required this.publication});

  final TablPublication publication;

  @override
  Widget build(BuildContext context) {
    final p = publication;
    final c = TablCouleurs.of(context);
    final devant = switch (p.hotePseudo) {
      final hote? => SizedBox.square(
        dimension: 22,
        child: TablAvatar(pseudo: hote, photoUrl: p.hotePhotoUrl, rayon: 11),
      ),
      null when p.lieuPrive => Icon(
        Icons.home_outlined,
        size: 20,
        color: c.accentTexte,
      ),
      null => null,
    };
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (devant != null) ...[devant, const SizedBox(width: 7)],
            Flexible(
              child: Text(
                p.restaurantNom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: c.titreLieu,
              ),
            ),
          ],
        ),
        if (p.sousTitre.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            p.sousTitre,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: c.detail,
          ),
        ],
      ],
    );
  }
}

/// Le mot de l'auteur, centré, sur une ligne ; le toucher le montre en
/// entier.
class _Mot extends StatefulWidget {
  const _Mot({required this.texte});

  final String texte;

  @override
  State<_Mot> createState() => _MotState();
}

class _MotState extends State<_Mot> {
  bool _deplie = false;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _deplie = !_deplie),
      child: AnimatedSize(
        duration: TablTokens.dureeCourte,
        alignment: Alignment.topCenter,
        child: Text(
          widget.texte,
          maxLines: _deplie ? null : 1,
          overflow: _deplie ? TextOverflow.visible : TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: c.corps.copyWith(height: 1.35),
        ),
      ),
    );
  }
}

/// En haut à droite de la bulle : combien étaient là ; le toucher ouvre
/// la liste, avec leurs têtes.
class _NombrePresents extends StatelessWidget {
  const _NombrePresents({
    required this.nombre,
    required this.libelle,
    required this.onPresse,
  });

  final int nombre;
  final String? libelle;
  final VoidCallback? onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Semantics(
      button: onPresse != null,
      label: libelle,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPresse,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: c.fond,
            borderRadius: BorderRadius.circular(TablTokens.arrondiBouton),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.people_alt_rounded, size: 15, color: c.texteDetail),
              const SizedBox(width: 5),
              Text('$nombre', style: c.compteur),
            ],
          ),
        ),
      ),
    );
  }
}

/// Le trait fin entre deux gestes de la bulle.
class _Separateur extends StatelessWidget {
  const _Separateur();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 1,
    height: 22,
    child: ColoredBox(color: TablCouleurs.of(context).bordFin),
  );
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
    return GestureDetector(
      onTap: onTapAuteur,
      behavior: HitTestBehavior.opaque,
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

/// La rangée d'actions sous un moment agrandi : les réactions,
/// Commenter, et Enregistrer à droite quand [onEnregistrer] est fourni.
class TablActionsPublication extends StatelessWidget {
  const TablActionsPublication({
    super.key,
    required this.choixReactions,
    required this.onReagir,
    required this.onCommenter,
    this.maReaction,
    this.enregistre = false,
    this.onEnregistrer,
  });

  final List<String> choixReactions;
  final String? maReaction;
  final ValueChanged<String> onReagir;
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
        TablReactionsPublication(
          maReaction: maReaction,
          choix: choixReactions,
          onChoisir: onReagir,
        ),
        const SizedBox(width: TablTokens.espaceS),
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
        data: IconThemeData(size: 23, color: actif ? c.accentTexte : c.texte),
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
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme.merge(
                    data: IconThemeData(size: 21, color: c.texte),
                    child: icone,
                  ),
                  if (compte != null) ...[
                    const SizedBox(width: 6),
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

  static const _rayon = 12.0;
  static const _ecart = 10.0;

  /// Où commence le texte : ce qui est dessous s'y aligne.
  static const retrait = 2 * _rayon + _ecart;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TablAvatar(
          pseudo: commentaire.pseudo,
          photoUrl: commentaire.photoUrl,
          rayon: _rayon,
        ),
        const SizedBox(width: _ecart),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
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
              style: c.corps.copyWith(height: 1.35),
            ),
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
