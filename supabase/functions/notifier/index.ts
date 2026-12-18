// Envoie les notifications du téléphone (écran verrouillé) : une demande
// de suivi, un nouvel abonné, un suivi accepté, un j'aime, un
// commentaire, une réponse à un commentaire, un j'aime sur un
// commentaire, une demande d'avis, une réponse à cette demande.
//
// L'app l'appelle juste après l'action (comme `transmettre-retours`),
// sans faire attendre l'utilisateur. La fonction ne la croit pas sur
// parole : elle relit l'action en base, faite par celui qui appelle, et
// en tire elle-même le destinataire et le texte — personne ne peut faire
// envoyer un texte inventé à quelqu'un. Une action ne notifie qu'une fois
// (table `notifications_envoyees`), et seulement dans les minutes qui
// suivent.
//
// Secrets (`supabase secrets set`, jamais dans le dépôt) :
//   APNS_CLE_ID      identifiant de la clé APNs (10 caractères)
//   APNS_EQUIPE_ID   identifiant de l'équipe Apple (10 caractères)
//   APNS_CLE_PRIVEE  contenu du fichier AuthKey_XXXXXXXXXX.p8
//   APNS_BUNDLE_ID   identifiant de l'app (be.tabl.app)

import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2.49.4";
import { importPKCS8, SignJWT } from "npm:jose@5.9.6";

/** Au-delà, l'action est trop ancienne pour être notifiée. */
const RECENTE_MS = 10 * 60 * 1000;

/** Les réponses à une demande d'avis, comme dans l'app (`ReponseAvis`). */
const REPONSES: Record<string, Textes> = {
  oui: {
    fr: "😍 Oui, vas-y",
    en: "😍 Yes, go",
    nl: "😍 Ja, doen",
    de: "😍 Ja, geh hin",
    es: "😍 Sí, ve",
    it: "😍 Sì, vacci",
    pt: "😍 Sim, vai",
  },
  depend: {
    fr: "🤔 Ça dépend",
    en: "🤔 It depends",
    nl: "🤔 Hangt ervan af",
    de: "🤔 Kommt drauf an",
    es: "🤔 Depende",
    it: "🤔 Dipende",
    pt: "🤔 Depende",
  },
  non: {
    fr: "😕 Je ne conseille pas",
    en: "😕 I don’t recommend it",
    nl: "😕 Ik raad het af",
    de: "😕 Ich rate davon ab",
    es: "😕 No lo recomiendo",
    it: "😕 Non lo consiglio",
    pt: "😕 Não recomendo",
  },
};

/** Quand on propose d'y aller, comme dans l'app (`QuandProposition`). */
const QUAND: Record<string, Textes> = {
  ce_soir: {
    fr: " ce soir",
    en: " tonight",
    nl: " vanavond",
    de: " heute Abend",
    es: " esta noche",
    it: " stasera",
    pt: " esta noite",
  },
  demain: {
    fr: " demain",
    en: " tomorrow",
    nl: " morgen",
    de: " morgen",
    es: " mañana",
    it: " domani",
    pt: " amanhã",
  },
  week_end: {
    fr: " ce week-end",
    en: " this weekend",
    nl: " dit weekend",
    de: " dieses Wochenende",
    es: " este fin de semana",
    it: " nel weekend",
    pt: " este fim de semana",
  },
  plus_tard: { fr: "", en: "", nl: "", de: "", es: "", it: "", pt: "" },
};

/**
 * Les langues de l'app (lib/l10n) : chaque notification s'écrit dans
 * celle du téléphone qui la reçoit (`appareils.langue`), le français
 * pour une app d'avant la traduction, l'anglais pour une langue que
 * cette fonction ne connaît pas encore. Une langue de plus dans l'app :
 * la même ici, dans chaque texte.
 */
const LANGUES = ["fr", "en", "nl", "de", "es", "it", "pt"] as const;
type Langue = (typeof LANGUES)[number];
type Textes = Record<Langue, string>;

