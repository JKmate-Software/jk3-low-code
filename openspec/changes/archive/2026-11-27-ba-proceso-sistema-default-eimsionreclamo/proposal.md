**Tarea JKmate:** #6976 — eimsionreclamo asigna proceso sistema por defecto sin seleccion del usuario

## Why

Al crear un ticket desde `abm/emisionreclamo`, el campo "Formulario" (`COD_PROCESO_SISTEMA`) queda
con un valor asignado aunque el usuario nunca lo haya seleccionado. Ese valor incorrecto se persiste
en `RECLAMOS.COD_PROCESO_SISTEMA` y después se refleja como precargado en el modal de edición de
`abm/detalleTicketInterno`, dando la falsa impresión de que fue asignado a propósito. La única forma
válida de cargar este campo debe ser la selección manual del usuario.

## What Changes

- En `abm/emisionreclamo`, el control "Formulario" (`COD_PROCESO_SISTEMA`, tipo de control 17,
  select buscable) no debe quedar con ningún valor preseleccionado al cargar el formulario para un
  ticket nuevo.
- `PROC_INSERT_MENSAJE_RECLAMO_JK3` debe seguir recibiendo e insertando `NULL` en
  `RECLAMOS.COD_PROCESO_SISTEMA` cuando el usuario no elige ningún proceso (comportamiento actual
  del procedure si el parámetro llega vacío/`undefined` — no requiere cambios de SP, solo que el
  front efectivamente envíe eso en vez de un valor arrastrado).
- No se toca la lógica de búsqueda/carga de opciones del select en sí, ni su comportamiento cuando
  el usuario SI elige un proceso a mano.
- Se confirma (sin cambios de código) que `abm/detalleTicketInterno` no agrega lógica propia de
  asignación de `COD_PROCESO_SISTEMA`: su modal de edición ya solo refleja el valor que trae el
  ticket (`proceso-sistema-editable-modal-informacion`, requirement "Precarga del proceso de sistema
  actual" — ver spec existente), por lo que el fix completo se resuelve en `emisionreclamo`.

## Capabilities

### New Capabilities
- `emisionreclamo/proceso-sistema-sin-seleccion-manual`: el campo "Formulario" (proceso sistema) de
  `abm/emisionreclamo` no debe tener ningún valor por defecto al crear un ticket nuevo; solo se carga
  si el usuario lo selecciona explícitamente.

### Modified Capabilities
(ninguna — `detalle_ticket_interno/proceso-sistema-editable-modal-informacion` ya especifica
correctamente que el modal solo refleja lo que trae el ticket; no cambia su comportamiento)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421171-emisionreclamo/` — control `COD_PROCESO_SISTEMA`
  (`COD_PROCESO_SISTEMA_CONTROL` 1704256, tipo de control 17) y su inicialización en el cliente
  (posible causa: el select buscable queda con el primer resultado del dataset auto-seleccionado al
  no tener una opción vacía/placeholder inicial — a confirmar durante la implementación, ver
  `design.md`).
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `COD_PROCESO_SISTEMA`
  (ajuste de propiedades/dataset para forzar "sin selección" inicial) y/o edición directa del `.js`
  de un evento ya existente si la causa está en `eventos/170421171-FORM_SCRIPTS.js` o
  `170421171-FORM_ONLOAD.js` (ambos ya existen, no se crean eventos nuevos). Protocolo de
  `compilar_y_previsualizar` obligatorio después de cualquier cambio de control.
- **Cambios de BD**: sin cambios de esquema. `PROC_INSERT_MENSAJE_RECLAMO_JK3` ya acepta
  `COD_PROCESO_SISTEMA` nulo (no requiere alterar el procedure).
- **Dependencias nuevas**: ninguna — no se detectaron webservices/browsers sin declarar en
  `dependencias/dependencias.json` para este alcance.
- **Formulario `abm/detalleTicketInterno`**: sin cambios de código; solo se verifica (criterio de
  aceptación) que el modal de edición siga mostrando vacío el campo para tickets nuevos una vez
  corregido `emisionreclamo`.
