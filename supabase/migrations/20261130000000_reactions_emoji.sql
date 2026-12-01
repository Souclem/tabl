-- ============================================================
--  Réagir avec un émoji (2026-11-30)
-- ============================================================
--  Le « j'aime » d'un moment devient un émoji choisi parmi six
--  (😋 😍 🔥 🤤 👏 😂) : toujours une réaction par personne et par
--  moment, qu'on peut changer d'émoji ou retirer. Les j'aime d'avant
--  deviennent 😍, comme ceux des versions installées qui n'envoient
--  pas d'émoji.
--
--  La liste permise est celle de l'app (`emojisReaction`, dans
--  `app/lib/services/souvenirs/reactions.dart`) : une version
--  installée n'envoie jamais rien d'autre. En ajouter un : une
--  migration qui élargit `reactions_emoji_permis`, avant l'app.
-- ============================================================

alter table public.reactions
  add column emoji text not null default '😍';

alter table public.reactions
  add constraint reactions_emoji_longueur check (char_length(emoji) <= 8),
  add constraint reactions_emoji_permis
    check (emoji in ('😋', '😍', '🔥', '🤤', '👏', '😂'));

-- Changer d'émoji, seulement le sien, sur un moment qu'on voit encore.
-- Le reste de la ligne ne bouge jamais (ni le moment, ni la personne,
-- ni `cree_le`, que compte la limite d'écriture).
grant update (emoji) on public.reactions to authenticated;

create policy "changer sa reaction"
  on public.reactions for update
  to authenticated
  using (profil_id = auth.uid())
  with check (
    profil_id = auth.uid()
    and exists (select 1 from public.souvenirs s where s.id = souvenir_id)
  );
