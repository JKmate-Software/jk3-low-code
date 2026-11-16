**Tarea JKmate:** #6818 -- Analizar inclusión de comprobantes de proveedores exentos en la DIOT (Desarrollo Urbano de Tepic)
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

En la DIOT de Desarrollo Urbano de Tepic, todo lo que no lleva IVA sale en la columna 50 (exento). El
contador necesita separarlo en tres columnas: tasa 0% en la 51, exento en la 50 y no objeto de IVA en
la 52. Hoy el sistema no puede distinguir la tasa 0% del exento. Las facturas de agua y café se cargan
con el importe en `EXENTO` y sin alícuota. El no objeto (`NO_GRAVADO`) se pierde en el borrador, que
suma todo en `IMPORTE_BASE`.

## What Changes

- **Criterio de tasa 0%**: un renglón es tasa 0% cuando tiene la alícuota 102 ("IVA 0%", `ES_IVA` = 1).
  La alícuota se asigna por artículo en `ARTICULOS_TIPOS_ALICUOTAS.COD_ALICUOTA_COMPRA`. El cliente
  ya la creó y la asignó a CAFE-0899 y CAFE-0909. Desde ahora, la carga graba esos renglones con el
  importe en `DET_COMPROBANTES_PROVEEDORES.NETO` y una fila de la alícuota 102 con `IMPORTE` 0.
- `PROC_EXPORTAR_DIOT_BORRADOR` agrega al final dos columnas de salida:
  - `IMPORTE_TASA_0`: base de los renglones con alícuota 102;
  - `IMPORTE_NO_GRAVADO`: `DET_COMPROBANTES_PROVEEDORES.NO_GRAVADO`.

  En el bloque de crédito se prorratean por el pago, igual que la base. Las 34 columnas existentes no
  cambian.
- `PROC_EXPORTAR_DIOT`, en los renglones sin IVA:
  - la tasa 0% va a `P_COL_51`;
  - el no gravado va a `NO_OBJETO_IVA_NACIONAL` (columna 52), a través del parámetro `P_NO_GRAVADO` de
    `PRV_FORMATEAR_RENGLON_DIOT`, que hoy recibe 0;
  - el resto sigue en `P_COL_50` (exento).

  La firma no cambia (3 entradas / 54 salidas).
- **Corrección de datos de tepic-prod**: los comprobantes de octubre y noviembre de 2026 se cargaron
  antes de la alícuota nueva. Un script los deja igual que una carga nueva: pasa el importe de
  `EXENTO` a `NETO` en el renglón y en la cabecera, y agrega la fila de la alícuota 102 con importe 0.
  Alcanza a los renglones de artículos con alícuota de compra 102 que hoy tienen todo en `EXENTO`.
  Los corre a mano el desarrollador, con su reversión.
- `PRV_FORMATEAR_RENGLON_DIOT`, `PRV_CLASIFICAR_TERCERO` y el webservice `PROC_EXPORTAR_DIOT`
  (111741881) no cambian.

## Capabilities

### New Capabilities
- `exportar_diot/tasa-cero-no-objeto-diot`: separación, en el borrador DIOT y en la DIOT final, de los
  actos sin IVA en tasa 0% (columna 51), exento (columna 50) y no objeto (columna 52), más la
  corrección de los comprobantes ya cargados.

### Modified Capabilities
(ninguna: el reparto 22/23/36 de `exportar_diot/desglose-iva-acreditable-diot` y las comisiones de
`exportar_diot/iva-comisiones-bancarias-diot` no cambian)

## Impact

- **Código / formulario**: ningún formulario. Son dos SP de BD, consumidos por el webservice
  `PROC_EXPORTAR_DIOT` (111741881).
- **Consumidores**: `JKMT_DONDE_SE_USA` no existe en tepic y DESARROLLO no respondía al proponer
  (10.0.0.32 sin conexión). Se revisó `RDB$DEPENDENCIES` en tepic-prod:
  - `PROC_EXPORTAR_DIOT_BORRADOR`: lo usa solo `PROC_EXPORTAR_DIOT`, que se ajusta en este change.
    Agrega dos campos de resultado al final → **riesgo BAJO** para quien lo consulte directo
    (planilla o reporte fuera de JK3).
  - `PROC_EXPORTAR_DIOT` y su webservice `PROC_EXPORTAR_DIOT` (111741881): misma firma, cambia la
    lógica interna → **riesgo MEDIO**. Para los proveedores con tasa 0% o no objeto, parte del
    importe pasa de la columna 50 a la 51 o la 52.
  - `PRV_FORMATEAR_RENGLON_DIOT`: no se modifica. Ya ve el parámetro `P_NO_GRAVADO`.
- **Tools MCP**: ninguna de `jk3-*`.
- **Cambios de BD**:
  - `CREATE OR ALTER PROCEDURE` de los dos SP en `db-scripts/exportar_diot/pendientes/`, con respaldo
    en `rollback/`. Destino: DESARROLLO (flujo normal) y después tepic-prod a mano (design.md D1).
  - Corrección de datos de tepic-prod en `db-scripts/exportar_diot/otras-bases/`, con su reversión.
    No pasa por `pendientes/` → `aplicados/`.
- **Datos del cliente (fuera de los scripts)**: la alícuota 102 y su asignación a artículos las carga
  Tepic. Un artículo tasa 0% sin la alícuota asignada sigue saliendo como exento.
- **Dependencias**: no hay `dependencias.json` (no hay formulario).
