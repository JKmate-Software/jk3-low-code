## 1. Control TIPO_FUNCION

- [x] 1.1 Crear el control `TIPO_FUNCION` en `abm/funcionesOperaciones` (formId `1118515012`) con
  `crear_control`: tipo SELECTDATASET (`COD_TIPO_CONTROL` 17), campo `TIPO_FUNCION`, título "Tipo de
  Función", mismo `RESPONSIVE` (`col-md-4`) que `OPERACION` (`CONTROL_FORM_11185452`), `DATASET`
  = `SELECT * FROM PROC_GET_DOMINIO('TIPO_FUNCION')`, `CAMPO_CLAVE_DATASET` = `CADENA`,
  `CAMPO_DESC_DATASET` = `CADENA`. Control creado: `CONTROL_FORM_11258289`.
- [x] 1.2 Compilar con `compilar_y_previsualizar` y esperar `exitoso: true`. OK (`compiladoExitosamente: true`).
- [x] 1.3 Releer en frío `form.json`/`form.html` (buscar el `ID` del control nuevo) y confirmar que
  el control aparece con el `DATASET` correcto y renderiza como select (no `input type="hidden"`).
  Verificado: `form.json` tiene `DATASET` en base64 que decodifica a
  `SELECT * FROM PROC_GET_DOMINIO('TIPO_FUNCION')`; `form.html` renderiza
  `<select name="TIPO_FUNCION" id="CONTROL_FORM_11258289">`.

## 2. Testing

- [x] 2.1 Testing automatizado (Playwright): `abm/funcionesOperaciones` ya está en
  `playwright/formularios.json`, cubierto por el smoke genérico (`playwright/specs/_smoke.spec.js`).
  Corrido desde el toolchain externo (real path de DESARROLLO,
  `npm test -- -g "funcionesOperaciones" --project=PLENITEST`): el ritual pasa `ejercitarCombos` y
  el resto de las verificaciones; solo falla la aserción final de consola con
  `pageerror: google is not defined`, que es un problema preexistente de la plantilla compartida de
  PLENITEST (no de este control) — ver `playwright-google-not-defined-preexistente` en memoria, ya
  confirmado en otros formularios no tocados.
- [x] 2.2 Verificación manual: abrir el ABM, elegir un valor de `TIPO_FUNCION`, guardar y reabrir el
  registro para confirmar que persiste. Confirmado por el desarrollador (FLEHMANN).