function langueDe(appareil: Appareil): Langue {
  if (!appareil.langue) return "fr";
  return LANGUES.find((l) => l === appareil.langue) ?? "en";
}

/** Quelqu'un dont on n'a pas le pseudo. */
const QUELQU_UN: Textes = {
  fr: "Quelqu'un",
  en: "Someone",
  nl: "Iemand",
  de: "Jemand",
  es: "Alguien",
  it: "Qualcuno",
  pt: "Alguém",
};

/** Une réponse à un avis que cette fonction ne connaît pas. */
const REPONSE: Textes = {
  fr: "Réponse",
  en: "Answer",
  nl: "Antwoord",
  de: "Antwort",
  es: "Respuesta",
  it: "Risposta",
  pt: "Resposta",
};

/** Ce qu'une notification dit, et ce qui la remplit. */
type Valeurs = {
  qui: string;
  ou?: string;
  extrait?: string;
  reponse?: string;
  quand?: string;
};

const MESSAGES: Record<string, Record<Langue, (v: Valeurs) => string>> = {
  demande_suivi: {
    fr: (v) => `${v.qui} souhaite vous suivre.`,
    en: (v) => `${v.qui} wants to follow you.`,
    nl: (v) => `${v.qui} wil je volgen.`,
    de: (v) => `${v.qui} möchte dir folgen.`,
    es: (v) => `${v.qui} quiere seguirte.`,
    it: (v) => `${v.qui} vuole seguirti.`,
    pt: (v) => `${v.qui} quer seguir-te.`,
  },
  nouvel_abonne: {
    fr: (v) => `${v.qui} vous suit désormais.`,
    en: (v) => `${v.qui} now follows you.`,
    nl: (v) => `${v.qui} volgt je nu.`,
    de: (v) => `${v.qui} folgt dir jetzt.`,
    es: (v) => `${v.qui} ahora te sigue.`,
    it: (v) => `Ora ${v.qui} ti segue.`,
    pt: (v) => `${v.qui} segue-te agora.`,
  },
  suivi_accepte: {
    fr: (v) => `${v.qui} a accepté votre demande de suivi.`,
    en: (v) => `${v.qui} accepted your follow request.`,
    nl: (v) => `${v.qui} heeft je volgverzoek geaccepteerd.`,
    de: (v) => `${v.qui} hat deine Folgeanfrage angenommen.`,
    es: (v) => `${v.qui} ha aceptado tu solicitud de seguimiento.`,
    it: (v) => `${v.qui} ha accettato la tua richiesta di follow.`,
    pt: (v) => `${v.qui} aceitou o teu pedido para seguir.`,
  },
  reaction: {
    fr: (v) => `${v.qui} a aimé votre moment${v.ou}.`,
    en: (v) => `${v.qui} liked your moment${v.ou}.`,
    nl: (v) => `${v.qui} vindt je moment${v.ou} leuk.`,
    de: (v) => `${v.qui} gefällt dein Moment${v.ou}.`,
    es: (v) => `${v.qui} le ha dado me gusta a tu momento${v.ou}.`,
    it: (v) => `${v.qui} ha messo Mi piace al tuo momento${v.ou}.`,
    pt: (v) => `${v.qui} gostou do teu momento${v.ou}.`,
  },
  reponse: {
    fr: (v) => `${v.qui} a répondu à votre commentaire : « ${v.extrait} »`,
    en: (v) => `${v.qui} replied to your comment: “${v.extrait}”`,
    nl: (v) => `${v.qui} heeft geantwoord op je reactie: “${v.extrait}”`,
    de: (v) =>
      `${v.qui} hat auf deinen Kommentar geantwortet: „${v.extrait}“`,
    es: (v) => `${v.qui} ha respondido a tu comentario: «${v.extrait}»`,
    it: (v) => `${v.qui} ha risposto al tuo commento: “${v.extrait}”`,
    pt: (v) => `${v.qui} respondeu ao teu comentário: “${v.extrait}”`,
  },
  commentaire: {
    fr: (v) => `${v.qui} a commenté votre moment${v.ou} : « ${v.extrait} »`,
    en: (v) => `${v.qui} commented on your moment${v.ou}: “${v.extrait}”`,
    nl: (v) =>
      `${v.qui} heeft gereageerd op je moment${v.ou}: “${v.extrait}”`,
    de: (v) => `${v.qui} hat deinen Moment${v.ou} kommentiert: „${v.extrait}“`,
    es: (v) => `${v.qui} ha comentado tu momento${v.ou}: «${v.extrait}»`,
    it: (v) =>
      `${v.qui} ha commentato il tuo momento${v.ou}: “${v.extrait}”`,
    pt: (v) => `${v.qui} comentou o teu momento${v.ou}: “${v.extrait}”`,
  },
  reaction_commentaire: {
    fr: (v) => `${v.qui} a aimé votre commentaire : « ${v.extrait} »`,
    en: (v) => `${v.qui} liked your comment: “${v.extrait}”`,
    nl: (v) => `${v.qui} vindt je reactie leuk: “${v.extrait}”`,
    de: (v) => `${v.qui} gefällt dein Kommentar: „${v.extrait}“`,
    es: (v) =>
      `${v.qui} le ha dado me gusta a tu comentario: «${v.extrait}»`,
    it: (v) => `${v.qui} ha messo Mi piace al tuo commento: “${v.extrait}”`,
    pt: (v) => `${v.qui} gostou do teu comentário: “${v.extrait}”`,
  },
  demande_avis: {
    fr: (v) => `${v.qui} vous demande votre avis${v.ou} : « ${v.extrait} »`,
    en: (v) => `${v.qui} is asking your opinion${v.ou}: “${v.extrait}”`,
    nl: (v) => `${v.qui} vraagt je mening${v.ou}: “${v.extrait}”`,
    de: (v) => `${v.qui} fragt nach deiner Meinung${v.ou}: „${v.extrait}“`,
    es: (v) => `${v.qui} te pide tu opinión${v.ou}: «${v.extrait}»`,
    it: (v) => `${v.qui} ti chiede un parere${v.ou}: “${v.extrait}”`,
    pt: (v) => `${v.qui} pede a tua opinião${v.ou}: “${v.extrait}”`,
  },
  avis_recu: {
    fr: (v) =>
      `${v.qui} a répondu${v.ou} : ${v.reponse}` +
      (v.extrait ? ` — « ${v.extrait} »` : ""),
    en: (v) =>
      `${v.qui} replied${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — “${v.extrait}”` : ""),
    nl: (v) =>
      `${v.qui} heeft geantwoord${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — “${v.extrait}”` : ""),
    de: (v) =>
      `${v.qui} hat geantwortet${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — „${v.extrait}“` : ""),
    es: (v) =>
      `${v.qui} ha respondido${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — «${v.extrait}»` : ""),
    it: (v) =>
      `${v.qui} ha risposto${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — “${v.extrait}”` : ""),
    pt: (v) =>
      `${v.qui} respondeu${v.ou}: ${v.reponse}` +
      (v.extrait ? ` — “${v.extrait}”` : ""),
  },
  proposition: {
    fr: (v) => `${v.qui} vous propose d'aller${v.ou}${v.quand} : on y va ?`,
    en: (v) => `${v.qui} suggests meeting${v.ou}${v.quand}: shall we go?`,
    nl: (v) =>
      `${v.qui} stelt voor om af te spreken${v.ou}${v.quand}: gaan we?`,
    de: (v) =>
      `${v.qui} schlägt ein Treffen${v.ou}${v.quand} vor: Gehen wir hin?`,
    es: (v) => `${v.qui} te propone quedar${v.ou}${v.quand}: ¿vamos?`,
    it: (v) => `${v.qui} ti propone di andare${v.ou}${v.quand}: ci andiamo?`,
    pt: (v) => `${v.qui} propõe-te comer${v.ou}${v.quand}: vamos?`,
  },
};

