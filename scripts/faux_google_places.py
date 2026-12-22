#!/usr/bin/env python3
"""Un faux Google Places (API « New ») pour essayer l'annuaire Google sans
clé : mêmes adresses, mêmes en-têtes, mêmes réponses JSON que
places.googleapis.com/v1, avec des lieux inventés autour de Liège.

    python3 scripts/faux_google_places.py            # port 8798
    python3 scripts/faux_google_places.py --port 9000

Dans app/.env :

    SOURCE_LIEUX=google
    GOOGLE_PLACES_CLE=essai
    GOOGLE_PLACES_URL=http://127.0.0.1:8798/v1

Comme Google : sans X-Goog-Api-Key → 403 ; sans X-Goog-FieldMask → 400 ;
la réponse ne contient que les champs demandés. Clés spéciales pour les
essais : « refusee » (403 API_KEY_INVALID), « panne » (500), « lente »
(répond après 12 s). GET /journal : les appels reçus (pour les tests),
DELETE /journal : les oublie.

Ne parle jamais à Google, n'écrit rien nulle part : tout vit en mémoire.
"""

import argparse
import json
import math
import time
import unicodedata
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def _lieu(ident, nom, rue, cp, ville, pays, lat, lng, principal, types, popularite):
    composantes = [
        {'longText': cp, 'shortText': cp, 'types': ['postal_code']},
        {'longText': ville, 'shortText': ville, 'types': ['locality', 'political']},
        {'longText': pays, 'shortText': pays[:2].upper(), 'types': ['country', 'political']},
    ]
    if rue:
        composantes.insert(0, {'longText': rue, 'shortText': rue, 'types': ['route']})
    adresse = ', '.join(x for x in (rue, f'{cp} {ville}', pays) if x)
    return {
        'id': f'ChIJfaux{ident}',
        'displayName': {'text': nom, 'languageCode': 'fr'},
        'formattedAddress': adresse,
        'location': {'latitude': lat, 'longitude': lng},
        'primaryType': principal,
        'types': [*types, 'point_of_interest', 'establishment'],
        'addressComponents': composantes,
        '_popularite': popularite,
    }


