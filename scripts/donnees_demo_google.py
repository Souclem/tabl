#!/usr/bin/env python3
"""
Remplit le monde Google (`annuaire_actif` = google) avec des données
FICTIVES, comme donnees_demo.py l'a fait pour Foursquare — ou les efface.

Les deux mondes partagent les comptes et les abonnements : ce script
reprend les ~300 comptes fictifs de donnees_demo.py (à lancer d'abord) et
leurs abonnements, et leur donne des moments dans le monde Google :
  - ~1 500 restaurants réels demandés à Google (surtout Liège et
    Bruxelles ; 76 appels « Nearby Search », dans la part gratuite du
    mois), rangés par le code même de l'app
    (scripts/restaurants_google_demo.dart). Seul l'identifiant de Google
    reste en base (`lieux_google`), comme pour un restaurant choisi dans
    l'app ; le fichier de Google est effacé aussitôt ;
  - ~8 000 moments, des réactions, des commentaires, des amis tagués ;
  - des sorties dans les 6 Tables de démonstration ;
  - ~40 moments et ~30 envies pour le vrai compte (`--compte`, `clem` par
    défaut), qui suit 80 comptes fictifs s'il ne le fait pas encore.

Tout est marqué pour être effacé sans toucher aux vraies données : les
moments par leurs auteurs fictifs, ceux de `clem` par l'horodatage repère,
les restaurants et les identifiants de Google par leur `cree_par` vide.

Usage (depuis la racine du dépôt) :
  scripts/.venv/bin/python scripts/donnees_demo_google.py            # créer
  scripts/.venv/bin/python scripts/donnees_demo.py --photos          # + photos
  scripts/.venv/bin/python scripts/donnees_demo_google.py --effacer  # effacer
  scripts/.venv/bin/python scripts/donnees_demo_google.py --essai    # sans écrire

Sans rien payer (le faux Google, scripts/faux_google_places.py) :
  GOOGLE_PLACES_URL=http://127.0.0.1:8798/v1 GOOGLE_PLACES_CLE=essai …
"""
import argparse
import json
import os
import random
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from donnees_demo import (  # noqa: E402
    DOMAINE, ENCORE_UTILISE, REPERE, PSEUDO_PRINCIPAL, SIGNATURE_TABLE,
    Moments, inserer,
)
from supabase_cli import executer, lignes, tableau, texte  # noqa: E402

ICI = os.path.dirname(os.path.abspath(__file__))
APP = os.path.join(ICI, "..", "app")

# Ce qui est à la démo dans le monde Google : moments des comptes
# fictifs, et ceux de `clem` marqués par l'horodatage repère.
MOMENTS_DEMO = f"""(
  s.auteur_id in (select id from auth.users where email like '%@{DOMAINE}')
  or s.cree_le = '{REPERE}'
)"""


def cle_google() -> str:
    """La clé de app/.env (jamais affichée), ou GOOGLE_PLACES_CLE."""
    cle = os.environ.get("GOOGLE_PLACES_CLE", "")
    if cle:
        return cle
    with open(os.path.join(APP, ".env")) as fichier:
        for ligne in fichier:
            nom, _, valeur = ligne.strip().partition("=")
            if nom == "GOOGLE_PLACES_CLE":
                return valeur.strip().strip('"')
    sys.exit("GOOGLE_PLACES_CLE introuvable dans app/.env.")


def restaurants_de_google() -> list[dict]:
    """Les restaurants de Google, par le code de l'app ; le fichier de
    Google ne reste pas sur le disque."""
    with tempfile.TemporaryDirectory() as dossier:
        sortie = os.path.join(dossier, "restaurants.json")
        env = {**os.environ, "GOOGLE_PLACES_CLE": cle_google(), "SORTIE": sortie}
        resultat = subprocess.run(
            ["flutter", "test", "--no-pub", "../scripts/restaurants_google_demo.dart"],
            cwd=APP, env=env, text=True,
        )
        if resultat.returncode != 0 or not os.path.exists(sortie):
            sys.exit("Les restaurants de Google n'ont pas pu être lus.")
        with open(sortie) as fichier:
            return json.load(fichier)


def effacer() -> None:
    print("Effacement des données de démonstration du monde Google…")
    executer(f"""
      -- Les moments s'effacent avec leurs réactions, commentaires,
      -- audiences et sorties de Table (en cascade).
      delete from public.souvenirs s
      using public.restaurants r
      where r.id = s.restaurant_id and r.source = 'google' and {MOMENTS_DEMO};
      delete from public.restaurants_sauvegardes e
      using public.restaurants r
      where r.id = e.restaurant_id and r.source = 'google'
        and e.cree_le = '{REPERE}';
      delete from public.restaurants r
      where r.source = 'google' and r.cree_par is null
        and r.lieu_google_id is not null
        and not {ENCORE_UTILISE};
      delete from public.lieux_google g
      where g.cree_par is null
        and not exists (select 1 from public.restaurants r where r.lieu_google_id = g.id);
    """)
    print("Fait.")


