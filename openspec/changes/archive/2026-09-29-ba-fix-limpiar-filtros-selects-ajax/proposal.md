**Tarea JKmate:** #6198 -- Bug: "Limpiar filtros" en Mis Tickets Interno no habilita búsqueda en selects AJAX

## Why

En el formulario "Mis Tickets Interno" (`misTicketsInterno`), al presionar "Limpiar filtros" los
selects AJAX (prioridad, responsable, cliente, tipo, agendado a) quedan vacíos pero no editables: el
usuario no puede volver a escribir/buscar hasta que hace click manual en la "x" de cada select. El
evento usa `selectItem("")` para limpiar, que solo fija el valor sin restaurar el modo editable con
foco de escritura, a diferencia de `clean()` (el método que sí usa el click manual en la "x").

## What Changes

- En `BTN_LIMPIAR_CLICK` (`170421179-17042224-BTN_LIMPIAR_CLICK.js`), reemplazar
  `JKSelectInstances['select-X'].selectItem("")` por `JKSelectInstances['select-X'].clean()` para los
  cinco selects AJAX: `select-prioridad`, `select-responsable`, `select-cliente`, `select-tipo`,
  `select_agendado_a`.
- Revisar las variables de supresión de eventos (`suprimirEventoResponsable`, `suprimirEventoCliente`,
  `suprimirEventoPrioridad`, `suprimirEventoTipo`, `suprimirEventoAgendadoA`) usadas para no disparar
  `onSelectItem` durante la limpieza, y ajustarlas si `clean()` dispara un evento distinto al que
  disparaba `selectItem()`.

## Capabilities

### New Capabilities
- `misTicketsInterno/limpiar-filtros-selects-ajax-editables`: comportamiento de "Limpiar filtros"
  dejando los selects AJAX vacíos y de inmediato editables/buscables, equivalente al click manual en
  la "x" de cada select.

### Modified Capabilities
(ninguna — no se modifica el comportamiento ya cubierto por `misTicketsInterno/filtros-panel-flotante`
ni por otra capability existente; esta es una capability nueva sobre el mismo botón `BTN_LIMPIAR`).

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421179-misTicketsInterno/eventos/170421179-17042224-BTN_LIMPIAR_CLICK.js`
  (evento ya existente — se edita el `.js` directamente, sin tools MCP de estructura).
- **Tools MCP**: ninguna — no hay cambio de controles/columnas, solo código de un evento ya existente.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — no se agrega webservice/browser/reporte nuevo a
  `dependencias/dependencias.json`.
