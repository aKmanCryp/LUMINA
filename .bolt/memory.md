# Project memory

## Product intent & audience

- App "LÚMINA" en Vite + React: astrología recreativa para compartir; cliente completa un formulario, paga (QR con confirmación manual por nombre del pagador) y recibe una lectura generada con IA.
- Backend Supabase (Edge Functions, cron cada 2 min, BD) + OpenAI (`gpt-4o-mini`). Flujo: pedido pagado encolado → cron procesa cola → lectura guardada y vinculada al pedido → cliente la ve en "Mis lecturas" (login, menú superior), con descarga PDF.
- Público: mayores de 18 años; contenido siempre etiquetado "astrología recreativa" (no adivinación ni asesoría).

## Brand personality & voice

- Español rioplatense ("vos"), tono directo y operativo, con resúmenes accionables al final de cada tarea.
- Cara al cliente: tono de producción, neutro y sereno ("Volvemos pronto"); cero vocabulario de prueba/demo/simulación; siempre "contenido recreativo · mayores de 18".
- Errores visibles: mensaje claro en español, nunca códigos técnicos crudos ni mensajes genéricos cuando el motivo es conocido.

## Visual design & UX direction

- Aspecto de producción verificado: sin barras ni textos demo en ninguna vista; título, descripción, og:image (`og-lumina.png`) y pie correctos; indexación permitida.
- Página de lectura: título grande, navegación lateral de secciones, bloque "Para reflexionar" por sección, legible en celular.
- Etiqueta de tarjeta del horóscopo: "Mayores de 18 años". Copys de pago: "confirmación manual del ingreso".
- Panel admin debe mostrar el motivo concreto en español ante validaciones fallidas (ej. carga de QR).

## Decisions, constraints & rationale

- Restricciones duras: no tocar pagos, RLS de clientes, autenticación, generación de lecturas ni diseño; no publicar sin autorización explícita. Auditorías de solo lectura y correcciones solo con autorización.
- **Error de carga de QR diagnosticado y corregido (autorizado)**: la restricción de unicidad `qr_codes_slot_key` (sobre `slot` a secas) impedía reemplazar cualquier QR, incluso vencido ("clave duplicada" enmascarada). Corrección aplicada: unicidad solo sobre QR **activos** por espacio. Verificado con transacción revertida, sin basura. La imagen del QR se guarda en la propia tabla (no hay bucket de storage).
- La carga de QR ya funciona en producción (migración viva); el límite de 3 espacios se mantiene y el plan premium (₲24.000) puede ir en cualquier espacio libre.
- Mejora de mensajes del panel (3 validaciones de la función que caían al mensaje genérico) quedó **solo en código local, pendiente de publicación**.
- Verificado funcionando: aislamiento por usuario en lectura y PDF; lectura no se regenera al recargar; horóscopo diario una vez por signo/día; PDF con marca LÚMINA.
- Secretos vigentes (7, verificados): `OPENAI_API_KEY`, `OPENAI_MODEL=gpt-4o-mini`, `CRON_SECRET`, `SIMULATION_MODE=false`, `RESEND_API_KEY`, `ADMIN_EMAIL`, `PUBLIC_APP_URL=https://lumina-tarot.bolt.host`.
- Cron cada 2 min con `cron_secret`, verificado. Errores de IA tipificados (`AI_NOT_CONFIGURED`, `AI_HTTP_401`); la cola reencola con error; un solo reintento manual sin duplicar lectura.
- "Ventas desactivadas" es ajuste Admin → Configuración → "Habilitar ventas públicas"; actualmente **activada**.
- Estado "generating" con lease expirado traba el pedido; corrección manual: devolver a "queued".
- Administración: 1 usuario admin; RLS activo en todas las tablas; panel/ajustes/QR/auditoría requieren rol admin.
- Pedidos: 1 pagado y entregado, 2 pendientes de pago, ninguno trabado.
- Catálogo: Tu lectura personal ₲9.000; Entre dos estrellas ₲14.000; Tu universo personal (premium) ₲24.000.

## Open questions & assumptions

- El usuario debe cargar los QR vigentes (los 3 espacios tienen QR vencidos del 07/11/2026, uno duplicado de ₲14.000); con la corrección ya puede reemplazarlos.
- Confirmación de correo de Supabase activa al registrarse: puede impedir el acceso de clientes nuevos; su desactivación es tarea del usuario en Authentication.
- Resend sin dominio propio (`onboarding@resend.dev`): solo envía al correo dueño de la cuenta; no hay envío de correos a clientes implementado hasta registrar dominio.
- Textos legales en borrador: faltan datos del proveedor (RUC, domicilio, canales de atención) antes de uso comercial.
- Versión publicada desactualizada: falta publicar para que el panel muestre los mensajes concretos de error de QR; publicación pendiente de autorización explícita.
- Confirmar en próximos pedidos automáticos (sin reencolado manual) que el pipeline completo funciona; sin 401/503 desde la carga del secreto, monitorear.
- Alternativa sin secreto manual para el cron (autorización mutua función↔BD) queda como propuesta no explorada.