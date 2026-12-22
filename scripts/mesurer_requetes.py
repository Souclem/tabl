#!/usr/bin/env python3
"""Mesure, sur la vraie base et en lecture seule, les requêtes de l'app :
leur durée, ce qu'elles lisent et le poids de leur réponse, pour le compte
qui suit le plus de monde, connecté comme lui (sa RLS, ses droits).

  python3 scripts/mesurer_requetes.py            # tout
  python3 scripts/mesurer_requetes.py carte      # celles dont le nom contient « carte »
  python3 scripts/mesurer_requetes.py carte plan # et le détail de leur plan

À relancer après chaque changement d'une fonction SQL. Une fonction se
mesure par son appel, jamais par son contenu recopié avec des valeurs :
Postgres prépare une fonction sans connaître ses paramètres, et son plan
n'a rien à voir (la carte : 60 ms recopiée, 2,5 s appelée, 2026-12-17).

Rien n'est écrit : chaque requête part dans une transaction en lecture seule.
"""
from __future__ import annotations

import re
import statistics
import sys

from supabase_cli import lignes

LENT_MS = 150
LOURD_KO = 300

MONDE = "-90, -180, 90, 180"
LIEGE = "50.6, 5.5, 50.7, 5.65"

# Ce dont les requêtes ont besoin, lu une fois.
REPERES = """
with moi as (
  select a.suiveur_id as id from public.abonnements a where a.statut = 'accepte'
  group by 1 order by count(*) desc, 1 limit 1
), visites as (
  select s.restaurant_id, count(*) as n from public.souvenirs s
  join public.restaurants r on r.id = s.restaurant_id and r.source = public.source_active()
  where s.statut = 'publie' and not r.prive group by 1 order by 2 desc, 1
), suivi as (
  select a.suivi_id as id from public.abonnements a, moi
  where a.suiveur_id = moi.id and a.statut = 'accepte'
  order by (select count(*) from public.souvenirs s where s.auteur_id = a.suivi_id) desc, 1 limit 1
)
select (select id from moi)::text as moi,
       (select id from suivi)::text as proche,
       (select restaurant_id from visites limit 1)::text as resto,
       (select array_agg(restaurant_id)::text from (select restaurant_id from visites limit 40) v) as restos,
       (select array_agg(id)::text from (
          select s.id from public.souvenirs s
          join public.restaurants r on r.id = s.restaurant_id and r.source = public.source_active()
          where s.statut = 'publie' and s.auteur_id in (
            select suivi_id from public.abonnements, moi where suiveur_id = moi.id and statut = 'accepte')
          order by s.cree_le desc limit 50) x) as moments,
       (select array_agg(photo_url)::text from (
          select s.photo_url from public.souvenirs s
          where s.statut = 'publie' and s.photo_url is not null and s.auteur_id in (
            select suivi_id from public.abonnements, moi where suiveur_id = moi.id and statut = 'accepte')
          order by s.cree_le desc limit 50) x) as photos,
       (select string_agg(suivi_id::text, ',') from public.abonnements, moi
          where suiveur_id = moi.id and statut = 'accepte') as suivis;
"""

MOMENT = (
    "s.id, s.auteur_id, s.photo_url, s.legende, s.emotion, s.moment, s.date_visite, s.cree_le, "
    "s.notes, s.visibilite, s.est_souvenir, s.jour_connu, "
    "(select to_json(r) from (select nom, ville, categories, prive, genre, hote_id from public.restaurants where id = s.restaurant_id) r) as resto, "
    "(select to_json(p) from (select pseudo, photo_url from public.profils where id = s.auteur_id) p) as auteur"
)


