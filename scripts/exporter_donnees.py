"""Exporter les données d'une personne (RGPD : droit d'accès et de
portabilité), à sa demande, pour les lui envoyer.

Rassemble, dans un dossier, tout ce qui en base est lié à son compte
(chaque colonne qui désigne un compte, trouvée par les clés étrangères :
une table de plus y entre d'elle-même) et ses fichiers (photos des
moments et leurs miniatures, instants, photo de profil, couvertures,
captures d'« Aide et contact »). Ce qui dirait le choix d'un autre n'y
est pas : qui l'a bloquée, qui l'a écartée des suggestions, les moments
d'autres personnes dont elle fait partie de l'audience.

Usage, depuis la racine du dépôt (projet lié par `supabase link`) :
  python3 scripts/exporter_donnees.py <pseudo ou id>

Le dossier va dans scripts/.exports/<pseudo>-<date>/ (non commité) : le
compresser, l'envoyer à la personne depuis l'adresse de contact, puis
l'effacer. Le script ne fait que lire.

Geste du propriétaire : il lit les données personnelles de quelqu'un
(docs/regles.md).
"""
from __future__ import annotations

import datetime
import json
import os
import re
import sys
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nettoyer_photos as stockage  # noqa: E402
from supabase_cli import lignes, texte  # noqa: E402

ICI = os.path.dirname(os.path.abspath(__file__))
EXPORTS = os.path.join(ICI, ".exports")
RE_ID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
RE_PSEUDO = re.compile(r"^[A-Za-z0-9_.-]{1,30}$")
BUCKETS = ["souvenirs", "instants", "avatars", "couvertures", "retours"]

# Ces lignes disent le choix d'un autre à son sujet : pas les siennes.
CHOIX_DES_AUTRES = {
    ("public.blocages", "bloque_id"),
    ("public.suggestions_ecartees", "ecarte_id"),
    ("public.souvenirs_audience", "profil_id"),
}
# Colonnes à ne pas recopier telles quelles.
MASQUES = {("public.appareils", "jeton")}


def compte(valeur: str) -> dict:
    if RE_ID.match(valeur.lower()):
        filtre = f"id = {texte(valeur.lower())}::uuid"
    elif RE_PSEUDO.match(valeur):
        filtre = f"lower(pseudo) = lower({texte(valeur)})"
    else:
        sys.exit(f"« {valeur} » n'est ni un identifiant ni un pseudo.")
    trouves = lignes(f"select id::text, pseudo from public.profils where {filtre}")
    if not trouves:
        sys.exit(f"Aucun compte pour « {valeur} ».")
    return trouves[0]


def colonnes_du_compte() -> list[tuple[str, str]]:
    rangs = lignes("""
        select c.conrelid::regclass::text as tbl, a.attname as col
          from pg_constraint c
          join pg_attribute a
            on a.attrelid = c.conrelid and a.attnum = any(c.conkey)
         where c.contype = 'f'
           and c.confrelid in ('public.profils'::regclass, 'auth.users'::regclass)
           and c.conrelid::regclass::text not like 'auth.%'
           and c.conrelid::regclass::text not like 'storage.%'
         order by 1, 2
    """)
    paires = []
    for r in rangs:
        tbl = r["tbl"] if "." in r["tbl"] else f"public.{r['tbl']}"
        if (tbl, r["col"]) not in CHOIX_DES_AUTRES:
            paires.append((tbl, r["col"]))
    return paires


def lignes_de(tbl: str, col: str, id_compte: str) -> list[dict]:
    rangs = lignes(f"""
        select coalesce(json_agg(t), '[]'::json) as l
          from {tbl} t where t.{col} = {texte(id_compte)}::uuid
    """)
    contenu = rangs[0]["l"] if rangs else []
    if isinstance(contenu, str):
        contenu = json.loads(contenu)
    for ligne in contenu:
        for (t, c) in MASQUES:
            if t == tbl and ligne.get(c):
                ligne[c] = str(ligne[c])[:8] + "…"
    return contenu


def fichiers(bucket: str, dossier: str) -> list[str]:
    """Les fichiers d'un dossier du stockage, sous-dossiers compris."""
    adresse = stockage.ADRESSE.replace("/object", f"/object/list/{bucket}")
    noms, page = [], 0
    while True:
        corps = json.dumps({"prefix": dossier, "limit": 1000, "offset": page * 1000}).encode()
        requete = urllib.request.Request(adresse, data=corps, method="POST", headers={
            "Authorization": f"Bearer {stockage.CLE}", "apikey": stockage.CLE,
            "Content-Type": "application/json"})
        with urllib.request.urlopen(requete, timeout=60) as reponse:
            entrees = json.loads(reponse.read())
        for e in entrees:
            chemin = f"{dossier}/{e['name']}"
            noms.extend(fichiers(bucket, chemin) if e.get("id") is None else [chemin])
        if len(entrees) < 1000:
            return noms
        page += 1


def main() -> None:
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    qui = compte(sys.argv[1])
    jour = datetime.date.today().isoformat()
    sortie = os.path.join(EXPORTS, f"{qui['pseudo']}-{jour}")
    os.makedirs(os.path.join(sortie, "donnees"), exist_ok=True)

    resume = {}
    for tbl, col in colonnes_du_compte():
        contenu = lignes_de(tbl, col, qui["id"])
        if not contenu:
            continue
        nom = f"{tbl.split('.')[-1]}__{col}.json"
        with open(os.path.join(sortie, "donnees", nom), "w") as f:
            json.dump(contenu, f, ensure_ascii=False, indent=2, default=str)
        resume[nom] = len(contenu)

    stockage.ADRESSE, stockage.CLE = stockage.acces_stockage()
    nb_fichiers = 0
    for bucket in BUCKETS:
        for chemin in fichiers(bucket, qui["id"]):
            stockage.telecharger((bucket, chemin), os.path.join(sortie, "fichiers"))
            nb_fichiers += 1

    with open(os.path.join(sortie, "LISEZMOI.txt"), "w") as f:
        f.write(
            f"Vos données Tabl, exportées le {jour} pour @{qui['pseudo']}.\n\n"
            "donnees/ : un fichier par table, au format JSON (ce que vous avez "
            "publié, vos abonnements, vos listes, vos réglages…).\n"
            "fichiers/ : vos photos et vidéos, par espace de stockage.\n")
    print(json.dumps(resume, ensure_ascii=False, indent=2))
    print(f"{sum(resume.values())} lignes, {nb_fichiers} fichiers → {sortie}")


if __name__ == "__main__":
    main()
