## Why

Los estados actuales de un reclamo/ticket ("EN TRÁMITE", "INICIADO", "INICIADO Y EN TRÁMITE") son indistinguibles para quien los usa, tanto del lado cliente como del lado soporte. Con datos de producción: ese trío representa solo el 5% de los tickets activos y el flag `INICIADO` de `ESTADOS_RECLAMOS` no tiene ninguna lógica de negocio atada en ningún procedure — es puro ruido. El 86% restante de los tickets activos está amontonado en el resultado único "EN TRÁMITE", sin ninguna sub-clasificación: hoy es 1 resultado = 1 estado, sin granularidad real debajo. El equipo de soporte no tiene forma de saber, de un vistazo, qué tickets tiene para agendar, para enviar presupuesto, o pendientes de facturar — cada una de esas listas se arma hoy a mano o con lógica ad-hoc dispersa en los procedures del dashboard.

## What Changes

- Se consolida el estado visible para el cliente (`ESTADOS_RECLAMOS.ESTADO`): los estados `INICIADO`, `EN TRÁMITE`, `INICIADO Y EN TRÁMITE` y `A PRESUPUESTAR` se unifican en un único `EN TRÁMITE`. El resto de los estados cliente-visibles (`PRESUPUESTO PENDIENTE APROBACIÓN`, `PRESUPUESTO APROBADO`, `AGENDADO`, `FINALIZADO`, `CANCELADO`) se mantienen sin cambios de significado.
- Se agrega un nuevo estado cliente-visible `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`, para el caso en que el trabajo ya se resolvió/instaló y se espera que el cliente confirme. No cuenta como "en trámite" ni como "finalizado" en los flags de `ESTADOS_RECLAMOS`.
- Se agrega una capa interna de granularidad (`RESULTADOS_RECLAMOS`) bajo el estado `EN TRÁMITE`, orientada a la próxima acción del operador: `PARA REVISAR`, `PARA AGENDAR`, `PARA ENVIAR PRESUPUESTO`, `EN GESTIÓN` (catch-all).
- Se agregan dos resultados nuevos bajo el estado `FINALIZADO` (que sigue siendo el único cierre terminal, no depende de si el ticket está facturado): `A FACTURAR` (se asigna automáticamente al finalizar si el ticket tiene un presupuesto aprobado sin factura vinculada) y `FACTURADO` (se asigna al vincular la factura).
- El dashboard interno (`abm/dashboardTicketsInterno`) expone 7 colas de trabajo como botones/contadores (Para revisar, Para agendar, Para enviar presupuesto, Presupuesto +10 días sin respuesta, Pendiente confirmación cliente, Cancelados, A facturar); cada uno filtra la lista de `abm/misTicketsInterno` a esos tickets exactos.
- Se modifica `PROC_CERRAR_TICKET_PORTAL` (existente, el cierre operador-only que ya usa `abm/detalleTicketInterno` con motivo libre, confirmado con `JKMT_DONDE_SE_USA`) para que, al cerrar un ticket, decida automáticamente entre el resultado de cierre normal y `A FACTURAR` según corresponda, en vez de usar siempre la misma macro de resultado de cierre. El resto de su comportamiento (motivo obligatorio, validación de operador, marcar eventos realizados) no cambia.
- El cierre manual desde soporte (cuando la confirmación llega por un canal fuera del portal — teléfono, WhatsApp, etc.) **ya existe** con ese mismo mecanismo — no se agrega nada nuevo ahí.
- Los tickets activos existentes en los resultados viejos (EN TRÁMITE genérico, INICIADO, INICIADO Y EN TRÁMITE, A PRESUPUESTAR) se migran al nuevo resultado `EN GESTIÓN` por default — no hay señal en los datos para reclasificarlos automáticamente en una cola más específica.
- **BREAKING** (solo a nivel de datos/catálogo, no de contrato de API): los valores de texto que hoy devuelve `ESTADOS_RECLAMOS.ESTADO` para INICIADO/INICIADO Y EN TRÁMITE/A PRESUPUESTAR dejan de existir como tales — cualquier consumidor externo al portal/admin que dependa de esos literales debe revisarse (ver Impact).

### Fuera de alcance de esta pasada (próxima pasada)

Para acotar el tamaño de este change, quedan explícitamente afuera — ya charlados con el desarrollador, se retoman en un change aparte:
- Botón "Vincular factura" en `abm/detalleTicketInterno` (cerrar el ciclo `A FACTURAR` → `FACTURADO`). Mientras tanto, los tickets en `A FACTURAR` son visibles en el dashboard pero no tienen forma de salir de ese resultado desde la UI — se acumulan hasta la próxima pasada.
- Botón "Confirmar resolución" en el portal cliente (`abm/detalleTicket`), para que el cliente cierre su propio ticket desde `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`. Mientras tanto, ese cierre lo hace soporte manualmente con el mecanismo de cierre existente (motivo libre).

## Capabilities

