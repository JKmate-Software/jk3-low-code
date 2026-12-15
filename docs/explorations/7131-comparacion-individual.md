# 7131 — Devolución individual vs. masiva (task 5.5)

Change `ap-tarea-7131-devoluciones-masivas-saldos-favor`. DESARROLLO, 2026-12-09, módulo Fondos, usuario 370.

| | Individual (`abm/devolucion_saldos_favor`, 100841290) | Masivo (`abm/devolucion_masiva_saldos_favor`, 111741735) |
|---|---|---|
| Saldo | 11439 (161.200, cliente 114250) | 11438 (62.200, cliente 114250) |
| Movimiento | 1075051981 | 1075051982 |
| Comprobante | P-0001-07948231 | P-0001-00800013 |

Mismo tipo (1073742272), talonario 463 (automático), cuenta haber 1073742338 BANCO ATLAS CTA CTE.
Para que el individual la proponga se marcó `POR_DEFECTO = 1` en `CUENTAS_TIPOS_COMPROBANTES` (dato de
prueba). ANTICIPOS IRACIS pide centro de costo y con `PRJ_PLENITUD` el ABM no graba sin él.

## Coinciden

- `MOVIMIENTOS_FONDOS`: tipo, `COD_USUARIO` (caja 370), talonario, fecha, `ANULADO 0`,
  `MODULO MOD_FONDOS`, `COD_CLIENTE`, `COD_USUARIO_CREO`, `COD_SECTOR` nulo, `TOTAL` = saldo.
- `DET_MOVIMIENTOS_FONDOS`: ITEM 1 al debe en 1073742136 DEUDORES POR VENTA (Camposanto) (cuenta del
  haber del pago original) e ITEM 1001 al haber en la cuenta elegida; `UNIDADES` = importe,
  `ITEMDIST 0`. La leyenda tiene el mismo formato (`cuenta/cliente` + número). No tiene
  `COD_CLIENTE`/`COD_PROVEEDOR`/`COD_EMPLEADO` en el detalle ni `IMPUTACIONES_DET_FONDOS`.
- `COMPROBANTES`: talonario, tipo, cliente, usuario, `FECHA` = `FECHA_CONTABLE`, dirección del
  cliente, `NETO` = total, `NO_GRAVADO`/`EXENTO`/`IVA` 0, `ANULADO 0`.
- `DET_COMPROBANTES`: una línea, `ORDEN 1`, `COTIZACION 0`, `CANTIDAD 1`, `IMPORTE` = `NETO`,
  `Gravado`, `PENDIENTE 0`.

## Diferencias

| Campo | Individual | Masivo | Comentario |
|---|---|---|---|
| Concepto (`MOVIMIENTOS_FONDOS`, `COMPROBANTES`, `DET_COMPROBANTES.DETALLE`) | vacío | "Devolucion " + concepto del pago | Esperada (design D5). |
| Número del comprobante | 07948231: lo calcula el ABM, no consume `GEN_TALONARIO_463` | 00800013: generador del talonario (`PROC_GET_PROX_NRO_COMPROB_GEN`) | El talonario 463 de DESARROLLO tiene el generador (800k) desfasado de sus comprobantes (7,9M). En Plenitud (talonario 10307) el individual usó el generador (design). Hay que revisarlo antes del pase. |
| `COMPROBANTES.COD_MOVIMIENTO_FONDO` | 1075051981 (vinculado) | nulo | En Plenitud el individual no lo vinculaba (mov. 1658834, design / Non-Goals). En DESARROLLO el ABM web sí lo hace. **Decidido (2026-12-09)**: se mantiene el Non-Goal y el masivo no lo vincula. |

## Otras observaciones

- Con `PRJ_PLENITUD` el ABM del individual valida terceros y centros de costo
  (`PROC_VAL_CC_3RO_MOV_FONDO`). El masivo aplica la misma validación desde el script 15 (task 1.8).
- La cuenta haber del individual sale de `CUENTAS_TIPOS_COMPROBANTES.POR_DEFECTO`. La del masivo es
  la que se elige en el combo, que precarga la de código 28109501.
