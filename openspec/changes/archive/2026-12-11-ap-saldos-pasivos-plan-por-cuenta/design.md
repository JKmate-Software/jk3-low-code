# Design

## Context

Ver proposal.md (Why). `PRV_GET_SALDOS_PASIVOS_CORTE` tiene un solo `FOR SELECT` sobre `MOVIMIENTOS_FONDOS`,
`TIPOS_COMPROBANTES`, `DET_MOVIMIENTOS_FONDOS`, `CUENTAS_FONDOS` y `EMPRESAS`, con una subconsulta correlacionada
sobre `PAGOS_PASIVOS` y `ORDER BY M.FECHA, C.DESCRIPCION, M.COD_MOVIMIENTO_FONDO, D.ITEM`. El privado lo llaman
`PROC_LIST_SALDOS_PASIVOS_CORTE` (dos veces: totales y filas) y `PROC_LIST_MAYOR_PASIVOS_CORTE`.

Mediciones en plenitud-prod (solo lectura, 2026-12-11; 01/01/2026-31/10/2026, corte 31/10/2026):

| Variante del cursor | Tiempo |
|---|---|
| Actual (optimizador) | 10,0 s |
| Actual sin `ORDER BY` | 10,0 s (el orden cuesta ~0,2 s) |
| Sin índice de fecha (`M.FECHA + 0`), optimizador libre | 10,8-13,0 s |
| `PLAN` forzado por `IDX_MOVIMIENTOS_FONDOS_FECHA` | 10,1 s |
| `PLAN` por cuentas (este change), con subconsulta y `ORDER BY` | 4,6-5,3 s |

Volúmenes: 332.649 movimientos en el rango, 20 cuentas con `GENERA_PAGO_PASIVO = 1`, 56.614 renglones de esas
cuentas en toda la historia, 12.350 pasivos devueltos. El conteo y la suma de `HABER` con el `PLAN` coinciden
con los del plan actual (12.350 / 9.681.112.913,64).

## Goals / Non-Goals

**Goals:**
- Que el cursor del privado recorra los renglones de las cuentas de pasivo, no todos los movimientos del período.

**Non-Goals:**
- Sacar la doble pasada de `PROC_LIST_SALDOS_PASIVOS_CORTE` (decisión del desarrollador: queda para más
  adelante si hace falta; requiere tocar el formulario o una GTT).
- Optimizar `PRV_GET_NETEO_PASIVO_MOV`, la subconsulta de `PAGOS_PASIVOS` ni la búsqueda del tercero.
- Crear índices nuevos.

## Decisions

**D1. `PLAN` explícito en el `FOR SELECT`, con el `FROM` reordenado.**
`PLAN SORT (JOIN (JOIN (C NATURAL, D INDEX (FK_DET_MOVIMIENTOS_FONDOS2), M INDEX (PK_MOVIMIENTOS_FONDOS),
T INDEX (PK_TIPOS_COMPROBANTES)), E INDEX (PK_EMPRESAS)))`. El `FROM` arranca por `CUENTAS_FONDOS` para que
el texto se lea en el mismo orden que el plan. La subconsulta de `PAGOS_PASIVOS` no lleva `PLAN`: ya usa
`FK_PAGOS_PASIVOS` y `PK_MOVIMIENTOS_FONDOS`.
- *Alternativa:* anular el índice de fecha (`M.FECHA + 0`) y dejar elegir al optimizador. Descartada: medido,
  empeora (10,8-13 s); Firebird 3 sigue sin arrancar por las cuentas.
- *Alternativa:* `FOR` anidado (cursor de cuentas y, por cada una, el `SELECT` de sus renglones). Descartada:
  obliga a ordenar por cuenta y rompe el `ORDER BY` por fecha que pide el spec (habría que materializar).

**D2. `C NATURAL`.** `CUENTAS_FONDOS` es chica (20 cuentas de pasivo); recorrerla entera cuesta nada y vale
igual cuando viene `P_COD_CUENTA` (el filtro `D.COD_CUENTA = COALESCE(...)` se evalúa al traer `D`).

**D3. Excel detallado sin saldo: se quita `SALDO` de la salida de `PROC_LIST_MAYOR_PASIVOS_CORTE`.**
`exportarExcelMayor()` exporta el dataset completo del webservice (`SELECT *`), así que sacar la columna del SP
alcanza para sacarla del Excel sin tocar el formulario ni el webservice. Se borra también el acumulado del cuerpo
(sin uso). Filas, orden, Debe y Haber no cambian.
- *Alternativa:* indicar en `opciones` de `WebapiJKMT.exportar` las columnas a exportar. Descartada: toca
  `FORM_SCRIPTS` y no está confirmado que la plataforma lo soporte; además el dataset seguiría exponiendo un
  campo que nadie usa.

## Risks / Trade-offs

- [Un cliente sin alguno de los cuatro índices nombrados] → el `CREATE OR ALTER` falla y el SP sigue como
  estaba. Verificados con el mismo nombre en DESARROLLO y plenitud-prod. Al migrar a otro cliente, la falla es
  visible al aplicar el script, no en tiempo de ejecución.
- [El plan fijo deja de ser el mejor si cambian los volúmenes (p. ej. una cuenta de pasivo con millones de
  renglones)] → aceptado: hoy el universo de pasivos es chico frente al de movimientos. Si cambia, se
  revisa el `PLAN`.
- [Otro consumidor lee `SALDO` de `PROC_LIST_MAYOR_PASIVOS_CORTE`] → `JKMT_DONDE_SE_USA` (2026-12-11) solo ve
  `FORM_SCRIPTS` del formulario, que no lo lee; sin uso Delphi.
- [Totales y filas siguen calculándose dos veces] → fuera de alcance (Non-Goals). Estimado: ~24 s → ~14 s.

## Migration Plan

1. Rollback del SP actual con `extract_ddl` (task 1.1).
2. Aplicar `pendientes/01-prv-get-saldos-pasivos-corte-plan.sql` en DESARROLLO (`jkmate-apply`, con ok).
3. Verificar resultados idénticos (task 1.3) y, en plenitud-prod, medir antes de migrar (task 2.1).
4. Al archivar, migración a Plenitud por ClienteFlutterMigraciones. Rollback: aplicar el script de `rollback/`.
