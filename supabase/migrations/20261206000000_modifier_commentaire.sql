-- ============================================================
--  Modifier son commentaire
-- ============================================================
--  « Modifier » sous l'un des siens : seul son texte se réécrit — ni son
--  moment, ni son auteur, ni sa date, ni le fil auquel il répond. Sa
--  longueur reste bornée par `commentaires_texte_longueur`, et la
--  policy de lecture (le moment visible, personne de bloqué) s'applique
--  toujours pour trouver la ligne.

grant update (texte) on public.commentaires to authenticated;

create policy "modifier son commentaire"
  on public.commentaires for update
  to authenticated
  using (auteur_id = auth.uid())
  with check (auteur_id = auth.uid());
