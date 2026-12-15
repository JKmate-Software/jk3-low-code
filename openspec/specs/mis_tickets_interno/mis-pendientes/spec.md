# mis-pendientes Specification

## Purpose

Define las 5 cards de la solapa "Mis pendientes" de `abm/misTicketsInterno` — qué cuenta cada una, su
línea de contexto, y cómo se comportan la grilla y el filtro Responsable cuando esta solapa está
activa — siempre calculadas sobre el usuario logueado, nunca sobre el filtro Responsable visible.

## Requirements

### Requirement: Cinco cards calculadas sobre el usuario logueado
`#contenedor-mis-pendientes` SHALL mostrar 5 cards — Asignados a mí, En gestión, Agenda de hoy, Sin
movimiento +7 días, Finalizados este mes — calculadas vía `PROC_GET_CONTEO_MIS_PENDIENTES`, con
`P_COD_USUARIO_RESPONSABLE` fijado siempre a `_usuario.COD_USUARIO` (el usuario logueado), sin importar
el valor seleccionado en `select-responsable`. El resto de los parámetros del procedure (cliente,
prioridad, tipo, nro de ticket, fechas, agendado a) SHALL recibir los mismos valores activos que
`PROC_GET_TICKETS_ADMIN_PORTAL` usa para traer la grilla, para que cada número coincida con lo que
muestra la grilla. El texto libre de "Buscar" (`barraBusqueda`) SHALL quedar fuera de este cálculo —no
es parámetro de ningún procedure de este formulario, solo filtra la grilla ya renderizada.

#### Scenario: Filtrar por cliente recalcula las cards de Mis pendientes
- **WHEN** el operador, en la solapa "Mis pendientes", selecciona un cliente en `select-cliente`
- **THEN** las 5 cards se recalculan con ese cliente aplicado y sus números coinciden con los tickets
  propios de ese cliente visibles en la grilla

#### Scenario: El filtro Responsable no afecta a Mis pendientes
- **WHEN** el operador tiene seleccionado otro responsable (no él mismo) en `select-responsable` y
  activa la solapa "Mis pendientes"
- **THEN** las 5 cards y la grilla de "Mis pendientes" muestran igual los tickets del usuario logueado,
  ignorando el valor de `select-responsable`

### Requirement: Card "Asignados a mí"
La card "Asignados a mí" SHALL mostrar la cantidad de tickets del usuario logueado cuyo estado derivado
del último hito en `DET_RECLAMOS_CLIENTES` tiene `ESTADOS_RECLAMOS.FINALIZADO = 0` (abiertos, por
código, nunca por el texto `ESTADO`). Su línea de contexto SHALL mostrar "de N abiertos del equipo",
donde N es la suma de `CANTIDAD` de todas las bandejas de `PROC_GET_CONTEO_BANDEJAS` con
`P_MOSTRAR_CERRADOS=0` (la misma llamada ya usada por `mis_tickets_interno/bandejas-de-trabajo`, sin
duplicarla).

#### Scenario: Render de la card Asignados a mí
- **WHEN** el usuario logueado tiene 12 tickets abiertos y el total de tickets abiertos del equipo es
  1263
- **THEN** la card muestra "12" y la línea de contexto "de 1263 abiertos del equipo"

### Requirement: Card "En gestión"
La card "En gestión" SHALL mostrar la cantidad de tickets abiertos del usuario logueado cuyo último
`COD_RESULTADO_RECLAMO = 14` (mismo código que agrupa la bandeja "En gestión" de
`mis_tickets_interno/bandejas-de-trabajo`). Su línea de contexto SHALL ser "Mi trabajo activo".

#### Scenario: Render de la card En gestión
- **WHEN** el usuario logueado tiene 4 tickets cuyo último resultado es `COD_RESULTADO_RECLAMO = 14`
- **THEN** la card muestra "4" y la línea de contexto "Mi trabajo activo"

### Requirement: Card "Agenda de hoy"
La card "Agenda de hoy" SHALL mostrar la cantidad de tickets abiertos del usuario logueado con
`TIENE_AGENDA_ACTIVA = 1` y `AGENDA_FECHA` cayendo en el día de hoy (mismo criterio de "hoy" ya usado
por `esFechaHoy` en `eventos/170421179-FORM_SCRIPTS.js`). Su línea de contexto SHALL mostrar "Próxima:
HH:MM hs" con la hora de la agenda más próxima de hoy entre esos tickets cuando haya al menos uno, o
"Sin agenda hoy" cuando no haya ninguno.

#### Scenario: Con agendas hoy
- **WHEN** el usuario logueado tiene 2 tickets con agenda activa hoy, a las 10:00 y a las 15:30
- **THEN** la card muestra "2" y la línea de contexto "Próxima: 10:00 hs"

#### Scenario: Sin agendas hoy
- **WHEN** el usuario logueado no tiene ningún ticket con agenda activa hoy
- **THEN** la card muestra "0" y la línea de contexto "Sin agenda hoy"

