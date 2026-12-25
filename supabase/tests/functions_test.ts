// Security scenarios for the Edge Functions: payment webhooks, checkout and
// usage limits, through the real handlers (harness.ts: stubbed providers,
// in-memory database). The subscription lifecycle itself, on the real SQL, is
// in subscription_lifecycle_test.ts.
//   deno run -A --import-map supabase/tests/import_map.json supabase/tests/functions_test.ts
// Exits non-zero when a scenario fails.
// deno-lint-ignore-file no-explicit-any
import { check, db, finish, load, model, outbound, paypal, paypalHeaders, paypalSub, PRICES, whop, whopCheckouts, whopHeaders, whopMem, whopMemberships } from "./harness.ts";

// A short model deadline, so the "stuck model" scenario below runs quickly.
Deno.env.set("OCR_TIMEOUT_MS", "300");
Deno.env.set("AI_TIMEOUT_MS", "300");
// FREE has no cloud scans by default (quota_test.ts checks that); these
// scenarios exercise the scan path with the switchable monthly allowance.
Deno.env.set("FREE_OCR_SCANS", "2");
// The same for the assistant: FREE has no answers by default (quota_test.ts),
// these scenarios use the switchable one-time allowance of 2.
Deno.env.set("FREE_AI_ANSWERS", "2");
const handlers = await load("whop-webhook", "paypal-webhook", "create-checkout", "receipt-scan", "ai-gateway", "billing-config", "delete-account", "market-proxy", "parallel-proxy", "coupon-validate");
db.tables.billing_prices = PRICES;
const U1 = "11111111-1111-4111-8111-111111111111";
const calls = () => db.calls.length;
const last = () => db.calls[db.calls.length - 1] ?? {};

// ---- Payment webhooks: what reaches the subscription ledger ----
let r = await whop(whopMem("membership.activated", U1, "mem_1", "plan_pro", "active"));
check("Whop: a paid membership is applied with our plan", r.status === 200 && last().p_plan === "pro" && last().p_status === "active" && last().p_user === U1 && last().p_subscription_id === "mem_1" && last().p_provider === "whop", JSON.stringify(last()));
const once = JSON.stringify(whopMem("membership.updated", U1, "mem_1", "plan_pro", "active"));
await whop(once, await whopHeaders(once, "msg_same"));
let n = calls();
r = await whop(once, await whopHeaders(once, "msg_same"));
check("Whop: the same delivery twice is applied once", r.body.duplicate === true && calls() === n, JSON.stringify(r));
r = await whop(whopMem("membership.activated", U1, "mem_2", "plan_cheap_other", "active", { metadata: { user_id: U1, plan: "pro" } }));
check("Whop: an unknown plan + metadata plan 'pro' grants nothing", r.body.ignored === "unknown_price" && calls() === n, JSON.stringify(r));
r = await whop(whopMem("membership.activated", U1, "mem_3", "plan_old", "canceling"));
check("Whop: a cancellation at period end keeps access until then", last().p_status === "active" && last().p_cancel_at_period_end === true && last().p_plan === "pro", JSON.stringify(last()));
r = await whop(whopMem("membership.deactivated", U1, "mem_3", "plan_old", "expired"));
check("Whop: an expired membership is cancelled", last().p_status === "canceled", JSON.stringify(last()));
whopMemberships["mem_1"].status = "canceled";
r = await whop({ type: "refund.created", data: { id: "rfnd_1", status: "succeeded", payment: { id: "pay_1", membership_id: "mem_1" } } });
check("Whop: a refund applies the membership as Whop now has it", last().p_subscription_id === "mem_1" && last().p_status === "canceled", JSON.stringify(last()));
n = calls();
r = await whop({ type: "refund.created", data: { id: "rfnd_2", payment: { id: "pay_2", membership_id: "mem_unknown" } } });
check("Whop: an event about a membership Whop doesn't know changes nothing", r.body.ignored === "unknown_membership" && calls() === n, JSON.stringify(r));
r = await whop({ type: "product.updated", data: { id: "prod_1" } });
check("Whop: other events are acknowledged and ignored", r.status === 200 && calls() === n, JSON.stringify(r));
db.failRpc = "apply_subscription_event";
const failing = JSON.stringify(whopMem("membership.activated", U1, "mem_4", "plan_pro", "active"));
r = await whop(failing, await whopHeaders(failing, "msg_fail"));
const marked = (db.tables.billing_events ?? []).some((e: any) => e.event_id === "msg_fail");
check("Whop: a failed write answers 500 and forgets the delivery", r.status === 500 && !marked, JSON.stringify(r) + marked);
db.failRpc = "";
r = await whop(failing, await whopHeaders(failing, "msg_fail"));
check("Whop: the retry is then applied", r.status === 200 && last().p_subscription_id === "mem_4", JSON.stringify(r));
n = calls();
const forged = JSON.stringify(whopMem("membership.activated", U1, "mem_5", "plan_pro", "active"));
r = await whop(forged, await whopHeaders(forged, "msg_f", undefined, "ws_wrong"));
check("Whop: a forged signature is refused", r.status === 401 && calls() === n, JSON.stringify(r));
r = await whop(forged, await whopHeaders(forged, "msg_old", Math.floor(Date.now() / 1000) - 3600));
check("Whop: a correctly signed but hour-old delivery is refused", r.status === 401 && calls() === n, JSON.stringify(r));
const tampered = await whopHeaders(forged, "msg_t");
r = await whop(forged.replace("plan_pro", "plan_xxx"), tampered);
check("Whop: a changed body is refused", r.status === 401 && calls() === n, JSON.stringify(r));

