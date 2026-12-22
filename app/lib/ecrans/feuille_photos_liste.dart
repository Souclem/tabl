import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'creation_moment.dart';

import '../l10n/textes.dart';

/// « Photos de la liste » : les photos de toutes mes publications, celles
/// de ses adresses d'abord, et une case pour en prendre une dans le
/// téléphone (2026-12-15) ; on en touche trois au plus, la première en
/// grand. « Automatique » les rend à l'app. Rend ce qui est choisi (vide :
/// automatique), ou `null` si l'on ferme la feuille.
Future<List<PhotoDeListe>?> ouvrirFeuillePhotosListe(
  BuildContext context, {
  required ListeRestaurants liste,
  required ListeService listeService,
  ChoisirPhotos choisirPhotos = photosDuTelephone,
}) => showModalBottomSheet<List<PhotoDeListe>>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: TablCouleurs.of(context).plein,
  builder: (_) => _FeuillePhotosListe(
    liste: liste,
    service: listeService,
    choisirPhotos: choisirPhotos,
  ),
);

class _FeuillePhotosListe extends StatefulWidget {
  const _FeuillePhotosListe({
    required this.liste,
    required this.service,
    required this.choisirPhotos,
  });

  final ListeRestaurants liste;
  final ListeService service;
  final ChoisirPhotos choisirPhotos;

  @override
  State<_FeuillePhotosListe> createState() => _FeuillePhotosListeState();
}

class _FeuillePhotosListeState extends State<_FeuillePhotosListe> {
  List<PhotoDeListe>? _photos;

  /// Dans l'ordre où on les a touchées : la première est la grande.
  late List<String> _choisies = List.of(widget.liste.couverture);
  bool _enCours = false;

  /// Prises dans le téléphone pendant que la feuille est ouverte : celles
  /// qui ne restent pas sur la couverture repartent du stockage.
  final _deposees = <String>[];
  bool _depot = false;
  bool _enregistree = false;

  @override
  void dispose() {
    if (!_enregistree && _deposees.isNotEmpty) {
      _retirer(_deposees);
    }
    super.dispose();
  }

  void _retirer(Iterable<String> chemins) => unawaited(
    widget.service
        .retirerCouvertures(List.of(chemins))
        .catchError(
          (Object e) => debugPrint('FeuillePhotosListe: retirer : $e'),
        ),
  );

