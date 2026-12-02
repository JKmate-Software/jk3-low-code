## 1. Propiedad AYUDA del control

- [x] 1.1 `modificar_control` sobre `1111111672`, control `10020` (`CONTROL_FORM_10021`), con
  `{"AYUDA": "Solo ingresar fecha si está dado de baja, el sistema no reconoce fechas futuras"}`; verificar con un
  `SELECT AYUDA FROM PROCESOS_SISTEMAS_CONTROLES WHERE COD_PROCESO_SISTEMA_CONTROL = 10020` por `firebird-desarrollo`.

## 2. Eventos (edición de los existentes, código completo y relectura en frío)

- [x] 2.1 En `eventos/1111111672-FORM_SCRIPTS.js`, conservando todo el código actual, agregar la inyección del
  aviso bajo `CONTROL_FORM_10021` (`<div><small>…</small></div>` en su `.form-group`, con comentario
  `// Tarea #6506` y nota de quitarla si el tipo 27 llega a renderizar `:AYUDA`) y la función
  `validarFechaBaja()` (design, decisión 3: `BSAlert` con el mensaje del spec y `return false` si la fecha es
  posterior a hoy). Releer el archivo y comparar contra el original: la función
  `validarPrenumeradoControlImpresion()` y los ajustes previos siguen intactos.
- [x] 2.2 En `eventos/1111111672-FORM_ONBEFOREINSERTRECORD.js` y `eventos/1111111672-FORM_ONBEFOREUPDATERECORD.js`
  cambiar el retorno a `return validarPrenumeradoControlImpresion() && validarFechaBaja();` con comentario
  `// Tarea #6506`; releer ambos archivos.

## 3. Compilación y verificación

- [x] 3.1 `compilar_y_previsualizar("1111111672")`, esperar `exitoso: true` y, con lectura fresca, verificar en
  `form.json` que `CONTROL_FORM_10021` tiene `AYUDA` y en `form.html` que el control sigue siendo el datepicker
  tipo 27. `form.html` no incluye el JS de los eventos: verificar en cambio que `form.json` → `EVENTOS` lista 1006,
  1008 y 1030, que los `.js` releídos tras compilar conservan `validarFechaBaja` y el aviso, y que
  `PROCESOS_SISTEMAS_EVENTOS` tiene la última versión con ese código (`FORM_SCRIPTS` mod. 74, 1006/1008 mod. 2).
  Nota: `NOMBRE_FUNCION` de 1006/1008 pasó de `FORM_onBeforeInsertRecord`/`FORM_onBeforeUpdateRecord` a las
  mayúsculas estándar (las usan unos 2400 formularios); que el evento se sigue disparando se confirma en 5.2.

## 4. Testing automatizado (Playwright)

- [x] 4.1 `talonarios` ya está en `playwright/formularios.json`: lo cubre el ritual smoke genérico (carga sin
  errores de consola). Correr `npm test -- _smoke.spec.js -g "talonarios" --project=DESARROLLO` y verificar que
  pasa; no se escribe spec nuevo.

## 5. Testing con Claude in Chrome

Con registros reales de DESARROLLO: un talonario con `FECHA_BAJA` nula y uno con baja pasada (elegirlos con un
`SELECT` en `TALONARIOS` antes de probar y restaurar sus valores al terminar).

- [x] 5.1 Al abrir Talonarios y al entrar en modificación de un registro, el aviso se ve una sola vez debajo de
  "Fecha de Baja".
- [x] 5.2 Alta con fecha de baja de mañana: `BSAlert` con el mensaje del spec, sin fila nueva en `TALONARIOS`.
- [x] 5.3 Modificación del talonario sin baja cargando una fecha futura: `BSAlert` y la fila queda con
  `FECHA_BAJA` nula.
- [x] 5.4 Modificación con fecha de hoy y luego vacía: graban sin mensaje (verificar en `TALONARIOS` y restaurar).
- [x] 5.5 Prenumerado sin control post impresión y fecha válida: sigue apareciendo el mensaje de la regla de
  prenumerado y no se graba.

## 6. Verificación manual

- [x] 6.1 El aviso queda alineado bajo el campo, con el mismo estilo que la ayuda de un INPUT TEXT (p. ej.
  "Nro CAI"), sin romper la fila de `col-md-3`; confirmar con captura del desarrollador.
