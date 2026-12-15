## Context

Ver proposal.md (Why). Referencia: `recetario` (`JK3-ADA/Forms/1000010155-recetario`), funciones
`autorizarReceta()`, `abrirReporte()` y `mostrarModalRecetas()` en `eventos/1000010155-FORM_SCRIPTS.js`.

Estado actual de `ordenmedica`:
- `verificarOrden()` decide qué se ve según `_cod_orden_medica` (-1 = nueva) y llama a
  `getOrdenMedica()` y `bloquearCabecera(true)` para una orden existente.
- `getDetOrdenesMedicas()` arma la columna `OPERACIONES` de `GRILLADETALLES` con el link de eliminar.
- Pie `ACCIONESORDEN`: `BVER` (ORDEN 2), `BELIMINAR` (3) y `BVOLVER` (4), todos BUTTON (25) con
  `RESPONSIVE` `col-md-2`.
- No existe `#loading-layer` en este formulario (recetario sí lo tiene).
- `innovamedPracticasGen` (función externa 8) ya es idempotente: si `PROC_GET_PRACTICAS_INNOVAMED`
  devuelve filas, retorna lo guardado sin llamar a Innovamed.

## Goals / Non-Goals

**Goals:**
- Reusar el patrón de recetario respetando las convenciones de JS (jQuery, `let`, `BSAlert`), que el
  código de recetario no cumple del todo.

**Non-Goals:**
- Tocar `innovamedPracticasGen` (URL de homologación y token fijos: otra tarea).
- Unificar los modales de recetario y orden médica en una función común.

## Decisions

- **Un solo botón con dos modos** (`BPRESCRIBIR`): el texto cambia entre "Prescribir en Innovamed" y
  "Ver prácticas", y el click siempre llama a `innovamedPracticasGen`. Como la función es idempotente,
  "Ver prácticas" no vuelve a prescribir. Alternativa descartada: dos botones (como `bautorizarreceta`
  / `babrirreporte` en recetario), que duplica controles y lógica de visibilidad.
- **Estado por webservice `PROC_GET_PRACTICAS_INNOVAMED`**, creado con
  `crear_webservice_desde_procedure` (nombre = SP, según convención). Alternativa descartada: agregar
  una columna a `PROC_GET_ORDEN_MEDICA`, que obliga a un script, un rollback y a revisar sus otros
  consumidores.
- **Bloqueo de la orden** en una función `aplicarEstadoPrescripta(prescripta)` llamada desde
  `verificarOrden()` (después de consultar el webservice) y después de una prescripción exitosa:
  - oculta `BGENERAR`, `BELIMINAR` y el contenedor de alta de renglones (padre de `BAGREGAR`,
    `CONTROL_FORM_10001663`);
  - `bloquearCabecera(true)` (ya se aplica a toda orden existente);
  - una variable `_orden_prescripta` que `getDetOrdenesMedicas()` consulta para no armar el link de
    eliminar en `OPERACIONES`.
- **Modal armado con jQuery**: `mostrarModalPracticas(lista)` hace `$("#modalPracticasLinks").remove()`,
  arma el HTML con plantilla y lo agrega con `$("body").append(...)`, y lo abre con
  `bootstrap.Modal.getOrCreateInstance(...)` (o `$(...).modal("show")`, según lo que use el formulario
  para `pxLookupModal`). No usa `document.getElementById` / `insertAdjacentHTML` como recetario, para
  cumplir la convención de DOM con jQuery. Id propio `modalPracticasLinks`.
- **Espera sin loading-layer**: mientras corre la función externa, el botón queda deshabilitado con el
  texto "Prescribiendo..." y se restaura en ambos callbacks. Evita agregar un control nuevo solo para
  el spinner.
- **Validación de renglones en el cliente**: `FuncionesGrillas.data("GRILLADETALLES").filas.length`.
  Es solo un aviso temprano; la regla real ("sin prácticas a prescribir") la sigue aplicando la función
  externa, que la devuelve como error (BD-01).
- **Ubicación**: `BPRESCRIBIR` con `RESPONSIVE` `col-md-3` (el texto es más largo que el de los otros
  botones) y ORDEN entre `BVER` y `BELIMINAR`, con `mover_control` si `crear_control` no lo deja ahí.

## Risks / Trade-offs

- [Cada prescripción real llega al ambiente de Innovamed al que apunte la función externa (hoy
  homologación)] -> Probar solo en DESARROLLO; el pase a producción depende de la tarea de
  credenciales.
- [Prescripción parcial: Innovamed puede generar unas prácticas y rechazar otras en la misma
  respuesta] -> La función guarda las generadas y la orden queda prescripta; el error parcial queda en
  `LOG_PRACTICA_INNOVAMED.ERROR`. El formulario no lo muestra (fuera de alcance).
- [Doble click mientras espera] -> El botón se deshabilita durante la llamada.
