# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01. Todos los scripts crean objetos nuevos (no hay rollback que extraer: cada uno trae su
inverso en el encabezado). `jkmate-apply` pide la confirmación del desarrollador sobre el grupo antes de
aplicarlos.

## 1. Verificación previa en tepic-prod

- [ ] 1.1 Comparar la fuente de `PROC_LIST_CONTROL_MOV_CONTABLE` en tepic-prod con la de DESARROLLO usada en
  el diseño (`RDB$PROCEDURE_SOURCE`): mismos parámetros de entrada y mismas columnas `FECHA`,
  `TIPO_COMPROBANTE`, `CLIENTE_PROVEEDOR`, `TALONARIO`, `NRO_COMPROBANTE`, `CONCEPTO`, `DEBE`, `HABER`,
  `LEYENDA`, `ALIAS`, `NRO_COMPROBANTE_ASOCIADO`, `COD_ASIENTO` y `COD_MOVIMIENTO_FONDO`, y `FILTRO_CUENTAS`
  usado como `FILTRO` de `TABLA_TEMPORAL_FILTRO`. Confirmar que no existen `PRV_GET_CARTERA_CREDITO`,
  `PRV_GET_CARTERA_COMPROBANTE`, `PROC_LIST_INTEG_CLI_CONTADO`, el webservice ni el panel, y que
  `CUENTAS.CODIGO_JERARQUICO = '1.1.06.004.001'` devuelve solo la 4104. Si algo difiere, ajustar los scripts
  antes de pedir el ok.

## 2. SPs de cartera y listado

- [ ] 2.1 Aplicar `db-scripts/exportador_excel/pendientes/01-prv-get-cartera-credito.sql` y verificar
  `RDB$VALID_BLR = 1`. Con `SELECT * FROM PRV_GET_CARTERA_CREDITO(145775)` verificar `PROPUESTA` 132579,
  `NRO_COMPROBANTE_FAC` F-0001-90002000 y que `MODALIDAD_COBRO`, `CONDICION_VENTA`, `SUCURSAL` y `ESTADO`
  coinciden con lo que muestra `CONSULTA_DEUDA_CREDITOS_HIST*` (o el Excel modelo: Domicilio, 36 Meses, FRESNOS,
  ACTIVO).
- [ ] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/02-prv-get-cartera-comprobante.sql` y verificar
  `RDB$VALID_BLR = 1`. Probarlo con una factura de contado con contrato y con una sin contrato del período
  (elegir de `COMPROBANTES` por `COD_MOVIMIENTO_FONDO`) y comprobar a mano propuesta, tipo de contrato y
  sucursal.
- [ ] 2.3 Aplicar `db-scripts/exportador_excel/pendientes/03-proc-list-integ-cli-contado.sql` y verificar
  `RDB$VALID_BLR = 1`. Validaciones: `('2026-06-30', '2026-06-01')` y una fecha `NULL` devuelven una fila
  `RESULTADO = 0`. Con `('2026-06-02', '2026-06-02')`: la fila de A-L002-00055855 tiene `COD_CREDITO` 145775,
  `SALDO_ANTERIOR` 72.101,94, `MOVTO_HABER` 3.000, `SALDO_FINAL` 69.101,94, `PROPUESTA` 132579 y
  `COD_ASIENTO` 669844. Revisar además, del mismo día o cercano, un cobro que impute más de un crédito, un
  traslado de anticipo y una reversión: anotar si la reversión encontró cuotas del movimiento original o cayó
  en facturas / sin cartera (design.md D2), y si un traslado se lista una sola vez por crédito. Confirmar que
  `TABLA_TEMPORAL_FILTRO` no conserva filas del `FILTRO` usado.
- [ ] 2.4 Verificar la nota de crédito: con `('2026-06-01', '2026-06-01')`, la fila de N-0001-00002985 tiene
  `SALDO_ANTERIOR` 54.421,68 y `SALDO_FINAL` 0, con la cartera de la propuesta 122662 (factura
  M-0001-00137752). Si el saldo no coincide, parar y reevaluar con el desarrollador el criterio de D3 antes de
  seguir.
- [ ] 2.5 Verificar un mes: correr junio de 2026 y anotar el tiempo de respuesta frente al de
  `PROC_LIST_CONTROL_MOV_CONTABLE` con la misma cuenta. Comprobar que `SUM(MOVTO_DEBE)` y `SUM(MOVTO_HABER)`
  son iguales a los del SP base con el filtro de la 4104, y contar filas por caso (con crédito, con factura,
  sin cartera). Si el tiempo es mucho mayor que el del SP base, parar y reevaluar (GTT, design.md Risks).
  Registrar los resultados en este archivo.

## 3. Webservice y panel del exportador

- [ ] 3.1 Aplicar `db-scripts/exportador_excel/pendientes/04-ws-proc-list-integ-cli-contado.sql` y verificar
  en `METODOS_WEBSERVICES` un único `PROC_LIST_INTEG_CLI_CONTADO` (`DATASET_SQL`, categoría 1000, `SSQL` con
  `@P_FECHA_DESDE, @P_FECHA_HASTA`) y en `PARAMS_METODOS_WEBSERV` sus dos parámetros tipo `Date`.
- [ ] 3.2 Aplicar `db-scripts/exportador_excel/pendientes/05-panel-integracion-clientes-contado.sql` y
  verificar en `PANELES` el panel "Integración Saldo Clientes Contado" (con la tilde bien guardada) apuntando al
  webservice de 3.1, sus parámetros Desde / Hasta tipo `Fecha` en `PARAMETROS_PANELES`, y que
  `PROC_GET_WS_PANEL(<cod_panel>)` devuelva `RESULTADO = 1` y `NOMBRE_METODO = 'PROC_LIST_INTEG_CLI_CONTADO'`.

## 4. Testing

- [ ] 4.1 Testing automatizado (Playwright): `exportador_excel` ya está en `playwright/formularios.json` y lo
  cubre el smoke genérico (`npm test -- -g "exportador_excel"`); el formulario no cambia de estructura, así
  que no hay spec nuevo. Correrlo si hay entorno de tepic-prod en `playwright/local/`; si no, dejar constancia
  (el panel existe solo en tepic-prod).
- [ ] 4.2 Testing con Claude in Chrome: en tepic-prod, abrir `abm/exportador_excel`, elegir el panel en
  `cbPaneles`, presionar `btnConstruir`, cargar 02/06/2026–02/06/2026 y presionar `btnExportar`. Verificar que
  el Excel trae las columnas en el orden del modelo y la fila de A-L002-00055855 con los valores de la 2.3, y
  que no hay errores de `PROC_GET_WS_PANEL` ni de `WebapiJKMT.exportar` en la consola.
- [ ] 4.3 Verificación manual: el desarrollador confirma (con captura o descripción) que contabilidad revisó el
  Excel de un mes y que le sirve para integrar el saldo de la cuenta 1.1.06.004.001.

## Workflow follow-up

- Archivar con `jkmate-archive`. La subida al repositorio de migraciones (dos privados, SP, webservice y panel)
  la hace el desarrollador al cerrar la excepción de tepic-prod.
