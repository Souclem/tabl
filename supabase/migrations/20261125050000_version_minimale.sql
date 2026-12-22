-- ============================================================
--  Version minimale de l'app
-- ============================================================
--  Une version installée trop ancienne (une faille corrigée depuis, une
--  base qui a changé) doit pouvoir être mise à jour d'office : l'app lit
--  cette ligne au lancement et à chaque retour au premier plan, et se
--  bloque sur un écran « Mettez Tabl à jour » tant que son numéro de
--  build (le `+N` de `version:` dans le pubspec) est plus petit.
--
--  Lisible sans compte : une version trop ancienne se bloque même
--  déconnectée. Personne ne l'écrit depuis l'app ; le propriétaire la
--  relève à la main, une fois le nouveau build disponible.

create table public.version_app (
  id boolean primary key default true
    constraint version_app_une_seule_ligne check (id),
  build_minimal integer not null default 0
    constraint version_app_build_minimal_positif check (build_minimal >= 0),
  -- Où se trouve la mise à jour : App Store ou TestFlight, Play Store.
  lien_ios text
    constraint version_app_lien_ios_longueur check (char_length(lien_ios) <= 300),
  lien_android text
    constraint version_app_lien_android_longueur check (char_length(lien_android) <= 300),
  maj_le timestamptz not null default now()
);

insert into public.version_app default values;

alter table public.version_app enable row level security;

grant select on public.version_app to anon, authenticated;

create policy "tout le monde lit la version minimale"
  on public.version_app for select
  to anon, authenticated
  using (true);
