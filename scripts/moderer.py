"""Modérer : retirer un moment ou un commentaire signalé, suspendre un
compte.

Apple demande qu'un contenu signalé soit traité sous 24 heures (règle 1.2
pour une app où les gens publient). Un signalement arrive dans la feuille
de l'équipe (« Aide et contact », type Signalement) avec l'identifiant de
ce qui est signalé : ce script agit sur cet identifiant.

Usage, depuis la racine du dépôt (projet lié par `supabase link`) :
  python3 scripts/moderer.py voir <id ou pseudo>           # rien ne change
  python3 scripts/moderer.py retirer <id>                  # essai : ce qui partirait
  python3 scripts/moderer.py retirer <id> --appliquer      # retire le moment ou le commentaire
  python3 scripts/moderer.py suspendre <pseudo ou id> [--jours N] [--appliquer]
  python3 scripts/moderer.py retablir <pseudo ou id> [--appliquer]

- Retirer un moment retire aussi ce qui en dépend (commentaires, j'aime,
  photos de l'album, recette, instants) et ses fichiers, miniatures
  comprises. Retirer un commentaire retire ses réponses.
- Suspendre : le compte ne peut plus se connecter ni renouveler sa
  session (sans fin sans --jours) ; il sort au plus tard une heure après.
  Ce qu'il a publié reste, à retirer à part. `retablir` lève la
  suspension.

Geste du propriétaire : le script écrit dans la vraie base
(docs/regles.md). Sans --appliquer, il ne fait que lire.
"""
from __future__ import annotations

import json
import os
import re
import sys
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nettoyer_photos as stockage  # noqa: E402
from supabase_cli import executer, lignes, texte  # noqa: E402

RE_ID = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$")
RE_PSEUDO = re.compile(r"^[A-Za-z0-9_.-]{1,30}$")
SUFFIXE_VIGNETTE = "-vignette.jpg"


def est_id(valeur: str) -> bool:
    return bool(RE_ID.match(valeur.lower()))


def quoi(valeur: str) -> list[dict]:
    """Ce que désigne [valeur] : un moment, un commentaire ou un compte."""
    if est_id(valeur):
        v = texte(valeur.lower())
        return lignes(f"""
            select 'moment' as genre, s.id::text, p.pseudo, s.legende as texte
              from public.souvenirs s join public.profils p on p.id = s.auteur_id
             where s.id = {v}::uuid
            union all
            select 'commentaire', c.id::text, p.pseudo, c.texte
              from public.commentaires c join public.profils p on p.id = c.auteur_id
             where c.id = {v}::uuid
            union all
            select 'compte', p.id::text, p.pseudo, null
              from public.profils p where p.id = {v}::uuid
        """)
    if RE_PSEUDO.match(valeur):
        return lignes(f"""
            select 'compte' as genre, p.id::text as id, p.pseudo, null as texte
              from public.profils p where lower(p.pseudo) = lower({texte(valeur)})
        """)
    sys.exit(f"« {valeur} » n'est ni un identifiant ni un pseudo.")


def un_seul(valeur: str, genres: tuple[str, ...]) -> dict:
    trouves = [t for t in quoi(valeur) if t["genre"] in genres]
    if not trouves:
        sys.exit(f"Rien de tel ({' ou '.join(genres)}) pour « {valeur} ».")
    return trouves[0]


def montrer(t: dict) -> None:
    extrait = (t.get("texte") or "").replace("\n", " ")
    if len(extrait) > 120:
        extrait = extrait[:117] + "…"
    print(f"{t['genre']} {t['id']} de @{t['pseudo']}" + (f" : « {extrait} »" if extrait else ""))


def fichiers_du_moment(id_moment: str) -> list[tuple[str, str]]:
    """Les fichiers du moment, par bucket, miniatures comprises."""
    v = texte(id_moment)
    rangs = lignes(f"""
        select 'souvenirs' as bucket, x as chemin from public.souvenirs s,
               unnest(array[s.photo_url, s.boisson_photo_url]) x
         where s.id = {v}::uuid and x is not null
        union all
        select 'souvenirs', p.chemin from public.souvenirs_photos p
         where p.souvenir_id = {v}::uuid
        union all
        select 'souvenirs', x from public.recettes r,
               unnest(array_append(r.photos, r.photo_url)) x
         where r.souvenir_id = {v}::uuid and x is not null
        union all
        select 'instants', i.media_url from public.instants i
         where i.parent_experience_id = {v}::uuid and i.media_url is not null
    """)
    fichiers = set()
    for r in rangs:
        chemin = r["chemin"]
        if chemin.startswith("http"):
            continue  # une image d'ailleurs, pas un fichier à nous
        fichiers.add((r["bucket"], chemin))
        if r["bucket"] == "souvenirs":
            fichiers.add(("souvenirs", chemin + SUFFIXE_VIGNETTE))
    return sorted(fichiers)


