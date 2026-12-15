# filtros-panel-flotante Specification

## Purpose

Define el comportamiento visual del panel flotante de filtros de `abm/notificaciones`, en particular
cómo deben mostrarse los calendarios de los filtros de fecha para que no queden recortados por el
contenedor del panel.

## Requirements

### Requirement: Calendario de filtro de fecha sin recorte

Al hacer click en `FECHA_DESDE_FILTRO_NOTIF` o `FECHA_HASTA_FILTRO_NOTIF` dentro del panel flotante de
filtros (abierto vía `togglePopoverFiltrosNotif`), el sistema SHALL mostrar el calendario (date picker)
completo, sin que su contenido sea recortado por el `overflow` del contenedor del panel, y
superpuesto por encima del resto del layout del formulario.

#### Scenario: Selección de fecha desde en el panel de filtros
- **WHEN** el usuario abre el panel de filtros de `abm/notificaciones` y hace click en
  `FECHA_DESDE_FILTRO_NOTIF`
- **THEN** el calendario se muestra completo, sin recortes por el overflow del panel, permitiendo
  seleccionar cualquier día visible

#### Scenario: Selección de fecha hasta en el panel de filtros
- **WHEN** el usuario abre el panel de filtros de `abm/notificaciones` y hace click en
  `FECHA_HASTA_FILTRO_NOTIF`
- **THEN** el calendario se muestra completo, sin recortes por el overflow del panel, permitiendo
  seleccionar cualquier día visible

### Requirement: Resto del panel de filtros sin regresión

El cambio en el comportamiento del calendario SHALL preservar sin modificaciones el resto de la
interacción del panel de filtros: los checks de tipo, el filtro por `COD_RECLAMO`, y los botones de
Aplicar/Limpiar.

#### Scenario: Interacción con otros filtros del panel no se ve afectada
- **WHEN** el usuario interactúa con los checks de tipo, el campo `COD_RECLAMO`, o los botones
  Aplicar/Limpiar del panel de filtros de `abm/notificaciones`
- **THEN** el comportamiento de esos controles permanece igual al existente antes de este cambio
