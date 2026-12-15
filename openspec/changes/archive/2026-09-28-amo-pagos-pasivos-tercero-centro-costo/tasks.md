## 1. Relevamiento previo

- [x] 1.1 Extraer con `extract_ddl` el DDL vivo de `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` y `PROC_UPD_SEMI_PAGOS_PASI_JK3`, compararlo con `dependencias/webservices/*.md` y guardarlo como respaldo de rollback en `openspec/changes/amo-pagos-pasivos-tercero-centro-costo/rollback/` (fuera de `pendientes/` para que nunca se tome como script a aplicar) (verificar: hay dos archivos `*_original.sql` con el DDL actual y cualquier diferencia contra el `.md` quedó anotada)
- [x] 1.2 Consultar con `consultar_parametros_webservice` los parámetros registrados de `PROC_UPD_SEMI_PAGOS_PASI_JK3` y `PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE` (verificar: los nombres registrados coinciden con la firma del SP, o se anotan las diferencias)

## 2. Base de datos (scripts, sin ejecución directa)

- [x] 2.1 Escribir el script en `db-scripts/pagos_pasivos_financieros/pendientes/PROC_ADD_SEMI_PAGOS_CTAPAS_DEBE.sql` (`CREATE OR ALTER`, misma firma) agregando las reglas 1 (requiere centro de costo), 3 (un solo tercero) y 5 (requiere tercero) en el orden de `design.md` D2, conservando las 2 y 4 existentes (verificar: el script compila por revisión y solo difiere del original en esos `IF`)
- [x] 2.2 Escribir el script en `db-scripts/pagos_pasivos_financieros/pendientes/PROC_UPD_SEMI_PAGOS_PASI_JK3.sql` (`CREATE OR ALTER`) con los 5 parámetros nuevos al final de la firma, las reglas 1 a 5 contra `COD_CUENTA_HABER` después del chequeo de período cerrado y antes de `GEN_ID`, el tercero en el `INSERT` del renglón HABER y el `INSERT` en `IMPUTACIONES_DET_FONDOS` del haber según `design.md` D6 (verificar: por revisión, el orden de los 9 parámetros existentes no cambió y `RETURNS` es idéntico)
- [x] 2.3 Presentar ambos scripts al desarrollador y esperar su confirmación explícita antes de ejecutarlos; tras aplicarlos (el agente vía el flujo de `db-scripts/README.md` o el desarrollador a mano), moverlos a `db-scripts/pagos_pasivos_financieros/aplicados/` con prefijo `AAAAMMDD-` (verificar: `extract_ddl` devuelve la versión nueva de ambos SPs)

- [x] 2.4 Escribir el script en `db-scripts/pagos_pasivos_financieros/pendientes/PROC_UPD_SEMI_PAGOS_PASI_JK3_fix_sin_talonario.sql` (fix de 1 renglón pedido por el desarrollador: sin talonario, el número y la `SERIE` van a `NRO_COMPROBANTE_FONDO` en vez de `NRO_COMPROBANTE`, para cumplir `CK_MOVIMIENTOS_FONDOS`); aplicarlo solo con confirmación explícita y moverlo a `aplicados/` con prefijo `AAAAMMDD-` (verificar: `extract_ddl` muestra la línea nueva y un pago sin talonario graba el movimiento)

## 3. Webservice

- [x] 3.1 Actualizar el SQL del webservice `PROC_UPD_SEMI_PAGOS_PASI_JK3` con `modificar_webservice` para pasar `@COD_SUCURSAL_HABER, @COD_CENTRO_COSTO_HABER, @COD_CLIENTE_HABER, @COD_PROVEEDOR_HABER, @COD_EMPLEADO_HABER` al final, y agregar esos 5 parámetros (`Integer`) con `agregar_parametro_webservice` (verificar: `consultar_parametros_webservice` lista los 14 parámetros)

## 4. Controles del haber (tools MCP)

- [x] 4.1 Con `crear_control`, dentro de un DIV `DIV_HABER_CENTRO_COSTO` (`col-md-12`) creado en `CONTROL_FORM_111749714`: `selSucursalHaber` y `selCentroCostoHaber` (tipo 17, mismos `DATASET`/`CAMPO_CLAVE_DATASET`/`CAMPO_DESC_DATASET` que `selSucursal`/`selCentroCosto`, `CAMPO_FILTRO` `COD_CUENTA_FONDO;COD_SUCURSAL` en el de centro de costo, `RESPONSIVE` `col-md-4`) (verificar: los dos controles aparecen en `form.json` tras compilar)
- [x] 4.2 Con `crear_control`, dentro de un DIV `DIV_HABER_TERCEROS` (`col-md-12`) creado en `CONTROL_FORM_111749714`: `CLIENTE_HABER_ENT`, `COD_PROVEEDOR_HABER_ENT`, `COD_EMPLEADO_HABER_ENT` (tipo 34, `col-md-4`) y `COD_CLIENTE_HABER_HIDDEN`, `COD_PROVEEDOR_HABER_HIDDEN`, `COD_EMPLEADO_HABER_HIDDEN` (tipo 4, como sus pares del debe); ordenar con `modificar_control` (`ORDEN`) según el mockup de la tarea, manteniendo el botón de PDF `CONTROL_FORM_111749945` antes de las filas del haber (verificar: orden y tipos en `form.json` tras compilar)

