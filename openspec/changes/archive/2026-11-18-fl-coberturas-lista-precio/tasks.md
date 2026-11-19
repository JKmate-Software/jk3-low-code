## 1. Base de datos

- [x] 1.1 Ejecutar `db-scripts/coberturas_servicio/aplicados/20261118-alter-cobertura-lista-precio.sql`
  (`ALTER TABLE COBERTURA ADD COD_LISTA_PRECIO_ART INTEGER` +
  `ADD COD_LISTA_PRECIO_ART_PARTICULAR INTEGER`, con sus FK a
  `LISTAS_PRECIOS_ARTICULOS.COD_LISTA_PRECIO_ARTICULO`) — aplicado en DESARROLLO vía
  `firebird-desarrollo`, con confirmación explícita del desarrollador.

## 2. Formulario coberturas_servicio

- [x] 2.1 `crear_control`: SELECT AJAX (`COD_TIPO_CONTROL` 17, por `CTRL-01`) para
  `COBERTURA.COD_LISTA_PRECIO_ART` ("Lista de precio"), dataset
  `SELECT * FROM PROC_GET_LISTAS_PRECIOS_ART(NULL)`,
  `CAMPO_CLAVE_DATASET = COD_LISTA_PRECIO_ARTICULO`, `CAMPO_DESC_DATASET = NOMBRE`, mismo patrón
  que el SELECT AJAX existente de `COD_MONEDA` (dataset `PROC_GET_MONEDAS`) en este formulario.
  Control `listaPrecioArt` (ID real 11258315).
- [x] 2.2 `crear_control`: SELECT AJAX para `COBERTURA.COD_LISTA_PRECIO_ART_PARTICULAR` ("Lista de
  precio particular"), mismo dataset que 2.1. Control `listaPrecioArtParticular` (ID real
  11258316).
- [x] 2.3 `compilar_y_previsualizar` (`exitoso: true`) y verificación en frío de
  `form.json`/`form.html`: ambos controles con `COD_TIPO_CONTROL: 17`, `DATASET` correcto, y
  renderizados como `<select name="COD_LISTA_PRECIO_ART" id="listaPrecioArt">` /
  `<select name="COD_LISTA_PRECIO_ART_PARTICULAR" id="listaPrecioArtParticular">`.

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `coberturas_servicio` ya está en
  `playwright/formularios.json`, cubierto por el smoke genérico (`playwright/specs/_smoke.spec.js`).
  Corrido desde el real path de DESARROLLO con
  `npm test -- -g "coberturas_servicio" --project=PLENITEST`: única falla es
  `pageerror: google is not defined`, error de consola preexistente de la plantilla compartida en
  todo formulario de esta suite (no es regresión de este change); el formulario abrió y sus
  controles respondieron.
- [x] 3.2 Verificación manual (Claude in Chrome, instancia PLENITEST, cobertura 1130 "EXCEDENTES
  PARTICULAR"): seleccioné "LISTA ECOVITAL" en "Lista de precio" y "LISTA PRECIO NUEVA" en "Lista
  de precio particular", guardé ("Registro modificado correctamente") y confirmé por SELECT directo
  que `COBERTURA.COD_LISTA_PRECIO_ART = 8` y `COD_LISTA_PRECIO_ART_PARTICULAR = 14` (valores
  distintos, independientes). Repetí vaciando ambos selects con el botón "x": guardó OK y los dos
  campos quedaron `NULL`. Confirmado por el desarrollador.