r = await paypal(paypalSub("p1", "BILLING.SUBSCRIPTION.ACTIVATED", U1, "I-1", "P-PRO", "ACTIVE", "2026-10-01T10:00:00Z"));
check("PayPal: a paid subscription is applied with our plan", last().p_provider === "paypal" && last().p_plan === "pro" && last().p_status === "active", JSON.stringify(last()));
n = calls();
r = await paypal(paypalSub("p2", "BILLING.SUBSCRIPTION.ACTIVATED", U1, "I-1", "P-UNKNOWN", "ACTIVE", "2026-10-02T10:00:00Z"));
check("PayPal: an unknown plan neither grants nor removes", r.body.ignored === "unknown_plan" && calls() === n, JSON.stringify(r));

// ---- Webhooks: refused cheaply before any work ----
n = calls();
const outboundBefore = outbound.length;
r = await paypal(paypalSub("p3", "BILLING.SUBSCRIPTION.ACTIVATED", U1, "I-1", "P-PRO", "ACTIVE", "2026-10-03T10:00:00Z"), {});
check("PayPal: no signature headers is refused without calling PayPal", r.status === 401 && outbound.length === outboundBefore && calls() === n, JSON.stringify(r));
// Forged headers (all present, but a certificate URL or algorithm PayPal
// never uses) are refused before any call to PayPal (security audit F-06).
for (const [label, h] of [
  ["a foreign certificate URL", { ...paypalHeaders, "paypal-cert-url": "https://evil.example/v1/notifications/certs/CERT" }],
  ["a look-alike certificate host", { ...paypalHeaders, "paypal-cert-url": "https://api.paypal.com.evil.example/v1/notifications/certs/CERT" }],
  ["another signing algorithm", { ...paypalHeaders, "paypal-auth-algo": "HS256" }],
] as const) {
  const before = outbound.length;
  r = await paypal(paypalSub("p3", "BILLING.SUBSCRIPTION.ACTIVATED", U1, "I-1", "P-PRO", "ACTIVE", "2026-10-03T10:00:00Z"), h);
  check(`PayPal: ${label} is refused without calling PayPal`, r.status === 401 && outbound.length === before && calls() === n, JSON.stringify(r));
}
const huge = JSON.stringify({ type: "membership.activated", pad: "x".repeat(300 * 1024) });
r = await whop(huge, await whopHeaders("{}"));
check("Whop: an oversized delivery is refused", r.status === 413 && calls() === n, JSON.stringify(r));
r = await whop(forged, {});
check("Whop: no signature headers is refused", r.status === 401 && calls() === n, JSON.stringify(r));

