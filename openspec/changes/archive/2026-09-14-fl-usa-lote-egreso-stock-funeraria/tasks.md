## 1. Base de datos

- [x] 1.1 Escribir el script `ALTER TABLE ARTICULOS ADD USA_LOTE ...` en
      `db-scripts/funeraria_egr_sto/pendientes/<nombre>.sql` (no ejecutar directo).
- [x] 1.2 Escribir, en el mismo script o en uno separado dentro de
      `db-scripts/funeraria_egr_sto/pendientes/`, un
      `UPDATE ARTICULOS SET USA_LOTE = 1 WHERE COD_SUBGRUPO IN (SELECT COD_SUBGRUPO FROM SUBGRUPOS WHERE ACTUALIZA_STOCK = 1)`
      para que los artículos que ya pueden aparecer en `GRIDDETALLE` de este formulario mantengan el
      comportamiento actual (abrir el browser de lotes) tras la migración.
- [x] 1.3 Escribir el script `ALTER PROCEDURE PROC_GET_ART_SERV_SEP_EG_ST` en
      `db-scripts/funeraria_egr_sto/pendientes/<nombre>.sql` agregando la columna de salida `USA_LOTE`
      (leída de `ARTICULOS.USA_LOTE`), siguiendo el mismo patrón ya usado para `LOTE_AUT`
      (`COALESCE(AR.GENERA_LOTE_AUTOMATICO, 0)`).
- [x] 1.4 Pedir confirmación explícita del desarrollador antes de ejecutar los tres scripts. Si el
      agente puede ejecutarlos (`query_database`), hacerlo recién tras la confirmación y mover cada
      archivo a `db-scripts/funeraria_egr_sto/aplicados/` con prefijo `AAAAMMDD-`. Si no puede, esperar
      a que el desarrollador confirme que los aplicó manualmente antes de moverlos.

## 2. Cliente (FORM_SCRIPTS.js)

- [x] 2.1 En `JK3-ADA/Forms/100384970-funeraria_egr_sto/eventos/100384970-FORM_SCRIPTS.js`, en el
      armado de cada fila (`resultados[idx]`, donde hoy se construye `resultados[idx].ddlDep`), guardar
      también `resultados[idx].USA_LOTE` a partir del nuevo campo devuelto por
      `Get_Art_Ser_Sep_EGS`, para que quede disponible en `dataGrilla[idx].USA_LOTE`.
- [x] 2.2 En la función `cambioDeposito(selectObject, ORDEN, COD_ARTICULO)`, antes de invocar
      `BrowsersJKMT.Iniciar('BuscarLoteArticxDeposito', ...)`, localizar la fila de `dataGrilla`
      correspondiente a `ORDEN` y solo abrir el browser si `dataGrilla[idx].USA_LOTE` es verdadero;
      si es `false`/`NULL`, continuar el flujo normal sin abrirlo.
- [x] 2.3 Guardar el archivo editado y correr `compilar_y_previsualizar`; esperar `exitoso: true` y
      luego releer en frío el `.js` servido (o `form.html` si aplica) para confirmar que el cambio quedó
      publicado, en vez de asumirlo por el guardado del archivo.

## 3. Dependencia preexistente sin declarar

- [x] 3.1 Mostrarle al desarrollador que el browser `BuscarLoteArticxDeposito` (usado en
      `FORM_SCRIPTS.js` vía `BrowsersJKMT.Iniciar`) no está declarado en
      `dependencias/dependencias.json` de este formulario, y pedir confirmación explícita antes de
      linkearlo con `linkear_browser_formulario` (no es un requisito de este change, es un hallazgo
      preexistente).

## 4. Testing automatizado (Playwright)

- [x] 4.1 En `playwright/specs/`, agregar o actualizar el spec del formulario Egreso de Stock
      (Funeraria) con dos casos sobre la grilla de detalle: (a) artículo con `USA_LOTE = true` selecciona
      depósito y se abre el browser `BuscarLoteArticxDeposito`; (b) artículo con `USA_LOTE = false`
      selecciona depósito y el browser NO se abre, continuando el flujo de la fila.

## 5. Testing con Claude in Chrome

- [x] 5.1 Ejercitar manualmente contra la instancia real, con un artículo de prueba en cada estado de
      `USA_LOTE`, el flujo de selección de depósito en la grilla del comprobante de Egreso de Stock, y
      confirmar con el desarrollador (captura o descripción explícita) que el comportamiento coincide
      con los escenarios de `specs/funeraria_egr_sto/omitir-seleccion-lote-articulo-sin-lote/spec.md`.
