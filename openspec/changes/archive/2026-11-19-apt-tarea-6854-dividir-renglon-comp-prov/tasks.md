# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`).
Leer `<form>/AGENTS.md` antes de empezar. Ver design.md para la fórmula de cálculo y las decisiones.

## 1. Base de datos (objetos nuevos, DESARROLLO)

Scripts en `db-scripts/modificarComprobantesProveedores/pendientes/` (en adelante `pendientes/`), en este orden. Ningún SP tiene parámetros BLOB.
Para las verificaciones, usar un comprobante de prueba sin asiento ni dependencias, con un renglón de total 1160, y cargar el staging con los SPs públicos (no con `INSERT` directo).

- [x] 1.1 Crear la tabla `SEMI_DET_DIV_RENGLONES_PROV` y el generador `GEN_SEMI_DET_DIV_RENGLONES_PROV` con `pendientes/01-semi-det-div-renglones-prov.sql`. Verificar con `describe-table`:
  - las columnas;
  - la PK;
  - la clave única `(COD_COMPROBANTE_PROVEEDOR, ORDEN, COD_ARTICULO)`;
  - la FK a `ARTICULOS`.
- [x] 1.2 Crear `PRV_VAL_RENG_ORIG_DIV_PROV` con `pendientes/02-prv-val-reng-orig-div-prov.sql`. Verificar:
  - devuelve `MENSAJE_ERROR` nulo con el renglón de prueba;
  - con un renglón con `COD_CIRCUITO`, devuelve un bloqueo. En DESARROLLO esos renglones están en comprobantes sin `COD_PROVEEDOR`; el mensaje específico lo agrega la 1.8.
- [x] 1.3 Crear `PRV_CALC_DIV_RENGLON_PROV` con `pendientes/03-prv-calc-div-renglon-prov.sql`.
- [x] 1.4 Crear los públicos del staging:
  - `PROC_INS_SEMI_DIV_RENG_PROV` (`pendientes/04-proc-ins-semi-div-reng-prov.sql`);
  - `PROC_SET_SEMI_DIV_RENG_PROV` (`05-proc-set-semi-div-reng-prov.sql`);
  - `PROC_DEL_SEMI_DIV_RENG_PROV` (`06-proc-del-semi-div-reng-prov.sql`);
  - `PROC_LIST_SEMI_DIV_RENG_PROV` (`07-proc-list-semi-div-reng-prov.sql`).

  Verificar sobre el renglón de prueba:
  - `PROC_INS_SEMI` deja el lote vacío;
  - dos `PROC_SET_SEMI` (`ART_A` 580, `ART_B` 580) dejan 2 filas en `PROC_LIST_SEMI`;
  - un tercer `SET` de `ART_A` con 579 reemplaza su total y no agrega una fila;
  - `SET` con total 0 o con un artículo inexistente devuelve `RESULTADO` 0;
  - `PROC_DEL_SEMI` de `ART_B` lo quita;
  - `PROC_INS_SEMI` sobre un renglón con `COD_CIRCUITO` devuelve `RESULTADO` 0.
- [x] 1.5 Crear `PROC_GET_CALC_DIV_RENG_PROV` con `pendientes/08-proc-get-calc-div-reng-prov.sql`. Verificar con el staging de prueba:
  - con `ART_A` 580 y `ART_B` 580: `RESULTADO` 1, 2 filas, y cada una cumple `NETO+NO_GRAVADO+EXENTO+IVA+IMPUESTO+PERCEPCION_IVA+PERCEPCION_IMPUESTO = TOTAL`;
  - con `ART_B` cambiado a 579: `RESULTADO` 0 y el mensaje de diferencia;
  - con un solo destino: el mensaje de "al menos 2 artículos".
- [x] 1.6 Crear `PROC_INS_DIV_RENGLON_PROV` con `pendientes/09-proc-ins-div-renglon-prov.sql`. Verificar en DESARROLLO sobre el comprobante de prueba:
  - con un staging válido: desaparece el `ORDEN` original, aparecen `MAX(ORDEN)+1..n`, la suma de `TOTAL` del detalle no cambia y el lote queda vacío;
  - con un renglón que tiene `COD_CIRCUITO`: devuelve `RESULTADO` 0 y el detalle queda igual;
  - con un comprobante con asiento y un artículo de otra `COD_CUENTA_COMPRA`: devuelve el mensaje de cuenta, y el detalle y el staging quedan igual.
