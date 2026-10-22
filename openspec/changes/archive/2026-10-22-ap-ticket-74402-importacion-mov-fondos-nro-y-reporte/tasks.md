# Tasks

Scripts en `db-scripts/importacion_movimientos_fondos/pendientes/`, base destino DESARROLLO, en el orden
01 a 05 (ver design.md, decisión 5). `jkmate-apply` pide confirmación antes de ejecutarlos.

## 1. Base de datos (DESARROLLO)

- [x] 1.1 Agregar `COD_PROVEEDOR`, `COD_CLIENTE`, `COD_EMPLEADO` (dominio `T_CLAVE_UNICA`) a `SEMI_IMPORTA_MOV_FONDO_CC` con `pendientes/01-SEMI_IMPORTA_MOV_FONDO_CC-terceros.sql`; verificar con `SELECT RDB$FIELD_NAME FROM RDB$RELATION_FIELDS WHERE RDB$RELATION_NAME = 'SEMI_IMPORTA_MOV_FONDO_CC'` que aparecen las 3 columnas
- [x] 1.2 Extraer la versión actual de DESARROLLO de `PROC_SET_IMPORTA_MOV_FONDO_CC` (`extract_ddl` / `isql -x`) a `rollback/02-PROC_SET_IMPORTA_MOV_FONDO_CC-rollback.sql`; verificar que el archivo tiene la firma de 10 entradas y 2 salidas (`RESULTADO`, `MENSAJE_ERROR`) y el cuerpo completo
- [x] 1.3 Aplicar `pendientes/02-PROC_SET_IMPORTA_MOV_FONDO_CC.sql`; verificar con `describe-procedure` que devuelve las 7 salidas (`RESULTADO`, `TOTAL_MOVIMIENTO`, `TOTAL_DEBE`, `TOTAL_HABER`, `CANTIDAD_DEBE`, `CANTIDAD_HABER`, `CANTIDAD_PERSONAS_ASOC`)
- [x] 1.4 Crear `PROC_GET_IMPORTA_MOV_FONDO_CC` con `pendientes/03-PROC_GET_IMPORTA_MOV_FONDO_CC.sql`; verificar con `describe-procedure` (1 entrada `FILTRO`, 8 salidas)
- [x] 1.5 Crear `PROC_VALIDA_IMPORTA_MOV_FONDO` con `pendientes/04-PROC_VALIDA_IMPORTA_MOV_FONDO.sql` (versión Plenitud + regla nueva); verificar con `describe-procedure` y que el fuente contiene los tres mensajes nuevos `ERROR: La cuenta ... asigna tercero`, `... no se informó el centro de costo` y `... no se informó la sucursal`
- [x] 1.6 Crear `PROC_UPD_IMPORTA_MOV_FONDO_CC` con `pendientes/05-PROC_UPD_IMPORTA_MOV_FONDO_CC.sql`; verificar con `describe-procedure` (7 entradas; salidas `RESULTADO`, `MENSAJE_ERROR`, `COD_MOVIMIENTO_FONDO`) y que `JKMT_DONDE_SE_USA('PROC_UPD_IMPORTA_MOV_FONDO_CC', NULL, NULL, NULL)` devuelve el webservice del formulario
- [x] 1.7 Probar la validación en BD con datos de prueba (`datos-prueba/`, fuera del flujo de confirmación): un `FILTRO` con una fila de cuenta que asigna tercero sin RUT, otra de cuenta que asigna centro de costo sin centro de costo y otra sin sucursal; verificar que `PROC_VALIDA_IMPORTA_MOV_FONDO` devuelve `RESULTADO` 0 y que `SEMI_IMPORT_RDO_MOV_FONDO_CC` tiene las tres filas `ERROR:`; con las filas corregidas, `RESULTADO` 1

## 2. Formulario: número de comprobante

- [x] 2.1 Vincular el webservice `PROC_GET_PROX_NRO_COMPROB_REAL2` (10020614) con `linkear_webservice_formulario`; verificar que aparece en `dependencias/dependencias.json`
- [x] 2.2 Editar `eventos/100841289-100844343-TALONARIO_ONSELECTITEM.js` (escritura del código completo, relectura en frío contra el original): con talonario, llamar `PROC_GET_PROX_NRO_COMPROB_REAL2` (`COD_TALONARIO_ENTRA`) y cargar `NRO_COMPROBANTE` con `$("#nroComprobante").setNroComprobante(...)` (chequeando `resultados.length`); comentar con fecha las llamadas a `getLetrayPtoVentaXTalonario` y `getNroAEmitirTalonario`; `BSAlert` en el error; sin talonario, `setNroComprobante("")`. Verificar en el formulario que, para un talonario con comprobantes, el número mostrado es el último de `COMPROBANTES` + 1
- [x] 2.3 Si `getLetrayPtoVentaXTalonario` y `getNroAEmitirTalonario` ya no se usan en ningún evento (grep en `eventos/`), dejar constancia en `design.md`; no se desvinculan sin ok del desarrollador

