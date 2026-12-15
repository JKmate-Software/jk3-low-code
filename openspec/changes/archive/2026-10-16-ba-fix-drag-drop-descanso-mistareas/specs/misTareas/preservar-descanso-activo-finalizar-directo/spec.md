## ADDED Requirements

### Requirement: Webservice de SET_TAREA_HORARIOS_DESA expone IN_PRESERVAR_DESCANSO_ACTIVO

El webservice JK3 que expone el stored procedure `SET_TAREA_HORARIOS_DESA` (`COD_METODO_WEBSERVICE
1600147`, compartido con `abm/control_horarios_desarrolladores`) SHALL declarar el parámetro
`IN_PRESERVAR_DESCANSO_ACTIVO` en su propia definición (SSQL y catálogo de parámetros del webservice),
de modo que el valor que manda `170421183-17042411-CONTROL_FORM_17042411_CLICK.js` efectivamente llegue
al procedure -- no alcanza con que el procedure acepte el parámetro si el webservice que lo invoca no
lo declara.

#### Scenario: El valor enviado por el frontend llega al procedure

- **WHEN** `CONTROL_FORM_17042411_CLICK.js` ejecuta `WebserviceJKMT.Ejecutar('SET_TAREA_HORARIOS_DESA',
  { ..., IN_PRESERVAR_DESCANSO_ACTIVO: 1 })` en la rama `modoFinalizarDirecto`
- **THEN** el stored procedure `SET_TAREA_HORARIOS_DESA` recibe `IN_PRESERVAR_DESCANSO_ACTIVO = 1` (no
  `0` ni `NULL`) y omite el cierre del horario de descanso activo del desarrollador, dejando la tarea
  de descanso activa exactamente como estaba

#### Scenario: Caller existente sin el parámetro mantiene su comportamiento

- **WHEN** `abm/control_horarios_desarrolladores` invoca `SET_TAREA_HORARIOS_DESA` sin pasar
  `IN_PRESERVAR_DESCANSO_ACTIVO`
- **THEN** el webservice y el procedure usan el default `0`, preservando el comportamiento actual de
  ese formulario (cierre incondicional de cualquier descanso activo del desarrollador) sin ninguna
  regresión
