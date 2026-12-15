# Spec Delta

## Purpose

Define dónde guardan y dónde buscan los skills del agente los documentos de `docs/` según el cliente
del ticket o tarea, para que los documentos de cada cliente queden agrupados y se encuentren sin
conocer los números de ticket.

## ADDED Requirements

### Requirement: Los documentos de un cliente se guardan en docs/<tipo>/<cliente>/

Un skill que genera un documento de un cliente puntual en `docs/explorations/`,
`docs/validaciones-cliente/`, `docs/cotizaciones/`, `docs/despliegues/`, `docs/auditorias/`,
`docs/changes/` o `docs/testing/` (guía de prueba de un ticket) SHALL guardarlo en
`docs/<tipo>/<cliente>/`, donde `<cliente>` es el slug canónico del cliente. Los documentos
transversales a todos los clientes SHALL ir a `docs/<tipo>/_interno/` o quedar donde están si su
carpeta no se divide.

#### Scenario: Validación de un ticket de Tepic
- **WHEN** `jkmate-ticket-validate` analiza un ticket cuyo cliente en `detalle_ticket` corresponde al slug `tepic`
- **THEN** guarda el análisis en `docs/explorations/tepic/<ticket>-<slug>-validacion.md`

#### Scenario: Cotización de un pedido de Plenitud
- **WHEN** `jkmate-client-quote` genera la cotización de un pedido de un cliente con slug `plenitud`
- **THEN** la guarda en `docs/cotizaciones/plenitud/<nombre>.md`

#### Scenario: Plantillas y README
- **WHEN** un skill lee `plantilla.md` o `README.md` de `docs/validaciones-cliente/` o `docs/cotizaciones/`
- **THEN** los encuentra en la raíz de esa carpeta, no dentro de la carpeta de un cliente

### Requirement: El slug del cliente sale de la tabla de clientes del repo

El slug de cada cliente SHALL ser el definido en la tabla "nombre en el ticket → slug" de
`.claude/repo/contexto.md`, coincidente con la carpeta de `docs/informes-cliente/`. El cliente SHALL
resolverse por el ticket (`detalle_ticket` de `tickets-jkmate-mcp`). Si no hay ticket, si el cliente
no está en la tabla o si el MCP no está disponible, el skill SHALL preguntar al desarrollador y no
inventar un slug.

#### Scenario: Cliente del ticket presente en la tabla
- **WHEN** el ticket nombra un cliente que figura en la tabla de `contexto.md`
- **THEN** el skill usa el slug de la tabla sin preguntar

#### Scenario: Cliente nuevo
- **WHEN** el ticket nombra un cliente que no figura en la tabla
- **THEN** el skill propone un slug en kebab-case, lo confirma con el desarrollador y lo agrega a la tabla antes de guardar

#### Scenario: Tarea sin ticket
- **WHEN** el documento corresponde a una tarea sin `NRO_TICKET` o a un pedido sin ticket
- **THEN** el skill pregunta al desarrollador el cliente (o `_interno`) antes de guardar

### Requirement: Los documentos previos se buscan en cualquier subcarpeta de su tipo

Los skills que buscan documentos previos de un ticket (`jkmate-explore`, `jkmate-propose`,
`jkmate-client-validate`, `jkmate-client-quote`, `crear-tarea-dev`, `jkmate-archive`) SHALL buscarlos
en `docs/<tipo>/**/`, de modo que los encuentren estén en la carpeta de un cliente, en `_interno/` o
todavía en la raíz de la carpeta.

#### Scenario: Validación previa en la carpeta del cliente
- **WHEN** existe `docs/explorations/tepic/75424-datos-proveedor-asiento-factura-gasto-validacion.md` y se explora el ticket 75424
- **THEN** `jkmate-explore` lo encuentra con `docs/explorations/**/75424-*-validacion.md` y lo suma al brief

#### Scenario: Documento todavía no migrado
- **WHEN** un documento del ticket sigue en la raíz de `docs/explorations/`
- **THEN** el skill también lo encuentra

### Requirement: Subcarpeta por ticket solo con varios documentos

Dentro de `docs/<tipo>/<cliente>/`, los documentos de un mismo ticket SHALL agruparse en una
subcarpeta `<ticket>-<slug>/` solo cuando ese ticket tiene tres o más archivos en la carpeta; con
menos, quedan sueltos con el prefijo `<ticket>-`.

#### Scenario: Ticket con tres documentos
- **WHEN** un skill va a guardar el tercer archivo del ticket 74905 en `docs/explorations/<cliente>/`
- **THEN** los tres quedan en `docs/explorations/<cliente>/74905-<slug>/`
