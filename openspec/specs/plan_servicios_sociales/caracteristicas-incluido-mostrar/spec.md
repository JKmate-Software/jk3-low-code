# caracteristicas-incluido-mostrar Specification

## Purpose

Permite marcar, en el ABM de planes de servicios sociales, si cada característica asociada a un plan
está incluida y si se muestra en la cotización y la venta.

## Requirements

### Requirement: Marcar Incluido y Mostrar por característica del plan
La grilla "Caracteristicas" (`CONTROL_FORM_111747240`, tabla `DETALLES_PLANES_SS`) del ABM
`abm/plan_servicios_sociales` SHALL mostrar, para cada característica asociada al plan, dos casillas
editables: "Incluido" (columna `INCLUIDO`) y "Mostrar" (columna `MOSTRAR`). Al grabar el plan, SHALL
persistir 1 si la casilla está tildada y 0 si no.

#### Scenario: Tildar Incluido y Mostrar
- **WHEN** el usuario edita un plan, en la grilla `CONTROL_FORM_111747240` tilda "Incluido" y "Mostrar"
  en una característica y graba el plan
- **THEN** la fila de `DETALLES_PLANES_SS` queda con `INCLUIDO = 1` y `MOSTRAR = 1`, y al volver a abrir
  el plan las dos casillas aparecen tildadas

#### Scenario: Destildar
- **WHEN** el usuario destilda "Incluido" o "Mostrar" en una característica que los tenía tildados y
  graba el plan
- **THEN** la columna correspondiente de `DETALLES_PLANES_SS` queda en 0

#### Scenario: Característica nueva
- **WHEN** el usuario agrega una característica en la grilla `CONTROL_FORM_111747240`, tilda solo
  "Mostrar" y graba el plan
- **THEN** se inserta la fila en `DETALLES_PLANES_SS` con `MOSTRAR = 1` e `INCLUIDO = 0`

#### Scenario: Filas existentes
- **WHEN** se abre un plan cuyas filas de `DETALLES_PLANES_SS` fueron cargadas antes de este cambio
- **THEN** la grilla muestra las casillas según los valores guardados y el plan se puede grabar sin
  error

### Requirement: Mostrar habilita la característica en cotización y venta
Una característica con `MOSTRAR = 1` en `DETALLES_PLANES_SS` SHALL ser devuelta por
`PROC_GET_DETALLES_PLANESSS` para ese plan, y una con `MOSTRAR` distinto de 1 SHALL NOT serlo.

#### Scenario: Característica marcada para mostrar
- **WHEN** el usuario tilda "Mostrar" en una característica de un plan y graba
- **THEN** `SELECT * FROM PROC_GET_DETALLES_PLANESSS(<plan>)` incluye esa característica

#### Scenario: Característica no marcada
- **WHEN** una característica del plan tiene "Mostrar" destildado
- **THEN** `PROC_GET_DETALLES_PLANESSS(<plan>)` no la devuelve
