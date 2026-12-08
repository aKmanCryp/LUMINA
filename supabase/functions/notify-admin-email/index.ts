import { createClient } from "npm:@supabase/supabase-js@2.118.0";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PUT, DELETE, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Client-Info, Apikey",
};

// Sends the admin an email when a buyer reports a payment. Called by
// submit_payment_notice via pg_net right after the notice is saved.
// Secrets: RESEND_API_KEY (sender API key), ADMIN_EMAIL (recipient).
// Without them the call is a no-op success so the notice is never blocked.

const PRODUCT_NAMES: Record<string, string> = {
  lectura: "Lectura Astral",
  compatibilidad: "Lectura de Compatibilidad",
  premium: "Lectura Premium",
};

function asuncionTime(iso: string): string {
  return new Intl.DateTimeFormat("es-PY", {
    timeZone: "America/Asuncion",
    day: "2-digit", month: "2-digit", year: "numeric",
    hour: "2-digit", minute: "2-digit",
  }).format(new Date(iso));
}

function escapeHtml(s: string): string {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 200, headers: corsHeaders });
  }
  try {
    if (req.method !== "POST") return json({ error: "Método no permitido." }, 405);

    const body = await req.json().catch(() => null);
    const orderId = body?.order_id;
    if (!orderId || typeof orderId !== "string") return json({ error: "Falta el identificador del pedido." }, 400);

    const apiKey = Deno.env.get("RESEND_API_KEY");
    const adminEmail = Deno.env.get("ADMIN_EMAIL");
    if (!apiKey || !adminEmail) {
      // Config missing: log and succeed so pg_net does not retry forever.
      console.error("[notify-admin-email] missing RESEND_API_KEY or ADMIN_EMAIL");
      return json({ ok: false, skipped: true, reason: "EMAIL_NOT_CONFIGURED" }, 200);
    }

    const svc = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
      { auth: { persistSession: false } },
    );

    const { data: row, error } = await svc
      .from("orders")
      .select("id, product, amount, created_at, payment_notices(payer, created_at)")
      .eq("id", orderId)
      .maybeSingle();
    if (error || !row) return json({ error: "Pedido no encontrado." }, 404);

    const notices = (row as any).payment_notices;
    const notice = Array.isArray(notices) ? notices[0] : notices;
    const payer = notice?.payer || body?.payer || "No informado";
    const noticedAt = notice?.created_at || (row as any).created_at;
    const productName = PRODUCT_NAMES[(row as any).product] || (row as any).product;
    const amount = "₲" + new Intl.NumberFormat("es-PY", { maximumFractionDigits: 0 }).format((row as any).amount);

    // Admin panel link: requires admin sign-in; it never approves anything by itself.
    const appUrl = (Deno.env.get("PUBLIC_APP_URL") || "https://lumina-tarot.bolt.host").replace(/\/+$/, "");
    const reviewUrl = `${appUrl}/admin`;

    const html = `
      <p>Se recibió un nuevo aviso de pago.</p>
      <ul>
        <li><strong>Cliente:</strong> ${escapeHtml(payer)}</li>
        <li><strong>Producto:</strong> ${escapeHtml(productName)}</li>
        <li><strong>Importe:</strong> ${escapeHtml(amount)}</li>
        <li><strong>Pedido:</strong> ${escapeHtml(orderId)}</li>
        <li><strong>Fecha y hora:</strong> ${escapeHtml(asuncionTime(noticedAt))} (Asunción)</li>
        <li><strong>Estado:</strong> Pendiente de verificación</li>
      </ul>
      <p><a href="${reviewUrl}" style="display:inline-block;padding:10px 18px;background:#1a1a2e;color:#ffffff;border-radius:6px;text-decoration:none;">Revisar pago</a></p>
      <p style="color:#666;font-size:12px;word-break:break-all;">Si el botón no funciona, copiá este enlace en tu navegador:<br/>${reviewUrl}</p>
      <p style="color:#666;font-size:12px;">Este enlace no aprueba ni rechaza nada por sí solo. Debe iniciar sesión como administrador y verificar el ingreso del dinero.</p>
    `;

    const resendRes = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from: "LÚMINA <onboarding@resend.dev>",
        to: [adminEmail],
        subject: "LÚMINA | Nuevo pago pendiente de verificación",
        html,
      }),
      signal: AbortSignal.timeout(15000),
    });

    if (!resendRes.ok) {
      const errText = await resendRes.text().catch(() => "");
      console.error(`[notify-admin-email] Resend HTTP ${resendRes.status}:`, errText.slice(0, 300));
      await svc.from("audit_log").insert({
        action: "notice_email_failed",
        target_order: orderId,
        detail: { reason: `resend_http_${resendRes.status}` },
      });
      return json({ ok: false, error: "No se pudo enviar el correo." }, 502);
    }

    const resendData = await resendRes.json().catch(() => ({}));
    await svc.from("audit_log").insert({
      action: "notice_email_sent",
      target_order: orderId,
      detail: { email_id: resendData?.id ?? null },
    });
    return json({ ok: true }, 200);
  } catch (err) {
    console.error("[notify-admin-email] unhandled:", err);
    return json({ error: "No se pudo procesar el aviso de correo." }, 500);
  }
});

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}
