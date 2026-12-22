-- ============================================================
--  Les listes par ville et par cuisine, modifiables (2026-12-12)
-- ============================================================
--  Une liste par ville ou par cuisine se remplit seule, par sa règle
--  (mes restaurants de Liège, mes italiens). Dès que son auteur la touche
--  (ajouter, retirer, ranger, ses photos, qui la voit, la supprimer), elle
--  devient une ligne de `listes` qui garde sa règle :
--  - ses restaurants (`listes_restaurants`), dans leur ordre : ceux de la
--    règle quand elle a été rangée, et ceux ajoutés à la main ; un
--    nouveau restaurant de la règle s'y ajoute tout seul (l'app) ;
--  - ses restaurants retirés (`listes_retraits`) : ils n'y reviennent
--    pas, même après une nouvelle visite, tant qu'on ne les remet pas ;
--  - supprimée (`supprimee_le`) : plus montrée, on la retrouve dans
--    « Listes supprimées » ; privée (`publique`, comme toute liste).
--  Les autres ne voient d'une liste privée ou supprimée que sa règle
--  (`listes_masquees`) : de quoi ne pas la recalculer à sa place.
-- ============================================================

alter table public.listes
  add column regle text,
  add column regle_valeur text,
  add column supprimee_le timestamptz,
  add constraint listes_regle_longueur check (char_length(regle) <= 20),
  add constraint listes_regle_connue
    check (regle is null or regle in ('ville', 'cuisine')),
  add constraint listes_regle_complete
    check ((regle is null) = (regle_valeur is null)),
  add constraint listes_regle_valeur_longueur
    check (char_length(regle_valeur) <= 120),
  -- Une liste faite maison se supprime pour de bon, comme avant.
  add constraint listes_supprimee_avec_regle
    check (supprimee_le is null or regle is not null);

-- Une seule liste par règle et par auteur.
create unique index listes_une_par_regle
  on public.listes (auteur_id, regle, regle_valeur)
  where regle is not null;

-- La règle ne change jamais ; supprimer ou rétablir, oui (son auteur
-- seul : policy « modifier sa liste »).
grant update (supprimee_le) on public.listes to authenticated;

-- ------------------------------------------------------------
--  Qui voit une liste : plus une liste supprimée, sauf son auteur
--  (dernière version : 20261125080000_listes_bloquees.sql, toujours
--  security definer).
-- ------------------------------------------------------------

create or replace function public.peut_voir_liste(p_liste_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.listes l
    where l.id = p_liste_id
      and (
        l.auteur_id = auth.uid()
        or (
          l.publique
          and l.supprimee_le is null
          -- Un blocage, dans un sens ou dans l'autre, ferme tout.
          and not public.bloque_avec(l.auteur_id)
          and (
            public.abonnement_accepte(l.auteur_id)
            or exists (
              select 1 from public.profils p
              where p.id = l.auteur_id and not p.est_prive
            )
          )
        )
      )
  );
$$;
revoke execute on function public.peut_voir_liste(uuid) from public, anon;
grant execute on function public.peut_voir_liste(uuid) to authenticated;

-- Son auteur voit sa liste sans relire la table : à sa création, la
-- ligne qu'il vient d'écrire n'existe pas encore pour `peut_voir_liste`,
-- et l'app qui demande son `id` en retour était refusée (« new row
-- violates row-level security policy ») — aucune liste n'avait jamais
-- été créée.
drop policy "voir une liste" on public.listes;
create policy "voir une liste"
  on public.listes for select
  to authenticated
  using (auteur_id = auth.uid() or public.peut_voir_liste(id));

-- ------------------------------------------------------------
--  Les restaurants retirés d'une liste par règle
-- ------------------------------------------------------------

-- Sa propre clé `id` (règle des tables de liaison, docs/regles.md).
create table public.listes_retraits (
  id uuid primary key default gen_random_uuid(),
  liste_id uuid not null references public.listes (id) on delete cascade,
  restaurant_id uuid not null
    references public.restaurants (id) on delete cascade,
  cree_le timestamptz not null default now(),
  constraint listes_retraits_unique unique (liste_id, restaurant_id)
);

create index listes_retraits_restaurant
  on public.listes_retraits (restaurant_id);

alter table public.listes_retraits enable row level security;
grant select, insert, delete on public.listes_retraits to authenticated;

-- Ceux qui voient la liste voient ce qu'elle a retiré : sinon ils le
-- remettraient en la recalculant.
create policy "voir les retraits d'une liste"
  on public.listes_retraits for select
  to authenticated
  using (public.peut_voir_liste(liste_id));

-- Seulement d'une liste par règle (une liste faite maison retire pour de
-- bon).
create policy "retirer de sa liste par regle"
  on public.listes_retraits for insert
  to authenticated
  with check (
    public.est_auteur_liste(liste_id)
    and exists (
      select 1 from public.listes l
      where l.id = liste_id and l.regle is not null
    )
  );

create policy "remettre dans sa liste"
  on public.listes_retraits for delete
  to authenticated
  using (public.est_auteur_liste(liste_id));

create policy "un seul annuaire a la fois"
  on public.listes_retraits
  as restrictive for all
  to authenticated
  using (public.restaurant_de_l_annuaire(restaurant_id))
  with check (public.restaurant_de_l_annuaire(restaurant_id));

-- ------------------------------------------------------------
--  Les règles des listes privées ou supprimées d'un profil, pour ceux qui
--  voient ses moments (la liste, eux, ne la voient pas)
-- ------------------------------------------------------------

create or replace function public.listes_masquees(p_auteur uuid)
returns table (regle text, regle_valeur text)
language sql
stable
security definer
set search_path = public
as $$
  select l.regle, l.regle_valeur
  from public.listes l
  where l.auteur_id = p_auteur
    and l.regle is not null
    and (not l.publique or l.supprimee_le is not null)
    and (
      p_auteur = auth.uid()
      or (
        not public.bloque_avec(p_auteur)
        and (
          public.abonnement_accepte(p_auteur)
          or exists (
            select 1 from public.profils p
            where p.id = p_auteur and not p.est_prive
          )
        )
      )
    );
$$;
revoke execute on function public.listes_masquees(uuid) from public, anon;
grant execute on function public.listes_masquees(uuid) to authenticated;
