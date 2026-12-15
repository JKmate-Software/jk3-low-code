**Tarea JKmate:** #6803 — Precargar grilla de selección de etiquetas en modal de misTareas (evitar parpadeo)

## Why

En `abm/misTareas`, el picker de etiquetas del modal de agregar/editar tarea recarga su grilla de
selección (`#modal-select-etiqueta`) recién al tocar la lupa (`btnbuscar`), lo que produce un
parpadeo visible: primero se ve el contenido de la apertura anterior y luego se reemplaza por la
carga nueva. Precargando esa grilla al abrir el modal padre (`#modal-agregar-tarea`) se elimina ese
parpadeo sin tocar la lógica de selección en sí.

El mismo parpadeo ocurre en el picker de etiquetas del panel de filtros
(`INPUT_ETIQUETAS_FILTRO`/`#modal-select-etiquetas-filtro`): la grilla se recarga recién al tocar su
lupa, en vez de quedar precargada al abrir el panel de filtros (`BTN_FILTROS`).

## What Changes

- Mover la carga de datos de la grilla de selección de etiquetas (actualmente disparada en el
  evento click de `btnbuscar`) al evento de apertura de `#modal-agregar-tarea`, tanto en alta como
  en edición de tarea.
- El evento click de `btnbuscar` deja de recargar la grilla; solo abre el submodal
  `#modal-select-etiqueta` ya con los datos precargados.
- Mismo movimiento para el picker de etiquetas del panel de filtros: la carga de
  `grillaSelEtiquetasFiltro` pasa del click de la lupa de `INPUT_ETIQUETAS_FILTRO`
  (`btnBuscarEtiquetasFiltro`) a la apertura del panel de filtros (`BTN_FILTROS` /
  `abrirFiltrosPopover`).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/asignacion-etiquetas-tarea`: el requirement "Selector de etiqueta en el modal de
  tarea" / escenario "Apertura del picker de etiqueta" cambia el momento en que se carga la grilla
  del picker — pasa de cargarse al tocar la lupa a quedar precargada al abrir
  `#modal-agregar-tarea`.
- `misTareas/filtro-etiquetas-listado`: el requirement "Selector múltiple de etiquetas en el panel
  de filtros" tiene el mismo cambio de momento de carga — pasa de cargarse al tocar la lupa de
  `INPUT_ETIQUETAS_FILTRO` a quedar precargada al abrir el panel de filtros (`BTN_FILTROS`).

## Impact

- Código/formulario afectado: `abm/misTareas` — evento de apertura de `#modal-agregar-tarea`
  (alta y edición) y evento click de `btnbuscar` sobre `txtEtiquetaAEA`; y, para el picker de
  filtros, `abrirFiltrosPopover` (click de `BTN_FILTROS`) y el evento click de `btnbuscar` sobre
  `INPUT_ETIQUETAS_FILTRO` (`btnBuscarEtiquetasFiltro`).
- Tools MCP: no aplica cambio estructural de controles — es edición de JS de eventos ya existentes
  (`eventos/*.js`), no requiere `crear_control`/`modificar_control`. Igual se debe ejecutar
  `compilar_y_previsualizar` tras el cambio.
- Cambios de BD: sin cambios de esquema (no se toca `PROC_LIST_ETIQUETAS_TAREAS` ni la tabla
  puente tarea-etiqueta).
- Dependencias nuevas: ninguna (reutiliza el mismo webservice/procedure ya linkeado para cargar el
  catálogo de etiquetas).
