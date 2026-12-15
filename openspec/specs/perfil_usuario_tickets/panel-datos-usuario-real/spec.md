# panel-datos-usuario-real Specification

## Purpose

Mostrarle al usuario logueado sus propios datos reales (nombre, alias, email, teléfono) dentro de
`abm/perfil_usuario_tickets`, en vez de un panel vacío o con valores fijos.

## Requirements

### Requirement: Panel de datos del usuario debajo de la foto de perfil
El formulario `abm/perfil_usuario_tickets` SHALL mostrar, debajo del control `PERFIL_FOTO`, un
panel "Datos del usuario" con los campos Nombre, Alias, Email y Teléfono del usuario logueado.

#### Scenario: Usuario abre perfil_usuario_tickets
- **WHEN** un usuario abre `abm/perfil_usuario_tickets`
- **THEN** ve, debajo del panel de foto de perfil, un panel "Datos del usuario" con los campos
  Nombre, Alias, Email y Teléfono

### Requirement: Datos del panel alimentados por un webservice propio con datos reales
El panel "Datos del usuario" SHALL cargarse mediante un evento `onLoad` del formulario que invoque,
vía `WebserviceJKMT.Ejecutar()`, un webservice propio (distinto de `PROC_GET_PERFIL_USUARIO_ACTUAL`)
respaldado por un stored procedure Firebird que devuelva los datos reales del usuario autenticado.

#### Scenario: Carga de datos reales al entrar al formulario
- **WHEN** se dispara el evento `onLoad` de `abm/perfil_usuario_tickets`
- **THEN** el formulario llama al webservice propio del panel de datos y pinta Nombre, Alias, Email
  y Teléfono con los valores reales devueltos para el usuario logueado (no valores fijos)

#### Scenario: El procedure de referencia existente no se reutiliza
- **WHEN** se implementa el webservice del panel "Datos del usuario"
- **THEN** no se modifica ni se reutiliza como única fuente `PROC_GET_PERFIL_USUARIO_ACTUAL`, porque
  no expone alias/email/teléfono