- [x] 1.7 Crear `PROC_LIST_COMP_PROV_X_NRO` con `pendientes/10-proc-list-comp-prov-x-nro.sql`. Verificar con `SELECT * FROM PROC_LIST_COMP_PROV_X_NRO('0001')` que solo vienen comprobantes no anulados, a lo sumo 200 filas y ordenados por fecha descendente.
- [x] 1.8 Aplicar `pendientes/11-prv-val-reng-orig-div-prov-sin-proveedor.sql` (respaldo en `rollback/`): `PRV_VAL_RENG_ORIG_DIV_PROV` distingue el comprobante sin proveedor del inexistente. Verificar:
  - un renglón con `COD_CIRCUITO` (comprobante sin `COD_PROVEEDOR`) devuelve "El comprobante no tiene proveedor y no puede dividirse.";
  - un `COD_COMPROBANTE_PROVEEDOR` inexistente devuelve "El comprobante no existe.";
  - el renglón de prueba válido sigue devolviendo `MENSAJE_ERROR` nulo.
- [x] 1.9 Aplicar `pendientes/12-prv-calc-div-renglon-prov-fecha-alicuota.sql` (respaldo en `rollback/`): `PRV_CALC_DIV_RENGLON_PROV` usa `FECHA` en vez de `FECHA_IVA` y rechaza un destino sin alícuota de compra. Verificar con `PROC_GET_CALC_DIV_RENG_PROV`:
  - una orden de compra (sin `FECHA_IVA`) dividida en 2 artículos con alícuota: `IVA` > 0;
  - un destino con `CONDICION_IMPUESTO_VENTA` 'Exento': queda todo `EXENTO`;
  - un destino sin alícuota para el proveedor: `RESULTADO` 0 con el mensaje que nombra el artículo, y ninguna otra fila.

## 2. Webservices, browser y dependencias

- [x] 2.1 `crear_webservice_desde_procedure`, linkeados al formulario 1111210261, para `PROC_INS_SEMI_DIV_RENG_PROV`, `PROC_SET_SEMI_DIV_RENG_PROV`, `PROC_DEL_SEMI_DIV_RENG_PROV`, `PROC_LIST_SEMI_DIV_RENG_PROV`, `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV`. Verificar con `consultar_parametros_webservice`:
  - los nombres de parámetro registrados: `P_COD_COMPROBANTE_PROVEEDOR`, `P_ORDEN` y, en SET/DEL, `P_COD_ARTICULO`, más `P_TOTAL` en SET;
  - que ninguno sea de tipo BLOB.
- [x] 2.2 `crear_browser` `BROW_PROC_LIST_COMP_PROV_X_NRO` (título "Buscar comprobante por número", SSQL `SELECT * FROM PROC_LIST_COMP_PROV_X_NRO(@P_NRO_COMPROBANTE)`):
  - `agregar_parametro_entrada_browser` con `P_NRO_COMPROBANTE`;
  - `agregar_columna_salida_browser` para `NRO_COMPROBANTE`, `RAZON_SOCIAL`, `TIPO_COMPROBANTE`, `FECHA` y `TOTAL` (además de `COD_COMPROBANTE_PROVEEDOR`);
  - `linkear_browser_formulario`.

  Verificar con `consultar_browser_por_nombre`.
- [x] 2.3 Detectar las dependencias faltantes del formulario según `<form>/skills/detectar_dependencias_faltantes.md`: webservices ya usados y no declarados (`PROC_GET_COMP_PROV_COM_X_COD`, `PROC_GET_COMP_PROV_X_COD`, `getCuotasCompProv`, `getPDFXMLCompProv`, `PROC_UPDATE_COMP_PROVEEDORES`, etc.). Mostrar la tabla y linkear **solo con confirmación explícita** del desarrollador. Verificar que figuren en `<form>/dependencias/dependencias.json`.

## 3. Búsqueda por número (sin el modal de ver_comprobantes_proveedores)

- [x] 3.1 `eliminar_control` sobre `MODAL_VER_COMP_PROV` (111122810), con su HTMLBOX 111122811.
- [x] 3.2 En `<form>/eventos/1111210261-FORM_SCRIPTS.js` (edición del archivo, código completo):
  - reemplazar `verComprobantesProvModal()` por `buscarComprobantePorNumero()`, que lee `$("#CONTROL_FORM_111122778").getNroComprobante()` (vacío o todo en ceros = sin filtro) y llama a `BrowsersJKMT.Iniciar("BROW_PROC_LIST_COMP_PROV_X_NRO", { P_NRO_COMPROBANTE: nro }, function (fila) { continuarCargarDatosComprobante(fila.COD_COMPROBANTE_PROVEEDOR); }, function () {})`;
  - borrar `cancelarBusqueda()` y, en `continuarCargarDatosComprobante`, el `.modal("hide")` y `Session("AbreDesdeOtroForm", ...)`.

  Releer en frío contra el original y confirmar que no se perdieron funciones (archivos, cuotas, guardar).
