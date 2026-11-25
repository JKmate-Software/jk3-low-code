# Design

## Context

Hay dos tipos de traslado de anticipos de clientes (tipo de comprobante 10895, talonario T-AC00), y
cada uno se vincula de una forma distinta:

| Origen | Vínculo traslado → cobro | Vínculo cuota → traslado |
|---|---|---|
| Migrado de Intelisis (marzo 2026) | `MOVIMIENTOS_FONDOS.COD_MOVIMIENTO_TRAS_ANT` | `CUOTAS`/`CUOTAS_PERIODICAS.COD_MOVIMIENTO_TRAS_ANT` (no siempre) |
| JK3 (`PROC_GEN_MOV_TRASL_ANT_CLI_JK3`) | `COD_MOVIMIENTO_FONDO_ASOC` | `CUOTAS`/`CUOTAS_PERIODICAS.COD_MOVIMIENTO_TRAS_ANT` |

`PROC_LIST_RECUPERO_IVA` toma el traslado de cada cuota (`CUOTAS.COD_MOVIMIENTO_TRAS_ANT`) y prorratea
el IVA sobre el `TOTAL` de ese movimiento.

El formulario `abm/generar_traslado_anticipo_cl` llena `SEMI_PAGOS_ANTIC_TRASL_CLI` con
`PROC_GET_MOV_TRASL_CLI` (`BTN_ACTUALIZAR`) y genera con `PROC_GEN_MOV_TRASL_ANT_CLI_JK3`
(`BTN_PROCESAR`), un traslado por cobro + fecha + comprobante. Causas encontradas (tepic-prod, 2026-11-24):

1. **`PROC_GET_MOV_TRASL_CLI` multiplica el importe.** Une `COMPROBANTES` por `COD_CREDITO` (una fila
   por cada comprobante vigente del crédito) y `DET_MOVIMIENTOS_FONDOS` por cada renglón pasivo del
   cobro. Ejemplos: crédito 145029 con dos facturas → $1.000 por una cuota de $500; cobro
   A-H004-00032311 con dos renglones pasivos → $124.000 por $62.000. Causa del patrón B.
2. **También ofrece grupos en $0** (pago 2 cancelado con nota de crédito, `TOTAL` = 0). Al generarlos,
   `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` crea un traslado de $0.
3. **El `MERGE` de `CUOTAS` en `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` cruza por crédito + fecha + cobro, sin
   comprobante y sin mirar la marca previa.** Cada traslado del mismo crédito y cobro pisa la marca del
   anterior (las cuotas periódicas sí cruzan por comprobante). Causa del patrón C y de que el
   T-AC00-00015531 ($0) se quedara con las cuotas de A-H001-00032420.
4. **No hay control de doble generación**: dos llamadas seguidas (A-P000-00004747, 3 s de diferencia)
   o cuotas migradas sin marca (A-H001-00032378, A-H001-00032420) generan un segundo traslado
   sobre el mismo anticipo. Causa del patrón A.

## Goals / Non-Goals

**Goals:**
- Corregir los datos de tepic-prod en fondos y cuotas, con respaldo y una simulación previa.
- Dejarle a contabilidad un listado con cuentas e importes por mes para un asiento de ajuste manual.
- Cerrar las cuatro causas en los SP del formulario sin cambiar sus firmas.

**Non-Goals:**
- Modificar o generar asientos contables (el ajuste es manual).
- Revertir o anular los traslados incorrectos (generaría asientos nuevos).
- Cambiar `PROC_LIST_RECUPERO_IVA`, el JS del formulario o los traslados de proveedores.
- Bloquear `BTN_PROCESAR` del lado del cliente: la protección queda en el SP.

## Decisions

**D1. Qué traslado queda: el primero cargado.** Por decisión del desarrollador, cuando hay más de
uno queda el primero contabilizado. Se ordena por `FECHA_HORA_CARGA` y `COD_MOVIMIENTO_FONDO`, y se
acumula contra el `TOTAL` del cobro: lo que entra completo es `OK`, lo que entra en parte es `EXCESO`
y lo que sobra es `DUPLICADO`. Un mismo algoritmo cubre A y B. Alternativa descartada: elegir por
importe, que no decide los empates (A-P000-00004488, A-P000-00004747).

