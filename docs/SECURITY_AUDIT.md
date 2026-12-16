# DGoTix / SmartBudget — Security Audit

October 2026. Scope: the Flutter app (web and Android), the Supabase project
(Auth, Postgres, Edge Functions), payments (Whop, PayPal; Paddle at the time of the audit, since replaced), email (Brevo),
the domain (Namecheap DNS, GitHub Pages) and CI/CD (GitHub Actions).

No system is "100% secure". This report says what was checked, what was
found and fixed, how each fix was verified, and what risk remains.

## 1. Summary

- **No known Critical vulnerabilities remain.**
- **Three High issues were found and fixed:**
  - Usage limits could be bypassed with parallel requests.
  - Total model spend was uncapped while beta gives every account Pro limits.
  - A Paddle webhook could grant a plan from data the checkout carried.
- **The Medium issues found are fixed:**
  - Payment events lost on a failed write.
  - Retired prices downgrading subscribers.
  - Out-of-order events.
  - Unpinned dependencies.
  - Personal data shared between accounts on one device.
  - The API key in URLs.
  - No Content-Security-Policy.
  - Missing request size limits.
  - Webhook replay window.
  - Coupon guessing.
- **One step is needed to activate part of the fixes:** run
  `supabase/security_hardening.sql` in the Supabase SQL editor. Until it runs,
  the functions behave as before, and nothing breaks.
- **Verdict.** Ready for free beta users. Before taking real payments,
  complete the checklist in §9.

## 2. Architecture and trust boundaries

```
Browser / Android app  (untrusted)
   │  Supabase session JWT (Authorization header; no cookies)
   ▼
Supabase
   ├─ Auth            sign-up/in, email confirmation, OTP reset (bcrypt, refresh rotation)
   ├─ PostgREST       RLS on every table; clients use the publishable key only
   └─ Edge Functions  verify the JWT themselves (requireUserId) and use the
                      service role server-side only
        ├─ ai-gateway, receipt-scan  → Gemini (key in function secrets)
        ├─ create-checkout, manage-subscription → Whop / PayPal APIs
        ├─ whop-webhook, paypal-webhook  ← providers (signature-verified)
        ├─ coupon-validate, delete-account, billing-config
        └─ market-proxy, parallel-proxy  (public, fixed upstreams)
GitHub Pages  smartbudget.dgotix.com (static web build, CSP in index.html)
Brevo SMTP    auth emails + support replies from support@dgotix.com (DKIM, DMARC)
```

**Where the data lives:**
- **On the device:** the financial data (transactions, budgets, goals and so on).
- **On the server:** the optional cloud backup is one JSON document per user,
  protected by RLS.
- **Server-side state:**
  - Subscriptions and entitlements.
  - Usage counters.
  - The payment event ids, kept for idempotency.
  - An AI request log holding numbers only, with no prompts or answers.

**Secrets:** service role key, Gemini, Whop, PayPal, Brevo, the Supabase
access token. They are kept only in Supabase function secrets, GitHub secrets
or the providers' dashboards. A scan of the full git history found none
committed. The publishable key in the app is public by design.

## 3. Threat model (main scenarios)

| Actor | Goal | Path | Control |
|---|---|---|---|
| Signed-in user | Read/modify another user's data | PostgREST with own JWT, IDs of others | RLS on every table (tested: 34 checks) |
| Signed-in user | Pro features / AI without paying | Write own entitlement/usage rows; parallel requests | No client write access to entitlements/usage; atomic reservation |
| Anyone | Run up model costs | Many accounts, big payloads | Per-user quotas, global monthly ceilings, body/image size limits |
| Anyone | Fake a payment | Forged or replayed webhook, client-side "success" | HMAC/PayPal verification, 5-min window, idempotency, plan from price map only |
| Attacker with XSS | Exfiltrate data/session | Injected script | Flutter renders no HTML; CSP blocks inline script and unknown hosts |
| Malicious invoice | Prompt injection | Text in the image | Structured schema output, arithmetic checks on device, no tools/privileges for the model |
| Person with the phone | Read another account's data | Shared device | Per-account storage keys, app lock, no auto backup |
| Supply chain | Malicious dependency/action | Floating versions | pubspec.lock enforced, Flutter and actions pinned, supabase-js pinned |
| Domain/account takeover | Hijack site/email | Registrar, GitHub, Supabase, Brevo logins | Owner accounts on 2FA, domain lock, verified sender domain |