type Evenement = {
  evenement?: string;
  cible?: string;
  souvenir?: string;
  commentaire?: string;
  demandes?: string[];
  demande?: string;
  propositions?: string[];
};

/** Une notification à envoyer à une personne. */
type Envoi = {
  /** Ce qui la rend unique : jamais deux fois la même. */
  cle: string;
  destinataire: string;
  /** Comme dans `mes_notifications()` : « demande_suivi »… */
  type: string;
  /** Ce qu'elle dit, dans la langue du téléphone. */
  texte: (langue: Langue) => string;
};

type Appareil = {
  jeton: string;
  environnement: string | null;
  langue: string | null;
};

Deno.serve(async (requete) => {
  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  );
  const jwt = (requete.headers.get("Authorization") ?? "").replace(/^Bearer /i, "");
  const { data: { user } } = await admin.auth.getUser(jwt);
  if (!user) return Response.json({ erreur: "non connecté" }, { status: 401 });

  const corps: Evenement | null = await requete.json().catch(() => null);
  if (!corps?.evenement) {
    return Response.json({ erreur: "événement manquant" }, { status: 400 });
  }

  let envois: Envoi[];
  try {
    envois = await lire(admin, user.id, corps);
  } catch (e) {
    console.error(`notifier ${corps.evenement} :`, message(e));
    // Le détail reste dans les journaux : rien d'interne ne sort.
    return Response.json({ erreur: "lecture impossible" }, { status: 500 });
  }

  let envoyees = 0;
  // Chaque échec est dit dans les journaux, et seulement compté dans la
  // réponse.
  let echecs = 0;
  const echec = (cle: string, e: unknown) => {
    console.error(`notifier ${cle} :`, message(e));
    echecs++;
  };
  for (const envoi of envois) {
    // Une famille que le destinataire a coupée (Réglages › Notifications)
    // ne part pas. Sa lecture qui échoue n'empêche pas l'envoi.
    if (await coupee(admin, envoi)) continue;
    // Réservée avant l'envoi : deux appels simultanés n'envoient jamais
    // la même deux fois.
    const { error: deja } = await admin
      .from("notifications_envoyees")
      .insert({ cle: envoi.cle });
    if (deja) {
      if (deja.code !== "23505") echec(envoi.cle, deja);
      continue;
    }
    const { data: appareils, error } = await admin
      .from("appareils")
      .select("jeton, environnement, langue")
      .eq("profil_id", envoi.destinataire)
      .returns<Appareil[]>();
    if (error) {
      echec(envoi.cle, error);
      continue;
    }
    for (const appareil of appareils) {
      try {
        if (await pousser(admin, appareil, envoi)) envoyees++;
      } catch (e) {
        echec(envoi.cle, e);
      }
    }
  }
  return Response.json(
    { envoyees, echecs },
    { status: echecs > 0 ? 500 : 200 },
  );
});

