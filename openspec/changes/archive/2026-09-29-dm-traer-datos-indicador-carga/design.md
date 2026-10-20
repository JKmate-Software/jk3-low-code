## Context

Ver `proposal.md` (Why). Estado actual de `eventos/1115810223-11158711-BTNTRAERDATOS_CLICK.js`: dentro del callback
de `BSConfirm`, si la tabla está preparada, se escribe `#estadoProceso` y se llama a
`WebserviceJKMT.Ejecutar("PROC_GET_VARIABLES_SERV_SOC", ..., exito, error, true)`. El formulario ya tiene el overlay
`#spinner` (`form.html:397`: `position: fixed`, 100% de ancho y alto, `z-index: 100000`, oculto por defecto), que
`recalcularValores()` en `FORM_SCRIPTS.js` ya usa con `.show()`/`.hide()`. `estadoProceso` es una variable global
declarada en `FORM_SCRIPTS.js:2`.

## Goals / Non-Goals

**Goals:**
- Reutilizar el overlay y el patrón `.show()`/`.hide()` que el formulario ya usa, sin agregar controles.

**Non-Goals:**
- Arreglar el chequeo `readyFiltros || readyCompletos`: con el overlay bloqueando la pantalla ya no se puede
  relanzar la consulta, así que la condición queda como está.
- Tocar el bloque comentado de `VW_TEMP_VARIABLES_SERV_SOC`.

## Decisions

- **Overlay `#spinner` en lugar de `BSNotify(..., "wait")` o del ícono `fa-spinner` en `#estadoProceso`.** Las otras
  dos opciones solo informan: no bloquean el formulario, así que se podría volver a hacer click. El overlay informa y
  además bloquea, y ya está probado en el mismo formulario.
- **Dónde se oculta en el caso exitoso:** dentro del callback de `llenarGrillaConPost`, después de
  `seleccionarItems()` y antes del `BSAlert`. La grilla puede tardar en renderizarse y `seleccionarItems()` marca las
  filas; ocultar el overlay apenas responde el webservice dejaría una ventana donde la pantalla parece lista pero
  sigue trabajando. El `BSAlert` tiene que mostrarse con el overlay ya oculto, porque el overlay tiene `z-index: 100000` y podría
  taparlo.
- **Manejo del error:** `BSAlert(error, "error")`, según `jk3-javascript-conventions`, que prohíbe `alert()`.
  Antes de mostrarlo se restablece `#estadoProceso` para que el chequeo de "Preparado para traer datos..." deje
  volver a usar el botón.
- **Código reemplazado:** siguiendo la convención del repo, las líneas que se reemplazan (`alert(error)` y el texto
  con el error de tipeo) quedan comentadas con la nota `// <fecha> - DM: <motivo>`, igual que los arreglos
  anteriores en `FORM_SCRIPTS.js`.

## Risks / Trade-offs

- [Si `llenarGrillaConPost` nunca llama a su callback, por ejemplo por una excepción de JS al renderizar, el overlay
  queda visible y bloquea la pantalla] → Es el mismo riesgo que ya tiene `recalcularValores()`. No se agrega un
  timeout para no ocultar el overlay a mitad de una carga legítimamente lenta (en DESARROLLO tarda más de un minuto).
- [`BSAlert`/`BSConfirm` comparten un callback global (ver la nota del 23/09/2026 en `recalcularValores()`)] → Este
  cambio no encadena alerts nuevos con confirms, solo cambia `alert` por `BSAlert` en el error, así que no introduce
  ese problema.
