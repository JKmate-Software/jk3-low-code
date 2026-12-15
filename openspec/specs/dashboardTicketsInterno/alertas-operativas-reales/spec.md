# alertas-operativas-reales Specification

## Purpose

Reemplaza las alertas operativas hardcodeadas del dashboard interno de tickets por alertas
calculadas a partir de datos reales de tickets (`RECLAMOS`) y tareas de desarrollador
(`ASIGNACION_JK3`), para que la sección "Alertas operativas" sea una herramienta operativa confiable.

## Requirements

### Requirement: Las alertas operativas se calculan con datos reales, no con un mock
La sección "Alertas operativas" (contenedor `CONTROL_FORM_17042130`, div destino
`#alertas-operativas-lista` dentro de `CONTROL_FORM_17042135`) del formulario
`170421174-dashboardTicketsInterno` SHALL pintarse exclusivamente con datos devueltos por
webservice(s) respaldados en stored procedure(s), nunca con el array estático
`alertasOperativasMock`.

#### Scenario: onLoad del dashboard interno sin el mock de alertas
- **WHEN** se ejecuta el evento `onLoad` de `170421174-dashboardTicketsInterno`
- **THEN** `170421174-FORM_ONLOAD.js` no declara ni usa ningún array literal
  `alertasOperativasMock`, y la función `cargarAlertasOperativas` se invoca únicamente con el
  resultado de `WebserviceJKMT.Ejecutar(...)`

### Requirement: Alerta de comentarios sin responder en tickets abiertos
El sistema SHALL calcular la cantidad de tickets abiertos (no finalizados, no cancelados) cuyo
último mensaje registrado en `MENSAJES_CLIENTES`/`DET_RECLAMOS_CLIENTES` fue enviado por el cliente,
sin respuesta posterior del lado administrador, y SHALL mostrar esa cantidad como una alerta
operativa cuando sea mayor a 0.

#### Scenario: Hay tickets abiertos con el último mensaje del cliente sin responder
- **WHEN** existen N > 0 tickets abiertos (`ESTADOS_RECLAMOS.FINALIZADO = 0` y estado distinto de
  cancelado) cuyo mensaje más reciente en `DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES` proviene del
  cliente
- **THEN** el dashboard interno muestra una alerta operativa con el mensaje "N comentarios sin
  responder" y el detalle "en tickets abiertos"

#### Scenario: No hay comentarios sin responder
- **WHEN** no existe ningún ticket abierto en esa condición
- **THEN** el dashboard interno no muestra la alerta de "comentarios sin responder"

### Requirement: Alerta de tareas de desarrollador pendientes de cierre
El sistema SHALL calcular la cantidad de tareas de desarrollador (`ASIGNACION_JK3`) cuyo
`ESTADO_ASIGNACION` es distinto de `'FINALIZADA'`, a nivel de todo el equipo (no filtrado por el
usuario logueado, dado que es un dashboard administrativo), y SHALL mostrar esa cantidad como una
alerta operativa cuando sea mayor a 0.

#### Scenario: Hay tareas de desarrollador sin cerrar
- **WHEN** existen N > 0 filas de `ASIGNACION_JK3` con `ESTADO_ASIGNACION <> 'FINALIZADA'`
- **THEN** el dashboard interno muestra una alerta operativa con el mensaje "N tareas pendientes de
  cierre"

#### Scenario: No hay tareas pendientes de cierre
- **WHEN** todas las filas de `ASIGNACION_JK3` tienen `ESTADO_ASIGNACION = 'FINALIZADA'`
- **THEN** el dashboard interno no muestra la alerta de "tareas pendientes de cierre"

### Requirement: Alerta de tickets resueltos hoy
El sistema SHALL calcular la cantidad de tickets (`RECLAMOS`) cuyo estado actual resuelve a
`ESTADOS_RECLAMOS.FINALIZADO = 1` (o `RESULTADOS_RECLAMOS.CERRADO = 1`) y cuya fecha de ese estado
corresponde al día de hoy, y SHALL mostrar esa cantidad como una alerta operativa cuando sea mayor a
0. No existe en el esquema real ninguna noción de "confirmación del cliente" distinta de
`FINALIZADO` (verificado contra `RECLAMOS`/`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`/
`DET_RECLAMOS_CLIENTES`/`MENSAJES_CLIENTES`); esta alerta no depende de ninguna confirmación
adicional.

#### Scenario: Hay tickets resueltos hoy
- **WHEN** existen N > 0 tickets cuyo estado pasó a `FINALIZADO` en la fecha de hoy
- **THEN** el dashboard interno muestra una alerta operativa con el mensaje "N tickets resueltos
  hoy", sin detalle adicional

#### Scenario: No hay tickets resueltos hoy
- **WHEN** no existe ningún ticket en esa condición
- **THEN** el dashboard interno no muestra la alerta de "tickets resueltos hoy"

### Requirement: Sin alertas, la sección muestra el estado vacío existente
Cuando las 3 alertas anteriores no aplican (las 3 cantidades son 0), la función
`cargarAlertasOperativas` SHALL seguir mostrando su mensaje de estado vacío ya existente ("No hay
alertas"), sin modificar ese comportamiento.

#### Scenario: Las 3 condiciones de alerta están en 0
- **WHEN** no hay comentarios sin responder, ni tareas pendientes de cierre, ni tickets resueltos
  hoy pendientes de confirmación
- **THEN** `#alertas-operativas-lista` muestra el mensaje "No hay alertas"
