## 1. Base de datos

- [x] 1.1 Escribir el script en `db-scripts/generadorAsientosCompras/pendientes/PROC_TRAER_ASIENTOS_COMPRAS.sql`
  con el `CREATE OR ALTER PROCEDURE PROC_TRAER_ASIENTOS_COMPRAS` que agrega al final de `RETURNS`
  `RAZON_SOCIAL VARCHAR(50)` y `CUIT VARCHAR(30)` (subselect a `PROVEEDORES` por `COD_PROVEEDOR` dentro del loop)
  y resetea `COD_ASIENTO_MODULO = NULL` antes de su `SELECT ... INTO`, sin tocar los parámetros de entrada; incluir
  como comentario el DDL actual para rollback. No se ejecuta: queda pendiente de confirmación explícita del
  desarrollador según `db-scripts/README.md`. Verificar: el archivo existe y el DDL compara contra
  `extract_ddl` solo en esos cambios.
- [x] 1.2 Una vez aplicado el script (por el desarrollador o tras su confirmación), verificar con `query_database`
  que `SELECT * FROM PROC_TRAER_ASIENTOS_COMPRAS(...)` devuelve `RAZON_SOCIAL`/`CUIT` correctos y
  `COD_ASIENTO_MODULO` nulo en comprobantes sin asiento; mover el script a `aplicados/AAAAMMDD-...sql`.

## 2. Preparación del formulario

- [x] 2.1 Tomar `1002011603` (hecho por el desarrollador) y leer su `AGENTS.md`; verificado que aparece
  `JK3-ADA/Forms/1002011603-generadorAsientosCompras/`.
- [x] 2.2 Leer el código real de referencia de `administradorAsientosVentas` (1002011618): `verComprobante()`,
  `imprimirAsiento()`, `IMPRIMIRASIENTO_CLICK` y el armado de la columna `VER_COMPROBANTE`
  (grafía de `ReporteJKMT`, HTML del ícono, lectura de seleccionados). Verificar: patrones anotados antes de
  editar.
- [x] 2.3 Linkear dependencias mostrando antes la tabla al desarrollador y con su confirmación:
  `linkear_webservice_formulario` para `PROC_GET_FORMATO_COMPROBANTE` y `PROC_LLENAR_TABLA_TEMP_FILTRO`;
  `linkear_reporte_formulario` para `reporteAsientoModulos` y `FacturaProv`. Verificar con
  `listar_webservices_del_formulario`/`listar_reportes_del_formulario` y en `dependencias/dependencias.json`.

## 3. Grilla GRILLA_LISTADO_COMPROBANTES

- [x] 3.1 Con `agregar_columna_grilla` en el control 100202070, crear las columnas `VER_COMPROBANTE`
  ("Ver Comprobante"), `CUIT` ("NIT") y `RAZON_SOCIAL` ("Proveedor"), no editables, mismas propiedades que las
  existentes. Verificar: aparecen en `obtener_estado_formulario`/`form.json` con su ID.
- [x] 3.2 Con `modificar_columna_grilla`, fijar `POSICION` de las 18 columnas según la tabla de design.md
  (decisión 5), sin modificar `ORDEN`. Verificar: `POSICION` 1..18 sin repetidos en `form.json`.

## 4. Botón Imprimir Asiento

- [x] 4.1 Con `crear_control`, crear `btnImprimirAsiento` ("Imprimir Asiento", `COD_TIPO_CONTROL` 25,
  `RESPONSIVE` `col-md-3`, ORDEN 3) dentro de `CONTROL_FORM_100202082`. Verificar: queda a continuación de
  `btnEliminarAsiento` en `form.json`.

## 5. Eventos JS

- [x] 5.1 Editar `eventos/1002011603-FORM_SCRIPTS.js` agregando `verComprobante(codComprobanteProveedor)` e
  `imprimirAsiento()` según design.md (decisiones 3 y 4): `WebserviceJKMT.Ejecutar`, `BSAlert` (no `alert`),
  `let`, jQuery, selección filtrada igual que `eliminarAsientoXFila()`, una sola llamada a
  `PROC_LLENAR_TABLA_TEMP_FILTRO` con los `COD_ASIENTO_MODULO` no nulos separados por `|`. Verificar: revisión
  del código contra jk3-javascript-conventions.
