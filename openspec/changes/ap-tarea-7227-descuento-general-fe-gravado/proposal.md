**Tarea JKmate:** #7239 -- Implementar descuento por renglón en facturación de contratos SS por convenio (FE Colombia)
**Ticket JKmate:** #75723 -- Facturas no se van a la DIAN

# Proposal

## Why

En Plenitud, la facturación de contratos SS por convenio (`abm/facturacion_contratos_ss_convenios`,
`PROC_FACT_CONVENIO_CONTRATOS_SS`) graba el descuento del contrato como **una sola fila general** en
`DET_COMPROBANTES_DESCUENTOS`, calculada con la condición de IVA del **último servicio** del detalle
(comentario en el SP: "Usa el último COD_SERVICIO del detalle"). Cuando la factura mezcla servicios no
gravados (ELITEEXE, SUPEREXE, PDF) con PLENIPET (gravado 19%) y el último renglón es PLENIPET, todo el
descuento se toma como gravado: la base imponible queda negativa o no cuadra con los renglones y la
DIAN rechaza la factura (FAU04, o `valorBaseImponible`/`valorIva` negativos). Cuando el último es no
gravado, la factura se aprueba, pero el descuento que corresponde al renglón gravado no reduce la base
del IVA (IVA informado de más).

## Diagnóstico (tarea 7227, plenitud-prod, solo lectura)

**Rechazadas (talonario 54), corregidas a mano y aprobadas por la DIAN el 2026-12-14 15:23**
(`workspace/D-7227/01-rollback.sql` y `02-correccion.sql`, no versionados):

| Comprobante | Descuento | Renglones (orden) | Antes: DESC_NETO / DESC_NO_GRAV / IVA | Rechazo |
|---|---|---|---|---|
| M-0012-00790022 | 5% de 1.056.200 = 52.810 | ELITEEXE 1.039.200 NG, PLENIPET 17.000 G | 44.378 / 0 / -5.718 | valores < 0 |
| M-0012-00790095 | 25% | ELITEEXE 171.785 NG, PLENIPET 66.300 G | 50.018 / 0 / 1.083 | FAU04 |
| M-0012-00790716 | 8% | ELITEEXE 270.600 NG, PLENIPET 51.000 G | 21.620 / 0 / 4.035 | FAU04 |

Datos de M-0012-00790022: `COD_CLIENTE` 7197999 (ESE Hospital San Juan de Dios, NIT 890907279),
`COD_CONDICION_VENTA` 68, `COD_CREDITO` 33017, `COD_CONTRATO_SS` 25500, `COD_USUARIO` 1012, cargada
2026-12-10 11:11. Las tres son del lote del 10-11/12.

Fila de descuento incorrecta (igual en las tres): `ORDEN_DETALLE` y `TABLA_DETALLE` NULL,
`COD_CAT_DESCUENTO` NULL, `DETALLE` 'CUOTA PLAN EXEQUIA MASCOTA PLENIPET ',
`COD_ARTICULO_REFERENCIA` 'PLENIPET ', todo en `NETO` + IVA; la alícuota del descuento lleva el IVA de
todo el descuento.

**Aprobadas con el mismo defecto latente**: desde marzo 2026, entre 5 y 13 comprobantes por mes con
descuento general y renglones gravados y no gravados (talonarios 54 y 58, condición de venta 68,
mayoría usuario 1012, lotes de los días 3-10 de cada mes). En nov-dic, 25 casos, todos con referencia
SUPEREXE/SUPEREGB (último renglón no gravado) y todo el descuento en `DESCUENTO_NO_GRAVADO`; por
ejemplo M-0012-00765617, 00789712 y 00790034 tienen PLENIPET en el medio y su parte del descuento no
bajó la base del IVA.