## 5. Eventos

- [x] 5.1 Agregar en `eventos/111741393-FORM_SCRIPTS.js` las funciones `limpiarHaberTerceroCentroCosto()` (limpia sucursal, centro de costo, terceros y ocultos del haber) y `mostrarTercerosHaber(codCuenta)` (llama `PROC_GET_CTA_FONDOS_XUSUCTA_JK3` y muestra/oculta `CLIENTE_HABER_ENT`/`COD_PROVEEDOR_HABER_ENT`/`COD_EMPLEADO_HABER_ENT` según `ASIGNA_CUENTA_*`), con `let`, jQuery y `BSAlert` (verificar: `eventos/eventos.json` registra la nueva modificación de `FORM_SCRIPTS`; `form.html` no embebe el JS de eventos)
- [x] 5.2 Crear con `crear_evento_control` el ONSELECTITEM de `selCuenta`: con valor → `limpiarHaberTerceroCentroCosto()` + `mostrarTercerosHaber(value)`; sin valor → limpiar y mostrar los tres terceros (verificar: aparece `eventos/111741393-111749721-selCuenta_ONSELECTITEM.js`)
- [x] 5.3 Crear con `crear_evento_control` el ONSELECTITEM de `selSucursalHaber`, calcado de `SELSUCURSAL_ONSELECTITEM` pero filtrando `selCentroCostoHaber` con `COD_CUENTA_FONDO: $("#selCuenta").val()` (verificar: archivo del evento creado en `eventos/`)
- [x] 5.4 Crear con `crear_evento_control` CLICKBUSCAR y CLICKLIMPIAR de `CLIENTE_HABER_ENT`, `COD_PROVEEDOR_HABER_ENT` y `COD_EMPLEADO_HABER_ENT`, calcados de los del debe pero escribiendo en los `*_HABER_HIDDEN` (verificar: seis archivos nuevos en `eventos/`)
- [x] 5.5 Editar `eventos/111741393-111746387-BTN_PAGAR_CLICK.js` para enviar los 5 parámetros nuevos desde `selSucursalHaber`, `selCentroCostoHaber` y los `*_HABER_HIDDEN`, como `undefined` si están vacíos, y limpiar el haber tras un pago exitoso (verificar: el diff solo toca el objeto de parámetros y el callback de éxito)
- [x] 5.6 Editar `eventos/111741393-111749716-SELTIPOCOMPROBANTE_ONSELECTITEM.js` para llamar `limpiarHaberTerceroCentroCosto()` en la rama sin valor (verificar: diff de una línea)
- [x] 5.7 `compilar_y_previsualizar(111741393)`, esperar `exitoso: true` y releer en fresco `form.json`/`form.html` buscando cada ID nuevo (verificar: los 8 controles se renderizan con el tag esperado y los eventos están enlazados)

## 6. Testing automatizado (Playwright)

- [x] 6.1 Crear `playwright/specs/pagos_pasivos_financieros.spec.js` con casos para DEBE (`btnAgregar`) y HABER (`BTN_PAGAR`): requiere centro de costo, no permite centro de costo, dos terceros, tercero no habilitado, requiere tercero, cuenta sin exigencias sin datos (permite) (verificar: `npm test -- specs/pagos_pasivos_financieros.spec.js` pasa)
- [x] 6.2 Agregar al mismo spec: pago válido con proveedor y centro de costo en el haber, verificando por `query_database` el renglón HABER de `DET_MOVIMIENTOS_FONDOS` con `COD_PROVEEDOR` y su `IMPUTACIONES_DET_FONDOS` con `DEBE = 0`, `PORCENTAJE = 100`, `MONTO` = total; y que los renglones del debe siguen iguales (verificar: casos en verde). Se corre con talonario 463: sin talonario el SP viola `CK_MOVIMIENTOS_FONDOS` por un bug previo (ver design.md, Riesgos). Verificado el 2026-09-28 sobre `COD_MOVIMIENTO_FONDO` 1075051874
- [x] 6.3 Agregar al mismo spec: mostrar/ocultar terceros al cambiar `selCuenta`, limpieza al limpiar `selCuenta` y `selTipoComprobante`, filtro de `selCentroCostoHaber` por `selSucursalHaber` (verificar: casos en verde)

## 7. Verificación manual

- [x] 7.1 Revisar visualmente el bloque de pago contra el mockup de la tarea (filas de sucursal/centro de costo y de terceros debajo de `selCuenta`, anchos `col-md-4`); requiere confirmación del desarrollador con captura (`capturar_vista_previa_formulario`) o descripción explícita de lo visto (confirmado por el desarrollador con captura del formulario el 2026-09-28)
