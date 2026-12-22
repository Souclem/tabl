-- ============================================================
--  Les badges de la fiche d'un restaurant (« Mieux noté », « On y
--  revient »), choisis par le propriétaire du projet (2026-12-02,
--  maquette « Tabl · Découvert par ») : ils se calculent pour celui qui
--  regarde, parmi les restaurants où ses abonnements sont allés. Deux
--  personnes ne voient donc pas les mêmes badges sur la même fiche.
--
--  Cette fonction ne rend que les chiffres de chaque restaurant ; l'app
--  en tire les badges (la note d'un ressenti, les seuils et les rangs
--  vivent dans `services/carte/fiche_restaurant.dart`).
--
--  Seulement les moments de mes abonnements (acceptés) que je peux voir
--  (`peut_voir_souvenir`, qui écarte aussi les comptes bloqués) : jamais
--  un souvenir (`est_souvenir`, un repas ajouté après coup : ce serait de
--  la triche), jamais un lieu personnel, jamais mes propres moments.
--
--  Par restaurant : combien de mes abonnements y sont allés (`venus`),
--  combien y sont allés au moins deux fois (`revenus`), et le ressenti de
--  chaque moment (`ressentis`, un émoji par moment qui en a un).
-- ============================================================

create or replace function public.restaurants_de_mes_abonnements()
returns table (
  restaurant uuid,
  venus integer,
  revenus integer,
  ressentis text[]
)
language sql
stable
security definer
set search_path = public
as $$
  with suivis as materialized (
    select a.suivi_id as id
    from public.abonnements a
    where a.suiveur_id = auth.uid()
      and a.statut = 'accepte'
  ),
  -- Les moments de mes abonnements seuls, avant tout appel à
  -- `peut_voir_souvenir` (voir docs/regles.md).
  candidats as materialized (
    select s.id, s.auteur_id, s.restaurant_id, s.emotion
    from public.souvenirs s
    join public.restaurants r on r.id = s.restaurant_id
    where s.auteur_id in (select id from suivis)
      and s.statut = 'publie'
      and not s.est_souvenir
      and not r.prive
  ),
  vus as materialized (
    select c.* from candidats c
    where public.peut_voir_souvenir(c.id)
  ),
  par_auteur as (
    select v.restaurant_id, v.auteur_id, count(*) as fois
    from vus v
    group by v.restaurant_id, v.auteur_id
  ),
  par_restaurant as (
    select
      p.restaurant_id,
      count(*)::int as venus,
      (count(*) filter (where p.fois >= 2))::int as revenus
    from par_auteur p
    group by p.restaurant_id
  )
  select
    pr.restaurant_id,
    pr.venus,
    pr.revenus,
    coalesce(
      (
        select array_agg(v.emotion order by v.id)
        from vus v
        where v.restaurant_id = pr.restaurant_id and v.emotion is not null
      ),
      '{}'
    )
  from par_restaurant pr
$$;

revoke execute on function public.restaurants_de_mes_abonnements() from public, anon;
grant execute on function public.restaurants_de_mes_abonnements() to authenticated;
