# proc_listado_bonifica_contables/reporte-bonificaciones-detalle-articulo Specification

## Purpose
Define qué datos trae cada fila de artículo del Reporte de Bonificaciones (`PROC_LISTADO_BONIFICA_CONTABLES`)
para que contabilidad pueda clasificar las notas de crédito por bonificación, cancelación y devolución.

## Requirements

### Requirement: Subgrupo del artículo en cada fila
`PROC_LISTADO_BONIFICA_CONTABLES` SHALL devolver en la salida `SUBGRUPO` la descripción del subgrupo
(`SUBGRUPOS.DESCRIPCION`) del artículo de la fila (`ARTICULOS.COD_SUBGRUPO` del artículo de
`DET_COMPROBANTES`), en todas las filas que informan un artículo en `CONCEPTO`, de los dos bloques del SP.

#### Scenario: NC de bonificación (bloque 1)
- **WHEN** se ejecuta `PROC_LISTADO_BONIFICA_CONTABLES(FECHA_DESDE, FECHA_HASTA)` sobre un período con cuotas
  con `DESCUENTO <> 0` facturadas en una NC (`TIPO_COMPROBANTE = 'Nota de crédito'`)
- **THEN** cada fila de esa NC trae en `SUBGRUPO` la `DESCRIPCION` del `SUBGRUPOS` del artículo informado en
  `CONCEPTO` (ej. `ATAU-4400` → `FERETRO MEDIO MADERA`)

#### Scenario: Comprobante del bloque 1 que no es NC
- **WHEN** el comprobante de facturación de las cuotas con descuento no es `Nota de crédito`
- **THEN** cada fila de artículo igual trae su `SUBGRUPO`; el resto de las salidas se comporta como hoy

#### Scenario: NC de imputación de créditos inactivos (bloque 2)
- **WHEN** el período incluye NC de imputación (`CUOTAS.NRO_COMPROBANTE_IMPUTACION`) de créditos con
  `ESTADOS_DEUDAS.ACTIVA = 0`
- **THEN** cada fila de artículo de esa NC trae su `SUBGRUPO`

#### Scenario: Artículo sin subgrupo
- **WHEN** el artículo de la fila tiene `ARTICULOS.COD_SUBGRUPO` nulo o sin fila en `SUBGRUPOS`
- **THEN** la fila igual se devuelve, con `SUBGRUPO` en `NULL`

### Requirement: El resto del reporte no cambia
Agregar `SUBGRUPO` SHALL NOT modificar la cantidad de filas ni los valores de las demás salidas que
`PROC_LISTADO_BONIFICA_CONTABLES` devuelve en tepic-prod para los mismos parámetros. `SUBGRUPO` se agrega
como última salida.

#### Scenario: Mismo resultado salvo la columna nueva
- **WHEN** se ejecuta el SP con el mismo `FECHA_DESDE`/`FECHA_HASTA` antes y después del cambio
- **THEN** la cantidad de filas y los valores de las 27 salidas existentes coinciden, y solo se agrega `SUBGRUPO`