// ---- Checkout: one subscription at a time ----
const checkout = async (u: string) => {
  const res = await handlers["create-checkout"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: JSON.stringify({ plan: "pro", period: "monthly" }) }));
  return { status: res.status, body: await res.json() };
};
db.tables.billing_subscriptions = [
  { user_id: "c1", status: "active", cancel_at_period_end: false },
  { user_id: "c2", status: "active", cancel_at_period_end: true },
  { user_id: "c3", status: "past_due", cancel_at_period_end: false },
  { user_id: "c4", status: "canceled", cancel_at_period_end: false },
];
r = await checkout("c1");
check("Checkout: refused while a subscription is running", r.status === 409 && r.body.error === "already_subscribed", JSON.stringify(r));
r = await checkout("c3");
check("Checkout: refused while a payment has failed (fix it from Manage)", r.status === 409, JSON.stringify(r));
r = await checkout("c2");
check("Checkout: allowed once the current subscription is set to end", r.status === 200 && !!r.body.url, JSON.stringify(r));
r = await checkout("c4");
check("Checkout: allowed after a cancelled subscription", r.status === 200 && !!r.body.url, JSON.stringify(r));
r = await checkout("c5");
check("Checkout: allowed with no subscription", r.status === 200 && !!r.body.url, JSON.stringify(r));
const asked = whopCheckouts[whopCheckouts.length - 1];
const oldName = await handlers["create-checkout"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-c6" }, body: JSON.stringify({ plan: "basic", period: "monthly" }) }));
check("Checkout: a plan name from the retired plan opens Pro", oldName.status === 200 && whopCheckouts[whopCheckouts.length - 1]?.metadata?.plan === "pro", String(oldName.status) + JSON.stringify(whopCheckouts[whopCheckouts.length - 1]));
check(
  "Checkout: Whop's hosted checkout for our plan, carrying the user id",
  String(r.body.url).startsWith("https://whop.com/checkout/plan_pro") && asked?.plan_id === "plan_pro" && asked?.metadata?.user_id === "c5" && asked?.metadata?.plan === "pro",
  JSON.stringify(r) + JSON.stringify(asked),
);

// ---- Founding offer: the first year of PRO yearly on its own Whop plan ----
const yearly = async (u: string) => {
  const res = await handlers["create-checkout"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: JSON.stringify({ plan: "pro", period: "yearly" }) }));
  return { status: res.status, body: await res.json() };
};
const lastPlan = () => whopCheckouts[whopCheckouts.length - 1]?.plan_id;
r = await yearly("f1");
check("Founding: with no offer running, yearly is the regular plan", r.status === 200 && lastPlan() === "plan_pro_year", JSON.stringify(r) + lastPlan());
Deno.env.set("FOUNDING_OFFER_ENDS_AT", new Date(Date.now() + 86_400_000).toISOString());
r = await yearly("f2");
check("Founding: while it runs, yearly opens the founding plan", r.status === 200 && lastPlan() === "plan_pro_founding", JSON.stringify(r) + lastPlan());
r = await checkout("f3");
check("Founding: monthly stays at its regular plan", r.status === 200 && lastPlan() === "plan_pro", JSON.stringify(r) + lastPlan());
Deno.env.set("FOUNDING_OFFER_ENDS_AT", new Date(Date.now() - 1_000).toISOString());
r = await yearly("f4");
check("Founding: once it is over, yearly is the regular plan again", r.status === 200 && lastPlan() === "plan_pro_year", JSON.stringify(r) + lastPlan());
Deno.env.delete("FOUNDING_OFFER_ENDS_AT");
r = await whop(whopMem("membership.activated", U1, "mem_f", "plan_pro_founding", "active"));
check("Founding: a founding membership is PRO yearly", last().p_plan === "pro" && last().p_period === "yearly", JSON.stringify(last()));

