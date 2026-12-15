# avatar-foto-perfil-mensaje Specification

## Purpose

Mostrar la foto de perfil real del autor, en vez de solo color + iniciales, en el listado de
`abm/Mensajes_Asignacion`.

## Requirements

### Requirement: Avatar con foto de perfil en el listado de mensajes de asignación
El evento `FORM_SCRIPTS` de `abm/Mensajes_Asignacion`, al pintar cada mensaje devuelto por
`PROC_GET_MENSAJES_ASIGNACION` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Autor del mensaje con foto de perfil cargada
- **WHEN** `PROC_GET_MENSAJES_ASIGNACION` devuelve un mensaje con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese mensaje en `abm/Mensajes_Asignacion` muestra la imagen, no el círculo
  de color + iniciales

#### Scenario: Autor del mensaje sin foto de perfil
- **WHEN** `PROC_GET_MENSAJES_ASIGNACION` devuelve un mensaje con `FOTO_USUARIO` nulo o vacío
- **THEN** el avatar de ese mensaje muestra el círculo de color (`COLOR_PERFIL_JK`) + iniciales,
  igual que antes de este change
