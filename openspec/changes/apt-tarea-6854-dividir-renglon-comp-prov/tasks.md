# Tasks

Formulario: `JK3-ADA/Forms/1111210261-modificarComprobantesProveedores/` (en adelante `<form>`).
Leer `<form>/AGENTS.md` antes de empezar. Ver design.md para la fórmula de cálculo y las decisiones.

## 1. Base de datos (objetos nuevos, DESARROLLO)

- [ ] 1.1 Crear `PRV_CALC_DIV_RENGLON_PROV` con `db-scripts/modificarComprobantesProveedores/pendientes/01-prv-calc-div-renglon-prov.sql`. Verificar en un comprobante sin asiento ni dependencias: un renglón de total 1160 dividido en `'ART_A;580|ART_B;580'` devuelve 2 filas con `MENSAJE_ERROR` NULL y cada una cumple `NETO+NO_GRAVADO+EXENTO+IVA+IMPUESTO+PERCEPCION_IVA+PERCEPCION_IMPUESTO = TOTAL`. Con `'ART_A;580|ART_B;579'`, una fila con el mensaje de diferencia.
- [ ] 1.2 Crear `PROC_GET_CALC_DIV_RENG_PROV` con `.../pendientes/02-proc-get-calc-div-reng-prov.sql`. Verificar con `SELECT` las mismas dos entradas de 1.1: `RESULTADO` 1 con filas, y `RESULTADO` 0 con mensaje.
- [ ] 1.3 Crear `PROC_INS_DIV_RENGLON_PROV` con `.../pendientes/03-proc-ins-div-renglon-prov.sql`. Verificar en DESARROLLO sobre un comprobante de prueba que:
  - con una entrada válida desaparece el `ORDEN` original, aparecen `MAX(ORDEN)+1..n` y la suma de `TOTAL` del detalle no cambia;
  - con un renglón que tiene `COD_CIRCUITO` devuelve `RESULTADO` 0 y el detalle queda igual;
  - con un comprobante con asiento y un artículo de otra `COD_CUENTA_COMPRA` devuelve el mensaje de cuenta.
- [ ] 1.4 Crear `PROC_LIST_COMP_PROV_X_NRO` con `.../pendientes/04-proc-list-comp-prov-x-nro.sql`. Verificar con `SELECT * FROM PROC_LIST_COMP_PROV_X_NRO('0001')` que solo vienen comprobantes no anulados, a lo sumo 200 filas y ordenados por fecha descendente.

## 2. Webservices, browser y dependencias

- [ ] 2.1 `crear_webservice_desde_procedure` para `PROC_GET_CALC_DIV_RENG_PROV` y `PROC_INS_DIV_RENGLON_PROV`, linkeados al formulario 1111210261. Verificar con `consultar_parametros_webservice` los nombres de parámetro registrados (`P_COD_COMPROBANTE_PROVEEDOR`, `P_ORDEN`, `P_RENGLONES`) y que `P_RENGLONES` sea de tipo texto/BLOB.
- [ ] 2.2 `crear_browser` `BROW_PROC_LIST_COMP_PROV_X_NRO` (título "Buscar comprobante por número", SSQL `SELECT * FROM PROC_LIST_COMP_PROV_X_NRO(@P_NRO_COMPROBANTE)`):
  - `agregar_parametro_entrada_browser` con `P_NRO_COMPROBANTE`;
  - `agregar_columna_salida_browser` para `NRO_COMPROBANTE`, `RAZON_SOCIAL`, `TIPO_COMPROBANTE`, `FECHA` y `TOTAL` (además de `COD_COMPROBANTE_PROVEEDOR`);
  - `linkear_browser_formulario`.

  Verificar con `consultar_browser_por_nombre`.
- [ ] 2.3 Detectar las dependencias faltantes del formulario según `<form>/skills/detectar_dependencias_faltantes.md`: webservices ya usados y no declarados (`PROC_GET_COMP_PROV_COM_X_COD`, `PROC_GET_COMP_PROV_X_COD`, `getCuotasCompProv`, `getPDFXMLCompProv`, `PROC_UPDATE_COMP_PROVEEDORES`, etc.). Mostrar la tabla y linkear **solo con confirmación explícita** del desarrollador. Verificar que figuren en `<form>/dependencias/dependencias.json`.

