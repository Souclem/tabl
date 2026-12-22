-- ============================================================
--  Hygiène des droits
-- ============================================================
--  1. Un sondage de dates ne se lit qu'entre membres de la Table.
--  2. Les fonctions security definer ne s'exécutent plus sans compte.
--  3. Ni anon ni authenticated n'ont les droits d'administration des
--     tables (TRUNCATE, REFERENCES, TRIGGER, MAINTAIN), aujourd'hui comme
--     pour les tables à venir.
--  4. L'heure où chacun a ouvert ses notifications se lit par une
--     fonction qui ne rend que la sienne. La colonne sera retirée aux
--     autres quand plus aucune version installée ne la lira directement.

-- ------------------------------------------------------------
-- 1. Sondages de dates : entre membres
-- ------------------------------------------------------------
-- Repris de 20260917020000 ; seule la condition sur l'appelant s'ajoute.

create or replace function public.progression_disponibilite(p_proposition_id uuid)
returns table (soumis integer, eligibles integer)
language sql
stable
security definer
set search_path = public
as $$
  with eligibles as (
    select i.profil_id
    from public.interets_proposition i
    join public.table_propositions p on p.id = i.proposition_id
    join public.membres_table m
      on m.table_id = p.table_id and m.profil_id = i.profil_id and m.statut = 'active'
    where i.proposition_id = p_proposition_id and i.interet = 'go'
  )
  select
    (
      select count(*)::int from public.disponibilites_soumises ds
      where ds.proposition_id = p_proposition_id and ds.profil_id in (select profil_id from eligibles)
    ) as soumis,
    (select count(*)::int from eligibles) as eligibles
  where exists (
    select 1 from public.table_propositions p
    where p.id = p_proposition_id and public.est_membre_table(p.table_id)
  );
$$;

create or replace function public.resultats_disponibilite(p_proposition_id uuid)
returns table (date_candidate_id uuid, date_locale date, disponibles integer, eligibles integer)
language sql
stable
security definer
set search_path = public
as $$
  with eligibles as (
    select i.profil_id
    from public.interets_proposition i
    join public.table_propositions p on p.id = i.proposition_id
    join public.membres_table m
      on m.table_id = p.table_id and m.profil_id = i.profil_id and m.statut = 'active'
    where i.proposition_id = p_proposition_id and i.interet = 'go'
  )
  select
    d.id,
    d.date_locale,
    (
      select count(*)::int from public.disponibilites_proposition dp
      where dp.date_candidate_id = d.id and dp.profil_id in (select profil_id from eligibles)
    ) as disponibles,
    (select count(*)::int from eligibles) as eligibles
  from public.dates_candidates_proposition d
  where d.proposition_id = p_proposition_id
    and exists (
      select 1 from public.table_propositions p
      where p.id = p_proposition_id and public.est_membre_table(p.table_id)
    )
  order by d.date_locale;
$$;

-- ------------------------------------------------------------
-- 2. Fonctions security definer : pas sans compte
-- ------------------------------------------------------------
-- service_role garde l'accès qu'il avait (par public).

revoke execute on function
  public.comptes_reseau_etendu(uuid[]),
  public.est_admin_actif_table(uuid),
  public.est_commentaire_racine(uuid, uuid),
  public.est_membre_table(uuid),
  public.lieu_personnel_visible(uuid),
  public.peut_gerer_proposition(uuid),
  public.peut_voir_souvenir(uuid),
  public.progression_disponibilite(uuid),
  public.resultats_disponibilite(uuid),
  public.suggestions_amis()
from public, anon;

grant execute on function
  public.comptes_reseau_etendu(uuid[]),
  public.est_admin_actif_table(uuid),
  public.est_commentaire_racine(uuid, uuid),
  public.est_membre_table(uuid),
  public.lieu_personnel_visible(uuid),
  public.peut_gerer_proposition(uuid),
  public.peut_voir_souvenir(uuid),
  public.progression_disponibilite(uuid),
  public.resultats_disponibilite(uuid),
  public.suggestions_amis()
to authenticated, service_role;

-- ------------------------------------------------------------
-- 3. Droits d'administration des tables
-- ------------------------------------------------------------
-- Inaccessibles par l'API, mais rien ne les justifie. Les privilèges
-- par défaut de postgres les donnaient à chaque nouvelle table.

revoke truncate, references, trigger, maintain
  on all tables in schema public from anon, authenticated;

alter default privileges for role postgres in schema public
  revoke truncate, references, trigger, maintain on tables from anon, authenticated;

-- ------------------------------------------------------------
-- 4. Mes notifications vues le…
-- ------------------------------------------------------------

create function public.mes_notifications_vues_le()
returns timestamptz
language sql
stable
security definer
set search_path = public
as $$
  select notifications_vues_le from public.profils where id = auth.uid();
$$;

revoke execute on function public.mes_notifications_vues_le() from public, anon;
grant execute on function public.mes_notifications_vues_le() to authenticated;
