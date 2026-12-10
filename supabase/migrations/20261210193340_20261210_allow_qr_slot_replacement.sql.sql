/*
# Permitir reemplazar un QR vencido en cada espacio

1. Problema
- La tabla `qr_codes` tenía una restricción UNIQUE sobre la columna `slot` a secas
  (`qr_codes_slot_key`). Eso permite una sola fila por espacio para toda la vida de la
  tabla: la carga inicial funciona (tabla vacía), pero reemplazar un QR —vencido o no—
  intenta insertar una fila nueva con el mismo `slot` y falla con el error interno 23505
  (duplicate key). El panel lo muestra como "No pudimos completar la operación".

2. Cambios
- Se elimina la restricción `qr_codes_slot_key` (UNIQUE sobre slot).
- Se crea un índice único parcial `qr_codes_one_active_per_slot` sobre `slot`
  únicamente para las filas `active = true`: solo puede existir UN QR activo por
  espacio, pero los reemplazos (filas históricas inactivas) quedan permitidos.
- La función `admin_upload_qr` ya desactiva la fila activa antes de insertar la nueva,
  por lo que el nuevo índice es compatible con su flujo actual.

3. Seguridad
- Sin cambios de RLS, grants ni privilegios. Solo definición de restricciones/índices
  sobre `qr_codes`. Las políticas existentes (solo admin escribe) quedan intactas.

4. Notas
- El límite de espacios 1..3 sigue garantizado por la restricción `qr_codes_slot_check`.
- El plan premium (₲24.000) ya está aceptado por `admin_upload_qr` y por la restricción
  `qr_codes_product_check`; puede asignarse a cualquier espacio libre desde el panel.
*/

ALTER TABLE public.qr_codes DROP CONSTRAINT IF EXISTS qr_codes_slot_key;

CREATE UNIQUE INDEX IF NOT EXISTS qr_codes_one_active_per_slot
ON public.qr_codes (slot)
WHERE active = true;
