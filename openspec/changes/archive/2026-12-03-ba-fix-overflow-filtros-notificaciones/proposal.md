**Tarea JKmate:** #7092 -- Calendario de filtros de notificaciones hace overflow dentro del panel

## Why

En `abm/notificaciones`, al abrir el panel flotante de filtros y hacer click en `FECHA_DESDE_FILTRO_NOTIF`
o `FECHA_HASTA_FILTRO_NOTIF`, el date picker hereda el `overflow` acotado del panel y se muestra
recortado en vez de superponerse por completo sobre el layout, lo que impide seleccionar días fuera
del área visible del panel.

## What Changes

- El calendario (date picker) de `FECHA_DESDE_FILTRO_NOTIF` y `FECHA_HASTA_FILTRO_NOTIF` debe
  desbordar visualmente por fuera del panel de filtros flotante, mostrándose completo y sin recortes.
- Sin cambios en el resto de la interacción del panel (checks de tipo, `COD_RECLAMO`, botones
  Aplicar/Limpiar) ni en la lógica de filtrado server-side.

## Capabilities

### New Capabilities
- `notificaciones/filtros-panel-flotante`: comportamiento visual del panel flotante de filtros de
  `abm/notificaciones`, en particular que los calendarios de fecha se muestren completos por fuera
  del contenedor del panel.

### Modified Capabilities
(ninguna — no hay specs existentes de `notificaciones` sobre el panel de filtros)

## Impact

- Código/formulario afectado: `abm/notificaciones` (código 170771189-notificaciones), controles
  `FECHA_DESDE_FILTRO_NOTIF` y `FECHA_HASTA_FILTRO_NOTIF` dentro del panel flotante
  (`togglePopoverFiltrosNotif`).
- Tools MCP: `modificar_control` (y/o el control contenedor del panel) para ajustar el
  `overflow`/posicionamiento del date picker; posiblemente edición directa de CSS/JS ya existente del
  panel si el popup es manejado por un plugin de JS de evento ya creado (sin crear evento nuevo, salvo
  que no exista uno).
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna a declarar en `dependencias/dependencias.json`.