## 3. Búsqueda por número (sin el modal de ver_comprobantes_proveedores)

- [ ] 3.1 `eliminar_control` sobre `MODAL_VER_COMP_PROV` (111122810), con su HTMLBOX 111122811.
- [ ] 3.2 En `<form>/eventos/1111210261-FORM_SCRIPTS.js` (edición del archivo, código completo):
  - reemplazar `verComprobantesProvModal()` por `buscarComprobantePorNumero()`, que lee `$("#CONTROL_FORM_111122778").getNroComprobante()` (vacío o todo en ceros = sin filtro) y llama a `BrowsersJKMT.Iniciar("BROW_PROC_LIST_COMP_PROV_X_NRO", { P_NRO_COMPROBANTE: nro }, function (fila) { continuarCargarDatosComprobante(fila.COD_COMPROBANTE_PROVEEDOR); }, function () {})`;
  - borrar `cancelarBusqueda()` y, en `continuarCargarDatosComprobante`, el `.modal("hide")` y `Session("AbreDesdeOtroForm", ...)`.

  Releer en frío contra el original y confirmar que no se perdieron funciones (archivos, cuotas, guardar).
- [ ] 3.3 Editar `<form>/eventos/1111210261-111122779-CONTROL_FORM_111122779_CLICK.js` para que llame a `buscarComprobantePorNumero();` (hoy llama a `verComprobantesProvModal();`).
- [ ] 3.4 `compilar_y_previsualizar` (esperar `exitoso: true`) y verificar en frío en `form.html` que no existe `MODAL_VER_COMP_PROV` ni `iframe_verComprobante`.

## 4. Solapa Conceptos y formato de importes

- [ ] 4.1 En `<form>/eventos/1111210261-FORM_ONLOAD.js`:
  - agregar `$("#TAB_CONTROL_FORM_111122797").hide();` (mismo patrón que el tab 111122796);
  - quitar `limpiarGrilla`/`ocultarSeleccion` de `GRIDCONCEPTOS`;
  - pasar de `document.getElementById(...).value = ""` a `$("#...").val("")` en los controles que se tocan (convención jQuery).

  En `FORM_SCRIPTS.js`, quitar la llamada a `cargarGrillaConceptosCompras` y comentar la función, con fecha y desarrollador.
- [ ] 4.2 `eliminar_control` sobre el HTMLBOX de totales 111122800. Después, `crear_control` de 9 STATIC (tipo 6) dentro del DIV 111122799 con los mismos `ID`s, título, `CLASE: jk_Moneda` y `RESPONSIVE` Bootstrap: `txtNeto`, `txtNoGravado`, `txtExento`, `txtIva`, `txtImpuesto`, `txtPercepIva`, `txtPercepImp`, `txtRedondeo`, `txtTotal`. Ajustar el HTMLBOX de estilos 111122752 si fija la altura de 111122799.
- [ ] 4.3 En `FORM_SCRIPTS.js`:
  - `cargarImportesComprobante` escribe los valores sin `formatearNumeroinicio` (con `.val(...)`);
  - `cargarGrillaCuotas` deja de formatear `IMPORTE` con `toLocaleString`;
  - en `actualizarfechacuota`, `MONTO_CUOTA` pasa a `data.IMPORTE`, sin `formatearNumero`.
- [ ] 4.4 `modificar_columna_grilla` con `CLASE: jk_Numero` en las columnas de `GRIDARTICULOS` (111122805): `CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `TOTAL`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA` y `PERCEPCION_IMPUESTO`. También en `IMPORTE` de `GRILLA_CUOTAS` (111749448). Reducir `<form>/eventos/1111210261-111122805-GRIDARTICULOS_ONPINTARCELDA.js` a `return valor;`.
- [ ] 4.5 `compilar_y_previsualizar` y verificar en frío:
  - en `form.html`, los 9 `txt*` con `class="... jk_Moneda"` y las columnas con `jk_Numero`;
  - en `form.json`, que ningún control tenga `jk_Numero` y `jk_Moneda` juntas;
  - que `TAB_CONTROL_FORM_111122797` sigue existiendo (solo oculto por JS).

