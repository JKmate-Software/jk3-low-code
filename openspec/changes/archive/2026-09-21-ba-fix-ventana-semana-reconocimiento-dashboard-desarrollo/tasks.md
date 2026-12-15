## 1. Script del fix (SP)

- [x] 1.1 Escribir el `ALTER PROCEDURE PROC_GET_DASH_DES_RECONOC` en
      `db-scripts/dashboardDesarrollo/pendientes/PROC_GET_DASH_DES_RECONOC_semana_calendario.sql`,
      partiendo del contenido vigente en
      `db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_RECONOC_racha_en_duro.sql`
      (última versión aplicada). Reemplazar `V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE)` por el cálculo
      de `V_LUNES` (semana calendario actual, ver `design.md` -- Decisions) y actualizar
      `PERIODO_DESDE`/`PERIODO_HASTA` para que sean `V_LUNES` y `V_LUNES + 6`. Reemplazar las dos
      referencias a `V_DESDE` dentro de las sub-queries de `MEJOR_DEV_*` (`H.HORARIO_FIN >= :V_DESDE`)
      y `TICKET_VIEJO_*` (`D.FECHA_ORDEN >= :V_DESDE`) por `V_LUNES`. Mantener sin cambios el resto del
      procedure: mismos JOINs, mismo `NOT EXISTS`/`PLAN` de `TICKET_VIEJO_*`, mismos `COALESCE` de
      sentinelas, y `RACHA_DIAS_SIN_REAPERTURAS = -1` (hardcodeada, sin tocar).

## 2. Aplicación del script (requiere confirmación explícita del desarrollador)

- [x] 2.1 Mostrarle al desarrollador el contenido del script (1.1) y pedir confirmación explícita
      antes de aplicar -- nunca ejecutar `ALTER PROCEDURE` sin esa confirmación (regla dura de
      `CLAUDE.md`, sección "Seguridad de datos").
- [x] 2.2 Con la confirmación, aplicar el script vía `query_database` (o esperar a que el desarrollador
      lo corra manualmente) y, una vez aplicado, mover el archivo de
      `db-scripts/dashboardDesarrollo/pendientes/` a `db-scripts/dashboardDesarrollo/aplicados/` con
      prefijo `AAAAMMDD-` (fecha de aplicación).

## 3. Verificación del cálculo con datos reales

- [x] 3.1 Correr `SELECT * FROM PROC_GET_DASH_DES_RECONOC(0)` vía `query_database` tras aplicar el fix,
      y confirmar manualmente que `PERIODO_DESDE` es el lunes de la semana calendario en la que cae la
      fecha actual y `PERIODO_HASTA` es el domingo de esa misma semana (comparar contra `CURRENT_DATE`
      calculado aparte, ej. `SELECT CURRENT_DATE, EXTRACT(WEEKDAY FROM CURRENT_DATE) FROM RDB$DATABASE`).
- [x] 3.2 Verificar con datos reales que `MEJOR_DEV_*`/`TICKET_VIEJO_*` solo cuentan tareas/tickets
      cerrados desde `PERIODO_DESDE` en adelante -- comparar contra lo que hubiera traído la ventana
      vieja de 7 días (ej. corriendo la sub-query de `TICKET_VIEJO_*` con `D.FECHA_ORDEN >= CURRENT_DATE
      - 7` vs. `D.FECHA_ORDEN >= :PERIODO_DESDE` y confirmar que la nueva versión no trae filas de antes
      del lunes). Documentar en el resumen de esta task qué día de la semana era al verificar.
- [x] 3.3 Si en el momento de la verificación `TICKET_VIEJO_COD_RECLAMO` da `-1` (sin datos en la
      semana), confirmarlo corriendo la sub-query sin `FIRST 1` acotada a `PERIODO_DESDE` -- 0 filas
      esperadas si de verdad no hay ningún ticket cerrado en la semana en curso (no un bug de la query).

## 4. Copy del estado "sin datos" (JS de evento ya existente)

- [x] 4.1 Editar `eventos/170421184-FORM_SCRIPTS.js`, línea 61 de `pintarReconocimientoSemana`:
      reemplazar `"Ningún ticket cerrado en los últimos 7 días."` por
      `"Ningún ticket cerrado esta semana."` (o equivalente que diga "semana" en vez de "últimos 7
      días") -- edición directa del evento ya existente, no requiere `crear_evento_*`.
- [x] 4.2 `compilar_y_previsualizar` después del cambio de 4.1 y confirmar `exitoso: true` antes de
      dar la task por terminada.

## 5. Verificación final

- [x] 5.1 Verificación manual: abrir `abm/dashboardDesarrollo` en la instancia y confirmar que el
      bloque "Reconocimiento de la semana" muestra el período de la semana calendario actual (label "D
      al D de MES") y que, si "Destrabó el más viejo" no tiene datos, el texto dice "esta semana" (no
      "últimos 7 días").
- [x] 5.2 Testing automatizado (Playwright): actualizar/agregar en `playwright/specs/dashboardDesarrollo.spec.js`
      un caso que valide que el período mostrado por el bloque de Reconocimiento corresponde a la
      semana calendario actual (lunes a domingo) -- comparando contra el lunes de la semana en curso
      calculado en el propio test -- y, si el estado del test lo permite, que el copy de "sin datos" de
      "Destrabó el más viejo" no contiene "7 días".
