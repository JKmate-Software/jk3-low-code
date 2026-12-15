## 1. Base de datos (scripts, sin ejecución directa)

Todos los SPs sin `WHEN ... DO`: validaciones antes de empezar a escribir (firebird-conventions).
Scripts en `db-scripts/ordenescompra/pendientes/`, numerados en orden de ejecución.

- [x] 1.1 Escribir el script `01-semi_imputaciones_nc_prov.sql`: columna `FILTRO_IMPUTACION INTEGER`
  (nullable) en `SEMI_COMPROBANTES_PROVEEDORES`, tabla `SEMI_IMPUTACIONES_NC_PROV` (PK
  `COD_SEMI_IMPUTACION_NC_PROV`, unique `(FILTRO, COD_COMPROBANTE_FACTURA)` que sirve de índice por
  `FILTRO`, `SALDO`, `SELECCIONADO`, `MONTO`) y generador `GEN_SEMI_IMPUTACIONES_NC_PROV`, sin
  excepción propia (design D2/D3). No ejecutarlo sin confirmación del desarrollador.
- [x] 1.2 Escribir el script `02-proc_ins_semi_imput_nc_prov.sql`: SP público de llenado
  `PROC_INS_SEMI_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)` con contrato `RESULTADO`/`MENSAJE_ERROR` +
  `FILTRO`, `CANTIDAD`, encabezado Nombre/Descripción/Última modificación: reemplazo del lote anterior,
  llamada a `PROC_CARGAR_CREDITOS_CUOTAS_JK3`, insert agrupado por factura con PK por
  `GEN_ID(GEN_SEMI_IMPUTACIONES_NC_PROV, 1)` y `UPDATE` de
  `SEMI_COMPROBANTES_PROVEEDORES.FILTRO_IMPUTACION` (design D4).
- [x] 1.3 Escribir el script `03-proc_set_semi_imput_nc_prov.sql`: SP público de selección
  `PROC_SET_SEMI_IMPUT_NC_PROV(P_FILTRO, P_COD_COMPROBANTE_FACTURA, P_SELECCIONADO, P_MONTO)` con
  contrato `RESULTADO`/`MENSAJE_ERROR` + `IMPUTADO`, `REMANENTE`: validaciones de monto <= saldo y
  suma <= total antes del `UPDATE`, y deselección total con factura nula (design D5).
- [x] 1.4 Escribir el script `04-proc_list_semi_imput_nc_prov.sql`: SP de lectura
  `PROC_LIST_SEMI_IMPUT_NC_PROV(P_FILTRO)` (design D6).
