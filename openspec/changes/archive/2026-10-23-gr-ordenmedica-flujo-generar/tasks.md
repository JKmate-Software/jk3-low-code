## 1. Distribución de la cabecera

- [x] 1.1 `modificar_control` solo con `RESPONSIVE`:
  - `col-md-6`: `COD_ORDEN_MEDICA` (10001666), `COD_TIPO_ORDEN_MEDICA` (10001661), `cbo_matricula` (170811235) y `NRO_AFILIADO` (170811236);
  - `col-md-12`: `search_os` (170811237), `search_diag` (170811239) y `CONFIDENCIAL` (170811241).

  Releer en `PROCESOS_SISTEMAS_CONTROLES` (última versión, activos) y confirmar que el `ORDEN` de la cabecera, de `divDetallesEstudios`, de `ACCIONESORDEN` y de la raíz no cambió: cabecera 1–10, detalle (inputs, Agregar, grilla), botonera (Ver, Eliminar, Volver), raíz (paciente, cabecera, detalle, botonera).

- [x] 1.2 Revisión de la distribución (pedido del desarrollador, ver design.md "Anchos y orden"), con `modificar_control`:
  - `RESPONSIVE`: `COD_ORDEN_MEDICA` (10001666) `col-md-4 offset-md-8`; `COD_TIPO_ORDEN_MEDICA` (10001661), `cbo_matricula` (170811235), `NRO_AFILIADO` (170811236), `search_os` (170811237), `search_diag` (170811239) y `CONFIDENCIAL` (170811241) `col-md-4`;
  - `ORDEN`: `CONFIDENCIAL` 7, `INDICACIONES` (170811240) 8, `divObservaciones` (11208985) 9. Fijarlos de a uno y releer en `PROCESOS_SISTEMAS_CONTROLES` (última versión, activos) hasta que la cabecera quede: `COD_ORDEN_MEDICA`, `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula`, `NRO_AFILIADO`, `search_os`, `search_diag`, `CONFIDENCIAL`, `INDICACIONES`, `divObservaciones`, botón.
- [x] 1.3 `compilar_y_previsualizar` del formulario 1000010195 y verificar, con lectura fresca de `form.json` y `form.html`, el `RESPONSIVE` y el orden de la task 1.2 (en `form.html`, las clases `col-md-4 offset-md-8` y `col-md-4` en el `div` de cada control).

## 2. Flujo en FORM_SCRIPTS

- [x] 2.1 Editar `eventos/1000010195-FORM_SCRIPTS.js` con Edit (sin append) y releerlo en frío contra una copia del original:
  - agregar `function bloquearCabecera(bloquear)`, que hace `$("#CONTROL_FORM_11208982 :input").not("#BGENERAR").prop("disabled", bloquear)` y oculta (con `bloquear`) o muestra `#COD_TIPO_ORDEN_MEDICA_JKBTNCARET`, `#COD_TIPO_ORDEN_MEDICA_JKBTNCLEAN`, `#cbo_matricula_JKBTNCARET` y `#cbo_matricula_JKBTNCLEAN`;
  - `verificarOrden()`:
    - orden nueva: `bloquearCabecera(false)`, show `BGENERAR`, hide `COD_ORDEN_MEDICA`, `#divDetallesEstudios`, `BVER` y `BELIMINAR`;
    - orden existente: hide `BGENERAR`, show `COD_ORDEN_MEDICA`, `#divDetallesEstudios`, `BVER` y `BELIMINAR`, `getOrdenMedica()` y después `bloquearCabecera(true)`.

    Comentar con fecha las líneas que ya no aplican (`BAGREGAR`/`GRILLADETALLES` sueltos) en lugar de borrarlas;
  - `insertarOrdenMedica()`: validar primero `COD_TIPO_ORDEN_MEDICA` (`BSAlert("Falta seleccionar el tipo de examen")`) y mover la validación de obra social después de la de afiliado. Las demás no cambian;
  - `getOrdenMedica()`: comentar con fecha los dos `prop("disabled", false)`;
  - `configurarCamposFormulario()`: `$("#divDetallesEstudios").show()` solo si `_cod_orden_medica != -1`.
- [x] 2.2 `compilar_y_previsualizar` del formulario 1000010195 y esperar `exitoso: true`. Con lectura fresca, verificar:
  - en `form.json`: los `RESPONSIVE` nuevos y el orden de la task 1.1;
  - en `form.html`: el `col-md-6`/`col-md-12` de cada control, y que `CONTROL_FORM_11208982` y `divDetallesEstudios` tienen `id` (son los selectores que usa el JS).

## 3. Testing

- [x] 3.1 Testing automatizado (Playwright): `ordenmedica` ya está en `playwright/formularios.json`, así que lo cubre el smoke genérico. No hay spec que escribir. Correr `npm test -- -g "ordenmedica"` desde la raíz del repo y registrar el resultado real. En AREVALO el smoke está bloqueado hoy por el `iframe-global` del shell. **Resultado (2026-10-23):** falla por el `iframe-global` (intercepta el click en `COD_TIPO_ORDEN_MEDICA`); el desarrollador dio la task por cerrada con la verificación manual (3.2).
- [x] 3.2 Verificación manual:
  - orden nueva: no se ve ningún control del detalle, ni `BVER` ni `BELIMINAR`;
  - `BGENERAR` sin Tipo de Examen: avisa;
  - completar todo y generar: sin recargar, la cabecera queda bloqueada (probar escribir en indicaciones, cambiar matrícula y buscar obra social), desaparece `BGENERAR` y aparecen el detalle, el Nro de orden, `BVER` y `BELIMINAR`;
  - agregar un renglón al detalle;
  - reabrir la orden por URL: cabecera bloqueada con datos, detalle con el renglón, sin `BGENERAR`;
  - si hay un entorno con `PRJ_AMSA`: en una orden nueva, el detalle sigue oculto.

  Requiere confirmación del desarrollador (captura o descripción de lo visto).
