# Design

## Context

Ver `proposal.md`. `abm/devolucion_masiva_saldos_favor` (change archivado `2026-12-09-ap-tarea-7131-devoluciones-masivas-saldos-favor`)
funciona sobre el lote `SEMI_DEV_SALDOS_FAVOR`: importar, previsualizar y generar. La generación es atómica y no genera asiento
contable. En plenitud-prod, la corrida del 27/11/2026 dejó 443 devoluciones (D-0001, tipo 10368, cuenta 13797, caja 1304). Desde
el 17/12/2026, el control de la conciliación se corre a la fecha del día (tarea #7306).

## Goals / Non-Goals

**Goals:**
- Devolver los 1.102 saldos del Excel con el mismo resultado que daría el formulario.
- Poder volver atrás mientras no haya asiento.

**Non-Goals:**
- Diagnosticar ni corregir la falla del formulario al importar.
- Generar los asientos: se hace con la importación contable habitual.
- Los 17 saldos menores a 1.

## Decisions

**D1. Llamar a los SPs del formulario, no escribir las devoluciones a mano.** `PROC_UPD_SEMI_DEV_SALDOS_FAV` ya valida los
parámetros, numera el talonario, prorratea el debe, graba con `PROC_GRABAR_MOV_FONDOS_JK3` y marca los saldos. Repetir esa lógica
en un script duplicaría reglas y abriría diferencias con el formulario. Alternativa descartada: cargarlo por el formulario partiendo
el Excel en partes, sin saber todavía por qué falla.

**D2. Fecha de devolución 15/12/2026.** `SALDOS_A_FAVOR` guarda el saldo actual y no el histórico. Al devolver, CxC deja de listar el
sobrante en cualquier fecha de control. Si la devolución tiene una fecha posterior al control, el Balance todavía tiene el crédito
y aparece una diferencia que no es real (hasta 2,2 M). Con el 15/12, el débito entra en los controles al 15/12 y a la fecha del día.
Los saldos del 16 y 17/12 salen con su propia fecha (`MAXVALUE` en `PRV_GET_PLAN_DEV_SALDOS_FAV`): son posteriores al corte, igual
que el recibo que los generó. Diciembre de 2026 está abierto en `PERIODOS_CERRADOS`. Alternativa descartada: 31/12/2026 u hoy, por
la diferencia transitoria en el control al 15/12.

**D3. Excluir los saldos menores a 1.** El debe se redondea a 2 decimales: el saldo de 0,001 daría un movimiento en 0, y una falla
en una devolución anula todo el lote. Los otros 16 (de 0,007 a 0,909) generarían 16 comprobantes por centavos. Se excluyen del texto
de pares (script 02), no deseleccionándolos en el lote, así el control de "0 omitidas" sigue siendo exacto.

**D4. Usuario 246 JAKEMATE y caja 1304.** La caja es la de la corrida del 27/11. El usuario que genera es el de soporte, no un
operador de Plenitud, para que se distinga en `MOVIMIENTOS_FONDOS.COD_USUARIO_CREO` que lo cargamos nosotros.

**D5. Respaldo en `TMP_75757_DEV_RESP` y validación en cada paso.** Cada script de escritura es un `EXECUTE BLOCK` que valida
cantidad e importe y lanza `EX_TMP_75757` si no coinciden. Sin `WHEN`: el error deshace la sentencia completa. El rollback restaura
desde la tabla y anula los movimientos. Solo es válido sin asiento: con asiento, la reversión se define con contabilidad.

## Risks / Trade-offs

- [El mantenimiento nocturno vacía `SEMI_DEV_SALDOS_FAVOR`] → cargar, previsualizar y generar el mismo día. Si se pierde el lote,
  repetir el script 02 (la tabla de respaldo tiene PK por saldo: borrar antes las filas del `FILTRO` anterior).
- [Un saldo cambia entre la carga y la generación] → `PROC_UPD_SEMI_DEV_SALDOS_FAV` no graba nada e informa cuál. Repetir desde
  el script 02.
- [Diferencia transitoria hasta importar los asientos] → avisar a contabilidad para que corra la importación antes del próximo
  control. C5 informa cuántas devoluciones siguen sin asiento.
- [Literal de 17,6 KB en el script 02] → debajo del límite de Firebird 3 para literales. Si el motor lo rechaza, partir los pares en
  dos llamadas sobre el mismo `FILTRO`.

## Migration Plan

En orden y con ok por script: 01 (controles) → 01b (tabla de respaldo) → 02 (lote) → 03 (previsualización) → 04 (generación)
→ 01/C1 y C5. Rollback: script 05, solo sin asientos.
