**Tarea JKmate:** #6818 -- Analizar inclusión de comprobantes de proveedores exentos en la DIOT (Desarrollo Urbano de Tepic)
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

En la DIOT de Desarrollo Urbano de Tepic, todo lo que no lleva IVA sale en la columna 50 (exento). El
contador necesita separarlo en tres columnas: tasa 0% en la 51, exento en la 50 y no objeto de IVA en
la 52. Hoy el sistema no puede distinguir la tasa 0% del exento. Las facturas de agua y café se cargan
con el importe en `EXENTO` y sin alícuota. El no objeto (`NO_GRAVADO`) se pierde en el borrador, que
suma todo en `IMPORTE_BASE`.

Regla de la contadora (2026-11-16), que define el reparto:
- **Proveedores no objeto de IVA** (`PROVEEDORES.COD_CAT_IVA` = 2, "No responsable"): sus comprobantes
  no llevan IVA y van en una columna aparte, la 52.
- **Proveedores que liquidan IVA** (el resto): cada artículo liquida según su configuración: 16%, 0%
  (alícuota 102) o exento. El exento no genera fila en `DET_COMPROBANTES_PROV_ALICUOTAS`.

Una primera versión (2026-11-16, migración codScript 25) mandaba a la columna 52 el `NO_GRAVADO` de
cada renglón. Eso llevaba a "no objeto" consumos de proveedores que liquidan IVA (OXXO, gasolineras,
Facebook). La contadora la descartó y se corrige en este mismo change.

## What Changes

- **Criterio de tasa 0%**: un renglón es tasa 0% cuando tiene la alícuota 102 ("IVA 0%", `ES_IVA` = 1).
  La alícuota se asigna por artículo en `ARTICULOS_TIPOS_ALICUOTAS.COD_ALICUOTA_COMPRA`. El cliente
  ya la creó y la asignó a CAFE-0899 y CAFE-0909. Desde ahora, la carga graba esos renglones con el
  importe en `DET_COMPROBANTES_PROVEEDORES.NETO` y una fila de la alícuota 102 con `IMPORTE` 0.
- `PROC_EXPORTAR_DIOT_BORRADOR` agrega al final cuatro columnas de salida:
  - `IMPORTE_TASA_0`: base de los renglones con alícuota 102;
  - `IMPORTE_NO_GRAVADO`: `DET_COMPROBANTES_PROVEEDORES.NO_GRAVADO` (informativo, la DIOT no lo usa);
  - `COD_CAT_IVA`: categoría de IVA del proveedor (`PROVEEDORES.COD_CAT_IVA`). En los renglones de
    comisión bancaria, la del banco como proveedor;
  - `CAT_IVA`: el texto de esa categoría (`CAT_IVA.CAT_IVA`, por ejemplo 'LIQUIDA IVA' o 'NO OBJETO DE
    IVA'), para que quien controla el borrador vea la categoría del proveedor sin buscar el código.

  En el bloque de crédito los importes se prorratean por el pago, igual que la base. Las 34 columnas
  existentes no cambian.
- `PROC_EXPORTAR_DIOT`, en los renglones sin IVA de cada proveedor:
  - si el proveedor es no objeto (`COD_CAT_IVA` = 2), toda la base va a `NO_OBJETO_IVA_NACIONAL`
    (columna 52), a través del parámetro `P_NO_GRAVADO` de `PRV_FORMATEAR_RENGLON_DIOT`, que hoy
    recibe 0; las columnas 50 y 51 quedan en 0;
  - si liquida IVA, la tasa 0% va a `P_COL_51` y el resto (incluido el no gravado) a `P_COL_50`
    (exento); la columna 52 queda en 0.

  Los renglones con IVA siguen en la columna 12. La firma no cambia (3 entradas / 54 salidas).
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
    Agrega cuatro campos de resultado al final → **riesgo BAJO** para quien lo consulte directo
    (planilla o reporte fuera de JK3).
  - `PROC_EXPORTAR_DIOT` y su webservice `PROC_EXPORTAR_DIOT` (111741881): misma firma, cambia la
    lógica interna → **riesgo MEDIO**. Para los proveedores con tasa 0%, parte del importe pasa de la
    columna 50 a la 51. Para los no objeto, todo su importe sin IVA pasa a la 52. La columna 52
    depende de que la categoría de IVA de cada proveedor esté bien cargada.
  - `PRV_FORMATEAR_RENGLON_DIOT`: no se modifica. Ya ve el parámetro `P_NO_GRAVADO`.
- **Tools MCP**: ninguna de `jk3-*`.
- **Cambios de BD**:
  - `CREATE OR ALTER PROCEDURE` de los dos SP en `db-scripts/exportar_diot/pendientes/`, con respaldo
    en `rollback/`. Destino: DESARROLLO (flujo normal) y después tepic-prod por migración (design.md
    D1).
  - La primera versión ya está aplicada en DESARROLLO y en tepic-prod (codScript 25). La regla por
    categoría va en dos scripts nuevos (03 y 04), con su respaldo y una migración nueva.
  - Corrección de datos de tepic-prod en `db-scripts/exportar_diot/otras-bases/`, con su reversión.
    No pasa por `pendientes/` → `aplicados/`.
- **Datos del cliente (fuera de los scripts)**: la alícuota 102 y su asignación a artículos las carga
  Tepic. Un artículo tasa 0% sin la alícuota asignada sigue saliendo como exento. La categoría de IVA
  de cada proveedor también la carga Tepic: un proveedor no objeto sin `COD_CAT_IVA` = 2 sale como
  exento.
- **Dependencias**: no hay `dependencias.json` (no hay formulario).
