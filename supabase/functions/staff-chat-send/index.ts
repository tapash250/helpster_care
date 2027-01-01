// Helpster Care v2.0.0 — Hospital-Scoped Staff Chat Send Edge Function.
// Enforces hospital isolation (`can_access_chat_thread`), validates optional patient
// reference stays within the same hospital, persists message, and writes audit log.

import { ok, fail } from "../_shared/response.ts";
import {
  handleCors,
  withCors,
  requireAuth,
  requirePermission,
  writeAuditLog,
} from "../_shared/auth.ts";

interface SendChatInput {
  thread_id: string;
  body: string;
  patient_ref_id?: string | null;
  client_temp_id?: string | null;
}

Deno.serve(async (req: Request): Promise<Response> => {
  const cors = handleCors(req);
  if (cors) return cors;

  const auth = await requireAuth(req);
  if (auth instanceof Response) return auth;

  const permErr = await requirePermission(auth, "chat.send");
  if (permErr) return permErr;

  let input: SendChatInput;
  try {
    input = (await req.json()) as SendChatInput;
  } catch {
    return withCors(fail("INVALID_JSON", "Request body must be valid JSON.", 400));
  }

  const bodyText = (input.body ?? "").trim();
  if (!input.thread_id || !bodyText) {
    return withCors(fail("VALIDATION_ERROR", "thread_id and non-empty body are required.", 400));
  }

  const { data: thread, error: threadErr } = await auth.client
    .from("chat_threads")
    .select("id, tenant_id, hospital_id, thread_type")
    .eq("id", input.thread_id)
    .maybeSingle();

  if (threadErr || !thread) {
    return withCors(fail("CHAT_ACCESS_DENIED", "Chat thread not found or outside your hospital scope.", 403));
  }

  if (input.patient_ref_id) {
    const { data: pat } = await auth.client
      .from("patients")
      .select("id, hospital_id")
      .eq("id", input.patient_ref_id)
      .maybeSingle();
    if (!pat || (thread.thread_type !== "CROSS_HOSPITAL" && pat.hospital_id !== thread.hospital_id)) {
      return withCors(
        fail("CROSS_HOSPITAL_PHI_BLOCKED", "Referenced patient does not belong to this hospital channel.", 403),
      );
    }
  }

  const { data: profile } = await auth.client
    .from("users")
    .select("full_name")
    .eq("id", auth.userId)
    .maybeSingle();

  const senderName = String(profile?.full_name ?? auth.email ?? "Staff");

  const { data: message, error: msgErr } = await auth.client
    .from("chat_messages")
    .insert({
      tenant_id: thread.tenant_id,
      hospital_id: thread.hospital_id,
      thread_id: thread.id,
      sender_id: auth.userId,
      sender_name: senderName,
      body: bodyText,
      patient_ref_id: input.patient_ref_id ?? null,
      read_by: [auth.userId],
      client_temp_id: input.client_temp_id ?? null,
    })
    .select("*")
    .single();

  if (msgErr || !message) {
    return withCors(fail("CHAT_SEND_FAILED", "Could not persist chat message.", 400));
  }

  await auth.client
    .from("chat_threads")
    .update({
      last_message_preview: bodyText.slice(0, 120),
      last_message_at: message.created_at,
      updated_by: auth.userId,
    })
    .eq("id", thread.id);

  await writeAuditLog(auth, {
    action: "STAFF_CHAT_MESSAGE_SENT",
    entity: "chat_messages",
    entityId: String(message.id),
    newValues: { thread_id: thread.id, hospital_id: thread.hospital_id, has_patient_ref: Boolean(input.patient_ref_id) },
    edgeFunction: "staff-chat-send",
  });

  return withCors(ok({ message }, "Message sent."));
});