## 3. Formulario: limpieza e impresión

- [x] 3.1 Vincular el webservice `PROC_GET_FORMATO_COMPROBANTE` (111741472) con `linkear_webservice_formulario`; verificar en `dependencias/dependencias.json`
- [x] 3.2 En `eventos/100841289-FORM_SCRIPTS.js` agregar `limpiarFormulario()` (tipoCbte, talonario oculto, nroComprobante, concepto, `inputFileToLoad` y `file`, `grillaDatosImportacion`, `grillaResultados`, `stTotal`, `stTotalDebe`, `stTotalHaber`, `stCantTerceros`, `stCantDebe`, `stCantHaber`, `stFiltro`, `filtro = 0`, `datosValidados = false`; `fecha` se conserva) e `imprimirComprobante(codMovimientoFondo)` (`PROC_GET_FORMATO_COMPROBANTE` con solo `COD_MOVIMIENTO_FONDO`; si `RESULTADO == 1`, `ReporteJKMT.stimulsoft(REPORTE_JK3, JSON.parse(JSON_PARAMETROS), '', false)`; si no, `BSAlert(MENSAJE_ERROR)`); reemplazar los `alert` del archivo por `BSAlert`. Escribir el archivo completo y releerlo en frío contra el original (que no falten `parseXLSX`, `CargarArchivo`, `CargarGrillaResultados`)
- [x] 3.3 Editar `eventos/100841289-100844345-BTNLIMPIARDATOS_CLICK.js` para que solo llame `limpiarFormulario()`; verificar que el botón deja el formulario en estado inicial
- [x] 3.4 Editar `eventos/100841289-100844358-BTNIMPORTAR_CLICK.js`: con `RESULTADO == 1`, `imprimirComprobante(resultados[0].COD_MOVIMIENTO_FONDO)` y luego `limpiarFormulario()`; con error, conservar los datos y mostrar `"La grabación no se realizó. " + MENSAJE_ERROR`; `alert` -> `BSAlert`. Verificar que un segundo clic en `btnImportar` muestra "Los datos no están validados..."
- [x] 3.5 Editar `eventos/100841289-100844359-BTNVALIDAR_CLICK.js`: `alert` -> `BSAlert`; verificar relectura en frío
- [x] 3.6 `compilar_y_previsualizar` del formulario 100841289, esperar `exitoso: true`, y verificar con lectura fresca de `form.html` que los eventos editados contienen `limpiarFormulario`, `imprimirComprobante` y `PROC_GET_PROX_NRO_COMPROB_REAL2`

## 4. Integración

- [x] 4.1 Circuito completo en DESARROLLO: elegir tipo y talonario (número = último + 1), cargar Excel válido, validar, importar; verificar que `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` del `COD_MOVIMIENTO_FONDO` devuelto coincide con el número mostrado, que se abre el reporte y que el formulario queda limpio
- [x] 4.2 Excel con una fila de cuenta que asigna tercero sin documento y otra de cuenta con centro de costo sin centro de costo: verificar que `grillaResultados` muestra los `ERROR:` y que no se puede importar
- [x] 4.3 Talonario sin formato de impresión configurado: verificar que se informa "El comprobante no tiene configurado un reporte de impresión" y que el movimiento queda grabado

## Testing automatizado (Playwright)

- [x] 5.1 El formulario ya está en `playwright/formularios.json` (`importacion_movimientos_fondos`, 100841289): lo cubre el smoke genérico, sin spec nuevo. Correr `npm test -- -g "importacion_movimientos_fondos"` y verificar que pasa (smoke: abre y los controles responden; no avala el circuito)

## Verificación manual

- [x] 6.1 Impresión: confirmar (con captura) que el reporte abierto corresponde al movimiento importado (número y totales). Lo visual del reporte no lo cubre Playwright

## 7. Ajustes pedidos en la verificación (2026-10-22)

- [x] 7.1 `TIPOCBTE_ONSELECTITEM` (100844342): al autoseleccionar el talonario, llamar `TALONARIO_ONSELECTITEM(COD_TALONARIO, DESCRIPCION)` con argumentos (sin ellos el número no se cargaba)
- [x] 7.2 Quitar de `TALONARIO_ONSELECTITEM` el código comentado de `getLetrayPtoVentaXTalonario`/`getNroAEmitirTalonario` y sus comentarios
- [x] 7.3 Clases numéricas (CTRL-02, GRID-02 de `docs/convenciones/preferencias-formularios.md`): `jk_Moneda` en `stTotal`, `stTotalDebe`, `stTotalHaber`; `jk_Numero` en `stCantTerceros`, `stCantDebe`, `stCantHaber` y en las columnas Debe/Haber/Base Retención de `grillaDatosImportacion` y Debe/Haber de `grillaResultados`. `stFiltro` y las columnas de códigos quedan sin clase (CTRL-03). Compilado y verificado en `form.json`/`form.html`