- [x] 3.3 Editar `<form>/eventos/1111210261-111122779-CONTROL_FORM_111122779_CLICK.js` para que llame a `buscarComprobantePorNumero();` (hoy llama a `verComprobantesProvModal();`).
- [x] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.html` que no existe `MODAL_VER_COMP_PROV` ni `iframe_verComprobante`.

## 4. Solapa Conceptos y formato de importes

- [x] 4.1 En `<form>/eventos/1111210261-FORM_ONLOAD.js`:
  - agregar `$("#TAB_CONTROL_FORM_111122797").hide();` (mismo patrón que el tab 111122796);
  - quitar `limpiarGrilla`/`ocultarSeleccion` de `GRIDCONCEPTOS`;
  - pasar de `document.getElementById(...).value = ""` a `$("#...").val("")` en los controles que se tocan (convención jQuery).

  En `FORM_SCRIPTS.js`, quitar la llamada a `cargarGrillaConceptosCompras` y comentar la función, con fecha y desarrollador.
- [x] 4.2 `eliminar_control` sobre el HTMLBOX de totales 111122800. Después, `crear_control` de 9 STATIC (tipo 6) dentro del DIV 111122799 con los mismos `ID`s, título, `CLASE: jk_Moneda` y `RESPONSIVE` Bootstrap: `txtNeto`, `txtNoGravado`, `txtExento`, `txtIva`, `txtImpuesto`, `txtPercepIva`, `txtPercepImp`, `txtRedondeo`, `txtTotal`. Ajustar el HTMLBOX de estilos 111122752 si fija la altura de 111122799.
- [x] 4.3 En `FORM_SCRIPTS.js`:
  - `cargarImportesComprobante` escribe los valores sin `formatearNumeroinicio` (con `.val(...)`);
  - `cargarGrillaCuotas` deja de formatear `IMPORTE` con `toLocaleString`;
  - en `actualizarfechacuota`, `MONTO_CUOTA` pasa a `data.IMPORTE`, sin `formatearNumero`.
- [x] 4.4 `modificar_columna_grilla` con `CLASE: jk_Numero` en las columnas de `GRIDARTICULOS` (111122805): `CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `TOTAL`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO`. También en `IMPORTE` de `GRILLA_CUOTAS` (111749448). Reducir `<form>/eventos/1111210261-111122805-GRIDARTICULOS_ONPINTARCELDA.js` a `return valor;`.
- [x] 4.5 `compilar_y_previsualizar` y verificar en frío:
  - en `form.html`, los 9 `txt*` con `class="... jk_Moneda"` y las columnas con `jk_Numero`;
  - en `form.json`, que ningún control tenga `jk_Numero` y `jk_Moneda` juntas;
  - que `TAB_CONTROL_FORM_111122797` sigue existiendo (solo oculto por JS).

## 5. División de renglón

- [x] 5.1 Antes de crear eventos, confirmar en `<form>/skills/esquema-eventos.json` (`relaciones_controles`) que el tipo 25 (BUTTON) admite el evento 2 (click). Revisar en `skills/` cómo se configura el dataset de un SELECTDATASET (17) para listar artículos activos.
- [x] 5.2 `crear_control`:
  - botón `btnDividirRenglon` ("Dividir renglón") en `GRIDARTICULOSCOMPRAS` (111122804), sobre `GRIDARTICULOS`;
  - modal `MODAL_DIVIDIR_RENGLON` (tipo 33) con STATICs `lblDivArticuloOrig`, `lblDivDetalleOrig` y `lblDivTotalOrig` (`jk_Moneda`);
  - carga: `selDivArticulo` (SELECTDATASET, tipo 17, artículos activos), `txtDivTotal` (`jk_Numero`), botones `btnAgregarRenglonDiv` y `btnQuitarRenglonDiv`;
  - `GRILLA_DIVISION` de solo lectura con columnas `COD_ARTICULO`, `DETALLE`, `TOTAL`, `NETO`, `IVA`, `IMPUESTO` (importes con `jk_Numero`);
  - botones `btnCalcularDivision`, `btnConfirmarDivision`.
- [x] 5.3 En `FORM_ONLOAD.js`, `GRIDARTICULOS` pasa de `ocultarSeleccion` a selección simple, y se agrega `limpiarGrilla("GRILLA_DIVISION")`. En `FORM_SCRIPTS.js`, nuevas funciones (cada una hace una sola llamada a su webservice; con `RESULTADO` 0 muestra `BSAlert` con `MENSAJE_ERROR`):
  - `abrirDivisionRenglon()`: valida comprobante cargado y un renglón seleccionado y llama a `PROC_INS_SEMI_DIV_RENG_PROV`. Si sale bien, guarda comprobante y orden del renglón, limpia `GRILLA_DIVISION` y abre el modal;
  - `agregarRenglonDivision()`: `PROC_SET_SEMI_DIV_RENG_PROV` con `selDivArticulo` y `txtDivTotal.val()` (sin formato); después, `cargarGrillaDivision()`;
  - `quitarRenglonDivision()`: valida una fila seleccionada en `GRILLA_DIVISION`, llama a `PROC_DEL_SEMI_DIV_RENG_PROV` y después a `cargarGrillaDivision()`;
  - `cargarGrillaDivision()`: `PROC_LIST_SEMI_DIV_RENG_PROV` → `GRILLA_DIVISION`;
  - `calcularDivision()`: `PROC_GET_CALC_DIV_RENG_PROV`; si sale bien, llena `NETO`/`IVA`/`IMPUESTO`;
  - `confirmarDivision()`: valida el período cerrado con `getPeriodosCerrados` (objeto de parámetros propio) y llama a `PROC_INS_DIV_RENGLON_PROV`; si sale bien, cierra el modal y recarga `cargarGrillaArticulos(codComprobanteProv)`.

  Releer en frío.
- [x] 5.4 `crear_evento_control` (click) para `btnDividirRenglon`, `btnAgregarRenglonDiv`, `btnQuitarRenglonDiv`, `btnCalcularDivision` y `btnConfirmarDivision`. Cada uno solo llama a su función.
- [x] 5.5 `compilar_y_previsualizar` y verificar en frío en `form.html` el botón, el modal, la grilla con sus columnas y las clases.

## 6. Verificación integrada

- [x] 6.1 Testing con Claude in Chrome contra DESARROLLO, con el formulario abierto. Ejercitar:
  - búsqueda por un número repetido y por uno inexistente;
  - carga del comprobante;
  - totales y grillas con formato;
  - Conceptos oculto;
  - carga de destinos: agregar, reemplazar el total del mismo artículo, quitar, y reabrir el modal sin confirmar (grilla vacía);
  - división válida (`GRIDARTICULOS` recargada, totales de cabecera iguales);
  - suma distinta;
  - renglón con circuito (bloqueado al abrir el modal);
  - comprobante con asiento y artículo de otra cuenta.

  Dejar el detalle de lo ejercitado en el resultado de la task.

  **Resultado (2026-11-19, DESARROLLO, usuario APELAEZ):**
  - Búsqueda: `99999991` → "La busqueda no trajo ningun registro". `00000323` → 5 comprobantes de distintos proveedores. **Bug corregido en la prueba**: con segmentos vacíos `getNroComprobante()` devuelve `"--00000323"` y el `CONTAINING` no encontraba nada; `buscarComprobantePorNumero` ahora quita los guiones de los extremos (y, con un segmento vacío en el medio, filtra por el último cargado). Compilado OK.
  - Carga de 22897 (`O-0004-00000323`): cabecera, `GRIDARTICULOS`, cuotas. Los 9 `txt*` con `jk_Moneda` (`$ 7,463.9`), grillas con `jk_Numero` (`1,800`). `TAB_CONTROL_FORM_111122797` existe y está oculto.
  - Modal: sin renglón seleccionado → aviso. Agregar `CAFE-0904` 800 y `CAFE-0912` 1000; `CAFE-0904` otra vez con 700 reemplaza el total sin agregar una fila; Quitar la saca; reabrir sin confirmar → grilla vacía.
  - Suma 1700 contra 1800 → mensaje con diferencia 100. Un solo destino → "al menos 2 artículos".
  - 22868 renglón 2 (`COD_CIRCUITO`, sin proveedor) → bloqueado al abrir: "El comprobante no tiene proveedor y no puede dividirse."
  - 9936 (con asiento) con `CAFE-0904` (cuenta 5105 contra 4988): Calcular → "…CAFE-0904 no tiene la misma cuenta de compra que el artículo FYA-0004." Confirmar → frenado antes por "El mes está cerrado contablemente". Detalle sin cambios.
  - División válida de 22897 renglón 2 (`CAFE-0912` 1800) → "El renglón se dividió correctamente". Desaparece el `ORDEN` 2 y aparecen el 7 (`CAFE-0904` 800, exento) y el 8 (`CAFE-0912` 1000, exento). La suma del detalle (7463.9) sigue igual al total de cabecera, los totales del formulario no cambian y el staging del renglón quedó vacío.
  - Observaciones, no corregidas: `GRILLA_DIVISION` no muestra `EXENTO`/`NO_GRAVADO` (con destinos exentos la previsualización queda en 0); el mensaje de diferencia trae montos sin formato (`1700.000`); el browser muestra proveedor `null` en requisiciones y fecha sin formato; "Fecha Iva: Invalid date" en órdenes de compra (previo al change); queda un lote de staging abandonado de la prueba en 9936 (esperable según design).
- [x] 6.2 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) y no hay spec que escribir. Correr `npm test -- -g "modificarComprobantesProveedores"` y verificar que pasa (smoke: abre y los controles responden; no es aval funcional).
- [x] 6.3 Verificación manual: el desarrollador confirma, con captura, que los importes se ven con el separador y el símbolo de moneda de la configuración de Tepic, y que el layout de los totales no se rompe en pantalla angosta.
  - Confirmado por el desarrollador el 2026-11-19 (`workspace/Screenshot_11.png`): grilla con `1,036.8`, totales `$ 0` / `$ 4,117.9` apilados en pantalla angosta.

## 7. Ajustes posteriores a la verificación (pedido del desarrollador, 2026-11-19)

- [x] 7.1 Quitar los bordes negros de los paneles: `eliminar_control` sobre los HTMLBOX de estilos 111122741 y 111122752 (`border: groove` sobre 111122732/733/734/799, `height: 60px` en 111122732 y un `maxlength` en CSS que no tenía efecto).
- [x] 7.2 Reemplazar los HTMLBOX por controles aprobados:
  - 111122782 → STATIC `lblTansp` ("Transp.", `jk_Moneda`) y STATIC `txtConcepto` ("Concepto") en 111122762;
  - 111122851 → SELECT (15) `ddlTipoNroInterno` (lista fija Factura=1 / Honorario=2 cargada en `FORM_ONLOAD`, excepción de CTRL-01) y STATIC `Txt_NInterno` en 111122763;
  - se eliminan los HTMLBOX vacíos 111122781, 111122852 y 111749445.

  En `FORM_SCRIPTS.js`: `cargarDatosNumerosInternos` usa `ddlTipoNroInterno`; `continuarModificar` corrige `if (Op_Fac.checked = true)` (asignación: mandaba siempre 1). Sin elección, manda el tipo original del comprobante (hay comprobantes con tipo 3).
- [x] 7.3 `GRILLA_DIVISION`: columnas `EXENTO` y `NO_GRAVADO` (`jk_Numero`). `cargarFechasComprobante` deja vacío el control si la fecha es nula (EVT-03; antes "Invalid date" en `dtFechaIVA`). Compilado y verificado en frío.
- [x] 7.4 Aplicar `pendientes/13-prv-calc-div-renglon-prov-mensaje.sql` (mensaje de diferencia con 2 decimales) y `pendientes/14-proc-list-comp-prov-x-nro-sin-proveedor.sql` (`RAZON_SOCIAL` vacía en vez de NULL), con respaldo en `rollback/`.
- [x] 7.5 Reverificar en Chrome: paneles sin borde, nuevos controles con datos y Guardar Cambios con el tipo de nro. interno.
  - Hecho (2026-11-19): paneles sin borde; `txtConcepto`, `ddlTipoNroInterno` (3 opciones) y `Txt_NInterno` cargan; `dtFechaIVA` vacía en la orden 22897; `GRILLA_DIVISION` muestra `Exento` (500 / 536.8 en 22897 renglón 3, staging vaciado después); mensaje "La suma de los totales (1000.00) … Diferencia: 36.80."; `PROC_LIST_COMP_PROV_X_NRO` devuelve `RAZON_SOCIAL` vacía para `Q-0004-00000323`.
  - Guardar Cambios en la factura 22884 (`C-FCCA-00154640`, tipo nro. interno 3) con Honorario → "Proceso realizado exitosamente". El tipo sigue en 3 porque `PROC_UPDATE_COMP_PROVEEDORES` usa `TIPONROINTERNO` solo para decidir en qué columna grabar `NROINTERNO` (`CODIGO_COMP`/`CODIGO_HONORARIOS`), y el formulario no envía `NROINTERNO` (comentado de antes). Comportamiento previo al change, sin efecto en los datos.

## Workflow follow-up

- Aplicar los scripts `01` a `10` en DESARROLLO solo con la confirmación explícita del programador (`jkmate-apply`). Al aplicarlos, pasan a `aplicados/`.
- Archivar con `jkmate-archive` una vez verificado.
