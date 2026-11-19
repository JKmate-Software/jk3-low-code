**Tarea JKmate:** #6818 -- Analizar inclusión de comprobantes de proveedores exentos en la DIOT (Desarrollo Urbano de Tepic)
**Ticket JKmate:** #73822 -- Reporte DIOT de comprobantes origen con traslado de IVA

# Proposal

## Why

El change `ap-diot-tasa-cero-no-objeto` corrigió en tepic-prod solo los renglones de CAFE-0899 y
CAFE-0909, los dos artículos que ya tenían la alícuota 102 (IVA 0%). Otros proveedores que venden
productos a tasa 0% siguen cargados como exentos. Embotelladora del Nayar (`COD_PROVEEDOR` 10258), por
ejemplo, tiene desde el 2026-10-01 182 renglones con `EXENTO` > 0 (ARTV-0049, ARTV-0050, CAFE-0898,
CAFE-0940, CAFE-0945/0946/0948/0949, CAFE-0997, CAFE-1031) y 3 con `NO_GRAVADO` > 0 (CAFE-1030). Sus
artículos tienen `CONDICION_IMPUESTO_VENTA` 'Exento' o 'No gravado' y ninguna fila en
`ARTICULOS_TIPOS_ALICUOTAS`. Por eso la DIOT los informa en la columna 50 y no en la 51, y las compras
nuevas se seguirán cargando igual.

Hace falta una herramienta descartable que deje un proveedor completo a tasa 0%: sus comprobantes, sus
artículos y su propia configuración. Así se puede correr proveedor por proveedor cuando la contadora
los identifique.

## What Changes

- SP descartable `TMP_CORREGIR_TASA0_PROVEEDOR(P_COD_PROVEEDOR, P_FECHA_DESDE)` para tepic-prod. Se
  crea a mano, se ejecuta por proveedor y se borra al terminar. Por cada llamada:
  1. **Artículos**: los artículos de los renglones a corregir con `CONDICION_IMPUESTO_VENTA` 'Exento' o
     'No gravado' pasan a 'Gravado' y quedan con una única fila en `ARTICULOS_TIPOS_ALICUOTAS`, copiada
     de la de CAFE-0909 (tipo 55, alícuota de compra y venta 102, `LIQUIDA_AUTOMATICAMENTE` 1).
  2. **Renglones**: en los comprobantes no anulados del proveedor desde `P_FECHA_DESDE`, cada renglón
     con `EXENTO` o `NO_GRAVADO` > 0, `NETO` = 0, `IVA` = 0, sin fila de alícuota y cuyo artículo
     tiene alícuota de compra 102 pasa `EXENTO + NO_GRAVADO` a `NETO` (renglón y cabecera). Además
     recibe una fila en `DET_COMPROBANTES_PROV_ALICUOTAS` con la alícuota 102, `IMPORTE` 0 y `DETALLE`
     'IVA 0% AJUSTE T6818 PROV'.
  3. **Proveedor**: si no tiene el tipo de alícuota 55 en `PROVEEDORES_TIPOS_ALICUOTAS`, se le agrega
     con el mismo `LIQUIDA` que tiene el proveedor 10258 (hoy 0).
  Devuelve `RESULTADO`/`MENSAJE_ERROR` y la cantidad de artículos, renglones, comprobantes e importe
  corregidos. Es idempotente.
- Respaldo previo por proveedor (rollback) y verificación antes del `COMMIT`.

## Capabilities

### New Capabilities
<!-- ninguna -->

### Modified Capabilities
- `exportar_diot/tasa-cero-no-objeto-diot`: se agrega el requirement de la corrección por proveedor
  (artículos, renglones y configuración del proveedor), complementario a la corrección por artículo
  de octubre y noviembre. Además, `PROC_EXPORTAR_DIOT_BORRADOR` devuelve en `TIPO_IVA` si un renglón
  sin IVA es tasa 0% o exento (design.md D8). Se suma la variante por lote de artículos
  `TMP_CORREGIR_IVA_LOTE_ART`, que deja un lote como tasa 0% o como exento (design.md D10).

## Impact

- **Código/formulario**: ninguno. No cambia `JK3-ADA/Forms/` ni los SP de la DIOT
  (`PROC_EXPORTAR_DIOT_BORRADOR`, `PROC_EXPORTAR_DIOT`). Esos SP ya leen la alícuota 102 como tasa
  0%, así que los renglones corregidos pasan solos a la columna 51.
- **Tools MCP**: ninguna.
- **Base de datos**: `CREATE OR ALTER` de `PROC_EXPORTAR_DIOT_BORRADOR` (misma firma, `TIPO_IVA` de
  control, design.md D8), primero en DESARROLLO (`db-scripts/exportar_diot/pendientes/`) y después en
  tepic-prod. Fuera de eso, sin cambios de esquema permanentes. En tepic-prod, a mano por el desarrollador:
  `CREATE` del SP `TMP_CORREGIR_TASA0_PROVEEDOR`, una ejecución por proveedor, `COMMIT` y `DROP`. Es
  DML sobre `COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROVEEDORES`,
  `DET_COMPROBANTES_PROV_ALICUOTAS`, `ARTICULOS`, `ARTICULOS_TIPOS_ALICUOTAS` y
  `PROVEEDORES_TIPOS_ALICUOTAS`. Script en `db-scripts/exportar_diot/otras-bases/`, fuera del flujo
  `pendientes/` → `aplicados/`, como el del change anterior.
- **Efecto colateral buscado**: los artículos corregidos quedan como tasa 0% para todos los
  proveedores. Las compras nuevas a cualquier proveedor se cargan con `NETO` y la alícuota 102. Los
  comprobantes ya cargados de otros proveedores con esos artículos no cambian: se corrigen corriendo
  el SP para cada proveedor.
- **Asiento contable**: sin cambios (mismo total y mismas cuentas, ver D6 del change anterior).
- **Dependencias nuevas** (`dependencias.json`): ninguna.