def creer(compte: str, essai: bool = False) -> None:
    """[compte] : le pseudo du vrai compte qui suit les comptes fictifs ;
    [essai] : tout se prépare (Google compris), rien ne s'écrit."""
    hasard = random.Random(4242)

    if lignes("select public.source_active() as s")[0]["s"] != "google":
        sys.exit("Le monde actif n'est pas Google (annuaire_actif).")
    moi = lignes(f"select id from public.profils where pseudo = {texte(compte)}")
    if not moi:
        sys.exit(f"Profil « {compte} » introuvable (--compte).")
    moi = moi[0]["id"]
    personnes = lignes(f"""
      select u.id from auth.users u
      where u.email like '%@{DOMAINE}' order by u.email
    """)
    if not personnes:
        sys.exit("Aucun compte fictif : lancer d'abord scripts/donnees_demo.py.")
    deja = lignes(f"""
      select count(*) n from public.souvenirs s
      join public.restaurants r on r.id = s.restaurant_id
      where r.source = 'google' and {MOMENTS_DEMO}
    """)[0]["n"]
    if int(deja) > 0:
        sys.exit("Le monde Google a déjà ses données de démonstration : "
                 "lancer d'abord --effacer.")

    # --- Restaurants : demandés à Google -----------------------------
    print("Les restaurants de Google (76 appels)…")
    trouves = restaurants_de_google()
    if not trouves:
        sys.exit("Google n'a rendu aucun restaurant.")
    places = [t["place_id"] for t in trouves]
    if essai:
        # Rien d'écrit : des identifiants pour la forme.
        lien = {p: p for p in places}
        nouveaux = trouves
        id_de = {p: p for p in places}
    else:
        inserer("public.lieux_google", "place_id, cree_par",
                [f"({texte(p)}, null)" for p in places], "on conflict (place_id) do nothing")
        lien = {
            l["place_id"]: l["id"]
            for l in lignes(f"select id, place_id from public.lieux_google "
                            f"where place_id = any ({tableau(places)})")
        }
        existants = {
            l["lieu_google_id"]: l["id"]
            for l in lignes("select id, lieu_google_id from public.restaurants "
                            "where lieu_google_id is not null")
        }
        nouveaux = [t for t in trouves if lien[t["place_id"]] not in existants]
        inserer(
            "public.restaurants",
            "nom, ville, adresse, latitude, longitude, categories, nom_recherche, lieu_google_id",
            [
                f"({texte(t['nom'])}, {texte(t['ville'])}, {texte(t['adresse'])}, "
                f"{t['latitude']}, {t['longitude']}, {tableau(t['categories'])}, "
                f"{texte(t['nom_recherche'])}, '{lien[t['place_id']]}')"
                for t in nouveaux
            ],
            "on conflict (lieu_google_id) do nothing",
        )
        id_de = {
            l["lieu_google_id"]: l["id"]
            for l in lignes("select id, lieu_google_id from public.restaurants "
                            "where lieu_google_id is not null")
        }
    # Popularité très inégale : quelques adresses concentrent les visites
    # (Google les rend des plus fréquentées aux autres, zone par zone).
    par_region: dict[str, list[tuple[str, float]]] = {}
    for rang, t in enumerate(trouves):
        par_region.setdefault(t["region"], []).append(
            (id_de[lien[t["place_id"]]], 1 / (1 + rang % 20) ** 0.9)
        )

    def resto_dans(region: str) -> str:
        choix = par_region.get(region) or par_region["liege"]
        return hasard.choices([c[0] for c in choix], weights=[c[1] for c in choix])[0]

    # --- Comptes et abonnements : ceux de donnees_demo.py --------------
    ids = [p["id"] for p in personnes]
    region_de = {
        i: hasard.choices(["liege", "bruxelles", "belgique"], weights=[70, 20, 10])[0]
        for i in ids
    }
    # Le vrai compte suit les comptes fictifs (comme `clem` dans
    # donnees_demo.py), s'il ne le fait pas déjà : sans eux, son Fil et
    # sa carte resteraient vides.
    suivis = {a["suivi_id"] for a in lignes(f"""
      select suivi_id from public.abonnements
      where suiveur_id = '{moi}' and statut = 'accepte'
    """)}
    nouveaux_abonnements = []
    if len(suivis & set(ids)) < 10:
        for i in hasard.sample(ids, 80):
            nouveaux_abonnements.append((moi, i, "accepte"))
            suivis.add(i)
        abonnes = hasard.sample(ids, 45)
        for n, i in enumerate(abonnes):
            nouveaux_abonnements.append((i, moi, "accepte" if n < 40 else "en_attente"))

    # Seuls les comptes fictifs et le vrai compte réagissent : jamais une vraie
    # personne qui suivrait un compte fictif.
    reagissent = set(ids) | {moi}
    abonnes_de: dict[str, list[str]] = {}
    for a in lignes("select suiveur_id, suivi_id from public.abonnements "
                    "where statut = 'accepte'") + [
        {"suiveur_id": a, "suivi_id": b} for a, b, statut in nouveaux_abonnements
        if statut == "accepte"
    ]:
        if a["suiveur_id"] in reagissent:
            abonnes_de.setdefault(a["suivi_id"], []).append(a["suiveur_id"])

    # --- Moments --------------------------------------------------
    print("Génération…")
    fabrique = Moments(hasard, ids, abonnes_de, resto_dans)
    for i in ids:
        for _ in range(hasard.randint(10, 45)):
            region = region_de[i] if hasard.random() < 0.85 else hasard.choice(list(par_region))
            fabrique.moment(i, region)
    for _ in range(40):
        fabrique.moment(moi, "liege" if hasard.random() < 0.8 else "bruxelles", repere=True)

    # --- Sorties dans les Tables de démonstration --------------------
    membres: dict[str, set[str]] = {}
    for m in lignes(f"""
      select m.table_id, m.profil_id from public.membres_table m
      join public.tables t on t.id = m.table_id
      where t.signature = {texte(SIGNATURE_TABLE)} and m.statut = 'active'
    """):
        membres.setdefault(m["table_id"], set()).add(m["profil_id"])
    # Le vrai compte en est, comme `clem` dans donnees_demo.py.
    nouveaux_membres = [t for t, groupe in sorted(membres.items()) if moi not in groupe]
    associations = []
    for table_id, groupe in sorted(membres.items()):
        sorties = [s for s in fabrique.souvenirs if s["auteur"] in groupe or s["auteur"] == moi]
        for s in hasard.sample(sorties, min(len(sorties), 40)):
            associations.append((s["id"], table_id, s["auteur"]))

    # --- Mes envies -------------------------------------------------
    envies = set(hasard.sample(sorted({r for r, _ in par_region["liege"]}),
                               min(30, len(par_region["liege"]))))

    if essai:
        print(f"Essai, rien d'écrit : {len(nouveaux_abonnements)} abonnements du compte, "
              f"{len(nouveaux_membres)} Tables rejointes, "
              f"{len(fabrique.souvenirs)} moments sur "
              f"{len(trouves)} restaurants, {len(fabrique.reactions)} réactions, "
              f"{len(fabrique.commentaires)} commentaires, {len(associations)} sorties "
              f"de Table, {len(envies)} envies.")
        return

    # --- Écriture -------------------------------------------------
    print("Écriture en base…")
    # Marqués par l'horodatage repère, comme dans donnees_demo.py ; ils
    # partent avec les comptes fictifs (donnees_demo.py --effacer).
    inserer("public.abonnements", "suiveur_id, suivi_id, statut, cree_le",
            [f"('{a}', '{b}', '{statut}', '{REPERE}')" for a, b, statut in nouveaux_abonnements],
            "on conflict do nothing")
    fabrique.ecrire()
    inserer("public.membres_table", "table_id, profil_id, statut, est_admin, rejoint_le",
            [f"('{t}', '{moi}', 'active', false, '{REPERE}')" for t in nouveaux_membres],
            "on conflict do nothing")
    inserer("public.associations_experience_table", "souvenir_id, table_id, ajoute_par",
            [f"('{s}', '{t}', '{a}')" for s, t, a in associations])
    inserer("public.restaurants_sauvegardes", "restaurant_id, profil_id, cree_le",
            [f"('{r}', '{moi}', '{REPERE}')" for r in envies], "on conflict do nothing")
    executer("analyze;")
    print(f"Terminé : {len(fabrique.souvenirs)} moments sur {len(trouves)} restaurants "
          f"({len(nouveaux)} nouveaux dans Tabl), {len(associations)} sorties de Table, "
          f"{len(envies)} envies.")


if __name__ == "__main__":
    options = argparse.ArgumentParser()
    options.add_argument("--effacer", action="store_true")
    options.add_argument("--compte", default=PSEUDO_PRINCIPAL,
                         help="le pseudo du vrai compte qui suit les comptes fictifs")
    options.add_argument("--essai", action="store_true",
                         help="tout préparer sans rien écrire (avec le faux Google : rien payé)")
    arguments = options.parse_args()
    if arguments.effacer:
        effacer()
    else:
        creer(arguments.compte, essai=arguments.essai)
