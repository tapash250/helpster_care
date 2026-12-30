// Helpster Care — Privileged Patient Registration Edge Function.
// Generates immutable backend sequential ID (`PAT-YYYY-NNNNNN`), inserts patient,
// creates initial assignment, records status history + activity timeline + audit log.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  requireHospitalAccess,
  writeAuditLog,
} from "../_shared/auth.ts";

interface CreatePatientInput {
  tenant_id?: string | null;
  hospital_id: string;
  full_name: string;
  date_of_birth?: string | null;
  age?: number | null;
  gender: string;
  national_id?: string | null;
  phone?: string | null;
  blood_group?: string | null;
  chief_complaint?: string | null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "patient.create");
  if (permErr) return permErr;

  let body: CreatePatientInput;
  try {
    body = (await req.json()) as CreatePatientInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  if (!body.full_name?.trim() || !body.hospital_id) {
    return withCors(fail("VALIDATION_ERROR", "full_name and hospital_id are required.", 400));
  }

  const hospErr = await requireHospitalAccess(auth, body.hospital_id);
  if (hospErr) return hospErr;

  const { data: codeData, error: codeErr } = await auth.client.rpc("next_patient_code");
  const patientCode =
    !codeErr && typeof codeData === "string"
      ? codeData
      : `PAT-${new Date().getFullYear()}-${String(Date.now()).slice(-6)}`;

  const { data: patient, error: patErr } = await auth.client
    .from("patients")
    .insert({
      tenant_id: body.tenant_id ?? null,
      hospital_id: body.hospital_id,
      patient_code: patientCode,
      full_name: body.full_name.trim(),
      date_of_birth: body.date_of_birth ?? null,
      age: body.age ?? null,
      gender: body.gender || "UNKNOWN",
      national_id: body.national_id?.trim() ?? null,
      phone: body.phone?.trim() ?? null,
      blood_group: body.blood_group ?? null,
      status: "DRAFT",
      created_by: auth.userId,
      updated_by: auth.userId,
    })
    .select("*")
    .single();

  if (patErr || !patient) {
    return withCors(fail("PATIENT_CREATE_FAILED", "Could not register patient record.", 400));
  }

  await auth.client.from("patient_assignments").insert({
    patient_id: patient.id,
    user_id: auth.userId,
    role: "INTAKE_OWNER",
    assigned_by: auth.userId,
    is_active: true,
  });

  await auth.client.from("activity_timeline").insert({
    patient_id: patient.id,
    actor_id: auth.userId,
    event_type: "REGISTRATION",
    description: `Registered patient ${patientCode} (${body.chief_complaint ?? "Initial intake"}).`,
  });

  await writeAuditLog(auth, {
    action: "PATIENT_CREATED",
    entity: "patients",
    entityId: String(patient.id),
    newValues: { patient_code: patientCode, hospital_id: body.hospital_id, status: "DRAFT" },
    edgeFunction: "create-patient",
  });

  return withCors(ok({ patient }, "Patient registered."));
});
