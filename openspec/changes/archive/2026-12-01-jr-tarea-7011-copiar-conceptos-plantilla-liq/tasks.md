# Tasks

## 1. Base de datos

- [x] 1.1 Aplicar en DESARROLLO `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_LIST_EMPL_CON_PLANT_LIQ.sql` (SP nuevo, solo lectura; el `DROP` inverso está en el encabezado). Verificar con `extract_ddl` (`procedure`, `PROC_LIST_EMPL_CON_PLANT_LIQ`) que existe y con un `SELECT * FROM PROC_LIST_EMPL_CON_PLANT_LIQ` que solo devuelve empleados con `CANT_CONCEPTOS > 0`.
- [x] 1.2 Aplicar en DESARROLLO `db-scripts/plantilla_liquidacion_haberes/pendientes/PROC_INS_DET_PLANT_LIQ_COPIA.sql` (SP nuevo; el `DROP` inverso está en el encabezado). Verificar con `extract_ddl` que existe con los parámetros `P_COD_PLANTILLA_LIQUIDACION` y `P_COD_EMPLEADO_ORIGEN`.
- [x] 1.3 Probar `PROC_INS_DET_PLANT_LIQ_COPIA` con `SELECT` sobre dos plantillas de prueba de DESARROLLO (guardar antes el detalle de la plantilla destino para restaurarlo): copia a una plantilla con conceptos, copia desde un ejemplo con huecos en `ORDEN`, mismo empleado, empleado sin plantilla o sin conceptos y parámetros nulos. Verificar con `PROC_GET_DET_PLANTILLA_LIQ` el resultado de los escenarios del spec (orden 1..N, `EN_CONTRIBUCION`/`EN_EXT_REM`/`EN_EXT_NO_REM` en 0, defaults en el resto, ejemplo sin cambios), y que los casos inválidos devuelven `RESULTADO = 0` sin tocar datos. Al terminar, restaurar la plantilla destino. (Confirmado por el desarrollador el 2026-12-01: todos los escenarios OK.)

## 2. Webservice

- [x] 2.1 Crear y linkear el webservice con `crear_webservice_desde_procedure` (`nombreProcedure: PROC_INS_DET_PLANT_LIQ_COPIA`, formulario 100924740). Verificar con `consultar_parametros_webservice` que los parámetros registrados se llaman exactamente `P_COD_PLANTILLA_LIQUIDACION` y `P_COD_EMPLEADO_ORIGEN`, y que aparece en `dependencias/dependencias.json`.

## 3. Estructura de los controles

- [x] 3.1 Crear con `crear_control`, dentro de `CONTROL_FORM_100921041`, un DIV `col-md-12` con `ID` `divCopiarConceptos`, y ubicarlo antes del SELGRID `CONTROL_FORM_100921053` (`mover_control` o `ORDEN`). Si `crear_control` devuelve el falso error "No se obtuvo ID", buscar el control en la BD y completar sus propiedades con `modificar_control`.
- [x] 3.2 Crear con `crear_control`, dentro de `divCopiarConceptos`: el SELECT AJAX (`COD_TIPO_CONTROL` 17) `ddlEmpleadoEjemplo`, con título "Empleado Ejemplo", `RESPONSIVE` `col-md-6`, `DATASET` `SELECT * FROM PROC_LIST_EMPL_CON_PLANT_LIQ`, `CAMPO_CLAVE_DATASET` `COD_EMPLEADO`, `CAMPO_DESC_DATASET` `APELLIDO_NOMBRE` y **sin `CAMPO`**; y el BUTTON (25) `btnCopiarConceptosEmpleado`, con texto "Copiar Conceptos Empleado" y `RESPONSIVE` `col-md-3`. Sin estilos en línea.
- [x] 3.3 Crear el evento `CLICK` (tipo 2, admitido para BUTTON en `skills/esquema-eventos.json`) de `btnCopiarConceptosEmpleado` con `crear_evento_control`, con el código `copiarConceptosEmpleado();`. Verificar que el `.js` nuevo aparece en `eventos/` y en `eventos/eventos.json`.
- [x] 3.4 Llamar a `compilar_y_previsualizar` (formulario 100924740), esperar `exitoso: true` y releer en frío `form.json`/`form.html`. Buscar `ddlEmpleadoEjemplo` (tipo 17, `DATASET` en base64 que decodifica a `PROC_LIST_EMPL_CON_PLANT_LIQ`, sin `CAMPO`) y `btnCopiarConceptosEmpleado` (`<button>` antes de la grilla `CONTROL_FORM_100921053`).

## 4. Lógica JavaScript

- [x] 4.1 En `eventos/100924740-FORM_SCRIPTS.js`, agregar `copiarConceptosEmpleado()` y `ejecutarCopiaConceptos(codPlantilla, codEmpleadoEjemplo)` según design.md (decisión 6): validaciones de empleado ejemplo y de `clave`, `BSConfirm` con la cantidad de conceptos actuales si la grilla tiene filas, llamada a `WebserviceJKMT.Ejecutar('PROC_INS_DET_PLANT_LIQ_COPIA', ...)`, `BSAlert(MENSAJE_ERROR)` ante una respuesta vacía o con `RESULTADO != 1`, y `getDETALLES_PLANTILLAS()` si sale bien; callback de error con `BSAlert`. Solo `let`, jQuery, sin `alert`. Escribir el archivo completo y releerlo en frío contra el original: el código previo (incluidas `moverConcepto` y `seleccionarConcepto`) queda intacto y solo se suman las dos funciones.
- [x] 4.2 Compilar de nuevo con `compilar_y_previsualizar` y verificar `exitoso: true`.

## 5. Verificación

- [x] 5.1 Verificación manual en el navegador, con la confirmación del desarrollador (captura o descripción de lo visto), sobre plantillas de prueba de DESARROLLO:
  - la lista de `ddlEmpleadoEjemplo` muestra solo empleados con conceptos;
  - copiar a una plantilla con conceptos pide confirmación, y si se cancela no cambia nada;
  - al confirmar, la grilla queda con los conceptos del ejemplo en su orden;
  - copiar a una plantilla vacía no pide confirmación;
  - presionar el botón sin empleado ejemplo, o con el mismo empleado, muestra el mensaje del spec;
  - en un registro nuevo sin guardar aparece "Guarde la plantilla antes de copiar conceptos.";
  - al guardar el registro con un empleado ejemplo elegido, ese valor no se graba.
  (Confirmado por el desarrollador el 2026-12-01: todas las pruebas manuales OK.)
- [x] 5.2 Revisar que Agregar, Eliminar y Desplazar conceptos (subir/bajar) siguen funcionando después de una copia. (Confirmado por el desarrollador el 2026-12-01.)

## 6. Testing automatizado (Playwright)

- [x] 6.1 `plantilla_liquidacion_haberes` ya está en `playwright/formularios.json`: lo cubre el smoke genérico y no hay spec que escribir. Correr `npm test -- -g "plantilla_liquidacion_haberes"` desde `playwright/` y verificar que pasa. El smoke solo confirma que el formulario abre; la copia la cubre la verificación 5.1.
