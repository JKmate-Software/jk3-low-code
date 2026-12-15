## Purpose

Mostrar, al cargar `abm/perfil_usuario_tickets`, el avatar del usuario actualmente logueado: su
foto real si tiene una cargada, o un círculo de color + iniciales si no, resolviendo el nombre a
mostrar según si el usuario es un cliente o no.

## ADDED Requirements

### Requirement: Carga del avatar al abrir el formulario
Al disparar el evento `onLoad` de `abm/perfil_usuario_tickets`, el sistema SHALL invocar el
webservice `PROC_GET_PERFIL_USUARIO_ACTUAL` (vía `WebserviceJKMT.Ejecutar`) pasando el
`COD_USUARIO` del usuario logueado (`_usuario.COD_USUARIO`), y pintar el avatar con el resultado
antes de mostrar el resto del formulario.

#### Scenario: Usuario sin foto cargada
- **WHEN** `PROC_GET_PERFIL_USUARIO_ACTUAL` devuelve `FOTO_USUARIO` nula o vacía
- **THEN** el control `PERFIL_FOTO_AVATAR` (imagen) permanece oculto y el control
  `PERFIL_FOTO_AVATAR_WRAP` muestra su color de fondo (`COLOR_PERFIL_JK` del resultado) con las
  iniciales (`PERFIL_FOTO_AVATAR_INICIALES`) calculadas a partir de `NOMBRE_MOSTRAR`

#### Scenario: Usuario con foto ya cargada
- **WHEN** `PROC_GET_PERFIL_USUARIO_ACTUAL` devuelve `FOTO_USUARIO` con un valor
- **THEN** el control `PERFIL_FOTO_AVATAR` muestra esa imagen y el placeholder de color+iniciales
  (`PERFIL_FOTO_AVATAR_WRAP`/`PERFIL_FOTO_AVATAR_INICIALES`) queda oculto

### Requirement: Resolución del nombre a mostrar según tipo de usuario
`PROC_GET_PERFIL_USUARIO_ACTUAL` SHALL resolver el nombre a mostrar de la siguiente forma: si
`USUARIOS.COD_CLIENTE` no es nulo para ese usuario, el nombre SHALL salir de `CLIENTES.NOMBRE`
(vía `USUARIOS.COD_CLIENTE`); si es nulo, el nombre SHALL salir de `USUARIOS.NOMBRE` directamente
(no de `USUARIOS.ALIAS` — un alias de una sola palabra, sin apellido, arruina el cálculo de
iniciales de dos letras).

#### Scenario: Usuario logueado es un cliente
- **WHEN** el usuario actual tiene `USUARIOS.COD_CLIENTE` no nulo
- **THEN** `PROC_GET_PERFIL_USUARIO_ACTUAL` devuelve como nombre a mostrar el valor de
  `CLIENTES.NOMBRE` del cliente vinculado, no `USUARIOS.NOMBRE` ni `USUARIOS.ALIAS`

#### Scenario: Usuario logueado no es un cliente
- **WHEN** el usuario actual tiene `USUARIOS.COD_CLIENTE` nulo
- **THEN** `PROC_GET_PERFIL_USUARIO_ACTUAL` devuelve como nombre a mostrar `USUARIOS.NOMBRE`,
  sin usar `USUARIOS.ALIAS`

### Requirement: Asignación defensiva de color de perfil si falta
`PROC_GET_PERFIL_USUARIO_ACTUAL` SHALL asignar un `COLOR_PERFIL_JK` nuevo (vía
`PRV_ASIG_COLOR_PERFIL_JK`, persistiendo el resultado en `USUARIOS.COLOR_PERFIL_JK`) cuando el
usuario consultado todavía no tuviera uno cargado, en vez de devolver un color nulo o un color por
defecto genérico.

#### Scenario: Usuario sin color de perfil previo
- **WHEN** el usuario actual tiene `USUARIOS.COLOR_PERFIL_JK` nulo al momento de invocar
  `PROC_GET_PERFIL_USUARIO_ACTUAL`
- **THEN** el procedure le asigna un color vía `PRV_ASIG_COLOR_PERFIL_JK`, lo persiste en
  `USUARIOS.COLOR_PERFIL_JK` y lo devuelve en el mismo resultado, sin que el llamador reciba un
  color nulo

#### Scenario: Usuario con color de perfil ya asignado
- **WHEN** el usuario actual ya tiene `USUARIOS.COLOR_PERFIL_JK` cargado
- **THEN** `PROC_GET_PERFIL_USUARIO_ACTUAL` devuelve ese mismo valor sin modificarlo
