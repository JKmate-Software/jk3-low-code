# Tasks

Scripts en `db-scripts/reclasificar_art_comprobantes_proveedores/` (`pendientes/`, `rollback/` y
`datos-prueba/`). Base: DESARROLLO. `jkmate-apply` los aplica con la confirmación del desarrollador.

## 1. Precondición

- [x] 1.1 Confirmar que `apt-tarea-6935-iva-no-computable-cambio-art` está archivado: `openspec list` no lo muestra y sus scripts están en `db-scripts/modificarComprobantesProveedores/aplicados/`. Si la 6935 cambió `PROC_UPD_CAMBIO_ART_RENG_PROV` o `PRV_ALI_CAMBIO_ART_PROV` después de 2026-11-25, rehacer `pendientes/04` y `05` a partir de la versión vigente antes de seguir.

## 2. Tablas y privados nuevos

- [x] 2.1 Aplicar `pendientes/01-tablas-correcciones-iva-prov.sql`. Se verifica que existen en `RDB$RELATIONS` las tablas `SEMI_CORR_IVA_PROV`, `SEMI_CORR_IVA_RENG_PROV`, `CORRECCIONES_IVA_PROV`, `CORRECCIONES_IVA_PROV_RENG` y `CORRECCIONES_IVA_PROV_ALI`, y `GEN_CORRECCIONES_IVA_PROV` en `RDB$GENERATORS`.
- [x] 2.2 Aplicar `pendientes/02-prv-desglose-reng-prov.sql`. Se verifica `RDB$VALID_BLR` = 1. Elegir con `SELECT` un renglón gravado de un artículo con alícuota de compra 77: `SELECT * FROM PRV_DESGLOSE_RENG_PROV(<cp>, <orden>, '<artículo>')` debe dar una fila 77 con `BASE` = `TOTAL - percepciones` y `NETO_RENG + IVA_RENG + EXENTO_RENG + NO_GRAVADO_RENG` = `BASE`.
- [x] 2.3 Aplicar `pendientes/03-prv-aplicar-desglose-reng-prov.sql`. Se verifica `RDB$VALID_BLR` = 1. La prueba con datos va en 4.5 y 5.4.

## 3. Cambio de artículo sobre los privados compartidos

- [x] 3.1 Extraer con `extract_ddl` de `jk3-TEPIC` las versiones vigentes y guardarlas, envueltas en `SET TERM`, en `rollback/04-prv-ali-cambio-art-prov-wrapper-rollback.sql` (`PRV_ALI_CAMBIO_ART_PROV`) y `rollback/05-proc-upd-cambio-art-reng-prov-prv-aplicar-rollback.sql` (`PROC_UPD_CAMBIO_ART_RENG_PROV`). Se verifica que cada archivo tiene el `CREATE OR ALTER` completo y el comentario "Última modificación" vigente.
- [x] 3.2 Antes de aplicar, guardar en el scratchpad la salida de `SELECT * FROM PRV_ALI_CAMBIO_ART_PROV(cp, orden)` para un renglón con staging cargado en `SEMI_DET_DIV_RENGLONES_PROV` (uno gravado y uno exento). Aplicar `pendientes/04-prv-ali-cambio-art-prov-wrapper.sql` y repetir: tiene que dar las mismas filas. Se verifica además `RDB$VALID_BLR` = 1 de `PRV_ALI_CAMBIO_ART_PROV` y `PRV_CALC_CAMBIO_ART_PROV`.
- [x] 3.3 Aplicar `pendientes/05-proc-upd-cambio-art-reng-prov-prv-aplicar.sql`. Se verifica `RDB$VALID_BLR` = 1 y que `RDB$PROCEDURE_PARAMETERS` mantiene la firma (`P_COD_COMPROBANTE_PROVEEDOR`, `P_ORDEN` -> `RESULTADO`, `MENSAJE_ERROR`).
- [x] 3.4 Regresión del cambio de artículo:
  - Con `datos-prueba/tipo-iva-no-computable-correccion.sql` paso 1 (avisar antes), repetir las pruebas 3.2 y 3.4 de la 6935 sobre un contabilizado del tipo 10696: el renglón nuevo, las filas `ES_IVA` = 1, la cabecera, las cuotas y los asientos quedan igual que con la versión anterior.
  - Comparar contra un caso grabado antes de aplicar 05 o contra lo esperado de la spec `modificarComprobantesProveedores/cambio-articulo-renglon`.
  - Repetir un caso sin la marca (`TIPO_RECLASIF` 0 / 1 / 2): sin cambios.

## 4. Previsualización

