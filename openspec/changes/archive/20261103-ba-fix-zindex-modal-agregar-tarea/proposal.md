**Tarea JKmate:** #6587 -- Corregir z-index: #modal-agregar-tarea queda detrás de #modal-detalle-tarea en abm/misTareas

## Why

En `abm/misTareas`, cuando `#modal-agregar-tarea` se abre estando `#modal-detalle-tarea` también
presente/activo en el DOM, el primero queda tapado visualmente por el segundo (aunque siga
funcionalmente operativo). Esto impide ver y usar el modal de alta de tarea en ese escenario.

## What Changes

- Ajustar el z-index (y/o el backdrop) de `#modal-agregar-tarea` en `abm/misTareas` para que se
  muestre siempre por encima de `#modal-detalle-tarea` cuando ambos están presentes en el DOM.
- No se modifica el layout ni el contenido interno de ninguno de los dos modales, ni la lógica de
  alta/edición de tareas.

## Capabilities

### New Capabilities
- `misTareas/zindex-modal-agregar-sobre-detalle`: orden de apilado visual entre
  `#modal-agregar-tarea` y `#modal-detalle-tarea` cuando ambos están presentes en el DOM.

### Modified Capabilities
(ninguna — no hay spec existente que cubra el orden de apilado entre estos dos modales)

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/abm-misTareas/` (formulario `abm/misTareas`),
  estilos/markup de `#modal-agregar-tarea` y `#modal-detalle-tarea`.
- **Tools MCP:** el ajuste es de layout/estilo (z-index), no de estructura de controles — se evalúa
  en `design.md` si alcanza con editar el CSS/propiedad `RESPONSIVE`/estilo del control vía
  `modificar_control`, o si requiere tocar JS de un evento ya existente (editable directo en
  `eventos/`).
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna — no se agrega webservice/browser/reporte nuevo.