## 4. Findings

Status: **Fixed** (in code, verified), **Owner** (needs an action outside the
code), **Accepted** (documented risk).

Paddle has since been replaced by Whop. `whop-webhook` keeps every protection
the findings below gave `paddle-webhook`: the plan only from `billing_prices`,
a 5-minute signature window, delivery-id dedupe that forgets a failed write,
the 256 KB body cap, and refusal before any work without signature headers;
it also reads each membership back from Whop instead of trusting the event
(scenario tests in `supabase/tests`).

| # | Sev. | Component | Finding | Status |
|---|---|---|---|---|
| 1 | High | ai-gateway, receipt-scan | Quota checked, then the model called, then counted: N parallel requests all pass. 10 parallel scans on a 3-scan allowance were all served. | Fixed: `reserve_usage` counts atomically before the call (advisory lock per user); failures give the count back |
| 2 | High | Cost control | Beta (`BETA_ALL_ACCESS`, default on) gives every account Pro quotas, and sign-up is free: no cap on total spend. | Fixed: platform-wide monthly ceilings (AI 5,000 requests, OCR 3,000 scans by default, Edge Function secrets `AI_GLOBAL_MONTHLY_REQUESTS` / `OCR_GLOBAL_MONTHLY_SCANS`) |
| 3 | High | paddle-webhook | For a price missing from `billing_prices`, the plan came from `custom_data.plan`. | Fixed: plan only from the price map; unknown price is ignored |
| 4 | Medium | webhooks | A failed DB write was acknowledged (200) after the event id was stored, so the retry was dropped as a duplicate: a payer could stay on Free. | Fixed: writes throw, event id is removed, 500 makes the provider retry |
| 5 | Medium | webhooks | A price marked inactive (no longer sold) mapped to Free on the next event, downgrading its subscribers. | Fixed: webhooks map retired prices too |
| 6 | Medium | webhooks | An older event delivered late could re-activate a cancelled plan. | Fixed: `subscriptions.provider_event_at`; older events ignored |
| 7 | Medium | paypal-webhook | Activation with an unknown plan id set the user to Free. | Fixed: ignored |
| 8 | Medium | CI / supply chain | No `pubspec.lock` committed (every build resolved new versions); Flutter channel floating; `supabase-js@2` floating; third-party actions on moving tags; workflow tokens with default permissions. | Fixed: lockfile enforced, Flutter 3.47.5 pinned, supabase-js 2.117.2, actions pinned to commits, read-only tokens |
| 9 | Medium | App (device) | AI chat, zakat, categories, emergency savings… stored device-wide: a second account on the same device saw them. | Fixed: per-account keys with one-time adoption |
| 10 | Medium | ai-gateway, receipt-scan | No request size limits (cost inflation). | Fixed: 64 KB / 12 MB bodies, prompt/context caps, image types only |
| 11 | Medium | Web | No Content-Security-Policy. | Fixed: CSP (tested in Chromium on 10 pages; injected script, exfiltration and tracking pixel blocked) |
| 12 | Medium | Android | Auto backup copied app data (financial data, lock settings) to the Google account. | Fixed: `allowBackup=false` |
| 13 | Low | Gemini calls | API key in the URL query string (ends up in logs). | Fixed: `x-goog-api-key` header |
| 14 | Low | paddle-webhook | No timestamp window (replay mitigated only by event id). | Fixed: 5-minute window |
| 15 | Low | coupon-validate | Unlimited guesses. | Fixed: 10 checks per user per hour |
| 16 | Low | profiles | Clients could write `profiles.plan` (unused by the server, so no escalation). | Fixed: column privileges |
| 17 | Low | user_backups | No size limit. | Fixed: 10 MB constraint |
| 18 | Low | Account deletion | Wiped every account's data on the device; AI log rows kept. | Fixed |
| 19 | Low | Web hosting | GitHub Pages can't send HSTS, `frame-ancestors`, `Permissions-Policy`, `X-Content-Type-Options` headers. | Owner: put Cloudflare in front when convenient (§9) |
| 20 | Low | Android | Release builds fall back to the debug key when no release key is configured. | Owner: create the upload key before Play publication |
| 21 | Info | Web/mobile | The Supabase session lives in localStorage / app storage (no HttpOnly cookie, inherent to supabase_flutter). | Accepted: mitigated by CSP and short-lived access tokens |
| 22 | Info | Local features | Pro-only features computed on the device (salary split, smart alerts) can be unlocked by a modified client. | Accepted: no server data or cost involved; metered features are enforced server-side |
| 23 | Info | DNS | No dangling records: `smartbudget` → GitHub Pages, `www` → Namecheap parking, apex/others unset. | Done: `dgotix.com` is verified in GitHub Pages |

