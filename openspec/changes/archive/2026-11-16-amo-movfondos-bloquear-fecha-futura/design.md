## Context

Ver proposal.md (Why). En los dos formularios el flujo de grabación es: botón Grabar
(`CONTROL_FORM_100202276_CLICK` en `abm/movimientosfondos`) -> `guardarMovimientoSemi()` ->
`DatosValidosParaGrabar()` -> `guardadoMovimientoSemiTimer()` -> `RegistrarComprobanteDeFondo()` /
`RegistrarEncabezadoMovimientoDeFondos()`, donde se arma `parametros.FECHA_E = moment($("#FECHA").val(),
'DD/MM/YYYY').format('YYYY-MM-DD')`. `DatosValidosParaGrabar()` es el único punto de validación previo a
grabar y ya contiene la regla de `FECHA` vacía (línea 2659 en `1002011621-FORM_SCRIPTS.js` y 2604 en
`1126613965-FORM_SCRIPTS.js`). El otro llamador de `RegistrarComprobanteDeFondo()`
(`guardadoMovimientoSemiTimer_bk`) es código `_bk` sin uso.

## Goals / Non-Goals

**Goals:**
- Un único control, igual en los dos formularios, en el mismo punto de validación que ya usa el flujo.

**Non-Goals:**
- Validar en la base (SP o trigger de `MOVIMIENTOS_FONDOS`).
- Unificar el código de `movimientosfondos` y `movimientosfondosV2`.

## Decisions

**1. Validar en `DatosValidosParaGrabar()`, a continuación de la regla de `FECHA` vacía.**
Así el usuario recibe el mensaje antes de que aparezca `#CARGANDO` y antes de cualquier escritura en tablas
semi. Alternativa descartada: un trigger `BEFORE INSERT` en `MOVIMIENTOS_FONDOS`. Cubriría cualquier camino
de grabación, pero también los procesos que generan movimientos de fondos desde otros módulos (cobranzas,
pagos, importaciones), con un impacto que no se relevó y que el cliente no pidió. Además el error llegaría
a mitad de una grabación de varios pasos, ya iniciada.

**2. Comparar por día con `moment`.**
`moment($("#FECHA").val(), 'DD/MM/YYYY').isAfter(moment(), 'day')`. Es el mismo parseo que usa
`RegistrarEncabezadoMovimientoDeFondos()` para `FECHA_E`, así que se valida exactamente la fecha que se va a
grabar. La granularidad `'day'` hace que la fecha de hoy nunca se bloquee, sea la hora que sea.

**3. Bloqueo con `BSAlert` + `return false`, como el resto de las reglas de la función.**
Lo definió el cliente: no hay confirmación. Mensaje: "La fecha del movimiento no puede ser posterior a la
fecha actual.".

**4. Comentario de trazabilidad sin firma personal.**
Se agrega una línea de comentario con la fecha y el nombre del change, según la convención JS del repo. No
se borra ni se modifica código existente.

## Risks / Trade-offs

- ["Hoy" sale del reloj de la PC del usuario] -> Si la PC tiene la fecha adelantada, el control deja pasar
  fechas futuras hasta ese día. Es el mismo reloj que ya usa el formulario (`moment()` en
  `FECHA_HORA_CARGA_E`). Aceptable para el pedido, que apunta a errores de tipeo como el de 2032.
- [Otros caminos de grabación no quedan cubiertos (`abm/ModificarMovimientoFondo`, procesos de otros
  módulos)] -> Quedó fuera de alcance por definición del cliente. Se deja documentado en proposal.md.
- [Edición concurrente de `1002011621-FORM_SCRIPTS.js` con el change
  `ap-movfondos-concepto-sin-default-y-fecha-carga`] -> El formulario está tomado por el desarrollador de
  este change y la edición parte de la versión vigente en la BD. Se escribe el archivo completo y se relee en
  frío contra el original antes de compilar.

## Migration Plan

Sin migración de datos. El cambio entra en vigor al compilar cada formulario. Para volver atrás, se borra el
bloque agregado (o se restaura la versión anterior del evento) y se recompila.
