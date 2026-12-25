import { createPaypalSubscription, paypalPaidUntil, plausiblePaypalSignature, tokenLifetimeS } from "./paypal.ts";

function eq(a: unknown, b: unknown) {
  if (a !== b) throw new Error(`expected ${String(b)}, got ${String(a)}`);
}

const headers = (algo: string, cert: string) =>
  new Headers({ "paypal-auth-algo": algo, "paypal-cert-url": cert });

Deno.test("plausiblePaypalSignature: PayPal's own certificate hosts pass", () => {
  for (
    const cert of [
      "https://api.paypal.com/v1/notifications/certs/CERT-360caa42-fca2a594-1d93a270",
      "https://api.sandbox.paypal.com/v1/notifications/certs/CERT-360caa42",
      "https://api-m.paypal.com/v1/notifications/certs/CERT-1",
      "https://api-m.sandbox.paypal.com/v1/notifications/certs/CERT-1",
    ]
  ) eq(plausiblePaypalSignature(headers("SHA256withRSA", cert)), true);
});

Deno.test("plausiblePaypalSignature: anything else is refused before calling PayPal", () => {
  const ok = "https://api.paypal.com/v1/notifications/certs/CERT-1";
  // Another algorithm, or none.
  eq(plausiblePaypalSignature(headers("HS256", ok)), false);
  eq(plausiblePaypalSignature(headers("", ok)), false);
  // Look-alike, foreign or insecure certificate URLs.
  for (
    const cert of [
      "",
      "http://api.paypal.com/v1/notifications/certs/CERT-1",
      "https://api.paypal.com.evil.example/v1/notifications/certs/CERT-1",
      "https://evil.example/api.paypal.com/v1/notifications/certs/CERT-1",
      "https://api.paypal.com@evil.example/v1/notifications/certs/CERT-1",
      "https://paypal.com/v1/notifications/certs/CERT-1",
      "https://api.paypal.com/v1/other/CERT-1",
      "https://api.paypal.com/v1/notifications/certs/",
      "https://api.paypal.com/v1/notifications/certs/CERT 1",
    ]
  ) eq(plausiblePaypalSignature(headers("SHA256withRSA", cert)), false);
});

Deno.test("tokenLifetimeS: reused until a minute before expiry, never when unknown", () => {
  eq(tokenLifetimeS(32400), 32340);
  eq(tokenLifetimeS("3600"), 3540);
  eq(tokenLifetimeS(60), 0);
  eq(tokenLifetimeS(30), 0);
  eq(tokenLifetimeS(undefined), 0);
  eq(tokenLifetimeS("soon"), 0);
  eq(tokenLifetimeS(-5), 0);
});

Deno.test("paypalPaidUntil: what is left of the paid period after a cancellation", () => {
  const now = new Date("2026-12-23T12:00:00Z");
  const until = (end: string | null, last?: string, period: "monthly" | "yearly" | null = null) =>
    paypalPaidUntil(end, last, period, now);
  eq(until("2027-06-01T00:00:00+00:00"), "2027-06-01T00:00:00.000Z");
  // The stored end wins over a guess from the last payment.
  eq(until("2026-12-01T00:00:00Z", "2026-12-20T00:00:00Z", "yearly"), null);
  eq(until(null, "2026-12-10T08:00:00Z", "monthly"), "2027-01-10T08:00:00.000Z");
  eq(until(null, "2026-12-10T08:00:00Z", "yearly"), "2027-12-10T08:00:00.000Z");
  eq(until(null, "2026-11-01T08:00:00Z", "monthly"), null);
  eq(until(null, "2026-12-10T08:00:00Z", null), null);
  eq(until(null, undefined, "monthly"), null);
  eq(until("soon", "never", "monthly"), null);
  // Month ends: Jan 31 + 1 month is Feb 28.
  eq(paypalPaidUntil(null, "2027-01-31T08:00:00Z", "monthly", new Date("2027-02-01T00:00:00Z")), "2027-02-28T08:00:00.000Z");
});

Deno.test("the buyer sees the brand, not the account holder's name", async () => {
  const realFetch = globalThis.fetch;
  // deno-lint-ignore no-explicit-any
  let sent: any;
  globalThis.fetch = (_url: string | URL | Request, init?: RequestInit) => {
    sent = JSON.parse(String(init?.body));
    return Promise.resolve(
      new Response(JSON.stringify({
        links: [{ rel: "approve", href: "https://www.paypal.com/x" }],
      })),
    );
  };
  try {
    const url = await createPaypalSubscription("t", "P-PRO", "user-1");
    if (url !== "https://www.paypal.com/x") throw new Error(`url: ${url}`);
    if (sent.application_context.brand_name !== "SmartBudget by DGOTIX") {
      throw new Error("brand_name missing");
    }
    if (sent.custom_id !== "user-1") throw new Error("custom_id lost");
  } finally {
    globalThis.fetch = realFetch;
  }
});
