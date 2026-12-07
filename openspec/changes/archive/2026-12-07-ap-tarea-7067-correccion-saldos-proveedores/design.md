# Design

## Context

Ver proposal.md (Why) y la spec `correccion_saldos_proveedores/inconsistencias-cuenta-corriente-proveedor`.

Usuarios: soporte/IT. Corrigen solo las filas que eligen.

Modelo relevante (igual en DESARROLLO y Oasis):

```
CREDITOS_PROVEEDORES (MONTO NUMERIC(18,2), ANULADO)
  └─ CUOTAS_PROVEEDORES  PK (COD_CREDITO_PROVEEDOR, CUOTA, PAGO)
       MONTO_CUOTA, MONTO_PAGADO, FECHA_PAGO, COD_MOVIMIENTO_FONDO, ANULADO
       TOTAL = MONTO_CUOTA - (MONTO_PAGADO + PUNITORIO + GASTOS - DESCUENTO)   (calculado)
SALDOS_A_FAVOR_PROV (COD_MOVIMIENTO_FONDO, MONTO, SALDO, COD_MOVIMIENTO_FONDO_DEV)
MOVIMIENTOS_FONDOS (COD_MOVIMIENTO_REVERTIDO, ANULADO)
```

- Un pago parcial genera un `PAGO` nuevo pendiente con el remanente. `PROC_PAGOS_PROVEEDORES` (grilla
  de `1111210176-pagoaproveedores`) muestra los pagos con `FECHA_PAGO IS NULL`, `ANULADO = 0` y
  `MONTO_CUOTA > 0`: un pago con `MONTO_CUOTA` 0 no se ve.
- Movimiento "inválido": `MOVIMIENTOS_FONDOS.ANULADO = 1` o `COD_MOVIMIENTO_REVERTIDO IS NOT NULL`.
- `PUNITORIO`, `GASTOS` y `DESCUENTO` están en 0 en todas las filas de Oasis.
- Los 41 créditos inconsistentes de Oasis son de una sola cuota.
- `PROC_DESIMPUTAR_CUOTA_PROV` y `PROC_SET_REVERTIR_MOV_FONDO_JK3` tienen versiones distintas en
  DESARROLLO y Oasis (change `ap-tarea-7067-actualizacion-pagos-reversion-oasis`).

## Goals / Non-Goals

**Goals:**
- Lógica de detección y corrección en SPs nuevos y autocontenidos, que den el mismo resultado en
  DESARROLLO y en Oasis.
- Corrección revalidada al aplicarse y registrada con su estado previo.

**Non-Goals:**
- Corregir créditos de varias cuotas o con punitorio/gastos/descuento (se listan como no corregibles).
- Corregir el origen del ×100 (change `ap-tarea-7067-actualizacion-pagos-reversion-oasis`).
- Revertir una corrección desde el formulario: se hace a mano con `CORRECCIONES_SALDOS_PROV`.
- Asientos contables: ni el saldo a favor ni las cuotas generan asiento propio; los movimientos de
  fondos no se tocan.

## Decisions

### D1. Detección en un privado compartido, sin tabla SEMI
`PRV_GET_INCONS_SALDOS_PROV(P_COD_PROVEEDOR)` devuelve las filas (selectable). La usan
`PROC_LIST_INCONS_SALDOS_PROV` (listado) y los privados de corrección para revalidar: una sola
definición de qué es inconsistente. Se descartó el patrón `SEMI_` porque el lote no se edita, solo
se elige; la selección viaja en un `BLOB` en una sola llamada (convención de llamadas en bloque).

Columnas: `TIPO_INCONSISTENCIA` (1/2/3), `DESCRIPCION_TIPO`, `COD_PROVEEDOR`, `RAZON_SOCIAL`,
`COD_SALDO_FAVOR`, `COD_CREDITO_PROVEEDOR`, `CUOTA`, `PAGO`, `NRO_COMPROBANTE`,
`COD_MOVIMIENTO_FONDO`, `COD_MOVIMIENTO_REVERSION`, `FECHA`, `MONTO`, `PAGADO`,
`PENDIENTE_ACTUAL`, `PENDIENTE_CORRECTO`, `DIFERENCIA`, `CORREGIBLE`, `MOTIVO`.

