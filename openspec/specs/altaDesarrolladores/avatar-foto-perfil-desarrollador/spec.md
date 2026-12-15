# avatar-foto-perfil-desarrollador Specification

## Purpose

Mostrar la foto de perfil real del desarrollador, en vez de solo color + iniciales, en el listado
de `abm/altaDesarrolladores`.

## Requirements

### Requirement: Avatar con foto de perfil en el listado de desarrolladores
El evento `FORM_SCRIPTS` de `abm/altaDesarrolladores`, al pintar cada desarrollador devuelto por
`PROC_GET_DESARROLLADORES` (nuevo campo de salida `FOTO_USUARIO`), SHALL invocar
`construirAvatarUsuario` pasando `FOTO_USUARIO` como `fondo` cuando no sea nulo/vacío, y SHALL caer
a `COLOR_PERFIL_JK` + iniciales cuando `FOTO_USUARIO` sea nulo o vacío.

#### Scenario: Desarrollador del listado con foto de perfil cargada
- **WHEN** `PROC_GET_DESARROLLADORES` devuelve un desarrollador con `FOTO_USUARIO` no nulo/no vacío
- **THEN** el avatar de ese desarrollador en `abm/altaDesarrolladores` muestra la imagen, no el
  círculo de color + iniciales

#### Scenario: Desarrollador del listado sin foto de perfil
- **WHEN** `PROC_GET_DESARROLLADORES` devuelve un desarrollador con `FOTO_USUARIO` nulo o vacío
- **THEN** el avatar de ese desarrollador muestra el círculo de color (`COLOR_PERFIL_JK`) +
  iniciales, igual que antes de este change