**D2. Tolerancia de $1.** Hay excesos de centavos por redondeo de decimales (R-0001-00004895: $0,71;
R-0002-00006834: $0,66). Por debajo de $1 no es un caso.

**D3. Partir el exceso en un movimiento nuevo que comparte el asiento.** El traslado `EXCESO` queda
por el importe correcto (`MOVIMIENTOS_FONDOS.TOTAL`, sus dos renglones y `COMPROBANTES.NETO`) y se
crea otro traslado del mismo tipo y talonario por la diferencia, numerado con
`PROC_GET_INS_NRO_COMP_FONDO`, sin `COD_MOVIMIENTO_FONDO_ASOC` y con el mismo
`COD_ASIENTO_CONTABLE`. Así fondos suma lo mismo que el asiento original y el movimiento nuevo no
queda "sin contabilizar" para un proceso que genere asientos pendientes. El exceso entra en el listado
como cualquier duplicado. Alternativa descartada: solo bajar el total del traslado; fondos dejaría de
coincidir con el asiento hasta el ajuste y se perdería el rastro del importe.

**D4. Desvincular en vez de anular.** `DUPLICADO` y `CERO` quedan con `COD_MOVIMIENTO_FONDO_ASOC` y
`COD_MOVIMIENTO_TRAS_ANT` en `NULL` y una observación. Conservan total, renglones y asiento: el
ajuste contable lo hace contabilidad. Anular (`PROC_UPD_ANULAR_MOVIMIENTO_JK3`) o revertir generaría
movimientos y asientos nuevos.

**D5. Reapuntar cuotas.** Por decisión del desarrollador, nunca a `NULL`: la cuota volvería a
ofrecerse para trasladar y `PROC_LIST_RECUPERO_IVA` la tomaría como no trasladada. Con un solo
traslado válido (`OK`/`EXCESO`), todas las cuotas marcadas del cobro van a ese. Con varios, por
importe: grupo = crédito en `CUOTAS` (así agrupaba el traslado JK3, neto de notas de crédito) y
configuración + comprobante de facturación en `CUOTAS_PERIODICAS`, `SUM(TOTAL)` contra el importe
correcto del traslado, y la asignación debe ser uno a uno y cubrir todos los traslados válidos. Si no, el cobro queda `MANUAL`.
Las cuotas sin marca (no trasladadas) no se tocan.

**D6. Corrección en un SP temporal en tepic-prod, con simulación.** Mismo patrón que
`PROC_FIX_IVA_CRIPTAS_MIGRADAS` (change apt-tarea-5963-fix-iva-criptas-migradas):
`PROC_FIX_TRASLADOS_ANT_CLI(P_SIMULAR, P_COD_USUARIO)` llena `FIX_TRASL_ANT_CLI_CASOS` y, con
`P_SIMULAR = 0`, aplica por cobro con respaldo en `FIX_TRASL_ANT_CLI_RESP`. La tabla de casos es
también el listado para contabilidad. Recorre unos 4.300 traslados por índices (`FK_MOVIMIENTOS_FONDOS`,
`IDX_MOVIMIENTOS_FONDOS`, `FK_CUOTAS4TRAS`, `FK_CUOTAS4`): no hay recorridos completos de `CUOTAS`.
Los tres objetos se borran al validar.

**D7. `PROC_GET_MOV_TRASL_CLI` agrega por crédito, no por comprobante.** Las cuotas se suman primero
por crédito + cobro + fecha de rendición (`HAVING SUM(TOTAL) > 0`), y después se le asigna un
comprobante representativo: el de facturación de la cuota de mayor `TOTAL` si es un comprobante
vigente del crédito, si no el primer comprobante vigente del crédito. El renglón pasivo del cobro se
toma con `FIRST 1` por `ITEM`. Se conserva el total neto de notas de crédito del comportamiento
actual. Alternativa descartada: unir por el comprobante de facturación de cada cuota, porque 354
cuotas ya trasladadas tienen una nota de crédito (`TOTAL` negativo, tipos sin `COD_CUENTA`) como
facturación: el grupo de la factura subiría y el de la nota fallaría por falta de cuenta.

