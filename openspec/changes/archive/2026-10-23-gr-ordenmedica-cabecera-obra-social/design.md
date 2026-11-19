## Context

Ver proposal.md - Why. Estado actual (2026-10-23):

- Cabecera de `1000010195-ordenmedica` (`CONTROL_FORM_11208982`), en este orden:
  - `COD_ORDEN_MEDICA`
  - `COD_TIPO_ORDEN_MEDICA`
  - `cbo_matricula` (170811235)
  - `NRO_AFILIADO` (170811236)
  - `divObservaciones`
  - el div del botón `BGENERAR`

  `insertarOrdenMedica()` ya valida matrícula y afiliado con `BSAlert` + `return`.
- Recetario (`1000010155-recetario`):
  - `search_os` (11258119, tipo 34, `col-md-4`), con los eventos `CONTROL_FORM_11258119_CLICKBUSCAR`
    (3000) y `SEARCH_OS_CLICKLIMPIAR` (3005). Este último solo hace `$("#search_os").val("")`.
  - Modal `CONTROL_FORM_11258120` (HTMLBOX 29, raíz, `col-md-1`). Su `TEXTO` está en
    `PROCESOS_SISTEMAS_CONTROLES.TEXTO` (versión 251, 12.515 caracteres en la base) y es
    autocontenido:
    - un `<style>` y un `<script>`;
    - las funciones `runRsFetch`, `paintRsGrid`, `pickRsPlan`, etc.;
    - el objeto `rsModalApi`;
    - la llamada a `WebserviceJKMT.FuncionExterna('innovamedOS', ...)`;
    - la llamada a `btn_seleccionaOs(obj)` al elegir.

    En Orden Médica no hay IDs ni funciones con esos nombres.
  - `btn_seleccionaOs` está en `FORM_SCRIPTS.js`, líneas 1364–1393.
- `PROC_SET_INNOVAME_TO_OS` (webservice 111741833) sincroniza la OS en `ENTIDADES` (`COD_CAT_ENTIDAD`
  10000, `NOMBRE` = `LEFT(nombreComercial, 50)`) y en `OBRAS_SOCIALES`, y el plan en
  `PLANES_OBRAS_SOCIALES`. Devuelve `COD_OBRASOCIAL` (= `ENTIDADES.COD_ENTIDAD`) y
  `COD_PLANOBRASOCIAL`.
- `skills/esquema-eventos.json`: el tipo 34 admite 3000 (`ClickBuscar`) y 3005 (`ClickLimpiar`).

## Goals / Non-Goals

**Goals:**
- Comportamiento igual al Recetario, con el mismo modal, sin reescribirlo.
- Que el código de la OS nunca quede cargado cuando el campo está vacío.

**Non-Goals:**
- Tocar `innovamedOS`, el contenido del modal o `PROC_SET_INNOVAME_TO_OS`.
- Elegir un plan distinto del primero de la OS. El Recetario toma `planes[0]` y se mantiene igual.
- Bloquear la cabecera después de generar (tarea aparte).

## Decisions