// ---- Usage limits (BETA off; FREE_OCR_SCANS=2 and FREE_AI_ANSWERS=2 above) ----
const scan = () => handlers["receipt-scan"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-u7" }, body: JSON.stringify({ imageBase64: "AAAA", mimeType: "image/jpeg", v: 2 }) }));
model.reply = JSON.stringify({ r: true, inv: "", dt: "2026-10-01", cur: "USD", sym: "$", sup: "S", cus: "", cat: "x", it: [], sub: "", dis: "", tax: "", tot: "9.50", paid: "", due: "" });
model.calls = 0;
const codes = await Promise.all(Array.from({ length: 10 }, () => scan().then((x) => x.status)));
const used = db.tables.ocr_usage_monthly?.find((x: any) => x.user_id === "u7")?.scans;
check("OCR: 10 parallel scans on a 2-scan monthly allowance: 2 served", codes.filter((c) => c === 200).length === 2 && model.calls === 2 && used === 2, codes.join(",") + " calls=" + model.calls + " used=" + used);
const nextMonth = db.tables.ocr_usage_monthly.find((x: any) => x.user_id === "u7");
const thisMonth = nextMonth.month;
nextMonth.month = "2000-01";
const refilled = await scan();
check("OCR: FREE scans come back the next month", refilled.status === 200, String(refilled.status));
db.tables.ocr_usage_monthly = db.tables.ocr_usage_monthly.filter((x: any) => !(x.user_id === "u7" && x.month === "2000-01"));
nextMonth.month = thisMonth;
model.reply = JSON.stringify({ r: false });
const before = db.tables.ocr_usage_lifetime.find((x: any) => x.user_id === "u7").scans;
db.tables.ocr_usage_lifetime.find((x: any) => x.user_id === "u7").scans = 1;
db.tables.ocr_usage_monthly.forEach((x: any) => { if (x.user_id === "u7") x.scans = 1; });
const unreadable = await scan();
check("OCR: an unreadable photo gives its scan back", (await unreadable.json()).reason === "unreadable" && db.tables.ocr_usage_lifetime.find((x: any) => x.user_id === "u7").scans === 1, String(before));

model.reply = JSON.stringify({ r: true, inv: "", dt: "2026-10-01", cur: "USD", sym: "$", sup: "S", cus: "", cat: "x", it: [], sub: "", dis: "", tax: "", tot: "9.50", paid: "", due: "" });
model.hang = true;
const stuck = await handlers["receipt-scan"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-u11" }, body: JSON.stringify({ imageBase64: "AAAA", mimeType: "image/jpeg", v: 2 }) }));
model.hang = false;
const stuckBody = await stuck.json();
const stuckUsed = db.tables.ocr_usage_monthly.find((x: any) => x.user_id === "u11")?.scans ?? 0;
check("OCR: a stuck model answers 'timeout' and gives the scan back", stuck.status === 504 && stuckBody.error === "timeout" && stuckUsed === 0, stuck.status + " " + JSON.stringify(stuckBody) + " used=" + stuckUsed);

// A busy (503) or retired (404) scanning model: the backup model reads the
// receipt instead of the scan failing; nothing usable from both: an error.
const scanAs = (u: string) => handlers["receipt-scan"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: JSON.stringify({ imageBase64: "AAAA", mimeType: "image/jpeg", v: 2 }) }));
model.fail = { "gemini-flash-latest": 503 };
model.asked = [];
const busyScan = await scanAs("u12");
const busyJson = await busyScan.json();
check("OCR: a busy model falls back to the backup model", busyScan.status === 200 && busyJson.ok === true && busyJson.data?.tot === "9.50" && model.asked.join(",") === "gemini-flash-latest,gemini-flash-lite-latest", busyScan.status + " " + JSON.stringify(busyJson) + " asked=" + model.asked.join(","));
model.fail = { "gemini-flash-latest": 404, "gemini-flash-lite-latest": 503 };
const bothDown = await scanAs("u13");
const bothJson = await bothDown.json();
const bothUsed = db.tables.ocr_usage_monthly.find((x: any) => x.user_id === "u13")?.scans ?? 0;
check("OCR: both models down: an error, and the scan is given back", bothDown.status === 502 && bothJson.error === "provider_error" && bothUsed === 0, bothDown.status + " " + JSON.stringify(bothJson) + " used=" + bothUsed);
model.fail = { "gemini-flash-latest": 400 };
model.asked = [];
const rejected = await scanAs("u15");
const rejectedJson = await rejected.json();
check("OCR: a model refusing every form of the request (400) hands over to the backup", rejected.status === 200 && rejectedJson.ok === true && model.asked.filter((m) => m === "gemini-flash-latest").length === 4 && model.asked[model.asked.length - 1] === "gemini-flash-lite-latest", rejected.status + " asked=" + model.asked.join(","));
model.fail = { "gemini-flash-latest": 400, "gemini-flash-lite-latest": 400 };
const allRejected = await scanAs("u16");
const allRejectedJson = await allRejected.json();
check("OCR: refused by both models: unavailable, with the model's reason", allRejected.status === 503 && String(allRejectedJson.reason).startsWith("model_400 stub 400"), allRejected.status + " " + JSON.stringify(allRejectedJson));
model.fail = { "gemini-flash-latest": 401 };
const refused = await scanAs("u14");
const refusedJson = await refused.json();
check("OCR: a refused key says why (reason code), without trying the backup", refused.status === 503 && refusedJson.error === "ocr_unavailable" && refusedJson.reason === "model_401", refused.status + " " + JSON.stringify(refusedJson));
model.fail = {};

