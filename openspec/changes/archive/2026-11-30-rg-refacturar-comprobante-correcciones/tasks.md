## 1. Línea base del código (el VFS en disco está desactualizado)

- [x] 1.1 Leer de la BD la última versión (`MAX(COD_MODIFICACION)`) de cada evento a reescribir y
  guardarla como base en el scratchpad:
  - `PROCESOS_SIS_CONTROL_EVENTOS`: controles 1117411274, 1117411276, 1117411279 y 1117411284.
  - `PROCESOS_SISTEMAS_EVENTOS` de 111741640: `FORM_SCRIPTS` (1030) y `FORM_ONLOAD` (1000).

  Anotar `COD_MODIFICACION` y la fecha de cada uno. Verificar: los largos coinciden con los relevados
  en design.md (880 / 1942 / 1731 / 345 / 3831 / 123). Si alguno cambió, parar y avisar al
  desarrollador: otra persona puede estar editando el formulario.
- [x] 1.2 Confirmar en `skills/` o `api/jkselect.js` cómo se lee el valor seleccionado de un SELECT
  AJAX (`USO_CFDI33`, `REGIMEN_FISCAL_MEX`) y cómo se limpia. Verificar: queda anotado el getter y el
  método de limpieza que se usan en 3.1.

## 2. BD: `PROC_REFACTURAR_COMP` devuelve `RESULTADO = 1`

- [x] 2.1 Extraer el DDL vigente de `PROC_REFACTURAR_COMP` con `extract_ddl` de `jk3-DESARROLLO`
  (envuelto en `SET TERM`) a `db-scripts/refacturar_comprobante/rollback/proc-refacturar-comp-rollback.sql`.
  Verificar: el archivo existe y su firma tiene los 7 parámetros de entrada.
- [x] 2.2 Aplicar `db-scripts/refacturar_comprobante/pendientes/proc-refacturar-comp-resultado.sql`
  (lo ejecuta `jkmate-apply` con confirmación explícita, destino DESARROLLO). Antes, comparar el
  cuerpo del script contra el rollback de 2.1: la única diferencia debe ser la línea `RESULTADO=1;`
  (con su comentario) y el encabezado. Verificar: `RDB$PROCEDURE_SOURCE` de `PROC_REFACTURAR_COMP`
  contiene `RESULTADO=1;` después de la validación de `COMPROBANTES_CANCELADOS`, y los parámetros de
  entrada siguen siendo los mismos 7.

## 3. Eventos (reescritura completa con `crear_evento_*`, partiendo de la base de 1.1)

- [x] 3.1 `FORM_SCRIPTS` (`crear_evento_formulario`, código completo). Conserva todo lo existente y
  agrega:
  - la variable `filaSeleccionadaRefacturar`;
  - `limpiarDatosReceptor()`;
  - `cargarDatosReceptor(fila)`: `#spinner`, `PROC_GENERAR_FILTRO` → `PROC_INS_SEMI_FIL_DATCOMP`,
    valida un array vacío y `datosClientes[0].RESULTADO`, muestra `BSAlert(MENSAJE)` y deja `#FILTRO`
    vacío ante cualquier falla;
  - `filtrarComprobantes()`: la lógica de Filtrar con `#spinner` y `BSAlert` en el error;
    `BTN_VER_COMP` sin `onclick` inline (design, decisión 5);
  - `refacturarComprobante()`: validaciones, `BSConfirm`, `PROC_UPD_SEMI_FIL_DATCOMP` y, en su
    callback de éxito, `PROC_REFACTURAR_COMP` con los parámetros del spec; al terminar bien,
    `BSAlert` con `NUEVO_NRO_COMPROBANTE`, `filtrarComprobantes()` y la limpieza;
  - el handler delegado de `.btnVerComprobante`.

  En `verComprobante` y `getDatosClientes`, `alert()` pasa a `BSAlert`. Verificar con una relectura en
  frío de la versión nueva contra la base: no se perdió nada del código original, no hay `alert(`, no
  hay `#spinner2` y cada llamada a un webservice usa su propio objeto de parámetros.
- [x] 3.2 `FORM_ONLOAD` (`crear_evento_formulario`): mantiene los filtros de `selMotivoCancelacion` y
  agrega `FuncionesGrillas.llenarGrillaConPost("GRILLA_COMPROBANTES", [])`. Verificar con una
  relectura en frío.
- [x] 3.3 `GRILLA_COMPROBANTES_SELECCIONFILA` (`crear_evento_control`, control 1117411279, evento
  SeleccionFila, confirmado en `skills/esquema-eventos.json`).
  - Si `checked` es verdadero: asigna `filaSeleccionadaRefacturar = fila` y llama a
    `cargarDatosReceptor(fila)`.
  - Si no: `filaSeleccionadaRefacturar = null` y `limpiarDatosReceptor()`.
  - Sin `let filtro` ni `$("#fecha_refacturar").val(...)`.

  Verificar con una relectura en frío.
- [x] 3.4 `BTNREFACTURAR_CLICK` (`crear_evento_control`, control 1117411284, evento click): solo llama
  a `refacturarComprobante()`. Verificar con una relectura en frío.
- [x] 3.5 `BTNFILTRAR_CLICK` (`crear_evento_control`, control 1117411276, evento click): solo llama a
  `filtrarComprobantes()`. Verificar con una relectura en frío.
- [x] 3.6 `SEARCH_CLIENTE_CLICKBUSCAR` (`crear_evento_control`, control 1117411274, evento
  ClickBuscar): el callback de error usa `BSAlert` en vez de `alert`. Verificar con una relectura en
  frío.

## 4. Estructura y dependencias

- [x] 4.1 `modificar_control` sobre `fecha_refacturar` (1117411283): `TITULO` = "Fecha de la nueva
  factura". Verificar después de compilar (4.3) en `form.json`.