# Des lieux inventés (noms et adresses), à des positions plausibles.
LIEUX = [
    _lieu('01', 'Bibo', 'Rue du Pont 16', '4000', 'Liège', 'Belgique', 50.6445, 5.5745,
          'italian_restaurant', ['italian_restaurant', 'restaurant', 'food'], 90),
    _lieu('02', 'Bibonne Cantine', 'Rue Souverain-Pont 3', '4000', 'Liège', 'Belgique', 50.6437, 5.5731,
          'restaurant', ['restaurant', 'food'], 40),
    _lieu('03', 'Trattoria del Ponte', 'Quai de la Batte 21', '4000', 'Liège', 'Belgique', 50.6442, 5.5779,
          'italian_restaurant', ['italian_restaurant', 'pizza_restaurant', 'restaurant', 'food'], 70),
    _lieu('04', 'Sushi Kumo', 'Rue de la Cathédrale 58', '4000', 'Liège', 'Belgique', 50.6409, 5.5718,
          'sushi_restaurant', ['sushi_restaurant', 'japanese_restaurant', 'restaurant', 'food'], 85),
    _lieu('05', 'Brasserie du Perron', 'Place du Marché 9', '4000', 'Liège', 'Belgique', 50.6456, 5.5753,
          'restaurant', ['bar', 'restaurant', 'food'], 95),
    _lieu('06', 'Café des Guillemins', 'Rue des Guillemins 101', '4000', 'Liège', 'Belgique', 50.6255, 5.5668,
          'cafe', ['cafe', 'food'], 60),
    _lieu('07', 'Boulangerie Saint-Léonard', 'Rue Saint-Léonard 210', '4000', 'Liège', 'Belgique', 50.6518, 5.5858,
          'bakery', ['bakery', 'food', 'store'], 50),
    _lieu('08', 'Pho Meuse', 'Boulevard de la Sauvenière 77', '4000', 'Liège', 'Belgique', 50.6417, 5.5682,
          'vietnamese_restaurant', ['vietnamese_restaurant', 'restaurant', 'food'], 65),
    _lieu('09', 'Le Comptoir Liégeois', 'Rue Pont d\'Avroy 30', '4000', 'Liège', 'Belgique', 50.6403, 5.5695,
          'french_restaurant', ['french_restaurant', 'restaurant', 'food'], 80),
    _lieu('10', 'Burger de la Batte', 'Quai de la Goffe 4', '4000', 'Liège', 'Belgique', 50.6451, 5.5771,
          'hamburger_restaurant', ['hamburger_restaurant', 'meal_takeaway', 'restaurant', 'food'], 75),
    _lieu('11', 'Le Petit Kabuki', 'Rue Hors-Château 12', '4000', 'Liège', 'Belgique', 50.6468, 5.5779,
          'japanese_restaurant', ['japanese_restaurant', 'restaurant', 'food'], 55),
    _lieu('12', 'Glacier des Terrasses', 'Boulevard Piercot 2', '4000', 'Liège', 'Belgique', 50.6333, 5.5640,
          'ice_cream_shop', ['ice_cream_shop', 'food', 'store'], 45),
    _lieu('13', 'Wine Bar Outremeuse', 'Rue Puits-en-Sock 44', '4020', 'Liège', 'Belgique', 50.6390, 5.5850,
          'wine_bar', ['wine_bar', 'bar'], 35),
    _lieu('14', 'Bibo Express', 'Avenue Louise 120', '1050', 'Ixelles', 'Belgique', 50.8310, 4.3610,
          'italian_restaurant', ['italian_restaurant', 'restaurant', 'food'], 30),
    _lieu('15', 'Le Comptoir de l\'Odéon', '9 Carrefour de l\'Odéon', '75006', 'Paris', 'France', 48.8519, 2.3389,
          'french_restaurant', ['french_restaurant', 'restaurant', 'bar', 'food'], 88),
    # Pas des lieux où l'on mange : l'app doit les laisser.
    _lieu('90', 'Banque du Pont', 'Rue du Pont 2', '4000', 'Liège', 'Belgique', 50.6446, 5.5746,
          'bank', ['bank', 'finance'], 20),
    _lieu('91', 'Pharmacie Bibo', 'Rue du Pont 20', '4000', 'Liège', 'Belgique', 50.6447, 5.5744,
          'pharmacy', ['pharmacy', 'health', 'store'], 10),
    # Une place sans rue : Google commence alors par le code postal.
    _lieu('92', 'Friterie de la Place', '', '4000', 'Liège', 'Belgique', 50.6460, 5.5760,
          'fast_food_restaurant', ['fast_food_restaurant', 'meal_takeaway', 'restaurant', 'food'], 25),
]

JOURNAL = []


def _norme(texte):
    sans = unicodedata.normalize('NFD', texte.lower())
    return ''.join(c for c in sans if unicodedata.category(c) != 'Mn')


def _distance(lat1, lng1, lat2, lng2):
    r = 6371000
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lng2 - lng1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def _champs(lieu, masque):
    """Seulement les champs demandés, comme Google (« places.id,… »)."""
    if masque.strip() == '*':
        return {k: v for k, v in lieu.items() if not k.startswith('_')}
    garder = {c.strip()[len('places.'):] for c in masque.split(',') if c.strip().startswith('places.')}
    return {k: v for k, v in lieu.items() if k in garder}


def _erreur(code, statut, message, raison=None):
    corps = {'error': {'code': code, 'message': message, 'status': statut}}
    if raison:
        corps['error']['details'] = [{
            '@type': 'type.googleapis.com/google.rpc.ErrorInfo',
            'reason': raison,
            'domain': 'googleapis.com',
        }]
    return code, corps


def _recherche_texte(corps):
    q = _norme(corps.get('textQuery', ''))
    mots = [m for m in q.split() if len(m) >= 2]
    if not mots:
        return _erreur(400, 'INVALID_ARGUMENT', 'Empty text_query.')
    trouves = [
        l for l in LIEUX
        if all(m in _norme(l['displayName']['text'] + ' ' + l['formattedAddress']) for m in mots)
    ]
    centre = ((corps.get('locationBias') or {}).get('circle') or {}).get('center')
    if centre:
        trouves.sort(key=lambda l: _distance(centre['latitude'], centre['longitude'],
                                             l['location']['latitude'], l['location']['longitude']))
    else:
        trouves.sort(key=lambda l: -l['_popularite'])
    taille = max(1, min(int(corps.get('pageSize', 20)), 20))
    return 200, trouves[:taille]


