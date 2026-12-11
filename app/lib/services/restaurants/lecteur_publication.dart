import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'publication_partagee.dart';
import 'reperage_publication.dart'
    show adresseDansTexte, aUnNumeroDeRue, lieuTagueRestaurant, villeDeLAdresse;

/// Lit, sans compte, ce que la plateforme laisse voir d'une publication :
/// sa légende, pour y chercher le restaurant ([pistesRestaurant]).
///
/// - Les liens courts (`vm.tiktok.com`, `maps.app.goo.gl`…) sont suivis
///   jusqu'au vrai lien : c'est lui qu'on garde.
/// - TikTok : sa page porte la légende et, quand la vidéo en a un, le
///   lieu tagué — le restaurant lui-même, mis en tête (« 📍 … »). Et
///   souvent ce que dit la vidéo, que TikTok transcrit lui-même
///   (« … je vous emmène chez Casa dans le 8e ») : le nom n'est parfois
///   dit qu'à voix haute ([texteParle]).
/// - YouTube donne le titre par son oEmbed public.
/// - Les autres (Instagram, Facebook, Snapchat…) : les balises de la page
///   (`og:description`, `og:title`), quand elle en montre sans compte —
///   pas toujours. Rien de lu : la feuille laisse chercher à la main.
/// - Instagram, en plus : la page du compte qui a publié. Quand sa bio
///   donne une adresse (« 📍 Rue de l’Yser 390, 4430 Ans »), c'est le
///   restaurant qui publie lui-même : il est le lieu, comme un lieu tagué
///   ([lieuDuCompteInstagram]).
///
/// Rien n'est envoyé d'autre que le lien lui-même, à la plateforme qui
/// l'a publié. Tout se lit depuis le téléphone, comme la page qu'on
/// ouvrirait soi-même : aucune clé à cacher, et une plateforme ferme plus
/// vite sa porte à un serveur qui lit pour tous.
class LecteurPublication {
  LecteurPublication({HttpClient Function()? client})
    : _client = client ?? HttpClient.new;

  final HttpClient Function() _client;

  static const _attente = Duration(seconds: 5);

  /// Une page plus grande n'a plus rien d'utile après.
  static const _tailleMax = 600 * 1024;

  Future<PublicationPartagee> lire(PublicationPartagee publication) async {
    var p = publication;
    try {
      final suivi = await _suivre(p.url);
      if (suivi != null && suivi.length <= longueurMaxLienPublication) {
        p = p.avec(url: suivi);
      }
      final oembed = urlOEmbed(p);
      if (oembed == null && p.plateforme == PlateformePublication.instagram) {
        final page = await _lireTexte(p.url) ?? '';
        final texte = texteDepuisPage(page);
        final compte = compteInstagram(page, url: p.url);
        return p.avec(
          texte: texte == null ? null : _joindre(p.texte, texte),
          lieu: compte == null
              ? null
              : await _lieuDuCompte(page, compte, texte),
          compte: compte,
          nomCompte: compte == null ? null : nomDuCompteInstagram(page, compte),
        );
      }
      if (oembed == null && p.plateforme == PlateformePublication.tiktok) {
        final page = await _lireTexte(p.url) ?? '';
        final texte = texteDepuisTiktok(page);
        return p.avec(
          texte: texte == null ? null : _joindre(p.texte, texte),
          texteParle: await _texteParle(page),
          lieu: lieuTagueTiktok(page),
        );
      }
      final texte = switch (p.plateforme) {
        _ when oembed != null => texteDepuisOEmbed(
          await _lireTexte(oembed) ?? '',
        ),
        // Le nom est dans le lien lui-même.
        PlateformePublication.googleMaps => null,
        _ => texteDepuisPage(await _lireTexte(p.url) ?? ''),
      };
      return texte == null ? p : p.avec(texte: _joindre(p.texte, texte));
    } catch (_) {
      // Hors ligne, plateforme fermée, page étrange : on garde ce qu'on a.
      return p;
    }
  }

