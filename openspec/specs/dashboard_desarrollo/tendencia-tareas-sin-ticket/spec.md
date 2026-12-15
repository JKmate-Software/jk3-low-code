# tendencia-tareas-sin-ticket Specification

## Purpose

Muestra, junto a los tickets cerrados y creados de los ultimos 7 dias, cuantas tareas de
desarrollador se cargaron sin ticket asociado por dia, para que el equipo detecte de un vistazo
trabajo interno no trazado a un reclamo de cliente.

## Requirements

### Requirement: Titulo del panel aclara que las series existentes son de tickets
El panel `PANEL_TENDENCIA_7D` de `abm/dashboardDesarrollo` SHALL mostrar como titulo "Tickets -
Cerrados vs. Creados - ultimos 7 dias" (o redaccion equivalente que dejen explicito que las series
"Cerrados"/"Creados" corresponden a tickets, no a tareas).

#### Scenario: Usuario abre el dashboard de desarrollo
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y el `FORM_ONLOAD` renderiza `PANEL_TENDENCIA_7D`
- **THEN** el titulo del panel (`PANEL_TENDENCIA_7D-TITLE`) incluye la palabra "Tickets" antes de
  "Cerrados vs. Creados - ultimos 7 dias"

### Requirement: Serie de tareas sin ticket en el grafico de tendencia
El grafico `cerradosVsCreadosChart` (creado en `iniciarGraficoTendencia7d()`) SHALL incluir una
tercera serie "Tareas sin ticket" con la cantidad de registros de `ASIGNACION_JK3` que tienen
`NRO_TICKET` nulo y `ES_DESCANSO = 0`, agrupados por dia de `FECHA_HORA_CREA`, para cada uno de los
ultimos 7 dias (mismo rango que ya usan las series "Cerrados"/"Creados").

#### Scenario: Hay tareas sin ticket cargadas en el rango de 7 dias
- **WHEN** existen registros de `ASIGNACION_JK3` con `NRO_TICKET IS NULL` y `ES_DESCANSO = 0`
  creados (`FECHA_HORA_CREA`) en alguno de los ultimos 7 dias
- **THEN** el procedure `PROC_GET_DASH_DES_TENDENCIA` devuelve, para esa fecha, la columna
  `CANTIDAD_TAREAS_SIN_TICKET` con la cantidad exacta de esos registros
- **AND** el grafico `cerradosVsCreadosChart` muestra esa cantidad en la barra correspondiente a esa
  fecha, en la serie "Tareas sin ticket"

#### Scenario: No hay tareas sin ticket cargadas en un dia del rango
- **WHEN** no existe ningun registro de `ASIGNACION_JK3` con `NRO_TICKET IS NULL` y
  `ES_DESCANSO = 0` creado en una fecha puntual dentro de los ultimos 7 dias
- **THEN** el procedure `PROC_GET_DASH_DES_TENDENCIA` devuelve `CANTIDAD_TAREAS_SIN_TICKET = 0` para
  esa fecha (no omite la fila)

### Requirement: Badge para mostrar/ocultar la serie de tareas sin ticket
El header de `PANEL_TENDENCIA_7D` SHALL mostrar un tercer badge "Tareas", con el mismo patron visual
e interactivo que los badges existentes "Cerrados"/"Creados", que alterna la visibilidad del tercer
dataset del grafico al hacer click.

#### Scenario: Usuario oculta la serie de tareas sin ticket
- **WHEN** el usuario hace click en el badge "Tareas" del header de `PANEL_TENDENCIA_7D` (invoca
  `toggleDataset(2, this)`) estando la serie visible
- **THEN** el dataset "Tareas sin ticket" del grafico `cerradosVsCreadosChart` se oculta
- **AND** el badge "Tareas" refleja visualmente el estado inactivo (mismo comportamiento que ya
  aplica `toggleDataset` para los indices 0 y 1)

#### Scenario: Usuario vuelve a mostrar la serie de tareas sin ticket
- **WHEN** el usuario hace click en el badge "Tareas" estando la serie oculta
- **THEN** el dataset "Tareas sin ticket" vuelve a mostrarse en el grafico
- **AND** el badge "Tareas" refleja visualmente el estado activo
