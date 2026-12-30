// Helpster Care — Assign Doctor Edge Function.
import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "doctor.assign");
  if (permErr) return permErr;

  let body: { patient_id?: string; doctor_user_id?: string };
  try {
    body = (await req.json()) as { patient_id?: string; doctor_user_id?: string };
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }
  if (!body.patient_id || !body.doctor_user_id) {
    return withCors(fail("VALIDATION_ERROR", "patient_id and doctor_user_id are required.", 400));
  }

  const { data, error } = await auth.client
    .from("patient_assignments")
    .upsert(
      {
        patient_id: body.patient_id,
        user_id: body.doctor_user_id,
        role: "DOCTOR",
        assigned_by: auth.userId,
        is_active: true,
      },
      { onConflict: "patient_id,user_id" },
    )
    .select("*")
    .single();

  if (error || !data) {
    return withCors(fail("DOCTOR_ASSIGN_FAILED", "Could not assign doctor to patient.", 400));
  }

  await auth.client.from("activity_timeline").insert({
    patient_id: body.patient_id,
    actor_id: auth.userId,
    event_type: "DOCTOR_ASSIGNMENT",
    description: `Assigned attending doctor ${body.doctor_user_id}.`,
  });

  await writeAuditLog(auth, {
    action: "DOCTOR_ASSIGNED",
    entity: "patient_assignments",
    entityId: String(data.id),
    newValues: { patient_id: body.patient_id, doctor_user_id: body.doctor_user_id },
    edgeFunction: "assign-doctor",
  });

  return withCors(ok({ assignment: data }, "Doctor assigned."));
});
