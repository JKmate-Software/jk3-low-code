## Why

Hoy `abm/misTicketsInterno` solo agrupa el trabajo por bandeja de todo el equipo (`CONTROL_FORM_17042217`,
`PROC_GET_CONTEO_BANDEJAS`). Un operador no tiene forma de ver, de un vistazo, cuánto de ESE trabajo es
suyo: cuántos tickets tiene asignados, cuáles están en gestión, cuáles tienen agenda hoy, cuáles llevan
más de 7 días sin movimiento (y no dependen del cliente) y cuántos cerró este mes. Hoy tiene que armar esa
vista a mano combinando el filtro Responsable con cada bandeja.

## What Changes

- Agrega un control de solapas sobre las cards existentes de `abm/misTicketsInterno`: "Bandejas del
  equipo" | "Mis pendientes", con un texto de contexto chico junto a las solapas.
- "Bandejas del equipo" pasa a vivir dentro de la primera solapa, **sin cambios de lógica, cálculos ni
  comportamiento** (mismas 6/2 cards, mismo `PROC_GET_CONTEO_BANDEJAS`, mismo click para filtrar la
  grilla).
- Agrega la solapa "Mis pendientes", con 5 cards nuevas calculadas siempre sobre los tickets del usuario
  logueado (Asignados a mí, En gestión, Agenda de hoy, Sin movimiento +7 días, Finalizados este mes),
  reutilizando el mismo componente visual de card que ya usan las bandejas del equipo.
- En "Mis pendientes", la grilla se fuerza a mostrar solo los tickets del usuario logueado,
  independientemente del valor que tenga seleccionado el combo `select-responsable` (ese combo no se
  toca: sigue interactivo e intacto, simplemente su valor no se usa en esta solapa).
- Cambiar de solapa limpia la card seleccionada. La última solapa elegida se recuerda por usuario
  (`localStorage`, sin persistencia server-side nueva).

## Capabilities

### New Capabilities
- `mis_tickets_interno/solapas-vista`: el control de solapas en sí — dos opciones, default, persistencia
  por usuario, texto de contexto de cada solapa, y que cambiar de solapa limpia la card seleccionada.
- `mis_tickets_interno/mis-pendientes`: las 5 cards de "Mis pendientes" (qué cuentan, su línea de
  contexto, los códigos de estado/resultado usados), el comportamiento de click-para-filtrar propio de
  esta solapa, y que en esta solapa la grilla y las cards siempre se calculan sobre el usuario logueado
  sin importar el filtro Responsable.

### Modified Capabilities
(ninguna — `mis_tickets_interno/bandejas-de-trabajo` no cambia ningún requirement: las 6/2 cards de
equipo mantienen exactamente sus mismos cálculos, códigos y comportamiento de click/selección; solo
cambia el contenedor visual que las aloja, que es responsabilidad de `solapas-vista`)

## Impact

- **Formulario**: `abm/misTicketsInterno` (`JK3-ADA/Forms/170421179-misTicketsInterno`).
  - Estructura (tools MCP `crear_control`/`modificar_control`/`mover_control`): nuevo control de
    solapas sobre `CONTROL_FORM_17042217`, nuevo contenedor de cards para "Mis pendientes" (mismo patrón
    que `#contenedor-bandejas-trabajo`).
  - Eventos: cambios en `eventos/170421179-FORM_SCRIPTS.js` (estado de solapa activa, persistencia en
    `localStorage`, nueva función de carga/render de cards de "Mis pendientes", ajuste de `cargarTickets`
    para forzar `P_COD_USUARIO_RESPONSABLE` al usuario logueado cuando la solapa activa es "Mis
    pendientes", nuevo fetch independiente para "Finalizados este mes") y en `eventos/170421179-FORM_onLoad.js`
    (inicializar la solapa desde `localStorage`).
  - Sin cambios en `PROC_GET_TICKETS_ADMIN_PORTAL` ni `PROC_GET_CONTEO_BANDEJAS` (se reusan tal cual).
- **Base de datos**: un procedure nuevo, `PROC_GET_CONTEO_MIS_PENDIENTES` — ver
  `db-scripts/misTicketsInterno/pendientes/`. Sin alteración de tablas existentes ni `INSERT` de datos.
- **Dependencias**: ninguna dependencia nueva de webservice/browser/reporte a declarar — el webservice
  que expondrá `PROC_GET_CONTEO_MIS_PENDIENTES` se linkea a este formulario como parte de la
  implementación (tool MCP `crear_webservice_desde_procedure` + `linkear_webservice_formulario`), no es
  un objeto ya existente que haya que detectar.
- **Fuera de alcance**: `mis_tickets_interno/consolidacion-estados-acciones` (modelo de datos de
  estados/acciones), portal de cliente, `dashboardTicketsInterno`, `detalleTicketInterno`, y el combo
  `select-responsable` en sí (su lógica de default por permisos vive en la Plantilla compartida, fuera de
  este checkout).