- [x] 5.2 En el mismo `eventos/1002011603-FORM_SCRIPTS.js`, dentro del loop de `cargarGrilla()`, armar la celda
  `resultados[i].VER_COMPROBANTE` con el ícono que llama a `verComprobante(COD_COMPROBANTE_PROVEEDOR)`, sin
  cambiar el armado de `VER_ASIENTO` ni del resto de celdas. `BTNACTUALIZAR_CLICK` no se toca. Verificar: diff
  acotado a esa línea.
- [x] 5.3 Crear con `crear_evento_control` el click de `btnImprimirAsiento` (`BTNIMPRIMIRASIENTO_CLICK`) que solo
  llama a `imprimirAsiento()`. Verificar: el archivo aparece en `eventos/`.

- [x] 5.4 En `eventos/1002011603-FORM_SCRIPTS.js`, `levantarModal(codAsientoModulo)` valida código nulo/vacío y
  muestra `BSAlert("El comprobante seleccionado no posee un asiento contable")` sin abrir el modal (design.md,
  decisión 5b). Agregada tras la verificación manual con confirmación del desarrollador. Verificar: compilar y
  probar el ojo verde en una fila sin asiento y en una con asiento.

## 6. Compilación

- [x] 6.1 Ejecutar `compilar_y_previsualizar`, esperar `exitoso: true` y releer en fresco `form.json`/`form.html`
  buscando `GRILLA_LISTADO_COMPROBANTES`, `VER_COMPROBANTE`, `CUIT`, `RAZON_SOCIAL` y `btnImprimirAsiento`.

## 7. Testing

- [x] 7.1 Testing automatizado (Playwright): `generadorAsientosCompras` (1002011603) ya está en
  `playwright/formularios.json`, el smoke genérico lo cubre sin spec nuevo. Correr
  `npm test -- -g "generadorAsientosCompras"` y verificar verde.
- [ ] 7.2 Testing con Claude in Chrome (opcional, contra DESARROLLO): actualizar la grilla, ejercitar "Ver
  Comprobante" en una fila, e "Imprimir Asiento" sin selección, con selección mixta y con solo filas sin asiento;
  registrar qué se ejercitó.
- [x] 7.3 Verificación manual (requiere confirmación del desarrollador, preferentemente con captura):
  - orden de columnas y datos de NIT/Proveedor correctos para comprobantes de al menos dos proveedores;
  - reporte del comprobante (incluido un tipo sin formato → `FacturaProv`) y mensaje de error cuando
    `RESULTADO = 0`;
  - `reporteAsientoModulos` muestra proveedor y NIT en el encabezado;
  - regresión: Ver Asiento, Generar Asiento y Eliminar Asiento funcionan igual, y `VER_ASIENTO` no muestra un
    asiento ajeno en filas sin asiento.

  Resultado 2026-10-07 (desarrollador, con capturas; DESARROLLO, FUTURO S.A, 01/01/2026–30/09/2026):
  - [x] Orden de columnas y NIT/Proveedor correctos (OMNI S.A., MEGA OFFICE S.R.L., DATA MODE SA).
  - [x] Ver Comprobante abre `FacturaProv` (P-0001-00000034); ningún comprobante de proveedor de DESARROLLO tiene
    talonario con formato propio.
  - [x] Mensaje con `RESULTADO = 0`: no reproducible con los datos de DESARROLLO; el desarrollador acepta cerrarlo sin probar.
  - [x] `reporteAsientoModulos` muestra Cli/Prov OMNI S.A. y Doc. 20234309162 (P-0002-00000349).
  - [x] Avisos de Imprimir Asiento: sin selección → "Debe seleccionar al menos un comprobante"; solo P-0001-00000034
    y P-0003-00000003 → "Los comprobantes seleccionados no tienen asiento generado".
  - [x] Eliminar Asiento (P-0002-00000998) y Generar Asiento con Asiento Modelo "FAC COMPRAS" (restauró el
    asiento borrado) funcionan como antes.
  - [x] Ver Asiento abre el asiento en filas con asiento (0-0000-00001234, registro 1332067). En filas sin asiento
    el modal da "conversion error from string null" (`clave=null`); comportamiento previo al change, ya no muestra
    un asiento ajeno.

## 8. Cierre

- [x] 8.1 Liberar el formulario: liberado por el desarrollador desde el IDE (el checkout no se libera con `liberar_inspeccion_formulario`, que solo aplica al modo inspección).
