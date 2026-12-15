**Tarea JKmate:** #6772 -- Reordenar y ajustar botones superiores en abm/misTareas

## Why

En el formulario `abm/misTareas` el orden actual de los botones de la barra superior no sigue la
jerarquía de uso esperada, el botón de refrescar muestra texto innecesario, el botón de alta de
tarea no comunica claramente su acción, y faltan estilos (gap/clase) que distingan visualmente
las acciones primarias de las secundarias.

## What Changes

- Reordenar los botones de la barra superior de `abm/misTareas` en el orden: Filtros, Etiquetas,
  Archivados, Refrescar, Nueva Tarea.
- Agregar espacio (`ms-5`) entre los botones Archivados y Refrescar (Filtros, Etiquetas y
  Archivados mantienen solo el espaciado por defecto entre sí).
- Agregar padding horizontal (`px-1`) a los 5 botones de la barra superior.
- Quitar el texto del botón de refrescar, dejando solo el icono (sin cambiar su funcionalidad).
- Cambiar el texto del botón de alta de tarea a "Nueva Tarea".
- Agregar la clase `btn-secondary` al botón de Filtros.
- Quitar la clase `btn-secondary` del botón de Nueva Tarea (si la tuviera).

## Capabilities

### New Capabilities
- `misTareas/barra-botones-superior`: orden visual, espaciado y estilos (clases/texto) de los
  botones de la barra superior del formulario (Filtros, Etiquetas, Archivados, Refrescar, Nueva
  Tarea).

### Modified Capabilities
(ninguna — no se encontró spec existente que cubra el orden/estilo de la barra superior;
`misTareas/filtros-panel-flotante` cubre el comportamiento del popover de filtros, no el orden ni
estilo de los botones, y no se modifica)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/abm-misTareas/` (control(es) correspondientes a la
  barra superior: botones de Filtros, Etiquetas, Archivados, Refrescar y Nueva Tarea; markup/
  propiedades vía `obtener_estado_formulario`).
- **Tools MCP**: `modificar_control` (orden/posición, texto, clases CSS) y `mover_control`
  (reordenamiento) sobre los controles de la barra superior; `compilar_y_previsualizar` tras los
  cambios.
- **Cambios de BD**: sin cambios de esquema (cambio puramente visual/estructural de controles, sin
  tocar stored procedures, tablas ni datos).
- **Dependencias nuevas**: ninguna (no se usa ningún webservice/browser/reporte nuevo).
