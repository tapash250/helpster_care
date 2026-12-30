// Helpster Care — Daily Analytics & Materialized Cache Refresh Edge Function.
import { ok } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "analytics.view");
  if (permErr) return permErr;

  const today = new Date().toISOString().slice(0, 10);
  const { count: patientCount } = await auth.client
    .from("patients")
    .select("id", { count: "exact", head: true })
    .eq("is_deleted", false);
  const { count: pendingApprovals } = await auth.client
    .from("approvals")
    .select("id", { count: "exact", head: true })
    .eq("status", "PENDING");

  const snapshot = {
    metric_date: today,
    total_patients: patientCount ?? 0,
    pending_approvals: pendingApprovals ?? 0,
    refreshed_at: new Date().toISOString(),
  };

  await writeAuditLog(auth, {
    action: "DAILY_ANALYTICS_REFRESHED",
    entity: "analytics_daily",
    newValues: snapshot,
    edgeFunction: "daily-analytics",
  });

  return withCors(ok({ snapshot }, "Daily analytics snapshot computed."));
});