- [x] 4.1 Aplicar `pendientes/06-proc-ins-semi-corr-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1 y que, sin fechas o con desde > hasta, devuelve `RESULTADO` 0 con `MENSAJE_ERROR`.
- [x] 4.2 Aplicar `pendientes/07-proc-get-semi-corr-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 4.3 Aplicar `pendientes/08-proc-sel-semi-corr-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 4.4 Aplicar `pendientes/09-proc-del-semi-corr-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 4.5 Probar con datos (con la marca de 3.4). Preparar con `UPDATE` sobre `DET_COMPROBANTES_PROVEEDORES`, con su respaldo en el scratchpad y su reversión en 7.3, los casos que falten:
  - un renglón no computable con todo en `NO_GRAVADO` y artículo con alícuota 77;
  - un computable exento con artículo de alícuota 102;
  - un computable con artículo 77;
  - uno ya alineado;
  - uno con la cuenta del asiento distinta.

  Previsualizar con `PROC_INS_SEMI_CORR_IVA_PROV` y `PROC_GET_SEMI_CORR_IVA_PROV`. Se verifica:
  - cada caso de la spec (CORRIGE, excluidos con su motivo, el alineado ausente);
  - el filtro por artículo y el de pago fuera de rango;
  - `PROC_SEL_SEMI_CORR_IVA_PROV` no selecciona excluidos;
  - las tres tablas de comprobantes sin cambios (`SELECT` antes y después).

## 5. Aplicar y deshacer

- [x] 5.1 Aplicar `pendientes/10-proc-upd-semi-corr-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 5.2 Aplicar `pendientes/11-proc-list-correcciones-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 5.3 Aplicar `pendientes/12-proc-del-correccion-iva-prov.sql`. Se verifica `RDB$VALID_BLR` = 1.
- [x] 5.4 Probar con los datos de 4.5:
  - Aplicar 2 de 3 renglones seleccionados: quedan con los importes de después; `TOTAL` del renglón y de la cabecera, filas `ES_IVA` = 0, `ASIENTOS_MODULOS` y `DET_ASIENTOS_MODULOS` sin cambios; cabecera = suma del detalle.
  - La corrida figura primera en `PROC_LIST_CORRECCIONES_IVA_PROV`.
  - Modificar un renglón entre la previsualización y la aplicación: `RESULTADO` 0 sin aplicar nada.
  - Deshacer con `PROC_DEL_CORRECCION_IVA_PROV`: vuelven los importes y las filas de IVA previas.
  - Deshacer una corrida con otra posterior sobre el mismo renglón: `RESULTADO` 0 con el número de la posterior.
  - Una segunda previsualización con los mismos filtros, después de aplicar, no trae renglones `CORRIGE`.

## 6. Formulario 170861002

- [x] 6.1 Ubicar los `DATASET` de los SELECT AJAX (proveedor, tipo de comprobante de compras, artículo) entre SPs existentes. Como mucho 1-2 búsquedas con `search_objects`, o por los `DATASET` de `modificarComprobantesProveedores`. Si alguno no existe, preguntar al desarrollador antes de crear uno. Se verifica anotando en este archivo el SP elegido para cada uno.
  - Proveedor: `PROC_GET_PROVEEDORES` (`COD_PROVEEDOR` / `RAZON_SOCIAL`).
  - Artículo: `PROC_GET_ARTICULOS` (`COD_ARTICULO` / `DESCRIPCION`), el mismo de `selCambioArticulo` en `modificarComprobantesProveedores`.
  - Tipo de comprobante: `PROC_GET_TIPOS_COMP_X_TIPO('Factura')` (`COD_TIPO_COMPROBANTE` / `DESCRIPCION`). También trae tipos de ventas; el desarrollador lo aceptó (2026-11-25).
  - Webservices de 6.2: códigos 1708623 a 1708629.
- [x] 6.2 Crear los webservices con `crear_webservice_desde_procedure` (linkea al formulario):
  - `PROC_INS_SEMI_CORR_IVA_PROV`, `PROC_GET_SEMI_CORR_IVA_PROV`, `PROC_SEL_SEMI_CORR_IVA_PROV`, `PROC_DEL_SEMI_CORR_IVA_PROV`;
  - `PROC_UPD_SEMI_CORR_IVA_PROV`, `PROC_LIST_CORRECCIONES_IVA_PROV`, `PROC_DEL_CORRECCION_IVA_PROV`.

  Se verifica que los siete están en `dependencias/dependencias.json` y que sus parámetros coinciden con la firma de cada SP (`consultar_parametros_webservice`).
- [x] 6.3 Panel de filtros con `crear_control`, con `RESPONSIVE` Bootstrap:
  - `INPUT DATE2` desde y hasta;
  - SELECT AJAX (17) de proveedor, tipo y artículo, con `DATASET`, `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` en una sola llamada;
  - `INPUT TEXT` del número;
  - botón Previsualizar.
