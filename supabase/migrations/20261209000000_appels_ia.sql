-- ============================================================
--  L'IA en dernier recours : compter ses appels
-- ============================================================
--  Quand les règles de l'app ne retrouvent pas le restaurant d'une
--  publication partagée, la fonction Edge `identifier-restaurant` le
--  demande à Claude (docs/decisions.md, « Partager une publication vers
--  Tabl »). Chaque appel se paie : la fonction refuse au-delà de trente
--  par compte sur vingt-quatre heures, en comptant ici.
--
--  Réservée à la fonction (service role) : ni l'app ni personne d'autre
--  n'y lit ni n'y écrit. Une ligne par appel, sans rien de la
--  publication.
-- ============================================================

create table public.appels_ia (
  id uuid primary key default gen_random_uuid(),
  profil_id uuid not null references public.profils (id) on delete cascade,
  cree_le timestamptz not null default now()
);

-- Compter les appels d'un compte depuis hier.
create index appels_ia_profil_cree_le on public.appels_ia (profil_id, cree_le);

alter table public.appels_ia enable row level security;
revoke all on public.appels_ia from public, anon, authenticated;

-- Exactement ce que la fonction lit et écrit.
grant select (profil_id, cree_le) on public.appels_ia to service_role;
grant insert (profil_id) on public.appels_ia to service_role;