**Checked with no issue found:**
- **SQL injection:** queries go through the supabase-js query builder, and the
  SQL functions use parameters only.
- **SSRF:** proxy upstreams are fixed, and parameters select from allow-lists.
- **XSS:** Flutter renders text, not HTML.
- **CSRF:** there are no cookies, and auth uses the Authorization header.
- **Error messages:** they return codes only, with no stack traces or details.
- **Secrets:** none in git history, the bundle or logs.
- **Checkout:** the user comes from the JWT and the price from the server.
- **manage-subscription:** acts only on the caller's own subscription.
- **Card numbers read from receipts:** masked server-side.

### Second pass (10 October 2026)

Scope: everything added since the first pass (sync across devices, wallets,
the Free / Basic / Pro limits, markets, dgotix.com), plus a fresh check of
the whole project: secrets in the full history (185 commits, none found),
RLS on all 32 tables, every Edge Function, the app, Android, CI and the site.

| # | Sev. | Component | Finding | Status |
|---|---|---|---|---|
| 24 | Medium | App lock | The count of wrong PINs lived in memory: closing and reopening the app reset the lock-out, so a 4-digit PIN could be tried without waiting. | Fixed: attempts and the wait are saved on the device and read before the first frame (test: lock-out survives a restart) |
| 25 | Medium | paddle-webhook, paypal-webhook | Public endpoints read bodies of any size, and every forged PayPal delivery made the function call PayPal's API. | Fixed: 256 KB cap; a request without the signature headers (or before the webhook id is set) is refused before reading or calling anything (3 new scenario tests) |
| 26 | Low | create-checkout, coupon-validate | No body size limit. | Fixed: 8 KB |
| 27 | Low (latent) | market-proxy | Once a paid data source is set, anonymous calls could drain its quota. | Fixed: 10-minute cache per category, `Cache-Control` on both proxies |
| 28 | Low | App, payments | Checkout and manage links from the server were opened as given. | Fixed: only https links of the payment providers (now Whop and PayPal) or dgotix.com (`PaymentLinks`, tested) |
| 29 | Low | Android | Screens showed in the recent-apps preview; Android 12+ device-to-device transfer copied app data despite `allowBackup=false`. | Fixed: FLAG_SECURE while the app lock is on; `dataExtractionRules` exclude everything |
| 30 | Low | CI | Supabase CLI ran as `latest`. | Fixed: pinned 2.120.0 |
| 31 | Low | Edge Functions | supabase-js came from the esm.sh build service. | Fixed: `npm:@supabase/supabase-js@2.117.2` (immutable npm release). Its own dependencies still resolve by semver ranges: a `deno.lock` is the next step |
| 32 | Info | dgotix.com | No Content-Security-Policy. | Fixed: CSP (scripts from the site only, moved to `site.js`) and a referrer policy; checked in Chromium |
| 33 | Info | Plan limits | The Free limits (counts, sync, reports…) are checked on the device; a modified client can pass them. Costly features (AI, cloud OCR) stay enforced by the server. | Accepted. Later: check the plan server-side before accepting sync writes |

