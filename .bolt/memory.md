# Project memory

## Product intent & audience

- App en Vite + React con backend Supabase (Edge Functions, cron, base de datos) y lectura con IA (OpenAI).
- Flujo clave: pedidos pagados encolados → función cron cada 2 minutos procesa la cola → genera "lectura" con IA y la guarda vinculada al pedido.
- Existe un modo de simulación de lecturas que debe conservarse por ahora.

## Brand personality & voice

- Comunicación en español rioplatense ("vos", "qué queda pendiente de tu lado"), tono directo y operativo, con resúmenes accionables al final de cada tarea.

## Visual design & UX direction

- Sin directrices registradas (el usuario pidió explícitamente no tocar diseño). No modificar UI salvo indicación.

## Decisions, constraints & rationale

- Restricciones duras del usuario: no tocar pagos, RLS, autenticación ni diseño.
- Cron de procesamiento de la cola: corregida lectura de `cron_secret` (comillas en el JSON) y reprogramado cada 2 minutos.
- `cron_secret` se genera aleatorio en la base junto con `project_url`; el usuario solo debe copiar el valor como secreto `CRON_SECRET` (proyecto Bolt → Secrets, o Supabase → Edge Functions → Secrets).
- Corregido de paso `BOOT_ERROR` en la función procesadora de la cola: variable declarada dos veces impedía el arranque; ya desplegado.
- Errores de IA tipificados como códigos (ej. `AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola pedidos con error (se observó intento 3).
- Política para reintentos de pedidos fallidos: un solo reintento manual, sin duplicar la lectura; reportar modelo, tokens y confirmación de guardado; ante fallo, mostrar el error exacto.

## Open questions & assumptions

- Pendiente del usuario: cargar secreto `CRON_SECRET` (valor `1a2d8103...074bb`) en Bolt Secrets o Supabase Edge Functions.
- Reintento del pedido pagado aún no ejecutado: bloqueado hasta que exista `CRON_SECRET`. Anterior intento automático falló con `AI_HTTP_401` (clave OpenAI rechazada) — validar que la clave cargada sea vigente.
- Suposición: si la clave OpenAI es válida, el reintento único debería completar la lectura. Confirmar tras ejecutar: guardado de la lectura, vínculo al pedido, modelo y tokens consumidos.
- El modo de simulación se elimina recién cuando el usuario lo autorice.
- Alternativa sin secreto manual (propuesta pendiente de explorar si el usuario la pide, ej. autorización mutua función↔BD sin secreto copiado).