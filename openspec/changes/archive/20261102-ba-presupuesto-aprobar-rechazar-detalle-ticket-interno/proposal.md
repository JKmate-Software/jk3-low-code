**Tarea JKmate:** #6561 -- Replicar aprobar/rechazar presupuesto en detalleTicketInterno para usuarios con PUEDE_PRESUPUESTAR

## Why

En `abm/detalleTicketInterno` el usuario interno con `USUARIOS.PUEDE_PRESUPUESTAR = 1` hoy solo ve el
presupuesto en modo lectura (tarjeta con estado, importe y descarga de comprobante): no tiene forma de
aprobarlo o rechazarlo desde ahí, a diferencia del cliente en `abm/detalleTicket`, que ya cuenta con esa
acción completa (botones + modal de confirmación). Esto obliga a pasar por otro canal para resolver un
presupuesto pendiente cuando quien debe decidir es un usuario interno habilitado.

## What Changes

- En `abm/detalleTicketInterno`, la tarjeta de presupuesto (`#contenedor-presupuesto`) muestra los
  botones "Aprobar" / "Rechazar/Consultar" para cada presupuesto con `PUEDE_APROBAR === 1` /
  `PUEDE_RECHAZAR === 1`, igual que ya hace `abm/detalleTicket`, pero condicionado además a que el
  usuario logueado tenga `PUEDE_PRESUPUESTAR === 1` (gating ya resuelto por
  `permiso-presupuestar-usuario`, vía `estadoActual.puedePresupuestar`).
- Se agrega el control modal de confirmación (`#modal-confirmar-presu` o equivalente) a
  `abm/detalleTicketInterno`, con el mismo diseño/textos dinámicos que el de `abm/detalleTicket`.
- Confirmar en el modal ejecuta la aprobación/rechazo contra los mismos webservices ya usados por
  `abm/detalleTicket` (`PROC_APR_PRES_TICKET_PORTAL` / `PROC_RECH_PRES_TICKET_PORTAL`), usando
  `_usuario.COD_USUARIO` del usuario interno logueado, y refresca presupuesto/info del ticket igual que
  hoy hace `recargarPresupuesto()`/`recargarInfoTicket()` en este formulario.
- No se toca `abm/detalleTicket` ni la lógica ya existente de ocultar "Asociar presupuesto".

## Capabilities

### New Capabilities
- `detalle_ticket_interno/aprobar-rechazar-presupuesto`: permite a un usuario interno con
  `PUEDE_PRESUPUESTAR = 1` aprobar o rechazar un presupuesto pendiente del ticket desde
  `abm/detalleTicketInterno`, con el mismo flujo visual y de confirmación que ya usa `abm/detalleTicket`.

### Modified Capabilities
(ninguna — `permiso-presupuestar-usuario` se reutiliza tal cual, sin cambiar sus requirements)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno` (ID `170421176`).
  - Evento a modificar: `eventos/170421176-FORM_SCRIPTS.js` — función `cargarPresupuesto(datos)`
    (agregar renderizado de `btnAprobar`/`btnRechazar` condicionado por permiso) y nuevas funciones
    `abrirConfirmacionPresupuesto(cod, accion)`, `aprobarPresupuesto(cod)`, `rechazarPresupuesto(cod)`
    (réplica de las de `170421168-detalleTicket`).
  - Cambio estructural: agregar el control modal de confirmación (vía tool MCP `crear_control`, no
    editando `form.html` a mano) y su evento de click de confirmación (vía
    `crear_evento_control`), análogo al control `CONTROL_FORM_17042343` + evento
    `170421168-17042343-CONTROL_FORM_17042343_CLICK.js` de `detalleTicket`.
  - Tras cualquier tanda de cambios estructurales: `compilar_y_previsualizar` antes de revisar
    `form.json`/`form.html`.
- **Formulario de referencia (solo lectura, no se modifica)**: `JK3-ADA/Forms/170421168-detalleTicket`
  (ID `170421168`) — fuente de estilos, modal y lógica a replicar.
- **Base de datos**: sin cambios de esquema. `PROC_GET_PRES_TICKET_PORTAL` (ya linkeado a
  `detalleTicketInterno`) ya devuelve `PUEDE_APROBAR`/`PUEDE_RECHAZAR`; `PROC_APR_PRES_TICKET_PORTAL` y
  `PROC_RECH_PRES_TICKET_PORTAL` ya existen como objetos de BD (reutilizados tal cual de
  `detalleTicket`, sin modificar su firma ni su lógica).
- **Dependencias nuevas a declarar** en
  `JK3-ADA/Forms/170421176-detalleTicketInterno/dependencias/dependencias.json`: los webservices
  `PROC_APR_PRES_TICKET_PORTAL` y `PROC_RECH_PRES_TICKET_PORTAL` (ya existen en el catálogo del IDE
  JK3 — ver `COD_METODO_WEBSERVICE` 1704211 y 1704210 — pero no están linkeados a este formulario).
  Por regla del repo, el linkeo se hace a pedido y con confirmación explícita (tabla de
  webservice/formulario) antes de ejecutarlo — ver tarea correspondiente en `tasks.md`.
