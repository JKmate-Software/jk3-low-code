**Tarea JKmate:** #7121 -- Corregir borde superior no redondeado en estado vacío de Notificaciones

## Why

En el formulario `notificaciones`, cuando `GRID_NOTIFICACIONES` no trae registros, el bloque
`.mensaje-sin-resultados` que se inserta (ver `notifMostrarMensajeVacio()` en
`eventos/170771189-FORM_SCRIPTS.js`) queda con el borde superior recto mientras el resto del panel
tiene las 4 esquinas redondeadas, generando una inconsistencia visual reportada por el cliente.

## What Changes

- Ajustar el estilo del contenedor del estado vacío de `GRID_NOTIFICACIONES` para que sus 4 esquinas
  queden redondeadas igual que el resto del panel, tanto al filtrar "No leídas" como "Todas" sin
  resultados.
- No se modifica el texto, ícono, timing (`draw.dt`/pintado directo) ni el acotamiento de selectores
  que ya define la capability existente -- solo el aspecto visual del borde.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `notificaciones/estado-vacio-grilla-notificaciones`: se agrega el requisito de que el bloque
  `.mensaje-sin-resultados` muestre sus 4 esquinas redondeadas, consistentes con el resto del panel
  de `GRID_NOTIFICACIONES`, en vez de dejar el borde superior recto.

## Impact

- **Código afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (bloque de estilos de
  `.tabla-notificaciones` ya existente) -- a pedido explícito del desarrollador, el fix final NO
  toca `JK3-ADA/Forms/170771189-notificaciones/eventos/170771189-FORM_SCRIPTS.js` (se descartó la
  idea original de aplicar el radio sobre `.mensaje-sin-resultados` ahí mismo, ver design.md).
- **Tools MCP para el cambio**: ninguna -- es CSS de plantilla, archivo estático editado directo
  (no pasa por `form.json`/`form.html` ni requiere `compilar_y_previsualizar`, a diferencia de un
  cambio dentro del formulario).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se linkea ningún webservice/browser/reporte nuevo.
