## Why

El equipo de soporte no tiene, de un vistazo, una vista por "bandeja de trabajo" en
`abm/misTicketsInterno`: las 5 cards actuales muestran métricas semanales fijas (altas/cierres de los
últimos 7 días) que no sirven para priorizar el día a día, y la fila de badges de estado/resultado
(`#contenedor-badges-estado`) convive con esas cards como un segundo mecanismo de filtro paralelo,
sin que ninguno de los dos agrupe tickets por la próxima acción real del operador. El catálogo
`RESULTADOS_RECLAMOS` ya tiene (desde el change archivado `flc-reordenar-estados-acciones-tickets`)
los 13 resultados activos necesarios para agruparlos en bandejas — falta construir esa vista.

## What Changes

- Se reemplazan las 5 cards actuales de `abm/misTicketsInterno` (`CONTROL_FORM_17042217`) por 6 cards
  de "bandeja de trabajo" (Para revisar, Para presupuestar, Para agendar, En gestión, A facturar,
  Esperando al cliente), cada una agrupando `RESULTADOS_RECLAMOS` por `COD_RESULTADO_RECLAMO` (mapeo
  por código en JS, sin tocar el catálogo). Cada card muestra título, cantidad y una línea
  descriptiva; todas menos "Esperando al cliente" muestran una alerta "N sin movimiento +7 días"
  cuando corresponde.
- Click en una card filtra la grilla a esa bandeja y la marca seleccionada; un segundo click o el
  botón "Ver todas" quita el filtro. Las cantidades de las cards se recalculan junto con los demás
  filtros activos (responsable, cliente, etc.), usando el mismo resultado que ya trae `cargarTickets()`.
- **BREAKING (solo UI de este formulario)**: se elimina la fila de badges dinámicos
  (`#contenedor-badges-estado`, `badges-estado-dinamicos`), el badge `badge-presupuesto-pendiente`, el
  botón `BTN_CANCELADO_FINALIZADO` y el switch `SWITCH_TODO_NINGUNO` — las cards nuevas son el único
  mecanismo de filtro por estado/resultado. Se agrega en su lugar un selector "Mostrar: Abiertos |
  Cerrados" (default Abiertos); con "Cerrados" las 6 cards pasan a ser 2 (Finalizados, Cancelados).