  /// Le lieu du compte Instagram qui a publié ([page] : la publication),
  /// quand la légende ne donne pas d'adresse elle-même ; `null` : aucun,
  /// ou sa page ne répond pas.
  Future<LieuTague?> _lieuDuCompte(
    String page,
    String compte,
    String? legende,
  ) async {
    if (estCompteCreateur(compte)) return null;
    if (adresseDansTexte(legende ?? '') != null) return null;
    try {
      // Le lien partagé est déjà la page du compte.
      final profil = estPageDeCompte(page)
          ? page
          : await _lireTexte('https://www.instagram.com/$compte/');
      return profil == null ? null : lieuDuCompteInstagram(profil, compte);
    } catch (_) {
      return null;
    }
  }

  /// Ce que dit la vidéo TikTok ([page]), transcrit par TikTok ; `null` :
  /// pas de transcription, ou injoignable — la légende suffit alors.
  Future<String?> _texteParle(String page) async {
    final url = urlTexteParleTiktok(page);
    if (url == null) return null;
    try {
      final vtt = await _lireTexte(url);
      return vtt == null ? null : texteDepuisWebVtt(vtt);
    } catch (_) {
      return null;
    }
  }

  /// Le vrai lien derrière un lien court ; `null` : pas un lien court, ou
  /// injoignable.
  Future<String?> _suivre(String url) async {
    final uri = Uri.parse(url);
    if (!estLienCourt(uri)) return null;
    final client = _client()..connectionTimeout = _attente;
    try {
      var courant = uri;
      for (var i = 0; i < 5; i++) {
        final requete = await client.headUrl(courant).timeout(_attente);
        requete.followRedirects = false;
        final reponse = await requete.close().timeout(_attente);
        await reponse.drain<void>();
        final suivant = reponse.headers.value(HttpHeaders.locationHeader);
        if (!reponse.isRedirect || suivant == null) break;
        courant = courant.resolve(suivant);
      }
      return courant == uri
          ? null
          : courant.replace(scheme: 'https').toString();
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> _lireTexte(String url) async {
    final client = _client()..connectionTimeout = _attente;
    try {
      final requete = await client.getUrl(Uri.parse(url)).timeout(_attente);
      requete.headers
        ..set(HttpHeaders.userAgentHeader, 'Mozilla/5.0 (iPhone) Tabl')
        ..set(HttpHeaders.acceptLanguageHeader, 'fr,en;q=0.8');
      final reponse = await requete.close().timeout(_attente);
      if (reponse.statusCode != 200) {
        await reponse.drain<void>();
        return null;
      }
      final octets = <int>[];
      await for (final morceau in reponse.timeout(_attente)) {
        octets.addAll(morceau);
        if (octets.length > _tailleMax) break;
      }
      return utf8.decode(octets, allowMalformed: true);
    } finally {
      client.close(force: true);
    }
  }
}

/// Les liens courts qu'on suit pour trouver le vrai.
bool estLienCourt(Uri uri) {
  final h = uri.host.toLowerCase();
  return const {
    'vm.tiktok.com',
    'vt.tiktok.com',
    'maps.app.goo.gl',
    'goo.gl',
    'pin.it',
    'fb.watch',
    't.co',
  }.contains(h);
}

/// L'adresse oEmbed publique de la publication, `null` si sa plateforme
/// n'en a pas sans compte.
String? urlOEmbed(PublicationPartagee p) {
  final lien = Uri.encodeComponent(p.url);
  switch (p.plateforme) {
    // Celui de TikTok ne donne plus la légende (2026-12-07) : sa page.
    case PlateformePublication.youtube:
      // Un Short se lit comme une vidéo.
      final short = RegExp(r'/shorts/([\w-]+)').firstMatch(p.url);
      final video = short == null
          ? lien
          : Uri.encodeComponent(
              'https://www.youtube.com/watch?v=${short.group(1)}',
            );
      return 'https://www.youtube.com/oembed?url=$video&format=json';
    default:
      return null;
  }
}

/// La légende dans une réponse oEmbed (`title`) ; `null` : rien.
String? texteDepuisOEmbed(String json) {
  try {
    final donnees = jsonDecode(json);
    if (donnees is! Map) return null;
    final titre = donnees['title'];
    return titre is String && titre.trim().isNotEmpty ? titre.trim() : null;
  } on FormatException {
    return null;
  }
}

/// La page d'une vidéo TikTok : son lieu tagué s'il désigne un endroit
/// précis (une adresse avec un numéro, une ville — pas une région), en
/// tête (« 📍 Les Brigittines, Brussels »), puis sa légende ; `null` :
/// rien.
String? texteDepuisTiktok(String html) {
  String? legende;
  final desc = RegExp(r'"desc":"((?:[^"\\]|\\.)*)"').firstMatch(html);
  if (desc != null) {
    try {
      legende = (jsonDecode('"${desc.group(1)}"') as String).trim();
    } on FormatException {
      legende = null;
    }
  }
  final tague = lieuTagueTiktok(html);
  // Une gare, un quartier, un pont : pas d'épingle à son nom.
  final lieu = tague == null || !lieuTagueRestaurant(tague.nom, tague.adresse)
      ? null
      : tague.ville == null
      ? '📍 ${tague.nom}'
      : '📍 ${tague.nom}, ${tague.ville}';
  final textes = [?lieu, if (legende != null && legende.isNotEmpty) legende];
  return textes.isEmpty ? null : textes.join('\n');
}

/// Le lieu tagué d'une vidéo TikTok (`poi`), s'il désigne un endroit
/// précis : une adresse avec un numéro et une ville, pas une région
/// (« Arrondissement of Brussels-Capital ») ; `null` sinon.
LieuTague? lieuTagueTiktok(String html) {
  final objet = _jsonApres(html, '"poi":');
  final poi = objet is Map<String, dynamic> ? objet : null;
  final nom = (poi?['name'] as String?)?.trim();
  final adresse = ((poi?['address'] as String?) ?? '').trim();
  final ville = ((poi?['city'] as String?) ?? '').trim();
  if (nom == null ||
      nom.isEmpty ||
      ville.isEmpty ||
      !RegExp(r'\d').hasMatch(adresse)) {
    return null;
  }
  // « Pl. de la Chapelle 5, 1000 Bruxelles, Belgique » → « Bruxelles ».
  final commune = RegExp(
    r'\b\d{4,5}\s+([^,]+)',
  ).firstMatch(adresse)?.group(1)?.trim();
  return LieuTague(nom: nom, adresse: adresse, ville: commune ?? ville);
}

/// Au-delà, la vidéo a dit le nom bien avant ; ce qu'on lit reste court.
const longueurMaxTexteParle = 6000;

/// Le lien de ce que dit une vidéo TikTok, tel que sa page le donne
/// (`subtitleInfos`) : la transcription que TikTok a faite lui-même, dans
/// la langue de la vidéo (`ASR`), plutôt qu'une traduction (`MT`), qui
/// abîmerait les noms ; `null` : aucune. Seulement chez TikTok : un lien
/// venu d'une page n'emmène pas ailleurs.
String? urlTexteParleTiktok(String html) {
  final infos = _jsonApres(html, '"subtitleInfos":');
  if (infos is! List) return null;
  final transcriptions =
      [
        for (final i in infos)
          if (i is Map &&
              i['Url'] is String &&
              i['Source'] != 'MT' &&
              (i['Format'] ?? 'webvtt') == 'webvtt')
            i,
      ]..sort(
        (a, b) =>
            (a['Source'] == 'ASR' ? 0 : 1) - (b['Source'] == 'ASR' ? 0 : 1),
      );
  for (final t in transcriptions) {
    final uri = Uri.tryParse(t['Url'] as String);
    if (uri != null &&
        uri.scheme == 'https' &&
        RegExp(
          r'(?:^|\.)(?:tiktokcdn(?:-[a-z]+)?|tiktok)\.com$',
        ).hasMatch(uri.host)) {
      return uri.toString();
    }
  }
  return null;
}

/// Le texte d'une transcription WebVTT, sans ses minutages ni ses
/// balises : « Comment c'est bon ! À Lyon, on est juste trop fort… » ;
/// `null` : rien de dit.
String? texteDepuisWebVtt(String vtt) {
  final phrases = <String>[];
  for (final bloc in vtt.split(RegExp(r'\r?\n\s*\r?\n'))) {
    final lignes = bloc.trim().split(RegExp(r'\r?\n'));
    // L'en-tête, une note, un style : rien de dit.
    if (RegExp(r'^(?:WEBVTT|NOTE|STYLE|REGION)\b').hasMatch(lignes.first)) {
      continue;
    }
    // Le numéro de la réplique et son minutage, puis ce qui est dit.
    final minutage = lignes.indexWhere((l) => l.contains('-->'));
    for (final ligne in lignes.skip(minutage + 1)) {
      final texte = decoderEntites(
        ligne.replaceAll(RegExp(r'<[^>]*>'), ''),
      ).trim();
      // Certaines transcriptions répètent la réplique d'avant.
      if (texte.isEmpty || (phrases.isNotEmpty && phrases.last == texte)) {
        continue;
      }
      phrases.add(texte);
    }
  }
  if (phrases.isEmpty) return null;
  final texte = phrases.join(' ');
  return texte.length <= longueurMaxTexteParle
      ? texte
      : texte.substring(0, longueurMaxTexteParle);
}

/// La valeur JSON (un objet ou une liste) qui suit [cle] dans [texte],
/// accolades et crochets équilibrés ; `null` : absente ou illisible.
Object? _jsonApres(String texte, String cle) {
  final debut = RegExp('${RegExp.escape(cle)}(?=[\\[{])').firstMatch(texte);
  if (debut == null) return null;
  final ouverture = debut.end;
  var profondeur = 0;
  var dansChaine = false;
  for (var i = ouverture; i < texte.length && i < ouverture + 20000; i++) {
    final car = texte[i];
    if (dansChaine) {
      if (car == '\\') {
        i++;
      } else if (car == '"') {
        dansChaine = false;
      }
    } else if (car == '"') {
      dansChaine = true;
    } else if (car == '{' || car == '[') {
      profondeur++;
    } else if (car == '}' || car == ']') {
      profondeur--;
      if (profondeur == 0) {
        try {
          return jsonDecode(texte.substring(ouverture, i + 1));
        } on FormatException {
          return null;
        }
      }
    }
  }
  return null;
}

/// « 4,785 likes, 79 comments - kaitlyn on August 26, 2015: "La légende" »
/// (Instagram, Facebook) → « La légende » ; sans légende, `null` — les
/// chiffres ne disent rien du restaurant. Un autre texte reste tel quel.
String? legendeSansCompteurs(String texte) {
  final compteurs = RegExp(
    r'^[\d\s.,  KkMm]+(likes?|J’aime|J\x27aime|mentions? J’aime|'
    r'followers|abonnés|abonné)\b',
    caseSensitive: false,
  );
  if (!compteurs.hasMatch(texte)) return texte;
  final legende = RegExp(
    r'''\s?:\s*["«“]\s*(.+?)\s*["»”]?[\s.]*$''',
    dotAll: true,
  ).firstMatch(texte);
  return legende?.group(1)?.trim();
}

/// Le contenu de la balise `<meta>` [nom] (`og:title`, `description`…),
/// décodé ; `null` : absente ou vide.
String? baliseMeta(String html, String nom) {
  final m =
      RegExp(
        '<meta[^>]+(?:property|name)=["\']$nom["\'][^>]*content=["\']([^"\']*)["\']',
        caseSensitive: false,
      ).firstMatch(html) ??
      RegExp(
        '<meta[^>]+content=["\']([^"\']*)["\'][^>]*(?:property|name)=["\']$nom["\']',
        caseSensitive: false,
      ).firstMatch(html);
  final valeur = m == null ? null : decoderEntites(m.group(1)!).trim();
  return valeur == null || valeur.isEmpty ? null : valeur;
}

/// Le compte qui a publié, d'après la page d'une publication Instagram
/// (`og:url` : « instagram.com/lebistrotans/reel/… ») ou le lien lui-même
/// (« instagram.com/lebistrotans/ ») ; `null` : inconnu.
String? compteInstagram(String html, {String? url}) {
  const pasUnCompte = {
    'reel',
    'reels',
    'p',
    'tv',
    'stories',
    'explore',
    'accounts',
    'share',
  };
  for (final lien in [baliseMeta(html, 'og:url'), url]) {
    final uri = lien == null ? null : Uri.tryParse(lien);
    if (uri == null || !uri.host.toLowerCase().contains('instagram.com')) {
      continue;
    }
    final premier = uri.pathSegments.where((s) => s.isNotEmpty).firstOrNull;
    if (premier != null &&
        !pasUnCompte.contains(premier.toLowerCase()) &&
        RegExp(r'^[\w.]{2,30}$').hasMatch(premier)) {
      return premier;
    }
  }
  return null;
}

/// La page d'un compte (`og:type` profile), pas d'une publication.
bool estPageDeCompte(String html) => baliseMeta(html, 'og:type') == 'profile';

/// Le lieu d'un compte Instagram qui en est un, d'après sa page : sa bio
/// donne une adresse avec un numéro de rue (« 📍 Rue de l’Yser 390, 4430
/// Ans ») ; il porte le nom du compte (« Le Bistrot (@lebistrotans) »),
/// sinon son pseudo, que l'annuaire retrouve (« lebistrotans » → « Le
/// Bistrot Ans »). `null` : pas d'adresse, ou un créateur
/// ([estCompteCreateur]).
LieuTague? lieuDuCompteInstagram(String html, String compte) {
  if (estCompteCreateur(compte)) return null;
  final echappe = RegExp.escape(compte);
  // « 13K followers, … - @lebistrotans sur Instagram : « La bio » », ou
  // en anglais « … on Instagram: "La bio" ».
  final description = baliseMeta(html, 'description') ?? '';
  final bio = RegExp(
    '@$echappe'
    r'\s+(?:sur|on)\s+Instagram\s*:\s*["«“]\s*(.+?)\s*["»”]?\s*$',
    caseSensitive: false,
    dotAll: true,
  ).firstMatch(description)?.group(1);
  final adresse = bio == null ? null : adresseDansTexte(bio);
  if (adresse == null || !aUnNumeroDeRue(adresse)) return null;
  return LieuTague(
    nom: nomDuCompteInstagram(html, compte) ?? compte,
    adresse: adresse,
    ville: villeDeLAdresse(adresse),
  );
}

/// Le nom affiché d'un compte Instagram, d'après une de ses pages (le
/// compte ou une publication) : « Grande Piazza (@grande_piazza) • … » →
/// « Grande Piazza » ; `null` : la page ne le dit pas.
String? nomDuCompteInstagram(String html, String compte) {
  final motif = RegExp(
    r'^(.+?)\s*\(@'
    '${RegExp.escape(compte)}'
    r'\)',
    caseSensitive: false,
  );
  for (final titre in [
    baliseMeta(html, 'og:title'),
    baliseMeta(html, 'twitter:title'),
  ]) {
    final nom = motif.firstMatch(titre ?? '')?.group(1)?.trim();
    if (nom != null && nom.isNotEmpty) return nom;
  }
  return null;
}

/// La légende dans les balises d'une page : `og:description`, sinon
/// `og:title`, sinon `<title>` ; `null` : rien.
String? texteDepuisPage(String html) {
  String? balise(String nom) => baliseMeta(html, nom);

  final titre = RegExp(
    r'<title[^>]*>([^<]*)</title>',
    caseSensitive: false,
  ).firstMatch(html);
  for (final brut in [
    balise('og:description'),
    balise('og:title'),
    if (titre != null) decoderEntites(titre.group(1)!).trim(),
  ]) {
    if (brut == null || brut.isEmpty || estTexteGenerique(brut)) continue;
    // Un profil (Instagram) : « Bouillon Brussel (@bouillonbruxelles) •
    // Photos et vidéos Instagram » → « Bouillon Brussel ».
    final profil = RegExp(r'^(.+?)\s*\(@[\w.]+\)\s*[•·|\-]').firstMatch(brut);
    final texte = profil?.group(1)?.trim() ?? legendeSansCompteurs(brut);
    if (texte != null && texte.isNotEmpty) return texte;
  }
  return null;
}

/// `&quot;`, `&amp;`, `&#39;`, `&#x27;`… en caractères.
String decoderEntites(String texte) => texte
    .replaceAllMapped(
      RegExp(r'&#x([0-9a-fA-F]+);'),
      (m) => String.fromCharCode(int.parse(m.group(1)!, radix: 16)),
    )
    .replaceAllMapped(
      RegExp(r'&#(\d+);'),
      (m) => String.fromCharCode(int.parse(m.group(1)!)),
    )
    .replaceAll('&quot;', '"')
    .replaceAll('&apos;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&amp;', '&');

String _joindre(String? a, String b) =>
    a == null || a.isEmpty || b.contains(a) ? b : '$a\n$b';