def requetes(v: dict) -> dict[str, str]:
    return {
        "carte, Amis": f"select * from public.lieux_carte({MONDE}, p_limite => 5000, p_mode => 'cercle')",
        "carte, Moi": f"select * from public.lieux_carte({MONDE}, p_limite => 5000, p_mode => 'moi')",
        "carte, envies": f"select * from public.lieux_carte({MONDE}, p_limite => 5000, p_mode => 'envies')",
        "carte, un proche": f"select * from public.lieux_carte({MONDE}, p_limite => 5000, p_personne => '{v['proche']}')",
        "carte, une liste": f"select * from public.lieux_carte({MONDE}, p_limite => 5000, p_restaurants => '{v['restos']}')",
        "carte, réseau étendu à Liège": f"select * from public.lieux_reseau_etendu({LIEGE}, null, 150)",
        "carte, réseau étendu monde": f"select * from public.lieux_reseau_etendu({MONDE}, null, 150)",
        "cloche": "select public.nombre_de_nouveautes(array['reaction', 'commentaire', 'reponse', 'nouvel_abonne'])",
        "notifications, l'écran": "select * from public.mes_notifications()",
        "Fil": "select id, auteur_id, legende, emotion, date_visite, cree_le from public.fil_du_reseau(50)",
        # Signer des photos : la policy du stockage vérifie chacune.
        "Fil, ses photos": f"select name from storage.objects where bucket_id = 'souvenirs' and name collate \"C\" = any ('{v['photos']}'::text[])",
        "Fil, réactions": f"select r.souvenir_id, r.profil_id, r.emoji, r.cree_le, p.pseudo, p.photo_url from public.reactions r join public.profils p on p.id = r.profil_id where r.souvenir_id = any ('{v['moments']}') order by r.cree_le desc",
        "Fil, commentaires": f"select c.id, c.souvenir_id, c.texte, c.cree_le, c.auteur_id, c.parent_id, p.pseudo, p.photo_url from public.commentaires c join public.profils p on p.id = c.auteur_id where c.souvenir_id = any ('{v['moments']}')",
        "Fil, identifiés": f"select t.souvenir_id, t.profil_id, p.pseudo, p.photo_url from public.souvenirs_amis_tagues t join public.profils p on p.id = t.profil_id where t.souvenir_id = any ('{v['moments']}')",
        "Fil, rangs de visite": f"select id, auteur_id, restaurant_id, date_visite, cree_le from public.souvenirs where statut = 'publie' and (auteur_id, restaurant_id) in (select auteur_id, restaurant_id from public.souvenirs where id = any ('{v['moments']}')) order by date_visite desc limit 1000",
        "Fil, suggestions": "select * from public.suggestions_amis()",
        "profil, compteurs": f"select * from public.compteurs_profil('{v['proche']}')",
        "profil, moments": f"select {MOMENT} from public.souvenirs s where s.statut = 'publie' and s.auteur_id = '{v['proche']}' order by s.cree_le desc limit 50",
        "profil, mes moments": f"select {MOMENT} from public.souvenirs s where s.statut = 'publie' and s.auteur_id = '{v['moi']}' order by s.cree_le desc limit 50",
        "profil, visites": f"select s.date_visite, s.restaurant_id, r.nom, r.ville, r.categories, r.latitude, r.longitude, r.prive from public.souvenirs s left join public.restaurants r on r.id = s.restaurant_id where s.statut = 'publie' and s.auteur_id = '{v['proche']}' order by s.date_visite desc limit 1000",
        "profil, tags": f"select * from public.moments_ou_tague('{v['moi']}')",
        "fiche, classement": f"select * from public.classement_restaurant('{v['resto']}')",
        "fiche, découverte": f"select * from public.decouverte_restaurant('{v['resto']}')",
        "fiche, infos": f"select * from public.infos_du_restaurant('{v['resto']}')",
        "fiche, réseau étendu": f"select * from public.moments_reseau_etendu('{v['resto']}')",
        "fiche, moments du réseau": f"select {MOMENT} from public.souvenirs s where s.statut = 'publie' and s.restaurant_id = '{v['resto']}' and (s.auteur_id = any (string_to_array('{v['moi']},{v['suivis']}', ',')::uuid[]) or s.visibilite = 'seulement') order by s.cree_le desc limit 1000",
        "badges des abonnements": "select * from public.restaurants_de_mes_abonnements()",
        "liste, adresses": f"select * from public.adresses_de_liste('{v['moi']}', '{v['restos']}')",
        "abonnés et abonnements": f"select a.suiveur_id, a.suivi_id, p.pseudo, p.photo_url, q.pseudo, q.photo_url from public.abonnements a join public.profils p on p.id = a.suiveur_id join public.profils q on q.id = a.suivi_id where a.statut = 'accepte' and (a.suiveur_id = '{v['moi']}' or a.suivi_id = '{v['moi']}')",
        "recherche d'un lieu": "select * from public.rechercher_lieux('pizza', 50.64, 5.57)",
        "lieux autour de moi": "select * from public.lieux_proches(50.64, 5.57)",
        "carte d'« Où et quand »": f"select * from public.lieux_zone({LIEGE}, 13)",
        "recherche d'une personne": "select id, pseudo, photo_url from public.profils where pseudo ilike '%mar%' limit 20",
    }


def connecte(moi: str) -> str:
    return (
        "begin read only; set local statement_timeout = '60s';\n"
        f"select set_config('request.jwt.claim.sub', '{moi}', true), "
        f"set_config('request.jwt.claims', '{{\"sub\":\"{moi}\",\"role\":\"authenticated\"}}', true);\n"
        "set local role authenticated;\n"
    )


def plan(avant: str, sql: str) -> list[str]:
    return [str(x) for l in lignes(f"{avant}explain (analyze, buffers) {sql};") for x in l.values()]


def main() -> None:
    filtre = sys.argv[1].lower() if len(sys.argv) > 1 else ""
    detail = len(sys.argv) > 2 and sys.argv[2] == "plan"
    reperes = lignes(REPERES)[0]
    avant = connecte(reperes["moi"])
    print(f"{'':34}{'ms':>7}{'pages':>9}{'lignes':>8}{'Ko':>7}")
    total = 0.0
    for nom, sql in requetes(reperes).items():
        if filtre not in nom.lower():
            continue
        durees, pages, texte = [], 0, []
        for _ in range(3):
            texte = plan(avant, sql)
            durees += [float(m.group(1)) for t in texte if (m := re.match(r"Execution Time: ([\d.]+)", t))]
            lues = next((re.search(r"shared hit=(\d+)(?: read=(\d+))?", t) for t in texte if "shared hit=" in t), None)
            pages = sum(int(g or 0) for g in lues.groups()) if lues else 0
        poids = lignes(f"{avant}select count(*)::int as n, coalesce(sum(octet_length(row_to_json(x)::text)), 0)::int / 1024 as ko from ({sql}) x;")[0]
        ms = statistics.median(durees)
        total += ms
        signe = "  ← lent" if ms > LENT_MS else "  ← lourd" if poids["ko"] > LOURD_KO else ""
        print(f"{nom:34}{ms:7.0f}{pages:9}{poids['n']:8}{poids['ko']:7}{signe}", flush=True)
        if detail:
            print("\n".join("    " + t[:200] for t in texte))
    print(f"{'total':34}{total:7.0f}")


if __name__ == "__main__":
    main()
