**Tarea JKmate:** #5970 -- Mejorar visualización de notas de versión en selector de HelpDesk

## Why

En `helpDesk`, la nota de versión (`NOTAS_VERSION`) se concatena hoy dentro del texto de cada
`<option>` del `<select>` nativo `#versionSelector`. Un `<select>` no hace wrap de texto largo, así
que la nota queda truncada/ilegible según el ancho fijo del control (22rem) y el navegador,
dificultando que el usuario entienda qué cambió en una versión sin poder leerla completa.

## What Changes

- Agregar, debajo de `#versionSelectorWrapper`, un recuadro informativo (ícono + texto, mismo
  patrón visual que el callout de advertencia `.articulo-warning` ya usado en el contenido Markdown
  del artículo, pero en variante "info") que muestre la `NOTAS_VERSION` completa de la versión
  actualmente seleccionada, sin depender del wrap de un `<option>`.
- El evento `cargarVersiones` (`eventos/1125813947-FORM_SCRIPTS.js`) pasa a poblar esa área con la
  nota de la versión que coincide con `nroVersionActual`, y a ocultarla limpiamente cuando esa
  versión no tiene `NOTAS_VERSION`.
- El número de versión, la fecha y el indicador de Borrador (audiencia Dev) siguen mostrándose en el
  `<option>` del select como hoy; solo se agrega el área de lectura de la nota, no se quita nada del
  texto de la opción.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `help_desk/articulo-markdown-versionado`: el Requirement "Selector de versión del artículo" pasa a
  exigir también un área de texto separada, legible sin truncarse, con la `NOTAS_VERSION` de la
  versión seleccionada.

## Impact

- Código/formulario afectado: `JK3-ADA/Forms/1125813947-helpDesk/` (formulario `helpDesk`,
  codProceso `1125813947`).
  - `form.html`: nuevo `<div id="versionNotaWrapper">` vacío debajo de `#versionSelectorWrapper` —
    el formulario no usa árbol de controles individuales para este bloque (todo `#articuloView` es
    HTML literal dentro del `TEXTO` del control `HTMLBOX 1` / `CONTROL_FORM_1125891`), así que se
    agrega con la tool MCP `modificar_control` sobre ese `TEXTO`, no con `crear_control` ni editando
    `form.html` a mano.
  - `form.html` (CSS): el control CSSBOX `CONTROL_FORM_1125890` ("CSSBOX 1", único CSSBOX del
    formulario) pasa a incluir una clase nueva `.articulo-info-nota-version*` (recuadro + ícono,
    reutilizando la paleta "info" que el mismo CSS ya define en `.alert-info`:
    `#eff6ff`/`#bfdbfe`/`#1e40af`) — se agrega con `modificar_control` sobre ese control existente,
    sin tocar el resto de su CSS ni crear un CSSBOX nuevo.
  - `eventos/1125813947-FORM_SCRIPTS.js`: función `cargarVersiones` (línea ~322) — se edita
    directamente (evento ya existente) para poblar/ocultar el nuevo control con la
    `NOTAS_VERSION` de la versión seleccionada, reutilizando `escaparAtributoHtml` para el escapado.
    `renderBadgesArticulo` (línea ~385) no cambia: el badge "Borrador" y su tooltip actual se
    mantienen tal cual.
- Tools MCP para el cambio estructural: `modificar_control` sobre `CONTROL_FORM_1125891` (nuevo
  `<div>` vacío en el `TEXTO` del HTMLBOX) y `modificar_control` sobre `CONTROL_FORM_1125890` (CSS
  nueva sobre el CSSBOX existente), sin tocar `#versionSelector` (se mantiene igual).
- Cambios de BD: sin cambios de esquema — `HD_GET_VERSIONES_xART` y el dato `NOTAS_VERSION` ya
  existen y no cambian de contrato.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna — no se agrega ni modifica ningún
  webservice/browser/reporte.