Reglas (tolerancia 0,01):
- **Tipo 1**: `SALDOS_A_FAVOR_PROV` con `SALDO <> 0` y movimiento inválido. Corregible si
  `SALDO = MONTO` y `COD_MOVIMIENTO_FONDO_DEV IS NULL`.
- **Tipo 2**: pago de `CUOTAS_PROVEEDORES` con `MONTO_PAGADO > 0` y movimiento inválido, de crédito
  no anulado.
- **Tipo 3**: crédito no anulado con `ABS(MONTO - PAGADO_VALIDO - PENDIENTE) >= 0.01`, donde
  `PAGADO_VALIDO` suma `MONTO_PAGADO` de pagos no anulados con movimiento válido o sin movimiento, y
  `PENDIENTE` suma `MONTO_CUOTA` de pagos no anulados sin `FECHA_PAGO`. Las diferencias de ±0,01
  entran a propósito (decisión del desarrollador). Un crédito con pagos cancelados por menos que el
  monto y sin pago pendiente sale con `PENDIENTE_CORRECTO > 0` y es corregible.
- Tipos 2 y 3 corregibles si el crédito tiene una sola `CUOTA`, `PUNITORIO`/`GASTOS`/`DESCUENTO` en
  0 y `PAGADO_VALIDO <= MONTO`. Un mismo crédito puede salir como tipo 2 y 3: se corrige una vez.

### D2. Rearmado propio, sin `PROC_DESIMPUTAR_CUOTA_PROV`
`PRV_REARMAR_CUOTA_PROV(P_COD_CREDITO_PROVEEDOR, P_COD_USUARIO)` recorre los pagos no anulados por
`PAGO`:
- pago con movimiento inválido → `MONTO_PAGADO = 0`, `FECHA_PAGO`, `COD_MOVIMIENTO_FONDO`,
  `COD_TALONARIO`, `NRO_COMPROBANTE`, `COD_COMPROBANTE_PROVEEDOR` en `NULL`, `MONTO_CUOTA = 0`;
- pago cancelado (`FECHA_PAGO` informada) → `MONTO_CUOTA = MONTO - acumulado pagado antes`;
- pago pendiente → `MONTO_CUOTA = 0`, salvo el último pago del crédito, que lleva el saldo.
Si el último pago quedó cancelado y el saldo es mayor que 0, inserta `PAGO = MAX + 1` pendiente con
el saldo y `FECHA_VENCIMIENTO` y `COD_CREDITO_IMPUTACION` del pago 1.

No borra ni renumera: la PK `(COD_CREDITO_PROVEEDOR, CUOTA, PAGO)` puede estar referenciada por
tablas `SEMI_`/históricos, y un pago en 0 no se muestra (ya existen así, por ejemplo el pago 4 de
los créditos de SPINELLI). Se descartó llamar a `PROC_DESIMPUTAR_CUOTA_PROV`: mueve y borra pagos,
y su versión de Oasis difiere de la de DESARROLLO, así que el resultado dependería de la base.

### D3. Saldo a favor: DELETE
`PRV_CORR_SALDO_FAVOR_PROV(P_COD_SALDO_FAVOR, P_COD_USUARIO)` borra el registro, como
`PROC_SET_REVERTIR_MOV_FONDO_JK3` (`DELETE FROM SALDOS_A_FAVOR_PROV WHERE COD_MOVIMIENTO_FONDO = ...`)
en una reversión correcta. Decisión del desarrollador (vs. dejar `SALDO = 0`).

