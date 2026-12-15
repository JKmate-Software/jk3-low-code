**Tarea JKmate:** #6189 -- Agrandar textarea de Descripcion en modal de evento - agendaEventoTickets

## Why

En `abm/agendaEventoTickets`, el textarea de Descripción (`#txtDescripcion`) de la modal de
alta/vista de evento (`#modalNuevoEvento`) se muestra con solo 3 filas de alto por defecto. El campo
admite hasta 3000 caracteres, por lo que con ese alto el usuario ve apenas una fracción del texto y
necesita agrandar el control manualmente para leer o redactar una descripción larga.

## What Changes

- Aumentar el atributo `rows` del `<textarea id="txtDescripcion">` (dentro del control HTMLBOX
  `CONTROL_CALENDARIO_MODAL`) de 3 a 6.
- Agregar una regla CSS explícita `#modalNuevoEvento textarea.form-control { height: 150px; }` en el
  mismo `<style>` embebido del control. **Necesaria además del `rows`**: la clase `.form-control`
  (Bootstrap 4) fija `height: calc(1.5em + .75rem + 2px)` a cualquier elemento que la use, incluido
  un `<textarea>` — eso anula el alto natural que el navegador le daría por el atributo `rows`. El
  mismo control ya resuelve este mismo problema para `select`/`input[type=date|time]` con reglas
  `height: 42px` explícitas; el `textarea` no tenía la suya.
- El ancho no requiere cambios: el campo ya está en un `form-group` de ancho completo (no dentro de
  un `.row > .col-md-X`), así que ya ocupa todo el ancho disponible de la modal `modal-lg`.

## Capabilities

### New Capabilities
- `agenda_evento_tickets/descripcion-modal-evento`: tamaño por defecto (alto/ancho) del campo
  Descripción en la modal de alta/vista de evento.

### Modified Capabilities
(ninguna -- no cambia el comportamiento de ninguna capability existente, solo el layout del campo
Descripción)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421186-agendaEventoTickets`, control HTMLBOX
  `CONTROL_CALENDARIO_MODAL` (HTML de la modal `#modalNuevoEvento`, campo `textarea#txtDescripcion`).
- **Tools MCP**: `modificar_control` sobre `CONTROL_CALENDARIO_MODAL` para editar el HTML embebido
  del control (el HTML de un HTMLBOX no es un archivo `.js` de evento ya existente, así que no se edita
  a mano).
- **Cambios de BD**: sin cambios de esquema -- es un cambio puramente de layout/HTML, no toca
  procedures, tablas ni webservices.
- **Dependencias nuevas**: ninguna -- no se agrega ni modifica ningún webservice/browser/reporte en
  `dependencias/dependencias.json`.