- [x] 4.2 Mostrar al desarrollador la tabla de la dependencia faltante (browser
  `PROC_GET_CLIENTES_FILTRO`, usado en `SEARCH_CLIENTE_CLICKBUSCAR`) y, con su ok explícito, linkearla
  con `linkear_browser_formulario`. Verificar: aparece en `dependencias/dependencias.json`
  (`browsers`).
- [x] 4.3 `compilar_y_previsualizar` y esperar `exitoso: true`. Después, una lectura fresca de
  `form.json`/`form.html` buscando `1117411283` (nuevo título) y `btnVerComprobante`/`filaSeleccionadaRefacturar`
  en el HTML compilado. Verificar: no aparecen `#spinner2`, `alert(` ni `onclick='verComprobante`.
  (Hecho 2026-11-30: compilación OK; `form.json` con el título nuevo. `form.html` no embebe el JS de
  eventos, así que la búsqueda se hizo en la relectura fresca de `eventos/*.js`, regenerados por el VFS.)

## 5. Preparación de la migración a TEPIC (solo lectura)

- [x] 5.1 Relevar en TEPIC con `firebird-clientes` (`base` = alias de TEPIC, solo `SELECT`) cuáles de
  estos objetos faltan o difieren:
  - `SEMI_FILTRO_DATOS_COMPROBANTE`
  - `PROC_INS_SEMI_FIL_DATCOMP`
  - `PROC_UPD_SEMI_FIL_DATCOMP`
  - `PROC_GENERAR_FILTRO`
  - firma de `PROC_REFACTURAR_COMP`
  - datos de `CFDI_MOTIVO_CANCEL_COMP` (seed aplicado en `aplicados/20261117-seed-cfdi-motivo-cancel-comp.sql`)

  También, si se puede consultar, los webservices `PROC_INS_SEMI_FIL_DATCOMP`/`PROC_UPD_SEMI_FIL_DATCOMP`.
  Verificar: queda la lista en `docs/explorations/rg-refacturar-comprobante-correcciones-tepic.md` para
  usarla en el archive (adopción de las filas de auditoría 1378-1382, 1494, 1495, 1500, 1501, 1517 y
  1518, más la del script 2.2).

## 6. Testing automatizado (Playwright)

- [x] 6.1 `abm/refacturar_comprobante` (111741640) no está en `playwright/formularios.json`. Agregarlo
  con el procedimiento "Regenerar el manifiesto de formularios" de `playwright/README.md` (o una
  entrada manual validada con `node playwright/scripts/validar-manifiesto.js`) para que lo cubra el
  ritual smoke genérico. Correr `npm test -- -g "refacturar_comprobante"`. Verificar: el smoke pasa
  (el formulario abre sin errores de consola).

## 7. Testing con Claude in Chrome (flujo con datos reales de DESARROLLO)

- [x] 7.1 En DESARROLLO, con un comprobante timbrado real elegido junto con el desarrollador (la
  operación es irreversible), ejercitar los casos del spec y anotar el resultado de cada uno:
  - Refacturar sin fila, sin motivo y sin datos cargados: cada caso muestra su `BSAlert` y no hace
    llamadas de red.
  - Cancelar el `BSConfirm`: no hace llamadas de red.
  - Seleccionar, deseleccionar y volver a seleccionar: `#FILTRO` se renueva.
  - Editar `CODIGO_POSTAL`, `USO_CFDI33` y `REGIMEN_FISCAL_MEX`, marcar `chkMantenerAsientoContable`
    y cambiar `fecha_refacturar`, y confirmar.
  - En la red: `PROC_UPD_SEMI_FIL_DATCOMP` y después `PROC_REFACTURAR_COMP`, con los valores
    editados, `PMANTENER_ASIENTO_CONTABLE=1`, `PCOD_USUARIO` y `PFECHA_NUEVA` correctos, y sin
    `PFECHA_COMP`.
  - `BSAlert` con el nuevo número y grilla recargada sin el comprobante original.
  - Con `SELECT`, el comprobante nuevo en `COMPROBANTES` tiene `FECHA` = fecha elegida,
    `FECHA_CONTABLE` = la del original y los datos del receptor editados.
  - El ícono de ver comprobante abre el reporte.

  Hecho 2026-11-30, prueba manual del desarrollador (no con Claude in Chrome). DESARROLLO no tenía
  comprobantes timbrados: se usó el fixture
  `db-scripts/refacturar_comprobante/datos-prueba/timbrado-ficticio-b0115-00006247.sql` sobre la factura
  real 1073742650 / B-0115-00006247.
  - Resultado: B-0115-00006248 con `FECHA` 28/11/2026, `FECHA_CONTABLE` 25/11/2026, CP 63000, uso
    CFDI 3 y régimen 3. El original quedó `ANULADO = 1` y en `COMPROBANTES_CANCELADOS` (motivo 1,
    reemplazo B-0115-00006248). Verificado con `SELECT`.
  - Hallazgo: después de refacturar no se limpiaban `#selMotivoCancelacion` ni
    `#chkMantenerAsientoContable`. Se corrigió con `limpiarOpcionesRefacturacion()` en `FORM_SCRIPTS`
    (versión 41) y se agregó al spec. El desarrollador cerró la task sin volver a probar esa limpieza en
    pantalla.

## 8. Verificación manual

- [x] 8.1 Confirmación visual del desarrollador (preferentemente con captura): el `#spinner` se ve
  durante Filtrar, la selección y Refacturar, y el título de `fecha_refacturar` se lee bien en el
  layout. (2026-11-30: el desarrollador confirmó por escrito, sin captura, que vio el spinner y pidió
  cerrar la task.)