  Future<void> _duTelephone() async {
    final octets = await widget.choisirPhotos(1);
    if (octets.isEmpty || !mounted) return;
    setState(() => _depot = true);
    try {
      final photo = await widget.service.deposerCouverture(
        widget.liste.id,
        octets.first,
      );
      if (!mounted) return;
      setState(() {
        _depot = false;
        _deposees.add(photo.chemin);
        _photos = [photo, ...?_photos];
        // Elle devient la grande.
        _choisies = [photo.chemin, ..._choisies.take(photosMaxCouverture - 1)];
      });
    } catch (e) {
      debugPrint('FeuillePhotosListe: téléphone : $e');
      if (!mounted) return;
      setState(() => _depot = false);
      afficherErreur(context);
    }
  }

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      // Celles du téléphone déjà sur la couverture n'ont pas de
      // publication : elles viennent en tête.
      final duTelephone = [
        for (final c in widget.liste.couverture)
          if (c.startsWith(prefixeCouverture)) c,
      ];
      final (publications, urls) = await (
        widget.service.mesPhotos([
          for (final r in widget.liste.restaurants) r.restaurantId,
        ]),
        widget.service.photos(duTelephone),
      ).wait;
      final photos = [
        for (final c in duTelephone)
          if (urls[c] case final url?) (chemin: c, url: url),
        ...publications,
      ];
      if (!mounted) return;
      setState(() {
        _photos = photos;
        // Une photo retirée depuis n'est plus à choisir.
        _choisies.removeWhere((c) => !photos.any((p) => p.chemin == c));
      });
    } catch (e) {
      debugPrint('FeuillePhotosListe: $e');
      if (!mounted) return;
      setState(() => _photos = const []);
      afficherErreur(context);
    }
  }

  void _toucher(String chemin) => setState(() {
    if (_choisies.contains(chemin)) {
      _choisies = [
        for (final c in _choisies)
          if (c != chemin) c,
      ];
    } else {
      // Une quatrième prend la place de la dernière.
      _choisies = [..._choisies.take(photosMaxCouverture - 1), chemin];
    }
  });

  Future<void> _enregistrer() async {
    setState(() => _enCours = true);
    try {
      await widget.service.choisirCouverture(widget.liste.id, _choisies);
      _enregistree = true;
      // Celles du téléphone qui ne sont plus sur la couverture.
      _retirer(
        {
          ...widget.liste.couverture,
          ..._deposees,
        }.where((c) => !_choisies.contains(c)),
      );
      if (!mounted) return;
      Navigator.of(context).pop([
        for (final c in _choisies) _photos!.firstWhere((p) => p.chemin == c),
      ]);
    } catch (e) {
      debugPrint('FeuillePhotosListe: $e');
      if (!mounted) return;
      setState(() => _enCours = false);
      afficherErreur(context);
    }
  }

  /// Ce que deviendra la couverture : les choisies, complétées par les
  /// plus aimées.
  List<String> get _apercu {
    final photos = _photos!;
    final ordre = {
      ..._choisies,
      for (final p in photos) p.chemin,
    }.take(photosMaxCouverture);
    return [for (final c in ordre) photos.firstWhere((p) => p.chemin == c).url];
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final photos = _photos;
    return SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: TablTokens.margeFeuille),
            child: Row(
              children: [
                Expanded(
                  child: Text(tr.photosDeLaListe, style: c.titreFeuille),
                ),
                TextButton(
                  onPressed: _choisies.isEmpty
                      ? null
                      : () => setState(() => _choisies = []),
                  child: Text(
                    tr.automatique,
                    style: c.detail.copyWith(
                      color: _choisies.isEmpty ? c.texteDetail : c.accentTexte,
                    ),
                  ),
                ),
                const SizedBox(width: TablTokens.espaceS),
              ],
            ),
          ),
          if (photos == null)
            const Expanded(child: Center(child: TablChargementLune()))
          else ...[
            if (photos.isEmpty)
              Padding(
                padding: const EdgeInsets.all(TablTokens.espaceL),
                child: Text(
                  tr.aucunePhotoPublieeEncore,
                  textAlign: TextAlign.center,
                  style: c.corps.copyWith(color: c.texteDetail),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: TablTokens.espaceS,
                ),
                child: Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      TablTokens.arrondiPhoto,
                    ),
                    child: SizedBox.square(
                      dimension: 176,
                      child: TablCouvertureListe(images: _apercu),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: TablTokens.espaceS),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 3,
                  crossAxisSpacing: 3,
                ),
                // La première case : une photo du téléphone.
                itemCount: photos.length + 1,
                itemBuilder: (_, i) => i == 0
                    ? TablAjoutPhotoTelephone(
                        libelle: tr.unePhotoDuTelephone,
                        enCours: _depot,
                        onPresse: _duTelephone,
                      )
                    : TablPhotoAChoisir(
                        key: ValueKey(photos[i - 1].chemin),
                        url: photos[i - 1].url,
                        libelle: tr.photoNumeroN(i),
                        rang: switch (_choisies.indexOf(photos[i - 1].chemin)) {
                          -1 => null,
                          final r => r + 1,
                        },
                        onPresse: () => _toucher(photos[i - 1].chemin),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(TablTokens.margeEcran),
              child: TablBouton(
                libelle: tr.enregistrer,
                onPresse: _enCours || _depot ? null : _enregistrer,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
