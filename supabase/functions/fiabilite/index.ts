// Recalcule la fiabilité de chacun et la garde (table `fiabilites`), pour
// que la fiche d'un restaurant n'ait pas à la recalculer à chaque
// ouverture (docs/decisions.md, « La fiabilité de chacun »).
//
// Appelée chaque nuit par la tâche planifiée du projet Supabase, avec la
// clé de service ; refuse tout autre appel. Le calcul est dans la base
// (`fiabilite_des`, une lecture) : les réponses de chacun n'en sortent
// jamais. Ici, on parcourt les comptes par lots et on écrit le résultat.
//
// Si elle ne passe pas, rien ne casse : une ligne de plus de deux jours
// est ignorée et la fiche recalcule elle-même.

import { createClient } from "npm:@supabase/supabase-js@2.49.4";

/** Comptes par appel de `fiabilite_des`. */
const PAR_LOT = 200;

Deno.serve(async (requete) => {
  const cle = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const jeton = (requete.headers.get("Authorization") ?? "").replace(/^Bearer /i, "");
  if (!memeTexte(jeton, cle)) {
    return Response.json({ erreur: "réservé" }, { status: 403 });
  }
  const admin = createClient(Deno.env.get("SUPABASE_URL")!, cle);

  let recalcules = 0;
  try {
    for (let depuis = 0; ; depuis += PAR_LOT) {
      const { data: profils, error } = await admin
        .from("profils")
        .select("id")
        .order("id")
        .range(depuis, depuis + PAR_LOT - 1);
      if (error) throw error;
      if (profils.length === 0) break;

      const { data: scores, error: erreurCalcul } = await admin.rpc(
        "fiabilite_des",
        { p_personnes: profils.map((p) => p.id) },
      );
      if (erreurCalcul) throw erreurCalcul;

      const maintenant = new Date().toISOString();
      const { error: erreurEcriture } = await admin.from("fiabilites").upsert(
        (scores as { personne_id: string; justes: number; jugees: number; poids: number }[])
          .map((s) => ({
            profil_id: s.personne_id,
            justes: s.justes,
            jugees: s.jugees,
            poids: s.poids,
            calcule_le: maintenant,
          })),
      );
      if (erreurEcriture) throw erreurEcriture;
      recalcules += profils.length;
      if (profils.length < PAR_LOT) break;
    }
  } catch (e) {
    const texte = e instanceof Error ? e.message : JSON.stringify(e);
    console.error("fiabilite :", texte);
    return Response.json({ erreur: "recalcul impossible" }, { status: 500 });
  }
  return Response.json({ recalcules });
});

/** Compare deux textes sans dire, par le temps mis, où ils diffèrent. */
function memeTexte(a: string, b: string): boolean {
  const ea = new TextEncoder().encode(a);
  const eb = new TextEncoder().encode(b);
  let ecart = ea.length ^ eb.length;
  for (let i = 0; i < Math.max(ea.length, eb.length); i++) {
    ecart |= (ea[i] ?? 0) ^ (eb[i] ?? 0);
  }
  return ecart === 0 && a.length > 0;
}
