**Tarea JKmate:** #6687 -- Botón "Abrir nuevo ticket" en abm/misTickets no navega a la misma página que "Nuevo ticket" del sidebar

## Why

En `abm/misTickets` el botón "Abrir nuevo ticket" no lleva al usuario al mismo destino que el link
"Nuevo ticket" del sidebar de la plantilla "Portal de Tickets" (`COD_PLANTILLA_JK3` 170424), lo que
genera una inconsistencia de navegación: dos entradas con el mismo propósito ("cargar un ticket
nuevo") terminan en lugares distintos.

## What Changes

- El botón "Abrir nuevo ticket" de `abm/misTickets` pasa a navegar a
  `/abm/emisionreclamo?codCatMensaje=1003` -- el mismo destino (misma ruta y mismo querystring) al
  que ya apunta el link "Nuevo ticket" del sidebar de la plantilla "Portal de Tickets"
  (verificado en `PLANTILLAS_JK3`, `COD_PLANTILLA_JK3_COD` 1940, versión activa actual).
- No se modifica el link "Nuevo ticket" del sidebar ni ningún otro comportamiento de la plantilla.

## Capabilities

### New Capabilities
- `misTickets/boton-nuevo-ticket-mismo-destino-sidebar`: el botón "Abrir nuevo ticket" del
  formulario navega al mismo destino que el link "Nuevo ticket" del sidebar de la plantilla Portal
  de Tickets.

### Modified Capabilities
(ninguna -- no cambia el comportamiento del sidebar ni de otra capability ya documentada)

## Impact

- **Código/formulario afectado**: `abm/misTickets` (`COD_PROCESO_SISTEMA` 170421172) -- control del
  botón "Abrir nuevo ticket" y su evento de click. El formulario no está tomado/checkout en esta
  instancia (no existe `JK3-ADA/Forms/170421172-misTickets/`); el `apply` de este change necesita
  tomarlo primero.
- **Tools MCP**: no hace falta crear/mover/eliminar controles -- es edición del código JS del evento
  de click ya existente del botón (`modificar_control` solo si hiciera falta ajustar alguna
  propiedad, aunque se espera que no).
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT.
- **Dependencias nuevas**: ninguna -- no se agrega ningún webservice/browser/reporte nuevo.
