## 1. Controles del renglón

- [x] 1.1 `crear_control` en `CONTROL_FORM_11208987` de:
  - INPUT SEARCH (tipo 34) "Diagnóstico", `col-md-8`, `ID` `search_diag_det`;
  - INPUT INT (tipo 24) "Cantidad", `col-md-4`, `ID` `CANTIDAD`, sin clase numérica (excepción de CTRL-03).
- [x] 1.2 `modificar_control`:
  - `ACTIVO` 0 en `PRACTICA` (10001690), `DIAGNOSTICO` (10001691) y `COD_CODIGO_CIE` (10001711);
  - `TITULO` "Observaciones" en `DETALLES` (10001692);
  - `RESPONSIVE` `col-md-12` en `search_practica` (170811243);
  - `ORDEN`, de a uno y de mayor a menor: HTMLBOX `CONTROL_FORM_10001713` 5, `DETALLES` 4, `CANTIDAD` 3, `search_diag_det` 2, `search_practica` 1.

  Releer en `PROCESOS_SISTEMAS_CONTROLES` (última versión) hasta que los activos queden: `search_practica`, `search_diag_det`, `CANTIDAD`, `DETALLES`, HTMLBOX.
- [x] 1.3 `GRILLADETALLES` (10001665):
  - `modificar_columna_grilla` columna 2: `CAMPO` `PRACTICA`, `TITULO` "Práctica";
  - `agregar_columna_grilla` dos veces y `modificar_columna_grilla` de la 5 (`CAMPO` `CANTIDAD`, `TITULO` "Cantidad", `COD_TIPO_CONTROL` 24, `POSICION` 4) y de la 6 (`CAMPO` `OBSERVACIONES`, `TITULO` "Observaciones", `POSICION` 5).

  Las dos nuevas sin editar, clave ni grabar. La columna 1 sigue oculta.
- [x] 1.4 Eventos:
  - `crear_evento_control` `ClickBuscar` (3000) en `search_diag_det`: `dxDestino = "detalle"; $("#dxQueryField").val($("#search_diag_det").val()); runDxLookup(); dxModalController.show();`;
  - `crear_evento_control` `ClickLimpiar` (3005) en `search_diag_det`: `limpiarDiagnosticoRenglon();`;
  - editar `eventos/1000010195-170811239-SEARCH_DIAG_CLICKBUSCAR.js` (existente) para agregar `dxDestino = "cabecera";` al principio. Escribir el contenido completo y releerlo.

## 2. Lógica en FORM_SCRIPTS

- [x] 2.1 Editar `eventos/1000010195-FORM_SCRIPTS.js` con Edit (sin append) y releerlo en frío contra una copia del original. Las líneas viejas se comentan con fecha, no se borran.
  - **Inicializaciones**: comentar `$("#PRACTICA").parent().hide();` y agregar `$("#CANTIDAD").val(1);`.
  - **Variables**: `var dxDestino = "cabecera";`, `var _COD_DIAGNOSTICO_DET = null;`, `var _DIAGNOSTICO_DET = null;`.
  - **`btn_seleccionarDiagnostico(obj)`**: guardar `let destino = dxDestino;` y volver `dxDestino = "cabecera"`.
    - Con `"detalle"`: poner el texto en `search_diag_det`, `_DIAGNOSTICO_DET` (recortado a 200) y `_COD_DIAGNOSTICO_DET = null` hasta que responda `PROC_SET_INNOVAME_TO_DIAG`. En el callback, asignar `_COD_DIAGNOSTICO_DET`.
    - Con `"cabecera"`: el comportamiento actual.
  - **`restaurarDiagnosticoRenglon()`**: copia `_DIAGNOSTICO`/`_COD_DIAGNOSTICO` a `search_diag_det` y a las variables del renglón. **`limpiarDiagnosticoRenglon()`**: vacía el campo y las variables.
  - **`verificarOrden()`** (orden existente): llamar a `restaurarDiagnosticoRenglon()` después de `getOrdenMedica()`.
  - **`setInsertarDetalleOrdenMedica()`**: reescribir con `let`, comentando el cuerpo anterior.
    - Validar `_COD_PRACTICA` ("Falta seleccionar la práctica"), `_COD_DIAGNOSTICO_DET` ("Falta seleccionar el diagnóstico del renglón") y cantidad entera > 0 ("La cantidad debe ser un número entero mayor a 0").
    - Enviar `COD_ORDEN_MEDICA`, `COD_PRACTICA`, `PRACTICA`, `COD_DIAGNOSTICO`, `DIAGNOSTICO`, `CANTIDAD` y `OBSERVACIONES` (`#DETALLES`).
    - Si sale bien con `RESULTADO == 1`, `limpiarCampos()` y `getDetOrdenesMedicas()`. Si no, `BSAlert`. Callback de error con `BSAlert`.
  - **`limpiarCampos()`**: `limpiarPracticaElegida()`, `$("#CANTIDAD").val(1)`, `$("#DETALLES").val("")` y `restaurarDiagnosticoRenglon()`. Comentar las líneas de `PRACTICA`, `DIAGNOSTICO` y `COD_CODIGO_CIE`.
  - **`btn_seleccionarPractica` / `limpiarPracticaElegida`**: comentar las líneas `$("#PRACTICA").val(...)`.
- [x] 2.2 Comprobar la sintaxis de `FORM_SCRIPTS.js` (`node` con `new Function`) y que no queden referencias activas a `#PRACTICA`, `#DIAGNOSTICO` del detalle ni `COD_CODIGO_CIE`.
- [x] 2.3 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, verificar:
  - en `form.json`: los controles activos del renglón y su orden, los tres viejos con `ACTIVO` 0, y las columnas de `GRILLADETALLES`;
  - en `form.html`: `search_diag_det` y `CANTIDAD` dentro de `divDetallesEstudios`, sin `id="PRACTICA"`, `id="DIAGNOSTICO"` ni `id="COD_CODIGO_CIE"`;
  - que no haya `ID` duplicados.

## 3. Testing

- [ ] 3.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` desde la raíz del repo y registrar el resultado real. En AREVALO el smoke está bloqueado hoy por el `iframe-global` del shell.
- [x] 3.2 Verificación manual, en una orden generada:
  - el diagnóstico del renglón viene con el de cabecera;
  - cambiarlo por el modal no cambia el de cabecera (la cabecera está bloqueada, pero se comprueba también con `_COD_DIAGNOSTICO`);
  - cantidad vacía o en 0, y sin práctica: cada aviso;
  - agregar un renglón completo y comprobar en `DET_ORDENES_MEDICAS` (`firebird-lectura`) `COD_PRACTICA`, `PRACTICA`, `COD_DIAGNOSTICO`, `DIAGNOSTICO`, `CANTIDAD`, `OBSERVACIONES` y `COD_ARTICULO` NULL;
  - la grilla muestra Práctica, Diagnóstico, Cantidad y Observaciones;
  - los campos quedan limpios, con cantidad 1 y el diagnóstico de cabecera;
  - borrar el renglón;
  - reabrir la orden.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).

  Resultado (2026-10-26): el desarrollador confirmó que hizo la prueba manual, sin describir lo que vio
  ni adjuntar captura.
