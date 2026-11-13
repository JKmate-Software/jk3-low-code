**Tarea JKmate:** #6690 -- Desarrollar reporte DIOT de comprobantes origen con traslado de IVA
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

La exportación DIOT de Desarrollo Urbano de Tepic (`PROC_EXPORTAR_DIOT`) manda todo el IVA acreditable
a la columna 22, sin distinguir el IVA identificado del no identificado. Para el IVA no identificado
la DIOT pide repartirlo entre las columnas 23 y 36 según un factor que define el contador. Además, el
IVA hoy se trunca a entero y se pierden los centavos.

## What Changes

- **BREAKING** `PROC_EXPORTAR_DIOT` recibe un tercer parámetro de entrada obligatorio,
  `P_FACTOR NUMERIC(18,4)`, que acepta valores entre 0 y 1. Si es `NULL` o está fuera de ese rango,
  el SP levanta la excepción nueva `EX_DIOT_FACTOR_INVALIDO`.
- El IVA de cada proveedor se separa según el `TIPO_IVA` que devuelve `PROC_EXPORTAR_DIOT_BORRADOR`:
  - `IVA IDENTIFICADO ACREDITABLE` → columna 22 (`IVA_ACREDITABLE_16`).
  - `IVA NO IDENTIFICADO ACREDITABLE` → columna 23 (`P_COL_23`) = IVA x `P_FACTOR`; columna 36
    (`P_COL_36`) = IVA - columna 23.
- **BREAKING** Las columnas de salida `IVA_ACREDITABLE_16`, `P_COL_23` y `P_COL_36` pasan de
  `INTEGER` a `NUMERIC(18,2)`, redondeadas a 2 decimales (`ROUND(x, 2)`) en vez de truncadas.
- Al webservice `PROC_EXPORTAR_DIOT` (`COD_METODO_WEBSERVICE` 111741881) se le agrega el parámetro
  `P_FACTOR` (`Numeric`), y su SQL pasa a `SELECT * FROM PROC_EXPORTAR_DIOT(@P_MES, @P_ANIO, @P_FACTOR)`.
- `PROC_EXPORTAR_DIOT_BORRADOR`, `PRV_FORMATEAR_RENGLON_DIOT`, `PRV_CLASIFICAR_TERCERO` y
  `PRV_ACT_CTAS_PROV_ALI` no cambian.

## Capabilities

### New Capabilities
- `exportar_diot/desglose-iva-acreditable-diot`: reparto del IVA acreditable de cada proveedor entre
  las columnas 22, 23 y 36 de la DIOT, según el tipo de IVA y el factor informado.

### Modified Capabilities
(ninguna)

## Impact

- **Base destino**: base local `tepic` (`firebird-clientes`, `E:\Bases\JARDINESTEPIC20261013.fdb`).
  Es una **excepción** a la regla "db-scripts solo en DESARROLLO", pedida por el desarrollador: los SP
  de DIOT no existen en DESARROLLO. Ver design.md, D1.
- **Código / formulario**: ningún formulario de tepic tiene linkeado el webservice (sin filas en
  `PROC_SIST_METODOS_WEBSERVICES` ni en `REPORTES_WEB_WEBSERVICES`). `JKMT_DONDE_SE_USA` no existe en
  tepic, así que los consumidores se buscaron a mano en `METODOS_WEBSERVICES.SSQL`:
  - Webservice `PROC_EXPORTAR_DIOT` (111741881), **riesgo ALTO**: se agrega un parámetro de entrada y
    cambia el tipo de 3 columnas de salida. Se actualiza en este change.
  - Quien consuma el webservice o lea el resultado (planilla o JS fuera de JK3), **riesgo ALTO**: las
    columnas 22, 23 y 36 pasan a tener decimales. No se encontró ningún consumidor en la base.
- **Tools MCP**: ninguna de `jk3-*`, porque `jk3-DESARROLLO` no apunta a tepic. El webservice se
  modifica en el IDE JK3 (o Jk3App) conectado a tepic.
- **Cambios de BD**: `CREATE OR ALTER EXCEPTION EX_DIOT_FACTOR_INVALIDO` y `CREATE OR ALTER PROCEDURE
  PROC_EXPORTAR_DIOT` en `db-scripts/exportar_diot/pendientes/proc_exportar_diot_factor_iva.sql`, con
  respaldo en `db-scripts/exportar_diot/rollback/proc_exportar_diot_factor_iva-rollback.sql`.
- **Dependencias**: no hay `dependencias.json` que actualizar (no hay formulario).
- **tepic-prod**: queda fuera de alcance. Ahí `PROC_EXPORTAR_DIOT` ya tiene `P_FACTOR` sin uso y el
  webservice lo llama con 2 parámetros, así que probablemente esté fallando hoy. El pase a producción
  se coordina aparte.
- **Nota de alcance**: la tarea 6690 deja "Fuera de alcance" el layout TXT de la DIOT. Este change
  toca justamente ese export, a pedido explícito del desarrollador.