/**
 * La famille de chaque type, telle que l'app la coupe
 * (`FamilleNotification`, `preferences.notifications_coupees`).
 */
const FAMILLES: Record<string, string> = {
  nouvel_abonne: "abonnes",
  demande_suivi: "abonnes",
  suivi_accepte: "abonnes",
  reaction: "jaime",
  reaction_commentaire: "jaime",
  commentaire: "commentaires",
  reponse: "commentaires",
  demande_avis: "avis",
  avis_recu: "avis",
  proposition: "sorties",
};

async function coupee(admin: SupabaseClient, envoi: Envoi): Promise<boolean> {
  const famille = FAMILLES[envoi.type];
  if (!famille) return false;
  const { data, error } = await admin
    .from("preferences")
    .select("notifications_coupees")
    .eq("profil_id", envoi.destinataire)
    .maybeSingle();
  if (error) {
    console.error(`notifier préférences ${envoi.cle} :`, message(error));
    return false;
  }
  return (data?.notifications_coupees ?? []).includes(famille);
}

/**
 * L'action, relue en base : faite par [moi], récente, et ce qu'il faut
 * en dire à qui. Rien si elle n'existe pas (ou plus), ou si elle me
 * concerne seul.
 */
async function lire(
  admin: SupabaseClient,
  moi: string,
  e: Evenement,
): Promise<Envoi[]> {
  const pseudo = await pseudoDe(admin, moi);
  const qui = (l: Langue) => pseudo ?? QUELQU_UN[l];
  switch (e.evenement) {
    // J'ai demandé à suivre, ou je suis (profil public).
    case "suivi": {
      if (!e.cible) return [];
      const a = await une(
        admin
          .from("abonnements")
          .select("statut, cree_le")
          .eq("suiveur_id", moi)
          .eq("suivi_id", e.cible)
          .maybeSingle(),
      );
      if (!a || !recente(a.cree_le)) return [];
      const enAttente = a.statut === "en_attente";
      return [{
        cle: `suivi:${moi}:${e.cible}:${a.cree_le}`,
        destinataire: e.cible,
        type: enAttente ? "demande_suivi" : "nouvel_abonne",
        texte: (l) =>
          MESSAGES[enAttente ? "demande_suivi" : "nouvel_abonne"][l]({
            qui: qui(l),
          }),
      }];
    }
    // J'ai accepté la demande de [cible].
    case "suivi_accepte": {
      if (!e.cible) return [];
      const a = await une(
        admin
          .from("abonnements")
          .select("cree_le, accepte_le")
          .eq("suiveur_id", e.cible)
          .eq("suivi_id", moi)
          .eq("statut", "accepte")
          .maybeSingle(),
      );
      if (!a?.accepte_le || !recente(a.accepte_le)) return [];
      return [{
        cle: `suivi_accepte:${e.cible}:${moi}:${a.cree_le}`,
        destinataire: e.cible,
        type: "suivi_accepte",
        texte: (l) => MESSAGES.suivi_accepte[l]({ qui: qui(l) }),
      }];
    }
    // J'ai aimé un moment.
    case "reaction": {
      if (!e.souvenir) return [];
      const r = await une(
        admin
          .from("reactions")
          .select("cree_le, souvenirs(auteur_id, restaurants(nom, genre))")
          .eq("souvenir_id", e.souvenir)
          .eq("profil_id", moi)
          .maybeSingle(),
      );
      const souvenir = r?.souvenirs;
      if (!r || !recente(r.cree_le) || !souvenir) return [];
      if (souvenir.auteur_id === moi) return [];
      return [{
        // Sans la date : un j'aime retiré puis remis ne renvoie rien.
        cle: `reaction:${e.souvenir}:${moi}`,
        destinataire: souvenir.auteur_id,
        type: "reaction",
        texte: (l) =>
          MESSAGES.reaction[l]({ qui: qui(l), ou: chez(souvenir.restaurants, l) }),
      }];
    }
    // J'ai commenté un moment, ou répondu à un commentaire. L'auteur du
    // commentaire auquel je réponds l'apprend en « réponse » ; l'auteur
    // du moment, en « commentaire » — une seule fois s'il est les deux.
    case "commentaire": {
      if (!e.commentaire) return [];
      const c = await une(
        admin
          .from("commentaires")
          .select(
            "texte, cree_le, parent_id, souvenirs(auteur_id, restaurants(nom, genre))",
          )
          .eq("id", e.commentaire)
          .eq("auteur_id", moi)
          .maybeSingle(),
      );
      const souvenir = c?.souvenirs;
      if (!c || !recente(c.cree_le) || !souvenir) return [];
      const parent = c.parent_id
        ? await une(
          admin
            .from("commentaires")
            .select("auteur_id")
            .eq("id", c.parent_id)
            .maybeSingle(),
        )
        : null;
      const envois: Envoi[] = [];
      if (parent && parent.auteur_id !== moi) {
        envois.push({
          cle: `reponse:${e.commentaire}`,
          destinataire: parent.auteur_id,
          type: "reponse",
          texte: (l) =>
            MESSAGES.reponse[l]({ qui: qui(l), extrait: court(c.texte) }),
        });
      }
      if (souvenir.auteur_id !== moi && souvenir.auteur_id !== parent?.auteur_id) {
        envois.push({
          cle: `commentaire:${e.commentaire}`,
          destinataire: souvenir.auteur_id,
          type: "commentaire",
          texte: (l) =>
            MESSAGES.commentaire[l]({
              qui: qui(l),
              ou: chez(souvenir.restaurants, l),
              extrait: court(c.texte),
            }),
        });
      }
      return envois;
    }
    // J'ai aimé un commentaire.
    case "reaction_commentaire": {
      if (!e.commentaire) return [];
      const r = await une(
        admin
          .from("commentaires_reactions")
          .select("cree_le, commentaires(auteur_id, texte)")
          .eq("commentaire_id", e.commentaire)
          .eq("profil_id", moi)
          .maybeSingle(),
      );
      const commentaire = r?.commentaires;
      if (!r || !recente(r.cree_le) || !commentaire) return [];
      if (commentaire.auteur_id === moi) return [];
      return [{
        // Sans la date : un j'aime retiré puis remis ne renvoie rien.
        cle: `reaction_commentaire:${e.commentaire}:${moi}`,
        destinataire: commentaire.auteur_id,
        type: "reaction_commentaire",
        texte: (l) =>
          MESSAGES.reaction_commentaire[l]({
            qui: qui(l),
            extrait: court(commentaire.texte),
          }),
      }];
    }
    // J'ai demandé un avis à un ou plusieurs proches.
    case "demande_avis": {
      const ids = (e.demandes ?? []).slice(0, 50);
      if (ids.length === 0) return [];
      const { data, error } = await admin
        .from("demandes_avis")
        .select("id, destinataire_id, message, cree_le, restaurants(nom, genre)")
        .in("id", ids)
        .eq("demandeur_id", moi)
        .is("reponse", null);
      if (error) throw error;
      // deno-lint-ignore no-explicit-any
      return (data as any[])
        .filter((d) => recente(d.cree_le))
        .map((d): Envoi => ({
          cle: `demande_avis:${d.id}`,
          destinataire: d.destinataire_id,
          type: "demande_avis",
          texte: (l) =>
            MESSAGES.demande_avis[l]({
              qui: qui(l),
              ou: chez(d.restaurants, l),
              extrait: court(d.message),
            }),
        }));
    }
    // J'ai répondu à une demande d'avis.
    case "avis_recu": {
      if (!e.demande) return [];
      const d = await une(
        admin
          .from("demandes_avis")
          .select("demandeur_id, reponse, mot, repondu_le, restaurants(nom, genre)")
          .eq("id", e.demande)
          .eq("destinataire_id", moi)
          .not("reponse", "is", null)
          .maybeSingle(),
      );
      if (!d?.repondu_le || !recente(d.repondu_le)) return [];
      const mot = d.mot?.trim();
      return [{
        cle: `avis_recu:${e.demande}`,
        destinataire: d.demandeur_id,
        type: "avis_recu",
        texte: (l) =>
          MESSAGES.avis_recu[l]({
            qui: qui(l),
            ou: chez(d.restaurants, l),
            reponse: REPONSES[d.reponse]?.[l] ?? REPONSE[l],
            extrait: mot ? court(mot) : undefined,
          }),
      }];
    }
    // J'ai proposé un restaurant à une ou plusieurs personnes (« On y
    // va ? »).
    case "proposition": {
      const ids = (e.propositions ?? []).slice(0, 50);
      if (ids.length === 0) return [];
      const { data, error } = await admin
        .from("propositions_restaurant")
        .select("id, destinataire_id, quand, cree_le, restaurants(nom, genre)")
        .in("id", ids)
        .eq("auteur_id", moi);
      if (error) throw error;
      // deno-lint-ignore no-explicit-any
      return (data as any[])
        .filter((p) => recente(p.cree_le))
        .map((p): Envoi => ({
          cle: `proposition:${p.id}`,
          destinataire: p.destinataire_id,
          type: "proposition",
          texte: (l) =>
            MESSAGES.proposition[l]({
              qui: qui(l),
              ou: chez(p.restaurants, l),
              quand: QUAND[p.quand]?.[l] ?? "",
            }),
        }));
    }
    default:
      return [];
  }
}

