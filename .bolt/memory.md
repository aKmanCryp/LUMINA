# Project memory

## Product intent & audience

- App "LÚMINA" en Vite + React: astrología recreativa para compartir; cliente completa un formulario, paga (QR con confirmación manual por nombre del pagador) y recibe una lectura generada con IA.
- Backend Supabase (Edge Functions, cron cada 2 min, BD) + OpenAI (`gpt-4o-mini`). Flujo: pedido pagado encolado → cron procesa cola → lectura guardada y vinculada al pedido → cliente la ve en "Mis lecturas" (login, menú superior), con descarga PDF.
- Público: mayores de 18 años; contenido siempre etiquetado como "astrología recreativa" (no adivinación ni asesoría).
- La marca de la app en el producto es LÚMINA (proyecto técnico usa componentes como `AstroApp.tsx`, `QrPayments.tsx`).
- Modo de simulación backend (`SIMULATION_MODE=false`), invisible al cliente; se elimina solo con autorización del usuario.

## Brand personality & voice

- Español rioplatense ("vos"), tono directo y operativo, con resúmenes accionables al final de cada tarea.
- Cara al cliente: tono de producción, neutro y sereno ("Volvemos pronto"); cero vocabulario de prueba/demo/simulación; siempre "contenido recreativo · mayores de 18".

## Visual design & UX direction

- Etapas 2 y 3 verificadas: aspecto de producción, sin barras ni textos demo en ninguna vista, título, descripción, og:image ni pie; indexación permitida (robots.txt + meta, `og-lumina.png`).
- Página de lectura: jerarquía buena (título grande, navegación lateral de secciones, bloque "Para reflexionar" por sección), legible en celular, sin JSON crudo.
- Etiqueta de tarjeta del horóscopo: "Mayores de 18 años" (antes "Demo editorial").
- Errores de generación muestran solo mensaje claro en español + cantidad de intentos, nunca códigos técnicos crudos.
- Copys de pago: "confirmación manual del ingreso", se pide nombre de quien pagó.
- No modificar UI salvo indicación expresa (restricción del usuario).

## Decisions, constraints & rationale

- Restricciones duras: no tocar pagos, RLS, autenticación, generación de lecturas ni diseño; no publicar sin autorización.
- Etapa 3 (verificación con lectura real) autorizada y completada. Verificado y funcionando: aislamiento por usuario en lectura y PDF ("No se encontró este pedido o no tenés acceso"); lectura no se regenera al recargar (se sirve desde el pedido); horóscopo diario gener una vez por signo/día y se reutiliza.
- Correcciones Etapa 3 (mínimas): PDF cambiaba "Demostración editorial" → "Informe editorial" (función redesplegada); ocultar códigos de error crudos en pantalla; etiqueta admin de lecturas por plantilla → "Plantilla"; eliminada función de plantilla no usada que dejaba texto "Contenido de demostración".
- PDF verificado: marca LÚMINA, nombre del producto, fecha, contenido completo sin cortes, pie por página.
- "Ventas desactivadas" es ajuste Admin → Configuración → "Habilitar ventas públicas" (lo activa el usuario, no el asistente); actualmente activada.
- Cron cada 2 min con `cron_secret` (verificado 200). Secretos vigentes: `CRON_SECRET`, `OPENAI_API_KEY`, `OPENAI_MODEL=gpt-4o-mini`, `SIMULATION_MODE=false`.
- Errores de IA tipificados (`AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola pedidos con error; un solo reintento manual sin duplicar lectura.
- Estado "generating" con lease expirado traba el pedido; corrección manual: devolver a "queued".
- Primer reintento exitoso registrado: lectura única (`gpt-4o-mini`, 307/526 tokens, 3 guaraníes).
- BD revisada sin textos demo visibles al cliente; banner de referidos y códigos de referido demo eliminados del frontend.
- Etapa 3 verificada con build correcto; no se publicó.

## Open questions & assumptions

- Confirmar en próximos pedidos automáticos (sin reencolado manual) que el pipeline completo funciona con la clave vigente; sin 401/503 desde la carga del secreto, monitorear.
- Pendiente del usuario: los 3 espacios de QR comparten vencimiento vencido (7 nov 2026, 22:29 Asunción); el plan ₲24.000 (Experiencia premium) no tiene QR asignado. Debe cargar QR vigentes (₲9.000/₲14.000/₲24.000) en Admin → "Cargar o reemplazar un QR".
- Pendiente del usuario: secretos `RESEND_API_KEY` y `ADMIN_EMAIL` para aviso por correo al admin (los avisos se guardan pero no llega el mail).
- Pendiente del usuario: desmarcar "Habilitar ventas públicas" si quiere mostrar "Volvemos pronto" hasta tener QR vigentes.
- Modo de simulación se elimina solo con autorización; alternativa sin secreto manual para el cron (autorización mutua función↔BD) queda como propuesta no explorada.
- Publicación/deploy pendiente de autorización explícita.