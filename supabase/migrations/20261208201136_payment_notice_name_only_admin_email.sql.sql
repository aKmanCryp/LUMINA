/*
# Payment notice: name only + admin email hook

1. Purpose
- The buyer reports a payment with ONLY the payer name. Reference/comprobante
  numbers are no longer requested or stored as required data.
- One notice per order is preserved (upsert on order_id keeps the single-notice
  guarantee); re-submitting while in review updates the same notice, so no
  duplicate emails and no duplicate notices.
- When a notice enters review (first time or re-submitted after a reject), an
  email is sent to the admin through the `notify-admin-email` edge function.
  The notice is saved regardless; email failures are only logged in audit_log.

2. Tables
- No table changes. `payment_notices.reference` keeps historical values but is
  no longer written by new notices (existing rows untouched).

3. Functions
- `submit_payment_notice(p_order_id, p_payer)` — recreated. Validates only the
  payer name (2-80 chars), upserts the notice with status 'review' and
  reference = NULL, then queues the admin email via pg_net. Email errors are
  logged ('notice_email_failed') and never block the notice.
- `admin_approve_order(p_order_id, p_reference, p_verified_amount)` — recreated.
  The reference-matching check is removed (buyers no longer report references);
  the parameter stays for API compatibility and is ignored. Amount verification,
  single-notice requirement, admin-only check, idempotency and atomic queueing
  are unchanged. Audit log no longer stores a reference.

4. Security
- No RLS or grant changes; all functions keep their existing grants.
- The admin email link points to the admin panel review screen; it never
  approves anything by itself.
*/

CREATE OR REPLACE FUNCTION public.submit_payment_notice(p_order_id uuid, p_payer text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE v_order orders%ROWTYPE; v_existing payment_notices%ROWTYPE;
        v_payer text; v_dup boolean;
BEGIN
SELECT * INTO v_order FROM orders WHERE id = p_order_id AND user_id = auth.uid();
IF NOT FOUND THEN RAISE EXCEPTION 'No se encontró este pedido o no tenés acceso.'; END IF;

-- Only a pending order can receive a payment notice. The notice NEVER marks
-- the order as paid; verification stays with the admin.
IF v_order.payment_status <> 'pending' THEN
  RAISE EXCEPTION 'Este pedido ya no acepta avisos de pago.';
END IF;

v_payer := btrim(coalesce(p_payer, ''));
IF length(v_payer) < 2 OR length(v_payer) > 80 THEN
  RAISE EXCEPTION 'Ingresá el nombre de quien realizó el pago (2 a 80 caracteres).';
END IF;

-- Was there already a notice in review? Re-submits update the same notice and
-- do not trigger another email.
v_dup := EXISTS (SELECT 1 FROM payment_notices WHERE order_id = p_order_id AND status = 'review');

INSERT INTO payment_notices (order_id, payer, reference, status)
VALUES (p_order_id, v_payer, NULL, 'review')
ON CONFLICT (order_id) DO UPDATE SET payer = EXCLUDED.payer, reference = NULL,
status = 'review', reviewed_by = NULL, reviewed_at = NULL, reject_note = NULL
RETURNING * INTO v_existing;

-- Queue the admin email in the background. It must never block or fail the
-- notice itself. Result is logged for traceability.
IF NOT v_dup THEN
  BEGIN
    PERFORM net.http_post(
      url := 'https://' || COALESCE(
        (SELECT value #>> '{}' FROM public.app_settings WHERE key = 'project_url'),
        'localhost'
      ) || '/functions/v1/notify-admin-email',
      headers := jsonb_build_object('Content-Type', 'application/json'),
      body := jsonb_build_object(
        'order_id', p_order_id,
        'payer', v_existing.payer,
        'notice_id', v_existing.id
      )
    );
    INSERT INTO public.audit_log (action, actor, target_order, detail)
    VALUES ('notice_email_queued', auth.uid(), p_order_id, jsonb_build_object('notice_id', v_existing.id));
  EXCEPTION WHEN OTHERS THEN
    INSERT INTO public.audit_log (action, actor, target_order, detail)
    VALUES ('notice_email_failed', auth.uid(), p_order_id, jsonb_build_object('reason', SQLERRM));
  END;
END IF;

RETURN jsonb_build_object('ok',true,'message','¡Recibimos tu aviso! Estamos verificando el pago. Una vez confirmado, podrás acceder a tu lectura desde esta página.','notice_id',v_existing.id,'status',v_existing.status);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_approve_order(p_order_id uuid, p_reference text, p_verified_amount integer)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public'
AS $function$
DECLARE v_order orders%ROWTYPE; v_notice payment_notices%ROWTYPE;
BEGIN
IF NOT is_admin() THEN RAISE EXCEPTION 'Solo un administrador puede aprobar pedidos.'; END IF;
SELECT * INTO v_order FROM orders WHERE id = p_order_id;
IF NOT FOUND THEN RAISE EXCEPTION 'Pedido no encontrado.'; END IF;
IF v_order.payment_status = 'paid' THEN RETURN jsonb_build_object('ok',true,'message','Este pedido ya estaba aprobado.','idempotent',true); END IF;
IF v_order.payment_status != 'pending' THEN RAISE EXCEPTION 'Este pedido no está pendiente de aprobación.'; END IF;

SELECT * INTO v_notice FROM payment_notices WHERE order_id = p_order_id;
IF NOT FOUND OR v_notice.status <> 'review' THEN
  RAISE EXCEPTION 'No hay un aviso de pago en revisión para este pedido.';
END IF;

IF p_verified_amount IS DISTINCT FROM v_order.amount THEN
  RAISE EXCEPTION 'El monto verificado no coincide con el total del pedido.';
END IF;

-- Mark paid AND enqueue generation atomically in the same transaction.
UPDATE orders SET payment_status = 'paid', paid_at = now(), delivery_status = 'queued'
WHERE id = p_order_id AND payment_status = 'pending';
IF NOT FOUND THEN RETURN jsonb_build_object('ok',true,'message','Este pedido ya fue aprobado.','idempotent',true); END IF;
UPDATE payment_notices SET status = 'verified', reviewed_by = auth.uid(), reviewed_at = now() WHERE order_id = p_order_id;
INSERT INTO public.audit_log (action, actor, target_order, detail)
VALUES ('approve_order', auth.uid(), p_order_id, jsonb_build_object('amount', p_verified_amount));

RETURN jsonb_build_object('ok',true,'message','Pago verificado. El pedido fue aprobado.','generate_order_id',p_order_id);
END;
$function$;
