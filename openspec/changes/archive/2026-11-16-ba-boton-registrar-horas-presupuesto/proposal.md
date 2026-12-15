**Tarea JKmate:** #6805 -- Agregar boton "Registrar horas" en presupuesto aprobado - detalleTicketInterno

## Why

Cuando un presupuesto de un ticket interno ya fue aprobado, el desarrollador que debe registrar las
horas trabajadas no tiene un acceso directo desde `abm/detalleTicketInterno` hacia el formulario de
registro de trabajo (`abm/registrotrabajo`) — tiene que salir del ticket y buscarlo aparte, perdiendo
el número de ticket como contexto.

## What Changes

- En el panel "Presupuesto asociado" de `abm/detalleTicketInterno` (`COD_PROCESO_SISTEMA`
  `170421176`), agregar un botón nuevo "Registrar horas" debajo del botón existente "Asociar
  presupuesto" (`#btn-asociar-presupuesto`).
- El botón se muestra únicamente cuando existe al menos un presupuesto con
  `ESTADO_PRESUPUESTO === "Aprobado"` entre los devueltos por `PROC_GET_PRES_TICKET_PORTAL`; en caso
  contrario permanece oculto.
- Al hacer click, abre `registrotrabajo?nroTicket=${codReclamo}` (sin `abm/`, URL relativa) **en una
  pestaña nueva** (`window.open(..., "_blank")`), sin navegar la pestaña actual, usando el mismo
  número de ticket que ya maneja el formulario (`codReclamo`).
- El botón reutiliza las clases visuales de `#btn-cotizacion-interna` ("Enviar Cotización Interna"):
  `btn btn-primary w-100 text-white d-flex justify-content-center align-items-center` (rojo en este
  tema).

## Capabilities

### New Capabilities
- `detalle_ticket_interno/boton-registrar-horas-presupuesto-aprobado`: botón condicional en el panel
  de presupuesto que navega al registro de horas de trabajo cuando hay un presupuesto aprobado.

### Modified Capabilities
(ninguna — no se altera el comportamiento descripto por specs existentes de
`detalle_ticket_interno/aprobar-rechazar-presupuesto` ni `panel-cotizaciones-internas`; solo se agrega
un control y lógica de visibilidad nuevos en el mismo panel)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421176-detalleTicketInterno/form.html` (panel
  "Presupuesto asociado", `.wrapper-boton-columna-derecha`) y
  `JK3-ADA/Forms/170421176-detalleTicketInterno/eventos/170421176-FORM_SCRIPTS.js` (función
  `cargarPresupuesto()` / `actualizarEstadoPanelPresupuesto()`).
- **Tools MCP para el cambio estructural**: `crear_control` (botón nuevo) y `mover_control` (ubicarlo
  debajo de `#btn-asociar-presupuesto` dentro de `.wrapper-boton-columna-derecha`); edición directa del
  `.js` de evento ya existente para la lógica de mostrar/ocultar y navegación.
- **Cambios de BD**: sin cambios de esquema — no se crea ni modifica ningún SP/tabla/vista.
- **Dependencias nuevas**: ninguna — `abm/registrotrabajo` ya existe y no requiere linkearse como
  dependencia de este formulario (solo se navega a su URL vía `window.location`, no se invoca como
  webservice/browser/reporte).