- [x] 6.4 Grilla de previsualización: SELGRID (20) con `crear_control` y columnas con `agregar_columna_grilla`:
  - selección, caso, motivo, número, fecha, proveedor, tipo, artículo y destino;
  - importes antes y después de `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO`, con `jk_Numero` (GRID-02);
  - un control STATIC de resumen con `jk_Moneda`/`jk_Numero` (CTRL-02).
- [x] 6.5 Botón Aplicar y panel de historial: SELGRID con las columnas de `PROC_LIST_CORRECCIONES_IVA_PROV` (fecha y hora, usuario, desde, hasta, renglones, comprobantes, importe con `jk_Numero`, deshecha) y botón Deshacer.
- [x] 6.6 Eventos con `crear_evento_formulario` y `crear_evento_control`. Antes, confirmar el tipo de evento de cada control en `relaciones_controles` de `skills/esquema-eventos.json`.
  - **`SCRIPT`:** las funciones `previsualizar`, `seleccionarRenglon`, `aplicar`, `cargarHistorial`, `deshacerCorrida` y `descartarLote`. Usan `WebserviceJKMT.Ejecutar`, con un objeto de parámetros por llamada (EVT-02) y fechas con `moment(...).format("YYYY-MM-DD")` (EVT-03). Todo `RESULTADO` distinto de 1 y todo `callbackError` se muestran con `BSAlert`.
  - **`onLoad`:** carga el historial.
  - **Botones:** Previsualizar descarta el lote anterior y llena la grilla. Aplicar pide confirmación con la cantidad, el importe y la aclaración de que el asiento no cambia. Deshacer pide confirmación.
  - **`onUnload`:** descarta el lote.
  - **Grillas:** el `ONPINTARCELDA` de fechas formatea con control de vacío.
- [x] 6.7 `compilar_y_previsualizar` hasta `exitoso: true`. Se verifica con una lectura en frío de `form.json` y `form.html`, buscando los IDs de los controles nuevos: tipos 17/20, clases `jk_Numero`/`jk_Moneda`, ningún tipo 15/16/19/24 en importes.

## 7. Verificación integral

- [x] 7.1 Agregar `reclasificar_art_comprobantes_proveedores` a `playwright/formularios.json`, con el mismo formato que `modificarComprobantesProveedores` (módulo COMPRAS). Correr `npm test -- -g "reclasificar_art_comprobantes_proveedores"` y `npm test -- -g "modificarComprobantesProveedores"`: los dos smoke pasan.
- [x] 7.2 Probar con Claude in Chrome contra DESARROLLO (con la marca de 3.4) el flujo completo: previsualizar, deseleccionar un renglón, aplicar y confirmar, verificar la grilla y el historial, deshacer y ver el error de un SP con `BSAlert` (fechas invertidas). El desarrollador confirma con capturas.
- [ ] 7.3 Revertir los datos de prueba: los `UPDATE` de 4.5 desde su respaldo y el paso 2 de `datos-prueba/tipo-iva-no-computable-correccion.sql`. Se verifica `IVA_NO_COMPUTABLE` = 0 en el tipo 10696 y los renglones de prueba con sus importes originales.
  - 2026-11-25: el desarrollador decidió no revertir. En DESARROLLO quedan el tipo 10696 con `IVA_NO_COMPUTABLE` = 1, y 21468/1 (ARTV-0001), 22192/1-2 (en `NO_GRAVADO`) y 21998/3 (en `NO_GRAVADO`) como los dejó 4.5. Las sentencias para revertir están en el respaldo del scratchpad de la sesión.

## Testing

- **Testing automatizado (Playwright):** smoke genérico de `reclasificar_art_comprobantes_proveedores` (se suma a `playwright/formularios.json` en 7.1) y de `modificarComprobantesProveedores` (regresión). Comandos: `npm test -- -g "reclasificar_art_comprobantes_proveedores"` y `npm test -- -g "modificarComprobantesProveedores"`. No hace falta un spec propio: el formulario abre sin pasos previos.
- **Testing con Claude in Chrome:** 7.2, el flujo de previsualizar, aplicar y deshacer, que el smoke no ejercita porque necesita datos marcados.
- **Verificación manual:** SQL de 2.x a 5.x (comparación antes/después en la base) y confirmación del desarrollador sobre las capturas de 7.2.

## Workflow follow-up

- Archivar con `jkmate-archive`, que sube la migración de los objetos al repositorio central.
- En tepic-prod, después de migrar:
  - asignar el formulario solo al perfil de IT (configuración de permisos);
  - previsualizar desde 2026-01-01 sobre los comprobantes que ya corrigieron los `TMP_`. Las diferencias de centavos por el redondeo del motor se revisan con el desarrollador antes de aplicar nada.
- En la fecha planificada (~2026-12-01), borrar los `TMP_CORREGIR_IVA_*` (`99-tmp-drop.sql`) y retirar el spec `exportar_diot/iva-renglones-segun-articulo` con un change aparte.