### Third pass (16 December 2026)

Full read-only audit, then fixes for the two High findings (the full report
is kept outside the repository).

| # | Sev. | Component | Finding | Status |
|---|---|---|---|---|
| 34 | High | Database | The first design's ledgers (`transactions`, `debts`, `goals`… from `schema.sql`), unused by the app, kept owner policies FOR ALL: any signed-in account could write rows of any size through the API and fill the database (31 MB in one statement in a local test; the free plan stops writing at 500 MB, for every user). | Fixed: `legacy_tables_lockdown.sql` (no client insert/update/delete/truncate; reading one's own rows unchanged; nothing dropped). Access tests: 86/86 |
| 35 | High | paypal-webhook | A renewal (`PAYMENT.SALE.COMPLETED`) carries no date, so the stored period end stayed at the first one and the hourly expiry took Pro away from a paying subscriber two days after it. | Fixed: the new period's end is read back from PayPal (`GET /v1/billing/subscriptions/{id}`); lifecycle test renewal + expiry sweep |

| 36 | Medium | Auth | A new password left every other session signed in (a stolen session or a lost phone kept access), and there was no way to end them. | Fixed: after a password reset the other sessions are revoked (`signOut(scope: others)`); Settings has «Sign out of all devices» (`scope: global`) |

| 37 | Medium | Database | Seven daily snapshots of a cloud copy of up to 10 MB: about 80 MB per account, a handful of accounts filled the free plan; an account that stopped syncing kept its snapshots for ever. | Fixed: `snapshot_retention.sql` — the newest snapshot on FREE, three on PRO and the trial (the newest always kept, a daily clean-up for every account), cloud copy 5 MB (1 MB the first week); `snapshot_retention_test.sql` |
| 38 | Medium | Auth | No two-step verification: a leaked or reused password was enough to open an account and its whole financial history. | Fixed (optional for each user): Settings → Security → «Two-step verification» with an authenticator app (TOTP, Supabase Auth MFA). Once on, a sign-in with the password only (aal1) opens only the code screen and syncs nothing; the database (`mfa.sql`, a restrictive `mfa_required` policy on every user table) and every server function (`mfa_required`, 401) refuse it until the code is given (aal2). Turning it on signs out the other devices. Tests: `mfa_test.sql` 10/10, functions 76/76 |
| 39 | Low | Database | L-2: the API roles kept TRUNCATE, REFERENCES and TRIGGER on public tables; row security does not cover TRUNCATE. | Fixed: `lows_hardening.sql` revokes them on every public table and for future tables; `lows_test.sql` |
| 40 | Low | Database | L-3: which AI providers and models are switched on was readable by anyone with the public key. | Fixed: read policies dropped; only the server (service role) reads them; `lows_test.sql` |
| 41 | Low | coupon-validate | L-8: the hourly limit on coupon checks counted, then recorded, in two steps: parallel requests could all pass. | Fixed: one atomic database counter (`rate_limit_hit`), closed when unreachable; functions test 12 checks at once → 2 refused |
| 42 | Low | App | L-7: the beta switch (everything unlocked) defaults to ON in the app while the server defaults to OFF. | Accepted: every release workflow (web, Android, CI) sets `BETA_ALL_ACCESS=false` explicitly, and the server decides limits anyway; the app tests rely on the beta default |
| 43 | Low | Database | L-9: reports on AI answers were kept for ever. | Fixed: removed after a year by the daily clean-up (`purge_old_rows`); `lows_test.sql` |

## 5. Verification

| What | How | Result |
|---|---|---|
| Access control (IDOR/BOLA, privilege escalation) | `supabase/tests/access_control_test.sql`: 34 attempts as user A and as anon against Supabase-like grants + RLS | 34/34 blocked/allowed as expected; reopening two holes makes it fail |
| Atomic quotas | 20 concurrent `reserve_usage` calls on Postgres 16, limit 5 | exactly 5 `ok`, counter = 5 |
| Payments and limits end to end | `supabase/tests/functions_test.ts`: 15 scenarios through the real function handlers (in-memory DB, stubbed providers) | 15/15; the previous code fails 8 |
| Database setup | `setup_all.sql` applied twice on a fresh Postgres | succeeds (re-runnable) |
| CSP | built site in Chromium, 10 pages + attack probes | no violations; attacks blocked |
| Regression | Flutter analyze + 480 tests; Deno unit tests | pass |

