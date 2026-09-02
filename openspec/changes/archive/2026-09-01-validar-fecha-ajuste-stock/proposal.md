## Why

En el formulario AjusteInventario, el botón "Actualizar stock" (evento
`CONTROL_FORM_111121270_CLICK`) valida el tipo de comprobante y que haya filas seleccionadas en la
grilla, pero no valida que el control de fecha `txtFechaStock` esté completo antes de invocar
`GuardarAjusteStock()`. Esa función arma `Param.FECHA` con
`moment($("#txtFechaStock").val(), "DD/MM/YYYY").format("YYYY-MM-DD")`
(`eventos/1111210209-FORM_SCRIPTS.js:244`): si el input está vacío, `moment()` devuelve una fecha
inválida y `.format()` produce el string literal `"Invalid date"`, que se envía tal cual al
webservice AjusteInventario y falla la ejecución del procedure `PROC_GEN_COMP_AJUSTE_STOCK` en el
servidor en vez de detenerse antes con un aviso claro al usuario.

## What Changes

- Agregar una validación de campo obligatorio para `txtFechaStock` en el flujo de guardado del
  ajuste de stock, siguiendo el mismo patrón ya usado en este formulario (`validarBuscador()` en
  `eventos/1111210209-FORM_SCRIPTS.js:177-188`, que corta el flujo con `BSAlert()` si falta un dato
  requerido) y en el propio handler del botón (`CONTROL_FORM_111121270_CLICK.js`, que ya valida tipo
  de comprobante y selección de grilla de la misma forma).
- Si `txtFechaStock` está vacío al confirmar la actualización de stock, mostrar un `BSAlert()`
  indicando que la fecha es obligatoria y no llamar al webservice AjusteInventario
  (`PROC_GEN_COMP_AJUSTE_STOCK`).

## Capabilities

### New Capabilities
- `ajuste_inventario/validacion-fecha-ajuste-stock`: validación de campo obligatorio para la fecha
  de stock antes de generar el comprobante de ajuste de inventario.

### Modified Capabilities
(ninguna — no existe spec previo para este formulario en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1111210209-AjusteInventario/`, evento de formulario
  `CONTROL_FORM_111121270_CLICK` (`eventos/1111210209-111121270-CONTROL_FORM_111121270_CLICK.js`) y/o
  función compartida `GuardarAjusteStock()` en `eventos/1111210209-FORM_SCRIPTS.js`. Ambos son
  eventos **ya existentes** — el fix se hace editando directamente el `.js` correspondiente en
  `eventos/`, sin necesidad de tools MCP de estructura.
- **Tools MCP**: ninguna — no se crea/modifica/mueve ningún control ni columna de grilla. El control
  `txtFechaStock` (`COD_PROCESO_SISTEMA_CONTROL: 1117411391`) se mantiene con `REQUERIDO: 0` tal como
  está; la validación se resuelve en JS, igual que los otros checks del mismo handler.
- **Cambios de BD**: sin cambios de esquema — no se toca el procedure `PROC_GEN_COMP_AJUSTE_STOCK` ni
  ningún objeto de base. El fix evita que se lo invoque con un parámetro inválido.
- **Dependencias**: ninguna dependencia nueva a declarar en `dependencias/dependencias.json` — el
  webservice AjusteInventario ya está en uso en este formulario (aunque no aparece listado en ese
  archivo; ver nota en tasks.md).
