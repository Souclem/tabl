-- ============================================================
--  Limites d'écriture : les tables et les octets qui restaient
--  (audit de sécurité du 2026-12-18, constat « un seul compte peut
--  remplir le stockage et la base »)
-- ============================================================
--  Huit tables où l'app écrit n'avaient pas de plafond : 5 000 listes
--  ou 2 000 Tables passaient en une requête. Et les fichiers étaient
--  comptés, pas pesés : 600 fichiers de 20 Mo par jour et par compte.
--
--  Même méthode que 20261125000000_limites_ecriture.sql : une policy
--  restrictive « pas d'ecriture sans fin », un cas de plus dans
--  `ecriture_permise`, un index (auteur, date). Chaque plafond est très
--  au-dessus d'un usage réel : une app installée n'est jamais refusée.
--  Les fonctions Edge (service_role) et les scripts n'y sont pas soumis.
--
--  Trois tables ne suivent pas le modèle tel quel, faute de colonnes :
--  - `membres_table` n'a ni auteur (qui a invité) ni `cree_le` : on
--    compte par `rejoint_le` les invités de toutes les Tables que
--    j'administre. Plus exact : une colonne `invite_par` (à décider).
--  - `souvenirs_empreintes` n'a ni auteur ni date : un plafond par
--    moment (`place_pour_une_empreinte`, comme `place_pour_un_tag`) ;
--    le nombre de moments, lui, est déjà limité.
--  - `appareils` n'est écrite que par `enregistrer_appareil` (security
--    definer, la RLS n'y passe pas) : la fonction demande elle-même
--    `ecriture_permise('appareils')`.
--
--  Aucune de ces écritures n'envoie sa date depuis l'app (vérifié dans
--  app/lib/services) : la base la pose (default now()), et une ligne
--  qui arrive avec une autre date est refusée, comme pour les autres.
-- ============================================================