**D8. Controles nuevos en `PROC_GEN_MOV_TRASL_ANT_CLI_JK3`.** Antes de generar:
(a) ninguna cuota o cuota periódica con `TOTAL > 0` del lote puede tener ya `COD_MOVIMIENTO_TRAS_ANT`;
(b) por cobro, lo seleccionado más los traslados vigentes del mismo tipo no supera en más de $1 los
renglones pasivos con `HABER` del cobro. Ambos devuelven `RESULTADO = 0` (validación de negocio, sin
`WHEN`). En el loop: se saltean grupos con total ≤ 0 y el `MERGE` actualiza solo con
`COD_MOVIMIENTO_TRAS_ANT IS NULL`. Una segunda llamada concurrente sobre las mismas cuotas choca por
bloqueo en el `MERGE`. No se graban `COD_TALONARIO_FAC_TRAS`/`NRO_COMPROBANTE_FAC_TRAS`: los usa el
traslado de IVA de ventas (`LIST_IVA_COBRANZA_TRAS`, `PROC_IMPORTE_TRAS_IVA_Y_FINAN`, entre otros) y
llenarlos en anticipos podría meterlos en esos listados.

**D9. Dónde se aplica cada cosa.** Los dos SP siguen el flujo normal: `pendientes/` → DESARROLLO
(`firebird-desarrollo`) → repositorio de migraciones → tepic-prod. La corrección de datos (scripts
01–03) se aplica directo en tepic-prod con `firebird-clientes` y un ok puntual del desarrollador,
porque los datos están ahí. Sus objetos son temporales: no se replican en DESARROLLO ni se suben a
migraciones. La corrección va primero (no depende de los SP) y, cuando los SP llegan a tepic-prod,
se vuelve a simular para tomar los casos que hayan aparecido mientras (es idempotente).

## Risks / Trade-offs

- [El movimiento del exceso comparte `COD_ASIENTO_CONTABLE` con otro] → Si alguien anula o revierte
  uno de los dos, el asiento puede verse afectado. Mitigación: la observación de ambos lo indica y el
  listado los identifica; son 6 casos.
- [La regla "primero cargado" deja vigente un traslado migrado sobre una cuota anulada]
  (A-P000-00004488: cuota del crédito 144830 anulada, pago movido al 146340) → Es la regla acordada.
  La cuota activa del crédito 146340 se reapunta a ese traslado, así que el IVA sigue apareciendo
  una sola vez.
- [Matching por importe con montos repetidos] → Si dos grupos o dos traslados empatan, el cobro queda
  `MANUAL` en vez de adivinar.
- [Cambio del comprobante que muestra la grilla] → Con D7, un crédito con varios comprobantes muestra
  uno solo (el de la cuota). El total es el mismo que antes para los créditos con un único comprobante,
  que son la gran mayoría.
- [Datos de tepic-prod cambian entre simulación y aplicación] → La aplicación recalcula todo. La
  simulación es solo para revisar.

## Migration Plan

1. tepic-prod: scripts 01 y 02 → `PROC_FIX_TRASLADOS_ANT_CLI(1, …)` → revisión con el desarrollador
   → `PROC_FIX_TRASLADOS_ANT_CLI(0, …)` → listado a contabilidad.
2. DESARROLLO: rollback de los dos SP → scripts 04 y 05 → prueba en el formulario.
3. Subida al repositorio de migraciones → aplicación en tepic-prod desde ClienteFlutterMigraciones →
   nueva simulación para casos generados en el medio.
4. Reversión de datos: `rollback/fix-traslados-ant-cli-revertir.sql` (desde
   `FIX_TRASL_ANT_CLI_RESP`). Reversión de los SP: sus `rollback/`.
5. Al validar con contabilidad: `DROP` de `PROC_FIX_TRASLADOS_ANT_CLI`, `FIX_TRASL_ANT_CLI_RESP` y
   `FIX_TRASL_ANT_CLI_CASOS` (después de exportar el listado).
