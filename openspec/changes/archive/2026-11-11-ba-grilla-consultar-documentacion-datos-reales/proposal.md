**Tarea JKmate:** #6759 -- Reemplazar mock por datos reales en grilla "Consultar documentación" del dashboard + agregar columna Módulos y reordenar

## Why

En `abm/dashboardDocumentacionProcesos`, la grilla `GRID_CONSULTAR_DOC_PROC` de la vista "Consultar
documentación" todavía se llena 100% con un array mock hardcodeado en
`eventos/170771186-FORM_onLoad.js` (`cargarGrillaConsultarDocSiHaceFalta`), a diferencia de su grilla
hermana `GRID_PRIORIDAD_DOC_PROC` (vista "Prioridad por tickets"), que ya muestra datos reales desde
que se activó `PROC_GET_PROCESOS_DASHD`. El propio comentario del evento marca esto como pendiente de
"un procedure real en una tarea futura" — esta es esa tarea.

## What Changes

- Reemplazar el array `mockGridConsultarDocProc` por una llamada real vía `WebserviceJKMT.Ejecutar`
  (mismo patrón que ya usa `GRID_PRIORIDAD_DOC_PROC`), contra un **procedure nuevo**
  `PROC_GET_DOC_PROCESOS_DASHD` (ver Impact/decisión de diseño — no se reutiliza
  `PROC_GET_PROCESOS_DASHD` porque ese filtra a solo procesos con tickets en 30 días, y esta vista
  necesita listar todos los procesos del sistema).
- Agregar la columna "Módulos" a `GRID_CONSULTAR_DOC_PROC` (hoy no existe como columna de grilla,
  aunque el mock ya traía el campo `MODULO`).
- Reordenar las columnas de `GRID_CONSULTAR_DOC_PROC` para que el orden final coincida con el de
  `GRID_PRIORIDAD_DOC_PROC` salvo la última columna: NRO, Proceso, Módulos, Tickets 30 d, Guía
  usuario, Guía técnica, Video, **Última actualización** (en vez de Prioridad, concepto que esta
  vista no tiene).
- La columna "Última actualización" pasa a mostrar una fecha real (`MAX(FECHA_PUBLICACION)` de la
  versión publicada más reciente del artículo del proceso), no el string hardcodeado del mock.

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/grilla-consultar-documentacion-datos-reales`: origen de datos real,
  columnas (incluida la nueva "Módulos") y orden de `GRID_CONSULTAR_DOC_PROC`, paralelo a como
  `grilla-prioridad-tickets` documenta a `GRID_PRIORIDAD_DOC_PROC`.

### Modified Capabilities
- `dashboardDocumentacionProcesos/mock-vista-consultar-documentacion`: el requirement "Grilla mock de
  consulta de documentación" deja de aplicar (la grilla ya no es mock); el resto de la capability
  (stat cards, select de filtro vacío, ausencia de paneles de prioridad) no cambia.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/`
  - `eventos/170771186-FORM_onLoad.js` (función `cargarGrillaConsultarDocSiHaceFalta`): reemplazar el
    array mock por `WebserviceJKMT.Ejecutar('PROC_GET_CONSULTA_DOC_PROC_DASHD', ...)`.
  - `eventos/170771186-170772658-GRID_CONSULTAR_DOC_PROC_ONPINTARCELDA.js`: agregar pintado de la
    nueva columna `MODULO` y actualizar el comentario que dice "grilla 100% mock".
- **Tools MCP para el cambio estructural**:
  - `agregar_columna_grilla` sobre `GRID_CONSULTAR_DOC_PROC` para la columna `MODULO` ("Módulos").
  - `modificar_columna_grilla` sobre las columnas existentes de `GRID_CONSULTAR_DOC_PROC`
    (`CONTROL_GRID_CONSULTAR_1` a `7`) para fijar el `ORDEN`/`POSICION` final.
  - `compilar_y_previsualizar` al terminar la tanda de cambios estructurales.
- **Cambios de BD**: creación del procedure `PROC_GET_DOC_PROCESOS_DASHD` — el script SQL se
  escribe en `db-scripts/dashboardDocumentacionProcesos/pendientes/` y queda pendiente de
  confirmación explícita del desarrollador antes de ejecutarse contra la base real.
- **Dependencias nuevas a declarar**: `PROC_GET_DOC_PROCESOS_DASHD` en
  `dependencias/dependencias.json` del formulario (confirmación explícita antes de linkear, según
  `skills/detectar_dependencias_faltantes.md`).
