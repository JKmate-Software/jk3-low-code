**Tarea JKmate:** #5971 -- Agregar botón de refrescar y auto-refresco cada 5 min en vista Mis Tareas

## Why

La vista de tareas (`170421183-misTareas`) no tiene forma de actualizar el listado sin recargar la
página completa (F5), ni ningún mecanismo automático de actualización. Esto hace que el usuario vea
datos desactualizados cuando otra persona modifica o crea tareas mientras la pantalla sigue abierta.

## What Changes

- Se agrega un control de tipo botón "Refrescar" en la vista de tareas que, al hacer click, vuelve a
  ejecutar el webservice que carga el listado y repinta la grilla.
- Se agrega un timer del lado cliente que dispara automáticamente, cada 5 minutos (300000 ms), el
  mismo webservice de carga de tareas, sin intervención del usuario.
- El timer se detiene al salir de la vista (no debe seguir corriendo en segundo plano).
- Se define el comportamiento del refresco automático cuando el usuario está editando una fila en ese
  momento (pausar el refresco mientras haya una fila en edición, para no perder datos no guardados).

## Capabilities

### New Capabilities
- `misTareas/actualizacion-automatica-listado`: botón de refresco manual + polling automático cada 5
  minutos del listado de tareas, reutilizando el webservice existente de carga.

### Modified Capabilities
(ninguna -- no se modifica el contrato de ningún webservice/SP existente, solo se lo vuelve a invocar
desde dos disparadores nuevos del lado cliente)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` (control de botón nuevo +
  evento de click; evento de formulario para inicializar/limpiar el timer de polling).
- **Tools MCP para el cambio estructural**: `crear_control` (botón "Refrescar"),
  `crear_evento_control` (click del botón), `crear_evento_formulario` (alta del timer al cargar la
  vista y baja al descargarla), `compilar_y_previsualizar` al cierre de la tanda de cambios.
- **Cambios de BD**: sin cambios de esquema -- se reutiliza el webservice/SP existente que ya carga
  el listado de tareas, sin modificar su firma ni su lógica.
- **Dependencias nuevas**: ninguna -- se reutiliza el webservice ya declarado en
  `dependencias/dependencias.json` de este formulario (a confirmar su nombre exacto en el diseño,
  ver design.md).
