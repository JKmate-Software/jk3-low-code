**Tarea JKmate:** #6205 -- detalleTicketInterno: campo PUEDE_PRESUPUESTAR y botón "Enviar Cotización Interna"

## Why

Hoy, para pedir un presupuesto a un cliente, cualquier persona del equipo interno puede asociar un
presupuesto desde `abm/detalleTicketInterno` sin pasar por nadie que sepa cotizar, y no existe una
forma estructurada de dejar registrado "necesito que alguien cotice esto" dentro del propio ticket:
el pedido de cotización circula por fuera del sistema (chat, verbal). Se necesita poder marcar qué
usuarios están habilitados para presupuestar, ocultarles el atajo de "Asociar presupuesto" a quien
no lo esté, y dar una vía formal para que cualquier usuario le pida una cotización a un usuario
habilitado, dejando trazabilidad en el propio ticket.

## What Changes

- Nuevo campo `PUEDE_PRESUPUESTAR` (SMALLINT 0/1) en la tabla `USUARIOS`, que indica si ese usuario
  está habilitado para presupuestar.
- El botón "Asociar presupuesto" de `abm/detalleTicketInterno` se oculta cuando el usuario logueado
  no tiene `PUEDE_PRESUPUESTAR = 1`.
- Nuevo botón "Enviar Cotización Interna" en `abm/detalleTicketInterno`, que abre una modal para
  pedirle una cotización a un usuario habilitado, con: cantidad de horas, si se cotiza a valor hora,
  usuario destino (solo usuarios con `PUEDE_PRESUPUESTAR = 1`) y una descripción de lo que se está
  cotizando (precargada con el `PEDIDO_NORMALIZADO` actual del ticket, si ya tiene uno).
- Al confirmar el envío: se dejar registrado un mensaje interno con el detalle de la cotización
  pedida, se guarda la descripción como `PEDIDO_NORMALIZADO` del ticket, y el ticket pasa a estar
  asignado al usuario destino elegido.
- Marcar manualmente con `PUEDE_PRESUPUESTAR = 1` al usuario de Lore queda **fuera de esta
  propuesta**: es un paso que el desarrollador va a hacer a mano una vez que la columna exista (no
  genera task ni script en `db-scripts/`).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/permiso-presupuestar-usuario`: el flag `PUEDE_PRESUPUESTAR` en `USUARIOS`
  y su efecto sobre la visibilidad del botón "Asociar presupuesto".
- `detalle_ticket_interno/envio-cotizacion-interna`: el botón/modal "Enviar Cotización Interna" y lo
  que ocurre al confirmarlo (mensaje interno, `PEDIDO_NORMALIZADO`, reasignación del ticket).

### Modified Capabilities
(ninguna — no se modifica el comportamiento de ninguna capability ya documentada en
`openspec/specs/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno`
  (`abm/detalleTicketInterno`) — nuevos controles (botón + modal) y sus eventos, más ajuste del
  `onLoad`/carga inicial para ocultar "Asociar presupuesto" según el usuario logueado.
- **Tools MCP para el cambio estructural**: `crear_control` (botón "Enviar Cotización Interna" +
  campos de la modal), `crear_evento_control` (click del botón, submit de la modal),
  `crear_webservice_desde_procedure` (linkear el nuevo procedure de listado de usuarios que pueden
  presupuestar), `compilar_y_previsualizar` al final de la tanda.
- **Cambios de BD**:
  - `ALTER TABLE USUARIOS ADD PUEDE_PRESUPUESTAR SMALLINT DEFAULT 0` — script nuevo en
    `db-scripts/`, pendiente de confirmación del desarrollador (ver tasks.md).
  - `CREATE PROCEDURE PROC_GET_USUARIOS_PRESUPUESTAN` — nuevo SP de solo lectura, mismo patrón sin
    contrato `RESULTADO`/`MENSAJE_ERROR` que `PROC_GET_USUARIOS_ACTIVOS`/
    `PROC_GET_INFO_TICKET_PORTAL` (dataset simple vía `SUSPEND`) — script nuevo en `db-scripts/`,
    pendiente de confirmación (ver tasks.md).
  - **Sin cambios** en `PROC_INS_MEN_TICKET_PORTAL`: ya soporta en una sola invocación el mensaje
    interno (`P_MENSAJE` + `P_ES_INTERNO=1`), guardar `PEDIDO_NORMALIZADO`
    (`P_PEDIDO_NORMALIZADO`) y reasignar el ticket (`P_COD_USUARIO_DESTINO`) — no requiere
    modificación, solo una invocación nueva desde el JS del botón. Ver design.md para el detalle de
    un efecto colateral conocido de este procedure (mensaje automático duplicado por el bloque de
    `PEDIDO_NORMALIZADO`).
- **Dependencias nuevas a declarar en `dependencias.json`**: el nuevo webservice
  `PROC_GET_USUARIOS_PRESUPUESTAN` (se pedirá confirmación explícita antes de linkearlo, según la
  regla de dependencias faltantes del formulario).