def retirer(valeur: str, appliquer: bool) -> None:
    if not est_id(valeur):
        sys.exit("retirer demande l'identifiant du moment ou du commentaire.")
    t = un_seul(valeur, ("moment", "commentaire"))
    montrer(t)
    v = texte(t["id"])
    if t["genre"] == "commentaire":
        reponses = lignes(f"""
            select count(*) as n from public.commentaires where parent_id = {v}::uuid
        """)[0]["n"]
        print(f"Partiraient : le commentaire et ses {reponses} réponse(s).")
        if appliquer:
            executer(f"delete from public.commentaires where id = {v}::uuid;")
            print("Commentaire retiré.")
        return

    fichiers = fichiers_du_moment(t["id"])
    print(f"Partiraient : le moment, ce qui en dépend et {len(fichiers)} fichier(s).")
    if not appliquer:
        return
    executer(f"delete from public.souvenirs where id = {v}::uuid;")
    print("Moment retiré.")
    stockage.ADRESSE, stockage.CLE = stockage.acces_stockage()
    restes = 0
    for bucket, chemin in fichiers:
        try:
            stockage.requete("DELETE", bucket, chemin)
        except RuntimeError as e:
            # Une miniature qui n'existe pas (photo d'avant 2026-12-17).
            if not chemin.endswith(SUFFIXE_VIGNETTE):
                restes += 1
                print(f"  fichier resté : {bucket}/{chemin} ({e})")
    print(f"Fichiers retirés ({restes} resté(s), illisibles sans le moment).")


def compte_admin(id_compte: str, corps: dict) -> None:
    """Change un compte par l'API d'administration de Supabase Auth (la
    clé de service, demandée à la CLI, ne quitte pas la mémoire)."""
    adresse_stockage, cle = stockage.acces_stockage()
    adresse = adresse_stockage.replace("/storage/v1/object", f"/auth/v1/admin/users/{id_compte}")
    requete = urllib.request.Request(
        adresse, data=json.dumps(corps).encode(), method="PUT",
        headers={"Authorization": f"Bearer {cle}", "apikey": cle,
                 "Content-Type": "application/json"},
    )
    with urllib.request.urlopen(requete, timeout=60) as reponse:
        reponse.read()


def suspendre(valeur: str, jours: int | None, appliquer: bool) -> None:
    t = un_seul(valeur, ("compte",))
    montrer(t)
    print(f"Suspension : {f'{jours} jour(s)' if jours else 'sans fin'}.")
    if not appliquer:
        return
    # Un compte suspendu ne se connecte plus et son jeton ne se renouvelle
    # plus : il sort au plus tard une heure après.
    compte_admin(t["id"], {"ban_duration": f"{jours * 24}h" if jours else "876000h"})
    print("Compte suspendu.")


def retablir(valeur: str, appliquer: bool) -> None:
    t = un_seul(valeur, ("compte",))
    montrer(t)
    if not appliquer:
        print("La suspension serait levée.")
        return
    compte_admin(t["id"], {"ban_duration": "none"})
    print("Suspension levée.")


def main() -> None:
    args = sys.argv[1:]
    appliquer = "--appliquer" in args
    jours = None
    if "--jours" in args:
        i = args.index("--jours")
        jours = int(args[i + 1])
        del args[i:i + 2]
    args = [a for a in args if a != "--appliquer"]
    if len(args) != 2 or args[0] not in ("voir", "retirer", "suspendre", "retablir"):
        sys.exit(__doc__)
    action, valeur = args
    if action == "voir":
        trouves = quoi(valeur)
        if not trouves:
            print("Rien sous cet identifiant ou ce pseudo.")
        for t in trouves:
            montrer(t)
    elif action == "retirer":
        retirer(valeur, appliquer)
    elif action == "suspendre":
        suspendre(valeur, jours, appliquer)
    else:
        retablir(valeur, appliquer)
    if action != "voir" and not appliquer:
        print("Essai : rien n'a changé. Relancer avec --appliquer pour le faire.")


if __name__ == "__main__":
    main()
