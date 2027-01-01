// Helpster Care — Create OT Schedule Edge Function.
// Enforces strict OT room + time window double-booking prevention (AGENTS.md §6A).

import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

interface CreateOtInput {
  patient_id: string;
  hospital_id: string;
  operating_theatre_id: string;
  surgeon_id?: string | null;
  procedure_name: string;
  scheduled_start: string;
  scheduled_end: string;
  notes?: string | null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "patient.update");
  if (permErr) return permErr;

  let body: CreateOtInput;
  try {
    body = (await req.json()) as CreateOtInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  if (!body.patient_id || !body.operating_theatre_id || !body.scheduled_start || !body.scheduled_end) {
    return withCors(fail("VALIDATION_ERROR", "patient_id, operating_theatre_id, scheduled_start, and scheduled_end are required.", 400));
  }
  if (new Date(body.scheduled_end) <= new Date(body.scheduled_start)) {
    return withCors(fail("INVALID_TIME_RANGE", "scheduled_end must be after scheduled_start.", 400));
  }

  // Strict double-booking check on the same OT room.
  const { data: conflicts } = await auth.client
    .from("ot_schedules")
    .select("id, scheduled_start, scheduled_end")
    .eq("operating_theatre_id", body.operating_theatre_id)
    .neq("status", "CANCELLED")
    .lt("scheduled_start", body.scheduled_end)
    .gt("scheduled_end", body.scheduled_start);

  if (conflicts && conflicts.length > 0) {
    return withCors(
      fail("OT_DOUBLE_BOOKING", "Selected operating theatre is already booked during this time window.", 409),
    );
  }

  const { data: slot, error } = await auth.client
    .from("ot_schedules")
    .insert({
      patient_id: body.patient_id,
      hospital_id: body.hospital_id,
      operating_theatre_id: body.operating_theatre_id,
      surgeon_id: body.surgeon_id ?? null,
      procedure_name: body.procedure_name?.trim() || "Scheduled Procedure",
      scheduled_start: body.scheduled_start,
      scheduled_end: body.scheduled_end,
      status: "SCHEDULED",
      notes: body.notes?.trim() ?? null,
      created_by: auth.userId,
    })
    .select("*")
    .single();

  if (error || !slot) {
    return withCors(fail("OT_SCHEDULE_FAILED", "Could not create OT schedule.", 400));
  }

  await auth.client.from("activity_timeline").insert({
    patient_id: body.patient_id,
    actor_id: auth.userId,
    event_type: "OT_SCHEDULED",
    description: `Scheduled OT procedure: ${body.procedure_name ?? "Surgery"} at ${body.scheduled_start}.`,
  });

  await writeAuditLog(auth, {
    action: "OT_SCHEDULE_CREATED",
    entity: "ot_schedules",
    entityId: String(slot.id),
    newValues: { operating_theatre_id: body.operating_theatre_id, scheduled_start: body.scheduled_start },
    edgeFunction: "create-ot-schedule",
  });

  return withCors(ok({ ot_schedule: slot }, "OT slot scheduled."));
});
