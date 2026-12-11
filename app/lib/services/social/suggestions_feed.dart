import 'dart:math';

/// La carte « Vous les connaissez peut-être » est dans chaque Feed qui a
/// des suggestions (2026-12-07 : au plus tous les 3 jours, on ne la
/// voyait jamais). Elle s'insère après ce nombre de publications : on a
/// d'abord des nouvelles de ceux qu'on suit.
const int publicationsAvantSuggestions = 4;

/// Où la carte s'insère parmi [nombrePublications] : après la
/// [publicationsAvantSuggestions]-ième, ou après la dernière si le Feed
/// est plus court.
int positionSuggestionsDansLeFeed(int nombrePublications) =>
    min(publicationsAvantSuggestions, nombrePublications);