## 5. División de renglón

- [ ] 5.1 Antes de crear eventos, confirmar en `<form>/skills/esquema-eventos.json` (`relaciones_controles`) que el tipo 25 (BUTTON) admite el evento 2 (click). Revisar también qué tipo de control se puede usar en una columna de grilla editable para elegir artículo; si SELECTDATASET (17) no está soportado en columna, usar INPUT TEXT con un browser de artículos y documentar la decisión en design.md.
- [ ] 5.2 `crear_control`:
  - botón `btnDividirRenglon` ("Dividir renglón") en `GRIDARTICULOSCOMPRAS` (111122804), sobre `GRIDARTICULOS`;
  - modal `MODAL_DIVIDIR_RENGLON` (tipo 33) con STATICs `lblDivArticuloOrig`, `lblDivDetalleOrig` y `lblDivTotalOrig` (`jk_Moneda`);
  - `GRILLA_DIVISION` con columnas `COD_ARTICULO`, `DETALLE`, `TOTAL` (editable, `jk_Numero`), y `NETO`, `IVA`, `IMPUESTO` (solo lectura, `jk_Numero`);
  - botones `btnAgregarRenglonDiv`, `btnCalcularDivision`, `btnConfirmarDivision`.
- [ ] 5.3 En `FORM_ONLOAD.js`, `GRIDARTICULOS` pasa de `ocultarSeleccion` a selección simple, y se agrega `limpiarGrilla("GRILLA_DIVISION")`. En `FORM_SCRIPTS.js`, nuevas funciones:
  - `abrirDivisionRenglon()`: valida comprobante cargado y un renglón seleccionado y abre el modal;
  - `armarRenglonesDivision()`: arma `'COD;TOTAL|...'` desde `GRILLA_DIVISION` con `.val()`, sin formato;
  - `calcularDivision()`: una sola llamada a `PROC_GET_CALC_DIV_RENG_PROV`; con `RESULTADO` 0 muestra `BSAlert`, si no llena `NETO`/`IVA`/`IMPUESTO`;
  - `confirmarDivision()`: valida el período cerrado con `getPeriodosCerrados` (objeto de parámetros propio) y llama a `PROC_INS_DIV_RENGLON_PROV`; si sale bien, cierra el modal y recarga `cargarGrillaArticulos(codComprobanteProv)`.

  Releer en frío.
- [ ] 5.4 `crear_evento_control` (click) para `btnDividirRenglon`, `btnAgregarRenglonDiv`, `btnCalcularDivision` y `btnConfirmarDivision`. Cada uno solo llama a su función.
- [ ] 5.5 `compilar_y_previsualizar` y verificar en frío en `form.html` el botón, el modal, la grilla con sus columnas y las clases.

## 6. Verificación integrada

- [ ] 6.1 Testing con Claude in Chrome contra DESARROLLO, con el formulario abierto. Ejercitar:
  - búsqueda por un número repetido y por uno inexistente;
  - carga del comprobante;
  - totales y grillas con formato;
  - Conceptos oculto;
  - división válida (`GRIDARTICULOS` recargada, totales de cabecera iguales);
  - suma distinta;
  - renglón con circuito (bloqueado);
  - comprobante con asiento y artículo de otra cuenta.

  Dejar el detalle de lo ejercitado en el resultado de la task.
- [ ] 6.2 Testing automatizado (Playwright): el formulario ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico (`playwright/specs/_smoke.spec.js`) y no hay spec que escribir. Correr `npm test -- -g "modificarComprobantesProveedores"` y verificar que pasa (smoke: abre y los controles responden; no es aval funcional).
- [ ] 6.3 Verificación manual: el desarrollador confirma, con captura, que los importes se ven con el separador y el símbolo de moneda de la configuración de Tepic, y que el layout de los totales no se rompe en pantalla angosta.

## Workflow follow-up

- Aplicar los scripts `01` a `04` en DESARROLLO solo con la confirmación explícita del programador (`jkmate-apply`). Al aplicarlos, pasan a `aplicados/`.
- Archivar con `jkmate-archive` una vez verificado.
