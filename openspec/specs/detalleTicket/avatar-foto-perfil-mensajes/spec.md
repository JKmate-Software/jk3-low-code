# avatar-foto-perfil-mensajes Specification

## Purpose

Mostrar la foto de perfil real del usuario, en vez de solo color + iniciales, en el chat de
mensajes y el panel de agendas de `abm/detalleTicket` (vista cliente).

## Requirements

### Requirement: Avatar con foto de perfil en el chat de mensajes del ticket
Los eventos `FORM_ONLOAD`/`FORM_SCRIPTS` de `abm/detalleTicket`, al pintar cada mensaje devuelto
por `PROC_GET_HITOS_TICKET_PORTAL` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL
caer a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Autor del mensaje con foto de perfil cargada
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve un mensaje con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese mensaje en el chat de `abm/detalleTicket` muestra la imagen, no el
  círculo de color + iniciales

#### Scenario: Autor del mensaje sin foto de perfil
- **WHEN** `PROC_GET_HITOS_TICKET_PORTAL` devuelve un mensaje con `FOTO_USUARIO` nulo o vacío
- **THEN** el avatar de ese mensaje muestra el círculo de color (`COLOR_PERFIL_JK`) + iniciales,
  igual que antes de este change

### Requirement: Avatar con foto de perfil en el panel de agendas del ticket
El evento `FORM_SCRIPTS` de `abm/detalleTicket`, al pintar cada agenda devuelta por
`PROC_GET_AGENDAS_TICKET_ADMIN` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL
caer a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Desarrollador de la agenda con foto de perfil cargada
- **WHEN** `PROC_GET_AGENDAS_TICKET_ADMIN` devuelve una agenda con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de esa agenda en `abm/detalleTicket` muestra la imagen, no el círculo de color
  + iniciales
