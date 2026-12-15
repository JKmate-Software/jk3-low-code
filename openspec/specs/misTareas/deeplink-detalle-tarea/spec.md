# deeplink-detalle-tarea Specification

## Purpose

Permite compartir un link directo a una tarea puntual de `abm/misTareas` que, al abrirse, muestra
automáticamente el detalle de esa tarea si ya está cargada en pantalla.

## Requirements

### Requirement: Apertura automática del detalle vía querystring `detalleT`
Al finalizar la carga del tablero kanban, el formulario `abm/misTareas` (`170421183-misTareas`)
SHALL leer el parámetro `detalleT` de la URL con `RequestJKMT.Query.get("detalleT")`. Si el valor
leído corresponde al `COD_ASIGNACION_JK3` de una tarea ya presente en `window.tareasMap`, SHALL
invocar automáticamente `verDetalleTarea(codigo)` con ese código.

#### Scenario: El código del querystring corresponde a una tarea cargada
- **WHEN** se navega a `abm/misTareas?detalleT=<codigo>` y la tarea con
  `COD_ASIGNACION_JK3=<codigo>` está entre las tareas ya cargadas en `window.tareasMap`
- **THEN** se abre automáticamente el detalle de esa tarea, mediante el mismo flujo/modal que
  invoca `verDetalleTarea` ante un click manual

#### Scenario: El código del querystring no corresponde a ninguna tarea cargada
- **WHEN** se navega a `abm/misTareas?detalleT=<codigo>` y ninguna tarea de `window.tareasMap`
  tiene ese `COD_ASIGNACION_JK3`
- **THEN** el formulario completa su carga normalmente, sin abrir ningún detalle y sin mostrar
  ningún mensaje de error

#### Scenario: No se recibe el parámetro `detalleT`
- **WHEN** se navega a `abm/misTareas` sin parámetro `detalleT` en la URL
- **THEN** el formulario completa su carga normalmente sin intentar abrir ningún detalle
  automáticamente
