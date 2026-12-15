## Context

Ver `proposal.md` - Why. Investigación (tasks.md 1.1) encontró, además de los 6 procedures ya
relevados en `fl-pesificar-articulos-sepelio-uf` que invocan `PROC_COTIZAR_MONEDA`, 3 consumidores más
de ese mismo procedure sin relación con la pesificación de artículos: `PROC_BAJA_CONTRATOS_JK3`,
`PROC_SET_SEMI_NC_FACTURA_JK3` y `PROC_UPD_SEMI_NC_FACTURA_JK3`. `PROC_BAJA_CONTRATOS_JK3` ya tiene su
propia lógica de redondeo puntual:
```sql
SELECT P.MONTO_COTIZADO FROM PROC_COTIZAR_MONEDA(:TOTAL_IMPUTADO, :COD_MONEDA, :FECHA_MOVIMIENTO, 1) P
INTO :TOTAL_IMPUTADO;

IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES P WHERE P.PRECOMPILADOR = 'PRJ_VALLE_UNIDOS')) THEN
  TOTAL_IMPUTADO = ROUND(:TOTAL_IMPUTADO, 0);
```
Esto confirma dos cosas: (1) el nombre real del precompilador en `TABLA_PRECOMPILADORES` es
`PRJ_VALLE_UNIDOS` (no `PRJ_VALLES_UNIDOS`, como se asumió al abrir este change) y (2) el patrón ya
establecido en el código real es condicionar puntualmente en cada procedure, no centralizar en
`PROC_COTIZAR_MONEDA`.

## Goals / Non-Goals

**Goals:**
- Los 9 procedures de la pesificación de artículos de sepelio (`fl-pesificar-articulos-sepelio-uf`)
  redondean su monto pesificado/recotizado cuando el precompilador activo es `PRJ_VALLE_UNIDOS` o
  `PRJ_IVAN_MARTINEZ`.
- Cero impacto en cualquier otro consumidor de `PROC_COTIZAR_MONEDA` (`PROC_BAJA_CONTRATOS_JK3`,
  `PROC_SET_SEMI_NC_FACTURA_JK3`, `PROC_UPD_SEMI_NC_FACTURA_JK3`) y en cualquier proyecto distinto de
  esos dos.

**Non-Goals:**
- Centralizar el redondeo en un único lugar (`PROC_COTIZAR_MONEDA`) — descartado explícitamente: el
  desarrollador prefiere la condición de precompilador puntual en cada uno de los 9 procedures por el
  riesgo de afectar flujos no relevados (notas de crédito, baja de contratos). Significa mantener la
  misma condición duplicada en 9 lugares; aceptado como trade-off (ver Risks).
- Redondeo configurable por moneda (`MONEDAS.CANT_DECIMALES`) — `ROUND` a entero (0 decimales) fijo,
  igual que el patrón ya usado en `PROC_BAJA_CONTRATOS_JK3`.
- Tocar `PROC_COTIZAR_MONEDA`, `PROC_BAJA_CONTRATOS_JK3`, `PROC_SET_SEMI_NC_FACTURA_JK3` o
  `PROC_UPD_SEMI_NC_FACTURA_JK3`.
- Tocar `PROC_LLAMADA_A_SERVICIO_SEP` (no calcula cotización, solo copia valores ya resueltos).
- Cualquier cambio de UI/JS.

## Decisions

**D1 — Condición y `ROUND` puntual en cada uno de los 9 procedures, replicando el patrón de
`PROC_BAJA_CONTRATOS_JK3`.** Inmediatamente después de la línea que asigna el monto pesificado (ya sea
vía `PROC_COTIZAR_MONEDA` en los 6 procedures de alta/ajuste, o vía el cálculo manual en los 3 de
traslado/recotización):
```sql
IF (EXISTS(SELECT 1 FROM TABLA_PRECOMPILADORES T
           WHERE T.PRECOMPILADOR IN ('PRJ_VALLE_UNIDOS', 'PRJ_IVAN_MARTINEZ'))) THEN
BEGIN
  <variable_monto_pesificado> = ROUND(<variable_monto_pesificado>);
END
```
Alternativa descartada: centralizar en `PROC_COTIZAR_MONEDA` (ver Non-Goals) — el desarrollador
priorizó no arriesgar los 3 consumidores no relacionados por sobre el ahorro de mantener 9 condiciones
idénticas.

**D2 — Los 3 procedures de traslado/recotización SÍ migran a invocar `PROC_COTIZAR_MONEDA`** (revisado
tras aplicar la primera versión: el desarrollador pidió homogeneizar para que los 9 procedures
deleguen de la misma forma, en vez de que 6 llamen a `PROC_COTIZAR_MONEDA` y 3 calculen a mano).
Donde antes hacían `DATOS_MONEDA` + multiplicación inline para resolver el monto cotizado final, ahora
invocan `PROC_COTIZAR_MONEDA(:monto_extranjero_combinado, :cod_moneda, CURRENT_DATE, 1)`. El `ROUND`
condicionado por `TABLA_PRECOMPILADORES` sigue aplicándose igual, ahora sobre el resultado de esa
llamada. `V_COTIZACION_A_GRABAR` (lo que se persiste en la columna `COTIZACION`) sigue resolviéndose
con `DATOS_MONEDA` aparte, porque `PROC_COTIZAR_MONEDA` no la devuelve como output — solo el monto ya
cotizado.

**D3 — Alcance del `ROUND`: solo el monto cotizado, no la `COTIZACION` guardada.** Igual que en el
diseño anterior de este change: `COTIZACION` sigue siendo la tasa tal cual la devuelve `DATOS_MONEDA`,
sin redondeo — redondearla distorsionaría la trazabilidad (`MONTO / COTIZACION = monto original en
moneda extranjera`).

## Risks / Trade-offs

- [9 lugares con la misma condición de precompilador: un cambio futuro al criterio de redondeo (otro
  proyecto, otra condición) requiere tocar los 9] → Mitigación: aceptado explícitamente por el
  desarrollador como el costo de no arriesgar los 3 consumidores de `PROC_COTIZAR_MONEDA` no
  relacionados con esta pesificación. Si en el futuro se agregan más proyectos con esta misma regla,
  revisar si para ese momento centralizar ya es seguro (relevando los nuevos consumidores que hayan
  aparecido).
- [El nombre del precompilador `PRJ_VALLE_UNIDOS` surge de una única ocurrencia en código
  (`PROC_BAJA_CONTRATOS_JK3`), no de una fuente canónica (no existe en `TABLA_PRECOMPILADORES` de
  PLENITEST, que no tiene fila para este cliente)] → Mitigación: confirmado explícitamente por el
  desarrollador en esta sesión como el nombre correcto; igual, antes de aplicar en la base del cliente,
  re-confirmar contra su `TABLA_PRECOMPILADORES` real que la fila existe con ese nombre exacto (mismo
  criterio que la verificación de UF en `MONEDAS`/`DET_MONEDAS` del change anterior).

## Migration Plan

Los 9 procedures son independientes entre sí (cada uno aplica su propio `IF`, sin depender de ningún
otro de este change) — se pueden aplicar en cualquier orden. Rollback: los 9 son `CREATE OR ALTER`
sobre objetos existentes — estado previo ya extraído en `db-scripts/*/rollback/` (ver tasks.md).
