# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`). Leer `<form>/AGENTS.md` antes de empezar y ver design.md para las decisiones. Los scripts están en `db-scripts/modificarComprobantesProveedores/` (`pendientes/` y `rollback/`).

**Alcance de las pruebas (decisión del desarrollador, 2026-11-24): en DESARROLLO solo se prueba la regresión.** DESARROLLO no tiene la alícuota 102, el tipo 55 ni artículos de IVA 0%, así que el par Exento ↔ IVA 0% (`TIPO_RECLASIF` 1 y 2) no se puede ejercitar ahí. Se prueba cuando se migre a Tepic (ver "Workflow follow-up").

Comprobantes de prueba en DESARROLLO:
- **Contabilizado**: el 7327 (renglón 1, `EDIF-1056`), u otro contabilizado si ese renglón ya se cambió en la 6892. Antes de usarlo, buscar con `SELECT` uno cuyo renglón tenga filas en `DET_COMPROBANTES_PROV_ALICUOTAS` (`ORDEN_DETALLE` = renglón), para probar el traslado.
- **No contabilizado**: el 22898.

El staging se carga con los SPs públicos, nunca con `INSERT` directo. Las pruebas que graban (`PROC_UPD_CAMBIO_ART_RENG_PROV`) modifican el comprobante: avisar antes cuáles se van a usar.

## 1. Respaldos (antes de aplicar nada)

