# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`). Leer `<form>/AGENTS.md` antes de empezar y design.md para las decisiones. Scripts en `db-scripts/modificarComprobantesProveedores/` (`pendientes/`, `rollback/`, `datos-prueba/`).

DESARROLLO no tiene tipos con `IVA_NO_COMPUTABLE = 1`: las pruebas del caso nuevo marcan temporalmente el tipo 10696 "Facturas Cajas Chicas" con `datos-prueba/tipo-iva-no-computable-cambio-art.sql` y lo revierten al final (3.5). El staging se carga con los SPs públicos, nunca con `INSERT` directo. Las pruebas que graban modifican el comprobante: avisar antes cuál se va a usar.

## 1. Respaldos (antes de aplicar nada)

- [x] 1.1 Extraer con `extract_ddl` de `jk3-TEPIC` la versión vigente y guardarla, envuelta en `SET TERM`, en:
  - `rollback/02-prv-calc-cambio-art-prov-iva-no-computable-rollback.sql` (`PRV_CALC_CAMBIO_ART_PROV`);
  - `rollback/03-proc-upd-cambio-art-reng-prov-iva-no-computable-rollback.sql` (`PROC_UPD_CAMBIO_ART_RENG_PROV`).

  Verificar contra `RDB$PROCEDURE_PARAMETERS` que no haya parámetros con `DEFAULT` omitidos y que el DDL extraído coincida con `aplicados/20261124-01-…` y `20261124-02-…` (base de los scripts 02 y 03). Nota en ambos: restaurar 03 antes que 02, y `DROP PROCEDURE PRV_ALI_CAMBIO_ART_PROV` al final.

## 2. Base de datos (DESARROLLO)

- [x] 2.1 Aplicar `pendientes/01-prv-ali-cambio-art-prov.sql` (crea `PRV_ALI_CAMBIO_ART_PROV`). Verificar `RDB$VALID_BLR` = 1 y, con un renglón gravado de un comprobante cualquiera y su staging cargado, que `SELECT * FROM PRV_ALI_CAMBIO_ART_PROV(...)` devuelve la alícuota del artículo con `BASE` = `TOTAL - percepciones` del renglón.
- [x] 2.2 Aplicar `pendientes/02-prv-calc-cambio-art-prov-iva-no-computable.sql`. Verificar `RDB$VALID_BLR` = 1 de `PRV_CALC_CAMBIO_ART_PROV`, `PROC_SET_CAMBIO_ART_RENG_PROV` y `PROC_UPD_CAMBIO_ART_RENG_PROV`, y que `RDB$DEPENDENCIES` siga listando solo esos dos públicos como dependientes.
- [x] 2.3 Aplicar `pendientes/03-proc-upd-cambio-art-reng-prov-iva-no-computable.sql`. Verificar `RDB$VALID_BLR` = 1 y que `COMPROBANTES_PROVEEDORES` siga sin triggers `BEFORE`/`AFTER UPDATE`.
- [x] 2.4 Regresión sin la marca (tipo 10696 todavía en 0): repetir sobre un contabilizado los casos de 3.1 del change archivado `apt-tarea-6935-exento-iva0-contabilizado` (misma alícuota → importes del original; otra alícuota → "no tiene la misma alícuota"; otra cuenta → mensaje de cuenta) y confirmar `TIPO_RECLASIF` 0. Un no contabilizado (22898) sigue recalculando como antes.

- [x] 2.5 (agregada al probar 3.2, design D6) Respaldo en `rollback/04-prv-calc-div-renglon-prov-iva-no-computable-rollback.sql` y aplicar `pendientes/04-prv-calc-div-renglon-prov-iva-no-computable.sql`. Verificar `RDB$VALID_BLR` = 1 de `PRV_CALC_DIV_RENGLON_PROV` y de sus llamadores (`PRV_CALC_CAMBIO_ART_PROV`, `PROC_INS_DIV_RENGLON_PROV`, `PROC_GET_CALC_DIV_RENG_PROV`) y repetir la regresión de 2.4 (con el tipo marcado, otra cuenta sigue rechazando).

## 3. Caso IVA no computable (DESARROLLO, tipo marcado)

