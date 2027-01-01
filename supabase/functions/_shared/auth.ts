// Shared authentication, authorization, CORS, and immutable audit helpers
// for all Helpster Care v2.0.0 Supabase Edge Functions.
// Uses caller JWT with RLS intact — never exposes secrets or raw SQL errors.

import { createClient, type SupabaseClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";
import { fail } from "./response.ts";

export const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-device-id",
  "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
};

export interface AuthContext {
  client: SupabaseClient;
  userId: string;
  email: string;
  ipAddress: string;
  deviceId: string;
}

export function handleCors(req: Request): Response | null {
  if (req.method === "OPTIONS") {
    return new Response("ok", { status: 200, headers: CORS_HEADERS });
  }
  return null;
}

export function withCors(res: Response): Response {
  const headers = new Headers(res.headers);
  for (const [k, v] of Object.entries(CORS_HEADERS)) {
    headers.set(k, v);
  }
  return new Response(res.body, { status: res.status, headers });
}

/**
 * Authenticates the caller via Supabase Auth using their Bearer JWT and returns
 * an RLS-bound Supabase client.
 */
export async function requireAuth(req: Request): Promise<AuthContext | Response> {
  const authHeader = req.headers.get("Authorization");
  if (!authHeader || !authHeader.startsWith("Bearer ")) {
    return withCors(fail("UNAUTHORIZED", "Missing or invalid authorization token.", 401));
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  if (!supabaseUrl || !supabaseAnonKey) {
    return withCors(fail("SERVER_MISCONFIGURED", "Backend environment is not configured.", 500));
  }

  const client = createClient(supabaseUrl, supabaseAnonKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false, autoRefreshToken: false },
  });

  const { data, error } = await client.auth.getUser();
  if (error || !data.user) {
    return withCors(fail("UNAUTHORIZED", "Invalid or expired session token.", 401));
  }

  return {
    client,
    userId: data.user.id,
    email: data.user.email ?? "",
    ipAddress: req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown",
    deviceId: req.headers.get("x-device-id") ?? "unknown",
  };
}

/** Verifies an explicit RBAC permission via Postgres `has_permission(code)`. */
export async function requirePermission(
  ctx: AuthContext,
  permissionCode: string,
): Promise<Response | null> {
  const { data, error } = await ctx.client.rpc("has_permission", {
    p_permission: permissionCode,
  });
  if (error || data !== true) {
    return withCors(
      fail("FORBIDDEN", `Permission '${permissionCode}' is required for this operation.`, 403),
    );
  }
  return null;
}

/** Verifies hospital ReBAC scope via Postgres `can_access_hospital(hospital_id)`. */
export async function requireHospitalAccess(
  ctx: AuthContext,
  hospitalId: string,
): Promise<Response | null> {
  const { data, error } = await ctx.client.rpc("can_access_hospital", {
    p_hospital_id: hospitalId,
  });
  if (error || data !== true) {
    return withCors(
      fail("HOSPITAL_SCOPE_DENIED", "Access denied: hospital is outside your authorized scope.", 403),
    );
  }
  return null;
}

/** Appends an immutable compliance entry to `audit_logs`. */
export async function writeAuditLog(
  ctx: AuthContext,
  entry: {
    action: string;
    entity: string;
    entityId?: string | null;
    oldValues?: Record<string, unknown> | null;
    newValues?: Record<string, unknown> | null;
    edgeFunction: string;
  },
): Promise<void> {
  await ctx.client.from("audit_logs").insert({
    user_id: ctx.userId,
    action: entry.action,
    entity: entry.entity,
    entity_id: entry.entityId ?? null,
    old_values: entry.oldValues ?? null,
    new_values: entry.newValues ?? null,
    ip_address: ctx.ipAddress,
    device_id: ctx.deviceId,
    edge_function: entry.edgeFunction,
  });
}

/** Computes a deterministic SHA-256 verification hash for QR-embedded documents. */
export async function computeQrHash(payload: string): Promise<string> {
  const bytes = new TextEncoder().encode(payload);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("")
    .slice(0, 32);
}