/**
 * Envoie [envoi] à un téléphone. Un jeton d'une app installée depuis
 * Xcode ne vaut que pour le « bac à sable » d'APNs, celui de TestFlight
 * et de l'App Store que pour la production : on essaie celui qu'on
 * connaît, puis l'autre, et on retient le bon. Un jeton qui ne vaut plus
 * (app supprimée) est oublié.
 */
async function pousser(
  admin: SupabaseClient,
  appareil: Appareil,
  envoi: Envoi,
): Promise<boolean> {
  const premier = appareil.environnement ?? "production";
  const second = premier === "production" ? "sandbox" : "production";
  for (const environnement of [premier, second]) {
    const resultat = await apns(
      environnement,
      appareil.jeton,
      envoi.type,
      envoi.texte(langueDe(appareil)),
    );
    if (resultat === "envoyee") {
      if (environnement !== appareil.environnement) {
        await admin
          .from("appareils")
          .update({ environnement })
          .eq("jeton", appareil.jeton);
      }
      return true;
    }
    if (resultat === "perime") break;
    // "ailleurs" : le jeton est d'un autre environnement, on essaie l'autre.
  }
  await admin.from("appareils").delete().eq("jeton", appareil.jeton);
  return false;
}

async function apns(
  environnement: string,
  jeton: string,
  type: string,
  texte: string,
): Promise<"envoyee" | "ailleurs" | "perime"> {
  const hote = environnement === "sandbox"
    ? "api.sandbox.push.apple.com"
    : "api.push.apple.com";
  const reponse = await fetch(`https://${hote}/3/device/${jeton}`, {
    method: "POST",
    headers: {
      authorization: `bearer ${await jetonFournisseur()}`,
      "apns-topic": Deno.env.get("APNS_BUNDLE_ID") ?? "be.tabl.app",
      "apns-push-type": "alert",
      "apns-priority": "10",
    },
    body: JSON.stringify({
      aps: {
        alert: { body: texte },
        sound: "default",
        // Les notifications d'un même type se rangent ensemble.
        "thread-id": type,
      },
      type,
    }),
  });
  if (reponse.ok) return "envoyee";
  const raison = (await reponse.json().catch(() => null))?.reason ?? "";
  if (reponse.status === 400 && raison === "BadDeviceToken") return "ailleurs";
  if (reponse.status === 410 || raison === "Unregistered") return "perime";
  throw new Error(`APNs ${environnement} ${reponse.status} ${raison}`);
}

