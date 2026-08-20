## 1. Investigación previa a la implementación

- [ ] 1.1 Confirmar en `PROC_SEL_MOV_TRASL_CLI` (Firebird) que aceptar solo `FILTRO` + `SELECCION` (sin `CLAVE_UNICA`) actualiza correctamente `SELECCION` para todas las filas de `SEMI_PAGOS_ANTIC_TRASL_CLI` que coinciden con ese `FILTRO`, tal como asume `100385020-100381474-GRIDDETALLE_SELECCIONMULTIPLE.js`.

## 2. Corrección del handler "Seleccionar todos"

- [x] 2.1 Modificar `Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\eventos\100385020-100381473-CHKTOD_CHANGE.js` para que, además de marcar/desmarcar visualmente los checkboxes de `GRIDDETALLE`, invoque `WebserviceJKMT.Ejecutar("PROC_SEL_MOV_TRASL_CLI", { FILTRO: varForm.filtro, SELECCION: ... }, ...)` siguiendo el mismo patrón que `GRIDDETALLE_SELECCIONMULTIPLE.js`.
- [x] 2.2 Manejar el callback de error del webservice de forma consistente con el resto del formulario (usar `BSAlert` en vez de `alert` nativo, como en `CONTROL_FORM_100381475_CLICK.js`).

## 3. Documentación de dependencias

- [ ] 3.1 Agregar la entrada `PROC_SEL_MOV_TRASL_CLI` a `Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\dependencias\dependencias.json`.
- [ ] 3.2 Crear `Z:\desarrollo\Forms\100385020-generar_traslado_anticipo_cl\dependencias\webservices\PROC_SEL_MOV_TRASL_CLI.md` documentando el SP (parámetros, tabla afectada, SQL), siguiendo el formato de `PROC_GEN_MOV_TRASL_ANT_CLI_JK3.md`.

## 4. Verificación manual

- [ ] 4.1 En el formulario, cargar comprobantes pendientes con "Actualizar", tildar "Seleccionar todos" y presionar "Procesar"; confirmar que el comprobante de traslado generado incluye todas las filas que estaban marcadas (comparando cantidad de filas vs. movimientos generados en `MOVIMIENTOS_FONDOS`/`DET_MOVIMIENTOS_FONDOS`).
- [ ] 4.2 Repetir el caso combinando "Seleccionar todos" y luego destildar manualmente una fila puntual, confirmando que esa fila queda excluida del traslado.
- [ ] 4.3 Repetir destildando "Seleccionar todos" sobre una selección previa y confirmar que ninguna fila se incluye en el traslado generado.
