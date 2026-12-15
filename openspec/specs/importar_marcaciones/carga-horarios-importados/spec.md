# importar_marcaciones/carga-horarios-importados Specification

## Purpose

Define el comportamiento de carga de la grilla `GRILLA_IMP` del formulario `ImportarMarcaciones`
ante invocaciones repetidas o concurrentes de `PoblarGrilla`, para que nunca queden llamadas
superpuestas al webservice `WS_PROC_GET_HORARIOS_IMP` reconstruyendo la grilla al mismo tiempo.

## Requirements

### Requirement: Carga sin superposición de GRILLA_IMP
Mientras haya una invocación de `PoblarGrilla` con una llamada a `WS_PROC_GET_HORARIOS_IMP`
pendiente de respuesta, el sistema SHALL evitar disparar una segunda llamada en paralelo al mismo
webservice. Si durante ese lapso se reciben una o más invocaciones adicionales de `PoblarGrilla`,
el sistema SHALL encolar como máximo una recarga pendiente (coalescida, con los parámetros de la
última invocación recibida) y SHALL dispararla automáticamente en cuanto la invocación en curso
complete (éxito o error), de forma que la grilla nunca quede mostrando datos desactualizados
respecto de la última invocación solicitada.

#### Scenario: Invocaciones repetidas mientras hay una carga en curso
- **WHEN** se invoca `PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', parametros, 'GRILLA_IMP')` una
  segunda y tercera vez antes de que la primera invocación reciba respuesta del webservice
- **THEN** solo la primera invocación dispara `WebserviceJKMT.Ejecutar` de inmediato; las
  invocaciones adicionales se coalescen en una única recarga pendiente con los parámetros de la
  última invocación recibida, sin lanzar
  `Uncaught TypeError: Cannot read properties of null (reading 'parentNode')`

#### Scenario: Recarga pendiente se dispara al completar la carga en curso
- **WHEN** durante una carga en curso de `PoblarGrilla` llegaron una o más invocaciones
  adicionales (quedó una recarga pendiente encolada) y la invocación en curso recibe respuesta
  (éxito o error) del webservice
- **THEN** el sistema libera primero el guard de carga en curso y recién entonces dispara
  automáticamente una única llamada adicional a `WebserviceJKMT.Ejecutar` con los parámetros de la
  última invocación recibida, actualizando `GRILLA_IMP` con el resultado más reciente -- esta
  recarga adicional SHALL ejecutarse realmente y NUNCA volver a encolarse como una nueva "recarga
  pendiente" en lugar de dispararse

#### Scenario: Nueva invocación después de completada la carga anterior
- **WHEN** se invoca `PoblarGrilla('WS_PROC_GET_HORARIOS_IMP', parametros, 'GRILLA_IMP')` luego de
  que una invocación previa ya recibió respuesta (éxito o error) del webservice
- **THEN** la nueva invocación se ejecuta normalmente, llamando a `WebserviceJKMT.Ejecutar` y
  actualizando `GRILLA_IMP` con el resultado

### Requirement: Indicador de carga consistente con el estado real de la llamada
El spinner (`#spinner`) SHALL permanecer visible durante toda la ejecución asíncrona de
`WebserviceJKMT.Ejecutar` dentro de `PoblarGrilla`, y SHALL ocultarse únicamente al recibir
respuesta (éxito o error) del webservice.

#### Scenario: Spinner visible durante la carga en curso
- **WHEN** se invoca `PoblarGrilla` y la llamada a `WS_PROC_GET_HORARIOS_IMP` todavía no respondió
- **THEN** el spinner `#spinner` permanece visible

#### Scenario: Spinner se oculta al completar la carga
- **WHEN** el callback de éxito o el callback de error de `WebserviceJKMT.Ejecutar` se ejecuta
- **THEN** el spinner `#spinner` se oculta
