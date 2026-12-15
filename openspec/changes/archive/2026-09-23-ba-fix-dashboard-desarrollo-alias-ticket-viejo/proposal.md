**Tarea JKmate:** #6103 -- Dashboard Desarrollo: PROC_GET_DASH_DES_RECONOC no identifica al desarrollador que finalizo el ticket mas viejo

## Why

En `abm/dashboardDesarrollo`, el sub-bloque "Destrabó el más viejo" de
`HTMLBOX_RECONOCIMIENTO_SEMANA` no identifica correctamente al desarrollador que finalizó el
ticket más viejo: el círculo de avatar muestra el número de ticket (`T-<numero>`) en lugar de las
iniciales del desarrollador, y su alias no aparece visible con la misma jerarquía que en el
sub-bloque "Mejor Desarrollador". La causa raíz es que `PROC_GET_DASH_DES_RECONOC` resuelve
`TICKET_VIEJO_DEV_ALIAS` buscando una tarea de desarrollo con `PORCENTAJE_FIN = 100` asociada al
ticket, un concepto distinto de "quién ejecutó la acción de finalizar el ticket" -- si el ticket no
tiene tareas de desarrollo asociadas (caso frecuente), el alias queda vacío aunque el ticket sí
haya sido finalizado por alguien.

## What Changes

- Corregir la resolución de `TICKET_VIEJO_DEV_ALIAS` en `PROC_GET_DASH_DES_RECONOC` para que
  identifique al desarrollador que efectivamente ejecutó la acción de finalizar el ticket más
  viejo, en lugar de inferirlo de tareas de desarrollo con `PORCENTAJE_FIN = 100`.
- Ajustar `eventos/170421184-FORM_SCRIPTS.js` (función que pinta la sección de reconocimientos) para
  que el círculo de avatar de "Destrabó el más viejo" muestre siempre iniciales de desarrollador
  (nunca el número de ticket) y el alias se muestre visible con la misma jerarquía que en "Mejor
  Desarrollador".
- Definir un fallback explícito para el círculo de avatar cuando no se puede resolver ningún
  desarrollador (ya no debe ser `T-<numero_ticket>`).

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_desarrollo/reconocimiento-semana`: el requirement "Los 3 sub-bloques de
  reconocimiento muestran datos reales" cambia en su criterio de resolución de
  `TICKET_VIEJO_DEV_ALIAS` (pasa de "tarea de desarrollo 100% completa asociada al ticket" a
  "usuario que ejecutó la acción de finalizar el ticket") y se agrega un requirement nuevo sobre la
  jerarquía visual del avatar/alias en el sub-bloque "Destrabó el más viejo".

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Forms/170421184-dashboardDesarrollo/eventos/170421184-FORM_SCRIPTS.js` (función que
    pinta `#reconocimiento-ticket-viejo-iniciales`, `#reconocimiento-ticket-viejo-titulo`,
    `#reconocimiento-ticket-viejo-detalle`) -- edición directa del `.js` de un evento ya existente,
    sin tools MCP de estructura.
  - Stored procedure `PROC_GET_DASH_DES_RECONOC` (campo de salida `TICKET_VIEJO_DEV_ALIAS`) --
    modificación de lógica interna, misma firma de parámetros/salida.
- **Tools MCP**: ninguna (no se crean/modifican controles ni columnas de grilla; el cambio de JS es
  edición directa de evento existente).
- **Cambios de BD**: sí -- modificación del cuerpo de `PROC_GET_DASH_DES_RECONOC` (stored
  procedure existente). Va a `db-scripts/dashboardDesarrollo/pendientes/` (ver tasks.md), requiere
  confirmación explícita del desarrollador antes de aplicarse.
- **Dependencias nuevas**: ninguna -- `PROC_GET_DASH_DES_RECONOC` ya está linkeado en
  `dependencias/dependencias.json` del formulario.
