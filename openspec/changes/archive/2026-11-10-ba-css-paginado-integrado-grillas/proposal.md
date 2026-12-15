**Tarea JKmate:** #6722 -- Clase CSS reutilizable para paginado integrado en grillas (Portal de Tickets)

## Why

El paginado de DataTables se ve hoy integrado al contenedor de la grilla solo de forma incidental
(depende del maquetado puntual de cada grilla), y la fila de datos redondeada actual
(`.tabla-sin-bordes .dataTables_scrollBody`) puede quedar duplicada visualmente si se agrega borde al
paginado. Se necesita una clase CSS explícita y reutilizable, en la línea de `.tabla-sin-bordes`, que
garantice ese look integrado de forma consistente en cualquier grilla que la use, empezando por las dos
grillas del dashboard de documentación de procesos.

## What Changes

- Nueva clase CSS reutilizable en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css`, que aplica
  borde (sin borde superior) y esquinas inferiores redondeadas al row de paginado de DataTables
  (`.dataTables_wrapper.dt-bootstrap4 > .row:nth-child(3)`), y fondo blanco + redondeo de esquina
  puntual a cada uno de los dos divs internos de ese row (info de registros / controles de paginado).
- Corrección del `border-radius` existente de `.tabla-sin-bordes .dataTables_scrollBody` (~línea 2590
  de `plantilla.css`) mediante un selector combinado, para que no quede duplicado con el nuevo
  redondeo cuando una grilla usa ambas clases juntas. Las grillas que solo usan `tabla-sin-bordes`
  (sin la clase nueva) no cambian su comportamiento.
- Aplicación de la nueva clase (sumada a `tabla-sin-bordes`, sin reemplazarla) en los controles
  `GRID_PRIORIDAD_DOC_PROC` y `GRID_CONSULTAR_DOC_PROC` del formulario
  `abm/dashboardDocumentacionProcesos`, vía `modificar_control`.

## Capabilities

### New Capabilities
- `dashboardDocumentacionProcesos/paginado-integrado-grillas`: comportamiento visual del paginado de
  DataTables integrado al contenedor de grilla en `GRID_PRIORIDAD_DOC_PROC` y
  `GRID_CONSULTAR_DOC_PROC`.

### Modified Capabilities
(ninguna -- las specs existentes de `dashboardDocumentacionProcesos` no describen el estilo del
paginado, solo columnas/datos de las grillas; no cambian sus requirements.)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (~línea 2590, bloque "Cuerpo global para
    todas las grillas") -- agregar nueva clase reutilizable y corregir el selector de
    `.tabla-sin-bordes .dataTables_scrollBody`.
  - `JK3-ADA/Forms/170771186-dashboardDocumentacionProcesos/` -- controles `GRID_PRIORIDAD_DOC_PROC`
    y `GRID_CONSULTAR_DOC_PROC` (propiedad `CLASE`).
- **Tools MCP para el cambio estructural**: `modificar_control` (agregar clase al campo `CLASE` de
  ambos controles de grilla), seguido de `compilar_y_previsualizar`. El archivo `plantilla.css` de una
  plantilla se edita directamente (no es un control de formulario regenerado por compilación).
- **Cambios de BD**: sin cambios de esquema -- este change no toca tablas, procedures, vistas,
  triggers ni índices.
- **Dependencias nuevas**: ninguna -- no se agrega ni modifica ningún webservice/browser/reporte en
  `dependencias/dependencias.json`.
