// Helpster Care — Push & In-App Notification Dispatch Edge Function.
import { ok, fail } from "../_shared/response.ts";
import { handleCors, withCors, requireAuth, requirePermission, writeAuditLog } from "../_shared/auth.ts";

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;
  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;
  const permErr = await requirePermission(auth, "notification.send");
  if (permErr) return permErr;

  let body: { recipient_id?: string; title?: string; body?: string; severity?: string };
  try {
    body = (await req.json()) as { recipient_id?: string; title?: string; body?: string; severity?: string };
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }
  if (!body.recipient_id || !body.title?.trim() || !body.body?.trim()) {
    return withCors(fail("VALIDATION_ERROR", "recipient_id, title, and body are required.", 400));
  }

  const { data, error } = await auth.client
    .from("notifications")
    .insert({
      recipient_id: body.recipient_id,
      title: body.title.trim(),
      body: body.body.trim(),
      severity: (body.severity ?? "INFO").toUpperCase(),
      is_read: false,
    })
    .select("*")
    .single();

  if (error || !data) {
    return withCors(fail("NOTIFICATION_FAILED", "Could not enqueue notification.", 400));
  }

  await writeAuditLog(auth, {
    action: "NOTIFICATION_SENT",
    entity: "notifications",
    entityId: String(data.id),
    newValues: { recipient_id: body.recipient_id, severity: data.severity },
    edgeFunction: "send-push-notification",
  });

  return withCors(ok({ notification: data }, "Notification queued."));
});