/**
 * Le jeton qui prouve à APNs que l'envoi vient de nous. APNs refuse
 * qu'il change plus d'une fois toutes les 20 minutes et l'exige de moins
 * d'une heure : le même sert 40 minutes, daté du début de sa période.
 */
let jetonEnCours: { valeur: string; periode: number } | null = null;

async function jetonFournisseur(): Promise<string> {
  const maintenant = Math.floor(Date.now() / 1000);
  const periode = maintenant - (maintenant % 2400);
  if (jetonEnCours?.periode === periode) return jetonEnCours.valeur;
  const idCle = Deno.env.get("APNS_CLE_ID");
  const equipe = Deno.env.get("APNS_EQUIPE_ID");
  const clePrivee = Deno.env.get("APNS_CLE_PRIVEE");
  if (!idCle || !equipe || !clePrivee) throw new Error("APNs non configuré");
  const cle = await importPKCS8(clePrivee.replace(/\\n/g, "\n"), "ES256");
  const valeur = await new SignJWT({})
    .setProtectedHeader({ alg: "ES256", kid: idCle })
    .setIssuer(equipe)
    .setIssuedAt(periode)
    .sign(cle);
  jetonEnCours = { valeur, periode };
  return valeur;
}

async function pseudoDe(
  admin: SupabaseClient,
  id: string,
): Promise<string | null> {
  const p = await une(
    admin.from("profils").select("pseudo").eq("id", id).maybeSingle(),
  );
  return p?.pseudo ?? null;
}

