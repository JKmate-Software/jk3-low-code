## Why

Al cargar/enviar una cotización interna desde `abm/detalleTicketInterno` (`enviarCotizacionInterna()`,
`eventos/170421176-FORM_SCRIPTS.js`), el ticket no cambia de resultado: la función llama a
`PROC_INS_MEN_TICKET_PORTAL` sin `P_NUEVO_COD_RESULTADO_RECLAMO`, y ese procedure, cuando el parámetro
viene `NULL`, arrastra el `COD_RESULTADO_RECLAMO` que el ticket ya tenía a todos los hitos que inserta
— nunca lo cambia. Caso real detectado: ticket 74825, se le cargó un presupuesto y quedó en su bandeja
anterior en `abm/misTicketsInterno` en vez de pasar a "Para presupuestar" (resultado PARA ENVIAR
PRESUPUESTO, código 13). El resto del sistema sí tiene este tipo de transición automática resuelta
server-side vía macro (`PROC_APR_PRES_TICKET_PORTAL` usa la macro `PRESAPROTI` al aprobar un
presupuesto desde el portal del cliente) — a esta acción puntual le falta el mismo mecanismo.

## What Changes

- `PROC_INS_MEN_TICKET_PORTAL` SHALL resolver automáticamente el nuevo resultado del ticket cuando
  `P_ES_COTIZACION_INTERNA = 1` y el llamador no pasó `P_NUEVO_COD_RESULTADO_RECLAMO` explícito: lee la
  macro `COLENVPRES` de `CONFIGURACION_GENERAL` (valor actual `13`, PARA ENVIAR PRESUPUESTO) y la
  aplica como nuevo resultado, mismo patrón que ya usa `PROC_APR_PRES_TICKET_PORTAL` con `PRESAPROTI`.
- Ninguna otra rama del procedure cambia: si el llamador ya manda `P_NUEVO_COD_RESULTADO_RECLAMO`
  explícito (edición manual general del ticket), ese valor sigue ganando sin tocarse. Las ramas de
  cambio de prioridad, cambio de tipo de sistema, reasignación de usuario destino y mensajes generales
  (sin `P_ES_COTIZACION_INTERNA = 1`) quedan intactas.
- No se toca el JS de `detalleTicketInterno` — el fix es enteramente en el stored procedure.

### Fuera de alcance

Cualquier otra transición automática de resultado ya resuelta (aprobar/rechazar presupuesto desde el
portal, cierre, agenda). Tampoco se toca `abm/detalleTicket` (portal cliente) ni `abm/pruebaAdjuntos`:
ninguno de los dos pasa `P_ES_COTIZACION_INTERNA = 1` hoy (confirmado por grep en `detalleTicket`;
`pruebaAdjuntos` no está tomado en este checkout, señalado como riesgo en Impact).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/cotizacion-interna-actualiza-resultado`: la cotización interna enviada desde
  `abm/detalleTicketInterno` mueve automáticamente el resultado del ticket a PARA ENVIAR PRESUPUESTO,
  sin pisar un cambio de resultado explícito del mismo llamado.

### Modified Capabilities
(ninguna — no hay capability existente documentando el comportamiento actual de
`PROC_INS_MEN_TICKET_PORTAL`/`enviarCotizacionInterna()`, así que no hay requirement previo que
modificar)

## Impact

**Código/formulario afectado**: ninguno en JS — el cambio es 100% en el stored procedure
`PROC_INS_MEN_TICKET_PORTAL`. `abm/detalleTicketInterno` (COD_PROCESO_SISTEMA 170421176, ya tomado en
este checkout) es el formulario cuyo comportamiento cambia (vía `enviarCotizacionInterna()`), sin
editarle código.

**Tools MCP para el cambio estructural**: ninguna — no se crea ni modifica ningún control, evento,
columna de grilla ni dependencia de `abm/detalleTicketInterno`.

**Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_INS_MEN_TICKET_PORTAL` (misma firma de entrada/
salida, solo cambia lógica interna en la rama `P_ES_COTIZACION_INTERNA = 1`). Sin cambios de esquema
de tablas.

**Consumidores de `PROC_INS_MEN_TICKET_PORTAL`** (`JKMT_DONDE_SE_USA`, riesgo general **MEDIO** — cambia
solo lógica interna, misma firma):
- `abm/detalleTicketInterno` (`FORM_ONLOAD`, `FORM_SCRIPTS`): consumidor objetivo del fix.
- `abm/detalleTicket` (`FORM_ONLOAD`, `FORM_SCRIPTS`, portal cliente): confirmado por grep que no pasa
  `P_ES_COTIZACION_INTERNA = 1` en este checkout — no debería verse afectado, pero no hay cobertura de
  tests que lo garantice si cambia en el futuro.
- `abm/pruebaAdjuntos` (`FORM_SCRIPTS`): **riesgo ALTO de verificación** — no está tomado en este
  checkout, no se pudo confirmar si pasa `P_ES_COTIZACION_INTERNA = 1`. Revisar antes de aplicar si se
  toma el formulario, o aceptar el riesgo si es un formulario de prueba/descartable (nombre sugiere
  testing de adjuntos, no flujo de cotización).

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna — no se agrega ningún
webservice/browser/reporte nuevo, `PROC_INS_MEN_TICKET_PORTAL` ya está linkeado.
