## 1. Controles y eventos

- [x] 1.1 `crear_control` en `CONTROL_FORM_11208987` de un INPUT SEARCH (tipo 34), "Práctica", `col-md-4`, `ID` `search_practica`. Después, `modificar_control` con `ORDEN` 1 y releer en `PROCESOS_SISTEMAS_CONTROLES` (última versión, activos) hasta que el orden sea: `search_practica`, `PRACTICA`, `DIAGNOSTICO`, `COD_CODIGO_CIE`, `DETALLES`, `CONTROL_FORM_10001713`.
- [x] 1.2 `crear_control` en la raíz de un HTMLBOX (tipo 29), `col-md-1`, con `TEXTO` = el HTML del modal "Buscar práctica" (sin `<script>` ni barras invertidas). El modal tiene:
  - `pxLookupModal`, de clase `modal fade`, con título `pxLookupTitle`;
  - los inputs `pxSearchField`, `pxCategoriaField` y `pxTipoField`, con etiquetas Buscar, Categoría y Tipo, y el botón `pxBuscarBtn`;
  - la zona de mensajes `pxNoticeMount`;
  - la tabla con encabezados Práctica, Tipo, Categoría y Acción, y cuerpo `pxRowsMount`;
  - el pie con `pxPrevBtn` ("Anterior"), `pxPageText` y `pxNextBtn` ("Siguiente").

  Verificar en `PROCESOS_SISTEMAS_CONTROLES` que el `TEXTO` guardado tiene el mismo largo sin blancos que el enviado y que no tiene caracteres convertidos (buscar los `id="px` esperados).
- [x] 1.3 `crear_evento_control` sobre `search_practica` (los eventos 3000 y 3005 están permitidos para el tipo 34 en `skills/esquema-eventos.json`):
  - `ClickBuscar` (3000): `$("#pxSearchField").val($("#search_practica").val()); buscarPracticas(1); abrirModalPracticas();`
  - `ClickLimpiar` (3005): `limpiarPracticaElegida();`

## 2. Lógica en FORM_SCRIPTS

- [x] 2.1 Editar `eventos/1000010195-FORM_SCRIPTS.js` con Edit (sin append) y releerlo en frío contra una copia del original:
  - al cargar (junto a las otras inicializaciones): `$("#PRACTICA").parent().hide();` (oculto, sin borrarlo; ver design.md) y los handlers `$("#pxBuscarBtn").on("click", ...)` (buscar página 1), `$("#pxPrevBtn")`/`$("#pxNextBtn")` (página anterior/siguiente con los filtros guardados) y Enter en los tres filtros;
  - variables `_COD_PRACTICA`, `_PRACTICA` y el estado `px*` (página actual, cantidad de páginas, `tieneMasResultados`, filtros de la última búsqueda);
  - `abrirModalPracticas()` / `cerrarModalPracticas()` con `bootstrap.Modal.getOrCreateInstance($("#pxLookupModal")[0])`;
  - `buscarPracticas(pagina)`: guarda los filtros, pinta "Buscando prácticas...", deshabilita `pxBuscarBtn` y llama a `WebserviceJKMT.FuncionExterna('innovamedPracticas', {numeroPagina, search, categoria, tipo}, ...)`. Toma `practicas`/`pageInfo` de la respuesta (o de `respuesta.resultado` si viene envuelta). En el callback de error, muestra un aviso `alert-danger` con el detalle;
  - `pintarPracticas(lista)`: filas armadas con `$("<td>").text(...)` y botón Seleccionar con `.on("click", () => btn_seleccionarPractica(item))`. Sin resultados: mensaje, y si el texto de Buscar tiene menos de 2 caracteres, aclarar que hacen falta al menos 2;
  - `pintarPaginacionPracticas()`: "Página X de Y", con Anterior deshabilitado si la página es 1 o menos y Siguiente deshabilitado si `!tieneMasResultados` o la página es igual o mayor a la cantidad de páginas. Oculta el pie si no hay resultados;
  - `btn_seleccionarPractica(obj)`: `search_practica` = `obj.practica`, `_PRACTICA` y `#PRACTICA` = `obj.practica` recortado a 200, `_COD_PRACTICA` = `obj.id`, y `cerrarModalPracticas()`. Sin webservices;
  - `limpiarPracticaElegida()`: vacía `search_practica` y `PRACTICA`, y deja `_COD_PRACTICA`/`_PRACTICA` en `null`;
  - `limpiarCampos()`: agregarle la llamada a `limpiarPracticaElegida()`.
- [x] 2.2 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, verificar:
  - en `form.json`: `search_practica` (tipo 34, `col-md-4`, eventos 3000/3005, primero en `CONTROL_FORM_11208987`) y el HTMLBOX en la raíz;
  - en `form.html`: `search_practica` dentro de `divDetallesEstudios`, y `pxLookupModal`, `pxSearchField`, `pxPrevBtn` y `pxNextBtn` una sola vez;
  - que no haya `ID` duplicados.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` desde la raíz del repo y registrar el resultado real. En AREVALO el smoke está bloqueado hoy por el `iframe-global` del shell. **Resultado (2026-10-23):** falla por el `iframe-global` (intercepta el click en `COD_TIPO_ORDEN_MEDICA`); el desarrollador dio la task por cerrada con la verificación manual (3.2).
- [x] 3.2 Verificación manual contra `innovamedPracticas`, en una orden generada:
  - buscar "eco" desde el detalle: abre el modal con la página 1;
  - filtrar por categoría y tipo;
  - Siguiente/Anterior y su estado en la primera y la última página;
  - buscar con 1 carácter: mensaje de mínimo 2;
  - seleccionar: el texto queda en el campo y el modal se cierra;
  - agregar el renglón con `BAGREGAR`: la práctica se graba como hoy;
  - limpiar.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).
