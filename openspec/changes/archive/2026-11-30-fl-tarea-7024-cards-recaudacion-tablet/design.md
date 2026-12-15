# Design

## Context

Ver proposal.md (Why). Estado actual de los 3 HTMLBOX (`COD_TIPO_CONTROL` 29), todos con
`RESPONSIVE` `col-md-4` y `margin: 0 0 15px` en el contenedor `CONTROL_PANEL`:

| Control | `id` | Contenido del `TEXTO` |
|---|---|---|
| `11258235` | `recaudacionTotalMes` | `<button type="button" id="recaudacionTotalMesBtn" style="width:100%;border:none;padding:0;margin:0;background:transparent;cursor:pointer;font:inherit;display:block;">` + tarjeta verde |
| `11258236` | `recaudacionDia` | tarjeta violeta en `<div>`, sin botón |
| `11258265` | `pendienteCobroBox` | `<button type="button" id="pendienteCobroBtn" ...mismo style...>` + tarjeta roja |

- El formulario no tiene CSS propio: no hay `<style>`, `height` ni `float` en `form.html` ni en
  `eventos/`. Lo único que diferencia al recuadro verde (tapado) del violeta (completo) es el
  `<button>` que envuelve la tarjeta.
- En la captura el recuadro verde muestra unos 33px CSS antes de que lo tape el violeta: el alto del
  contenedor quedó en el de un botón de una línea y la tarjeta desborda hacia abajo. En escritorio
  el desborde probablemente también existe, pero no se nota porque los recuadros están en fila y
  debajo hay espacio libre. Es una hipótesis: la confirma la task 1.1.
- Los `<button>` se agregaron en `2026-10-16-fl-modal-detalle-pendiente-cobro` y
  `2026-11-26-fl-modal-detalle-recaudacion-mes` porque el `CLICK` nativo de JK3 no se dispara sobre un
  HTMLBOX. Los binds están en `FORM_ONLOAD` (`$("#pendienteCobroBtn").on("click", ...)`,
  `$("#recaudacionTotalMesBtn").on("click", ...)`) y van por `id`, no por tag. El evento
  `1125813940-11258264-PENDIENTECOBROBTN_CLICK.js` es de un control `11258264` que ya no está en
  `form.json`: no participa.

## Goals / Non-Goals

**Goals:**
- Que el contenedor de cada recuadro tome el alto real de su tarjeta en cualquier ancho, sin
  depender de los estilos que el navegador o la plataforma aplican a `<button>`.
- Mantener los `id` para no tocar la lógica de los binds.

**Non-Goals:**
- Cambiar la paleta, la tipografía o el tamaño de las tarjetas.
- Agregar CSS global o inyectar `<style>` desde JS.
- Activar los recuadros con teclado (Enter/Espacio); ver Riesgos.

## Decisions

### D1. Diagnosticar antes de cambiar
Antes de tocar el `TEXTO`, se mide en el navegador, con `abm/funeraria_calendario_cierre` abierto en
DESARROLLO (Claude in Chrome con `resize_window` a ~800px, o las devtools en modo dispositivo), el
alto computado de `#recaudacionTotalMesBtn`, de su `div` interno y del contenedor
`[data-COD_PROCESO_SISTEMA_CONTROL="11258235"]`, y qué regla CSS limita al botón. Así se confirma que
la causa es el `<button>` y no el contenedor.
- Si se confirma: D2.
- Si la causa es el contenedor (float sin clear, alto heredado del `CONTROL_PANEL`): D3.

### D2. Reemplazar `<button>` por `<div role="button" tabindex="0">` con el mismo `id`
En el `TEXTO` de `11258235` y `11258265`, el `<button type="button" id="...Btn" style="...">` pasa a
`<div role="button" tabindex="0" id="...Btn" style="cursor:pointer;">`. La tarjeta interna y los
`id` de los valores (`#recaudacionTotalMesValor`, `#pendienteCobroValor`) quedan intactos.
- **Por qué**: un `div` de bloque siempre toma el alto de su contenido. No hereda los estilos
  propios de `<button>` (alto fijo, `line-height`, `appearance` de Android, reglas de la plataforma
  sobre `button`), que son la causa probable. Los binds jQuery por `id` funcionan igual sobre un
  `div`, y el toque en pantalla táctil dispara `click`.
- **Alternativa descartada, mantener `<button>` con `height:auto; min-height:0; white-space:normal;
  -webkit-appearance:none`**: depende de pisar reglas desconocidas de la plataforma y del navegador,
  que pueden cambiar. Es frágil.
- **Alternativa descartada, CSS en `FORM_SCRIPTS`**: inyectar estilos desde JS sale de las
  convenciones del repo y afecta todo el formulario.
- `style="cursor:pointer;"` es el único estilo en línea y no toca el ancho, así que cumple la regla
  de anchos por `RESPONSIVE`. Los `width:100%` y `display:block` del botón ya no hacen falta: el
  `div` ocupa el ancho de la columna.

### D3. Solo si el diagnóstico lo pide: ajustar `RESPONSIVE`
Si el problema está en la grilla de columnas, se cambia `RESPONSIVE` de los 3 HTMLBOX a
`col-12 col-md-4` (o el equivalente de la versión de Bootstrap del formulario). No se usan anchos
fijos.

### D4. `recaudacionDia` (`11258236`) no se toca
Ya usa un `div`. Solo se modifica si el diagnóstico de D1 muestra que también colapsa.

## Risks / Trade-offs

- [El `div role="button"` no se activa con Enter/Espacio como un `<button>`] -> El formulario se usa
  con mouse o toque. Si hiciera falta, se agrega un bind de `keydown` en otro change.
- [La causa no es el `<button>`] -> D1 la confirma antes de cambiar nada. Si no se confirma, se
  aplica D3 o se replantea con el desarrollador antes de seguir.
- [El `TEXTO` es HTML largo y se reescribe entero con `modificar_control`] -> Se parte del valor
  actual de `form.json`, se cambia solo la etiqueta de apertura y la de cierre, y se compara en frío
  contra `form.html` después de compilar.

## Migration Plan

Sin cambios de BD. El pase a FUTURO S.A. es el envío del formulario por el VCS (`jkmate-archive` /
`jkmate-form-checkout`). Rollback: volver a poner el `TEXTO` anterior, que queda citado en la tabla de
Context y en el `form.json` del commit previo.
