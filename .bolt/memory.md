# Project memory

## Product intent & audience

- App en Vite + React con backend Supabase (Edge Functions, cron, base de datos) y lectura con IA (OpenAI, modelo `gpt-4o-mini`).
- Flujo clave: pedidos pagados encolados → función cron cada 2 minutos procesa la cola → genera "lectura" con IA y la guarda vinculada al pedido.
- El cliente ve su lectura en la web: iniciando sesión y abriendo "Mis lecturas" (menú superior); permite leer y descargar en PDF.
- Existe un modo de simulación de lecturas (hoy `SIMULATION_MODE=false`).

## Brand personality & voice

- Comunicación en español rioplatense ("vos"), tono directo y operativo, con resúmenes accionables al final de cada tarea.

## Visual design & UX direction

- Sin directrices registradas (el usuario pidió explícitamente no tocar diseño). No modificar UI salvo indicación.

## Decisions, constraints & rationale

- Restricciones duras del usuario: no tocar pagos, RLS, autenticación ni diseño.
- Cron de procesamiento de la cola: cada 2 minutos, con `cron_secret` leído desde secretos (corregido problema de comillas en el JSON). El trabajo quedó verificado activo y respondiendo 200.
- `cron_secret` se genera aleatorio en la base junto con `project_url`; el usuario lo carga como secreto `CRON_SECRET` (Bolt Secrets o Supabase → Edge Functions → Secrets).
- Secretos cargados y vigentes: `CRON_SECRET`, `OPENAI_API_KEY` (clave nueva reemplaza a la vencida), `OPENAI_MODEL=gpt-4o-mini`, `SIMULATION_MODE=false`.
- Errores de IA tipificados como códigos (ej. `AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola pedidos con error.
- Política de reintentos: un solo reintento manual, sin duplicar la lectura; reportar modelo, tokens y confirmación de guardado; ante fallo, mostrar el error exacto.
- Estado "generating" con lease expirado traba el pedido (la cola solo retoma "queued" o "error"); la corrección es devolverlo a la cola manualmente (ajuste de datos, no de código).
- Primer reintento exitoso: lectura única, guardada y vinculada al pedido (`gpt-4o-mini`, 307 tokens entrada / 526 salida, costo 3 guaraníes).
- Queda pendiente el pedido grande (aviso de pago simplificado, correo al administrador, etc.), a la espera de autorización por etapas.

## Open questions & assumptions

- Suposición validada parcialmente: con clave OpenAI vigente el pipeline completa; reconfirmar en próximos pedidos automáticos (sin intervención manual de reencolado).
- El modo de simulación se elimina recién cuando el usuario lo autorice.
- Alternativa sin secreto manual para el cron (autorización mutua función↔BD) queda como propuesta no explorada.
- No se registran respuestas 401/503 desde la carga del secreto; monitorear en futuras ejecuciones del cron.