- [x] 3.1 Correr el paso 1 de `datos-prueba/tipo-iva-no-computable-cambio-art.sql` (avisar antes) y elegir con `SELECT` un contabilizado del tipo 10696 con un renglón con `IVA` > 0 y, si existe, otro con percepciones o filas `ES_IVA = 0`. Buscar artículos de la misma `COD_CUENTA_COMPRA` con otra alícuota y 'Exento'.
- [x] 3.2 Previsualización (`PROC_SET_CAMBIO_ART_RENG_PROV`) con un artículo de otra alícuota y con uno 'Exento' de la misma cuenta → `RESULTADO` 1, `TOTAL` y percepciones del original, `NETO + IVA + EXENTO + NO_GRAVADO` = `TOTAL - percepciones`, importes según el artículo nuevo, `TIPO_RECLASIF` 3 (`SELECT C.TIPO_RECLASIF FROM PRV_CALC_CAMBIO_ART_PROV(...)`). Con otra cuenta → mensaje de cuenta.
- [x] 3.3 Rechazos: si hay un artículo de la misma cuenta con `IMPUESTO` o percepción configurada para el proveedor, → mensaje "impuestos o percepciones que cambiarían el asiento"; un artículo sin alícuota de compra sobre un renglón exento → mensaje de "no tiene alícuota de compra". Si no hay datos para alguno, dejarlo anotado para la prueba en Tepic.
- [x] 3.4 Grabación (`PROC_UPD_CAMBIO_ART_RENG_PROV`) del caso 16% → Exento (u otra alícuota disponible). Registrar antes y después: renglón, `DET_COMPROBANTES_PROV_ALICUOTAS` del comprobante (`ORDEN`, `ORDEN_DETALLE`, `COD_ALICUOTA`, `ES_IVA`, `IMPORTE`), `NETO`/`IVA`/`EXENTO`/`NO_GRAVADO`/`TOTAL` de la cabecera, cuotas, `ASIENTOS_MODULOS`/`IMPUTACIONES_DET_MOD`. Esperado: filas `ES_IVA = 1` del artículo nuevo vinculadas al renglón nuevo (ninguna al `ORDEN` borrado), `ES_IVA = 0` trasladadas sin cambios, cabecera ajustada por diferencia con el mismo `TOTAL`, cuotas y asientos iguales.
- [x] 3.5 Revertir la marca con el paso 2 de `datos-prueba/tipo-iva-no-computable-cambio-art.sql` y verificar `IVA_NO_COMPUTABLE` = 0 en el tipo 10696.

## 4. Formulario

- [x] 4.1 Sin cambios de controles, eventos ni JS (proposal, Impact). Verificar que `calcularCambioArticulo` y `confirmarCambioArticulo` de `<form>/eventos/1111210261-FORM_SCRIPTS.js` siguen llenando `GRILLA_CAMBIO_ARTICULO` con lo que devuelve la base y mostrando `MENSAJE_ERROR`. Sin cambios estructurales, no hace falta `compilar_y_previsualizar`.

## 5. Testing

### Testing automatizado (Playwright)
- [x] 5.1 Smoke del formulario: `npm test -- -g "modificarComprobantesProveedores"`. Ya está en `playwright/formularios.json`; no hay spec nuevo.

### Testing con Claude in Chrome (DESARROLLO)
- [x] 5.2 Con el tipo 10696 marcado (antes de 3.5) y un contabilizado distinto del de 3.4: `BTNCAMBIARARTICULO` abre el modal; un artículo de otra alícuota de la misma cuenta muestra la previsualización recalculada (sin el `BSAlert` de alícuota); al confirmar, el renglón nuevo aparece al final con el mismo `TOTAL`.

### Verificación manual
- [x] 5.3 El desarrollador confirma, con el comprobante de 3.4 o 5.2, que el asiento contable (impresión de asiento del formulario) quedó igual después del cambio.

## Workflow follow-up

- **Prueba en Tepic** (tepic-test o copia de tepic-prod, con ok aparte del desarrollador): un contabilizado de un tipo con `IVA_NO_COMPUTABLE = 1` (p. ej. 'FCON'), casos 16% → Exento, Exento → 16%, un renglón con retención (hay 12 en tepic-prod) y un artículo de otra cuenta (rechazado). Rechazo por `IMPUESTO`/percepción del artículo nuevo: sin datos en DESARROLLO (3.3), probarlo acá si hay un artículo con alícuota de otro tipo. Verificar asiento sin cambios y, después, el borrador de la DIOT del período.
- **Migración**: aplicar 01, 02 y 03 en ese orden; requiere los SPs del change `apt-tarea-6935-exento-iva0-contabilizado` en el destino.
