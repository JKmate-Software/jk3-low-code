**Tarea JKmate:** #7101 — Agregar fila "Ticket" clickeable en modal Datos de la tarea (misTareas)

## Why

En el formulario `abm/misTareas`, la modal "Datos de la tarea" no ofrece ninguna forma de navegar
al ticket de soporte asociado a una tarea (`NRO_TICKET`). El desarrollador/responsable que está
revisando la tarea tiene que salir del formulario y buscar el ticket manualmente en otro lado,
cuando ya tiene el número a mano en el mismo registro que está mirando.

## What Changes

- Agregar, en el panel "Datos de la tarea" de la modal de detalle (HTMLBOX `CONTROL_FORM_17042391`,
  junto al resto de las filas tipo `estado-ticket`/`prioridad-ticket`), una fila con etiqueta
  "Ticket" y el número de ticket asociado como botón/link clickeable.
- Al hacer click en ese botón, redirigir al formulario `detalleTicketInterno` pasando el número de
  ticket como parámetro de apertura.
- Si la tarea no tiene `NRO_TICKET` cargado, la fila permanece oculta (mismo patrón ya usado por la
  fila condicional `fila-etiqueta-ticket` del mismo panel).

## Capabilities

### New Capabilities
- `misTareas/fila-ticket-clickeable-detalle`: fila "Ticket" en el panel "Datos de la tarea" de la
  modal de detalle de `abm/misTareas`, visible solo cuando la tarea tiene ticket asociado, que
  navega a `detalleTicketInterno` con ese número al hacer click.

### Modified Capabilities
_(ninguna — no se modifica el comportamiento de ningún requirement ya documentado; las filas
existentes del panel, como `fila-etiqueta-ticket`, quedan igual.)_

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas` (`abm/misTareas`).
  - Control HTMLBOX `CONTROL_FORM_17042391` (panel "Datos de la tarea" dentro de la modal de
    detalle, `COD_PROCESO_SISTEMA_CONTROL` 17042391) — se modifica su `TEXTO` para agregar la nueva
    fila (patrón `fila-etiqueta-ticket`: `d-none` por defecto, se muestra condicionalmente).
  - Evento que puebla este panel al abrir el detalle (`verDetalleTarea` / lógica asociada en
    `eventos/170421183-FORM_SCRIPTS.js`, a confirmar el nombre exacto de la función al implementar)
    — se agrega la lógica de completar/ocultar la fila según `NRO_TICKET` y el handler de click que
    arma la URL de `detalleTicketInterno`.
- **Tools MCP para el cambio estructural**: `modificar_control` (sobre `CONTROL_FORM_17042391`),
  edición directa del `.js` existente en `eventos/` para la lógica del evento (es código de un
  evento ya existente, no uno nuevo), y `compilar_y_previsualizar` al final.
- **Cambios de BD**: sin cambios de esquema — `NRO_TICKET` ya existe en la tarea (se ve en la
  respuesta de `listar_tareas_desarrollador`), no requiere ningún webservice/SP nuevo.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna — la navegación es un redirect
  de cliente (armar la URL de `detalleTicketInterno` con el número de ticket), no una llamada a
  webservice/browser/reporte.
