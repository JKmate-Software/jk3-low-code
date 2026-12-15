# cache-color-perfil-avatar-header Specification

## Purpose

Evitar que el portal pida por red el color de perfil del usuario logueado en cada página, ya que ese
dato no cambia durante la sesión y hoy se vuelve a consultar en cada carga.

## Requirements

### Requirement: Cache por sesión del color de perfil del header
El avatar del header de la plantilla "Portal de Tickets" SHALL obtener el color de perfil
(`COLOR_PERFIL_JK`) del usuario logueado desde `sessionStorage` (clave `_usuario_color`) cuando ese
valor ya esté cacheado, sin invocar `PROC_GET_COLOR_PERFIL_USUARIO`.

#### Scenario: Segunda página en la misma sesión reusa el color cacheado
- **WHEN** el usuario ya tiene `_usuario_color` guardado en `sessionStorage` (porque navegó al menos
  una página del portal en esta sesión) y carga otra página del portal
- **THEN** el avatar del header se pinta con el color de `sessionStorage` y no se ejecuta
  `WebserviceJKMT.Ejecutar('PROC_GET_COLOR_PERFIL_USUARIO', ...)`

### Requirement: Primera carga de la sesión consulta y cachea el color
Cuando no exista todavía un valor en `sessionStorage` bajo la clave `_usuario_color`, el sistema
SHALL invocar `PROC_GET_COLOR_PERFIL_USUARIO` con `COD_USUARIO_ENTRADA` del usuario logueado, pintar
el avatar con el `COLOR_PERFIL_JK` recibido y guardar ese valor en `sessionStorage` bajo la clave
`_usuario_color`.

#### Scenario: Primera página del portal en una sesión nueva
- **WHEN** el usuario carga una página del portal y `sessionStorage` no tiene `_usuario_color`
  (sesión de browser nueva o recién logueado)
- **THEN** se llama a `PROC_GET_COLOR_PERFIL_USUARIO` con `COD_USUARIO_ENTRADA` igual a
  `_usuario.COD_USUARIO`, el avatar se pinta con el `COLOR_PERFIL_JK` devuelto, y ese valor queda
  guardado en `sessionStorage['_usuario_color']`

#### Scenario: El webservice falla en la primera carga
- **WHEN** `PROC_GET_COLOR_PERFIL_USUARIO` devuelve error o ningún resultado
- **THEN** el avatar conserva el color por defecto (`#3B82F6`), no se guarda ningún valor en
  `sessionStorage['_usuario_color']`, y el error se registra en consola (no se interrumpe la carga de
  la página)

### Requirement: El cache se invalida al cerrar sesión del browser
El valor cacheado en `sessionStorage['_usuario_color']` SHALL dejar de estar disponible cuando se
cierra la pestaña/ventana del browser o se inicia una sesión nueva (`sessionStorage` es por pestaña y
no persiste entre sesiones de browser), de modo que un reloguéo dispare nuevamente la consulta al
webservice.

#### Scenario: Nueva sesión de browser después de cerrar la pestaña
- **WHEN** el usuario cierra la pestaña/ventana del portal y vuelve a loguearse en una pestaña nueva
- **THEN** `sessionStorage` no tiene `_usuario_color` para esa nueva sesión y la primera página
  vuelve a consultar `PROC_GET_COLOR_PERFIL_USUARIO`
