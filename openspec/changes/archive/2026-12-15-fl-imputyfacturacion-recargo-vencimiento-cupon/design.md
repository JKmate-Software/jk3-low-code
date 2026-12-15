# Design

## Context

`PROC_CONSULTA_DEUDA_CONFIG` tiene dos versiones: la de DESARROLLO, que llegó con el script 94 del repositorio de migraciones (ticket 69531, versión Plenitud con la macro `ESTREACORI`), y la de Zunda, posterior, que agrega el recargo por vencimiento de cupón (`VENCIMIENTOS_COMPROBANTES`), `CUOTA_EN_DEBITO_CBU`/`CUOTA_EN_DEBITO_TARJ`, `ORDER BY CUOTA, PAGO` y la salida `ID_UNICO_CUOTA`. La corrección de este change se hizo y validó sobre la versión de Zunda (copia local `firebird-zunda`).

## Goals / Non-Goals

**Goals:**
- Dejar en DESARROLLO la versión de Zunda con la corrección, registrada en `DB_AUDITORIA_CAMBIOS` con el change, para subirla como migración.

**Non-Goals:**
- Tocar `PROC_CONSULTA_DEUDA_AGRUP_SEMI` ni el formulario `abm/imputyfacturacion`.
- Cambiar el comportamiento después del último vencimiento.

## Decisions

- **D1 — Reemplazo completo con la versión de Zunda.** Decisión del desarrollador (2026-12-15): la versión de Zunda es la vigente y la de DESARROLLO (script 94) es anterior. Alternativa descartada: partir de la versión de DESARROLLO y agregar solo el bloque de recargo, que dejaría a Zunda sin `ID_UNICO_CUOTA` ni `CUOTA_EN_DEBITO_*` al aplicar la migración.
- **D2 — Primera cuota del cupón por consulta aparte.** Se busca con `SELECT FIRST 1` sobre `CUOTAS_PERIODICAS` del mismo cupón (no anuladas, ordenadas por `CUOTA`, `PAGO`), pagadas o no, en vez de una bandera por configuración: con una bandera, un cupón cuya primera cuota ya se pagó cobraba el recargo de nuevo en la siguiente.
- **D3 — Sin contrato `RESULTADO`/`MENSAJE_ERROR`.** El SP lo invocan otros SPs (`PROC_CONSULTA_DEUDA_AGRUP*`), no la app directamente. Lleva el encabezado `Nombre`/`Descripcion`/`Ultima modificacion`.

## Risks / Trade-offs

- [La migración reemplaza la versión del script 94 en todos los clientes que la tengan] → los cambios que trae (además de la corrección) son los de la versión de Zunda, decididos en D1; `ID_UNICO_CUOTA` es una columna de salida nueva que ningún consumidor actual lee.
- [Sin cupones con vencimientos en DESARROLLO no se puede probar el recargo ahí] → la lógica de recargo ya se validó en la copia de Zunda; en DESARROLLO se verifica que la consulta de deuda siga funcionando.
