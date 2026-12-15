**Tarea JKmate:** #7093 -- Truncar con ellipsis la columna Ticket en grilla de notificaciones

## Why

En la grilla de `abm/notificaciones`, la columna "Ticket" (título/asunto del ticket) no trunca el
texto cuando es largo, lo que desborda la celda y fuerza scroll horizontal en toda la grilla,
degradando la lectura del resto de columnas.

## What Changes

- La columna "Ticket" (`CONTROL_GRID_170772737_3`, campo `_HTML_TICKET`) corta visualmente su
  contenido con ellipsis (`...`) cuando el texto no entra en el ancho disponible de la celda.
- El texto completo sigue siendo accesible vía `title`/tooltip nativo del navegador sobre la celda.
- Sin cambios de ancho (`RESPONSIVE`) ni de layout general de la grilla.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `notificaciones/grilla-notificaciones-agrupadas`: el requirement "Columna 'Ticket' muestra el
  título del ticket" pasa a exigir también que ese título se trunque visualmente con ellipsis
  cuando no entra en el ancho de la celda, con el texto completo disponible vía tooltip.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771189-notificaciones/` -- evento de pintado de
  la columna de grilla `CONTROL_GRID_170772737_3` (campo `_HTML_TICKET`), formulario `notificaciones`.
- **Tools MCP**: no se crean/eliminan columnas ni controles -- el cambio es puramente de
  presentación dentro del HTML/CSS que ya arma `_HTML_TICKET`, así que no requiere
  `agregar_columna_grilla`/`modificar_columna_grilla` de estructura, solo edición del JS del evento
  existente que arma ese HTML (sujeto al protocolo de compilación de `CLAUDE.md`/`AGENTS.md` del
  formulario).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- no se introduce un webservice/browser/reporte nuevo a declarar
  en `dependencias/dependencias.json`.
