## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- Cabecera (`CONTROL_FORM_11208982`), controles activos por `ORDEN`:
  1. `COD_ORDEN_MEDICA`
  2. `COD_TIPO_ORDEN_MEDICA`
  3. `cbo_matricula`
  4. `NRO_AFILIADO`
  5. `search_os`
  6. `divObservaciones` (11208985, con `OBSERVACIONES` 10001662 adentro)
  7. el div del botón `BGENERAR` (11208983)

  Además hay un control inactivo, 11208984, con `ORDEN` 4. `divObservaciones` se ve siempre: la
  función `configurarCamposFormulario()` solo lo vuelve a mostrar, y solo cuando está `PRJ_AMSA`.
- `FORM_SCRIPTS.js`:
  - `insertarOrdenMedica()` valida obra social, matrícula y afiliado, y envía
    `OBSERVACIONES: obs`. `obs` es una variable implícita que solo se asigna en
    `setInsertarDetalleOrdenMedica()`.
  - `getOrdenMedica()` restaura matrícula, afiliado y obra social.
- `getOrdenMedica` (`select * from PROC_GET_ORDEN_MEDICA`) ya devuelve `DIAGNOSTICO`,
  `COD_DIAGNOSTICO`, `INDICACIONES`, `OBSERVACIONES` y `CONFIDENCIAL` (con `COALESCE` a 0).
- `setInsertaOrdenMed` tiene registrados `DIAGNOSTICO` (`VarChar` 200), `COD_DIAGNOSTICO`,
  `INDICACIONES` (`VarChar` 200) y `CONFIDENCIAL` (`Smallint`).
- Recetario:
  - `search_diag` (11258122, tipo 34, `col-md-4`). Su evento 3000 (`ClickBuscar`) llena
    `dxQueryField`, ejecuta `runDxLookup()` y abre `dxModalController.show()`. Su evento 3005
    apunta a la misma función que 3000, y eso es un bug.
  - Modal `CONTROL_FORM_11258121` (HTMLBOX, raíz, `col-md-1`; versión 252, 6.631 caracteres en la
    base, 4.495 sin blancos). No tiene barras invertidas. Sus IDs son `dx*` y no chocan con Orden
    Médica.
  - `btn_seleccionarDiagnostico` está en `FORM_SCRIPTS.js`, líneas 1339–1362.
- `PROC_SET_INNOVAME_TO_DIAG` (webservice 111741832) busca o da de alta en `CODIGOS_CIES_10` por
  `CODIGO` y devuelve `COD_DIAGNOSTICO`.

## Goals / Non-Goals

**Goals:**
- Diagnóstico con el mismo comportamiento del Recetario, reutilizando el modal.
- Dejar el diagnóstico de cabecera en variables globales (`_COD_DIAGNOSTICO`, `_DIAGNOSTICO`) para
  la tarea del detalle.
- Que `OBSERVACIONES` se grabe de verdad.

**Non-Goals:**
- Tocar `innovamedDiagnostico`, el modal o `PROC_SET_INNOVAME_TO_DIAG`.
- Comportamiento de `CONFIDENCIAL` más allá de grabarlo.
- Corregir el `obs = ""` implícito de `setInsertarDetalleOrdenMedica()`. Se reescribe en la tarea
  del detalle.
- Cambios de base.

## Decisions

- **El texto del diagnóstico se graba desde `_DIAGNOSTICO` y no desde `search_diag.val()`.** Así lo
  que se graba es lo que se eligió en el modal y no algo que el usuario escribió después en el campo.
  Se recorta a 200 caracteres (`substring(0, 200)`), porque la descripción de
  `innovamedDiagnostico` puede ser más larga (`CODIGOS_CIES_10` admite 300) y tanto el parámetro del
  webservice como la columna son de 200.
- **`ClickLimpiar` borra el texto y las dos variables**, igual que con la obra social. No se copia
  el evento del Recetario, que repetía la búsqueda.
- **El modal se copia y se verifica en la base**, como en `gr-ordenmedica-cabecera-obra-social`: se
  compara `HASH` y largo del `TEXTO` sin blancos contra el control 11258121, y si hay diferencia se
  ubica por tramos. Como no hay barras invertidas, no hace falta escapar nada.
- **`btn_seleccionarDiagnostico` se copia sin cambios de lógica**, con dos agregados: guarda
  `_DIAGNOSTICO` y avisa con `BSAlert` si la respuesta viene vacía (`jk3-javascript-conventions`).
- **Validaciones**: se agregan después de las existentes, en el orden visual. Mensajes:
  - "Falta seleccionar el diagnóstico"
  - "Faltan las indicaciones"
  - "Faltan las observaciones"
- **`CONFIDENCIAL`**: se envía `$("#CONFIDENCIAL").is(":checked") ? 1 : 0`. Al reabrir se usa
  `.prop("checked", orden.CONFIDENCIAL == 1)`. Se usa INPUT CHECK (tipo 2), sin clase numérica,
  porque es un flag.
- **Ubicación y orden** (con `modificar_control` + `ORDEN`; `crear_control` agrega al final y
  `mover_control` no sirve para reordenar, ver `skills/move_control.md`):
  - `search_diag` en el 6 (`col-md-4`). En una orden existente completa la fila de afiliado y obra
    social.
  - `INDICACIONES` en el 7 (`col-md-12`, `LONGITUD` 200).
  - `divObservaciones` pasa al 8.
  - `CONFIDENCIAL` en el 9 (`col-md-4`).
  - El botón pasa al 10.
  - El modal va en la raíz, con `col-md-1`.

## Risks / Trade-offs

- [`PROC_SET_INNOVAME_TO_DIAG` es asíncrono: si se genera antes de que responda, `_COD_DIAGNOSTICO`
  todavía está vacío] → La validación avisa y el usuario reintenta.
- [`_DIAGNOSTICO` y `search_diag` pueden diferir si el usuario edita el campo después de elegir] → Se
  graba lo elegido. Es el mismo criterio que la obra social.
- [Cuantos más campos obligatorios, más clicks para generar] → Es lo que pide la tarea ("por ahora
  todos los campos en pantalla son obligatorios").

## Migration Plan

1. Linkear `PROC_SET_INNOVAME_TO_DIAG`, con confirmación.
2. Crear los controles y ajustar el orden, verificar la copia del modal, crear los eventos y editar
   `FORM_SCRIPTS.js`. Después `compilar_y_previsualizar` y verificación.
3. Prueba manual contra `innovamedDiagnostico`.

Rollback: `eliminar_control` de los 4 controles nuevos (los eventos se van con su control) y volver
`FORM_SCRIPTS.js` a la copia previa.