- **El modal se copia exacto y se verifica en la base.** Se crea el HTMLBOX con `crear_control`
  pasando como `TEXTO` el contenido del control 11258120. Después se compara en
  `PROCESOS_SISTEMAS_CONTROLES`, en la última versión de cada control, que `HASH(TEXTO)` y
  `CHAR_LENGTH(TEXTO)` del control nuevo sean iguales a los del 11258120. Si no coinciden, se
  corrige con `modificar_control` antes de seguir. Se compara contra la base y no contra
  `form.json`, porque el archivo normaliza los saltos de línea (12.513 contra 12.515). Alternativa
  descartada: reescribir el modal, porque duplicaría lógica que la tarea pide reutilizar.
  **Ajustes de la implementación (2026-10-23):**
  - **La comparación se hace sin espacios en blanco.** El original guarda los saltos de línea como
    CRLF y la copia como LF, así que el hash exacto no puede coincidir. Sin blancos, los dos dan
    8.314 caracteres y el mismo `HASH`.
  - **`crear_control` y `modificar_control` convierten las secuencias `\uXXXX` del `TEXTO` en
    caracteres.** La regex `/[̀-ͯ]/` de `normalizeRsText` quedó al principio como
    `` /[`-?]/ ``, que es inválida en JS. Para que quede literal, la barra se manda como `\`.
    Se detectó comparando por tramos de 500 caracteres y se corrigió con `modificar_control`.
  - **El reordenamiento se hizo con `modificar_control` + `ORDEN`, no con `mover_control`**, como
    indica `skills/move_control.md` del formulario.
- **`ClickLimpiar` también deja los códigos en `null`.** Es una diferencia con el Recetario. El
  criterio de aceptación pide que limpiar "borre la OS elegida". Si solo se borra el texto, la
  validación de `insertarOrdenMedica()` pasaría con un código viejo y se grabaría una OS que no se
  ve en pantalla.
- **`btn_seleccionaOs` se copia sin los `console.log`**, con el mismo manejo de error
  (`BSAlert(error, "error")`). En el caso de respuesta vacía (`resultados.length == 0`) se agrega un
  `BSAlert`: el SP siempre devuelve una fila, así que una respuesta vacía es un error y no tiene que
  pasar en silencio (`jk3-javascript-conventions`). `NROFINANCIADOR` sigue en `undefined`, igual que
  en el Recetario.
- **`COD_PLAN_OBRA_SOCIAL` se omite cuando no hay plan**, en vez de mandarlo en `null`. Es lo que
  hace el Recetario y lo que piden las convenciones (nulos como campo omitido).
- **Nombre al reabrir: salida nueva `OBRA_SOCIAL` en `PROC_GET_ORDEN_MEDICA`**, con LEFT JOIN a
  `ENTIDADES` por `COD_ENTIDAD = COD_OBRA_SOCIAL`. Se declara `VARCHAR(50)`, igual que
  `ENTIDADES.NOMBRE`. Al reabrir se ve el nombre recortado a 50, que es lo que guardó el SP de
  sincronización.
- **Ubicación**: `search_os` va justo después de `NRO_AFILIADO` (`col-md-4`). `crear_control` lo
  agrega al final del contenedor y después se mueve con `mover_control`. Ojo: esa tool ubica el
  control **antes** del de referencia (comprobado en el change
  `gr-ordenmedica-cabecera-matricula-afiliado`), así que se pasa como referencia `divObservaciones`
  (11208985). El modal va en la raíz con `col-md-1`, como en el Recetario. No ocupa lugar visible
  porque se muestra como modal.
- **La validación de OS va antes que las de matrícula y afiliado**, en el orden visual de la
  cabecera. Mensaje: "Falta seleccionar la obra social".

## Risks / Trade-offs

- [El modal se copia y queda duplicado entre Recetario y Orden Médica] → Cualquier corrección futura
  del modal se hace en los dos. Es lo que pide la tarea, que excluye unificarlo.
- [`PROC_SET_INNOVAME_TO_OS` es asíncrono: si el usuario genera antes de que responda, los códigos
  siguen vacíos] → La validación avisa que falta la OS y el usuario vuelve a intentar. No se graba
  nada inconsistente.
- [`PROC_SET_INNOVAME_TO_OS` busca el plan solo por `CODIGO`, sin filtrar por OS] → Es un
  comportamiento existente del SP, compartido con el Recetario, y queda fuera de alcance.
- [El modal trae un `style=""` en línea] → Es parte del contenido copiado del Recetario y no define
  anchos de layout del formulario.

## Migration Plan

1. Respaldo y aplicación de `PROC_GET_ORDEN_MEDICA` (`jkmate-apply`, con confirmación).
2. Linkear `PROC_SET_INNOVAME_TO_OS`, previa confirmación.
3. Crear los controles y el movimiento, verificar la copia del modal, crear los eventos y editar
   `FORM_SCRIPTS.js`. Después `compilar_y_previsualizar` y verificación.
4. Prueba manual contra `innovamedOS`.

Rollback: el respaldo de `PROC_GET_ORDEN_MEDICA`, `eliminar_control` de `search_os` y del modal, y
volver `FORM_SCRIPTS.js` a la versión anterior. El link del webservice se puede dejar, porque no
afecta a otros formularios.