const ask = (u: string) => handlers["ai-gateway"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: JSON.stringify({ prompt: "hi" }) }));
model.calls = 0;
const ai = await Promise.all(Array.from({ length: 12 }, () => ask("u8").then((x) => x.status)));
check("AI: 12 parallel questions on a 2-answer allowance: 2 answered", ai.filter((c) => c === 200).length === 2 && model.calls === 2, ai.join(",") + " calls=" + model.calls);

// A busy model (503) falls back to the next one; a retired model (404) no
// longer ends the fallback.
model.fail = { "gemini-flash-lite-latest": 503 };
model.asked = [];
let fb = await ask("u9");
check("AI: a busy model falls back to the other one", fb.status === 200 && model.asked.join(",") === "gemini-flash-lite-latest,gemini-flash-latest", fb.status + " " + model.asked.join(","));
model.fail = { "gemini-flash-lite-latest": 404 };
model.asked = [];
fb = await ask("u10");
check("AI: a retired model (404) falls back too", fb.status === 200 && model.asked.length === 2, fb.status + " " + model.asked.join(","));
model.fail = {};

// A stuck model: the question stops at the deadline (504 "timeout", no
// endless fallback) and its reserved answer is given back (security audit
// F-20): the free allowance of 2 is still whole afterwards.
model.asked = [];
model.hang = true;
const hung = await ask("u30");
model.hang = false;
const hungJson = await hung.json();
check("AI: a stuck model answers 'timeout' at the deadline without trying every fallback", hung.status === 504 && hungJson.error === "timeout" && model.asked.length === 1, hung.status + " " + JSON.stringify(hungJson) + " asked=" + model.asked.join(","));
const after = [(await ask("u30")).status, (await ask("u30")).status, (await ask("u30")).status];
check("AI: the stuck question's answer was given back (2 more answered, then the allowance is spent)", after.join(",") === "200,200,429", after.join(","));

// ---- Request size and what the app is told (AI policy: 4,000 in, 1,000 out) ----
const askBody = (u: string, body: unknown) => handlers["ai-gateway"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: JSON.stringify(body) }));
model.lastBody = null;
const okAnswer = await askBody("u20", { prompt: "how do I save?", context: "income: 4368" });
const okJson = await okAnswer.json();
check("AI: the answer carries the server's own balance", okAnswer.status === 200 && okJson.quota?.limit === 2 && okJson.quota?.used === 1 && okJson.quota?.remaining === 1 && okJson.quota?.window === "lifetime" && okJson.quota?.resetsAt === null, JSON.stringify(okJson.quota));
check("AI: the model may write at most 1,000 tokens", model.lastBody?.generationConfig?.maxOutputTokens === 1000, JSON.stringify(model.lastBody?.generationConfig));

const hugeContext = Array.from({ length: 1500 }, (_, i) => "line " + i + ": " + i * 1234567).join("\n");
const calls0 = model.calls;
const big = await askBody("u21", { prompt: "q", context: hugeContext });
const sent = String(model.lastBody?.contents?.[0]?.parts?.[0]?.text ?? "") + String(model.lastBody?.systemInstruction?.parts?.[0]?.text ?? "");
check("AI: a huge context is cut, not refused, and the input stays under 4,000 tokens", big.status === 200 && model.calls === calls0 + 1 && sent.length < 24000 && sent.includes("line 0:") && !sent.includes("line 1499:"), big.status + " sent=" + sent.length);

const stat = await askBody("u22", { task: "status" });
const statJson = await stat.json();
const calls1 = model.calls;
const usedBefore = db.tables.ai_usage_monthly?.find((x: any) => x.user_id === "u22")?.requests ?? 0;
check("AI: a status call reports the allowance and counts nothing", stat.status === 200 && statJson.quota?.remaining === 2 && model.calls === calls1 && usedBefore === 0, JSON.stringify(statJson));

for (let k = 0; k < 2; k++) await askBody("u23", { prompt: "q" + k });
const spent = await askBody("u23", { prompt: "one more" });
const spentJson = await spent.json();
check("AI: when the allowance is spent the refusal says how much is left (none)", spent.status === 429 && spentJson.error === "quota_exceeded" && spentJson.quota?.remaining === 0 && spentJson.quota?.used === 2, spent.status + " " + JSON.stringify(spentJson));

