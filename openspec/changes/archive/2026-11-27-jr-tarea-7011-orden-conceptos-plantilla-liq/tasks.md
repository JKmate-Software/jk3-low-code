# Tasks

## 1. Base de datos

- [x] 1.1 Aplicar en DESARROLLO `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_UPD_ORDEN_DET_PLANT_LIQ.sql` (SP nuevo, sin rollback aparte: el `DROP` inverso está en el encabezado). Verificar con `extract_ddl` (`procedure`, `PROC_UPD_ORDEN_DET_PLANT_LIQ`) que existe con los parámetros `P_COD_PLANTILLA_LIQUIDACION`, `P_COD_CONCEPTO`, `P_DIRECCION`.
- [x] 1.2 Probar el SP con `SELECT` sobre una plantilla de prueba de DESARROLLO con al menos 3 conceptos: subir el del medio, bajar el del medio, subir el primero, bajar el último, concepto inexistente y `P_DIRECCION = 0`. Verificar con `PROC_GET_DET_PLANTILLA_LIQ` que el orden queda como dicen los escenarios del spec y que los casos inválidos devuelven `RESULTADO = 0` con su mensaje sin tocar datos. Dejar la plantilla en su orden original al terminar.

## 2. Webservice

- [x] 2.1 Crear y linkear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_UPD_ORDEN_DET_PLANT_LIQ`, formulario 100924740). Verificar con `consultar_parametros_webservice` que los parámetros registrados se llaman exactamente `P_COD_PLANTILLA_LIQUIDACION`, `P_COD_CONCEPTO` y `P_DIRECCION`, y que aparece en `dependencias/dependencias.json`.

## 3. Estructura de la grilla y los botones

- [x] 3.1 Agregar a `CONTROL_FORM_100921053` la columna `COD_CONCEPTO` con `agregar_columna_grilla` (`CLAVE_PRIMARIA = 1`, `OCULTA = 1`, `EDITABLE = 0`). Verificar tras compilar (3.4) que figura en `form.json` dentro de las `COLUMNAS` del control 100921053.
- [x] 3.2 Crear con `crear_control`, dentro de `CONTROL_FORM_100921041` y después del SELGRID, un DIV `col-md-12` con: un texto (STATIC) "Desplazar conceptos" y dos BUTTON con `ID` `btnSubirConcepto` (ícono flecha arriba) y `btnBajarConcepto` (ícono flecha abajo). Anchos solo por `RESPONSIVE` (sin estilos en línea). Verificar tras compilar (3.4) que en `form.html` los IDs aparecen como `<button>` debajo de la grilla. (Hecho: DIV 112333195, STATIC 112333196 `lblDesplazarConceptos`, BUTTON 112333197 `btnSubirConcepto` y 112333198 `btnBajarConcepto`, con texto "Subir"/"Bajar" en vez de íconos. `crear_control` devolvió error sin ID pero creó los controles; los `ID` se fijaron con `modificar_control`.)
- [x] 3.3 Crear el evento `CLICK` de cada botón con `crear_evento_control` (tipo de evento 2, admitido para BUTTON en `skills/esquema-eventos.json`): `btnSubirConcepto` -> `moverConcepto(-1);`, `btnBajarConcepto` -> `moverConcepto(1);`. Verificar que los dos `.js` nuevos aparecen en `eventos/` y en `eventos/eventos.json`.
- [x] 3.4 Llamar `compilar_y_previsualizar` (formulario 100924740), esperar `exitoso: true` y releer en frío `form.json`/`form.html` buscando `COD_CONCEPTO`, `btnSubirConcepto` y `btnBajarConcepto`.

## 4. Lógica JavaScript

- [x] 4.1 En `eventos/100924740-FORM_ONLOAD.js`, comentar la línea `FuncionesGrillas.ocultarSeleccion("CONTROL_FORM_100921053");` con la fecha (sin borrarla). Escribir el archivo completo y releerlo en frío contra el original: solo cambia esa línea.
- [x] 4.2 En `eventos/100924740-FORM_SCRIPTS.js`, agregar la función `moverConcepto(direccion)` según design.md (decisión 7): sin selección -> `BSAlert("Seleccione un concepto de la plantilla.")`; llamada a `WebserviceJKMT.Ejecutar('PROC_UPD_ORDEN_DET_PLANT_LIQ', {P_COD_PLANTILLA_LIQUIDACION: RequestJKMT.Query.get("clave"), P_COD_CONCEPTO, P_DIRECCION}, ...)`; si falta respuesta o `RESULTADO != 1` -> `BSAlert(MENSAJE_ERROR)`; si todo va bien -> `getDETALLES_PLANTILLAS()` y volver a seleccionar el concepto movido; callback de error con `BSAlert`. Solo `let`, jQuery para el DOM, sin `alert`. Escribir el archivo completo y releerlo en frío: el código previo queda intacto y solo se suma la función.
- [x] 4.3 Compilar de nuevo con `compilar_y_previsualizar` y verificar `exitoso: true`.

## 5. Verificación

- [x] 5.1 Verificación manual en el navegador, con una plantilla de empleado de DESARROLLO con al menos 3 conceptos y la confirmación del desarrollador (captura o descripción de lo visto): seleccionar y subir/bajar un concepto intermedio; subir dos veces seguidas sin volver a seleccionar; subir el primero y bajar el último (mensajes del spec); presionar un botón sin selección; cerrar y reabrir la plantilla y ver que el orden se mantiene. Que la selección siga después de la recarga (escenario "Mover varias posiciones seguidas") se verifica acá. Si no se mantiene, avisarlo según el riesgo de design.md. (Confirmado por el desarrollador el 2026-11-27. La reselección necesitó `llenarGrillaConPost` con callback en `getDETALLES_PLANTILLAS(codConceptoSeleccionar)`: la grilla se dibuja en el `init` asíncrono de DataTables, que carga `es.json` por URL.)
- [x] 5.2 Revisar que agregar y eliminar conceptos (botón Agregar `CONTROL_FORM_100921073` y botón Eliminar de cada fila) siguen funcionando con la columna de selección visible.

## 6. Testing automatizado (Playwright)

- [x] 6.1 `plantilla_liquidacion_haberes` ya está en `playwright/formularios.json` (sin exclusión ni spec puntual): lo cubre el smoke genérico, no hay spec que escribir. Correr `npm test -- -g "plantilla_liquidacion_haberes"` desde `playwright/` y verificar que pasa. El smoke solo confirma que el formulario abre; el reordenamiento lo cubre la verificación 5.1. (Pasó el 2026-11-27 después de agregar a `playwright/helpers/smoke.js` el aviso de Google Maps duplicado como ruido de plataforma.)