/** Le résultat d'une requête à une ligne, ou l'erreur levée. */
// deno-lint-ignore no-explicit-any
async function une(requete: PromiseLike<{ data: any; error: any }>) {
  const { data, error } = await requete;
  if (error) throw error;
  return data;
}

function recente(date: string): boolean {
  return Date.now() - new Date(date).getTime() < RECENTE_MS;
}

/**
 * " chez Osteria Bella", " chez vous" (mon moment chez moi), " chez Mamie"
 * (le nom dit déjà « Chez Mamie »), ou rien : sans lieu, ou un pique-nique.
 * En anglais : " at Osteria Bella", " at your place", " at Mamie’s".
 * Comme `chezDansUnePhrase` dans l'app.
 */
function chez(
  lieu: { nom?: string | null; genre?: string | null } | null | undefined,
  langue: Langue,
): string {
  const nom = lieu?.nom?.trim();
  if (!nom) return "";
  if (lieu?.genre === "ailleurs") return "";
  const dire = CHEZ[langue];
  if (lieu?.genre === "domicile") return ` ${dire.vous}`;
  // Les noms enregistrés en français (« Chez quelqu'un », « Chez Mamie »).
  if (nom === "Chez quelqu'un") return ` ${dire.quelquUn}`;
  if (/^chez\s+/i.test(nom)) {
    return ` ${dire.personne(nom.replace(/^chez\s+/i, ""))}`;
  }
  return ` ${dire.lieu(nom)}`;
}

