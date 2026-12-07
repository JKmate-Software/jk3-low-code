## Context

- Motivo: ver proposal.md (Why). Requisitos: ver `specs/listado_comprobantes_asignados/exportacion-comprobantes-asignados/spec.md`.
- Panel Estado (`CONTROL_FORM_100842393`, tipo 11) con cinco radios tipo 3, `RESPONSIVE` `col-md-4`: `RADIO_PENDIENTES` (ORDEN 1), `RADIO_ASIGNADOS` (2), `RADIO_DES_ASIG` (3), `RADIO_COBRANZAS` (4) y `RADIO_VENTAS` (4). Se ven en dos filas de tres; la segunda tiene un lugar libre a la derecha de "Utilizados en ventas", que es donde la cliente marcó.
- Los radios se vuelven excluyentes en `FORM_SCRIPTS` con `$("#RADIO_X").attr("name", "RadiosForm")`, no por una propiedad del control.
- `PROC_LIST_COMPROBANTES_ASIG_JK3` evalúa cada `P_INCLUIR_*` en un `IF` independiente y emite los bloques en orden fijo (Pendientes, Asignados, Desasignados, Ventas, Cobranzas), cada fila con su `ESTADO`. Ya admite varios flags en 1 en la misma llamada.
- El formulario está enviado a la central: hoy solo está en `JK3-ADA/Inspect/` (solo lectura).

## Goals / Non-Goals

**Goals:**
- Resolver "Todos" solo en el formulario, sin tocar el SP ni el webservice.

**Non-Goals:**
- Reordenar o unificar columnas del Excel por estado.
- Limpiar el código muerto de `FORM_SCRIPTS` (`R_TODOS_RECEPTOR`/`R_TODOS_ASIGNADOR`).

## Decisions

1. **Un radio más en el mismo grupo, no un checkbox aparte.** "Todos" es un tipo de listado más y excluye a los otros; como radio de `RadiosForm` no hay combinaciones raras (por ejemplo, "Todos" más "Pendientes"). Alternativa descartada: pasar los radios a checkboxes para combinar estados libremente. Cambia más el formulario y la validación de lo que pidió la cliente.
2. **`RADIO_TODOS` con `ORDEN` 5 y `RESPONSIVE` `col-md-4`, hijo de `CONTROL_FORM_100842393`.** Queda en el lugar libre después de los ORDEN 4. No se corrige el empate de ORDEN 4 entre `RADIO_COBRANZAS` y `RADIO_VENTAS`: hoy se ven bien y tocarlo no aporta. Si al compilar "Todos" no queda en ese lugar, se ajusta solo su ORDEN (con `mover_control`, pasando siempre `nuevoContenedorPadreId`).
3. **Marcado por defecto desde `FORM_ONLOAD` con `$("#RADIO_TODOS").prop("checked", true)`.** El control radio no tiene una propiedad de "elegido por defecto" verificada; el `onLoad` ya inicializa el formulario (`bloquearControles`, `llenarCombos`). Va después de esas llamadas para no interferir con su lógica.
4. **En `BTNEXPORTAR_CLICK`, "Todos" es una rama más de la cadena `if/else if` existente**, que pone en 1 los cuatro flags con fecha. La construcción del resto de `parametros`, el spinner, las validaciones de fechas y el manejo de la respuesta quedan iguales. La validación "Seleccione el tipo de listado" suma `RADIO_TODOS` a la condición.
5. **Sin Pendientes en "Todos".** Decisión acordada con el desarrollador el 2026-12-03: los pendientes no tienen fecha (`ASIGNACIONES_COMP_NO_EMITIDOS` no la guarda) y el SP los filtra por el combo Asignador, no por el receptor. En "Todos" de un período mostrarían folios sin fecha a nombre de otra persona. Siguen disponibles con su radio propio.
6. **Edición completa de los tres `.js` existentes** (`FORM_ONLOAD`, `FORM_SCRIPTS`, `BTNEXPORTAR_CLICK`), releyéndolos en frío contra el original, según la regla del repo para eventos existentes.

## Risks / Trade-offs

- [Volumen: "Todos" sin filtros suma los cuatro estados; solo Cobranzas sin filtros son 43.707 filas en tepic-test] → La llamada ya es asincrónica con spinner (change anterior). Es aceptable: lo normal es usarlo con talonario y período.
- [El Excel mezcla filas de cuatro estados con columnas que cada uno llena distinto] → La columna `ESTADO` las distingue y el SP las emite agrupadas por estado. Queda fuera de alcance mejorarlo.
- [El navegador del usuario puede seguir usando una versión en caché del formulario, como parece haber pasado en la prueba de la cliente] → Indicarle en el mensaje del ticket que recargue con Ctrl+F5 después del pase.
- [Al editar `FORM_SCRIPTS` se puede perder código, por ejemplo `generateAsExcel`, sin que la compilación avise] → Escribir el archivo completo y compararlo línea a línea con el original: solo debe sumarse la línea de `RADIO_TODOS`.
- [Retomar el formulario puede quedar pendiente de aprobación de un admin] → Las tasks de formulario quedan bloqueadas hasta que esté montado en `JK3-ADA/Forms/`.

## Migration Plan

1. Retomar el formulario, aplicar los cambios, compilar y verificar en DESARROLLO.
2. Enviar el formulario a la central y desplegarlo en tepic-test con el circuito habitual; la cliente prueba ahí (recargando con Ctrl+F5).
3. Sin migración de BD. Rollback: volver a la versión anterior del formulario desde el VCS.
