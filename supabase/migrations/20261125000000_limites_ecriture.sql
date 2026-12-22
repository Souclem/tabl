-- ============================================================
--  Limites d'écriture : personne ne peut écrire sans fin
-- ============================================================
--  Chaque table où l'app écrit au nom d'un utilisateur, et qui coûte
--  (stockage, notifications envoyées à d'autres), reçoit une policy
--  restrictive : au-delà d'un nombre de lignes récentes, bien au-dessus
--  d'un usage réel, l'insertion est refusée (42501), comme par une policy
--  ordinaire. Les fonctions Edge (service_role) et les scripts n'y sont
--  pas soumis.
--
--  Une policy ne relit jamais sa propre table (42P17) : le compte passe
--  par `ecriture_permise`, en security definer. Elle est volatile : dans
--  un envoi de plusieurs lignes d'un coup, chaque ligne voit celles déjà
--  écrites, et le lot entier ne passe pas sous la limite.
--
--  `cree_le` est écrit par la base (default now()) : une ligne qui arrive
--  avec une autre date est refusée, sinon une date ancienne échapperait
--  au compte.
--
--  Limite connue : l'auteur d'un moment peut encore réécrire son
--  `cree_le` après coup (grant update sur toute la ligne, que la
--  publication utilise). Les photos, elles, sont comptées par le
--  stockage, qui date chaque dépôt lui-même.

create or replace function public.ecriture_permise(p_quoi text)
returns boolean
language sql
volatile
security definer
set search_path = public
as $$
  select case p_quoi
    when 'commentaires' then (
      select count(*) < 30 from public.commentaires
      where auteur_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'reactions' then (
      select count(*) < 120 from public.reactions
      where profil_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'commentaires_reactions' then (
      select count(*) < 120 from public.commentaires_reactions
      where profil_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    when 'abonnements' then (
      select count(*) < 50 from public.abonnements
      where suiveur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'demandes_avis' then (
      select count(*) < 30 from public.demandes_avis
      where demandeur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'retours' then (
      select count(*) filter (where cree_le > now() - interval '1 hour') < 5
         and count(*) < 20
      from public.retours
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    when 'restaurants' then (
      select count(*) < 20 from public.restaurants
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'souvenirs' then (
      select count(*) < 100 from public.souvenirs
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    -- Les fichiers déposés : le premier dossier du chemin est toujours
    -- celui de l'auteur (policies de dépôt de chaque bucket).
    when 'fichiers' then (
      select count(*) filter (where created_at > now() - interval '1 hour') < 200
         and count(*) < 600
      from storage.objects
      where bucket_id in ('souvenirs', 'instants', 'avatars', 'retours')
        and name like auth.uid()::text || '/%'
        and created_at > now() - interval '1 day'
    )
    else false
  end
$$;

revoke execute on function public.ecriture_permise(text) from public, anon;
grant execute on function public.ecriture_permise(text) to authenticated;

-- Le compte lit par auteur et par date : un index pour chacun (celui des
-- abonnements commence déjà par `suiveur_id`, sa clé primaire).
create index if not exists commentaires_auteur_recents
  on public.commentaires (auteur_id, cree_le);
create index if not exists reactions_profil_recents
  on public.reactions (profil_id, cree_le);
create index if not exists commentaires_reactions_profil_recents
  on public.commentaires_reactions (profil_id, cree_le);
create index if not exists demandes_avis_demandeur_recents
  on public.demandes_avis (demandeur_id, cree_le);
create index if not exists retours_auteur_recents
  on public.retours (auteur_id, cree_le);
create index if not exists restaurants_createur_recents
  on public.restaurants (cree_par, cree_le);
create index if not exists souvenirs_auteur_recents
  on public.souvenirs (auteur_id, cree_le);

create policy "pas d'ecriture sans fin" on public.commentaires
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('commentaires')
  );

create policy "pas d'ecriture sans fin" on public.reactions
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('reactions')
  );

create policy "pas d'ecriture sans fin" on public.commentaires_reactions
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('commentaires_reactions')
  );

create policy "pas d'ecriture sans fin" on public.abonnements
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('abonnements')
  );

create policy "pas d'ecriture sans fin" on public.demandes_avis
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('demandes_avis')
  );

create policy "pas d'ecriture sans fin" on public.retours
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('retours')
  );

create policy "pas d'ecriture sans fin" on public.restaurants
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('restaurants')
  );

create policy "pas d'ecriture sans fin" on public.souvenirs
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('souvenirs')
  );

create policy "pas de depot sans fin" on storage.objects
  as restrictive for insert to authenticated
  with check (public.ecriture_permise('fichiers'));

-- Les photos de profil : public, donc seulement des photos, et petites
-- (l'app envoie du JPEG de 600 px, quelques centaines de Ko). Sans ça,
-- le bucket acceptait n'importe quel fichier, de n'importe quelle taille,
-- servi publiquement.
update storage.buckets
set file_size_limit = 2097152, allowed_mime_types = array['image/jpeg']
where id = 'avatars';
