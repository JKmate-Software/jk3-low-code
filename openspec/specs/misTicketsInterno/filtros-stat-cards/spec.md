# filtros-stat-cards Specification

## Purpose

Define el filtrado y el marcado de badges que disparan las stat-cards "Sin movimiento", "Por
agendar" y "Nuevos" de `abm/misTicketsInterno`, de forma que el conteo mostrado en cada card
coincida siempre con las filas que efectivamente trae la grilla.

## Requirements

### Requirement: Stat-card "Sin movimiento" incluye tickets con presupuesto pendiente
Al clickear la stat-card `#stat-sin-movimiento` del formulario `abm/misTicketsInterno`, el sistema
SHALL activar, además de los estados de `ESTADOS_BADGE_DEFAULT` con corte de 7 días
(`fechaHasta` = hoy - 7 días), el filtro `presupuestoPendienteActivo=true`, de modo que la grilla
`GRID_MISTICKETS` muestre la unión (OR) de ambos criterios: tickets cuyo `ESTADO` está en
`ESTADOS_BADGE_DEFAULT` sin actividad en los últimos 7 días, y tickets con
`TIENE_PRESUPUESTO_PENDIENTE=1` sin importar su `ESTADO` ni antigüedad.

#### Scenario: Ticket con presupuesto pendiente fuera de los estados default
- **WHEN** un ticket tiene `TIENE_PRESUPUESTO_PENDIENTE=1` y su `ESTADO` no pertenece a
  `ESTADOS_BADGE_DEFAULT`
- **THEN** clickear `#stat-sin-movimiento` incluye igual ese ticket en `GRID_MISTICKETS`, y el badge
  "Presupuesto pendiente" (`#badge-presupuesto-pendiente`) queda marcado como activo

#### Scenario: Toggle vuelve al estado por defecto
- **WHEN** el usuario clickea `#stat-sin-movimiento` estando ya activa
- **THEN** el sistema desactiva tanto los estados de `ESTADOS_BADGE_DEFAULT` como
  `presupuestoPendienteActivo`, volviendo la grilla al filtro por defecto del formulario

### Requirement: Stat-card "Por agendar" filtra por estado de presupuesto aprobado
El filtro `pasaPorAgendar` dentro de `cargarTickets()` SHALL aceptar un ticket cuando su
`ESTADO = "PRESUPUESTO APROBADO"` **o** `TIENE_PRESUPUESTO_APROBADO=1` (unión de ambas
condiciones), en vez de depender únicamente del flag `TIENE_PRESUPUESTO_APROBADO`.

#### Scenario: Ticket con ESTADO aprobado pero sin el flag
- **WHEN** un ticket tiene `ESTADO="PRESUPUESTO APROBADO"` y `TIENE_PRESUPUESTO_APROBADO` distinto de
  `1`
- **THEN** clickear `#stat-por-agendar` incluye igual ese ticket en `GRID_MISTICKETS`, siempre que
  además cumpla el requisito de "Stat-card 'Por agendar' excluye tickets con cualquier agenda
  cargada"

### Requirement: Stat-card "Por agendar" excluye tickets con cualquier agenda cargada
El filtro `pasaPorAgendar` SHALL excluir todo ticket que tenga alguna agenda cargada (vencida o
vigente), usando como criterio que exista una fecha de agenda (`AGENDA_FECHA` no nula/vacía) para
ese ticket — no solo `TIENE_AGENDA_ACTIVA=1` (que solo refleja agenda vigente). El número mostrado en
`#stat-por-agendar` SHALL coincidir siempre con la cantidad de filas que trae `GRID_MISTICKETS` al
tener esa card activa.

#### Scenario: Ticket con agenda vencida queda excluido
- **WHEN** un ticket cumple la condición de estado/flag de "Por agendar" pero tiene una agenda
  cargada cuya `AGENDA_FECHA` ya pasó (vencida, `TIENE_AGENDA_ACTIVA=0`)
- **THEN** clickear `#stat-por-agendar` NO incluye ese ticket en `GRID_MISTICKETS`

#### Scenario: Ticket sin ninguna agenda queda incluido
- **WHEN** un ticket cumple la condición de estado/flag de "Por agendar" y no tiene ninguna fila de
  agenda asociada (`AGENDA_FECHA` nula/vacía)
- **THEN** clickear `#stat-por-agendar` incluye ese ticket en `GRID_MISTICKETS`, y el número de la
  card coincide con la cantidad de filas devueltas

### Requirement: Stat-card "Nuevos" marca el badge de presupuesto pendiente
Al clickear la stat-card `#stat-nuevos`, el sistema SHALL marcar como activo el badge "Presupuesto
pendiente" (`#badge-presupuesto-pendiente`), sin alterar el resto de su comportamiento ya existente
(activar los 8 `ESTADOS_TODOS` y filtrar por fecha de creación de los últimos 7 días).

#### Scenario: Badge de presupuesto pendiente queda visualmente marcado
- **WHEN** el usuario clickea `#stat-nuevos`
- **THEN** `#badge-presupuesto-pendiente` queda marcado como activo, y la grilla sigue mostrando los
  tickets creados en los últimos 7 días en cualquiera de los 8 estados, sin cambios respecto al
  comportamiento previo
