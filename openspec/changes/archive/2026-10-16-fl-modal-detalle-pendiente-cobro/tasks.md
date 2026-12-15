## 1. Base de datos

- [x] 1.1 Escribir el script del nuevo stored procedure `PROC_GET_DET_PEND_COB_SERV_SEP` (ver
  design.md - Decisions) en
  `db-scripts/funeraria_calendario_cierre/pendientes/<fecha>-crear-proc-get-det-pend-cob-serv-sep.sql`
  — NO ejecutarlo directo contra la base. Esperar confirmación explícita del desarrollador antes
  de correrlo; una vez confirmado/aplicado, mover el archivo a
  `db-scripts/funeraria_calendario_cierre/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Webservice

- [x] 2.1 Dar de alta el webservice `PROC_GET_DET_PEND_COB_SERV_SEP` con
  `crear_webservice_desde_procedure` (una vez que el SP de 1.1 esté aplicado en la base) y
  linkearlo al formulario `1125813940-funeraria_calendario_cierre` con
  `linkear_webservice_formulario` (actualiza `dependencias/dependencias.json`).

## 3. Estructura del formulario

- [x] 3.1 Crear un control `MODAL` (cod_tipo_control 33) nuevo en
  `1125813940-funeraria_calendario_cierre` con `crear_control`, con un `DATAGRID` hijo con las
  columnas CODIGO, FECHA_INICIO, FALLECIDO y MONTO (`agregar_columna_grilla` por cada una), más una
  5ta columna oculta (`CLAVE_PRIMARIA=1`, `OCULTA=1`, `CAMPO=COD_SERVICIO_SEPELIO`) — necesaria para
  que el motor de grillas no desalinee los headers (ver design.md - workarounds de motor).
- [x] 3.2 Compilar y verificar: `compilar_y_previsualizar(formId)`, esperar `exitoso: true`, y
  releer en frío (no reutilizar estado previo) el `form.json`/`form.html` buscando los IDs del
  `MODAL` y del `DATAGRID` nuevos y sus columnas.

## 4. Evento

- [x] 4.1 Lograr que el recuadro "PENDIENTE DE COBRO" sea clickeable y abra la modal. **Ruta final**
  (ver design.md): verificado con Playwright que este motor nunca dispara el evento `CLICK` nativo
  de JK3 sobre un control `HTMLBOX` (sí lo hace sobre `BUTTON`); en vez de cambiar el tipo de
  control a `BUTTON` nativo (primera iteración, descartada por innecesaria), se recreó el HTMLBOX
  (`11258237` → `11258265`, `id="pendienteCobroBox"`, mismo `ORDEN`) y se editó la función existente
  `pintarRecaudacionServSep()` en `FORM_SCRIPTS.js` para que renderice un `<button
  id="pendienteCobroBtn">` HTML plano (sin clases de Bootstrap) en vez de un `<div>`, con el click
  bindeado por delegación jQuery (`$(document).on("click", "#pendienteCobroBtn", ...)`, re-bindeado
  en cada repintado) hacia una función nueva `abrirDetallePendienteCobro()` que ejecuta
  `WebserviceJKMT.Ejecutar("PROC_GET_DET_PEND_COB_SERV_SEP", { P_FECHA_REFERENCIA: moment().format("YYYY-MM-DD") }, ...)`,
  formatea `FECHA_INICIO` a `DD/MM/YYYY`, llena el `DATAGRID` con `GrillasJKMT.llenarGrillaConPost`
  y abre la modal con `.modal("show")`. El botón "Consultar" (`1125848`) no se tocó.
- [x] 4.2 Recompilar con `compilar_y_previsualizar` y releer en frío `form.html`/`eventos/` para
  confirmar que el control y el evento quedaron persistidos como se esperaba. Verificado además con
  Playwright real (clic → modal visible → grilla con datos → cerrar → reabrir sin residuos), no solo
  con la lectura fría del archivo.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizar `playwright/specs/funeraria_calendario_cierre.spec.js`: agregar un caso que
  haga clic en el recuadro "PENDIENTE DE COBRO" (`#pendienteCobroBtn`) y verifique que se abre la
  modal con la grilla de detalle visible. Corrido con el toolchain real (`npm test -- specs/funeraria_calendario_cierre.spec.js`
  desde la instalación de DESARROLLO) — PASA.
- [x] 5.2 Agregar un caso que verifique las columnas CODIGO, FECHA_INICIO, FALLECIDO y MONTO en la
  grilla de detalle (contra el texto de headers, no `data-campo` crudo — el grid pagina con
  DataTables), que el total "de 247 entradas" cuadra, y que cerrar y reabrir la modal no deja la
  grilla en estado de carga ni duplica filas. Corrido con el toolchain real — PASA.

## 6. Verificación manual

- [x] 6.1 Con datos reales de la instancia, confirmar con el desarrollador (captura o descripción
  explícita) que la suma de los MONTO listados en el detalle coincide con el valor del recuadro
  "PENDIENTE DE COBRO" para la misma fecha de referencia. Confirmado por el desarrollador en base a
  la verificación por `query_database`: `PROC_GET_DET_PEND_COB_SERV_SEP('2025-05-13')` suma
  $591.475.709,00, igual a `TOTAL_PENDIENTE_COBRO` de `PROC_GET_RECAUDACION_SERV_SEP` para la misma
  fecha.