### D4. Revalidar y no fallar por casos que cambiaron
Los privados de corrección vuelven a consultar `PRV_GET_INCONS_SALDOS_PROV` para la clave: si ya no
es inconsistente o dejó de ser corregible, devuelven `CORREGIDO = 0` con `MOTIVO`, sin excepción.
`PROC_UPD_INCONS_SALDOS_PROV` acumula `CANT_CORREGIDAS`, `CANT_NO_CORREGIDAS` y los motivos en
`MENSAJE_NO_CORREGIDAS`. Los errores de base se propagan (sin `WHEN ... DO`) y deshacen todo.

### D5. Formato del BLOB de entrada
`P_ITEMS BLOB SUB_TYPE 1`: una línea por fila seleccionada, `TIPO;CLAVE` (`1;137`, `2;3993`,
`3;3969`), separadas por `\n`. Para tipo 1 la clave es `COD_SALDO_FAVOR`; para 2 y 3,
`COD_CREDITO_PROVEEDOR`. El SP elimina duplicados de crédito.

### D6. Registro en `CORRECCIONES_SALDOS_PROV`
`COD_CORRECCION_SALDO_PROV` (PK, `GEN_CORRECCIONES_SALDOS_PROV`), `TIPO_INCONSISTENCIA`,
`COD_PROVEEDOR`, `COD_SALDO_FAVOR`, `COD_CREDITO_PROVEEDOR`, `COD_USUARIO`, `FECHA_HORA`,
`DETALLE_ANTERIOR`, `DETALLE_NUEVO` (`BLOB SUB_TYPE 1`, una línea por fila tocada con
`campo=valor;...`). Sin FK a `SALDOS_A_FAVOR_PROV` (el registro se borra) ni a créditos (queda como
historial aunque se depure el crédito). Para tipo 2/3 se registra con el tipo menor presente.

### D7. Formulario
- `SELECT AJAX` de proveedor con dataset `PROC_GET_PROVEEDOR_X_FILTRO(@FILTRO)` (el mismo de
  `1111210176-pagoaproveedores`), opcional.
- Botón Buscar → `PROC_LIST_INCONS_SALDOS_PROV` → grilla en modo multiselección.
- Botón Corregir → filtra `CORREGIBLE = 1`, arma `P_ITEMS` y llama una vez a
  `PROC_UPD_INCONS_SALDOS_PROV`; informa corregidas/no corregidas con `BSAlert` y recarga.
- Importes en grilla con `jk_Numero` en INPUT TEXT (CTRL-03, GRID-02); sin formateo por código
  (EVT-01). Un objeto de parámetros por llamada (EVT-02).

## Risks / Trade-offs

- [Pagos en 0 que quedan en la tabla] → mismo patrón que ya existe en datos reales y que filtran
  `PROC_PAGOS_PROVEEDORES` y `GET_TOTAL_PENDIENTE_IMPUTAR`. Verificarlo además en los informes de
  cuenta corriente (`CTA_CTE_PROVEEDOR_*`) durante el testing.
- [Un monto "inflado" que en realidad era correcto (factura mal cargada)] → la regla compara contra
  `CREDITOS_PROVEEDORES.MONTO`, no contra la cuota; si el crédito mismo está mal, la fila igual
  aparece y el usuario ve monto y pendiente antes de corregir.
- [Correr en una base sin el change de actualización] → siguen apareciendo casos nuevos; el
  formulario es repetible.
- [Pendiente faltante: corregir agrega deuda, por ejemplo +206.800 en el crédito 8659] → el operador
  ve `PENDIENTE_ACTUAL` 0 y `PENDIENTE_CORRECTO` antes de seleccionar la fila. El estado previo queda
  en `CORRECCIONES_SALDOS_PROV`.
- [Volver atrás] → manual a partir de `DETALLE_ANTERIOR`; no hay botón de deshacer.

## Migration Plan

1. Scripts de `db-scripts/correccion_saldos_proveedores/pendientes/` en DESARROLLO (con ok, vía
   `jkmate-apply`).
2. Formulario en DESARROLLO, prueba con los 10 créditos inconsistentes de DESARROLLO.
3. Despliegue en Oasis (fuera de este change): migración por ClienteFlutterMigraciones y envío del
   formulario por el VCS; correr primero el listado y revisar con el cliente antes de corregir.
