## ADDED Requirements

### Requirement: Nombre real con fallback a alias en kanban, filtro "para todos" y panel de detalle

`GET_ASIGNACION_DESARROLLADORES` SHALL priorizar `COALESCE(USUARIOS.NOMBRE, USUARIOS.ALIAS)` (vía
subconsulta escalar por `COD_DESARROLLADOR`, con criterio estable para elegir una fila cuando el
`COD_DESARROLLADOR` tiene más de una en `USUARIOS`) al armar los 4 campos `DESARROLLADOR_RESP`,
`DESARROLLADOR_ACTUAL`, `DESARROLLADOR_CREA` y `DESARROLLADOR_MOD`, cayendo a
`DESARROLLADORES.NOMBRE`/`DESARROLLADORES.ALIAS` solo si no hay ninguna fila en `USUARIOS` asociada
a ese `COD_DESARROLLADOR`. El tablero kanban, el filtro "para todos" y el panel de detalle de tarea
de `misTareas` SHALL mostrar esos valores sin transformación adicional.

#### Scenario: Responsable con nombre real cargado en USUARIOS
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` devuelve una tarea cuyo `COD_DESARROLLADOR_RESP` tiene
  al menos una fila en `USUARIOS` con `NOMBRE` no vacío
- **THEN** el campo `DESARROLLADOR_RESP` trae ese nombre real, no el username de `DESARROLLADORES`

#### Scenario: Desarrollador actual, creador o modificador con nombre real cargado
- **WHEN** `GET_ASIGNACION_DESARROLLADORES` devuelve una tarea cuyo desarrollador actual, creador o
  modificador tiene al menos una fila en `USUARIOS` con `NOMBRE` no vacío
- **THEN** los campos `DESARROLLADOR_ACTUAL`, `DESARROLLADOR_CREA` y `DESARROLLADOR_MOD`
  respectivamente traen ese nombre real, no el username de `DESARROLLADORES`

#### Scenario: Ningún registro en USUARIOS para ese COD_DESARROLLADOR
- **WHEN** un `COD_DESARROLLADOR` referenciado en cualquiera de los 4 campos no tiene ninguna fila
  asociada en `USUARIOS`
- **THEN** el campo correspondiente cae a `COALESCE(DESARROLLADORES.NOMBRE, DESARROLLADORES.ALIAS)`,
  nunca queda vacío
