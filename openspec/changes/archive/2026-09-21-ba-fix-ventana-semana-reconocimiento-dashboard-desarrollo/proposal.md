**Tarea JKmate:** #6057 -- Corregir cálculo de reconocimiento en dashboard de desarrollo: usar semana actual (lunes a domingo)

## Why

El bloque "Reconocimiento de la semana" (`HTMLBOX_RECONOCIMIENTO_SEMANA`) de `abm/dashboardDesarrollo`
calcula "Mejor Desarrollador" y "Destrabó el más viejo" con una ventana móvil de los últimos 7 días
(`V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE)`, dentro de `PROC_GET_DASH_DES_RECONOC`) en vez de la
semana calendario actual (lunes a domingo). Eso hace que "la semana" mostrada al usuario no coincida
con lo que intuitivamente significa "esta semana" -- un lunes a la mañana el bloque todavía arrastra
días de la semana calendario anterior en lugar de arrancar en blanco.

**Nota de historial (2026-09-21):** este change pasó primero por `PROC_GET_DASH_DES_TENDENCIA` (panel
"Cerrados vs. Creados") -- se aplicó y se verificó funcionando (tasks 1-3 de `tasks.md`), pero se
revirtió a pedido del desarrollador
(`db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_TENDENCIA_revertir_ventana_movil.sql`)
tras releer la tarea JKmate #6057 y su comentario del 2026-09-21 10:02 (YLUDUENA): el alcance real es
el bloque de Reconocimiento (`PROC_GET_DASH_DES_RECONOC`), no el de Tendencia. El fix de
`PROC_GET_DASH_DES_TENDENCIA` queda descartado, no pendiente -- no hay ningún change hermano que lo
retome salvo que se decida reabrirlo a futuro.

## What Changes

- Cambiar el cálculo del período en `PROC_GET_DASH_DES_RECONOC` de una ventana móvil de 7 días
  (`V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE)`) a la semana calendario actual en curso (`V_LUNES` hasta
  `V_LUNES + 6`), aplicado a las dos sub-queries acotadas por fecha: `MEJOR_DEV_*`
  (`H.HORARIO_FIN >= V_LUNES`) y `TICKET_VIEJO_*` (`D.FECHA_ORDEN >= V_LUNES`).
- `PERIODO_DESDE`/`PERIODO_HASTA` (mostrados en el label "D al D de MES" vía
  `formatearPeriodoReconocimiento`) pasan a ser el lunes y el domingo de la semana calendario, en vez
  de "hace 7 días" / "hoy".
- `RACHA_DIAS_SIN_REAPERTURAS` queda sin cambios (hardcodeada en `-1`, fix de performance del change
  hermano `ba-fix-dashboard-desarrollo-reconocimiento-semana` #6049) -- no depende de `V_DESDE`.
- Actualizar el copy hardcodeado del estado "sin datos" del sub-bloque "Destrabó el más viejo"
  (`pintarReconocimientoSemana`, `eventos/170421184-FORM_SCRIPTS.js` línea 61: `"Ningún ticket cerrado
  en los últimos 7 días."`) para que diga "semana" en vez de "últimos 7 días" -- con el nuevo cálculo
  ese texto queda desactualizado y, además, engañoso en casos como un lunes recién arrancado (el
  período real evaluado es solo el día de hoy, no una ventana de 7 días hacia atrás).

## Capabilities

### Modified Capabilities
- `dashboard_desarrollo/reconocimiento-semana`: el período evaluado por "Mejor Desarrollador" y
  "Destrabó el más viejo" es la semana calendario actual (lunes a domingo), no una ventana móvil de 7
  días; el copy de "sin datos" del sub-bloque "Destrabó el más viejo" refleja ese período ("semana"),
  no "últimos 7 días".

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421184-dashboardDesarrollo/` --
  `eventos/170421184-FORM_SCRIPTS.js` (`pintarReconocimientoSemana`, línea 61: edición directa del
  evento ya existente, ver regla del repo -- no hace falta `crear_evento_*`) para corregir el copy de
  "sin datos" de "últimos 7 días" a "semana". El resto de la función (formateo de `PERIODO_DESDE`/
  `PERIODO_HASTA`, pintado de los 3 sub-bloques) no necesita cambios -- no calcula fechas, solo pinta lo
  que recibe. `compilar_y_previsualizar` después del cambio de JS.
- **Cambios de BD**: `ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` -- el script va en
  `db-scripts/dashboardDesarrollo/pendientes/`, no se ejecuta directo. Parte del contenido vigente en
  `db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_RECONOC_racha_en_duro.sql`
  (última versión aplicada) -- mantiene `RACHA_DIAS_SIN_REAPERTURAS` hardcodeada en `-1` sin tocar.
- **Impacto en consumidores existentes**: único consumidor `abm/dashboardDesarrollo` / `FORM_ONLOAD`
  (confirmado con `JKMT_DONDE_SE_USA` en el change hermano #6049). **Riesgo: bajo** -- misma firma de
  parámetros y campos de resultado, cambia solo el rango de fechas evaluado.
- **Dependencias**: sin cambios -- el webservice ya está linkeado a `abm/dashboardDesarrollo`.
