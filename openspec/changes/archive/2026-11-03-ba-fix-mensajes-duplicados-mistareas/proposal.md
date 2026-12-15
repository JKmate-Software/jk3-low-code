**Tarea JKmate:** #6591 — Mensajes duplicados en PROC_GET_MENSAJES_ASIGNACION (abm/misTareas)

## Why

El procedure `PROC_GET_MENSAJES_ASIGNACION`, usado desde el hilo de chat del modal de detalle de
tarea de `abm/misTareas`, devuelve el mismo mensaje más de una vez cuando el `COD_DESARROLLADOR`
del mensaje tiene más de un registro asociado en `USUARIOS` (por ejemplo, un usuario de soporte y
un usuario de desarrollo apuntando al mismo `COD_DESARROLLADOR`). Esto genera mensajes repetidos
en el hilo, visibles para el usuario.

## What Changes

- Corregir el `JOIN` contra `USUARIOS` dentro de `PROC_GET_MENSAJES_ASIGNACION` para que devuelva
  una única fila por mensaje, sin importar cuántos registros de `USUARIOS` compartan el mismo
  `COD_DESARROLLADOR`.
- No se agregan ni quitan parámetros ni columnas de salida del procedure (misma firma).

## Capabilities

### New Capabilities
- `misTareas/mensajes-sin-duplicados`: el listado de mensajes de una asignación/tarea no debe
  repetir un mismo mensaje cuando el desarrollador autor tiene más de un usuario vinculado.

### Modified Capabilities
(ninguna — no hay spec existente que documente el comportamiento de deduplicación de mensajes)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (consumidor del procedure vía
  `WebserviceJKMT.Ejecutar()` en el hilo de chat del modal de detalle de tarea).
- **Cambio de BD**: `ALTER PROCEDURE PROC_GET_MENSAJES_ASIGNACION` — corrección del `JOIN` a
  `USUARIOS` (hoy por `COD_DESARROLLADOR`, no único; pasa a resolverse por `COD_USUARIO`, PK de
  `USUARIOS`, usando `MENSAJES_ASIGNACION.COD_USUARIO` como criterio de join). Mismos parámetros de
  entrada y columnas de salida — no es un cambio de firma.
- **Consumidores existentes** (`PROC_GET_MENSAJES_ASIGNACION` es modificado, no creado — relevado
  con `JKMT_DONDE_SE_USA('PROC_GET_MENSAJES_ASIGNACION', NULL, NULL, NULL)`):
  - `abm/misTareas` (riesgo MEDIO): cambia solo lógica interna del `JOIN`, misma firma (mismos
    parámetros de entrada y columnas de salida) — es el formulario motivador del fix.
  - `abm/Mensajes_Asignacion` (riesgo MEDIO): mismo procedure, mismo motivo — no estaba
    contemplado en el alcance original (la tarea #6591 solo menciona `abm/misTareas`), pero
    consume el mismo SP y se beneficia/expone al mismo cambio de lógica interna.
- **Dependencias nuevas**: ninguna — no se agrega ni quita ningún webservice/browser/reporte de
  `dependencias.json`.
