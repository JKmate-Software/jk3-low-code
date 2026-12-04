# Design

## Context

`JK3-ADA/Forms/1002011678-frame_medios_cobros/eventos/1002011678-FORM_SCRIPTS.js`, dentro del
`$(document).ready` (línea ~31 hoy):

```js
if (!existePrecompilador("PRJ_ARGENTINA") && !existePrecompilador("PRJ_ROVIEDO")) {
    $("#FRAME_MODCOBRO_BAN_CBU").parent().hide();
}
```

La descripción de la tarea cita una versión anterior (solo `PRJ_ARGENTINA`); el código vigente ya
exceptúa `PRJ_ROVIEDO`. El guardado (`CBU: $("#FRAME_MODCOBRO_BAN_CBU").val().trim()`, línea ~595)
y la carga (`.val(banco.CBU)`, línea ~901) no dependen del precompilador. La validación de CBU
obligatorio (línea ~564) es solo para `PRJ_ARGENTINA`.

## Goals / Non-Goals

**Goals:**
- Sumar `PRJ_FUTURO` a la excepción del ocultamiento, sin alterar el comportamiento del resto.

**Non-Goals:**
- Tocar la validación de CBU obligatorio, ni el código de los formularios que embeben el frame
  (incluido el `NRO_DOCUMENTO` que `abm/crm_paso6` carga en el CBU).

## Decisions

- **Agregar una condición al `if` existente** en lugar de reescribir la regla como lista
  (`["PRJ_ARGENTINA","PRJ_ROVIEDO","PRJ_FUTURO"].some(...)`): cambio mínimo y del mismo estilo que
  el resto del frame. Por el límite de 120 caracteres de la convención JS, la condición se parte en
  varias líneas:
  ```js
  if (!existePrecompilador("PRJ_ARGENTINA")
      && !existePrecompilador("PRJ_ROVIEDO")
      && !existePrecompilador("PRJ_FUTURO")) {
      $("#FRAME_MODCOBRO_BAN_CBU").parent().hide();
  }
  ```
- **En el frame, no en `abm/cambio_medio_cobro`**: el campo y el ocultamiento viven en el frame;
  resolverlo ahí aplica a los 10 formularios que lo embeben, que es lo que pide la tarea.
- **Edición directa del `.js`** del evento existente (no `crear_evento_formulario`), escribiendo el
  archivo completo y releyéndolo contra el original, según la regla del VFS.

## Risks / Trade-offs

- [El cambio alcanza a los 10 formularios que embeben el frame] → Es lo esperado; ninguno oculta o
  muestra el CBU por su cuenta (verificado). Smoke de Playwright sobre el frame y
  `cambio_medio_cobro`.
- [`abm/crm_paso6` carga `NRO_DOCUMENTO` en el CBU; en Futuro ahora se verá] → Preexistente y fuera
  de alcance; se informa al desarrollador para decidir si abre otra tarea.
- [Perder código al reescribir `FORM_SCRIPTS`, ~900 líneas] → Relectura en frío: el diff contra el
  original debe ser solo las líneas del `if`.
