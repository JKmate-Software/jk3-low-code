**Tarea JKmate:** #6856 — Agregar filtro por Proceso Sistema y corregir boton Limpiar en abm/misTareas

## Why

En el panel flotante de filtros (`COLLAPSE_FILTROS`) de `abm/misTareas` no existe forma de filtrar
por Proceso Sistema, y el botón "Limpiar" (`BTN_LIMPIAR_FILTROS`) no vacía el input de búsqueda en
tiempo real (`barraBusquedaMisTareas`), dejando texto residual tras limpiar. Ambos defectos
dificultan al desarrollador acotar rápidamente el listado de tareas.

## What Changes

- Agregar un combo nuevo "Proceso Sistema" dentro de `COLLAPSE_FILTROS`, con las mismas convenciones
  de los combos de filtro existentes (`RESPONSIVE: col-md-4`, aplica solo al presionar
  `BTN_BUSCAR_FILTROS`, participa del contador de filtros activos).
- Modificar el handler de `BTN_LIMPIAR_FILTROS` para que, además de limpiar los filtros actuales,
  vacíe también `barraBusquedaMisTareas` y dispare el refiltrado en tiempo real del tablero kanban —
  revirtiendo la decisión previa registrada en `misTareas/busqueda-tiempo-real-tareas` de mantener la
  barra de búsqueda desconectada de `BTN_LIMPIAR_FILTROS`.

## Capabilities

### New Capabilities

(ninguna — ambos cambios son requirements nuevos/modificados sobre capabilities ya existentes del
mismo formulario)

### Modified Capabilities

- `misTareas/filtros-panel-flotante`: agrega "Proceso Sistema" a la lista de campos de filtro que el
  panel debe preservar visibles (requirement "Ancho y legibilidad del panel flotante").
- `misTareas/busqueda-tiempo-real-tareas`: agrega el requirement de que `BTN_LIMPIAR_FILTROS` vacíe
  también `barraBusquedaMisTareas` y restaure el listado completo — contradice puntualmente la nota
  de implementación actual ("no está conectada a ... `BTN_LIMPIAR_FILTROS`"), que queda reemplazada
  por este change.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (`abm/misTareas`) — control
  nuevo (combo "Proceso Sistema") dentro de `COLLAPSE_FILTROS`, y JS del evento de
  `BTN_LIMPIAR_FILTROS` (`eventos/`).
- **Tools MCP para el cambio estructural**: `crear_control` (combo nuevo), `modificar_control` si
  hace falta ajustar `COLLAPSE_FILTROS`, `crear_evento_control`/edición directa del `.js` existente
  para `BTN_LIMPIAR_FILTROS`, y `compilar_y_previsualizar` tras la tanda de cambios.
- **Cambios de BD**: SÍ — el procedure `GET_ASIGNACION_DESARROLLADORES` (que ya devuelve
  `COD_PROCESO_SISTEMA`/`PROCESO` por fila) no tiene hoy ningún parámetro de entrada para filtrar por
  proceso sistema; hace falta agregarle `IN_COD_PROCESO_SISTEMA` (nullable, sin romper el
  comportamiento actual cuando viene `NULL`) y sumar la condición correspondiente al `WHERE`. El
  script de `ALTER PROCEDURE` se escribe en
  `db-scripts/misTareas/pendientes/alter-get-asignacion-desarrolladores-proceso-sistema.sql` y
  requiere confirmación explícita del desarrollador antes de aplicarse (ver `CLAUDE.md` — "Seguridad
  de datos"). El combo nuevo del panel de filtros, en cambio, no necesita objeto de BD nuevo: puede
  reutilizar el mismo patrón DATASET inline que ya usa `selProcesoSistemaTarea`
  (`COD_PROCESO_SISTEMA_CONTROL` 17042462, tipo de control 17) contra `PROC_GET_PROCESO_SISTEMA_TODOS`.
- **Impacto en consumidores de `GET_ASIGNACION_DESARROLLADORES`** (según `JKMT_DONDE_SE_USA`, agregar
  parámetro de entrada = riesgo ALTO aunque sea nullable/opcional):
  - `abm/agendaEventoTickets` (riesgo ALTO) — lo invoca desde `FORM_SCRIPTS`.
  - `abm/control_horarios_desarrolladores` (riesgo ALTO) — lo invoca desde `FORM_SCRIPTS`.
  - `abm/detalleTicketInterno` (riesgo ALTO) — lo invoca desde `FORM_ONLOAD`.
  - `abm/misTareas` (el propio formulario del change) también lo usa desde `FORM_ONLOAD`/
    `FORM_SCRIPTS`, pero no es un consumidor externo a validar.
- **Webservice a modificar**: `GET_ASIGNACION_DESARROLLADORES` (`COD_METODO_WEBSERVICE` 1600140, tipo
  `DATASET_SQL`) — agregar `@IN_COD_PROCESO_SISTEMA` al `SSQL` y como parámetro
  (`modificar_webservice`/`agregar_parametro_webservice`), una vez aplicado el script de BD.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna confirmada todavía — el combo
  reutiliza el mismo patrón DATASET inline ya usado en el formulario (sin webservice/browser nuevo);
  si igualmente hiciera falta linkear algo no declarado hoy, se detecta y confirma con el
  desarrollador durante `tasks.md`/`apply`, no de forma automática.
