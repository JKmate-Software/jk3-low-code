# Tasks

Base de trabajo: **tepic-prod** (firebird-clientes, base `tepic-prod`), dentro de la excepción acordada
hasta ~2026-12-01. Todos los scripts crean objetos nuevos (no hay rollback que extraer: cada uno trae su
inverso en el encabezado). `jkmate-apply` pide la confirmación del desarrollador sobre el grupo antes de
aplicarlos.

## 1. Verificación previa en tepic-prod

- [x] 1.1 Comparar la fuente de `PROC_LIST_CONTROL_MOV_CONTABLE` en tepic-prod con la de DESARROLLO usada en
  el diseño (`RDB$PROCEDURE_SOURCE`): mismos parámetros de entrada y mismas columnas `FECHA`,
  `TIPO_COMPROBANTE`, `CLIENTE_PROVEEDOR`, `TALONARIO`, `NRO_COMPROBANTE`, `CONCEPTO`, `DEBE`, `HABER`,
  `LEYENDA`, `ALIAS`, `NRO_COMPROBANTE_ASOCIADO`, `COD_ASIENTO` y `COD_MOVIMIENTO_FONDO`, y `FILTRO_CUENTAS`
  usado como `FILTRO` de `TABLA_TEMPORAL_FILTRO`. Confirmar que no existen `PRV_GET_CARTERA_CREDITO`,
  `PRV_GET_CARTERA_COMPROBANTE`, `PROC_LIST_INTEG_CLI_CONTADO`, el webservice ni el panel, y que
  `CUENTAS.CODIGO_JERARQUICO = '1.1.06.004.001'` devuelve solo la 4104. Si algo difiere, ajustar los scripts
  antes de pedir el ok.

## 2. SPs de cartera y listado

- [x] 2.1 Aplicar `db-scripts/exportador_excel/pendientes/01-prv-get-cartera-credito.sql` (versión con
  `EXECUTE PROCEDURE` para `PROC_TIPO_CONT_POR_CREDITO` y `PROC_PROPUESTA_POR_CREDITO`: la primera versión,
  aplicada el 2026-11-27, devolvía `TIPO_CONTRATO` vacío) y verificar
  `RDB$VALID_BLR = 1`. Con `SELECT * FROM PRV_GET_CARTERA_CREDITO(145775)` verificar `PROPUESTA` 132579,
  `NRO_COMPROBANTE_FAC` F-0001-90002000 y que `MODALIDAD_COBRO`, `CONDICION_VENTA`, `SUCURSAL` y `ESTADO`
  coinciden con lo que muestra `CONSULTA_DEUDA_CREDITOS_HIST*` (o el Excel modelo: Domicilio, 36 Meses, FRESNOS,
  ACTIVO).
- [x] 2.2 Aplicar `db-scripts/exportador_excel/pendientes/02-prv-get-cartera-comprobante.sql` y verificar
  `RDB$VALID_BLR = 1`. Probarlo con una factura de contado con contrato y con una sin contrato del período
  (elegir de `COMPROBANTES` por `COD_MOVIMIENTO_FONDO`) y comprobar a mano propuesta, tipo de contrato y
  sucursal.
  **Resultado (2026-11-27, tepic-prod):** en tepic-prod no existe ninguna factura con `COD_MOVIMIENTO_FONDO` que
  tenga contrato (ventas de contado sin contrato), así que la rama de contrato se probó con la factura
  F-0001-90002000 del crédito 145775: propuesta 132579, "SERV Y ATAUD", TPC-FR-FERETRO MEDIO MADERA, Necesidad
  Futura, 36 Meses, FRESNOS (igual que `PRV_GET_CARTERA_CREDITO`; `MODALIDAD_COBRO` y `ESTADO` nulos). Sin
  contrato: F-0001-00004662 (mov. 623390, 0 contratos) devuelve solo la factura, Contado y CENTRO.