**Patrón correcto** (M-0012-00784498, aprobada): una fila de descuento por renglón, con
`TABLA_DETALLE` 'DET_COMPROBANTES' y `ORDEN_DETALLE` = `ORDEN` del renglón; la del renglón gravado lleva
`NETO` + `IVA_DISCRIMINADO` y su alícuota (`TABLA_DETALLE` 'DET_COMPROBANTES_DESCUENTOS', `IMPORTE`
negativo); la del no gravado va a `NO_GRAVADO`. Los generadores del XML (`PROC_GET_ITE_FE_COLOMBIA`,
`PROC_GET_DSC_FE_COLOMBIA`, `PROC_GET_TOT_FE_COLOMBIA`, `PROC_GET_TIM_FE_COLOMBIA`) restan el descuento
a cada línea por `ORDEN_DETALLE` y tratan los de `ORDEN_DETALLE` NULL como descuento general.

El reparto del descuento por servicio ya existe: `LIST_DET_TOTAL_CONTRATOS_SS` devuelve
`DESCUENTO_APLICADO` por `COD_SERVICIO` (cuadrado a 2 decimales desde el change
`ap-fact-contratos-ss-redondeo-reparto-servicios`), pero `PROC_FACT_CONVENIO_CONTRATOS_SS` no lo lee.

## What Changes

- `PROC_FACT_CONVENIO_CONTRATOS_SS`, rama `DESCUENTO_POR_SEPARADO = 1` (PRJ_PLENITUD y PRJ_APOGEO):
  grabar un descuento por renglón con el `DESCUENTO_APLICADO` de ese servicio, vinculado al renglón
  (`ORDEN_DETALLE`, `TABLA_DETALLE` 'DET_COMPROBANTES') y calculado con la condición de IVA de su propio
  artículo. Desaparece la fila única con el último servicio.
- El descuento facturado pasa a ser la suma de las cuotas **seleccionadas** del contrato (hoy se suma
  `SEMI_FILTRO_FACT_CONVENIOS` sin filtrar por `SELECCION`).
- Sin cambios para los clientes sin descuento por separado ni en la firma del SP.
- Fuera de alcance: corregir los comprobantes ya aprobados con el defecto latente (requiere decisión
  contable y, si hace falta, notas crédito/débito); gestiones con la DIAN.

## Capabilities

### New Capabilities
- `facturacion_contratos_ss_convenios/descuento-por-renglon`: cómo se graba el descuento de cada
  factura de contratos SS por convenio cuando el cliente lo muestra por separado.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `abm/facturacion_contratos_ss_convenios` (botón `BTN_GENERAR_FACTURA`, evento
  `BTN_GENERAR_FACTURA_CLICK`). Sin cambios en el formulario ni tools MCP estructurales.
- **BD**: `CREATE OR ALTER PROCEDURE PROC_FACT_CONVENIO_CONTRATOS_SS`, misma firma
  (`db-scripts/facturacion_contratos_ss_convenios/pendientes/01-proc_fact_convenio_contratos_ss-descuento-por-renglon.sql`).
  Sin cambios de esquema.
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `abm/facturacion_contratos_ss_convenios` / `BTN_GENERAR_FACTURA` (riesgo MEDIO): cambia solo la
    lógica interna, con la misma firma.
  - Consumidores Delphi: ninguno (búsqueda directa en `.pas`/`.dfm`).
- **No se modifican**: `PROC_INSERT_DETALLE_DESCUENTO` (lo usan también `PROC_GENERA_FACT_CONTRATOS_SS`,
  `PROC_FACTURA_CONTRATO_LIQ` y `PROC_CREAR_FACT_LIQ_CONTR_ARTI`) ni `LIST_DET_TOTAL_CONTRATOS_SS`.
- **Divergencia DESARROLLO / plenitud-prod**: la versión de producción del SP tiene una validación
  más (`TIPOS_VENCIMIENTOS.FACTURAR_A_EMPRESA = 0`: "Hay contratos seleccionados a los que no se les
  debe facturar") y llama a `PROC_PROGRAMAR_NOTIF_FACT_CONTR` en vez de `PROC_PROGRAMAR_NOTIF_CONTRATO`.
  Hay que reconciliarla antes de migrar (ver design.md).
- **Dependencias nuevas**: ninguna.
