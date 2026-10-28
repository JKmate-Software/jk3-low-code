# motivo-consulta-prestaciones Specification

## Purpose

Muestra a los médicos de CAPS como motivo de consulta las prestaciones visadas del turno, en lugar de
las notas internas de recepción que hoy aparecen en esa columna.

## Requirements

### Requirement: Motivo de consulta igual a las prestaciones del turno
Con `PRJ_CAPS`, `procesarYllenarGrillaTurnos()` del formulario `1000010140-turnos` SHALL completar la
columna "Motivos de la Consulta" (`CONTROL_GRID_1000192_2`, campo `MOTIVO`) con el campo `SERVICIO`
que devuelve `getTurnosFecha` (`PROC_GET_TURN_PROF_FEC_OCU`: prestaciones de `TURNOS_SERVICIOS` →
`ARTICULOS`), y SHALL pasar ese mismo texto en el parámetro `motivo` de la URL hacia Teleconsulta. Sin
`PRJ_CAPS`, `MOTIVO` MUST seguir mostrando el texto actual (`TURNOS.COMENTARIO`).

#### Scenario: Turno con prestaciones
- **WHEN** se lista un turno de CAPS cuyas prestaciones son "FISIOTERAPIA CONSULTA /SESION"
- **THEN** la columna "Motivos de la Consulta" muestra "FISIOTERAPIA CONSULTA /SESION" y el enlace a Teleconsulta lleva `motivo=FISIOTERAPIA CONSULTA /SESION`

#### Scenario: Turno sin prestaciones
- **WHEN** un turno de CAPS no tiene filas en `TURNOS_SERVICIOS`
- **THEN** la columna "Motivos de la Consulta" queda vacía

#### Scenario: Comentario de recepción
- **WHEN** un turno de CAPS tiene `COMENTARIO = 'CONFIRMO'`
- **THEN** "CONFIRMO" sigue viéndose solo en la columna "Comentario ATC", no en "Motivos de la Consulta"

### Requirement: Teleconsulta muestra el motivo
Con `PRJ_CAPS`, al abrir `1000010148-teleconsulta` desde Turnos, el campo `txtMotivo` ("Motivo de la
consulta") SHALL mostrar el parámetro `motivo` de la URL (las prestaciones del turno). Si la consulta
ya está grabada y su `MOTIVO` viene vacío, MUST conservarse el de la URL.

#### Scenario: Consulta nueva
- **WHEN** el médico de CAPS abre desde Turnos un turno con prestaciones "CONSULTA" y sin consulta grabada
- **THEN** "Motivo de la consulta" muestra "CONSULTA"

#### Scenario: Consulta grabada sin motivo
- **WHEN** el médico de CAPS abre un turno cuya consulta grabada tiene `MOTIVO` vacío
- **THEN** "Motivo de la consulta" sigue mostrando las prestaciones de la URL
