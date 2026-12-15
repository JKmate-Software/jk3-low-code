## Context

Ver `proposal.md` -- Why y What Changes (nota "Nota de historial 2026-09-21"). `PROC_GET_DASH_DES_RECONOC`
(Firebird), post fix de performance del change hermano `ba-fix-dashboard-desarrollo-reconocimiento-semana`
(#6049, ver `db-scripts/dashboardDesarrollo/aplicados/20260921-PROC_GET_DASH_DES_RECONOC_racha_en_duro.sql`),
calcula:

```sql
V_DESDE = DATEADD(-7 DAY TO CURRENT_DATE);
PERIODO_DESDE = CAST(V_DESDE AS DATE);
PERIODO_HASTA = CURRENT_DATE;
```

y usa `V_DESDE` para acotar dos de las tres sub-queries:
- `MEJOR_DEV_*`: `H.HORARIO_FIN >= :V_DESDE` (horarios de desarrolladores con `PORCENTAJE_FIN = 100`).
- `TICKET_VIEJO_*`: `D.FECHA_ORDEN >= :V_DESDE` (tickets cerrados, tomando el más viejo por
  `R.FECHA_HORA`).

`RACHA_DIAS_SIN_REAPERTURAS` está hardcodeada en `-1` (ver comentario de cabecera del script aplicado)
-- no usa `V_DESDE` ni ningún filtro de fecha, así que este change no la toca.

Consumido por `pintarReconocimientoSemana` (`eventos/170421184-FORM_SCRIPTS.js`, líneas 42-70), que
solo pinta los campos recibidos (`formatearPeriodoReconocimiento(PERIODO_DESDE, PERIODO_HASTA)` para el
label del período, `if (dato !== -1) {...}` por sub-bloque) -- no calcula fechas. La única excepción es
el copy hardcodeado de la línea 61 ("Ningún ticket cerrado en los últimos 7 días.") para el estado "sin
datos" de "Destrabó el más viejo", que sí asume el período viejo.

## Goals / Non-Goals

**Goals:**
- Que `V_DESDE` (renombrado `V_LUNES`) sea el lunes de la semana calendario en la que cae
  `CURRENT_DATE`, y que `MEJOR_DEV_*`/`TICKET_VIEJO_*` se acoten por ese valor en vez de la ventana
  móvil de 7 días.
- Que `PERIODO_DESDE`/`PERIODO_HASTA` reflejen el lunes y el domingo de esa semana (no "hace 7 días" /
  "hoy"), consistente con lo que ya se verificó (y revirtió) para `PROC_GET_DASH_DES_TENDENCIA`.
- Que el copy de "sin datos" de "Destrabó el más viejo" diga "semana" en vez de "últimos 7 días",
  reflejando el nuevo período evaluado.

**Non-Goals:**
- No se toca `RACHA_DIAS_SIN_REAPERTURAS` (hardcodeada en `-1`) -- no depende de `V_DESDE`, y su fix
  de performance (change #6049) es independiente de este.
- No se reabre el split `PROC_GET_DASH_DES_RECONOC_NUM`/`_TXT` -- ya abandonado y confirmado que la
  mezcla de tipos no era la causa de la demora original (ver `design.md` del change #6049, sección
  "Hipótesis CONFIRMADA").
- No se toca `PROC_GET_DASH_DES_TENDENCIA` -- el fix aplicado ahí para este change fue revertido a
  pedido del desarrollador; queda fuera de alcance (ver `proposal.md`, nota de historial).

## Decisions

**Cálculo del lunes de la semana actual en Firebird**: mismo patrón ya usado y validado en producción
(antes de revertirse) para `PROC_GET_DASH_DES_TENDENCIA` -- `EXTRACT(WEEKDAY FROM CURRENT_DATE)`
devuelve `0` para domingo, `1` para lunes, ..., `6` para sábado. El offset en días desde `CURRENT_DATE`
hasta el lunes de esa semana es `MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7)` -- en Firebird `MOD` es
una función (`MOD(x, y)`), no un operador infijo:

```sql
DECLARE VARIABLE V_LUNES DATE;
DECLARE VARIABLE V_DEV_COD INTEGER;
BEGIN
  V_LUNES = CURRENT_DATE - MOD(EXTRACT(WEEKDAY FROM CURRENT_DATE) + 6, 7);
  PERIODO_DESDE = V_LUNES;
  PERIODO_HASTA = CAST(DATEADD(6 DAY TO V_LUNES) AS DATE);

  -- MEJOR_DEV_*: reemplazar H.HORARIO_FIN >= :V_DESDE por H.HORARIO_FIN >= :V_LUNES
  -- TICKET_VIEJO_*: reemplazar D.FECHA_ORDEN >= :V_DESDE por D.FECHA_ORDEN >= :V_LUNES
  -- RACHA_DIAS_SIN_REAPERTURAS = -1; -- sin cambios

  SUSPEND;
END
```

Sin cambios en el resto del cuerpo del procedure (mismos JOINs, mismo `NOT EXISTS`/`PLAN` de
`TICKET_VIEJO_*`, mismo `COALESCE` de sentinelas).

Verificación de la fórmula (igual que la ya hecha para `PROC_GET_DASH_DES_TENDENCIA`): domingo
(`WEEKDAY=0`) -> offset `6` (retrocede al lunes de esa misma semana calendario); lunes (`WEEKDAY=1`) ->
offset `0` (el lunes es él mismo); sábado (`WEEKDAY=6`) -> offset `5`.

**Copy del estado "sin datos" (línea 61 de `FORM_SCRIPTS.js`)**: cambiar
`"Ningún ticket cerrado en los últimos 7 días."` a `"Ningún ticket cerrado esta semana."` (o
equivalente) -- ajuste puntual de texto, sin tocar el resto de `pintarReconocimientoSemana`. A
diferencia del panel de Tendencia (donde el título del gráfico es un elemento visual más grande y su
ajuste quedó como pregunta abierta para la verificación manual), acá el texto es un mensaje de estado
puntual y el cambio es inequívoco: no hay razón para no aplicarlo directamente.

## Risks / Trade-offs

- **[Riesgo] Un lunes recién arrancado, ambos sub-bloques (`MEJOR_DEV_*` y `TICKET_VIEJO_*`) pueden
  quedar en `-1` ("sin datos")** porque el período recién empezó y todavía no hay ninguna tarea
  cerrada ni ticket cerrado esa semana → Mitigación: comportamiento esperado, no un bug -- ya
  contemplado por la spec sincronizada `dashboard_desarrollo/reconocimiento-semana` (escenario "Sin
  ticket que matchee el criterio... en el período"); mismo trade-off ya aceptado para
  `PROC_GET_DASH_DES_TENDENCIA`.
- **[Riesgo] El copy hardcodeado de "sin datos" queda desactualizado si no se corrige** ("últimos 7
  días" cuando el período real ahora es "esta semana", potencialmente 1 solo día un lunes) →
  Mitigación: se corrige como parte de este mismo change (ver Decisions), no queda como pregunta
  abierta.

## Migration Plan

Sin migración de datos. Cambio de lógica pura en un stored procedure ya existente -- se aplica vía
`ALTER PROCEDURE` (script en `db-scripts/dashboardDesarrollo/pendientes/`, confirmación explícita del
desarrollador antes de aplicar, ver `tasks.md`), más una edición directa de un evento de JS ya existente
(no requiere confirmación de BD, pero sí `compilar_y_previsualizar` después). Sin rollback especial más
allá de revertir el `ALTER PROCEDURE` y el cambio de línea de JS si hiciera falta.

## Open Questions

(ninguna -- a diferencia de la versión anterior de este documento (targeteada a `PROC_GET_DASH_DES_TENDENCIA`),
acá no queda ningún copy hardcodeado sin resolver: el único texto que dependía del período viejo
(línea 61 de `FORM_SCRIPTS.js`) ya se define como task de este change, ver `tasks.md`)
