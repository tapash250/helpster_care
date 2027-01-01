// Helpster Care — Authorized Patient PDF Export Edge Function.
import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog, computeQrHash } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "patient.export");
  if (permErr) return permErr;

  let body: { patient_id?: string; tenant_id?: string };
  try {
    body = (await req.json()) as { patient_id?: string; tenant_id?: string };
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }
  if (!body.patient_id) {
    return withCors(fail("VALIDATION_ERROR", "patient_id is required.", 400));
  }

  const { data: patient, error } = await auth.client
    .from("patients")
    .select("id, patient_code, full_name, age, gender, status, hospital_id, created_at")
    .eq("id", body.patient_id)
    .maybeSingle();

  if (error || !patient) {
    return withCors(fail("PATIENT_NOT_FOUND", "Patient not found or outside authorized scope.", 404));
  }

  const qrHash = await computeQrHash(`${patient.id}:${patient.patient_code}:${Date.now()}`);
  const storagePath = `Storage/${body.tenant_id ?? "default"}/exports/${patient.patient_code}-${qrHash.slice(0, 8)}.pdf`;

  await writeAuditLog(auth, {
    action: "PATIENT_PDF_EXPORTED",
    entity: "patients",
    entityId: String(patient.id),
    newValues: { qr_verification_hash: qrHash, storage_path: storagePath },
    edgeFunction: "export-patient-pdf",
  });

  return withCors(
    ok({ patient, qr_verification_hash: qrHash, storage_path: storagePath }, "Patient export bundle prepared."),
  );
});
