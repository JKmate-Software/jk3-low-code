# avatar-foto-perfil-hitos-ticket Specification

> **NO APLICA (auditado al implementar el change).** `abm/agendaEventoTickets` no pinta ningún
> avatar/color/iniciales de hitos/mensajes: el único uso de `PROC_GET_HITOS_TICKET_PORTAL` en
> `eventos/170421186-FORM_SCRIPTS.js` es extraer `TEXTO_HITO` del primer mensaje de cliente para
> `descripcionTicket`. Confirmado con el desarrollador, esta capability se descarta sin cambio de
> código asociado -- queda documentada acá solo como registro de la auditoría.

## Purpose

Mostrar la foto de perfil real del usuario, en vez de solo color + iniciales, en el detalle de
hitos/mensajes del ticket que se embebe dentro de `abm/agendaEventoTickets`.

## Requirements

### Requirement: Avatar con foto de perfil en hitos del ticket embebido

El evento `FORM_SCRIPTS` de `abm/agendaEventoTickets`, al pintar cada hito/mensaje devuelto por
`PROC_GET_HITOS_TICKET_PORTAL` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL
caer a `COLOR_PERFIL_JK` + iniciales (comportamiento actual) cuando `FOTO_USUARIO` sea nulo o
vacío.

#### Scenario: Usuario del hito con foto de perfil cargada
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve un hito con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese hito en `abm/agendaEventoTickets` muestra la imagen (`construirAvatarUsuario`
  renderiza `<img>`), no el círculo de color + iniciales

#### Scenario: Usuario del hito sin foto de perfil
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve un hito con `FOTO_USUARIO` nulo o vacío
- **THEN** el avatar de ese hito muestra el círculo de color (`COLOR_PERFIL_JK`) + iniciales, igual
  que antes de este change
