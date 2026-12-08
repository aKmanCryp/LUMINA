# Project memory

## Product intent & audience

- App "LÚMINA" en Vite + React: astrología recreativa para compartir; cliente completa un formulario, paga (QR con confirmación manual por nombre del pagador) y recibe una lectura generada con IA.
- Backend Supabase (Edge Functions, cron cada 2 min, BD) + OpenAI (`gpt-4o-mini`). Flujo: pedido pagado encolado → cron procesa cola → lectura guardada y vinculada al pedido → cliente la ve en "Mis lecturas" (login, menú superior), con descarga PDF.
- Público: mayores de 18 años; contenido siempre etiquetado como "astrología recreativa" (no adivinación ni asesoría).
- La marca de la app en el producto es LÚMINA (el proyecto técnico usa componentes como `AstroApp.tsx`, `QrPayments.tsx`).
- Modo de simulación de lecturas existe en backend (`SIMULATION_MODE=false`); debe permanecer invisible al cliente.

## Brand personality & voice

- Español rioplatense ("vos"), tono directo y operativo, con resúmenes accionables al final de cada tarea.
- En cara al cliente: tono de producción, neutro y sereno ("Volvemos pronto"), cero vocabulario de prueba/demo/simulación; siempre aclarar "contenido recreativo · mayores de 18".

## Visual design & UX direction

- Etapa 2 completada: web con aspecto de producción. Sin barras ni textos de demo/prueba en ninguna vista, título, descripción, og:image ni pie.
- Copys alineados con el flujo real: pago QR = "confirmación manual del ingreso", se pide el nombre de quien pagó (no "referencia").
- Imagen de compartir propia de la marca (`og-lumina.png`); indexación permitida (robots.txt + meta).
- No modificar UI salvo indicación expresa (restricción previa del usuario).
- Ilustración de la tarjeta de lectura en portada puede quedarse como ejemplo visual si no confunde con "muestra/demo".

## Decisions, constraints & rationale

- Restricciones duras: no tocar pagos, RLS, autenticación ni generación de lecturas. No publicar sin autorización.
- "Ventas desactivadas" es ajuste del panel Admin → Configuración → "Habilitar ventas públicas" (lo activa/desactiva el usuario, no el asistente). Actualmente figura habilitada en la base; el usuario debe desmarcarla si quiere mostrar "Volvemos pronto".
- Cuando ventas estén desactivadas: el cliente ve mensaje neutro de producción, nunca "prueba/demo".
- Cron de cola cada 2 min con `cron_secret` desde secretos (verificado activo, 200). Secretos vigentes: `CRON_SECRET`, `OPENAI_API_KEY`, `OPENAI_MODEL=gpt-4o-mini`, `SIMULATION_MODE=false`.
- Errores de IA tipificados (ej. `AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola pedidos con error. Política: un solo reintento manual, sin duplicar lectura; reportar modelo, tokens y guardado.
- Estado "generating" con lease expirado traba el pedido; la corrección es devolverlo a "queued" manualmente (dato, no código).
- Primer reintento exitoso registrado: lectura única guardada (`gpt-4o-mini`, 307 tokens entrada / 526 salida, costo 3 guaraníes).
- Revisada la BD por textos demo visibles al cliente: sin rastros. Código de simulación backend puede quedar mientras `SIMULATION_MODE=false`.
- Banner de referidos y bloque de códigos de referido eliminados del frontend (eran de demo).
- Etapa 2 (limpieza de producción) verificada con build correcto; no se publicó.

## Open questions & assumptions

- Confirmar en próximos pedidos automáticos (sin reencolado manual) que el pipeline completo funciona con la clave vigente; sin 401/503 desde la carga del secreto, monitorear.
- Pendiente que el usuario desactive ventas públicas desde el panel si quiere el estado "Volvemos pronto" visible.
- El modo de simulación se elimina solo cuando el usuario lo autorice.
- Alternativa sin secreto manual para el cron (autorización mutua función↔BD) queda como propuesta no explorada.
- Publicación/deploy sigue pendiente de autorización explícita.