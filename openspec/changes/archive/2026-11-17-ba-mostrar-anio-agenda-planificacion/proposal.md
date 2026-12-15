**Tarea JKmate:** #6825 -- Mostrar año en fecha de agenda cuando no es el año actual (panel Agenda/planificación)

## Why

En el panel "Agenda / planificación" (`card-agenda`), cada item muestra la fecha sin el año
(ej: "mié 18 nov"). Cuando la agenda corresponde a un año distinto al actual (agendas antiguas o
programadas para el año siguiente), el dato es ambiguo para quien lo lee.

## What Changes

- En `detalleTicket`, `detalleTicketInterno` y `misTareas`, el panel "Agenda / planificación"
  incluye el año en la fecha mostrada (`FECHA_EVENTO`/`FECHA_HASTA`) únicamente cuando ese año es
  distinto al año actual. Cuando el año coincide con el actual, el formato no cambia.
- Se agrega, en el `FORM_SCRIPTS.js` de cada uno de los tres formularios, una función propia que
  envuelve la llamada existente a `formatearFechaCompleta(fecha)` dentro de
  `cargarInformacionAgenda(datos)`, agregando el año condicionalmente al string resultante.

## Capabilities

### New Capabilities
- `detalle_ticket/mostrar-anio-fecha-agenda-no-actual`: en el panel de agenda de `detalleTicket`,
  incluir el año en la fecha mostrada cuando no corresponde al año actual.
- `detalle_ticket_interno/mostrar-anio-fecha-agenda-no-actual`: mismo comportamiento en el panel
  de agenda de `detalleTicketInterno`.
- `misTareas/mostrar-anio-fecha-agenda-no-actual`: mismo comportamiento en el panel de agenda de
  `misTareas`.

### Modified Capabilities
(ninguna — las specs existentes de estos paneles, `panel-agenda-planificacion-ticket`,
`panel-agenda-planificacion-tarea` y `avatar-iniciales-panel-agenda`, no especifican el formato de
fecha; este cambio agrega un requisito nuevo sobre ese formato, no modifica los ya existentes).

## Impact

- Código/formulario afectado:
  - `JK3-ADA/Forms/170421168-detalleTicket/eventos/170421168-FORM_SCRIPTS.js`
    (función `cargarInformacionAgenda`, línea ~341)
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js`
    (función `cargarInformacionAgenda`, línea ~228)
  - `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`
    (función `cargarInformacionAgenda`, línea ~648)
- Tools MCP: ninguna — el código a modificar está en eventos ya existentes (`FORM_SCRIPTS.js`), se
  edita directamente el `.js` en `eventos/` (no requiere `crear_evento_*`/`modificar_control`).
  Igual se requiere `compilar_y_previsualizar` después de editar, por protocolo del repo.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna.
