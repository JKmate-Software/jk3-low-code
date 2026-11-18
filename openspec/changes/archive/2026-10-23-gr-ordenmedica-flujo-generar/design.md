## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- **Raíz del formulario**, por `ORDEN`: HTMLBOX del paciente (1), cabecera `CONTROL_FORM_11208982`
  (2), `divDetallesEstudios` (3), `ACCIONESORDEN` (4) y los dos modales HTMLBOX (6 y 12, que no se
  ven).
- **Cabecera**, por `ORDEN`: `COD_ORDEN_MEDICA`, `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula`,
  `NRO_AFILIADO`, `search_os`, `search_diag`, `INDICACIONES`, `divObservaciones`, `CONFIDENCIAL` y el
  div de `BGENERAR`. Todos van con `col-md-4`, salvo `INDICACIONES` y `divObservaciones`, que van
  con `col-md-12`.
- **`divDetallesEstudios`**: `CONTROL_FORM_11208987` (inputs del renglón), el div de `BAGREGAR` y
  `GRILLADETALLES`. **`ACCIONESORDEN`**: `BVER`, `BELIMINAR`, `BVOLVER`.
- **En el HTML**, cada DIV con `ID` se renderiza como `<div class="CONTROL_CONTAINER row"
  id="<ID>">`, así que `$("#divDetallesEstudios")` y `$("#CONTROL_FORM_11208982")` lo seleccionan.
  Los SELECT AJAX arman en runtime su input `_JKSEARCH` y los botones `_JKBTNCARET`/`_JKBTNCLEAN`.
  Los INPUT SEARCH tienen los botones `.btnbuscar`/`.btnlimpiar` dentro de su `input-group`.
- **`FORM_ONLOAD`** llama a `verificarOrden()`, después oculta la selección de la grilla y, con
  `PRJ_AMSA`, llama a `configurarCamposFormulario()`, que hace `.show()` de `divObservaciones` y
  `divDetallesEstudios`.
- **`insertarOrdenMedica()`** usa `CallWebService` (síncrono). Si sale bien, actualiza la URL con
  `history.pushState` y vuelve a llamar a `verificarOrden()`.

## Goals / Non-Goals

**Goals:**
- Un único lugar que decide el estado de la pantalla (`verificarOrden()`), para la orden nueva, la
  recién generada y la reabierta.
- Bloqueo que alcance también a los controles que se arman en runtime.

**Non-Goals:**
- Desbloquear la cabecera de una orden generada.
- Reescribir el detalle (tarea aparte).
- Cambiar `BGENERAR_CLICK` o `FORM_ONLOAD`.

## Decisions

- **El bloqueo se hace por contenedor y no control por control.**
  `bloquearCabecera(bool)` aplica `$("#CONTROL_FORM_11208982 :input").not("#BGENERAR").prop("disabled", bool)`.
  `:input` incluye inputs, textareas, selects y botones, también los que arman en runtime los SELECT
  AJAX y los INPUT SEARCH. Además, igual que en el Recetario, se ocultan con `bool` (y se muestran sin
  él) `#COD_TIPO_ORDEN_MEDICA_JKBTNCARET`, `_JKBTNCLEAN` y los de `cbo_matricula`. Alternativa
  descartada: listar control por control como el Recetario, porque cualquier control nuevo de
  cabecera quedaría sin bloquear si alguien se olvida de agregarlo.
- **`verificarOrden()` decide todo el estado**, en dos ramas:
  - Orden nueva: `bloquearCabecera(false)`, show `BGENERAR`, hide `COD_ORDEN_MEDICA`,
    `divDetallesEstudios`, `BVER` y `BELIMINAR`.
  - Orden existente: hide `BGENERAR`, show `COD_ORDEN_MEDICA`, `divDetallesEstudios`, `BVER` y
    `BELIMINAR`, después `getOrdenMedica()` y por último `bloquearCabecera(true)`. El bloqueo va
    después de cargar, porque `selectItem` podría rehabilitar el input del combo.

  Se reemplazan los `.parent().hide()` sueltos de `BAGREGAR` y `GRILLADETALLES` por el contenedor
  completo, que también incluye los inputs del renglón.
- **`getOrdenMedica()`**: los dos `prop("disabled", false)` se comentan con fecha, en lugar de
  borrarse, como pide `jk3-javascript-conventions`.
- **`configurarCamposFormulario()`**: `divDetallesEstudios` se muestra solo si
  `_cod_orden_medica != -1`. Como corre después de `verificarOrden()`, no puede contradecirla.
- **Validaciones en orden visual**: se agrega Tipo de Examen al principio ("Falta seleccionar el tipo
  de examen") y se mueve la de obra social después de afiliado, para que el aviso siga el orden de la
  pantalla. Las demás validaciones y sus mensajes no cambian.
- **Anchos y orden** (revisado a pedido del desarrollador, 2026-10-23), con `modificar_control`.
  Se cambia `RESPONSIVE` y, solo para `CONFIDENCIAL`, `INDICACIONES` y `divObservaciones`, también
  `ORDEN`:
  - `COD_ORDEN_MEDICA`: `col-md-4 offset-md-8`. Un `col-md-4` solo no fuerza el salto de fila
    (Nro + Tipo + Matrícula sumarían 12 y Afiliado bajaría). El `offset-md-8` completa la fila y lo
    alinea a la derecha. En una orden nueva está oculto, y Tipo, Matrícula y Afiliado encabezan la
    cabecera.
  - `COD_TIPO_ORDEN_MEDICA`, `cbo_matricula`, `NRO_AFILIADO`: `col-md-4` (fila 2).
  - `search_os`, `search_diag`, `CONFIDENCIAL`: `col-md-4` (fila 3). `CONFIDENCIAL` pasa al
    `ORDEN` 7, `INDICACIONES` al 8 y `divObservaciones` al 9. El botón sigue en el 10.
  - `INDICACIONES` y `divObservaciones` siguen con `col-md-12`.

  La 1.1 había aplicado `col-md-6`/`col-md-12` según el mockup. La revisión se aplica encima, en la
  task 1.2.

## Risks / Trade-offs

- [`:input` dentro de la cabecera también alcanza a botones que la tarea no pidió bloquear] → Hoy no
  hay otros. Cualquier control que se agregue a la cabecera queda bloqueado después de generar, que es
  el comportamiento buscado.
- [Si `getOrdenMedica()` falla (respuesta vacía), la cabecera queda bloqueada y vacía] → Ya pasa hoy:
  no muestra nada. Queda fuera de alcance mejorar ese aviso.
- [La tarea del detalle podría agregar controles fuera de `divDetallesEstudios`] → Esa tarea tiene
  que crearlos adentro del contenedor para que el flujo los oculte. Queda anotado.

## Migration Plan

1. `modificar_control` de `RESPONSIVE` en los 7 controles.
2. Editar `FORM_SCRIPTS.js` y releerlo en frío contra una copia.
3. `compilar_y_previsualizar` y verificación.
4. Prueba manual: orden nueva, generar, reabrir, y con `PRJ_AMSA` si hay un entorno con ese
   precompilador.

Rollback: volver `RESPONSIVE` a `col-md-4` y `FORM_SCRIPTS.js` a la copia previa.