// ---- Live payment test: only the owner's own account is told it may try a real purchase ----
const cfg = (u: string) => handlers["billing-config"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-" + u }, body: "{}" }));
const sandboxCfg = await (await cfg("owner1")).json();
check("Pay test: sandbox providers report sandbox and no live test", sandboxCfg.sandbox === true && sandboxCfg.liveTest === undefined, JSON.stringify(sandboxCfg));
const savedPaypal = Deno.env.get("PAYPAL_API_URL")!, savedWhop = Deno.env.get("WHOP_API_URL")!;
Deno.env.set("PAYPAL_API_URL", "https://api-m.paypal.com");
Deno.env.set("WHOP_API_URL", "https://api.whop.com/api/v1");
Deno.env.delete("PAY_TEST_USER_IDS");
const liveNobody = await (await cfg("owner1")).json();
check("Pay test: live providers and no list: nobody is offered a test", liveNobody.sandbox === false && liveNobody.liveTest === undefined, JSON.stringify(liveNobody));
Deno.env.set("PAY_TEST_USER_IDS", " Owner1 , someone-else ");
const liveOwner = await (await cfg("owner1")).json();
const liveStranger = await (await cfg("stranger")).json();
check("Pay test: the listed account (any case, spaces) is told it may test a real purchase", liveOwner.sandbox === false && liveOwner.liveTest === true, JSON.stringify(liveOwner));
check("Pay test: any other account is told nothing about it", liveStranger.liveTest === undefined && liveStranger.sandbox === false, JSON.stringify(liveStranger));
Deno.env.set("PAYPAL_API_URL", savedPaypal);
Deno.env.set("WHOP_API_URL", savedWhop);
Deno.env.delete("PAY_TEST_USER_IDS");
const sandboxOwner = await (await cfg("owner1")).json();
check("Pay test: in sandbox the list changes nothing", sandboxOwner.sandbox === true && sandboxOwner.liveTest === undefined, JSON.stringify(sandboxOwner));

// ---- Account deletion: a recent sign-in, and no subscription still billing ----
{
  const b64 = (o: any) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const jwt = (sub: string, signedInAgoMs: number | null) =>
    [b64({ alg: "HS256" }), b64({ sub, ...(signedInAgoMs == null ? {} : { amr: [{ method: "password", timestamp: Math.floor((Date.now() - signedInAgoMs) / 1000) }] }) }), "sig"].join(".");
  const del = async (token: string) => {
    const res = await handlers["delete-account"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer " + token } }));
    return { status: res.status, body: await res.json() };
  };
  const D = (n: number) => `dddddddd-0000-4000-8000-00000000000${n}`;
  db.tables.subscriptions = (db.tables.subscriptions ?? []).filter((s: any) => !String(s.user_id).startsWith("dddddddd"));
  db.tables.billing_subscriptions = (db.tables.billing_subscriptions ?? []).filter((s: any) => !String(s.user_id).startsWith("dddddddd"));

  let d = await del(jwt(D(1), 60 * 60 * 1000));
  check("Delete: a sign-in an hour old must sign in again", d.status === 401 && d.body.error === "reauth_required", JSON.stringify(d));
  db.failRpc = "record_account_tombstone";
  d = await del(jwt(D(1), 60 * 1000));
  db.failRpc = "";
  check("Delete: no tombstone recorded, the account is kept (try again)", d.status === 503 && d.body.error === "try_again", JSON.stringify(d));
  d = await del(jwt(D(1), 60 * 1000));
  check("Delete: a fresh sign-in deletes the account", d.status === 200 && d.body.deleted === true, JSON.stringify(d));

  db.tables.billing_subscriptions.push({ provider: "whop", provider_subscription_id: "del_1", user_id: D(2), plan: "pro", status: "active", cancel_at_period_end: false });
  d = await del(jwt(D(2), 60 * 1000));
  check("Delete: a subscription that will bill again blocks it", d.status === 409 && d.body.error === "active_subscription", JSON.stringify(d));

  db.tables.billing_subscriptions.push({ provider: "whop", provider_subscription_id: "del_2", user_id: D(3), plan: "pro", status: "active", cancel_at_period_end: true });
  db.tables.subscriptions.push({ user_id: D(3), plan: "pro", status: "active", cancel_at_period_end: true });
  d = await del(jwt(D(3), 60 * 1000));
  check("Delete: a cancelled subscription running to its end doesn't block it", d.status === 200 && d.body.deleted === true, JSON.stringify(d));

  db.tables.billing_subscriptions.push({ provider: "paypal", provider_subscription_id: "del_3", user_id: D(4), plan: "pro", status: "paused", cancel_at_period_end: false });
  d = await del(jwt(D(4), 60 * 1000));
  check("Delete: a paused subscription, which can bill again, blocks it", d.status === 409 && d.body.error === "active_subscription", JSON.stringify(d));

  for (const table of ["billing_subscriptions", "subscriptions"]) {
    db.failRead = table;
    d = await del(jwt(D(5), 60 * 1000));
    db.failRead = "";
    check(`Delete: ${table} unreadable, the account is kept (try again)`, d.status === 503 && d.body.error === "try_again", JSON.stringify(d));
  }
}

// ---- Coupon checks: an atomic hourly limit (audit L-8) ----
{
  const ask = async () => {
    const res = await handlers["coupon-validate"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer user-cpn1" }, body: JSON.stringify({ code: "NOPE" }) }));
    return await res.json();
  };
  const answers = await Promise.all(Array.from({ length: 12 }, ask));
  const limited = answers.filter((a: any) => a.reason === "rate_limited").length;
  check("Coupon: 12 checks at once, the 2 over the hourly limit of 10 are refused", limited === 2, JSON.stringify(answers.map((a: any) => a.reason)));
  db.failRpc = "rate_limit_hit";
  const closed = await ask();
  db.failRpc = "";
  check("Coupon: counter unreachable, checking is refused (fails closed)", closed.reason === "rate_limited", JSON.stringify(closed));
}

// ---- Two-step verification: a half-done sign-in is refused (audit M-3) ----
{
  const b64 = (o: any) => btoa(JSON.stringify(o)).replace(/=+$/, "").replace(/\+/g, "-").replace(/\//g, "_");
  const tok = (aal: string | null) =>
    [b64({ alg: "HS256" }), b64({ sub: "eeeeeeee-0000-4000-8000-000000000001", test_mfa: true, ...(aal ? { aal } : {}), amr: [{ method: "totp", timestamp: Math.floor(Date.now() / 1000) }] }), "sig"].join(".");
  const del = async (token: string) => {
    const res = await handlers["delete-account"](new Request("http://x/", { method: "POST", headers: { Authorization: "Bearer " + token } }));
    return { status: res.status, body: await res.json() };
  };
  let m = await del(tok("aal1"));
  check("MFA: an account with an authenticator, code not given yet (aal1), is refused", m.status === 401 && m.body.error === "mfa_required", JSON.stringify(m));
  m = await del(tok(null));
  check("MFA: no aal claim counts as aal1, refused", m.status === 401 && m.body.error === "mfa_required", JSON.stringify(m));
  m = await del(tok("aal2"));
  check("MFA: after the code (aal2) it goes through", m.status !== 401, JSON.stringify(m));
}

// ---- Public proxies: only their own catalogue keys (security audit F-09) ----
// "constructor", "__proto__", "toString" exist on every object; a plain
// lookup let them through to a 500. They must get the same 400 as any
// unknown value, without any outside call.
for (const key of ["constructor", "__proto__", "toString", "hasOwnProperty", "nope"]) {
  const before = outbound.length;
  const m = await handlers["market-proxy"](new Request("http://x/?category=" + encodeURIComponent(key)));
  check(`Market proxy: category "${key}" is refused`, m.status === 400 && outbound.length === before, String(m.status));
  const p = await handlers["parallel-proxy"](new Request("http://x/?country=" + encodeURIComponent(key)));
  check(`Parallel proxy: country "${key}" is refused`, p.status === 400 && outbound.length === before, String(p.status));
}
{
  // A real country with no source wired yet: 200 with no quotes, nothing made up.
  const p = await handlers["parallel-proxy"](new Request("http://x/?country=dz"));
  const body = await p.json();
  check("Parallel proxy: a known country without a source answers with no quotes", p.status === 200 && Array.isArray(body.quotes) && body.quotes.length === 0, JSON.stringify(body));
}

finish();
