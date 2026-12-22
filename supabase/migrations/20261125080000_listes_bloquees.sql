-- ============================================================
--  Bloquer ferme aussi les listes
-- ============================================================
--  Un compte bloqué voyait encore les listes publiques de l'autre (et
--  leurs restaurants), et pouvait les enregistrer. `peut_voir_liste`
--  est la source unique de leur visibilité : le blocage, dans un sens ou
--  dans l'autre, y entre comme dans `peut_voir_souvenir`.
--
--  Dernière version : 20261117010000_listes.sql, avec le blocage en plus.
--  Toujours security definer (elle relit `listes` pour sa propre policy).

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
