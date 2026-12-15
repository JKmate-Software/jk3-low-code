**Tarea JKmate:** #6597 -- Agregar NRO_DOCUMENTO_SOPORTE del comprobante de proveedor a PROC_LIST_CONTROL_ASI_CONTABLE

# Proposal

## Why

Plenitud necesita ver en el control de asientos contables el número de documento soporte
(`COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE`) de los asientos que vienen de comprobantes de
proveedor. `PROC_LIST_CONTROL_MOV_CONTABLE` ya lo devuelve, pero `PROC_LIST_CONTROL_ASI_CONTABLE` no.
Además, la versión del SP que corre en Plenitud es más nueva que la de DESARROLLO. Hay que traerla
antes de agregar el campo para que DESARROLLO sea la fuente de la versión que se despliega.

## What Changes

- `PROC_LIST_CONTROL_ASI_CONTABLE` en DESARROLLO pasa a la versión de Plenitud (base `plenitud`),
  que difiere de la actual en:
  - No agrupa por asiento/cuenta/ítem: devuelve una fila por renglón de `DET_ASIENTOS`. Hoy agrupa
    con `GROUP BY` y `SUM`.
  - `CLIENTE_PROVEEDOR` sale de `DET_ASIENTOS.TERCERO` y `NRO_COMPROBANTE` de
    `DET_ASIENTOS.NRO_COMPROBANTE`. Hoy salen de búsquedas en `CLIENTES`/`PROVEEDORES`/`EMPLEADOS` y
    de un `COALESCE` sobre `ASIENTOS_MODULOS`/`COMPROBANTES_PROVEEDORES`/`MOVIMIENTOS_FONDOS`.
  - Salidas nuevas: `COD_ASIENTO`, `CAT_CENTRO_COSTO`, `AGRUPACION_CAT_CENTRO_COSTO`,
    `AREA_CENTRO_COSTO`, `COND_IMPOSITIVA_CC` (desde `VW_CENTROS_COSTOS`) y `COMPORTAMIENTO` (desde
    `TIPOS_CUENTAS`).
- Se agrega la salida `NRO_DOCUMENTO_SOPORTE INTEGER`, con el valor de
  `COMPROBANTES_PROVEEDORES.NRO_DOCUMENTO_SOPORTE` cuando el asiento tiene
  `ASIENTOS_MODULOS.COD_COMPROBANTE_PROVEEDOR`, y `NULL` en los demás casos.
- Los parámetros de entrada no cambian. Las salidas existentes conservan su nombre y tipo. Solo se
  agregan columnas al final.

## Capabilities

### New Capabilities
- `mayor_contabilidad/listado-control-asientos-contables`: contrato de salida de
  `PROC_LIST_CONTROL_ASI_CONTABLE` (qué filas y columnas devuelve el control de asientos contables
  del Libro Mayor).

### Modified Capabilities
<!-- Ninguna: filtros-opcionales-listados-contables no cambia. -->

## Impact

- **Formulario afectado**: `abm/mayor_contabilidad` (codProceso `100841194`, Libro Mayor), sin
  cambios estructurales. Consume el SP por el webservice `PROC_LIST_CONTROL_ASI_CONTABLE`
  (`SELECT *`), así que recibe las columnas nuevas sin tocar el formulario. No se agregan columnas
  de grilla: queda fuera de alcance según la tarea.
- **Tools MCP**: ninguna de estructura. No hay controles, eventos ni compilación.
- **Cambios de BD**: `CREATE OR ALTER PROCEDURE PROC_LIST_CONTROL_ASI_CONTABLE` (destructivo sobre
  un objeto existente, con rollback). Script:
  `db-scripts/mayor_contabilidad/pendientes/proc-list-control-asi-contable-nro-doc-soporte.sql`.
  Sin cambios de esquema de tablas.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores (`JKMT_DONDE_SE_USA` + `get_dependencies`)**. La firma de entrada no cambia, pero
  cambia la lógica interna (granularidad de filas y origen de `CLIENTE_PROVEEDOR`/`NRO_COMPROBANTE`),
  así que el riesgo es **MEDIO**:
  - `abm/mayor_contabilidad` (riesgo MEDIO): `FORM_SCRIPTS` y la definición del webservice
    `PROC_LIST_CONTROL_ASI_CONTABLE`. Va a recibir más filas (sin agrupar) y, en DESARROLLO,
    `CLIENTE_PROVEEDOR`/`NRO_COMPROBANTE` en `NULL` (ver abajo).
  - `LIST_SALDO_CUENTAS_3RO_ACUM` (riesgo MEDIO): SP de DESARROLLO que lee `DEBE`, `HABER`,
    `CLIENTE_PROVEEDOR`, `CUIT`, `COD_CUENTA` y otras columnas por nombre. Los totales de
    `DEBE`/`HABER` no cambian al desagrupar, pero `CLIENTE_PROVEEDOR` pasa a depender de
    `DET_ASIENTOS.TERCERO`. En Plenitud este SP ya no llama a `PROC_LIST_CONTROL_ASI_CONTABLE`.
- **Datos en DESARROLLO**: `DET_ASIENTOS.TERCERO` y `DET_ASIENTOS.NRO_COMPROBANTE` están vacías en
  los 38.447 renglones, y no existen `PROC_ACT_TERCERO` ni los triggers `TR_CLIENTES_AU_DOCUMENTO`,
  `TR_PROVEEDORES_AU_CUIT` y `TR_EMPLEADOS_AU_DOCUMENTO` que en Plenitud las mantienen. Con esta
  versión, `CLIENTE_PROVEEDOR` y `NRO_COMPROBANTE` salen en `NULL` en DESARROLLO y en cualquier
  cliente sin ese mecanismo. Portar el llenado queda fuera de alcance, por decisión del
  desarrollador.
