-- ============================================================
--  Les listes de restaurants d'un profil (onglet Listes)
-- ============================================================
--  Une liste réunit des restaurants où son auteur est allé, dans l'ordre
--  qu'il choisit. Elle est privée (son auteur seul la voit) ou publique :
--  alors elle suit la confidentialité du profil, comme un moment « Tout le
--  monde » — abonnés acceptés si le profil est privé, tout le monde sinon.
--  On peut enregistrer la liste publique d'un autre.
--
--  Jamais un lieu personnel (chez moi, chez quelqu'un) dans une liste : il
--  n'a pas d'adresse et sa visibilité est la sienne.
-- ============================================================

create table public.listes (
  id uuid primary key default gen_random_uuid(),
  auteur_id uuid not null references public.profils (id) on delete cascade,
  nom text not null,
  description text,
  publique boolean not null default false,
  cree_le timestamptz not null default now(),
  modifiee_le timestamptz not null default now(),
  constraint listes_nom_valide check (length(btrim(nom)) between 1 and 80),
  constraint listes_description_valide
    check (description is null or length(description) <= 300)
);

create index listes_par_auteur on public.listes (auteur_id, cree_le desc);

-- Sa propre clé `id` (règle des tables de liaison, docs/regles.md).
create table public.listes_restaurants (
  id uuid primary key default gen_random_uuid(),
  liste_id uuid not null references public.listes (id) on delete cascade,
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  rang integer not null default 0,
  ajoute_le timestamptz not null default now(),
  constraint listes_restaurants_unique unique (liste_id, restaurant_id)
);

create table public.listes_enregistrees (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid not null references public.profils (id) on delete cascade,
  liste_id uuid not null references public.listes (id) on delete cascade,
  enregistree_le timestamptz not null default now(),
  constraint listes_enregistrees_unique unique (profil_id, liste_id)
);

create index listes_enregistrees_par_liste on public.listes_enregistrees (liste_id);

-- ------------------------------------------------------------
--  Qui voit une liste, qui la modifie (security definer : une policy ne
--  relit jamais sa propre table, docs/regles.md)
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

create or replace function public.est_auteur_liste(p_liste_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.listes l
    where l.id = p_liste_id and l.auteur_id = auth.uid()
  );
$$;

revoke execute on function public.peut_voir_liste(uuid) from public;
revoke execute on function public.est_auteur_liste(uuid) from public;
grant execute on function public.peut_voir_liste(uuid) to authenticated;
grant execute on function public.est_auteur_liste(uuid) to authenticated;

-- ------------------------------------------------------------
--  listes
-- ------------------------------------------------------------

alter table public.listes enable row level security;
grant select, insert, update, delete on public.listes to authenticated;

create policy "voir une liste"
  on public.listes for select
  to authenticated
  using (public.peut_voir_liste(id));

create policy "creer sa liste"
  on public.listes for insert
  to authenticated
  with check (auteur_id = auth.uid());

create policy "modifier sa liste"
  on public.listes for update
  to authenticated
  using (auteur_id = auth.uid())
  with check (auteur_id = auth.uid());

create policy "supprimer sa liste"
  on public.listes for delete
  to authenticated
  using (auteur_id = auth.uid());

-- ------------------------------------------------------------
--  listes_restaurants
-- ------------------------------------------------------------

alter table public.listes_restaurants enable row level security;
grant select, insert, update, delete on public.listes_restaurants to authenticated;

create policy "voir les restaurants d'une liste"
  on public.listes_restaurants for select
  to authenticated
  using (public.peut_voir_liste(liste_id));

create policy "ajouter a sa liste"
  on public.listes_restaurants for insert
  to authenticated
  with check (
    public.est_auteur_liste(liste_id)
    and not exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.prive
    )
  );

create policy "ranger sa liste"
  on public.listes_restaurants for update
  to authenticated
  using (public.est_auteur_liste(liste_id))
  with check (
    public.est_auteur_liste(liste_id)
    and not exists (
      select 1 from public.restaurants r
      where r.id = restaurant_id and r.prive
    )
  );

create policy "retirer de sa liste"
  on public.listes_restaurants for delete
  to authenticated
  using (public.est_auteur_liste(liste_id));

-- ------------------------------------------------------------
--  listes_enregistrees
-- ------------------------------------------------------------

alter table public.listes_enregistrees enable row level security;
grant select, insert, delete on public.listes_enregistrees to authenticated;

create policy "voir ses listes enregistrees"
  on public.listes_enregistrees for select
  to authenticated
  using (profil_id = auth.uid());

-- Seulement une liste qu'on voit, et pas la sienne.
create policy "enregistrer une liste"
  on public.listes_enregistrees for insert
  to authenticated
  with check (
    profil_id = auth.uid()
    and public.peut_voir_liste(liste_id)
    and not public.est_auteur_liste(liste_id)
  );

create policy "oublier une liste"
  on public.listes_enregistrees for delete
  to authenticated
  using (profil_id = auth.uid());
