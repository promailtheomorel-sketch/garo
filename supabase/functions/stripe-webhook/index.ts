// Placio : met une annonce en ligne (ou la met en avant) quand Stripe confirme un paiement.
// Déploiement : supabase functions deploy stripe-webhook --no-verify-jwt
// Secrets à définir (supabase secrets set ...) :
//   STRIPE_SECRET_KEY        clé secrète Stripe (sk_live_...)
//   STRIPE_WEBHOOK_SECRET    secret de signature du webhook (whsec_...)
//   PLACIO_LINKS             JSON : id de chaque Payment Link -> formule
//                            ex. {"plink_123":"part_0","plink_456":"part_5","plink_789":"boost_30"}
// Dans Stripe : Développeurs > Webhooks > ajouter l'URL de la fonction,
// événement « checkout.session.completed ».
import Stripe from "npm:stripe@17";
import { createClient } from "npm:@supabase/supabase-js@2";

const stripe = new Stripe(Deno.env.get("STRIPE_SECRET_KEY")!);
const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
const links: Record<string, string> = JSON.parse(Deno.env.get("PLACIO_LINKS") ?? "{}");

Deno.serve(async (req) => {
  const sig = req.headers.get("stripe-signature");
  const body = await req.text();
  let event: Stripe.Event;
  try {
    event = await stripe.webhooks.constructEventAsync(body, sig!, Deno.env.get("STRIPE_WEBHOOK_SECRET")!);
  } catch (e) {
    return new Response(`signature invalide : ${(e as Error).message}`, { status: 400 });
  }
  if (event.type !== "checkout.session.completed") return new Response("ignoré");

  const s = event.data.object as Stripe.Checkout.Session;
  const id = s.client_reference_id;
  const plan = links[String(s.payment_link ?? "")];
  if (!id || !plan || s.payment_status !== "paid") return new Response("sans annonce", { status: 200 });

  const { error } = plan.startsWith("boost_")
    ? await db.rpc("boost_listing", { p_id: id, p_days: Number(plan.split("_")[1]) })
    : await db.rpc("activate_listing", { p_id: id, p_plan: plan });
  if (error) return new Response(error.message, { status: 500 });
  return new Response("ok");
});