def _recherche_autour(corps):
    cercle = ((corps.get('locationRestriction') or {}).get('circle')) or {}
    centre, rayon = cercle.get('center'), cercle.get('radius')
    if not centre or rayon is None:
        return _erreur(400, 'INVALID_ARGUMENT', 'location_restriction is required.')
    if not 0 < float(rayon) <= 50000:
        return _erreur(400, 'INVALID_ARGUMENT', 'Invalid radius: must be in (0, 50000].')
    nombre = int(corps.get('maxResultCount', 20))
    if not 1 <= nombre <= 20:
        return _erreur(400, 'INVALID_ARGUMENT', 'max_result_count must be in [1, 20].')
    types = set(corps.get('includedTypes') or [])

    def distance(l):
        return _distance(centre['latitude'], centre['longitude'],
                         l['location']['latitude'], l['location']['longitude'])

    trouves = [l for l in LIEUX if distance(l) <= float(rayon) and (not types or types & set(l['types']))]
    if corps.get('rankPreference') == 'DISTANCE':
        trouves.sort(key=distance)
    else:
        trouves.sort(key=lambda l: -l['_popularite'])
    return 200, trouves[:nombre]


class Faux(BaseHTTPRequestHandler):
    def _repondre(self, code, corps):
        donnees = json.dumps(corps, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json; charset=UTF-8')
        self.send_header('Content-Length', str(len(donnees)))
        self.end_headers()
        self.wfile.write(donnees)

    def do_GET(self):
        if self.path == '/journal':
            return self._repondre(200, JOURNAL)
        self._repondre(*_erreur(404, 'NOT_FOUND', f'{self.path} not found.'))

    def do_DELETE(self):
        if self.path == '/journal':
            JOURNAL.clear()
            return self._repondre(200, [])
        self._repondre(*_erreur(404, 'NOT_FOUND', f'{self.path} not found.'))

    def _corps(self):
        """Le corps, annoncé par sa longueur ou envoyé en morceaux."""
        if 'chunked' in (self.headers.get('Transfer-Encoding') or '').lower():
            morceaux = []
            while True:
                taille = int(self.rfile.readline().split(b';')[0].strip() or b'0', 16)
                if taille == 0:
                    self.rfile.readline()
                    return b''.join(morceaux)
                morceaux.append(self.rfile.read(taille))
                self.rfile.readline()
        return self.rfile.read(int(self.headers.get('Content-Length') or 0))

    def do_POST(self):
        try:
            corps = json.loads(self._corps() or b'{}')
        except json.JSONDecodeError:
            return self._repondre(*_erreur(400, 'INVALID_ARGUMENT', 'Invalid JSON payload.'))
        cle = self.headers.get('X-Goog-Api-Key')
        masque = self.headers.get('X-Goog-FieldMask')
        JOURNAL.append({
            'methode': self.path,
            'corps': corps,
            'cle': bool(cle),
            'champs': masque,
            'ios': self.headers.get('X-Ios-Bundle-Identifier'),
        })
        if not cle:
            return self._repondre(*_erreur(
                403, 'PERMISSION_DENIED',
                'Method doesn\'t allow unregistered callers. Please use API Key.'))
        if cle == 'refusee':
            return self._repondre(*_erreur(
                400, 'INVALID_ARGUMENT', 'API key not valid. Please pass a valid API key.',
                'API_KEY_INVALID'))
        if cle == 'panne':
            return self._repondre(*_erreur(500, 'INTERNAL', 'Internal error encountered.'))
        if cle == 'lente':
            time.sleep(12)
        if not masque:
            return self._repondre(*_erreur(
                400, 'INVALID_ARGUMENT', 'FieldMask is a required parameter.'))
        if self.path == '/v1/places:searchText':
            code, resultat = _recherche_texte(corps)
        elif self.path == '/v1/places:searchNearby':
            code, resultat = _recherche_autour(corps)
        else:
            return self._repondre(*_erreur(404, 'NOT_FOUND', f'{self.path} not found.'))
        if code != 200:
            return self._repondre(code, resultat)
        # Comme Google : sans résultat, un objet vide.
        places = [_champs(l, masque) for l in resultat]
        self._repondre(200, {'places': places} if places else {})

    def log_message(self, format, *args):
        print('faux Google :', format % args, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('--port', type=int, default=8798)
    args = parser.parse_args()
    serveur = ThreadingHTTPServer(('127.0.0.1', args.port), Faux)
    print(f'Faux Google Places sur http://127.0.0.1:{args.port}/v1', flush=True)
    serveur.serve_forever()


if __name__ == '__main__':
    main()