- Se agrega un panel colapsable "Más filtros" que agrupa Prioridad, Tipo sistema, Agendado a, Fecha
  desde/hasta, Fecha de agenda y "Ordenar por" (se le suma una 5ª opción, "Más tiempo sin movimiento
  primero", default cuando Mostrar=Abiertos); el botón indica la cantidad de filtros ocultos activos.
  Los filtros Nro de ticket, Buscar, Responsable, Cliente y Mostrar quedan siempre visibles.
  `select-responsable` cambia su valor inicial al usuario actual por "Todo el equipo".
- `chk_modo_reducido` se invierte a un switch "Vista ampliada" (default apagado, reubicado sobre la
  grilla, sin persistencia entre sesiones) con el mismo criterio reducida/ampliada ya implementado en
  `armarFilasGrilla()`, sumando Tipo/Prioridad/Agenda en ampliada.
- Se fusionan las columnas de grilla `ACCION` (`CONTROL_GRID_17042216_14`) y `ESTADO`
  (`CONTROL_GRID_17042216_5`) en una sola columna "Próxima acción · Estado": arriba un badge con el
  resultado, coloreado según la bandeja a la que pertenece; abajo, en texto chico gris, el estado. Se
  elimina la columna `ESTADO` como columna separada.
- En toda la grilla, los valores vacíos pasan de "SIN ASIGNAR" (azul) a "—" (gris), excepto
  `RESPONSABLE` vacío que pasa a "Sin responsable" (rojo).

### Fuera de alcance

Modelo de datos (`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`, ya completo), el portal cliente y
cualquier otro formulario. No se toca `abm/dashboardTicketsInterno`.

## Capabilities

### New Capabilities
- `mis_tickets_interno/bandejas-de-trabajo`: las 6 cards de bandeja de trabajo (8 en "Cerrados"→2),
  su mapeo a `RESULTADOS_RECLAMOS` por código, el filtro por click/selección y el selector
  Abiertos/Cerrados que reemplazan al mecanismo de badges.
- `mis_tickets_interno/panel-mas-filtros`: el panel colapsable de filtros secundarios, el indicador
  de cantidad, el default de `select-responsable`, el orden "más tiempo sin movimiento" y el switch
  "Vista ampliada".
- `mis_tickets_interno/columna-proxima-accion-estado`: la columna unificada de la grilla y el formato
  de valores vacíos ("—" gris / "Sin responsable" rojo).

### Modified Capabilities
(ninguna — `mis_tickets_interno/consolidacion-estados-acciones` es sobre el catálogo de BD, no sobre
esta UI, y no cambia)

## Impact

**Código/formulario afectado**: `abm/misTicketsInterno` (COD_PROCESO_SISTEMA 170421179, ya tomado en
este checkout) únicamente — controles `CONTROL_FORM_17042217` (cards), `CONTROL_FORM_17042223` y sus
hijos (badges/switch/botón a eliminar), `select-responsable`, `CONTROL_FORM_1704278` (Ordenar por),
`chk_modo_reducido`, y las columnas `CONTROL_GRID_17042216_14`/`_5` de `GRID_MISTICKETS`. Eventos
existentes a editar directo en `eventos/`: `170421179-FORM_SCRIPTS.js`, `170421179-FORM_ONLOAD.js`,
`170421179-17042216-GRID_MISTICKETS_ONPINTARCELDA.js`,
`170421179-17042216-1-CONTROL_GRID_17042216_1_ONPINTARCELDA.js`,
`170421179-17042224-BTN_LIMPIAR_CLICK.js`.

**Tools MCP para el cambio estructural**: `modificar_control` (HTMLBOX de cards, filtros, switch),
`eliminar_control` (badges/switch/botón viejos), `crear_control` (selector Abiertos/Cerrados, botón
"Más filtros" y su panel), `modificar_columna_grilla`/`eliminar_columna_grilla` (columna
ACCION·ESTADO). Protocolo de `compilar_y_previsualizar` tras cada tanda.

**Cambios de BD**: sin cambios de esquema. El catálogo `RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS` ya
tiene, desde el change archivado `flc-reordenar-estados-acciones-tickets` (2026-10-21), los 13
resultados activos y los 6 estados consolidados que este change necesita — el mapeo card→resultado
vive como tabla JS literal en `FORM_SCRIPTS.js`.

**Dependencias nuevas a declarar en `dependencias.json`**: ninguna — no se agrega ningún
webservice/browser/reporte nuevo.

**Relación con `openspec/changes/flc-estados-accionables-tickets/` (change en curso, no archivado)**:
su task 6 (ya `[x]`, aplicada en vivo sobre este mismo formulario) construyó el mecanismo de badges
dinámicos (`#contenedor-badges-estado`, `PROC_GET_ESTADOS_FILTRO`) junto con las 5 cards actuales como
único mecanismo de filtro — tras descartar explícitamente una primera versión con cards separadas por
"dos mecanismos de filtro distintos" conviviendo. Este change reemplaza ese resultado con un enfoque
distinto (cards como único mecanismo, sin badges) para el mismo problema. Es un change **nuevo e
independiente** (decisión explícita del desarrollador, no una actualización de
`flc-estados-accionables-tickets`): ese change sigue abierto con sus tasks 5 (dashboard interno), 7
(Playwright) y 8 (verificación manual) pendientes, ninguna de las cuales toca lo que modifica este
change. No se tocan los artifacts de `flc-estados-accionables-tickets`.
