# variacion-tarjetas-resumen-hoy Specification

## Purpose

Define el color y la dirección de la flecha de variación ("X vs. ayer") de cada una de las 3
tarjetas del bloque "resumen de hoy" de `abm/dashboardDesarrollo`, según si un valor de hoy mayor
que el de ayer es una mejora o un empeoramiento para esa tarjeta puntual.

## Requirements

### Requirement: Dirección y color de la flecha según si más que ayer es mejora o empeora
`pintarVariacionStat()` SHALL pintar la flecha de variación de cada tarjeta del "resumen de hoy"
según si, para esa tarjeta, un valor de hoy mayor que el de ayer representa una mejora o un
empeoramiento:

- Para `#stat-tickets-cerrados-variacion` (alimentada por `TICKETS_CERRADOS_HOY`/
  `TICKETS_CERRADOS_AYER`) y `#stat-tareas-cerradas-variacion` (alimentada por
  `TAREAS_CERRADAS_HOY`/`TAREAS_CERRADAS_AYER`), un valor de hoy mayor que el de ayer es una mejora:
  flecha hacia arriba (`icon-trending-up`) en verde (`text-success`). Un valor de hoy menor es un
  empeoramiento: flecha hacia abajo (`icon-trending-down`) en rojo (`text-danger`).
- Para `#stat-tickets-creados-variacion` (alimentada por `TICKETS_CREADOS_HOY`/
  `TICKETS_CREADOS_AYER`), es al revés: un valor de hoy mayor que el de ayer es un empeoramiento
  (entran más tickets de los que salen) -- flecha hacia arriba (`icon-trending-up`) en rojo
  (`text-danger`). Un valor de hoy menor es una mejora -- flecha hacia abajo
  (`icon-trending-down`) en verde (`text-success`).

#### Scenario: Tickets Cerrados Hoy con menos cierres que ayer
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CERRADOS_HOY=10` y
  `TICKETS_CERRADOS_AYER=16`
- **THEN** `#stat-tickets-cerrados-variacion` muestra el ícono `icon-trending-down` con la clase
  `text-danger`

#### Scenario: Tickets Cerrados Hoy con más cierres que ayer
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CERRADOS_HOY` mayor que
  `TICKETS_CERRADOS_AYER`
- **THEN** `#stat-tickets-cerrados-variacion` muestra el ícono `icon-trending-up` con la clase
  `text-success`

#### Scenario: Tareas Cerradas Hoy sigue el mismo criterio que Tickets Cerrados Hoy
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TAREAS_CERRADAS_HOY` menor que
  `TAREAS_CERRADAS_AYER`
- **THEN** `#stat-tareas-cerradas-variacion` muestra el ícono `icon-trending-down` con la clase
  `text-danger`

#### Scenario: Tickets Creados Hoy con más creados que ayer es un empeoramiento
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CREADOS_HOY=7` y
  `TICKETS_CREADOS_AYER=6`
- **THEN** `#stat-tickets-creados-variacion` muestra el ícono `icon-trending-up` con la clase
  `text-danger`

#### Scenario: Tickets Creados Hoy con menos creados que ayer es una mejora
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CREADOS_HOY` menor que
  `TICKETS_CREADOS_AYER`
- **THEN** `#stat-tickets-creados-variacion` muestra el ícono `icon-trending-down` con la clase
  `text-success`

### Requirement: Igualdad muestra símbolo neutro sin flecha
Cuando el valor de hoy es igual al de ayer, `pintarVariacionStat()` SHALL mostrar el símbolo "="
en lugar de cualquier ícono de flecha, sin aplicar las clases `text-success` ni `text-danger`, para
las 3 tarjetas del "resumen de hoy" (`#stat-tickets-cerrados-variacion`,
`#stat-tareas-cerradas-variacion`, `#stat-tickets-creados-variacion`).

#### Scenario: Tickets Cerrados Hoy igual a ayer
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CERRADOS_HOY` igual a
  `TICKETS_CERRADOS_AYER`
- **THEN** `#stat-tickets-cerrados-variacion` muestra el símbolo "=" y no muestra ningún ícono
  `icon-trending-up`/`icon-trending-down` ni las clases `text-success`/`text-danger`

#### Scenario: Tickets Creados Hoy igual a ayer
- **WHEN** `PROC_GET_DASH_DES_RESUMEN` devuelve `TICKETS_CREADOS_HOY` igual a
  `TICKETS_CREADOS_AYER`
- **THEN** `#stat-tickets-creados-variacion` muestra el símbolo "=" y no muestra ningún ícono
  `icon-trending-up`/`icon-trending-down` ni las clases `text-success`/`text-danger`
