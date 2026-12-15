# quitar-foto-perfil Specification

## Purpose

Permitir que el usuario actual elimine la foto de perfil ya cargada, volviendo el avatar al
placeholder de color + iniciales.

## Requirements

### Requirement: Quitar la foto de perfil persistida
Al accionar `PERFIL_FOTO_SIN_FOTO_CLICK`, el sistema SHALL invocar `PROC_DEL_FOTO_PERFIL_USUARIO`
(vía `WebserviceJKMT.Ejecutar`) con el `COD_USUARIO` del usuario actual, que limpia
`USUARIOS.FOTO_USUARIO` para ese usuario. Recién al confirmarse la persistencia, el sistema SHALL
re-renderizar el avatar invocando `construirAvatarUsuario(3, colorPerfilJk, nombreMostrar)` sobre
`PERFIL_FOTO_AVATAR_WRAP` (círculo de color + iniciales, sin foto), y cerrar la modal.

#### Scenario: Quitar una foto ya cargada
- **WHEN** el usuario actual tiene una foto de perfil cargada y acciona "Sacar foto"
- **THEN** `USUARIOS.FOTO_USUARIO` queda en `NULL` para ese usuario, el contenido de
  `PERFIL_FOTO_AVATAR_WRAP` se reemplaza por el HTML que devuelve `construirAvatarUsuario` sin
  foto (color + iniciales), y la modal se cierra

#### Scenario: Falla la persistencia al quitar la foto
- **WHEN** `PROC_DEL_FOTO_PERFIL_USUARIO` devuelve `RESULTADO = 0`
- **THEN** el sistema muestra el error (`MENSAJE_ERROR`) con `BSAlert` y el avatar en pantalla no
  cambia (sigue mostrando la foto previa)
