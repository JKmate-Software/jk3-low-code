**Tarea JKmate:** #6438 -- Orden Médica - Reordenar pantalla y flujo del botón "Generar Orden Médica" (validar, grabar, bloquear cabecera, habilitar detalle)

## Why

Con la cabecera completa (changes de matrícula/afiliado, obra social y diagnóstico), el ABM Orden
Médica (`1000010195-ordenmedica`) necesita un flujo claro. Hoy tiene estos problemas:

- En una orden nueva quedan visibles los inputs del detalle (`PRACTICA`, `DIAGNOSTICO`,
  `COD_CODIGO_CIE`, `DETALLES`).
- La cabecera nunca se bloquea: el bloqueo está comentado y `getOrdenMedica()` la vuelve a
  habilitar.
- `BELIMINAR` no se muestra nunca. `verificarOrden()` lo oculta en la orden nueva y no lo vuelve a
  mostrar en la existente.
- Con `PRJ_AMSA`, `configurarCamposFormulario()` muestra el detalle antes de generar la orden.

## What Changes

- **Distribución de la cabecera** (`CONTROL_FORM_11208982`). Ajuste del desarrollador sobre el
  mockup de la tarea, solo con `RESPONSIVE` y `ORDEN`:
  - `COD_ORDEN_MEDICA`: `col-md-4 offset-md-8`, solo en la primera fila y a la derecha. Solo se ve
    con la orden generada.
  - Tipo de Examen, Matrícula y Nro. afiliado en una fila, con `col-md-4` cada uno.
  - Obra social, Diagnóstico y Confidencial en la fila siguiente, con `col-md-4` cada uno.
    `CONFIDENCIAL` pasa de estar después de Observaciones a estar al lado de Diagnóstico.
  - `INDICACIONES` y `divObservaciones` quedan con `col-md-12`.
- **Orden de la pantalla**: el que pide la tarea ya está aplicado, salvo `CONFIDENCIAL`, que se
  mueve como se indica arriba. El resto se verifica y no se cambia:
  - cabecera terminando en el botón `BGENERAR`;
  - detalle `divDetallesEstudios`: inputs, `BAGREGAR`, `GRILLADETALLES`;
  - botonera `ACCIONESORDEN`: `BVER`, `BELIMINAR`, `BVOLVER`.
- **Orden nueva**: se ve la cabecera habilitada, `BGENERAR` y `BVOLVER`. Se oculta
  `divDetallesEstudios` completo, junto con `COD_ORDEN_MEDICA`, `BVER` y `BELIMINAR`.
- **`BGENERAR`** (`insertarOrdenMedica()`):
  - valida en el orden visual Tipo de Examen (validación nueva), matrícula, afiliado, obra social,
    diagnóstico, indicaciones y observaciones, con un `BSAlert` que nombra el campo que falta;
  - graba como hoy;
  - vuelve a `verificarOrden()`, que ahora bloquea la cabecera, oculta `BGENERAR` y muestra el
    detalle, `COD_ORDEN_MEDICA`, `BVER` y `BELIMINAR`, sin recargar la página.
- **Orden existente**: igual que después de generar. La cabecera se carga con `getOrdenMedica()` y
  queda bloqueada, y el detalle se muestra directo.
- **`bloquearCabecera(bool)`** (función nueva en `FORM_SCRIPTS.js`): deshabilita todos los
  `:input` de `CONTROL_FORM_11208982` menos `BGENERAR`, lo que incluye los botones buscar/limpiar de
  obra social y diagnóstico. También oculta los botones caret/limpiar de los SELECT AJAX
  `COD_TIPO_ORDEN_MEDICA` y `cbo_matricula`, con el mismo patrón que
  `deshabilitarCamposDespuesGuardarRecetario` del Recetario.
- **`getOrdenMedica()`**: se comentan los `prop("disabled", false)` que rehabilitaban la cabecera.
- **`configurarCamposFormulario()`** (`PRJ_AMSA`): muestra `divDetallesEstudios` solo si la orden ya
  existe.
- El bloque comentado del SweetAlert de "diagnóstico general" queda como está: lo reemplaza el
  diagnóstico de cabecera.

## Capabilities

### New Capabilities
- `ordenmedica/flujo-generar-orden`: qué se ve y qué se puede editar en el ABM Orden Médica antes y
  después de generar la orden, y qué hace el botón "Generar Orden Médica".

### Modified Capabilities
(ninguna)

## Impact

- **Código / formulario afectado**: `JK3-ADA/Forms/1000010195-ordenmedica/`. Se cambia
  `RESPONSIVE` en 7 controles de la cabecera y `ORDEN` en `CONFIDENCIAL`, `INDICACIONES` y
  `divObservaciones`. En `eventos/1000010195-FORM_SCRIPTS.js` se tocan
  `verificarOrden()`, `insertarOrdenMedica()`, `getOrdenMedica()` y `configurarCamposFormulario()`,
  y se agrega `bloquearCabecera()`. `BGENERAR_CLICK` y `FORM_ONLOAD` no cambian.
- **Tools MCP para cambio estructural**: `modificar_control` (`RESPONSIVE` y `ORDEN`) y
  `compilar_y_previsualizar`. `FORM_SCRIPTS.js` es un evento existente y se edita el `.js`.
- **Cambios de BD**: ninguno.
- **Dependencias nuevas en `dependencias.json`**: ninguna.
- **Consumidores**: no se modifica ningún SP, webservice, browser ni reporte. No aplica
  `JKMT_DONDE_SE_USA`.
- **Relación con la tarea del detalle** (prácticas de `innovamedPracticas`): este change se hace
  antes que esa tarea, por decisión del desarrollador. El flujo oculta y muestra
  `divDetallesEstudios` completo, así que sigue funcionando cuando esa tarea reemplace los inputs que
  hay adentro.
