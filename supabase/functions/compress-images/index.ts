// Helpster Care — Medical Image Compression & Thumbnail Metadata Edge Function.
import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "document.upload");
  if (permErr) return permErr;

  let body: { document_id?: string; compressed_bytes?: number; thumbnail_path?: string };
  try {
    body = (await req.json()) as { document_id?: string; compressed_bytes?: number; thumbnail_path?: string };
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }
  if (!body.document_id) {
    return withCors(fail("VALIDATION_ERROR", "document_id is required.", 400));
  }

  await writeAuditLog(auth, {
    action: "IMAGE_COMPRESSION_RECORDED",
    entity: "documents",
    entityId: body.document_id,
    newValues: {
      compressed_bytes: body.compressed_bytes ?? null,
      thumbnail_path: body.thumbnail_path ?? null,
    },
    edgeFunction: "compress-images",
  });

  return withCors(
    ok({ document_id: body.document_id, status: "OPTIMIZED" }, "Image optimization metadata recorded."),
  );
});
