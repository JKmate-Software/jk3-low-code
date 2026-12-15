## Context

Ver `proposal.md`. El formulario `1111210200` mezcla controles declarados (estructura, vía MCP) y JS en `FORM_SCRIPTS` (evento de formulario 1030, ya existente). `form.json`/`form.html` son de solo lectura.

## Goals / Non-Goals

- Goals: ocultar pestaña y botón, renombrar etiqueta, sin tocar datos ni lógica de guardado.
- Non-Goals: borrar controles, cambiar `GuardarDetalle`, tocar "Precio Editable" (P10).

## Decisions

1. **Ocultar por JS en `FORM_SCRIPTS`, no con `ACTIVO=0`.**
   `$("#TAB_TAB_LIQ_PRESTA").closest("li").hide()` y `$("#TAB_LIQ_PRESTA").hide()`; `$("#CONTROL_FORM_11112963").closest(".form-group").hide()` (el `col-md-2`, para no dejar hueco). Es reversible, no altera el orden de pestañas ni deja `case "TAB_TAB_LIQ_PRESTA"` del JS de actualización masiva apuntando a un id inexistente.
   Alternativa descartada: `ACTIVO=0` (más limpio pero hay que probar que el generador no rompa el orden/layout; si se prefiere, se puede cambiar luego sin impacto en los specs).
2. **Renombrar con `modificar_control`** (título de `txtActuaCotizacion`). El JS lo referencia solo por id, nunca por texto, así que el cambio es seguro.
3. **Edición del `.js`**: `FORM_SCRIPTS` ya existe, se edita el archivo en `eventos/` escribiendo el código completo y releyéndolo en frío contra el original (regla de escritura del VFS).

## Risks / Trade-offs

- [El `.form-group` del botón no es el esperado y queda un hueco] → verificar en `form.html` tras compilar y con `capturar_vista_previa_formulario`.
- [DESARROLLO desactualizado respecto de promed-test] → confirmar los IDs antes de editar; el JS existente de DESARROLLO puede diferir.
- [Ocultar el botón no impide la acción por otras vías] → aceptable: es un pedido de presentación, no de permisos.

## Migration Plan

Sin BD. Rollback: quitar las tres líneas de JS y restaurar el título anterior.
