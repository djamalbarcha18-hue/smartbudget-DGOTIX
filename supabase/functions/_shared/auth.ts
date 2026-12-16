// JWT verification + Supabase clients for SmartBudget Edge Functions.
//
// Every request must carry the caller's Supabase session JWT
// (Authorization: Bearer <access_token>). We resolve it to a user id with the
// anon client, then use the SERVICE-ROLE client (which bypasses RLS) for the
// privileged reads/writes on the encrypted-key table.
import {
  createClient,
  type SupabaseClient,
} from "npm:@supabase/supabase-js@2.117.2";

export class HttpError extends Error {
  constructor(public status: number, public code: string) {
    super(code);
  }
}

/**
 * A project API key provided by Supabase to every Edge Function: the legacy
 * JWT key when the project has one, otherwise the new-style key from the
 * JSON map (`{"default": "sb_..."}`) Supabase provides alongside.
 */
function projectKey(legacy: string, map: string): string | undefined {
  const key = Deno.env.get(legacy);
  if (key) return key;
  try {
    const keys = JSON.parse(Deno.env.get(map) ?? "{}") as Record<
      string,
      string
    >;
    return keys["default"] ?? Object.values(keys)[0];
  } catch {
    return undefined;
  }
}

/** Service-role client — bypasses RLS. NEVER expose its key to clients. */
export function serviceClient(): SupabaseClient {
  const url = Deno.env.get("SUPABASE_URL");
  const key = projectKey("SUPABASE_SERVICE_ROLE_KEY", "SUPABASE_SECRET_KEYS");
  if (!url || !key) throw new HttpError(500, "server_misconfigured");
  return createClient(url, key, { auth: { persistSession: false } });
}

/** The verified caller, with what the usage limits need to know. */
export interface Account {
  id: string;
  /** When the account was created (null: unknown, treated as new). */
  createdAt: string | null;
  emailConfirmed: boolean;
}

/** Resolves the caller's JWT to a verified account, or throws HttpError(401). */
export async function requireAccount(req: Request): Promise<Account> {
  const header = req.headers.get("Authorization") ?? "";
  const token = header.replace(/^Bearer\s+/i, "").trim();
  if (!token) throw new HttpError(401, "missing_token");

  const url = Deno.env.get("SUPABASE_URL");
  const anon = projectKey("SUPABASE_ANON_KEY", "SUPABASE_PUBLISHABLE_KEYS");
  if (!url || !anon) throw new HttpError(500, "server_misconfigured");

  const client = createClient(url, anon, {
    global: { headers: { Authorization: `Bearer ${token}` } },
    auth: { persistSession: false },
  });
  const { data, error } = await client.auth.getUser(token);
  if (error || !data.user) throw new HttpError(401, "invalid_token");
  const u = data.user;
  // Two-step verification: an account with a verified authenticator must
  // have finished the code step (aal2) before any function answers it.
  const verified = (u.factors ?? []).some((f: { status?: string }) =>
    f.status === "verified"
  );
  if (verified && tokenAal(token) !== "aal2") {
    throw new HttpError(401, "mfa_required");
  }
  return {
    id: u.id,
    createdAt: u.created_at ?? null,
    emailConfirmed: Boolean(u.email_confirmed_at ?? u.confirmed_at),
  };
}

/** The `aal` claim of a JWT already checked by `auth.getUser` ("aal1" if absent). */
export function tokenAal(token: string): string {
  try {
    const part = token.split(".")[1] ?? "";
    const b64 = part.replace(/-/g, "+").replace(/_/g, "/");
    const pad = b64 + "=".repeat((4 - (b64.length % 4)) % 4);
    const claims = JSON.parse(atob(pad));
    return typeof claims.aal === "string" ? claims.aal : "aal1";
  } catch {
    return "aal1";
  }
}

/** Resolves the caller's JWT to a verified user id, or throws HttpError(401). */
export async function requireUserId(req: Request): Promise<string> {
  return (await requireAccount(req)).id;
}
