## 1. Base de datos

- [x] 1.1 Extraer el cuerpo actual de `PROC_GET_DET_ASIENTO_X_COD` con `extract_ddl` de `jk3-DESARROLLO`
  (`type: procedure`) a `db-scripts/ingreso_asientos/rollback/alter-proc-get-det-asiento-x-cod-rollback.sql`,
  con `SET TERM` y encabezado de trazabilidad (ver `db-scripts/README.md`, Rollback). Para verificar:
  el archivo tiene la firma original (2 parámetros, 7 columnas de salida, `INNER JOIN CUENTAS`, filtro
  con `COALESCE`)
- [x] 1.2 Antes del ALTER, guardar como referencia el resultado de
  `SELECT * FROM PROC_GET_DET_ASIENTO_X_COD(<COD_ASIENTO>, NULL)` para 2 asientos (uno con proveedor o
  cliente) y el `COUNT(*)` de `PROC_GET_DET_ASIENTO_X_COD(NULL, NULL)`
- [x] 1.3 Aplicar `db-scripts/ingreso_asientos/pendientes/alter-proc-get-det-asiento-x-cod.sql` en
  DESARROLLO siguiendo el flujo de "Seguridad de datos". Para verificar: las mismas consultas de la
  task 1.2 devuelven las mismas filas y valores en las 7 columnas originales (incluido el `COUNT(*)`
  sin parámetros), más `CUENTA`/`PROVEEDOR`/`EMPLEADO`/`CLIENTE`; las filas con
  `COD_PROVEEDOR`/`COD_EMPLEADO`/`COD_CLIENTE` en `NULL` traen la descripción en `NULL`
- [x] 1.4 Para algunas filas con proveedor, comparar `PROVEEDOR` contra el `RAZON_SOCIAL` de
  `PROC_GET_PROVEEDORES_X_COD(<COD_PROVEEDOR>, 0)`. Para verificar: textos idénticos

## 2. Webservice

- [x] 2.1 Después de la task 1.3, dar de alta el webservice y linkearlo a `1002011628-ingreso_asientos`
  con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_GET_DET_ASIENTO_X_COD`). Para
  verificar: `consultar_webservice_por_nombre("PROC_GET_DET_ASIENTO_X_COD")` muestra los parámetros
  `COD_ASIENTO_ENTRA` e `ITEM_ENTRA` (si quedaron con otro nombre, usar ese en el JS), y el webservice
  aparece en `dependencias/dependencias.json`

## 3. FORM_SCRIPTS

- [x] 3.1 En `eventos/1002011628-FORM_SCRIPTS.js`, reescribir `completarGrillaDetAsientos()` según
  design.md (decisión 6): `COD_ASIENTO` de la primera fila no vacía; sin `COD_ASIENTO`, no se llama a
  nada; una llamada sincrónica a `PROC_GET_DET_ASIENTO_X_COD` con solo `COD_ASIENTO_ENTRA`; mapa
  `COD_CUENTA|ITEM` que usa solo `CUENTA`/`PROVEEDOR`/`EMPLEADO`/`CLIENTE` de la respuesta;
  descripciones en `""` si vienen `null`; error con `BSAlert`; se mantienen `LEYENDA`, la
  normalización de DEBE/HABER y `calcularTotalesAsiento()`. Comentar (no borrar)
  `getDescripcionCodCuenta`, `getDescripcionCodProveedor`, `getDescripcionCodEmpleado` y
  `getDescripcionCodCliente` con la nota `// 2026-11-03 - sin uso desde dm-ingreso-asientos-carga-grilla-detalle`.
  Es la edición de un evento existente: escribir el archivo completo y releerlo en frío contra el
  original (que no falten `parsearImporte`, `normalizarImportesDetalle`, `calcularTotalesAsiento`,
  `generarProxCodigo` ni `eliminarRegistro`). Para verificar: `grep` de `getDescripcionCod` en
  `eventos/` solo encuentra las líneas comentadas
- [x] 3.2 `compilar_y_previsualizar` y esperar `exitoso: true`. Para verificar: lectura fresca del `.js`
  montado (o de la versión vigente del evento en BD) con la función nueva completa

- [x] 3.3 (Agregada 2026-11-04, surgió al probar en Plenitud.) En `validarGrilla`, completar la grilla
  recién cuando llega una fila con `COD_ASIENTO`: al editar, la plataforma pone primero una fila
  `[undefined]` y el timer cortaba antes de que llegaran las filas del asiento. Sin esas filas (alta),
  una sola pasada inicial que no vuelve a tocar la grilla. Ver design.md, decisión 6. Para verificar:
  `compilar_y_previsualizar` exitoso y relectura en frío del `.js`
- [x] 3.4 (Agregada 2026-11-04.) Control "Pantalla de cargando" (tipo 38, `ID: spinner`, 1117412475)
  con `crear_control`, y en `validarGrilla` mostrarlo, ceder 50 ms y ocultarlo en un `finally` después
  de `completarGrillaDetAsientos()`. Para verificar: `#spinner` en `form.html` tras compilar

## 4. Verificación

- [x] 4.1 (Verificada por el desarrollador el 2026-11-04 en `plenitud-test`, asiento 2226369 de 5.815
  filas con proveedor, empleado y cliente: una sola llamada, sin los 4 webservices por código, textos y
  totales correctos.) Abrir en DESARROLLO un asiento con proveedor, empleado y cliente cargados (por ejemplo, uno
  de la task 1.2) y uno de muchas filas. Para verificar: en la pestaña Network aparece una sola
  llamada a `PROC_GET_DET_ASIENTO_X_COD` y ninguna a `getCuentasXCodigo`, `PROC_GET_PROVEEDORES_X_COD`,
  `PROC_GET_EMPLEADO_X_CODIGO` ni `PROC_GET_CLIENTES_X_CODIGO`; las columnas
  Cuentas/Proveedor/Empleado/Cliente muestran los mismos textos que antes y los totales
  Debe/Haber/Diferencia son correctos
- [x] 4.2 (Verificada por el desarrollador el 2026-11-04: sin llamada ni pantalla de carga, fila agregada
  con descripciones elegidas por browser que se conservan, totales recalculados.) Entrar en modo alta. Para verificar: no hay llamada a `PROC_GET_DET_ASIENTO_X_COD`, se puede
  agregar una fila y elegir cuenta con el browser, y los totales se recalculan

## Testing automatizado (Playwright)

- `ingreso_asientos` (1002011628) ya está en `playwright/formularios.json`: el ritual smoke genérico lo
  cubre (`npm test -- -g "ingreso_asientos"`). No hace falta un spec nuevo.

## Testing con Claude in Chrome

- Ejercitar las tasks 4.1 y 4.2 contra la instancia DESARROLLO leyendo las requests de red para
  contar las llamadas a webservices al abrir un asiento.

## Verificación manual

- Tiempo de carga de un asiento grande, comparado con el anterior: DESARROLLO tiene asientos de hasta
  145 filas. El caso real (asiento 9742 de Valles Unidos, 1.956 filas) recién se puede medir cuando el
  cambio pase a esa base. El desarrollador confirma lo que vio, idealmente con una captura del panel
  Network.
