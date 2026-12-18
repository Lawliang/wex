// lostty.org's one server route, copied into website/dist as _worker.js by
// build.mjs (Cloudflare Pages runs it in front of the static site).
//
// POST /api/endorse {"amount": cents} opens a Stripe Checkout for that many
// cents and answers {"url"}; the page then goes there. The Stripe key is the
// Pages secret STRIPE_SECRET_KEY.
// Everything else is the static site.
const SESSIONS = "https://api.stripe.com/v1/checkout/sessions";
const MIN_CENTS = 100;
const MAX_CENTS = 500000;
// Marks checkouts this site created, among the account's other ones.
const PURPOSE = "lostty_endorse";
const CHECKOUT = "https://checkout.stripe.com/";

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (url.pathname === "/api/endorse") return endorse(request, env, url.origin);
    return env.ASSETS.fetch(request);
  },
};

async function endorse(request, env, origin) {
  if (request.method !== "POST") return json(405, { error: "method_not_allowed" }, { Allow: "POST" });
  // Only this site's own page may ask, and only as JSON, so another site
  // can't make a visitor's browser open checkouts.
  if (request.headers.get("Origin") !== origin) return json(403, { error: "forbidden" });
  if (!(request.headers.get("Content-Type") || "").toLowerCase().startsWith("application/json")) {
    return json(415, { error: "json_only" });
  }
  const body = await request.json().catch(() => null);
  const amount = body?.amount;
  if (!Number.isInteger(amount) || amount < MIN_CENTS || amount > MAX_CENTS) return json(400, { error: "bad_amount" });
  if (!env.STRIPE_SECRET_KEY) return json(503, { error: "not_configured" });
  const form = new URLSearchParams({
    mode: "payment",
    // Stripe's button reads "Donate"
    submit_type: "donate",
    "line_items[0][price_data][currency]": "usd",
    "line_items[0][price_data][unit_amount]": String(amount),
    "line_items[0][price_data][product_data][name]": "Endorse Lostty",
    "line_items[0][quantity]": "1",
    "metadata[purpose]": PURPOSE,
    success_url: `${origin}/?endorsed=1#support`,
    cancel_url: `${origin}/#support`,
  });
  const res = await fetch(SESSIONS, {
    method: "POST",
    headers: { Authorization: `Bearer ${env.STRIPE_SECRET_KEY}`, "Content-Type": "application/x-www-form-urlencoded" },
    body: form,
  }).catch(() => null);
  if (!res?.ok) return json(502, { error: "stripe_refused" });
  const { url } = (await res.json().catch(() => null)) ?? {};
  if (typeof url !== "string" || !url.startsWith(CHECKOUT)) return json(502, { error: "stripe_refused" });
  return json(200, { url });
}

function json(status, data, headers = {}) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff", ...headers },
  });
}
