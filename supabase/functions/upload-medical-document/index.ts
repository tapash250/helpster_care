// Helpster Care — Secure Medical Document Upload Edge Function.
// Validates MIME allowlist, file size (<=25 MB), SHA-256 checksum, builds immutable
// UUID path in private bucket `patients`, records `documents` + `storage_metadata`.

import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

const ALLOWED_MIME_TYPES = new Set([
  "application/pdf",
  "image/jpeg",
  "image/png",
  "image/webp",
  "application/dicom",
]);
const MAX_BYTES = 25 * 1024 * 1024;

interface UploadDocInput {
  tenant_id: string;
  hospital_id?: string | null;
  patient_id: string;
  category_code: string;
  title: string;
  mime_type: string;
  size_bytes: number;
  checksum_sha256: string;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "document.upload");
  if (permErr) return permErr;

  let body: UploadDocInput;
  try {
    body = (await req.json()) as UploadDocInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  if (!ALLOWED_MIME_TYPES.has(body.mime_type)) {
    return withCors(fail("UNSUPPORTED_MIME", "Unsupported medical document MIME type.", 400));
  }
  if (!body.size_bytes || body.size_bytes <= 0 || body.size_bytes > MAX_BYTES) {
    return withCors(fail("INVALID_FILE_SIZE", "File size must be between 1 byte and 25 MB.", 400));
  }
  if (!body.patient_id || !body.tenant_id || !body.checksum_sha256?.trim()) {
    return withCors(fail("VALIDATION_ERROR", "tenant_id, patient_id, and checksum_sha256 are required.", 400));
  }

  const ext = body.mime_type.split("/")[1] || "bin";
  const category = (body.category_code || "OTHER").toLowerCase();
  const storagePath = `Storage/${body.tenant_id}/patients/${body.patient_id}/${category}/${crypto.randomUUID()}.${ext}`;

  const { data: doc, error } = await auth.client
    .from("documents")
    .insert({
      patient_id: body.patient_id,
      title: body.title?.trim() || "Medical Document",
      storage_path: storagePath,
      mime_type: body.mime_type,
      size_bytes: body.size_bytes,
      checksum: body.checksum_sha256.trim(),
      uploaded_by: auth.userId,
    })
    .select("*")
    .single();

  if (error || !doc) {
    return withCors(fail("DOCUMENT_RECORD_FAILED", "Could not register medical document.", 400));
  }

  await auth.client.from("storage_metadata").insert({
    tenant_id: body.tenant_id,
    hospital_id: body.hospital_id ?? null,
    bucket_name: "patients",
    storage_path: storagePath,
    mime_type: body.mime_type,
    size_bytes: body.size_bytes,
    checksum_sha256: body.checksum_sha256.trim(),
    uploaded_by: auth.userId,
  });

  const { data: signed } = await auth.client.storage
    .from("patients")
    .createSignedUploadUrl(storagePath);

  await writeAuditLog(auth, {
    action: "MEDICAL_DOCUMENT_UPLOADED",
    entity: "documents",
    entityId: String(doc.id),
    newValues: { storage_path: storagePath, mime_type: body.mime_type, size_bytes: body.size_bytes },
    edgeFunction: "upload-medical-document",
  });

  return withCors(
    ok({ document: doc, storage_path: storagePath, signed_upload_url: signed?.signedUrl ?? null }, "Document upload initialized."),
  );
});