The new **Security tests** workflow runs the access-control and the
function scenarios on every push.

Not tested here: live Whop/PayPal sandboxes, a real Android device,
production HTTP headers (the sandbox can't reach the domain).

## 6. MFA readiness

Supabase Auth supports TOTP MFA without a rebuild:

1. Enable MFA in Authentication → Settings.
2. Add enrollment and challenge screens using `supabase.auth.mfa`.
3. For sensitive actions (delete account, manage subscription), have
   `requireUserId` also return the token's `aal` claim, and require `aal2`
   once the user has a factor.

## 7. Monitoring

**What exists today:**
- Supabase Auth audit logs (sign-ins, password resets, user changes).
- `billing_events` (every payment event id).
- `ai_request_log` (per request: model, latency, tokens, cost estimate and
  error code, including `global_limit`).

**Recommended:**
- A weekly look at Auth logs for failed sign-in bursts.
- Budget alerts in Google Cloud for the Gemini key.
- Supabase usage alerts.

## 8. Security score (current, after the SQL is run)

| Area | Score |
|---|---|
| Authentication | 72 |
| Authorization | 88 |
| API security | 80 |
| Database | 84 |
| Payment security | 80 |
| File upload (receipt images) | 82 |
| Mobile | 65 |
| Web | 72 |
| Infrastructure | 72 |
| Monitoring | 45 |
| **Overall** | **74 / 100** (first pass); **≈ 80 / 100** after the second pass |

**What would raise it:**
- MFA for users.
- A release signing key.
- Cloudflare in front of the site (headers, WAF, rate limits).
- Alerting.
- Encrypted on-device storage.
- A live payment sandbox test.

## 9. Before real payments and public launch

1. **Run `supabase/security_hardening.sql`** in the Supabase SQL editor.
   Then run **`supabase/subscription_lifecycle.sql`**: payment webhooks need
   it (until it runs they answer 500 and the providers retry).
   Then **`supabase/abuse_limits.sql`** (limits against mass sign-ups; until
   it runs the previous limits apply).
2. **Turn beta off when paid plans go live:** set the Edge Function secret
   `BETA_ALL_ACCESS=false` (and build the app with `BETA_ALL_ACCESS=false`).
3. **Payments:**
   - Fill `billing_prices` with the real Whop/PayPal ids.
   - Set the webhook secrets: `WHOP_WEBHOOK_SECRET`, `PAYPAL_WEBHOOK_ID`.
   - Run one full sandbox purchase, renewal and cancellation for each
     provider.
4. **Gemini:** the key is on the free tier (no billing, so no charges, but
   Google may use free-tier content to improve its products). Before the
   public launch, move to the paid tier with a budget alert, restrict the
   key to the Generative Language API, and say in the privacy policy that
   receipts and AI questions are processed by Google Gemini.
5. **Supabase Auth settings:** done: email OTP expiry is 15 minutes, the
   minimum password is 8 characters (letters and digits), and secure email
   change is on. Done: Auth rate limits lowered (emails 10/hour, OTP checks
   10 and sign-ups/sign-ins 20 per 5 minutes per IP), and Cloudflare
   Turnstile CAPTCHA is on for sign-up, sign-in and password reset (site key
   in the build settings, secret key in Supabase only). Android needs a build
   made after the site key was added.
6. **Android:** create the upload/release key, and store it in GitHub
   secrets.
7. **GitHub Pages:** done: `dgotix.com` is verified for the account.
8. **Later:**
   - Cloudflare proxy (HSTS, frame-ancestors, Permissions-Policy, WAF,
     rate limits).
   - Encrypted on-device storage.
   - MFA.
