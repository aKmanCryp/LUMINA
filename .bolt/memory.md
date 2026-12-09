# Project memory

## Product intent & audience

- App "LÚMINA" en Vite + React: astrología recreativa para compartir; cliente completa un formulario, paga (QR con confirmación manual por nombre del pagador) y recibe una lectura generada con IA.
- Backend Supabase (Edge Functions, cron cada 2 min, BD) + OpenAI (`gpt-4o-mini`). Flujo: pedido pagado encolado → cron procesa cola → lectura guardada y vinculada al pedido → cliente la ve en "Mis lecturas" (login, menú superior), con descarga PDF.
- Público: mayores de 18 años; contenido siempre etiquetado como "astrología recreativa" (no adivinación ni asesoría).
- Modo de simulación backend (`SIMULATION_MODE=false`), invisible al cliente; se elimina solo con autorización del usuario.

## Brand personality & voice

- Español rioplatense ("vos"), tono directo y operativo, con resúmenes accionables al final de cada tarea.
- Cara al cliente: tono de producción, neutro y sereno ("Volvemos pronto"); cero vocabulario de prueba/demo/simulación; siempre "contenido recreativo · mayores de 18".

## Visual design & UX direction

- Aspecto de producción verificado: sin barras ni textos demo en ninguna vista; título, descripción, og:image y pie correctos; indexación permitida (robots.txt + meta, `og-lumina.png`).
- Página de lectura: jerarquía buena (título grande, navegación lateral de secciones, bloque "Para reflexionar" por sección), legible en celular, sin JSON crudo.
- Etiqueta de tarjeta del horóscopo: "Mayores de 18 años".
- Errores de generación muestran solo mensaje claro en español + cantidad de intentos, nunca códigos técnicos crudos.
- Copys de pago: "confirmación manual del ingreso", se pide nombre de quien pagó.
- No modificar UI salvo indicación expresa (restricción del usuario).

## Decisions, constraints & rationale

- Restricciones duras: no tocar pagos, RLS, autenticación, generación de lecturas ni diseño; no publicar sin autorización. Auditorías de solo lectura a pedido del usuario.
- Verificado funcionando: aislamiento por usuario en lectura y PDF; lectura no se regenera al recargar; horóscopo diario se genera una vez por signo/día y se reutiliza; PDF con marca LÚMINA, contenido completo, pie por página.
- Secretos vigentes (7, verificados): `OPENAI_API_KEY`, `OPENAI_MODEL=gpt-4o-mini`, `CRON_SECRET`, `SIMULATION_MODE=false`, `RESEND_API_KEY`, `ADMIN_EMAIL`, `PUBLIC_APP_URL=https://lumina-tarot.bolt.host`.
- Cron cada 2 min con `cron_secret`, verificado succeeded en ejecuciones recientes. Errores de IA tipificados (`AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola pedidos con error; un solo reintento manual sin duplicar lectura.
- "Ventas desactivadas" es ajuste Admin → Configuración → "Habilitar ventas públicas" (lo activa el usuario); actualmente **activada** con QR vencidos (riesgo: cliente ve "estamos renovando el QR" en vez de "Volvemos pronto").
- Estado "generating" con lease expirado traba el pedido; corrección manual: devolver a "queued".
- BD sin textos demo visibles al cliente; banner y códigos de referido demo eliminados.
- Administración: 1 usuario admin (de 2 perfiles); RLS activo en todas las tablas; panel/ajustes/QR/auditoría requieren rol admin; cada cliente solo ve sus pedidos y avisos.
- Pedidos actuales: 1 pagado y entregado, 2 pendientes de pago, ninguno trabado.
- Catálogo: Tu lectura personal ₲9.000; Entre dos estrellas ₲14.000; Tu universo personal (premium) ₲24.000 — todos con descripción completa.

## Open questions & assumptions

- Bloqueos para vender hoy (auditados): los 3 espacios de QR vencidos (07/11/2026 22:29 Asunción, titular Roque/Mango; el 3º es duplicado de ₲14.000) y falta QR de ₲24.000. El usuario debe cargar QR vigentes en Admin → "Cargar o reemplazar un QR".
- Confirmación de correo de Supabase activa al registrarse con contraseña: puede impedir el acceso de clientes nuevos; su desactivación es tarea del usuario en el panel de Authentication.
- Resend sin dominio propio (`onboarding@resend.dev`): solo envía al correo dueño de la cuenta; avisos al admin llegan, pero no hay correo a clientes (no implementado) ni envíos a otras direcciones hasta registrar dominio.
- Textos legales marcados como borrador: faltan datos del proveedor (RUC, domicilio, canales de atención) antes de uso comercial.
- Versión publicada desactualizada respecto a las correcciones; publicación pendiente de autorización explícita.
- Confirmar en próximos pedidos automáticos (sin reencolado manual) que el pipeline completo funciona con la clave vigente; sin 401/503 desde la carga del secreto, monitorear.
- Modo de simulación se elimina solo con autorización; alternativa sin secreto manual para el cron (autorización mutua función↔BD) queda como propuesta no explorada.