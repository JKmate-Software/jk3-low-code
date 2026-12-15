**Tarea JKmate:** #6595 -- Mostrar primer adjunto imagen en kanban-card de abm/misTareas

## Why

En el tablero kanban de `abm/misTareas` el usuario no tiene forma de identificar de un vistazo si
una tarea tiene una imagen adjunta (captura, mockup, evidencia de bug) sin abrir el detalle. Los
webservices que alimentan las cards (`GET_ACTUAL_HORARIOS_DES`, `GET_ASIGNACION_DESARROLLADORES`) no
traen ese dato hoy.

## What Changes

- `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` agregan a su `RETURNS` el primer
  adjunto de la tarea (mismo criterio de "primero" que usa `GET_ARCHIVO_ASIGNACION`: el adjunto con
  menor `COD_ARCHIVO_ASIGNACION_JK3`), incluyendo nombre/ruta/extensión necesarios para que el
  front-end decida si es imagen y arme la URL.
- `construirTarea(tarea)` (kanban-card, `170421183-FORM_SCRIPTS.js`) renderiza esa imagen entre el
  ID y el título cuando el primer adjunto es de tipo imagen.
- El `card-body` de la kanban-card cambia su clase de `p-2` a `p-0` para que la imagen pueda tocar
  los bordes de la card; el resto de los elementos internos reciben el padding equivalente por su
  cuenta para no quedar pegados a los bordes.

## Capabilities

### New Capabilities
- `misTareas/imagen-adjunta-kanban-card`: primer adjunto de la tarea devuelto por los webservices del
  tablero y, si es imagen, mostrado en la kanban-card entre el ID y el título.

### Modified Capabilities
(ninguna -- no se modifica el comportamiento de ningún requirement ya documentado; `GET_ARCHIVO_ASIGNACION`
no cambia, y el resto del layout/comportamiento de la kanban-card sigue igual).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
  (función `construirTarea`, kanban-card).
- **Tools MCP para el cambio estructural**: ninguna -- el cambio de JS es sobre un evento ya
  existente (`FORM_SCRIPTS`), se edita el `.js` directo en `eventos/` según `AGENTS.md` del
  formulario.
- **Cambios de BD**: sí -- `GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` agregan
  columnas de salida (adjunto). Ambos son `CREATE OR ALTER PROCEDURE` ya existentes, el script va a
  `db-scripts/misTareas/pendientes/` (ver tasks.md).
- **Dependencias nuevas a declarar en dependencias.json**: ninguna -- `GET_ACTUAL_HORARIOS_DES`,
  `GET_ASIGNACION_DESARROLLADORES` y `GET_ARCHIVO_ASIGNACION` ya están linkeados en
  `dependencias/dependencias.json` del formulario.
- **Otros consumidores de los SPs modificados** (vía `JKMT_DONDE_SE_USA`, todos riesgo BAJO: el
  cambio solo agrega columnas de salida nuevas, sin tocar parámetros ni columnas existentes):
  - `GET_ACTUAL_HORARIOS_DES`: además de `abm/misTareas`, lo usa `abm/control_horarios_desarrolladores`
    (`FORM_SCRIPTS`).
  - `GET_ASIGNACION_DESARROLLADORES`: además de `abm/misTareas`, lo usan
    `abm/agendaEventoTickets` (`FORM_SCRIPTS`), `abm/control_horarios_desarrolladores`
    (`FORM_SCRIPTS`) y `abm/detalleTicketInterno` (`FORM_ONLOAD`).
