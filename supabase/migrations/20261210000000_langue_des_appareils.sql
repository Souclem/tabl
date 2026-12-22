-- ============================================================
--  La langue de chaque téléphone
--
--  L'app se traduit (lib/l10n) : la fonction `notifier` écrit chaque
--  notification dans la langue de l'app sur le téléphone qui la reçoit.
--  Une app d'avant la traduction ne la donne pas : `null`, le français.
-- ============================================================

alter table public.appareils
  add column langue text
  constraint appareils_langue_longueur check (char_length(langue) <= 8);

-- La fonction `notifier` la lit avec le jeton.
grant select (langue) on public.appareils to service_role;

-- Repartie de la dernière version (20261027050000_notifications_systeme),
-- une langue en plus. Sans elle (une app d'avant), celle déjà connue
-- reste. Le même nom : une app installée l'appelle toujours avec deux
-- valeurs.
drop function public.enregistrer_appareil(text, text);

create function public.enregistrer_appareil(
  p_jeton text,
  p_plateforme text,
  p_langue text default null
)
returns void
language sql
volatile
security definer
set search_path = public
as $$
  insert into public.appareils (jeton, profil_id, plateforme, langue)
  select p_jeton, auth.uid(), p_plateforme, p_langue
  where auth.uid() is not null
  on conflict (jeton) do update
    set profil_id = excluded.profil_id,
        plateforme = excluded.plateforme,
        langue = coalesce(excluded.langue, public.appareils.langue),
        vu_le = now();
$$;

revoke execute on function public.enregistrer_appareil(text, text, text)
  from public, anon;
grant execute on function public.enregistrer_appareil(text, text, text)
  to authenticated;
