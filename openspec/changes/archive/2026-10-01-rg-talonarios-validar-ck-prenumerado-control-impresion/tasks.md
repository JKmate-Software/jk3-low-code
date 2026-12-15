## 1. Verificación previa

- [x] 1.1 Confirmar en `JK3-ADA/Forms/1111111672-talonarios/form.html` que `CONTROL_FORM_10037` y
  `CONTROL_FORM_10039` se renderizan como `<input type="checkbox">` (para leerlos con `.is(":checked")`); verificar
  buscando ambos `ID` en el archivo.
- [x] 1.2 Confirmar con el desarrollador que el `CK_TALONARIOS` de la base de OASIS NORTE SA es idéntico al de
  DESARROLLO (`CHECK ((CONTROL_IMPRESION = PRENUMERADO) OR (PRENUMERADO = 0))`); verificado cuando el desarrollador
  lo confirma explícitamente.

## 2. Implementación

- [x] 2.1 Editar `eventos/1111111672-FORM_SCRIPTS.js` agregando la función `validarPrenumeradoControlImpresion()`
  (ver design.md, Decisión 2: `let`, jQuery, `BSAlert`, devuelve `true`/`false`); verificar releyendo el archivo que
  la función quedó y que el resto de `FORM_SCRIPTS` no cambió.
- [x] 2.2 Crear el evento `onBeforeInsertRecord` (1006) con `crear_evento_formulario` y código
  `return validarPrenumeradoControlImpresion();`; verificar que aparece
  `eventos/1111111672-FORM_onBeforeInsertRecord.js` y la entrada en `eventos/eventos.json`.
- [x] 2.3 Crear el evento `onBeforeUpdateRecord` (1008) con `crear_evento_formulario` y el mismo código; verificar
  que aparece `eventos/1111111672-FORM_onBeforeUpdateRecord.js` y la entrada en `eventos/eventos.json`.
- [x] 2.4 Llamar `compilar_y_previsualizar` (form 1111111672), esperar `exitoso: true` y, con lectura fresca, buscar
  en `form.json`/`form.html` los eventos nuevos y la función `validarPrenumeradoControlImpresion`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 `talonarios` ya está en `playwright/formularios.json`: el ritual smoke genérico lo cubre (carga sin errores
  de consola). Correr `npm test -- _smoke.spec.js -g "talonarios" --project=DESARROLLO` y verificar que pasa (sin el filtro de archivo, `visualizacion_datos_contratos_ss2.spec.js` rompe la carga con `loadConfig is not a function`, ajeno a este change); no se escribe spec nuevo.

## 4. Verificación manual (a pedido del desarrollador, reemplaza Claude in Chrome)

Cada ítem se marca solo con confirmación explícita del desarrollador (captura o descripción de lo visto).
Registros reales de DESARROLLO usados: `COD_TALONARIO = 10` (1/1/1), `457` (0/1/1), `20` (0/0/0)
— valores `PRENUMERADO`/`CONTROL_IMPRESION`/`EDITAR_NUMERO`.

- [x] 4.0 Antes de probar, verificar que el evento se dispara (nombre `FORM_onBeforeInsertRecord` en minúscula
  mixta, distinto del resto de los formularios): con DevTools abierto, el caso 4.1 debe cortar el guardado.
- [x] 4.1 Alta con Prenumerado + Editar Número sin "Exigir el control post impresión": `BSAlert` con el mensaje de
  la regla, sin error de `CK_TALONARIOS` y sin fila nueva en `TALONARIOS`.
- [x] 4.2 Alta con solo Prenumerado (sin control post impresión): mismo resultado que 4.1.
- [x] 4.3 Modificación de `COD_TALONARIO = 10` destildando control post impresión: `BSAlert` y fila sin cambios;
  luego cancelar sin guardar.
- [x] 4.4 Combinaciones válidas guardan sin mensaje: Prenumerado + control (`10`, con y sin Editar Número), no
  prenumerado + control (`457`), no prenumerado sin control (`20`); verificar en `TALONARIOS` y restaurar los valores
  originales.
