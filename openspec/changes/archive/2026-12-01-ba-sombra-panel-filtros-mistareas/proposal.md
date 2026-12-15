**Tarea JKmate:** #7041 -- Agregar sombra al panel flotante de filtros en abm/misTareas

## Why

El panel flotante de filtros (`COLLAPSE_FILTROS`) de misTareas se superpone sobre el tablero kanban
sin ninguna elevación visual, por lo que no queda claro para el usuario que está "flotando" sobre el
resto del contenido y se mezcla visualmente con el fondo.

## What Changes

- Agregar un `box-shadow` de elevación (`0 .5rem 1.5rem rgba(0, 0, 0, .25)` o equivalente visual) a
  `COLLAPSE_FILTROS` cuando se muestra como panel flotante.
- Si el panel no tiene margen/padding externo hoy y eso recorta la sombra (por `overflow: hidden` en
  el contenedor padre o falta de espacio), ajustar lo mínimo necesario (margen del panel y/o
  `overflow` del contenedor) para que la sombra se dibuje completa, sin alterar el posicionamiento
  anclado a `BTN_FILTROS` ni el ancho fijo (350-450px) ya definido.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/filtros-panel-flotante`: nuevo requirement de elevación visual (sombra) del panel
  flotante, sin cambiar su posicionamiento, ancho ni comportamiento de apertura/cierre existentes.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/` -- control `COLLAPSE_FILTROS`
  (panel flotante de filtros) y su contenedor padre inmediato.
- **Tools MCP**: `modificar_control` para aplicar el estilo (`box-shadow`) y, si hace falta, ajustar
  margen/overflow del contenedor padre; `compilar_y_previsualizar` después de cualquier cambio de
  estructura, según el protocolo obligatorio del repo.
- **Cambios de BD**: sin cambios de esquema -- cambio puramente visual (CSS/estilo de control), no
  requiere DDL, procedures ni INSERTs.
- **Dependencias nuevas**: ninguna -- no se agrega ni cambia ningún webservice/browser/reporte.