/** « chez vous », « chez quelqu'un », « chez Mamie », « chez Bibo ». */
const CHEZ: Record<Langue, {
  vous: string;
  quelquUn: string;
  personne: (nom: string) => string;
  lieu: (nom: string) => string;
}> = {
  fr: {
    vous: "chez vous",
    quelquUn: "chez quelqu'un",
    personne: (n) => `chez ${n}`,
    lieu: (n) => `chez ${n}`,
  },
  en: {
    vous: "at your place",
    quelquUn: "at someone’s",
    personne: (n) => `at ${n}’s`,
    lieu: (n) => `at ${n}`,
  },
  nl: {
    vous: "bij jou thuis",
    quelquUn: "bij iemand thuis",
    personne: (n) => `bij ${n}`,
    lieu: (n) => `bij ${n}`,
  },
  de: {
    vous: "bei dir",
    quelquUn: "bei jemandem",
    personne: (n) => `bei ${n}`,
    lieu: (n) => `bei ${n}`,
  },
  es: {
    vous: "en tu casa",
    quelquUn: "en casa de alguien",
    personne: (n) => `en casa de ${n}`,
    lieu: (n) => `en ${n}`,
  },
  it: {
    vous: "a casa tua",
    quelquUn: "a casa di qualcuno",
    personne: (n) => `da ${n}`,
    lieu: (n) => `da ${n}`,
  },
  pt: {
    vous: "em tua casa",
    quelquUn: "em casa de alguém",
    personne: (n) => `em casa de ${n}`,
    lieu: (n) => `em ${n}`,
  },
};

/** Un texte assez court pour une notification. */
function court(texte: string): string {
  const t = texte.trim();
  return t.length > 120 ? `${t.slice(0, 119)}…` : t;
}

function message(e: unknown): string {
  return e instanceof Error ? e.message : JSON.stringify(e);
}