- [x] 2.3 Aplicar `db-scripts/exportador_excel/pendientes/03-proc-list-integ-cli-contado.sql` y verificar
  `RDB$VALID_BLR = 1`. Validaciones: `('2026-06-30', '2026-06-01')` y una fecha `NULL` devuelven una fila
  `RESULTADO = 0`. Con `('2026-06-02', '2026-06-02')`: la fila de A-L002-00055855 tiene `COD_CREDITO` 145775,
  `SALDO_ANTERIOR` 72.101,94, `MOVTO_HABER` 3.000, `SALDO_FINAL` 69.101,94, `PROPUESTA` 132579 y
  `COD_ASIENTO` 669844. Revisar además, del mismo día o cercano, un cobro que impute más de un crédito, un
  traslado de anticipo y una reversión: anotar si la reversión encontró cuotas del movimiento original o cayó
  en facturas / sin cartera (design.md D2), y si un traslado se lista una sola vez por crédito. Confirmar que
  `TABLA_TEMPORAL_FILTRO` no conserva filas del `FILTRO` usado.
  **Resultado (2026-11-27, tepic-prod):** validaciones y fila de A-L002-00055855 OK (con 01 corregido, también
  `TIPO_CONTRATO` "SERV Y ATAUD" y el resto de la cartera del Excel). Cobro R-0000-00003864 (mov. 622125) imputa
  3 créditos: 3 filas con el importe y el saldo de cada uno, iguales a `CUOTAS`. Traslados T-AC00-00015522 /
  00015523: una fila por crédito, con cartera. Reversión: `COD_MOVIMIENTO_REVERTIDO` lo lleva el movimiento
  **original** apuntando a la reversión (al revés de lo supuesto en D2), y al revertir las cuotas quedan
  desvinculadas: R-0002-00004893 y su reversión R-0001-00000177 salen como dos filas sin cartera que se
  compensan (1.492,25 haber / debe). `TABLA_TEMPORAL_FILTRO`: ninguna fila de los `FILTRO` usados.
- [x] 2.4 Aplicar `db-scripts/exportador_excel/pendientes/06-proc-list-integ-cli-contado-nc-cuotas.sql`
  (nueva versión de `PROC_LIST_INTEG_CLI_CONTADO`, D3/D4 opción A) y verificar `RDB$VALID_BLR = 1`. Con
  `('2026-06-01', '2026-06-01')`, la fila de N-0001-00002985 tiene `COD_CREDITO` 137752, `SALDO_ANTERIOR`
  54.422,04 y `SALDO_FINAL` 0,36 (el Excel muestra 54.421,68 / 0: resto de redondeo del crédito, aceptado),
  con la cartera de la propuesta 122662 (factura M-0001-00137752). Repetir la fila de A-L002-00055855 de la 2.3
  y confirmar que no cambió.
- [x] 2.5 Aplicar `db-scripts/exportador_excel/pendientes/07-proc-list-integ-cli-contado-rendimiento.sql`
  (los `GROUP BY` sobre `CUOTAS` agrupan por `COD_CREDITO + 0`: con la versión 06 junio tardaba 13 min, ~70 ms
  por línea, y el SP base 0,2 s por día) y verificar `RDB$VALID_BLR = 1`. Verificar un mes: correr junio de 2026 y anotar el tiempo de respuesta frente al de
  `PROC_LIST_CONTROL_MOV_CONTABLE` con la misma cuenta. Comprobar que `SUM(MOVTO_DEBE)` y `SUM(MOVTO_HABER)`
  son iguales a los del SP base con el filtro de la 4104, y contar filas por caso (con crédito, con factura,
  sin cartera). Si el tiempo es mucho mayor que el del SP base, parar y reevaluar (GTT, design.md Risks).
  Registrar los resultados en este archivo.
  **Resultado (2026-11-27, tepic-prod):** `RDB$VALID_BLR = 1`. 02/06/2026: 597 filas en 0,8 s (con el 06,
  ~45 s); filas de A-L002-00055855 y N-0001-00002985 sin cambios. Junio de 2026: 10,2 s y 11.018 filas
  (9.239 con crédito, 962 con factura, 817 sin cartera), frente a 1,8 s y 9.311 líneas del SP base.
  `SUM(MOVTO_DEBE)` 17.479.363,66 y `SUM(MOVTO_HABER)` 14.989.974,13, iguales al SP base. No hace falta GTT.