- [x] 1.5 Escribir el script `05-prv_imputar_cuota_prov.sql`: SP privado `PRV_IMPUTAR_CUOTA_PROV`,
  factorizado de la rama de imputación de `PROC_SET_SEMICRECUOPROV_JK3` ("Actualizo la semi y la
  real" + pago `PAGO + 1` por el resto) con el mismo criterio que `PROC_DESIMPUTAR_CUOTA_PROV`: sin
  validaciones propias, semi solo si `TRANSACCION IS NOT NULL`, sin recalcular saldo a favor, con
  Precondiciones/Postcondiciones (design D7).
- [x] 1.6 Extraer el DDL vigente de `PROC_SET_SEMICRECUOPROV_JK3` (`extract_ddl`) y escribir el script
  `06-proc_set_semicrecuoprov_jk3.sql`: misma firma, mismas validaciones y mismo recálculo de saldo a
  favor; la rama de imputación delega en `PRV_IMPUTAR_CUOTA_PROV` (design D7).
- [x] 1.7 Escribir el script `07-prv_imput_nc_prov.sql`: SPs privados
  `PRV_VAL_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)` (devuelve `MENSAJE_ERROR`, nulo = ok; revalida
  montos, suma y cuotas todavía pendientes en `CUOTAS_PROVEEDORES`) y
  `PRV_APLICAR_IMPUT_NC_PROV(P_COD_COMPROBANTE_PROV)` (reparte de la cuota más vieja a la más nueva vía
  `PRV_IMPUTAR_CUOTA_PROV` con `TRANSACCION` nula, recalcula `SALDOS_A_FAVOR_PROV.SALDO` de la NC y
  borra el lote al final; sin excepción propia), ambos con Precondiciones/Postcondiciones (design D7).
- [x] 1.8 Extraer el DDL vigente de `PROC_GUARDAR_SEMI_COMPPROVEEDOR` (`extract_ddl`) y escribir el
  script `08-proc_guardar_semi_compproveedor.sql`: misma firma; lee `FILTRO_IMPUTACION`; al inicio,
  antes de cualquier escritura, llamada a `PRV_VAL_IMPUT_NC_PROV` con salida `RESULTADO = -1` +
  `MENSAJE_ERROR` + `SUSPEND; EXIT` si falla; llamada a `PRV_APLICAR_IMPUT_NC_PROV` después del
  `INSERT` en `SALDOS_A_FAVOR_PROV`; sin `WHEN ... DO` (design D7).
- [x] 1.9 Pedir confirmación al desarrollador para ejecutar los scripts 01-08 en orden; tras aplicarlos,
  moverlos a `db-scripts/ordenescompra/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Webservices y dependencias

- [x] 2.1 Dar de alta los webservices `PROC_INS_SEMI_IMPUT_NC_PROV`, `PROC_SET_SEMI_IMPUT_NC_PROV` y
  `PROC_LIST_SEMI_IMPUT_NC_PROV` con `crear_webservice_desde_procedure` (linkeados a `ordenescompra`) y
  verificar sus parámetros registrados con `consultar_parametros_webservice`.
- [x] 2.2 Confirmar que los tres quedan en `JK3-ADA/Forms/1002011537-ordenescompra/dependencias/dependencias.json`.

## 3. Estructura del modal (tools MCP)

- [x] 3.1 Crear el contenedor modal de imputación y sus labels de total NC / imputado / remanente con
  `crear_control` (anchos solo vía `RESPONSIVE`), mismo patrón que `MODALMOVFONDOS`.
- [x] 3.2 Crear la grilla `GRILLA_IMPUT_NC` con `crear_control` y sus columnas (seleccionado, factura,
  fecha, vencimiento, saldo, monto editable) con `agregar_columna_grilla`.
- [x] 3.3 Crear los botones `BTNACEPTARIMPUTNC` y `BTNOMITIRIMPUTNC` con `crear_control`.
- [x] 3.4 `compilar_y_previsualizar` y verificar en frío en `form.json`/`form.html` (buscando cada ID)
  que el modal, la grilla, las columnas y los botones se renderizan como se espera.

## 4. Lógica JS

- [x] 4.1 En `eventos/1002011537-FORM_SCRIPTS.js`, agregar las funciones del modal: apertura con
  `PROC_INS_SEMI_IMPUT_NC_PROV` (guarda el `FILTRO`) + `PROC_LIST_SEMI_IMPUT_NC_PROV`, selección y
  cambio de monto con `PROC_SET_SEMI_IMPUT_NC_PROV` (importe propuesto `min(saldo, remanente)`,
  repintado de totales con `IMPUTADO`/`REMANENTE`, restauración de la celda ante error) (design D8).
- [x] 4.2 En `grabarFacturaProveedor()`, para NOTACREDITO + "Cuenta Corriente", reemplazar la llamada
  directa a `seguirEjecutando()` por la apertura del modal; si `CANTIDAD = 0`, llamar a
  `seguirEjecutando()` como hoy.
- [x] 4.3 Crear los eventos `CLICK` de `BTNACEPTARIMPUTNC` (cierra y llama a `seguirEjecutando()`) y
  `BTNOMITIRIMPUTNC` (deselecciona todo con `PROC_SET_SEMI_IMPUT_NC_PROV` y, en el callback de éxito,
  cierra y sigue), y los eventos de las columnas de selección y monto, con `crear_evento_control` /
  `crear_evento_columna_grilla`.
- [x] 4.4 En `seguirEjecutando()`, cortar el flujo para NOTACREDITO cuando `guardarSemiComprteProv` no
  devuelve `RESULTADO == 1` (sin asociación, stock, borrado de semi ni asiento), mostrando
  `MENSAJE_ERROR` con `BSAlert` (design D7).
- [x] 4.5 `compilar_y_previsualizar` y verificar en frío que los eventos nuevos aparecen en `form.json`.

## 5. Verificación manual

- [x] 5.1 Layout del modal (legibilidad de la grilla y totales) confirmado por el desarrollador con
  captura (2026-09-28, `workspace/NotaCredito2.png`: seleccion con SEL, fechas DD/MM/YYYY, importe
  editable y totales imputado/remanente correctos).
- [x] 5.2 Regresión de `imputacion_comprobantes_compras` tras el refactor de
  `PROC_SET_SEMICRECUOPROV_JK3`: una imputación parcial y una desimputación manual dan el mismo
  resultado que antes (cuotas, pago `PAGO + 1`, `SALDOS_A_FAVOR_PROV.SALDO`), confirmado por el
  desarrollador (2026-09-28, incluida la desimputación de una NC imputada desde `ordenescompra`). El
  SP en DESARROLLO estaba desactualizado: el desarrollador lo llevó a la versión vigente (con
  `P_FECHA_APLICACION`) manteniendo el refactor; el script 06 en `aplicados/` refleja esa versión.
