## Purpose

Permite ver, directamente en la grilla de `abm/misTicketsInterno`, qué combinación de estados de
presupuesto (pendiente/aprobado/rechazado) tiene cada ticket, sin depender únicamente del color de
fila ni de abrir el detalle del ticket.

## ADDED Requirements

### Requirement: Columna PRESUPUESTO en GRID_MISTICKETS
`GRID_MISTICKETS` de `abm/misTicketsInterno` SHALL incluir una columna `PRESUPUESTO`, ubicada
entre la columna `ULTIMA AGENDA` (`CONTROL_GRID_17042216_12`) y la columna `ACTUALIZADO`
(`CONTROL_GRID_17042216_6`), que pasa a ser la última columna de la grilla. La columna SHALL
calcularse a partir de los campos `TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO` y
`TIENE_PRESUPUESTO_RECHAZADO` devueltos por `PROC_GET_TICKETS_ADMIN_PORTAL` para esa fila, y SHALL
mostrar únicamente los estados cuyo flag correspondiente sea verdadero. Un ticket sin ningún
presupuesto asociado SHALL mostrar el mismo patrón ya usado por el resto de columnas sin dato de
esta grilla (`RESPONSABLE`/`CLIENTE`/`TIPO_SISTEMA`): "SIN ASIGNAR" en azul (`text-primary`) en
vista normal, "-" en vista reducida.

#### Scenario: Orden de columnas con PRESUPUESTO entre AGENDA y ACTUALIZADO
- **WHEN** se renderiza `GRID_MISTICKETS` de `abm/misTicketsInterno`
- **THEN** el orden de columnas termina en `ULTIMA AGENDA`, `PRESUPUESTO`, `ACTUALIZADO` (en ese
  orden)

#### Scenario: Ticket sin ningún presupuesto asociado en vista normal
- **WHEN** `chk_modo_reducido` está destildado y una fila de `GRID_MISTICKETS` tiene
  `TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO` y `TIENE_PRESUPUESTO_RECHAZADO` en
  `false`
- **THEN** la celda `PRESUPUESTO` de esa fila muestra "SIN ASIGNAR" en azul, sin ningún indicador
  de estado

#### Scenario: Ticket sin ningún presupuesto asociado en vista reducida
- **WHEN** `chk_modo_reducido` está tildado y una fila de `GRID_MISTICKETS` tiene
  `TIENE_PRESUPUESTO_PENDIENTE`, `TIENE_PRESUPUESTO_APROBADO` y `TIENE_PRESUPUESTO_RECHAZADO` en
  `false`
- **THEN** la celda `PRESUPUESTO` de esa fila muestra únicamente "-"

### Requirement: Vista reducida de la columna PRESUPUESTO (dots)
Con `chk_modo_reducido` tildado (ver `misTicketsInterno/vista-reducida-grilla`), la celda
`PRESUPUESTO` de cada fila SHALL mostrar hasta 3 dots de color horizontales, uno por cada estado
presente en el ticket: amarillo para pendiente, verde para aprobado, rojo para rechazado. SHALL
omitirse el dot de un estado cuando el flag correspondiente de esa fila sea `false`. Cada dot
mostrado SHALL tener un tooltip/popover Bootstrap (mismo mecanismo `data-bs-toggle="tooltip"`
usado en `misTicketsInterno/vista-reducida-grilla`) que indique el tipo de presupuesto que
representa ese dot.

#### Scenario: Ticket con los tres estados presentes en vista reducida
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene `TIENE_PRESUPUESTO_PENDIENTE`,
  `TIENE_PRESUPUESTO_APROBADO` y `TIENE_PRESUPUESTO_RECHAZADO` en `true`
- **THEN** la celda `PRESUPUESTO` muestra 3 dots (amarillo, verde, rojo), cada uno con su propio
  tooltip indicando "Pendiente", "Aprobado" o "Rechazado" respectivamente

#### Scenario: Ticket con un solo estado presente en vista reducida
- **WHEN** `chk_modo_reducido` está tildado y una fila tiene únicamente
  `TIENE_PRESUPUESTO_APROBADO = true` (los otros dos flags en `false`)
- **THEN** la celda `PRESUPUESTO` muestra un único dot verde, con tooltip "Aprobado", sin mostrar
  dots para pendiente ni rechazado

### Requirement: Vista normal de la columna PRESUPUESTO (texto apilado)
Con `chk_modo_reducido` destildado, la celda `PRESUPUESTO` de cada fila SHALL mostrar, en vez de
dots, el texto correspondiente a cada estado presente ("Pendiente" / "Aprobado" / "Rechazado")
apilado verticalmente, usando el mismo color por estado que en la vista reducida (amarillo,
verde, rojo respectivamente). SHALL omitirse la línea de un estado cuando el flag correspondiente
de esa fila sea `false`.

#### Scenario: Ticket con dos estados presentes en vista normal
- **WHEN** `chk_modo_reducido` está destildado y una fila tiene `TIENE_PRESUPUESTO_PENDIENTE = true`
  y `TIENE_PRESUPUESTO_APROBADO = true` (`TIENE_PRESUPUESTO_RECHAZADO = false`)
- **THEN** la celda `PRESUPUESTO` muestra el texto "Pendiente" (en amarillo) y "Aprobado" (en
  verde) apilados verticalmente, sin mostrar ninguna línea para "Rechazado"

#### Scenario: Ticket con un solo estado presente en vista normal
- **WHEN** `chk_modo_reducido` está destildado y una fila tiene únicamente
  `TIENE_PRESUPUESTO_RECHAZADO = true` (los otros dos flags en `false`)
- **THEN** la celda `PRESUPUESTO` muestra únicamente el texto "Rechazado" (en rojo)