## 3. Webservice y panel del exportador

- [x] 3.1 Aplicar `db-scripts/exportador_excel/pendientes/04-ws-proc-list-integ-cli-contado.sql` y verificar
  en `METODOS_WEBSERVICES` un único `PROC_LIST_INTEG_CLI_CONTADO` (`DATASET_SQL`, categoría 1000, `SSQL` con
  `@P_FECHA_DESDE, @P_FECHA_HASTA`) y en `PARAMS_METODOS_WEBSERV` sus dos parámetros tipo `Date`.
- [x] 3.2 Aplicar `db-scripts/exportador_excel/pendientes/05-panel-integracion-clientes-contado.sql` y
  verificar en `PANELES` el panel "Integración Saldo Clientes Contado" (con la tilde bien guardada) apuntando al
  webservice de 3.1, sus parámetros Desde / Hasta tipo `Fecha` en `PARAMETROS_PANELES`, y que
  `PROC_GET_WS_PANEL(<cod_panel>)` devuelva `RESULTADO = 1` y `NOMBRE_METODO = 'PROC_LIST_INTEG_CLI_CONTADO'`.
  **Resultado (2026-11-27, tepic-prod):** webservice único, `COD_METODO_WEBSERVICE` 1702013 (`DATASET_SQL`,
  categoría 1000, `SSQL` y parámetros `Date` como se esperaba). Panel 930 "Integración Saldo Clientes Contado"
  (tilde correcta) con Desde / Hasta tipo `Fecha`; `PROC_GET_WS_PANEL(930)` devuelve `RESULTADO = 1` y
  `NOMBRE_METODO = 'PROC_LIST_INTEG_CLI_CONTADO'`.

## 4. Testing

- [x] 4.1 Testing automatizado (Playwright): `exportador_excel` ya está en `playwright/formularios.json` y lo
  cubre el smoke genérico (`npm test -- -g "exportador_excel"`); el formulario no cambia de estructura, así
  que no hay spec nuevo. Correrlo si hay entorno de tepic-prod en `playwright/local/`; si no, dejar constancia
  (el panel existe solo en tepic-prod).
  **Constancia (2026-11-27):** `playwright/local/` solo tiene `DESARROLLO.json`, sin entorno de tepic-prod: no se
  corrió. La prueba del panel queda en 4.2.
- [x] 4.2 Testing con Claude in Chrome: en tepic-prod, abrir `abm/exportador_excel`, elegir el panel en
  `cbPaneles`, presionar `btnConstruir`, cargar 02/06/2026–02/06/2026 y presionar `btnExportar`. Verificar que
  el Excel trae las columnas en el orden del modelo y la fila de A-L002-00055855 con los valores de la 2.3, y
  que no hay errores de `PROC_GET_WS_PANEL` ni de `WebapiJKMT.exportar` en la consola.
  **Resultado (2026-11-27, tepic-prod):** "Panel construido exitosamente"; `wsmetodo` y `api/Export/GenerarExcel`
  respondieron 200 y se descargó `Integración Saldo Clientes Contado_20261127_151517.xlsx`. 597 filas, con las 27
  columnas en el orden del spec. Debe 214.464,04 y haber 577.888,10, iguales al SP. La fila de A-L002-00055855 trae
  72.101,94 / 3.000 / 69.101,94, crédito 145775, propuesta 132579, asiento 669844 y la cartera del Excel modelo.
  Acentos correctos. En la consola solo aparece `google is not defined` (`cMapJKMT.js`, propio de la página),
  ningún error del panel ni de la exportación.
## Workflow follow-up

- Verificación de contabilidad (antes era la task 4.3): contabilidad va a usar el Excel durante el mes para
  integrar el saldo de la cuenta 1.1.06.004.001. Por decisión del desarrollador (2026-11-27), esa revisión queda
  fuera de este change, y cada ajuste que pida se resuelve en un change nuevo.
- Archivar con `jkmate-archive`. La subida al repositorio de migraciones (dos privados, SP, webservice y panel)
  la hace el desarrollador al cerrar la excepción de tepic-prod.
