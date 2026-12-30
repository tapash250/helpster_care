// Helpster Care — Scoped Dashboard KPI Generator Edge Function.
import { ok } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "dashboard.view");
  if (permErr) return permErr;

  const [patientsRes, approvalsRes, bedsRes, invoicesRes, paymentsRes] = await Promise.all([
    auth.client.from("patients").select("id, status", { count: "exact" }).eq("is_deleted", false),
    auth.client.from("approvals").select("id, status", { count: "exact" }).eq("status", "PENDING"),
    auth.client.from("beds").select("id, status, is_icu"),
    auth.client.from("invoices").select("total_amount, paid_amount, due_amount, payment_status").eq("is_deleted", false),
    auth.client.from("payments").select("amount, method").eq("status", "COMPLETED").eq("is_deleted", false),
  ]);

  const beds = bedsRes.data ?? [];
  const totalBeds = beds.length;
  const occupiedBeds = beds.filter((b) => b.status === "OCCUPIED").length;
  const openIcuBeds = beds.filter((b) => b.is_icu && b.status === "AVAILABLE").length;

  const invoices = invoicesRes.data ?? [];
  const totalBilled = invoices.reduce((s, i) => s + Number(i.total_amount ?? 0), 0);
  const totalDue = invoices.reduce((s, i) => s + Number(i.due_amount ?? 0), 0);

  const payments = paymentsRes.data ?? [];
  const totalCollected = payments.reduce((s, p) => s + Number(p.amount ?? 0), 0);

  return withCors(
    ok({
      total_patients: patientsRes.count ?? 0,
      pending_approvals: approvalsRes.count ?? 0,
      total_beds: totalBeds,
      occupied_beds: occupiedBeds,
      available_beds: Math.max(totalBeds - occupiedBeds, 0),
      open_icu_beds: openIcuBeds,
      occupancy_rate: totalBeds > 0 ? Number((occupiedBeds / totalBeds).toFixed(3)) : 0,
      total_billed: totalBilled,
      total_collected: totalCollected,
      total_due: totalDue,
      generated_at: new Date().toISOString(),
    }),
  );
});