-- ------------------------------------------------------------
--  `ecriture_permise` (dernière version :
--  20261215000000_couvertures_des_listes.sql, toujours volatile et
--  security definer) : sept cas de plus, et les octets des fichiers
-- ------------------------------------------------------------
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
    when 'lieux_google' then (
      select count(*) < 20 from public.lieux_google
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'souvenirs' then (
      select count(*) < 100 from public.souvenirs
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'infos_restaurants' then (
      select count(*) < 30 from public.infos_restaurants
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'avis_infos' then (
      select count(*) < 200 from public.avis_infos
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    when 'propositions_restaurant' then (
      select count(*) < 30 from public.propositions_restaurant
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    -- 100 listes par jour : une liste par ville ou par cuisine devient une
    -- ligne dès qu'on la touche, et ranger d'un coup toutes ses villes en
    -- crée quelques dizaines ; personne n'en fait 100 en un jour.
    when 'listes' then (
      select count(*) < 100 from public.listes
      where auteur_id = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    -- 50 Tables par jour : on en crée une de temps en temps.
    when 'tables' then (
      select count(*) < 50 from public.tables
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    -- 200 invitations par jour, dans toutes les Tables que j'administre
    -- réunies. `membres_table` ne dit pas qui a invité : on compte les
    -- lignes des autres dans mes Tables, par `rejoint_le` (la date de
    -- l'invitation, que l'app ne peut pas réécrire). `est_admin` sans le
    -- statut : quitter une Table ne remet pas le compte à zéro. Une
    -- grande Table invite 30 personnes à sa création.
    when 'membres_table' then (
      select count(*) < 200 from public.membres_table m
      where m.rejoint_le > now() - interval '1 day'
        and m.profil_id <> auth.uid()
        and m.table_id in (
          select a.table_id from public.membres_table a
          where a.profil_id = auth.uid() and a.est_admin
        )
    )
    -- 60 messages par 10 minutes dans les discussions de sortie : deux
    -- fois les commentaires (30), c'est une conversation, et l'app y
    -- écrit aussi ses propres messages (date confirmée, heure fixée…).
    when 'messages_organisation' then (
      select count(*) < 60 from public.messages_organisation
      where auteur_id = auth.uid()
        and cree_le > now() - interval '10 minutes'
    )
    -- 100 restaurants proposés à des Tables par jour : chacun prévient
    -- les membres ; une soirée d'idées en donne une dizaine.
    when 'table_propositions' then (
      select count(*) < 100 from public.table_propositions
      where cree_par = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    -- 60 Instants par heure : l'app en permet 6 à la fois par moment,
    -- soit dix moments remplis dans l'heure.
    when 'instants' then (
      select count(*) < 60 from public.instants
      where owner_user_id = auth.uid()
        and cree_le > now() - interval '1 hour'
    )
    -- 20 nouveaux téléphones par jour et par compte (un jeton change à
    -- une réinstallation, rarement autrement). Demandé par
    -- `enregistrer_appareil`, pas par une policy : l'app n'écrit pas
    -- dans cette table.
    when 'appareils' then (
      select count(*) < 20 from public.appareils
      where profil_id = auth.uid()
        and cree_le > now() - interval '1 day'
    )
    -- Les fichiers déposés : le premier dossier du chemin est toujours
    -- celui de l'auteur (policies de dépôt de chaque bucket). En plus du
    -- nombre, les octets : 500 Mo par jour. Une photo allégée pèse
    -- quelques centaines de Ko, celle d'une version d'avant l'allègement
    -- 1 à 2 Mo, une vidéo d'Instant (10 s) jusqu'à 20 Mo : 60 photos
    -- importées d'un coup font 30 à 150 Mo, six vidéos 120 Mo. La taille
    -- est écrite par le stockage (`metadata.size`) une fois le fichier
    -- reçu : celui qui arrive n'est compté qu'au dépôt suivant. Lue par
    -- `to_jsonb` : une ligne sans cette valeur compte pour zéro.
    when 'fichiers' then (
      select count(*) filter (where o.created_at > now() - interval '1 hour') < 200
         and count(*) < 600
         and coalesce(sum((to_jsonb(o) #>> '{metadata,size}')::bigint), 0)
             < 500 * 1024 * 1024
      from storage.objects o
      where o.bucket_id in ('souvenirs', 'instants', 'avatars', 'retours', 'couvertures')
        and o.name like auth.uid()::text || '/%'
        and o.created_at > now() - interval '1 day'
    )
    else false
  end
$$;

revoke execute on function public.ecriture_permise(text) from public, anon;
grant execute on function public.ecriture_permise(text) to authenticated;

-- ------------------------------------------------------------
--  Les empreintes des photos d'un moment : 60 au plus par moment
-- ------------------------------------------------------------
--  Un moment a 10 photos au plus (`nombreMaxPhotosSouvenir`), donc 10
--  empreintes ; 60 est le plus grand import en lot
--  (`nombreMaxPhotosImport`), au cas où tout irait dans un seul moment.
--  Volatile : un envoi groupé voit ses propres lignes.
create function public.place_pour_une_empreinte(p_souvenir_id uuid)
returns boolean
language sql
volatile
security definer
set search_path = public
as $$
  select count(*) < 60
  from public.souvenirs_empreintes
  where souvenir_id = p_souvenir_id;
$$;

revoke execute on function public.place_pour_une_empreinte(uuid) from public, anon;
grant execute on function public.place_pour_une_empreinte(uuid) to authenticated;

-- ------------------------------------------------------------
--  Les index des comptes (auteur, date)
-- ------------------------------------------------------------
--  `listes` a déjà le sien (`listes_par_auteur` : auteur_id, cree_le) ;
--  `souvenirs_empreintes` compte par sa clé primaire (souvenir_id, …) ;
--  les Tables que j'administre se lisent par `membres_table_profil`.
create index if not exists tables_createur_recentes
  on public.tables (cree_par, cree_le);
create index if not exists membres_table_table_recents
  on public.membres_table (table_id, rejoint_le);
create index if not exists messages_organisation_auteur_recents
  on public.messages_organisation (auteur_id, cree_le);
create index if not exists table_propositions_createur_recentes
  on public.table_propositions (cree_par, cree_le);
create index if not exists instants_proprietaire_recents
  on public.instants (owner_user_id, cree_le);
create index if not exists appareils_profil_recents
  on public.appareils (profil_id, cree_le);

-- ------------------------------------------------------------
--  Les policies
-- ------------------------------------------------------------
create policy "pas d'ecriture sans fin" on public.listes
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('listes')
  );

create policy "pas d'ecriture sans fin" on public.tables
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('tables')
  );

-- M'inscrire à ma propre Table (sa création) n'est pas une invitation :
-- le nombre de Tables est déjà compté, et une Table créée ne doit pas
-- rester sans son créateur parce qu'il a beaucoup invité ce jour-là.
create policy "pas d'ecriture sans fin" on public.membres_table
  as restrictive for insert to authenticated
  with check (
    rejoint_le between now() - interval '1 minute' and now()
    and (profil_id = auth.uid() or public.ecriture_permise('membres_table'))
  );

create policy "pas d'ecriture sans fin" on public.messages_organisation
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('messages_organisation')
  );

create policy "pas d'ecriture sans fin" on public.table_propositions
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('table_propositions')
  );

create policy "pas d'ecriture sans fin" on public.instants
  as restrictive for insert to authenticated
  with check (
    cree_le between now() - interval '1 minute' and now()
    and public.ecriture_permise('instants')
  );

create policy "pas d'ecriture sans fin" on public.souvenirs_empreintes
  as restrictive for insert to authenticated
  with check (public.place_pour_une_empreinte(souvenir_id));

-- ------------------------------------------------------------
--  Enregistrer ce téléphone (dernière version :
--  20261210000000_langue_des_appareils.sql, toujours security definer)
-- ------------------------------------------------------------
--  Un jeton déjà connu se met toujours à jour (il change de main, de
--  langue) ; un nouveau n'est gardé que sous le plafond. Au-dessus, rien
--  n'est écrit et rien n'échoue : l'app n'a pas à s'en soucier.
create or replace function public.enregistrer_appareil(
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
    and (
      exists (select 1 from public.appareils a where a.jeton = p_jeton)
      or public.ecriture_permise('appareils')
    )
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

-- ------------------------------------------------------------
--  La taille d'un fichier
-- ------------------------------------------------------------
--  Inchangée, exprès : `souvenirs` reste à 10 Mo (une photo reçue par le
--  partage, ou envoyée par une version d'avant l'allègement, peut peser
--  plusieurs Mo : une version installée n'est jamais refusée), comme
--  `instants` (20 Mo, la vidéo de 10 s), `retours` et `couvertures`
--  (5 Mo), `avatars` (2 Mo). Ce sont les octets d'une journée, comptés
--  plus haut tous buckets réunis, qui ferment le remplissage.
