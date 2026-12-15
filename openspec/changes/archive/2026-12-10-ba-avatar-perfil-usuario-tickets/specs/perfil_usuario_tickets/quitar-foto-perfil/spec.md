## Purpose

Permitir que el usuario actual elimine la foto de perfil ya cargada, volviendo el avatar al
placeholder de color + iniciales.

## ADDED Requirements

### Requirement: Quitar la foto de perfil persistida
Al accionar `PERFIL_FOTO_SIN_FOTO_CLICK`, el sistema SHALL invocar `PROC_DEL_FOTO_PERFIL_USUARIO`
(vía `WebserviceJKMT.Ejecutar`) con el `COD_USUARIO` del usuario actual, que limpia
`USUARIOS.FOTO_USUARIO` para ese usuario. Recién al confirmarse la persistencia, el sistema
SHALL ocultar `PERFIL_FOTO_AVATAR` y volver a mostrar `PERFIL_FOTO_AVATAR_WRAP`/
`PERFIL_FOTO_AVATAR_INICIALES` (color + iniciales), y cerrar la modal.

#### Scenario: Quitar una foto ya cargada
- **WHEN** el usuario actual tiene una foto de perfil cargada y acciona "Sacar foto"
- **THEN** `USUARIOS.FOTO_USUARIO` queda en `NULL` para ese usuario, el avatar vuelve a
  mostrar el círculo de color+iniciales, y la modal se cierra

#### Scenario: Falla la persistencia al quitar la foto
- **WHEN** `PROC_DEL_FOTO_PERFIL_USUARIO` devuelve `RESULTADO = 0`
- **THEN** el sistema muestra el error (`MENSAJE_ERROR`) con `BSAlert` y el avatar en pantalla no
  cambia (sigue mostrando la foto previa)