- [x] 1.1 Extraer con `extract_ddl` de `jk3-TEPIC` la versión vigente de cada SP y guardarla, envuelta en `SET TERM`, en:
  - `rollback/01-prv-calc-cambio-art-prov-exento-iva0-rollback.sql` (`PRV_CALC_CAMBIO_ART_PROV`);
  - `rollback/02-proc-upd-cambio-art-reng-prov-alicuotas-rollback.sql` (`PROC_UPD_CAMBIO_ART_RENG_PROV`).

  Verificar contra `RDB$PROCEDURE_PARAMETERS` que no haya parámetros con `DEFAULT` omitidos. Nota en el rollback de 01: restaurarlo exige restaurar antes el de 02, porque el 02 lee `TIPO_RECLASIF`.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 Aplicar `pendientes/01-prv-calc-cambio-art-prov-exento-iva0.sql`. Verificar:
  - `RDB$VALID_BLR` = 1 de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`;
  - con `RDB$DEPENDENCIES`, que sus únicos dependientes siguen siendo esos dos públicos.
- [x] 2.2 Aplicar `pendientes/02-proc-upd-cambio-art-reng-prov-alicuotas.sql`. Verificar `RDB$VALID_BLR` = 1 de `PROC_UPD_CAMBIO_ART_RENG_PROV`, y que `COMPROBANTES_PROVEEDORES` no tenga triggers `BEFORE`/`AFTER UPDATE` que reaccionen al ajuste de `NETO`/`EXENTO` (en DESARROLLO solo tiene `BEFORE INSERT`; repetir el chequeo en tepic-prod antes de migrar).

## 3. Regresión en DESARROLLO

- [x] 3.1 Previsualización en el contabilizado (`PROC_SET_CAMBIO_ART_RENG_PROV`) con el mismo artículo y casos que la 6892:
  - artículo de la misma cuenta y la misma alícuota → `RESULTADO` 1 con los importes y el `COD_CENTRO_COSTO` del original;
  - misma cuenta y otra alícuota → `RESULTADO` 0 con "no tiene la misma alícuota";
  - otra cuenta → `RESULTADO` 0 con el mensaje de la cuenta.

  `SELECT C.TIPO_RECLASIF FROM PRV_CALC_CAMBIO_ART_PROV(...)` → 0 en los tres casos.
- [x] 3.2 Renglón exento puro de un contabilizado (buscar uno con `SELECT`) y artículo 'Gravado' sin alícuota de la misma cuenta (si no hay, uno 'Exento' de la misma cuenta) → la previsualización conserva los importes del original y `TIPO_RECLASIF` es 0 (escenario "Gravado sin alícuota no forma el par" y "Contabilizado sin base gravable").
- [x] 3.3 Grabación en el contabilizado elegido, con un artículo válido de 3.1. Registrar antes y después:
  - las filas de `DET_COMPROBANTES_PROV_ALICUOTAS` del comprobante (`ORDEN`, `ORDEN_DETALLE`, `COD_ALICUOTA`, `IMPORTE`) y sus `DET_COMPRO_PROV_ALI_COND_CC`;
  - `DET_COMPRO_PROV_COND_CC`;
  - `NETO`/`EXENTO`/`TOTAL` de la cabecera;
  - `ASIENTOS_MODULOS`/`IMPUTACIONES_DET_MOD`;
  - la suma de `TOTAL` del detalle.

  Resultado esperado: las filas de alícuota y sus condicionales quedan con `ORDEN_DETALLE` = el renglón nuevo, con el mismo `ORDEN`, `COD_ALICUOTA` e `IMPORTE`, y ninguna queda vinculada al `ORDEN` borrado. Las condicionales de centro de costo pasan al `ORDEN` nuevo. La cabecera, los asientos y los totales no cambian.
- [x] 3.4 No contabilizado (22898): un cambio de artículo sigue borrando las condicionales del renglón y el asiento de módulo, y no toca `DET_COMPROBANTES_PROV_ALICUOTAS`. Una previsualización con otra alícuota recalcula `NETO`/`IVA` como antes.

## 4. Formulario

- [x] 4.1 Sin cambios de controles, eventos ni JS (design.md D4). Verificar que `calcularCambioArticulo` y `confirmarCambioArticulo` de `<form>/eventos/1111210261-FORM_SCRIPTS.js` siguen leyendo `RESULTADO`/`MENSAJE_ERROR` y llenan `GRILLA_CAMBIO_ARTICULO` con lo que devuelve la base. No hace falta `compilar_y_previsualizar` porque no hay cambios estructurales.

## 5. Testing

### Testing automatizado (Playwright)
- [x] 5.1 Smoke del formulario: `npm test -- -g "modificarComprobantesProveedores"`. Ya está en `playwright/formularios.json`, así que no hay spec nuevo.

### Testing con Claude in Chrome (DESARROLLO)
- [x] 5.2 Con un contabilizado distinto del usado en 3.3:
  - `BTNCAMBIARARTICULO` abre el modal;
  - un artículo de otra alícuota muestra el `BSAlert` de alícuota;
  - uno válido muestra la previsualización con los importes del original;
  - al confirmar, el renglón nuevo aparece al final con el mismo `TOTAL`.

### Verificación manual
- [x] 5.3 El desarrollador confirma, con el comprobante de 3.3, que el asiento contable (botón de imprimir asiento del formulario) quedó igual después del cambio.
  - Confirmado (2026-11-24) con el contabilizado de 5.2 (22606, `0-0000-00000177`) en lugar del 22832: el reporte de asientos de módulos coincide con `IMPUTACIONES_DET_MOD` del asiento 430708 (4994 / CC 142 / 11.200, 4261 / 1.792, 3990 / 140 al haber) y cuadra (12.992).

## Workflow follow-up

- **Prueba del par en Tepic**: al migrar a Tepic, antes de habilitarlo para el usuario, probar en tepic-test o en una copia de tepic-prod (con ok aparte del desarrollador, fuera de `db-scripts/`) con un contabilizado de un proveedor con tipo de alícuota 55 y un par de artículos de la misma cuenta (pares Exento/102 en las cuentas 5094, 5080 y 5093, entre otras):
  - **Exento → 0%**: renglón nuevo con `NETO` = total y `EXENTO` 0, una fila 102/55 con `IMPORTE` 0 y `ORDEN_DETALLE` = renglón nuevo, cabecera con `NETO` +T y `EXENTO` −T, y asiento sin cambios.
  - **0% → Exento**: lo inverso, sin fila 102.
  - **0% → 16%**: rechazado.
- **Migración**: se aplica primero el 01 y después el 02, y requiere que los SPs de la 6892 estén aplicados en el destino.
