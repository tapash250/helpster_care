// Helpster Care — Assign Hospital & Bed Edge Function.
// Enforces ICU & Reserved bed lock guards before assigning a patient to a hospital/bed.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  requireHospitalAccess,
  writeAuditLog,
} from "../_shared/auth.ts";

interface AssignHospitalInput {
  patient_id: string;
  hospital_id: string;
  bed_id?: string | null;
  override_lock?: boolean;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "hospital.assign");
  if (permErr) return permErr;

  let body: AssignHospitalInput;
  try {
    body = (await req.json()) as AssignHospitalInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  if (!body.patient_id || !body.hospital_id) {
    return withCors(fail("VALIDATION_ERROR", "patient_id and hospital_id are required.", 400));
  }

  const hospErr = await requireHospitalAccess(auth, body.hospital_id);
  if (hospErr) return hospErr;

  if (body.bed_id) {
    const { data: bed } = await auth.client
      .from("beds")
      .select("id, bed_number, status, is_icu, lock_reason")
      .eq("id", body.bed_id)
      .maybeSingle();

    if (!bed) {
      return withCors(fail("BED_NOT_FOUND", "Bed not found in authorized hospital scope.", 404));
    }
    if ((bed.is_icu || bed.status === "RESERVED") && !body.override_lock) {
      return withCors(
        fail("BED_LOCK_GUARD", `Bed ${bed.bed_number} is protected (${bed.is_icu ? "ICU" : "RESERVED"}). Explicit override required.`, 409),
      );
    }
    if (bed.status !== "AVAILABLE" && !body.override_lock) {
      return withCors(fail("BED_UNAVAILABLE", `Bed ${bed.bed_number} is currently ${bed.status}.`, 409));
    }

    await auth.client
      .from("beds")
      .update({ status: "OCCUPIED", patient_id: body.patient_id, last_updated: new Date().toISOString() })
      .eq("id", body.bed_id);
  }

  const { data: patient, error } = await auth.client
    .from("patients")
    .update({ hospital_id: body.hospital_id, status: "ADMITTED", updated_by: auth.userId })
    .eq("id", body.patient_id)
    .select("*")
    .single();

  if (error || !patient) {
    return withCors(fail("ASSIGN_HOSPITAL_FAILED", "Could not assign patient to hospital.", 400));
  }

  await auth.client.from("activity_timeline").insert({
    patient_id: body.patient_id,
    actor_id: auth.userId,
    event_type: "HOSPITAL_ASSIGNMENT",
    description: `Assigned to hospital ${body.hospital_id}${body.bed_id ? ` (bed ${body.bed_id})` : ""}.`,
  });

  await writeAuditLog(auth, {
    action: "HOSPITAL_ASSIGNED",
    entity: "patients",
    entityId: body.patient_id,
    newValues: { hospital_id: body.hospital_id, bed_id: body.bed_id ?? null },
    edgeFunction: "assign-hospital",
  });

  return withCors(ok({ patient }, "Hospital assignment completed."));
});