### Requirement: Card "Sin movimiento +7 días"
La card "Sin movimiento +7 días" SHALL mostrar la cantidad de tickets abiertos del usuario logueado
cuyo último hito en `DET_RECLAMOS_CLIENTES` tiene `FECHA_ORDEN < CURRENT_TIMESTAMP - 7` (mismo cálculo
de "sin movimiento" que ya usa `PROC_GET_CONTEO_BANDEJAS`), EXCLUYENDO los tickets cuyo último
`COD_RESULTADO_RECLAMO` está en `{8, 19, 17}` (el mismo conjunto que agrupa la bandeja "Esperando al
cliente" de `mis_tickets_interno/bandejas-de-trabajo`: resultados 8 y 19 bajo el estado "ESPERANDO SU
RESPUESTA", y 17 "ESPERANDO CONFIRMACIÓN DE CIERRE"). Su línea de contexto SHALL mostrar "El más
antiguo: N días" con la antigüedad en días del ticket más viejo de esta card cuando `N > 0`, o "Todo al
día" cuando la card esté en 0.

#### Scenario: Con tickets sin movimiento
- **WHEN** el usuario logueado tiene 3 tickets abiertos sin movimiento hace más de 7 días, ninguno
  esperando al cliente, y el más antiguo lleva 15 días
- **THEN** la card muestra "3" y la línea de contexto "El más antiguo: 15 días"

#### Scenario: Un ticket esperando al cliente no cuenta como sin movimiento
- **WHEN** un ticket del usuario logueado lleva 20 días sin movimiento pero su último resultado es
  `COD_RESULTADO_RECLAMO = 19` (ESPERANDO INFORMACIÓN DEL CLIENTE)
- **THEN** ese ticket no se cuenta en la card "Sin movimiento +7 días"

#### Scenario: Todo al día
- **WHEN** ningún ticket abierto del usuario logueado lleva más de 7 días sin movimiento (excluyendo los
  que esperan al cliente)
- **THEN** la card muestra "0" y la línea de contexto "Todo al día"

### Requirement: Card "Finalizados este mes"
La card "Finalizados este mes" SHALL mostrar la cantidad de tickets del usuario logueado cuyo último
`COD_RESULTADO_RECLAMO` está en `{5, 16}` (el mismo conjunto que agrupa la bandeja "Finalizados" de
cerrados en `mis_tickets_interno/bandejas-de-trabajo`) y cuyo `FECHA_ORDEN` de ese último hito cae en el
mes en curso. Su línea de contexto SHALL ser "Cerrados por mí".

#### Scenario: Render de la card Finalizados este mes
- **WHEN** el usuario logueado cerró 7 tickets este mes con último resultado `FINALIZADO OK (5)` o
  `FACTURADO (16)`
- **THEN** la card muestra "7" y la línea de contexto "Cerrados por mí"

### Requirement: Click en una card de Mis pendientes filtra la grilla
Al hacer click en una card de "Mis pendientes", la grilla SHALL filtrarse a los tickets de esa card
únicamente y la card SHALL quedar marcada como seleccionada (`bandejaMiaActiva`, estado independiente de
`bandejaActiva` de `mis_tickets_interno/bandejas-de-trabajo`). Un segundo click sobre la misma card
SHALL quitar el filtro y la marca de selección. La card "Finalizados este mes" SHALL mostrar sus
tickets en la grilla aunque el selector "Mostrar" esté en "Abiertos".

#### Scenario: Seleccionar y deseleccionar la card Agenda de hoy
- **WHEN** el operador hace click en la card "Agenda de hoy"
- **THEN** la grilla muestra solo los tickets del usuario logueado con agenda activa hoy, y la card
  queda marcada
- **WHEN** el operador hace click de nuevo en "Agenda de hoy"
- **THEN** la grilla vuelve a mostrar todos los tickets de "Mis pendientes" (sujeta a los demás filtros
  activos) y ninguna card queda marcada

#### Scenario: Finalizados este mes se ve con Mostrar en Abiertos
- **WHEN** el selector "Mostrar" está en "Abiertos" y el operador hace click en la card "Finalizados
  este mes"
- **THEN** la grilla muestra los tickets finalizados por el usuario logueado este mes, aunque sean
  tickets cerrados

### Requirement: Grilla de Mis pendientes sin card seleccionada
Sin ninguna card de "Mis pendientes" seleccionada, la grilla SHALL mostrar los tickets del usuario
logueado respetando el selector "Mostrar" (Abiertos/Cerrados) y el resto de los filtros activos (Nro,
Cliente, Más filtros), igual que hace hoy la grilla de "Bandejas del equipo".

#### Scenario: Grilla sin card seleccionada en Mis pendientes
- **WHEN** el operador activa la solapa "Mis pendientes" sin hacer click en ninguna card, con "Mostrar"
  en "Abiertos"
- **THEN** la grilla muestra todos los tickets abiertos del usuario logueado que pasan los demás filtros
  activos
