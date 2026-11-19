**Tarea JKmate:** #6460 -- Ocultar "Actividad reciente" en la pagina de abm/misTicketsInterno

## Why

El panel "Actividad reciente" del formulario `misTicketsInterno` (banner que lista tickets con
movimientos recientes) se pidió ocultar momentáneamente. Mientras esté oculto, tampoco tiene sentido
seguir ejecutando el webservice que lo alimenta en cada carga de la página.

## What Changes

- Ocultar el control HTMLBOX `CP1_CONTROL_FORM_17042207` (banner `#banner-notificacion`, "Actividad
  reciente") del formulario `170421179-misTicketsInterno`, seteando `ACTIVO: 0`. El control y su HTML
  no se borran: queda listo para reactivarse cambiando esa misma propiedad.
- Comentar (no borrar) en `eventos/170421179-FORM_onLoad.js` el bloque que llama a
  `WebserviceJKMT.Ejecutar('PROC_GET_ACTIVIDAD_RECIENTE', ...)` junto con el
  `mostrarSpinnerCarga`/`ocultarSpinnerCarga` asociado, para que el formulario deje de pedir esos
  datos en cada `onLoad` mientras el panel está oculto.

## Capabilities

### New Capabilities
- `mis_tickets_interno/banner-actividad-reciente`: comportamiento (visible/oculto) del panel
  "Actividad reciente" de `misTicketsInterno` y de la carga de datos que lo alimenta.

### Modified Capabilities

(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno/` — control
  `CP1_CONTROL_FORM_17042207` (`form.json`) y evento
  `eventos/170421179-FORM_onLoad.js` (líneas 31-44).
- **Tools MCP**: `modificar_control` (propiedad `ACTIVO`); el evento se edita directo en el `.js`
  existente (no es un evento nuevo).
- **Cambios de BD**: sin cambios de esquema. No se crea, altera ni inserta ningún objeto — el
  procedure `PROC_GET_ACTIVIDAD_RECIENTE` no se toca, solo se deja de invocar desde este formulario.
- **Dependencias**: ninguna nueva. `dependencias/webservices/PROC_GET_ACTIVIDAD_RECIENTE.md` queda
  linkeada igual (el webservice sigue existiendo, solo no se ejecuta desde acá mientras dure el
  cambio).
- **Otros formularios/objetos compartidos**: ninguno — el control y el evento son exclusivos de
  `misTicketsInterno`.
