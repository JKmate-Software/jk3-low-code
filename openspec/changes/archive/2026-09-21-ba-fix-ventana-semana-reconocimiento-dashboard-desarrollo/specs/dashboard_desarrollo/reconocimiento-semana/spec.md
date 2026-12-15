## Purpose

Que el bloque "Reconocimiento de la semana" de `abm/dashboardDesarrollo` (banner
`HTMLBOX_RECONOCIMIENTO_SEMANA`) evalúe "Mejor Desarrollador" y "Destrabó el más viejo" sobre la semana
calendario actual (lunes a domingo), no sobre una ventana móvil de los últimos 7 días, y que el copy de
"sin datos" del sub-bloque "Destrabó el más viejo" refleje ese período.

## ADDED Requirements

### Requirement: El período de reconocimiento es la semana calendario actual

`PROC_GET_DASH_DES_RECONOC` SHALL calcular el período evaluado por "Mejor Desarrollador" y "Destrabó
el más viejo" como la semana calendario en curso -- desde el lunes hasta el domingo de la semana en la
que cae `CURRENT_DATE` -- en lugar de una ventana móvil de los últimos 7 días
(`CURRENT_DATE - 7` a `CURRENT_DATE`). `PERIODO_DESDE`/`PERIODO_HASTA` SHALL reflejar ese lunes y ese
domingo.

#### Scenario: Un lunes recién arrancado, el período no arrastra la semana anterior

- **WHEN** `CURRENT_DATE` es un lunes y `PROC_GET_DASH_DES_RECONOC` calcula el período
- **THEN** `PERIODO_DESDE` es ese mismo lunes y `PERIODO_HASTA` es el domingo de esa semana, y
  `MEJOR_DEV_*`/`TICKET_VIEJO_*` solo consideran datos de ese lunes en adelante (por ejemplo: tareas
  cerradas/tickets cerrados de días anteriores, aunque hayan caído dentro de los últimos 7 días de la
  ventana vieja, no se cuentan)

#### Scenario: Un miércoles, el período cubre lo transcurrido de la semana calendario, no 7 días hacia atrás

- **WHEN** `CURRENT_DATE` es un miércoles y `PROC_GET_DASH_DES_RECONOC` calcula el período
- **THEN** `MEJOR_DEV_*`/`TICKET_VIEJO_*` consideran datos desde el lunes de esa semana hasta hoy (3
  días), no desde 7 días atrás (lo que hubiera incluido días de la semana calendario anterior)

## MODIFIED Requirements

### Requirement: Los 3 sub-bloques de reconocimiento muestran datos reales

El bloque `HTMLBOX_RECONOCIMIENTO_SEMANA` SHALL mostrar datos reales, no vacíos ni placeholders, para
sus 3 sub-bloques: "Mejor Desarrollador" (`MEJOR_DEV_*`), "Destrabó el más viejo" (`TICKET_VIEJO_*`) y
"Racha sin reaperturas" (`RACHA_DIAS_SIN_REAPERTURAS`), cuando existan datos reales que lo justifiquen
en la semana calendario actual.

#### Scenario: Los 3 sub-bloques quedan pintados con datos reales

- **WHEN** `pintarReconocimientoSemana` recibe la respuesta de `PROC_GET_DASH_DES_RECONOC` con datos
  reales de la semana calendario actual
- **THEN** los 3 sub-bloques ("Mejor Desarrollador", "Destrabó el más viejo", "Racha sin
  reaperturas") muestran esos valores, sin quedar ninguno vacío o con el placeholder del mockup

#### Scenario: Sin ticket que matchee el criterio de "destrabó el más viejo" en el período

- **WHEN** no existe ningún ticket cerrado en la semana calendario actual que cumpla el criterio de
  `TICKET_VIEJO_*` (no hay backlog viejo destrabado en lo que va de la semana)
- **THEN** el sub-bloque "Destrabó el más viejo" muestra un estado explícito de "sin datos en la
  semana" (no "en los últimos 7 días") en vez de quedar en blanco o mostrar un valor incorrecto
