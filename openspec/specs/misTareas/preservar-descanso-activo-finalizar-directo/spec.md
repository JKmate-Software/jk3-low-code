# preservar-descanso-activo-finalizar-directo Specification

## Purpose

Garantiza que el flujo `modoFinalizarDirecto` del tablero de `170421183-misTareas` (arrastrar una
tarea ajena a `EN_CURSO` directo a una columna terminal) nunca deje al desarrollador sin ninguna
tarea o descanso activo, incluso cuando ese arrastre tiene como efecto colateral cerrar la tarea de
descanso que estaba activa en `EN_CURSO`.

## Requirements

### Requirement: El descanso activo nunca se cierra como efecto colateral al finalizar otra tarea directo
Cuando el desarrollador arrastra una tarea que no está en `EN_CURSO` directo a la columna "Finalizada"
o "Finaliza desarrollo" (disparando `modoFinalizarDirecto`) y, al momento del arrastre, tiene una
tarea de descanso (`ES_DESCANSO` verdadero) activa en `EN_CURSO`, el sistema SHALL dejar esa tarea de
descanso activa exactamente como estaba al confirmar "Finalizar" -- mismo horario abierto en
`HORARIOS_DESARROLLADORES` (mismo `HORARIO_INICIO`, mismo timer visible en la card), sin cerrarlo ni
reemplazarlo por uno nuevo.

#### Scenario: Arrastrar una tarea de "Iniciados" directo a "Finaliza desarrollo" con descanso activo
- **WHEN** el desarrollador tiene una tarea de descanso activa en `EN_CURSO` y arrastra otra tarea
  desde "Iniciados" directo a la columna "Finaliza desarrollo", y confirma "Finalizar"
- **THEN** la tarea de descanso sigue activa en `EN_CURSO` después de confirmar, con el mismo
  `HORARIO_INICIO`/timer que tenía antes del arrastre, y `SET_DESCANSO_HORARIOS_DESA` no inserta
  ningún horario nuevo para esa tarea de descanso (su chequeo `ESTA_DESCANSO` la sigue viendo activa)

### Requirement: Sin selector "Motivo de pausa" en modoFinalizarDirecto cuando hay descanso activo
Cuando el desarrollador dispara `modoFinalizarDirecto` y, al momento del arrastre, tiene una tarea de
descanso (`ES_DESCANSO` verdadero) activa en `EN_CURSO`, el sistema SHALL mantener oculto el selector
"Motivo de pausa" (`CONTROL_FORM_17042416`/`grillaselectasig`) en `modal-detener` -- no exige elegir
ninguna tarea de reemplazo, porque el descanso activo existente se preserva intacto (ver requirement
de preservación).

#### Scenario: Finalizar directo con descanso activo
- **WHEN** el desarrollador arrastra una tarea directo a una columna terminal y tiene una tarea de
  descanso activa en `EN_CURSO`
- **THEN** `modal-detener` se abre en modo "Finalizar" sin mostrar el selector "Motivo de pausa", y
  confirmar no requiere ninguna selección en `#txtcodasignacionjk3`

### Requirement: Selector "Motivo de pausa" obligatorio como fallback cuando no hay ninguna tarea de descanso activa
Cuando el desarrollador dispara `modoFinalizarDirecto` y, al momento del arrastre, `EN_CURSO` no
tiene ninguna tarea con `ES_DESCANSO` verdadero (caso anómalo -- la invariante "siempre hay una tarea
o descanso activo" ya estaba violada antes del arrastre), el sistema SHALL mostrar el selector
"Motivo de pausa" en `modal-detener` y SHALL impedir confirmar "Finalizar" sin que el desarrollador
elija una tarea de descanso en `#txtcodasignacionjk3`.

#### Scenario: Finalizar directo sin descanso activo
- **WHEN** el desarrollador arrastra una tarea directo a "Finaliza desarrollo" y `EN_CURSO` no tiene
  ninguna tarea con `ES_DESCANSO` verdadero
- **THEN** `modal-detener` se abre en modo "Finalizar" mostrando el selector "Motivo de pausa", y
  confirmar "Finalizar" sin seleccionar ninguna tarea en `#txtcodasignacionjk3` muestra el aviso
  "Debes seleccionar un motivo de descanso" y no persiste nada
- **AND** al elegir una tarea y confirmar, `SET_DESCANSO_HORARIOS_DESA` inserta un horario nuevo con
  `COD_ASIGNACION_JK3_PAUSA` igual a la tarea elegida, dejando al desarrollador con esa tarea de
  descanso activa después de confirmar

### Requirement: SET_TAREA_HORARIOS_DESA respeta IN_PRESERVAR_DESCANSO_ACTIVO
El stored procedure `SET_TAREA_HORARIOS_DESA` SHALL aceptar un parámetro
`IN_PRESERVAR_DESCANSO_ACTIVO` (default `0`). Cuando recibe `1`, SHALL omitir por completo el cierre
colateral del horario de descanso activo del desarrollador (el bloque que hoy pone `HORARIO_FIN =
current_timestamp` incondicionalmente) antes de insertar el horario de la tarea indicada. Cuando
recibe `0` o no se lo pasa, SHALL mantener el comportamiento actual sin ningún cambio (cierre
colateral incondicional) -- sin regresión para otros callers como "Iniciar tarea".

#### Scenario: modoFinalizarDirecto invoca con IN_PRESERVAR_DESCANSO_ACTIVO = 1
- **WHEN** `CONTROL_FORM_17042411_CLICK.js` invoca `SET_TAREA_HORARIOS_DESA` desde la rama
  `modoFinalizarDirecto` con `IN_PRESERVAR_DESCANSO_ACTIVO: 1` y el desarrollador tiene una tarea de
  descanso activa
- **THEN** el horario de esa tarea de descanso no se toca (sigue con `HORARIO_FIN IS NULL` y el mismo
  `HORARIO_INICIO`) después de que el procedure termina

#### Scenario: "Iniciar tarea" sigue cerrando el descanso activo (regresión)
- **WHEN** el desarrollador arrastra una tarea hacia `EN_CURSO` y confirma "Iniciar" mientras tiene
  una tarea de descanso activa, y `CONTROL_FORM_17042406_CLICK.js` invoca `SET_TAREA_HORARIOS_DESA`
  con `IN_PRESERVAR_DESCANSO_ACTIVO: 0`
- **THEN** el horario de la tarea de descanso activa se cierra (`HORARIO_FIN = current_timestamp`),
  igual que antes de este change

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