### New Capabilities
- `dashboard_tickets_interno/colas-de-trabajo-tickets`: 7 contadores/botones en el dashboard interno, cada uno representando una cola de trabajo (para revisar, para agendar, para enviar presupuesto, presupuesto +10 días sin respuesta, pendiente confirmación cliente, cancelados, a facturar), que al presionarse filtran la lista de tickets a esos casos exactos.
- `mis_tickets_interno/filtro-por-cola-de-trabajo`: la lista interna de tickets recibe y aplica el filtro disparado desde el dashboard (por resultado interno, por estado, o por condición temporal como "presupuesto +10 días sin respuesta").
- `detalle_ticket_interno/cierre-decide-facturacion`: el cierre de un ticket (mecanismo existente, operador-only) decide automáticamente, en el momento de cerrar, si corresponde el resultado `A FACTURAR` (presupuesto aprobado sin factura vinculada) o el resultado de cierre normal.
- `detalle_ticket/estados-ticket-consolidados`: catálogo final de estados que el cliente puede ver para un ticket (`EN TRÁMITE` unificado, `PRESUPUESTO PENDIENTE APROBACIÓN`, `PRESUPUESTO APROBADO`, `AGENDADO`, `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`, `FINALIZADO`, `CANCELADO`) y el comportamiento esperado de la página de detalle para cada uno.

### Modified Capabilities
(ninguna — ningún formulario tocado por este change tiene specs previas en `openspec/specs/`)

## Impact

**Código/formulario afectado** (ninguno tomado todavía en este checkout, hace falta `tomar_formulario_inspeccion` antes de aplicar):
- `abm/dashboardTicketsInterno` (COD_PROCESO_SISTEMA 170421174): trabajo nuevo (7 contadores).
- `abm/misTicketsInterno` (COD_PROCESO_SISTEMA 170421179): trabajo nuevo (filtro por cola de trabajo).
- `abm/detalleTicketInterno` (COD_PROCESO_SISTEMA 170421176): sin cambios de UI en esta pasada — se toma solo para verificar, antes de modificar `PROC_CERRAR_TICKET_PORTAL`, qué control/evento lo invoca realmente (`JKMT_DONDE_SE_USA` lo marca en `FORM_ONLOAD` y en un control, a confirmar si es un falso positivo de búsqueda de texto).
- `abm/detalleTicket`, `abm/misTickets`, `abm/dashboardTicketsCliente`: impacto pasivo únicamente (reflejan el nuevo catálogo de estados sin requerir ninguna interacción nueva); no se toman en esta pasada — queda como verificación liviana a futuro si el listado de estados posibles está hardcodeado en algún control/filtro.

**Tools MCP para el cambio estructural**: `crear_control` / `crear_evento_control` para los 7 contadores/filtros del dashboard interno; `modificar_control` si hace falta ajustar la grilla existente de `misTicketsInterno`; protocolo de `compilar_y_previsualizar` tras cada tanda.

**Cambios de BD** (van como scripts en `db-scripts/`, ubicación exacta a confirmar con el desarrollador porque el change toca varios formularios a la vez — ver `tasks.md`):
- INSERT en `ESTADOS_RECLAMOS`: 1 fila nueva (`PENDIENTE DE CONFIRMACIÓN DEL CLIENTE`).
- INSERT en `RESULTADOS_RECLAMOS`: 7 filas nuevas — `PARA REVISAR`, `PARA AGENDAR`, `PARA ENVIAR PRESUPUESTO`, `EN GESTIÓN` (bajo `EN TRÁMITE`); `A FACTURAR`, `FACTURADO` (bajo `FINALIZADO` — `FACTURADO` queda sin ningún camino para asignarse hasta la próxima pasada, se crea igual para no tener que volver a tocar el catálogo); `PENDIENTE DE CONFIRMACIÓN DEL CLIENTE` (bajo el estado nuevo homónimo).
- UPDATE de migración (vía `INSERT` de un nuevo hito por ticket activo, no `UPDATE` directo sobre `DET_RECLAMOS_CLIENTES` — ver design.md): reclasificar los tickets con resultados viejos (`EN TRÁMITE` genérico, `INICIADO`, `INICIADO Y EN TRÁMITE`, `A PRESUPUESTAR`) hacia `EN GESTIÓN`.
- Config: nueva macro general `TICKFACT` (`CONFIGURACION_GENERAL.MACRO` es `VARCHAR(10)`: `TICKCIERREFACT` no entraba) con el `COD_RESULTADO_RECLAMO` de `A FACTURAR`, análoga a la macro `TICKCIERRE` ya existente.
- **MODIFICADO** `PROC_CERRAR_TICKET_PORTAL` (riesgo MEDIO — mismo nombre/firma/campos de salida, solo cambia la lógica interna de qué resultado de cierre usa; confirmado con `JKMT_DONDE_SE_USA` que lo usa `abm/detalleTicketInterno`, referenciado en `FORM_ONLOAD` y en al menos un control — a verificar en detalle al tomar el formulario).
- **NUEVO** `PRV_CERRAR_RECLAMO` (privado): lógica común de cierre (decide macro `TICKCIERRE` vs `TICKFACT`, inserta hito, marca `EVENTOS.REALIZADO=1`), extraída de `PROC_CERRAR_TICKET_PORTAL` para que la pueda reusar también el procedure de confirmación del cliente cuando se construya en la próxima pasada.

**Dependencias nuevas a declarar en `dependencias/dependencias.json`**: ninguna en esta pasada — no se crean webservices nuevos (`PROC_CERRAR_TICKET_PORTAL` ya está linkeado a `detalleTicketInterno`). `PROC_ASOC_PRESUPUESTO_RECLAMO` y los webservices de la próxima pasada (vincular factura, confirmar resolución cliente) se declaran cuando se retome ese trabajo.
