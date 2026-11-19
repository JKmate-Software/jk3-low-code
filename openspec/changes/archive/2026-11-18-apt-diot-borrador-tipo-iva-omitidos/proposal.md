**Ticket JKmate:** #73822 -- Reporte para DIOT: comprobantes y traslado de IVA

# Proposal

## Why

En el borrador de la DIOT (`PROC_EXPORTAR_DIOT_BORRADOR`), los renglones de artículos que no se informan
en la DIOT (`ARTICULOS.OMITIR_EN_DIOT = 1`) igual muestran un `TIPO_IVA` ('EXENTO', 'IVA TASA 0%' o la
cuenta de traslado). Eso confunde el control del usuario: parece que esos renglones van a una columna de
la DIOT cuando en realidad se excluyen. En noviembre de 2026, `ND-0004` y `ND-0005` salen como 'EXENTO'
(4 renglones).

## What Changes

- `PROC_EXPORTAR_DIOT_BORRADOR` devuelve `TIPO_IVA` = NULL en los renglones cuyo artículo tiene
  `OMITIR_EN_DIOT = 1`, tanto en la rama de contado como en la de cuotas pagadas de facturas a crédito.
- El resto de las salidas de esos renglones (importes, `PORC_IVA`, retenciones, `IMPORTE_TASA_0`, etc.)
  no cambia, y los renglones siguen saliendo.
- Comisiones bancarias (`ARTICULO` NULL) y artículos con `OMITIR_EN_DIOT` NULL o 0: sin cambios.
- Firma sin cambios (2 entradas, 39 salidas).
- `PROC_EXPORTAR_DIOT` no cambia: ya excluye esos renglones antes de usar `TIPO_IVA`.
- **Excepción de entorno**: el script se aplica directo en tepic-prod, como el resto de los cambios de
  DIOT (design.md D1).

## Capabilities

### New Capabilities
<!-- Ninguna -->

### Modified Capabilities
- `exportar_diot/articulos-omitidos-diot`: el borrador sigue mostrando los renglones omitidos, pero con
  `TIPO_IVA` vacío (antes: "este cambio no modifica ese procedimiento").
- `exportar_diot/tasa-cero-no-objeto-diot`: el requisito "TIPO_IVA de control en los renglones sin IVA
  del borrador" pasa a excluir los renglones de artículos omitidos.

## Impact

- **Código/formulario**: ningún formulario cambia. La DIOT se exporta con el genérico
  `abm/exportador_excel` (webservices `PROC_EXPORTAR_DIOT_BORRADOR` y `PROC_EXPORTAR_DIOT`): el borrador
  exportado muestra `TIPO_IVA` vacío en esos renglones.
- **Tools MCP**: ninguna. No hay cambios estructurales de formulario.
- **Base de datos** (tepic-prod, `db-scripts/exportar_diot/`):
  - `pendientes/01-proc_exportar_diot_borrador_tipo_iva_omitidos.sql`: `CREATE OR ALTER PROCEDURE
    PROC_EXPORTAR_DIOT_BORRADOR`, misma firma, solo lógica interna. Sin cambios de esquema.
  - `rollback/tepic-prod-01-proc_exportar_diot_borrador_tipo_iva_omitidos-rollback.sql`: versión vigente.
- **Consumidores de objetos modificados**:
  - `JKMT_DONDE_SE_USA` no existe en tepic-prod: no se pudo correr.
  - `RDB$DEPENDENCIES` (tepic-prod): solo `PROC_EXPORTAR_DIOT` depende del borrador (riesgo BAJO: usa
    `TIPO_IVA` para separar el IVA no identificado, pero ya filtra los renglones omitidos antes, así que
    sus importes no cambian).
  - Webservice `PROC_EXPORTAR_DIOT_BORRADOR` en `abm/exportador_excel` (riesgo BAJO: firma igual, cambia
    solo el texto de `TIPO_IVA` en renglones omitidos).
- **Dependencias nuevas**: ninguna.
