-- ============================================================
--  Les réglages d'un compte : sa langue
--
--  La langue choisie dans les Réglages suit le compte : on la retrouve
--  sur un autre téléphone. `null` ou pas de ligne : celle du téléphone.
--
--  Une table à part, pas une colonne de `profils` : tout le monde lit
--  `profils`, et un réglage ne regarde que son propriétaire.
--
--  `appareils.langue` reste ce que chaque téléphone parle vraiment : la
--  fonction `notifier` écrit dans cette langue-là.
-- ============================================================

create table public.preferences (
  profil_id uuid primary key references public.profils (id) on delete cascade,
  langue text
    constraint preferences_langue_longueur check (char_length(langue) <= 8)
);

comment on table public.preferences is
  'Les réglages d''un compte, lus et écrits par lui seul : une ligne au plus.';

alter table public.preferences enable row level security;

create policy "lire ses preferences"
  on public.preferences for select to authenticated
  using (profil_id = (select auth.uid()));

create policy "creer ses preferences"
  on public.preferences for insert to authenticated
  with check (profil_id = (select auth.uid()));

create policy "changer ses preferences"
  on public.preferences for update to authenticated
  using (profil_id = (select auth.uid()))
  with check (profil_id = (select auth.uid()));

-- `profil_id` compris : l'app écrit d'un seul geste, que la ligne existe
-- ou non (`upsert`), et PostgREST y remet toutes les colonnes. La policy
-- empêche de la donner à quelqu'un d'autre. Pas de `delete` : revenir à
-- la langue du téléphone, c'est `null`.
revoke all on public.preferences from anon, authenticated;
grant select, insert, update on public.preferences to authenticated;
